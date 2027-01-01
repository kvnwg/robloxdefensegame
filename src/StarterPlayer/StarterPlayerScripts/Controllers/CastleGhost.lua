-- CastleGhost: what the build screen draws at the castle (helper, no Start; castle step 2, docs/design-review/castle/BUILD.md
-- part G). Only on this player's screen, in workspace.ClientBuild. Colours: UIKit.T; numbers: Data.CastleBuild Ghost and Land.
--
--   Boxes(shape, cuts, style?, most?, trim?) -> { { Kind, CFrame, Size, Color } }   a part as few boxes in the space of its cells (the pictures on
--       the shelf too): what is solid of it while GameConfig.Castle.Plain, else like the real one (Util.CastleSketch), at most `most` boxes.
--       CastleGhost.Draw = function(part, cuts) -> such a list or nil: other ones for the part in your hand
--       CastleGhost.Body = function(model, name, on) -> Model or nil: what is drawn of a part, to be lit (name = who wants it; on =
--       false: no longer). Whoever draws the castle in cubes sets it, as they don't hang in the model
--   Parts(list)         the parts in your hand: { { Part, Cuts?, Loose?, Ok } } (Loose = where a special room's own things go, Util.RoomModels
--                       ctx; without: as on its card): green where they go, red where they can't. They slide
--                       there; new ones of a row come out of their middle. nil: none
--   Design(list?, quarters)     a saved castle over its place: { { Part (as saved, not turned), State = "Good", "Later", "Bad" or nil (not
--                       drawn), Bare = something stands on it } }, all of it turned round the middle of the map. Its parts come up in this
--                       order; it swings when the quarters change. nil: none
--   Other(key, color, list?)     what another player has in their hand ({ parts }), in that colour, faint; one part slides. nil: nothing
--   OtherAt(key) -> Vector3 or nil      the point over the middle of it (over several parts: as high as they are on average)
--   Rough(part, bare) -> boxes like Boxes, only a few: the outside, no doorways, in the look it has (Style, Roof, Trim); bare: nothing
--                       round its roof
--   Ways(info?)         { New, Gone, None } of CastlePreview.Ways, with info.Ways: frames of the doorways and ladders that will come
--                       (teal), of those that close (red), a cross where one could expect a way and there is none (amber)
--   Pegs(list?)         CastlePreview.Pegs: where turrets can hang
--   Marks(list?)        { { CFrame, Size, Kind, Color } } frames as Ways draws them (the ways of a part you are changing)
--   Glow(list?)         { { Model, Color, Faint? } }: what goes with what is in your hand (Controllers.CastleLinks), each in its colour
--                       (Faint: what would, if it stood there: only an edge round it)
--   Point(models?)      the part under the pointer, white; Down(models?): what comes down, red
--   Land(list, opts) -> landing      parts drop in: { { Part, Cuts, Loose? } }; opts.Ways = info: what shines once they are down;
--                       opts.Real = function(i) -> its real model or nil (hidden until the drop is over). landing.Refuse():
--                       the server said no: they turn red and go
--   Sides(spots?)       where the monsters come from ({ Vector3 }): red arrows on the ground that run in from the edge of the build area
--   Step(dt)            every frame while there is anything (true: there is)
--   Centre(part) -> the point over the middle of a part, for words
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local Data = require(Shared.Data:WaitForChild("CastleParts"))
local BUILD = require(Shared.Data:WaitForChild("CastleBuild"))
local LINKS = require(Shared.Data:WaitForChild("CastleRooms")).Links
local Util = Shared:WaitForChild("Util")
local Body = require(Util:WaitForChild("CastleBody"))
local Grid = require(Util:WaitForChild("CastleGrid"))
local Preview = require(Util:WaitForChild("CastlePreview"))
local Sketch = require(Util:WaitForChild("CastleSketch"))
local Rooms = require(Util:WaitForChild("RoomRules"))
local RoomModels = require(Util:WaitForChild("RoomModels"))
local UIKit = require(script.Parent.UIKit)

local B, CUBE = Data.Build, Data.Cube
local G, L = BUILD.Ghost, BUILD.Land
local C = UIKit.T.Color
local WHITE = Color3.new(1, 1, 1)

local CastleGhost = {}

local function back(t) -- out of its middle and a little past
	local s, u = 1.7, t - 1
	return u * u * ((s + 1) * u + s) + 1
end

---------------------------------------------------------------- BOXES

local WOOD, PATH = Color3.fromHex("8A6238"), Color3.fromHex("6D6A72")
function CastleGhost.Boxes(shape, cuts, style, most, trim)
	if not GameConfig.Castle.Plain then return Sketch.Of(shape, style, cuts, most, trim) end
	local base = B.Plain[shape]
	local col = Color3.fromRGB(base[1], base[2], base[3])
	local list = {}
	for _, t in ipairs(Body.Things(shape, cuts)) do
		local c = t.Kind == "Ladder" and WOOD or t.Kind == "Bars" and PATH or t.Rail and col:Lerp(WHITE, 0.22) or col
		table.insert(list, { Kind = t.Kind, CFrame = t.CFrame, Size = t.Size, Color = c })
	end
	return list
end
CastleGhost.Draw, CastleGhost.Body = nil, nil

local function boxesOf(part, cuts, loose)
	local kind = Rooms.KindOf(part)
	if kind then
		cuts = table.clone(cuts or {})
		cuts.Room = true
	end
	local list = CastleGhost.Draw and CastleGhost.Draw(part, cuts) or CastleGhost.Boxes(part.Shape, cuts, part.Style, nil, part.Trim)
	if not kind then return list end
	list = table.clone(list) -- (with its cook, its bellows, its sails ...)
	local ctx = loose or RoomModels.Picture(kind, Rooms.Serves((Rooms.Read(part.Room))))
	ctx.Dye = RoomModels.Dye(part.Style, part.Trim)
	local more = RoomModels.Boxes(kind, ctx)
	return table.move(more, 1, #more, #list + 1, list)
end

-- the outside of a shape in a few boxes
local rough = {}
function CastleGhost.Rough(part, bare)
	local shape, pointed = part.Shape, part.Roof == "Pointed" and not bare
	local key = table.concat({ shape, bare and "-" or "", part.Style or "", pointed and "+" or "", part.Trim or "" }, " ")
	if rough[key] then return rough[key] end
	local S = B.Shapes[shape]
	local high = B.Rows * CUBE
	local plain = GameConfig.Castle.Plain
	local all, list = CastleGhost.Boxes(shape, pointed and { Pointed = true } or nil, part.Style, 14, part.Trim), {}
	local function box(at, size, color) table.insert(list, { Kind = "Solid", CFrame = at, Size = size, Color = color }) end
	if not plain then
		list = all
	elseif S.Body == "Slant" then
		local one = { Shape = shape, X = 0, Z = 0, Level = 0, Turn = 0 }
		local cf, size = Body.Hitbox(one)
		local mid = Body.Cells(one):ToObjectSpace(cf)
		box(mid, size, all[1].Color)
		for _, side in ipairs({ -1, 1 }) do
			box(mid * CFrame.new(0, high / 2 + CUBE * 1.5, side * (size.Z - CUBE) / 2), Vector3.new(size.X, CUBE * 3, CUBE), all[1].Color:Lerp(WHITE, 0.22))
		end
	else
		for _, b in ipairs(all) do
			local round = b.CFrame.Y > high / 2
			if (S.Body == "Hollow" or S.Body == "Round") and not S.Gate then
				if round then
					table.insert(list, b)
				elseif b.CFrame.Y < 0 and b.Size.Y < 1 then -- (its floor, as high as all of it)
					box(CFrame.new(b.CFrame.X, 0, b.CFrame.Z), Vector3.new(b.Size.X, high, b.Size.Z), b.Color)
				end
			else
				table.insert(list, b)
			end
		end
	end
	if bare then
		for i = #list, 1, -1 do if list[i].CFrame.Y > high / 2 then table.remove(list, i) end end
	end
	rough[key] = list
	return list
end

---------------------------------------------------------------- PARTS TO DRAW WITH

local root, folders, anchor
local function group(name, color, look) -- what goes in there gets that colour and one line round all of it
	local m = Instance.new("Model")
	m.Name = tostring(name)
	local h = Instance.new("Highlight")
	h.FillColor, h.OutlineColor = color, color:Lerp(WHITE, look.Pale or 0.35)
	h.FillTransparency, h.OutlineTransparency = look.Fill, look.Line or 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee, h.Enabled = m, false
	h.Parent = m
	m.Parent = root
	folders[name] = { Model = m, Light = h, Color = color, Look = look }
end
local function open()
	if root and root.Parent then return end
	local f = workspace:FindFirstChild("ClientBuild")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientBuild"
		f.Parent = workspace
	end
	root = Instance.new("Folder")
	root.Name = "Castle"
	folders = {}
	for name, color in pairs({ Good = C.Green, Bad = C.Red, Later = WHITE }) do group(name, color, G[name]) end
	anchor = Instance.new("Part") -- (what the frames hang on: they are drawn over everything)
	anchor.Name, anchor.Transparency, anchor.Anchored = "Frames", 1, true
	anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
	anchor.Size, anchor.CFrame = Vector3.new(0.2, 0.2, 0.2), CFrame.new()
	anchor.Parent = root
	root.Parent = f
end

local spare = { Part = {}, WedgePart = {} }
local function take(kind, folder)
	local class = kind == "Wedge" and "WedgePart" or "Part"
	local p = table.remove(spare[class])
	if not p then
		p = Instance.new(class)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	end
	p.Parent = folder
	return p
end
local function give(p)
	p.Parent = nil
	local list = spare[p.ClassName]
	if #list < 400 then table.insert(list, p) else p:Destroy() end
end

---------------------------------------------------------------- THE PARTS IN YOUR HAND

local hand = {} -- { Part, Boxes, Parts, CF, Age, Ok, Sig }

-- what it is cut to, as text (the same boxes for the same text)
local function text(t)
	if type(t) ~= "table" then return tostring(t) end
	local list = {}
	for k, v in pairs(t) do if k ~= "Key" then table.insert(list, tostring(k) .. "=" .. text(v)) end end
	table.sort(list)
	return "{" .. table.concat(list, ",") .. "}"
end
local function sigOf(part, cuts, loose) return part.Shape .. (part.Style or "") .. (part.Trim or "") .. text(cuts) .. (part.Room and part.Room .. text(loose) or "") end

local function dress(b) -- its boxes, in its colours
	local f = folders[b.State or b.Ok and "Good" or "Bad"]
	for i, box in ipairs(b.Boxes) do
		local p = b.Parts[i]
		if p and (p.ClassName == "WedgePart") ~= (box.Kind == "Wedge") then
			give(p)
			p = nil
		end
		if not p then p = take(box.Kind, f.Model) end
		b.Parts[i] = p
		if p.Parent ~= f.Model then p.Parent = f.Model end
		p.Color = box.Color:Lerp(f.Color, f.Look.Tint)
		p.Transparency = math.max(f.Look.See, box.Clear or 0)
		p.Material = box.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end
	for i = #b.Parts, #b.Boxes + 1, -1 do
		give(b.Parts[i])
		b.Parts[i] = nil
	end
end

local moving, places = {}, {}
local function lay(b, cf, scale, flat) -- flat: squashed, on its foot
	for i, box in ipairs(b.Boxes) do
		local at, size = box.CFrame, box.Size
		if scale ~= 1 then
			at = CFrame.new(at.Position * scale) * at.Rotation
			size *= scale
		end
		if flat then
			local foot = -b.High / 2
			at = CFrame.new(at.X, foot + (at.Y - foot) * flat, at.Z) * at.Rotation
			size = Vector3.new(size.X, size.Y * flat, size.Z)
		end
		local p = b.Parts[i]
		if b.Scaled or scale ~= 1 or flat then p.Size = size end
		table.insert(moving, p)
		table.insert(places, cf * at)
	end
	b.Scaled = scale ~= 1 or flat ~= nil
end
local function flush()
	if #moving > 0 then
		workspace:BulkMoveTo(moving, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(places)
	end
end

local function newBody(part, cuts, ok, loose)
	local b = { Part = part, Parts = {}, Age = 0, Ok = ok, Sig = sigOf(part, cuts, loose), Boxes = boxesOf(part, cuts, loose), Scaled = true, High = B.Rows * CUBE }
	dress(b)
	return b
end
local function drop(b)
	for _, p in ipairs(b.Parts) do give(p) end
	table.clear(b.Parts)
end

local function lights()
	for _, f in pairs(folders) do
		local any = false
		for _, m in ipairs(f.Model:GetChildren()) do if m:IsA("BasePart") then any = true break end end
		if f.Light.Enabled ~= any then f.Light.Enabled = any end
	end
end

local function samePlace(a, b) return a.X == b.X and a.Z == b.Z and a.Level == b.Level and a.Turn == b.Turn and a.Shape == b.Shape end

function CastleGhost.Parts(list)
	open()
	local was = hand
	hand = {}
	for i, e in ipairs(list or {}) do
		-- (one part slides from place to place; in a row each keeps its own place)
		local b
		for k, o in pairs(was) do
			if #list == 1 and k == 1 or samePlace(o.Part, e.Part) then
				b = o
				was[k] = nil
				break
			end
		end
		local ok = e.Ok ~= false
		if not b then
			b = newBody(e.Part, e.Cuts, ok, e.Loose)
			b.Age = i == 1 and #list == 1 and 0 or -(i % 4) * 0.02
		else
			local sig = sigOf(e.Part, e.Cuts, e.Loose)
			b.Part = e.Part
			if sig ~= b.Sig or ok ~= b.Ok then
				if sig ~= b.Sig then b.Boxes, b.Scaled = boxesOf(e.Part, e.Cuts, e.Loose), true end
				b.Sig, b.Ok = sig, ok
				dress(b)
			end
		end
		hand[i] = b
	end
	for _, b in pairs(was) do drop(b) end
	lights()
end

---------------------------------------------------------------- A SAVED CASTLE

local whole = nil -- { Bodies = { [i] = body }, Angle, From, To, Age }
local D = BUILD.Design
function CastleGhost.Design(list, quarters)
	if not list then
		for _, b in pairs(whole and whole.Bodies or {}) do drop(b) end
		if whole then lights() end
		whole = nil
		return
	end
	open()
	local to = quarters * math.pi / 2
	if not whole then
		whole = { Bodies = {}, Angle = to, From = to, To = to, Age = 0, Late = 0 }
	elseif whole.To ~= to then
		-- (the shorter way round, on from where it is)
		local by = (to - whole.Angle + math.pi) % (2 * math.pi) - math.pi
		whole.From, whole.To, whole.Age, whole.Angle = to - by, to, 0, to - by
	end
	local was, late = whole.Bodies, 0
	whole.Bodies = {}
	for i, e in ipairs(list) do
		if e.State then
			local b
			for k, o in pairs(was) do
				if samePlace(o.Part, e.Part) then
					b = o
					was[k] = nil
					break
				end
			end
			if not b then
				b = { Part = e.Part, Parts = {}, Age = -late * D.Each, State = e.State, Boxes = CastleGhost.Rough(e.Part, e.Bare), Scaled = true, High = B.Rows * CUBE, Home = Body.Cells(e.Part) }
				late += 1
			elseif b.State ~= e.State then
				b.State = e.State
				if #b.Parts > 0 then dress(b) end
			end
			whole.Bodies[i] = b
		end
	end
	for _, b in pairs(was) do drop(b) end
	lights()
end

local function stepDesign(dt)
	local turns = whole.Angle ~= whole.To
	if turns then
		whole.Age += dt
		local k = math.min(whole.Age / D.Swing, 1)
		whole.Angle = k >= 1 and whole.To or whole.From + (whole.To - whole.From) * back(k)
	end
	local round, new = CFrame.Angles(0, whole.Angle, 0), false
	for _, b in pairs(whole.Bodies) do
		b.Age += dt
		if b.Age >= 0 then
			if #b.Parts == 0 then
				dress(b)
				new = true
			end
			if turns or not b.Still then
				local k = math.clamp(b.Age / G.Grow, 0, 1)
				b.Still = k >= 1
				lay(b, round * b.Home, k >= 1 and 1 or G.From + (1 - G.From) * back(k))
			end
		end
	end
	if new then lights() end
end

local others = {} -- [key] = { bodies }
function CastleGhost.Other(key, color, list)
	local was = others[key] or {}
	if not list or #list == 0 then
		for _, b in ipairs(was) do drop(b) end
		others[key] = nil
		if folders then lights() end
		return
	end
	open()
	if not folders[key] or folders[key].Color ~= color then
		if folders[key] then
			for _, b in ipairs(was) do drop(b) end
			was = {}
			folders[key].Model:Destroy()
		end
		group(key, color, G.Other)
	end
	local now, one = {}, #list == 1 and #was == 1 and was[1].Part.Shape == list[1].Shape
	for i, part in ipairs(list) do
		local b
		for k, o in pairs(was) do
			if one or samePlace(o.Part, part) then
				b = o
				was[k] = nil
				break
			end
		end
		if not b then
			b = { Parts = {}, Age = 0, State = key, Boxes = CastleGhost.Rough(part), Scaled = true, High = B.Rows * CUBE }
			dress(b)
		end
		b.Part, b.Home, b.Still = part, Body.Cells(part), false
		b.CF = one and b.CF or b.Home
		now[i] = b
	end
	for _, b in pairs(was) do drop(b) end
	others[key] = now
	lights()
end
function CastleGhost.OtherAt(key)
	local list = others[key]
	if not list then return nil end
	local x, z, top = 0, 0, 0
	for _, b in ipairs(list) do
		x += b.CF.X / #list
		z += b.CF.Z / #list
		top += (b.CF.Y + b.High / 2) / #list
	end
	return Vector3.new(x, top + 2, z)
end
local function stepOther(list, dt)
	for _, b in ipairs(list) do
		if not b.Still then
			b.Age += dt
			b.CF = b.CF:Lerp(b.Home, 1 - math.exp(-dt * 3.2 / G.Other.Slide))
			local k = math.clamp(b.Age / G.Grow, 0, 1)
			if k >= 1 and (b.CF.Position - b.Home.Position).Magnitude < 0.03 and b.CF.LookVector:Dot(b.Home.LookVector) > 0.9999 then b.CF, b.Still = b.Home, true end
			lay(b, b.CF, k >= 1 and 1 or G.From + (1 - G.From) * back(k))
		end
	end
end

---------------------------------------------------------------- FRAMES, MARKS

local sets = {} -- [name] = { Items = { { Bars = { adornment }, Mid, Age, Life? } } }
local function bar(name, color, see)
	local a = Instance.new("BoxHandleAdornment")
	a.Name, a.Adornee, a.AlwaysOnTop, a.ZIndex = name, anchor, true, name == "Peg" and 1 or 2
	a.Color3, a.Transparency = color, see or 0
	a.Parent = anchor
	return a
end

local function clear(name)
	for _, it in ipairs(sets[name] and sets[name].Items or {}) do
		for _, b in ipairs(it.Bars) do b.A:Destroy() end
	end
	sets[name] = { Items = {} }
end

-- bars = { { offset CFrame, size } } about mid
local function item(name, mid, bars, color, o)
	local it = { Bars = {}, Mid = mid, Age = o and o.Late or 0, Life = o and o.Life, See = o and o.See or 0 }
	for _, b in ipairs(bars) do
		local see = b[3] or it.See
		table.insert(it.Bars, { A = bar(o and o.Name or name, color, see), At = b[1], Size = b[2], See = see })
	end
	table.insert(sets[name].Items, it)
	return it
end

local function doorBars(size)
	local t, d = G.Door, size.Z + G.Reveal * 2
	local w, h = size.X, size.Y
	return {
		{ CFrame.new(), Vector3.new(w, h, 0.1), G.Open }, -- (the opening: a light in it)
		{ CFrame.new(-w / 2 - t / 2, 0, 0), Vector3.new(t, h, d) }, { CFrame.new(w / 2 + t / 2, 0, 0), Vector3.new(t, h, d) },
		{ CFrame.new(0, h / 2 + t / 2, 0), Vector3.new(w + t * 2, t, d) }, { CFrame.new(0, -h / 2 - t / 4, 0), Vector3.new(w + t * 2, t / 2, d + 1.5) },
	}
end
local function ladderBars(size)
	local t = G.Door
	local w, h = math.min(size.X * 0.5, 2.2), size.Y - 1
	local out = { { CFrame.new(-w / 2, 0, 0), Vector3.new(t, h, t) }, { CFrame.new(w / 2, 0, 0), Vector3.new(t, h, t) } }
	local n = math.floor(h / 1.9)
	for i = 1, n do table.insert(out, { CFrame.new(0, -h / 2 + (i - 0.5) * h / n, 0), Vector3.new(w, t, t) }) end
	return out
end
local function crossBars()
	local s = Vector3.new(G.Cross, G.CrossThick, G.CrossThick)
	return { { CFrame.Angles(0, 0, math.pi / 4), s }, { CFrame.Angles(0, 0, -math.pi / 4), s } }
end

local function frame(name, ways, way, color, o)
	local f = Preview.Frame(ways, way)
	return item(name, f.CFrame, f.Kind == "Door" and doorBars(f.Size) or ladderBars(f.Size), color, o)
end

local function facing(pos)
	local cam = workspace.CurrentCamera.CFrame
	return CFrame.new(pos) * cam.Rotation
end

function CastleGhost.Ways(info)
	open()
	clear("Ways")
	if not info then return end
	for _, w in ipairs(info.New) do frame("Ways", info.Ways, w, C.Teal) end
	for _, w in ipairs(info.Gone) do
		if info.Before and info.Before.Parts[w.A] then frame("Ways", info.Before, w, C.Red, { See = 0.25 }) end
	end
	for _, n in ipairs(info.None) do
		local it = item("Ways", facing(Vector3.new(n.Pos[1], n.Pos[2], n.Pos[3])), crossBars(), C.Gold)
		it.Turn = true
	end
end

function CastleGhost.Pegs(list)
	open()
	clear("Pegs")
	for _, p in ipairs(list or {}) do
		-- a small turret: its plate, its head, its barrel (out of a wall: along the way it looks)
		local n = G.Peg
		local up = p.Face == "Top" and CFrame.new(0, n * 0.6, 0) or CFrame.new(0, 0, -n * 0.6)
		item("Pegs", p.CFrame, {
			{ CFrame.new(), p.Face == "Top" and Vector3.new(n * 1.3, G.PegOut, n * 1.3) or Vector3.new(n * 1.3, n * 1.3, G.PegOut) },
			{ up, Vector3.new(n * 0.8, n * 0.8, n * 0.8) }, { up * CFrame.new(0, n * 0.1, -n * 0.9), Vector3.new(n * 0.34, n * 0.34, n * 1.1) },
		}, WHITE, { See = G.PegSee, Name = "Peg" })
	end
end

function CastleGhost.Marks(list)
	open()
	clear("Marks")
	for _, m in ipairs(list or {}) do item("Marks", m.CFrame, m.Kind == "Door" and doorBars(m.Size) or ladderBars(m.Size), m.Color) end
end

---------------------------------------------------------------- PARTS THAT STAND

local over = {} -- [name] = { Highlight }
local lit = {} -- [Highlight] = the model it lights
local function adorn(h, who, m)
	local was = lit[h]
	if was == m then return end
	if was and CastleGhost.Body then CastleGhost.Body(was, who, false) end
	lit[h] = m
	h.Adornee = m and CastleGhost.Body and CastleGhost.Body(m, who, true) or m
end
local function light(name, models, color, fill)
	open()
	local list = over[name] or {}
	over[name] = list
	for i, m in ipairs(models or {}) do
		local h = list[i]
		if not h then
			h = Instance.new("Highlight")
			h.Name = name
			h.FillColor, h.OutlineColor = color, color:Lerp(WHITE, 0.35)
			h.FillTransparency, h.OutlineTransparency = fill, 0
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = root
			list[i] = h
		end
		adorn(h, name .. i, m)
		h.Enabled = true
	end
	for i = #(models or {}) + 1, #list do
		list[i].Enabled = false
		adorn(list[i], name .. i, nil)
	end
end
local MOST = 16 -- (Roblox draws 31 Highlights at once, others need some)
function CastleGhost.Point(models, color) light("Point", models and { table.unpack(models, 1, math.min(#models, MOST)) }, color or WHITE, 0.9) end
function CastleGhost.Glow(list)
	local models = {}
	for i, e in ipairs(list or {}) do models[i] = e.Model end
	light("Glow", models, WHITE, LINKS.Fill)
	for i, e in ipairs(list or {}) do
		local h = over.Glow[i]
		h.FillColor, h.OutlineColor = e.Color, e.Color:Lerp(WHITE, e.Faint and 0.15 or 0.5)
		h.FillTransparency = e.Faint and 1 or LINKS.Fill
	end
end
function CastleGhost.Down(models)
	local list = {}
	for i = 1, math.min(#(models or {}), MOST) do list[i] = models[i] end
	light("Down", list, C.Red, 0.45)
end

---------------------------------------------------------------- THEY DROP IN

local landings = {}

local function hide(model, on)
	model:SetAttribute("Held", on or nil) -- (only here: whoever draws it waits)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = on and 1 or 0 end
	end
end

function CastleGhost.Land(list, opts)
	open()
	local La = { Bodies = {}, Age = 0, Ways = opts.Ways, Real = opts.Real, OnDown = opts.OnDown, Hidden = {}, Shone = false }
	for i, e in ipairs(list) do
		local b = newBody(e.Part, e.Cuts, true, e.Loose)
		for k, p in ipairs(b.Parts) do
			p.Parent = root -- (no outline: it is there now)
			p.Color, p.Transparency = b.Boxes[k].Color, b.Boxes[k].Clear or 0
		end
		b.CF = Body.Cells(e.Part)
		La.Bodies[i] = b
	end
	La.Last = (#list - 1) * L.Each + L.Seconds
	function La.Refuse()
		La.No = La.Age
		for _, b in ipairs(La.Bodies) do
			b.Ok = false
			dress(b)
		end
		lights()
	end
	table.insert(landings, La)
	return La
end

local function stepLanding(La, dt)
	La.Age += dt
	local gone = true
	for i, b in ipairs(La.Bodies) do
		if #b.Parts > 0 then
			local t = La.Age - (i - 1) * L.Each
			local cf, scale, flat = b.CF, 1, nil
			if La.No then
				local k = (La.Age - La.No) / L.No
				if k >= 1 then
					drop(b)
					continue
				end
				scale = math.max(1 - k * k, 0.05)
			elseif t < L.Seconds then
				local k = math.max(t, 0) / L.Seconds
				cf += Vector3.new(0, L.Drop * (1 - k * k), 0)
			else
				if not b.Down then
					b.Down = true
					if La.OnDown then La.OnDown(b.Part, i) end
				end
				local k = t - L.Seconds
				if k < L.Down then flat = 1 - L.Squash * (k / L.Down)
				elseif k < L.Down + L.Up then flat = 1 - L.Squash * (1 - back((k - L.Down) / L.Up)) end
			end
			-- the real one is there: it takes over once this one is down
			local real = La.Real and La.Real(i)
			if real and not La.No then
				if t > L.Seconds + L.Down + L.Up then
					if La.Hidden[real] then hide(real, false) end
					La.Hidden[real] = nil
					drop(b)
					continue
				elseif not La.Hidden[real] then
					La.Hidden[real] = true
					hide(real, true)
				end
			elseif La.Age > BUILD.Work.Wait + 1 then
				drop(b) -- (it never came)
				continue
			end
			lay(b, cf, scale, flat)
			gone = false
		end
	end
	if not La.Shone and not La.No and La.Age >= La.Last then
		La.Shone = true
		sets.Shine = sets.Shine or { Items = {} }
		local info = La.Ways
		for i, w in ipairs(info and info.New or {}) do frame("Shine", info.Ways, w, C.Teal, { Life = L.Ways, Late = -(i - 1) * 0.05 }) end
	end
	return gone
end

---------------------------------------------------------------- WHERE THE MONSTERS COME FROM

local arrows, arrowAge = {}, 0 -- { Part, Row }
function CastleGhost.Sides(spots)
	for _, a in ipairs(arrows) do a.Part:Destroy() end
	arrows, arrowAge = {}, 0
	if not spots or #spots == 0 then return end
	open()
	local D = BUILD.Sides
	local wide = #D.Shape[1]
	for _, spot in ipairs(spots) do
		local out = Vector3.new(spot.X, 0, spot.Z).Unit
		for row = 1, D.Rows do
			local cf = CFrame.lookAt(out * (D.At - (row - 1) * D.Apart), Vector3.zero) -- (it looks in)
			for y, line in ipairs(D.Shape) do
				for from, run in line:gmatch("()(#+)") do
					local p = Instance.new("Part")
					p.Name, p.Material, p.Color = "Side", Enum.Material.Neon, C.Red
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					p.Size = Vector3.new(#run * D.Block, D.High, D.Block)
					p.CFrame = cf * CFrame.new((from - 1 + #run / 2 - wide / 2) * D.Block, D.High / 2, -(y - 0.5) * D.Block)
					p.Transparency = D.Dim
					p.Parent = root
					table.insert(arrows, { Part = p, Row = row })
				end
			end
		end
	end
end
local function stepArrows(dt) -- the light runs in
	local D = BUILD.Sides
	arrowAge += dt
	for _, a in ipairs(arrows) do
		local t = (arrowAge / D.Every - (a.Row - 1) / (D.Rows + 1)) % 1
		a.Part.Transparency = D.Bright + (D.Dim - D.Bright) * math.min(t * 1.6, 1)
	end
end

---------------------------------------------------------------- EVERY FRAME

function CastleGhost.Step(dt)
	if not root then return false end
	local any = #arrows > 0
	if any then stepArrows(dt) end
	local pull = 1 - math.exp(-dt * 3.2 / G.Slide)
	for _, b in ipairs(hand) do
		any = true
		local to = Body.Cells(b.Part)
		b.Age += dt
		if b.CF and b.Age > 0 and #hand == 1 then
			if (b.CF.Position - to.Position).Magnitude < 0.02 and b.CF.LookVector:Dot(to.LookVector) > 0.9999 then b.CF = to else b.CF = b.CF:Lerp(to, pull) end
		else
			b.CF = to
		end
		local k = math.clamp(b.Age / G.Grow, 0, 1)
		lay(b, b.CF, k >= 1 and 1 or G.From + (1 - G.From) * back(k))
	end
	if whole then
		any = true
		stepDesign(dt)
	end
	for _, list in pairs(others) do
		any = true
		stepOther(list, dt)
	end
	for i = #landings, 1, -1 do
		any = true
		if stepLanding(landings[i], dt) then
			table.remove(landings, i)
			lights()
		end
	end
	flush()
	for _, set in pairs(sets) do
		for i = #set.Items, 1, -1 do
			local it = set.Items[i]
			any = true
			local was = it.Age
			it.Age += dt
			if it.Life and it.Age >= it.Life then
				for _, b in ipairs(it.Bars) do b.A:Destroy() end
				table.remove(set.Items, i)
			elseif was < G.Grow + 0.05 or it.Turn or it.Life then
				local k = math.clamp(it.Age / G.Grow, 0, 1)
				local s = it.Age <= 0 and 0.01 or G.From * k + (1 - G.From) * back(k)
				local mid = it.Turn and facing(it.Mid.Position) or it.Mid
				local fade = it.Life and math.clamp((it.Age - it.Life * 0.55) / (it.Life * 0.45), 0, 1) or 0
				for _, b in ipairs(it.Bars) do
					b.A.CFrame = mid * CFrame.new(b.At.Position * s) * b.At.Rotation
					b.A.Size = b.Size * s
					b.A.Transparency = it.Age <= 0 and 1 or b.See + (1 - b.See) * fade
				end
			end
		end
	end
	return any
end

-- everything in your hand away (what is dropping in goes on)
function CastleGhost.Clear()
	if not root then return end
	CastleGhost.Parts(nil)
	CastleGhost.Design(nil)
	for _, name in ipairs({ "Ways", "Pegs", "Marks" }) do clear(name) end
	CastleGhost.Point(nil)
	CastleGhost.Down(nil)
	CastleGhost.Sides(nil)
end

function CastleGhost.Centre(part, up)
	local x, y, z = Grid.Centre(part)
	return Vector3.new(x, y + B.Rows * CUBE / 2 + (up or 0), z)
end

return CastleGhost
