-- HitStopController: client-only hit-stop for boss hits, big kills and boss deaths (Data.Fx.HitStop).
-- The server is never paused. For a few dozen milliseconds local visuals slow to Kinds.<k>.Scale:
--   * HitStopController.Clock() is a visual clock that runs slow during a hit-stop. EnemyAnimController,
--     FxController and PolishFxController animate from it (TimeScale() gives the current rate).
--   * the camera frame is held for Hold seconds, then a small FOV zoom punch and a camera shake,
--   * the hit enemy flashes white (Highlight), or a white burst ball pops where a killed enemy stood,
--   * boss deaths also get a short white screen flash.
-- Triggers: Remotes.DamageFx batches (flags = kind + 8 big hit + 16 boss): boss hit batches worth at
-- least BossHitFraction of the boss max health, big-hit numbers that match an enemy death (big kill);
-- workspace.Enemies removals of a boss with Health 0 (boss death). Rate limited by MinGap and per-kind
-- Gap; skipped during the wave camera sweep. Player attribute "HitStopOn" = false turns it off.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(RS.Shared.Data.Fx)
local CameraShake = require(script.Parent.CameraShakeController)

local HitStopController = {}

local player = Players.LocalPlayer
local lost = 0        -- visual seconds lost to finished hit-stops
local active = nil    -- { Start, Dur, Scale }
local lastAny = 0
local lastKind = {}

------------------------------------------------------------------ visual clock
function HitStopController.Clock(): number
	local now = os.clock()
	if active then
		local el = math.min(now - active.Start, active.Dur)
		return now - lost - el * (1 - active.Scale)
	end
	return now - lost
end

function HitStopController.TimeScale(): number
	if active and os.clock() - active.Start < active.Dur then
		return active.Scale
	end
	return 1
end

function HitStopController.IsActive(): boolean
	return active ~= nil
end

local function finish(now)
	if active then
		local el = math.min(now - active.Start, active.Dur)
		lost += el * (1 - active.Scale)
		active = nil
	end
end

------------------------------------------------------------------ helpers
local fxFolder
local function folder()
	if not fxFolder or not fxFolder.Parent then
		fxFolder = workspace:FindFirstChild("ClientFx")
		if not fxFolder then
			fxFolder = Instance.new("Folder")
			fxFolder.Name = "ClientFx"
			fxFolder.Parent = workspace
		end
	end
	return fxFolder
end

local waveCam
local function sweeping()
	if waveCam == nil then
		local ok, m = pcall(require, script.Parent:FindFirstChild("WaveCameraController"))
		waveCam = ok and m or false
	end
	return waveCam and waveCam.IsActive and waveCam.IsActive() or false
end

local audio
local function playSound(name, volume)
	if not name then
		return
	end
	if audio == nil then
		local ok, m = pcall(require, script.Parent:FindFirstChild("AudioController"))
		audio = ok and m or false
	end
	if audio and audio.Play then
		pcall(audio.Play, name, { Volume = volume or 1 })
	end
end

-- White flash on a live model (one Highlight, faded out per frame).
local flashes = {} -- { Obj, Start, Dur, Kind = "hl" | "ball" | "screen", ... }
local function flashModel(model, dur)
	if not model or not model.Parent or dur <= 0 then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HitStopFlash"
	hl.FillColor = Fx.HitStop.FlashColor
	hl.OutlineColor = Fx.HitStop.FlashColor
	hl.FillTransparency = 0.05
	hl.OutlineTransparency = 0.3
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = model
	table.insert(flashes, { Obj = hl, Start = os.clock(), Dur = dur, Kind = "hl" })
end

local function burst(pos, size, dur)
	if dur <= 0 then
		return
	end
	local b = Instance.new("Part")
	b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
	b.Shape = Enum.PartType.Ball
	b.Material = Enum.Material.Neon
	b.Color = Fx.HitStop.BurstColor
	b.Size = Vector3.one * size * 0.5
	b.CFrame = CFrame.new(pos)
	b.Parent = folder()
	table.insert(flashes, { Obj = b, Start = os.clock(), Dur = dur * 1.6, Kind = "ball", Size = size, Pos = pos })
end

local screenFrame
local function screenFlash(dur)
	if not dur or dur <= 0 then
		return
	end
	if not screenFrame or not screenFrame.Parent then
		local pg = player:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "FxHitStop"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 7
		gui.Parent = pg
		screenFrame = Instance.new("Frame")
		screenFrame.Size = UDim2.fromScale(1, 1)
		screenFrame.BackgroundColor3 = Fx.HitStop.FlashColor
		screenFrame.BackgroundTransparency = 1
		screenFrame.BorderSizePixel = 0
		screenFrame.Active = false
		screenFrame.Parent = gui
	end
	table.insert(flashes, { Obj = screenFrame, Start = os.clock(), Dur = dur, Kind = "screen" })
end

------------------------------------------------------------------ camera hold + zoom punch
local cam = { Until = 0, Held = nil, PunchStart = 0, PunchTime = 0, Zoom = 0, BaseFov = nil, Bound = false }

local function camStep()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	if not camera then
		return
	end
	if now < cam.Until then
		if cam.Held then
			camera.CFrame = cam.Held
		else
			cam.Held = camera.CFrame
		end
	else
		cam.Held = nil
	end
	local pt = now - cam.PunchStart
	if cam.BaseFov and pt < cam.PunchTime then
		local a = pt / cam.PunchTime
		local k = a < 0.2 and (a / 0.2) or (1 - (a - 0.2) / 0.8) ^ 2
		camera.FieldOfView = cam.BaseFov - cam.Zoom * k
	elseif cam.BaseFov then
		camera.FieldOfView = cam.BaseFov
		cam.BaseFov = nil
	end
	if now >= cam.Until and not cam.BaseFov then
		RunService:UnbindFromRenderStep("FxHitStopCam")
		cam.Bound = false
	end
end

local function cameraPunch(hold, zoom, zoomTime)
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local now = os.clock()
	cam.Until = math.max(cam.Until, now + (hold or 0))
	if zoom and zoom > 0 and zoomTime and zoomTime > 0 then
		if not cam.BaseFov then
			cam.BaseFov = camera.FieldOfView
		end
		cam.PunchStart, cam.PunchTime, cam.Zoom = now, zoomTime, zoom
	end
	if not cam.Bound then
		cam.Bound = true
		-- after the default camera (Camera) and the shake (Camera + 1)
		RunService:BindToRenderStep("FxHitStopCam", Enum.RenderPriority.Camera.Value + 2, camStep)
	end
end

-- Long gentle slow motion (world clear ceremony): visuals run at `scale` for `seconds`, no camera
-- hold, flash or sound. Replaces a running hit-stop.
function HitStopController.SlowMo(scale: number, seconds: number)
	local now = os.clock()
	finish(now)
	active = { Start = now, Dur = math.max(0, seconds or 1), Scale = math.clamp(scale or 0.4, 0.02, 1) }
end

------------------------------------------------------------------ trigger
local function enabled()
	return player:GetAttribute("HitStopOn") ~= false
end

-- kind = "BossHit" | "BigKill" | "BossDeath"; pos = world position; model = enemy to flash (optional)
function HitStopController.Trigger(kind: string, pos: Vector3?, model: Instance?)
	local cfg = Fx.HitStop.Kinds[kind]
	if not cfg or not enabled() or sweeping() then
		return false
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return false
	end
	if typeof(pos) == "Vector3" and (camera.CFrame.Position - pos).Magnitude > (cfg.MaxDistance or 120) then
		return false
	end
	local now = os.clock()
	local important = kind == "BossDeath"
	if not important then
		if now - lastAny < Fx.HitStop.MinGap or now - (lastKind[kind] or 0) < (cfg.Gap or 0) then
			return false
		end
	end
	lastAny, lastKind[kind] = now, now

	finish(now)
	active = { Start = now, Dur = cfg.Duration or 0.06, Scale = cfg.Scale or 0.05 }
	cameraPunch(cfg.Hold, cfg.Zoom, cfg.ZoomTime)
	if model and model.Parent then
		flashModel(model, cfg.Flash or 0)
	elseif typeof(pos) == "Vector3" then
		burst(pos, kind == "BossDeath" and 14 or 5, cfg.Flash or 0)
	end
	screenFlash(cfg.ScreenFlash)
	if (cfg.Shake or 0) > 0 then
		local delay = cfg.Hold or 0
		task.delay(delay, function()
			CameraShake.Shake(cfg.Shake, cfg.ShakeTime or 0.2)
		end)
	end
	playSound(cfg.Sound, cfg.Volume)
	return true
end

------------------------------------------------------------------ detection
local recentBig = {}    -- { Pos, Time }
local recentDeaths = {} -- { Pos, Time }

local function prune(list, now)
	local maxAge = Fx.HitStop.KillMatchTime
	for i = #list, 1, -1 do
		if now - list[i].Time > maxAge then
			table.remove(list, i)
		end
	end
end

local function matchIn(list, pos)
	local d = Fx.HitStop.KillMatchDistance
	for i, e in ipairs(list) do
		local off = e.Pos - pos
		if Vector3.new(off.X, 0, off.Z).Magnitude <= d then
			table.remove(list, i)
			return e
		end
	end
	return nil
end

local function findBoss()
	local f = workspace:FindFirstChild("Enemies")
	if not f then
		return nil
	end
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("IsBoss") then
			return m
		end
	end
	return nil
end

local function onDamageBatch(batch)
	if type(batch) ~= "table" then
		return
	end
	local runState = RS:FindFirstChild("RunState")
	local now = os.clock()
	prune(recentBig, now)
	prune(recentDeaths, now)
	for _, e in ipairs(batch) do
		local pos, amount, flags = e[1], e[2], tonumber(e[3]) or 4
		if typeof(pos) == "Vector3" and type(amount) == "number" and amount > 0 then
			local big = (flags % 16) >= 8
			local boss = math.floor(flags / 16) % 2 == 1
			if boss then
				local max = runState and tonumber(runState:GetAttribute("BossMaxHealth")) or 0
				if max > 0 and amount >= max * Fx.HitStop.BossHitFraction then
					HitStopController.Trigger("BossHit", pos, findBoss())
				end
			elseif big then
				local death = matchIn(recentDeaths, pos)
				if death then
					HitStopController.Trigger("BigKill", death.Pos)
				else
					table.insert(recentBig, { Pos = pos, Time = now })
				end
			end
		end
	end
end

local function onEnemyRemoved(model)
	if not model:IsA("Model") then
		return
	end
	local h = model:GetAttribute("Health")
	if type(h) ~= "number" or h > 0 then
		return -- streamed out, reached the Core or the run was cleared: not a kill
	end
	local root = model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		return
	end
	local pos = root.Position
	if model:GetAttribute("IsBoss") then
		HitStopController.Trigger("BossDeath", pos)
		return
	end
	local now = os.clock()
	prune(recentBig, now)
	prune(recentDeaths, now)
	if matchIn(recentBig, pos) then
		HitStopController.Trigger("BigKill", pos)
	else
		table.insert(recentDeaths, { Pos = pos, Time = now })
		if #recentDeaths > 40 then
			table.remove(recentDeaths, 1)
		end
	end
end

------------------------------------------------------------------ start
function HitStopController:Start()
	if player:GetAttribute("HitStopOn") == nil then
		player:SetAttribute("HitStopOn", true)
	end
	local remotes = RS:WaitForChild("Remotes")
	task.spawn(function()
		local dmg = remotes:WaitForChild("DamageFx", 60)
		if dmg then
			dmg.OnClientEvent:Connect(onDamageBatch)
		end
	end)
	task.spawn(function()
		local f = workspace:WaitForChild("Enemies", math.huge)
		f.ChildRemoved:Connect(onEnemyRemoved)
	end)

	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if active and now - active.Start >= active.Dur then
			finish(now)
		end
		for i = #flashes, 1, -1 do
			local f = flashes[i]
			local a = (now - f.Start) / f.Dur
			if a >= 1 or not f.Obj.Parent then
				table.remove(flashes, i)
				if f.Kind == "screen" then
					f.Obj.BackgroundTransparency = 1
				else
					f.Obj:Destroy()
				end
			elseif f.Kind == "hl" then
				f.Obj.FillTransparency = 0.05 + 0.95 * a
				f.Obj.OutlineTransparency = 0.3 + 0.7 * a
			elseif f.Kind == "ball" then
				local s = f.Size * (0.5 + 0.9 * (1 - (1 - a) ^ 3))
				f.Obj.Size = Vector3.one * s
				f.Obj.Transparency = a * a
				f.Obj.CFrame = CFrame.new(f.Pos)
			elseif f.Kind == "screen" then
				f.Obj.BackgroundTransparency = 1 - 0.75 * (1 - a) ^ 2
			end
		end
	end)
end

return HitStopController
