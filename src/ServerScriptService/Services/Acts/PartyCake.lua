-- The Party Cake (Shared.Turrets.PartyCake): as many candles as waves it has stood (t.Waves, at most Candles). They go off one after the
-- other, a handful at a time looks for monsters, each for one of its own while there are enough, follows it and bursts there (t:Blast).
-- More candles: more, smaller bangs, and more of them in all (t:Grow).
-- Shows: Fire(number of the first candle, who each one is after (one after the other), where that is now, seconds till that first one
--   goes, seconds between two, seconds in the air, how wide a bang is). State Candles = how many it has.
--   Piloted: Hats(number of the first one, the monsters that get one each), Hats() = they all fall off; Party(...) = as Fire, and each takes the hat
--   it lands on along.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local HatLine = require(RS.Shared.Util.HatLine)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local V3 = Vector3.new
local PartyCake = {}

local function count(t)
	t.N = math.clamp(t.Waves, 1, t.A.Candles)
	t:Set("Candles", t.N)
	t:Grow((t.N - 1) / (t.A.Candles - 1))
end
PartyCake.Start = count
PartyCake.WaveStart = count

local function where(t, m)
	return m.Data.Flying and m.Position or t:Ground(m.Position.X, m.Position.Z)
end

-- candles first to last look for somebody and go
local function light(t, first, last, volley)
	local A = t.A
	local _, aim = t:Pick("Pack", volley.Wide)
	if not aim then return end -- (nobody there any more: they stay on the cake)
	t:Aim(aim)
	-- first the one in the thickest crowd, then everybody it can reach, those no rocket has been after yet before the others
	local list = t:Manned() and t:Near(aim, A.Around) or t:Seen()
	for i = #list, 2, -1 do
		local j = t.Rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	table.sort(list, function(a, b) return (volley.Had[a] or 0) < (volley.Had[b] or 0) end)
	local thick = ActAim.Grab(t, aim, volley.Wide)
	if thick and first == 1 then table.insert(list, 1, thick) end
	local mobs, points = {}, {}
	for i = first, last do
		local k = i - first
		local m = #list > 0 and list[k % #list + 1] or nil
		if m then volley.Had[m] = (volley.Had[m] or 0) + 1 end
		local at = m and where(t, m) or t:Ground(aim.X, aim.Z)
		mobs[k + 1], points[k + 1] = m or false, at
		t:Later(A.Lead + k * A.Gap + A.Fly, function()
			t:Blast(m and where(t, m) or at, volley.Wide, volley.Shot.Total / volley.N, { Shot = volley.Shot, Kind = "Fire" })
		end)
	end
	t:Show("Fire", first, mobs, points, A.Lead, A.Gap, A.Fly, volley.Wide)
end

function PartyCake.Act(t)
	local A, n = t.A, t.N
	if not t:Pick("Pack", 8) and not t:Manned() then return nil end
	local every = A.Every + A.EveryMore * (n - 1)
	local volley = { N = n, Had = {}, Wide = A.Blast[1] + (A.Blast[2] - A.Blast[1]) * (n - 1) / (A.Candles - 1), Shot = t:Shot(t:Budget(every)) }
	for first = 1, n, A.Handful do
		local last = math.min(first + A.Handful - 1, n)
		if first == 1 then light(t, first, last, volley) else
			t:Later((first - 1) * A.Gap, function() light(t, first, last, volley) end)
		end
	end
	t:Later(A.Lead + n * A.Gap + A.Fly, function() t:Done(volley.Shot) end)
	return every
end

---------------------------------------------------------------- piloted
-- You carry a stack of party hats over the lane, one for every rocket. Whoever you sweep over while you hold gets one. Let go, and each hat gets its
-- candle.
local Pilot = {}
PartyCake.Pilot = Pilot
local TELL = 0.12 -- seconds: hats go out to the others at most so often

local function stack(t, now)
	local C = t.Party
	C.L, C.Open, C.Down, C.Told = HatLine.New(HatLine.Stack(t.N, t.A.Pilot, t.A.Candles)), now, false, 0
end

-- t.Party = { X, Z = your hand (studs from the foot), Shot = what it has saved, L = the stack (Util.HatLine), Open = when it is there, Down = you are
--   sweeping, Told = hats the others know of, Tell = when they hear of the next }
function Pilot.Start(t, p)
	t.Party = { X = p.X, Z = p.Y, Shot = t:Shot(0), Tell = 0 }
	stack(t, os.clock())
end

local function tell(t, now)
	local C = t.Party
	local list = C.L.Given
	while C.Told < #list do
		local mobs = table.move(list, C.Told + 1, math.min(C.Told + 12, #list), 1, {})
		t:Show("Hats", C.Told + 1, mobs)
		C.Told += #mobs
	end
	C.Tell = now + TELL
end

-- a rocket for every hat
local function launch(t, p, now)
	local A, P, C = t.A, t.A.Pilot, t.Party
	while HatLine.Take(C.L, now, P.Every, true) do end
	tell(t, now)
	local given = C.L.Given
	local n = #given
	local shot = C.Shot
	local wide = A.Blast[1] + (A.Blast[2] - A.Blast[1]) * (t.N - 1) / (A.Candles - 1)
	-- how good: how many hats you gave away, next to how many there were heads for
	local heads = 0
	for _, m in ipairs(t:Seen()) do heads += math.max(HatLine.Most(m.Data.IsBoss, m.Elite ~= nil, P), C.L.On[m] or 0) end
	if heads > 0 then p:Score((n / math.max(math.min(C.L.N, heads), n, 1)) ^ P.Strict, P.Score * math.min(heads / 6, 1)) end
	if n > 0 then
		C.Shot = t:Shot(0)
		shot.Of = heads
		for i, m in ipairs(given) do
			local at = where(t, m)
			t:Later(P.Lead + (i - 1) * P.Gap + P.Fly, function()
				if m.Health > 0 then at = where(t, m) end
				t:Blast(at, wide, shot.Total / n, { Shot = shot, Kind = "Fire" })
			end)
		end
		for first = 1, n, 12 do
			local mobs = table.move(given, first, math.min(first + 11, n), 1, {})
			local points = {}
			for i, m in ipairs(mobs) do points[i] = where(t, m) end
			t:Show("Party", first, mobs, points, P.Lead + (first - 1) * P.Gap, P.Gap, P.Fly, wide)
		end
		t:Later(P.Lead + n * P.Gap + P.Fly, function() t:Done(shot) end)
	end
	stack(t, now + (n > 0 and P.Again or 0))
end

function Pilot.Press(t, _, now)
	t.Party.Down = true
end

function Pilot.Release(t, p, now)
	if t.Party.Down then launch(t, p, now) end
end

function Pilot.Step(t, p, now, dt)
	local P, C = t.A.Pilot, t.Party
	p.PaidAt = now
	if C.Shot.Left < P.Most * t._rate then t:Feed(C.Shot, dt * t._rate * P.Fill) end
	local ax, az, foot, L = C.X, C.Z, t.Foot, C.L
	PilotMoves.Follow(C, p.X, p.Y, dt, P.Hand, P.Soft)
	t:Aim(t:Ground(foot.X + C.X, foot.Z + C.Z))
	if not C.Down or now < C.Open then return end
	for _, m in ipairs(t:Seen()) do
		HatLine.Sweep(L, m, m.Position.X - foot.X, m.Position.Z - foot.Z, m.Radius or 1, HatLine.Most(m.Data.IsBoss, m.Elite ~= nil, P), ax, az, C.X, C.Z, P.Touch)
	end
	HatLine.Take(L, now, P.Every)
	if #L.Given > C.Told and now >= C.Tell then tell(t, now) end
	-- (nobody waits for ever with a hat on: they go by themselves. The pilot's own screen lets go a moment before that)
	if L.First and now > L.First + P.Burn + 0.3 then launch(t, p, now) end
end

function Pilot.Rest(t)
	local C = t.Party
	if not C then return end
	t.Party = nil
	t:Done(C.Shot)
	if C.Told > 0 then t:Show("Hats") end
end

return PartyCake
