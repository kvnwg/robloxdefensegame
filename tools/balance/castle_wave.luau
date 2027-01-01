--!nocheck
-- castle_wave.luau: what a castle does to a wave (MODEL.md "Castles"). The game's own RunManager sends the wave, the game's own
-- EnemyService walks it in, Services.CastleHunt leads it round and into a castle whose parts break, fall and come down by the
-- game's own Util.CastleState, CombatService lets it hurt the player, monster powers and elites are the game's. Made up here: the
-- defence (so much damage a second to the monsters nearest to the player, a few at a time, out to 45 studs from the castle), and a
-- player who doesn't fight but goes where the fewest monsters get at them. So it says what the shape and the health of a castle are
-- worth, not which turrets are good. From the repo root, about a minute a layout:
--   lune run tools/balance/castle_wave.luau <world> <wave> <layout,layout...> [hits=1200] [need=find] [bears=1] [power=1.1] [...]
-- layout: none, today (three rooms round the player), ring (closed walls and a gate), keep (rooms side by side and on top of each other),
--   line (a long wall across the way, a tower, a second wall), walls (that line across every open side), sprawl (thrown together, some of
--   it high), tower (one narrow tower).
-- hits: a wall's health, in hits of the wave's middle monster (castle.py says how many it is for whom).
-- need: how strong the defence is: 1 is a player the model says just holds the wave without a castle (its health in the spawn window +
--   24 s, a boss's in 29 s: model.wave_needs), 0.8 one with a fifth less; find: looks for the weakest that still holds it.
-- bears: the wave is lost too when the player has gone down so many times (without it nobody is hurt).
-- power: how much more there is to kill than the monsters' own health (shields, heals, copies: Threat.wave power_mult).
-- parts: instead of the castle size at that wave. boss: a wall takes so many hits of a boss (without it: what the data says). powers=0:
--   without monster powers and elites. night=1, seed=n. look: seconds between two looks round. cover=1: battlements stop shots from
--   below (they don't in the game). limit: seconds at most. log=1: what happens, log=2: and where the player goes.
-- One JSON line each: Held, Seconds, Need, Hits, Parts, Start = seconds until the first hit on the castle, First = from then to the first
-- part that broke, Broke = parts that broke, Front = most monsters hitting it at once, Hit = the middle of the hits, Hurt = damage the
-- player took, Reached = when first, Came = monsters that came, Health = all they brought over their own health, Left = alive at the end.
local process = require("@lune/process")
local R = require("../waves/run_world")
local K = require("../castle/rules")
local Random = require("../castle/random_castle")(K)
local V3 = R.rbx.Vector3.new
local pos, A = {}, { need = 1, seed = 1, night = 0, hits = 300, powers = 1, power = 1, log = 0, reach = 75, many = 5, limit = 150, look = 2, ratio = 1.5 }
for _, a in ipairs(process.args) do
	local k, v = a:match("^(%a+)=(.+)$")
	if k then A[k] = tonumber(v) or v else table.insert(pos, a) end
end
R.DT = 1 / 20
local Layouts = {}

-- m walls a side, closed at the corners; its middle side towards the monsters has the gate. What is left goes on top, gate first
function Layouts.ring(n)
	local side = math.clamp(n // 4, 1, 5)
	local list, half = {}, side * 4
	local front = {}
	for i = 0, side - 1 do
		local at = -half + i * 8
		local gate = i == side // 2
		table.insert(front, { gate and "Gate" or "Wall", at, gate and -half - 3 or -half - 2, 0, 0 })
		table.insert(list, { "Wall", at, half, 0, 0 })
		table.insert(list, { "Wall", -half - 2, at, 1, 0 })
		table.insert(list, { "Wall", half, at, 1, 0 })
	end
	for i, p in ipairs(front) do table.insert(list, i, p) end
	for i = 1, #list do
		if #list >= n then break end
		local p = list[i]
		table.insert(list, { "Wall", p[2], p[1] == "Gate" and p[3] + 1 or p[3], p[4], p[5] + 1 })
	end
	return list
end

-- rooms side by side, three storeys
function Layouts.keep(n)
	local w = math.ceil(math.sqrt(n / 3))
	local list = {}
	for i = 0, n - 1 do
		local l = i // (w * w)
		local c = i % (w * w)
		table.insert(list, { "Room", (c % w) * 8 - w * 4, (c // w) * 8 - w * 4, 0, l })
	end
	return list
end

function Layouts.tower(n)
	local list = {}
	for i = 0, math.min(n, 12) - 1 do table.insert(list, { "TowerSquare", -3, -3, 0, i }) end
	return list
end

-- a wall across the way, a tower in the middle behind it (the way up, and where one gets out of the arrows), a second wall behind
-- that once the first is 8 parts long, then both higher
function Layouts.line(n)
	local list = { { "TowerSquare", -3, -2, 0, 0 } }
	n -= 1
	local function row(k, z, l)
		for i = 0, k - 1 do table.insert(list, { "Wall", i * 8 - k * 4, z, 0, l }) end
	end
	local a = math.min(n, 8)
	row(a, -6, 0)
	n -= a
	local b = math.min(n, 8)
	if b > 0 then row(b, 6, 0) end
	n -= b
	for l = 1, 4 do
		for _, z in ipairs({ -6, 6 }) do
			local k = math.min(n, 8)
			if k > 0 then row(k, z, l) end
			n -= k
		end
	end
	return list
end

-- one entry { shape, x, z, turn, level } turned by quarters round the middle of the map
local function quarter(p, times)
	local x, z, t = p[2], p[3], p[4] or 0
	for _ = 1, times do
		local w = K.Grid.Size(p[1], t) -- (CFrame.Angles(0, 90): x, z -> z, -x)
		x, z, t = z, -x - w, (t + 1) % 4
	end
	return { p[1], x, z, t, p[5] or 0 }
end

-- the same line across every way they come (sides: which quarters from the front), joined at the corners; what is left goes on top
function Layouts.walls(n, _, sides)
	local each = math.clamp((n - 1) // #sides, 1, 7)
	local list, half = { { "TowerSquare", -3, -3, 0, 0 } }, each * 4
	for l = 0, 4 do
		for _, q in ipairs(sides) do
			for i = 0, each - 1 do
				if #list < n then table.insert(list, quarter({ "Wall", -half + i * 8, -half - 2, 0, l }, q)) end
			end
		end
	end
	return list
end

function Layouts.sprawl(n, seed)
	local _, list = Random(seed * 31 + 7, n, { High = 0.3 })
	local out = {}
	for i, p in ipairs(list) do out[i] = { p.Shape, p.X, p.Z, p.Turn, p.Level } end
	return out
end
function Layouts.none() return {} end
Layouts.today = Layouts.none

-- a list of parts turned by quarters round the middle of the map
local function turned(list, q)
	local out = {}
	for i, r in ipairs(list) do
		local p = quarter(r, q)
		out[i] = { Id = i, Shape = p[1], X = p[2], Z = p[3], Turn = p[4], Level = p[5] }
	end
	return out
end

local function run(world, wave, layout, hits, need, bears)
	local opens = {}
	local W = R.Run({ World = world, Wave = wave - 1, Count = false, Seed = A.seed, Player = V3(0, 3, 0), Spawns = { Spawn1 = V3(0, 0, -480) }, Powers = A.powers == 1,
		Before = function(W)
			if A.powers ~= 1 then
				local none = {}
				W.WaveMath.Abilities = function() return none end
			end
			local data, gates = W.req("ReplicatedStorage/Shared/Data/Worlds").ById[world], W.Gates
			for _, c in ipairs(gates:GetChildren()) do c.Parent = nil end
			for i, deg in ipairs(data.Map.SpawnAngles) do
				local a = math.rad(deg)
				local at = V3(math.sin(a) * 480, 0, -math.cos(a) * 480)
				local p = R.rbx.Make("Part", "Spawn" .. i, gates)
				rawset(p, "Position", at)
				rawset(p, "CFrame", R.rbx.CFrame.new(at))
			end
			if A.night == 1 then
				local dn = data.Mechanics.DayNight
				W.Stub("DayNightService", { HealthMult = function() return dn.NightEnemyHealthMult end, SpeedMult = function() return dn.NightEnemySpeedMult end,
					Start = function() end, Stop = function() end, Toggle = function() end })
			end
		end })
	local GC, rbx = W.GC, R.rbx
	local CF = rbx.CFrame
	for _, p in ipairs(W.req("ServerScriptService/Services/SpawnSides"):Open()) do table.insert(opens, p.Position) end
	-- the castle's front looks at the first open side
	local q, sides = 0, { 0 }
	for n, at in ipairs(opens) do
		local best, turn = -math.huge, 0
		for i, d in ipairs({ { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 } }) do -- (where the front looks after i - 1 quarters)
			local dot = at.X * d[1] + at.Z * d[2]
			if dot > best + 1e-6 then best, turn = dot, i - 1 end
		end
		if n == 1 then q = turn end
		sides[n] = (turn - q) % 4
	end

	local data = W.req("ReplicatedStorage/Shared/Data/Worlds").ById[world]
	local tough = 0
	for _, x in ipairs(W.WaveMath.MixShares(data, wave) or {}) do tough += x.Share * W.WaveMath.StructureDamage(data, x.Enemy, wave) * hits end

	---------------------------------------------------------------- the castle: CastleState, and a placed thing for each part
	local parts = A.parts or K.State.SizeAt(wave - 1)
	local list = Layouts[layout](parts, A.seed, sides)
	list = turned(list, q)
	local st, recs, solids, version = K.State.New(wave - 1), {}, {}, 1
	st.Size, st.Tough, st.Best = 60, tough, tough
	local function v(x) return V3(x.X, x.Y, x.Z) end
	local function boxOf(p)
		local cf, size = K.Body.Hitbox(p)
		local _, yaw = cf:ToEulerAnglesYXZ()
		return CF.new(v(cf.Position)) * CF.Angles(0, yaw, 0), v(size)
	end
	local function rebuild()
		version += 1
		solids = {}
		for _, r in pairs(recs) do
			local obj, item = r.Obj, r.Obj.Item
			if not obj.Dead and obj.Blocker then
				local cf = obj.CFrame
				if item.Round then
					local rad = obj.Size.X / 2
					table.insert(solids, { CF = cf, X = cf.X, Z = cf.Z, HX = rad, HZ = rad, Reach = rad, Round = true, Obj = obj, Castle = r.Id })
				else
					local b = item.Solids and item.Solids[1]
					local hx, hz = b and b.W / 2 or obj.Size.X / 2, b and b.D / 2 or obj.Size.Z / 2
					table.insert(solids, { CF = cf, X = cf.X, Z = cf.Z, HX = hx, HZ = hz, Reach = math.sqrt(hx * hx + hz * hz), Obj = obj, Castle = r.Id })
				end
			end
		end
		solids.Castle = 1
	end
	local placed = 0
	for _, p in ipairs(list) do
		local id, why = K.State.Add(st, p, {})
		if id then
			placed += 1
			local now = st.Now.Parts[id]
			local cf, size = boxOf(now)
			local item = K.Body.Item(p.Shape)
			recs[id] = { Id = id, Obj = { Id = "Castle" .. id, Castle = id, CFrame = cf, Size = size, Item = item, Kind = item.Kind, Category = "Structure", Children = {},
				Health = K.State.Max(st, id), MaxHealth = K.State.Max(st, id), Blocker = now.Level == 0 and item.Kind ~= "Platform" } }
		elseif A.log == 1 then
			print("left out", p.Shape, p.X, p.Z, p.Level, why)
		end
	end
	if layout == "today" then -- three rooms round the player, as they are placed today (their health: tough)
		for i = 1, 3 do
			local a = (i - 1) * 2 * math.pi / 3
			local at = V3(math.sin(a) * 14, 5, -math.cos(a) * 14)
			recs[-i] = { Id = -i, Obj = { Id = "Room" .. i, CFrame = CF.new(at), Size = V3(12, 10, 12), Item = {}, Category = "Structure", Children = {}, Health = tough, MaxHealth = tough, Blocker = true } }
		end
	end
	st.Fight = true
	rebuild()
	local far = 0 -- how wide it is
	for _, p in pairs(st.Now.Parts) do
		local x, _, z = K.Grid.Centre(p)
		far = math.max(far, math.sqrt(x * x + z * z))
	end
	local reach = math.max(A.reach, far + 45)

	-- the player: looks round every Look seconds and goes where the fewest monsters get at them: into a room or gate, on top of a part, or
	-- a spot on the ground. On foot: from top to top where parts touch, by a ladder from one storey to the next, down off an edge, over the
	-- ground and in at a door. (Everybody does that, castle or not.)
	local spots, boxes = {}, {}
	local function link(a, b) -- seconds from a to a neighbour b, nil = no way
		local f, up = math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2), b[2] - a[2]
		if math.abs(up) < 0.5 then return (a[2] < 1 or f < 21) and f / 20 or nil end
		if up > 0 then return up < 12.5 and f < 18 and f / 20 + up / 8 or nil end
		return f < 21 and f / 20 - up / 40 or nil
	end
	local function look()
		spots, boxes = {}, {}
		local wide = math.max(12, far + 6)
		for _, r in pairs(recs) do
			local o = r.Obj
			if not o.Dead then
				local cf = o.CFrame
				local right, back = cf.RightVector, -cf.LookVector
				table.insert(boxes, { cf.X, cf.Y, cf.Z, right.X, right.Z, back.X, back.Z, o.Size.X / 2, o.Size.Y / 2, o.Size.Z / 2 })
				local y0, y1 = cf.Y - o.Size.Y / 2, cf.Y + o.Size.Y / 2
				local p = o.Castle and st.Now.Parts[r.Id]
				if not p or K.Grid.Shape(p.Shape).Body == "Hollow" or K.Grid.Shape(p.Shape).Body == "Round" then table.insert(spots, { cf.X, y0, cf.Z, In = true }) end
				if not p or not K.Grid.Shape(p.Shape).Run then table.insert(spots, { cf.X, y1, cf.Z, Top = true }) end
				if y0 < 1 then -- (at its foot, before and behind it: from there it goes up)
					for _, k in ipairs({ -1, 1 }) do
						local d = k * (o.Size.Z / 2 + 6)
						table.insert(spots, { cf.X + back.X * d, 0, cf.Z + back.Z * d })
					end
				end
			end
		end
		for a = -2, 2 do
			for b = -2, 2 do table.insert(spots, { a * wide / 2, 0, b * wide / 2 }) end
		end
		local keep = {}
		for _, at in ipairs(spots) do -- (not where a part stands)
			local ok = true
			for _, x in ipairs(boxes) do
				local dx, dz = at[1] - x[1], at[3] - x[3]
				if not at.In and math.abs(dx * x[4] + dz * x[5]) < x[8] + 1.5 and math.abs(dx * x[6] + dz * x[7]) < x[10] + 1.5 and math.abs(at[2] + 3 - x[2]) < x[9] then ok = false break end
			end
			if ok then table.insert(keep, at) end
		end
		spots = keep
		for _, a in ipairs(spots) do
			a.To = {}
			for _, b in ipairs(spots) do
				local t = a ~= b and link(a, b)
				if t then table.insert(a.To, { b, t }) end
			end
		end
	end
	local function under(x, y, z) -- the part whose battlements they stand behind (feet at y)
		for i, r in pairs(recs) do
			local o = r.Obj
			if not o.Dead and o.Castle and math.abs(o.CFrame.Y + o.Size.Y / 2 - y) < 1.5 then
				local p = o.CFrame:PointToObjectSpace(V3(x, o.CFrame.Y, z))
				if math.abs(p.X) < o.Size.X / 2 and math.abs(p.Z) < o.Size.Z / 2 then return i end
			end
		end
		return nil
	end
	local function clear(x0, y0, z0, x1, y1, z1)
		for _, b in ipairs(boxes) do
			local ax, ay, az, dx, dy, dz = x0 - b[1], y0 - b[2], z0 - b[3], x1 - x0, y1 - y0, z1 - z0
			local t0, t1 = 0, 1
			for k = 1, 3 do
				local p = k == 1 and ax * b[4] + az * b[5] or k == 2 and ay or ax * b[6] + az * b[7]
				local d = k == 1 and dx * b[4] + dz * b[5] or k == 2 and dy or dx * b[6] + dz * b[7]
				local h = b[7 + k]
				if math.abs(d) < 1e-9 then
					if math.abs(p) > h then t1 = -1 break end
				else
					local u, v_ = (-h - p) / d, (h - p) / d
					if u > v_ then u, v_ = v_, u end
					t0, t1 = math.max(t0, u), math.min(t1, v_)
					if t0 > t1 then break end
				end
			end
			if t0 <= t1 then return false end
		end
		return true
	end
	local function put(x, y, z)
		local at = V3(x, y + 3, z)
		rawset(W.Root, "Position", at)
		W.Root.CFrame = CF.new(at)
	end
	local spot, path, lookAt = nil, {}, 0 -- where they are or will be next, what comes after it
	local function danger(at, mobs) -- how much gets at them there
		local n = 0
		local x, y, z = at[1], at[2] + 3, at[3]
		for _, m in ipairs(mobs) do
			local dx, dz = x - m[1], z - m[3]
			local d = math.sqrt(dx * dx + dz * dz)
			if m.Big and d < 28 and y - m[2] < 12 then n += 3 end -- (its slam goes through walls, and one sees it coming)
			if m.Range and d < m.Range + 4 then
				if not (A.cover == 1 and at.Top and not m.Fly) and clear(m[1], m[2] + 1, m[3], x, y, z) then n += m.Big and 5 or 1 end
			elseif m.Fly then
				if d < 24 and not at.In then n += 1 end
			elseif d < 60 and y - m[2] < 12 and not at.In and not (d < 26 and clear(m[1], m[2] + 1, m[3], x, y, z)) then
				n += 0.15 -- (it will be there soon)
			elseif d < 26 and y - m[2] < 12 and clear(m[1], m[2] + 1, m[3], x, y, z) then
				n += (m.Big and 5 or 1) * (d < 12 and 1 or 0.4)
			end
		end
		return n
	end
	local function wits(mobs)
		if not spot then -- (they fell, or it has just begun: the nearest one)
			local here, d0 = W.Root.Position, math.huge
			for _, at in ipairs(spots) do
				local d = (at[1] - here.X) ^ 2 + (at[3] - here.Z) ^ 2 + (at[2] > here.Y - 2 and 1e4 or 0)
				if d < d0 then spot, d0 = at, d end
			end
			path = {}
		end
		local far_, from, done = { [spot] = 0 }, {}, {} -- (the quickest way to each)
		while true do
			local a
			for at, t in pairs(far_) do if not done[at] and (not a or t < far_[a]) then a = at end end
			if not a or far_[a] > 8 then break end
			done[a] = true
			for _, e in ipairs(a.To) do
				local t = far_[a] + e[2]
				if t < (far_[e[1]] or math.huge) then far_[e[1]], from[e[1]] = t, a end
			end
		end
		local best, score
		for at, t in pairs(far_) do
			local v_ = math.min(danger(at, mobs), 8) + t * 0.2 + (t == 0 and #path == 0 and -0.7 or 0) - (at.Top and at[2] > 11 and 0.2 or 0)
			if not score or v_ < score or v_ == score and (at[1] < best[1] or at[1] == best[1] and at[3] < best[3]) then best, score = at, v_ end
		end
		path = {}
		while best and best ~= spot do
			table.insert(path, 1, best)
			best = from[best]
		end
	end
	local function walk(dt)
		if not spot then return end
		local here = W.Root.Position
		local dx, dy, dz = spot[1] - here.X, spot[2] + 3 - here.Y, spot[3] - here.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < 0.05 and math.abs(dy) < 0.05 then
			if path[1] then spot = table.remove(path, 1) end
			return
		end
		local k = d > 0 and math.min(1, 20 * dt / d) or 1
		put(here.X + dx * k, here.Y - 3 + math.clamp(dy, -40 * dt, 8 * dt), here.Z + dz * k)
	end

	local stats = { Hits = {}, Broke = 0, Front = 0 }
	local hitters = {}
	local t0 = 0
	local function closest(p, g)
		local lp = p.CFrame:PointToObjectSpace(V3(g.X, p.CFrame.Y, g.Z))
		if p.Item.Round then
			local r, d = p.Size.X / 2, math.sqrt(lp.X * lp.X + lp.Z * lp.Z)
			local o = p.CFrame:PointToWorldSpace(d > r and V3(lp.X / d * r, 0, lp.Z / d * r) or V3(lp.X, 0, lp.Z))
			return V3(o.X, g.Y, o.Z)
		end
		local hx, hz = p.Size.X / 2, p.Size.Z / 2
		if p.Item.Solids then hx, hz = p.Item.Solids[1].W / 2, p.Item.Solids[1].D / 2 end
		local o = p.CFrame:PointToWorldSpace(V3(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz)))
		return V3(o.X, g.Y, o.Z)
	end
	local function dist(p, g)
		local o = closest(p, g)
		return math.sqrt((o.X - g.X) ^ 2 + (o.Z - g.Z) ^ 2)
	end
	local TP = {
		SkipFlying = true, ClosestPoint = closest, Distance = dist, Alive = function(p) return not p.Dead end,
		Find = function(s)
			local best, d0 = nil, s.Radius + 0.75
			for id, r in pairs(recs) do
				if id < 0 and not r.Obj.Dead then
					local d = dist(r.Obj, s.Ground)
					if d <= d0 then best, d0 = r.Obj, d end
				end
			end
			return best
		end,
		Damage = function(obj, amount, s)
			amount = s and s.StructureDamage or amount
			if A.boss and s and s.Data and s.Data.IsBoss then amount *= tough / A.boss / W.WaveMath.StructureDamage(data, s.Data, wave) end
			local t = W.Clock() - t0
			stats.First = stats.First or t
			table.insert(stats.Hits, amount)
			hitters[s] = t
			local n = 0
			for m, at in pairs(hitters) do
				if t - at > 1.2 or not (m.Model and m.Model.Parent) then hitters[m] = nil else n += 1 end
			end
			stats.Front = math.max(stats.Front, n)
			if not obj.Castle then
				obj.Health -= amount
				if obj.Health <= 0 and not obj.Dead then
					obj.Dead = true
					stats.Broke += 1
					stats.At = stats.At or t
					rebuild()
					look()
					spot = nil
				end
				return
			end
			local ev = K.State.Hit(st, obj.Castle, amount)
			if not ev then return end
			obj.Health = st.Health[obj.Castle]
			if #ev.Broke == 0 then return end
			stats.At = stats.At or t
			for _, id in ipairs(ev.Broke) do
				recs[id].Obj.Dead, recs[id].Obj.Health = true, 0
				stats.Broke += 1
			end
			for _, f in ipairs(ev.Fell) do
				local o = recs[f.Id].Obj
				if not o.Dead then
					local now = st.Now.Parts[f.Id]
					o.CFrame, o.Size = boxOf(now)
					o.Health, o.Blocker = st.Health[f.Id], now.Level == 0 and o.Item.Kind ~= "Platform"
				end
			end
			if A.log == 1 then print(("%5.1f  broke %s, %d left"):format(t, table.concat(ev.Broke, " "), #st.Order - stats.Broke)) end
			rebuild()
			look()
			spot = nil -- (what they stood on may have gone or come down)
		end,
	}
	W.Enemy:SetSolidProvider({ TP = TP, Solids = function() return solids end })
	W.Enemy:AddTargetProvider(TP)
	-- what powers do to it: their hits, and shots that fly into it
	W.Place.Damage = function(_, obj, amount, s) TP.Damage(obj, amount, { StructureDamage = amount, Ground = s and s.Ground, Data = s and s.Data }) end
	W.Place.GetAll = function() return setmetatable({}, { __index = function(_, id) return recs[id] and recs[id].Obj end }) end
	local workspace = W.Gates.Parent.Parent
	local folder = rbx.Make("Folder", "Placed", workspace)
	rawset(W.Root, "AssemblyLinearVelocity", V3(0, 0, 0))
	rawset(W.Player.Parent:GetService("Players"), "GetPlayerFromCharacter", function(_, c) return c == W.Root.Parent and W.Player or nil end)
	local ray = workspace.Raycast
	rawset(workspace, "Raycast", function(ws, from, dir, params)
		if not params or not table.find(params.FilterDescendantsInstances or {}, folder) then return ray(ws, from, dir, params) end
		local best, id
		local to = from + dir
		if A.cover == 1 and from.Y < to.Y - 4 then -- (up at somebody on a wall: into the battlements)
			id = under(to.X, to.Y - 3, to.Z)
			best = id and 0.98
		end
		for i, x in pairs(recs) do
			local o = x.Obj
			if not o.Dead then
				local p, d = o.CFrame:PointToObjectSpace(from), o.CFrame:VectorToObjectSpace(dir)
				local t0_, t1 = 0, 1
				for _, ax in ipairs({ "X", "Y", "Z" }) do
					local h = o.Size[ax] / 2
					if math.abs(d[ax]) < 1e-9 then
						if math.abs(p[ax]) > h then t1 = -1 end
					else
						local a, b = (-h - p[ax]) / d[ax], (h - p[ax]) / d[ax]
						t0_, t1 = math.max(t0_, math.min(a, b)), math.min(t1, math.max(a, b))
					end
				end
				if t0_ <= t1 and t0_ < (best or 1) then best, id = t0_, i end
			end
		end
		if not best then return nil end
		local model = { GetAttribute = function(_, n) return n == "PlacedId" and id or nil end }
		return { Position = from + dir * best, Instance = { FindFirstAncestorWhichIsA = function() return model end } }
	end)

	-- services with a step of their own
	local beats = {}
	local function start(name)
		local rs = W.Player.Parent:GetService("RunService")
		local real = rs.Heartbeat
		rs.Heartbeat = { Connect = function(_, f) table.insert(beats, f) end }
		W.req("ServerScriptService/Services/" .. name):Init()
		rs.Heartbeat = real
	end
	if A.powers == 1 then start("MonsterPowers") end
	if placed > 0 then
		W.Stub("CastleService", { Version = function() return version end, State = function() return st end, Rec = function(_, id) return recs[id] end })
		GC.Castle.On = true
		start("CastleHunt")
		GC.Castle.On = false -- (nothing else of it runs here)
	end

	---------------------------------------------------------------- the wave, and a defence that needs so long for it
	local Enemies = W.req("ReplicatedStorage/Shared/Data/Enemies")
	local avg, night = 0, A.night == 1 and 1.25 or 1
	for _, x in ipairs(W.WaveMath.MixShares(data, wave) or {}) do avg += x.Share * W.WaveMath.Health(data, x.Enemy, wave, 1, night) end
	local H = GC.Horde
	local total = W.WaveMath.WaveCount(data, wave)
	local a = 1 / data.Waves.SpawnInterval * H.CountMult * W.WaveMath.TwistCountMult(data, wave)
	local window = wave < 100 and math.min(data.Waves.MaxWaveSeconds, total / a) or total / a
	local came = math.min(total, a * window)
	local bossHp = 0
	if W.WaveMath.IsBossWave(data, wave) then
		for _, b in ipairs(W.WaveMath.BossesFor(data, wave)) do bossHp += W.WaveMath.Health(data, Enemies.ById[b.EnemyId], wave, 1, night) * b.HealthMult end
	end
	-- a second of it does `one` to a boss, or Ratio x that to a crowd (turrets hit several at once there)
	local one = (came * avg * A.power / (window + 24) / A.ratio + bossHp / 28.75) * need
	local hurt, reached, hitAt = 0, nil, nil
	W.Hurt = function(n) -- (counted, and healed at once)
		hurt += n / W.Hum.MaxHealth
		hitAt = W.Clock()
		reached = reached or W.Clock() - t0
	end
	look()
	put(0, 0, 0)
	wits({})
	spot = path[#path] or spot
	path = {}
	put(spot[1], spot[2], spot[3])
	W.StartWave()
	t0 = W.Clock()
	local seen, health, bossHealth, count = {}, 0, 0, 0
	while W.A("WaveLive") == true and W.Clock() - t0 < A.limit do
		W.Step(R.DT)
		for _, f in ipairs(beats) do f(R.DT) end
		local near, boss = {}, nil
		local at = W.Root.Position
		local thinks, mobs = W.Clock() - t0 >= lookAt or not spot, {}
		for _, s in pairs(W.Enemy:AllEnemies()) do
			if not seen[s] then
				seen[s] = true
				count += 1
				if s.Data.IsBoss then bossHealth += s.MaxHealth else health += s.MaxHealth end
			end
			local g = s.Ground
			if thinks and (g.X - at.X) ^ 2 + (g.Z - at.Z) ^ 2 < 75 * 75 then
				local shot = s.Pw and s.Pw.Ranged
				table.insert(mobs, { g.X, g.Y, g.Z, Big = s.Data.IsBoss, Fly = s.Data.Flying, Range = shot and shot.Cfg and shot.Cfg.Range })
			end
			if g.X * g.X + g.Z * g.Z < reach * reach then
				if s.Data.IsBoss then boss = boss or s else table.insert(near, { s, (g.X - at.X) ^ 2 + (g.Z - at.Z) ^ 2 }) end
			end
		end
		if thinks then
			lookAt = W.Clock() - t0 + A.look
			wits(mobs)
			if A.log == 2 then
				local to = path[#path] or spot
				print(("%5.1f  at %.0f %.0f %.0f, danger %.1f, goes to %.0f %.0f %.0f (%.1f); %d near, hurt %.2f"):format(W.Clock() - t0, at.X, at.Y - 3, at.Z, danger({ at.X, at.Y - 3, at.Z }, mobs), to[1], to[2], to[3], danger(to, mobs), #mobs, hurt))
			end
		end
		walk(R.DT)
		hurt = math.max(0, hurt - (W.Clock() - (hitAt or -99) > 5 and GC.Combat.RegenPerSecond * R.DT or 0)) -- (they heal as in the game)
		table.sort(near, function(x, y) return x[2] < y[2] end)
		local function hit(s, d)
			rbx.task.spawn(function() W.Enemy:Damage(s, d + 1e-9, { Player = W.Player, Kind = "Turret" }) end) -- (a kill may wait for something)
		end
		-- half of it at the boss while the others are there
		local share = boss and (near[1] and 0.5 or 1) or 0
		if boss then hit(boss, math.min(one * R.DT * share, boss.Health)) end
		local budget = one * A.ratio * R.DT * (1 - share)
		local each = budget / A.many * 1.0001
		for i, e in ipairs(near) do
			if budget <= 0 then break end
			local d = math.min(budget, i <= A.many and each or budget, e[1].Health)
			budget -= d
			hit(e[1], d)
		end
		if W.A("State") == "GameOver" or hurt > bears then break end
	end
	local held = W.A("WaveLive") ~= true and W.A("State") ~= "GameOver" and hurt <= bears
	table.sort(stats.Hits)
	return { World = world, Wave = wave, Layout = layout, Sides = #opens, Parts = placed, Hits = hits, Tough = tough, Need = need, Held = held, Seconds = W.Clock() - t0,
		First = stats.At and stats.At - stats.First, Start = stats.First, Broke = stats.Broke, Front = stats.Front, Hit = stats.Hits[#stats.Hits // 2 + 1], Blows = #stats.Hits, Reached = reached, Hurt = hurt, Bears = bears < 1e9 and bears or nil,
		Came = count, Health = health / (came * avg), Boss = bossHp > 0 and bossHealth / bossHp or nil, Left = W.Enemy:Count(), Powers = A.powers == 1 and W.req("ServerScriptService/Services/MonsterPowers"):Counts() or nil, Window = window, Bad = W.Problems()[1] }
end

local serde = require("@lune/serde")
local function show(r)
	for k, x in pairs(r) do if type(x) == "number" and x % 1 ~= 0 then r[k] = tonumber(("%.4g"):format(x)) end end
	print(serde.encode("json", r))
end
local world, wave = pos[1], tonumber(pos[2])
for _, t in ipairs(string.split(tostring(A.hits), ",")) do
	local bears = A.bears or 1e9
	if A.need == "find" and not A.bears then bears = run(world, wave, "today", tonumber(t), 1, 1e9).Hurt end
	for _, layout in ipairs(string.split(pos[3], ",")) do
		if A.need ~= "find" then
			show(run(world, wave, layout, tonumber(t), A.need, bears))
		else
			local lo, hi, last = 0.35, 1.4, nil -- (halved until it is known to 5%)
			while hi / lo > 1.05 do
				local mid = math.sqrt(lo * hi)
				local r = run(world, wave, layout, tonumber(t), mid, bears)
				if A.log == 1 then show(table.clone(r)) end
				if r.Held then hi, last = mid, r else lo = mid end
			end
			last = last or run(world, wave, layout, tonumber(t), hi, bears)
			last.Need = hi
			show(last)
		end
	end
end
