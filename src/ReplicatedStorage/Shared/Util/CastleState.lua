-- CastleState: a castle during a run: its plan (what was built, in building order), what stands of it now, and what happens when
-- a part is hit, breaks, falls and is built up again (castle step 1, docs/design-review/castle/BUILD.md part F). Plain maths, no
-- Instances: Services.CastleService runs it and puts the models up; the tests play whole fights with it.
-- Numbers: GameConfig.Castle (Size, Tough), Placement.Fall (what a fall costs), Data.CastleParts.Build.
--
--   New(cleared) -> st            st.Plan, st.Now = CastleGraph indexes of what was built / of what stands (Now has its own
--       copies of the parts: a part that fell lies lower there); st.Order = { Id } in building order; st.Health[Id] (0 =
--       broken); st.Tough = the health of a wall; st.Size = how many parts it may have; st.Fight = a wave is on
--   Max(st, Id)                   a part's health when whole            Used(st) -> how much of the size is taken (broken parts too)
--   Can(st, part, opts) -> true or false, why       opts = CastleJoin.Check's, and Owner, Share = at most so many of the owner's
--   Add(st, part, opts) -> Id or nil, why           part = { Shape, X, Z, Level, Turn, ... }; what else is in it is kept (looks);
--       opts.Id = the Id it had (a checkpoint)
--   Move(st, Id, to, opts) -> true or nil, why      to = { Shape?, X, Z, Level, Turn }. Only between waves, like Take
--   Take(st, Id) -> { Id } or nil, why              it and all that only it held up (Graph.With), out of the plan
--   Way(st, ways, key, shut, may) -> true or nil, why       a way walled up or opened by hand (st.Shut, st.Open)
--   Hit(st, Id, amount) -> nil (nothing there) or { Health = what is left, Broke = { Id }, Fell = { { Id, From, To } } }
--       Broke: the part and whatever fell and didn't survive it, in that order. Fell: storeys; their health is in st.Health
--   Raise(st) -> { Back = { Id }, Home = { Id }, Healed = { Id } }     the break: everything as planned and whole again
--       (Back: they were broken; Home: they lay lower), at the toughness of the best roll so far
--   Rolled(st, health, tier)      a structure was rolled: the best one counts from the next Raise on; st.Rich = the rarest
--       tier so far (how richly the rooms are furnished, nothing else)
--   ToughOf(n, mult) -> the toughness a structure of "1 in n" gives; mult = what its mutation and trait do to its health
--   Resize(st, cleared), SizeAt(cleared)            waves cleared -> castle size
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local C, FALL = GameConfig.Castle, GameConfig.Placement.Fall
local B = require(Shared.Data:WaitForChild("CastleParts")).Build
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Join = require(script.Parent:WaitForChild("CastleJoin"))

local CastleState = {}

CastleState.Why = {
	Full = "Your castle is full: clear waves to make it bigger",
	Share = "The rest of the castle's size is for the others",
	Fight = "Only between waves",
	Gone = "That part is gone",
	Holds = "It holds up other parts",
	Way = "That can't be changed",
	Broken = "Something broken is in the way: it comes back after the wave",
}
local WHY = CastleState.Why

function CastleState.SizeAt(cleared: number): number
	local S = C.Size
	return math.min(S.Start + math.floor(math.max(cleared, 0) / S.Every), S.Max)
end

function CastleState.New(cleared: number?)
	return {
		Plan = Graph.Index({}), Now = Graph.Index({}), Order = {}, Health = {}, Shut = {}, Open = {}, Next = 1,
		Size = CastleState.SizeAt(cleared or 0), Tough = C.Tough.Start, Best = C.Tough.Start, Fight = false, Rich = 1,
	}
end

function CastleState.Resize(st, cleared: number)
	st.Size = CastleState.SizeAt(cleared)
end

function CastleState.Max(st, id): number
	return st.Tough * B.Shapes[st.Plan.Parts[id].Shape].Health
end

function CastleState.Used(st, owner: any?): number
	local n = 0
	for _, p in pairs(st.Plan.Parts) do
		if owner == nil or p.Owner == owner then n += B.Shapes[p.Shape].Cost end
	end
	return n
end

---------------------------------------------------------------- BUILDING

function CastleState.Can(st, part, opts)
	opts = opts or {}
	if not Join.Valid(part) then return false, Join.Why.Shape end
	local new = st.Plan.Parts[part.Id] == nil
	if new then
		local cost = B.Shapes[part.Shape].Cost
		if CastleState.Used(st) + cost > st.Size then return false, WHY.Full end
		if opts.Share and CastleState.Used(st, opts.Owner) + cost > opts.Share then return false, WHY.Share end
	end
	local ok, why = Join.Check(st.Plan, part, opts)
	if not ok then
		if st.Fight and why == Join.Why.Overlap and (Join.Check(st.Now, part, { Radius = opts.Radius })) then why = WHY.Broken end
		return false, why
	end
	-- in a fight it also has to fit what stands at the moment
	if st.Fight then
		ok, why = Join.Check(st.Now, part, { Radius = opts.Radius, Blocked = opts.Blocked })
		if not ok then return false, why end
	end
	return true
end

function CastleState.Add(st, part, opts)
	local p = table.clone(part)
	local asked = opts and opts.Id
	p.Id, p.Landed = asked and not st.Plan.Parts[asked] and asked or st.Next, nil
	local ok, why = CastleState.Can(st, p, opts)
	if not ok then return nil, why end
	st.Next = math.max(st.Next, p.Id + 1)
	Graph.Put(st.Plan, p)
	Graph.Put(st.Now, table.clone(p))
	table.insert(st.Order, p.Id)
	st.Health[p.Id] = CastleState.Max(st, p.Id)
	return p.Id
end

-- (between waves the plan and what stands are the same)
function CastleState.Move(st, id, to, opts)
	local old = st.Plan.Parts[id]
	if not old then return nil, WHY.Gone end
	if st.Fight then return nil, WHY.Fight end
	local p = table.clone(old)
	p.Shape, p.X, p.Z, p.Level, p.Turn = to.Shape or old.Shape, to.X, to.Z, to.Level, to.Turn
	if not Join.Valid(p) then return nil, Join.Why.Shape end
	Graph.Take(st.Plan, old)
	-- what it held up must stand without it, or on it where it is going
	local ok, why = Join.Check(st.Plan, p, opts)
	if ok then
		Graph.Put(st.Plan, p)
		local out = Graph.Stand(st.Plan)
		for other in pairs(st.Plan.Parts) do
			if not out[other] then ok, why = false, WHY.Holds end
		end
		if not ok then Graph.Take(st.Plan, p) end
	end
	if not ok then
		Graph.Put(st.Plan, old)
		return nil, why
	end
	Graph.Take(st.Now, st.Now.Parts[id])
	Graph.Put(st.Now, table.clone(p))
	if p.Shape ~= old.Shape then st.Health[id] = CastleState.Max(st, id) end
	return true
end

function CastleState.Take(st, id)
	if not st.Plan.Parts[id] then return nil, WHY.Gone end
	if st.Fight then return nil, WHY.Fight end
	local ids = Graph.With(st.Plan, id)
	table.insert(ids, 1, id)
	for _, i in ipairs(ids) do
		Graph.Take(st.Plan, st.Plan.Parts[i])
		if st.Now.Parts[i] then Graph.Take(st.Now, st.Now.Parts[i]) end
		st.Health[i] = nil
		table.remove(st.Order, table.find(st.Order, i))
	end
	return ids
end

-- Shut or open a way by hand (ways = CastleWays.Of; may(id) = may this player change that part?). A key that isn't among the
-- ways can be a door to the outside to open: "3@2", side 2 of part 3 (Data: Doors).
function CastleState.Way(st, ways, way_key, shut: boolean, may)
	if type(way_key) ~= "string" or #way_key > 24 then return nil, WHY.Way end
	local way = ways and ways.ByKey[way_key]
	local id, side = string.match(way_key, "^(%d+)@([1-4])$")
	id, side = tonumber(id), tonumber(side)
	if way then
		if way.Kind == "End" or way.Kind == "Steps" then return nil, WHY.Way end
		if not (may(way.A) or way.B and st.Plan.Parts[way.B] and may(way.B)) then return nil, WHY.Way end
	else
		local p = id and st.Plan.Parts[id]
		local S = p and B.Shapes[p.Shape]
		if shut or not S or not S.Doors or S.Ends or not may(id) then return nil, WHY.Way end
	end
	st.Shut[way_key] = shut or nil
	if id then st.Open[way_key] = not shut or nil end
	return true
end

---------------------------------------------------------------- A FIGHT

-- how much of its health a fall over so many storeys takes (as falling stacks, D9)
function CastleState.FallCost(storeys: number): number
	return math.clamp(storeys * Grid.LevelStuds * (FALL.DamagePerStud or 0.025), 0, FALL.MaxDamageFrac or 0.5)
end

function CastleState.Hit(st, id, amount: number)
	local hp = st.Health[id]
	if not hp or hp <= 0 or not st.Now.Parts[id] or not (amount > 0) then return nil end
	hp -= amount
	if hp > 0 then
		st.Health[id] = hp
		return { Health = hp, Broke = {}, Fell = {} }
	end
	local ev = { Health = 0, Broke = {}, Fell = {} }
	local fell = {}
	local gone = { id }
	while #gone > 0 do
		for _, i in ipairs(gone) do
			Graph.Take(st.Now, st.Now.Parts[i])
			st.Health[i] = 0
			fell[i] = nil
			table.insert(ev.Broke, i)
		end
		gone = {}
		for _, f in ipairs(Graph.Fall(st.Now)) do
			local was = fell[f.Id]
			fell[f.Id] = { Id = f.Id, From = was and was.From or f.From, To = f.To }
			st.Health[f.Id] -= CastleState.Max(st, f.Id) * CastleState.FallCost(f.From - f.To)
			if st.Health[f.Id] <= 0 then table.insert(gone, f.Id) end
		end
		-- a bridge has no legs to land on
		for i, p in pairs(st.Now.Parts) do
			if p.Landed and p.Level <= 0 and B.Shapes[p.Shape].Hangs and not table.find(gone, i) then table.insert(gone, i) end
		end
		table.sort(gone)
	end
	for _, f in pairs(fell) do table.insert(ev.Fell, f) end
	table.sort(ev.Fell, function(a, b)
		if a.To ~= b.To then return a.To < b.To end
		return a.Id < b.Id
	end)
	return ev
end

---------------------------------------------------------------- THE BREAK

function CastleState.Raise(st)
	local ev = { Back = {}, Home = {}, Healed = {} }
	st.Tough = st.Best
	for _, id in ipairs(st.Order) do
		local home, now = st.Plan.Parts[id], st.Now.Parts[id]
		local max = CastleState.Max(st, id)
		if not now then
			table.insert(ev.Back, id)
		elseif now.Landed then
			table.insert(ev.Home, id)
		elseif st.Health[id] ~= max then
			table.insert(ev.Healed, id)
		end
		st.Health[id] = max
	end
	if #ev.Back + #ev.Home > 0 then
		st.Now = Graph.Index({})
		for _, p in pairs(st.Plan.Parts) do Graph.Put(st.Now, table.clone(p)) end
	end
	return ev
end

function CastleState.ToughOf(n: number, mult: number?): number
	return C.Tough.Base * math.max(n, 1) ^ C.Tough.Exponent * (mult or 1)
end

function CastleState.Rolled(st, health: number, tier: number?)
	if health == health and health > st.Best then st.Best = health end
	if tier then st.Rich = math.max(st.Rich, tier) end
end

return CastleState
