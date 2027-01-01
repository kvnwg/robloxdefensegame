-- Giant Bathtub (Shared.Turrets.GiantBathtub): blows bubbles all the time; every Act.FloodEvery seconds it tips over. The water goes over
-- the edge of the building and rolls out as a front that gets wider; whoever it reaches is hurt once, soaked and carried along as far
-- as his Grit lets him. Where the wave ends (or at a wall) the duck hops on by itself and squashes who is under it.
-- Shows: Bubbles(monsters or points, seconds they float); Pop(where, monsters hit); Tip(seconds until the water is down, corners of the wave's
--   way (Util.ActPath), seconds it rolls); Wash(the monsters it carries (at most 12)); Quack(from, to, seconds in the air); Squash(where, monsters hit).
-- Piloted (Act.Pilot): one wave after another, whenever the pilot tips it, and they ride it: state Slide (-1 to 1: where on the crest the duck is);
-- shows Hop(seconds in the air), Stomp(where, monsters hit); the last jump is Quack and Squash as below. Tip's 4th: they ride this one; Board: and this one, from here on.
local V3 = Vector3.new
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local GiantBathtub = {}

function GiantBathtub.Start(t)
	t.Next, t.Flood = os.clock() + 1.5, nil
end
function GiantBathtub.WaveStart(t)
	t.Next = os.clock() + 1.5
end

local function bubbles(t, m, aim)
	local A = t.A
	local B = A.Bubbles
	local prey = t:Near(aim, m and 16 or B.Radius)
	t.Rng:Shuffle(prey)
	local at, list = {}, {}
	for i = 1, B.Count do
		local o = prey[(i - 1) % math.max(#prey, 1) + 1]
		at[i] = o and i <= math.max(#prey, 1) and ActAim.Lead(o, B.Fly) or aim + V3((i - 2) * 3, 0, 0)
		at[i] = V3(at[i].X, o and at[i].Y or aim.Y, at[i].Z)
		list[i] = at[i]
	end
	t:Show("Bubbles", list, B.Fly)
	local shot = t:Shot(t:Budget(A.Every) * A.BubbleShare)
	t:Later(B.Fly, function()
		for i = 1, B.Count do
			t:Show("Pop", at[i], (t:Blast(at[i], B.Radius, shot.Total / B.Count, { Shot = shot, Kind = "Water" })))
		end
		t:Done(shot)
	end)
end

local function tip(t, now, aim, p)
	local A, P = t.A, p and t.A.Pilot
	local out = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	out = out.Magnitude > 0.5 and out.Unit or t.Front
	local from = t:Edge(out)
	local down = (P and P.Tip or A.Tip) + math.max(t.Foot.Y - from.Y, 0) / A.Drop
	local way = t:Path(from, out, A.Long, 2, 0)
	local far = ActPath.Length(way)
	-- it slows down evenly to half its speed over Long studs
	local time = far / A.Speed / (1 - 0.25 * far / A.Long)
	t.Next = now + A.FloodEvery
	local shot = t:Shot(P and t:Budget(p:Due(t)) or t:Budget(A.FloodEvery * t._rate) * A.FloodShare) -- (its pause stays as long when it shoots faster)
	-- (Keep: of the shot, for the duck's jumps)
	t.Flood = { From = now + down, Way = way, Far = far, Time = time, Dir = out, Hit = {}, New = {}, Shot = shot, Ride = P, Pilot = p, X = 0,
		Jump = (P and P.HopShare / P.Hops or A.Duck.Share) * shot.Total, Keep = (P and P.HopShare or A.Duck.Hops * A.Duck.Share) * shot.Total, N = 0 }
	t:Show("Tip", down, way, time, P ~= nil)
end

function GiantBathtub.Act(t, now)
	local m, aim = t:Pick("Pack", 12)
	if not aim then return nil end
	if not t.Flood then t:Aim(aim) end
	if now >= t.Next and not t.Flood then tip(t, now, aim) else bubbles(t, m, aim) end
	return t.A.Every
end

-- the duck goes on where the water stops
local function duck(t, at, dir, shot, spend)
	local D = t.A.Duck
	for i = 1, D.Hops do
		local to = t:Ground(at.X + dir.X * D.Far, at.Z + dir.Z * D.Far)
		if t:Bounce(at + V3(0, 2, 0), dir, D.Far, 2) then to = at end -- (a wall: on the spot)
		local from = at
		t:Later((i - 1) * D.Seconds, function() t:Show("Quack", from, to, D.Seconds) end)
		t:Later(i * D.Seconds, function()
			t:Show("Squash", to, (t:Blast(to + V3(0, 1, 0), D.Radius, spend, { Shot = shot, From = to })))
			if i == D.Hops then t:Done(shot) end
		end)
		at = to
	end
	t.Ready = os.clock() + D.Hops * D.Seconds + 0.5
end

---------------------------------------------------------------- the pilot's duck
-- how many a jump onto `at` hits
local function under(t, at, r: number): number return #t:Near(at + V3(0, 1, 0), r) end

-- it comes down in front of the wave: on their heads, or plop
local function stomp(t, w, at, wide, now)
	local P = w.Ride
	w.Hop = nil
	local side = V3(-w.Dir.Z, 0, w.Dir.X)
	local function place(x) return at + side * PilotMoves.Crest(x, wide) + w.Dir * P.Ahead end
	local on = place(w.X)
	on = t:Ground(on.X, on.Z)
	local best = under(t, on, P.Radius)
	for x = -1, 1, 0.5 do best = math.max(best, under(t, place(x), P.Radius)) end
	local spend = math.min(w.Jump, w.Keep, w.Shot.Left)
	local n = t:Blast(on + V3(0, 1, 0), P.Radius, spend, { Shot = w.Shot, From = on })
	t:Show("Stomp", on, n)
	if n > 0 then
		w.N += 1
		w.Keep -= spend
	else
		w.Dry = now + P.Plop
	end
	if w.Pilot and best > 0 then w.Pilot:Score((n / best - P.Poor) / (P.Fits - P.Poor), P.Score.Hop) end
end

-- the last one: out of the wave into the thick of them
local function dive(t, w, at, wide, now)
	local P = w.Ride
	local V = P.Dive
	local from = at + V3(-w.Dir.Z, 0, w.Dir.X) * PilotMoves.Crest(w.X, wide)
	local points = {}
	local prey = t:Near(from, V.Reach + 2)
	if #prey == 0 then prey = t:Near(from, V.Far) end -- (nobody there: back over the wave, onto somebody)
	for _, m in ipairs(prey) do table.insert(points, m.Position) end
	local best = PilotMoves.Spots(points, V.Radius * 0.8, 1)[1]
	local to = best and V3(best.X, 0, best.Z) or from + w.Dir * 7
	to = t:Ground(to.X, to.Z)
	if w.Pilot then w.Pilot:Score(w.N / (P.Hops - 1), P.Score.Ride) end
	t:Show("Quack", from, to, V.Seconds, V.High)
	t.Ready = now + V.Seconds + P.Home
	t:Later(V.Seconds, function()
		t:Show("Squash", to, (t:Blast(to + V3(0, 1, 0), V.Radius, w.Shot.Left, { Shot = w.Shot, From = to })), V.Radius)
		t:Done(w.Shot)
	end)
end

local Pilot = {}
GiantBathtub.Pilot = Pilot

function Pilot.Start(t, p)
	t.Ready, t.Wants = t.Ready or 0, nil
	local w = t.Flood
	if w then -- (one is rolling: they are on it)
		w.Ride, w.Pilot, w.X = t.A.Pilot, p, 0
		w.Jump = w.Keep / t.A.Pilot.Hops
		t:Show("Board")
	end
end
function Pilot.Rest(t)
	if t.Flood then t.Flood.Pilot = nil end -- (it rides on without them)
	t.Next = math.max(t.Next, os.clock() + 1.5)
	t:Set("Slide", nil)
end
function Pilot.Press(t, p, now)
	local w = t.Flood
	if not w then
		t.Wants = now -- (a moment too early: as soon as the duck is back)
	elseif w.Pilot and not w.Hop and now >= w.From - 0.1 and now >= (w.Dry or 0) - 0.1 then
		w.Hop = now + w.Ride.Air
		t:Show("Hop", w.Ride.Air)
	end
end
function Pilot.Step(t, p, now, dt)
	local P, w = t.A.Pilot, t.Flood
	local look = PilotMath.Dir(p.X)
	if not w then
		t:Aim(t.Foot + look * 20)
		if t.Wants and now - t.Wants > 0.6 then t.Wants = nil end
		if t.Wants and now >= t.Ready then
			t.Wants = nil
			tip(t, now, t.Foot + look * 20, p)
		end
	elseif w.Pilot then
		w.X = PilotMoves.Slide(w.X, look, w.Dir, P, dt)
		t:Set("Slide", math.round(w.X * 10) / 10)
	end
end

function GiantBathtub.Step(t, now)
	local w = t.Flood
	if not w or now < w.From then return end
	local A = t.A
	local k = math.min((now - w.From) / w.Time, 1)
	local s, wide = PilotMoves.Wave(A, w.Far, k)
	local at = ActPath.At(w.Way, s)
	local side = V3(-w.Dir.Z, 0, w.Dir.X) * (wide / 2 - 1)
	for _, m in ipairs(t:Along(at - side + V3(0, 1, 0), at + side + V3(0, 1, 0), A.Deep)) do
		if not w.Hit[m] then
			w.Hit[m] = true
			local there = math.max(w.Shot.Left - w.Keep, 0)
			t:Hurt(m, m.Data.IsBoss and there or math.min(w.Shot.Total / A.Full * 1.9, there), { Shot = w.Shot, From = at - w.Dir * 4, Kind = "Water" })
			t:Soak(m, A.Soak)
			if t:Move(m, m.Ground + w.Dir * A.Push, 0, A.Push / A.Speed * 1.5) > 0 then table.insert(w.New, m.Model) end
		end
	end
	if #w.New > 0 and now >= (w.Tell or 0) then
		w.Tell = now + 0.15
		t:Show("Wash", w.New)
		w.New = {}
	end
	if w.Hop and now >= w.Hop then stomp(t, w, at, wide, now) end
	if k >= 1 then
		t.Flood = nil
		if w.Ride then dive(t, w, at, wide, now) else duck(t, at, w.Dir, w.Shot, math.max(w.Jump, w.Shot.Left / A.Duck.Hops)) end
	end
end

return GiantBathtub
