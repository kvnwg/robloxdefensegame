-- MonsterAlertController: the red glow on every monster still alive once the wave clock is nearly out (user request
-- 2026-12-19, "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red and visible
-- through walls"). From GameConfig.Run.WaveClock.AlertLeft seconds left (RunState WaveClockTotal / WaveClockEnd /
-- WaveClockLeft, Services.WaveClock; the same moment the clock on the wave card turns red) every monster glows red and
-- shows through walls, buildings and hills; the glow fades out when the wave ends or the clock goes, and while a
-- rare-pull cutscene of yours plays (player attribute CutsceneUp: the clock waits for it, and the cutscene keeps its look).
-- Mode "Container" (Data.UI.MonsterAlert): one Highlight drawn on top of everything on the monsters' container
-- workspace.Enemies (a Model since this change; a Highlight can't adorn a Folder). Killed monsters leave it for
-- workspace.DyingEnemies, so they lose the glow and their white kill flash shows as before. Roblox draws at most 31
-- Highlights at once; this uses one.
-- Mode "PerMonster" (the fallback if the container glow doesn't draw, or the container is still a Folder): one Highlight
-- each on the monsters nearest the camera, as many as fit beside the other effects' Highlights.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local MonsterAlertController = {}
local player = Players.LocalPlayer

local CFG = UIData.MonsterAlert or {}
local MAX_DRAWN = 31 -- Highlights Roblox draws at once
local MARGIN = 3     -- left free for short ones (hit flashes, selection, the build ghost)

local runState
local level, target = 0, 0 -- the glow's strength now (0..1) and where it is going
local container            -- the Highlight on workspace.Enemies
local pool = {}            -- PerMonster Highlights
local pickAcc = 0
local folder

local function fxFolder()
	if folder and folder.Parent then return folder end
	folder = Instance.new("Folder")
	folder.Name = "MonsterAlertFx"
	folder.Parent = workspace
	return folder
end

local function newHighlight(name)
	local h = Instance.new("Highlight")
	h.Name = name
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- seen through walls, buildings and hills
	h.FillColor = CFG.Fill or Color3.fromHex("EE3A3F")
	h.OutlineColor = CFG.Outline or Color3.fromHex("FF5A5F")
	h.FillTransparency, h.OutlineTransparency = 1, 1
	h.Enabled = false
	h.Parent = fxFolder()
	return h
end

-- the wave clock's seconds left on this client (paused: what the server froze)
local function clockLeft()
	local total = tonumber(runState:GetAttribute("WaveClockTotal")) or 0
	if total <= 0 then return nil end
	local endAt = tonumber(runState:GetAttribute("WaveClockEnd")) or 0
	if endAt > 0 then
		return math.max(0, endAt - workspace:GetServerTimeNow())
	end
	return math.max(0, tonumber(runState:GetAttribute("WaveClockLeft")) or 0)
end

local function alertOn()
	if runState:GetAttribute("WaveLive") ~= true then return false end
	if player:GetAttribute("CutsceneUp") == true then return false end
	if runState:GetAttribute("WaveClockAlert") == true then return true end
	local left = clockLeft()
	return left ~= nil and left <= ((GameConfig.Run.WaveClock or {}).AlertLeft or 30)
end

local function enemies()
	return workspace:FindFirstChild("Enemies")
end

local function usePerMonster()
	if CFG.Mode == "PerMonster" then return true end
	local e = enemies()
	return e ~= nil and not e:IsA("Model") -- (an old place: the container is still a Folder)
end

-- Highlights the other effects have on now (boss rage, a CATACLYSM's frozen monsters)
local function othersOn()
	local n = 0
	for _, name in ipairs({ "MonsterFx", "PullFx" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			for _, c in ipairs(f:GetChildren()) do
				if c:IsA("Highlight") and c.Enabled then n += 1 end
			end
		end
	end
	return n
end

local function paint()
	local fill = 1 - (1 - (CFG.FillTransparency or 0.55)) * level
	local outline = 1 - (1 - (CFG.OutlineTransparency or 0)) * level
	if container then
		container.FillTransparency, container.OutlineTransparency = fill, outline
	end
	for _, h in ipairs(pool) do
		h.FillTransparency, h.OutlineTransparency = fill, outline
	end
end

-- PerMonster: the monsters nearest the camera get the pool's Highlights
local function pick()
	local e = enemies()
	local cam = workspace.CurrentCamera
	local list = {}
	if e and cam then
		local cp = cam.CFrame.Position
		for _, m in ipairs(e:GetChildren()) do
			local pp = m:IsA("Model") and m.PrimaryPart
			if pp then table.insert(list, { M = m, D = (pp.Position - cp).Magnitude }) end
		end
		table.sort(list, function(a, b) return a.D < b.D end)
	end
	local n = math.max(0, math.min(CFG.PerMonster or 24, MAX_DRAWN - MARGIN - othersOn() - (container and container.Enabled and 1 or 0)))
	for i = 1, math.max(n, #pool) do
		local entry = i <= n and list[i]
		local h = pool[i]
		if entry then
			if not h then
				h = newHighlight("MonsterAlert" .. i)
				pool[i] = h
			end
			if h.Adornee ~= entry.M then h.Adornee = entry.M end
			h.Enabled = true
		elseif h then
			h.Enabled = false
			h.Adornee = nil
		end
	end
	paint()
end

local function clearAll()
	if container then
		container.Enabled = false
		container.Adornee = nil
	end
	for _, h in ipairs(pool) do
		h.Enabled = false
		h.Adornee = nil
	end
end

local function start()
	if usePerMonster() then
		if container then container.Enabled = false end
		pickAcc = math.huge -- pick at once
		return
	end
	container = container or newHighlight("MonsterAlert")
	container.Adornee = enemies()
	container.Enabled = container.Adornee ~= nil
	for _, h in ipairs(pool) do
		h.Enabled = false
		h.Adornee = nil
	end
	paint()
end

local function step(dt)
	local want = alertOn() and 1 or 0
	if want ~= target then
		target = want
		if target == 1 then start() end
	end
	if level == target and level == 0 then return end
	if level ~= target then
		local speed = target > level and 1 / math.max(0.05, CFG.FadeIn or 0.3) or 1 / math.max(0.05, CFG.FadeOut or 0.25)
		level = target > level and math.min(target, level + dt * speed) or math.max(target, level - dt * speed)
		paint()
		if level == 0 then
			clearAll()
			return
		end
	end
	if target == 1 then
		if usePerMonster() then
			pickAcc += dt
			if pickAcc >= (CFG.PickSeconds or 0.25) then
				pickAcc = 0
				pick()
			end
		elseif container and (container.Adornee == nil or container.Adornee.Parent == nil) then
			start() -- (the container came late, or was replaced)
		end
	end
end

function MonsterAlertController:Start()
	runState = ReplicatedStorage:WaitForChild("RunState")
	RunService.Heartbeat:Connect(step)
end

return MonsterAlertController
