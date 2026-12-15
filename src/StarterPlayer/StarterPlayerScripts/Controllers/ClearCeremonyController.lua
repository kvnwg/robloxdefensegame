-- ClearCeremonyController (Luxury pass 5): world clear ceremony at wave 100.
-- When RunState State becomes "Cleared": slow motion (HitStopController.SlowMo), the camera orbits the
-- map centre, fireworks burst over it, letterbox bars slide in and a "WORLD CLEARED" title card shows the world,
-- the Coins earned in the run (Remotes.WorldCleared from ProgressionService) and "<next world> unlocked!".
-- While it runs the LocalPlayer attribute CeremonyActive = true (GameOverController waits for it).
-- Tap anywhere to skip. Tunables: Data.Ceremony.Clear.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Ceremony = require(ReplicatedStorage.Shared.Data.Ceremony)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local ClearCeremonyController = {}

local player = Players.LocalPlayer
local rng = Random.new()
local lastInfo, lastInfoAt = nil, 0
local running = false
local orbitConn = nil

local function ceremonyGui()
	local pg = player:WaitForChild("PlayerGui")
	local gui = pg:FindFirstChild("CeremonyUI")
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "CeremonyUI"
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = pg
	end
	return gui
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function audio(name, opts, pos)
	local ok, A = pcall(require, script.Parent.AudioController)
	if not ok then return end
	if pos and A.PlayAt then
		pcall(A.PlayAt, name, pos, opts)
	elseif A.Play then
		pcall(A.Play, name, opts)
	end
end

local function corePosition() -- map centre (the plaza; there is no Core, D7)
	local map = workspace:FindFirstChild("Map")
	local core = map and map:FindFirstChild("Plaza")
	if core and core:IsA("Model") then return core:GetPivot().Position end
	if core and core:IsA("BasePart") then return core.Position end
	return Vector3.new(0, 5, 0)
end

local function fxFolder()
	local f = workspace:FindFirstChild("ClientFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFx"
		f.Parent = workspace
	end
	return f
end

---------------------------------------------------------------- fireworks
local function firework(origin, cfg)
	local color = cfg.FireworkColors[rng:NextInteger(1, #cfg.FireworkColors)]
	local spread = cfg.FireworkSpread or 60
	local start = origin + Vector3.new(rng:NextNumber(-spread, spread) * 0.5, 2, rng:NextNumber(-spread, spread) * 0.5)
	local h = cfg.FireworkHeight or { 45, 85 }
	local target = origin + Vector3.new(rng:NextNumber(-spread, spread), rng:NextNumber(h[1], h[2]), rng:NextNumber(-spread, spread))
	local rocket = Instance.new("Part")
	rocket.Name = "Firework"
	rocket.Shape = Enum.PartType.Ball
	rocket.Size = Vector3.new(1.2, 1.2, 1.2)
	rocket.Material = Enum.Material.Neon
	rocket.Color = color
	rocket.Anchored, rocket.CanCollide, rocket.CanQuery, rocket.CanTouch, rocket.CastShadow = true, false, false, false, false
	rocket.CFrame = CFrame.new(start)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.5, 0)
	a0.Parent = rocket
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.5, 0)
	a1.Parent = rocket
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.45
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Parent = rocket
	rocket.Parent = fxFolder()
	local flight = rng:NextNumber(0.7, 1.1)
	tween(rocket, flight, { CFrame = CFrame.new(target) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(flight, function()
		if not rocket.Parent then return end
		rocket.Transparency = 1
		local burst = Instance.new("Attachment")
		burst.Parent = rocket
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.6))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(1.1, 1.8)
		pe.Speed = NumberRange.new(28, 46)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 2.2
		pe.Acceleration = Vector3.new(0, -12, 0)
		pe.Rate = 0
		pe.Parent = burst
		pe:Emit(70)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 40
		light.Brightness = 6
		light.Parent = rocket
		tween(light, 0.8, { Brightness = 0 })
		audio("Explosion", { Volume = 0.45, Speed = rng:NextNumber(1.1, 1.5) }, target)
		Debris:AddItem(rocket, 2.5)
	end)
	Debris:AddItem(rocket, flight + 3)
end

---------------------------------------------------------------- title card
local function buildCard(gui, info, cfg)
	local holder = UIKit.new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, gui)
	local title = UIKit.label(holder, {
		Name = "Title", Text = "WORLD CLEARED!", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(0.9, 0.16), Max = 96, TextColor3 = UIKit.White, ZIndex = 6,
	})
	UIKit.new("UIGradient", {
		Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 170, 40)),
	}, title)
	local ts = UIKit.new("UIScale", { Scale = 2.4 }, title)
	title.TextTransparency = 1
	tween(ts, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(title, 0.25, { TextTransparency = 0 })

	local world = UIKit.label(holder, {
		Name = "World", Text = string.upper(tostring(info and info.WorldName or ReplicatedStorage.RunState:GetAttribute("WorldName") or "")),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.7, 0.07), Max = 44,
		TextColor3 = UIKit.Yellow, TextTransparency = 1, ZIndex = 6,
	})
	local cash = UIKit.label(holder, {
		Name = "Coins", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromScale(0.6, 0.065),
		Max = 40, TextColor3 = Color3.fromRGB(255, 214, 70), TextTransparency = 1, ZIndex = 6, -- Coins gold
	})
	local unlock = UIKit.label(holder, {
		Name = "Unlock", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.655), Size = UDim2.fromScale(0.8, 0.06),
		Max = 34, TextColor3 = Color3.fromRGB(140, 230, 255), TextTransparency = 1, ZIndex = 6,
	})
	task.delay(0.45, function()
		if not holder.Parent then return end
		tween(world, 0.3, { TextTransparency = 0 })
		audio("RevealBurstBig")
	end)
	task.delay(0.9, function()
		if not holder.Parent then return end
		local amount = info and tonumber(info.Coins or info.Cash) or 0
		if amount > 0 then
			tween(cash, 0.25, { TextTransparency = 0 })
			UIKit.tweenNumber(cash, 0, amount, function(v) return "+" .. NumberFormat.Short(math.floor(v)) .. " Coins" end, 1.2)
			audio("Coin")
		end
	end)
	task.delay(1.5, function()
		if not holder.Parent then return end
		if info and info.NextWorldName then
			unlock.Text = ("World %d: %s unlocked!"):format((tonumber(info.WorldOrder) or 0) + 1, tostring(info.NextWorldName))
		elseif info then
			unlock.Text = "You conquered every world!"
		end
		if unlock.Text ~= "" then
			tween(unlock, 0.3, { TextTransparency = 0 })
			local us = UIKit.new("UIScale", { Scale = 1.5 }, unlock)
			tween(us, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			audio("LevelUp")
		end
	end)
	return holder
end

---------------------------------------------------------------- sequence
local function play()
	local cfg = Ceremony.Clear
	if running or not cfg.Enabled then return end
	running = true
	player:SetAttribute("CeremonyActive", true)
	local skip = false

	local gui = ceremonyGui()
	gui.DisplayOrder = 60
	gui.IgnoreGuiInset = true
	gui.Enabled = true
	for _, c in ipairs(gui:GetChildren()) do c:Destroy() end
	local skipBtn = UIKit.new("TextButton", {
		Name = "Skip", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 1,
	}, gui)
	skipBtn.Activated:Connect(function() skip = true end)
	local top = UIKit.new("Frame", { Name = "BarTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), ZIndex = 4 }, gui)
	local bottom = UIKit.new("Frame", {
		Name = "BarBottom", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 4,
	}, gui)
	tween(top, 0.6, { Size = UDim2.fromScale(1, 0.11) })
	tween(bottom, 0.6, { Size = UDim2.fromScale(1, 0.11) })
	local hint = UIKit.label(bottom, {
		Text = "Tap to continue", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.4, 0.4),
		Max = 18, TextColor3 = UIKit.Muted, ZIndex = 5,
	})
	hint.TextTransparency = 0.3

	-- slow motion feel
	local okH, HitStop = pcall(require, script.Parent.HitStopController)
	if okH and HitStop.SlowMo then pcall(HitStop.SlowMo, cfg.SlowScale or 0.35, cfg.SlowSeconds or 3) end

	-- camera orbit around the map centre
	local camera = workspace.CurrentCamera
	local oldType, oldSubject = camera.CameraType, camera.CameraSubject
	local center = corePosition()
	local startAngle = math.atan2(camera.CFrame.Position.Z - center.Z, camera.CFrame.Position.X - center.X)
	camera.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local total = cfg.Seconds or 9
	if orbitConn then orbitConn:Disconnect() end
	orbitConn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / total, 0, 1)
		local ease = 1 - (1 - k) ^ 2
		local a = startAngle + math.rad(cfg.OrbitDegrees or 220) * ease
		local r = (cfg.OrbitRadius or 70) * (1.25 - 0.25 * ease)
		local pos = center + Vector3.new(math.cos(a) * r, (cfg.OrbitHeight or 34) * (1 - 0.3 * ease), math.sin(a) * r)
		camera.CFrame = CFrame.lookAt(pos, center + Vector3.new(0, 18, 0))
	end)

	-- fireworks over the map centre
	task.spawn(function()
		local n = cfg.FireworkCount or 18
		for i = 1, n do
			if skip or not running then break end
			firework(center, cfg)
			if i % 4 == 0 then firework(center, cfg) end
			task.wait(rng:NextNumber(0.2, 0.5))
		end
	end)

	-- title card, with the Coins total if the server's message arrived (wait a little for it)
	task.wait(cfg.CardDelay or 1.6)
	local waited = 0
	while not skip and (not lastInfo or os.clock() - lastInfoAt > 30) and waited < (cfg.CashWait or 2.5) do
		waited += task.wait(0.1)
	end
	local info = (lastInfo and os.clock() - lastInfoAt < 30) and lastInfo or nil
	if not skip then buildCard(gui, info, cfg) end

	while not skip and os.clock() - t0 < total do
		task.wait(0.1)
		if ReplicatedStorage.RunState:GetAttribute("State") ~= "Cleared" then break end
	end

	-- restore
	if orbitConn then orbitConn:Disconnect() orbitConn = nil end
	camera.CameraType = oldType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or oldType
	if oldSubject and oldSubject.Parent then camera.CameraSubject = oldSubject end
	for _, obj in ipairs(gui:GetDescendants()) do
		if obj:IsA("TextLabel") then tween(obj, 0.3, { TextTransparency = 1 }) end
	end
	tween(top, 0.35, { Size = UDim2.fromScale(1, 0) })
	tween(bottom, 0.35, { Size = UDim2.fromScale(1, 0) })
	task.wait(0.35)
	gui.Enabled = false
	for _, c in ipairs(gui:GetChildren()) do c:Destroy() end
	running = false
	player:SetAttribute("CeremonyActive", false)
end

function ClearCeremonyController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("WorldCleared").OnClientEvent:Connect(function(info)
		if type(info) == "table" then
			lastInfo, lastInfoAt = info, os.clock()
		end
	end)
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local last = runState:GetAttribute("State")
	runState:GetAttributeChangedSignal("State"):Connect(function()
		local st = runState:GetAttribute("State")
		if st == "Cleared" and last ~= "Cleared" then
			task.spawn(function()
				local ok, err = pcall(play)
				if not ok then
					warn("[ClearCeremony] " .. tostring(err))
					if orbitConn then orbitConn:Disconnect() orbitConn = nil end
					local g = player.PlayerGui:FindFirstChild("CeremonyUI")
					if g then g.Enabled = false end
					running = false
					player:SetAttribute("CeremonyActive", false)
					local cam = workspace.CurrentCamera
					if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
				end
			end)
		end
		last = st
	end)
end

return ClearCeremonyController
