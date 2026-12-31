--!native
--!optimize 2
-- CastleNav: which way monsters go when there is a castle (castle step 1, docs/design-review/castle/BUILD.md part F; PROPOSAL rule
-- 6: "to your gate, if your walls close. No gate: the weakest wall. So you choose where the fight happens"). Plain maths on the
-- castle's lattice (Util.CastleGrid, steps of 2.25 studs from the map centre), no Instances: Services.CastleHunt runs it, the
-- tests play it. Numbers: GameConfig.Castle.Nav.
--
-- One field of ways serves every monster that is after the same place: from every spot within Radius studs of the map centre the
-- next spot on the best way there. Open ground costs its length; breaking through something costs as much as a long way round
-- (a gate Gate studs, anything else Wall, and Weak more the healthier it is), so a monster walks round and in where there is a way,
-- goes for a gate where there is none, else for the weakest wall in the way, and breaks through a maze that is too long.
--
--   Map(ix, others, pause) -> map       ix = CastleGraph index of what stands; map.Any = is anything of the castle in the way?
--       others = { { X, Z, Yaw, HX, HZ, Round } }: things that aren't of the castle (turrets on the ground ...), obstacles too
--       ix.Weak(Id) -> 0.. (optional): what is left of a part's health, in walls. ix.Down (optional) = { part }: the gates that
--       have been broken in this fight
--   Goal(map, x, y, z) -> goal          where monsters go that hunt a player whose root is there (y over the ground): { Key,
--       Nodes, Aims }. On open ground or in a yard: to them. In or on a castle: to its gates, if it closes a yard or they lead
--       into it; no gate: into the yard; nothing closed: to the part they are on. The same Key = the same field
--       goal.Then = for monsters that are inside already (Inside(map, goal, x, z)): the part the player is on
--   Field(map, goal, need, pause) -> field      need = how much room the monster needs (Need(radius))
--   Steer(field, x, z) -> aimX, aimZ, id        where to walk from there; id = the obstacle to break first, when it is close
--       (> 0 a castle part's Id, < 0 the others[-id]); nil when the spot is outside the field
--   Clear(map, x0, z0, x1, z1) -> boolean       does nothing that stands lie between (a player behind a wall isn't in reach)
--   Need(radius) -> 1 or 3
-- pause(n) is called every so many steps of the work: the caller can put the rest off to the next frame (coroutine.yield).
local Shared = script.Parent.Parent
local N = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig")).Castle.Nav
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build

local CastleNav = {}

local STEP = Grid.StepStuds
local M = math.floor(N.Radius / STEP) -- nodes (the corners of the steps) from -M to M
local W = 2 * M + 1
local COUNT = W * W
local STRAIGHT, SLANTED = 5, 7 -- costs: a step along the lattice, one across
local PER_STUD = STRAIGHT / STEP
local AHEAD = math.ceil(N.Look / STEP)
local floor, abs, sqrt = math.floor, math.abs, math.sqrt

local function node(x, z) return (x + M) * W + z + M + 1 end -- (a step has the number of its corner with the smallest x and z)
local function spot(n) return floor((n - 1) / W) - M, (n - 1) % W - M end
CastleNav.Node, CastleNav.Spot = node, spot
CastleNav.StepStuds, CastleNav.Reach = STEP, M

local AROUND = { 1, -1, W, -W, W + 1, W - 1, -W + 1, -W - 1 }
local COST = { STRAIGHT, STRAIGHT, STRAIGHT, STRAIGHT, SLANTED, SLANTED, SLANTED, SLANTED }

local rim = table.create(COUNT, false) -- outside the circle: nobody walks there
do
	local far = (M - 1) * (M - 1)
	for x = -M, M do
		for z = -M, M do rim[node(x, z)] = x * x + z * z > far end
	end
end

function CastleNav.Need(radius: number): number
	return radius > N.Big and 3 or 1
end

---------------------------------------------------------------- THE MAP: WHAT STANDS WHERE

function CastleNav.Map(ix, others, pause)
	pause = pause or function() end
	local step = table.create(COUNT, 0) -- [step] = the obstacle on it
	local soft = {} -- [step] = true: only its corner reaches in: no way for monsters, but one can stand and look past there
	local over = {} -- [step] = Id of the highest part over it (whoever is up there is on the castle)
	local overAt = {}
	local map = { Step = step, Soft = soft, Over = over, Parts = ix.Parts, Others = others or {}, Any = false, Weak = ix.Weak }

	for level, at in pairs(ix.At) do
		for _, p in pairs(ix.Parts) do
			if p.Level == level then
				local S = Grid.Shape(p.Shape)
				local stands = level == 0 and S.Body ~= "Arch" -- (one walks under a bridge)
				for _, c in ipairs((Grid.Mask(p.Shape, p.Turn))) do
					local x, z = p.X + c[1], p.Z + c[2]
					if abs(x) < M and abs(z) < M then
						local n = node(x, z)
						if not overAt[n] or overAt[n] < level then over[n], overAt[n] = p.Id, level end
						if stands then
							step[n] = p.Id
							map.Any = true
							if S.Body == "Round" then
								local cx, cz = Grid.ToLocal(p, x * B.Step + 1.5, z * B.Step + 1.5)
								if not Grid.Outer(p.Shape, floor(cx), floor(cz)) then soft[n] = true end
							end
						end
					end
				end
				if stands then
					for _, c in ipairs(Grid.Corners(p.Shape, p.Turn)) do
						local x, z = p.X + c[1], p.Z + c[2]
						if abs(x) < M and abs(z) < M and step[node(x, z)] == 0 then
							step[node(x, z)] = p.Id
							soft[node(x, z)] = true
						end
					end
				end
				pause(64)
			end
		end
	end
	for i, o in ipairs(map.Others) do
		local r = o.Round and o.HX or sqrt(o.HX * o.HX + o.HZ * o.HZ)
		local c, s = math.cos(o.Yaw or 0), math.sin(o.Yaw or 0)
		for x = floor((o.X - r) / STEP), floor((o.X + r) / STEP) do
			for z = floor((o.Z - r) / STEP), floor((o.Z + r) / STEP) do
				if abs(x) < M and abs(z) < M and step[node(x, z)] == 0 then
					local dx, dz = (x + 0.5) * STEP - o.X, (z + 0.5) * STEP - o.Z
					local inside
					if o.Round then
						inside = dx * dx + dz * dz < r * r
					else
						inside = abs(dx * c - dz * s) < o.HX + N.Slack and abs(dx * s + dz * c) < o.HZ + N.Slack
					end
					if inside then step[node(x, z)] = -i end
				end
			end
		end
		pause(16)
	end

	-- how many steps every node is away from the nearest obstacle (0 = it touches one) and which that is
	local clear, near = table.create(COUNT, 9), table.create(COUNT, 0)
	for x = -M + 1, M - 1 do
		local row = (x + M) * W + M + 1
		for z = -M + 1, M - 1 do
			local n = row + z
			local a, b, c, d = step[n], step[n - 1], step[n - W], step[n - W - 1]
			if a ~= 0 or b ~= 0 or c ~= 0 or d ~= 0 then
				clear[n] = 0
				-- the part most of its steps are of; a castle part before something else, else the smallest number
				local best, most = 0, 0
				for _, id in ipairs({ a, b, c, d }) do
					if id ~= 0 and id ~= best then
						local k = (a == id and 1 or 0) + (b == id and 1 or 0) + (c == id and 1 or 0) + (d == id and 1 or 0)
						if k > most or k == most and (best < 0 and id > 0 or (best < 0) == (id < 0) and id < best) then best, most = id, k end
					end
				end
				near[n] = best
			end
		end
		pause(48)
	end
	for pass = 1, 2 do
		local a, b, c, d = -1, -W, -W - 1, -W + 1
		if pass == 2 then a, b, c, d = 1, W, W + 1, W - 1 end
		for i = 1, COUNT do
			local n = pass == 1 and i or COUNT + 1 - i
			if not rim[n] then
				local has = clear[n]
				for _, e in ipairs({ a, b, c, d }) do
					local t = clear[n + e] + 1
					if t < has then has, near[n] = t, near[n + e] end
				end
				clear[n] = has
			end
			if i % 256 == 0 then pause(256) end
		end
	end
	map.Clear, map.Near = clear, near
	if not map.Any then return map end

	-- which parts are one castle (they touch, side by side or one on the other)
	local first = {}
	for id in pairs(ix.Parts) do first[id] = id end
	local function root(id)
		while first[id] ~= id do
			first[id] = first[first[id]]
			id = first[id]
		end
		return id
	end
	local function join(a, b)
		if a and b and a ~= b then
			a, b = root(a), root(b)
			if a ~= b then first[math.max(a, b)] = math.min(a, b) end
		end
	end
	for level, at in pairs(ix.At) do
		local up, n = ix.At[level + 1], 0
		for k, id in pairs(at) do
			join(id, at[k + 1])
			join(id, at[k + 1024])
			join(id, at[k + 1025])
			join(id, at[k + 1023])
			if up then join(id, up[k]) end
			n += 1
			if n % 100 == 0 then pause(100) end
		end
	end
	local castle = {}
	for id in pairs(ix.Parts) do castle[id] = root(id) end
	map.Castle = castle

	-- what is outside, and the yards the walls close
	local yard = table.create(COUNT, 0) -- 0 = nothing, -1 = outside, else the yard's number
	map.Yard, map.Yards = yard, {}
	local function flood(from, mark, list)
		local stack = { from }
		yard[from] = mark
		local n = 0
		while #stack > 0 do
			local at = table.remove(stack)
			if list then table.insert(list.Nodes, at) end
			for i = 1, 8 do -- (across too: the ways of the field go across)
				local to = at + AROUND[i]
				if not rim[to] and yard[to] == 0 then
					if clear[to] > 0 then
						yard[to] = mark
						stack[#stack + 1] = to
					elseif list and near[to] > 0 then
						list.Castles[castle[near[to]]] = true
					end
				end
			end
			n += 1
			if n % 100 == 0 then pause(100) end
		end
	end
	for x = -M + 1, M - 1 do
		for z = -M + 1, M - 1 do
			local n = node(x, z)
			if not rim[n] and yard[n] == 0 and clear[n] > 0 and (rim[n - 1] or rim[n + 1] or rim[n - W] or rim[n + W]) then flood(n, -1) end
		end
	end
	for i = 1, COUNT do
		if yard[i] == 0 and clear[i] > 0 and not rim[i] then
			local list = { Nodes = {}, Castles = {} }
			flood(i, #map.Yards + 1, list)
			table.insert(map.Yards, list)
		end
		if i % 256 == 0 then pause(64) end
	end

	-- the gates that lead in: one end lies outside, the other in a yard or against a part. Once a gate of a castle is down,
	-- monsters go in there and not round to the next front door (a gate into a yard that is still closed counts as before)
	local breached = {}
	for _, p in ipairs(ix.Down or {}) do
		local w, d = Grid.Size(p.Shape, p.Turn)
		for x = p.X - 1, p.X + w do
			for z = p.Z - 1, p.Z + d do
				local id = abs(x) < M and abs(z) < M and step[node(x, z)] or 0
				if id > 0 then breached[castle[id]] = true end
			end
		end
	end
	map.Gates = {}
	for id, p in pairs(ix.Parts) do
		local S = Grid.Shape(p.Shape)
		if S.Gate and p.Level == 0 then
			local w, d = S.Cells[1], S.Cells[3]
			local ends = {}
			for e, z in ipairs({ -N.GateEnd * B.Step, d + N.GateEnd * B.Step }) do
				local x, z1 = Grid.ToWorld(p, w / 2, z)
				local sx, sz = floor(x / B.Step + 0.5), floor(z1 / B.Step + 0.5)
				local n = abs(sx) < M and abs(sz) < M and node(sx, sz) or nil
				if not n or rim[n] then
					ends[e] = { -1 }
				elseif clear[n] > 0 then
					ends[e] = { yard[n], X = sx * STEP, Z = sz * STEP }
				else
					ends[e] = { 0, Part = near[n] }
				end
			end
			for e = 1, 2 do
				local out, into = ends[e], ends[3 - e]
				local yardIn = into[1] > 0 and map.Yards[into[1]] or nil
				if out[1] == -1 and (yardIn or into[1] == 0 and into.Part > 0 and not breached[castle[into.Part]]) then
					local castles = { [castle[id]] = true }
					if yardIn then
						for k in pairs(yardIn.Castles) do castles[k] = true end
					else
						castles[castle[into.Part]] = true
					end
					table.insert(map.Gates, { Id = id, Castles = castles, Aim = out.X and { out.X, out.Z } or nil })
				end
			end
		end
	end
	table.sort(map.Gates, function(a, b) return a.Id < b.Id end)
	return map
end

---------------------------------------------------------------- WHERE TO

local function nodesOf(map, wanted)
	local list = {}
	for n = 1, COUNT do
		if map.Clear[n] == 0 and wanted[map.Near[n]] then table.insert(list, n) end
	end
	return list
end

function CastleNav.Goal(map, x: number, y: number, z: number)
	local far = sqrt(x * x + z * z)
	local most = (M - 2) * STEP
	if far > most then x, z = x / far * most, z / far * most end -- (out in the hills: to the edge, from there as without a castle)
	local sx, sz = floor(x / STEP), floor(z / STEP)
	local n = node(sx, sz)
	local on = nil
	if map.Any then
		if y > N.Up then
			on = map.Over[n]
		elseif map.Step[n] > 0 and not map.Soft[n] then
			on = map.Step[n]
		end
	end
	if not on then
		local key = ("s%d,%d"):format(floor(sx / N.Place), floor(sz / N.Place))
		return { Key = key, X = x, Z = z, Aims = { { x, z } } }
	end
	local castle = map.Castle[on]
	local wanted, aims, key = {}, {}, nil
	for _, g in ipairs(map.Gates) do
		if g.Castles[castle] then
			wanted[g.Id] = true
			key = (key or "g") .. "," .. g.Id
			if g.Aim then table.insert(aims, g.Aim) end
		end
	end
	local goal = key and { Key = key, Castle = castle, Wanted = wanted, Aims = aims }
	if not goal then
		for i, yard in ipairs(map.Yards) do
			if yard.Castles[castle] and #yard.Nodes >= N.Yard then key = (key or "y") .. "," .. i end
		end
		goal = key and { Key = key, Castle = castle, Yards = castle, Aims = {} }
	end
	-- nothing closes: the part itself, or the nearest one of its castle that stands on the ground
	local best, bestD = nil, math.huge
	for id, p in pairs(map.Parts) do
		if p.Level == 0 and map.Castle[id] == castle and Grid.Shape(p.Shape).Body ~= "Arch" then
			local cx, _, cz = Grid.Centre(p)
			local d = id == on and -1 or (cx - x) ^ 2 + (cz - z) ^ 2
			if d < bestD or d == bestD and id < best then best, bestD = id, d end
		end
	end
	local part = best and { Key = "p" .. best, Wanted = { [best] = true }, Aims = {} }
	if goal then
		goal.Then = part
		return goal
	end
	return part or { Key = "s", X = x, Z = z, Aims = { { x, z } } }
end

-- is it in a yard of that castle already (it flew in, or a part that fell closed the yard again)? Then goal.Then is where it goes
function CastleNav.Inside(map, goal, x: number, z: number): boolean
	if not goal.Then then return false end
	local sx, sz = floor(x / STEP), floor(z / STEP)
	if abs(sx) >= M - 1 or abs(sz) >= M - 1 then return false end
	local n = node(sx, sz)
	for _, at in ipairs({ n, n + 1, n + W, n + W + 1 }) do
		local yard = map.Yards[map.Yard[at]]
		if yard and yard.Castles[goal.Castle] then return true end
	end
	return false
end

local function goalNodes(map, goal)
	if goal.Wanted then return nodesOf(map, goal.Wanted) end
	if goal.Yards then
		local list = {}
		for _, yard in ipairs(map.Yards) do
			if yard.Castles[goal.Yards] and #yard.Nodes >= N.Yard then table.move(yard.Nodes, 1, #yard.Nodes, #list + 1, list) end
		end
		return list
	end
	-- the corners of the step the player is on, those with room before those at a wall
	local sx, sz = floor(goal.X / STEP), floor(goal.Z / STEP)
	local open, tight = {}, {}
	for _, n in ipairs({ node(sx, sz), node(sx + 1, sz), node(sx, sz + 1), node(sx + 1, sz + 1) }) do
		table.insert(map.Clear[n] > 0 and open or tight, n)
	end
	return #open > 0 and open or tight
end

---------------------------------------------------------------- THE FIELD

-- what it costs to break through an obstacle, for need 1 and for the big ones that need more room beside it too
local function enterCosts(map)
	if map.Enter then return map.Enter end
	local enter = {}
	for id, p in pairs(map.Parts) do
		local S = Grid.Shape(p.Shape)
		enter[id] = floor((S.Gate and N.Gate or N.Wall + N.Weak * (map.Weak and map.Weak(id) or 1)) * PER_STUD)
	end
	for i in ipairs(map.Others) do enter[-i] = floor(N.Other * PER_STUD) end
	enter[0] = 0
	map.Enter = enter
	return enter
end

function CastleNav.Field(map, goal, need: number, pause)
	pause = pause or function() end
	need = need or 1
	local clear, near = map.Clear, map.Near
	local enter = enterCosts(map)
	local cost, nxt = table.create(COUNT, -1), table.create(COUNT, 0) -- (-1: not reached yet)
	local done = table.create(COUNT, false)
	local buckets = { [0] = goalNodes(map, goal) }
	local top = 0
	for _, n in ipairs(buckets[0]) do cost[n] = 0 end
	local worked = 0
	local c = 0
	while c <= top do
		local list = buckets[c]
		if list then
			local i = 1
			while i <= #list do -- (a step can't cost 0, so nothing is added to this bucket any more)
				local n = list[i]
				i += 1
				if not done[n] then
					done[n] = true
					local id = clear[n] < need and near[n] or 0
					for k = 1, 8 do
						local from = n + AROUND[k]
						if not done[from] and not rim[from] then
							local t = c + COST[k]
							if id ~= 0 and (clear[from] >= need or near[from] ~= id) then t += enter[id] end
							local has = cost[from]
							if has < 0 or t < has then
								cost[from], nxt[from] = t, n
								local b = buckets[t]
								if b then
									b[#b + 1] = from
								else
									buckets[t] = { from }
									if t > top then top = t end
								end
							end
						end
					end
					worked += 1
					if worked % 50 == 0 then pause(50) end
				end
			end
			buckets[c] = nil
		end
		c += 1
	end
	return { Map = map, Goal = goal, Need = need, Cost = cost, Next = nxt }
end

-- is the straight way between two points open for a monster that needs that much room?
local function open(map, need, x0, z0, x1, z1): boolean
	local clear = map.Clear
	local dx, dz = x1 - x0, z1 - z0
	local n = math.ceil(math.max(abs(dx), abs(dz)) / STEP)
	for i = 1, n do
		-- (between two spots both must have room; close to one, that one)
		local x, z = (x0 + dx * i / n) / STEP + M, (z0 + dz * i / n) / STEP + M
		if x < 1 or z < 1 or x > W - 2 or z > W - 2 then return false end
		local a, b, c, d = floor(x + 0.3) * W + 1, floor(x + 0.7) * W + 1, floor(z + 0.3), floor(z + 0.7)
		if clear[a + c] < need or clear[b + d] < need or clear[a + d] < need or clear[b + c] < need then return false end
	end
	return true
end

function CastleNav.Clear(map, x0: number, z0: number, x1: number, z1: number): boolean
	if not map.Any then return true end
	local step, soft = map.Step, map.Soft
	local dx, dz = (x1 - x0) / STEP, (z1 - z0) / STEP
	local x, z = x0 / STEP, z0 / STEP
	local n = math.ceil(math.max(abs(dx), abs(dz)) * 2)
	for i = 0, n do
		local a, b = floor(x + dx * i / math.max(n, 1)), floor(z + dz * i / math.max(n, 1))
		if abs(a) < M and abs(b) < M then
			local at = node(a, b)
			if step[at] > 0 and not soft[at] then return false end
		end
	end
	return true
end

function CastleNav.Steer(field, x: number, z: number)
	local map, need, cost = field.Map, field.Need, field.Cost
	local clear, near, nxt = map.Clear, map.Near, field.Next
	local sx, sz = floor(x / STEP), floor(z / STEP)
	if abs(sx) >= M - 1 or abs(sz) >= M - 1 then return nil end
	-- from the nearest spot with room; pressed against something: from a little farther off
	local at, best = nil, math.huge
	local corner = node(sx, sz)
	for i = 0, 3 do
		local n = corner + (i % 2) + (i >= 2 and W or 0)
		if clear[n] >= need and cost[n] >= 0 then
			local dx, dz = (sx + (i >= 2 and 1 or 0)) * STEP - x, (sz + i % 2) * STEP - z
			local t = cost[n] + sqrt(dx * dx + dz * dz) * PER_STUD
			if t < best then at, best = n, t end
		end
	end
	for r = 1, at and 0 or need + 1 do
		for a = sx - r, sx + 1 + r do
			for b = sz - r, sz + 1 + r do
				if (a == sx - r or a == sx + 1 + r or b == sz - r or b == sz + 1 + r) and abs(a) < M and abs(b) < M then
					local n = node(a, b)
					if clear[n] >= need and cost[n] >= 0 then
						local dx, dz = a * STEP - x, b * STEP - z
						local t = cost[n] + sqrt(dx * dx + dz * dz) * PER_STUD
						if t < best then at, best = n, t end
					end
				end
			end
		end
		if at then break end
	end
	if not at then -- squeezed in: through what is around it
		for _, n in ipairs({ node(sx, sz), node(sx + 1, sz), node(sx, sz + 1), node(sx + 1, sz + 1) }) do
			if cost[n] >= 0 and cost[n] < best then at, best = n, cost[n] end
		end
		if not at then return nil end
		return x, z, near[at]
	end
	-- along the field, and straight to the farthest spot of it that can be seen from here
	local cur = at
	local chain = {}
	for i = 1, AHEAD do
		local n = nxt[cur]
		if n == 0 then break end
		if clear[n] < need then
			local ax, az = spot(cur)
			ax, az = ax * STEP, az * STEP
			local dx, dz = ax - x, az - z
			-- close to it: that is what it breaks
			if dx * dx + dz * dz <= N.Start * N.Start then return ax, az, near[n] end
			break
		end
		cur = n
		chain[i] = n
	end
	local i = #chain
	if i == AHEAD then -- (nothing to break near by: if the goal itself can be seen, there)
		local aims = field.Goal.Aims
		if #aims == 1 and open(map, need, x, z, aims[1][1], aims[1][2]) then return aims[1][1], aims[1][2], nil end
	end
	while i >= 1 do
		local ax, az = spot(chain[i])
		ax, az = ax * STEP, az * STEP
		if open(map, need, x, z, ax, az) then return ax, az, nil end
		i = floor(i / 2)
	end
	-- round a corner: first onto the field's own spot, then along it
	local ax, az = spot(at)
	ax, az = ax * STEP, az * STEP
	if chain[1] and (ax - x) * (ax - x) + (az - z) * (az - z) < 0.25 then
		ax, az = spot(chain[1])
		ax, az = ax * STEP, az * STEP
	end
	return ax, az, nil
end

return CastleNav
