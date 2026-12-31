-- Giant Bathtub (Shared.Turrets.GiantBathtub): blows bubbles all the time; every Act.FloodEvery seconds it tips over. The water goes over
-- the edge of the building and rolls out as a front that gets wider; whoever it reaches is hurt once, soaked and carried along as far
-- as his Grit lets him. Where the wave ends (or at a wall) the duck hops on by itself and squashes who is under it.
-- Shows: Bubbles(monsters or points, seconds they float); Pop(where, monsters hit); Tip(seconds until the water is down, corners of the wave's
--   way (Util.ActPath), seconds it rolls); Wash(the monsters it carries (at most 12)); Quack(from, to, seconds in the air); Squash(where, monsters hit).
local V3 = Vector3.new
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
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

local function tip(t, now, aim)
	local A = t.A
	local out = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	out = out.Magnitude > 0.5 and out.Unit or t.Front
	local from = t:Edge(out)
	local down = A.Tip + math.max(t.Foot.Y - from.Y, 0) / A.Drop
	local way = t:Path(from, out, A.Long, 2, 0)
	local far = ActPath.Length(way)
	-- it slows down evenly to half its speed over Long studs
	local time = far / A.Speed / (1 - 0.25 * far / A.Long)
	t.Next = now + A.FloodEvery
	t.Flood = { From = now + down, Way = way, Far = far, Time = time, Dir = out, Hit = {}, New = {}, Shot = t:Shot(t:Budget(A.FloodEvery) * A.FloodShare) }
	t:Show("Tip", down, way, time)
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
end

function GiantBathtub.Step(t, now)
	local w = t.Flood
	if not w or now < w.From then return end
	local A = t.A
	local k = math.min((now - w.From) / w.Time, 1)
	-- (s = v t - half of what it loses)
	local slow = 0.5 * w.Far / A.Long
	local s = w.Far * k * (1 - slow * k / 2) / (1 - slow / 2)
	local at = ActPath.At(w.Way, s)
	local wide = A.Wide[1] + (A.Wide[2] - A.Wide[1]) * s / A.Long
	local side = V3(-w.Dir.Z, 0, w.Dir.X) * (wide / 2 - 1)
	local hop = A.Duck.Share * w.Shot.Total
	for _, m in ipairs(t:Along(at - side + V3(0, 1, 0), at + side + V3(0, 1, 0), A.Deep)) do
		if not w.Hit[m] then
			w.Hit[m] = true
			local there = math.max(w.Shot.Left - A.Duck.Hops * hop, 0)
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
	if k >= 1 then
		t.Flood = nil
		duck(t, at, w.Dir, w.Shot, math.max(hop, w.Shot.Left / A.Duck.Hops))
	end
end

return GiantBathtub
