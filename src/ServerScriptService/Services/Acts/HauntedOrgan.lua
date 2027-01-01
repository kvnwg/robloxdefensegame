-- Haunted Organ (Shared.Turrets.HauntedOrgan): it plays its tunes note by note; a beat is the shorter the nearer the nearest monster is.
-- A note flies at somebody and glides on through everyone behind him, for as much of the purse as it is long. After the last
-- note the chorus: seven of them down a winding stave, through everyone on it, each once.
-- Shows: Note(which pipe, beats, seconds a beat lasts now, where it comes down, where its glide ends, seconds until it is down);
--   Chorus(the corners of the stave on the ground, seconds until they start, seconds they take); Hit(monsters it rode through (at most 12)).
-- Piloted (Act.Pilot): the lane is its keyboard, seven keys one behind the other, and it plays every key the pointer comes over. A good note lights a
-- pipe; with all seven lit a sweep over the whole keyboard is the chorus. State Air = how many are lit (none: nobody plays),
-- Span = how much longer the keyboard is than in the data (its range now). Shows: Strike(where the keyboard lies (radians), the pipes played since the
-- last one (below 0: nobody was on that key)), 7 a second at most.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local V3, rad = Vector3.new, math.rad
local UP = Vector3.yAxis
local CORNERS = 9
local HauntedOrgan = {}

function HauntedOrgan.Start(t)
	t.Tune, t.NoteAt, t.Chorus, t.Since = 1, 0, nil, os.clock()
end

local function flat(v) return V3(v.X, 0, v.Z) end

-- seconds a beat lasts, from the nearest one
local function beat(t)
	local A = t.A
	local near = A.Close[2]
	for _, m in ipairs(t:Seen()) do near = math.min(near, flat(m.Position - t.Pos).Magnitude) end
	local k = math.clamp((near - A.Close[1]) / (A.Close[2] - A.Close[1]), 0, 1)
	return A.Beat[1] + (A.Beat[2] - A.Beat[1]) * k
end

-- seven of them down the stave that way, for so many seconds of its DPS, after `wait` seconds
local function chorus(t, now, dir, seconds, wait)
	local A = t.A
	local line = t:Path(t:Edge(dir), dir, A.ChorusLong, 3, 0)
	local from, long = line[1], ActPath.Length(line)
	local side = V3(-dir.Z, 0, dir.X) * (t.Tune % 2 == 0 and 1 or -1)
	local way = {}
	for i = 0, CORNERS do
		local d = long * i / CORNERS
		local p = from + dir * d + side * (A.Sway * math.sin(d / A.Wave * 2 * math.pi) * math.min(d / 20, 1))
		way[i + 1] = t:Ground(p.X, p.Z)
	end
	local far = ActPath.Length(way)
	t.Chorus = { Way = way, Far = far, At = 0, From = now + wait, Shot = t:Shot(seconds), Hit = {}, New = {}, N = 0 }
	t:Show("Chorus", way, wait, far / A.ChorusSpeed)
end

function HauntedOrgan.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 9)
	if not aim then return nil end
	local tune = A.Tunes[t.Tune]
	t.NoteAt += 1
	local note = tune[t.NoteAt]
	if not note then
		local dir = flat(aim - t.Foot)
		chorus(t, now, dir.Magnitude > 0.5 and dir.Unit or t.Front, t:Budget(math.min(now - t.Since, A.Bank * 0.8) * t._rate) * A.ChorusShare, A.ChorusWait)
		t.Since = now
		t.Tune, t.NoteAt = t.Tune % #A.Tunes + 1, 0
		return A.Rest
	end
	-- the long notes go for the thick of it, the others for anybody
	local b = beat(t)
	if not t:Manned() then
		if note[2] <= 0.5 then
			local seen = t:Seen()
			m = seen[t.Rng:NextInteger(1, #seen)] or m
		end
		aim = m.Position
	end
	t:Aim(aim)
	local fly = math.clamp((aim - t.Pos).Magnitude / A.Speed, A.FlyMin, A.FlyMost)
	if m then aim = ActAim.Lead(m, fly) end
	local dir = flat(aim - t.Foot)
	dir = CFrame.Angles(0, rad(t.Rng:NextNumber(-24, 24)), 0) * (dir.Magnitude > 0.5 and dir.Unit or t.Front)
	local a, z = aim - dir * (A.Glide / 3), aim + dir * (A.Glide * 2 / 3)
	a, z = t:Ground(a.X, a.Z) + UP * 2, t:Ground(z.X, z.Z) + UP * 2
	local gap = note[2] * b
	t:Show("Note", note[1], note[2], b, a, z, fly)
	local shot = t:Shot(t:Budget(gap) * A.NoteShare)
	t:Later(fly + 0.1, function()
		t:Line(a, z, A.Wide, shot.Total, { Shot = shot, From = a })
		t:Done(shot)
	end)
	return gap
end

function HauntedOrgan.Step(t, now)
	local r = t.Chorus
	if not r or now < r.From then return end
	local A = t.A
	local s = math.min((now - r.From) * A.ChorusSpeed, r.Far)
	local p, q = ActPath.At(r.Way, r.At), ActPath.At(r.Way, s)
	r.At = s
	for _, m in ipairs(t:Along(p + UP * 2, q + UP * 2, A.ChorusWide)) do
		if not r.Hit[m] then
			r.Hit[m] = true
			r.N += 1
			t:Hurt(m, r.Shot.Total / (m.Data.IsBoss and 3 or A.Full * 0.6), { Shot = r.Shot, From = p })
			if #r.New < 12 then table.insert(r.New, m.Model) end
		end
	end
	if #r.New > 0 and (now >= (r.Tell or 0) or s >= r.Far) then
		r.Tell = now + 0.25 -- (at its quickest the next tune plays already: together never more than a turret may send)
		t:Show("Hit", r.New)
		r.New = {}
	end
	if s >= r.Far then
		t:Done(r.Shot)
		t.Chorus = nil
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
HauntedOrgan.Pilot = Pilot

-- t.Desk = { At = the key the hands are on (1 = the nearest), Played = { [key] = when }, Air = pipes lit, Dir, Row, RowAt = so many keys in one go, that way,
--   since when, Saved = seconds for the chorus, Ride = the chorus that is out, New, Tell = played and not told yet, On, Look = how
--   many there are on each key, looked up now and then }
function Pilot.Start(t, p)
	t.Desk = { At = nil, Played = {}, Air = 0, Dir = 0, Row = 0, RowAt = 0, Saved = 0, New = {}, Tell = 0, On = {}, Look = 0 }
	p:Due(t)
	t:Set("Air", 0)
end

local function slope(pair, i: number): number return pair[1] + (pair[2] - pair[1]) * (i - 1) / 6 end

local function there(t, list, yaw: number, i: number)
	local P, k = t.A.Pilot, t.Range / t.A.Range
	return PilotMoves.OnSlab(list, t.Foot.X, t.Foot.Z, yaw, P.Edges[i] * k, P.Edges[i + 1] * k, slope(P.Half, i))
end

-- the most there are on any key that has rested, with the keyboard lying where they are thickest (looked up now and then)
local function most(t, L, now: number): number
	if now >= L.Look then
		L.Look = now + 0.4
		local list, far = t:Seen(), {}
		for _, m in ipairs(list) do if flat(m.Position - t.Foot).Magnitude > 12 then table.insert(far, m) end end -- (whoever stands at its feet is in front of it any way it lies)
		local x, z = PilotMoves.Thickest(far, t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, 9)
		for i = 1, 7 do L.On[i] = x and #there(t, list, PilotMath.Yaw(V3(x, 0, z)), i) or 0 end
	end
	local n = 1
	for i = 1, 7 do if now - (L.Played[i] or -9) >= t.A.Pilot.Fresh then n = math.max(n, L.On[i]) end end
	return math.min(n, t.A.Pilot.Most)
end

local function play(t, p, L, i: number, yaw: number, now: number)
	local P = t.A.Pilot
	local fresh, best = now - (L.Played[i] or -9) >= P.Fresh, most(t, L, now)
	L.Played[i] = now
	local sour = #there(t, t:Seen(), yaw, i) == 0
	table.insert(L.New, sour and i - 8 or 8 - i)
	if sour then return p:Score(0, P.Score.Sour) end
	t:Later(slope(P.Rise, i), function()
		local list = there(t, t:Seen(), yaw, i)
		if #list == 0 or t.Desk ~= L then return end
		local due = p:Due(t)
		L.Saved = math.min(L.Saved + due * P.Save, t.A.Bank * 0.8)
		t:Share(list, due * (1 - P.Save))
		if fresh then p:Score(math.min(#list / best, 1) ^ 2, P.Score.Key) end
		if fresh and #list >= math.min(P.Enough, math.ceil(best / 2)) and L.Air < P.Pipes and not t.Chorus then
			L.Air += 1
			t:Set("Air", L.Air)
		end
	end)
end

local function run(t, p, L, now: number)
	local P = t.A.Pilot
	local far = math.sqrt(p.X * p.X + p.Y * p.Y)
	if far < 2 then return end
	local dir = V3(p.X, 0, p.Y) / far
	local yaw = PilotMath.Yaw(dir)
	t:Aim(t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y))
	local i = PilotMoves.Key(P.Edges, far * t.A.Range / t.Range)
	if L.At == i then
		if now - L.Played[i] >= slope(P.Again, i) then play(t, p, L, i, yaw, now) end
		return
	end
	-- every key on the way there
	local was = L.At or i
	local step = i > was and 1 or i < was and -1 or 0
	L.At = i
	if step == 0 then return play(t, p, L, i, yaw, now) end
	if step ~= L.Dir or now - L.RowAt > P.Sweep then L.Dir, L.Row, L.RowAt = step, 1, now end
	for j = was + step, i, step do
		play(t, p, L, j, yaw, now)
		L.Row += 1
	end
	if L.Row >= P.Long and L.Air >= P.Pipes and not t.Chorus then
		chorus(t, now, dir, L.Saved, P.Wait)
		L.Air, L.Saved, L.Row, L.Ride = 0, 0, 1, t.Chorus
		t:Set("Air", 0)
	end
end

function Pilot.Step(t, p, now)
	local P, L = t.A.Pilot, t.Desk
	if L.Ride and not t.Chorus then
		p:Score(math.min(L.Ride.N / math.clamp(#t:Seen() * 0.5, 1, P.Most * 2), 1), P.Score.Chorus)
		L.Ride = nil
	end
	run(t, p, L, now)
	t:Set("Span", math.floor(t.Range / t.A.Range * 50 + 0.5) / 50)
	if #L.New > 0 and now >= L.Tell then
		L.Tell = now + 0.15
		t:Show("Strike", math.floor(PilotMath.Yaw(V3(p.X, 0, p.Y)) * 100 + 0.5) / 100, L.New)
		L.New = {}
	end
end

function Pilot.Rest(t)
	t.Desk = nil
	t.Since, t.NoteAt = os.clock(), 0
	t:Set("Air", nil)
end

return HauntedOrgan
