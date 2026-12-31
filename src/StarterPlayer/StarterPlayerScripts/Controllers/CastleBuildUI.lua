-- CastleBuildUI: the buttons of the castle's build screen (helper for CastleBuildController, no Start; castle step 2; the plan and
-- why it looks this way: docs/design-review/castle/build-screen/NOTE.md). Tokens: UIKit.T; sizes and glyphs: Data.CastleBuild.
--   * Bottom centre: the shelf, a picture of each shape; the one in your hand stands up out of it in gold. In its place, when a
--     part that stands is chosen: MOVE, TURN, DOORS, LOOK, TAKE DOWN.
--   * Left of it: how many parts the castle still has room for; while you aim, what is left once this is placed.
--   * Right of it: undo, redo, DONE. Left edge: the floor you build on. Phones: a big green tick and TURN at the right edge,
--     and grips at the ghost itself (move it, pull a row out of it).
--   * At the part: one line, its words one after the other. Red: why it can't go there. Amber: worth knowing.
-- PUBLIC: Create(callbacks) -> ui. callbacks: Shape(id), Turn(), Undo(), Redo(), Done(), Floor(by), Place(), Act(name), Grip(name, phase,
--   point), Mark(i). ui: Show(on), Layout(), Hold(id or nil), Size(left, after, size), Past(undo, redo), Floor(level or nil),
--   Act(info or nil), Tick(state), Words(text or nil, kind), WordsAt(point), Nope(), Grips(move, pull), Marks(list), Over(point) ->
--   is one of its buttons there?
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local B = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Build
local BUILD = require(Shared.Data:WaitForChild("CastleBuild"))
local UIKit = require(script.Parent.UIKit)
local CastleGhost = require(script.Parent.CastleGhost)

local T, C, SP = UIKit.T, UIKit.T.Color, UIKit.T.Space
local SH, SIDE, WORDS, HANDLE = BUILD.Shelf, BUILD.Side, BUILD.Words, BUILD.Handle
local new = UIKit.new
local WHITE = C.Text

local CastleBuildUI = {}

local function isTouch() return UIS.PreferredInput == Enum.PreferredInput.Touch end
local function isPad() return UIS.PreferredInput == Enum.PreferredInput.Gamepad end

---------------------------------------------------------------- GLYPHS

-- a picture of small squares, white with an ink edge, px high; mirrored: the other way round
local function glyph(parent, name, px, o)
	o = o or {}
	local rows = BUILD.Glyphs[name]
	local wide = #rows[1]
	local cell = math.max(math.floor(px / math.max(#rows, wide) + 0.5), 1) -- (whole pixels: no seams)
	local box = new("Frame", {
		Name = "Glyph", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = o.Position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(cell * wide, cell * #rows), ZIndex = o.ZIndex or 5,
	}, parent)
	local edge = o.Edge or 2
	for y, row in ipairs(rows) do
		if o.Mirror then row = string.reverse(row) end
		local x = 1
		while x <= wide do
			local e = x
			while string.sub(row, e, e) == "#" do e += 1 end
			if e > x then
				local at, size = UDim2.fromOffset((x - 1) * cell, (y - 1) * cell), UDim2.fromOffset((e - x) * cell, cell)
				new("Frame", { Name = "Edge", BorderSizePixel = 0, BackgroundColor3 = o.EdgeColor or C.Ink, Position = at - UDim2.fromOffset(edge, edge),
					Size = size + UDim2.fromOffset(edge * 2, edge * 2), ZIndex = box.ZIndex }, box)
				new("Frame", { Name = "Dot", BorderSizePixel = 0, BackgroundColor3 = o.Color or WHITE, Position = at, Size = size, ZIndex = box.ZIndex + 1 }, box)
				x = e
			else
				x += 1
			end
		end
	end
	return box
end
CastleBuildUI.Glyph = glyph

local function paint(box, color)
	for _, d in ipairs(box:GetChildren()) do if d.Name == "Dot" then d.BackgroundColor3 = color end end
end

---------------------------------------------------------------- PICTURES OF THE SHAPES

local DOORS = { Room = { { 1, 9 } }, TowerRound = { { 1, 9 } }, TowerSquare = { { 1, 6 } } }
local function picture(parent, shape)
	local vf = new("ViewportFrame", {
		Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Ambient = Color3.fromRGB(150, 150, 165),
		LightColor = Color3.fromRGB(255, 248, 232), LightDirection = Vector3.new(0.6, -1.4, 1),
	}, parent)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, b in ipairs(CastleGhost.Boxes(shape, { Doors = DOORS[shape] })) do
		local p = Instance.new(b.Kind == "Wedge" and "WedgePart" or "Part")
		p.Size, p.CFrame, p.Color, p.Material, p.Anchored = b.Size, b.CFrame, b.Color, Enum.Material.SmoothPlastic, true
		p.Parent = vf
		local h = b.Size / 2
		lo, hi = lo:Min(b.CFrame.Position - h), hi:Max(b.CFrame.Position + h)
	end
	local v, more = SH.View, SH.Views[shape] or {}
	local mid, r = (lo + hi) / 2, (hi - lo).Magnitude / 2
	local cam = Instance.new("Camera")
	cam.FieldOfView = v.Fov
	local far = r / math.sin(math.rad(v.Fov / 2)) * v.Fit
	cam.CFrame = CFrame.new(mid) * CFrame.Angles(0, math.rad(more.Yaw or v.Yaw), 0) * CFrame.Angles(-math.rad(more.Pitch or v.Pitch), 0, 0) * CFrame.new(0, 0, far)
	cam.Parent = vf
	vf.CurrentCamera = cam
	return vf
end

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
	for i, id in ipairs(SH.Order) do
		local c = button(id, C.Neutral, shelf, function() on.Shape(id) end)
		c:FindFirstChildOfClass("UIStroke").Color = C.Ink
		local pic = picture(c, id)
		local key = UIKit.label(c, { Name = "Key", Text = tostring(i), Max = 13, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 4, 0, 3), TextColor3 = C.TextDim, ZIndex = 6 })
		cards[id] = { Button = c, Picture = pic, Key = key, Index = i }
	end
	local name = UIKit.label(gui, { Name = "ShapeName", Max = 22, Size = UDim2.fromOffset(220, 26), ZIndex = 6, TextColor3 = C.Gold })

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
	local hints = {}
	for b, text in pairs({ [undo] = "Z", [redo] = "Y", [turn] = "R", [done] = "B" }) do
		hints[b] = UIKit.label(b, { Name = "Key", Text = text, Max = 13, Size = UDim2.fromOffset(16, 15), Position = UDim2.new(0, 4, 0, 2), TextColor3 = C.TextDim, ZIndex = 7 })
	end
	local floors = plate("Floors")
	local up = button("Up", C.Neutral, floors, function() on.Floor(1) end)
	local down = button("Down", C.Neutral, floors, function() on.Floor(-1) end)
	local level = UIKit.label(floors, { Name = "Level", Text = "ALL", Max = 26, ZIndex = 5 })
	local levelWord = UIKit.label(floors, { Name = "Word", Text = "FLOORS", Max = 13, TextColor3 = C.TextDim, ZIndex = 5 })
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
		local gap, pad, foot = SH.Gap * k, SH.Pad * k, SH.Bottom * k
		local card = touch and math.max(SH.TouchCard * k, T.Touch) or SH.Card * k
		local side = touch and SIDE.TouchButton or math.max(SIDE.Button * k, T.Touch)
		local w = n * card + (n - 1) * gap + pad * 2
		local h = card + pad * 2
		-- the number, the shelf and the three buttons are one group in the middle
		local numW = SIDE.Size * (touch and 0.72 or k)
		local doneW = side * 1.75
		local rightW = side * (touch and 2 or 3) + doneW + SP.S * (touch and 2 or 3)
		local x0 = math.max((W - w) / 2, left + SP.S + numW + SP.M * k)
		x0 = math.min(x0, W - right - SP.S - rightW - SP.M * k - w)
		local y0 = H - foot - h
		put(shelf, x0, y0, w, h)
		for id, c in pairs(cards) do
			put(c.Button, pad + (c.Index - 1) * (card + gap), pad, card, card)
			c.Key.Visible = not touch and not isPad()
		end
		put(size, x0 - SP.M * k - numW, y0, numW, h)
		local big = h * 0.62
		put(number, 0, -2, numW, big)
		number:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = math.floor(big)
		put(word, 0, big - 3, numW, h * 0.2)
		put(track, numW * 0.2, h - math.max(8, 10 * k), numW * 0.8, math.max(6, 8 * k))
		local x, y = x0 + w + SP.M * k, y0 + (h - side) / 2
		if not touch then
			put(turn, x, y, side, side)
			x += side + SP.S
			regl(turn, "Turn", side * 0.56)
		end
		put(undo, x, y, side, side)
		put(redo, x + side + SP.S, y, side, side)
		put(done, x + (side + SP.S) * 2, y, doneW, side)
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
		-- phone: the tick where the jump button was
		if touch then
			put(tick, W - right - SP.M - SIDE.Tick, H - SIDE.Tick - h - foot - SP.L, SIDE.Tick, SIDE.Tick)
			regl(tick, "Tick", SIDE.Tick * 0.52, { EdgeColor = C.GreenDeep })
			put(turn, W - right - SP.M - SIDE.Tick - SP.S - SIDE.TickTurn, H - SIDE.TickTurn - h - foot - SP.L, SIDE.TickTurn, SIDE.TickTurn)
			regl(turn, "Turn", SIDE.TickTurn * 0.5)
		end
		local inset = vp.Y * BUILD.Work.Pointer
		cross.Position = UDim2.fromOffset(W / 2, inset)
		ui.Tick(ticked)
		ui.Hold(held)
		lineText = nil
	end

	------------------------------------------------------------ what is shown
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
	function ui.Size(left, after, total)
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
		if info and not was then UIKit.popIn(row) elseif was and not info then ui.Hold(held) end
		name.Visible = held ~= nil or info ~= nil
		if not info then return end
		-- its name over the middle
		local f = rest[shelf]
		name.Text, name.TextColor3 = string.upper(B.Shapes[info.Shape].Name), WHITE
		put(name, f[1] + f[3] / 2 - 110, f[2] - 32 * k, 220, 28 * k)
		for id, e in pairs(acts) do
			local can = not info.Fight and (id ~= "Turn" or info.CanTurn ~= false) 
			e.Button.BackgroundColor3 = not can and C.NeutralDeep or id == "Doors" and info.Doors and C.Teal or e.Color
			e.Label.TextColor3 = can and WHITE or C.TextFaint
			local g = e.Button:FindFirstChild("Glyph")
			if g then paint(g, can and WHITE or C.TextFaint) end
		end
		local t = acts.Take
		t.Label.Text = info.Sure and ("ALL %d DOWN?"):format(info.Count) or info.Count > 1 and ("TAKE DOWN %d"):format(info.Count) or t.Text
		if info.Sure then UIKit.punch(t.Button, 1.08, 0.16) end
	end

	function ui.Tick(state) -- true: it goes here; false: not here; nil: nothing in hand
		ticked = state
		tick.Visible = touch and state ~= nil -- (nothing in hand: nothing to place, nothing to turn)
		turn.Visible = not touch or state ~= nil
		tick.BackgroundColor3 = state and C.Green or C.NeutralDeep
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
	function ui.WordsAt(p, side) -- over the point p; no room there: beside the part (side: { left, right, middle } on the screen)
		if not line.Visible then return end
		local vp = gui.AbsoluteSize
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

	function ui.Grips(move, pull)
		moveGrip.Visible, pullGrip.Visible = move ~= nil, pull ~= nil
		if move then -- (never over the shelf and the name on it, never off the screen)
			local vp, r = gui.AbsoluteSize, HANDLE.Size / 2 + SP.XS
			local low = rest[shelf][2] - (SH.Up + 30) * k - r
			move = Vector2.new(math.clamp(move.X, r, vp.X - r), math.clamp(move.Y, r, low))
			if pull then pull = Vector2.new(math.clamp(pull.X, r, vp.X - r), math.clamp(pull.Y, r, low)) end
		end
		if move then moveGrip.Position = UDim2.fromOffset(move.X, move.Y) end
		if pull then pullGrip.Position = UDim2.fromOffset(pull.X, pull.Y) end
	end

	-- the ways of a part, to wall up or open: { { Point, Open } }
	local marks = {}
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
	function ui.Over(p)
		for _, o in ipairs({ shelf, size, undo, redo, turn, done, floors, tick }) do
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
			for _, o in ipairs({ shelf, floors }) do UIKit.popIn(o) end
			cross.Visible = isPad()
		end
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
