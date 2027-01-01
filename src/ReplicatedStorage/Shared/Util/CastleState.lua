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
--   Change(st, { { Id?, To } }, opts) -> { Added, Moved, Taken = { Id } } or nil, why, Id     several at once, all of it or
--       nothing: no Id (or one that isn't there: it had it before) = a new part, To = nil: it goes, else it moves there (its
--       Style, Roof and Trim change with it when To has them (Trim "": none); so do Room (a special room: Util.RoomRules; false = a plain one again) and
--       its Theme). The order doesn't matter. opts.Some: new parts that don't fit are
--       left out instead (Left = their Ids, Why = what the first of them lacks). A row of walls, a part with all that stands
--       on it, undo and redo
--   Wear(st, { { Id, Style, Roof, Trim } }) -> { { Id, From, To } }       only looks (Util.CastleLook.Change says what is allowed): nothing
--       has to fit for it, so it also works in a fight, and on what is broken
--   Try(st, list, opts) -> the same, and Plan = the castle as it would be, without changing anything (the build screen; st
--       needs only Plan, Now, Next, Size and Fight for it)
--   Way(st, ways, key, shut, may) -> true or nil, why       a way walled up or opened by hand (st.Shut, st.Open)
--   CanWay(the same) -> could it?
--   Hit(st, Id, amount) -> nil (nothing there) or { Health = what is left, Broke = { Id }, Fell = { { Id, From, To } } }
--       Broke: the part and whatever fell and didn't survive it, in that order. Fell: storeys; their health is in st.Health
--   Raise(st) -> { Back = { Id }, Home = { Id }, Healed = { Id } }     the break: everything as planned and whole again
--       (Back: they were broken; Home: they lay lower), at the toughness of the best roll so far
--   Rolled(st, health, tier, from) -> is it the best one now?      a structure was rolled: the best one counts from the next
--       Raise on (st.Best, st.From; what counts now: st.Tough, st.ToughFrom); from = whatever names it. st.Rich = the rarest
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

-- does this part (a new one, or one that was taken out of plan) go there? plan, now = what is built / what stands without it
local function fits(st, plan, now, part, opts, out, outNow)
	local ok, why = Join.Check(plan, part, { Radius = opts.Radius, Blocked = opts.Blocked, Out = out })
	if not ok then
		if st.Fight and why == Join.Why.Overlap and (Join.Check(now, part, { Radius = opts.Radius, Out = outNow })) then why = WHY.Broken end
		return nil, why
	end
	local far = why
	-- in a fight it also has to fit what stands at the moment
	if st.Fight then
		ok, why = Join.Check(now, part, { Radius = opts.Radius, Blocked = opts.Blocked, Out = outNow })
		if not ok then return nil, why end
	end
	return far, why
end

local function room(st, part, opts, used, mine)
	local cost = B.Shapes[part.Shape].Cost
	if used + cost > st.Size then return false, WHY.Full end
	if opts.Share and part.Owner == opts.Owner and mine + cost > opts.Share then return false, WHY.Share end
	return true, cost
end

function CastleState.Can(st, part, opts)
	opts = opts or {}
	if not Join.Valid(part) then return false, Join.Why.Shape end
	if st.Plan.Parts[part.Id] == nil then
		local ok, why = room(st, setmetatable({ Owner = opts.Owner }, { __index = part }), opts, CastleState.Used(st), opts.Share and CastleState.Used(st, opts.Owner) or 0)
		if not ok then return false, why end
	end
	local ok, why = fits(st, st.Plan, st.Now, part, opts)
	if not ok then return false, why end
	return true
end

local PLACE = { "Shape", "X", "Z", "Level", "Turn" }
function CastleState.Try(st, list, opts)
	opts = opts or {}
	local ev = { Added = {}, Moved = {}, Taken = {}, Left = {} }
	local plan = Graph.Copy(st.Plan)
	local left, old = {}, {}
	local next_ = st.Next
	for _, c in ipairs(list) do
		local was = c.Id and st.Plan.Parts[c.Id]
		if was then
			if old[c.Id] then return nil, Join.Why.Shape end -- (the same one twice)
			if st.Fight then return nil, WHY.Fight end
			old[c.Id] = was
			Graph.Take(plan, was)
		elseif not c.To then
			return nil, WHY.Gone
		end
		if c.To then
			if not Join.Valid(c.To) then return nil, Join.Why.Shape, c.Id end
			local p = table.clone(was or c.To)
			if was then
				for _, k in ipairs(PLACE) do p[k] = c.To[k] end
				p.Style, p.Roof = c.To.Style or was.Style, c.To.Roof or was.Roof
				if c.To.Trim ~= nil then p.Trim = c.To.Trim ~= "" and c.To.Trim or nil end
				if c.To.Room ~= nil then p.Room, p.Theme = c.To.Room or nil, c.To.Theme end
			else
				p.Id = c.Id
				if not p.Id then p.Id, next_ = next_, next_ + 1 end
				p.Landed = nil
				p.Room = p.Room or nil
			end
			table.insert(left, p)
		else
			table.insert(ev.Taken, c.Id)
		end
	end
	-- each goes in as soon as something holds it: round and round, whatever order they came in
	local used, mine = 0, 0
	for _, p in pairs(plan.Parts) do
		used += B.Shapes[p.Shape].Cost
		if p.Owner == opts.Owner then mine += B.Shapes[p.Shape].Cost end
	end
	local now = st.Fight and Graph.Copy(st.Now) or nil
	local put = {}
	local why, at
	while #left > 0 do
		local out, outNow = Graph.Stand(plan), now and Graph.Stand(now)
		local wait = {}
		why, at = nil, nil
		for _, p in ipairs(left) do
			local far, no, farNow
			local ok, cost = true, B.Shapes[p.Shape].Cost
			if not old[p.Id] then ok, cost = room(st, p, opts, used, mine) end
			if ok then far, farNow = fits(st, plan, now, p, opts, out, outNow) end
			if not ok then no = cost elseif not far then no = farNow end
			if no then
				table.insert(wait, p)
				if not why then why, at = no, p.Id end
			else
				Graph.Put(plan, p)
				out[p.Id] = far
				if now then
					Graph.Put(now, table.clone(p))
					outNow[p.Id] = farNow
				end
				used += cost
				if p.Owner == opts.Owner then mine += cost end
				table.insert(put, p)
			end
		end
		if #wait == #left then break end
		left = wait
	end
	if #left > 0 and (not opts.Some or #put == 0) then return nil, why, at end
	for _, p in ipairs(left) do table.insert(ev.Left, p.Id) end
	if next(old) then -- what stood on them or hung on them must stand without them
		local out = Graph.Stand(plan)
		for id in pairs(plan.Parts) do
			if not out[id] then return nil, WHY.Holds, id end
		end
	end
	for _, p in ipairs(put) do table.insert(old[p.Id] and ev.Moved or ev.Added, p.Id) end
	ev.Why = why
	ev.Plan, ev.Put, ev.Old = plan, put, old
	return ev
end

function CastleState.Change(st, list, opts)
	local ev, why, at = CastleState.Try(st, list, opts)
	if not ev then return nil, why, at end
	local plan, put, old = ev.Plan, ev.Put, ev.Old
	ev.Plan, ev.Put, ev.Old = nil, nil, nil
	st.Plan = plan
	for id, p in pairs(old) do
		if st.Now.Parts[id] then Graph.Take(st.Now, st.Now.Parts[id]) end
		if not plan.Parts[id] then
			st.Health[id] = nil
			table.remove(st.Order, table.find(st.Order, id))
		end
	end
	for _, p in ipairs(put) do
		local was = old[p.Id]
		Graph.Put(st.Now, table.clone(p))
		if not was then table.insert(st.Order, p.Id) end
		if not was or was.Shape ~= p.Shape then st.Health[p.Id] = CastleState.Max(st, p.Id) end
		st.Next = math.max(st.Next, p.Id + 1)
	end
	return ev
end

function CastleState.Wear(st, list)
	local plan, step = { Parts = table.clone(st.Plan.Parts), At = st.Plan.At }, {}
	for _, e in ipairs(list) do
		local was = plan.Parts[e.Id]
		if was then
			local p = table.clone(was)
			p.Style, p.Roof, p.Trim = e.Style or was.Style, e.Roof or was.Roof, e.Trim ~= "" and e.Trim or nil
			plan.Parts[e.Id] = p
			local now = st.Now.Parts[e.Id]
			if now then
				now = table.clone(now)
				now.Style, now.Roof, now.Trim = p.Style, p.Roof, p.Trim
				st.Now.Parts[e.Id] = now
			end
			table.insert(step, { Id = e.Id, From = table.clone(was), To = table.clone(p) })
		end
	end
	st.Plan = plan
	return step
end

function CastleState.Add(st, part, opts)
	local asked = opts and opts.Id
	local ev, why = CastleState.Change(st, { { Id = not (asked and st.Plan.Parts[asked]) and asked or nil, To = part } }, opts)
	if not ev then return nil, why end
	return ev.Added[1]
end

function CastleState.Move(st, id, to, opts)
	local old = st.Plan.Parts[id]
	if not old then return nil, WHY.Gone end
	to = table.clone(to)
	to.Shape = to.Shape or old.Shape
	local ev, why = CastleState.Change(st, { { Id = id, To = to } }, opts)
	if not ev then return nil, why end
	return true
end

function CastleState.Take(st, id)
	if not st.Plan.Parts[id] then return nil, WHY.Gone end
	if st.Fight then return nil, WHY.Fight end
	local ids, list = Graph.With(st.Plan, id), {}
	table.insert(ids, 1, id)
	for _, i in ipairs(ids) do table.insert(list, { Id = i }) end
	local ev, why = CastleState.Change(st, list)
	if not ev then return nil, why end
	return ids
end

-- Shut or open a way by hand (ways = CastleWays.Of; may(id) = may this player change that part?). A key that isn't among the
-- ways can be a door to the outside to open: "3@2", side 2 of part 3 (Data: Doors).
function CastleState.CanWay(st, ways, way_key, shut: boolean, may)
	may = may or function() return true end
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
	return true
end

function CastleState.Way(st, ways, way_key, shut: boolean, may)
	local ok, why = CastleState.CanWay(st, ways, way_key, shut, may)
	if not ok then return nil, why end
	st.Shut[way_key] = shut or nil
	if string.find(way_key, "@", 1, true) then st.Open[way_key] = not shut or nil end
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
	st.Tough, st.ToughFrom = st.Best, st.From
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
	local T = C.Tough
	return T.Base * math.max(n, 1) ^ T.Exponent * (n > T.RareFrom and T.Rare or 1) * (mult or 1)
end

function CastleState.Rolled(st, health: number, tier: number?, from): boolean
	if tier then st.Rich = math.max(st.Rich, tier) end
	if health ~= health or health <= st.Best then return false end
	st.Best, st.From = health, from
	return true
end

return CastleState
