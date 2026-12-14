-- Phase 7 Lucky Spin panel (built by ProgressMenuController like DicePanel): a wheel of prize
-- slices that spins and lands on the prize the server picked, plus a SPIN button with the cooldown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local SpinPanel = {}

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

	-- Wheel (square, fitted inside the left part of the panel). UI theme: saturated wedges in turn (drawn from thin
	-- spokes), a prize icon + amount per wedge, a dark rim with blinking bulbs, a gold hub and a red pointer.
	local SP = UIData.Spin or {}
	local holder = UIKit.new("Frame", {
		-- below the header (56) and the subtitle line, in pixels so short phone windows don't push it into the text
		Name = "WheelHolder", BackgroundTransparency = 1, Position = UDim2.new(0.03, 0, 0, 88), Size = UDim2.new(0.56, 0, 1, -98),
	}, frame)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1, AspectType = Enum.AspectType.FitWithinMaxSize }, holder)
	local rim = UIKit.new("Frame", {
		Name = "Rim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.98, 0.98),
		BackgroundColor3 = SP.Rim or UIKit.T.Color.Ink, ZIndex = 2,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rim)
	UIKit.stroke(rim, 3, UIKit.T.Color.Ink)
	local rimGold = UIKit.new("UIStroke", { Thickness = 3, Color = SP.RimGold or UIKit.T.Color.Gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, UIKit.new("Frame", {
		Name = "GoldLine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9),
		BackgroundTransparency = 1, ZIndex = 4,
	}, rim))
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rimGold.Parent)
	-- bulbs around the rim, blinking in two alternating sets
	local bulbs = {}
	local nb = SP.Bulbs or 16
	for i = 1, nb do
		local a = math.rad((i - 0.5) * 360 / nb)
		local r = 0.5 - (SP.RimWidth or 0.075) / 2 + 0.012
		local b = UIKit.new("Frame", {
			Name = "Bulb", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + r * math.sin(a), 0.5 - r * math.cos(a)),
			Size = UDim2.fromScale(0.034, 0.034), BackgroundColor3 = SP.BulbOn or Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3,
		}, rim)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
		bulbs[i] = b
	end
	local wheel = UIKit.new("Frame", {
		Name = "Wheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9 - 0.012, 0.9 - 0.012), BackgroundColor3 = UIKit.T.Color.Well, ZIndex = 3,
	}, rim)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, wheel)
	-- pointer: a red pin at the top (diamond over a small round head)
	local pointer = UIKit.new("Frame", {
		Name = "Pointer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.07), Size = UDim2.fromScale(0.085, 0.085),
		Rotation = 45, BackgroundColor3 = SP.Pointer or UIKit.T.Color.Red, BorderSizePixel = 0, ZIndex = 9,
	}, holder)
	UIKit.corner(pointer, 4)
	UIKit.stroke(pointer, 3, UIKit.T.Color.Ink)
	UIKit.lip(pointer, 0.2)
	local hub = UIKit.new("Frame", {
		Name = "Hub", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.16),
		BackgroundColor3 = SP.Hub or UIKit.T.Color.Gold, ZIndex = 8,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hub)
	UIKit.stroke(hub, 3, UIKit.T.Color.Ink)
	UIKit.lip(hub, 0.2)
	UIKit.glossIcon(hub, "Spin", { Size = UDim2.fromScale(0.78, 0.78), ZIndex = 9, Sparkles = false, GhostTransparency = 0.6 })

	local function amountText(p)
		if p.Kind == "Cash" then
			return "$" .. NumberFormat.Short(p.Amount or 0)
		end
		return "x" .. tostring(p.Amount or 1)
	end
	local function iconKey(p)
		if p.Kind == "Cash" then return "Cash" end
		if p.Kind == "Potion" then
			local def = GameConfig.Potions and GameConfig.Potions[p.PotionId]
			return def and def.Icon or "Potion"
		end
		return "Reroll"
	end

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
		if n == 0 then return end
		local slice = 360 / n
		local cols = SP.Wedges or { UIKit.T.Color.Red, UIKit.T.Color.Gold }
		-- wedge fill: thin spokes from the centre, each a rectangle wide enough to cover its arc at the rim
		local step = SP.Step or 1.5
		local w = 2 * 0.5 * math.sin(math.rad(step) / 2) * 1.35
		local spokes = UIKit.new("Frame", { Name = "Fill", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, wheel)
		local a = step / 2
		while a < 360 do
			local i = math.floor(a / slice) + 1
			local col = cols[((i - 1) % #cols) + 1]
			local ar = math.rad(a)
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.25 * math.sin(ar), 0.5 - 0.25 * math.cos(ar)),
				Size = UDim2.fromScale(w, 0.5), Rotation = a, BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 3,
			}, spokes)
			a += step
		end
		for i = 1, n do
			-- divider at the slice start
			local b = math.rad((i - 1) * slice)
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.25 * math.sin(b), 0.5 - 0.25 * math.cos(b)),
				Size = UDim2.new(0, 3, 0.5, 0), Rotation = (i - 1) * slice, BackgroundColor3 = SP.Divider or Color3.new(1, 1, 1),
				BackgroundTransparency = SP.DividerTransparency or 0.35, BorderSizePixel = 0, ZIndex = 5,
			}, wheel)
			-- prize icon near the rim + amount toward the centre, both facing outward
			local mid = (i - 0.5) * slice
			local ar = math.rad(mid)
			local p = list[i]
			local ir, isz, amr = SP.IconRadius or 0.31, SP.IconSize or 0.17, SP.AmountRadius or 0.17
			local ic = UIKit.glossIcon(wheel, iconKey(p), {
				Position = UDim2.fromScale(0.5 + ir * math.sin(ar), 0.5 - ir * math.cos(ar)), Size = UDim2.fromScale(isz, isz),
				ZIndex = 6, Sparkles = false, GhostTransparency = 0.5,
			})
			ic.Rotation = mid
			local amt = UIKit.label(wheel, {
				Text = amountText(p), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + amr * math.sin(ar), 0.5 - amr * math.cos(ar)), Size = UDim2.fromScale(0.26, 0.08),
				Max = 20, ZIndex = 7, TextColor3 = Color3.new(1, 1, 1),
			})
			amt.Rotation = mid
			local st = amt:FindFirstChild("TextStroke")
			if st then st.Color = UIKit.T.Color.Ink; st.Thickness = 2; st.Transparency = 0 end
		end
	end
	-- bulbs blink in two alternating sets (faster while spinning)
	local blinkAt, blinkOn = 0, false

	-- Right column
	local info = PanelKit.text(frame, 0.62, 0.24, 0.35, 0.22, "Spin the wheel for Cash, Luck potions or Trait Rerolls!", UIKit.T.Color.TextDim, 16)
	info.FontFace = UIKit.Fonts.Body
	info.TextWrapped = true
	local spinBtn = UIKit.button(frame, {
		Name = "SpinButton", Position = UDim2.fromScale(0.62, 0.55), Size = UDim2.new(0.35, 0, 0, 56), Max = 22,
		Icon = "Spin", Tooltip = "Free daily spin: Cash, Luck potions or Trait Rerolls",
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, spinBtn)

	local busy = false
	local function nextSpin()
		return tonumber(player:GetAttribute("NextSpinAt")) or 0
	end
	local function tickets()
		return tonumber(player:GetAttribute("SpinTickets")) or 0
	end
	local function refresh()
		buildWheel()
		local left = nextSpin() - os.time()
		if left > 0 and tickets() > 0 then left = 0 end -- an extra spin (daily rewards) is waiting
		if #prizes() == 0 then
			PanelKit.setButton(spinBtn, "Unavailable", UIKit.Grey)
		elseif busy then
			PanelKit.setButton(spinBtn, "Spinning...", UIKit.Grey)
		elseif left > 0 then
			PanelKit.setButton(spinBtn, "Next spin in " .. hms(left), UIKit.Grey)
		elseif nextSpin() - os.time() > 0 then
			PanelKit.setButton(spinBtn, "SPIN! (" .. tickets() .. " left)", UIKit.T.Color.Gold)
		else
			PanelKit.setButton(spinBtn, "SPIN!", UIKit.T.Color.Gold)
		end
	end

	spinBtn.Activated:Connect(function()
		if busy or #prizes() == 0 or (nextSpin() - os.time() > 0 and tickets() <= 0) then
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
		if frame.Visible then
			blinkAt += dt
			local period = (SP.BlinkSeconds or 0.45) * (busy and 0.35 or 1)
			if blinkAt >= period then
				blinkAt = 0
				blinkOn = not blinkOn
				for i, bl in ipairs(bulbs) do
					local lit = (i % 2 == 0) == blinkOn
					bl.BackgroundColor3 = lit and (SP.BulbOn or Color3.new(1, 1, 1)) or (SP.BulbOff or UIKit.T.Color.Gold)
					bl.BackgroundTransparency = lit and 0 or 0.35
				end
			end
		end
		acc += dt
		if acc >= 0.5 and frame.Visible then
			acc = 0
			refresh()
		end
	end)

	return { Frame = frame, Refresh = refresh }
end

return SpinPanel
