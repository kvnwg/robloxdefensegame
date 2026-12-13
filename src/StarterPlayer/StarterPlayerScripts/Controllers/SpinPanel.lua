-- Phase 7 Lucky Spin panel (built by ProgressMenuController like DicePanel): a wheel of prize
-- slices that spins and lands on the prize the server picked, plus a SPIN button with the cooldown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local SpinPanel = {}

local KIND_COLORS = {
	Cash = Color3.fromRGB(235, 190, 60),
	Potion = Color3.fromRGB(70, 190, 110),
	TraitReroll = Color3.fromRGB(160, 95, 220),
}
local FALLBACK = { Color3.fromRGB(95, 140, 235), Color3.fromRGB(235, 110, 110) }

local function prizes()
	return (GameConfig.LuckySpin and GameConfig.LuckySpin.Prizes) or {}
end

local function hms(s)
	s = math.max(0, math.ceil(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

function SpinPanel.Build(gui)
	local player = Players.LocalPlayer
	local meta = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MetaRequest")
	local frame, header, body = PanelKit.make(gui, "Lucky Spin")
	body.Visible = false

	local baseHeader = "One free spin every day!"
	header.Text = baseHeader

	-- Wheel (square, fitted inside the left part of the panel)
	local holder = UIKit.new("Frame", {
		Name = "WheelHolder", BackgroundTransparency = 1, Position = UDim2.fromScale(0.03, 0.22), Size = UDim2.fromScale(0.56, 0.74),
	}, frame)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1, AspectType = Enum.AspectType.FitWithinMaxSize }, holder)
	local wheel = UIKit.new("Frame", {
		Name = "Wheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94), BackgroundColor3 = UIKit.Dark,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, wheel)
	UIKit.stroke(wheel, 5, UIKit.Yellow)
	UIKit.label(holder, {
		Name = "Pointer", Text = "\u{25BC}", TextColor3 = UIKit.Red, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, -0.02), Size = UDim2.fromScale(0.16, 0.14), ZIndex = 5, Max = 40,
	})
	local hub = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 0.1),
		BackgroundColor3 = UIKit.Yellow, ZIndex = 4,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hub)

	local builtCount = -1
	local function buildWheel()
		local list = prizes()
		if builtCount == #list then
			return
		end
		builtCount = #list
		for _, c in ipairs(wheel:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local n = #list
		for i = 1, n do
			local step = 360 / n
			-- divider at the slice start
			local b = math.rad((i - 1) * step)
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.25 * math.sin(b), 0.5 - 0.25 * math.cos(b)),
				Size = UDim2.new(0, 3, 0.5, 0), Rotation = (i - 1) * step, BackgroundColor3 = UIKit.White,
				BackgroundTransparency = 0.5, BorderSizePixel = 0,
			}, wheel)
			-- prize chip at the slice center, text along the radius
			local a = (i - 0.5) * step
			local ar = math.rad(a)
			local p = list[i]
			local chip = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.3 * math.sin(ar), 0.5 - 0.3 * math.cos(ar)),
				Size = UDim2.fromScale(0.34, math.min(0.16, 0.9 * (2 * math.pi * 0.3 / n))),
				Rotation = a <= 180 and (a - 90) or (a + 90),
				BackgroundColor3 = KIND_COLORS[p.Kind] or FALLBACK[(i % 2) + 1],
			}, wheel)
			UIKit.corner(chip, 8)
			UIKit.label(chip, {
				Text = tostring(p.Label or p.Kind or "?"), Position = UDim2.fromOffset(3, 1), Size = UDim2.new(1, -6, 1, -2), Max = 16,
			})
		end
	end

	-- Right column
	local info = PanelKit.text(frame, 0.62, 0.22, 0.35, 0.26, "Spin the wheel for Cash, Luck potions or Trait Rerolls!", UIKit.Muted, 18)
	info.TextWrapped = true
	local spinBtn = UIKit.button(frame, {
		Name = "SpinButton", Position = UDim2.fromScale(0.62, 0.55), Size = UDim2.fromScale(0.35, 0.22), Max = 24,
		Icon = "Spin", Tooltip = "Free daily spin: Cash, Luck potions or Trait Rerolls",
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, spinBtn)

	local busy = false
	local function nextSpin()
		return tonumber(player:GetAttribute("NextSpinAt")) or 0
	end
	local function refresh()
		buildWheel()
		local left = nextSpin() - os.time()
		if #prizes() == 0 then
			PanelKit.setButton(spinBtn, "Unavailable", UIKit.Grey)
		elseif busy then
			PanelKit.setButton(spinBtn, "Spinning...", UIKit.Grey)
		elseif left > 0 then
			PanelKit.setButton(spinBtn, "Next spin in " .. hms(left), UIKit.Grey)
		else
			PanelKit.setButton(spinBtn, "SPIN!", UIKit.Green)
		end
	end

	spinBtn.Activated:Connect(function()
		if busy or #prizes() == 0 or nextSpin() - os.time() > 0 then
			return
		end
		busy = true
		refresh()
		task.spawn(function()
			local s, ok, msg, idx = pcall(function()
				return meta:InvokeServer("Spin")
			end)
			if not s or not ok then
				busy = false
				PanelKit.flash(header, s and msg or "Spin failed", false, function()
					header.Text = baseHeader
				end)
				refresh()
				return
			end
			local n = #prizes()
			idx = math.clamp(math.floor(tonumber(idx) or 1), 1, n)
			local a = (idx - 0.5) * 360 / n
			local cur = wheel.Rotation
			local target = cur + 360 * 5 + ((-a - cur) % 360)
			local tw = TweenService:Create(wheel, TweenInfo.new(4.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = target })
			local Audio = require(script.Parent.AudioController)
			local slice = 360 / n
			local lastSlice = math.floor(cur / slice)
			local tickConn = RunService.Heartbeat:Connect(function()
				local s = math.floor(wheel.Rotation / slice)
				if s ~= lastSlice then
					lastSlice = s
					Audio.Play("SpinTick")
				end
			end)
			tw:Play()
			tw.Completed:Wait()
			tickConn:Disconnect()
			Audio.Play("SpinWin")
			busy = false
			PanelKit.flash(header, msg or "You won a prize!", true, function()
				header.Text = baseHeader
			end)
			refresh()
		end)
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.5 and frame.Visible then
			acc = 0
			refresh()
		end
	end)

	return { Frame = frame, Refresh = refresh }
end

return SpinPanel
