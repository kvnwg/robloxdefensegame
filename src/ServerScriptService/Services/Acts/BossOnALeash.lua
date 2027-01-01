-- Boss on a Leash (Shared.Turrets.BossOnALeash): twice it charges at the thickest crowd to the end of its chain, falls on its back, and
-- runs round at the end of it (first a little to the side with fewer monsters, then right through them to the other), so that the chain
-- hits everybody between the doghouse and it; the third time it runs into them, grows three times and slams down, in three rings.
-- Which boss it is (only how it looks): the last one its player beat, Services.BossPets.
-- Shows: Sic(where the chain ends); Clang() the chain is out; Round(degrees: which way it faces at the start, to the first turn, to the
--   second); Big(where, seconds till it slams); Roar(); Slam(where); Home() it goes back to its roof; Shake()
--   it shakes the dust out.  State Boss = the EnemyId.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local BossPets = require(script.Parent.Parent.BossPets)
local V3 = Vector3.new
local BossOnALeash = {}

-- (asked again before every act: the boss of this very wave may have fallen)
local function look(t)
	local id = BossPets.Of(t.Owner)
	if id == t.Boss then return end
	t.Boss = id
	BossPets.Show(id)
	t:Set("Boss", id)
end

function BossOnALeash.Start(t)
	t.Beat = 0
	look(t)
end

local function dirOf(deg: number): Vector3
	return V3(math.sin(math.rad(deg)), 0, math.cos(math.rad(deg)))
end

-- which way to go. Monsters right at the castle's foot: more straight ahead, so that it doesn't run along (or through) its own wall
local function wayTo(t, aim): (Vector3, number)
	local d = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local far = d.Magnitude
	if far < 0.5 then return t.Front, far end
	local ahead = t.A.Ahead - far
	if ahead > 0 and d:Dot(t.Front) > -0.2 * far then d += t.Front * ahead end
	return d.Unit, far
end

-- everybody the chain passes on its way from one angle to the other
local function between(t, from: number, to: number)
	local A, out = t.A, {}
	local mid, half = (from + to) / 2, math.abs(to - from) / 2
	for _, m in ipairs(t:Near(t.Foot, A.Chain + A.Reach)) do
		local x, z = m.Position.X - t.Foot.X, m.Position.Z - t.Foot.Z
		local d = math.max(math.sqrt(x * x + z * z), 1)
		local off = (math.deg(math.atan2(x, z)) - mid + 180) % 360 - 180
		if math.abs(off) <= half + math.deg(math.atan2(m.Radius, d)) then table.insert(out, m) end
	end
	return out
end

-- the chain turns from one angle to the other
local function turn(t, shot, from: number, to: number, over: number, spend: number)
	local A, left = t.A, spend
	local steps = math.max(2, math.ceil(math.abs(to - from) / 12))
	for i = 1, steps do
		t:Later(over * (i - 0.5) / steps, function()
			local list = between(t, from + (to - from) * (i - 1) / steps, from + (to - from) * i / steps)
			-- (what a slice without monsters doesn't use, the next ones have)
			local was = shot.Left
			t:Share(list, i == steps and left or math.min(left, left * 1.6 / (steps - i + 1)), { Shot = shot, From = t.Foot })
			left -= was - shot.Left
			-- the chain takes the legs of some of them: head over heels along with it (from their Grit)
			local n = 0
			for _, m in ipairs(list) do
				if n >= A.Trip then break end
				local r = V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
				if m.Health > 0 and r.Magnitude > 6 then
					local along = V3(r.Z, 0, -r.X).Unit * (to > from and 1 or -1)
					if t:Move(m, m.Ground + along * A.TripBy[1], A.TripBy[2], A.TripBy[3], { Flip = true }) > 0 then n += 1 end
				end
			end
		end)
	end
end

local function charge(t, aim)
	local A = t.A
	local way = wayTo(t, aim)
	local a0 = math.deg(math.atan2(way.X, way.Z))
	local stop = t:Ground(t.Foot.X + way.X * A.Chain, t.Foot.Z + way.Z * A.Chain)
	local start = t:Ground(t.Foot.X + way.X * A.Lands, t.Foot.Z + way.Z * A.Lands)
	t:Aim(stop)
	t:Show("Sic", stop)
	local shot = t:Shot(t:Budget(A.Every))
	local up = V3(0, 2, 0)
	for i = 1, 4 do
		t:Later(A.Go + A.Run * (i - 0.5) / 4, function()
			t:Share(t:Along(start:Lerp(stop, (i - 1) / 4) + up, start:Lerp(stop, i / 4) + up, A.Wide), shot.Total * A.Share[1] / 3, { Shot = shot, From = start })
		end)
	end
	local clang = A.Go + A.Run
	t:Later(clang, function()
		t:Show("Clang")
		-- which side has fewer: there first, then through all of them
		local left, right = #between(t, a0, a0 + A.Turn[1]), #between(t, a0 - A.Turn[1], a0)
		local side = left <= right and 1 or -1
		local a1 = a0 + side * A.Turn[1]
		local a2 = a1 - side * A.Turn[2]
		t:Later(A.Yank, function()
			t:Show("Round", a0, a1, a2)
			turn(t, shot, a0, a1, A.TurnFor[1], shot.Total * A.Share[3])
			t:Later(A.TurnFor[1], function() turn(t, shot, a1, a2, A.TurnFor[2], shot.Left) end)
			t:Later(A.TurnFor[1] + A.TurnFor[2] + 0.02, function()
				t:Show("Home")
				t:Done(shot)
			end)
		end)
	end)
	t:Later(clang + A.Yank * 0.72, function() t:Blast(stop + up, A.Flop, shot.Total * A.Share[2], { Shot = shot }) end)
	return A.Every
end

local function big(t, m, aim)
	local A = t.A
	local wait = A.Go + A.BigRun + 3 * A.Pump + A.Roar
	if m then aim = ActAim.Crowd(t, m, A.Slam[2], wait) end
	local way, far = wayTo(t, aim)
	far = math.clamp(far, A.BigAt[1], A.BigAt[2])
	local at = t:Ground(t.Foot.X + way.X * far, t.Foot.Z + way.Z * far)
	t:Aim(at)
	t:Show("Big", at, wait)
	local shot = t:Shot(t:Budget(A.BigEvery))
	for i = 1, 3 do -- (every time it grows it pushes them)
		t:Later(A.Go + A.BigRun + A.Pump * (i - 0.5), function() t:Blast(at + V3(0, 2, 0), 9 + 3 * i, shot.Total * 0.07, { Shot = shot }) end)
	end
	t:Later(wait - A.Roar, function() t:Show("Roar") end)
	t:Later(wait, function()
		t:Show("Slam", at)
		for i, r in ipairs(A.Slam) do
			t:Later(A.RingFor * (i - 1), function()
				t:Blast(at + V3(0, 2, 0), r, i == 3 and shot.Left or shot.Total * 0.27, { Shot = shot })
				if i == 3 then t:Done(shot) end
			end)
		end
	end)
	t:Later(wait + 0.95, function() t:Show("Home") end)
	t:Later(wait + 2.3, function() t:Show("Shake") end)
	return A.BigEvery
end

function BossOnALeash.Act(t)
	look(t)
	local m, aim = t:Pick("Pack", t.A.Wide)
	if not aim then return nil end
	t.Beat += 1
	if t.Beat % 3 == 0 then return big(t, m, aim) end
	return charge(t, aim)
end

---------------------------------------------------------------- somebody is the boss
-- t.Dog = { X, Z, VX, VZ, At, From (from when on it runs), Row (catches), Shot (what it has saved up), Hit = { [monster] = until when }, Busy (till then it
--   can't run), Ball = { At, T1, Far, New = { [monster] = true }, N (how many since it was thrown) }, Want (a press that waits for the ball) }
-- State Dog = where it is. Shows: Out(where it lands (nil: home), seconds); Throw(where the ball comes down, seconds); Catch(where, 0 too near / 1 to 3 the how
--   manieth); Thump(where, the same, how many since the throw); Miss(where).
local Pilot = {}
BossOnALeash.Pilot = Pilot
local UP = V3(0, 2, 0)
local function off(a, b): number return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end

local function reach(t, p): Vector3
	local to, far = p:Spot(t), t.A.Chain - t.A.Pilot.Slack
	local d = V3(to.X - t.Foot.X, 0, to.Z - t.Foot.Z)
	if d.Magnitude > far then d = d.Unit * far end
	return t:Ground(t.Foot.X + d.X, t.Foot.Z + d.Z)
end

function Pilot.Start(t, p)
	look(t)
	local A, P, to = t.A, t.A.Pilot, p:Spot(t)
	local d = V3(to.X - t.Foot.X, 0, to.Z - t.Foot.Z)
	d = d.Magnitude > 1 and d.Unit or t.Front
	local at = t:Ground(t.Foot.X + d.X * A.Lands, t.Foot.Z + d.Z * A.Lands)
	local D = { X = at.X, Z = at.Z, VX = 0, VZ = 0, At = at, From = os.clock() + P.Leap, Row = 0, Hit = {}, Busy = 0, Tell = 0, Trips = 0 }
	D.Shot = t:Shot(t:Budget(p:Due(t)))
	D.Shot.Of = A.Full
	t.Dog = D
	t:Set("Dog", at)
	t:Show("Out", at, P.Leap)
end
function Pilot.Rest(t)
	local D = t.Dog
	t.Dog = nil
	t:Set("Dog", nil)
	t:Show("Out")
	t.Next = math.max(t.Next or 0, os.clock() + 1)
	if D then t:Done(D.Shot) end
end

local function note(D, m)
	local B = D.Ball
	if B and not B.New[m] then
		B.New[m] = true
		B.N += 1
	end
end

-- outwards, from its Grit
local function knock(t, at, list, by)
	for _, m in ipairs(list) do
		if m.Health > 0 and not m.Data.IsBoss then
			local d = V3(m.Ground.X - at.X, 0, m.Ground.Z - at.Z)
			t:Move(m, m.Ground + (d.Magnitude > 0.1 and d.Unit or t.Front) * by[1], by[2], by[3])
		end
	end
end

local function throw(t, p, now)
	local D, P = t.Dog, t.A.Pilot
	local to = reach(t, p)
	local far = off(to, D.At)
	local secs = P.Fly[1] + P.Fly[2] * far
	D.Want = nil
	D.Ball = { At = to, T1 = now + secs, Far = far, New = {}, N = 0 }
	t:Show("Throw", to, secs)
end

-- how good it was: who it got since the throw, against who there is in the thickest places
local function score(t, p, D, B, near)
	local P, points, boss = t.A.Pilot, {}, false
	for m in pairs(B.New) do boss = boss or m.Data.IsBoss == true end
	for _, m in ipairs(t:Seen()) do
		if off(m.Position, t.Foot) < t.A.Chain then table.insert(points, m.Position) end
	end
	if #points == 0 then return end
	local _, sum = PilotMoves.Spots(points, P.Around, P.Spots)
	p:Score(boss and 1 or math.min(B.N / math.clamp(sum, 1, P.Full) / P.Good, 1), near and P.Score.Near or P.Score.Catch)
end

local function land(t, p, D, B, kind)
	local P, shot = t.A.Pilot, D.Shot
	local at = D.At
	if kind < P.Row then
		local r = P.Slam[kind + 1]
		local list = t:Near(at + UP, r)
		D.Ball = B
		for _, m in ipairs(list) do note(D, m) end
		D.Ball = nil
		t:Share(list, shot.Left * P.Share, { Shot = shot, From = at })
		knock(t, at, list, P.Knock)
	else
		local T = P.True
		D.Ball = B
		for _, m in ipairs(t:Near(at + UP, T.Rings[2])) do note(D, m) end
		D.Ball = nil
		-- (all it has saved up; what comes in from now on is for the next ones)
		local all = shot.Left
		t:Done(shot)
		local big = t:Shot(all)
		big.Of = shot.Of
		for i, r in ipairs(T.Rings) do
			t:Later(t.A.RingFor * (i - 1), function()
				local list = t:Near(at + UP, r)
				t:Share(list, i == 3 and big.Left or big.Total * 0.3, { Shot = big, From = at })
				if i == 2 then knock(t, at, list, P.Knock) elseif i == 3 then t:Done(big) end
			end)
		end
	end
	t:Show("Thump", at, kind, B.N)
	score(t, p, D, B, kind == 0)
end

local function down(t, p, now)
	local D, P = t.Dog, t.A.Pilot
	local B = D.Ball
	D.Ball = nil
	if off(D.At, B.At) > P.Catch then
		D.Gone = now + P.Back
		t:Show("Miss", B.At)
		t:Blast(B.At + UP, 6, D.Shot.Left * 0.15, { Shot = D.Shot })
		if #t:Seen() > 0 then p:Score(0, P.Score.Miss) end
		return
	end
	local kind = 0
	if B.Far >= P.Far then
		D.Row += 1
		kind = D.Row
	end
	local wait = P.Bound
	if kind >= P.Row then
		D.Row, wait = 0, P.True.Wait
		D.Busy = now + wait + P.True.After
	end
	D.Gone = now + wait
	t:Show("Catch", D.At, kind)
	t:Later(wait, function() if t.Dog == D then land(t, p, D, B, kind) end end)
end

function Pilot.Press(t, p, now)
	local D = t.Dog
	if not D then return end
	if now >= D.From and not D.Ball and now >= (D.Gone or 0) and now >= D.Busy then throw(t, p, now) else D.Want = now end
end

function Pilot.Step(t, p, now, dt)
	local D, A = t.Dog, t.A
	local P = A.Pilot
	if not D or now < D.From then return end
	if D.Shot.Left < P.Most * t._rate then t:Feed(D.Shot, dt * t._rate) end
	p.PaidAt = now
	if now >= D.Busy then
		local was, to = D.At, reach(t, p)
		PilotMoves.Walk(D, to.X, to.Z, dt, P, function(x, z, dx, dz, max)
			local at, n = t:Bounce(V3(x, D.At.Y + 1, z), V3(dx, 0, dz), max, P.Body, true)
			if not at then return nil end
			return math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2), n.X, n.Z
		end)
		D.At = t:Ground(D.X, D.Z)
		t:Aim(D.At)
		-- whoever is in its way
		if D.VX * D.VX + D.VZ * D.VZ > 64 then
			local n = 0
			for _, m in ipairs(t:Along(was + UP, D.At + UP, P.Wide[D.Row + 1])) do
				if now >= (D.Hit[m] or 0) then
					D.Hit[m] = now + P.Again
					note(D, m)
					t:Hurt(m, D.Shot.Left * P.Run * (m.Data.IsBoss and 3 or 1), { Shot = D.Shot, From = was })
					if now >= D.Trips and n < P.Trip and m.Health > 0 and not m.Data.IsBoss then
						local side = V3(-D.VZ, 0, D.VX).Unit
						if side:Dot(m.Ground - D.At) < 0 then side = -side end
						if t:Move(m, m.Ground + side * P.TripBy[1], P.TripBy[2], P.TripBy[3], { Flip = true }) > 0 then n += 1 end
					end
				end
			end
			if n > 0 then D.Trips = now + P.Trips end
		end
	else
		D.VX, D.VZ = 0, 0
	end
	if D.Ball and now >= D.Ball.T1 then down(t, p, now)
	elseif D.Want and not D.Ball and now >= (D.Gone or 0) and now >= D.Busy then
		if now - D.Want < 0.6 then throw(t, p, now) else D.Want = nil end
	end
	if now >= D.Tell then
		D.Tell = now + P.Tell
		t:Set("Dog", V3(math.round(D.At.X * 10) / 10, math.round(D.At.Y * 10) / 10, math.round(D.At.Z * 10) / 10))
	end
end

return BossOnALeash
