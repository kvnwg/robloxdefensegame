-- CastlePlan: a castle as something to save: in a run's checkpoint, and as one of a player's three saved designs that can be put
-- up again part by part (castle step 1, part 9: docs/design-review/castle/BUILD.md part F). Plain tables of whole numbers and
-- short texts (a DataStore keeps them as they are), no Instances. What a save holds is never trusted: every part goes through
-- the same rules as one a player builds (CastleState.Add).
--
--   Pack(st, owner) -> plan       st = CastleState; owner = only this player's parts (nil: all). plan = { V = 1, Parts = { { S =
--       shape, X, Z, L = level, T = turn, Y = style, R = roof, D = seed, F = theme, I = Id } } in an order they can be built in,
--       Shut = { way }, Open = { way } }; a way's name with the parts' places in the list in place of their Ids ("3-7", "2@4")
--   Clean(plan) -> plan or nil    a copy with nothing in it but what belongs there (what comes out of a save)
--   Turned(plan, quarters) -> plan        the same castle turned round the middle of the map (turn 1 = its front to the left)
--   Part(plan, i) -> part         for CastleState.Add
--   Keys(plan, ids) -> shut, open         { [way] = true } with the Ids the parts have now (ids[i] = Id); ways of parts that
--       aren't there are left out
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Join = require(script.Parent:WaitForChild("CastleJoin"))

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
				table.insert(plan.Parts, { S = p.Shape, X = p.X, Z = p.Z, L = p.Level, T = p.Turn, Y = p.Style, R = p.Roof, D = p.Seed, F = p.Theme or "", I = p.Id })
				map[p.Id] = #plan.Parts
			else
				table.insert(wait, p)
			end
		end
		if #wait == #left then break end
		left = wait
	end
	plan.Shut, plan.Open = names(st.Shut, map), names(st.Open, map)
	return plan
end

local function whole(v, lo, hi)
	return type(v) == "number" and v == v and v == math.floor(v) and v >= lo and v <= hi
end

function CastlePlan.Clean(plan)
	if type(plan) ~= "table" or type(plan.Parts) ~= "table" then return nil end
	local out = { V = 1, Parts = {}, Shut = {}, Open = {} }
	local ids = {}
	for i = 1, MOST do
		local p = plan.Parts[i]
		if type(p) ~= "table" then break end
		if not (type(p.S) == "string" and B.Shapes[p.S] and whole(p.X, -FAR, FAR) and whole(p.Z, -FAR, FAR)
			and whole(p.L, 0, 64) and whole(p.T, 0, 3)) then return nil end
		local id = whole(p.I, 1, 1e6) and not ids[p.I] and p.I or nil
		if id then ids[id] = true end
		out.Parts[i] = {
			S = p.S, X = p.X, Z = p.Z, L = p.L, T = p.T,
			Y = table.find(B.Styles, p.Y) and p.Y or B.Styles[1], R = table.find(B.Roofs, p.R) and p.R or B.Roofs[1],
			D = whole(p.D, 0, 2 ^ 31) and p.D or i, F = type(p.F) == "string" and #p.F <= 32 and p.F or "", I = id,
		}
	end
	if #out.Parts == 0 then return nil end
	for _, k in ipairs({ "Shut", "Open" }) do
		for i, way in ipairs(type(plan[k]) == "table" and plan[k] or {}) do
			if i > MOST * 8 then break end
			if type(way) == "string" and #way <= 24 then table.insert(out[k], way) end
		end
	end
	return out
end

function CastlePlan.Turned(plan, quarters: number)
	local out = { V = plan.V, Parts = {}, Shut = table.clone(plan.Shut), Open = table.clone(plan.Open) }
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
	return { Shape = p.S, X = p.X, Z = p.Z, Level = p.L, Turn = p.T, Style = p.Y, Roof = p.R, Seed = p.D, Theme = p.F ~= "" and p.F or nil }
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
