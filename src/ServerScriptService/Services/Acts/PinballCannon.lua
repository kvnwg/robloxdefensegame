-- Pinball Cannon (Shared.Turrets.PinballCannon): one ball for as long as there are monsters in reach. A run of bounces, about a second
-- of them, is worked out just before the one before it is over: to the nearest monster it hasn't just hit, every few bounces to a wall
-- (your castle's too) or, with none near, to a bumper that pops up in the lane. Each bounce hurts what it hits and what
-- stands round it. With nobody left it flies home and starts slow again.
-- Shows: Run(seconds till it starts, where from, where it bounces (points), when (seconds from its start), what off ("M" a monster, "W" a
--   wall, "B" a bumper, one letter each), the monsters of the M's, bounces before this run, fresh out of the cannon); Home(where from, seconds).
--   Piloted: Table(where, yaw, how wide) the lane is a pinball table now, Table() no more; Flap(side) a flipper slaps up; Pin(which ball, seconds till
--   it starts (less than 0: that long ago), where from, where it bounces, when, what off, the monsters of the M's, flips in a row, how it rolls down
--   from the last one (studs a second to the right, 0, out)).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PinTable = require(RS.Shared.Util.PinTable)
local Piloting = require(RS.Shared.Data.Piloting)
local V3 = Vector3.new
local PinballCannon = {}

function PinballCannon.Start(t) t.Runs, t.N = {}, 0 end

local function flat(v) return V3(v.X, 0, v.Z) end

-- the next monster from a point: the nearest one, first those it hasn't hit lately, rather ahead of it than behind
local function nextOne(t, at, dir, seen, had, n, later)
	local best, bestD, bestAt
	for _, m in ipairs(seen) do
		if m.Health > 0 then
			local p = ActAim.Lead(m, later)
			local way = flat(p - at)
			local d = way.Magnitude
			if d <= t.A.Reach or n == 0 then
				local score = d + (had[m] and 60 / (n - had[m] + 1) or 0) + (d > 0.1 and dir.Magnitude > 0.1 and -4 * way.Unit:Dot(dir) or 0)
				if score < (bestD or math.huge) then best, bestD, bestAt = m, score, p end
			end
		end
	end
	return best, bestAt
end

function PinballCannon.Act(t, now)
	local A = t.A
	local m, aim = t:Pick(t.Ball and "Closest" or "Pack", 9)
	if not aim then return nil end
	local gunner = t:Manned()
	local muzzle = t:Aim(aim)
	local last = t.Runs[#t.Runs]
	local from = last and last.To or t.Ball
	local fresh = not from
	local start = math.max(last and last.Ends or 0, now + (fresh and A.Lead or 0.05))
	if fresh then
		start = math.max(start, t.HomeAt or 0)
		from, t.N, t.Had, t.Dir, t.BumpersAt = muzzle, 0, {}, Vector3.zero, {}
	end
	-- (faster or not: a run is a second of bounces, or it would meet fewer of them each time and pay for fewer: Act.Full)
	local shot = t:Shot(t:Budget(A.Every * t._rate))
	local long = A.Every
	local run = { From = start, At = {}, When = {}, Off = {}, Shot = shot, K = 1, Worth = 0, N0 = t.N }
	local seen = t:Seen()
	local at, clock, dir = from, 0, t.Dir
	while clock < long - A.Least and #run.At < A.Bounces do
		local n = t.N
		local to, what, lost
		local later = start - now + clock
		if n % A.Table ~= A.Table - 1 then
			if n == 0 or (gunner and #run.At == 0) then -- (a gunner sends it where he aims, once a run)
				what = m or ActAim.Grab(t, aim, 7)
				to = what and ActAim.Lead(what, later) or t:Ground(aim.X, aim.Z)
				what = what or "B"
			else
				what, to = nextOne(t, at, dir, seen, t.Had, n, later + 0.1)
				local back = flat(aim - at)
				if not what and back.Magnitude > 3 then lost = back.Unit end -- (nobody left out there: back to where they are, off a bumper on the way)
			end
			if what and what ~= "B" and n > 0 and flat(to - at).Magnitude < 3 then what = nil end -- (it is on it already: off a bumper first)
			if what and n > 0 then -- a wall in the way? Off it, then
				local way = t:Path(at, to - at, flat(to - at).Magnitude, A.Radius, 0)
				local there = way[#way]
				if flat(there - to).Magnitude > 1.5 then
					to, what = there, "W"
					if flat(there - at).Magnitude < 2 then what = nil end
				end
			end
		end
		if not what then
			-- on in the direction it bounced off: a wall, or a bumper
			local ways = { lost or dir.Magnitude > 0.1 and dir or t.Front }
			for i = 1, lost and 0 or 3 do
				local a = i * math.pi / 2
				local d = ways[1]
				ways[i + 1] = V3(d.X * math.cos(a) - d.Z * math.sin(a), 0, d.X * math.sin(a) + d.Z * math.cos(a))
			end
			for _, d in ipairs(ways) do
				local way = t:Path(at, d, A.Wall, A.Radius, 0)
				local there = way[#way]
				local far = flat(there - at).Magnitude
				if far < A.Wall - 0.5 and far > 3 then to, what = there, "W" break end
			end
			if not what then
				-- a bumper that is up already, or a new one, on the side of the turret's aim
				for _, b in ipairs(lost and {} or t.BumpersAt) do
					local far = flat(b - at).Magnitude
					if far > 5 and far < A.Bumper[2] + 3 then to = b break end
				end
				if not to then
					local r = A.Bumper[1] + (A.Bumper[2] - A.Bumper[1]) * t.Rng:NextNumber()
					local way = t:Path(at, (ways[1] + flat(aim - at) * 0.04), r, A.Radius, 0)
					to = way[#way]
					table.insert(t.BumpersAt, 1, to)
					t.BumpersAt[4] = nil
				end
				what = "B"
			end
		end
		local mob = type(what) ~= "string"
		if not mob or not what.Data.Flying then to = t:Ground(to.X, to.Z) + V3(0, A.Radius, 0) end
		local speed = n == 0 and A.Shot or math.min(A.Speed * A.Faster ^ n, A.SpeedMax)
		clock += math.max((to - at).Magnitude / speed, A.Least)
		local way = flat(to - at)
		if way.Magnitude > 0.1 then -- off it again: back, and off to one side
			local side = (n % 2 == 0 and 1 or -1) * (0.5 + 0.9 * t.Rng:NextNumber())
			local u = way.Unit
			dir = (-u * 0.6 + V3(-u.Z, 0, u.X) * side).Unit
		end
		if mob then t.Had[what] = n end
		table.insert(run.At, to)
		table.insert(run.When, clock)
		table.insert(run.Off, what)
		run.Worth += mob and 1 or A.Dull
		at = to
		t.N += 1
	end
	if #run.At == 0 then
		t:Done(shot)
		return nil
	end
	-- hardly anybody to hit from there (it got behind a wall): home it goes, and out again
	local met = 0
	for _, w in ipairs(run.Off) do if type(w) ~= "string" then met += 1 end end
	if not fresh and met * A.Few < #run.At then
		t:Done(shot)
		return math.max(start - now, 0.05) * shot.Rate
	end
	t.Dir, run.To, run.Ends = dir, at, start + clock
	t.Ball = at
	table.insert(t.Runs, run)
	local kinds, mobs = "", {}
	for _, w in ipairs(run.Off) do
		if type(w) == "string" then kinds ..= w else
			kinds ..= "M"
			table.insert(mobs, w)
		end
	end
	t:Show("Run", start - now, from, run.At, run.When, kinds, mobs, run.N0, fresh)
	return math.max(run.Ends - now - A.Lead, 0.1) * shot.Rate
end

local function bounce(t, run, k, part: number?)
	local A = t.A
	local what, at = run.Off[k], run.At[k]
	local mob = type(what) ~= "string"
	local share = run.Shot.Total * (part or 1) * (mob and 1 or A.Dull) / run.Worth
	if mob and what.Health > 0 and what.Model.Parent then
		at = what.Position
		t:Hurt(what, share * A.Direct, { Shot = run.Shot, From = at })
		share *= 1 - A.Direct
	end
	local hot = math.clamp((A.Faster ^ (run.N0 + k) - 1) / (A.SpeedMax / A.Speed - 1), 0, 1)
	t:Blast(at, A.Ring[1] + (A.Ring[2] - A.Ring[1]) * hot, share, { Shot = run.Shot })
end

function PinballCannon.Step(t, now)
	local run = t.Runs[1]
	while run do
		while run.K <= #run.At and now >= run.From + run.When[run.K] do
			bounce(t, run, run.K)
			run.K += 1
		end
		if run.K <= #run.At then return end
		t:Done(run.Shot)
		table.remove(t.Runs, 1)
		run = t.Runs[1]
	end
	-- nobody left: home, and slow again
	if t.Ball then
		local s = 0.35 + (t.Ball - t.Pos).Magnitude / 90
		t:Show("Home", t.Ball, s)
		t.HomeAt, t.Ball = now + s, nil
	end
end

function PinballCannon.WaveEnd(t)
	for _, run in ipairs(t.Runs) do t:Done(run.Shot) end
	t.Runs = {}
end

---------------------------------------------------------------- piloted
-- The lane is the table (Util.PinTable): two flippers at the foot of the wall, yours. The ball comes down by itself, rolls along a flipper, and where it
-- lies when you flip is where it goes; up there it bounces from monster to monster before it comes down again. Five flips in a row: two more balls.
local Pilot = {}
PinballCannon.Pilot = Pilot
local HIGH = V3(0, PinTable.High, 0)

local function lay(t, yaw: number)
	local C, P = t.Pin, t.A.Pilot
	local dir = PilotMath.Dir(yaw)
	local at = t:Edge(dir) + dir * P.Off
	-- (as wide as the castle leaves room for)
	local wide = 1
	local side = V3(-dir.Z, 0, dir.X)
	for _, v in ipairs({ PinTable.Hinge[2], PinTable.Rails[1][2] }) do
		for s = -1, 1, 2 do
			local from = at + dir * v + V3(0, 3, 0)
			local hit = t:Bounce(from, side * s, PinTable.Rails[1][1] + 1, 0.5, true)
			if hit then wide = math.min(wide, (hit - from).Magnitude / (PinTable.Rails[1][1] + 1)) end
		end
	end
	C.T = PinTable.New(at, yaw, math.max(wide, P.Narrow))
	C.T0, C.Balls, C.Next = os.clock(), {}, os.clock() + P.Rise
	t:Show("Table", at, yaw, C.T.Wide)
end

-- how it comes down from there so that it rolls onto a flipper, not always the same one
local function down(t, x: number, v: number)
	local C, good, soso = t.Pin, {}, nil
	for i = -4, 4 do
		local vx = i * 4.5 + 2 * t.Rng:NextNumber()
		local F = PinTable.Fall(C.T, x, v, vx, 8)
		if F.On then
			if F.U < 0.3 then table.insert(good, { vx, F }) end
			if not soso or F.U < soso[2].U then soso = { vx, F } end
		end
	end
	local one = #good > 0 and good[t.Rng:NextInteger(1, #good)] or soso
	if one then return one[1], one[2] end
	return 0, PinTable.Fall(C.T, x, v, 0, 8)
end

-- A ball on its way up: from there along `way`, `at` = when (it may be a moment ago), paid from the shot; seen = the monsters on the table
local function send(t, b, from: Vector3, way, at: number, shot, seen, bounces: number)
	local A, P, C = t.A, t.A.Pilot, t.Pin
	local T = C.T
	local run = { From = at, At = {}, When = {}, Off = {}, Shot = shot, K = 1, Worth = 0, N0 = C.Row * 2 }
	local pos, clock, had, dir = from, 0, {}, Vector3.zero
	local function hop(to: Vector3, what, speed)
		local far = flat(to - pos)
		clock += math.max(far.Magnitude / speed, A.Least)
		if far.Magnitude > 0.1 then dir = far.Unit end
		table.insert(run.At, to)
		table.insert(run.When, clock)
		table.insert(run.Off, what)
		run.Worth += type(what) == "string" and A.Dull or 1
		pos = to
		if type(what) ~= "string" then had[what] = #run.At end
	end
	local function over(m, later) -- (on its head, on the table)
		local p = ActAim.Lead(m, later)
		return V3(p.X, T.At.Y + PinTable.High, p.Z)
	end
	-- the first one on its way; else up to the top, where a bumper pops up
	local _, first, piece = PinTable.Meets(T, way, seen, 0)
	for i = 2, #way do
		local p = PinTable.World(T, way[i][1], way[i][2])
		if first and i == piece then
			hop(over(first, clock), first, A.Shot)
			break
		end
		hop(p, i == #way and "B" or "W", A.Shot)
	end
	-- and on from head to head, off the rubber now and then
	while #run.At < bounces do
		local n = run.N0 + #run.At
		local speed = math.min(A.Speed * A.Faster ^ n, A.SpeedMax)
		local best, bestD, bestAt
		for _, m in ipairs(seen) do
			if m.Health > 0 then
				local p = over(m, at - os.clock() + clock + 0.1)
				local gap = flat(p - pos)
				local d = gap.Magnitude
				if d <= P.Reach and d > 1.5 then
					local score = d + (had[m] and 40 / (#run.At - had[m] + 1) or 0) + 3 * dir:Dot(gap.Unit)
					if score < (bestD or math.huge) then best, bestD, bestAt = m, score, p end
				end
			end
		end
		if best then hop(bestAt, best, speed) else
			-- nobody else there: off a bumper, and back onto whoever there is
			if #run.At >= bounces - 1 or run.Off[#run.Off] == "B" then break end
			local x, v = PinTable.Local(T, pos)
			local a = t.Rng:NextNumber() * 2 * math.pi
			local wide = PinTable.Edge(T, v) - 4
			hop(PinTable.World(T, math.clamp(x + A.Bumper[1] * math.cos(a), -wide, wide), math.clamp(v + A.Bumper[1] * math.sin(a), 14, PinTable.Top - 4)), "B", speed)
		end
	end
	-- (it comes down from far enough out that there is something to see, and time to get ready)
	local x, v = PinTable.Local(T, pos)
	local wide = PinTable.Edge(T, math.max(v, P.High)) - 4
	if v < P.High or math.abs(x) > wide then
		x, v = math.clamp(x, -wide, wide), math.max(v, P.High + 3 * t.Rng:NextNumber())
		hop(PinTable.World(T, x, v), "B", A.SpeedMax)
	end
	-- (all it will hit, or roll over on its way back, counts together from the first bounce on: Act.Full)
	local n = 0
	for _, m in ipairs(seen) do
		for _, p in ipairs(run.At) do
			if flat(m.Position - p).Magnitude < A.Ring[2] + PinTable.R then n += 1 break end
		end
	end
	shot.Of = math.max(n, 1)
	local vx, F = down(t, x, v)
	b.Run, b.Fall, b.Drop, b.Rolled = run, F, at + clock, {}
	local kinds, mobs = "", {}
	for _, w in ipairs(run.Off) do
		if type(w) == "string" then kinds ..= w else
			kinds ..= "M"
			table.insert(mobs, w)
		end
	end
	t:Show("Pin", b.Id, at - os.clock(), from, run.At, run.When, kinds, mobs, C.Row, V3(vx, 0, 8))
end

-- those on the table
local function onIt(t)
	local list, T = {}, t.Pin.T
	for _, m in ipairs(t:Seen()) do
		local x, v = PinTable.Local(T, m.Position)
		if v > 0 and v < PinTable.Top + 4 and math.abs(x) < PinTable.Edge(T, v) + 3 then table.insert(list, m) end
	end
	return list
end

-- one more ball, out of the cannon
local function serve(t, now: number, wait: number)
	local P, C = t.A.Pilot, t.Pin
	local seen = onIt(t)
	local way = PinTable.Way(C.T, 0, PinTable.Hinge[2], 0.35 * (t.Rng:NextNumber() - 0.5))
	local to = PinTable.World(C.T, way[2][1], way[2][2])
	local muzzle = t:Aim(to)
	C.Ids += 1
	local b = { Id = C.Ids }
	table.insert(C.Balls, b)
	-- (it costs a little of what the cannon has saved)
	local pot, shot = C.Pot, t:Shot(0)
	shot.Total = pot.Left * P.Serve
	shot.Left = shot.Total
	pot.Left -= shot.Total
	pot.Total -= shot.Total
	send(t, b, muzzle, way, now + wait, shot, seen, P.First)
end

-- t.Pin = { T = the table, T0 = since when, Balls = { { Id, Run (on its way up), Fall, Drop (when it began to come down), Rolled } }, Pot = what it has saved, Row = flips
-- in a row, Next = when it wants a new ball, Want = { [side] = when it was pressed, too soon } }
function Pilot.Start(t, p)
	t.Pin = { Ids = 0, Row = 0, Pot = t:Shot(0), Want = {}, Playing = os.clock() }
	lay(t, p.Pointed and p.X or PilotMath.Yaw(t.Front))
end

-- what a ball had left goes into the next flip
local function keep(t, b)
	local pot, shot = t.Pin.Pot, b.Run.Shot
	pot.Left, pot.Total, shot.Left = pot.Left + shot.Left, pot.Total + shot.Left, 0
end

-- a flip that meets a ball u of the way along that flipper, at the moment `at` -> how good it was, how much that says
local function flip(t, b, side: number, u: number, at: number)
	local P, C = t.A.Pilot, t.Pin
	local seen = onIt(t)
	local x, v = PinTable.On(C.T, side, u)
	local a = PinTable.Aim(side, u)
	local way = PinTable.Way(C.T, x, v, a)
	-- how good: how many are on this way, next to the best there was from where the ball came onto the flipper to its tip
	local n, best, from = PinTable.Meets(C.T, way, seen, P.Near), 1, b.Fall.U
	for i = 0, 8 do
		local bu = from + (1 - from) * i / 8
		local bx, bv = PinTable.On(C.T, side, bu)
		best = math.max(best, (PinTable.Meets(C.T, PinTable.Way(C.T, bx, bv, PinTable.Aim(side, bu)), seen, P.Near)))
	end
	C.Row += 1
	-- (hardly anybody there: it says little about you)
	local well, much = (0.1 + 0.9 * math.min(n / best * 1.15, 1) ^ 3) * (0.8 + 0.2 * math.min(C.Row / P.Multi, 1)), P.Score * math.min(#seen / 10, 1)
	local shot = C.Pot
	C.Pot = t:Shot(0)
	keep(t, b)
	send(t, b, PinTable.World(C.T, x, v), way, at, shot, seen, P.Bounces)
	if C.Row % P.Multi == 0 and #C.Balls == 1 then
		for i = 1, P.More do serve(t, os.clock(), 0.25 * i) end
	end
	return well, much
end

-- since: seconds since the table was laid, as the pilot's screen had it (its own word, close to the server's clock)
function Pilot.Press(t, p, now, since, side)
	local P, C = t.A.Pilot, t.Pin
	C.Playing = now
	local at = since and math.clamp(C.T0 + since, now - Piloting.Send.HeldSlack, now) or now
	t:Show("Flap", side)
	-- whoever stands on it is slapped too
	local hx, hv = PinTable.On(C.T, side, 0.5)
	if C.Pot.Total > 0 then t:Blast(PinTable.World(C.T, hx, hv) - HIGH * 0.5, P.Slap, C.Pot.Total * P.SlapShare, { Shot = C.Pot }) end
	local well, much = nil, 0
	for _, b in ipairs(table.clone(C.Balls)) do
		if b.Fall and at >= b.Drop then
			local on, u = PinTable.Lies(C.T, b.Fall, at - b.Drop)
			if on == side then
				-- (two at once: the better one counts)
				local w, k = flip(t, b, side, u, at)
				if not well or w > well then well, much = w, k end
			end
		end
	end
	if well then p:Score(well, much) else C.Want[side] = at end
end

function Pilot.Step(t, p, now, dt)
	local A, P, C = t.A, t.A.Pilot, t.Pin
	p.PaidAt = now
	-- (what it couldn't spend while a ball was lost comes back a little faster)
	if C.Pot.Left < P.Most * t._rate then t:Feed(C.Pot, dt * t._rate * P.Fill) end
	-- (while a ball is on its way there is nothing to do but watch it)
	if now - C.Playing < P.Patience + Piloting.Idle then p.MovedAt = math.max(p.MovedAt, now - Piloting.Idle + 0.5) end
	-- point past the side of it for a moment and the table lies that way
	if math.abs(PilotMath.Wrap(p.X - C.T.Yaw)) <= math.rad(P.Turn) then C.Past = nil else
		C.Past = C.Past or now
		if now - C.Past >= P.After then
			C.Past = nil
			for _, b in ipairs(C.Balls) do keep(t, b) end
			lay(t, p.X)
			return
		end
	end
	if #C.Balls == 0 and now >= C.Next then serve(t, now, P.Lead) end
	for i = #C.Balls, 1, -1 do
		local b = C.Balls[i]
		local run = b.Run
		while run.K <= #run.At and now >= run.From + run.When[run.K] do
			bounce(t, run, run.K, P.UpShare)
			run.K += 1
		end
		local s = now - b.Drop
		if s > 0 then
			local F = b.Fall
			-- pressed just before it came
			local want = F.On and C.Want[F.Side]
			if want and s >= F.On then
				C.Want[F.Side] = nil
				if want >= b.Drop + F.On - P.Early then
					p:Score(flip(t, b, F.Side, F.U, b.Drop + F.On))
					continue
				end
			end
			-- whoever it rolls over on its way down
			local x, v = PinTable.At(C.T, F, s)
			local at = PinTable.World(C.T, x, v)
			for _, m in ipairs(t:Near(at - HIGH * 0.5, PinTable.R)) do
				if not b.Rolled[m] then
					b.Rolled[m] = true
					t:Hurt(m, run.Shot.Total * P.RollShare, { Shot = run.Shot, From = at })
				end
			end
			-- past the flippers (a press may still be on its way here)
			if s > math.max(F.End, (F.Off or 0) + Piloting.Send.HeldSlack) then
				t:Blast(at - HIGH, P.Slap, run.Shot.Left, { Shot = run.Shot })
				keep(t, b)
				table.remove(C.Balls, i)
				if #C.Balls == 0 then
					C.Row, C.Next = 0, now + P.Load
					if #t:Seen() > 0 then p:Score(0, P.Lost) end
				end
			end
		end
	end
end

function Pilot.Rest(t)
	local C = t.Pin
	if not C then return end
	t.Pin = nil
	for _, b in ipairs(C.Balls) do t:Done(b.Run.Shot) end
	t:Done(C.Pot)
	t:Show("Table")
end

return PinballCannon
