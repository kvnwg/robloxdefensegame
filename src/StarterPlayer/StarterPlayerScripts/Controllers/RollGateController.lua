-- RollGateController: rolling only during waves (user requests 2026-12-16), the client side. The server decides
-- (RollService with Shared.Util.RollGate); this only shows what it does:
--   * First Round Buff counter (a child of HUD.TopRight): "FIRST ROUND BUFF" over a number that counts down from 20
--     with each roll (player attribute FirstRoundRolls), in the break before the first wave of a run. It sits left of
--     the Claim pill when the roll slot leaves room there (desktop), else under the top row, left of the right column
--     (phones). Toasts keep clear of it (CollectionService tag "ToastAvoid", NotifyController) and so does the Double
--     Roll twin card (it avoids TopRight's children).
--   * Status pill above the roll bar while Auto Roll waits for the wave: "Rolling resumes next wave" (a countdown
--     while AUTO WAVE counts down). Now and then a gold KEEP ROLLING tag pops up in it (Status.Promo: every few
--     minutes, for a few seconds, with a red X at its top right that sends it away for longer; user request
--     2026-12-17, "shouldn't be on the screen permanently"); a tap on it opens the SHOP at the Nonstop Rolling pass.
-- Both stay hidden for Nonstop Rolling owners, who roll between waves. Tunables: Data.UI.RollGate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)
local RollGate = require(ReplicatedStorage.Shared.Util.RollGate)
local WaveGambleRules = require(ReplicatedStorage.Shared.Util.WaveGambleRules)
local UIKit = require(script.Parent.UIKit)

local RollGateController = {}

local player = Players.LocalPlayer
local RG = UIData.RollGate
local CH, ST = RG.Chip, RG.Status
local PR = ST.Promo or {}
local CL = UIData.Theme.Close
local TR = UIData.Hud.TopRight
local C = UIKit.T.Color

-- owns a pass that keeps rolling between waves (Pass_<key> attributes from MonetizationService)
local function nonstopOwned()
	for key, p in pairs(Monetization.GamePasses) do
		if p.KeepRolling == true and player:GetAttribute("Pass_" .. key) then
			return true
		end
	end
	return false
end

-- Text with a fixed size (UIScale on the parent scales it), so frames can size to it.
local function text(parent, props)
	local base = {
		BackgroundTransparency = 1, BorderSizePixel = 0, TextScaled = false, TextWrapped = false,
		FontFace = UIKit.Fonts.Body, TextColor3 = C.Text, Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return UIKit.new("TextLabel", base, parent)
end

local function inkStroke(label, thickness)
	return UIKit.new("UIStroke", {
		Name = "TextStroke", ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = C.Ink, Thickness = thickness or 1.5,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, label)
end

-- Opens the SHOP scrolled to the Nonstop Rolling card (as the HUD's featured offer does).
local function openNonstop()
	local okM, PM = pcall(require, script.Parent.ProgressMenuController)
	if not okM or type(PM) ~= "table" or type(PM.Open) ~= "function" then return end
	PM.Open("Shop")
	local okS, ShopPanel = pcall(require, script.Parent.ShopPanel)
	if okS and type(ShopPanel) == "table" and type(ShopPanel.Focus) == "function" then
		task.defer(function()
			pcall(ShopPanel.Focus, "Pass", ST.Cta.Pass)
		end)
	end
end

function RollGateController:Start()
	local pg = player:WaitForChild("PlayerGui")
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local hud = pg:WaitForChild("HUD")
	local topRight = hud:WaitForChild("TopRight", 60)
	local rollUI = pg:WaitForChild("RollUI")
	local bar = rollUI:WaitForChild("Bar", 60)
	if not topRight or not bar then
		warn("[RollGateController] HUD.TopRight or RollUI.Bar missing")
		return
	end
	local trW = TR.ClaimWidth + TR.Gap + TR.Gear

	---------------------------------------------------------------- First Round Buff counter
	local chip = UIKit.new("Frame", {
		Name = "FirstRoundBuff", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(-CH.Gap - CH.Width / 2, TR.Height / 2),
		Size = UDim2.fromOffset(CH.Width, CH.Height), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08,
		BorderSizePixel = 0, Visible = false, Active = true,
	}, topRight)
	UIKit.corner(chip, UIKit.T.Radius.M)
	UIKit.stroke(chip, UIKit.T.Stroke.Outline, C.Ink)
	local chipPop = UIKit.new("UIScale", { Name = "Pop" }, chip)
	CollectionService:AddTag(chip, "ToastAvoid")
	text(chip, {
		Name = "Caption", Text = CH.Caption, FontFace = UIKit.Fonts.Bold, TextSize = CH.CaptionSize, TextColor3 = C.TextDim,
		Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, CH.CaptionSize + 2),
	})
	local row = UIKit.new("Frame", {
		Name = "Count", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, CH.CaptionSize + 6),
		Size = UDim2.new(1, 0, 1, -(CH.CaptionSize + 8)),
	}, chip)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local gem = UIKit.icon(row, "Roll", { Size = UDim2.fromOffset(CH.NumberSize - 6, CH.NumberSize - 6), LayoutOrder = 1 })
	local num = text(row, {
		Name = "Number", FontFace = UIKit.Fonts.Display, TextSize = CH.NumberSize, TextColor3 = CH.Number,
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, CH.NumberSize), LayoutOrder = 2,
	})
	inkStroke(num, 2)
	local unit = text(row, {
		Name = "Unit", Text = CH.Unit, FontFace = UIKit.Fonts.Bold, TextSize = CH.UnitSize, TextColor3 = C.TextDim,
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, CH.NumberSize), LayoutOrder = 3,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	UIKit.new("UIPadding", { PaddingBottom = UDim.new(0, 4) }, unit)
	UIKit.tooltip(chip, (CH.Tip or ""):format(GameConfig.AutoRoll.FirstRoundRolls or 0))

	local shownN = nil
	local function setNumber(n)
		n = math.max(0, math.floor(n))
		if n == shownN then return end
		local color = n > 0 and CH.Number or CH.Empty
		num.Text = tostring(n)
		gem.ImageTransparency = n > 0 and 0 or 0.55
		if shownN and n < shownN and chip.Visible then
			-- a roll used one: the number pops and flashes
			UIKit.punch(num, CH.Punch, CH.PunchSeconds)
			num.TextColor3 = CH.Flash
			TweenService:Create(num, TweenInfo.new(CH.PunchSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TextColor3 = color,
			}):Play()
		else
			num.TextColor3 = color
		end
		shownN = n
	end

	local chipOn = false
	local function showChip(on)
		if on == chipOn then return end
		chipOn = on
		if on then
			chip.Visible = true
			chipPop.Scale = 0.6
			TweenService:Create(chipPop, TweenInfo.new(CH.PopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			local tw = TweenService:Create(chipPop, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 })
			tw.Completed:Once(function()
				if not chipOn then
					chip.Visible = false
					shownN = nil
				end
			end)
			tw:Play()
		end
	end

	-- Where the roll slot's right edge can reach (screen px) with AllowBadges Luck badges beside it: the same sums as
	-- RevealController's slot placement (slotScale, the badge row centred with the slot, kept right of the wave card).
	local function slotRightEdge(vp)
		local S, BD = RP.Slot, RP.Badges
		local k = math.clamp(math.min(vp.X / 1100, vp.Y / 620), 0.62, 1.15)
		local n = CH.AllowBadges or 1
		local sp = BD.Spacing or 100
		local cx = vp.X * 0.5 + n * sp * 0.5 * k
		local left = cx - (n > 0 and (n + 0.45) * sp or (S.HalfWidth or 96)) * k
		for _, name in ipairs(S.AvoidLeft or {}) do
			local a = hud:FindFirstChild(name, true)
			if a and a:IsA("GuiObject") and a.Visible and a.AbsoluteSize.X > 4 then
				local limit = a.AbsolutePosition.X + a.AbsoluteSize.X + (S.AvoidGap or 14)
				if left < limit then
					cx += limit - left
					left = limit
				end
			end
		end
		return cx + (S.HalfWidth or 96) * k
	end

	-- Left of the Claim pill if the slot leaves room, else under the top row, left of the right column.
	local function placeChip()
		local s = math.max(topRight.AbsoluteSize.X / trW, 0.05)
		local vp = workspace.CurrentCamera.ViewportSize
		local claimLeft = topRight.AbsolutePosition.X -- the Claim pill is TopRight's left end
		local fits = slotRightEdge(vp) <= claimLeft - (CH.Gap + CH.Width + (CH.Margin or 10)) * s
		local want
		if fits then
			want = UDim2.fromOffset(-CH.Gap - CH.Width / 2, TR.Height / 2)
		else
			local right = topRight.AbsolutePosition.X + topRight.AbsoluteSize.X
			local col = hud:FindFirstChild("RightColumn")
			if col and col:IsA("GuiObject") and col.Visible and col.AbsoluteSize.X > 4 then
				right = math.min(right, col.AbsolutePosition.X - CH.Gap * s)
			end
			local xr = (right - topRight.AbsolutePosition.X) / s
			want = UDim2.fromOffset(math.floor(xr - CH.Width / 2 + 0.5), TR.Height + (CH.UnderGap or 6) + CH.Height / 2)
		end
		if chip.Position ~= want then
			chip.Position = want
		end
	end

	---------------------------------------------------------------- status pill above the roll bar
	-- holder = the tap target (transparent button: presses, tooltip; pops) > pill (what you see) > icon, text, KEEP
	-- ROLLING tag. The holder is the pill plus HitPad each side and, on touch screens, at least UIKit.T.Touch px tall on
	-- screen; it grows upward only, so it never covers the turret hotbar or the roll bar under the pill.
	local holder = UIKit.new("TextButton", {
		Name = "RollGateNote", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -ST.Gap), Size = UDim2.fromOffset(0, ST.Height), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 6, Selectable = false,
	}, bar)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, ST.HitPad or 6), PaddingRight = UDim.new(0, ST.HitPad or 6) }, holder)
	local notePop = UIKit.new("UIScale", { Name = "Pop" }, holder)
	local pill = UIKit.new("Frame", {
		Name = "Pill", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.fromOffset(0, ST.Height), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 6,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	UIKit.stroke(pill, UIKit.T.Stroke.Outline, C.Ink)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, ST.Pad), PaddingRight = UDim.new(0, ST.Pad) }, pill)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, pill)
	UIKit.icon(pill, "Wave", { Size = UDim2.fromOffset(ST.IconSize, ST.IconSize), LayoutOrder = 1, ZIndex = 7 })
	local noteText = text(pill, {
		Name = "Text", TextSize = ST.TextSize, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, ST.Height - 8),
		LayoutOrder = 2, ZIndex = 7,
	})
	inkStroke(noteText, 1.5)
	local cta = UIKit.new("Frame", {
		Name = "KeepRolling", Size = UDim2.fromOffset(ST.Cta.Width, ST.Cta.Height), BackgroundColor3 = C.Gold,
		BorderSizePixel = 0, LayoutOrder = 3, ZIndex = 7, Visible = false,
	}, pill)
	UIKit.corner(cta, UIKit.T.Radius.S)
	UIKit.stroke(cta, UIKit.T.Stroke.Outline, C.Ink)
	UIKit.lip(cta)
	UIKit.icon(cta, "Auto", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(ST.Cta.Height - 4, ST.Cta.Height - 4),
		ZIndex = 8,
	})
	local ctaLabel = UIKit.label(cta, {
		Name = "Label", Text = ST.Cta.Text, Position = UDim2.fromOffset(ST.Cta.Height + 2, 3),
		Size = UDim2.new(1, -(ST.Cta.Height + 6), 1, -6), Max = 14, ZIndex = 8,
	})
	local cs = ctaLabel:FindFirstChild("TextStroke")
	if cs then cs.Color = C.GoldDeep end
	local ctaPop = UIKit.new("UIScale", { Name = "Pop" }, cta)
	-- the X at the tag's top-right corner: a small red square like every window's X, on a bigger clear tap target
	local closeHit = UIKit.new("TextButton", {
		Name = "PromoClose", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, (PR.CloseOffset or {})[1] or 1, 0, (PR.CloseOffset or {})[2] or 1),
		Size = UDim2.fromOffset(PR.CloseHit or 30, PR.CloseHit or 30), ZIndex = 10,
	}, cta)
	local closeX = UIKit.new("TextLabel", {
		Name = "X", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PR.CloseSize or 18, PR.CloseSize or 18), BackgroundColor3 = CL.Color, BorderSizePixel = 0,
		Text = "X", FontFace = UIKit.Fonts.Display, TextSize = PR.CloseText or 13, TextColor3 = Color3.new(1, 1, 1), ZIndex = 11,
	}, closeHit)
	UIKit.corner(closeX, 5)
	UIKit.stroke(closeX, 2.5, CL.Stroke)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.78, Color3.fromRGB(215, 215, 215)),
		ColorSequenceKeypoint.new(0.781, Color3.fromRGB(160, 160, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 160, 160)),
	}) }, closeX)
	UIKit.new("UIStroke", { Name = "TextStroke", Color = CL.Stroke, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, closeX)
	UIKit.pressFx(closeHit)
	UIKit.tooltip(closeHit, "Hide")
	-- when the tag pops up (os.clock times): first after FirstDelay, then Every apart; the X sends it away AfterClose
	local promoNextAt = os.clock() + (PR.FirstDelay or 40)
	local promoUntil = 0
	local promoOn = false
	local function showPromo(on)
		if on == promoOn then return end
		promoOn = on
		if on then
			cta.Visible = true
			ctaPop.Scale = 0.4
			TweenService:Create(ctaPop, TweenInfo.new(PR.PopSeconds or 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			local tw = TweenService:Create(ctaPop, TweenInfo.new(PR.HideSeconds or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.01 })
			tw.Completed:Once(function()
				if not promoOn then cta.Visible = false end
			end)
			tw:Play()
		end
	end
	closeHit.Activated:Connect(function()
		promoUntil = 0
		promoNextAt = os.clock() + (PR.AfterClose or 600)
		showPromo(false)
	end)

	-- press / hover feel on the holder's scale, so the pill grows from its bottom centre (only while it is a button)
	local M = UIKit.T.Motion
	local hovering = false
	holder.MouseButton1Down:Connect(function()
		if promoOn then TweenService:Create(notePop, M.Press, { Scale = 0.95 }):Play() end
	end)
	holder.MouseEnter:Connect(function()
		if not promoOn or UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return end
		hovering = true
		TweenService:Create(notePop, M.Hover, { Scale = 1.03 }):Play()
	end)
	holder.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(notePop, M.Hover, { Scale = 1 }):Play()
	end)
	UIKit.tooltip(holder, function()
		return promoOn and ST.Cta.Tip or ST.Tip
	end)
	holder.Activated:Connect(function()
		if not promoOn then return end
		TweenService:Create(notePop, M.Release, { Scale = hovering and 1.03 or 1 }):Play()
		openNonstop()
	end)

	local function canBuy()
		local e = Monetization.GamePasses[ST.Cta.Pass]
		return e ~= nil and ((e.Id or 0) ~= 0 or runState:GetAttribute("IsStudio") == true)
	end

	-- above the roll bar, the turret hotbar and the co-op BASE SHOP button / hint (BaseShopUI), whichever is highest
	local function placeNote()
		local k = math.max(bar.AbsoluteSize.X / math.max(bar.Size.X.Offset, 1), 0.05)
		local barY = bar.AbsolutePosition.Y
		local top = 0
		for _, name in ipairs({ "TurretHotbar", "HotbarNotice" }) do -- (the notice: EQUIP BEST's "best are placed")
			local hot = bar:FindFirstChild(name)
			if hot and hot:IsA("GuiObject") and hot.Visible then
				top = math.min(top, (hot.AbsolutePosition.Y - barY) / k)
			end
		end
		local bs = pg:FindFirstChild("BaseShopUI")
		if bs and bs:IsA("ScreenGui") and bs.Enabled then
			local bx0, bx1 = bar.AbsolutePosition.X, bar.AbsolutePosition.X + bar.AbsoluteSize.X
			for _, g in ipairs(bs:GetChildren()) do
				if g:IsA("GuiObject") and g.Visible and g.AbsoluteSize.Y > 0 then
					local gx0, gx1 = g.AbsolutePosition.X, g.AbsolutePosition.X + g.AbsoluteSize.X
					local gy1 = g.AbsolutePosition.Y + g.AbsoluteSize.Y
					if gx1 > bx0 and gx0 < bx1 and gy1 <= barY + 2 and gy1 > barY - 240 then
						top = math.min(top, (g.AbsolutePosition.Y - barY) / k)
					end
				end
			end
		end
		local want = UDim2.new(0.5, 0, 0, math.floor(top - ST.Gap + 0.5))
		if holder.Position ~= want then
			holder.Position = want
		end
		-- the tap target: at least UIKit.T.Touch px tall on touch screens (k = the roll bar's scale)
		local hitH = ST.Height
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			hitH = math.max(hitH, math.ceil((UIKit.T.Touch or 44) / k))
		end
		if holder.Size.Y.Offset ~= hitH then
			holder.Size = UDim2.fromOffset(0, hitH)
		end
		-- the X's tap target too
		local xHit = PR.CloseHit or 30
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			xHit = math.max(xHit, math.ceil((UIKit.T.Touch or 44) / k))
		end
		if closeHit.Size.X.Offset ~= xHit then
			closeHit.Size = UDim2.fromOffset(xHit, xHit)
		end
	end

	local noteOn = false
	-- the pill waits a beat before it opens: at a wave's end the run state turns to the break a moment before the
	-- hotbar's NEW SLOT tag says it is up (HotbarNewSlot), and the pill flashed in over the tag for a frame
	-- (Studio check 2026-12-18)
	local wantSince = nil
	local NOTE_SETTLE = 0.3
	-- after a wave that opens a turret slot (every WaveStep waves cleared, D4) the pill waits longer: the new cap can
	-- reach a slower device well after the break has started, and the pill blinked in for a frame before the tag
	-- (phone emulator capture, 2026-12-18)
	-- (once the tag has shown in this break, the usual wait again)
	local SLOT_SETTLE = 1.2
	local LIM = GameConfig.Placement and GameConfig.Placement.Limits or {}
	local slotTagShown = false
	player:GetAttributeChangedSignal("HotbarNewSlot"):Connect(function()
		if player:GetAttribute("HotbarNewSlot") == true then slotTagShown = true end
	end)
	runState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		if runState:GetAttribute("WaveLive") == true then slotTagShown = false end
	end)
	local function slotWave()
		local step = tonumber(LIM.WaveStep) or 0
		local wave = tonumber(runState:GetAttribute("Wave")) or 0
		return not slotTagShown and step > 0 and wave > 0 and wave % step == 0
			and wave / step <= (tonumber(LIM.WaveSlotsMax) or 0) and runState:GetAttribute("WaveLive") ~= true
	end
	local update -- (below)
	local function showNote(on)
		if on and not noteOn then
			local now = os.clock()
			wantSince = wantSince or now
			local settle = slotWave() and SLOT_SETTLE or NOTE_SETTLE
			if now - wantSince < settle then
				task.delay(settle - (now - wantSince) + 0.02, function() if update then update() end end)
				return
			end
		elseif not on then
			wantSince = nil
		end
		if on == noteOn then return end
		noteOn = on
		if on then
			holder.Visible = true
			notePop.Scale = 0.75
			TweenService:Create(notePop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			local tw = TweenService:Create(notePop, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.75 })
			tw.Completed:Once(function()
				if not noteOn then holder.Visible = false end
			end)
			tw:Play()
		end
	end

	---------------------------------------------------------------- state
	function update()
		local st = runState:GetAttribute("State")
		local inRun = (st == "Intermission" or st == "Wave") and runState:GetAttribute("Mode") ~= "Lobby"
		local owned = nonstopOwned()
		local left = player:GetAttribute("FirstRoundRolls")
		-- the counter: only in the break before the first wave (the buff ends when it starts)
		local wantChip = inRun and st == "Intermission" and type(left) == "number" and not owned
		if wantChip then
			placeChip()
			setNumber(left)
		end
		showChip(wantChip)
		-- the status pill: Auto Roll is on but waits for the wave
		local ok, why = RollGate.Check({
			State = st, WaveLive = runState:GetAttribute("WaveLive"), Nonstop = owned, BuffLeft = left,
		})
		-- not while a menu is open: the roll bar slides away under it and the pill stuck out at the bottom edge of
		-- phones (2026-12-17)
		local wantNote = inRun and not ok and (why == "Break" or why == "BuffUsed") and player:GetAttribute("AutoRollOn") == true
			and player:GetAttribute("MenuOpen") ~= true
			-- nor while the turret hotbar's NEW SLOT tag shows: the pill opens over it (TurretHotbarController)
			and player:GetAttribute("HotbarNewSlot") ~= true
		if wantNote then
			local at = tonumber(runState:GetAttribute("NextWaveAt")) or 0
			local now = workspace:GetServerTimeNow()
			local msg
			if at > now then
				msg = ST.Texts.Countdown:format(math.max(1, math.ceil(at - now)))
			elseif why == "BuffUsed" then
				-- the buff's break is before wave 1, or before the next wave after a checkpoint CONTINUE (it said
				-- "at wave 1" there until 2026-12-17)
				msg = ST.Texts.AtWave:format(WaveGambleRules.NextWave(runState)) -- (a wave gamble's jump: that wave)
			else
				msg = ST.Texts.Next
			end
			if noteText.Text ~= msg then noteText.Text = msg end
			-- the KEEP ROLLING tag pops up now and then (Status.Promo), not in every break
			local clock = os.clock()
			if canBuy() and promoUntil <= clock and clock >= promoNextAt then
				promoUntil = clock + (PR.ShowSeconds or 14)
				promoNextAt = clock + (PR.Every or 210)
			end
			showPromo(canBuy() and promoUntil > clock)
			holder.Selectable = promoOn -- a gamepad can pick it only while it opens the shop
			placeNote()
		end
		if not wantNote then
			-- a pop-up belongs to its break
			promoUntil = 0
			showPromo(false)
		end
		showNote(wantNote)
	end

	for _, name in ipairs({ "FirstRoundRolls", "AutoRollOn", "MenuOpen", "HotbarNewSlot" }) do
		player:GetAttributeChangedSignal(name):Connect(update)
	end
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 5) == "Pass_" then update() end
	end)
	for _, name in ipairs({ "State", "WaveLive", "Mode", "NextWaveAt" }) do
		runState:GetAttributeChangedSignal(name):Connect(update)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.15 then
			acc = 0
			update()
		end
	end)
	update()
end

return RollGateController
