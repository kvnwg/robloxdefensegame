-- Calibration probe (balance BRIEF section 4 step 1), Server DM of a playtest. Counts what each shot of a lone turret
-- hits: every Heartbeat frame in which monsters' Health attributes drop is one shot (one turret, turrets check 30 times
-- a second, so two shots seldom land in one frame; overkill hops land in the same frame and count with their shot).
-- Also times the boss: from BossMaxHealth > 0 to its death. _G.CP holds the rows; _G.CP.Report() sums them.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RunState = RS:WaitForChild("RunState")
if _G.CP then for _, c in ipairs(_G.CP.conns) do c:Disconnect() end end
local CP = { frames = {}, boss = {}, conns = {}, dmg = 0, t0 = os.clock() }
_G.CP = CP
local drops, kills, frameDmg = {}, 0, 0
local function watch(m)
	local last = m:GetAttribute("Health")
	table.insert(CP.conns, m:GetAttributeChangedSignal("Health"):Connect(function()
		local h = m:GetAttribute("Health")
		if h and last and h < last then
			drops[m] = true
			frameDmg += last - math.max(h, 0)
			if h <= 0 then kills += 1 end
		end
		last = h
	end))
end
for _, m in ipairs(workspace.Enemies:GetChildren()) do watch(m) end
table.insert(CP.conns, workspace.Enemies.ChildAdded:Connect(watch))
table.insert(CP.conns, RunService.Heartbeat:Connect(function()
	local n = 0
	for _ in pairs(drops) do n += 1 end
	if n > 0 then
		table.insert(CP.frames, { n, kills, frameDmg, os.clock() })
		table.clear(drops)
		kills, frameDmg = 0, 0
	end
end))
table.insert(CP.conns, RunState:GetAttributeChangedSignal("BossMaxHealth"):Connect(function()
	local mx = RunState:GetAttribute("BossMaxHealth") or 0
	if mx > 0 then
		CP.bossStart, CP.bossMax = os.clock(), mx
	elseif CP.bossStart then
		table.insert(CP.boss, { os.clock() - CP.bossStart, CP.bossMax })
		CP.bossStart = nil
	end
end))
function CP.Report()
	local shots, hits, k, d = #CP.frames, 0, 0, 0
	local hist = {}
	for _, f in ipairs(CP.frames) do
		hits += f[1]; k += f[2]; d += f[3]
		local b = math.min(f[1], 10)
		hist[b] = (hist[b] or 0) + 1
	end
	local h = {}
	for i = 1, 10 do if hist[i] then table.insert(h, i .. ":" .. hist[i]) end end
	local b = {}
	for _, x in ipairs(CP.boss) do table.insert(b, string.format("%.1fs (%.0f hp)", x[1], x[2])) end
	return string.format("shots %d hits/shot %.2f kills/shot %.2f dmg %.0f | hist %s | boss %s", shots, shots > 0 and hits / shots or 0,
		shots > 0 and k / shots or 0, d, table.concat(h, " "), table.concat(b, ", "))
end
return "probe on"
