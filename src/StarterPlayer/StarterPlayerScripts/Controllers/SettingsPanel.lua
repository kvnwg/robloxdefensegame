-- SettingsPanel (reference pass): the Settings window, opened by the HUD's gear button.
-- Grey header with a gear and "Settings", red square X; dark rows with a label left and a control right:
--   * Performance  (pill toggle, client-only: sets the LOCAL player attribute LowFx; effect controllers can
--                   read it to spawn fewer particles. Not saved.)
--   * Music (N%) / Sound effects (N%)  (yellow sliders -> AudioController.SetVolume, saved by AudioController
--                   through SettingsRequest MusicVolume / SfxVolume)
--   * Camera shake / Wave camera / Hit-stop  (toggles, player attributes CameraShakeOn / WaveCameraOn /
--                   HitStopOn, nil = on, saved via SettingsRequest)
--   * Skip reveals below  (value box cycling GameConfig.Reveal.SkipOptions, SettingsRequest SkipRevealBelow)
--   * Photo mode  (OPEN -> PhotoModeController.Open)
-- Look: Data.UI.Settings. Build(gui) -> { Frame, Refresh } (ProgressMenuController toggles Frame.Visible).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local SettingsPanel = {}
local C = UIData.Settings
local BLACK = Color3.new(0, 0, 0)

local function audio()
	local ok, mod = pcall(require, script.Parent.AudioController)
	return ok and mod or nil
end

local function getVolume(kind)
	local a = audio()
	if a and type(a.GetVolume) == "function" then
		local ok, v = pcall(a.GetVolume, kind)
		if ok and tonumber(v) then return math.clamp(tonumber(v), 0, 1) end
	end
	return 1
end

local function setVolume(kind, v)
	local a = audio()
	if a and type(a.SetVolume) == "function" then pcall(a.SetVolume, kind, v) end
end

local function settingsRemote()
	local R = ReplicatedStorage:FindFirstChild("Remotes")
	return R and R:FindFirstChild("SettingsRequest")
end

local function blackStroke(label, t)
	local st = label:FindFirstChild("TextStroke")
	if st then st.Color = BLACK; st.Thickness = t or 2 end
	return label
end

function SettingsPanel.Build(gui)
	-- the Settings panel replaces the old bottom-right MUSIC / SFX toggles
	task.defer(function()
		local a = audio()
		if a and a.SetToggleButtonsVisible then pcall(a.SetToggleButtonsVisible, false) end
	end)
	local player = Players.LocalPlayer
	local W, H, HH = C.Width, C.Height, C.HeaderHeight

	local outer = UIKit.new("Frame", {
		Name = "Settings", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, ZIndex = 2,
	}, gui)
	local fit = UIKit.new("UIScale", { Name = "FitScale" }, outer)
	local function refit()
		local vp = gui.AbsoluteSize
		if vp.X < 10 then vp = workspace.CurrentCamera.ViewportSize end
		fit.Scale = math.min(1, (vp.X * 0.92) / W, (vp.Y * 0.9) / H)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()

	local win = UIKit.new("Frame", {
		Name = "Window", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.PanelColor, BorderSizePixel = 0, ZIndex = 2, Active = true,
	}, outer)
	UIKit.corner(win, UIKit.T.Radius.L)
	UIKit.stroke(win, UIKit.T.Stroke.Outline, UIKit.T.Color.Ink)
	UIKit.shadow(win, 6, 14)
	outer:GetPropertyChangedSignal("Visible"):Connect(function()
		if outer.Visible then UIKit.popIn(win) end
	end)

	-- header
	local bar = UIKit.new("Frame", {
		Name = "Header", BackgroundColor3 = C.HeaderColor, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HH), ZIndex = 3,
	}, win)
	bar.BackgroundTransparency = 1
	UIKit.new("Frame", {
		Name = "Divider", BackgroundColor3 = UIKit.T.Color.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, 1), ZIndex = 3,
	}, bar)
	local well = UIKit.new("Frame", {
		Name = "IconWell", BackgroundColor3 = UIKit.T.Color.Raised, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(HH - 14, HH - 14), ZIndex = 4,
	}, bar)
	UIKit.corner(well, UIKit.T.Radius.S)
	UIKit.icon(well, "Settings", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74), ZIndex = 5,
	})
	UIKit.label(bar, {
		Name = "Title", Text = "SETTINGS", Position = UDim2.fromOffset(HH + 4, 12), Size = UDim2.new(1, -HH * 2 - 10, 1, -24),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 22, NoStroke = true, ZIndex = 4,
	})
	local close = UIKit.new("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(UIKit.T.Touch, UIKit.T.Touch),
		BackgroundColor3 = UIKit.T.Color.Raised, BackgroundTransparency = 1, Text = "X", FontFace = UIKit.Fonts.Display, TextSize = 20,
		TextColor3 = UIKit.T.Color.TextDim, AutoButtonColor = false, ZIndex = 5,
	}, bar)
	UIKit.corner(close, UIKit.T.Radius.M)
	close.MouseEnter:Connect(function() close.BackgroundTransparency = 0; close.TextColor3 = UIKit.T.Color.Red end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = UIKit.T.Color.TextDim end)
	UIKit.pressFx(close)
	local function hide()
		local done = false
		local function fin()
			if done then return end
			done = true
			outer.Visible = false
		end
		UIKit.popOut(win, fin)
		task.delay(0.2, fin)
	end
	close.Activated:Connect(hide)

	-- body
	local body = UIKit.new("ScrollingFrame", {
		Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, HH + 8),
		Size = UDim2.new(1, -16, 1, -HH - 16), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = UIKit.T.Color.Line, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
	}, win)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, C.RowGap), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 8) }, body)

	local function row(order, title, tip)
		local r = UIKit.new("Frame", {
			Name = "Row" .. order, BackgroundColor3 = C.RowColor, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, C.RowHeight),
			LayoutOrder = order, ZIndex = 3,
		}, body)
		UIKit.corner(r, UIKit.T.Radius.M)
		UIKit.stroke(r, 1, UIKit.T.Color.Line)
		local l = UIKit.label(r, {
			Name = "Label", Text = title, Position = UDim2.fromOffset(14, 16), Size = UDim2.new(0.55, -14, 1, -32),
			TextXAlignment = Enum.TextXAlignment.Left, Max = 17, NoStroke = true, ZIndex = 4,
		})
		if tip then UIKit.tooltip(l, tip) end
		return r, l
	end

	-- pill toggle: dark track, coloured half-pill slides right (ON, green) / left (OFF, red)
	local refreshers = {}
	local function toggle(order, title, tip, get, set)
		local r = row(order, title, tip)
		local track = UIKit.new("TextButton", {
			Name = "Toggle", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(C.ToggleWidth, C.ToggleHeight), BackgroundColor3 = UIKit.T.Color.Well, ZIndex = 4,
		}, r)
		UIKit.corner(track, UIKit.T.Radius.M)
		UIKit.stroke(track, 1, UIKit.T.Color.Line)
		-- bigger invisible hit area (44 px)
		UIKit.new("UISizeConstraint", { MinSize = Vector2.new(C.ToggleWidth, C.ToggleHeight) }, track)
		local knob = UIKit.new("Frame", {
			Name = "Knob", Size = UDim2.new(0.55, 0, 1, 0), BackgroundColor3 = C.OnColor, BorderSizePixel = 0, ZIndex = 5,
		}, track)
		UIKit.corner(knob, UIKit.T.Radius.M)
		UIKit.stroke(knob, 2, UIKit.T.Color.Ink)
		local kl = UIKit.label(knob, {
			Name = "Text", Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 1, -20), Max = 15, ZIndex = 6, Text = "ON", NoStroke = true,
		})
		local function show(instant)
			local on = get()
			kl.Text = on and "ON" or "OFF"
			knob.BackgroundColor3 = on and C.OnColor or C.OffColor
			kl.TextColor3 = on and UIKit.T.Color.Ink or UIKit.T.Color.TextDim
			local pos = on and UDim2.fromScale(0.45, 0) or UDim2.fromScale(0, 0)
			if instant then
				knob.Position = pos
			else
				TweenService:Create(knob, TweenInfo.new(C.SlideSeconds, Enum.EasingStyle.Quad), { Position = pos }):Play()
			end
		end
		track.Activated:Connect(function()
			set(not get())
			show(false)
			local a = audio()
			if a and a.Play then pcall(a.Play, "Click") end
		end)
		table.insert(refreshers, function() show(true) end)
		show(true)
		return show
	end

	-- yellow slider: "Music (70%)" label + track on the right half
	local function slider(order, title, kind)
		local r, label = row(order, title)
		local hit = UIKit.new("TextButton", {
			Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.46, 0, 0, 44), ZIndex = 4,
		}, r)
		local track = UIKit.new("Frame", {
			Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(1, -24, 0, 8),
			BackgroundColor3 = UIKit.T.Color.Well, BorderSizePixel = 0, ZIndex = 4,
		}, hit)
		UIKit.corner(track, 4)
		local fillBar = UIKit.new("Frame", {
			Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.SliderColor, BorderSizePixel = 0, ZIndex = 5,
		}, track)
		UIKit.corner(fillBar, 4)
		local knob = UIKit.new("Frame", {
			Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = UIKit.T.Color.Text, BorderSizePixel = 0, ZIndex = 6,
		}, track)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
		UIKit.stroke(knob, 2, UIKit.T.Color.Ink)
		local function show(v)
			fillBar.Size = UDim2.fromScale(v, 1)
			fillBar.Visible = v > 0.001
			knob.Position = UDim2.fromScale(v, 0.5)
			label.Text = title .. " (" .. math.floor(v * 100 + 0.5) .. "%)"
		end
		local dragging = nil
		local function setFromX(x)
			local v = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
			v = math.floor(v * 20 + 0.5) / 20 -- 5 % steps
			show(v)
			setVolume(kind, v)
		end
		hit.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				dragging = input
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if not dragging then return end
			local t = input.UserInputType
			if (t == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)
				or (t == Enum.UserInputType.Touch and input == dragging) then
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1) then
				dragging = nil
			end
		end)
		-- gamepad / keyboard: tap cycles in 10 % steps
		hit.Activated:Connect(function(_, count)
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				local v = getVolume(kind) + 0.1
				if v > 1.001 then v = 0 end
				show(v)
				setVolume(kind, v)
			end
		end)
		table.insert(refreshers, function() show(getVolume(kind)) end)
	end

	-- dark value box on the right (tap to change)
	local function valueBox(order, title, tip)
		local r = row(order, title, tip)
		local b = UIKit.new("TextButton", {
			Name = "Value", Text = "", AutoButtonColor = true, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(C.ToggleWidth, C.ToggleHeight + 4), BackgroundColor3 = Color3.fromRGB(16, 16, 20),
			FontFace = UIKit.Fonts.Display, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = 4,
		}, r)
		UIKit.corner(b, 8)
		UIKit.stroke(b, 2, Color3.fromRGB(70, 70, 78))
		UIKit.new("UITextSizeConstraint", { MaxTextSize = 22 }, b)
		UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
		UIKit.pressFx(b)
		if tip then UIKit.tooltip(b, tip) end
		return b
	end

	-- 1. Performance (client-only)
	toggle(1, "Performance", "Fewer particles and effects for smoother play on slower devices", function()
		return player:GetAttribute("LowFx") == true
	end, function(v)
		player:SetAttribute("LowFx", v)
	end)
	-- 2-3. volume
	slider(2, "Music", "Music")
	slider(3, "Sound effects", "Sfx")
	-- 4-6. effect toggles (nil = on, saved on the server)
	local function effectToggle(order, title, tip, attr)
		toggle(order, title, tip, function()
			return player:GetAttribute(attr) ~= false
		end, function(v)
			player:SetAttribute(attr, v)
			local req = settingsRemote()
			if req then req:FireServer(attr, v) end
		end)
		player:GetAttributeChangedSignal(attr):Connect(function()
			for _, f in ipairs(refreshers) do f() end
		end)
	end
	effectToggle(4, "Camera Shake", "Screen shake on big hits and bosses", "CameraShakeOn")
	effectToggle(5, "Wave Camera", "Camera sweep to the gates when a wave starts", "WaveCameraOn")
	effectToggle(6, "Hit-stop", "Tiny freeze on boss hits and big kills", "HitStopOn")

	-- 7. skip reveals
	local options = (GameConfig.Reveal and GameConfig.Reveal.SkipOptions) or { 0, 100, 1000, 1e6 }
	local skipBtn = valueBox(7, "Skip Reveals", "Rolls easier than these odds (for your Luck) skip the reveal animation")
	local function skipText(value)
		value = tonumber(value) or 0
		return value <= 0 and "Off" or NumberFormat.Odds(value)
	end
	local function currentIndex()
		local cur = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local idx = 1
		for i, v in ipairs(options) do
			if v <= cur then idx = i end
		end
		return idx
	end
	local function refreshSkip()
		skipBtn.Text = skipText(player:GetAttribute("SkipRevealBelow"))
	end
	skipBtn.Activated:Connect(function()
		local nextValue = options[currentIndex() % #options + 1]
		skipBtn.Text = skipText(nextValue)
		local req = settingsRemote()
		if req then req:FireServer("SkipRevealBelow", nextValue) end
	end)
	player:GetAttributeChangedSignal("SkipRevealBelow"):Connect(refreshSkip)
	table.insert(refreshers, refreshSkip)

	-- 8. photo mode
	local photoBtn = valueBox(8, "Photo Mode", "Hide the UI and take screenshots with a free camera")
	photoBtn.Text = "OPEN"
	photoBtn.TextColor3 = C.SliderColor
	photoBtn.Activated:Connect(function()
		local ok, Photo = pcall(require, script.Parent.PhotoModeController)
		if ok and Photo.Open then
			hide()
			task.delay(0.25, Photo.Open)
		end
	end)

	local function refresh()
		for _, f in ipairs(refreshers) do f() end
	end
	refresh()
	return { Frame = outer, Refresh = refresh }
end

return SettingsPanel
