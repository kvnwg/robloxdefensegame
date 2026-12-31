-- The Giant Cat (Shared.Turrets.GiantCat): Swats swats with a huge paw at the thickest crowd, then Naps lazy ones in its sleep, then it
-- jumps down onto the crowd with what it has saved: a slam, and Purrs smaller hits on whoever is still under it.
-- Shows: Swat(where, seconds till it hits, is it asleep, which paw (1 or -1)); Jump(where to, seconds: wiggling, in the air, lying
--   there, going home). State Asleep.
-- Piloted (Act.Pilot): the pointer is the dot of a laser, and she is down in the lane, after it (Util.PilotTricks has how she runs): whoever is in
-- front of her is swatted, and when the dot stands still she jumps on it. A part of the DPS is in the swats, the rest is saved for the jump.
-- Shows: Out(where she lands, yaw, seconds); Track(where she is, the dot) every Tell seconds while she runs; Bat(where, which paw);
--   Pounce(from, to, seconds: wiggling, in the air; studs wide; how she lies there: yaw); Home(seconds).
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local PilotMath = require(Shared.Util.PilotMath)
local PilotTricks = require(Shared.Util.PilotTricks)
local V3 = Vector3.new
local GiantCat = {}

function GiantCat.Start(t) t.Beat, t.Side = 0, 1 end

local function swat(t, asleep)
	local A = t.A
	local r = asleep and A.Limp or A.Paw
	local m, aim = t:Pick("Pack", r)
	if not aim then return nil end
	t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, r, A.Wind) end
	local at = t:Ground(aim.X, aim.Z)
	t.Side = -t.Side
	t:Set("Asleep", asleep or nil)
	t:Show("Swat", at, A.Wind, asleep, t.Side)
	local spend = t:Budget(asleep and A.NapFor or A.SwatFor)
	t:Later(A.Wind, function() t:Blast(at, r, spend, { Kind = "Swat" }) end)
	return asleep and A.Nap or A.Every
end

local function jump(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Land)
	if not aim then return nil end
	if m then aim = ActAim.Crowd(t, m, A.Land, A.Wiggle + A.Air) end
	local way = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	if way.Magnitude > A.Leap then way = way.Unit * A.Leap end
	local to = t:Ground(t.Foot.X + way.X, t.Foot.Z + way.Z)
	t:Aim(to)
	t:Set("Asleep", nil)
	t:Show("Jump", to, A.Wiggle, A.Air, A.Lie, A.Home)
	local all = A.Wiggle + A.Air + A.Lie + A.Home
	t:Later(A.Wiggle + A.Air, function()
		local shot = t:Shot(t:Budget(all))
		t:Blast(to, A.Land, shot.Total * A.Slam, { Shot = shot, Kind = "Flop" })
		for i = 1, A.Purrs do
			t:Later(A.Lie * i / (A.Purrs + 1), function()
				t:Blast(to, A.Land * 0.8, shot.Left / (A.Purrs - i + 1), { Shot = shot, Kind = "Flop" })
				if i == A.Purrs then t:Done(shot) end
			end)
		end
	end)
	return all + 0.1
end

function GiantCat.Act(t, now)
	local A = t.A
	if now < (t.HomeAt or 0) then return 0.2 end -- (she is still on her way back to her cushion)
	local beat = t.Beat % (A.Swats + A.Naps + 1)
	local wait
	if beat < A.Swats then wait = swat(t, false) elseif beat < A.Swats + A.Naps then wait = swat(t, true) else wait = jump(t) end
	if wait then t.Beat += 1 end
	return wait
end

---------------------------------------------------------------- piloted
local Pilot = {}
GiantCat.Pilot = Pilot

-- t.Cat = where she is and what she does (Util.PilotTricks) and Shot = what she has saved, Paw = the next swat, Side, Tell, Purr
function Pilot.Start(t, p)
	local P, now = t.A.Pilot, os.clock()
	local d = V3(p.X, 0, p.Y)
	local dir = d.Magnitude > 1 and d.Unit or t.Front
	local at = ActAim.Clear(t, t:Edge(dir) + dir * P.Body, P.Body + 0.1)
	local C = PilotTricks.Cat(at.X - t.Foot.X, at.Z - t.Foot.Z, PilotMath.Yaw(dir), now, now + P.Down)
	C.Shot, C.Paw, C.Side, C.Tell, C.Purr = t:Shot(0), 0, 1, 0, 0
	t.Cat, t.HomeAt = C, nil
	t:Set("Asleep", nil)
	t:Show("Out", at, C.Yaw, P.Down)
end

local function spend(t, C, at, r, seconds)
	C.Shot.N, C.Shot.Hit = 0, {}
	return (t:Blast(at, r, math.min(seconds, C.Shot.Left), { Shot = C.Shot, Kind = "Swat" }))
end

local function land(t, p, C, at)
	local P = t.A.Pilot
	local r = PilotTricks.CatWide(C, P)
	local m = t:Pick("Pack", r)
	local best = m and #t:Near(m.Position, r) or 0
	local n = spend(t, C, at, r, C.Shot.Left)
	if best > 0 then p:Score(n / math.clamp(best, 1, P.Good) * (0.45 + 0.55 * C.Force), P.Score) end
end

function Pilot.Step(t, p, now, dt)
	local P, C, foot = t.A.Pilot, t.Cat, t.Foot
	p.PaidAt = now
	local full = C.Shot.Left >= P.Most * t._rate
	if not full then t:Feed(C.Shot, dt * t._rate) end
	local y = t.Below.Y + 1
	local new = PilotTricks.CatStep(C, p.X, p.Y, now, dt, P, function(x, z, dx, dz, max)
		local at, n = t:Bounce(V3(foot.X + x, y, foot.Z + z), V3(dx, 0, dz), max, P.Body, true)
		if not at then return nil end
		return math.sqrt((at.X - foot.X - x) ^ 2 + (at.Z - foot.Z - z) ^ 2), n.X, n.Z
	end)
	local at = t:Ground(foot.X + C.X, foot.Z + C.Z)
	if C.Do == "Run" then
		if now >= C.Paw then
			local dir = PilotMath.Dir(C.Yaw)
			local hit = at + dir * P.Ahead
			if #t:Near(hit, P.Reach) > 0 then
				local since = math.min(now - C.Paw + P.Paws, 1)
				C.Paw, C.Side = now + P.Paws, -C.Side
				-- (nothing more goes into what she has saved: then all of it is in her paws)
				local n = spend(t, C, hit, P.Reach, since * t._rate * (full and 1 or P.Swats))
				p:Score(math.min(n / 3, 1), P.SwatScore)
				t:Show("Bat", hit, C.Side)
			end
		end
		if now >= C.Tell then
			C.Tell = now + P.Tell
			t:Show("Track", at, t:Ground(foot.X + p.X, foot.Z + p.Y))
		end
	elseif new == "Wiggle" then
		t:Show("Pounce", at, t:Ground(foot.X + C.ToX, foot.Z + C.ToZ), P.Wiggle, C.Fly, PilotTricks.CatWide(C, P), C.ToYaw)
	elseif new == "Lie" then
		C.Purr = now + P.Purr
		land(t, p, C, at)
	elseif C.Do == "Lie" and now >= C.Purr then
		C.Purr = now + P.Purr
		spend(t, C, at, P.Land, C.Shot.Left)
	end
	t:Aim(t:Ground(foot.X + p.X, foot.Z + p.Y))
end

function Pilot.Rest(t)
	local C, P = t.Cat, t.A.Pilot
	if not C then return end
	t:Done(C.Shot)
	t.Cat, t.HomeAt = nil, os.clock() + P.Home
	t:Show("Home", P.Home)
end

return GiantCat
