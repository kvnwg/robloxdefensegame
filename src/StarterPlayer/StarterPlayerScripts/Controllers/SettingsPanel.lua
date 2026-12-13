-- SettingsPanel: SETTINGS menu window (built by ProgressMenuController like the other panels).
-- Music / SFX volume sliders (0-100 %, drag with mouse or touch) that call
-- AudioController.SetVolume(kind, 0..1) and read AudioController.GetVolume(kind), plus the
-- "skip reveal animations below" setting (Remotes.SettingsRequest, same as the Odds panel).
-- Luxury pass 6: ON/OFF toggles for Camera shake (CameraShakeOn), Wave camera (WaveCameraOn) and
-- Hit-stop (HitStopOn). These are LOCAL player attributes read by CameraShakeController,
-- WaveCameraController and HitStopController (nil = on). They are not saved yet: RollService's
-- SettingsRequest only accepts MusicVolume / SfxVolume / SkipRevealBelow, so they reset each session.
-- Plus a PHOTO MODE button (PhotoModeController.Open).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local SettingsPanel = {}

local function audio()
	local ok, mod = pcall(require, script.Parent.AudioController)
	return ok and mod or nil
end

local function getVolume(kind)
	local a = audio()
	if a and type(a.GetVolume) == "function" then
		local ok, v = pcall(a.GetVolume, kind)
		if ok and tonumber(v) then
			return math.clamp(tonumber(v), 0, 1)
		end
	end
	return 1
end

local function setVolume(kind, v)
	local a = audio()
	if a and type(a.SetVolume) == "function" then
		pcall(a.SetVolume, kind, v)
	end
end

-- One slider row: label with icon, track, fill, knob and % text. Returns refresh().
local function slider(body, order, title, emoji, kind)
	local row = PanelKit.row(body, 70, order)
	UIKit.label(row, {
		Text = emoji .. "  " .. title, Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(0.5, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 20, ZIndex = 3,
	})
	local pct = UIKit.label(row, {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.new(0.3, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UIKit.Yellow, Max = 20, ZIndex = 3,
	})
	-- big invisible hit area so the slider is easy to grab on touch (44 px tall)
	local hit = UIKit.new("TextButton", {
		Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 30), Size = UDim2.new(1, -24, 0, 38), ZIndex = 3,
	}, row)
	local track = UIKit.new("Frame", {
		Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(16, 12, 36), BorderSizePixel = 0, ZIndex = 3,
	}, hit)
	UIKit.corner(track, 6)
	UIKit.stroke(track, 2)
	local fill = UIKit.new("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.Green, BorderSizePixel = 0, ZIndex = 4,
	}, track)
	UIKit.corner(fill, 6)
	local knob = UIKit.new("Frame", {
		Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(28, 28), BackgroundColor3 = UIKit.Yellow, BorderSizePixel = 0, ZIndex = 5,
	}, track)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
	UIKit.stroke(knob, 3)

	local function show(v)
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		pct.Text = math.floor(v * 100 + 0.5) .. "%"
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
	return function()
		show(getVolume(kind))
	end
end

function SettingsPanel.Build(gui)
	-- the Settings panel replaces the old bottom-right MUSIC / SFX toggles
	task.defer(function()
		local ok, Audio = pcall(require, script.Parent.AudioController)
		if ok and Audio.SetToggleButtonsVisible then Audio.SetToggleButtonsVisible(false) end
	end)
	local player = Players.LocalPlayer
	local frame, header, body = PanelKit.make(gui, "SETTINGS", "Settings")
	PanelKit.list(body)
	header.Text = "Sound and reveal options"
	header.TextColor3 = UIKit.White

	local refreshMusic = slider(body, 1, "Music", "\u{1F3B5}", "Music")
	local refreshSfx = slider(body, 2, "Sound effects", "\u{1F50A}", "Sfx")

	-- skip reveal row
	local options = (GameConfig.Reveal and GameConfig.Reveal.SkipOptions) or { 0, 100, 1000, 1e6 }
	local row = PanelKit.row(body, 60, 3)
	PanelKit.text(row, 0.03, 0.1, 0.55, 0.45, "Skip reveal animations", UIKit.White, 20)
	PanelKit.text(row, 0.03, 0.55, 0.55, 0.38, "for pulls easier than this", UIKit.Muted, 14)
	local skipBtn = UIKit.button(row, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 44),
		BackgroundColor3 = UIKit.Purple, Max = 20, Icon = "Odds",
		Tooltip = "Rolls below these odds (for your Luck) skip the reveal animation",
	})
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
		local remote = ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("SettingsRequest")
		if remote then
			remote:FireServer("SkipRevealBelow", nextValue)
		end
	end)
	player:GetAttributeChangedSignal("SkipRevealBelow"):Connect(refreshSkip)

	-- effect toggles (local attributes, nil = on)
	local toggleRefreshers = {}
	local function toggleRow(order, title, sub, attr)
		local r = PanelKit.row(body, 60, order)
		PanelKit.text(r, 0.03, 0.1, 0.6, 0.45, title, UIKit.White, 20)
		PanelKit.text(r, 0.03, 0.55, 0.6, 0.38, sub, UIKit.Muted, 14)
		local b = UIKit.button(r, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.26, 0, 0, 44),
			Max = 20, Tooltip = sub,
		})
		local function show()
			local on = player:GetAttribute(attr) ~= false
			b.Text = on and "ON" or "OFF"
			b.BackgroundColor3 = on and UIKit.Green or UIKit.Grey
		end
		b.Activated:Connect(function()
			player:SetAttribute(attr, player:GetAttribute(attr) == false)
			local R = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
			local req = R and R:FindFirstChild("SettingsRequest")
			if req then req:FireServer(attr, player:GetAttribute(attr) ~= false) end
		end)
		player:GetAttributeChangedSignal(attr):Connect(show)
		table.insert(toggleRefreshers, show)
		show()
	end
	toggleRow(4, "Camera shake", "Screen shake on big hits and bosses", "CameraShakeOn")
	toggleRow(5, "Wave camera", "Camera sweep to the gates when a wave starts", "WaveCameraOn")
	toggleRow(6, "Hit-stop", "Tiny freeze on boss hits and big kills", "HitStopOn")

	-- photo mode
	local photoRow = PanelKit.row(body, 60, 7)
	PanelKit.text(photoRow, 0.03, 0.1, 0.6, 0.45, "Photo mode", UIKit.White, 20)
	PanelKit.text(photoRow, 0.03, 0.55, 0.6, 0.38, "Hide the UI and fly the camera", UIKit.Muted, 14)
	local photoBtn = UIKit.button(photoRow, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 44),
		Text = "\u{1F4F7} PHOTO", BackgroundColor3 = UIKit.Purple, Max = 20,
		Tooltip = "Hide the UI and take screenshots with a free camera",
	})
	photoBtn.Activated:Connect(function()
		local ok, Photo = pcall(require, script.Parent.PhotoModeController)
		if ok and Photo.Open then
			PanelKit.close(frame)
			task.delay(0.2, Photo.Open)
		end
	end)

	local function refresh()
		refreshMusic()
		refreshSfx()
		refreshSkip()
		for _, f in ipairs(toggleRefreshers) do
			f()
		end
	end
	refresh()
	return { Frame = frame, Refresh = refresh }
end

return SettingsPanel
