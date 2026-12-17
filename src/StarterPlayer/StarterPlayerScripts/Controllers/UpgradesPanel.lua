-- UpgradesPanel: the full-screen hex upgrade tree (Data.UpgradeTree) over a dimmed, blurred game.
-- Branches grow out of the gold "Start" hex. Bought hexes are blue, the next hex of each branch is grey with its
-- price, and up to UI.LockedPreview hexes past it show a "?". Every hex face has the same layout (Data UI.Face): the
-- icon, the branch name (one text size for all) and a bottom line (the price, or the value of a bought hex).
-- Controls (user 2026-12-16: "i should be able to drag the upgrade screen to move it", double clicks that "dont
-- always work", "its not aligned"):
--   * drag with the mouse or a finger to move the tree; let go while moving and it glides on. It can't be dragged
--     away (UI.PanSlack). Wheel or pinch zooms. A press that barely moves (UI.TapSlop) is a tap.
--   * tap a hex: its card opens, docked bottom-left or bottom-right (away from the hex). Tap the same hex again (so a
--     double click) or BUY: it is bought. Tap empty space: the card closes.
--   * gamepad: sticks move, triggers zoom, A taps the hex under the ring in the middle, B closes.
-- A buy shows at once and goes to the server one request at a time (UI.BuyGap apart); if the server says no, the hex
-- goes back and the card says why. The opening view fits the tree between the Coins bar and CLOSE, centred.
-- Pointers are read as the input's Position minus the tree's AbsolutePosition (px from the tree's top-left, the same
-- space as the hexes on every device, notch or not), so a tap always lands on the hex under the pointer.
-- API (ProgressMenuController): UpgradesPanel.Build(gui) -> { Frame, Refresh }; Frame.Visible opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local UpgradeTree = require(ReplicatedStorage.Shared.Data.UpgradeTree)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local UI = UpgradeTree.UI
local COL = UI.Colors
local FACE = UI.Face
local CARD = UI.Card
local BAR = UI.Bar
local SQ3 = math.sqrt(3)
local S = UI.HexSize
local LAYOUT = S + UI.HexGap -- centre spacing radius
local HALF_W, HALF_H = S, S * SQ3 / 2 -- a hex's half width and half height (its outline)
local LOG = RunService:IsStudio() -- taps and buys in the Output (the double-click check)

local UpgradesPanel = {}

local function log(fmt, ...)
	if LOG then
		print("[Upgrades] " .. string.format(fmt, ...))
	end
end

local function audio(name)
	pcall(function()
		require(script.Parent.AudioController).Play(name)
	end)
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

---------------------------------------------------------------- hexagon drawing
-- A flat-top hexagon of circumradius `size` = three rotated rectangles (size x size*sqrt3).
-- The 0-degree one is drawn last so its gradient (exactly the hex height) covers the top/bottom edges.
local function hexLayer(parent, size, z, name)
	local layer = {}
	for _, rot in ipairs({ 60, 120, 0 }) do
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(size, size * SQ3)
		f.Rotation = rot
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.ZIndex = z
		local g = Instance.new("UIGradient")
		g.Rotation = 90 - rot -- vertical in screen space
		g.Parent = f
		f.Parent = parent
		table.insert(layer, { f, g })
	end
	return layer
end

local function paint(layer, c, transparency)
	local seq = typeof(c) == "Color3" and ColorSequence.new(c) or ColorSequence.new(c[1], c[2])
	for _, fg in ipairs(layer) do
		fg[2].Color = seq
		fg[1].BackgroundTransparency = transparency or 0
		fg[1].Visible = true
	end
end

local function showLayer(layer, on)
	for _, fg in ipairs(layer) do
		fg[1].Visible = on
	end
end

local function fadeLayer(layer, from, to, t)
	for _, fg in ipairs(layer) do
		fg[1].Visible = true
		fg[1].BackgroundTransparency = from
		tween(fg[1], t, { BackgroundTransparency = to })
	end
end

-- Hex text: a fixed size (never TextScaled, so every hex matches), centred on the hex at `Y` px from its middle.
local function faceLabel(parent, props)
	local l = Instance.new("TextLabel")
	l.Name = props.Name
	l.BackgroundTransparency = 1
	l.FontFace = UIKit.Fonts.Display
	l.TextColor3 = props.Color or Color3.new(1, 1, 1)
	l.TextScaled = false
	l.TextSize = props.Size
	l.Text = props.Text or ""
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.new(0.5, 0, 0.5, props.Y or 0)
	l.Size = UDim2.fromOffset(props.Width or 90, props.Height or (props.Size + 4))
	l.ZIndex = props.ZIndex or 7
	if (props.Stroke or 1.5) > 0 then
		local st = Instance.new("UIStroke")
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Color = COL.Outline
		st.Thickness = props.Stroke or 1.5
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = l
	end
	l.Parent = parent
	return l
end

-- One text size for every branch name: the biggest from Face.NameMax down at which the longest name fits
-- Face.NameWidth (measured in Montserrat Black, a little wider than the Heavy face the hexes use: errs on the safe side).
local function nameTextSize()
	for size = FACE.NameMax, FACE.NameMin, -1 do
		local fits = true
		for _, b in ipairs(UpgradeTree.List) do
			local ok, bounds = pcall(function()
				return TextService:GetTextSize(b.Name, size, Enum.Font.MontserratBlack, Vector2.new(4096, 4096))
			end)
			if ok and bounds.X + 4 > FACE.NameWidth then
				fits = false
				break
			end
		end
		if fits then return size end
	end
	return FACE.NameMin
end

---------------------------------------------------------------- hex view
-- One hex on the map. Container (place + Pop scale) > Body (Hover scale) > the layers and the face.
-- state: "bought" | "next" | "locked" | "hidden" | "start"
local function makeHexView(map, key, x, y, branch, level, nameSize)
	local c = Instance.new("Frame")
	c.Name = key
	c.BackgroundTransparency = 1
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(2 * S, SQ3 * S)
	c.Position = UDim2.fromOffset(x, y)
	c.ZIndex = 1
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = c
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = c
	local hover = Instance.new("UIScale")
	hover.Name = "Hover"
	hover.Parent = body

	local v = { Container = c, Body = body, Pop = pop, Hover = hover, Key = key, X = x, Y = y, Branch = branch, Level = level }
	v.Outline = hexLayer(body, S, 1, "Outline")
	v.Rim = hexLayer(body, S - 4, 2, "Rim")
	v.Fill = hexLayer(body, S - 10, 3, "Fill")
	v.Inner = hexLayer(body, S - 18, 4, "Inner")
	v.Flash = hexLayer(body, S, 9, "Flash")
	paint(v.Outline, COL.Outline)
	showLayer(v.Flash, false)

	if branch then
		v.Icon = UIKit.icon(body, branch.Icon or "Upgrades", {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, FACE.IconY),
			Size = UDim2.fromOffset(FACE.IconSize, FACE.IconSize), ZIndex = 6,
		})
		v.NameLabel = faceLabel(body, {
			Name = "BranchName", Text = branch.Name, Size = nameSize, Width = FACE.NameWidth, Y = FACE.NameY,
		})
		-- bottom line: coin + price (next hex) or the hex's value (bought), centred as one group
		local row = Instance.new("Frame")
		row.Name = "Bottom"
		row.BackgroundTransparency = 1
		row.AnchorPoint = Vector2.new(0.5, 0.5)
		row.Position = UDim2.new(0.5, 0, 0.5, FACE.BottomY)
		row.Size = UDim2.fromOffset(FACE.NameWidth, FACE.BottomSize + 4)
		row.ZIndex = 7
		row.Parent = body
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 3)
		list.Parent = row
		local pulse = Instance.new("UIScale")
		pulse.Name = "Pulse"
		pulse.Parent = row
		v.Coin = UIKit.icon(row, "Coin", {
			Name = "Coin", Size = UDim2.fromOffset(FACE.CoinSize, FACE.CoinSize), LayoutOrder = 1, ZIndex = 8,
		})
		local value = faceLabel(row, { Name = "Value", Size = FACE.BottomSize, ZIndex = 8 })
		value.AnchorPoint = Vector2.new(0, 0)
		value.Position = UDim2.new()
		value.Size = UDim2.fromOffset(0, FACE.BottomSize + 4)
		value.AutomaticSize = Enum.AutomaticSize.X
		value.LayoutOrder = 2
		v.Value = value
		v.Bottom = row
		v.PriceScale = pulse
		v.Question = faceLabel(body, {
			Name = "Question", Text = "?", Size = FACE.QuestionSize, Width = S, Height = S, Y = 0, ZIndex = 6,
			Color = UIKit.T.Color.TextFaint, Stroke = 0,
		})
	else
		v.Icon = UIKit.icon(body, "Upgrades", {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, FACE.StartIconY),
			Size = UDim2.fromOffset(FACE.StartIconSize, FACE.StartIconSize), ZIndex = 6,
		})
		v.NameLabel = faceLabel(body, {
			Name = "BranchName", Text = "Start", Size = FACE.StartNameSize, Width = FACE.NameWidth, Y = FACE.StartNameY,
		})
	end
	c.Parent = map
	return v
end

-- Paint a hex for its state; skipped when nothing changed (Coins change often in a run).
local function setState(v, state, affordable, selected)
	v.State = state
	v.Container.Visible = state ~= "hidden"
	local sig = state .. (affordable and "+" or "-") .. (selected and "*" or "")
	if v.Painted == sig or state == "hidden" then return end
	v.Painted = sig
	paint(v.Outline, selected and COL.Selected or COL.Outline)
	if state == "start" then
		paint(v.Rim, COL.StartRim)
		paint(v.Fill, COL.StartFill)
		showLayer(v.Inner, false)
		return
	end
	local bought, nxt, locked = state == "bought", state == "next", state == "locked"
	if bought then
		paint(v.Rim, COL.BoughtRim)
		paint(v.Fill, COL.BoughtFill)
		paint(v.Inner, COL.BoughtInner)
	elseif nxt then
		paint(v.Rim, COL.NextRim)
		paint(v.Fill, COL.NextFill)
		showLayer(v.Inner, false)
	else
		paint(v.Rim, COL.LockedRim)
		paint(v.Fill, COL.LockedFill)
		showLayer(v.Inner, false)
	end
	v.Icon.Visible = not locked
	v.NameLabel.Visible = not locked
	v.Question.Visible = locked
	v.Bottom.Visible = not locked
	v.Coin.Visible = nxt
	local hex = v.Branch.Hexes[v.Level]
	if nxt then
		v.Value.Text = NumberFormat.Short(hex.Cost)
		v.Value.TextColor3 = affordable and COL.PriceOk or COL.PriceNo
	elseif bought then
		v.Value.Text = UpgradeTree.FormatValue(v.Branch.Id, hex.Value)
		v.Value.TextColor3 = COL.BoughtValue
	end
end

---------------------------------------------------------------- panel
function UpgradesPanel.Build(_gui)
	local player = Players.LocalPlayer
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local playerGui = player:WaitForChild("PlayerGui")
	local nameSize = nameTextSize()

	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeTreeUI"
	gui.DisplayOrder = 24
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None -- the whole screen: px inside it = screen px
	gui.ClipToDeviceSafeArea = false -- the dim reaches the screen's edges on phones too
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- an empty frame in a gui inside the device's safe area (notch, rounded corners): the bar, card and CLOSE stay
	-- inside it
	local safeProbe = Instance.new("ScreenGui")
	safeProbe.Name = "UpgradeTreeSafeArea"
	safeProbe.IgnoreGuiInset = true
	safeProbe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	safeProbe.ResetOnSpawn = false
	safeProbe.DisplayOrder = -1
	safeProbe.Parent = playerGui
	local safeFrame = Instance.new("Frame")
	safeFrame.Name = "Area"
	safeFrame.BackgroundTransparency = 1
	safeFrame.Size = UDim2.fromScale(1, 1)
	safeFrame.Parent = safeProbe

	local root = Instance.new("Frame")
	root.Name = "UpgradeTree"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = UI.DimTransparency
	root.BorderSizePixel = 0
	root.Active = true
	root.Visible = false
	root.ClipsDescendants = true
	root.Parent = gui

	-- the tree: a 0 x 0 frame whose middle is the Start hex; Position = the middle of the screen + pan, UIScale = zoom
	local map = Instance.new("Frame")
	map.Name = "Map"
	map.BackgroundTransparency = 1
	map.AnchorPoint = Vector2.new(0.5, 0.5)
	map.Size = UDim2.fromOffset(0, 0)
	map.Position = UDim2.fromScale(0.5, 0.5)
	map.ZIndex = 1
	map.Parent = root
	local zoomScale = Instance.new("UIScale")
	zoomScale.Name = "Zoom"
	zoomScale.Parent = map

	-- FX layer (sparkles) above the map, in screen px
	local fx = Instance.new("Frame")
	fx.Name = "Fx"
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromScale(1, 1)
	fx.ZIndex = 2
	fx.Parent = root

	-- top: a dark band the tree slides under (UI.TopScrim), then Coins and the hint over it
	local topScrim = Instance.new("Frame")
	topScrim.Name = "TopScrim"
	topScrim.BackgroundColor3 = Color3.new(0, 0, 0)
	topScrim.BackgroundTransparency = 0
	topScrim.BorderSizePixel = 0
	topScrim.Size = UDim2.new(1, 0, 0, 120)
	topScrim.ZIndex = 2
	topScrim.Parent = root
	local topScrimFade = Instance.new("UIGradient")
	topScrimFade.Rotation = 90
	topScrimFade.Parent = topScrim
	local bottomScrim = topScrim:Clone()
	bottomScrim.Name = "BottomScrim"
	bottomScrim.AnchorPoint = Vector2.new(0, 1)
	bottomScrim.Position = UDim2.fromScale(0, 1)
	bottomScrim.Parent = root
	local bottomScrimFade = bottomScrim:FindFirstChildOfClass("UIGradient")

	local bar = Instance.new("Frame")
	bar.Name = "Top"
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Size = UDim2.fromOffset(BAR.HintWidth, BAR.ChipHeight + BAR.HintGap + BAR.HintHeight)
	bar.ZIndex = 3
	bar.Parent = root
	local barScale = Instance.new("UIScale")
	barScale.Name = "FitScale"
	barScale.Parent = bar
	local coinChip, coinLabel = UIKit.chip(bar, "Coin", {
		Name = "Coins", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(BAR.ChipWidth, BAR.ChipHeight), Active = true, ZIndex = 3,
	}, UIKit.Yellow)
	local hint = UIKit.label(bar, {
		Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, BAR.ChipHeight + BAR.HintGap),
		Size = UDim2.fromOffset(BAR.HintWidth, BAR.HintHeight), TextColor3 = UIKit.Muted, Max = 14, Body = true, ZIndex = 3,
	})

	-- bottom: red CLOSE (the holder carries the screen-fit scale, the button its own press scale)
	local closeHolder = Instance.new("Frame")
	closeHolder.Name = "CloseHolder"
	closeHolder.BackgroundTransparency = 1
	closeHolder.AnchorPoint = Vector2.new(0.5, 1)
	closeHolder.Size = UDim2.fromOffset(UI.CloseSize[1], UI.CloseSize[2])
	closeHolder.ZIndex = 5
	closeHolder.Parent = root
	local closeScale = Instance.new("UIScale")
	closeScale.Name = "FitScale"
	closeScale.Parent = closeHolder
	local close = UIKit.button(closeHolder, {
		Name = "Close", Text = "CLOSE", BackgroundColor3 = COL.Close, Size = UDim2.fromScale(1, 1), Max = 18, ZIndex = 5,
	})
	close.TextColor3 = UIKit.T.Color.Text

	-- gamepad: the ring in the middle of the free area (A taps the hex under it)
	local reticle = Instance.new("Frame")
	reticle.Name = "Reticle"
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.Size = UDim2.fromOffset(18, 18)
	reticle.BackgroundTransparency = 1
	reticle.ZIndex = 4
	reticle.Visible = false
	reticle.Parent = root
	UIKit.corner(reticle, 9)
	UIKit.stroke(reticle, 3, Color3.new(1, 1, 1))

	---------------------------------------------------------------- the card (the hex you tapped)
	-- icon and title on top, the description (up to 2 lines) beside the icon, then the effect, a small line (what
	-- you'll have after it, or a message) and the price + BUY row
	local W, P = CARD.Width, CARD.Pad
	local TEXT_X = P + CARD.IconSize + 10
	local DESC_Y = P + 30
	local EFFECT_Y = DESC_Y + 36 + 8
	local SUB_Y = EFFECT_Y + 28
	local ROW_Y = SUB_Y + 18 + 12
	local FULL_H = ROW_Y + CARD.ButtonHeight + P
	local SHORT_H = ROW_Y - 12 + P
	local cardHolder = Instance.new("Frame")
	cardHolder.Name = "CardHolder"
	cardHolder.BackgroundTransparency = 1
	cardHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	cardHolder.Size = UDim2.fromOffset(W, FULL_H)
	cardHolder.Visible = false
	cardHolder.ZIndex = 6
	cardHolder.Parent = root
	local cardFit = Instance.new("UIScale")
	cardFit.Name = "FitScale"
	cardFit.Parent = cardHolder
	local card = UIKit.panel(cardHolder, {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		Active = true, ZIndex = 6,
	})
	local cardPop = Instance.new("UIScale")
	cardPop.Name = "Pop"
	cardPop.Parent = card
	UIKit.checker(card, { Cell = 13, Transparency = 0.94, Radius = 12, ZIndex = 6 })
	local cardIconHolder = Instance.new("Frame")
	cardIconHolder.Name = "IconHolder"
	cardIconHolder.BackgroundTransparency = 1
	cardIconHolder.Position = UDim2.fromOffset(P, P)
	cardIconHolder.Size = UDim2.fromOffset(CARD.IconSize, CARD.IconSize)
	cardIconHolder.ZIndex = 7
	cardIconHolder.Parent = card
	local cardTitle = UIKit.label(card, {
		Name = "Title", Position = UDim2.fromOffset(TEXT_X, P), Size = UDim2.fromOffset(W - TEXT_X - P, 28),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 26, ZIndex = 8,
	})
	local cardDesc = UIKit.label(card, {
		Name = "Description", Position = UDim2.fromOffset(TEXT_X, DESC_Y), Size = UDim2.fromOffset(W - TEXT_X - P, 36),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
		Max = 14, Body = true, TextColor3 = UIKit.Muted, ZIndex = 8,
	})
	local cardEffect = UIKit.label(card, {
		Name = "Effect", Position = UDim2.fromOffset(P, EFFECT_Y), Size = UDim2.fromOffset(W - 2 * P, 26),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 22, ZIndex = 8,
	})
	local cardSub = UIKit.label(card, {
		Name = "Sub", Position = UDim2.fromOffset(P, SUB_Y), Size = UDim2.fromOffset(W - 2 * P, 18),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 15, Body = true, TextColor3 = UIKit.Muted, ZIndex = 8,
	})
	local cardRow = Instance.new("Frame")
	cardRow.Name = "Row"
	cardRow.BackgroundTransparency = 1
	cardRow.Position = UDim2.fromOffset(P, ROW_Y)
	cardRow.Size = UDim2.fromOffset(W - 2 * P, CARD.ButtonHeight)
	cardRow.ZIndex = 7
	cardRow.Parent = card
	local rowW = W - 2 * P
	local priceW = math.floor((rowW - 12) / 2)
	-- price: a dark well with the coin and the amount, centred as one group
	local priceWell = Instance.new("Frame")
	priceWell.Name = "Price"
	priceWell.BackgroundColor3 = UIKit.Dark
	priceWell.BorderSizePixel = 0
	priceWell.Size = UDim2.fromOffset(priceW, CARD.ButtonHeight)
	priceWell.ZIndex = 7
	priceWell.Parent = cardRow
	UIKit.corner(priceWell, UIKit.T.Radius.M)
	UIKit.stroke(priceWell, 2, UIKit.Stroke)
	local priceList = Instance.new("UIListLayout")
	priceList.FillDirection = Enum.FillDirection.Horizontal
	priceList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	priceList.VerticalAlignment = Enum.VerticalAlignment.Center
	priceList.SortOrder = Enum.SortOrder.LayoutOrder
	priceList.Padding = UDim.new(0, 6)
	priceList.Parent = priceWell
	UIKit.icon(priceWell, "Coin", { Name = "Coin", Size = UDim2.fromOffset(30, 30), LayoutOrder = 1, ZIndex = 8 })
	local priceText = faceLabel(priceWell, { Name = "Amount", Size = 24, ZIndex = 8, Stroke = 2 })
	priceText.AnchorPoint = Vector2.new(0, 0)
	priceText.Position = UDim2.new()
	priceText.Size = UDim2.fromOffset(0, 30)
	priceText.AutomaticSize = Enum.AutomaticSize.X
	priceText.LayoutOrder = 2
	local buy = UIKit.button(cardRow, {
		Name = "Buy", Text = "BUY", BackgroundColor3 = UIKit.Green, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(rowW - priceW - 12, CARD.ButtonHeight), Max = 26,
		ZIndex = 8, Studs = true,
	})
	-- owned: one blue pill across the row
	local owned = Instance.new("Frame")
	owned.Name = "Owned"
	owned.BackgroundColor3 = COL.BoughtFill[2]
	owned.BorderSizePixel = 0
	owned.Size = UDim2.fromScale(1, 1)
	owned.ZIndex = 7
	owned.Visible = false
	owned.Parent = cardRow
	UIKit.corner(owned, UIKit.T.Radius.M)
	UIKit.stroke(owned, 2, UIKit.Stroke)
	UIKit.lip(owned)
	UIKit.label(owned, { Name = "Text", Text = "OWNED", Size = UDim2.fromScale(1, 0.62), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Max = 24, ZIndex = 8 })

	---------------------------------------------------------------- state
	local views = {} -- key -> view
	local startView
	local selectedKey = nil
	local hovered = nil
	local message = nil -- { Text, Color, Until }: shown on the card's sub line for a moment
	local built = false
	local renderConn
	local pan = Vector2.zero -- px from the middle of the screen to the Start hex
	local zoom = 1
	local vel = Vector2.zero -- glide speed, px/s
	local frameTime = 1 / 60 -- smoothed frame length: input arrives once a frame, so "still moving" allows a frame or so
	local panTarget = nil -- the tree slides here (making room for the card)
	local box = { X0 = -HALF_W, X1 = HALF_W, Y0 = -HALF_H, Y1 = HALF_H } -- map px: the shown hexes, outer edges
	local frontier = nil -- map px box of the hexes you can buy next
	local free = { X0 = 0, Y0 = 0, X1 = 1, Y1 = 1 } -- screen px: the area between the Coins bar and CLOSE
	local insets = { L = 0, T = 0, R = 0, B = 0 } -- screen px: the device's safe area
	local scale = 1 -- HUD scale of the bar, card and CLOSE
	local cardSide = "Right"
	local cardIcon = nil -- glossIcon holder in the card

	-- buying: a hex shows as bought at once; the server confirms it (or refuses, and it is put back)
	local queue = {} -- unanswered buys, oldest first: { Branch, Level, Cost, Key, Tries, Sent, Paid }
	local confirmed = {} -- branch -> { Level, At }: confirmed by the server, until the profile snapshot shows it
	local inFlight, lastSent, pumpQueued = false, -math.huge, false
	local lastCoins = ProfileController.Coins()

	local hexByCoord = { ["0,0"] = { Start = true } }
	for _, b in ipairs(UpgradeTree.List) do
		for i, h in ipairs(b.Hexes) do
			hexByCoord[h.Q .. "," .. h.R] = { Branch = b, Level = i, Key = b.Id .. ":" .. i }
		end
	end

	local function viewOf(key)
		if key == "Start" then return startView end
		return key and views[key]
	end

	-- hexes owned per branch as this screen shows them: the server's snapshot, buys it confirmed, buys on their way
	local function effective()
		local snap = ProfileController.Get().Upgrades or {}
		local now = os.clock()
		local ups = {}
		for _, b in ipairs(UpgradeTree.List) do
			local n = math.clamp(math.floor(tonumber(snap[b.Id]) or 0), 0, #b.Hexes)
			local c = confirmed[b.Id]
			if c then
				if c.Level <= n or now - c.At > 3 then
					confirmed[b.Id] = nil -- the snapshot caught up (or never will: trust it)
				elseif c.Level > n then
					n = c.Level
				end
			end
			ups[b.Id] = n
		end
		for _, job in ipairs(queue) do
			if job.Level > (ups[job.Branch] or 0) then ups[job.Branch] = job.Level end
		end
		return ups
	end

	-- Coins left for new buys: the balance minus the buys not paid yet
	local function coinsLeft()
		local c = ProfileController.Coins()
		for _, job in ipairs(queue) do
			if not job.Paid then c -= job.Cost end
		end
		return c
	end

	---------------------------------------------------------------- view (pan / zoom), all in screen px
	local function screenSize()
		return root.AbsoluteSize
	end
	local function origin()
		return screenSize() / 2 + pan
	end
	local function toMap(p)
		return (p - origin()) / zoom
	end
	local function screenOf(v)
		return origin() + Vector2.new(v.X, v.Y) * zoom
	end
	local function freeCentre()
		return Vector2.new((free.X0 + free.X1) / 2, (free.Y0 + free.Y1) / 2)
	end

	-- Allowed range of the tree's left (or top) edge on one axis: a tree smaller than the free area stays inside it, a
	-- bigger one always covers it; either way give or take `slack` px.
	local function axisRange(c0, c1, v0, v1, slack)
		local cw = c1 - c0
		if cw <= v1 - v0 then
			return v0 - slack, v1 + slack - cw
		end
		return v1 - slack - cw, v0 + slack
	end

	local function clampPan()
		local o = origin()
		local cx0, cx1 = o.X + box.X0 * zoom, o.X + box.X1 * zoom
		local cy0, cy1 = o.Y + box.Y0 * zoom, o.Y + box.Y1 * zoom
		local lo, hi = axisRange(cx0, cx1, free.X0, free.X1, UI.PanSlack)
		local dx = math.clamp(cx0, lo, hi) - cx0
		lo, hi = axisRange(cy0, cy1, free.Y0, free.Y1, UI.PanSlack)
		local dy = math.clamp(cy0, lo, hi) - cy0
		if dx ~= 0 then vel = Vector2.new(0, vel.Y) end
		if dy ~= 0 then vel = Vector2.new(vel.X, 0) end
		pan += Vector2.new(dx, dy)
	end

	local function applyView()
		clampPan()
		map.Position = UDim2.new(0.5, pan.X, 0.5, pan.Y)
		zoomScale.Scale = zoom
	end

	-- zoom keeping the map point under `p` (screen px) where it is
	local function zoomAt(newZoom, p)
		newZoom = math.clamp(newZoom, UI.ZoomMin, UI.ZoomMax)
		p = p or freeCentre()
		local m = toMap(p)
		zoom = newZoom
		pan = p - screenSize() / 2 - m * zoom
		applyView()
	end

	-- screen px -> the hex there (axial rounding of the inverse flat-top transform), or nil
	local function pick(p)
		local m = toMap(p)
		local q = (2 / 3 * m.X) / LAYOUT
		local r = (-1 / 3 * m.X + SQ3 / 3 * m.Y) / LAYOUT
		local x, z = q, r
		local y = -x - z
		local rx, ry, rz = math.round(x), math.round(y), math.round(z)
		local dx, dy, dz = math.abs(rx - x), math.abs(ry - y), math.abs(rz - z)
		if dx > dy and dx > dz then
			rx = -ry - rz
		elseif dy > dz then
			ry = -rx - rz
		else
			rz = -rx - ry
		end
		-- math.round(-0.3) is -0, and -0 .. "" is "-0": the key "1,-0" missed the hex at "1,0", so a click just above or
		-- left of the middle of any hex in the Start hex's row or column found nothing (until 2026-12-17). -0 == 0, so
		-- the literal 0 puts it right.
		if rx == 0 then rx = 0 end
		if rz == 0 then rz = 0 end
		local info = hexByCoord[rx .. "," .. rz]
		if not info then return nil, rx .. "," .. rz .. " (no hex)" end
		if info.Start then return startView end
		local v = views[info.Key]
		if v and v.Container.Visible then return v end
		return nil, rx .. "," .. rz .. " (" .. info.Key .. (v and " hidden" or " no view") .. ")"
	end

	-- the opening view: the whole tree fitted into the free area and centred; when it doesn't fit at the smallest
	-- readable zoom (Fit.Min, Fit.TouchMin on touch), the hexes you can buy next are centred instead
	local function fitView()
		local fw, fh = free.X1 - free.X0, free.Y1 - free.Y0
		local bw, bh = box.X1 - box.X0, box.Y1 - box.Y0
		local zFit = math.min(fw / math.max(bw, 1), fh / math.max(bh, 1))
		local minZ = UI.Fit.Min
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			minZ = math.max(minZ, UI.Fit.TouchMin or minZ) -- small screens: readable hexes first, drag for the rest
		end
		zoom = math.clamp(math.clamp(zFit, minZ, UI.Fit.Max), UI.ZoomMin, UI.ZoomMax)
		local focus = box
		if zFit < zoom - 1e-6 and frontier then focus = frontier end
		local target = Vector2.new((focus.X0 + focus.X1) / 2, (focus.Y0 + focus.Y1) / 2)
		pan = freeCentre() - screenSize() / 2 - target * zoom
		vel, panTarget = Vector2.zero, nil
		applyView()
	end

	---------------------------------------------------------------- layout (screen size, safe area, HUD scale)
	-- Screen px of an object's top-left corner. Roblox measures AbsolutePosition from below the top bar in some guis
	-- and from the screen's corner in others; root starts at the screen's corner, so a negative y on root means
	-- "from below the top bar" everywhere.
	local function screenTopLeft(obj, sg)
		local p = obj.AbsolutePosition
		if root.AbsolutePosition.Y < -0.5 or not sg.IgnoreGuiInset then
			p += GuiService:GetGuiInset()
		end
		return p
	end

	local function safeInsets()
		local rp, rs = screenTopLeft(root, gui), root.AbsoluteSize
		local sp, ss = screenTopLeft(safeFrame, safeProbe), safeFrame.AbsoluteSize
		if ss.X < 10 or ss.Y < 10 or rs.X < 10 then return 0, 0, 0, 0 end
		local l = math.clamp(sp.X - rp.X, 0, rs.X / 4)
		local t = math.clamp(sp.Y - rp.Y, 0, rs.Y / 4)
		local r = math.clamp(rp.X + rs.X - (sp.X + ss.X), 0, rs.X / 4)
		local b = math.clamp(rp.Y + rs.Y - (sp.Y + ss.Y), 0, rs.Y / 4)
		return l, t, r, b
	end

	local function cardHeight()
		return cardRow.Visible and FULL_H or SHORT_H
	end

	-- the card's rect in screen px on a side: bottom corner of the safe area, lifted over CLOSE if they would touch
	local function cardRect(side)
		local vp = screenSize()
		local s = scale
		local w, h, m = W * s, cardHeight() * s, CARD.Margin * s
		local x0 = side == "Left" and (insets.L + m) or (vp.X - insets.R - m - w)
		local y1 = vp.Y - insets.B - m
		local cw = UI.CloseSize[1] * s
		if x0 < vp.X / 2 + cw / 2 + m and x0 + w > vp.X / 2 - cw / 2 - m then
			y1 = vp.Y - insets.B - (UI.CloseBottom + UI.CloseSize[2]) * s - m
		end
		return x0, y1 - h, x0 + w, y1
	end

	local function placeCard()
		local x0, y0, x1, y1 = cardRect(cardSide)
		cardHolder.Size = UDim2.fromOffset(W, cardHeight())
		cardFit.Scale = scale
		cardHolder.Position = UDim2.fromOffset((x0 + x1) / 2, (y0 + y1) / 2)
	end

	-- the Dice tab (user request 2026-12-17, "same with dice and upgrades"): the Dice Shop in a dark window over the
	-- free area; the tree, its hint and its input rest while it shows (built at the end of Build)
	local diceWin = nil
	local treeTab = true

	local function layout()
		local vp = screenSize()
		if vp.X < 10 or vp.Y < 10 then return end
		local l, t, r, b = safeInsets()
		insets = { L = l, T = t, R = r, B = b }
		local s = UIKit.hudScale(vp)
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			s = math.max(s, UI.TouchMinScale) -- BUY and CLOSE stay at least 44 px
		end
		scale = s
		barScale.Scale = s
		bar.Position = UDim2.fromOffset(vp.X / 2, t + BAR.Top * s)
		closeScale.Scale = s
		closeHolder.Position = UDim2.fromOffset(vp.X / 2, vp.Y - b - UI.CloseBottom * s)
		local barBottom = t + (BAR.Top + BAR.ChipHeight + BAR.HintGap + BAR.HintHeight) * s
		local sc = UI.TopScrim
		local scrimH = barBottom + sc.Fade * s
		topScrim.Size = UDim2.new(1, 0, 0, scrimH)
		topScrimFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, sc.Top),
			NumberSequenceKeypoint.new(math.clamp(barBottom / scrimH, 0.01, 0.99), sc.Edge),
			NumberSequenceKeypoint.new(1, 1),
		})
		local closeTop = vp.Y - b - (UI.CloseBottom + UI.CloseSize[2]) * s
		local bs = UI.BottomScrim
		local bottomH = vp.Y - closeTop + bs.Fade * s
		bottomScrim.Size = UDim2.new(1, 0, 0, bottomH)
		bottomScrimFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(math.clamp(bs.Fade * s / bottomH, 0.01, 0.99), bs.Edge),
			NumberSequenceKeypoint.new(1, bs.Bottom),
		})
		local m = UI.Fit.Margin
		free = { X0 = l + m, X1 = vp.X - r - m, Y0 = barBottom + m, Y1 = closeTop - m }
		local fc = freeCentre()
		reticle.Position = UDim2.fromOffset(fc.X, fc.Y)
		reticle.Visible = treeTab and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		placeCard()
		if diceWin then
			local DW = UI.DiceWindow or {}
			local w = math.min(DW.Width or 640, free.X1 - free.X0)
			local h = math.min(DW.Height or 480, free.Y1 - free.Y0)
			diceWin.Size = UDim2.fromOffset(w, h)
			diceWin.Position = UDim2.fromOffset((free.X0 + free.X1) / 2, (free.Y0 + free.Y1) / 2)
		end
	end

	local function updateHint()
		local pref = UserInputService.PreferredInput
		if pref == Enum.PreferredInput.Touch then
			hint.Text = "Drag to move  •  Pinch to zoom  •  Tap a hex, tap again to buy"
		elseif pref == Enum.PreferredInput.Gamepad then
			hint.Text = "Sticks move  •  Triggers zoom  •  A: pick, A again: buy  •  B: close"
		else
			hint.Text = "Drag to move  •  Scroll to zoom  •  Click a hex, click again to buy"
		end
	end

	---------------------------------------------------------------- fx
	local function sparkle(v)
		local pos = screenOf(v)
		local colors = { Color3.new(1, 1, 1), Color3.fromRGB(140, 230, 255), Color3.fromRGB(255, 230, 120) }
		for i = 1, 16 do
			local d = Instance.new("Frame")
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.BorderSizePixel = 0
			d.Rotation = 45
			local sz = math.random(6, 13)
			d.Size = UDim2.fromOffset(sz, sz)
			d.Position = UDim2.fromOffset(pos.X, pos.Y)
			d.BackgroundColor3 = colors[(i % #colors) + 1]
			d.ZIndex = 3
			d.Parent = fx
			local ang = (i / 16) * math.pi * 2 + math.random() * 0.4
			local dist = (S * 0.9 + math.random() * S * 1.1) * zoom
			local t = 0.45 + math.random() * 0.25
			tween(d, t, {
				Position = UDim2.fromOffset(pos.X + math.cos(ang) * dist, pos.Y + math.sin(ang) * dist),
				Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Rotation = 45 + math.random(-90, 90),
			})
			task.delay(t + 0.05, function() d:Destroy() end)
		end
	end

	local function popView(v, from)
		v.Pop.Scale = from or 0
		tween(v.Pop, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.6, function() v.Pop.Scale = 1 end) -- fallback if the tween never ran
	end

	local function boughtFx(v)
		-- squash, flash white, then pop back to full size as the blue hex
		v.Pop.Scale = 0.7
		tween(v.Pop, 0.38, { Scale = 1 }, Enum.EasingStyle.Back)
		paint(v.Flash, Color3.new(1, 1, 1), 0)
		fadeLayer(v.Flash, 0, 1, 0.45)
		task.delay(0.5, function()
			showLayer(v.Flash, false)
			v.Pop.Scale = 1 -- fallback if the tween never ran
		end)
		sparkle(v)
	end

	local function shake(v)
		if not v then return end
		task.spawn(function()
			for i = 1, 6 do
				v.Body.Position = UDim2.new(0.5, (i % 2 == 0 and -1 or 1) * (7 - i), 0.5, 0)
				task.wait(0.035)
			end
			v.Body.Position = UDim2.fromScale(0.5, 0.5)
		end)
	end

	-- the hovered and the selected hex draw over their neighbours
	local function raise(v)
		if v then
			v.Container.ZIndex = (v == hovered or v.Key == selectedKey) and 2 or 1
		end
	end

	local function setHover(v)
		if v == hovered then return end
		local old = hovered
		hovered = v
		if old then
			tween(old.Hover, 0.12, { Scale = 1 })
			raise(old)
		end
		if v then
			tween(v.Hover, 0.14, { Scale = FACE.HoverScale }, Enum.EasingStyle.Back)
			raise(v)
		end
	end

	---------------------------------------------------------------- the card
	local function prerequisite(b, lvl)
		if lvl > 1 then return UpgradeTree.HexName(b.Id, lvl - 1) end
		if b.From then return UpgradeTree.HexName(b.From.Branch, b.From.Index) end
		return "the hex before it"
	end

	local function setCardIcon(key)
		local img = UIKit.iconImage(key)
		if cardIcon and cardIcon:GetAttribute("Key") == key then return end
		if cardIcon and img ~= "" and cardIcon:FindFirstChild("Icon") and cardIcon.Icon:IsA("ImageLabel") then
			cardIcon.Icon.Image = img -- its outline copies follow
			local ghost = cardIcon:FindFirstChild("Ghost")
			if ghost and ghost:IsA("ImageLabel") then ghost.Image = img end
		else
			if cardIcon then cardIcon:Destroy() end
			cardIcon = UIKit.glossIcon(cardIconHolder, key, {
				Name = "CardIcon", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 8,
			})
		end
		cardIcon:SetAttribute("Key", key)
	end

	local function fillCard()
		local v = viewOf(selectedKey)
		if not v then return end
		local ups = effective()
		local key, title, desc, effect, sub, mode
		if v == startView then
			local have, total = 0, 0
			for _, b in ipairs(UpgradeTree.List) do
				have += ups[b.Id] or 0
				total += #b.Hexes
			end
			key, title, desc = "Upgrades", "Upgrade Tree", "Kept between runs until you Rebirth"
			effect = ("%d of %d bought"):format(have, total)
			sub = UserInputService.PreferredInput == Enum.PreferredInput.Touch and "Tap a grey hex twice to buy"
				or "Click a grey hex twice to buy"
			mode = "none"
		elseif v.State == "locked" then
			key, title, desc = "Lock", "???", "A hidden upgrade"
			effect = "Locked"
			sub = "Buy " .. prerequisite(v.Branch, v.Level) .. " first"
			mode = "none"
		else
			local b, lvl = v.Branch, v.Level
			local hex = b.Hexes[lvl]
			key, title, desc = b.Icon or "Upgrades", UpgradeTree.HexName(b.Id, lvl), b.Description or ""
			effect = UpgradeTree.FormatValue(b.Id, hex.Value) .. " " .. (b.Stat or "")
			if v.State == "next" then
				sub = "After: " .. UpgradeTree.FormatValue(b.Id, UpgradeTree.Total(b.Id, lvl)) .. " " .. (b.Stat or "")
				mode = "buy"
			else
				sub = "Total: " .. UpgradeTree.FormatValue(b.Id, UpgradeTree.Total(b.Id, ups[b.Id] or 0)) .. " " .. (b.Stat or "")
				mode = "owned"
			end
			if sub:sub(8) == effect then
				-- the first level: "After: +3 studs" only said the effect again (review 2026-12-17)
				sub = ("Level %d of %d"):format(lvl, #b.Hexes)
			end
		end
		setCardIcon(key)
		cardTitle.Text = title
		cardDesc.Text = desc
		cardEffect.Text = effect
		if message and os.clock() < message.Until then
			cardSub.Text = message.Text
			cardSub.TextColor3 = message.Color
		else
			cardSub.Text = sub
			cardSub.TextColor3 = UIKit.Muted
		end
		local wasRow = cardRow.Visible
		cardRow.Visible = mode ~= "none"
		priceWell.Visible = mode == "buy"
		buy.Visible = mode == "buy"
		owned.Visible = mode == "owned"
		if mode == "buy" then
			local cost = v.Branch.Hexes[v.Level].Cost
			local afford = coinsLeft() >= cost
			priceText.Text = NumberFormat.Short(cost)
			priceText.TextColor3 = afford and COL.PriceOk or COL.PriceNo
			buy.BackgroundColor3 = afford and UIKit.Green or UIKit.Grey
		end
		if wasRow ~= cardRow.Visible then placeCard() end
	end

	local function bumpCard(from)
		cardPop.Scale = from
		tween(cardPop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.4, function() cardPop.Scale = 1 end) -- fallback if the tween never ran
	end

	-- does the hex overlap the card's rect on that side?
	local function underCard(v, side)
		local x0, y0, x1, y1 = cardRect(side)
		local hs = screenOf(v)
		local hw, hh = HALF_W * zoom, HALF_H * zoom
		return not (hs.X + hw < x0 or hs.X - hw > x1 or hs.Y + hh < y0 or hs.Y - hh > y1)
	end

	-- if the hex still sits under the card, slide the tree up until it clears it. Runs UI.RoomDelay s after a tap
	-- (never between the two clicks of a double click: any press cancels it), see step()
	local roomFor, roomAt = nil, 0
	local function makeRoom(v)
		if v.Key ~= selectedKey or not cardHolder.Visible or not underCard(v, cardSide) then return end
		local _, y0 = cardRect(cardSide)
		panTarget = pan + Vector2.new(0, (y0 - 10) - (screenOf(v).Y + HALF_H * zoom))
	end

	local function select(v)
		local prev = viewOf(selectedKey)
		selectedKey = v and v.Key or nil
		message = nil
		roomFor = nil
		if prev and prev ~= v then
			setState(prev, prev.State, prev.Affordable, false)
			raise(prev)
		end
		if not v then
			cardHolder.Visible = false
			return
		end
		setState(v, v.State, v.Affordable, true)
		raise(v)
		fillCard() -- sets the card's height first
		-- the card goes on the side away from the hex (or the other side if the hex would sit under it there)
		local side = screenOf(v).X > freeCentre().X and "Left" or "Right"
		local other = side == "Left" and "Right" or "Left"
		if underCard(v, side) and not underCard(v, other) then side = other end
		local moved = side ~= cardSide
		cardSide = side
		placeCard()
		if not cardHolder.Visible or moved then
			cardHolder.Visible = true
			bumpCard(0.86)
		elseif prev ~= v then
			bumpCard(0.96)
		end
		if underCard(v, side) then
			roomFor, roomAt = v, os.clock() + UI.RoomDelay
		end
	end

	---------------------------------------------------------------- tree state
	-- states of every hex: bought, next (buyable now), locked ("?") or hidden
	local function compute(ups)
		local states, depth = {}, {}
		for _, b in ipairs(UpgradeTree.List) do
			local have = math.clamp(ups[b.Id] or 0, 0, #b.Hexes)
			local parentOwned = not b.From or (ups[b.From.Branch] or 0) >= b.From.Index
			local reachable = parentOwned or have > 0
			local base = 0
			if not reachable then
				base = depth[b.From.Branch .. ":" .. b.From.Index] or math.huge
			end
			for i = 1, #b.Hexes do
				local key = b.Id .. ":" .. i
				if i <= have then
					states[key] = "bought"
					depth[key] = 0
				else
					local d = base + (i - have)
					depth[key] = d
					if d == 1 and reachable then
						states[key] = "next"
					elseif d <= 1 + UI.LockedPreview then
						states[key] = "locked"
					else
						states[key] = "hidden"
					end
				end
			end
		end
		return states
	end

	-- quiet: no bursts or pops (they only play while the tree is open)
	local function refresh(quiet)
		local ups = effective()
		local coins = coinsLeft()
		local fxOn = built and root.Visible and not quiet
		UIKit.numberTo(coinLabel, math.max(0, coins), NumberFormat.Short) -- buys on their way already taken off
		if not startView then
			startView = makeHexView(map, "Start", 0, 0, nil, nil, nameSize)
		end
		setState(startView, "start", false, selectedKey == "Start")
		local states = compute(ups)
		local x0, x1, y0, y1 = -HALF_W, HALF_W, -HALF_H, HALF_H
		local f -- the next hexes' box
		for _, b in ipairs(UpgradeTree.List) do
			for i, h in ipairs(b.Hexes) do
				local key = b.Id .. ":" .. i
				local st = states[key]
				local v = views[key]
				if st == "hidden" then
					if v then setState(v, "hidden", false, false) end
				else
					local x, y = UpgradeTree.ToPixel(h.Q, h.R, LAYOUT)
					local isNew = false
					if not v then
						v = makeHexView(map, key, x, y, b, i, nameSize)
						views[key] = v
						isNew = true
					end
					local prev = v.State
					local afford = st == "next" and coins >= h.Cost
					v.Affordable = afford
					setState(v, st, afford, selectedKey == key)
					if fxOn then
						if prev == "next" and st == "bought" then
							boughtFx(v)
						elseif isNew or prev == "hidden" then
							popView(v, 0)
						elseif prev == "locked" and st == "next" then
							popView(v, 0.6)
						end
					end
					x0, x1 = math.min(x0, x - HALF_W), math.max(x1, x + HALF_W)
					y0, y1 = math.min(y0, y - HALF_H), math.max(y1, y + HALF_H)
					if st == "next" then
						f = f or { X0 = math.huge, X1 = -math.huge, Y0 = math.huge, Y1 = -math.huge }
						f.X0, f.X1 = math.min(f.X0, x - HALF_W), math.max(f.X1, x + HALF_W)
						f.Y0, f.Y1 = math.min(f.Y0, y - HALF_H), math.max(f.Y1, y + HALF_H)
					end
				end
			end
		end
		box = { X0 = x0, X1 = x1, Y0 = y0, Y1 = y1 }
		frontier = f
		built = true
		if hovered and not hovered.Container.Visible then setHover(nil) end
		if selectedKey then
			local sv = viewOf(selectedKey)
			if not sv or not sv.Container.Visible then select(nil) else fillCard() end
		end
		if root.Visible then applyView() end
	end

	---------------------------------------------------------------- buying
	local function fail(v, why)
		audio("Error")
		shake(v)
		if not v then return end
		if selectedKey ~= v.Key then select(v) end
		message = { Text = why, Color = COL.PriceNo, Until = os.clock() + 2.5 }
		fillCard()
		bumpCard(1.06)
	end

	-- one request at a time, UI.BuyGap apart (the server takes one shop request per 0.2 s)
	local pump
	pump = function()
		if inFlight or #queue == 0 then return end
		local waitFor = lastSent + UI.BuyGap - os.clock()
		if waitFor > 0 then
			if not pumpQueued then
				pumpQueued = true
				task.delay(waitFor, function()
					pumpQueued = false
					pump()
				end)
			end
			return
		end
		local job = queue[1]
		inFlight, lastSent = true, os.clock()
		job.Sent = true
		task.spawn(function()
			local t0 = os.clock()
			local okCall, res, msg = pcall(function()
				return shop:InvokeServer("BuyUpgrade", job.Branch, job.Level)
			end)
			inFlight = false
			if queue[1] ~= job then
				pump()
				return
			end
			if okCall and res == true then
				table.remove(queue, 1)
				confirmed[job.Branch] = { Level = job.Level, At = os.clock() }
				log("buy %s %d -> ok (%.2f s)", job.Branch, job.Level, os.clock() - t0)
				refresh()
			elseif okCall and msg == "Already bought" then
				-- the server already has this level (a repeated request): nothing was spent, the hex is owned
				table.remove(queue, 1)
				log("buy %s %d -> already bought", job.Branch, job.Level)
				refresh()
			elseif okCall and msg == "Slow down" and job.Tries < UI.BuyRetries then
				job.Tries += 1
				job.Sent, job.Paid = false, false
				log("buy %s %d -> server busy, trying again", job.Branch, job.Level)
			else
				local why = okCall and tostring(msg or "Can't buy that") or "Something went wrong"
				log("buy %s %d -> refused: %s (put back)", job.Branch, job.Level, why)
				table.clear(queue) -- later buys may depend on this one: put them all back
				refresh()
				fail(views[job.Key], why)
			end
			pump()
		end)
	end

	local function requestBuy(v)
		local b, lvl = v and v.Branch, v and v.Level
		if not b then return end
		local ups = effective()
		local have = ups[b.Id] or 0
		if lvl <= have then
			log("buy %s %d -> already bought (a late extra click, nothing sent)", b.Id, lvl)
			return
		end
		if lvl ~= have + 1 then
			fail(v, "Buy " .. prerequisite(b, lvl) .. " first")
			return
		end
		local ok, why = UpgradeTree.CanBuy(ups, b.Id)
		if not ok then
			fail(v, why)
			return
		end
		local cost = b.Hexes[lvl].Cost
		if coinsLeft() < cost then
			log("buy %s %d -> not enough Coins (%s left, costs %s)", b.Id, lvl, NumberFormat.Short(coinsLeft()), NumberFormat.Short(cost))
			fail(v, "Not enough Coins")
			return
		end
		table.insert(queue, { Branch = b.Id, Level = lvl, Cost = cost, Key = v.Key, Tries = 0 })
		log("buy %s %d (%s Coins) -> shown bought, sent to the server", b.Id, lvl, NumberFormat.Short(cost))
		refresh() -- flips the hex to blue with the burst and reveals the next one
		message = { Text = "Bought!", Color = COL.PriceOk, Until = os.clock() + 1.5 }
		fillCard()
		pump()
	end

	-- a tap (click, finger or gamepad A) at screen px `p`
	local function tapAt(p, how)
		local v, why = pick(p)
		if not v then
			log("%s on empty space at %d,%d, hex %s, zoom %.2f pan %d,%d -> card closed", how, p.X, p.Y, tostring(why),
				zoom, pan.X, pan.Y)
			select(nil)
			return
		end
		if v.Key == selectedKey and v.State == "next" then
			log("%s on %s (next, card open) -> buy", how, v.Key)
			requestBuy(v)
			return
		end
		log("%s on %s (%s) -> card", how, v.Key, v.State)
		select(v)
		audio("UIClick")
	end

	buy.Activated:Connect(function()
		local v = viewOf(selectedKey)
		if v and v.Branch then
			log("BUY button on %s", v.Key)
			requestBuy(v)
		end
	end)

	---------------------------------------------------------------- pointer input (mouse, touch)
	local press = nil -- { Kind, Input, Start, Origin, PanOrigin, Moved, Samples }
	local touchOrder = {} -- touches on the tree, oldest first
	local touchPos = {} -- InputObject -> screen px
	local pinch = nil -- { Mid, Dist }

	-- A pointer in px from the tree's top-left corner (the space of root.AbsoluteSize, pan and the hexes). An
	-- InputObject's Position and AbsolutePosition are measured from the same corner on every device, so the difference
	-- is right everywhere. Until 2026-12-17 it added the top bar to touches (and used the mouse's screen location):
	-- on a phone with a notch the corner sits at the safe area (62, 78 on an iPhone 17 Pro, not 0, 58), and a tap on
	-- Roll Speed I opened Start, one hex to the left.
	local function pointerOf(input)
		return Vector2.new(input.Position.X, input.Position.Y) - root.AbsolutePosition
	end

	local function inRect(obj, p)
		if not obj.Visible then return false end
		local a = obj.AbsolutePosition - root.AbsolutePosition
		local z = obj.AbsoluteSize
		return p.X >= a.X and p.Y >= a.Y and p.X <= a.X + z.X and p.Y <= a.Y + z.Y
	end

	local function overUi(p)
		return inRect(cardHolder, p) or inRect(coinChip, p) or inRect(closeHolder, p)
	end

	local function twoTouches()
		local a, b = touchOrder[1], touchOrder[2]
		return a and touchPos[a], b and touchPos[b]
	end

	local function pinchState()
		local a, b = twoTouches()
		if not (a and b) then return nil end
		return { Mid = (a + b) / 2, Dist = math.max((a - b).Magnitude, 1) }
	end

	local function pinchStep()
		local a, b = twoTouches()
		if not (a and b and pinch) then return end
		local mid, dist = (a + b) / 2, math.max((a - b).Magnitude, 1)
		local m = toMap(pinch.Mid)
		zoom = math.clamp(zoom * dist / pinch.Dist, UI.ZoomMin, UI.ZoomMax)
		pan = mid - screenSize() / 2 - m * zoom
		applyView()
		pinch.Mid, pinch.Dist = mid, dist
	end

	local function newPress(kind, input, p, moved)
		return { Kind = kind, Input = input, Start = p, Origin = p, PanOrigin = pan, Moved = moved, Samples = {} }
	end

	local function dragTo(p)
		if not press.Moved then
			local slop = press.Kind == "Touch" and UI.TapSlop.Touch or UI.TapSlop.Mouse
			if (p - press.Start).Magnitude <= slop then return end
			press.Moved = true
			press.Origin, press.PanOrigin = p, pan -- the drag starts here: no jump by the slop
			setHover(nil)
		end
		pan = press.PanOrigin + (p - press.Origin)
		applyView()
		press.PanOrigin = pan - (p - press.Origin) -- an edge stops the tree; coming back moves it at once
		local now = os.clock()
		table.insert(press.Samples, { now, p })
		while #press.Samples > 2 and now - press.Samples[1][1] > 0.15 do
			table.remove(press.Samples, 1)
		end
	end

	local function release(p)
		local pr = press
		press = nil
		if not pr or not root.Visible then return end
		if not pr.Moved then
			tapAt(p, pr.Kind == "Touch" and "tap" or "click")
			return
		end
		-- glide: the speed over the drag's last ~0.1 s, unless the pointer rested before letting go
		local now, smp = os.clock(), pr.Samples
		local last = smp[#smp]
		-- moving when let go: the last move came within 0.06 s, or within the frame before at a low frame rate (at
		-- 15 fps a move and the release land a frame apart, 0.067 s: every fling stopped dead until 2026-12-17)
		if last and now - last[1] < math.max(0.06, frameTime * 1.6) then
			local first = smp[1]
			for _, s in ipairs(smp) do
				if last[1] - s[1] <= 0.1 then
					first = s
					break
				end
			end
			local dt = last[1] - first[1]
			if dt > 0.01 then
				local v = (last[2] - first[2]) / dt
				if v.Magnitude > UI.GlideMax then v = v.Unit * UI.GlideMax end
				vel = v
			end
		end
		log("drag %d px -> glides on at %d px/s", math.floor((p - pr.Start).Magnitude), math.floor(vel.Magnitude))
	end

	local function hoverAt(p)
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch or overUi(p) then
			setHover(nil)
			return
		end
		setHover(pick(p))
	end

	local pointerChecks = 0
	root.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		if not treeTab then return end -- the Dice tab: drags scroll its list, not the tree
		local p = pointerOf(input)
		vel, panTarget, roomFor = Vector2.zero, nil, nil
		if pointerChecks < 2 then
			-- Studio: shows how Roblox measures positions here (the old tree mixed two of them)
			pointerChecks += 1
			log("pointer check: pointer %d,%d  input.Position %d,%d  tree corner %d,%d  top bar inset %d",
				p.X, p.Y, input.Position.X, input.Position.Y, root.AbsolutePosition.X, root.AbsolutePosition.Y,
				GuiService:GetGuiInset().Y)
		end
		if t == Enum.UserInputType.Touch then
			if not touchPos[input] then table.insert(touchOrder, input) end
			touchPos[input] = p
			if #touchOrder >= 2 then
				-- a second finger: pinch to zoom (never a tap)
				press = nil
				pinch = pinchState()
				setHover(nil)
				return
			end
			press = newPress("Touch", input, p, false)
		else
			press = newPress("Mouse", input, p, false)
		end
	end)

	root.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel and treeTab then
			panTarget = nil
			zoomAt(zoom * (1 + UI.WheelStep * (input.Position.Z > 0 and 1 or -1)), pointerOf(input))
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not root.Visible or not treeTab then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement then
			local p = pointerOf(input)
			if press and press.Kind == "Mouse" then
				dragTo(p)
			elseif not press then
				hoverAt(p)
			end
		elseif t == Enum.UserInputType.Touch and touchPos[input] then
			local p = pointerOf(input)
			touchPos[input] = p
			if pinch then
				pinchStep()
			elseif press and press.Input == input then
				dragTo(p)
			end
		end
	end)

	local function dropTouch(input)
		touchPos[input] = nil
		local i = table.find(touchOrder, input)
		if i then table.remove(touchOrder, i) end
	end

	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			if press and press.Kind == "Mouse" then release(pointerOf(input)) end
		elseif t == Enum.UserInputType.Touch and touchPos[input] then
			local p = pointerOf(input)
			dropTouch(input)
			if pinch then
				if #touchOrder >= 2 then
					pinch = pinchState() -- go on with the two fingers left
				else
					pinch = nil
					-- one finger left: it drags on from where it is (never a tap)
					local io = touchOrder[1]
					press = io and newPress("Touch", io, touchPos[io], true) or nil
				end
			elseif press and press.Input == input then
				release(p)
			end
		end
	end)

	local function cancelPointers()
		press, pinch = nil, nil
		table.clear(touchOrder)
		table.clear(touchPos)
	end
	UserInputService.WindowFocusReleased:Connect(cancelPointers)

	close.Activated:Connect(function()
		root.Visible = false
	end)

	---------------------------------------------------------------- gamepad (bound only while the tree is open)
	local PAD_ACTION = "UpgradeTreeGamepad"
	local sticks = { [Enum.KeyCode.Thumbstick1] = Vector2.zero, [Enum.KeyCode.Thumbstick2] = Vector2.zero }
	local zoomInput = 0
	local padBound = false

	local function onPad(_, state, input)
		local k = input.KeyCode
		local down = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
		if sticks[k] then
			local p = Vector2.new(input.Position.X, -input.Position.Y)
			sticks[k] = (down and p.Magnitude > 0.18) and p or Vector2.zero
		elseif k == Enum.KeyCode.ButtonR2 then
			if down then zoomInput = 1 elseif zoomInput == 1 then zoomInput = 0 end
		elseif k == Enum.KeyCode.ButtonL2 then
			if down then zoomInput = -1 elseif zoomInput == -1 then zoomInput = 0 end
		elseif k == Enum.KeyCode.ButtonA then
			if state == Enum.UserInputState.Begin then tapAt(freeCentre(), "gamepad A") end
		elseif k == Enum.KeyCode.ButtonB then
			if state == Enum.UserInputState.Begin then root.Visible = false end
		end
		return Enum.ContextActionResult.Sink -- the character and camera don't move meanwhile
	end

	local function bindPad(on)
		if on == padBound then return end
		padBound = on
		if on then
			ContextActionService:BindActionAtPriority(PAD_ACTION, onPad, false, Enum.ContextActionPriority.High.Value + 50,
				Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB,
				Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2)
		else
			ContextActionService:UnbindAction(PAD_ACTION)
			sticks[Enum.KeyCode.Thumbstick1] = Vector2.zero
			sticks[Enum.KeyCode.Thumbstick2] = Vector2.zero
			zoomInput = 0
		end
	end

	---------------------------------------------------------------- per frame (only while open)
	local function step(dt)
		frameTime += (math.min(dt, 0.25) - frameTime) * 0.2
		dt = math.min(dt, 0.1)
		if roomFor and not press and not pinch and os.clock() >= roomAt then
			local v = roomFor
			roomFor = nil
			makeRoom(v)
		end
		if not press and not pinch then
			if panTarget then
				local before = pan
				pan += (panTarget - pan) * (1 - math.exp(-dt * UI.PanEase))
				applyView()
				if (pan - before).Magnitude < 0.05 or (panTarget - pan).Magnitude < 0.5 then panTarget = nil end
			elseif vel.Magnitude > UI.GlideStop then
				pan += vel * dt
				vel *= UI.Inertia ^ (dt * 60)
				applyView()
			else
				vel = Vector2.zero
			end
		end
		local stick = sticks[Enum.KeyCode.Thumbstick1] + sticks[Enum.KeyCode.Thumbstick2]
		if stick.Magnitude > 0 then
			if stick.Magnitude > 1 then stick = stick.Unit end
			panTarget = nil
			pan -= stick * UI.StickSpeed * dt
			applyView()
		end
		if zoomInput ~= 0 then
			panTarget = nil
			zoomAt(zoom * (1 + zoomInput * UI.TriggerZoom * dt), freeCentre())
		end
		if treeTab and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			setHover(pick(freeCentre()))
		end
		-- gentle pulse on the prices you can afford
		local s = 1 + 0.07 * (0.5 + 0.5 * math.sin(os.clock() * math.pi * 2 / UI.PulseSeconds))
		for _, v in pairs(views) do
			if v.PriceScale then
				v.PriceScale.Scale = (v.State == "next" and v.Affordable) and s or 1
			end
		end
		if message and os.clock() > message.Until then
			message = nil
			fillCard()
		end
	end

	---------------------------------------------------------------- open / close
	local blur = Lighting:FindFirstChild("UpgradeTreeBlur") or Instance.new("BlurEffect")
	blur.Name = "UpgradeTreeBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting

	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layout()
		if root.Visible then applyView() end
	end)
	safeFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layout()
		if root.Visible then applyView() end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		layout()
		updateHint()
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then setHover(nil) end
		if root.Visible then applyView() end
	end)

	local hidByUs = false
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if root.Visible then
			if player:GetAttribute("HudHidden") ~= true then
				player:SetAttribute("HudHidden", true)
				hidByUs = true
			end
		elseif hidByUs then
			hidByUs = false
			player:SetAttribute("HudHidden", false)
		end
		-- the roll bar and roll slot stay on in HUD-hidden mode; the full-screen tree hides them too
		for _, n in ipairs({ "RollUI", "RevealUI" }) do
			local g = playerGui:FindFirstChild(n)
			if g then
				if root.Visible then
					if g.Enabled then
						g:SetAttribute("HiddenByTree", true)
						g.Enabled = false
					end
				elseif g:GetAttribute("HiddenByTree") then
					g:SetAttribute("HiddenByTree", nil)
					g.Enabled = true
				end
			end
		end
		if root.Visible then
			cancelPointers()
			select(nil)
			setHover(nil)
			layout()
			updateHint()
			refresh(true) -- the hexes pop in below instead
			fitView()
			bindPad(treeTab)
			-- hexes pop in from the middle outwards
			for _, v in pairs(views) do
				if v.Container.Visible then
					local d = math.sqrt(v.X * v.X + v.Y * v.Y) / (LAYOUT * 2)
					v.Pop.Scale = 0
					task.delay(math.min(d * 0.03, 0.35), function()
						tween(v.Pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
					end)
				end
			end
			if startView then popView(startView, 0.5) end
			task.delay(0.9, function() -- fallback: never leave hexes at scale 0
				for _, v in pairs(views) do v.Pop.Scale = 1 end
			end)
			blur.Enabled = true
			tween(blur, 0.25, { Size = UI.BlurSize })
			root.BackgroundTransparency = 1
			tween(root, 0.2, { BackgroundTransparency = UI.DimTransparency })
			if not renderConn then
				renderConn = RunService.RenderStepped:Connect(step)
			end
		else
			select(nil)
			setHover(nil)
			cancelPointers()
			bindPad(false)
			vel, panTarget = Vector2.zero, nil
			if renderConn then
				renderConn:Disconnect()
				renderConn = nil
			end
			tween(blur, 0.2, { Size = 0 })
			task.delay(0.25, function()
				if not root.Visible then blur.Enabled = false end
			end)
			-- never leave a hex half-popped if a tween didn't run
			for _, v in pairs(views) do v.Pop.Scale = 1 end
		end
	end)

	ProfileController.Changed:Connect(function()
		if root.Visible then refresh() end
	end)
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local now = ProfileController.Coins()
		-- the server took the Coins of the buy on its way: stop holding them back twice
		local job = queue[1]
		if job and job.Sent and not job.Paid and lastCoins - now >= job.Cost - 0.5 then job.Paid = true end
		lastCoins = now
		if root.Visible then refresh() end
	end)

	---------------------------------------------------------------- Dice tab (ProgressMenuController group)
	-- A dark window (the theme's window look, no title bar: the tab names it) in the free area; DicePanel builds its
	-- list into it as a page. The tabs sit left of the Coins pill on the top bar, the pair centred.
	local DW = UI.DiceWindow or {}
	diceWin = UIKit.panel(root, {
		Name = "DiceWindow", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = UIKit.Panel, Visible = false, ZIndex = 4,
		Active = true,
	})
	local host = {
		Pages = diceWin, Top = 0, Bar = bar, Mode = "Dark", TabWidth = DW.TabWidth or 118,
		OnStrip = function(strip)
			local gap = DW.TabGap or 14
			local tw = strip.Frame:FindFirstChildOfClass("UIListLayout")
			local n = 0
			for _ in pairs(strip.Buttons) do n += 1 end
			local stripW = n * (DW.TabWidth or 118) + (n - 1) * (tw and tw.Padding.Offset or 6)
			local rowW = stripW + gap + BAR.ChipWidth
			local x0 = (BAR.HintWidth - rowW) / 2
			strip.Frame.AnchorPoint = Vector2.new(0, 0)
			local tabH = (require(ReplicatedStorage.Shared.Data.UI).Theme.GroupTabs or {}).Height or 38
			strip.Frame.Position = UDim2.fromOffset(x0, (BAR.ChipHeight - tabH) / 2)
			coinChip.AnchorPoint = Vector2.new(0, 0)
			coinChip.Position = UDim2.fromOffset(x0 + stripW + gap, 0)
		end,
		OnTab = function(_, own)
			treeTab = own
			map.Visible = own
			fx.Visible = own
			hint.Visible = own
			diceWin.Visible = not own
			if not own then
				cancelPointers()
				select(nil)
				setHover(nil)
				vel, panTarget = Vector2.zero, nil
				bindPad(false)
			elseif root.Visible then
				bindPad(true)
				applyView()
			end
			layout()
		end,
	}

	layout()
	updateHint()
	return { Frame = root, Refresh = refresh, Host = host }
end

return UpgradesPanel
