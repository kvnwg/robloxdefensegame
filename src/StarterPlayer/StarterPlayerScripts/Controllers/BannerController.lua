local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

-- BannerController: on-screen announcements from Remotes.Announce.
--  * WaveStart: big animated "WAVE 12" panel that slams in and fades (boss waves red).
--  * BossSpawn: screen darkens, the boss name panel slides in, camera shake.
--  * Weather / Night / revive messages: the text label in StarterGui.Banner.
-- Tunables in Shared.Data.Fx (WaveBanner, Boss).
local Fx = require(ReplicatedStorage.Shared.Data.Fx)
local CameraShake = require(script.Parent.CameraShakeController)

local BannerController = {}

local YELLOW = Color3.fromRGB(255, 214, 90)
local RED = Color3.fromRGB(255, 80, 80)
local FONT = Enum.Font.FredokaOne

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function text(parent, props)
	local l = make("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.1, TextStrokeColor3 = Color3.fromRGB(20, 14, 40),
	}, parent)
	for k, v in pairs(props) do
		l[k] = v
	end
	return l
end

-- Own ScreenGui for the animated banners (deep navy panels, UICorner + UIStroke, bright accents).
local fxGui
local function getFxGui()
	if fxGui and fxGui.Parent then
		return fxGui
	end
	fxGui = make("ScreenGui", {
		Name = "FxBanner", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	return fxGui
end

local function viewScale()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(v.X / 1000, v.Y / 600), 0.6, 1.4)
end

local waveToken = 0
local function waveBanner(wave, isBoss)
	local c = Fx.WaveBanner
	waveToken += 1
	local my = waveToken
	local gui = getFxGui()
	local old = gui:FindFirstChild("WaveBanner")
	if old then
		old:Destroy()
	end
	local accent = isBoss and c.BossColor or c.Color
	local group = make("CanvasGroup", {
		Name = "WaveBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.26, 0),
		Size = UDim2.fromOffset(420, 128), BackgroundTransparency = 1, GroupTransparency = 1,
	}, gui)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -12),
		BackgroundColor3 = c.Panel, BorderSizePixel = 0,
	}, group)
	make("UICorner", { CornerRadius = UDim.new(0, 22) }, panel)
	make("UIStroke", { Thickness = 5, Color = accent, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(c.Panel:Lerp(isBoss and c.BossColor or c.Accent, 0.35), c.Panel),
	}, panel)
	-- accent stripe under the text
	local stripe = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.6, 0, 0, 5),
		BackgroundColor3 = accent, BorderSizePixel = 0,
	}, panel)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, stripe)
	text(panel, {
		Text = isBoss and "BOSS WAVE" or "GET READY", TextColor3 = isBoss and c.BossColor or c.Accent:Lerp(Color3.new(1, 1, 1), 0.4),
		Position = UDim2.new(0, 16, 0, 8), Size = UDim2.new(1, -32, 0, 24),
	})
	text(panel, {
		Text = "WAVE " .. tostring(wave), TextColor3 = accent,
		Position = UDim2.new(0, 16, 0, 30), Size = UDim2.new(1, -32, 0, 66),
	})
	local sc = make("UIScale", { Scale = c.SlamFrom * viewScale() }, group)
	local base = viewScale()
	TweenService:Create(sc, TweenInfo.new(c.SlamTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base }):Play()
	TweenService:Create(group, TweenInfo.new(c.SlamTime * 0.8), { GroupTransparency = 0 }):Play()
	task.spawn(function()
		task.wait(c.SlamTime)
		if my ~= waveToken then return end
		if isBoss then
			CameraShake.Shake(0.3, 0.25)
		end
		-- impact wobble
		sc.Scale = base * 0.92
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
		for _ = 1, 6 do
			if my ~= waveToken or not group.Parent then return end
			group.Position = UDim2.new(0.5, math.random(-6, 6), 0.26, math.random(-4, 4))
			task.wait(0.03)
		end
		group.Position = UDim2.new(0.5, 0, 0.26, 0)
		task.wait(c.Hold)
		if my ~= waveToken or not group.Parent then return end
		TweenService:Create(sc, TweenInfo.new(c.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base * 1.15 }):Play()
		local t = TweenService:Create(group, TweenInfo.new(c.FadeTime), { GroupTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		group:Destroy()
	end)
end

local bossToken = 0
local function bossEntrance(name)
	local c = Fx.Boss
	local wb = Fx.WaveBanner
	bossToken += 1
	local my = bossToken
	local gui = getFxGui()
	for _, n in ipairs({ "BossDarken", "BossBanner" }) do
		local old = gui:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	local dark = make("Frame", {
		Name = "BossDarken", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = 0,
	}, gui)
	local holder = make("Frame", {
		Name = "BossBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.6, 0, 0.45, 0),
		Size = UDim2.fromOffset(560, 120), BackgroundColor3 = wb.Panel, BorderSizePixel = 0, ZIndex = 2,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 20) }, holder)
	make("UIStroke", { Thickness = 5, Color = wb.BossColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, holder)
	make("UIGradient", { Color = ColorSequence.new(wb.Panel:Lerp(wb.BossColor, 0.45), wb.Panel), Rotation = 0 }, holder)
	make("UIScale", { Scale = viewScale() }, holder)
	local skull = text(holder, {
		Text = "☠", TextColor3 = wb.BossColor, Position = UDim2.new(0, 14, 0, 14), Size = UDim2.new(0, 92, 0, 92), ZIndex = 3,
	})
	text(holder, {
		Text = "A BOSS APPROACHES", TextColor3 = wb.BossColor, Position = UDim2.new(0, 118, 0, 12),
		Size = UDim2.new(1, -134, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	})
	text(holder, {
		Text = string.upper(tostring(name or "BOSS")), Position = UDim2.new(0, 118, 0, 42),
		Size = UDim2.new(1, -134, 0, 62), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	})
	TweenService:Create(dark, TweenInfo.new(c.DarkenTime), { BackgroundTransparency = 1 - c.Darken }):Play()
	TweenService:Create(holder, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.45, 0) }):Play()
	CameraShake.Shake(c.EntranceShake, c.EntranceShakeTime)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < c.Hold do
			if my ~= bossToken or not skull.Parent then return end
			skull.Rotation = math.sin((os.clock() - t0) * 12) * 8
			task.wait()
		end
		if my ~= bossToken then return end
		TweenService:Create(holder, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1.6, 0, 0.45, 0) }):Play()
		local t = TweenService:Create(dark, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		if my == bossToken then
			holder:Destroy()
			dark:Destroy()
		end
	end)
end

function BannerController:Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Banner")
	local label = gui:WaitForChild("Text")
	local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce")
	local basePos = label.Position
	local token = 0

	local function show(text, color, shake)
		token += 1
		local my = token
		label.Text = text
		label.TextColor3 = color
		label.Visible = true
		label.TextTransparency = 1
		label.Position = basePos + UDim2.new(0, 0, 0, -30)
		TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextTransparency = 0,
			Position = basePos,
		}):Play()
		task.spawn(function()
			if shake then
				task.wait(0.35)
				for _ = 1, 8 do
					if my ~= token then return end
					label.Position = basePos + UDim2.new(0, math.random(-8, 8), 0, math.random(-6, 6))
					task.wait(0.04)
				end
				label.Position = basePos
				task.wait(1.6)
			else
				task.wait(1.95)
			end
			if my ~= token then return end
			local t = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, Position = basePos + UDim2.new(0, 0, 0, -20) })
			t:Play()
			t.Completed:Wait()
			if my == token then
				label.Visible = false
				label.Position = basePos
			end
		end)
	end

	announce.OnClientEvent:Connect(function(kind, payload)
		payload = payload or {}
		if kind == "WaveStart" then
			local ok, err = pcall(waveBanner, payload.Wave, payload.IsBoss == true)
			if not ok then
				warn("[BannerController] " .. tostring(err))
				show("Wave " .. tostring(payload.Wave), payload.IsBoss and RED or YELLOW, payload.IsBoss == true)
			end
		elseif kind == "BossSpawn" then
			local ok, err = pcall(bossEntrance, payload.BossName)
			if not ok then
				warn("[BannerController] " .. tostring(err))
			end
		elseif kind == "Weather" then
			local WEATHER_TEXT = {
				Sandstorm = { "SANDSTORM! Turret range reduced", Color3.fromRGB(240, 200, 120) },
				Blizzard = { "BLIZZARD! Get inside a room to stay warm", Color3.fromRGB(200, 230, 255) },
				PoisonFog = { "POISON FOG! Take shelter", Color3.fromRGB(160, 230, 110) },
				Eruption = { "ERUPTION! Lava rocks incoming", Color3.fromRGB(255, 120, 60) },
				Tide = { "HIGH TIDE! Low ground floods", Color3.fromRGB(110, 190, 255) },
				Wind = { "WIND GUST!", Color3.fromRGB(220, 235, 255) },
				Meteors = { "METEOR SHOWER!", Color3.fromRGB(255, 160, 90) },
			}
			local w = WEATHER_TEXT[payload.Name]
			if w then show(payload.Text or w[1], w[2], true) end
		elseif kind == "CoreRevive" then
			show("SECOND WIND! The Core is restored", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Revived" then
			show("REVIVED by " .. tostring(payload.By or "a player") .. "!", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Night" then
			if payload.IsNight then
				show("Night falls... enemies grow stronger", Color3.fromRGB(150, 170, 255), false)
			else
				show("Day breaks", Color3.fromRGB(255, 240, 150), false)
			end
		end
	end)
end

return BannerController
