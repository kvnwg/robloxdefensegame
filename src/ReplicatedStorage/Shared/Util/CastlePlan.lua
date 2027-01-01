-- CastlePlan: a castle as something to save: in a run's checkpoint, and as one of a player's three saved designs that can be put
-- up again part by part (castle step 1, part 9: docs/design-review/castle/BUILD.md part F). Plain tables of whole numbers and
-- short texts (a DataStore keeps them as they are), no Instances. What a save holds is never trusted: every part goes through
-- the same rules as one a player builds (CastleState.Add).
--
--   Pack(st, owner) -> plan       st = CastleState; owner = only this player's parts (nil: all). plan = { V = 1, Parts = { { S =
--       shape, X, Z, L = level, T = turn, Y = style, R = roof, W = trim (Util.CastleTrim), D = seed, F = theme, I = Id, M = which special room
--       it is (Part.Room: Util.RoomRules), or nothing } } in an order they can be built in,
--       Sizes = { [shape] = { steps wide, deep } } as they were then, Shut = { way }, Open = { way } }; a way's name with the
--       parts' places in the list in place of their Ids ("3-7", "2@4"). Front = 0..3, which way the monsters came from first
--       (as a part's Turn; CastleService sets it), so that it can be turned to where they come from in another run
--   Clean(plan) -> plan or nil    a copy with nothing in it but what belongs there (what comes out of a save), in an order it can be
--       built in. A save outlives the game it was made in: a shape that is gone or has another size now, a storey too high, a
--       place too far out, and what can't stand without those, is left out; an unknown style or roof becomes the first one, an unknown special room a plain one.
--       Whatever it is given: never an error. nil: nothing of it is left
--   Turned(plan, quarters) -> plan        the same castle turned round the middle of the map (turn 1 = its front to the left)
--   Part(plan, i) -> part         for CastleState.Add
--   Place(part) -> text           the same for the same shape in the same place
--   Room(plan, ix, may) -> { Id }, why     what has to come down for it: the parts of the castle ix (CastleGraph) that stand where it goes
--       and aren't part of it, with all that only they hold up. may(id) = may this player take it down? What they may not
--       stays (and that of the plan can't come); nil, why: something of another player stands on what would go
--   Keys(plan, ids) -> shut, open         { [way] = true } with the Ids the parts have now (ids[i] = Id); ways of parts that
--       aren't there are left out
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Join = require(script.Parent:WaitForChild("CastleJoin"))
local Style = require(script.Parent:WaitForChild("CastleStyle"))
local Trim = require(script.Parent:WaitForChild("CastleTrim"))
local Rooms = require(script.Parent:WaitForChild("RoomRules"))

local CastlePlan = {}

local MOST = GameConfig.Castle.Size.Max
local FAR = 200 -- (steps: nothing lies farther out)

-- "3-7" with its numbers changed by map; nil if one isn't known. Only "side by side" has no first and second
local function rename(way, map)
	local a, sign, b, rest = string.match(way, "^(%d+)([%->])(%d+)(.*)$")
	if a then
		a, b = map[tonumber(a)], map[tonumber(b)]
		if not a or not b then return nil end
		if sign == "-" and a > b then a, b = b, a end
		return a .. sign .. b .. rest
	end
	a, rest = string.match(way, "^(%d+)([@^].*)$")
	a = a and map[tonumber(a)]
	return a and a .. rest or nil
end

local function names(set, map)
	local out = {}
	for way in pairs(set) do
		local n = rename(way, map)
		if n then table.insert(out, n) end
	end
	table.sort(out)
	return out
end

local function sizesOf(parts)
	local out = {}
	for _, p in ipairs(parts) do out[p.S] = out[p.S] or { Grid.Size(p.S, 0) } end
	return out
end

function CastlePlan.Pack(st, owner)
	local plan = { V = 1, Parts = {} }
	local left = {}
	for _, id in ipairs(st.Order) do
		local p = st.Plan.Parts[id]
		if owner == nil or p.Owner == owner then table.insert(left, p) end
	end
	-- in the order it was built in, but nothing before what holds it up (parts are moved about later)
	local ix, map = Graph.Index({}), {}
	if owner ~= nil then
		for id, p in pairs(st.Plan.Parts) do if p.Owner ~= owner then Graph.Put(ix, p) end end
	end
	while #left > 0 do
		local wait = {}
		for _, p in ipairs(left) do
			if Join.Check(ix, p, {}) then
				Graph.Put(ix, p)
				table.insert(plan.Parts, { S = p.Shape, X = p.X, Z = p.Z, L = p.Level, T = p.Turn, Y = p.Style, R = p.Roof, W = p.Trim, D = p.Seed, F = p.Theme or "", I = p.Id, M = p.Room })
				map[p.Id] = #plan.Parts
			else
				table.insert(wait, p)
			end
		end
		if #wait == #left then break end
		left = wait
	end
	plan.Sizes = sizesOf(plan.Parts)
	plan.Shut, plan.Open = names(st.Shut, map), names(st.Open, map)
	return plan
end

local function whole(v, lo, hi)
	return type(v) == "number" and v == v and v == math.floor(v) and v >= lo and v <= hi
end

-- does this version of the game still know that part?
local function known(p, sizes)
	if type(p) ~= "table" or type(p.S) ~= "string" or not B.Shapes[p.S] then return false end
	if not (whole(p.X, -FAR, FAR) and whole(p.Z, -FAR, FAR) and whole(p.L, 0, B.Levels - 1) and whole(p.T, 0, 3)) then return false end
	local was = sizes[p.S]
	if type(was) ~= "table" then return true end
	local w, d = Grid.Size(p.S, 0)
	return was[1] == w and was[2] == d
end

function CastlePlan.Clean(plan)
	if type(plan) ~= "table" or type(plan.Parts) ~= "table" then return nil end
	local sizes = type(plan.Sizes) == "table" and plan.Sizes or {}
	local left, ids = {}, {}
	for i = 1, MOST * 4 do -- (a save may have holes in its list)
		local p = plan.Parts[i]
		if known(p, sizes) then
			local id = whole(p.I, 1, 1e6) and not ids[p.I] and p.I or nil
			if id then ids[id] = true end
			table.insert(left, { At = i, Save = {
				S = p.S, X = p.X, Z = p.Z, L = p.L, T = p.T,
				Y = Style.Known(p.Y) and p.Y or B.Styles[1], R = table.find(B.Roofs, p.R) and p.R or B.Roofs[1], W = Trim.Clean(p.W),
				D = whole(p.D, 0, 2 ^ 31) and p.D or i, F = type(p.F) == "string" and #p.F <= 32 and p.F or "", I = id,
				M = Rooms.ShapeOf(p.M) == p.S and p.M or nil,
			} })
		end
	end
	-- only what stands: some of what held it up may be gone
	local out, map = { V = 1, Parts = {}, Shut = {}, Open = {} }, {}
	local ix = Graph.Index({})
	while #left > 0 do
		local wait, held = {}, Graph.Stand(ix)
		for _, e in ipairs(left) do
			local s = e.Save
			local part = { Id = e.At, Shape = s.S, X = s.X, Z = s.Z, Level = s.L, Turn = s.T }
			local ok, far = Join.Check(ix, part, { Out = held })
			if ok and #out.Parts < MOST then
				Graph.Put(ix, part)
				held[part.Id] = far
				table.insert(out.Parts, s)
				map[e.At] = #out.Parts
			else
				table.insert(wait, e)
			end
		end
		if #wait == #left then break end
		left = wait
	end
	if #out.Parts == 0 then return nil end
	out.Sizes = sizesOf(out.Parts)
	out.Front = whole(plan.Front, 0, 3) and plan.Front or nil
	for _, k in ipairs({ "Shut", "Open" }) do
		local list = type(plan[k]) == "table" and plan[k] or {}
		for i = 1, MOST * 8 do
			local way = list[i]
			if way == nil then break end
			local n = type(way) == "string" and #way <= 24 and not string.find(way, "[^%w@^>:%.,%-/]") and rename(way, map)
			if n then table.insert(out[k], n) end
		end
	end
	return out
end

function CastlePlan.Place(part): string
	return ("%s,%d,%d,%d,%d"):format(part.Shape, part.X, part.Z, part.Level, part.Turn)
end

function CastlePlan.Room(plan, ix, may)
	local mine = {}
	for i in ipairs(plan.Parts) do mine[CastlePlan.Place(CastlePlan.Part(plan, i))] = true end
	local go, rest = {}, Graph.Copy(ix)
	for _, p in ipairs(plan.Parts) do
		local at = ix.At[p.L]
		for _, c in ipairs(at and Grid.Mask(p.S, p.T) or {}) do
			local id = at[Grid.Key(p.X + c[1], p.Z + c[2])]
			if id and not go[id] and not mine[CastlePlan.Place(ix.Parts[id])] and may(id) then
				go[id] = true
				Graph.Take(rest, rest.Parts[id])
			end
		end
	end
	if next(go) then
		local held = Graph.Stand(rest)
		for id in pairs(rest.Parts) do
			if not held[id] then
				if not may(id) then return nil, "Someone else's part stands on it" end
				go[id] = true
			end
		end
	end
	local out = {}
	for id in pairs(go) do table.insert(out, id) end
	table.sort(out)
	return out
end

function CastlePlan.Turned(plan, quarters: number)
	local out = { V = plan.V, Sizes = plan.Sizes, Front = plan.Front and (plan.Front + quarters) % 4, Parts = {}, Shut = table.clone(plan.Shut), Open = table.clone(plan.Open) }
	for i, p in ipairs(plan.Parts) do
		local q = table.clone(p)
		for _ = 1, quarters % 4 do
			local w = Grid.Size(q.S, q.T)
			q.X, q.Z, q.T = q.Z, -(q.X + w), (q.T + 1) % 4
		end
		out.Parts[i] = q
	end
	return out
end

function CastlePlan.Part(plan, i: number)
	local p = plan.Parts[i]
	return { Shape = p.S, X = p.X, Z = p.Z, Level = p.L, Turn = p.T, Style = p.Y, Roof = p.R, Trim = p.W, Seed = p.D, Theme = p.F ~= "" and p.F or nil, Room = p.M }
end

function CastlePlan.Keys(plan, ids)
	local out = {}
	for _, k in ipairs({ "Shut", "Open" }) do
		out[k] = {}
		for _, way in ipairs(plan[k]) do
			local n = rename(way, ids)
			if n then out[k][n] = true end
		end
	end
	return out.Shut, out.Open
end

return CastlePlan
