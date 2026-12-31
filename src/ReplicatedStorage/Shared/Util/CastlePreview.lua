-- CastlePreview: what the build screen shows before anything is built (castle step 2, docs/design-review/castle/BUILD.md part G;
-- user, 2026-12-31: "how they latch on to eachother, and if i go inside, is there a way to walk through from one part to another").
-- Plain maths on the same rules the server builds by (CastleState.Try, CastleJoin, CastleWays, MountMath), no Instances.
--
-- A mirror st is what of a CastleState the client knows: { Plan, Now = CastleGraph indexes, Next, Size, Fight, Shut, Open }.
--
--   Line(st, shape, from, to, turn, opts) -> { part }, turn        a row from the point pressed to the pointer ({ x, z } studs):
--       straight on in one of eight directions (a bridge: four), each part flush with the last. opts = CastleJoin.Spot's, and
--       Cache = {} for the time of one drag. One part, as Spot gives it, while the pointer is still near. LINES[shape]
--   Carry(st, id, to) -> { { Id, To } }     the part taken elsewhere with all that only it holds up, turned with it
--   Turn(st, id, by, opts) -> list, look    the part turned where it stands, by eighths (walls stop at the odd ones), with all that
--       only it holds up; shifted a step or two where it doesn't fit otherwise. look.Ok = false: there is no room
--   Try(st, list, opts) -> look             list and opts as CastleState.Change takes them. look = { Ok, Why, At = the Id it goes
--       wrong at, Plan, Parts = { [Id] = part } the new and moved ones, Left = { Id }, Used = the castle's size then }
--   Ways(st, look, before, pause) -> info   before = CastleWays.Of the castle as it is. info = { Ways = CastleWays.Of it then,
--       New = { way } that open, Gone = { way } that close, None = { { Id, With, Why, Pos } } where one could expect a way and there
--       is none, Pos = { x, y, z } studs }
--   Design(st, plan, opts) -> look          a saved castle (CastlePlan) where it would go. opts = Try's, and May(id) = may this player take that
--       part down?, Keep = true: nothing comes down for it (it is going up already), With = {} gets the Ids of Down, Pause. look = { State = { [i] = "Here" it stands, "Now", "Later"
--       (the castle isn't big enough yet) or "No" }, Here, Now, Later, No = how many, Down = { Id } what is in its way, Why = why that can't go }
--   Frame(ways, way) -> { Kind = "Door" | "Ladder", CFrame, Size } where that way is in the world (front = -Z of the CFrame = out)
--   Side(part, side) -> the same for a doorway in the middle of a side of the shape (1 front, 2 right, 3 back, 4 left)
--   Long(part) -> studs from its left end to its right end
--   Pegs(ix, part, cuts) -> { { CFrame, Face } }     where a small turret can hang (a side: at a man's height and a half; the top)
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local Data = require(Shared.Data:WaitForChild("CastleParts"))
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Join = require(script.Parent:WaitForChild("CastleJoin"))
local State = require(script.Parent:WaitForChild("CastleState"))
local CastleWays = require(script.Parent:WaitForChild("CastleWays"))
local Body = require(script.Parent:WaitForChild("CastleBody"))
local Plan = require(script.Parent:WaitForChild("CastlePlan"))
local MountMath = require(script.Parent:WaitForChild("MountMath"))
local LOOK = require(Shared.Data:WaitForChild("CastleBuild")).Preview

local B, CUBE = Data.Build, Data.Cube
local STEP, LEVEL = Grid.StepStuds, Grid.LevelStuds
local key = Grid.Key

local CastlePreview = {}

CastlePreview.Why = {
	Corner = "No door at the corner: move it in a bit",
	Ladder = "A ladder is in the way of a door",
	Shaft = "No room for a ladder up",
	Walk = "No door here: move it in a bit",
	Onto = "No door onto the walk beside it",
	Up = "No way in here yet",
}
local WHY = CastlePreview.Why

local function hollow(shape) local b = B.Shapes[shape].Body return b == "Hollow" or b == "Round" end

---------------------------------------------------------------- A ROW

-- where the next part of a row begins, seen from the last one's corner, and by how much it is turned: forwards, backwards
local STRAIGHT = B.Shapes.Wall.Cells[1] / B.Step
local function nextAt(shape, turn, forwards)
	local x, z, t
	if B.Shapes[shape].Body == "Slant" then
		-- (every other one is turned half round, so that their ends meet: together one straight line)
		x, z = 6, 8
		if turn >= 2 then x, z = 8, 6 end
		if not forwards then x, z = -z, -x end
		t = (turn + 2) % 4
	else
		x, z, t = forwards and STRAIGHT or -STRAIGHT, 0, turn
	end
	if turn % 2 == 1 then x, z = z, -x end
	return x, z, t
end

-- the way a part's row runs forwards (a unit vector over the ground)
local function heading(shape, turn)
	local x, z = nextAt(shape, turn, true)
	local bx, bz = nextAt(shape, turn, false)
	x, z = x - bx, z - bz
	local n = math.sqrt(x * x + z * z)
	return x / n, z / n
end

CastlePreview.Lines = {} -- [shape] = true: it is laid in rows
for id, S in pairs(B.Shapes) do CastlePreview.Lines[id] = S.Slant ~= nil or S.Body == "Arch" or nil end

function CastlePreview.Line(st, shape, from, to, turn, opts)
	local cache = opts.Cache
	local dx, dz = to[1] - from[1], to[3] - from[3]
	local far = math.sqrt(dx * dx + dz * dz)
	local function spot(s, t, keep)
		local k = s .. t .. (keep and "!" or "")
		if not cache[k] then
			local o = table.clone(opts)
			o.KeepTurn = keep
			cache[k] = Join.Spot(st.Plan, s, from[1], from[2], from[3], t, o)
		end
		return cache[k]
	end
	local first = spot(shape, turn)
	if not CastlePreview.Lines[shape] or far < LOOK.RowFrom then return { first }, turn end
	-- the direction nearest to the pull; the one it lies in already wins when they are close
	local best, bestScore
	local s, t = first.Shape, first.Turn
	for _ = 1, B.Shapes[shape].Slant and 4 or 2 do
		local hx, hz = heading(s, t)
		local along = math.abs(dx * hx + dz * hz) / far + ((s == cache.Shape and t % 2 == cache.Turn) and LOOK.RowKeep or 0)
		if not bestScore or along > bestScore + 1e-6 then best, bestScore = { s, t, dx * hx + dz * hz }, along end
		s, t = Join.Turned(s, t, B.Shapes[shape].Slant and 1 or 2)
	end
	cache.Shape, cache.Turn = best[1], best[2] % 2
	local p = (best[1] == first.Shape and best[2] == first.Turn) and first or spot(best[1], best[2], true)
	local row = { p }
	local n = math.min(math.floor(math.abs(best[3]) / (STRAIGHT * STEP * (B.Shapes[best[1]].Body == "Slant" and 1.2374 or 1)) + LOOK.RowRound), LOOK.RowMost - 1)
	for _ = 1, n do
		local x, z, turned = nextAt(p.Shape, p.Turn, best[3] > 0)
		p = { Shape = p.Shape, X = p.X + x, Z = p.Z + z, Level = p.Level, Turn = turned }
		table.insert(row, p)
	end
	return row, best[2]
end

---------------------------------------------------------------- MOVED WITH ALL IT HOLDS

function CastlePreview.Carry(st, id, to)
	local from = st.Plan.Parts[id]
	local list = { { Id = id, To = { Shape = to.Shape, X = to.X, Z = to.Z, Level = to.Level, Turn = to.Turn } } }
	local with = Graph.With(st.Plan, id)
	if #with == 0 then return list end
	-- (a wall turned by 45 degrees carries them without turning them)
	local quarters = to.Shape == from.Shape and (to.Turn - from.Turn) % 4 or 0
	local function turned(p)
		local x, z, t = p.X - from.X, p.Z - from.Z, p.Turn
		for _ = 1, quarters do
			local w = Grid.Size(p.Shape, t)
			x, z, t = z, -(x + w), (t + 1) % 4
		end
		return x, z, t
	end
	local fx, fz = turned(from)
	for _, i in ipairs(with) do
		local p = st.Plan.Parts[i]
		local x, z, t = turned(p)
		table.insert(list, { Id = i, To = { Shape = p.Shape, X = to.X + x - fx, Z = to.Z + z - fz, Level = p.Level + to.Level - from.Level, Turn = t } })
	end
	return list
end

---------------------------------------------------------------- WHAT IT WOULD BE

function CastlePreview.Try(st, list, opts)
	local ev, why, at = State.Try(st, list, opts)
	if not ev then return { Ok = false, Why = why, At = at, Plan = st.Plan, Parts = {}, Left = {}, Used = State.Used(st) } end
	local look = { Ok = true, Why = ev.Why, Plan = ev.Plan, Parts = {}, Left = ev.Left, Used = 0, Taken = ev.Taken }
	for _, p in pairs(ev.Plan.Parts) do look.Used += B.Shapes[p.Shape].Cost end
	for _, l in ipairs({ ev.Added, ev.Moved }) do
		for _, id in ipairs(l) do look.Parts[id] = ev.Plan.Parts[id] end
	end
	return look
end

function CastlePreview.Design(st, plan, opts)
	local look = { State = {}, Here = 0, Now = 0, Later = 0, No = 0, Down = {} }
	local pause = opts.Pause or function() end
	if not opts.Keep then
		local list, why = Plan.Room(plan, st.Plan, opts.May)
		look.Down, look.Why = list or {}, why
	end
	local ix = Graph.Copy(st.Plan)
	for _, id in ipairs(look.Down) do
		Graph.Take(ix, ix.Parts[id])
		if opts.With then opts.With[id] = true end
	end
	local there, used, mine = {}, 0, 0
	for _, p in pairs(ix.Parts) do
		there[Plan.Place(p)] = true
		used += B.Shapes[p.Shape].Cost
		if p.Owner == opts.Owner then mine += B.Shapes[p.Shape].Cost end
	end
	local left = math.min(st.Size - used, opts.Share and opts.Share - mine or math.huge)
	local held = Graph.Stand(ix)
	local check = { Radius = opts.Radius, Blocked = opts.Blocked, Out = held }
	for i in ipairs(plan.Parts) do
		pause()
		local part = Plan.Part(plan, i)
		local state = "Here"
		if not there[Plan.Place(part)] then
			part.Id = -i
			local ok, far = Join.Check(ix, part, check)
			state = "No"
			if ok then
				Graph.Put(ix, part)
				held[part.Id] = far
				left -= B.Shapes[part.Shape].Cost
				state = left >= 0 and "Now" or "Later"
			end
		end
		look.State[i] = state
		look[state] += 1
	end
	return look
end

local near = {} -- { x, z } steps, the nearest first
for x = -LOOK.TurnReach, LOOK.TurnReach do
	for z = -LOOK.TurnReach, LOOK.TurnReach do table.insert(near, { x, z }) end
end
table.sort(near, function(a, b)
	local p, q = a[1] * a[1] + a[2] * a[2], b[1] * b[1] + b[2] * b[2]
	if p ~= q then return p < q end
	return a[1] * 16 + a[2] < b[1] * 16 + b[2]
end)
function CastlePreview.Turn(st, id, by, opts)
	local p = st.Plan.Parts[id]
	local shape, turn = Join.Turned(p.Shape, p.Turn, by)
	local w, d = Grid.Size(p.Shape, p.Turn)
	local w2, d2 = Grid.Size(shape, turn)
	local x, z = p.X + math.floor((w - w2) / 2), p.Z + math.floor((d - d2) / 2)
	local firstList, first
	for _, n in ipairs(near) do
		local list = CastlePreview.Carry(st, id, { Shape = shape, X = x + n[1], Z = z + n[2], Level = p.Level, Turn = turn })
		local look = CastlePreview.Try(st, list, opts)
		if look.Ok then return list, look end
		if not first then firstList, first = list, look end
	end
	return firstList, first
end

-- where a way lies, as text: the same way in another place counts as another
local function place(w) return ("%s:%s:%s:%s:%s"):format(w.Key, tostring(w.Side), tostring(w.At), tostring(w.X), tostring(w.Z)) end

-- the cells along a side of the world where a doorway of this part may lie
local range = Grid.DoorRange

local function beside(part, side, from, count) -- the middle of where two sides meet, at a door's height (studs)
	local w, d = Grid.Size(part.Shape, part.Turn)
	local along = (from + count / 2) * STEP
	local y = part.Level * LEVEL + 4
	if side == 1 then return { along, y, part.Z * STEP } end
	if side == 3 then return { along, y, (part.Z + d) * STEP } end
	if side == 2 then return { (part.X + w) * STEP, y, along } end
	return { part.X * STEP, y, along }
end

function CastlePreview.Ways(st, look, before, pause)
	local ways = CastleWays.Of(look.Plan, { Shut = st.Shut, Open = st.Open, Pause = pause })
	local info = { Ways = ways, New = {}, Gone = {}, None = {} }
	local had, has = {}, {}
	for _, w in ipairs(before and before.List or {}) do if not w.Shut then had[place(w)] = true end end
	for _, w in ipairs(ways.List) do
		if not w.Shut then
			has[place(w)] = true
			-- (a gate's own passage and the foot of stairs belong to the shape: nothing opens)
			if w.Kind ~= "End" and w.Kind ~= "Steps" and (not had[place(w)] or look.Parts[w.A] or w.B and look.Parts[w.B]) then table.insert(info.New, w) end
		end
	end
	for _, w in ipairs(before and before.List or {}) do
		if not w.Shut and not has[place(w)] then table.insert(info.Gone, w) end
	end
	-- where there is none
	local ix = look.Plan
	local function some(a, b, kind)
		for _, w in ipairs(ways.List) do
			if w.Kind == kind and (w.A == a and w.B == b or w.A == b and w.B == a) then return true end
		end
		return false
	end
	local function none(id, with, why, pos) table.insert(info.None, { Id = id, With = with, Why = why, Pos = pos }) end
	local asked = {}
	local function bare(p) -- can one walk on it, all of it?
		if not B.Shapes[p.Shape].Top or ways.Cuts[p.Id].Pointed then return false end
		local at = ix.At[p.Level + 1]
		for _, c in ipairs(at and Grid.Mask(p.Shape, p.Turn) or {}) do
			if at[key(p.X + c[1], p.Z + c[2])] then return false end
		end
		return true
	end
	local function onto(a, b) -- is there a door from room a onto the walk on b?
		for _, w in ipairs(ways.List) do
			if w.Kind == "Walk" and w.A == a and (w.B == b or ways.Together("i" .. a, "d" .. b)) then return true end
		end
		return false
	end
	for id, p in pairs(look.Parts) do
		local mine = hollow(p.Shape)
		for _, t in ipairs(Graph.Touching(ix, p)) do
			local q = ix.Parts[t.Id]
			local pair = math.min(id, q.Id) * 4096 + math.max(id, q.Id)
			if mine and hollow(q.Shape) and not asked[pair] then
				asked[pair] = true
				if not some(id, q.Id, "Door") then
					local a0, a1 = range(p, t.Side)
					local b0, b1 = range(q, (t.Side + 1) % 4 + 1)
					local lo = a0 and b0 and math.max(a0, b0, t.From * B.Step)
					local hi = a0 and b0 and math.min(a1, b1, (t.From + t.Count) * B.Step)
					none(id, q.Id, lo and hi - lo >= B.Door.Width and WHY.Ladder or WHY.Corner, beside(p, t.Side, t.From, t.Count))
				end
			end
		end
		-- a room over a room: a ladder; and a room beside a walk level with its floor: a door
		local function over(low)
			if hollow(low.Shape) and not some(id, low.Id, "Hatch") then
				-- (a room over several rooms gets one ladder)
				for _, w in ipairs(ways.List) do if w.Kind == "Hatch" and w.B == id then return end end
				local w, d = Grid.Size(p.Shape, p.Turn)
				none(id, low.Id, WHY.Shaft, { (p.X + w / 2) * STEP, p.Level * LEVEL + 1, (p.Z + d / 2) * STEP })
			end
		end
		if mine then
			for low in pairs((Graph.Below(ix, p))) do over(ix.Parts[low]) end
			if p.Level > 0 and not ways.Reached("i" .. id) then
				local w, d = Grid.Size(p.Shape, p.Turn)
				none(id, nil, WHY.Up, { (p.X + w / 2) * STEP, p.Level * LEVEL + 4, (p.Z + d / 2) * STEP })
			end
		end
		-- its walk beside a room one storey up (a bridge to a tower)
		local up = table.clone(p)
		up.Level += 1
		if bare(p) then
			for _, t in ipairs(Graph.Touching(ix, up)) do
				if hollow(ix.Parts[t.Id].Shape) and t.Id ~= id and not onto(t.Id, id) then
					none(id, t.Id, WHY.Walk, beside(up, t.Side, t.From, t.Count))
				end
			end
		end
		-- and the other way round: a storey put on a tower, level with the walks beside it
		if mine and p.Level > 0 then
			local low = table.clone(p)
			low.Level -= 1
			for _, t in ipairs(Graph.Touching(ix, low)) do
				local q = ix.Parts[t.Id]
				if not look.Parts[t.Id] and not hollow(q.Shape) and bare(q) and not onto(id, t.Id) then
					none(id, t.Id, WHY.Onto, beside(p, t.Side, t.From, t.Count))
				end
			end
		end
	end
	return info
end

---------------------------------------------------------------- WHERE IT IS DRAWN

-- a side of the world: which way out of it is
local YAW = { 0, -math.pi / 2, math.pi, math.pi / 2 }
function CastlePreview.Frame(ways, way)
	local p = ways.Parts[way.A]
	local S = B.Shapes[p.Shape]
	local base = p.Level * LEVEL
	if way.X then -- a hatch: the ladder's square, from floor to floor
		local h = B.Hatch * CUBE
		return { Kind = "Ladder", CFrame = CFrame.new(way.X * CUBE + h / 2, base + S.Floor * CUBE + LEVEL / 2, way.Z * CUBE + h / 2) * CFrame.Angles(0, YAW[way.Lean or 1], 0), Size = Vector3.new(h, LEVEL, h) }
	end
	local w, d = Grid.Size(p.Shape, p.Turn)
	local wide, high = (way.Wide or B.Door.Width) * CUBE, (math.min(B.Door.Top, S.Ceiling) - S.Floor) * CUBE
	local thick = (S.Thick or S.Inside and S.Inside[2] or 2) * CUBE
	if S.Body == "Hollow" and thick == 0 then thick = 2 * CUBE end
	local along = way.At * CUBE + wide / 2
	local y = base + S.Floor * CUBE + high / 2
	local x, z, deep = along, along, thick
	-- (through both walls between two rooms)
	local shift = way.Kind == "Door" and 0 or -thick / 2
	if way.Kind == "Door" then deep = 2 * thick end
	if way.Side == 1 then z = p.Z * STEP - shift
	elseif way.Side == 3 then z = (p.Z + d) * STEP + shift
	elseif way.Side == 2 then x = (p.X + w) * STEP + shift
	else x = p.X * STEP - shift end
	return { Kind = "Door", CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, YAW[way.Side], 0), Size = Vector3.new(wide, high, deep) }
end

function CastlePreview.Side(part, side)
	local world
	for i = 1, 4 do if Grid.LocalSide(i, part.Turn) == side then world = i end end
	local w, d = Grid.Size(part.Shape, part.Turn)
	local start, long = part.X, w
	if world == 2 or world == 4 then start, long = part.Z, d end
	return CastlePreview.Frame({ Parts = { [part.Id] = part } }, { Kind = "Out", A = part.Id, Side = world, At = (start + long / 2) * B.Step - B.Door.Width / 2 })
end

function CastlePreview.Long(part)
	local _, size = Body.Hitbox(part)
	return size.X
end

local NORMAL = { ["-Z"] = { 0, -1 }, ["+X"] = { 1, 0 }, ["+Z"] = { 0, 1 }, ["-X"] = { -1, 0 } }
function CastlePreview.Pegs(ix, part, cuts)
	local out = {}
	local S = B.Shapes[part.Shape]
	if not S.Mounts then return out end
	local host = Body.HostOf(part.Shape, part.Style, Body.Sides(cuts and cuts.Doors or {}), Body.Rects(cuts and cuts.Free or {}))
	local cf = Body.Hitbox(part)
	local foot = LOOK.PegFoot
	local base = cf.Position.Y - host.Y / 2
	-- is there another part right there?
	local function taken(pos, level)
		local at = ix.At[level]
		local id = at and at[key(math.floor(pos.X / STEP), math.floor(pos.Z / STEP))]
		return id ~= nil and id ~= part.Id
	end
	local function peg(face, u, v)
		local m = MountMath.Fit(host, foot, { Face = face, U = u, V = v })
		if not m or MountMath.OverDoor(host, m, foot) then return end
		for _, o in ipairs(out) do if o.Face == face and math.abs(o.U - m.U) + math.abs(o.V - m.V) < foot then return end end
		local n = NORMAL[face]
		local x, y, z = MountMath.Spot(host, m, foot, foot)
		if n then x, z = n[1] ~= 0 and n[1] * host.X / 2 or x, n[2] ~= 0 and n[2] * host.Z / 2 or z end
		local world = cf * CFrame.new(x, y - host.Y / 2, z)
		if n then
			local away = world * Vector3.new(n[1] * STEP / 2, 0, n[2] * STEP / 2)
			if taken(away, part.Level) then return end
			world *= CFrame.Angles(0, n[1] ~= 0 and -n[1] * math.pi / 2 or n[2] > 0 and math.pi or 0, 0)
		elseif taken(world.Position, part.Level + 1) then
			return
		end
		table.insert(out, { CFrame = world, Face = face, U = m.U, V = m.V })
	end
	if host.Mode == "All" then
		for _, face in ipairs({ "-Z", "+X", "+Z", "-X" }) do
			local long = NORMAL[face][1] ~= 0 and host.Z or host.X
			if host.Flat then long = host.Flat end
			local n = math.max(1, math.floor(long / LOOK.PegEvery + 0.35))
			if long >= foot then
				for i = 1, n do peg(face, ((i - 0.5) / n - 0.5) * long, LOOK.PegHigh) end
			end
		end
	end
	local nx, nz = math.max(1, math.floor(host.X / LOOK.PegEvery + 0.35)), math.max(1, math.floor(host.Z / LOOK.PegEvery + 0.35))
	if not (cuts and cuts.Pointed) then
		for i = 1, nx do
			for j = 1, nz do peg("Top", ((i - 0.5) / nx - 0.5) * host.X, ((j - 0.5) / nz - 0.5) * host.Z) end
		end
	end
	return out
end

return CastlePreview
