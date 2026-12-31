-- Test helpers for Studio playtests driven from the MCP (Client datamodel of a Play session).
-- Load in each new playtest with:
--   loadstring(game:GetService("HttpService"):GetAsync("https://raw.githubusercontent.com/kvnwg/robloxdefensegame/<commit>/tools/studio/test_helpers.luau", true))()
-- Then use _G.T: adm(action, arg) for the admin remote (the player must be an admin: every Studio playtest is),
-- give(id, n, mutation, trait), place(id, spec), state(), profile(seconds, camFn) and fmt(label, r, focus).
-- profile() runs the client script profiler (ScriptProfilerService, 1000 Hz) and charges engine calls to the script
-- that made them; it also samples Stats and the frame time. Nothing here is part of the game.
local SPS = game:GetService("ScriptProfilerService")
local Stats = game:GetService("Stats")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local LP = game.Players.LocalPlayer
local R = RS:WaitForChild("Remotes")

if _G.T and _G.T.invConn then _G.T.invConn:Disconnect() end
local T = {}
_G.T = T
T.invConn = R.InventoryUpdate.OnClientEvent:Connect(function(inv) T.inv = inv end)

function T.adm(a, b)
	local r = R.AdminRequest:InvokeServer(a, b)
	task.wait(0.15)
	return tostring(r.Ok) .. " " .. tostring(r.Msg)
end

function T.give(id, n, mut, trait)
	return T.adm("Give", { ItemId = id, Count = n or 1, Mutation = mut or "None", Trait = trait })
end

function T.uid(id)
	for _, e in ipairs(T.inv or {}) do
		if e.ItemId == id then return e.Uid end
	end
end

-- spec: { X, Z, Rotation } or { HostId, Slot }
function T.place(id, spec)
	local u = T.uid(id)
	if not u then return "no " .. id .. " in bag" end
	local ok, msg = R.PlaceRequest:InvokeServer(u, spec)
	task.wait(0.3)
	return id .. " -> " .. tostring(ok) .. " " .. tostring(msg)
end

function T.placed(filter)
	local list = {}
	for _, m in ipairs(workspace.Placed:GetChildren()) do
		if not filter or m.Name == filter or m:GetAttribute("ItemId") == filter then table.insert(list, m) end
	end
	return list
end

function T.state()
	local rs = RS:FindFirstChild("RunState", true)
	return ("Wave=%s Live=%s Waiting=%s BuffHold=%s enemies=%d"):format(tostring(rs:GetAttribute("Wave")),
		tostring(rs:GetAttribute("WaveLive")), tostring(rs:GetAttribute("WaveWaiting")), tostring(rs:GetAttribute("BuffHold")),
		#workspace.Enemies:GetChildren())
end

function T.autoRoll(on)
	LP:SetAttribute("AutoRollOn", on)
	R.SettingsRequest:FireServer("AutoRollOn", on)
end

function T.autoWave(on)
	LP:SetAttribute("AutoWaveOn", on)
	R.SettingsRequest:FireServer("AutoWaveOn", on)
end

function T.profile(seconds, camFn)
	local got
	local c = SPS.OnNewData:Connect(function(_, json) got = json end)
	local frames, dtSum = 0, 0
	local hb = RunService.Heartbeat:Connect(function(dt) frames += 1; dtSum += dt end)
	local s = { phys = 0, hbms = 0, render = 0, gpu = 0, n = 0, en = 0 }
	SPS:ClientStart(LP, 1000)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if camFn then camFn() end
		task.wait(0.5)
		s.phys += Stats.PhysicsStepTimeMs
		s.hbms += Stats.HeartbeatTimeMs
		s.render += Stats.RenderCPUFrameTime
		s.gpu += Stats.RenderGPUFrameTime
		s.n += 1
		s.en += #workspace.Enemies:GetChildren()
	end
	SPS:ClientStop(LP)
	hb:Disconnect()
	SPS:ClientRequestData(LP)
	local w = 0
	while not got and w < 8 do task.wait(0.2); w += 0.2 end
	c:Disconnect()
	local r = { fps = frames / dtSum, frameMs = dtSum / frames * 1000, phys = s.phys / s.n, hbms = s.hbms / s.n,
		render = s.render / s.n, gpu = s.gpu / s.n, enemies = s.en / s.n, by = {} }
	if not got then r.err = "no data"; return r end
	local d = HttpService:JSONDecode(got)
	local span = (d.SessionEndTime - d.SessionStartTime) / 1000
	local function walk(id, script)
		local n = d.Nodes[id]
		local own = n.TotalDuration or 0
		if n.NodeIds then
			for i, cid in ipairs(n.NodeIds) do
				own -= (d.Nodes[cid].TotalDuration or 0)
				local f = d.Functions[n.FunctionIds[i]]
				local src = f and f.Source
				local name = (src and src ~= "" and src ~= "[C]") and (string.match(src, "([%w_]+)$") or src) or script
				walk(cid, name)
			end
		end
		r.by[script] = (r.by[script] or 0) + own
	end
	for _, cat in ipairs(d.Categories) do walk(cat.NodeId, "(" .. cat.Name .. ")") end
	r.span = span
	local list = {}
	for k, v in pairs(r.by) do table.insert(list, { k, v / 1000 / span }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	r.list = list
	return r
end

function T.ms(r, name)
	for _, e in ipairs(r.list or {}) do
		if e[1] == name then return e[2] end
	end
	return 0
end

function T.fmt(label, r, focus)
	focus = focus or "EnemyAnimController"
	local top = {}
	for i = 1, math.min(10, #(r.list or {})) do table.insert(top, ("%s %.1f"):format(r.list[i][1], r.list[i][2])) end
	return ("%s: fps %.1f (frame %.1f ms) | %s %.1f ms/s | phys %.2f hb %.2f renderCPU %.3f gpu %.3f | enemies %.0f | span %.1fs\n  top: %s"):format(
		label, r.fps, r.frameMs, focus, T.ms(r, focus), r.phys, r.hbms, r.render, r.gpu, r.enemies, r.span or 0,
		table.concat(top, ", "))
end

-- the standard turret-test run: an admin solo run, god mode, the first round's free rolls cut to 3
function T.run(world, wave)
	local out = { "start " .. T.adm("StartRun", { World = world, Wave = wave }) }
	task.wait(4)
	table.insert(out, "god " .. T.adm("God", true))
	table.insert(out, "buff " .. T.adm("Tool", "First Round Buff 3"))
	return table.concat(out, "\n")
end

return T
