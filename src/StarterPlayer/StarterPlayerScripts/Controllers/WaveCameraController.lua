-- WaveCameraController: short camera sweep at wave start showing where the enemies come from
-- (Data.Fx.WaveCamera). BannerController calls WaveCameraController.Begin(payload) on Announce
-- "WaveStart"; it returns the sweep length in seconds (0 = no sweep) and BannerController shows the
-- wave banner once IsActive() is false again.
-- The camera (Scriptable) eases from the player up to a high view over the map centre that frames
-- the rifts of the open sides (Util.SideRules; tall red beacons mark them; one open side: from the map centre to its
-- rift), drifts a little, then eases back to where it was (following the character if it moved) and is handed back to the
-- default camera (Custom). Any input (key, click, tap, gamepad button) skips it with a quick blend back.
-- Not played: player attribute "WaveCameraOn" = false, boss waves (OnBossWaves), in build mode, with a
-- menu panel or a roll reveal open, within RespawnGrace of spawning, dead, or with an enemy within
-- SafeRadius of the player.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Fx = require(RS.Shared.Data.Fx)
local SideRules = require(RS.Shared.Util.SideRules)

local WaveCameraController = {}

local player = Players.LocalPlayer
local sweep = nil -- active sweep state
local spawnedAt = os.clock()

function WaveCameraController.IsActive(): boolean
	return sweep ~= nil
end

local function ease(a)
	a = math.clamp(a, 0, 1)
	return a < 0.5 and 4 * a * a * a or 1 - (-2 * a + 2) ^ 3 / 2
end

------------------------------------------------------------------ checks
local function menuOpen()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return false
	end
	local reveal = pg:FindFirstChild("RevealUI")
	if reveal and (tonumber(reveal:GetAttribute("RevealUntil")) or 0) > os.clock() then
		return true
	end
	for _, gui in ipairs(pg:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, f in ipairs(gui:GetChildren()) do
				-- PanelKit windows have a ThemeHeader (formerly TitleBar) child
				if f:IsA("GuiObject") and f.Visible and (f:FindFirstChild("TitleBar") or f:FindFirstChild("ThemeHeader")) then
					return true
				end
			end
		end
	end
	return false
end

local function building()
	local mod = script.Parent:FindFirstChild("BuildController")
	if not mod then
		return false
	end
	local ok, bc = pcall(require, mod)
	return ok and type(bc) == "table" and type(bc.IsBuilding) == "function" and bc.IsBuilding() or false
end

local function enemyNear(pos, radius)
	local f = workspace:FindFirstChild("Enemies")
	if not f then
		return false
	end
	for _, m in ipairs(f:GetChildren()) do
		local root = m:FindFirstChild("Root")
		if root and root:IsA("BasePart") and (root.Position - pos).Magnitude <= radius then
			return true
		end
	end
	return false
end

-- where monsters come from: the open sides' rifts (every gate of the map when no run has set its sides)
local function gatePositions()
	local list = {}
	local runState = RS:FindFirstChild("RunState")
	for i in ipairs(runState and SideRules.OpenNames(runState) or {}) do
		local at = SideRules.SpotOf(runState, i)
		if at then table.insert(list, at) end
	end
	if #list > 0 then return list end
	local map = workspace:FindFirstChild("Map")
	local spawns = map and map:FindFirstChild("EnemySpawns")
	if spawns then
		for _, s in ipairs(spawns:GetChildren()) do
			if s:IsA("BasePart") then
				table.insert(list, s.Position)
			elseif s:IsA("Model") then
				table.insert(list, s:GetPivot().Position)
			end
		end
	end
	return list
end

local function canSweep(payload)
	local cfg = Fx.WaveCamera
	if not cfg.Enabled or player:GetAttribute("WaveCameraOn") == false or sweep then
		return false
	end
	if player:GetAttribute("Manning") ~= nil then
		return false -- manning a turret: first person stays put (ManningController)
	end
	local wave = tonumber(payload and payload.Wave) or 0
	if payload and payload.IsBoss and not cfg.OnBossWaves then
		return false
	end
	if wave < (cfg.FromWave or 1) or (wave % math.max(1, cfg.Every or 1)) ~= 0 then
		return false
	end
	local runState = RS:FindFirstChild("RunState")
	if runState and runState:GetAttribute("Mode") == "Lobby" and runState:GetAttribute("State") == "Idle" then
		return false
	end
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
		return false
	end
	if os.clock() - spawnedAt < (cfg.RespawnGrace or 0) then
		return false
	end
	if enemyNear(hrp.Position, cfg.SafeRadius or 0) or building() or menuOpen() then
		return false
	end
	return true
end

------------------------------------------------------------------ beacons
local function fxFolder()
	local f = workspace:FindFirstChild("ClientFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFx"
		f.Parent = workspace
	end
	return f
end

local function makeBeacons(gates)
	local cfg = Fx.WaveCamera
	local list = {}
	for _, pos in ipairs(gates) do
		local b = Instance.new("Part")
		b.Name = "WaveBeacon"
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		b.Shape = Enum.PartType.Cylinder
		b.Material = Enum.Material.Neon
		b.Color = cfg.BeaconColor
		b.Transparency = 1
		b.Size = Vector3.new(cfg.BeaconHeight, cfg.BeaconWidth, cfg.BeaconWidth)
		b.CFrame = CFrame.new(pos + Vector3.new(0, cfg.BeaconHeight / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		b.Parent = fxFolder()
		table.insert(list, b)
	end
	return list
end

------------------------------------------------------------------ sweep
local function finish()
	local s = sweep
	sweep = nil
	RunService:UnbindFromRenderStep("FxWaveCamera")
	if s then
		if s.InputConn then
			s.InputConn:Disconnect()
		end
		for _, b in ipairs(s.Beacons) do
			b:Destroy()
		end
		local cam = workspace.CurrentCamera
		if cam then
			cam.FieldOfView = s.Fov
			if cam.CameraType == Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Custom
			end
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end
end

-- Where the camera should end: the start view, moved with the character.
local function homeCF(s)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and s.HrpStart then
		return s.Start + (hrp.Position - s.HrpStart)
	end
	return s.Start
end

local function skip()
	local s = sweep
	if not s or s.Phase == "back" then
		return
	end
	local cam = workspace.CurrentCamera
	s.Phase = "back"
	s.BackFrom = cam and cam.CFrame or s.View
	s.BackFov = cam and cam.FieldOfView or s.Fov
	s.PhaseStart = os.clock()
	s.BackTime = Fx.WaveCamera.SkipBlend
end

local function step()
	local s = sweep
	local cam = workspace.CurrentCamera
	if not s or not cam then
		finish()
		return
	end
	local cfg = Fx.WaveCamera
	local now = os.clock()
	local el = now - s.PhaseStart
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if (not hum or hum.Health <= 0) and s.Phase ~= "back" then
		skip()
		el = 0
	end
	if s.Phase == "out" then
		local a = ease(el / cfg.OutTime)
		cam.CFrame = s.Start:Lerp(s.View, a)
		cam.FieldOfView = s.Fov + (cfg.Fov - s.Fov) * a
		for _, b in ipairs(s.Beacons) do
			b.Transparency = 1 - 0.65 * a
		end
		if el >= cfg.OutTime then
			s.Phase, s.PhaseStart = "hold", now
		end
	elseif s.Phase == "hold" then
		local a = math.clamp(el / cfg.HoldTime, 0, 1)
		local orbit = CFrame.new(s.Center) * CFrame.Angles(0, math.rad(cfg.OrbitDegrees) * a, 0) * CFrame.new(-s.Center)
		cam.CFrame = orbit * s.View
		cam.FieldOfView = cfg.Fov
		for _, b in ipairs(s.Beacons) do
			b.Transparency = 0.35 + 0.15 * math.sin(now * 10)
		end
		if el >= cfg.HoldTime then
			s.Phase, s.PhaseStart = "back", now
			s.BackFrom = cam.CFrame
			s.BackFov = cfg.Fov
			s.BackTime = cfg.BackTime
		end
	else
		local a = ease(el / s.BackTime)
		cam.CFrame = s.BackFrom:Lerp(homeCF(s), a)
		cam.FieldOfView = s.BackFov + (s.Fov - s.BackFov) * a
		for _, b in ipairs(s.Beacons) do
			b.Transparency = math.max(b.Transparency, 0.35 + 0.65 * a)
		end
		if el >= s.BackTime then
			cam.CFrame = homeCF(s)
			finish()
		end
	end
end

-- Starts the sweep for a WaveStart payload if allowed. Returns its length in seconds (0 = none).
function WaveCameraController.Begin(payload): number
	local ok, allowed = pcall(canSweep, payload)
	if not ok or not allowed then
		return 0
	end
	local gates = gatePositions()
	if #gates == 0 then
		return 0
	end
	local cfg = Fx.WaveCamera
	local cam = workspace.CurrentCamera
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

	-- centre of the map (the plaza if it is a model, else the origin: every map is built round it) and the rifts' radius
	local map = workspace:FindFirstChild("Map")
	local core = map and map:FindFirstChild("Plaza")
	local center = core and core:IsA("Model") and core:GetPivot().Position or Vector3.zero
	local radius = 60
	for _, g in ipairs(gates) do
		radius = math.max(radius, (Vector3.new(g.X, center.Y, g.Z) - center).Magnitude)
	end
	local focus = center
	if #gates == 1 then -- one side: from your base to its rift
		focus = center:Lerp(gates[1], 0.5)
		radius *= 0.75
	end

	-- view from the side the camera already faces, looking down at Pitch
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
	local dist = radius * cfg.DistanceFactor
	local pitch = math.rad(cfg.Pitch)
	local pos = focus - flat * (dist * math.cos(pitch)) + Vector3.new(0, dist * math.sin(pitch), 0)
	local view = CFrame.lookAt(pos, focus)

	sweep = {
		Start = cam.CFrame, View = view, Center = focus, Fov = cam.FieldOfView,
		HrpStart = hrp and hrp.Position, Phase = "out", PhaseStart = os.clock(),
		Beacons = makeBeacons(gates),
	}
	cam.CameraType = Enum.CameraType.Scriptable
	sweep.InputConn = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Touch
			or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2
			or (t.Name:sub(1, 7) == "Gamepad" and input.KeyCode ~= Enum.KeyCode.Thumbstick1 and input.KeyCode ~= Enum.KeyCode.Thumbstick2) then
			skip()
		end
	end)
	-- after the default camera and the shake so nothing else moves it
	RunService:BindToRenderStep("FxWaveCamera", Enum.RenderPriority.Camera.Value + 3, step)
	if cfg.Sound then
		local okA, audio = pcall(require, script.Parent:FindFirstChild("AudioController"))
		if okA and audio and audio.Play then
			pcall(audio.Play, cfg.Sound, { Volume = cfg.Volume or 1 })
		end
	end
	-- safety: never keep the camera longer than planned
	local total = cfg.OutTime + cfg.HoldTime + cfg.BackTime
	local mine = sweep
	task.delay(total + 1.5, function()
		if sweep == mine then
			finish()
		end
	end)
	return total
end

-- Ends a running sweep right away (e.g. game over).
function WaveCameraController.Cancel()
	if sweep then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CFrame = homeCF(sweep)
		end
		finish()
	end
end

function WaveCameraController:Start()
	if player:GetAttribute("WaveCameraOn") == nil then
		player:SetAttribute("WaveCameraOn", true)
	end
	player.CharacterAdded:Connect(function()
		spawnedAt = os.clock()
		WaveCameraController.Cancel()
	end)
	if player.Character then
		spawnedAt = os.clock() - 999 -- already spawned before this controller started
	end
	local runState = RS:WaitForChild("RunState")
	runState:GetAttributeChangedSignal("State"):Connect(function()
		local st = runState:GetAttribute("State")
		if st ~= "Wave" and st ~= "Intermission" then
			WaveCameraController.Cancel()
		end
	end)
end

return WaveCameraController
