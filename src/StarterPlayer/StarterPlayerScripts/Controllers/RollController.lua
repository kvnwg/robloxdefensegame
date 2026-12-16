-- RollController: the bottom roll bar (Reference pass).
--   RollUI.Bar (bottom-centre, within the middle ~50% of the screen, hidden in the lobby / build mode):
--     chip row:  [LeftSlot] [Coins] (ROLL hex) [Luck] [RightSlot]   (LeftSlot = AUTO toggle from
--                MonetizationController; RightSlot is empty since the RUN SHOP moved to the left rail, D12)
--     dark band: ODDS, TURRETS (3D turret, count of bag turrets), ROLL (hidden), STRUCTURES (3D shack, count of
--                bag structures), FOCUS. TURRETS / STRUCTURES open the item panel for that kind
--                (InventoryController.Toggle; user request 2026-12-14 "instead of bag, just have turrets, and
--                instead of build just have structures").
--   FOCUS: hides the rest of the HUD (player attribute HudHidden + other ScreenGuis held off, restored after)
--   and sets RollUI attribute Focus (RevealController dims the screen and shows the roll slot ~2x in the centre).
--   ROLL is blocked while RollUI.RevealUntil (written by RevealController) is in the future. Not enough
--   Coins / co-op terminal messages come from the server (RollService Notify).
--   Build-up glow: RollUI attributes BuildupColor / BuildupRainbow / BuildupStart / BuildupUntil / BuildupBeat
--   (RevealController) recolour the ROLL glow; the bar draws above the reveal dim meanwhile.
--   Tunables: Data.RollPresentation.Bar / Focus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)
local CoinFly = require(script.Parent.CoinFlyController)
local RevealController = require(script.Parent.RevealController)

local RollController = {}

function RollController:Start()
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequest = remotes:WaitForChild("RollRequest")
	local gui = UIKit.gui("RollUI")
	local B, FO = RP.Bar, RP.Focus

	local function num(name, default)
		return tonumber(player:GetAttribute(name)) or default or 0
	end

	---------------------------------------------------------------- bar
	local bar = UIKit.new("Frame", {
		Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -(B.BottomOffset or 6)),
		Size = UDim2.fromOffset(B.Width, B.ChipHeight + 8 + B.BandHeight), BackgroundTransparency = 1, Visible = false,
	}, gui)
	local barScale = UIKit.new("UIScale", {}, bar)
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local s = UIKit.hudScale(v)
		local w = math.min(B.Width, v.X * (B.MaxWidthFraction or 0.5) / s)
		bar.Size = UDim2.fromOffset(w, B.ChipHeight + 8 + B.BandHeight)
		barScale.Scale = s
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	-- feel pass: the bar slides off the bottom while a menu is open (player attribute MenuOpen, UIKit.trackMenu)
	local barHome = bar.Position
	local function slideBar()
		-- also away during a rare-pull cutscene (PullCutscene sets CutsceneUp)
		local away = player:GetAttribute("MenuOpen") == true or player:GetAttribute("CutsceneUp") == true
		local h = (B.ChipHeight + 8 + B.BandHeight) * barScale.Scale + 24
		TweenService:Create(bar, TweenInfo.new(away and 0.12 or 0.2, Enum.EasingStyle.Quad, away and Enum.EasingDirection.In or Enum.EasingDirection.Out), {
			Position = away and (barHome + UDim2.fromOffset(0, h)) or barHome,
		}):Play()
	end
	player:GetAttributeChangedSignal("MenuOpen"):Connect(slideBar)
	player:GetAttributeChangedSignal("CutsceneUp"):Connect(slideBar)

	-- chip row
	local chips = UIKit.new("Frame", {
		Name = "Chips", Size = UDim2.new(1, 0, 0, B.ChipHeight), BackgroundTransparency = 1,
	}, bar)
	local half = (B.CenterGap or 92) / 2
	local coinChip, coinsLabel = UIKit.chip(chips, "Coin", {
		Name = "Coins", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -half, 0.5, 0),
		Size = UDim2.fromOffset(B.ChipWidth, B.ChipHeight), BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.1,
	}, UIKit.Yellow)
	local luckChip, luckLabel = UIKit.chip(chips, "Luck", {
		Name = "Luck", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, half, 0.5, 0),
		Size = UDim2.fromOffset(B.ChipWidth, B.ChipHeight), BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.1,
	}, UIKit.Green)
	UIKit.new("Frame", {
		Name = "LeftSlot", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -half - B.ChipWidth - (B.ChipGap or 6), 0.5, 0),
		Size = UDim2.fromOffset(B.SlotWidth, B.SlotHeight), BackgroundTransparency = 1,
	}, chips)
	UIKit.new("Frame", {
		Name = "RightSlot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, half + B.ChipWidth + (B.ChipGap or 6), 0.5, 0),
		Size = UDim2.fromOffset(B.SlotWidth, B.SlotHeight), BackgroundTransparency = 1,
	}, chips)
	-- Jackpot spins (shop, user request 2026-12-15): a gold x1K / violet x10K button in the RightSlot while you have
	-- spins of that kind; a tap lands one as a Luck badge on your next roll (RollService:QueueJackpot).
	do
		local rightSlot = chips:FindFirstChild("RightSlot")
		local row = UIKit.new("Frame", { Name = "Jackpots", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, rightSlot)
		UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
			VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, row)
		for i, def in ipairs({
			{ Tier = "Jackpot", Attr = "Jackpots", Text = "x1K", Color = Color3.fromRGB(246, 168, 24), Tip = "Jackpot: x1000 Luck on your next roll" },
			{ Tier = "Mega", Attr = "MegaJackpots", Text = "x10K", Color = Color3.fromRGB(140, 70, 240), Tip = "Mega Jackpot: x10,000 Luck on your next roll" },
		}) do
			local btn = UIKit.button(row, {
				Name = "Use" .. def.Tier, Text = def.Text, Size = UDim2.fromOffset(B.SlotWidth, B.SlotHeight), BackgroundColor3 = def.Color,
				Max = 20, LayoutOrder = i, Visible = false, Tooltip = def.Tip,
			})
			local dot = UIKit.new("TextLabel", {
				Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(22, 22),
				BackgroundColor3 = UIKit.T.Color.Red, FontFace = UIKit.Fonts.Display, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
				Text = "", ZIndex = btn.ZIndex + 3,
			}, btn)
			UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			UIKit.stroke(dot, 2, UIKit.T.Color.Ink)
			local runState = ReplicatedStorage:WaitForChild("RunState")
			local function sync()
				local n = tonumber(player:GetAttribute(def.Attr)) or 0
				btn.Visible = n > 0 and runState:GetAttribute("IsCoop") ~= true -- solo only (D5)
				dot.Text = n > 99 and "99+" or tostring(n)
			end
			player:GetAttributeChangedSignal(def.Attr):Connect(sync)
			runState:GetAttributeChangedSignal("IsCoop"):Connect(sync)
			sync()
			btn.Activated:Connect(function()
				local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MonetizationRequest")
				task.spawn(function()
					local ok, okUse, msg = pcall(function() return remote:InvokeServer("UseJackpot", def.Tier) end)
					if not (ok and okUse) then
						local okN, NC = pcall(require, script.Parent.NotifyController)
						if okN and NC.Toast then NC.Toast(tostring(ok and msg or "Error"), "error") end
					end
				end)
			end)
		end
	end
	-- The Coin chip shows your Coins during a run (D17). Tapping it opens the RUN SHOP (RunShopPanel).
	local coinTap = UIKit.new("TextButton", {
		Name = "OpenRunShop", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20,
	}, coinChip)
	coinTap.Activated:Connect(function()
		local ok, PM = pcall(require, script.Parent.ProgressMenuController)
		if ok and PM.Toggle then PM.Toggle("RunShop") end
	end)
	UIKit.tooltip(coinTap, "Coins: yours to keep, from kills, wave clears and selling. Tap to open the Run Shop; save some for Dice and Upgrades.")
	CoinFly.SetTarget(coinChip)
	local function fmtLuck(v)
		return "x" .. NumberFormat.Short(v)
	end
	-- Coins counter: eases to the new value; after a kill it waits for the flying coins to land.
	-- Deferred so PolishFxController's kill hook (same Coins change) has started the fly first.
	local function updateCoins()
		local claim = CoinFly.TakeClaim()
		if claim then
			UIKit.numberTo(coinsLabel, num("Coins"), NumberFormat.Short, { Delay = claim.Delay, Seconds = claim.Seconds })
		else
			UIKit.numberTo(coinsLabel, num("Coins"), NumberFormat.Short, { Punch = coinChip })
		end
	end
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		task.defer(updateCoins)
	end)
	updateCoins()
	UIKit.tooltip(luckChip, function()
		local chain = num("LuckChain", 1)
		return "Total Luck: dice x upgrades x rebirths x Index x potions."
			.. (chain > 1 and (" Luck badges x" .. NumberFormat.Short(chain) .. " apply to your next roll.") or "")
	end)

	-- dark band
	local band = UIKit.new("Frame", {
		Name = "Band", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 0, B.BandHeight),
		BackgroundColor3 = B.BandColor, BorderSizePixel = 0,
	}, bar)
	UIKit.corner(band, 18)
	UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.14, B.BandTransparency or 0.3),
			NumberSequenceKeypoint.new(0.86, B.BandTransparency or 0.3), NumberSequenceKeypoint.new(1, 1),
		}),
	}, band)

	local function countBadge(parent, color)
		local f = UIKit.new("Frame", {
			Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.86, 0, 0.06, 0), Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = color or B.BadgeColor, BorderSizePixel = 0, Visible = false, ZIndex = 6,
		}, parent)
		UIKit.corner(f, 12)
		UIKit.new("UIStroke", { Thickness = 2, Color = UIKit.White, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local l = UIKit.label(f, { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), Max = 15, ZIndex = 7 })
		UIKit.new("UISizeConstraint", { MinSize = Vector2.new(24, 24) }, f)
		return function(n, text)
			f.Visible = (n or 0) > 0
			l.Text = text or (n > 99 and "99+" or tostring(n))
			f.Size = UDim2.fromOffset(math.max(24, 10 + #l.Text * 8), 24)
		end
	end

	-- UI theme: glossy colour block (lighter top, dark lip, faint checker, thick outline) with the icon breaking out
	-- of its top edge and a white label stroked in the block's dark shade over the bottom (like the left tiles)
	local function blockLabel(b, label, color, max, h)
		local l = UIKit.label(b, {
			Name = "Label", Text = label, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
			Size = UDim2.new(1, -4, h, 0), Max = max, ZIndex = 6, TextColor3 = Color3.new(1, 1, 1),
		})
		local st = l:FindFirstChild("TextStroke")
		if st then st.Color = color:Lerp(Color3.new(0, 0, 0), 0.62); st.Thickness = 2; st.Transparency = 0 end
		return l
	end
	local function bigButton(name, iconKey, label, x, tip, color, modelId)
		local b = UIKit.new("TextButton", {
			Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0.5, 4),
			Size = UDim2.fromOffset(B.ButtonWidth or (B.ButtonSize - 8), B.ButtonSize - 12), Text = "", AutoButtonColor = false, ZIndex = 3,
		}, band)
		UIKit.bevelFill(b, color, { Radius = UIKit.T.Radius.M, Thickness = 2.5, Outline = UIKit.T.Color.Ink, Lip = 0.14, Checker = 0.9 })
		UIKit.pressFx(b)
		local icon
		if modelId then
			-- a live 3D model breaking out of the top edge (the icon pack has no turret / structure picture)
			local MI = B.ModelIcon or {}
			icon = UIKit.modelIcon(b, modelId, {
				Name = "BlockIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, MI.Y or 0.18, 0),
				Size = UDim2.fromScale(MI.Size or 1.02, MI.Size or 1.02), ZIndex = 5, Ghost = true, Fallback = iconKey,
				Yaw = MI.Yaw, Pitch = MI.Pitch, Fit = MI.Fit, Sway = MI.Sway or 14, SwaySpeed = MI.SwaySpeed,
			})
			b.Activated:Connect(function()
				UIKit.spinModelIcon(icon, MI.PressSpin or 360)
			end)
		else
			icon = UIKit.glossIcon(b, iconKey, {
				Name = "BlockIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.22, 0), Size = UDim2.fromScale(0.86, 0.86),
				ZIndex = 5, Sparkles = false, GhostTransparency = 0.55,
			})
		end
		blockLabel(b, label, color, B.LabelSize or 14, 0.3)
		UIKit.tooltip(b, tip)
		return b, countBadge(b)
	end
	local function smallButton(name, iconKey, glyph, label, x, tip)
		local b = UIKit.new("TextButton", {
			Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0.5, 4),
			Size = UDim2.fromOffset(B.SmallSize, B.SmallSize - 6), Text = "", AutoButtonColor = false, ZIndex = 3,
		}, band)
		local color = B.SmallColor or Color3.fromRGB(104, 106, 120)
		UIKit.bevelFill(b, color, { Radius = UIKit.T.Radius.M, Thickness = 2.5, Outline = UIKit.T.Color.Ink, Lip = 0.14, Checker = 0.9 })
		local st = b:FindFirstChild("BevelStroke")
		UIKit.pressFx(b)
		if iconKey then
			UIKit.glossIcon(b, iconKey, {
				Name = "BlockIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.fromScale(0.7, 0.7),
				ZIndex = 5, Sparkles = false, GhostTransparency = 0.55,
			})
		else
			UIKit.label(b, {
				Text = glyph or "?", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromScale(0.7, 0.58),
				Max = 30, ZIndex = 4, NoStroke = true,
			})
		end
		blockLabel(b, label, color, 11, 0.3)
		UIKit.tooltip(b, tip)
		return b, st
	end

	local turretsBtn, setTurretCount = bigButton("TurretsButton", "Turret", "TURRETS", B.ButtonX or 0.27,
		"Turrets: the turrets in your bag. Place, sell or reroll them.", B.TurretsColor or Color3.fromRGB(200, 126, 52), B.TurretsModel)
	local structuresBtn, setStructureCount = bigButton("StructuresButton", "Structure", "STRUCTURES", 1 - (B.ButtonX or 0.27),
		"Structures: walls, rooms, platforms and spiked rings in your bag. Place or sell them.",
		B.StructuresColor or Color3.fromRGB(58, 130, 220), B.StructuresModel)
	local oddsBtn = smallButton("OddsButton", "Odds", nil, "ODDS", B.SmallX or 0.075, "Odds: every item's chance at your current Luck")
	local focusBtn, focusStroke = smallButton("FocusButton", "Range", nil, "FOCUS", 1 - (B.SmallX or 0.075),
		"Focus: hide the HUD and watch your rolls big in the centre")

	-- ROLL: dark hexagon with a dice icon and a soft pulsing glow
	local rollBtn = UIKit.new("TextButton", {
		Name = "RollButton", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, B.RollY or 30),
		Size = UDim2.fromOffset(B.RollSize, B.RollSize), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4,
	}, band)
	UIKit.pressFx(rollBtn)
	UIKit.tooltip(rollBtn, "Roll for a random turret or structure (or a Luck multiplier)")
	local glows = {}
	for i, k in ipairs({ 1.75, 1.4 }) do
		local g = UIKit.new("Frame", {
			Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k),
			BackgroundColor3 = B.RollGlow, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4,
		}, rollBtn)
		UIKit.corner(g, 999)
		UIKit.new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
			}),
		}, g)
		glows[i] = { f = g, k = k }
	end
	local glowScale = UIKit.new("UIScale", {}, glows[1].f)
	local _, rimBars = RevealController.Hexagon(rollBtn, B.RollRim, 1, 5)
	local _, bodyBars = RevealController.Hexagon(rollBtn, B.RollBody, 0.84, 5)
	local function paint(bars, c)
		for _, b in ipairs(bars) do
			b.BackgroundColor3 = c
		end
	end
	local dice = UIKit.icon(rollBtn, "Roll", {
		Name = "RollIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 6,
	})
	UIKit.label(rollBtn, {
		Name = "Title", Text = "ROLL", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.9, 0.3), Max = 22, ZIndex = 7,
	})
	local costLabel = UIKit.label(rollBtn, {
		Name = "Cost", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1.5, 0, 0, 17),
		TextColor3 = UIKit.Yellow, Max = 15, ZIndex = 7,
	})
	local setFree = countBadge(rollBtn, B.FreeColor)
	-- rolls are free and automatic (user decision 2026-12-13): no ROLL button, AUTO pauses/resumes
	rollBtn.Visible = B.ShowRollButton == true

	-- EQUIP BEST (user request 2026-12-13): big gold button where ROLL used to be. Since 2026-12-14 it puts your best
	-- bag turrets in the turret hotbar above the bar (TurretHotbarController); you drag them onto the map.
	local EB = B.EquipBest or {}
	local equipBtn = UIKit.button(band, {
		Name = "EquipBestButton", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, B.RollY or 30),
		Size = UDim2.fromOffset(EB.Width or 128, EB.Height or 54), BackgroundColor3 = UIKit.Yellow, Text = "", ZIndex = 4,
		Tooltip = "Equip best: put your strongest turrets in the hotbar, then drag them onto the map (drop on a turret to swap)",
	})
	UIKit.studs(equipBtn) -- big button studs (HUD restyle round 2), under the labels (ZIndex 6)
	local equipTitle = UIKit.label(equipBtn, {
		Name = "Title", Text = "EQUIP BEST", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5),
		Size = UDim2.new(1, -10, 0.5, 0), Max = 22, ZIndex = 6, TextColor3 = Color3.new(1, 1, 1),
	})
	local limitLabel = UIKit.label(equipBtn, {
		Name = "Limits", Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7),
		Size = UDim2.new(1, -10, 0.28, 0), Max = 13, ZIndex = 6, Body = true, TextColor3 = Color3.new(1, 1, 1),
	})
	for _, l in ipairs({ equipTitle, limitLabel }) do
		local st = l:FindFirstChild("TextStroke")
		if st then st.Color = UIKit.T.Color.GoldDeep:Lerp(Color3.new(0, 0, 0), 0.25); st.Thickness = l == equipTitle and 2.5 or 1.5; st.Transparency = 0 end
	end
	local equipGlow = UIKit.new("UIStroke", { Thickness = 0, Color = UIKit.Yellow, Transparency = 0.3 }, equipBtn)
	equipGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local function refreshLimits()
		local t, tl = player:GetAttribute("TurretsPlaced") or 0, player:GetAttribute("TurretLimit") or 3
		local st, sl = player:GetAttribute("StructuresPlaced") or 0, player:GetAttribute("StructureLimit") or 3
		limitLabel.Text = ("Turrets %d/%d  ·  Structures %d/%d"):format(t, tl, st, sl)
	end
	for _, k in ipairs({ "TurretsPlaced", "TurretLimit", "StructuresPlaced", "StructureLimit" }) do
		player:GetAttributeChangedSignal(k):Connect(refreshLimits)
	end
	refreshLimits()
	task.spawn(function()
		while equipBtn.Parent do
			-- soft pulse so the button is always noticed
			local a = 0.5 + 0.5 * math.sin(os.clock() * 3)
			equipGlow.Thickness = 2 + 3 * a
			equipGlow.Transparency = 0.2 + 0.5 * a
			task.wait(1 / 30)
		end
	end)
	local equipBusy = false
	equipBtn.Activated:Connect(function()
		if equipBusy then return end
		equipBusy = true
		pcall(require(script.Parent.TurretHotbarController).EquipBest)
		equipBusy = false
	end)

	---------------------------------------------------------------- bag counts per kind
	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		local turrets, structures = 0, 0
		if type(list) == "table" then
			for _, e in ipairs(list) do
				local it = type(e) == "table" and ItemCatalog.ById[e.ItemId]
				if it and it.Category == "Turret" then
					turrets += 1
				elseif it and it.Category == "Structure" then
					structures += 1
				end
			end
		end
		setTurretCount(turrets)
		setStructureCount(structures)
	end)

	---------------------------------------------------------------- focus mode
	local focusOn = false
	local heldOff = {} -- [ScreenGui] = true: turned off by focus mode, restored after
	local keep = {}
	for _, n in ipairs(FO.KeepGuis or {}) do
		keep[n] = true
	end
	keep.HUD = true -- the HUD hides itself through the HudHidden attribute
	local function holdOff()
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and not keep[g.Name] and not g:GetAttribute("KeepInFocus") then
				g.Enabled = false
				heldOff[g] = true
			end
		end
	end
	local refresh -- forward
	local function setFocus(on)
		if on == focusOn then
			return
		end
		focusOn = on
		gui:SetAttribute("Focus", on)
		player:SetAttribute("HudHidden", on)
		if on then
			holdOff()
		else
			for g in pairs(heldOff) do
				if g.Parent then
					g.Enabled = true
				end
			end
			table.clear(heldOff)
		end
		turretsBtn.Visible = not on
		structuresBtn.Visible = not on
		oddsBtn.Visible = not on
		focusStroke.Color = on and UIKit.Yellow or UIKit.Stroke
		focusStroke.Thickness = on and 3 or 2
		if refresh then
			refresh()
		end
	end
	focusBtn.Activated:Connect(function()
		-- the RollUI attribute is the truth (anything else that set it can't leave the button stuck)
		focusOn = gui:GetAttribute("Focus") == true
		setFocus(not focusOn)
	end)

	---------------------------------------------------------------- state
	local function revealing()
		return os.clock() < (tonumber(gui:GetAttribute("RevealUntil")) or 0)
	end
	local function affordable()
		return num("FreeRolls") > 0 or num("RollCost", 0) <= 0 or num("Coins") >= num("RollCost", 0)
	end
	local autoOn = false

	refresh = function()
		local state = runState:GetAttribute("State")
		-- gui.Enabled is false while build mode / the build tray is open (BuildUI); the buttons other
		-- controllers pin to the bar (UPGRADES, AUTO) follow bar.Visible.
		local inRun = (state == "Intermission" or state == "Wave") and runState:GetAttribute("Mode") ~= "Lobby"
		bar.Visible = inRun and gui.Enabled
		if focusOn and not bar.Visible then
			setFocus(false)
			return
		end
		UIKit.numberTo(luckLabel, num("Luck", 1), fmtLuck)
		autoOn = player:GetAttribute("AutoRollOn") == true
		costLabel.TextColor3 = UIKit.Yellow
		costLabel.Text = (num("FreeRolls") > 0 or num("RollCost", 0) <= 0) and "FREE" or (NumberFormat.Short(num("RollCost", 0)) .. " Coins")
		setFree(num("FreeRolls"), num("FreeRolls") > 0 and ("FREE " .. NumberFormat.Short(num("FreeRolls"))) or nil)
		local ok = affordable()
		paint(rimBars, ok and B.RollRim or B.RollRimOff)
		dice.ImageTransparency = ok and 0 or 0.35
	end

	for _, name in ipairs({ "Coins", "Luck", "LuckChain", "RollCost", "InventoryCount", "InventoryMax", "AutoRollOn", "FreeRolls" }) do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	runState:GetAttributeChangedSignal("State"):Connect(refresh)
	runState:GetAttributeChangedSignal("Mode"):Connect(refresh)
	gui:GetPropertyChangedSignal("Enabled"):Connect(refresh)

	---------------------------------------------------------------- glow (pulse + reveal build-up colour)
	local baseDisplayOrder = gui.DisplayOrder
	local function updateGlow(now)
		local untilT = tonumber(gui:GetAttribute("BuildupUntil")) or 0
		local start = tonumber(gui:GetAttribute("BuildupStart")) or 0
		local fade = RP.Buildup.RollBarFadeOut or 0.5
		local building = untilT > 0 and now < untilT + fade
		local color, a
		if building then
			color = gui:GetAttribute("BuildupColor")
			if typeof(color) ~= "Color3" then
				color = UIKit.White
			end
			if gui:GetAttribute("BuildupRainbow") then
				color = UIKit.hue(now, 0.9)
			end
			if now < untilT then
				a = 0.4 + 0.6 * math.clamp((now - start) / math.max(untilT - start, 0.05), 0, 1)
			else
				a = math.clamp(1 - (now - untilT) / fade, 0, 1)
			end
			gui.DisplayOrder = 21 -- above the reveal dim
		else
			if gui.DisplayOrder ~= baseDisplayOrder then
				gui.DisplayOrder = baseDisplayOrder
			end
			local ok = affordable()
			color = autoOn and B.AutoGlow or B.RollGlow
			a = ok and 0.5 + 0.5 * math.sin(now * (B.GlowPulse or 2.2)) or -1
		end
		local beat = tonumber(gui:GetAttribute("BuildupBeat")) or 0
		local punch = math.max(0, 1 - (now - beat) / 0.25)
		for i, g in ipairs(glows) do
			g.f.BackgroundColor3 = color
			if a < 0 then
				g.f.BackgroundTransparency = 1
			elseif building then
				g.f.BackgroundTransparency = 1 - 0.75 * a / i
			else
				g.f.BackgroundTransparency = (B.GlowMax or 0.82) - ((B.GlowMax or 0.82) - (B.GlowMin or 0.62)) * a + (i - 1) * 0.06
			end
		end
		glowScale.Scale = 1 + 0.06 * math.max(a, 0) + 0.12 * punch
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		updateGlow(os.clock())
		if acc >= 0.25 then
			acc = 0
			refresh()
			if focusOn then
				holdOff()
			end
		end
	end)

	---------------------------------------------------------------- input
	local lastPress = 0
	rollBtn.Activated:Connect(function()
		local now = os.clock()
		if revealing() or now - lastPress < (B.PressGap or 0.3) then
			return
		end
		lastPress = now
		-- the server checks Coins and the co-op terminal and answers with a Notify when it refuses
		rollRequest:FireServer()
		if affordable() then
			AudioController.Play("RollWhoosh")
		end
	end)

	local function toggle(name, other)
		local target, otherGui = pg:WaitForChild(name), pg:WaitForChild(other)
		target.Enabled = not target.Enabled
		if target.Enabled then
			otherGui.Enabled = false
		end
	end
	-- TURRETS / STRUCTURES: the item panel for that kind (tap the same button again to close it)
	local function openKind(category)
		local odds = pg:FindFirstChild("OddsUI")
		if odds then
			odds.Enabled = false
		end
		require(script.Parent.InventoryController).Toggle(category)
	end
	turretsBtn.Activated:Connect(function()
		openKind("Turret")
	end)
	structuresBtn.Activated:Connect(function()
		openKind("Structure")
	end)
	oddsBtn.Activated:Connect(function()
		toggle("OddsUI", "InventoryUI")
	end)

	refresh()
end

return RollController
