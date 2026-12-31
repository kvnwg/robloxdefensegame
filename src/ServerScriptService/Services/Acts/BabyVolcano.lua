-- The Baby Volcano (Shared.Turrets.BabyVolcano): throws lumps of lava at the crowd (t:Blast where they land); each leaves a pool, and
-- every Tick all that stand in a pool share what the pools have to give. With every wave it stands it is angrier (t:Grow).
-- Shows: Burp(where each lump lands, seconds till they come out, seconds in the air, how wide the pools are, is it a tantrum).
--   Piloted: Pat(the air in it now, 0 to 1), and Burp as well.
--   State Angry = 0 to 1.
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local PilotMath = require(Util.PilotMath)
local PilotTricks = require(Util.PilotTricks)
local V3 = Vector3.new
local BabyVolcano = {}

local function anger(t)
	t.Angry = math.clamp((t.Waves - 1) / t.A.AngryAfter, 0, 1)
	t:Set("Angry", math.floor(t.Angry * 100 + 0.5) / 100)
	t:Grow(t.Angry)
end

function BabyVolcano.Start(t)
	t.Lava, t.Count, t.NextTick = {}, 0, 0
	anger(t)
end
function BabyVolcano.WaveStart(t) anger(t) end

-- n lumps: the first on the thickest of the crowd round m (or on `aim`), the others within `around` studs of it on monsters that no lump is
-- meant for yet. They share the shot; done(shot) when the last one is down. Each leaves a pool so wide.
local function burp(t, m, aim, n: number, around: number, wide: number, swell: number, big: boolean, shot, done)
	local A, points = t.A, {}
	local crowd, fly = t:Near(aim, around), swell + A.Fly
	local function free(p)
		for _, q in ipairs(points) do if V3(p.X - q.X, 0, p.Z - q.Z).Magnitude < wide * 1.3 then return false end end
		return true
	end
	for i = 1, n do
		local at
		if i == 1 then at = m and ActAim.Crowd(t, m, A.Splash, fly) or aim else
			for _ = 1, 8 do
				local o = crowd[t.Rng:NextInteger(1, math.max(#crowd, 1))]
				local p = o and ActAim.Lead(o, fly)
				if p and free(p) then at = p break end
			end
			if not at then
				local a, r = t.Rng:NextNumber() * 6.28, around * (0.45 + 0.55 * t.Rng:NextNumber())
				at = points[1] + V3(math.cos(a) * r, 0, math.sin(a) * r)
			end
		end
		points[i] = t:Ground(at.X, at.Z)
	end
	t:Show("Burp", points, swell, A.Fly, wide, big)
	for i, at in ipairs(points) do
		t:Later(fly + (i - 1) * 0.05, function()
			t:Blast(at, A.Splash, shot.Total / n, { Shot = shot, Kind = "Fire" })
			if i == n then
				if done then done(shot) end
				t:Done(shot)
			end
			table.insert(t.Lava, { At = at, R = wide, Ends = os.clock() + A.Stay })
			if #t.Lava > A.Pools then table.remove(t.Lava, 1) end
		end)
	end
end

function BabyVolcano.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 8)
	if not aim then return nil end
	t:Aim(aim)
	local big = t.Count % A.Tantrum == A.Tantrum - 1
	t.Count += 1
	local n = big and A.TantrumGlobs or A.Globs + math.floor(A.GlobsMore * t.Angry + 0.5)
	local wide = A.Pool + A.PoolMore * t.Angry
	burp(t, m, aim, n, A.Around, wide, A.Swell, big, t:Shot(t:Budget(A.Every) * A.Direct))
	return A.Every
end

function BabyVolcano.Step(t, now)
	local A = t.A
	if now < t.NextTick or #t.Lava == 0 then return end
	t.NextTick = now + A.Tick
	local list, seen = {}, {}
	for i = #t.Lava, 1, -1 do
		local pool = t.Lava[i]
		if now >= pool.Ends then table.remove(t.Lava, i) else
			for _, m in ipairs(t:Near(pool.At, pool.R)) do
				if not seen[m] and not m.Data.Flying then seen[m] = true table.insert(list, m) end
			end
		end
	end
	if #list == 0 then return end
	local C = t.Gas
	if C then -- (piloted: from what its burps have put aside for them)
		C.Pools.N, C.Pools.Hit = 0, {}
		t:Share(list, C.Pools.Left * A.Tick / A.Pilot.Burn, { Shot = C.Pools, Kind = "Fire", From = t.Lava[1].At })
	else
		t:Share(list, t:Budget(A.Tick) * (1 - A.Direct), { Kind = "Fire", From = t.Lava[1].At })
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
BabyVolcano.Pilot = Pilot

-- t.Gas = the air in its tummy (Util.PilotTricks) and Shot = what it has saved, Pools = what is there for the pools
function Pilot.Start(t)
	local C = PilotTricks.Gas(os.clock())
	C.Shot, C.Pools = t:Shot(0), t:Shot(0)
	t.Gas = C
end

local function move(from, to, seconds: number)
	seconds = math.min(seconds, from.Left)
	from.Left -= seconds
	to.Left += seconds
	to.Total += seconds
end

-- where its pilot points, no further than it can throw
local function ring(t, p)
	return t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
end

local function out(t, p, C, air: number)
	local A, P = t.A, t.A.Pilot
	local at, around = ring(t, p), PilotTricks.GasWide(air, P)
	local saved = C.Shot.Left * math.min(P.Least + (1 - P.Least) * air, 1)
	move(C.Shot, C.Pools, saved * (1 - A.Direct))
	local shot = t:Shot(0)
	move(C.Shot, shot, saved * A.Direct)
	-- the one nearest to the middle of the ring, for the first lump
	local m, near = nil, nil
	for _, o in ipairs(t:Near(at, math.max(around, A.Splash))) do
		local d = (o.Position.X - at.X) ^ 2 + (o.Position.Z - at.Z) ^ 2
		if d < (near or math.huge) then m, near = o, d end
	end
	local r = around + A.Splash
	local thick = t:Pick("Pack", r)
	local best = thick and #t:Near(thick.Position, r) or 0
	local n = P.Globs + math.floor(P.GlobsMore * air + 0.5)
	burp(t, m, at, n, around, A.Pool + A.PoolMore * t.Angry, P.Swell, air >= 1, shot, function()
		if t.Gas == C and best > 0 and air >= P.Hic then p:Score(shot.N / math.clamp(best, 1, P.Good) * (0.25 + 0.75 * air), P.Score) end
	end)
end

function Pilot.Press(t, p, now)
	local C = t.Gas
	if C and PilotTricks.Pat(C, now, t.A.Pilot) then t:Show("Pat", math.floor(C.Air * 100 + 0.5) / 100) end
end

function Pilot.Step(t, p, now, dt)
	local P, C = t.A.Pilot, t.Gas
	p.PaidAt = now
	if C.Shot.Left + C.Pools.Left < P.Most * t._rate then t:Feed(C.Shot, dt * t._rate) end
	local air = PilotTricks.GasStep(C, now, P, P.Stop + P.Late)
	if air then out(t, p, C, air) end
	-- (its lava goes up and comes down where the ring is, wherever it looks: its back is to its pilot)
	t:Aim(t.Foot + PilotMath.Dir(PilotMath.Yaw(V3(p.X, 0, p.Y)) + math.rad(P.Face)) * 20)
end

function Pilot.Rest(t)
	local C = t.Gas
	if not C then return end
	t.Gas = nil
	t:Done(C.Shot)
	t:Done(C.Pools)
end

return BabyVolcano
