-- Flying Saucer (Shared.Turrets.FlyingSaucer): flies out when somebody comes, and from then on makes trips: over to the thickest crowd, beam on,
-- up to Act.Lift of them go up (t:Take, paid from their Grit), two tests hurt those and everybody left standing in the beam, meanwhile it
-- carries them to the next crowd near there, and drops them. Whom it can't lift it tests where he stands: three tests and
-- no drop. Every CowEvery trips a cow comes down after them.
-- Shows: Fly(from, to, seconds); Beam(where, where it drops them, the monsters, where each lands, seconds for each, how many tests,
--   the number of the trip); Cow(where it lands, in how many seconds); Home(from, seconds). State: Away = is it out there.
-- Piloted (Pilot, below; docs/design-review/piloting): you fly it, and throw with it. Shows: Steer(from), Track(where, how fast, the cow), Ray(on?),
--   Lift(monsters, seconds for each, which place each has), CowUp(), Test(where, its number), Drop(where, seconds, the cow?, monsters, where each lands, where it
--   stops sliding), Slip(monsters, where each lands, seconds), Bomb(where, where it stops, how wide, how many, how good, the cow?), Graze(where, seconds), Leave().
local V3 = Vector3.new
local UP = Vector3.yAxis
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local SaucerFlight = require(Util.SaucerFlight)
local FlyingSaucer = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function FlyingSaucer.Start(t)
	t.Trips, t.Idle, t.Spent, t.There = 0, 0, os.clock(), false
	t:Set("Away", false)
end

-- Where they are dropped: over the most others within reach, not on the castle; nobody there: up the lane.
local function dropAt(t, at, list)
	local A = t.A
	local mine = {}
	for _, m in ipairs(list) do mine[m] = true end
	local out = unit(flat(at - t.Foot), t.Front)
	local best, bestN
	for i = -3, 4 do
		local dir = CFrame.Angles(0, i * math.pi / 4, 0) * out
		for _, far in ipairs(A.Carry) do
			local p = at + dir * far
			local need = flat(t:Edge(dir) - t.Foot).Magnitude + 4
			if flat(p - t.Foot).Magnitude > need then
				local n = 0
				for _, m in ipairs(t:Near(p, A.Radius)) do if not mine[m] then n += 1 end end
				n += dir:Dot(out) -- (as many here as there: the way they came from)
				if not bestN or n > bestN then best, bestN = p, n end
			end
		end
	end
	best = best or at
	return t:Ground(best.X, best.Z)
end

local function trip(t, now, at)
	local A = t.A
	t.Trips += 1
	-- (Budget counts in its own seconds: quicker, more of them go by. Not quite all of them: fewer hang there each time, so less of it is wasted; all of them would be 1.6x instead of 1.5x)
	local shot = t:Shot(t:Budget(math.min(now - t.Spent, A.Bank) * (0.15 + 0.85 * t._rate)))
	t.Spent = now
	local under = t:Near(at + UP, A.Radius)
	table.sort(under, function(a, b) return flat(a.Position - at).Magnitude < flat(b.Position - at).Magnitude end)
	local able, most = {}, math.max(math.floor(A.Lift / math.max(t._rate, 1) + 0.5), 1) -- (somebody on it: it comes oftener, and takes so many fewer each time)
	for _, m in ipairs(under) do
		if #able < most and not m.Data.IsBoss and m.Radius <= A.LiftSize then table.insert(able, m) end
	end
	local to = t.Wish and at or dropAt(t, at, able)
	local secs = A.Up + 2 * A.Each + A.Fall
	local up, models, lands, times = {}, {}, {}, {}
	local coming = 0
	local all = shot.Total
	local cow = #able >= 3 and t.Trips % A.CowEvery == 0
	local drop = all * (1 - A.TestShare) * (cow and 1 - A.CowPart or 1)
	for i, m in ipairs(able) do
		local a = i * 2.4
		local s, land = t:Take(m, "Beamed", secs, { To = to + V3(math.cos(a), 0, math.sin(a)) * (2 + 0.55 * i), Over = true, Arc = A.High,
			OnBack = function(x)
				t:Blast(x.Ground, A.DropRadius, drop / #models, { Shot = shot, Kind = "Drop" })
				coming -= 1
				if coming == 0 and not cow then t:Done(shot) end
			end })
		if s > 0 then
			coming += 1
			table.insert(up, m)
			table.insert(models, m.Model)
			table.insert(lands, land)
			table.insert(times, s)
		end
	end
	if #up == 0 then to, cow = at, false end
	local tests = #up > 0 and 2 or 3
	local part = (#up > 0 and all * A.TestShare or all) / tests
	t:Show("Beam", at, to, models, lands, times, tests, t.Trips)
	for i = 1, tests do
		t:Later(A.Up + (i - 0.5) * A.Each, function()
			local where = at:Lerp(to, (i - 0.5) / tests)
			local list = t:Near(where + UP, A.Radius)
			for _, m in ipairs(up) do if m.Gone and m.Health > 0 then table.insert(list, m) end end
			t:Share(list, part, { Shot = shot, From = where + UP * 20, Kind = i % 2 == 0 and "Zap" or nil })
			if i == tests and #up == 0 then t:Done(shot) end
		end)
	end
	if cow then
		t:Later(secs + A.CowLate, function()
			t:Blast(to + UP, A.CowRadius, all * (1 - A.TestShare) * A.CowPart, { Shot = shot, Kind = "Drop" })
			t:Done(shot)
		end)
		t:Show("Cow", to, secs + A.CowLate)
	end
	t.At = to
	return A.Up + tests * A.Each + (#up > 0 and A.Fall * 0.6 or 0)
end

function FlyingSaucer.Act(t, now)
	local A = t.A
	if t.Fly then return 0.2 end -- (what its pilot dropped last is still falling)
	if t.There then -- (it has got there: beam on)
		t.There = false
		return trip(t, now, t.At)
	end
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t.Wish = t:Manned()
	t:Aim(aim)
	local from = t.At or t.Foot
	local secs = t.At and math.clamp(flat(aim - from).Magnitude / A.Speed, 0.25, A.Out) or A.Out
	local at = m and ActAim.Crowd(t, m, A.Radius, secs) or aim
	at = t:Ground(at.X, at.Z)
	t:Set("Away", true)
	t:Show("Fly", from, at, secs)
	t.At, t.There = at, true
	return secs
end

---------------------------------------------------------------- piloted
local Pilot = {}
FlyingSaucer.Pilot = Pilot
local MOST = 1.2 -- seconds of its DPS at most for everybody it hits: more wouldn't get through (TurretActRules.Hit), and is kept for the next
local TELL, LOOKS = 0.25, 0.25 -- seconds from one Track to the next; from one look who is under the beam to the next

-- t.Fly = { X, Z, VX, VZ (SaucerFlight), Tell, Owed = seconds of its act there are to pay for, Beam = when it went on (nil: off), Look, Test = when
--   it looks next who is under it, when the next test is, N = tests so far, List = who hangs there { { M, I = which place, Till } }, Try = { [monster] = when again }, Falls = loads on their way down,
--   Cow = { X, Z, Mode = "Grass" | "Up" | "Falls", Since } }
function Pilot.Start(t)
	local at = t.At or t:Edge(t.Front)
	local out = unit(flat(at - t.Foot), t.Front)
	local cow = ActAim.Clear(t, at + out * t.A.Pilot.CowAt, 3)
	local now = os.clock()
	t.Fly = { X = at.X, Z = at.Z, VX = 0, VZ = 0, Tell = 0, Owed = 0, N = 0, List = {}, Try = {}, Falls = 0,
		Cow = { X = cow.X, Z = cow.Z, Mode = "Falls", Since = now } }
	t.At, t.There = at, false
	t:Set("Away", true)
	t:Show("Steer", at)
	t:Show("Graze", cow, 1)
	local C = t.Fly.Cow
	t:Later(1, function() C.Mode, C.Since = "Grass", os.clock() end)
end

-- the beam takes up whom it can, the nearest first, and the cow
local function lift(t, F, now)
	local A, P, C = t.A, t.A.Pilot, F.Cow
	if C.Mode == "Grass" and (C.X - F.X) ^ 2 + (C.Z - F.Z) ^ 2 <= (P.Radius + 1) ^ 2 then
		C.Mode, C.Since = "Up", now
		t:Show("CowUp")
	end
	if #F.List >= A.Lift then return end
	local near = {}
	for _, m in ipairs(t:Near(t.At + UP, P.Radius - 1)) do
		if not m.Data.IsBoss and m.Radius <= A.LiftSize and now >= (F.Try[m] or 0) then table.insert(near, m) end
	end
	table.sort(near, function(a, b) return flat(a.Position - t.At).Magnitude < flat(b.Position - t.At).Magnitude end)
	local taken = {}
	for _, e in ipairs(F.List) do taken[e.I] = true end
	local models, times, places = {}, {}, {}
	for _, m in ipairs(near) do
		if #F.List >= A.Lift then break end
		F.Try[m] = now + P.Again
		local e = { M = m }
		local s = t:Take(m, "Beamed", P.Carry, { Over = true, Arc = A.High, To = function() return t:Ground(F.X, F.Z) end })
		if s > 0 then
			for i = 1, A.Lift do if not taken[i] then e.I = i taken[i] = true break end end
			e.Till = now + math.max(s - P.Fall, 0.05)
			table.insert(F.List, e)
			table.insert(models, m)
			table.insert(times, s)
			table.insert(places, e.I)
		end
	end
	if #models > 0 then t:Show("Lift", models, times, places) end
end

local function test(t, F)
	local A, P = t.A, t.A.Pilot
	F.Test += P.Each
	F.N += 1
	local list = t:Near(t.At + UP, P.Radius)
	for _, e in ipairs(F.List) do if e.M.Gone and e.M.Health > 0 then table.insert(list, e.M) end end
	local shot = t:Shot(F.Owed * P.TestShare)
	t:Share(list, shot.Left, { Shot = shot, From = t.At + UP * 20, Kind = F.N % 2 == 0 and "Zap" or nil })
	F.Owed -= shot.Total - shot.Left
	t:Done(shot)
	t:Show("Test", t.At, F.N)
end

-- where it comes down if you let go now, and where it stops: in front of the castle
function Pilot.Lands(t, F): (Vector3, Vector3)
	local x, z, x2, z2 = SaucerFlight.Lands(F, t.A.Pilot)
	local mid = ActAim.Clear(t, t:Ground(x, z), 3)
	local way = V3(x2 - x, 0, z2 - z)
	local len = way.Magnitude
	if len < 1 then return mid, mid end
	local wall = t:Bounce(mid + UP * 2, way, len, 3, true)
	if wall then len = flat(wall - mid).Magnitude end
	local stop = mid + way.Unit * len
	return mid, t:Ground(stop.X, stop.Z)
end

local function letGo(t, F, p, now)
	local P, C = t.A.Pilot, F.Cow
	F.Beam = nil
	t:Show("Ray", false)
	local cow = C.Mode == "Up"
	local n = #F.List
	if n == 0 and not cow then return end
	local mid, stop = Pilot.Lands(t, F)
	local way = stop - mid
	local side = flat(way).Magnitude > 1 and V3(-way.Z, 0, way.X).Unit or t.Front
	local load, models, places = F.List, {}, {}
	F.List = {}
	for i, e in ipairs(load) do -- (all along the way, left and right of it)
		local to = mid + way * (i / (n + 1)) + side * (i % 2 == 0 and P.Aside or -P.Aside)
		models[i], places[i] = e.M, t:Settle(e.M, t:Ground(to.X, to.Z)) or e.M.Ground
	end
	if cow then C.Mode, C.Since, C.X, C.Z = "Falls", now, stop.X, stop.Z end
	local shot = t:Shot(t:Budget(math.min(F.Owed, P.Most * t._rate)))
	F.Owed = 0
	F.Falls += 1
	t:Show("Drop", mid, P.Fall, cow, models, places, stop)
	t:Later(P.Fall, function()
		F.Falls -= 1
		local r = SaucerFlight.Wide(P, n, cow)
		local all = t:Seen()
		local best = SaucerFlight.Best(all, r, P)
		-- (those it falls on and slides through; the ones that fall hit their heads as well, but that is no art)
		local others = SaucerFlight.On(all, mid.X, mid.Z, stop.X, stop.Z, r)
		for _, e in ipairs(load) do t:Back(e.M) end
		local rows, left = {}, 0
		for i = 1, P.Rows do rows[i] = {} end
		for _, m in ipairs(t:Along(mid + UP, stop + UP, 2 * r)) do
			SaucerFlight.On({ m }, mid.X, mid.Z, stop.X, stop.Z, r + 2, function(_, k)
				table.insert(rows[math.min(math.floor(k * P.Rows) + 1, P.Rows)], m)
				left += 1
			end)
		end
		shot.Of = math.max(left * P.Counts, 1)
		for i, row in ipairs(rows) do
			t:Later(SaucerFlight.When((i - 1) / P.Rows, P), function()
				if #row > 0 then t:Share(row, math.min(shot.Left * #row / left, MOST * #row), { Shot = shot, From = mid:Lerp(stop, (i - 1) / P.Rows) + UP, Kind = "Drop" }) end
				left -= #row
				if i == P.Rows then
					F.Owed += shot.Left -- (nobody there: next time)
					t:Done(shot)
				end
			end)
		end
		if cow then t:Later(P.Slide, function() C.Mode, C.Since = "Grass", os.clock() end) end
		local much = math.min((n + (cow and P.Cow or 0)) / P.Load, 1)
		local well = best > 0 and math.clamp(others / (P.Good * math.min(best, P.Full)), 0, 1) ^ 1.2 * (0.4 + 0.6 * much) or 0
		if best > 0 and p.Playing then p:Score(well, P.Score * math.min(best / 6, 1)) end
		t:Show("Bomb", mid, stop, r, others, well, cow)
	end)
end

-- hung there too long: they slip out, and fly on like all the rest
local function slip(t, F, list)
	local P = t.A.Pilot
	local x, z = SaucerFlight.Lands(F, P) -- (only the cow slides)
	local models, places = {}, {}
	for i, e in ipairs(list) do
		local a, far = i * 2.4, 1.5 * math.sqrt(i)
		models[i] = e.M
		places[i] = t:Settle(e.M, t:Ground(x + math.cos(a) * far, z + math.sin(a) * far)) or e.M.Ground
	end
	t:Show("Slip", models, places, P.Fall)
	t:Later(P.Fall, function() for _, e in ipairs(list) do t:Back(e.M) end end)
end

-- she likes it up there: she comes trotting after the saucer
local function trots(t, F, now, dt)
	local P, C = t.A.Pilot, F.Cow
	if C.Mode ~= "Grass" or now - C.Since < P.Graze then return end
	local gone = flat(V3(C.X, 0, C.Z) - t.Foot).Magnitude > t.Range - P.CowNear -- (out where it can't fly)
	local dx, dz = (gone and t.Foot.X or F.X) - C.X, (gone and t.Foot.Z or F.Z) - C.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far <= P.CowNear then return end
	local at = ActAim.Clear(t, t:Ground(C.X + dx / far * P.Trot * dt, C.Z + dz / far * P.Trot * dt), 3)
	C.X, C.Z = at.X, at.Z
end

function Pilot.Press(t, p, now)
	local F = t.Fly
	if not F or F.Beam then return end
	F.Beam, F.Look, F.Test = now, 0, now + t.A.Up + 0.5 * t.A.Pilot.Each
	p:Score(p.Skill, 0) -- (nothing changes, but they are at it)
	t:Show("Ray", true)
end
function Pilot.Release(t, p, now)
	local F = t.Fly
	if F and F.Beam then letGo(t, F, p, now) end
end

function Pilot.Step(t, p, now, dt)
	local A, F = t.A, t.Fly
	local P = A.Pilot
	t.Idle = now + A.Stay
	F.Owed = math.min(F.Owed + dt * t._rate, A.Bank * t._rate)
	SaucerFlight.Fly(F, t.Foot.X + p.X, t.Foot.Z + p.Y, dt, P)
	t.At = t:Ground(F.X, F.Z)
	t:Aim(t.At)
	trots(t, F, now, dt)
	if now >= F.Tell then
		F.Tell = now + TELL
		t:Show("Track", t.At, V3(F.VX, 0, F.VZ), t:Ground(F.Cow.X, F.Cow.Z))
	end
	if F.Beam and now >= F.Beam + P.Open then
		if now >= F.Look then
			F.Look = now + LOOKS
			lift(t, F, now)
		end
		if now >= F.Test then test(t, F) end
	end
	local out
	for i = #F.List, 1, -1 do
		local e = F.List[i]
		if now >= e.Till or not e.M.Gone then
			table.remove(F.List, i)
			if e.M.Gone then
				out = out or {}
				table.insert(out, e)
			end
		end
	end
	if out then slip(t, F, out) end
end

-- it goes on by itself from where it is; what still hangs there comes down first
function Pilot.Rest(t, p)
	local F = t.Fly
	if not F then return end
	F.VX, F.VZ = 0, 0
	letGo(t, F, p, os.clock())
	t:Show("Leave")
	t.Spent = os.clock()
	t:Later(t.A.Pilot.Fall + 0.1, function() if t.Fly == F then t.Fly = nil end end)
end

---------------------------------------------------------------- always
function FlyingSaucer.Step(t, now)
	if t.At and now > t.Idle and not t.Fly then
		t:Show("Home", t.At, t.A.Out)
		t:Set("Away", false)
		t.At, t.There = nil, false -- (There: the last of them fell before it got to them)
	end
end

return FlyingSaucer
