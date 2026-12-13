-- Left HUD (reference pass): the big green Cash number bottom-left (top-left above the tiles on touch, clear
-- of the thumbstick) with a Luck / boost line under it, and a column of glossy menu tiles (Shop, Rebirth,
-- Index, Dice, Upgrades, Quests, Spin) that open one panel at a time. Daily and Settings panels are built
-- here too (no tile: the HUD's Claim pill and gear open them).
-- ProgressMenuController.Open(name) / .Toggle(name) / .IsOpen(name) open panels from other controllers.
-- Tiles with a Dot show a red "!" badge (player attribute true / above 0, or a function) and bounce when it
-- appears; an idle shine sweeps across the tiles every few seconds. Tunables: Data.UI.Hud.Cash / .Tiles.
-- PotionController adds its potion button to LeftRail (LayoutOrder 10).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local ProgressMenuController = {}

local HUD = UIData.Hud
local TC = HUD.Tiles
local CC = HUD.Cash
local player = Players.LocalPlayer

local function isTouch()
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function spinReady()
	local at = tonumber(player:GetAttribute("NextSpinAt"))
	return at ~= nil and workspace:GetServerTimeNow() >= at
end

local DEFS = {
	{ Name = "Shop", Text = "Shop", Module = "ShopPanel", Icon = "Shop", Tip = "Shop: game passes and items" },
	{ Name = "Rebirth", Text = "Rebirth", Module = "RebirthPanel", Icon = "Rebirth",
		Dot = function()
			return (tonumber(player:GetAttribute("RebirthPoints")) or 0) > 0 or player:GetAttribute("RebirthReady") == true
				or ProfileController.Get().RebirthReady == true
		end, DotAttrs = { "RebirthPoints", "RebirthReady" },
		Tip = "Rebirth: reset Cash, dice and upgrades for a permanent Luck and Cash bonus" },
	{ Name = "Index", Text = "Index", Module = "IndexPanel", Icon = "Index",
		Tip = "Item Index: everything you have rolled. Complete sections for Luck boosts" },
	{ Name = "Dice", Text = "Dice", Module = "DicePanel", Icon = "Dice", Tip = "Dice Shop: buy and equip dice for more Luck" },
	{ Name = "Upgrades", Text = "Upgrade", Module = "UpgradesPanel", Icon = "Upgrades",
		Tip = "Upgrade tree: permanent Luck, Cash, damage, Core health, speed and more" },
	{ Name = "Quests", Text = "Quests", Module = "QuestsPanel", Icon = "Trophy", Dot = "ProgressClaimable",
		Tip = "Quests, achievements, titles and roll skins" },
	{ Name = "Spin", Text = "Spin", Module = "SpinPanel", Icon = "Spin", Dot = spinReady, Tip = "Lucky Spin: one free spin every day" },
	-- no tile: opened by the HUD's Claim pill / gear
	{ Name = "Daily", Module = "DailyPanel", NoTile = true },
	{ Name = "Settings", Module = "SettingsPanel", NoTile = true },
}

-- Glossy square tile: own-colour gradient, thick outline, big icon over a short stroked label, red ! badge.
local function makeTile(parent, d, order)
	local colors = TC.Colors[d.Name] or { UIKit.Blue, UIKit.shade(UIKit.Blue, 0.3) }
	local b = UIKit.new("TextButton", {
		Name = "Tile_" .. d.Name, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, LayoutOrder = order, ZIndex = 2,
	}, parent)
	UIKit.new("UIGradient", { Name = "Fill", Rotation = 90, Color = ColorSequence.new(colors[1], colors[2]) }, b)
	UIKit.corner(b, 14)
	UIKit.stroke(b, 3.5, Color3.fromRGB(14, 12, 24))
	-- top gloss
	local gloss = UIKit.new("Frame", {
		Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, BorderSizePixel = 0,
		Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 0.45, 0), ZIndex = 3, Active = false,
	}, b)
	UIKit.corner(gloss, 11)
	UIKit.new("UIGradient", {
		Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	}, gloss)
	UIKit.icon(b, d.Icon, {
		Name = "TileIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.new(0.8, 0, 0.66, 0), ZIndex = 4,
	})
	local l = UIKit.label(b, {
		Name = "TileLabel", Text = d.Text, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, -4, 0.32, 0), Max = 17, ZIndex = 5,
	})
	local ts = l:FindFirstChild("TextStroke")
	if ts then ts.Color = Color3.new(0, 0, 0); ts.Thickness = 2.2 end
	-- idle shine (gradient band swept across a white overlay)
	local shine = UIKit.new("Frame", {
		Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 6, Active = false,
	}, b)
	UIKit.corner(shine, 14)
	local shineGrad = UIKit.new("UIGradient", {
		Rotation = 25, Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)
	-- red ! badge
	local dot = UIKit.new("TextLabel", {
		Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Color3.fromRGB(235, 30, 40), Text = "!", Font = UIKit.Font, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), ZIndex = 8, Visible = false,
	}, b)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	UIKit.stroke(dot, 2, Color3.new(1, 1, 1))
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, dot)
	UIKit.pressFx(b)
	if d.Tip then UIKit.tooltip(b, d.Tip) end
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

	---------------------------------------------------------------- Cash block
	local cashBlock = UIKit.new("Frame", {
		Name = "CashBlock", BackgroundTransparency = 1, Size = UDim2.fromOffset(CC.Width, CC.Height + CC.SubHeight * 2),
	}, gui)
	local cashScale = UIKit.new("UIScale", { Name = "HudScale" }, cashBlock)
	local cashLabel = UIKit.label(cashBlock, {
		Name = "Cash", Text = "$0", Size = UDim2.fromOffset(CC.Width, CC.Height), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = CC.Color, Max = CC.TextSize,
	})
	local cs = cashLabel:FindFirstChild("TextStroke")
	if cs then cs.Color = CC.Stroke; cs.Thickness = CC.StrokeThickness end
	local cashGrad = UIKit.new("UIGradient", {
		Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 235, 190)),
	}, cashLabel)
	local subLabel = UIKit.label(cashBlock, {
		Name = "Sub", Position = UDim2.fromOffset(2, CC.Height - 4), Size = UDim2.fromOffset(CC.Width, CC.SubHeight),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CC.SubColor, Max = CC.SubSize,
	})
	local coinsLabel = UIKit.label(cashBlock, {
		Name = "Coins", Position = UDim2.fromOffset(2, CC.Height - 4 + CC.SubHeight), Size = UDim2.fromOffset(CC.Width, CC.SubHeight),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CC.CoinsColor, Max = CC.SubSize, Visible = false,
	})
	UIKit.tooltip(cashLabel, "Cash: permanent money from waves and checkpoints. Spend it on dice and upgrades.")
	cashGrad.Enabled = true

	local function cashText(v)
		return "$" .. NumberFormat.Short(v)
	end
	local function refreshCash()
		UIKit.numberTo(cashLabel, ProfileController.Cash(), cashText, { Punch = cashLabel })
	end

	local function refreshSub()
		local boost = tonumber(player:GetAttribute("Boost_Luck2x")) or 0
		local state = runState:GetAttribute("State") or "Idle"
		local inRun = runState:GetAttribute("Mode") == "Run" or state ~= "Idle"
		local luck = tonumber(player:GetAttribute("Luck"))
		local chain = tonumber(player:GetAttribute("LuckChain")) or 1
		local parts = {}
		if inRun and luck then
			table.insert(parts, "Luck x" .. NumberFormat.Short(luck))
			if chain > 1 then table.insert(parts, "Chain x" .. NumberFormat.Short(chain)) end
		else
			local reb = tonumber(ProfileController.Get().Rebirths) or 0
			table.insert(parts, reb > 0 and ("Rebirths " .. reb) or "Luck x1")
		end
		if boost > 0 then table.insert(parts, "2x Luck active!") end
		subLabel.Text = table.concat(parts, "  \u{2022}  ")
		subLabel.TextColor3 = boost > 0 and CC.Color or CC.SubColor
		-- Coins line: only when the roll bar has no Coin chip of its own
		local rollUI = player.PlayerGui:FindFirstChild("RollUI")
		local hasChip = rollUI ~= nil and rollUI:FindFirstChild("Coins", true) ~= nil
		coinsLabel.Visible = inRun and state ~= "Idle" and not hasChip
		if coinsLabel.Visible then
			UIKit.numberTo(coinsLabel, tonumber(player:GetAttribute("Coins")) or 0, function(v)
				return "Coins " .. NumberFormat.Short(v)
			end)
		end
	end

	---------------------------------------------------------------- tile rail
	local rail = UIKit.new("Frame", {
		Name = "LeftRail", BackgroundTransparency = 1, Size = UDim2.fromOffset(TC.Size * 2 + TC.Gap, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, gui)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, rail)
	local railScale = UIKit.new("UIScale", { Name = "RailScale" }, rail)
	local grid = UIKit.new("Frame", {
		Name = "Menu", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
	}, rail)
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(TC.Size, TC.Size), CellPadding = UDim2.fromOffset(TC.Gap, TC.Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local function layout()
		local s = UIKit.hudScale()
		railScale.Scale = s
		cashScale.Scale = s
		local cols = isTouch() and TC.TouchColumns or TC.Columns
		rail.Size = UDim2.fromOffset(TC.Size * cols + TC.Gap * (cols - 1), 0)
		if isTouch() then
			-- top-left, stacked: Cash, then the tiles (clear of the thumbstick zone)
			cashBlock.AnchorPoint = Vector2.new(0, 0)
			cashBlock.Position = UDim2.fromOffset(10, 2)
			rail.AnchorPoint = Vector2.new(0, 0)
			rail.Position = UDim2.fromOffset(8, 2 + (CC.Height + CC.SubHeight) * s + 4)
		else
			cashBlock.AnchorPoint = Vector2.new(0, 1)
			cashBlock.Position = UDim2.new(0, 14, 1, -8)
			rail.AnchorPoint = Vector2.new(0, 0.5)
			rail.Position = UDim2.new(0, 8, TC.CenterY, 0)
		end
	end
	local function applyHidden()
		local hidden = player:GetAttribute("HudHidden") == true
		rail.Visible = not hidden
		cashBlock.Visible = not hidden
		if hidden then UIKit.hideTooltip() end
	end
	player:GetAttributeChangedSignal("HudHidden"):Connect(applyHidden)
	task.defer(applyHidden)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()

	---------------------------------------------------------------- panels
	local panels = {}
	local function open(name)
		local target = panels[name]
		if not target then return end
		local wasOpen = target.Frame.Visible
		for _, p in pairs(panels) do
			p.Frame.Visible = false
		end
		if not wasOpen then
			pcall(target.Refresh)
			target.Frame.Visible = true
		end
	end

	local tiles = {}
	local order = 0
	for _, d in ipairs(DEFS) do
		local ok, built = pcall(function()
			return require(script.Parent[d.Module]).Build(gui)
		end)
		if ok and type(built) == "table" and built.Frame then
			panels[d.Name] = built
		else
			warn("[ProgressMenu] failed to build " .. d.Module .. ": " .. tostring(built))
		end
		if not d.NoTile then
			order += 1
			local b, dot, shineGrad = makeTile(grid, d, order)
			b.Activated:Connect(function()
				if panels[d.Name] then open(d.Name) end
			end)
			local t = { Def = d, Button = b, Dot = dot, Shine = shineGrad, NextShine = os.clock() + 1 + order * 0.35 }
			table.insert(tiles, t)
		end
	end

	local function dotOn(d)
		if type(d.Dot) == "function" then
			local ok, v = pcall(d.Dot)
			return ok and v == true
		end
		local v = player:GetAttribute(d.Dot)
		return v == true or (type(v) == "number" and v > 0)
	end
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

	ProgressMenuController.Open = function(name)
		if panels[name] and not panels[name].Frame.Visible then open(name) end
	end
	ProgressMenuController.Toggle = function(name)
		open(name)
	end
	ProgressMenuController.IsOpen = function(name)
		return panels[name] ~= nil and panels[name].Frame.Visible
	end
	ProgressMenuController.Panels = panels

	---------------------------------------------------------------- tickers
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, t in ipairs(tiles) do
			if now >= t.NextShine then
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
			refreshDots()
			refreshSub()
		end
	end)

	for _, a in ipairs({ "Cash" }) do
		player:GetAttributeChangedSignal(a):Connect(refreshCash)
	end
	for _, a in ipairs({ "Luck", "LuckChain", "Boost_Luck2x", "Coins" }) do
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
