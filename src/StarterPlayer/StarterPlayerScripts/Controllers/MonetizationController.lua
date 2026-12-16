-- MonetizationController (Phase 18): free AUTO ON/OFF toggle next to the roll bar (pauses / resumes Auto Roll) and
-- "You were defeated!" revive offer (D7: every player is down): a themed window (red Revive header, beating
-- winged heart, draining timer bar that ticks over the last seconds, glossy REVIVE button) over a dimmed, blurred
-- world, in its own ScreenGui above the HUD (UI theme, feel pass F4).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Audio = require(ReplicatedStorage.Shared.Data.Audio)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ShopPanel = require(script.Parent.ShopPanel)

local MonetizationController = {}

function MonetizationController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local request = remotes:WaitForChild("MonetizationRequest")
	local announce = remotes:WaitForChild("Announce")
	local gui = UIKit.gui("ShopUI")

	-- Auto Roll toggle
	local autoBtn = UIKit.button(gui, {
		AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(124, 44), Text = "AUTO: OFF",
		BackgroundColor3 = UIKit.Grey, Visible = false, Max = 18, Icon = "Auto",
		Tooltip = "Auto Roll (free): rolls for you while a wave is fought (and with the First Round Buff before wave 1). Tap to pause or resume.",
	})
	autoBtn.Activated:Connect(function()
		task.spawn(function()
			remotes:WaitForChild("SettingsRequest"):FireServer("AutoRollOn", player:GetAttribute("AutoRollOn") ~= true)
		end)
	end)

	-- Revive offer
	local RV = UIData.Revive
	local C = UIKit.T.Color
	local rgui = Instance.new("ScreenGui")
	rgui.Name = "ReviveUI"
	rgui.ResetOnSpawn = false
	rgui.IgnoreGuiInset = true
	rgui.ScreenInsets = Enum.ScreenInsets.None
	rgui.DisplayOrder = RV.DisplayOrder
	rgui.Parent = player:WaitForChild("PlayerGui")
	local overlay = UIKit.new("Frame", {
		Name = "ReviveOffer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 0, 4),
		BackgroundTransparency = RV.DimTransparency, Visible = false, Active = true,
	}, rgui)
	local win = UIKit.panel(overlay, {
		Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(RV.Width, RV.Height), ZIndex = 2, Active = true,
	})
	local shadow = UIKit.shadow(win, UIData.Theme.Window.ShadowOffset, UIData.Theme.Window.Radius + 2)
	shadow.BackgroundTransparency = UIData.Theme.Window.ShadowTransparency
	PanelKit.header(win, { Title = "YOU WERE DEFEATED", Icon = "Boss", Color = "Revive", OnClose = false })
	-- beating winged heart on a soft red glow
	local heartHolder = UIKit.new("Frame", {
		Name = "Heart", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(78, 56 + 66),
		Size = UDim2.fromOffset(104, 104), ZIndex = 3,
	}, win)
	for r = 1, 4 do
		local k = 0.55 + r * 0.16
		local d = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k),
			BackgroundColor3 = Color3.fromRGB(255, 90, 110), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 3,
		}, heartHolder)
		UIKit.corner(d, 999)
	end
	local heart = UIKit.glossIcon(heartHolder, "Revive", {
		Name = "Icon", Size = UDim2.fromScale(0.86, 0.86), ZIndex = 4, GhostTransparency = 0.55,
	})
	local beat = UIKit.new("UIScale", { Name = "Beat" }, heart)
	local textX = 146
	UIKit.label(win, {
		Name = "Line", Text = "Keep your run going!", TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(textX, 56 + 16), Size = UDim2.new(1, -textX - 16, 0, 26), TextScaled = false, TextSize = 22, ZIndex = 3,
	})
	UIKit.label(win, {
		Name = "Sub", Text = "A revive gets everyone back up.", TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(textX, 56 + 44), Size = UDim2.new(1, -textX - 16, 0, 18), TextScaled = false, TextSize = 14,
		Body = true, NoStroke = true, TextColor3 = C.TextDim, ZIndex = 3,
	})
	local barBack = UIKit.new("Frame", {
		Name = "TimeBar", Position = UDim2.fromOffset(textX, 56 + 76), Size = UDim2.new(1, -textX - 16 - 52, 0, 14),
		BackgroundColor3 = C.Well, BorderSizePixel = 0, ZIndex = 3,
	}, win)
	UIKit.corner(barBack, 99)
	UIKit.new("UIStroke", { Thickness = 2, Color = C.Ink }, barBack)
	local barFill = UIKit.new("Frame", {
		Name = "Fill", BackgroundColor3 = C.Red, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4,
	}, barBack)
	UIKit.corner(barFill, 99)
	UIKit.lip(barFill, 0.3)
	local countdown = UIKit.label(win, {
		Name = "Seconds", Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 56 + 83),
		Size = UDim2.fromOffset(48, 26), TextScaled = false, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
	})
	local cdScale = UIKit.new("UIScale", {}, countdown)
	UIKit.growFx(countdown, cdScale)
	local reviveBtn = UIKit.button(win, {
		Name = "Revive", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(1, -32, 0, 52),
		Max = 24, BackgroundColor3 = C.Green, Icon = "Revive", Tooltip = "Get everyone back up and keep going", ZIndex = 3,
	})
	local note = UIKit.label(win, {
		Name = "Note", Text = "Otherwise the run ends when the timer runs out.", AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -32, 0, 18), TextScaled = false, TextSize = 13,
		Body = true, NoStroke = true, TextColor3 = C.TextFaint, ZIndex = 3,
	})
	UIKit.trackMenu(overlay, rgui)
	local revive = Monetization.Products.Revive
	local total, lastTick, wasShown = 1, -1, false

	local function fitWindow()
		local vp = rgui.AbsoluteSize
		if vp.X < 2 then return end
		-- one UIScale per object (popIn owns it), so narrow screens get a narrower window instead of a scale
		win.Size = UDim2.fromOffset(math.min(RV.Width, vp.X - 24), math.min(RV.Height, vp.Y - 16))
	end
	rgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWindow)
	fitWindow()

	RunService.RenderStepped:Connect(function()
		if not overlay.Visible then return end
		-- lub-dub every BeatSeconds
		local t = os.clock() % RV.BeatSeconds
		local b = 1
		if t < 0.12 then b = 1 + 0.12 * math.sin(t / 0.12 * math.pi)
		elseif t > 0.2 and t < 0.32 then b = 1 + 0.07 * math.sin((t - 0.2) / 0.12 * math.pi) end
		beat.Scale = b
	end)

	reviveBtn.Activated:Connect(function()
		local _, _, enabled = ShopPanel.ButtonState("Product", "Revive", revive)
		if not enabled then return end
		task.spawn(function() ShopPanel.Buy("Product", "Revive", revive) end)
	end)

	local function tick()
		local state = runState:GetAttribute("State")
		local active = state == "Intermission" or state == "Wave"
		local rollBar = player.PlayerGui:FindFirstChild("RollUI") and player.PlayerGui.RollUI:FindFirstChild("Bar")
		local show = active and rollBar ~= nil and rollBar.Visible
		autoBtn.Visible = show
		if show then
			local on = player:GetAttribute("AutoRollOn") == true
			autoBtn.Text = on and "ON" or "OFF"
			autoBtn.BackgroundColor3 = UIKit.T.Color.Panel
			autoBtn.TextColor3 = on and UIKit.T.Color.Green or UIKit.T.Color.TextFaint
			-- AUTO sits in the roll bar's LeftSlot (RollController, Reference pass)
			local slot = rollBar:FindFirstChild("LeftSlot", true)
			if slot then
				-- lives inside the roll bar's slot so it layers with the roll bar (under the bag, the upgrade tree and reveal cutscenes)
				if autoBtn.Parent ~= slot then autoBtn.Parent = slot end
				autoBtn.AnchorPoint = Vector2.new(0.5, 0.5)
				autoBtn.Position = UDim2.fromScale(0.5, 0.5)
				autoBtn.Size = UDim2.new(1, 0, 1, 0)
				autoBtn.ZIndex = math.max(slot.ZIndex + 1, 2)
			else
				if autoBtn.Parent ~= gui then autoBtn.Parent = gui end
				autoBtn.Position = UDim2.fromOffset(rollBar.AbsolutePosition.X - 6, rollBar.AbsolutePosition.Y + rollBar.AbsoluteSize.Y)
			end
		end

		local untilT = tonumber(runState:GetAttribute("ReviveOfferUntil")) or 0
		local left = untilT - workspace:GetServerTimeNow()
		local show = left > 0
		if show and not wasShown then
			total = math.max(left, 1)
			lastTick = -1
			overlay.Visible = true
			UIKit.popIn(win)
		elseif not show and wasShown then
			UIKit.popOut(win, function() overlay.Visible = false end)
		end
		wasShown = show
		if show then
			local secs = math.ceil(left)
			countdown.Text = secs .. "s"
			barFill.Size = UDim2.fromScale(math.clamp(left / total, 0, 1), 1)
			if secs <= RV.WarnBelow and secs ~= lastTick then
				lastTick = secs
				require(script.Parent.AudioController).CountdownTick(secs, Audio.Countdown and Audio.Countdown.ReviveLast or 5)
				cdScale.Scale = 1.25
				TweenService:Create(cdScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			countdown.TextColor3 = secs <= RV.WarnBelow and Color3.fromRGB(255, 110, 110) or C.Text
			local text = ShopPanel.ButtonState("Product", "Revive", revive)
			if text == "Coming soon" then
				reviveBtn.Text = "Coming soon"
				reviveBtn.BackgroundColor3 = C.Neutral
			else
				reviveBtn.Text = text == "TEST" and "REVIVE  (TEST)" or ("REVIVE  " .. (revive.PriceLabel or ""))
				reviveBtn.BackgroundColor3 = C.Green
			end
		end
	end

	announce.OnClientEvent:Connect(function(kind)
		if kind == "Revived" and overlay.Visible then
			wasShown = false
			UIKit.popOut(win, function() overlay.Visible = false end)
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.05 then acc = 0; tick() end
	end)
end

return MonetizationController
