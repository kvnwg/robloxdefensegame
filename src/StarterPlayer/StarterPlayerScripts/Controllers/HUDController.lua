-- HUD (reference pass). Everything here lives in the HUD ScreenGui (IgnoreGuiInset, so the top row shares
-- the Roblox top bar):
--   * top-centre: lobby pill buttons (Dice / Index / Shop) in the lobby. Top-left, just right of Roblox's own
--     chat / menu buttons (GuiService.TopbarInset, user request 2026-12-14): in runs the TopStack with the
--     slim wave card (2026-12-17: WAVE N + boss tag and the AUTO switch; your health as a thin bar (+ players alive in
--     co-op), enemies, day / night; between waves the START strip at its foot, in a wave the wave clock there:
--     2026-12-19, m:ss and a draining bar, red from 0:30), the boss bar (a pair's names joined
--     with a gold "&"; glowing hot while a boss is enraged), the twist tag of a twist wave (its name in its colour,
--     monster variety 2026-12-18, Data.MonsterFx.Hud), WaveGambleController's JUMP chip and WeatherController's
--     hazard pill
--   * top-right: dark "Claim" pill (calendar + count badge = DailyClaimable + ProgressClaimable) that opens
--     Daily Rewards (or Quests when only quests are waiting), and a round gear for Settings
--   * right side: featured offer (spinning ray burst, tilted "OP!" tag, price / TEST) cycling through
--     Data.UI.Hud.Offer.Items -> opens ShopPanel at that item (desktop only). No Lucky Spin button here any more
--     (user request 2026-12-17, "we shouldn't have lucky spin twice"): the Spin tile on the left rail opens it.
--     Above it, after every wave while gold of yours lies on the ground: the COLLECT ALL icon (D31, made here like
--     the offer, run by CollectAllController; on phones too).
--   * bottom-right: active boosts (one timer per potion boost, Luck chain, run buffs from Controllers.BuffTray),
--     above the touch jump button on phones; wraps upward when a row would reach the roll bar
-- Player attribute HudHidden = true hides all of it (roll focus mode). Tunables: Data.UI.Hud.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)
local WaveTwists = require(ReplicatedStorage.Shared.Data.WaveTwists)
local MonsterFx = require(ReplicatedStorage.Shared.Data.MonsterFx)
local WaveGambleRules = require(ReplicatedStorage.Shared.Util.WaveGambleRules)
local UIKit = require(script.Parent.UIKit)

local HUDController = {}

local HUD = UIData.Hud
local WC = HUD.WaveCard
local BLACK = UIKit.T.Color.Ink
local DARK = UIKit.T.Color.Panel
local player = Players.LocalPlayer

local function healthColor(f)
	if f > 0.5 then
		return Color3.fromRGB(255, 214, 60):Lerp(Color3.fromRGB(90, 220, 90), (f - 0.5) * 2)
	end
	return Color3.fromRGB(235, 60, 60):Lerp(Color3.fromRGB(255, 214, 60), f * 2)
end

local function blackStroke(label, t)
	local st = label:FindFirstChild("TextStroke")
	if st then st.Color = BLACK; st.Thickness = math.min(t or 1.5, 1.5) end
	return label
end

local function menu()
	local ok, m = pcall(require, script.Parent.ProgressMenuController)
	return ok and m or nil
end

local function openPanel(name, toggle)
	local m = menu()
	if not m then return end
	if toggle and m.Toggle then m.Toggle(name) elseif m.Open then m.Open(name) end
end

local function toast(msg, kind)
	local ok, N = pcall(require, script.Parent.NotifyController)
	if ok and N.Toast then N.Toast(tostring(msg), kind) end
end

local function mmss(s)
	s = math.max(0, math.ceil(s))
	if s >= 3600 then return string.format("%dh %02dm", s // 3600, (s % 3600) // 60) end
	if s >= 60 then return string.format("%dm %02ds", s // 60, s % 60) end
	return s .. "s"
end

local function hms(s)
	s = math.max(0, math.ceil(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

-- spinning white ray burst (thin bars through the centre, faded at both ends)
local function rayBurst(parent, size, count, color, z)
	local holder = UIKit.new("Frame", {
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z, Active = false,
	}, parent)
	for i = 1, count do
		local bar = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0.11, 0),
			Rotation = (i - 1) * 180 / count, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Active = false,
		}, holder)
		UIKit.new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.5, 0.15),
				NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1),
			}),
		}, bar)
	end
	local glow = UIKit.new("Frame", {
		Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.55, 0.55),
		BackgroundColor3 = color, BackgroundTransparency = 0.88, ZIndex = z, Active = false,
	}, parent)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, glow)
	return holder, glow
end

function HUDController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
	local top = gui:WaitForChild("TopPanel")
	local boss = gui:WaitForChild("BossBar")

	local function num(name)
		return tonumber(runState:GetAttribute(name)) or 0
	end
	local function vpSize()
		local v = gui.AbsoluteSize
		if v.X < 10 then v = workspace.CurrentCamera.ViewportSize end
		return v
	end
	local function topRowY(h)
		local inset = GuiService.TopbarInset
		if inset and inset.Height > 0 then
			return math.max(2, inset.Min.Y + (inset.Height - h) / 2)
		end
		return HUD.TopRight.Y
	end

	---------------------------------------------------------------- TOP-CENTRE: wave stack
	local stack = UIKit.new("Frame", {
		Name = "TopStack", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 172, 0, WC.Y),
		Size = UDim2.fromOffset(WC.Width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UIListLayout", {
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left,
	}, stack)
	local stackScale = UIKit.new("UIScale", { Name = "HudScale" }, stack)

	top:ClearAllChildren()
	top.Parent = stack
	top.LayoutOrder = 1
	top.AnchorPoint = Vector2.new(0, 0)
	top.Position = UDim2.new()
	-- The wave card (user requests 2026-12-17, "the wave block on the top is too large and blocky. make it smaller and
	-- more out of the way" and "autowave should be within the same block instead of having its own. but design it so
	-- it doesn't look cheap"): one slim charcoal card in the corner. Head row: the wave number (the loudest text) and
	-- the AUTO switch. Under it your health as a thin bar, then the enemies left and day / night. Between waves a START
	-- strip slides open at the card's foot (the card grows; the boss bar under it follows). Tunables: Data.UI.Hud.WaveCard.
	local PAD, HEAD, HL, SD, AU, FT = WC.Pad, WC.HeadHeight, WC.Health, WC.Side, WC.Auto, WC.Foot
	local healthY = PAD + HEAD + HL.Gap
	local closedH = healthY + HL.Height + PAD
	local function footHeight()
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch and FT.TouchHeight or FT.Height
	end
	local function openH()
		return closedH - PAD + FT.Gap + footHeight() + PAD
	end
	top.Size = UDim2.fromOffset(WC.Width, closedH)
	top.ClipsDescendants = true -- the START strip slides out from under the card's bottom edge
	-- UI theme: a charcoal card in a near-black outline with studs (same family as the menus), a little see-through
	top.BackgroundColor3 = UIKit.T.Color.Panel
	top.BackgroundTransparency = WC.Transparency
	top.BorderSizePixel = 0
	UIKit.corner(top, WC.Radius)
	local topStroke = UIKit.stroke(top, WC.Stroke, UIKit.T.Color.Ink)
	UIKit.checker(top, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = 0.95, Radius = WC.Radius, ZIndex = top.ZIndex })

	-- head row: wave icon, WAVE N. A boss wave shows as the skull icon, red WAVE N, a red outline with a pulse and
	-- the boss bar under the card; the red BOSS pill it also had ran into the AUTO switch in the slim card (2026-12-17)
	local waveRow = UIKit.new("Frame", {
		Name = "WaveRow", Position = UDim2.fromOffset(PAD, PAD), Size = UDim2.new(1, -(2 * PAD + AU.Width), 0, HEAD),
		BackgroundTransparency = 1,
	}, top)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, waveRow)
	local waveIcon = UIKit.icon(waveRow, "Wave", {
		Name = "WaveIcon", LayoutOrder = 1, Size = UDim2.fromOffset(WC.WaveIcon, WC.WaveIcon),
	})
	local waveLabel = blackStroke(UIKit.label(waveRow, {
		Name = "WaveLabel", LayoutOrder = 2, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = WC.WaveText, Max = WC.WaveText, Text = "WAVE 0", TextXAlignment = Enum.TextXAlignment.Left,
	}), 2.5)
	UIKit.labelFx(waveLabel, { Group = "Hud" }) -- a gold sheen now and then (label motion, user 2026-12-16)
	UIKit.tooltip(waveRow, function()
		local w = tonumber(runState:GetAttribute("Wave")) or 0
		local nextBoss = math.ceil(math.max(w, 1) / 10) * 10
		local world = tostring(runState:GetAttribute("WorldName") or "")
		return (world ~= "" and (world .. ", wave ") or "Wave ") .. w .. ". A boss comes every 10 waves (next: wave " .. nextBoss .. ")"
	end)

	-- health row: heart, thin bar (your health, D7), then enemies left and day / night
	local coreIcon = UIKit.icon(top, "Heart", {
		Name = "CoreIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(PAD - 1, healthY + HL.Height / 2),
		Size = UDim2.fromOffset(HL.Icon, HL.Icon), ZIndex = 3,
	})
	local barX = PAD + HL.Icon + 4
	local barBack, barFill, barText = UIKit.bar(top, {
		Name = "BarBack", Position = UDim2.fromOffset(barX, healthY),
		Size = UDim2.new(1, -(barX + PAD + SD.Width + 6), 0, HL.Height),
	}, UIKit.Green)
	barBack.BackgroundColor3 = UIKit.T.Color.Well
	local barStroke = barBack:FindFirstChildOfClass("UIStroke")
	if barStroke then barStroke.Thickness = HL.Stroke end
	local barMax = barText:FindFirstChildOfClass("UITextSizeConstraint")
	if barMax then barMax.MaxTextSize = HL.TextSize end
	blackStroke(barText, 1.2)
	local healthTip = "Your health. Enemies hunt you; the run ends when every player is down."
	UIKit.tooltip(coreIcon, healthTip)
	UIKit.tooltip(barBack, healthTip)
	local side = UIKit.new("Frame", {
		Name = "Side", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD, 0, healthY + HL.Height / 2),
		Size = UDim2.fromOffset(SD.Width, 20), BackgroundTransparency = 1,
	}, top)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
	}, side)
	local enemyIcon = UIKit.icon(side, "Enemies", {
		Name = "EnemyIcon", LayoutOrder = 1, Size = UDim2.fromOffset(SD.Icon, SD.Icon),
	})
	local enemies = blackStroke(UIKit.label(side, {
		Name = "EnemiesLabel", LayoutOrder = 2, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = SD.TextSize, Max = SD.TextSize, TextXAlignment = Enum.TextXAlignment.Left,
	}), 1.5)
	UIKit.tooltip(enemyIcon, "Enemies alive")
	-- the break countdown, shown here only while the START strip is hidden (a menu over it on touch)
	local countdown = blackStroke(UIKit.label(side, {
		Name = "CountdownLabel", LayoutOrder = 3, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = SD.TextSize - 1, Max = SD.TextSize, TextColor3 = UIKit.Yellow, Visible = false,
	}), 1.5)
	local sunIcon = UIKit.icon(side, "Sun", {
		Name = "SunIcon", LayoutOrder = 4, Size = UDim2.fromOffset(SD.Icon, SD.Icon),
	})
	UIKit.tooltip(sunIcon, function()
		return runState:GetAttribute("IsNight") and "Night: enemies are stronger" or "Day"
	end)

	boss:ClearAllChildren()
	boss.Parent = stack
	boss.LayoutOrder = 2
	boss.AnchorPoint = Vector2.new(0, 0)
	boss.Position = UDim2.new()
	boss.Size = UDim2.fromOffset(WC.Width, WC.BossHeight)
	boss.BackgroundColor3 = Color3.fromRGB(96, 16, 26)
	boss.BackgroundTransparency = 0.04
	boss.BorderSizePixel = 0
	UIKit.corner(boss, 12)
	local bossStroke = UIKit.stroke(boss, 3, UIKit.T.Color.Ink)
	UIKit.checker(boss, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = 0.93, Radius = 12, ZIndex = boss.ZIndex })
	local bossIcon = UIKit.icon(boss, "Boss", {
		Name = "BossIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(34, 34),
	})
	-- the top line has the name only (a pair: both, with a gold "&"); the numbers are in the bar (monster variety)
	local BB, RG = MonsterFx.Hud.BossBar, MonsterFx.Hud.Rage
	local BOSS_RED, BOSS_NAME = Color3.fromRGB(96, 16, 26), Color3.fromRGB(255, 170, 170)
	local bossName = blackStroke(UIKit.label(boss, {
		Name = "BossName", Position = UDim2.new(0, 42, 0, 2), Size = UDim2.new(1, -50, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = BOSS_NAME, Max = 16, RichText = true,
	}), 1.5)
	local bossBar, bossFill, bossNumbers = UIKit.bar(boss, {
		Name = "BarBack", Position = UDim2.new(0, 42, 0, 20), Size = UDim2.new(1, -50, 0, 14),
	}, Color3.fromRGB(235, 60, 70))
	local numMax = bossNumbers:FindFirstChildOfClass("UITextSizeConstraint")
	if numMax then
		numMax.MaxTextSize = BB.NumberSize
	end
	blackStroke(bossNumbers, 1.2)
	-- enraged: a hot band runs along the fill (under the numbers)
	local heat = UIKit.new("Frame", {
		Name = "Heat", Size = UDim2.fromScale(1, 1), BackgroundColor3 = RG.Band, BorderSizePixel = 0, Visible = false,
		ZIndex = bossFill.ZIndex,
	}, bossFill)
	UIKit.corner(heat, UIKit.T.Radius.S)
	local heatBand = UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.38, 1), NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, heat)
	local bossRage = false
	boss.Visible = false

	-- a pair of bosses ("Orc Warlord & Goblin Chief"): both names, the "&" in gold (RichText, so the names are escaped);
	-- names too long for one line (BossBar.TwoLinesFrom characters) go on two, and the bar grows by LineHeight
	local function escape(t)
		return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end
	local AND = '<font color="#' .. BB.And:ToHex() .. '">&amp;</font>'
	local function bossTitle(joined, twoLines)
		local parts = string.split(joined, " & ")
		for i, part in ipairs(parts) do
			parts[i] = escape(part)
		end
		return table.concat(parts, twoLines and ("\n" .. AND .. " ") or (" " .. AND .. " "))
	end
	local bossTwo = false
	local function bossLines(two)
		if two == bossTwo then
			return
		end
		bossTwo = two
		local extra = two and BB.LineHeight or 0
		boss.Size = UDim2.fromOffset(WC.Width, WC.BossHeight + extra)
		bossName.Size = UDim2.new(1, -50, 0, 16 + extra)
		bossBar.Position = UDim2.new(0, 42, 0, 20 + extra)
	end

	-- the twist tag (monster variety 2026-12-18, Data.MonsterFx.Hud.Twist): under the card while a twist wave is on,
	-- only its name, in its colour; it unfolds from its top-left corner and swings into place
	local TW = MonsterFx.Hud.Twist
	local twistHolder = UIKit.new("Frame", {
		Name = "TwistTag", LayoutOrder = 3, Size = UDim2.fromOffset(0, TW.Height), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, Visible = false,
	}, stack)
	local twistPill = UIKit.new("Frame", {
		Name = "Pill", Size = UDim2.fromOffset(0, TW.Height), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0,
	}, twistHolder)
	UIKit.bevelFill(twistPill, UIKit.T.Color.Gold, { Lip = TW.Lip, Thickness = TW.Stroke, Outline = BLACK, Radius = TW.Radius })
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, TW.Pad), PaddingRight = UDim.new(0, TW.Pad) }, twistPill)
	local twistText = blackStroke(UIKit.label(twistPill, {
		Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false,
		TextSize = TW.TextSize, Max = TW.TextSize, Text = "",
	}), 1.5)
	UIKit.labelFx(twistText, { Group = "Hud" }) -- takes its turn of the gold sheen with WAVE N
	local twistPop = UIKit.new("UIScale", { Name = "Pop" }, twistPill)
	local twistShown = ""
	local function showTwist(id)
		if id == twistShown then
			return
		end
		twistShown = id
		local twist = id ~= "" and WaveTwists.ById[id] or nil
		if twist then
			twistText.Text = twist.Name or id
			UIKit.bevelFill(twistPill, twist.Color or UIKit.T.Color.Gold, { Lip = TW.Lip, Thickness = TW.Stroke, Outline = BLACK })
			twistHolder.Visible = true
			twistPop.Scale = 0.35
			twistPill.Rotation = -TW.Swing
			TweenService:Create(twistPop, TweenInfo.new(TW.In, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(twistPill, TweenInfo.new(TW.In * 2, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		else
			TweenService:Create(twistPop, TweenInfo.new(TW.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.4 }):Play()
			task.delay(TW.Out, function()
				if twistShown == "" then
					twistHolder.Visible = false
				end
			end)
		end
	end

	-- wave flow (D13): the AUTO switch sits at the head row's right end; START WAVE (the next wave waits for it; READY
	-- n/m in co-op; "WAVE N IN Xs" while everyone is on AUTO) is the strip at the card's foot, open between waves.
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local autoBtn = UIKit.new("TextButton", {
		Name = "AutoWave", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(PAD - 4), 0, PAD - 4),
		Size = UDim2.fromOffset(AU.Width, HEAD + 8), BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
		Visible = false, ZIndex = 3,
	}, top)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, autoBtn)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 4) }, autoBtn)
	local autoText = blackStroke(UIKit.label(autoBtn, {
		Name = "Label", LayoutOrder = 1, Size = UDim2.new(0, 0, 0, AU.TextSize + 4), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = AU.TextSize, Max = AU.TextSize, Text = "AUTO", ZIndex = 4,
	}), 1.5)
	-- the switch: a pill track (dark off, green on) with a white knob that slides across
	local track = UIKit.new("Frame", {
		Name = "Track", LayoutOrder = 2, Size = UDim2.fromOffset(AU.TrackWidth, AU.TrackHeight),
		BackgroundColor3 = AU.OffTrack, BorderSizePixel = 0, ZIndex = 4,
	}, autoBtn)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	UIKit.stroke(track, 2, BLACK)
	local trackLip = UIKit.lip(track, 0.18)
	local knob = UIKit.new("Frame", {
		Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(AU.Knob, AU.Knob),
		Position = UDim2.new(0, AU.TrackHeight / 2, 0.5, 0), BackgroundColor3 = UIKit.White, BorderSizePixel = 0, ZIndex = 5,
	}, track)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	UIKit.stroke(knob, 1.5, BLACK)
	UIKit.tooltip(autoBtn, function()
		return player:GetAttribute("AutoWaveOn") == true and "AUTO WAVE is on: the next wave starts by itself after a short break"
			or "Switch on to let waves start by themselves (otherwise press START WAVE)"
	end)
	UIKit.pressFx(autoBtn)
	local autoShown
	local function paintAuto(instant)
		local on = player:GetAttribute("AutoWaveOn") == true
		if on == autoShown and not instant then return end
		autoShown = on
		local pos = on and UDim2.new(1, -AU.TrackHeight / 2, 0.5, 0) or UDim2.new(0, AU.TrackHeight / 2, 0.5, 0)
		local col = on and UIKit.Green or AU.OffTrack
		if instant then
			knob.Position, track.BackgroundColor3 = pos, col
		else
			local ti = TweenInfo.new(AU.Slide, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(knob, ti, { Position = pos }):Play()
			TweenService:Create(track, ti, { BackgroundColor3 = col }):Play()
		end
		if trackLip then trackLip.Enabled = on end
		autoText.TextColor3 = on and UIKit.White or AU.OffText
	end
	paintAuto(true)
	autoBtn.Activated:Connect(function()
		local on = player:GetAttribute("AutoWaveOn") ~= true
		player:SetAttribute("AutoWaveOn", on) -- shown at once; the server saves and confirms it
		remotes:WaitForChild("SettingsRequest"):FireServer("AutoWaveOn", on)
		paintAuto()
	end)

	-- the START strip
	local waveCtl = UIKit.new("Frame", {
		Name = "WaveCtl", Position = UDim2.fromOffset(PAD, closedH - PAD + FT.Gap), Size = UDim2.new(1, -2 * PAD, 0, FT.Height),
		BackgroundTransparency = 1, Visible = false,
	}, top)
	local startBtn = UIKit.button(waveCtl, {
		Name = "StartWave", Text = "START WAVE", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.Green, Max = FT.TextSize,
		-- while the First Round Buff holds the first wave, the tip says why (no toast since D34)
		Tooltip = function()
			if (tonumber(runState:GetAttribute("BuffHold")) or 0) > 0 then
				return "Your free rolls come first: the wave can start once they're used"
			end
			return "Start the next wave when you're ready"
		end,
		Studs = true,
	})
	local startPulse = UIKit.new("UIScale", { Name = "Pulse" }, startBtn)
	UIKit.growFx(startBtn, startPulse)
	-- while everyone is on AUTO, a light fill sweeps across the strip as the break runs out (over the studs, under
	-- the caption), so the countdown reads as "starting by itself", not as a button waiting for you
	local countFill = UIKit.new("Frame", {
		Name = "CountFill", BackgroundColor3 = UIKit.White, BackgroundTransparency = FT.FillTransparency or 0.8,
		BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = startBtn.ZIndex, Visible = false,
	}, startBtn)
	UIKit.corner(countFill, UIKit.T.Radius.M)
	local countAt, countFrom

	-- The wave clock (user request 2026-12-19, "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs
	-- that are alive in red and visible through walls"; plan docs/design-review/wave-clock/PLAN.md, tunables
	-- Data.UI.Hud.WaveCard.Clock): while a wave is live the card's foot (where START opens in a break) shows the time
	-- left as m:ss and a bar that drains towards it. From GameConfig.Run.WaveClock.AlertLeft seconds left (when every
	-- monster starts glowing red through walls, MonsterAlertController) both turn red: a punch as they turn, a small tick
	-- each second. Paused (a rare-pull cutscene, the revive offer): dimmed, with PAUSED over the bar.
	local CK = WC.Clock or {}
	local function touchInput()
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	local function clockHeight()
		return touchInput() and (CK.TouchHeight or 24) or (CK.Height or 20)
	end
	local function clockH()
		return closedH - PAD + (CK.Gap or 6) + clockHeight() + PAD
	end
	local clockRow = UIKit.new("Frame", {
		Name = "WaveClock", Position = UDim2.fromOffset(PAD, closedH - PAD + (CK.Gap or 6)),
		Size = UDim2.new(1, -2 * PAD, 0, clockHeight()), BackgroundTransparency = 1, Visible = false,
	}, top)
	local clockNum = blackStroke(UIKit.label(clockRow, {
		Name = "Time", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, CK.NumberWidth or 48, 1, 0), TextScaled = false, TextSize = CK.TextSize or 18,
		Max = CK.TouchTextSize or 20, Text = "", TextXAlignment = Enum.TextXAlignment.Left,
	}), 2)
	-- (a plain white gradient keeps the label motion's gold sweep off the clock, UIKit labelFx auto picker)
	UIKit.new("UIGradient", { Name = "NoAutoShine" }, clockNum)
	local barX0 = (CK.NumberWidth or 48) + (CK.BarGap or 6)
	local clockBack, clockFill, clockBarText = UIKit.bar(clockRow, {
		Name = "TimeBar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, barX0, 0.5, 0),
		Size = UDim2.new(1, -barX0, 0, CK.BarHeight or 8),
	}, CK.Fill or UIKit.T.Color.TextDim)
	clockBack.BackgroundColor3 = UIKit.T.Color.Well
	local clockStroke = clockBack:FindFirstChildOfClass("UIStroke")
	if clockStroke then clockStroke.Thickness = CK.BarStroke or 2 end
	clockBarText.Visible = false
	local pausedLabel = blackStroke(UIKit.label(clockBack, {
		Name = "Paused", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 0, (CK.PausedSize or 11) + 4), TextScaled = false, TextSize = CK.PausedSize or 11,
		Max = CK.PausedSize or 11, Text = CK.PausedText or "PAUSED", TextColor3 = UIKit.T.Color.TextDim, Visible = false,
		ZIndex = clockBack.ZIndex + 2,
	}), 1.5)
	UIKit.new("UIGradient", { Name = "NoAutoShine" }, pausedLabel)
	local function sizeClock()
		local touch = touchInput()
		clockRow.Size = UDim2.new(1, -2 * PAD, 0, clockHeight())
		clockNum.TextSize = touch and (CK.TouchTextSize or 20) or (CK.TextSize or 18)
		clockBack.Size = UDim2.new(1, -barX0, 0, touch and (CK.TouchBarHeight or 10) or (CK.BarHeight or 8))
	end
	sizeClock()
	-- the wave clock on this client: seconds left, the wave's total, paused (RunState, Services.WaveClock)
	local function clockInfo()
		local total = num("WaveClockTotal")
		if total <= 0 or runState:GetAttribute("WaveLive") ~= true then return nil end
		local endAt = num("WaveClockEnd")
		if endAt > 0 then
			return math.max(0, endAt - workspace:GetServerTimeNow()), total, false
		end
		return math.max(0, num("WaveClockLeft")), total, true
	end
	UIKit.tooltip(clockRow, function()
		local _, _, paused = clockInfo()
		if paused then return "The clock waits while a rare pull plays or a revive is offered" end
		return "Time left to clear this wave. If it runs out with monsters alive, the run is lost. From "
			.. ((GameConfig.Run.WaveClock or {}).AlertLeft or 30) .. "s left every monster glows red, even through walls"
	end)
	local clockLook, clockSec, clockInAlert = nil, nil, false
	local function paintClock()
		local left, total, paused = clockInfo()
		if not left then
			clockLook, clockSec, clockInAlert = nil, nil, false
			return
		end
		local inAlert = left <= ((GameConfig.Run.WaveClock or {}).AlertLeft or 30)
		local look = paused and "Paused" or (inAlert and "Alert" or "Count")
		local s = math.ceil(left - 1e-3)
		if s ~= clockSec then
			clockNum.Text = string.format("%d:%02d", s // 60, s % 60)
			-- in the alert, a small tick each second (the turn itself gets the bigger punch below)
			if look == "Alert" and clockSec and inAlert == clockInAlert then
				UIKit.punch(clockNum, CK.TickPunch or 1.08, CK.TickSeconds or 0.22)
			end
			clockSec = s
		end
		if inAlert and not clockInAlert and not paused then
			UIKit.punch(clockNum, CK.AlertPunch or 1.3, CK.AlertPunchSeconds or 0.3)
		end
		clockInAlert = inAlert
		if look ~= clockLook then
			clockLook = look
			local col = look == "Paused" and (CK.Paused or UIKit.T.Color.TextFaint)
				or (look == "Alert" and (CK.Alert or UIKit.T.Color.Red) or UIKit.White)
			clockNum.TextColor3 = col
			clockFill.BackgroundColor3 = look == "Count" and (CK.Fill or UIKit.T.Color.TextDim) or col
			pausedLabel.Visible = look == "Paused"
		end
		clockFill.Size = UDim2.fromScale(math.clamp(left / math.max(1, total), 0, 1), 1)
	end

	-- The card's foot: nil (closed), "start" (the START strip, between waves) or "clock" (the wave clock, in a wave).
	-- A change tweens the card's height; the part that leaves hides once the card has shrunk over it.
	local footMode, footToken = nil, 0
	local function footH(mode)
		if mode == "start" then return openH() end
		if mode == "clock" then return clockH() end
		return closedH
	end
	local function setFoot(mode, instant)
		if mode == footMode and not instant then return end
		footMode = mode
		footToken += 1
		local token = footToken
		waveCtl.Size = UDim2.new(1, -2 * PAD, 0, footHeight())
		sizeClock()
		local h = footH(mode)
		if mode == "start" then
			waveCtl.Visible, clockRow.Visible = true, false
		elseif mode == "clock" then
			waveCtl.Visible, clockRow.Visible = false, true
			paintClock()
		end
		if instant then
			top.Size = UDim2.fromOffset(WC.Width, h)
			waveCtl.Visible, clockRow.Visible = mode == "start", mode == "clock"
			return
		end
		local grow = h > top.Size.Y.Offset
		local tw = TweenService:Create(top, TweenInfo.new(grow and FT.OpenSeconds or FT.CloseSeconds,
			grow and Enum.EasingStyle.Back or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(WC.Width, h) })
		tw.Completed:Connect(function()
			if token ~= footToken then return end
			waveCtl.Visible, clockRow.Visible = footMode == "start", footMode == "clock"
		end)
		tw:Play()
	end
	-- a press while the First Round Buff holds the wave is refused by the server; the toast that said so is gone
	-- (D34), so the strip shakes no and a soft error plays (2026-12-18 Studio check)
	-- The shake moves the strip's frame (WaveCtl), not the button: growFx re-anchors the button to its centre
	-- (UIKit.centerPivot) and takes each Position written to it as a top-left one, so a tween on the button threw it
	-- half its size off and left it there (seen on video in Studio 2026-12-18, twice).
	local shaking = false
	local function denyShake()
		if shaking then return end
		shaking = true
		local okA, A = pcall(require, script.Parent.AudioController)
		if okA and A.Play then A.Play("Error") end
		local home = waveCtl.Position
		task.spawn(function()
			for _, x in ipairs({ -7, 6, -4, 2, 0 }) do
				TweenService:Create(waveCtl, TweenInfo.new(0.045, Enum.EasingStyle.Sine),
					{ Position = home + UDim2.fromOffset(x, 0) }):Play()
				task.wait(0.045)
			end
			waveCtl.Position = home
			shaking = false
		end)
	end
	startBtn.Activated:Connect(function()
		if (tonumber(runState:GetAttribute("BuffHold")) or 0) > 0 then denyShake() end
		if runState:GetAttribute("State") == "Intermission" and player:GetAttribute("WaveReady") ~= true then
			remotes:WaitForChild("RunRequest"):FireServer("NextWave")
		end
	end)
	local WAVE_TICKS = (require(ReplicatedStorage.Shared.Data.Audio).Countdown or {}).WaveLast or 3
	local lastWaveLeft
	local function refreshWaveCtl()
		local state = runState:GetAttribute("State")
		local inRun = runState:GetAttribute("Mode") ~= "Lobby" and (state == "Wave" or state == "Intermission")
		-- on touch a menu reaches up over the card's foot (HUD restyle round 3), so the strip closes while one is
		-- open; the card with your health and the AUTO switch stays
		local underMenu = player:GetAttribute("MenuOpen") == true and UserInputService.PreferredInput == Enum.PreferredInput.Touch
		autoBtn.Visible = inRun
		paintAuto()
		-- (GambleHold: a lost jump of the wave gamble plays out first, then the break opens)
		local between = inRun and state == "Intermission" and runState:GetAttribute("AugmentPick") ~= true
			and runState:GetAttribute("GambleHold") ~= true
		local timed = inRun and state == "Wave" and clockInfo() ~= nil -- (the wave clock, 2026-12-19)
		local mode = nil
		if not underMenu then
			if between then mode = "start" elseif timed then mode = "clock" end
		end
		setFoot(mode)
		if not between then
			startPulse.Scale = 1
			countFill.Visible, countAt = false, nil
			return
		end
		local nextWave = WaveGambleRules.NextWave(runState) -- (the wave gamble: the wave jumped to)
		local at = tonumber(runState:GetAttribute("NextWaveAt")) or 0
		local need = tonumber(runState:GetAttribute("WaveReadyNeed")) or 1
		local ready = tonumber(runState:GetAttribute("WaveReady")) or 0
		local pressed = player:GetAttribute("WaveReady") == true
		local waiting = runState:GetAttribute("WaveWaiting") == true
		-- the run's first wave waits for the First Round Buff (user 2026-12-18, "the start of every map needs 20
		-- rolls or else how tf will someone play"; RunState BuffHold): the strip is greyed, says the free rolls left
		-- and fills as they come in; a press is refused (the strip shakes, denyShake). Then it turns into START WAVE /
		-- the countdown.
		local hold = tonumber(runState:GetAttribute("BuffHold")) or 0
		if hold > 0 then
			local mine = math.max(0, math.floor(tonumber(player:GetAttribute("FirstRoundRolls")) or 0))
			local total = math.max(1, tonumber(GameConfig.AutoRoll.FirstRoundRolls) or 20)
			startBtn.Text = mine > 0 and ((mine == 1 and "1 FREE ROLL" or (mine .. " FREE ROLLS")) .. " LEFT")
				or "TEAM IS ROLLING"
			startBtn.BackgroundColor3 = Color3.fromRGB(120, 124, 138)
			startPulse.Scale = 1
			countAt = nil
			countFill.Visible = true
			local done = mine > 0 and 1 - mine / total or 1 - hold / (total * math.max(1, need))
			countFill.Size = UDim2.fromScale(math.clamp(done, 0, 1), 1)
			return
		end
		if not (at > 0 and not (pressed and waiting)) then countFill.Visible, countAt = false, nil end
		if pressed and waiting then
			startBtn.Text = "READY " .. ready .. "/" .. need
			startBtn.BackgroundColor3 = Color3.fromRGB(120, 124, 138)
			startPulse.Scale = 1
		elseif at > 0 then
			local left = math.max(0, math.ceil(at - workspace:GetServerTimeNow()))
			startBtn.Text = "WAVE " .. nextWave .. " IN " .. left .. "s"
			if left ~= lastWaveLeft and left >= 1 and left <= WAVE_TICKS then -- the last seconds tick, rising
				local okA, A = pcall(require, script.Parent.AudioController)
				if okA and A.CountdownTick then A.CountdownTick(left, WAVE_TICKS) end
			end
			lastWaveLeft = left
			startBtn.BackgroundColor3 = UIKit.Green
			startPulse.Scale = 1
			local now = workspace:GetServerTimeNow()
			if at ~= countAt then countAt, countFrom = at, now end
			countFill.Visible = true
			countFill.Size = UDim2.fromScale(math.clamp((now - countFrom) / math.max(0.5, countAt - countFrom), 0, 1), 1)
		else
			startBtn.Text = need >= 2 and ready > 0 and ("START WAVE " .. nextWave .. "  " .. ready .. "/" .. need)
				or ("START WAVE " .. nextWave)
			startBtn.BackgroundColor3 = UIKit.Green
			startPulse.Scale = 1 + 0.03 * (0.5 + 0.5 * math.sin(os.clock() * 5)) -- breathes while it waits for you
		end
	end
	player:GetAttributeChangedSignal("AutoWaveOn"):Connect(refreshWaveCtl)
	player:GetAttributeChangedSignal("WaveReady"):Connect(refreshWaveCtl)
	player:GetAttributeChangedSignal("FirstRoundRolls"):Connect(refreshWaveCtl)
	for _, name in ipairs({ "WaveWaiting", "WaveReady", "WaveReadyNeed", "NextWaveAt", "AugmentPick", "BuffHold",
		"WaveLive", "WaveClockTotal", "WaveClockEnd", "WaveClockLeft" }) do
		runState:GetAttributeChangedSignal(name):Connect(refreshWaveCtl)
	end

	---------------------------------------------------------------- TOP-CENTRE: lobby pills
	local P = HUD.Pills
	local pillsW = #P.List * P.Width + (#P.List - 1) * P.Gap
	local pills = UIKit.new("Frame", {
		Name = "LobbyPills", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, P.Y),
		Size = UDim2.fromOffset(pillsW, P.Height), BackgroundTransparency = 1, Visible = false,
	}, gui)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, P.Gap), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, pills)
	local pillScale = UIKit.new("UIScale", { Name = "HudScale" }, pills)

	-- client-only path guide (beam from the character to a lobby spot)
	local guide = nil
	local function clearGuide()
		if guide then
			for _, o in ipairs(guide.Objects) do o:Destroy() end
			guide = nil
		end
	end
	local function showGuide(targetName, text)
		clearGuide()
		local lobby = workspace:FindFirstChild("Lobby")
		local target = lobby and lobby:FindFirstChild(targetName)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (target and hrp) then return end
		local pos = target:IsA("Model") and target:GetPivot().Position or target.Position
		local G = HUD.Guide
		local anchor = Instance.new("Part")
		anchor.Name = "HudGuideTarget"
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.Position = pos + Vector3.new(0, 6, 0)
		anchor.Parent = workspace
		local a1 = Instance.new("Attachment", anchor)
		local a0 = Instance.new("Attachment")
		a0.Name = "HudGuide"
		a0.Position = Vector3.new(0, -2, 0)
		a0.Parent = hrp
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Color = ColorSequence.new(G.Color)
		beam.Width0, beam.Width1 = G.Width, G.Width
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.CurveSize0, beam.CurveSize1 = 6, -6
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 0.1) })
		beam.Parent = anchor
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 50)
		bb.AlwaysOnTop = true
		bb.StudsOffset = Vector3.new(0, 4, 0)
		bb.Parent = anchor
		blackStroke(UIKit.label(bb, { Text = text .. "  \u{2193}", Size = UDim2.fromScale(1, 1), TextColor3 = G.Color, Max = 30 }), 2.5)
		local my = { Objects = { anchor, a0 }, Until = os.clock() + G.Seconds, Pos = pos }
		guide = my
	end

	for i, d in ipairs(P.List) do
		local b = UIKit.new("TextButton", {
			Name = "Pill_" .. d.Name, Text = "", AutoButtonColor = false, BackgroundColor3 = DARK, BackgroundTransparency = 0.08,
			BorderSizePixel = 0, Size = UDim2.fromOffset(P.Width, P.Height), LayoutOrder = i,
		}, pills)
		-- feel pass (reference): saturated bevelled pill, faint checker, thick dark outline, big outlined text
		UIKit.bevelFill(b, d.Color or UIKit.T.Color.Blue, { Radius = 10, Lip = 0.14 })
		local pst = b:FindFirstChild("BevelStroke")
		b.MouseEnter:Connect(function() pst.Color = d.Color:Lerp(BLACK, 0.55) end)
		b.MouseLeave:Connect(function() pst.Color = Color3.fromRGB(14, 16, 26) end)
		UIKit.glossIcon(b, d.Icon, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, -2), Size = UDim2.fromOffset(P.Height + 2, P.Height + 2),
			ZIndex = 3, Sparkles = false, GhostTransparency = 0.6,
		})
		local pl = UIKit.label(b, {
			Text = d.Text, Position = UDim2.new(0, P.Height + 4, 0, 6), Size = UDim2.new(1, -P.Height - 10, 1, -16), Max = 24, ZIndex = 4,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local plst = pl:FindFirstChild("TextStroke")
		if plst then plst.Color = Color3.fromRGB(14, 16, 26); plst.Thickness = 2.2; plst.Transparency = 0 end
		UIKit.pressFx(b)
		if d.Tip then UIKit.tooltip(b, d.Tip) end
		b.Activated:Connect(function()
			if d.Action == "Panel" then
				openPanel(d.Panel, true)
			elseif d.Action == "Guide" then
				showGuide(d.Target, d.Text)
			end
		end)
	end

	---------------------------------------------------------------- TOP-RIGHT: Claim pill + gear
	local TR = HUD.TopRight
	local trW = TR.ClaimWidth + TR.Gap + TR.Gear
	local topRight = UIKit.new("Frame", {
		Name = "TopRight", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -TR.Margin, 0, TR.Y),
		Size = UDim2.fromOffset(trW, TR.Height), BackgroundTransparency = 1,
	}, gui)
	local trScale = UIKit.new("UIScale", { Name = "HudScale" }, topRight)
	local claim = UIKit.new("TextButton", {
		Name = "Claim", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(TR.ClaimWidth, TR.Height),
		BackgroundColor3 = DARK, BackgroundTransparency = 0.08, BorderSizePixel = 0,
	}, topRight)
	UIKit.corner(claim, UIKit.T.Radius.M)
	UIKit.stroke(claim, UIKit.T.Stroke.Outline, BLACK)
	UIKit.icon(claim, "Free", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(TR.Height - 16, TR.Height - 16),
	})
	UIKit.label(claim, {
		Text = "Claim", Position = UDim2.new(0, TR.Height - 2, 0, 11), Size = UDim2.new(1, -TR.Height - 8, 1, -22), Max = 20, NoStroke = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local badge = UIKit.new("TextLabel", {
		Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(TR.BadgeSize, TR.BadgeSize),
		BackgroundColor3 = UIKit.T.Color.Red, Text = "1", FontFace = UIKit.Fonts.Display, TextScaled = true, TextColor3 = UIKit.T.Color.Text, Visible = false, ZIndex = 3,
	}, claim)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
	UIKit.stroke(badge, 2, BLACK)
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, badge)
	UIKit.pressFx(claim)
	UIKit.tooltip(claim, "Daily rewards and quest rewards")
	claim.Activated:Connect(function()
		local m = menu()
		if not m then return end
		local pc = player:GetAttribute("ProgressClaimable")
		local questsWaiting = pc == true or (type(pc) == "number" and pc > 0)
		if player:GetAttribute("DailyClaimable") ~= true and questsWaiting then
			openPanel("Quests", true)
		else
			openPanel("Daily", true)
		end
	end)
	local gear = UIKit.new("TextButton", {
		Name = "Gear", Text = "",
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(TR.Gear, TR.Gear),
		BackgroundColor3 = DARK, BackgroundTransparency = 0.08, AutoButtonColor = false, BorderSizePixel = 0,
	}, topRight)
	UIKit.corner(gear, UIKit.T.Radius.M)
	UIKit.stroke(gear, UIKit.T.Stroke.Outline, BLACK)
	UIKit.icon(gear, "Settings", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66),
	})
	UIKit.pressFx(gear)
	UIKit.tooltip(gear, "Settings")
	gear.Activated:Connect(function() openPanel("Settings", true) end)

	local lastCount = 0
	local function refreshBadge()
		local c = 0
		if player:GetAttribute("DailyClaimable") == true then c += 1 end
		local pc = player:GetAttribute("ProgressClaimable")
		if type(pc) == "number" then c += math.max(0, math.floor(pc)) elseif pc == true then c += 1 end
		badge.Visible = c > 0
		badge.Text = c > 9 and "9+" or tostring(c)
		if c > lastCount then UIKit.punch(badge, 1.6, 0.35) end
		lastCount = c
	end
	player:GetAttributeChangedSignal("DailyClaimable"):Connect(refreshBadge)
	player:GetAttributeChangedSignal("ProgressClaimable"):Connect(refreshBadge)
	refreshBadge()

	---------------------------------------------------------------- RIGHT: featured offer
	local O, SB = HUD.Offer, HUD.SpinButton
	local right = UIKit.new("Frame", {
		Name = "RightColumn", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -HUD.Boosts.Margin, 0, O.Top),
		Size = UDim2.fromOffset(O.Size + 24, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
	}, gui)
	local rightList = UIKit.new("UIListLayout", {
		Padding = UDim.new(0, SB.Gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Top,
	}, right)
	local rightScale = UIKit.new("UIScale", { Name = "HudScale" }, right)
	local spinners = {}

	local rockers = {}
	local function burstButton(name, size, order, rayColor, artColor)
		local b = UIKit.new("TextButton", {
			Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(size + 24, size + 34),
			LayoutOrder = order,
		}, right)
		local art = UIKit.new("Frame", {
			Name = "Art", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.fromOffset(size, size), Active = false,
		}, b)
		UIKit.bevelFill(art, artColor or (order == 1 and O.ArtColor or O.SpinArtColor), { Radius = 10, Lip = 0.12 })
		local rays = rayBurst(art, size * 1.55, O.Rays, rayColor, 1)
		table.insert(spinners, rays)
		local icon = UIKit.new("ImageLabel", {
			Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.45, 0),
			Size = UDim2.fromScale(0.92, 0.92), ScaleType = Enum.ScaleType.Fit, ZIndex = 3,
		}, art)
		table.insert(rockers, icon)
		local pop = UIKit.new("UIScale", { Name = "Pop" }, art)
		UIKit.growFx(art, pop)
		local title = blackStroke(UIKit.label(b, {
			Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + 4), Size = UDim2.new(1, 16, 0, 16),
			Max = 14, ZIndex = 4,
		}), 1.5)
		local sub = blackStroke(UIKit.label(b, {
			Name = "Sub", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + 20), Size = UDim2.new(1, 0, 0, 14),
			Max = 12, TextColor3 = UIKit.T.Color.Green, ZIndex = 4,
		}), 1.5)
		UIKit.pressFx(b)
		return b, icon, pop, title, sub, art
	end

	-- Collect All (D31, user request 2026-12-17: "show it after every round on the top right as one those animated
	-- icons"): the top of this column, nearest the Claim pill; hidden until a wave ends with gold of yours on the ground.
	-- CollectAllController shows it, fills its tag and price, pops coins out of the bag and handles the tap.
	do
		local CA = HUD.CollectAll
		if CA then
			local cb, cIcon, cPop, cTitle, cSub, cArt = burstButton("CollectAll", O.Size, 0, CA.RayColor, CA.ArtColor)
			cb.Visible = false
			cIcon.Image = UIKit.iconImage(CA.Icon)
			cTitle.Text = CA.Title
			local okC, CAC = pcall(require, script.Parent.CollectAllController)
			if okC and type(CAC) == "table" and type(CAC.Attach) == "function" then
				CAC.Attach({ Button = cb, Icon = cIcon, Pop = cPop, Title = cTitle, Sub = cSub, Art = cArt })
			else
				warn("[HUDController] CollectAllController missing: " .. tostring(CAC))
			end
		end
	end

	-- featured offer
	local offerBtn, offerIcon, offerPop, offerTitle, offerSub, offerArt = burstButton("FeaturedOffer", O.Size, 1, Color3.new(1, 1, 1))
	local tag = blackStroke(UIKit.label(offerArt, {
		Name = "Tag", Text = O.TagText, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.82, 0, 0.12, 0),
		Size = UDim2.fromOffset(52, 30), TextColor3 = O.TagColor, Max = 28, ZIndex = 5, Rotation = 14,
	}), 1.5)
	local isStudio = function() return runState:GetAttribute("IsStudio") == true end
	local offerIndex = 0
	local current = nil
	local function entryOf(it)
		local map = it.Kind == "Pass" and Monetization.GamePasses or Monetization.Products
		return map and map[it.Key]
	end
	local function validOffers()
		local list = {}
		for _, it in ipairs(O.Items) do
			local e = entryOf(it)
			-- paid random items (jackpots, luck boosts) aren't advertised where the rules restrict them
			local restricted = e and e.Random and player:GetAttribute("PaidRandomRestricted") ~= false
			if e and not restricted and not (it.Kind == "Pass" and player:GetAttribute("Pass_" .. it.Key)) then table.insert(list, it) end
		end
		return list
	end
	local function showOffer(advance)
		local list = validOffers()
		-- phones: no featured offer (the small screen keeps its right side clear)
		local touchScreen = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if #list == 0 or touchScreen then offerBtn.Visible = false; current = nil; return end
		offerBtn.Visible = true
		if advance then offerIndex = offerIndex % #list + 1 else offerIndex = math.clamp(offerIndex, 1, #list) end
		local it = list[offerIndex]
		local e = entryOf(it)
		current = it
		offerIcon.Image = UIKit.iconImage(it.Icon)
		offerTitle.Text = it.Label or e.Name
		if e.Id and e.Id ~= 0 then
			offerSub.Text = e.PriceLabel or "BUY"
		elseif isStudio() then
			offerSub.Text = "TEST"
		else
			offerSub.Text = e.PriceLabel or ""
		end
		offerPop.Scale = 0.6
		TweenService:Create(offerPop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		tag.Rotation = 30
		TweenService:Create(tag, TweenInfo.new(0.4, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 14 }):Play()
	end
	UIKit.tooltip(offerBtn, function()
		local e = current and entryOf(current)
		return e and (e.Name .. ": " .. tostring(e.Description or "")) or "Shop"
	end)
	offerBtn.Activated:Connect(function()
		local it = current
		local m = menu()
		if not m then return end
		if m.Open then m.Open("Shop") end
		local ok, ShopPanel = pcall(require, script.Parent.ShopPanel)
		if ok and it and type(ShopPanel.Focus) == "function" then
			task.defer(function() pcall(ShopPanel.Focus, it.Kind, it.Key) end)
		end
	end)
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 5) == "Pass_" or name == "PaidRandomRestricted" then showOffer(false) end
	end)
	showOffer(true)

	---------------------------------------------------------------- BOTTOM-RIGHT: active boosts
	local BC = HUD.Boosts
	local BT = HUD.BuffTray or {}
	local tray = UIKit.new("Frame", {
		Name = "Boosts", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -BC.Margin, 1, -BC.Margin),
		Size = UDim2.fromOffset(BC.Icon * 3 + BC.Gap * 2 + 20, BC.Icon + 20), BackgroundTransparency = 1,
	}, gui)
	-- a grid from the bottom-right corner (the Luck chain nearest the corner, then run buffs from BuffTray, then the
	-- potions) that wraps upward when a row would reach the roll bar / turret hotbar (layout() sets the row length)
	local trayCell = Vector2.new(BC.Icon + 16, BC.Icon + 18)
	local trayGrid = UIKit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(trayCell.X, trayCell.Y), CellPadding = UDim2.fromOffset(BC.Gap, BT.RowGap or 6),
		FillDirection = Enum.FillDirection.Horizontal, StartCorner = Enum.StartCorner.BottomRight,
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tray)
	local trayScale = UIKit.new("UIScale", { Name = "HudScale" }, tray)
	local function boostIcon(order, iconKey, tip)
		local f = UIKit.new("Frame", {
			Name = "Boost" .. order, BackgroundTransparency = 1, Size = UDim2.fromOffset(BC.Icon + 16, BC.Icon + 18), LayoutOrder = order, Visible = false,
		}, tray)
		local icon = UIKit.icon(f, iconKey, {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(BC.Icon, BC.Icon),
		})
		local l = blackStroke(UIKit.label(f, {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 12, 0, 18), Max = 16,
		}), 1.8)
		UIKit.tooltip(f, tip)
		return f, l, icon
	end
	-- one timer per potion boost (feel pass: Luck, Super Luck, Coin, Speed, Mutation) + the Luck chain.
	-- Boost_<id> is the seconds left; the server only counts down during a solo run (BoostsTicking), so a
	-- paused boost shows dimmed with a pause tag.
	local potionIds = {}
	for id in pairs(GameConfig.Potions) do table.insert(potionIds, id) end
	table.sort(potionIds, function(a, b) return (GameConfig.Potions[a].Order or 99) < (GameConfig.Potions[b].Order or 99) end)
	local boostSlots = {}
	for i, id in ipairs(potionIds) do
		local def = GameConfig.Potions[id]
		local f, l, icon = boostIcon(i, def.Icon or "Potion", def.Name .. ": " .. (def.Short or "") .. " while the timer runs (counts down during solo runs)")
		local paused = blackStroke(UIKit.label(f, {
			Name = "Paused", Text = "II", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0), Size = UDim2.fromOffset(18, 18),
			Max = 15, Visible = false, ZIndex = icon.ZIndex + 2,
		}), 1.8)
		boostSlots[id] = { Frame = f, Label = l, Icon = icon, Paused = paused, Color = def.Color }
	end
	local chainF, chainL, chainIcon = boostIcon(#potionIds + 1, "Chain", "Luck chain: multiplies the Luck of your next roll")
	-- the grid fills from the corner leftward: the chain, then run buffs, then the potions (first potion farthest left,
	-- as before)
	chainF.LayoutOrder = 1
	for i, id in ipairs(potionIds) do
		boostSlots[id].Frame.LayoutOrder = 100 + #potionIds - i + 1
	end
	-- run buffs (Controllers.BuffTray: dropped potions, manning a turret) join the tray between the chain and potions
	local trayPerRow, trayRows, relayout = BT.MaxPerRow or 8, 1, nil
	local RPBar = require(ReplicatedStorage.Shared.Data.RollPresentation).Bar
	local function fitTray(fromLayout)
		local n = 0
		for _, c in ipairs(tray:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible then n += 1 end
		end
		local rows = math.max(1, math.ceil(n / trayPerRow))
		tray.Size = UDim2.fromOffset(trayCell.X * trayPerRow + BC.Gap * (trayPerRow - 1), trayCell.Y * rows + (BT.RowGap or 6) * (rows - 1))
		if rows ~= trayRows then
			trayRows = rows
			if not fromLayout and relayout then relayout() end
		end
	end
	require(script.Parent.BuffTray).Attach(tray, { Order = 10, OnChange = function() fitTray() end })
	local function refreshBoosts()
		local ticking = player:GetAttribute("BoostsTicking") == true
		for id, slot in pairs(boostSlots) do
			local left = tonumber(player:GetAttribute("Boost_" .. id)) or 0
			slot.Frame.Visible = left > 0
			if left > 0 then
				slot.Label.Text = mmss(left)
				slot.Label.TextColor3 = ticking and Color3.new(1, 1, 1) or Color3.fromRGB(175, 180, 190)
				slot.Icon.ImageTransparency = ticking and 0 or 0.35
				slot.Paused.Visible = not ticking
			end
		end
		local chain = tonumber(player:GetAttribute("LuckChain")) or 1
		chainF.Visible = chain > 1
		if chain > 1 then
			chainL.Text = "x" .. NumberFormat.Short(chain)
			chainIcon.Image = UIKit.iconImage(chain >= 100 and "ChainHot" or "Chain")
		end
		fitTray()
	end

	---------------------------------------------------------------- layout
	local function touchJump()
		local tg = player.PlayerGui:FindFirstChild("TouchGui")
		local jb = tg and tg:FindFirstChild("JumpButton", true)
		if not (tg and tg.Enabled and jb and jb.Visible and jb.AbsoluteSize.X > 4) then return nil end
		local p, sz = jb.AbsolutePosition, jb.AbsoluteSize
		if not tg.IgnoreGuiInset and tg.ScreenInsets ~= Enum.ScreenInsets.None then
			p = p + GuiService:GetGuiInset()
		end
		local vp = vpSize()
		if p.Y < 0 or p.Y > vp.Y or p.X > vp.X then return nil end
		return p, sz
	end

	local function layout()
		local vp = vpSize()
		local s = UIKit.hudScale(vp)
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		-- top row
		trScale.Scale = s
		topRight.Position = UDim2.new(1, -TR.Margin, 0, topRowY(TR.Height * s))
		pillScale.Scale = math.min(s, (vp.X * 0.5) / pillsW)
		pills.Position = UDim2.new(0.5, 0, 0, topRowY(P.Height * pillScale.Scale))
		stackScale.Scale = math.min(touch and math.max(s, WC.TouchMinScale or s) or s, (vp.X * 0.42) / WC.Width)
		-- top-left, just right of Roblox's own buttons (chat, menu); falls back to WC.Left without a top bar
		local tbi = GuiService.TopbarInset
		local left = (tbi and tbi.Height > 0 and tbi.Min.X > 0) and (tbi.Min.X + (WC.Gap or 8)) or (WC.Left or 172)
		stack.Position = UDim2.new(0, left, 0, WC.Y)
		if footMode then setFoot(footMode, true) end -- the strip and the clock row are taller on touch
		-- bottom-right boosts: above the jump button on touch
		trayScale.Scale = s
		local trayBottom = vp.Y - BC.Margin
		local trayRight = BC.Margin
		if touch then
			local jp, js = touchJump()
			if not jp then
				local fb = math.min(vp.X, vp.Y) <= 500 and HUD.JumpFallback.Small or HUD.JumpFallback.Large
				jp = Vector2.new(vp.X - fb.Right, vp.Y - fb.Bottom)
				js = Vector2.new(fb.Size, fb.Size)
			end
			trayBottom = jp.Y - 6
			trayRight = math.max(BC.Margin, vp.X - (jp.X + js.X))
		end
		tray.Position = UDim2.new(1, -trayRight, 0, trayBottom)
		-- slots a row: as many as fit between the tray's right edge and the roll bar / turret hotbar (bottom centre)
		local HB = UIData.Hotbar or {}
		local cards = math.clamp(tonumber(player:GetAttribute("TurretLimit")) or 3, HB.MinSlots or 3, HB.MaxSlots or 6)
		local centreHalf = math.max(math.min(RPBar.Width * s, vp.X * (RPBar.MaxWidthFraction or 0.5)),
			(cards * (HB.CardWidth or 74) + (cards - 1) * (HB.Gap or 8)) * s) / 2
		local room = (vp.X - trayRight) - (vp.X / 2 + centreHalf) - BC.Gap * s
		trayPerRow = math.clamp(math.floor((room / s + BC.Gap) / (trayCell.X + BC.Gap)), BT.MinPerRow or 2, BT.MaxPerRow or 8)
		trayGrid.FillDirectionMaxCells = trayPerRow
		fitTray(true)
		-- right column between the top row and the boosts: as big as fits, down to 0.45 (the COLLECT ALL icon and the
		-- offer can both show: count the buttons shown)
		local colTop = math.max(O.Top * s, (TR.Y + TR.Height) * s + 14)
		local avail = (trayBottom - (trayCell.Y * trayRows + (BT.RowGap or 6) * (trayRows - 1)) * s - 8) - colTop
		local shownButtons = 0
		for _, c in ipairs(right:GetChildren()) do
			if c:IsA("GuiButton") and c.Visible then shownButtons += 1 end
		end
		shownButtons = math.max(1, shownButtons)
		local offerH = shownButtons * (O.Size + 34) + (shownButtons - 1) * SB.Gap
		rightList.FillDirection = Enum.FillDirection.Vertical
		rightScale.Scale = math.max(0.45, math.min(s, avail / offerH))
		right.Position = UDim2.new(1, -BC.Margin, 0, colTop)
	end
	relayout = layout -- the tray's row count changed
	for _, c in ipairs(right:GetChildren()) do -- the right column's buttons come and go (COLLECT ALL, the offer)
		if c:IsA("GuiButton") then c:GetPropertyChangedSignal("Visible"):Connect(layout) end
	end
	player:GetAttributeChangedSignal("TurretLimit"):Connect(layout) -- the turret hotbar's width (tray row length)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function() task.delay(0.3, layout); showOffer(false) end)
	layout()
	task.delay(2, layout) -- TouchGui appears after the character loads

	---------------------------------------------------------------- run-state logic
	local lastBossWave = false
	-- the wave gamble: your max health grows with the wave, so the bar keeps the numbers it had while the card counts to
	-- another wave (WaveShown set), at most HOLD_HP_MAX seconds
	local heldHp, heldAt = nil, 0
	local HOLD_HP_MAX = 6
	local function refresh()
		local state = runState:GetAttribute("State") or "Idle"
		local lobby = runState:GetAttribute("Mode") == "Lobby" and state == "Idle"
		local active = (state == "Intermission" or state == "Wave") and not lobby
		local hidden = player:GetAttribute("HudHidden") == true
		top.Visible = not lobby and (active or state == "GameOver" or state == "Cleared")
		stack.Visible = not hidden
		pills.Visible = lobby and not hidden and player:GetAttribute("MenuOpen") ~= true -- pills vanish at once under a menu
		topRight.Visible = not hidden
		right.Visible = not hidden
		tray.Visible = not hidden
		if not lobby then clearGuide() end

		-- the wave gamble: the wave jumped to (or gone back to) shows in the break before it; WaveGambleController counts
		-- the number there (WaveShown)
		local wave = tonumber(player:GetAttribute("WaveShown")) or WaveGambleRules.ShownWave(runState)
		waveLabel.Text = "WAVE " .. NumberFormat.Commas(wave)
		local bossName0 = runState:GetAttribute("BossName") or ""
		local bossWave = (bossName0 ~= "" and active) or (wave > 0 and wave % 10 == 0 and state == "Wave")
		waveIcon.Image = UIKit.iconImage(bossWave and "Boss" or "Wave")
		waveLabel.TextColor3 = bossWave and Color3.fromRGB(255, 120, 120) or UIKit.White
		topStroke.Color = bossWave and Color3.fromRGB(150, 10, 20) or BLACK
		if bossWave and not lastBossWave then
			local sc = waveRow:FindFirstChild("Pulse") or UIKit.new("UIScale", { Name = "Pulse" }, waveRow)
			UIKit.growFx(waveRow, sc)
			sc.Scale = 1.25
			TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		lastBossWave = bossWave
		refreshWaveCtl()

		-- your health (D7: no Core), plus players alive in co-op
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hp, maxHp = hum and math.max(0, hum.Health) or 0, math.max(1, hum and hum.MaxHealth or 1)
		if player:GetAttribute("WaveShown") ~= nil and hp > 0 then
			if not heldHp then
				heldHp, heldAt = { hp, maxHp }, os.clock()
				task.delay(HOLD_HP_MAX + 0.05, refresh)
			end
			if os.clock() - heldAt < HOLD_HP_MAX then hp, maxHp = heldHp[1], heldHp[2] end
		else
			heldHp = nil
		end
		local f = math.clamp(hp / maxHp, 0, 1)
		barFill.Size = UDim2.new(f, 0, 1, 0)
		barFill.BackgroundColor3 = healthColor(f)
		local text = NumberFormat.Short(math.ceil(hp)) .. " / " .. NumberFormat.Short(maxHp)
		local inRun = num("PlayersInRun")
		if inRun >= 2 then
			text ..= "  ·  " .. num("PlayersAlive") .. "/" .. inRun .. " alive"
		end
		barText.Text = text
		enemies.Text = NumberFormat.Short(num("EnemiesAlive"))
		local night = runState:GetAttribute("IsNight") == true
		sunIcon.Image = UIKit.iconImage(night and "Moon" or "Sun")

		boss.Visible = bossName0 ~= "" and active
		if boss.Visible then
			local bm = math.max(1, num("BossMaxHealth"))
			local bf = math.clamp(num("BossHealth") / bm, 0, 1)
			local two = string.find(bossName0, " & ", 1, true) ~= nil and #bossName0 > BB.TwoLinesFrom
			bossLines(two)
			bossName.Text = bossTitle(bossName0, two)
			bossNumbers.Text = NumberFormat.Short(math.ceil(num("BossHealth"))) .. " / " .. NumberFormat.Short(bm)
			bossFill.Size = UDim2.new(bf, 0, 1, 0)
		end
		-- a boss of the wave is enraged: the bar glows hot (animated below); it pops when a boss turns
		local rage = boss.Visible and runState:GetAttribute("BossEnraged") == true
		if rage ~= bossRage then
			bossRage = rage
			heat.Visible = rage
			bossName.TextColor3 = rage and RG.Name or BOSS_NAME
			if rage then
				UIKit.punch(boss, RG.Punch, 0.35)
			else
				boss.BackgroundColor3 = BOSS_RED
				bossStroke.Color = BLACK
				bossIcon.Rotation = 0
			end
		end

		-- the twist of this wave (RunState Twist): its tag under the card
		showTwist(active and tostring(runState:GetAttribute("Twist") or "") or "")
	end

	local function updateCountdown()
		local at = num("NextWaveAt")
		local show = runState:GetAttribute("State") == "Intermission" and at > 0 and footMode ~= "start" -- else START WAVE shows it
		countdown.Text = show and ("NEXT " .. math.max(0, math.ceil(at - workspace:GetServerTimeNow())) .. "s") or ""
		countdown.Visible = show
		enemyIcon.Visible = not show
		enemies.Visible = not show
	end

	for _, name in ipairs({ "Mode", "State", "Wave", "WorldName", "PlayersAlive", "PlayersInRun", "EnemiesAlive", "IsNight", "BossName", "BossHealth", "BossMaxHealth", "BossEnraged", "Twist",
		"GambleWave", "GambleStep", "GambleHold" }) do
		runState:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal("HudHidden"):Connect(refresh)
	player:GetAttributeChangedSignal("MenuOpen"):Connect(refresh)
	local function watchHumanoid(ch)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.HealthChanged:Connect(refresh)
		hum:GetPropertyChangedSignal("MaxHealth"):Connect(refresh)
		refresh()
	end
	player.CharacterAdded:Connect(function(ch) task.spawn(watchHumanoid, ch) end)
	if player.Character then task.spawn(watchHumanoid, player.Character) end
	player:GetAttributeChangedSignal("WaveShown"):Connect(refresh) -- (the wave gamble, above)
	refresh()

	local acc, offerAcc, layoutAcc = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		local rot = (os.clock() * O.RaySpeed) % 360
		for i, r in ipairs(spinners) do
			r.Rotation = i % 2 == 0 and -rot or rot
		end
		-- the offer / spin art rocks gently (out of phase)
		for i, ic in ipairs(rockers) do
			ic.Rotation = O.Rock.Degrees * math.sin(os.clock() * math.pi * 2 / O.Rock.Seconds + i * 1.7)
		end
		if guide then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if os.clock() > guide.Until or not hrp or (hrp.Position - guide.Pos).Magnitude < HUD.Guide.ArriveDistance then
				clearGuide()
			end
		end
		acc += dt
		offerAcc += dt
		layoutAcc += dt
		if footMode == "start" then
			refreshWaveCtl() -- countdown text and the waiting pulse
		elseif footMode == "clock" then
			paintClock() -- the wave clock's seconds and its draining bar
		end
		if bossRage then
			-- enraged boss: the bar's red pulses hot, the outline flushes orange, a hot band runs along the fill and the
			-- skull trembles (Data.MonsterFx.Hud.Rage)
			local c = os.clock()
			local k = 0.5 + 0.5 * math.sin(c * RG.PulseHz * math.pi * 2)
			boss.BackgroundColor3 = RG.Back[1]:Lerp(RG.Back[2], k)
			bossStroke.Color = BLACK:Lerp(RG.Outline, 0.25 + 0.6 * k)
			bossIcon.Rotation = math.sin(c * RG.TrembleHz * math.pi * 2) * RG.Tremble
			heatBand.Offset = Vector2.new(((c / RG.BandSeconds) % 1) * 2 - 1, 0)
		end
		if acc >= 0.2 then
			acc = 0
			updateCountdown()
			refreshBoosts()
		end
		if offerAcc >= O.CycleSeconds then
			offerAcc = 0
			showOffer(true)
		end
		if layoutAcc >= 3 then
			layoutAcc = 0
			layout()
		end
	end)
	updateCountdown()
	refreshBoosts()
end

return HUDController
