-- Left HUD (reference pass): the big gold Coins number with a coin icon bottom-left (top-left above the tiles on
-- touch, clear of the thumbstick) with a Luck / boost line under it, shown outside runs (in a run the roll bar's
-- Coin chip shows Coins, D17), and a column of glossy menu tiles (Shop, Rebirth, Index, Upgrade, Spin) that open one
-- panel at a time. Daily and Settings panels are built here too (no tile: the HUD's Claim pill and gear open them).
-- ProgressMenuController.Open(name) / .Toggle(name) / .Close(name) / .IsOpen(name) open panels from other controllers.
-- Tiles with a Dot show a red "!" badge (player attribute true / above 0, or a function) and bounce when it
-- appears. Tunables: Data.UI.Hud.Coins / .Tiles.
-- Menus as tabs (user requests 2026-12-17: "put ur stats information into index", "put quests into a tab in index as
-- well", "boosts and spin should be in the same icon, different tabs", "same with dice and upgrades"): a tile with Tabs
-- opens one window whose tab names sit in its title bar (PanelKit.tabStrip); the other tabs' panels are built as pages
-- inside it (PanelKit.make Page). Index: Index | Stats (in a run only: RunStatsPanel) | Quests. Upgrade: Upgrades |
-- Dice (on the upgrade screen's top bar). Spin: Lucky Spin | Boosts. A tab's name still opens it from anywhere
-- (Open("RunStats") from the Coin chip, Toggle("Quests") from the Claim pill), and a tile opens its first tab.
-- A tab with a Dot gets its own red "!" and lights its tile's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)
local TileIconMotion = require(script.Parent.TileIconMotion)
local ProfileController = require(script.Parent.ProfileController)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local ProgressMenuController = {}

local HUD = UIData.Hud
local TC = HUD.Tiles
local CC = HUD.Coins
local player = Players.LocalPlayer

local function isTouch()
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function spinReady()
	if (tonumber(player:GetAttribute("SpinTickets")) or 0) > 0 then return true end -- extra spins (daily rewards)
	local at = tonumber(player:GetAttribute("NextSpinAt"))
	return at ~= nil and workspace:GetServerTimeNow() >= at
end

-- in a run that can still be played (the Stats tile only shows here)
local function inRunNow()
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	if not rs or rs:GetAttribute("Mode") == "Lobby" then return false end
	local s = rs:GetAttribute("State")
	return s == "Intermission" or s == "Wave" or s == "AugmentPick"
end

-- Boosts tile dot: a potion is waiting in the bag and none of its kind is running
local function boostWaiting()
	for id in pairs(require(game:GetService("ReplicatedStorage").Shared.Data.GameConfig).Potions) do
		if (tonumber(player:GetAttribute("Potion_" .. id)) or 0) > 0 and (tonumber(player:GetAttribute("Boost_" .. id)) or 0) <= 0 then
			return true
		end
	end
	return false
end

-- Rebirth tab (and Upgrade tile) dot: unspent Rebirth Points, or the next rebirth's step is met
local function rebirthWaiting()
	return (tonumber(player:GetAttribute("RebirthPoints")) or 0) > 0 or player:GetAttribute("RebirthReady") == true
		or ProfileController.Get().RebirthCan == true
end

local function questsWaiting()
	local v = player:GetAttribute("ProgressClaimable")
	return v == true or (type(v) == "number" and v > 0)
end

local DEFS = {
	{ Name = "Shop", Text = "Shop", Module = "ShopPanel", Icon = "Shop", Tip = "Shop: game passes and items" },
	{ Name = "Index", Text = "Index", Module = "IndexPanel", Icon = "Index", Dot = questsWaiting, DotAttrs = { "ProgressClaimable" },
		Tip = "Index: everything you have rolled, this run's stats, and quests",
		Tabs = {
			{ Name = "Index", Text = "Index", Tip = "Everything you have rolled. Complete sections for Luck boosts" },
			{ Name = "RunStats", Text = "Stats", Module = "RunStatsPanel", Show = inRunNow,
				Tip = "This run: your Luck, Coins, kills and strongest turret" },
			{ Name = "Quests", Text = "Quests", Module = "QuestsPanel", Dot = questsWaiting,
				Tip = "Quests, achievements, titles and roll skins" },
		} },
	-- Rebirth is the third tab here (user 2026-12-18, "where do i even rebirth anymore? it should be a tab in
	-- upgrades"); it was its own tile in the left column, hidden during runs, and looked gone. The tab shows in runs too
	-- (progress to the next rebirth; its button reads "Finish run"), and its red dot also shows on the Upgrade tile.
	{ Name = "Upgrades", Text = "Upgrade", Module = "UpgradesPanel", Icon = "Upgrades",
		Dot = rebirthWaiting, DotAttrs = { "RebirthPoints", "RebirthReady" },
		Tip = "Upgrades, dice and rebirth: permanent Luck, Coins, damage, health, speed and more",
		Tabs = {
			{ Name = "Upgrades", Text = "Upgrades", Color = Color3.fromRGB(58, 176, 74), Tip = "The upgrade tree" },
			{ Name = "Dice", Text = "Dice", Module = "DicePanel", Color = Color3.fromRGB(140, 72, 236),
				Tip = "Dice Shop: buy and equip dice for more Luck" },
			{ Name = "Rebirth", Text = "Rebirth", Module = "RebirthPanel", Color = Color3.fromRGB(226, 52, 70),
				Dot = rebirthWaiting,
				Tip = "Rebirth: reset Coins, dice and upgrades for a permanent Luck and Coins bonus" },
		} },
	{ Name = "Spin", Text = "Spin", Module = "SpinPanel", Icon = "Spin",
		Dot = function() return spinReady() or boostWaiting() end, DotAttrs = { "SpinTickets" },
		Tip = "Lucky Spin and your boosts",
		Tabs = {
			{ Name = "Spin", Text = "Lucky Spin", Dot = spinReady, Tip = "One free spin every day" },
			{ Name = "Boosts", Text = "Boosts", Module = "BoostsPanel", Dot = boostWaiting,
				Tip = "Drink Luck, Coin, Speed and Mutation potions" },
		} },
	-- no tile: opened by the HUD's Claim pill / gear
	{ Name = "Daily", Module = "DailyPanel", NoTile = true },
	{ Name = "Settings", Module = "SettingsPanel", NoTile = true },
}

-- Menu tile (feel pass, reference): saturated glossy square per function (Data.UI.Hud.Tiles.Colors; Shop is an
-- animated rainbow), thick dark outline, faint checker, gloss band on the top half, big icon breaking out of the
-- top edge, bold white label with a dark outline, red ! badge with a pulsing halo.
local rainbowTiles = {}
local function makeTile(parent, d, order)
	local T = UIKit.T
	local cols = TC.Colors[d.Name]
	local b = UIKit.new("TextButton", {
		Name = "Tile_" .. d.Name, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, LayoutOrder = order, ZIndex = 2,
	}, parent)
	UIKit.corner(b, TC.Radius)
	local outline = UIKit.stroke(b, 2, TC.Outline)
	outline.Thickness = TC.OutlineThickness
	if cols == "Rainbow" then
		local keys = {}
		for i, c in ipairs(TC.Rainbow) do
			keys[i] = ColorSequenceKeypoint.new((i - 1) / (#TC.Rainbow - 1), c)
		end
		local g = UIKit.new("UIGradient", { Name = "Fill", Rotation = 35, Color = ColorSequence.new(keys) }, b)
		table.insert(rainbowTiles, g)
	else
		cols = type(cols) == "table" and cols or { T.Color.Raised, T.Color.Panel }
		UIKit.new("UIGradient", { Name = "Fill", Rotation = 90, Color = ColorSequence.new(cols[1], cols[2]) }, b)
	end
	UIKit.checker(b, { Cell = 8, Color = Color3.new(1, 1, 1), Transparency = TC.Checker, Radius = TC.Radius, ZIndex = 3 })
	-- gloss: soft white band over the top half
	local gloss = UIKit.new("Frame", {
		Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = TC.Gloss, BorderSizePixel = 0,
		Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 0.46, 0), ZIndex = 3, Active = false,
	}, b)
	UIKit.corner(gloss, TC.Radius - 3)
	UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.7) }, gloss)
	-- big icon over a dark ghost, breaking out of the top edge
	local iconHolder = UIKit.glossIcon(b, d.Icon, {
		Name = "TileIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -7),
		Size = UDim2.new(0.86, 0, 0.74, 0), ZIndex = 4, Sparkles = false, GhostTransparency = 0.55,
	})
	local lbl = UIKit.label(b, {
		Name = "TileLabel", Text = d.Text, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, -4, 0.27, 0), Max = 14, ZIndex = 6, TextColor3 = Color3.new(1, 1, 1),
	})
	local lst = lbl:FindFirstChild("TextStroke")
	if lst then lst.Color = TC.Outline; lst.Thickness = 1.8; lst.Transparency = 0 end
	UIKit.labelFx(lbl, { Group = "Rail" }) -- label motion (user 2026-12-16)
	-- shine kept as an invisible gradient (the idle sweep is retired: too busy)
	local shine = UIKit.new("Frame", {
		Name = "Shine", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 6, Active = false,
	}, b)
	local shineGrad = UIKit.new("UIGradient", { Offset = Vector2.new(-1.2, 0) }, shine)
	-- hover: brighten the gloss a touch
	b.MouseEnter:Connect(function() gloss.BackgroundTransparency = TC.Gloss - 0.12 end)
	b.MouseLeave:Connect(function() gloss.BackgroundTransparency = TC.Gloss end)
	-- red badge
	local dot = UIKit.new("TextLabel", {
		Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = T.Color.Red, Text = "!", FontFace = UIKit.Fonts.Display, TextScaled = true,
		TextColor3 = T.Color.Text, ZIndex = 8, Visible = false,
	}, b)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	UIKit.stroke(dot, 2, Color3.new(1, 1, 1))
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, dot)
	-- pulsing halo behind the badge (animated in the ticker)
	local halo = UIKit.new("Frame", {
		Name = "Halo", AnchorPoint = dot.AnchorPoint, Position = dot.Position, Size = dot.Size,
		BackgroundColor3 = T.Color.Red, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 7, Visible = false,
	}, b)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, halo)
	UIKit.new("UIScale", { Name = "HaloScale" }, halo)
	UIKit.pressFx(b)
	if d.Tip then UIKit.tooltip(b, d.Tip) end
	TileIconMotion.Attach(b, d.Name, iconHolder)
	return b, dot, shineGrad
end

local function bounce(b)
	local sc = b:FindFirstChild("PressScale") or UIKit.new("UIScale", { Name = "PressScale" }, b)
	sc.Scale = TC.BounceScale
	TweenService:Create(sc, TweenInfo.new(TC.BounceSeconds, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function ProgressMenuController:Start()
	local gui = UIKit.gui("ProgressUI")
	local runState = ReplicatedStorage:WaitForChild("RunState")

	---------------------------------------------------------------- Coins block
	local cashBlock = UIKit.new("Frame", {
		Name = "CoinsBlock", BackgroundTransparency = 1, Size = UDim2.fromOffset(CC.Width, CC.Height + CC.SubHeight),
	}, gui)
	local cashScale = UIKit.new("UIScale", { Name = "HudScale" }, cashBlock)
	local textX = CC.IconSize + CC.IconGap
	UIKit.icon(cashBlock, "Coin", {
		Name = "CoinIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(0, CC.Height / 2),
		Size = UDim2.fromOffset(CC.IconSize, CC.IconSize),
	})
	local cashLabel = UIKit.label(cashBlock, {
		Name = "Coins", Text = "0", Position = UDim2.fromOffset(textX, 0), Size = UDim2.fromOffset(CC.Width - textX, CC.Height),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CC.Color, Max = CC.TextSize,
	})
	local cs = cashLabel:FindFirstChild("TextStroke")
	if cs then cs.Color = CC.Stroke; cs.Thickness = CC.StrokeThickness end
	local cashGrad = UIKit.new("UIGradient", { Rotation = 90 }, cashLabel)
	local subLabel = UIKit.label(cashBlock, {
		Name = "Sub", Position = UDim2.fromOffset(textX + 2, CC.Height - 6), Size = UDim2.fromOffset(CC.Width - textX, CC.SubHeight),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CC.SubColor, Max = CC.SubSize,
	})
	UIKit.tooltip(cashLabel, "Coins: yours to keep. Every monster you defeat pays some (bigger monsters, later waves and harder worlds pay more), plus wave clears, boss bounties and daily rewards. Spend them on Dice and Upgrades.")
	cashGrad.Color = ColorSequence.new(Color3.fromRGB(255, 244, 190), Color3.new(1, 1, 1))
	cashGrad.Enabled = true

	local function cashText(v)
		return NumberFormat.Short(v)
	end
	local function refreshCash()
		UIKit.numberTo(cashLabel, ProfileController.Coins(), cashText, { Punch = cashLabel })
	end

	-- sliding rainbow on the Luck line while a chain or a boost is running (reference: "999x luck")
	local subRainbow = UIKit.new("UIGradient", { Name = "Rainbow", Enabled = false }, subLabel)
	local function refreshSub()
		local boost, boostName = 0, nil
		for id, def in pairs(require(game:GetService("ReplicatedStorage").Shared.Data.GameConfig).Potions) do
			if (tonumber(player:GetAttribute("Boost_" .. id)) or 0) > 0 then
				boost += 1
				boostName = def.Short
			end
		end
		local state = runState:GetAttribute("State") or "Idle"
		local inRun = runState:GetAttribute("Mode") == "Run" or state ~= "Idle"
		local luck = tonumber(player:GetAttribute("Luck"))
		local chain = tonumber(player:GetAttribute("LuckChain")) or 1
		local parts = {}
		if inRun and luck then
			table.insert(parts, "Luck x" .. NumberFormat.Short(luck))
			if chain > 1 then table.insert(parts, "Chain x" .. NumberFormat.Short(chain)) end
		else
			-- lobby: your Luck from dice, upgrades, rebirths and the Index (set by the server), then rebirths
			local reb = tonumber(ProfileController.Get().Rebirths) or 0
			table.insert(parts, "Luck x" .. NumberFormat.Short(luck or 1))
			if reb > 0 then table.insert(parts, "Rebirths " .. reb) end
		end
		if boost == 1 then
			table.insert(parts, boostName .. " active!")
		elseif boost > 1 then
			table.insert(parts, boost .. " boosts active!")
		end
		subLabel.Text = table.concat(parts, "  \u{2022}  ")
		local fancy = boost > 0 or (inRun and chain > 1)
		subRainbow.Enabled = fancy
		subLabel.TextColor3 = fancy and Color3.new(1, 1, 1) or CC.SubColor
	end

	---------------------------------------------------------------- tile rail
	local rail = UIKit.new("Frame", {
		Name = "LeftRail", BackgroundTransparency = 1, Size = UDim2.fromOffset(TC.Size * 2 + TC.Gap, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, gui)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, rail)
	local railScale = UIKit.new("UIScale", { Name = "RailScale" }, rail)
	-- the tiles are placed by placeTiles (below), not a UIGridLayout: a last row that isn't full (5 tiles in 2 columns
	-- in the lobby) sits centred under the others instead of hanging off the left
	local grid = UIKit.new("Frame", {
		Name = "Menu", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2,
	}, rail)
	local placeTiles -- set once the tiles exist

	-- home positions; on touch the rail and Coins block slide off the left edge while a menu is open (railAway)
	local railHome, cashHome = rail.Position, cashBlock.Position
	local railOut = false
	local function awayOffset()
		local w = math.max(rail.AbsoluteSize.X, cashBlock.AbsoluteSize.X)
		return UDim2.fromOffset(-(w + (TC.AwayPad or 16)), 0)
	end
	local function placeRail(animate)
		local away = isTouch() and player:GetAttribute("MenuOpen") == true
		local rp = away and (railHome + awayOffset()) or railHome
		local cp = away and (cashHome + awayOffset()) or cashHome
		if animate and away ~= railOut then
			local info = TweenInfo.new(away and (TC.AwaySeconds or 0.14) or (TC.BackSeconds or 0.22), Enum.EasingStyle.Quad,
				away and Enum.EasingDirection.In or Enum.EasingDirection.Out)
			TweenService:Create(rail, info, { Position = rp }):Play()
			TweenService:Create(cashBlock, info, { Position = cp }):Play()
		else
			rail.Position, cashBlock.Position = rp, cp
		end
		if away then UIKit.hideTooltip() end
		railOut = away
	end
	local function layout()
		local s = UIKit.hudScale()
		railScale.Scale = s
		cashScale.Scale = s
		local cols = isTouch() and TC.TouchColumns or TC.Columns
		rail.Size = UDim2.fromOffset(TC.Size * cols + TC.Gap * (cols - 1), 0)
		if isTouch() then
			-- top-left, stacked: Coins (outside runs), then the tiles (clear of the thumbstick zone)
			cashBlock.AnchorPoint = Vector2.new(0, 0)
			cashHome = UDim2.fromOffset(10, 2)
			rail.AnchorPoint = Vector2.new(0, 0)
			railHome = UDim2.fromOffset(8, inRunNow() and 2 or 2 + (CC.Height + CC.SubHeight) * s + 4)
		else
			cashBlock.AnchorPoint = Vector2.new(0, 1)
			cashHome = UDim2.new(0, 14, 1, -8)
			rail.AnchorPoint = Vector2.new(0, 0.5)
			railHome = UDim2.new(0, 8, TC.CenterY, 0)
		end
		if placeTiles then placeTiles() end
		placeRail(false)
	end
	player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
		placeRail(true)
	end)
	local function applyHidden()
		local hidden = player:GetAttribute("HudHidden") == true
		rail.Visible = not hidden
		cashBlock.Visible = not hidden and not inRunNow() -- in a run the roll bar's Coin chip shows Coins (D17)
		if hidden then UIKit.hideTooltip() end
		if cashBlock.Visible then refreshCash() end
		layout()
	end
	player:GetAttributeChangedSignal("HudHidden"):Connect(applyHidden)
	for _, a in ipairs({ "State", "Mode" }) do runState:GetAttributeChangedSignal(a):Connect(applyHidden) end
	task.defer(applyHidden)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()

	---------------------------------------------------------------- panels
	local panels = {}
	local groups = {} -- host name -> { Def, Host, Strip, Tabs = { { Def, Built } }, Active }
	local tabOf = {} -- tab name -> host name (a tab that is another panel)

	local function dotOn(d)
		if type(d.Dot) == "function" then
			local ok, v = pcall(d.Dot)
			return ok and v == true
		end
		local v = player:GetAttribute(d.Dot)
		return v == true or (type(v) == "number" and v > 0)
	end
	local function tabShown(td)
		if not td.Show then return true end
		local ok, v = pcall(td.Show)
		return ok and v == true
	end

	-- show the group's tab `name`: its page (or the host's own content), the strip, and refresh what now shows
	local function selectTab(g, name, fresh)
		g.Active = name
		local hostOn = g.Built.Frame.Visible
		for _, t in ipairs(g.Tabs) do
			if t.Built then t.Built.Frame.Visible = hostOn and t.Def.Name == name end
		end
		if g.Host.OnTab then pcall(g.Host.OnTab, name, name == g.Tabs[1].Def.Name) end
		g.Strip.Set(name)
		if hostOn and fresh then
			for _, t in ipairs(g.Tabs) do
				if t.Def.Name == name and t.Built and t.Built.Refresh then pcall(t.Built.Refresh) end
			end
		end
	end

	-- open(name, toggle): name is a tile's panel or a tab. A tab's name switches an open window to that tab; the tile's
	-- name (a window) keeps whatever tab shows. toggle closes it when it is already what shows.
	local function open(name, toggle)
		local hostName = tabOf[name] or name
		local target = panels[hostName]
		if not target then return end
		local g = groups[hostName]
		local wasOpen = target.Frame.Visible
		local tab = nil
		if g then
			if tabOf[name] then
				tab = name
			elseif wasOpen then
				tab = g.Active
			else
				tab = g.Tabs[1].Def.Name
			end
		end
		if wasOpen and g and g.Active ~= tab then
			selectTab(g, tab, true) -- already open on another tab: switch, keep the window
			return
		end
		if wasOpen and not toggle then return end
		for _, p in pairs(panels) do
			p.Frame.Visible = false
		end
		if not wasOpen then
			if g then selectTab(g, tab, false) end
			pcall(target.Refresh)
			target.Frame.Visible = true
		end
	end

	-- a group's tab pages, built inside its host window
	local function buildGroup(d, built)
		local host = built.Host
		if not host then
			local okH, h = pcall(require(script.Parent.PanelKit).host, built.Frame)
			host = okH and h or nil
		end
		if not host or not host.Bar then
			warn("[ProgressMenu] " .. d.Name .. " can't host tabs")
			return
		end
		local g = { Def = d, Built = built, Host = host, Tabs = {}, Active = d.Tabs[1].Name }
		for _, td in ipairs(d.Tabs) do
			local entry = { Def = td }
			if td.Module then
				local okT, page = pcall(function()
					return require(script.Parent[td.Module]).Build(gui, { Page = host.Pages, Top = host.Top })
				end)
				if okT and type(page) == "table" and page.Frame then
					entry.Built = page
					panels[td.Name] = nil
					tabOf[td.Name] = d.Name
				else
					warn("[ProgressMenu] failed to build tab " .. td.Module .. ": " .. tostring(page))
				end
			end
			table.insert(g.Tabs, entry)
		end
		g.Strip = require(script.Parent.PanelKit).tabStrip(host.Bar, d.Tabs, {
			Mode = host.Mode, Width = host.TabWidth, OnSelect = function(name)
				if g.Active ~= name then selectTab(g, name, true) end
			end,
		})
		if host.OnStrip then pcall(host.OnStrip, g.Strip) end
		-- the window opens or closes: its active page with it
		built.Frame:GetPropertyChangedSignal("Visible"):Connect(function()
			for _, t in ipairs(g.Tabs) do
				if t.Built then t.Built.Frame.Visible = built.Frame.Visible and t.Def.Name == g.Active end
			end
			if built.Frame.Visible then
				for _, t in ipairs(g.Tabs) do
					if t.Def.Name == g.Active and t.Built and t.Built.Refresh then pcall(t.Built.Refresh) end
				end
			end
		end)
		groups[d.Name] = g
		selectTab(g, g.Active, false)
	end

	local tiles = {}
	local order = 0
	for _, d in ipairs(DEFS) do
		local ok, built = pcall(function()
			return require(script.Parent[d.Module]).Build(gui)
		end)
		if ok and type(built) == "table" and built.Frame then
			panels[d.Name] = built
			UIKit.trackMenu(built.Frame, built.Frame:FindFirstAncestorOfClass("ScreenGui") ~= gui and built.Frame:FindFirstAncestorOfClass("ScreenGui") or nil)
			if d.Tabs then buildGroup(d, built) end
		else
			warn("[ProgressMenu] failed to build " .. d.Module .. ": " .. tostring(built))
		end
		if not d.NoTile then
			order += 1
			local b, dot, shineGrad = makeTile(grid, d, order)
			b.Activated:Connect(function()
				if panels[d.Name] then open(d.Name, true) end
			end)
			local t = { Def = d, Button = b, Dot = dot, Shine = shineGrad, NextShine = os.clock() + 1 + order * 0.35 }
			table.insert(tiles, t)
		end
	end

	-- rows of `cols` shown tiles, the last row centred
	placeTiles = function()
		local cols = isTouch() and TC.TouchColumns or TC.Columns
		local shown = {}
		for _, t in ipairs(tiles) do
			if t.Button.Visible then table.insert(shown, t.Button) end
		end
		local n = #shown
		local W = TC.Size * cols + TC.Gap * (cols - 1)
		for i, b in ipairs(shown) do
			local r, c = (i - 1) // cols, (i - 1) % cols
			local inRow = math.min(cols, n - r * cols)
			local x0 = (W - (TC.Size * inRow + TC.Gap * (inRow - 1))) / 2
			b.Size = UDim2.fromOffset(TC.Size, TC.Size)
			b.Position = UDim2.fromOffset(x0 + c * (TC.Size + TC.Gap), r * (TC.Size + TC.Gap))
		end
		local rows = math.ceil(n / cols)
		grid.Size = UDim2.new(1, 0, 0, math.max(0, rows * TC.Size + (rows - 1) * TC.Gap))
	end

	-- tiles and tabs that only make sense sometimes (the Stats tab, in a run); a hidden one closes its menu
	local function refreshTiles()
		for _, t in ipairs(tiles) do
			if t.Def.Show then
				local ok, v = pcall(t.Def.Show)
				local show = ok and v == true
				if t.Button.Visible ~= show then
					t.Button.Visible = show
					placeTiles()
					local p = panels[t.Def.Name]
					if not show and p and p.Frame.Visible then open(t.Def.Name, true) end
				end
			end
		end
		for _, g in pairs(groups) do
			for _, t in ipairs(g.Tabs) do
				local show = tabShown(t.Def)
				g.Strip.SetShown(t.Def.Name, show)
				if not show and g.Active == t.Def.Name then selectTab(g, g.Tabs[1].Def.Name, true) end
			end
		end
	end
	for _, a in ipairs({ "State", "Mode" }) do
		runState:GetAttributeChangedSignal(a):Connect(refreshTiles)
	end
	refreshTiles()
	placeTiles()

	-- (no first-run "Tap STATS" toast any more: user request 2026-12-17, "no random popups ...")

	local function refreshDots()
		for _, t in ipairs(tiles) do
			if t.Def.Dot then
				local on = dotOn(t.Def)
				if on and not t.Dot.Visible then
					UIKit.punch(t.Dot, 1.6, 0.3)
					bounce(t.Button)
				end
				t.Dot.Visible = on
			end
		end
		for _, g in pairs(groups) do
			for _, t in ipairs(g.Tabs) do
				if t.Def.Dot then g.Strip.SetDot(t.Def.Name, dotOn(t.Def)) end
			end
		end
	end
	for _, t in ipairs(tiles) do
		if type(t.Def.Dot) == "string" then
			player:GetAttributeChangedSignal(t.Def.Dot):Connect(refreshDots)
		end
		for _, attr in ipairs(t.Def.DotAttrs or {}) do
			player:GetAttributeChangedSignal(attr):Connect(refreshDots)
		end
	end
	ProfileController.Changed:Connect(refreshDots)

	-- what shows: the window of `name` is open and, for a tab's name, on that tab
	local function showing(name)
		local hostName = tabOf[name] or name
		local p = panels[hostName]
		if not p or not p.Frame.Visible then return false end
		local g = groups[hostName]
		return not (g and tabOf[name]) or g.Active == name
	end
	ProgressMenuController.Open = function(name)
		if not showing(name) then open(name, false) end
	end
	ProgressMenuController.Toggle = function(name)
		open(name, true)
	end
	ProgressMenuController.Close = function(name)
		if showing(name) then panels[tabOf[name] or name].Frame.Visible = false end
	end
	ProgressMenuController.IsOpen = showing
	ProgressMenuController.Panels = panels

	---------------------------------------------------------------- tickers
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		TileIconMotion.Step(now, rail.Visible)
		if subRainbow.Enabled then subRainbow.Color = UIKit.rainbowSequence(now * 0.3, 0.7, 0.6) end
		-- rainbow Shop tile: the gradient turns slowly
		for _, g in ipairs(rainbowTiles) do
			g.Rotation = (35 + now * TC.RainbowSpin) % 360
		end
		for _, t in ipairs(tiles) do
			-- badge halo: swells and fades on a loop while the ! is up
			local halo = t.Button:FindFirstChild("Halo")
			if halo then
				halo.Visible = t.Dot.Visible
				if t.Dot.Visible then
					local f = (now / TC.BadgeHalo.Seconds) % 1
					halo.HaloScale.Scale = 1 + TC.BadgeHalo.Grow * f
					halo.BackgroundTransparency = 0.35 + 0.65 * f
				end
			end
			if false and now >= t.NextShine then
				local lo, hi = TC.ShineEvery[1], TC.ShineEvery[2]
				t.NextShine = now + lo + math.random() * (hi - lo)
				t.Shine.Offset = Vector2.new(-1.2, 0)
				TweenService:Create(t.Shine, TweenInfo.new(TC.ShineSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
					Offset = Vector2.new(1.2, 0),
				}):Play()
			end
		end
		acc += dt
		if acc >= 1 then
			acc = 0
			refreshTiles()
			refreshDots()
			refreshSub()
		end
	end)

	player:GetAttributeChangedSignal("Coins"):Connect(function()
		if cashBlock.Visible then refreshCash() end
	end)
	for _, a in ipairs({ "Luck", "LuckChain", "Boost_Luck2x", "Boost_SuperLuck", "Boost_Cash2x", "Boost_Speed2x", "Boost_Mutation2x" }) do
		player:GetAttributeChangedSignal(a):Connect(refreshSub)
	end
	for _, a in ipairs({ "State", "Mode" }) do
		runState:GetAttributeChangedSignal(a):Connect(refreshSub)
	end
	ProfileController.Changed:Connect(function()
		refreshCash()
		refreshSub()
	end)
	refreshCash()
	refreshSub()
	refreshDots()
end

return ProgressMenuController
