-- CastleBuildUI: the buttons of the castle's build screen (helper for CastleBuildController, no Start; castle step 2; the plan and
-- why it looks this way: docs/design-review/castle/build-screen/NOTE.md). Tokens: UIKit.T; sizes and glyphs: Data.CastleBuild.
--   * Bottom centre: the shelf, a picture of each shape; the one in your hand stands up out of it in gold. Its last two cards turn it
--     over: ROLLED (rings, fences, arches, bells, barracks: placed as they are) and SAVED (three saved castles, wide cards with a
--     picture of each, and SAVE); the one that is up says PARTS, the way back. In its place, when something that stands is chosen: MOVE, TURN, DOORS, LOOK, TAKE DOWN (a rolled thing: MOVE, TO BAG).
--   * Left of it: how many parts the castle still has room for; while you aim, what is left once this is placed. Of rolled things: slots.
--   * Top right: how tough the castle is and the roll it comes from (CastleToughUI).
--   * Right of it: undo, redo, DONE (with rolled things: SELL, DONE; with a saved castle: BUILD IT or STOP, DONE). Left edge: the floor you build on. Phones: a big green tick and TURN at the right edge,
--     and grips at the ghost itself (move it, pull a row out of it).
--   * At the part: one line, its words one after the other. Red: why it can't go there. Amber: worth knowing.
-- PUBLIC: Create(callbacks) -> ui. callbacks: Shape(id), Turn(), Undo(), Redo(), Done(), Floor(by), Place(), Act(name), Grip(name, phase,
--   point), Mark(i), Over("Rolled" or "Saved"), Item(key), Page(), Sell(), Slot(i), Save(), Look (there are looks to choose), Wear({ Style } or { Roof }). ui: Side("Parts", "Rolled" or "Saved"), Slots(list of
--   { Parts, Stand (so many stand: it is going up) } or false, something stands), HoldSlot(i or nil), Stage(i) -> where its picture goes, wide / high,
--   Save(nil, "On" or "Sure"), Build("Go", "Sure", "Stop", "Stands" or "No"), Coming(parts still to come), Items(list of { Key, Item, Mutation, Count, Line (what it does) }), HoldItem(key),
--   Looks(nil or { Shape, Style, Roof, Styles = { style } }): the strip over a chosen part's buttons, Thing(info or nil: { Item, Mutation }), Show(on), Layout(), Hold(id or nil), Size(left, after, size), Past(undo, redo), Floor(level or nil),
--   Names(list of { Point, Text, Color }): the other players' over what they hold, Act(info or nil), Tick(state), Words(text or nil, kind), WordsAt(point), Nope(), Grips(move, pull), Marks(list), Over(point) ->
--   is one of its buttons there?
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local B = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Build
local SLOTS = require(Shared.Data:WaitForChild("GameConfig")).Castle.Designs
local BUILD = require(Shared.Data:WaitForChild("CastleBuild"))
local UIKit = require(script.Parent.UIKit)
local picture = require(script.Parent.CastlePicture).Shape
local Glyphs = require(script.Parent.CastleGlyphs)
local ToughUI = require(script.Parent.CastleToughUI)
local ItemPicture = require(script.Parent.ItemPicture)
local ItemCatalog = require(Shared:WaitForChild("Util"):WaitForChild("ItemCatalog"))
local Style = require(Shared.Util:WaitForChild("CastleStyle"))

local T, C, SP = UIKit.T, UIKit.T.Color, UIKit.T.Space
local LK = BUILD.Looks
local SH, SV, SIDE, WORDS, HANDLE, SAY = BUILD.Shelf, BUILD.Saved, BUILD.Side, BUILD.Words, BUILD.Handle, BUILD.Say
local new = UIKit.new
local WHITE = C.Text
local glyph, paint = Glyphs.Draw, Glyphs.Paint

local CastleBuildUI = {}

local function isTouch() return UIS.PreferredInput == Enum.PreferredInput.Touch end
local function isPad() return UIS.PreferredInput == Enum.PreferredInput.Gamepad end

---------------------------------------------------------------- CREATE

function CastleBuildUI.Create(on)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", { Name = "CastleBuildUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 22, Enabled = false }, pg)
	local safe = new("ScreenGui", { Name = "CastleBuildSafe", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }, pg) -- (empty: it only says where a phone's screen is safe)
	local ui = { Gui = gui }
	local touch, k = false, 1 -- how it is laid out now
	local held, act, ticked = nil, nil, nil

	local function frame(name, props, parent)
		local p = { Name = name, BackgroundColor3 = C.Panel, BorderSizePixel = 0 }
		for key, v in pairs(props or {}) do p[key] = v end
		return new("Frame", p, parent or gui)
	end
	local function plate(name, radius) -- charcoal in a thick ink edge
		local f = frame(name)
		UIKit.corner(f, radius or T.Radius.L)
		UIKit.stroke(f, T.Stroke.Outline + 1, C.Ink)
		return f
	end
	local buttons = {}
	local function button(name, color, parent, fn)
		local b = UIKit.button(parent or gui, { Name = name, BackgroundColor3 = color, Text = "" })
		b.Activated:Connect(fn)
		table.insert(buttons, b)
		return b
	end
	-- (all hang on their middle: they grow from there)
	local rest = {} -- [o] = where it lies: { x, y, w, h } from the top left
	local function put(o, x, y, w, h)
		x, y, w, h = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w / 2 + 0.5) * 2, math.floor(h / 2 + 0.5) * 2
		rest[o] = { x, y, w, h }
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position, o.Size = UDim2.fromOffset(x + w / 2, y + h / 2), UDim2.fromOffset(w, h)
	end
	local function regl(b, name, px, o) -- (its glyph drawn anew at another size)
		local old = b:FindFirstChild("Glyph")
		if old then old:Destroy() end
		return glyph(b, name, px, o)
	end

	------------------------------------------------------------ the shelf
	local shelf = plate("Shelf")
	local cards = {}
	local rolled = { On = false, List = {}, Cards = {}, Page = 1 } -- what was rolled; Cards[key] = its card, built when it is first seen
	for i, id in ipairs(SH.Order) do
		local c = button(id, C.Neutral, shelf, function() on.Shape(id) end)
		c:FindFirstChildOfClass("UIStroke").Color = C.Ink
		local pic = picture(c, id)
		local key = UIKit.label(c, { Name = "Key", Text = tostring(i), Max = 13, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 4, 0, 3), TextColor3 = C.TextDim, ZIndex = 6 })
		cards[id] = { Button = c, Picture = pic, Key = key, Index = i }
	end
	local name = UIKit.label(gui, { Name = "ShapeName", Max = 22, Size = UDim2.fromOffset(220, 26), ZIndex = 6, TextColor3 = C.Gold })
	local stat = UIKit.label(gui, { Name = "ItemStat", Max = 15, Size = UDim2.fromOffset(220, 18), ZIndex = 6, TextColor3 = C.TextDim, Visible = false })
	-- the last two cards: the other sides of the shelf
	local sideUp, geo = "Parts", nil -- which one is up; how it is laid out
	local flips = {}
	for i, which in ipairs({ "Rolled", "Saved" }) do
		local b = button(i == 1 and "Flip" or "FlipSaved", C.Neutral, shelf, function() on.Over(which) end)
		flips[which] = {
			Button = b, Word = UIKit.label(b, { Name = "Label", Max = 13, AnchorPoint = Vector2.new(0.5, 1), ZIndex = 7 }),
			Key = UIKit.label(b, { Name = "Key", Text = tostring(#SH.Order + i), Max = 13, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 4, 0, 3), TextColor3 = C.TextDim, ZIndex = 8 }),
		}
	end
	local flip = flips.Rolled.Button
	local flipRoom = picture(flip, "Room") -- (on the one that says PARTS)
	local function badge(parent, badgeName, color)
		local f = frame(badgeName, { BackgroundColor3 = color or C.Red, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 8 }, parent)
		UIKit.corner(f, 11)
		UIKit.stroke(f, 2, WHITE)
		local l = UIKit.label(f, { Name = "Count", Max = 14, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), ZIndex = 9 })
		return function(n, at)
			f.Visible = n > 0
			l.Text = tostring(n)
			f.Size = UDim2.fromOffset(12 + #l.Text * 9, 21)
			f.Position = at
		end
	end
	local flipCount, comingCount = badge(flip, "Badge"), badge(flips.Saved.Button, "Badge", C.GreenDeep)
	local split = frame("Split", { BackgroundColor3 = C.Line, AnchorPoint = Vector2.new(0.5, 0.5) }, shelf)
	local page = button("Page", C.Neutral, shelf, function() on.Page() end)
	local pageText = UIKit.label(page, { Name = "Label", Max = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -4, 0, 15), ZIndex = 6 })
	local sockets = {} -- (where nothing lies yet: dents in the shelf)
	for i = 1, SH.Page do
		sockets[i] = frame("Socket", { BackgroundColor3 = C.Well, Visible = false }, shelf)
		UIKit.corner(sockets[i], T.Radius.S)
	end
	local empty = UIKit.label(shelf, { Name = "Empty", Text = BUILD.Say.NoRolls, Max = 17, TextColor3 = C.TextDim, ZIndex = 5, Visible = false })

	------------------------------------------------------------ saved castles
	local saved = { List = {}, Cards = {}, Coming = 0 }
	for i = 1, SLOTS do
		local b = button("Slot" .. i, C.Neutral, shelf, function() on.Slot(i) end)
		b:FindFirstChildOfClass("UIStroke").Color = C.Ink
		local stage = frame("Stage", { BackgroundColor3 = C.Well, ZIndex = 3, ClipsDescendants = true }, b)
		UIKit.corner(stage, T.Radius.S)
		local bar = frame("Bar", { BackgroundColor3 = C.Ink, ZIndex = 5, Visible = false }, b)
		UIKit.corner(bar, T.Radius.XS)
		local fill = frame("Fill", { BackgroundColor3 = C.Green, ZIndex = 6, Size = UDim2.fromScale(0, 1) }, bar)
		UIKit.corner(fill, T.Radius.XS)
		saved.Cards[i] = {
			Button = b, Stage = stage, Bar = bar, Fill = fill,
			Key = UIKit.label(b, { Name = "Key", Text = tostring(i), Max = 15, Size = UDim2.fromOffset(18, 18), ZIndex = 7 }),
			Label = UIKit.label(b, { Name = "Label", Max = 14, AnchorPoint = Vector2.new(0.5, 1), ZIndex = 7 }),
		}
	end
	local save = button("Save", C.Neutral, shelf, function() on.Save() end)
	local saveWord = UIKit.label(save, { Name = "Label", Max = 15, ZIndex = 6 })
	local build = button("BuildIt", C.Green, nil, function() on.Place() end)
	build.Visible = false

	------------------------------------------------------------ a part that stands
	local row = plate("Part")
	row.Visible = false
	local acts = {}
	for _, a in ipairs({
		{ "Move", "MOVE", "Move", C.Neutral }, { "Turn", "TURN", "Turn", C.Neutral }, { "Doors", "DOORS", "Door", C.Neutral },
		{ "Look", "LOOK", "Look", C.Neutral }, { "Take", "TAKE DOWN", "Hammer", C.Red },
	}) do
		local b = button(a[1], a[4], row, function() on.Act(a[1]) end)
		local l = UIKit.label(b, { Name = "Label", Text = a[2], Max = 14, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -8, 0, 16), ZIndex = 6 })
		acts[a[1]] = { Button = b, Label = l, Text = a[2], Glyph = a[3], Color = a[4] }
	end

	-- its looks: the part in every style, and its two roofs
	local looks = plate("Looks")
	looks.Visible = false
	local wear = { Styles = {}, Roofs = {}, Page = 1, Info = nil }
	local function lookCard(cardName, fn)
		local b = button(cardName, C.Neutral, looks, fn)
		b:FindFirstChildOfClass("UIStroke").Color = C.Ink
		local stage = frame("Stage", { BackgroundColor3 = C.Well, ZIndex = 3, ClipsDescendants = true, Position = UDim2.fromOffset(SH.Stage, SH.Stage), Size = UDim2.new(1, -SH.Stage * 2, 1, -SH.Stage * 2) }, b)
		UIKit.corner(stage, T.Radius.S)
		return { Button = b, Stage = stage }
	end
	local lookSplit = frame("Split", { BackgroundColor3 = C.Line, AnchorPoint = Vector2.new(0.5, 0.5) }, looks)
	local dents = {}
	local lookPage = button("LookPage", C.Neutral, looks, function()
		wear.Page += 1
		ui.Looks(wear.Info, true)
	end)
	local lookPageText = UIKit.label(lookPage, { Name = "Label", Max = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, -4, 0, 14), ZIndex = 6 })

	-- a rolled thing that stands
	local two = plate("Thing")
	two.Visible = false
	local doing = {}
	for _, a in ipairs({ { "ThingMove", "MOVE", "Move" }, { "ThingBag", "TO BAG", "Bag" } }) do
		local b = button(a[1], C.Neutral, two, function() on.Act(a[1]) end)
		doing[a[1]] = { Button = b, Glyph = a[3], Label = UIKit.label(b, { Name = "Label", Text = a[2], Max = 14, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(1, -8, 0, 16), ZIndex = 6 }) }
	end

	------------------------------------------------------------ the size
	local size = frame("Size", { BackgroundTransparency = 1 })
	local number = UIKit.label(size, { Name = "Left", Max = 60, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
	local word = UIKit.label(size, { Name = "Word", Text = "PARTS LEFT", Max = 15, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.TextDim, ZIndex = 5 })
	local track = frame("Track", { BackgroundColor3 = C.Well }, size)
	UIKit.corner(track, T.Radius.XS)
	UIKit.stroke(track, T.Stroke.Outline, C.Ink)
	local coming = frame("Coming", { BackgroundColor3 = C.Green, Size = UDim2.fromScale(0, 1) }, track) -- what you are about to place
	local used = frame("Used", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(0, 1), ZIndex = 2 }, track)
	UIKit.corner(coming, T.Radius.XS)
	UIKit.corner(used, T.Radius.XS)

	------------------------------------------------------------ undo, redo, done; floors; phone
	local undo = button("Undo", C.Neutral, nil, function() on.Undo() end)
	local redo = button("Redo", C.Neutral, nil, function() on.Redo() end)
	local turn = button("Turn", C.Neutral, nil, function() on.Turn() end)
	local done = button("Done", C.Blue, nil, function() on.Done() end)
	done.Text = "DONE"
	local doneText = nil -- (how big its word may be)
	local hints = {}
	for b, text in pairs({ [undo] = "Z", [redo] = "Y", [turn] = "R", [done] = "B" }) do
		hints[b] = UIKit.label(b, { Name = "Key", Text = text, Max = 13, Size = UDim2.fromOffset(16, 15), Position = UDim2.new(0, 4, 0, 2), TextColor3 = C.TextDim, ZIndex = 7 })
	end
	local sell = button("Sell", C.Neutral, nil, function() on.Sell() end) -- (rolled things: where undo and redo are)
	sell.Text = "SELL"
	sell.Visible = false
	local tough = ToughUI.Card(gui)
	local floors = plate("Floors")
	local up = button("Up", C.Neutral, floors, function() on.Floor(1) end)
	local down = button("Down", C.Neutral, floors, function() on.Floor(-1) end)
	local level = UIKit.label(floors, { Name = "Level", Text = "ALL", Max = 26, ZIndex = 5 })
	local levelWord = UIKit.label(floors, { Name = "Word", Text = "FLOORS", Max = 13, TextColor3 = C.TextDim, ZIndex = 5 })
	local eye = button("View", C.Neutral, nil, function() on.View() end) -- from above, or on foot: it shows the other one
	local eyeWord = UIKit.label(eye, { Name = "Label", Max = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, -4, 0, 14), ZIndex = 6 })
	hints[eye] = UIKit.label(eye, { Name = "Key", Text = "V", Max = 13, Size = UDim2.fromOffset(16, 15), Position = UDim2.new(0, 4, 0, 2), TextColor3 = C.TextDim, ZIndex = 7 })
	local above = false
	local tick = button("Tick", C.Green, nil, function() on.Place() end)
	tick.Visible = false

	local function grip(gripName, glyphName)
		local g = new("ImageButton", { Name = gripName, BackgroundColor3 = C.Gold, BorderSizePixel = 0, AutoButtonColor = false, Visible = false, ZIndex = 3,
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(HANDLE.Size, HANDLE.Size) }, gui)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
		UIKit.stroke(g, 3, C.Ink)
		glyph(g, glyphName, HANDLE.Size * 0.5, { ZIndex = 4, EdgeColor = C.GoldDeep })
		local finger = nil
		g.InputBegan:Connect(function(input)
			if finger or input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			finger = input
			on.Grip(gripName, "Down", Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset())
		end)
		UIS.InputChanged:Connect(function(input)
			if finger and (input == finger or finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
				on.Grip(gripName, "Move", Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset())
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input == finger then
				finger = nil
				on.Grip(gripName, "Up", nil)
			end
		end)
		return g
	end
	local moveGrip, pullGrip = grip("Move", "Move"), grip("Pull", "Pull")
	local cross = frame("Cross", { BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(8, 8), Visible = false }) -- gamepad: where you point
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, cross)
	UIKit.stroke(cross, 2, C.Ink)

	------------------------------------------------------------ the line at the part
	local line = frame("Words", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(10, 10), Visible = false, ZIndex = 8 })
	local lineText, lineKind = nil, nil

	------------------------------------------------------------ where everything is
	function ui.Layout()
		local vp = gui.AbsoluteSize
		local W, H = vp.X, vp.Y
		touch = isTouch()
		k = UIKit.hudScale(vp)
		-- (cameras and round corners of phones)
		local left = math.max(safe.AbsolutePosition.X, 0)
		local right = math.max(W - safe.AbsolutePosition.X - safe.AbsoluteSize.X, 0)
		local n = #SH.Order
		local gap, pad, foot, apart = SH.Gap * k, SH.Pad * k, SH.Bottom * k, SH.Apart * k
		local side = touch and SIDE.TouchButton or math.max(SIDE.Button * k, T.Touch)
		-- the number, the shelf and the three buttons are one group in the middle
		local numW = SIDE.Size * (touch and 0.72 or k)
		local numRoom, doneW = numW + SP.M * k, side * 1.75
		local rightW, card
		local function fit() -- as wide as the cards may be
			rightW = side * (touch and 2 or 3) + doneW + SP.S * (touch and 2 or 3)
			local room = W - left - right - SP.S * 2 - SP.M * k - numRoom - rightW
			card = (room - pad * 2 - n * gap - apart * 2) / (n + 2)
		end
		fit()
		local narrow = touch and card < T.Touch -- (a small phone: the number stands over the shelf's end, all lies closer)
		if narrow then
			numRoom, doneW, gap, pad, apart = 0, side * 1.3, 3, 5, 7
			fit()
		end
		card = touch and math.clamp(card, T.Touch - 6, math.max(SH.TouchCard * k, T.Touch)) or math.min(card, SH.Card * k)
		local w = (n + 2) * card + n * gap + apart * 2 + pad * 2
		local h = card + pad * 2
		local x0 = math.max((W - w) / 2, left + SP.S + numRoom)
		x0 = math.min(x0, W - right - SP.S - rightW - SP.M * k - w)
		local y0 = H - foot - h
		geo = { X = x0, Y = y0, W = w, H = h, Card = card, Gap = gap, Pad = pad, Apart = apart, NumW = numW, Narrow = narrow, Left = left + SP.S,
			High = (touch and card + SV.Gap * k + T.Touch or SV.High * k) + pad * 2 }
		for id, c in pairs(cards) do
			put(c.Button, pad + (c.Index - 1) * (card + gap), pad, card, card)
			c.Key.Visible = not touch and not isPad()
		end
		for i, s in ipairs(sockets) do put(s, pad + (i - 1) * (card + gap) + 3, pad + 3, card - 6, card - 6) end
		put(page, pad + (n - 1) * (card + gap), pad, card, card)
		regl(page, "Up", card * 0.34, { Position = UDim2.fromScale(0.5, 0.38) }).Rotation = 90
		put(empty, pad + 8, pad, w - pad * 2 - card * 2 - gap - apart * 2 - 16, card)
		for _, f in pairs(flips) do
			f.Word.Position, f.Word.Size = UDim2.new(0.5, 0, 1, touch and -2 or -4), UDim2.new(1, -4, 0, touch and 12 or 15)
			f.Key.Visible = not touch and not isPad()
		end
		rolled.Size, rolled.Pad, rolled.Gap = card, pad, gap
		local big = h * 0.62
		put(number, 0, -2, numW, big)
		number:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = math.floor(big)
		local align = narrow and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		number.TextXAlignment, word.TextXAlignment = align, align
		put(word, 0, big - 3, numW, h * 0.2)
		put(track, narrow and 0 or numW * 0.2, h - math.max(8, 10 * k), numW * 0.8, math.max(6, 8 * k))
		local x, y = x0 + w + SP.M * k, y0 + (h - side) / 2
		if not touch then
			put(turn, x, y, side, side)
			x += side + SP.S
			regl(turn, "Turn", side * 0.56)
		end
		put(undo, x, y, side, side)
		put(redo, x + side + SP.S, y, side, side)
		put(done, x + (side + SP.S) * 2, y, doneW, side)
		local most = done:FindFirstChildOfClass("UITextSizeConstraint")
		if most then
			doneText = doneText or most.MaxTextSize
			most.MaxTextSize = narrow and math.floor(doneW * 0.27) or doneText
		end
		put(sell, x, y, side * 2 + SP.S, side)
		put(build, x, y, side * 2 + SP.S, side)
		regl(undo, "Undo", side * 0.56)
		regl(redo, "Undo", side * 0.56, { Mirror = true })
		for _, l in pairs(hints) do l.Visible = not touch and not isPad() end
		-- the part's own buttons lie where the shelf is
		local names = on.Look and { "Move", "Turn", "Doors", "Look", "Take" } or { "Move", "Turn", "Doors", "Take" }
		acts.Look.Button.Visible = on.Look ~= nil -- (styles and roofs: when the shapes are drawn in cubes)
		local aw = (w - pad * 2 - gap * (#names - 1)) / (#names + 0.35)
		put(row, x0, y0, w, h)
		local ax = pad
		for _, id in ipairs(names) do
			local e = acts[id]
			local mine = id == "Take" and aw * 1.35 or aw
			put(e.Button, ax, pad, mine, card)
			ax += mine + gap
			regl(e.Button, e.Glyph, card * 0.36, { Position = UDim2.new(0.5, 0, touch and 0.3 or 0.36, 0) })
			e.Label.Position = UDim2.new(0.5, 0, 1, touch and -5 or -8)
		end
		local tw = (card * 1.7) * 2 + gap + pad * 2
		put(two, x0 + (w - tw) / 2, y0, tw, h)
		for i, id in ipairs({ "ThingMove", "ThingBag" }) do
			local e = doing[id]
			put(e.Button, pad + (i - 1) * (card * 1.7 + gap), pad, card * 1.7, card)
			regl(e.Button, e.Glyph, card * 0.36, { Position = UDim2.new(0.5, 0, touch and 0.3 or 0.36, 0) })
			e.Label.Position = UDim2.new(0.5, 0, 1, touch and -5 or -8)
		end
		tough.Layout(W - right - SP.M, SP.M, k, touch)
		-- floors: beside the left edge, over the thumb
		local fw, fh = side + pad * 2, side * 2 + pad * 2 + 48
		put(floors, left + SP.S + 2, touch and math.max(64, H * 0.16) or H * 0.42 - fh / 2, fw, fh)
		put(up, pad, pad, side, side)
		put(down, pad, fh - pad - side, side, side)
		put(level, 2, pad + side + 4, fw - 4, 27)
		put(levelWord, 2, pad + side + 28, fw - 4, 15)
		regl(up, "Up", side * 0.52)
		local dg = regl(down, "Up", side * 0.52)
		dg.Rotation = 180
		if touch then
			put(eye, W - right - SP.M - SIDE.TickTurn, tough.Frame.Size.Y.Offset + SP.M * 2 + 12, SIDE.TickTurn, SIDE.TickTurn)
		else
			put(eye, left + SP.S + 2, rest[floors][2] + fh + SP.M, fw, side + 8)
		end
		ui.View(above)
		-- phone: the tick where the jump button was
		if touch then
			put(tick, W - right - SP.M - SIDE.Tick, H - SIDE.Tick - h - foot - SP.L, SIDE.Tick, SIDE.Tick)
			regl(tick, "Tick", SIDE.Tick * 0.52, { EdgeColor = C.GreenDeep })
			local was = ticked
			ticked = nil
			ui.Tick(was)
			put(turn, W - right - SP.M - SIDE.Tick - SP.S - SIDE.TickTurn, H - SIDE.TickTurn - h - foot - SP.L, SIDE.TickTurn, SIDE.TickTurn)
			regl(turn, "Turn", SIDE.TickTurn * 0.5)
		end
		local inset = vp.Y * BUILD.Work.Pointer
		cross.Position = UDim2.fromOffset(W / 2, inset)
		ui.Tick(ticked)
		ui.Side(sideUp)
		if sideUp == "Rolled" then ui.HoldItem(rolled.Held) elseif sideUp == "Saved" then ui.HoldSlot(saved.Held) else ui.Hold(held) end
		if wear.Info then ui.Looks(wear.Info) end
		lineText = nil
	end

	------------------------------------------------------------ what is shown
	-- the card of a rolled thing: its picture on the stage of its tier
	local function itemCard(e)
		local c = rolled.Cards[e.Key]
		if c then return c end
		local b = button("Item", C.Neutral, shelf, function() on.Item(e.Key) end)
		b:FindFirstChildOfClass("UIStroke").Color = C.Ink
		local in2 = SH.Stage
		c = { Button = b, Stage = ItemPicture.Stage(b, e.Item, e.Mutation, { Position = UDim2.fromOffset(in2, in2), Size = UDim2.new(1, -in2 * 2, 1, -in2 * 2), ZIndex = 3 }), Badge = badge(b, "Badge") }
		rolled.Cards[e.Key] = c
		return c
	end
	local function pages() local n = #rolled.List return n <= SH.Page and 1 or math.ceil(n / (SH.Page - 1)) end
	function ui.Items(list)
		rolled.List = list
		local seen, n = {}, 0
		for _, e in ipairs(list) do
			seen[e.Key] = true
			n += e.Count
		end
		for key, c in pairs(rolled.Cards) do
			if not seen[key] then
				rest[c.Button] = nil
				local i = table.find(buttons, c.Button)
				if i then table.remove(buttons, i) end
				c.Button:Destroy()
				rolled.Cards[key] = nil
			end
		end
		rolled.Count = n
		ui.Side(sideUp)
		if rolled.On and not two.Visible then ui.HoldItem(rolled.Held) end -- (its card may lie elsewhere now)
	end
	function ui.At(i) -- the key of card i on this page; "Page": the one that turns it
		if pages() > 1 and i >= SH.Page then return "Page" end
		local e = rolled.List[(rolled.Page - 1) * (SH.Page - 1) + i]
		return e and e.Key
	end
	function ui.Page(to) -- nil: the next one
		rolled.Page = to or rolled.Page % pages() + 1
		ui.Side(sideUp)
	end
	function ui.PageOf(key)
		local i = 1
		for j, e in ipairs(rolled.List) do if e.Key == key then i = j end end
		return pages() == 1 and 1 or math.ceil(i / (SH.Page - 1))
	end
	function ui.Side(which) -- which side of the shelf is up
		local turned = sideUp ~= which
		sideUp = which
		local yes, own = which == "Rolled", which == "Saved"
		rolled.On = yes
		rolled.Page = math.clamp(rolled.Page, 1, pages())
		for _, c in pairs(cards) do c.Button.Visible = which == "Parts" end
		for _, c in ipairs(saved.Cards) do c.Button.Visible = own end
		save.Visible = own
		if geo then
			-- (saved castles need more room: the shelf grows up, its last cards stay where they are)
			local e, high = geo, own and geo.High or geo.H
			local low = high - e.Pad - e.Card
			put(shelf, e.X, e.Y + e.H - high, e.W, high)
			local x1 = e.W - e.Pad - e.Card * 2 - e.Gap
			put(flips.Rolled.Button, x1, low, e.Card, e.Card)
			put(flips.Saved.Button, x1 + e.Card + e.Gap, low, e.Card, e.Card)
			put(split, x1 - e.Apart - 1, e.Pad + 4, 2, high - e.Pad * 2 - 8)
			if e.Narrow then put(size, e.Left, e.Y + e.H - high - e.H - SP.S - (own and 0 or 30 * k), e.NumW, e.H) else put(size, e.X - SP.M * k - e.NumW, e.Y, e.NumW, e.H) end
			if own then
				local g = SV.Gap * k
				local each, tall = (x1 - e.Apart * 2 - e.Pad - g * (SLOTS - 1)) / SLOTS, high - e.Pad * 2
				local strip = touch and 17 or 22 * k
				if turned then saved.Held = nil end
				for i, c in ipairs(saved.Cards) do
					c.Button.BackgroundColor3 = saved.Held == i and C.Gold or C.Neutral
					c.Button.ZIndex = saved.Held == i and 3 or 2
					put(c.Button, e.Pad + (i - 1) * (each + g), e.Pad - (saved.Held == i and SH.Up * k or 0), each, tall)
					put(c.Stage, 4, 4, each - 8, tall - strip - 6)
					c.Aspect = (each - 8) / (tall - strip - 6)
					c.Key.Position = UDim2.fromOffset(8, 6)
					c.Label.Position, c.Label.Size = UDim2.new(0.5, 0, 1, touch and -2 or -4 * k), UDim2.new(1, -8, 0, strip - 5)
					put(c.Bar, 9, tall - strip - 14, each - 18, 8)
				end
				put(save, x1, e.Pad, e.Card * 2 + e.Gap, low - e.Pad - g)
				ui.Save(saved.Can)
			end
		end
		local many = pages()
		local fit = many == 1 and SH.Page or SH.Page - 1
		local shown = {}
		if yes and rolled.Size then
			for i = 1, fit do
				local e = rolled.List[(rolled.Page - 1) * fit + i]
				if e then
					local c = itemCard(e)
					shown[e.Key] = true
					local mine = rolled.Held == e.Key
					put(c.Button, rolled.Pad + (i - 1) * (rolled.Size + rolled.Gap), rolled.Pad - (mine and SH.Up * k or 0), rolled.Size, rolled.Size)
					c.Button.BackgroundColor3 = mine and C.Gold or C.Neutral
					c.Button.ZIndex = mine and 3 or 2
					c.Badge(e.Count > 1 and e.Count or 0, UDim2.new(1, -8, 0, 5))
				end
			end
		end
		for key, c in pairs(rolled.Cards) do c.Button.Visible = shown[key] == true end
		page.Visible = yes and many > 1
		pageText.Text = ("%d/%d"):format(rolled.Page, many)
		empty.Visible = yes and #rolled.List == 0
		for i, s in ipairs(sockets) do s.Visible = yes and #rolled.List > 0 and i > #rolled.List - (rolled.Page - 1) * fit and i <= fit end
		-- the ways over: on this side what lies on the others
		flipRoom.Parent = own and flips.Saved.Button or flip
		flipRoom.Visible = which ~= "Parts"
		local first = not yes and rolled.List[1]
		if rolled.FlipKey ~= (first and first.Key) then
			rolled.FlipKey = first and first.Key
			local old = flip:FindFirstChild("Stage")
			if old then old:Destroy() end
			if first then ItemPicture.Stage(flip, first.Item, first.Mutation, { Position = UDim2.fromOffset(SH.Stage, SH.Stage), Size = UDim2.new(1, -SH.Stage * 2, 1, -SH.Stage * 2), ZIndex = 3 }) end
		end
		local g = flip:FindFirstChild("Glyph")
		if g then g:Destroy() end
		if not yes and not first and rolled.Size then glyph(flip, "Bag", rolled.Size * 0.42, { Color = C.TextFaint, Position = UDim2.fromScale(0.5, 0.42) }) end
		local g2 = flips.Saved.Button:FindFirstChild("Glyph")
		if g2 then g2:Destroy() end
		if not own and rolled.Size then
			local some = false
			for _, e in ipairs(saved.List) do some = some or e and true end
			glyph(flips.Saved.Button, "Castle", rolled.Size * 0.44, { Color = not some and C.TextFaint or nil, Position = UDim2.fromScale(0.5, 0.42) })
		end
		flips.Rolled.Word.Text, flips.Saved.Word.Text = yes and "PARTS" or "ROLLED", own and "PARTS" or "SAVED"
		flipCount(not yes and rolled.Count or 0, UDim2.new(1, -6, 0, 4))
		comingCount(not own and saved.Coming or 0, UDim2.new(1, -6, 0, 4))
		local steps = not yes and (touch or not own) -- (a phone builds a saved castle with the tick)
		undo.Visible, redo.Visible, sell.Visible, build.Visible = steps, steps, yes, own and not touch
		floors.Visible = which == "Parts"
		if turned then
			ui.HoldItem(nil)
			saved.Held = nil
			if which == "Parts" then ui.Hold(held) else name.Visible = false end
			UIKit.popIn(shelf)
		end
	end

	-- the saved castles: list[i] = { Parts, Stand } or false; anything = something stands that could be saved
	function ui.Slots(list, anything)
		saved.List = list
		for i, c in ipairs(saved.Cards) do
			local e = list[i]
			local old = c.Stage:FindFirstChild("Glyph")
			if old then old:Destroy() end
			if not e then glyph(c.Stage, "Plus", touch and 24 or 34 * k, { Color = anything and C.Text or C.TextFaint }) end
			c.Label.Text = e and (e.Stand and SAY.Some:format(e.Stand, e.Parts) or SAY.Parts:format(e.Parts)) or anything and SAY.Save or SAY.Empty
			c.Label.TextColor3 = (e or anything) and WHITE or C.TextFaint
			c.Bar.Visible = e and e.Stand ~= nil or false
			if e and e.Stand then
				TweenService:Create(c.Fill, T.Motion.Release, { Size = UDim2.fromScale(math.clamp(e.Stand / math.max(e.Parts, 1), 0, 1), 1) }):Play()
			else
				c.Fill.Size = UDim2.fromScale(0, 1)
			end
		end
	end
	function ui.Stage(i) return saved.Cards[i].Stage, saved.Cards[i].Aspect or 1.4 end
	function ui.Coming(n)
		if n == saved.Coming then return end
		saved.Coming = n
		comingCount(sideUp ~= "Saved" and n or 0, UDim2.new(1, -6, 0, 4))
	end
	function ui.HoldSlot(i)
		local other = saved.Held ~= i
		saved.Held = i
		if sideUp ~= "Saved" then return end
		ui.Side("Saved")
		name.Visible, stat.Visible = false, false
		if i and other then UIKit.punch(saved.Cards[i].Button, 0.94, 0.16) end
	end
	function ui.Save(state) -- nil: nothing to save, or nowhere; "On"; "Sure": once more and the old one is gone
		local first = state ~= saved.Can
		saved.Can = state
		local r = rest[save]
		if not r then return end
		local old = save:FindFirstChild("Glyph")
		if old then old:Destroy() end
		local sure, px = state == "Sure", math.min(r[4] * 0.56, 28)
		save.BackgroundColor3 = sure and C.Gold or state and C.Neutral or C.NeutralDeep
		local x0 = (r[3] - px - 6 - 46) / 2 -- (icon and word are one group in the middle; the word is about 46 wide)
		if not sure then glyph(save, "Save", px, { Position = UDim2.new(0, x0 + px / 2, 0.5, 0), Color = not state and C.TextFaint or nil }) end
		saveWord.Text, saveWord.TextColor3 = sure and SAY.SaveOver or SAY.Save, state and WHITE or C.TextFaint
		saveWord.Position, saveWord.Size = UDim2.fromOffset(sure and 4 or x0 + px + 6, 0), sure and UDim2.new(1, -8, 1, 0) or UDim2.new(0, 46, 1, 0)
		if sure and first then UIKit.punch(save, 1.08, 0.16) end
	end
	local BUILDS = {
		Go = { SAY.Build, C.Green }, Sure = { SAY.Sure, C.Gold }, Stop = { SAY.Stop, C.Red }, Stands = { SAY.Stands, C.NeutralDeep, true }, No = { SAY.Build, C.NeutralDeep, true },
	}
	function ui.Build(state) -- what the button (a phone: the tick) does with the chosen castle; nil: none is chosen
		local e = BUILDS[state or "No"]
		build.Text, build.BackgroundColor3, build.TextColor3 = e[1], e[2], e[3] and C.TextFaint or WHITE
		if state == "Sure" then UIKit.punch(touch and tick or build, 1.08, 0.16) end
		if state == nil then ui.Tick(nil) elseif state == "Go" then ui.Tick(true) elseif state == "Sure" or state == "Stop" then ui.Tick(state) else ui.Tick(false) end
	end
	local function title(item, mutation, x, y) -- the name of a rolled thing in its tier's colour, and its number
		name.Text, name.TextColor3 = ItemPicture.Name(item, mutation), UIKit.tierColor(item.Rarity)
		put(name, x - 160, y - 32 * k, 320, 28 * k)
		name.Visible = true
	end
	function ui.HoldItem(key)
		local other = rolled.Held ~= key
		rolled.Held = key
		stat.Visible = false
		if not rolled.On then return end
		if key and other then rolled.Page = ui.PageOf(key) end
		ui.Side("Rolled")
		name.Visible = false
		for _, e in ipairs(key and rolled.List or {}) do
			if e.Key == key and rolled.Cards[key] and rolled.Cards[key].Button.Visible then
				local r, f = rest[rolled.Cards[key].Button], rest[shelf]
				local x, y = f[1] + r[1] + r[3] / 2, f[2] + r[2]
				if e.Line then
					stat.Text, stat.Visible = e.Line, true
					put(stat, x - 110, y - 20 * k, 220, 17 * k)
					y -= 17 * k
				end
				title(e.Item, e.Mutation, x, y)
				if other then UIKit.punch(name, 0.6, 0.16) end
			end
		end
	end
	function ui.Thing(info) -- a rolled thing that stands is chosen
		local was = two.Visible
		two.Visible = info ~= nil
		shelf.Visible = info == nil
		if info then
			if not was then UIKit.popIn(two) end
			stat.Visible = false
			title(info.Item, info.Mutation, rest[shelf][1] + rest[shelf][3] / 2, rest[shelf][2])
		elseif was then
			ui.HoldItem(nil)
		end
	end

	function ui.Hold(id)
		held = id
		local any = id ~= nil and cards[id] ~= nil
		for shape, c in pairs(cards) do
			local mine = shape == id
			local b, r = c.Button, rest[c.Button]
			b.BackgroundColor3 = mine and C.Gold or C.Neutral
			b.ZIndex = mine and 3 or 2
			TweenService:Create(b, T.Motion.Release, { Position = UDim2.fromOffset(r[1] + r[3] / 2, r[2] + r[4] / 2 - (mine and SH.Up * k or 0)) }):Play()
			c.Key.TextColor3 = mine and WHITE or C.TextDim
		end
		name.Visible = any and not act
		if any then
			local r, f = rest[cards[id].Button], rest[shelf]
			name.Text, name.TextColor3 = string.upper(B.Shapes[id].Name), C.Gold
			put(name, f[1] + r[1] + r[3] / 2 - 110, f[2] + r[2] - SH.Up * k - 32 * k, 220, 28 * k)
			UIKit.punch(name, 0.6, 0.16)
		end
	end

	local shownLeft = nil
	function ui.Size(left, after, total, what)
		word.Text = what
		local show = after or left
		number.TextColor3 = show < 0 and C.Red or after and after ~= left and C.Green or left <= 0 and C.Red or WHITE
		number.Text = tostring(math.max(show, 0))
		if shownLeft ~= show then
			if shownLeft then UIKit.punch(number, 1.12, 0.14) end
			shownLeft = show
		end
		total = math.max(total, 1)
		used.Size = UDim2.fromScale(math.clamp((total - math.max(left, after or left)) / total, 0, 1), 1)
		coming.Size = UDim2.fromScale(math.clamp((total - math.min(left, after or left)) / total, 0, 1), 1)
		used.BackgroundColor3 = left <= 0 and C.Red or WHITE
	end

	local function able(b, yes)
		b.BackgroundColor3 = yes and C.Neutral or C.NeutralDeep
		local g = b:FindFirstChild("Glyph")
		if g then paint(g, yes and WHITE or C.TextFaint) end
	end
	function ui.Past(canUndo, canRedo)
		able(undo, canUndo)
		able(redo, canRedo)
	end

	function ui.Floor(at, top)
		level.Text = at and tostring(at + 1) or "ALL"
		levelWord.Text = at and "FLOOR" or "FLOORS"
		level.TextColor3 = at and C.Gold or WHITE
		able(up, not at or at < top)
		able(down, at ~= nil)
	end

	-- a part that stands is chosen: { Count = how many come down with it, Sure, Doors, Fight }
	function ui.Act(info)
		local was = act
		act = info
		row.Visible, shelf.Visible = info ~= nil, info == nil
		if info and not was then UIKit.popIn(row) elseif was and not info then
			stat.Visible = false
			ui.Hold(held)
		end
		name.Visible = held ~= nil or info ~= nil
		if not info then return end
		-- its name over the middle
		local f = rest[shelf]
		name.Text, name.TextColor3 = string.upper(B.Shapes[info.Shape].Name), WHITE
		put(name, f[1] + f[3] / 2 - 110, f[2] - 32 * k, 220, 28 * k)
		stat.Visible = info.Item ~= nil
		if info.Item then -- (a special room: which one, and what it is)
			stat.Text = string.upper(info.Room)
			put(stat, f[1] + f[3] / 2 - 160, f[2] - 20 * k, 320, 17 * k)
			title(info.Item, info.Mutation, f[1] + f[3] / 2, f[2] - 17 * k)
		end
		for id, e in pairs(acts) do
			local can = not info.Fight and (id ~= "Turn" or info.CanTurn ~= false) 
			e.Button.BackgroundColor3 = not can and C.NeutralDeep or (id == "Doors" and info.Doors or id == "Look" and info.Looks) and C.Teal or e.Color
			e.Label.TextColor3 = can and WHITE or C.TextFaint
			local g = e.Button:FindFirstChild("Glyph")
			if g then paint(g, can and WHITE or C.TextFaint) end
		end
		local t = acts.Take
		-- (a phone's button is small: the hammer says what it does)
		t.Label.Text = info.Sure and (touch and "ALL %d?" or "ALL %d DOWN?"):format(info.Count) or info.Count > 1 and (touch and "TAKE %d" or "TAKE DOWN %d"):format(info.Count) or touch and "TAKE" or t.Text
		if info.Sure then UIKit.punch(t.Button, 1.08, 0.16) end
	end

	function ui.Looks(info, turned) -- (turned: the next page)
		local was = wear.Info
		wear.Info = info
		looks.Visible = info ~= nil
		if not info then return end
		local e, r = geo, rest[shelf]
		local S = B.Shapes[info.Shape]
		local roofs = (S.Body == "Hollow" or S.Body == "Round") and not S.Gate
		local card = touch and math.max(e.Card * LK.Card, T.Touch) or e.Card * LK.Card
		local room = math.floor((e.W - e.Pad * 2 - (roofs and card * 2 + e.Gap + LK.Apart * 2 or 0) + e.Gap) / (card + e.Gap))
		local fit = math.min(room, LK.Most + 1)
		local many = #info.Styles <= fit and 1 or math.ceil(#info.Styles / (fit - 1))
		local each = many == 1 and fit or fit - 1
		if not turned and (not was or was.Shape ~= info.Shape or was.Style ~= info.Style) then
			wear.Page = math.ceil((table.find(info.Styles, info.Style) or 1) / each) -- (where the one it wears is)
		end
		wear.Page = (wear.Page - 1) % many + 1
		local n = many == 1 and #info.Styles or each
		local w = n * (card + e.Gap) - e.Gap + (many > 1 and card + e.Gap or 0) + (roofs and card * 2 + e.Gap + LK.Apart * 2 or 0) + e.Pad * 2
		local h = card + e.Pad * 2
		put(looks, r[1] + (r[3] - w) / 2, r[2] - LK.Gap * k - h, w, h)
		local function show(c, x, mine, style, roof, tint)
			c.Button.Visible = true
			c.Button.BackgroundColor3 = mine and C.Gold or C.Neutral
			c.Button.ZIndex = mine and 3 or 2
			c.Stage.BackgroundColor3 = tint and C.Well:Lerp(tint, LK.Tint) or C.Well
			put(c.Button, x, e.Pad, card, card)
			local key = info.Shape .. Style.Drawn(style) .. tostring(roof)
			if c.Key ~= key then
				c.Key = key
				if c.Picture then c.Picture:Destroy() end
				c.Picture = picture(c.Stage, info.Shape, Style.Drawn(style), roof)
			end
		end
		local x = e.Pad
		for i = 1, math.max(n, #wear.Styles) do
			local style = i <= n and info.Styles[(wear.Page - 1) * each + i]
			local c = wear.Styles[i]
			if style and not c then
				c = lookCard("Look" .. i, function() on.Wear({ Style = wear.Styles[i].Style }) end)
				wear.Styles[i] = c
			end
			if style then
				c.Style = style
				local item = not Style.Free(style) and ItemCatalog.Get(style)
				show(c, x, style == info.Style, style, nil, item and UIKit.tierColor(item.Rarity))
			elseif c then
				c.Button.Visible = false
			end
			if i <= n then x += card + e.Gap end
		end
		local lie = #info.Styles - (wear.Page - 1) * each -- (where none lies on the last page: dents, as on the shelf)
		for i = 1, math.max(n, #dents) do
			local dent = i <= n and i > lie
			if dent and not dents[i] then
				dents[i] = frame("Socket", { BackgroundColor3 = C.Well }, looks)
				UIKit.corner(dents[i], T.Radius.S)
			end
			if dents[i] then dents[i].Visible = dent end
			if dent then put(dents[i], e.Pad + (i - 1) * (card + e.Gap) + 3, e.Pad + 3, card - 6, card - 6) end
		end
		lookPage.Visible = many > 1
		if many > 1 then
			put(lookPage, x, e.Pad, card, card)
			regl(lookPage, "Up", card * 0.34, { Position = UDim2.fromScale(0.5, 0.38) }).Rotation = 90
			lookPageText.Text = ("%d/%d"):format(wear.Page, many)
			x += card + e.Gap
		end
		lookSplit.Visible = roofs
		x += LK.Apart * 2 - e.Gap
		if roofs then put(lookSplit, x - LK.Apart - 1, e.Pad + 4, 2, card - 8) end
		for i, roof in ipairs(B.Roofs) do
			local c = wear.Roofs[i]
			if not c then
				c = lookCard("Roof" .. i, function() on.Wear({ Roof = roof }) end)
				wear.Roofs[i] = c
			end
			if roofs then show(c, x + (i - 1) * (card + e.Gap), roof == (info.Roof or B.Roofs[1]), info.Style, roof) else c.Button.Visible = false end
		end
		-- whose look it is, over the strip
		local item = not Style.Free(info.Style) and ItemCatalog.Get(info.Style)
		stat.Visible, name.Visible = false, true
		name.Text, name.TextColor3 = string.upper(item and item.Name or info.Style or B.Styles[1]), item and UIKit.tierColor(item.Rarity) or WHITE
		put(name, r[1] + r[3] / 2 - 160, rest[looks][2] - 32 * k, 320, 28 * k)
		if not was then UIKit.popIn(looks) elseif was.Style ~= info.Style or was.Roof ~= info.Roof then UIKit.punch(name, 0.6, 0.16) end
	end

	function ui.Tick(state) -- true: it goes here; false: not here; nil: nothing in hand; "Sure", "Stop": a saved castle (ui.Build)
		if (state == "Stop") ~= (ticked == "Stop") and touch then regl(tick, state == "Stop" and "Close" or "Tick", SIDE.Tick * (state == "Stop" and 0.42 or 0.52), { EdgeColor = state == "Stop" and C.RedDeep or C.GreenDeep }) end
		ticked = state
		tick.Visible = touch and state ~= nil -- (nothing in hand: nothing to place, nothing to turn)
		turn.Visible = not touch or state ~= nil
		tick.BackgroundColor3 = state == "Stop" and C.Red or state == "Sure" and C.Gold or state and C.Green or C.NeutralDeep
		local g = tick:FindFirstChild("Glyph")
		if g then paint(g, state and WHITE or C.TextFaint) end
	end

	local KIND = { No = WHITE, Know = C.Gold, Say = WHITE } -- (as the labels of buttons: white in the dark red)
	local EDGE = { No = C.RedDeep }
	function ui.Words(text, kind)
		if text == lineText and kind == lineKind then return end
		lineText, lineKind = text, kind
		line:ClearAllChildren()
		line.Visible = text ~= nil
		if not text then return end
		local px = touch and WORDS.TouchSize or math.max(math.floor(WORDS.Size * k), 14)
		local list, x = {}, 0
		for w in string.gmatch(text, "%S+") do
			local wide = TextService:GetTextSize(w, px, Enum.Font.MontserratBlack, Vector2.new(4096, 4096)).X
			table.insert(list, { w, x, wide })
			x += wide + px * WORDS.Gap
		end
		x -= px * WORDS.Gap
		line.Size = UDim2.fromOffset(x, px * 1.25)
		for i, e in ipairs(list) do
			local l = new("TextLabel", {
				Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, e[2] + e[3] / 2, 0.5, 0), Size = UDim2.fromOffset(e[3] + 8, px * 1.25),
				FontFace = UIKit.Fonts.Display, TextSize = px, Text = e[1], TextColor3 = KIND[kind] or WHITE, ZIndex = 9,
			}, line)
			new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = EDGE[kind] or C.Ink, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round }, l)
			local s = new("UIScale", { Scale = 0 }, l)
			TweenService:Create(s, TweenInfo.new(WORDS.Grow, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * WORDS.Each), { Scale = 1 }):Play()
		end
	end
	function ui.Free() -- how much of the lower half of the screen the shelf and the line over it leave (0..1)
		local vp = gui.AbsoluteSize
		return math.clamp((rest[shelf][2] - SH.Up * k - (touch and WORDS.TouchSize or WORDS.Size * k) - SP.M) / math.max(vp.Y / 2, 1) - 1, 0.1, 1)
	end
	function ui.WordsAt(p, side) -- over the point p; no room there: beside the part (side: { left, right, middle } on the screen); nil: right over the shelf
		if not line.Visible then return end
		local vp = gui.AbsoluteSize
		if not p then
			line.Position = UDim2.fromOffset(rest[shelf][1] + rest[shelf][3] / 2, rest[shelf][2] - SH.Up * k - SP.XS)
			return
		end
		local half = line.Size.X.Offset / 2
		-- (never over the shelf, never out of the screen)
		local top = touch and 78 or 92 -- (the wave card)
		if side and p.Y - WORDS.Up * k < top then
			local x = side[2] + half + SP.M
			if x + half > vp.X - SP.M then x = side[1] - half - SP.M end
			p = Vector2.new(x, math.max(side[3], top) + WORDS.Up * k)
		end
		line.Position = UDim2.fromOffset(math.clamp(p.X, half + SP.M, math.max(vp.X - half - SP.M, half + SP.M)), math.clamp(p.Y - WORDS.Up * k, top, rest[shelf][2] - 56 * k))
	end
	function ui.Nope() -- one wanted to place it all the same
		local s = line:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, line)
		s.Scale = 1.18
		TweenService:Create(s, T.Motion.Open, { Scale = 1 }):Play()
	end

	function ui.Grips(move, pull, beside) -- (beside: where the first one goes when there is no room for it under the ghost)
		moveGrip.Visible, pullGrip.Visible = move ~= nil, pull ~= nil
		if move then -- (never over the shelf and the name on it, never off the screen)
			local vp, r = gui.AbsoluteSize, HANDLE.Size / 2 + SP.XS
			local low = rest[shelf][2] - (SH.Up + (rolled.On and 46 or 30)) * k - r -- (what was rolled has two lines)
			if beside and move.Y > low + 4 then move = beside end
			move = Vector2.new(math.clamp(move.X, r, vp.X - r), math.clamp(move.Y, r, low))
			if pull then pull = Vector2.new(math.clamp(pull.X, r, vp.X - r), math.clamp(pull.Y, r, low)) end
		end
		if move then moveGrip.Position = UDim2.fromOffset(move.X, move.Y) end
		if pull then pullGrip.Position = UDim2.fromOffset(pull.X, pull.Y) end
	end

	-- the ways of a part, to wall up or open: { { Point, Open } }
	local marks = {}
	local names = {}
	function ui.Names(list) -- { { Point, Text, Color } }: over what the other players have in their hands
		for i = 1, math.max(#names, #(list or {})) do
			local e, l = list and list[i], names[i]
			if e and not l then
				l = UIKit.label(gui, { Name = "Friend", Max = BUILD.Hands.Name, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 1, Visible = false })
				names[i] = l
			end
			if l then
				local on = e ~= nil and e.Point.Y < rest[shelf][2] - SP.S
				if on then
					local high = touch and BUILD.Hands.TouchName or BUILD.Hands.Name
					l.Text, l.TextColor3 = e.Text, e.Color:Lerp(WHITE, 0.35)
					l.Size, l.Position = UDim2.fromOffset(220, high + 5), UDim2.fromOffset(e.Point.X, e.Point.Y - high / 2)
				end
				if on and not l.Visible then UIKit.punch(l, 0.6, 0.16) end
				l.Visible = on
			end
		end
	end
	function ui.Marks(list)
		-- (from far away they would lie on each other: pushed apart)
		for _ = 1, 6 do
			for i, a in ipairs(list or {}) do
				for j = i + 1, #list do
					local b = list[j]
					local d = b.Point - a.Point
					local far = d.Magnitude
					if far < BUILD.Mark.Apart then
						local push = (far > 1 and d / far or Vector2.new(math.cos(i * 2.4), math.sin(i * 2.4))) * (BUILD.Mark.Apart - far) / 2
						a.Point, b.Point = a.Point - push, b.Point + push
					end
				end
			end
		end
		for i = 1, math.max(#marks, #(list or {})) do
			local e = list and list[i]
			local m = marks[i]
			if e and not m then
				m = button("Way" .. i, C.Teal, nil, function() on.Mark(i) end)
				m.AnchorPoint = Vector2.new(0.5, 0.5)
				m.Size = UDim2.fromOffset(BUILD.Mark.Size, BUILD.Mark.Size)
				glyph(m, "Door", T.Touch * 0.52)
				glyph(m, "Close", T.Touch * 0.4).Name = "Shut"
				marks[i] = m
			end
			if m then
				m.Visible = e ~= nil
				if e then
					m.Position = UDim2.fromOffset(e.Point.X, e.Point.Y)
					m.BackgroundColor3 = e.Open and C.Teal or C.Neutral
					m.Glyph.Visible, m.Shut.Visible = e.Open, not e.Open
				end
			end
		end
	end

	-- is a button (or its frame) under this point of the screen?
	function ui.View(yes) -- true: from above now
		above = yes
		eyeWord.Text = yes and "ON FOOT" or "ABOVE"
		if rest[eye] then regl(eye, yes and "Walk" or "Above", rest[eye][4] * 0.44, { Position = UDim2.fromScale(0.5, 0.38) }) end
	end

	function ui.Over(p)
		for _, o in ipairs({ shelf, looks, size, undo, redo, sell, build, turn, done, floors, eye, tick }) do
			local r = rest[o]
			if r and (o.Visible or o == shelf) and p.X >= r[1] - 6 and p.X <= r[1] + r[3] + 6 and p.Y >= r[2] - 6 and p.Y <= r[2] + r[4] + 6 then return true end
		end
		return false
	end

	function ui.Show(yes)
		if yes == gui.Enabled then return end
		gui.Enabled = yes
		if yes then
			ui.Layout()
			for _, o in ipairs({ shelf, floors, eye }) do UIKit.popIn(o) end
			cross.Visible = isPad()
		end
		tough.Show(yes)
	end

	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() if gui.Enabled then ui.Layout() end end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		cross.Visible = isPad()
		if gui.Enabled then ui.Layout() end
	end)
	function ui.IsTouch() return touch end
	return ui
end

return CastleBuildUI
