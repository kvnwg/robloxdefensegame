-- Playtime (Shared.Turrets.Playtime): four games in turn, each where the thickest crowd is:
--   Car     a line of CarLong studs, any way round, there and back; who isn't too heavy is bumped aside (t:Move, paid from Grit)
--   Dino    Act.Jumps jumps from crowd to crowd
--   Plane   takes up to Act.Fly of them (t:Take) and lets them drop on others; nobody to lift (a boss, no Grit left): three pokes
--   Tower   three blocks, one on the other; then it falls over, the way where most of them are; then a thump for everybody in reach
-- Every game spends what the turret has earned since the last one.
-- Shows: Peek(which way from the turret); Car(from, to); Dino(where it jumps to first); Jump(which one, where); Plane(where, where to, the monsters, where each lands,
--   seconds for each); Poke(where); Tower(where); Fall(which way it will fall); Home().
-- Piloted (Pilot): you play its hand, and it is past bedtime. Held: the toy drives, hops or flies where the pilot points, and a share of what it does is put
-- aside. Then footsteps, and a door opens: whoever has let go by then gets the whole toy box, tipped out over where the hand lies. Shows: Room(which way, or
-- nothing: over), Toy(which, where, how many), Up(where), Steps(seconds until the door opens), Look(1 caught, 2 early, 3 just in time), Box(where, how many toys, how many in a row).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActTurns = require(script.Parent.Parent.ActTurns)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local V3 = Vector3.new
local UP = Vector3.yAxis
local Playtime = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function Playtime.Start(t)
	t.Turn, t.Idle, t.Spent, t.Side = 0, 0, os.clock(), 1
end

local function pay(t, now)
	local shot = t:Shot(t:Budget(math.min((now - t.Spent) * t._rate, t.A.Bank)))
	t.Spent = now
	return shot
end

-- A point moved out until r studs round it are clear of the castle.
local function clear(t, p, r)
	return ActAim.Clear(t, p, r + 1)
end

local GAMES = {}

---------------------------------------------------------------- the car
function GAMES.Car(t, now, m, aim)
	local A = t.A
	local c = clear(t, m and ActAim.Crowd(t, m, A.CarWide, A.Lead) or aim, A.CarWide * 0.6)
	local out = unit(flat(c - t.Foot), t.Front)
	local half = A.CarLong / (t:Manned() and 4 or 2) -- (a gunner: it stays where they point)
	local a, b, most
	for i = 0, 3 do
		local dir = CFrame.Angles(0, math.pi / 2 + i * math.pi / 4, 0) * out
		local there, back = t:Path(c, dir, half, 5, 0), t:Path(c, -dir, half, 5, 0)
		local p, q = back[#back], there[#there]
		local n = #t:Along(p + UP, q + UP, A.CarWide)
		if not most or n > most then a, b, most = p, q, n end
	end
	t.Side = -t.Side
	if t.Side < 0 then a, b = b, a end
	t:Show("Car", a, b)
	local shot = pay(t, now)
	local part = shot.Total / 8
	local side = unit(V3(a.Z - b.Z, 0, b.X - a.X), t.Front)
	for i = 1, 8 do
		local pass = i > 4 and 1 or 0
		t:Later(A.Lead + ((i - 0.5) / 4) * A.CarPass, function()
			local k = pass == 0 and i or 9 - i
			local from, to = a:Lerp(b, (k - 1) / 4), a:Lerp(b, k / 4)
			local list = t:Along(from + UP, to + UP, A.CarWide)
			t:Share(list, part, { Shot = shot, From = from:Lerp(to, 0.5) })
			local bumped = 0
			for _, x in ipairs(list) do
				if bumped >= A.Bumps then break end
				if x.Health > 0 and not x.Data.IsBoss then
					local s = flat(x.Position - from):Dot(side) >= 0 and 1 or -1
					if t:Move(x, x.Position + side * s * A.Bump + (to - from).Unit * (pass == 0 and 3 or -3), 3.5, 0.4) > 0 then bumped += 1 end
				end
			end
			if i == 8 then t:Done(shot) end
		end)
	end
	return A.Lead + 2 * A.CarPass + 0.1
end

---------------------------------------------------------------- the dinosaur
local EARLY = 0.15 -- (seconds before a jump that it says where: the message needs a moment)
function GAMES.Dino(t, now, m, aim)
	local A = t.A
	local last = clear(t, m and ActAim.Crowd(t, m, A.JumpRadius, A.Lead + A.Jump) or aim, 6)
	t:Show("Dino", last)
	local shot = pay(t, now)
	local part = shot.Total / A.Jumps
	local function jump(i, p)
		t:Later(i == 1 and A.Lead + A.Jump or A.Jump + EARLY, function()
			t:Blast(p + UP, A.JumpRadius, part, { Shot = shot, From = p + UP * 12 })
			if i == A.Jumps then t:Done(shot) end
		end)
	end
	jump(1, last)
	for i = 2, A.Jumps do
		t:Later(A.Lead + (i - 1) * A.Jump - EARLY, function()
			local secs = A.Jump + EARLY
			local p = last
			if t:Manned() then
				local _, there = t:Pick("Pack", A.JumpRadius)
				p = clear(t, (there or last) + V3(math.cos(i * 2.4), 0, math.sin(i * 2.4)) * 3, 6)
			else
				-- the best of a few, not the place it is on
				local most = -1
				local seen = t:Seen()
				for _ = 1, math.min(#seen, 6) do
					local x = seen[t.Rng:NextInteger(1, #seen)]
					local q = clear(t, ActAim.Lead(x, secs), 6)
					local far = flat(q - last).Magnitude
					local n = #t:Near(x.Position, A.JumpRadius) + (far > 8 and 3 or 0) - (far > A.JumpFar and 50 or 0)
					if n > most then p, most = q, n end
				end
			end
			last = p
			t:Show("Jump", i, p)
			jump(i, p)
		end)
	end
	return A.Lead + (A.Jumps + 0.4) * A.Jump
end

---------------------------------------------------------------- the aeroplane
local function poke(t, now, m, aim)
	local A = t.A
	local at = m and ActAim.Lead(m, A.Lead + 1.4 * A.Poke) or aim -- (where it is about at the second one)
	at = t:Ground(at.X, at.Z)
	t:Show("Poke", at)
	local shot = pay(t, now)
	for i = 1, A.Pokes do
		t:Later(A.Lead + (i - 0.4) * A.Poke, function()
			t:Blast(at + UP, A.PokeRadius, shot.Total / A.Pokes, { Shot = shot, From = at + UP * 14 })
			if i == A.Pokes then t:Done(shot) end
		end)
	end
	return A.Lead + A.Pokes * A.Poke
end

function GAMES.Plane(t, now, m, aim)
	local A = t.A
	local at = m and m.Position or aim
	at = t:Ground(at.X, at.Z)
	local near = {}
	for _, x in ipairs(t:Near(at + UP, A.FlyRadius)) do
		if not x.Data.IsBoss and x.Radius <= A.FlySize then table.insert(near, x) end
	end
	table.sort(near, function(a, b) return flat(a.Position - at).Magnitude < flat(b.Position - at).Magnitude end)
	-- where they come down: on another crowd, not too far (a gunner: here)
	local out = unit(flat(at - t.Foot), t.Front)
	local to, most = at, -1
	if not t:Manned() then
		for i = -2, 2 do
			local p = clear(t, at + CFrame.Angles(0, i * 0.6, 0) * out * 20, 8)
			local n = #t:Near(p + UP, A.FlyBlast + 4)
			if n > most then to, most = p, n end
		end
	end
	local up, models, lands, times = {}, {}, {}, {}
	local coming, shot = 0, nil
	for i = 1, math.min(#near, A.Fly) do
		local x = near[i]
		local a = i * 1.05
		local s, land = t:Take(x, "Played", A.FlyTime, { To = to + V3(math.cos(a), 0, math.sin(a)) * 5, Over = true, Arc = 30, OnBack = function(y)
			t:Blast(y.Ground + UP, A.FlyBlast, shot.Total * (1 - A.FlyShare) / #models, { Shot = shot, Kind = "Drop" })
			coming -= 1
			if coming == 0 then t:Done(shot) end
		end })
		if s > 0 then
			coming += 1
			table.insert(up, x)
			table.insert(models, x.Model)
			table.insert(lands, land)
			table.insert(times, s)
		end
	end
	if #up == 0 then return poke(t, now, m, aim) end
	shot = pay(t, now)
	t:Show("Plane", at, to, models, lands, times)
	t:Later(A.FlyTime * 0.5, function()
		local still = {}
		for _, x in ipairs(up) do if x.Gone and x.Health > 0 then table.insert(still, x) end end
		if #still > 0 then t:Share(still, shot.Total * A.FlyShare, { Shot = shot }) end
	end)
	return A.FlyTime + 0.3
end

---------------------------------------------------------------- the tower
function GAMES.Tower(t, now, m, aim)
	local A = t.A
	local secs = A.Lead + A.Block
	local at = clear(t, m and ActAim.Crowd(t, m, A.BlockRadius, secs) or aim, A.Off)
	if not t:Manned() then
		-- (as wide as the hand away from the castle: where most of them are out there)
		local best = #t:Near(at + UP, A.BlockRadius)
		local seen = t:Seen()
		for _ = 1, math.min(#seen, 8) do
			local x = seen[t.Rng:NextInteger(1, #seen)]
			local p = clear(t, ActAim.Lead(x, secs), A.Off)
			local n = #t:Near(flat(x.Position - p).Magnitude < 14 and x.Position or p, A.BlockRadius)
			if n > best then at, best = p, n end
		end
	end
	t:Show("Tower", at)
	local shot = pay(t, now)
	local all = shot.Total
	for i = 1, 3 do
		t:Later(A.Lead + i * A.Block, function()
			t:Blast(at + UP, A.BlockRadius, all * A.TowerShare / 3, { Shot = shot, From = at + UP * 20 })
		end)
	end
	local built = A.Lead + 3 * A.Block
	local falls = built + A.Flick + A.Topple
	local man = t:Manned()
	-- it stands: which way are most of them now?
	t:Later(built + 0.05, function()
		local _, out = ActAim.Wall(t, at)
		local dir, most
		for i = 0, 7 do
			local d = CFrame.Angles(0, i * math.pi / 4, 0) * out
			local n = 0
			if d:Dot(out) > -0.5 then -- (never on the castle)
				for _, far in ipairs(A.Falls) do n += #t:Near(at + d * far + UP, A.BlockRadius) end
				if not most or n > most then dir, most = d, n end
			end
		end
		t:Show("Fall", dir)
		for i, far in ipairs(A.Falls) do
			t:Later(falls - built - 0.05 + (i - 1) * 0.06, function()
				local p = man and at or at + dir * far
				t:Blast(p + UP, A.BlockRadius, all * A.FallShare / 3, { Shot = shot, From = at + UP * 20 })
			end)
		end
	end)
	t:Later(falls + A.Boom, function()
		local list = man and t:Near(at + UP, A.BlockRadius) or t:Seen()
		t:Share(list, shot.Left, { Shot = shot, From = at })
		t:Done(shot)
	end)
	return falls + A.Boom + 0.45
end

local ORDER = { "Dino", "Car", "Plane", "Tower" }

-- (the tower fills the lane: while another big show is there it plays something else first)
local function which(t, now, aim): string
	local A = t.A
	local game_ = ORDER[t.Turn % #ORDER + 1]
	if game_ == "Tower" and not ActTurns.Ask(t, now, aim, A.BlockRadius, A.Lead + 3 * A.Block + A.Flick + A.Topple) then
		t.Extra = (t.Extra or 0) % 2 + 1
		return ORDER[t.Extra]
	end
	t.Turn += 1
	return game_
end

function Playtime.Stop(t) ActTurns.Leave(t) end

function Playtime.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 11)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	if not t.Here then
		t.Here = true
		t:Show("Peek", unit(flat(aim - t.Foot), t.Front))
		return A.Peek
	end
	local secs = GAMES[which(t, now, aim)](t, now, m, aim)
	t.Idle = now + secs + A.Stay
	return secs
end

function Playtime.Step(t, now)
	if t.Here and now > t.Idle then
		t.Here = false
		t:Show("Home")
	end
end

---------------------------------------------------------------- somebody plays it
local Pilot = {}
Playtime.Pilot = Pilot

function Pilot.Start(t, p)
	local P, to = t.A.Pilot, p:Spot(t)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, P.Near)
	t.Toy = { X = x, Z = z, Lx = x, Lz = z, Ox = t.Foot.X, Oz = t.Foot.Z, Hit = {}, No = 1, Beat = 0, Save = 0, Row = 0, Kind = P.Toys[1] }
	ActTurns.Leave(t)
	t.Here = true
	t:Show("Room", unit(flat(to - t.Foot), t.Front))
end

-- who is there now, and as many as the best place has
local function best(t, r)
	local points = {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	local spot = PilotMoves.Spots(points, r, 1)[1]
	return math.clamp(spot and spot.N or 0, 1, t.A.Pilot.Full)
end

local function tip(t, p, T, now, rains)
	local P = t.A.Pilot
	local at = t:Ground(T.X, T.Z)
	local shot = t:Shot(t:Budget(T.Save))
	T.Save = 0
	t:Show("Box", at, rains, T.Row)
	local n = #t:Near(at + UP, P.BoxRadius)
	for i = 1, rains do
		t:Later(P.Tip + (i - 1) * P.Rain, function()
			t:Blast(at + UP, P.BoxRadius, shot.Total / rains, { Shot = shot, From = at + UP * 26 })
			if i == rains then t:Done(shot) end
		end)
	end
	if p.Playing and n > 0 then p:Score(math.min(n / best(t, P.BoxRadius) / P.Good, 1), P.Score.Box) end
end

function Pilot.Rest(t, p)
	local T, now = t.Toy, os.clock()
	t.Toy = nil
	t:Show("Room")
	if T and T.Save > 0.4 then
		T.Row = 0
		tip(t, p, T, now, t.A.Pilot.Rains[1])
	end
	t.Spent, t.Idle = now, now + t.A.Stay
	t.Next = math.max(t.Next or 0, now + 1.2)
end

-- the toy goes down
local function begin(t, T, now)
	local P = t.A.Pilot
	T.Down, T.Want, T.Lx, T.Lz, T.Beat = true, nil, T.X, T.Z, now + P.Beat * 0.5
	if not T.Door then T.Door = now + P.Play[1] + (P.Play[2] - P.Play[1]) * t.Rng:NextNumber() end
end

function Pilot.Press(t, p, now)
	local T = t.Toy
	if T.Seen then T.Want = true else begin(t, T, now) end
end
function Pilot.Release(t, p, now)
	local T = t.Toy
	T.Want = nil
	if T.Down then
		T.Down, T.Let = false, now
		t:Show("Up", t:Ground(T.X, T.Z))
	end
end

-- whom it ran over since the last time
local function beat(t, p, T, now)
	local P = t.A.Pilot
	local a, b = t:Ground(T.Lx, T.Lz), t:Ground(T.X, T.Z)
	T.Lx, T.Lz, T.Beat = T.X, T.Z, now + P.Beat
	local list = t:Along(a + UP, b + UP, P.Wide[T.Kind])
	local new, hops = 0, 0
	local way = unit(b - a, t.Front)
	for _, m in ipairs(list) do
		if now >= (T.Hit[m] or 0) then
			T.Hit[m] = now + P.Again
			new += m.Data.IsBoss and 3 or 1
			if hops < P.Hop and not m.Data.IsBoss then
				hops += 1
				local s = flat(m.Position - a):Dot(V3(-way.Z, 0, way.X)) >= 0 and 1 or -1
				t:Move(m, m.Position + V3(-way.Z, 0, way.X) * s * P.Hops[1], 3, P.Hops[2])
			end
		end
	end
	if #list > 0 then
		local due = math.min(p:Due(t), 3 * P.Beat * t._rate)
		T.Save = math.min(T.Save + due * P.Save, P.Most * t._rate)
		local shot = t:Shot(t:Budget(due * (1 - P.Save)))
		t:Share(list, shot.Total, { Shot = shot, From = b + UP * 4 })
		t:Done(shot)
	end
	local most = best(t, P.Wide[T.Kind] * 0.5 + 3)
	if #t:Seen() > 0 then p:Score(math.min(new / most / P.Good, 1), P.Score.Beat) end
	if new > 0 or (b - (T.Told or t.Foot)).Magnitude > 1 then
		T.Told = b
		t:Show("Toy", T.Kind, b, new)
	end
end

function Pilot.Step(t, p, now, dt)
	local P, T = t.A.Pilot, t.Toy
	if not T then return end
	t.Idle, t.Spent = now + t.A.Stay, now
	local to = p:Spot(t)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, P.Near)
	PilotMoves.Follow(T, x, z, dt, P.Speed, P.Soft, t.Range)
	local at = t:Ground(T.X, T.Z)
	t:Aim(at)
	if T.Down and not T.Seen and now >= T.Beat then beat(t, p, T, now) end
	if not T.Door then return end
	if not T.Near and now >= T.Door - P.Steps * P.Step then
		T.Near = true
		t:Show("Steps", math.round((T.Door - now) * 100) / 100)
	end
	if not T.Seen and now >= T.Door + P.Grace then
		-- the door is open
		local S = P.Score
		T.Seen = T.Down and 1 or (T.Let or 0) >= T.Door - P.Late and 3 or 2
		T.Down = false
		T.Row = T.Seen == 3 and T.Row + 1 or 0
		t:Show("Look", T.Seen)
		p:Score(T.Seen == 3 and 1 or T.Seen == 2 and 0.6 or 0, T.Seen == 3 and S.Time or T.Seen == 2 and S.Early or S.Caught)
	elseif T.Seen and now >= T.Door + P.Look then
		-- they have gone: the whole box (whoever was caught has it next time, nothing is lost)
		if T.Seen > 1 then tip(t, p, T, now, T.Save > 0 and P.Rains[T.Seen] or P.Rains[1]) end
		T.No = T.No % #P.Toys + 1
		T.Kind, T.Door, T.Near, T.Seen, T.Let = P.Toys[T.No], nil, nil, nil, nil
		if T.Want and p.Held then begin(t, T, now) end
	end
end

return Playtime
