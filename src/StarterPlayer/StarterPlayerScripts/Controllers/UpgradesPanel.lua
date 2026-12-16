-- UpgradesPanel: full-screen hex upgrade tree (Data.UpgradeTree) over a dimmed, blurred game.
-- Branches grow out of the green "Start" hex. Bought hexes are blue, the next hex of each branch is
-- grey with its price, and up to UI.LockedPreview hexes past it show a "?".
-- Drag (mouse / touch) to pan with inertia, wheel / pinch to zoom, tap a hex for its tooltip, tap the
-- next hex again (or BUY) to buy it. Gamepad: left stick pans, triggers zoom, A taps the hex under the
-- centre reticle, B closes. The server decides (Remotes.ShopRequest "BuyUpgrade", branchId).
-- API (ProgressMenuController): UpgradesPanel.Build(gui) -> { Frame, Refresh }; Frame.Visible opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local UpgradeTree = require(ReplicatedStorage.Shared.Data.UpgradeTree)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local UI = UpgradeTree.UI
local COL = UI.Colors
local SQ3 = math.sqrt(3)
local S = UI.HexSize
local LAYOUT = S + UI.HexGap -- centre spacing radius

local UpgradesPanel = {}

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

local function text(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = UIKit.Fonts.Display
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	for k, v in pairs(props) do
		if k ~= "Max" and k ~= "Stroke" then l[k] = v end
	end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = props.Max or 22
	c.MinTextSize = 6
	c.Parent = l
	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Color = COL.Outline
	st.Thickness = props.Stroke or 2
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = l
	l.Parent = parent
	return l
end

local function branchIcon(parent, branch, props)
	if branch.Emoji then
		return text(parent, {
			Name = "Icon", Text = branch.Emoji, Size = props.Size, Position = props.Position, ZIndex = props.ZIndex,
			Max = 64, Stroke = 0,
		})
	end
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	return UIKit.icon(parent, branch.Icon or "Upgrades", props)
end

---------------------------------------------------------------- hex view
-- One hex on the map. state: "bought" | "next" | "locked" | "start"
local function makeHexView(map, key, x, y, branch, level)
	local c = Instance.new("Frame")
	c.Name = key
	c.BackgroundTransparency = 1
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(2 * S, SQ3 * S)
	c.Position = UDim2.fromOffset(x, y)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = c
	UIKit.growFx(c, pop)

	local v = { Container = c, Pop = pop, Key = key, X = x, Y = y, Branch = branch, Level = level }
	v.Outline = hexLayer(c, S, 1, "Outline")
	v.Rim = hexLayer(c, S - 4, 2, "Rim")
	v.Fill = hexLayer(c, S - 10, 3, "Fill")
	v.Inner = hexLayer(c, S - 18, 4, "Inner")
	v.Flash = hexLayer(c, S, 9, "Flash")
	paint(v.Outline, COL.Outline)
	showLayer(v.Flash, false)

	if branch then
		v.Icon = branchIcon(c, branch, {
			Name = "Icon", Size = UDim2.fromOffset(S * 0.62, S * 0.62), Position = UDim2.fromScale(0.5, 0.4), ZIndex = 6,
		})
		v.Label = text(c, {
			Name = "Label", Text = UpgradeTree.HexName(branch.Id, level), Size = UDim2.fromOffset(S * 1.62, S * 0.34),
			Position = UDim2.fromScale(0.5, 0.72), ZIndex = 7, Max = math.floor(S * 0.32),
		})
		local row = Instance.new("Frame")
		row.Name = "Price"
		row.BackgroundTransparency = 1
		row.AnchorPoint = Vector2.new(0.5, 0.5)
		row.Size = UDim2.fromOffset(S * 1.2, S * 0.27)
		row.Position = UDim2.fromScale(0.5, 0.86)
		row.ZIndex = 7
		row.Parent = c
		local ps = Instance.new("UIScale")
		ps.Name = "Pulse"
		ps.Parent = row
		UIKit.centerPivot(row)
		UIKit.icon(row, "Coin", {
			Name = "CoinIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(S * 0.27, S * 0.27), ZIndex = 8,
		})
		v.PriceText = text(row, {
			Name = "Value", Text = NumberFormat.Short(branch.Hexes[level].Cost), AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, S * 0.31, 0.5, 0), Size = UDim2.new(1, -S * 0.31, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Max = math.floor(S * 0.27),
		})
		v.Price = row
		v.PriceScale = ps
		v.Question = text(c, {
			Name = "Question", Text = "?", Size = UDim2.fromOffset(S, S), Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 6, Max = math.floor(S * 0.6), Stroke = 0, TextColor3 = UIKit.T.Color.TextFaint,
		})
	else
		v.Icon = UIKit.icon(c, "Upgrades", {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(S * 0.66, S * 0.66),
			Position = UDim2.fromScale(0.5, 0.4), ZIndex = 6,
		})
		v.Label = text(c, {
			Name = "Label", Text = "Start", Size = UDim2.fromOffset(S * 1.3, S * 0.36),
			Position = UDim2.fromScale(0.5, 0.75), ZIndex = 7, Max = math.floor(S * 0.34),
		})
	end
	c.Parent = map
	return v
end

local function setState(v, state, affordable)
	v.State = state
	v.Container.Visible = true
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
	v.Label.Visible = not locked
	v.Question.Visible = locked
	v.Price.Visible = nxt
	if nxt then
		v.PriceText.TextColor3 = affordable and COL.PriceOk or COL.PriceNo
	end
	-- next hexes show the price, so icon and label move up a little
	v.Icon.Position = UDim2.fromScale(0.5, nxt and 0.33 or 0.4)
	v.Icon.Size = nxt and UDim2.fromOffset(S * 0.52, S * 0.52) or UDim2.fromOffset(S * 0.62, S * 0.62)
	v.Label.Position = UDim2.fromScale(0.5, nxt and 0.63 or 0.72)
end

---------------------------------------------------------------- panel
function UpgradesPanel.Build(_gui)
	local player = Players.LocalPlayer
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeTreeUI"
	gui.DisplayOrder = 24
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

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

	-- FX layer (sparkles) above the map
	local fx = Instance.new("Frame")
	fx.Name = "Fx"
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromScale(1, 1)
	fx.ZIndex = 2
	fx.Parent = root

	-- top: Coins readout + hint
	local hud = Instance.new("Frame")
	hud.Name = "Top"
	hud.BackgroundTransparency = 1
	hud.AnchorPoint = Vector2.new(0.5, 0)
	hud.Position = UDim2.new(0.5, 0, 0, 10)
	hud.Size = UDim2.fromOffset(260, 70)
	hud.ZIndex = 3
	hud.Parent = root
	local hudScale = Instance.new("UIScale")
	hudScale.Parent = hud
	local cashChip, cashLabel = UIKit.chip(hud, "Coin", {
		Name = "Coins", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(200, 42),
	}, UIKit.Yellow)
	cashChip.ZIndex = 3
	text(hud, {
		Name = "Hint", Text = "Drag to move  •  Zoom with wheel / pinch  •  Tap a hex",
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(360, 18),
		TextColor3 = UIKit.Muted, Max = 15, Stroke = 1.5,
	})

	-- bottom: red Close button (holder carries the screen-fit scale, the button its own press scale)
	local closeHolder = Instance.new("Frame")
	closeHolder.Name = "CloseHolder"
	closeHolder.BackgroundTransparency = 1
	closeHolder.AnchorPoint = Vector2.new(0.5, 1)
	closeHolder.Position = UDim2.new(0.5, 0, 1, -16)
	closeHolder.Size = UDim2.fromOffset(176, 54)
	closeHolder.ZIndex = 5
	closeHolder.Parent = root
	local closeScale = Instance.new("UIScale")
	closeScale.Name = "FitScale"
	closeScale.Parent = closeHolder
	local close = UIKit.button(closeHolder, {
		Name = "Close", Text = "CLOSE", BackgroundColor3 = COL.Close, Size = UDim2.fromScale(1, 1), Max = 18, ZIndex = 5,
	})
	close.TextColor3 = UIKit.T.Color.Text

	-- gamepad reticle
	local reticle = Instance.new("Frame")
	reticle.Name = "Reticle"
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.Position = UDim2.fromScale(0.5, 0.5)
	reticle.Size = UDim2.fromOffset(18, 18)
	reticle.BackgroundTransparency = 1
	reticle.ZIndex = 4
	reticle.Visible = false
	reticle.Parent = root
	UIKit.corner(reticle, 9)
	UIKit.stroke(reticle, 3, Color3.new(1, 1, 1))

	-- tooltip
	local tip = Instance.new("Frame")
	tip.Name = "Tooltip"
	tip.Size = UDim2.fromOffset(230, 136)
	tip.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	tip.BackgroundTransparency = 0.04
	tip.BorderSizePixel = 0
	tip.Active = true
	tip.Visible = false
	tip.ZIndex = 6
	tip.Parent = root
	UIKit.corner(tip, 8)
	UIKit.stroke(tip, 2.5, Color3.fromRGB(225, 230, 240))
	local tipScale = Instance.new("UIScale")
	tipScale.Parent = tip
	local tipTitle = text(tip, {
		Name = "Title", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Max = 28,
	})
	local tipIconHolder = Instance.new("Frame")
	tipIconHolder.BackgroundTransparency = 1
	tipIconHolder.Position = UDim2.new(0, 10, 0, 40)
	tipIconHolder.Size = UDim2.fromOffset(26, 26)
	tipIconHolder.ZIndex = 7
	tipIconHolder.Parent = tip
	local tipEffect = text(tip, {
		Name = "Effect", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 42, 0, 38), Size = UDim2.new(1, -52, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Max = 26,
	})
	local tipSub = text(tip, {
		Name = "Sub", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 10, 0, 70), Size = UDim2.new(1, -20, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UIKit.Muted, ZIndex = 7, Max = 16, Stroke = 1.5,
	})
	local tipFoot = text(tip, {
		Name = "Foot", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 10, 0, 96), Size = UDim2.new(0.5, -10, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Max = 22,
	})
	local tipBuy = UIKit.button(tip, {
		Name = "Buy", Text = "BUY", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 92),
		Size = UDim2.new(0.42, 0, 0, 36), Max = 22, ZIndex = 8, BackgroundColor3 = UIKit.Green,
	})

	---------------------------------------------------------------- state
	local views = {} -- key -> view
	local startView
	local selectedKey = nil
	local tipMsg = nil -- { Text, Color, Until }
	local busy = false
	local pan = Vector2.zero
	local zoom = UI.ZoomStart
	local vel = Vector2.zero
	local bounds = { MinX = -S, MaxX = S, MinY = -S, MaxY = S }
	local built = false
	local renderConn
	local gamepadStick = Vector2.zero
	local zoomInput = 0

	local hexByCoord = { ["0,0"] = { Start = true } }
	for _, b in ipairs(UpgradeTree.List) do
		for i, h in ipairs(b.Hexes) do
			hexByCoord[h.Q .. "," .. h.R] = { Branch = b, Level = i, Key = b.Id .. ":" .. i }
		end
	end

	local function rootCenter()
		return root.AbsolutePosition + root.AbsoluteSize / 2
	end

	local function clampPan()
		local m = S * 1.2
		local minPx, maxPx = -(bounds.MaxX + m) * zoom, -(bounds.MinX - m) * zoom
		local minPy, maxPy = -(bounds.MaxY + m) * zoom, -(bounds.MinY - m) * zoom
		local x = math.clamp(pan.X, math.min(minPx, maxPx), math.max(minPx, maxPx))
		local y = math.clamp(pan.Y, math.min(minPy, maxPy), math.max(minPy, maxPy))
		if x ~= pan.X then vel = Vector2.new(0, vel.Y) end
		if y ~= pan.Y then vel = Vector2.new(vel.X, 0) end
		pan = Vector2.new(x, y)
	end

	local function applyView()
		clampPan()
		map.Position = UDim2.new(0.5, pan.X, 0.5, pan.Y)
		zoomScale.Scale = zoom
	end

	local function zoomAt(newZoom, screenPos)
		newZoom = math.clamp(newZoom, UI.ZoomMin, UI.ZoomMax)
		local center = rootCenter()
		screenPos = screenPos or center
		local mapPt = (screenPos - center - pan) / zoom
		pan = screenPos - center - mapPt * newZoom
		zoom = newZoom
		applyView()
	end

	local function screenOf(v)
		return rootCenter() + pan + Vector2.new(v.X, v.Y) * zoom
	end

	-- screen point -> hex info (axial rounding of the inverse flat-top transform)
	local function pick(screenPos)
		local p = (screenPos - map.AbsolutePosition) / zoom
		local q = (2 / 3 * p.X) / LAYOUT
		local r = (-1 / 3 * p.X + SQ3 / 3 * p.Y) / LAYOUT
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
		local info = hexByCoord[rx .. "," .. rz]
		if not info then return nil end
		if info.Start then return startView end
		local v = views[info.Key]
		if v and v.Container.Visible then return v end
		return nil
	end

	---------------------------------------------------------------- fx
	local function sparkle(v)
		local pos = screenOf(v) - root.AbsolutePosition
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
		local base = UDim2.fromOffset(v.X, v.Y)
		task.spawn(function()
			for i = 1, 6 do
				v.Container.Position = base + UDim2.fromOffset((i % 2 == 0 and -1 or 1) * (7 - i), 0)
				task.wait(0.035)
			end
			v.Container.Position = base
		end)
	end

	---------------------------------------------------------------- tooltip
	local tipIcon
	local function showTip(v)
		selectedKey = v and v.Key or nil
		tipMsg = nil
		if not v then
			tip.Visible = false
			return
		end
		tip.Visible = true
		tipScale.Scale = 0.85
		tween(tipScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	local function refreshTip()
		local v = selectedKey and (selectedKey == "Start" and startView or views[selectedKey])
		if not v or not v.Container.Visible then
			tip.Visible = false
			return
		end
		local now = os.clock()
		if tipIcon then tipIcon:Destroy() tipIcon = nil end
		local p = ProfileController.Get()
		local ups = p.Upgrades or {}
		if v == startView then
			tipTitle.Text = "Start"
			tipEffect.Text = "Upgrade tree"
			tipSub.Text = "Buy hexes next to blue ones"
			tipFoot.Text = ""
			tipBuy.Visible = false
		else
			local b, lvl = v.Branch, v.Level
			local hex = b.Hexes[lvl]
			local owned = ups[b.Id] or 0
			if v.State == "locked" then
				tipTitle.Text = "???"
				tipEffect.Text = "Locked"
				tipSub.Text = "Buy the hex before it first"
				tipFoot.Text = ""
				tipBuy.Visible = false
			else
				tipTitle.Text = UpgradeTree.HexName(b.Id, lvl)
				tipIcon = branchIcon(tipIconHolder, b, {
					Name = "Icon", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 8,
				})
				tipEffect.Text = UpgradeTree.FormatValue(b.Id, hex.Value) .. " " .. (b.Stat or "")
				local total = UpgradeTree.Total(b.Id, math.max(owned, v.State == "next" and lvl or owned))
				tipSub.Text = (v.State == "next" and "After: " or "Total: ") .. UpgradeTree.FormatValue(b.Id, total) .. " " .. (b.Stat or "")
				if v.State == "bought" then
					tipFoot.Text = "OWNED"
					tipFoot.TextColor3 = COL.PriceOk
					tipBuy.Visible = false
				else
					local cash = ProfileController.Coins()
					local afford = cash >= hex.Cost
					tipFoot.Text = NumberFormat.Short(hex.Cost)
					tipFoot.TextColor3 = afford and COL.PriceOk or COL.PriceNo
					tipBuy.Visible = true
					tipBuy.BackgroundColor3 = afford and UIKit.Green or UIKit.Grey
				end
			end
		end
		if tipMsg and now < tipMsg.Until then
			tipSub.Text = tipMsg.Text
			tipSub.TextColor3 = tipMsg.Color
		else
			tipSub.TextColor3 = UIKit.Muted
		end
	end

	local function placeTip()
		if not tip.Visible then return end
		local v = selectedKey == "Start" and startView or views[selectedKey or ""]
		if not v then return end
		local scale = tipScale.Scale
		local sz = tip.AbsoluteSize / math.max(scale, 0.01)
		local hs = screenOf(v) - root.AbsolutePosition
		local w = S * zoom + 10
		local x = hs.X + w
		if x + sz.X > root.AbsoluteSize.X - 8 then x = hs.X - w - sz.X end
		local y = math.clamp(hs.Y - sz.Y / 2, 8, math.max(8, root.AbsoluteSize.Y - sz.Y - 80))
		tip.Position = UDim2.fromOffset(x, y)
	end

	---------------------------------------------------------------- tree state
	local function compute(ups)
		local states, depth = {}, {}
		for _, b in ipairs(UpgradeTree.List) do
			local owned = math.clamp(ups[b.Id] or 0, 0, #b.Hexes)
			local parentOwned = not b.From or (ups[b.From.Branch] or 0) >= b.From.Index
			local reachable = parentOwned or owned > 0
			local base = 0
			if not reachable then
				base = depth[b.From.Branch .. ":" .. b.From.Index] or math.huge
			end
			for i = 1, #b.Hexes do
				local key = b.Id .. ":" .. i
				if i <= owned then
					states[key] = "bought"
					depth[key] = 0
				else
					local d = base + (i - owned)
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

	local function refresh()
		local p = ProfileController.Get()
		local ups = p.Upgrades or {}
		local cash = ProfileController.Coins()
		UIKit.numberTo(cashLabel, cash, NumberFormat.Short)
		if not startView then
			startView = makeHexView(map, "Start", 0, 0, nil, nil)
			startView.Key = "Start"
			setState(startView, "start")
		end
		local states = compute(ups)
		local minX, maxX, minY, maxY = -S, S, -S, S
		local firstBuild = not built
		for _, b in ipairs(UpgradeTree.List) do
			for i, h in ipairs(b.Hexes) do
				local key = b.Id .. ":" .. i
				local st = states[key]
				local v = views[key]
				if st == "hidden" then
					if v then
						v.Container.Visible = false
						v.State = "hidden"
					end
				else
					local x, y = UpgradeTree.ToPixel(h.Q, h.R, LAYOUT)
					local isNew = false
					if not v then
						v = makeHexView(map, key, x, y, b, i)
						views[key] = v
						isNew = true
					end
					local prev = v.State
					local afford = st == "next" and cash >= h.Cost
					v.Affordable = afford
					setState(v, st, afford)
					if not firstBuild then
						if prev == "next" and st == "bought" then
							boughtFx(v)
						elseif isNew or prev == "hidden" then
							popView(v, 0)
						elseif prev == "locked" and st == "next" then
							popView(v, 0.6)
						end
					end
					minX, maxX = math.min(minX, x), math.max(maxX, x)
					minY, maxY = math.min(minY, y), math.max(maxY, y)
				end
			end
		end
		bounds = { MinX = minX, MaxX = maxX, MinY = minY, MaxY = maxY }
		built = true
		if tip.Visible then refreshTip() end
	end

	---------------------------------------------------------------- buying
	local function fail(v, msg)
		audio("Error")
		shake(v)
		if tip.Visible then
			tipMsg = { Text = msg, Color = COL.PriceNo, Until = os.clock() + 2.5 }
			refreshTip()
			tipScale.Scale = 1.06
			tween(tipScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end

	local function tryBuy(v)
		if busy or not v or not v.Branch then return end
		local b = v.Branch
		local ups = ProfileController.Get().Upgrades or {}
		local owned = ups[b.Id] or 0
		if v.State ~= "next" or v.Level ~= owned + 1 then
			fail(v, "Buy the hex before it first")
			return
		end
		local ok, why = UpgradeTree.CanBuy(ups, b.Id)
		if not ok then fail(v, why) return end
		if ProfileController.Coins() < b.Hexes[v.Level].Cost then
			fail(v, "Not enough Coins")
			return
		end
		busy = true
		local okCall, res, msg = pcall(function()
			return shop:InvokeServer("BuyUpgrade", b.Id)
		end)
		busy = false
		if not okCall or res ~= true then
			fail(v, okCall and tostring(msg or "Can't buy that") or "Something went wrong")
			return
		end
		showTip(nil)
		-- the ProfileUpdate snapshot drives the blue flip, sparkles and reveal; refresh in case it arrived first
		refresh()
	end

	local function inside(obj, pos)
		if not obj.Visible then return false end
		local a, z = obj.AbsolutePosition, obj.AbsoluteSize
		return pos.X >= a.X and pos.Y >= a.Y and pos.X <= a.X + z.X and pos.Y <= a.Y + z.Y
	end

	local function tapAt(screenPos)
		if inside(tip, screenPos) or inside(closeHolder, screenPos) then return end
		local v = pick(screenPos)
		if not v then
			showTip(nil)
			return
		end
		if v.Key == selectedKey and v.State == "next" then
			tryBuy(v)
			return
		end
		showTip(v)
		refreshTip()
		placeTip()
		v.Pop.Scale = 1.08
		tween(v.Pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		audio("UIClick")
	end

	tipBuy.Activated:Connect(function()
		local v = selectedKey and views[selectedKey]
		if v then tryBuy(v) end
	end)

	---------------------------------------------------------------- input
	local touches = {} -- InputObject -> last position
	local mouseDown = false
	local downPos, downAt, moved = nil, 0, 0
	local pinchDist = nil
	local lastMoveAt, lastDelta = 0, Vector2.zero

	local function touchList()
		local list = {}
		for io, pos in pairs(touches) do table.insert(list, { io, pos }) end
		return list
	end

	root.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			mouseDown = true
		elseif t == Enum.UserInputType.Touch then
			touches[input] = Vector2.new(input.Position.X, input.Position.Y)
		else
			return
		end
		vel = Vector2.zero
		downPos = Vector2.new(input.Position.X, input.Position.Y)
		downAt = os.clock()
		moved = 0
		pinchDist = nil
	end)

	root.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local dir = input.Position.Z > 0 and 1 or -1
			zoomAt(zoom * (1 + UI.WheelStep * dir), Vector2.new(input.Position.X, input.Position.Y))
			placeTip()
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not root.Visible then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement and mouseDown then
			local d = Vector2.new(input.Delta.X, input.Delta.Y)
			pan += d
			moved += d.Magnitude
			lastDelta, lastMoveAt = d, os.clock()
			applyView()
		elseif t == Enum.UserInputType.Touch and touches[input] then
			local newPos = Vector2.new(input.Position.X, input.Position.Y)
			local list = touchList()
			if #list >= 2 then
				touches[input] = newPos
				local a, b = list[1][1] == input and newPos or list[1][2], list[2][1] == input and newPos or list[2][2]
				local dist = (a - b).Magnitude
				local mid = (a + b) / 2
				if pinchDist and pinchDist > 0 then
					zoomAt(zoom * dist / pinchDist, mid)
				end
				pinchDist = dist
				moved += 100 -- a pinch is never a tap
			else
				local d = newPos - touches[input]
				touches[input] = newPos
				pan += d
				moved += d.Magnitude
				lastDelta, lastMoveAt = d, os.clock()
				applyView()
			end
		elseif t == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local p = Vector2.new(input.Position.X, -input.Position.Y)
			gamepadStick = p.Magnitude > 0.18 and p or Vector2.zero
		end
	end)

	local function release(pos)
		if moved < 10 and os.clock() - downAt < 0.6 and pos then
			tapAt(pos)
		elseif os.clock() - lastMoveAt < 0.08 then
			vel = lastDelta * 60 -- px per second
		end
	end

	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 and mouseDown then
			mouseDown = false
			if root.Visible then release(Vector2.new(input.Position.X, input.Position.Y)) end
		elseif t == Enum.UserInputType.Touch and touches[input] then
			touches[input] = nil
			local remaining = #touchList()
			if remaining == 0 and root.Visible then
				release(Vector2.new(input.Position.X, input.Position.Y))
			end
			pinchDist = nil
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
			zoomInput = 0
		end
	end)

	UserInputService.InputBegan:Connect(function(input)
		if not root.Visible then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.ButtonB then
			root.Visible = false
		elseif k == Enum.KeyCode.ButtonA then
			tapAt(rootCenter())
		elseif k == Enum.KeyCode.ButtonR2 then
			zoomInput = 1
		elseif k == Enum.KeyCode.ButtonL2 then
			zoomInput = -1
		end
	end)

	close.Activated:Connect(function()
		root.Visible = false
	end)

	---------------------------------------------------------------- per frame (only while open)
	local function step(dt)
		dt = math.min(dt, 0.1)
		local dragging = mouseDown or next(touches) ~= nil
		if not dragging and vel.Magnitude > 1 then
			pan += vel * dt
			vel *= UI.Inertia ^ (dt * 60)
			applyView()
		elseif not dragging then
			vel = Vector2.zero
		end
		if gamepadStick.Magnitude > 0 then
			pan -= gamepadStick * 700 * dt
			applyView()
		end
		if zoomInput ~= 0 then
			zoomAt(zoom * (1 + zoomInput * 1.4 * dt))
		end
		-- gentle pulse on affordable next hexes
		local s = 1 + 0.07 * (0.5 + 0.5 * math.sin(os.clock() * math.pi * 2 / UI.PulseSeconds))
		for _, v in pairs(views) do
			if v.State == "next" and v.PriceScale then
				v.PriceScale.Scale = v.Affordable and s or 1
			end
		end
		placeTip()
		if tipMsg and os.clock() > tipMsg.Until then
			tipMsg = nil
			refreshTip()
		end
	end

	---------------------------------------------------------------- open / close
	local blur = Lighting:FindFirstChild("UpgradeTreeBlur") or Instance.new("BlurEffect")
	blur.Name = "UpgradeTreeBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting

	local function fit()
		local s = UIKit.hudScale()
		hudScale.Scale = s
		closeScale.Scale = s
		reticle.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)

	local everOpened = false
	local hidByUs = false
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		local lp = game:GetService("Players").LocalPlayer
		if root.Visible then
			if lp:GetAttribute("HudHidden") ~= true then lp:SetAttribute("HudHidden", true) hidByUs = true end
		elseif hidByUs then
			hidByUs = false
			lp:SetAttribute("HudHidden", false)
		end
		-- the roll bar and roll slot stay on in HUD-hidden mode; the full-screen tree hides them too
		local pg = lp:FindFirstChildOfClass("PlayerGui")
		for _, n in ipairs({ "RollUI", "RevealUI" }) do
			local g = pg and pg:FindFirstChild(n)
			if g then
				if root.Visible then
					if g.Enabled then g:SetAttribute("HiddenByTree", true); g.Enabled = false end
				elseif g:GetAttribute("HiddenByTree") then
					g:SetAttribute("HiddenByTree", nil); g.Enabled = true
				end
			end
		end
		if root.Visible then
			fit()
			if not everOpened then
				everOpened = true
				local vp = workspace.CurrentCamera.ViewportSize
				zoom = math.clamp(UI.ZoomStart * math.clamp(vp.Y / 720, 0.6, 1.25), UI.ZoomMin, UI.ZoomMax)
				pan = Vector2.zero
			end
			vel = Vector2.zero
			applyView()
			-- hexes pop in from the centre outwards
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
			showTip(nil)
			mouseDown = false
			table.clear(touches)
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
		if root.Visible then refresh() end
	end)

	return { Frame = root, Refresh = refresh }
end

return UpgradesPanel
