-- CastleGraph: what of a castle touches what, what holds what up, and what comes down when a part goes (castle step 1,
-- docs/design-review/castle/BUILD.md part F). Plain maths on parts { Id, Shape, X, Z, Level, Turn } (Util.CastleGrid); the same on
-- the server, in the build preview and in the tests. Numbers: GameConfig.Castle.Stand.
--
--   Index(parts) -> ix            ix.Parts[Id] = part, ix.At[level][Grid.Key(x, z)] = Id (steps from the map centre)
--   Put(ix, part), Take(ix, part) one part more or less; Copy(ix)
--   Touching(ix, part) -> { { Id, Side, From, Count } }   parts beside it whose flush sides meet its own over at least MinJoin
--       steps in a row: Side = the side of the world, From = the first of those steps along it (world)
--   Below(ix, part) -> { [Id] = steps }, n                what lies right under it, and how many of its steps are over something
--   Stand(ix) -> out              out[Id] = how many parts out from one held up from below it is (0 = stands on its own); nil =
--                                 nothing holds it
--   Holds(ix, out, part) -> its out, or nil and why       the same question for one part that isn't in ix yet. On the ground
--                                 everything stands by itself but a bridge (Hangs): that needs a neighbour there too
--   With(ix, Id) -> { Id }        every other part that loses its hold when this one goes
--   Fall(ix) -> { { Id, From, To } }  parts nothing holds go straight down onto the highest part below them, or the ground
--                                 (ix and the parts' Level are changed; Landed = true: it lies there as it fell). Lowest first
local Shared = script.Parent.Parent
local STAND = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig")).Castle.Stand
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local key = Grid.Key

local CastleGraph = {}

local function eachCell(part, fn)
	for _, p in ipairs((Grid.Mask(part.Shape, part.Turn))) do fn(part.X + p[1], part.Z + p[2]) end
end

function CastleGraph.Put(ix, part)
	ix.Parts[part.Id] = part
	local at = ix.At[part.Level]
	if not at then
		at = {}
		ix.At[part.Level] = at
	end
	eachCell(part, function(x, z) at[key(x, z)] = part.Id end)
end

function CastleGraph.Take(ix, part)
	ix.Parts[part.Id] = nil
	local at = ix.At[part.Level]
	if at then
		eachCell(part, function(x, z)
			local k = key(x, z)
			if at[k] == part.Id then at[k] = nil end
		end)
	end
end

function CastleGraph.Index(parts)
	local ix = { Parts = {}, At = {} }
	for _, p in pairs(parts) do CastleGraph.Put(ix, p) end
	return ix
end

function CastleGraph.Copy(ix)
	local out = { Parts = table.clone(ix.Parts), At = {} }
	for level, at in pairs(ix.At) do out.At[level] = table.clone(at) end
	return out
end

-- the steps just outside each side: { along X?, the fixed coordinate, first step }
local function outside(part, side)
	local w, d = Grid.Size(part.Shape, part.Turn)
	if side == 1 then return true, part.Z - 1, part.X, w end
	if side == 3 then return true, part.Z + d, part.X, w end
	if side == 2 then return false, part.X + w, part.Z, d end
	return false, part.X - 1, part.Z, d
end
CastleGraph.Outside = outside

local OPPOSITE = { 3, 4, 1, 2 }

function CastleGraph.Touching(ix, part)
	local out = {}
	local at = ix.At[part.Level]
	if not at then return out end
	for side = 1, 4 do
		local alongX, fixed, first, n = outside(part, side)
		local face = Grid.Face(part.Shape, part.Turn, side)
		local last, from
		for i = 0, n do
			local id
			if i < n and face[i] then
				id = at[alongX and key(first + i, fixed) or key(fixed, first + i)]
				local q = id and id ~= part.Id and ix.Parts[id]
				if not q or not Grid.Face(q.Shape, q.Turn, OPPOSITE[side])[first + i - (alongX and q.X or q.Z)] then id = nil end
			end
			if id ~= last then
				if last and i - from >= STAND.MinJoin then
					table.insert(out, { Id = last, Side = side, From = first + from, Count = i - from })
				end
				last, from = id, i
			end
		end
	end
	return out
end

function CastleGraph.Below(ix, part)
	local at = ix.At[part.Level - 1]
	local found, n = {}, 0
	if at then
		eachCell(part, function(x, z)
			local id = at[key(x, z)]
			if id then
				found[id] = (found[id] or 0) + 1
				n += 1
			end
		end)
	end
	return found, n
end

function CastleGraph.Holds(ix, out, part)
	-- (a bridge has no legs: it can lie on the ground once it fell, it can't be put there)
	if part.Level <= 0 and (part.Landed or not Grid.Shape(part.Shape).Hangs) then return 0 end
	local best
	local found, n = CastleGraph.Below(ix, part)
	local all = #(Grid.Mask(part.Shape, part.Turn))
	local need = part.Landed and 1 or all * STAND.Half
	if n > 0 then
		-- as far out as the last of the parts it needs under it
		local under = {}
		for id, steps in pairs(found) do
			if out[id] and (part.Landed or Grid.Shape(ix.Parts[id].Shape).Top) then table.insert(under, { out[id], steps }) end
		end
		table.sort(under, function(a, b) return a[1] < b[1] end)
		local sum = 0
		for _, u in ipairs(under) do
			sum += u[2]
			if sum >= need then best = u[1] break end
		end
	end
	local far = false
	if not part.Landed and best ~= 0 then
		for _, t in ipairs(CastleGraph.Touching(ix, part)) do
			local o = out[t.Id]
			if o and not ix.Parts[t.Id].Landed then
				if o + 1 > STAND.Reach then far = true
				elseif not best or o + 1 < best then best = o + 1 end
			end
		end
	end
	if best then return best end
	return nil, far and "Far" or n > 0 and "Edge" or "Air"
end

function CastleGraph.Stand(ix)
	local list = {}
	for _, p in pairs(ix.Parts) do table.insert(list, p) end
	table.sort(list, function(a, b)
		if a.Level ~= b.Level then return a.Level < b.Level end
		return a.Id < b.Id
	end)
	local out = {}
	repeat
		local changed = false
		for _, p in ipairs(list) do
			local o = CastleGraph.Holds(ix, out, p)
			if o and (not out[p.Id] or o < out[p.Id]) then
				out[p.Id] = o
				changed = true
			end
		end
	until not changed
	return out
end

function CastleGraph.With(ix, id)
	local part = ix.Parts[id]
	if not part then return {} end
	CastleGraph.Take(ix, part)
	local out = CastleGraph.Stand(ix)
	local lost = {}
	for other in pairs(ix.Parts) do
		if not out[other] then table.insert(lost, other) end
	end
	CastleGraph.Put(ix, part)
	table.sort(lost)
	return lost
end

function CastleGraph.Fall(ix)
	local moved, order = {}, {}
	while true do
		local out = CastleGraph.Stand(ix)
		local loose = {}
		for id, p in pairs(ix.Parts) do
			if not out[id] then table.insert(loose, p) end
		end
		if #loose == 0 then break end
		table.sort(loose, function(a, b)
			if a.Level ~= b.Level then return a.Level < b.Level end
			return a.Id < b.Id
		end)
		for _, p in ipairs(loose) do CastleGraph.Take(ix, p) end
		for _, p in ipairs(loose) do
			local from = p.Level
			while p.Level > 0 do
				local _, n = CastleGraph.Below(ix, p)
				if n > 0 then break end
				p.Level -= 1
			end
			p.Landed = true
			CastleGraph.Put(ix, p)
			if p.Level < from then
				if moved[p.Id] then
					moved[p.Id].To = p.Level
				else
					moved[p.Id] = { Id = p.Id, From = from, To = p.Level }
					table.insert(order, moved[p.Id])
				end
			end
		end
	end
	table.sort(order, function(a, b)
		if a.To ~= b.To then return a.To < b.To end
		return a.Id < b.Id
	end)
	return order
end

return CastleGraph
