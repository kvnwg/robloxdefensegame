-- CastleJoin: where a castle part may go, and where it clicks on when you point (castle step 1, docs/design-review/castle/BUILD.md
-- part F). The build preview shows what this says and the server asks it again before it builds. Plain maths (Util.CastleGrid,
-- CastleGraph); numbers: GameConfig.Castle.
--
--   Check(ix, part, opts) -> true, out   or   false, why      part = { Shape, X, Z, Level, Turn }; why = a line for the player
--       opts = { Radius = studs (default Castle.BuildRadius), Out = Graph.Stand(ix) (worked out when missing),
--                Blocked = function(part) -> why or nil: something of the map or of someone else stands there }
--   Spot(ix, shape, x, y, z, turn, opts) -> { Shape, X, Z, Level, Turn, Ok, Why, Out, Touches = n }    x, y, z = studs, the point
--       under the pointer. Ok: green, it goes there. Not Ok: red, Why says why. opts also: Level = keep to this storey,
--       KeepTurn = true: never turned to fit. A bridge clicks on where a door out onto it fits (not at the very corner of a
--       room or a tower), unless one points past that corner
--   LevelAt(ix, x, y, z) -> the storey a part pointed at that way belongs in
--   Turned(shape, turn, by) -> shape, turn                    by = eighths of a turn; only walls stop at the odd ones
--   Valid(part) -> is this a part at all? (what a client sends)
local Shared = script.Parent.Parent
local Data = Shared:WaitForChild("Data")
local C = require(Data:WaitForChild("GameConfig")).Castle
local B = require(Data:WaitForChild("CastleParts")).Build
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))

local CastleJoin = {}
local STEP, LEVEL = Grid.StepStuds, Grid.LevelStuds
local UNIT = B.Unit / B.Step -- steps

CastleJoin.Why = {
	Shape = "There is no such part",
	Level = "Too high",
	Radius = "Too far from the middle",
	Overlap = "Something is in the way",
	Ground = "This stands on the ground",
	Air = "Nothing holds it up",
	Edge = "More than half of it hangs over the edge",
	Far = "Too far out from what holds it up",
}
local WHY = CastleJoin.Why

local function whole(n, lo, hi) return type(n) == "number" and n == n and n % 1 == 0 and n >= lo and n <= hi end

function CastleJoin.Valid(part)
	return type(part) == "table" and Grid.Shape(part.Shape) ~= nil and whole(part.X, -256, 256) and whole(part.Z, -256, 256)
		and whole(part.Level, 0, 64) and whole(part.Turn, 0, 3)
end

function CastleJoin.Turned(shape, turn, by)
	local S = B.Shapes[shape]
	if not S.Slant then return shape, (turn + (by > 0 and 1 or by < 0 and -1 or 0)) % 4 end
	-- a wall along X, turned on by 45 degrees (as CFrame.Angles turns), is the slanted wall with Turn 1, then the wall with Turn 1
	local at = (S.Body == "Slant" and turn * 2 - 1 or turn * 2) + by
	at %= 8
	if at % 2 == 0 then return S.Body == "Slant" and S.Slant or shape, at / 2 end
	return S.Body == "Slant" and shape or S.Slant, (at + 1) / 2 % 4
end

function CastleJoin.Check(ix, part, opts)
	opts = opts or {}
	if not CastleJoin.Valid(part) then return false, WHY.Shape end
	local S = B.Shapes[part.Shape]
	if S.Ground and part.Level > 0 then return false, WHY.Ground end
	if part.Level >= B.Levels then return false, WHY.Level end
	local radius = (opts.Radius or C.BuildRadius) / STEP
	local at = ix.At[part.Level]
	local far, over = false, false
	for _, p in ipairs((Grid.Mask(part.Shape, part.Turn))) do
		local x, z = part.X + p[1], part.Z + p[2]
		local fx, fz = math.max(math.abs(x), math.abs(x + 1)), math.max(math.abs(z), math.abs(z + 1))
		if fx * fx + fz * fz > radius * radius then far = true end
		local id = at and at[Grid.Key(x, z)]
		if id and id ~= part.Id then over = true end
	end
	if far then return false, WHY.Radius end
	if over then return false, WHY.Overlap end
	local blocked = opts.Blocked and opts.Blocked(part)
	if blocked then return false, blocked end
	local out, why = Graph.Holds(ix, opts.Out or Graph.Stand(ix), part)
	if not out then return false, WHY[why] end
	return true, out
end

---------------------------------------------------------------- POINTING

function CastleJoin.LevelAt(ix, x, y, z)
	-- on top of something (its top is a storey's height): the storey above it; on a side: the storey of what is pointed at
	local level = math.floor(y / LEVEL + 0.02)
	return math.clamp(level, 0, B.Levels - 1)
end

local function round(n) return math.floor(n + 0.5) end

-- the places along one side (steps): its two corners, its middle and unit steps from them, those nearest to want
local function along(list, start, length, own, want, inward) -- inward: also a step in from the corners
	local seen = {}
	local function add(v, line)
		if v + own <= start or v >= start + length then return end -- (beside it, not touching)
		if seen[v] == nil or line then seen[v] = line or seen[v] or false end
	end
	add(start, true)
	add(start + length - own, true)
	if (length - own) % 2 == 0 then add(start + (length - own) / 2, true) end
	if inward and length > own + 2 then
		add(start + 1, true)
		add(start + length - own - 1, true)
	end
	for _, base in ipairs({ start, start + length - own }) do
		local k = round((want - base) / UNIT)
		for i = k - 1, k + 1 do add(base + i * UNIT, false) end
	end
	for v, line in pairs(seen) do table.insert(list, { v, line }) end
end

-- a bridge that ends at a room or a tower with no place for a door there, though a step further in there is one (the storey it
-- leads into; while nothing stands there yet, the one below: people build upwards). Not where one points past that side's end
local ENDS = { [2] = true, [4] = true }
local function noDoor(ix, part, sx, sz)
	if B.Shapes[part.Shape].Body ~= "Arch" then return false end
	local above = table.clone(part)
	above.Level += 1
	local done = {}
	for _, at in ipairs({ above, part }) do
		for _, t in ipairs(Graph.Touching(ix, at)) do
			if ENDS[Grid.LocalSide(t.Side, part.Turn)] and not done[t.Side] then
				done[t.Side] = at == above
				local q = ix.Parts[t.Id]
				local a, b = Grid.DoorRange(q, (t.Side + 1) % 4 + 1)
				if a and b - a >= B.Door.Width and math.min(b, (t.From + t.Count) * B.Step) - math.max(a, t.From * B.Step) < B.Door.Width then
					local w, d = Grid.Size(q.Shape, q.Turn)
					local alongX = t.Side == 1 or t.Side == 3
					local p, from, to = alongX and sx or sz, alongX and q.X or q.Z, alongX and q.X + w or q.Z + d
					if p >= from and p <= to then return true end
				end
			end
		end
	end
	return false
end

function CastleJoin.Spot(ix, shape, x, y, z, turn, opts)
	opts = opts or {}
	local SNAP = C.Snap
	local level = opts.Level or CastleJoin.LevelAt(ix, x, y, z)
	local S = B.Shapes[shape]
	if S.Ground then level = 0 end
	local check = { Radius = opts.Radius, Blocked = opts.Blocked, Out = opts.Out or Graph.Stand(ix) }
	local sx, sz = x / STEP, z / STEP -- the pointer in steps
	local best, bestScore
	local tried = {}
	local function try(px, pz, t, line, asked, on)
		local k = Grid.Key(px, pz) * 4 + t
		if tried[k] and (tried[k] == 2 or not line) then return end
		tried[k] = line and 2 or 1
		local w, d = Grid.Size(shape, t)
		local dist = math.sqrt((px + w / 2 - sx) ^ 2 + (pz + d / 2 - sz) ^ 2) * STEP
		if dist > SNAP.Range + math.max(w, d) / 2 * STEP then return end
		local score = dist - (line and SNAP.Line or 0) - (on and SNAP.On or 0) + (asked and 0 or SNAP.Turned) - 3 * SNAP.Touch
		if bestScore and score >= bestScore then return end -- (even with every bonus it can't win)
		local part = { Id = opts.Id, Shape = shape, X = px, Z = pz, Level = level, Turn = t }
		local ok, out = CastleJoin.Check(ix, part, check)
		if not ok then return end
		local touches = #Graph.Touching(ix, part)
		local _, under = Graph.Below(ix, part)
		if touches == 0 and under == 0 and level == 0 then return end -- (joined to nothing: the free spot below)
		score += (3 - math.min(3, touches)) * SNAP.Touch + (noDoor(ix, part, sx, sz) and SNAP.NoDoor or 0)
		if not bestScore or score < bestScore then
			part.Ok, part.Out, part.Touches = true, out, touches
			best, bestScore = part, score
		end
	end
	local function around(t, asked)
		local w, d = Grid.Size(shape, t)
		local function goesOn(q, qw, qd) return w ~= d and qw ~= qd and (w > d) == (qw > qd) and q.Shape ~= "Stairs" and shape ~= "Stairs" end
		for _, q in pairs(ix.Parts) do
			if q.Id ~= opts.Id and (q.Level == level or q.Level == level - 1) then
				local qw, qd = Grid.Size(q.Shape, q.Turn)
				local dx = math.max(q.X - sx, 0, sx - q.X - qw)
				local dz = math.max(q.Z - sz, 0, sz - q.Z - qd)
				if math.sqrt(dx * dx + dz * dz) * STEP <= SNAP.Range + math.max(w, d) * STEP / 2 then
					local xs, zs = {}, {}
					local doors = S.Body == "Arch" and B.Shapes[q.Shape].Doors ~= nil
					along(xs, q.X, qw, w, sx - w / 2, doors and w < d)
					along(zs, q.Z, qd, d, sz - d / 2, doors and d < w)
					if q.Level == level then
						local line = goesOn(q, qw, qd)
						for _, a in ipairs(xs) do
							local on = line and d > w and a[1] * 2 + w == q.X * 2 + qw
							try(a[1], q.Z - d, t, a[2], asked, on)
							try(a[1], q.Z + qd, t, a[2], asked, on)
						end
						for _, a in ipairs(zs) do
							local on = line and w > d and a[1] * 2 + d == q.Z * 2 + qd
							try(q.X - w, a[1], t, a[2], asked, on)
							try(q.X + qw, a[1], t, a[2], asked, on)
						end
					else
						-- on top of it: lined up in both directions, or in steps, over the edge as far as it holds
						for _, a in ipairs(xs) do
							for _, b in ipairs(zs) do try(a[1], b[1], t, a[2] and b[2], asked) end
						end
					end
				end
			end
		end
	end
	around(turn, true)
	if not opts.KeepTurn then -- (another way round only where it lies clearly better: Snap.Turned)
		if S.Body == "Slant" or S.Body == "Stairs" then
			for t = 0, 3 do
				if t ~= turn then around(t, false) end
			end
		elseif S.Cells[1] ~= S.Cells[3] then
			around((turn + 1) % 4, false) -- (the others look the same from there)
		end
	end
	if best then return best end
	-- nothing to click onto: where the pointer is
	local w, d = Grid.Size(shape, turn)
	local part = { Id = opts.Id, Shape = shape, X = round(sx - w / 2), Z = round(sz - d / 2), Level = level, Turn = turn }
	local ok, out = CastleJoin.Check(ix, part, check)
	part.Ok, part.Touches = ok, 0
	if ok then part.Out = out else part.Why = out end
	return part
end

return CastleJoin
