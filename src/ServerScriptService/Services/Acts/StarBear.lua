-- Star Bear (Shared.Turrets.StarBear): Act.Volleys times a handful of shooting stars while the bear is drawn, then it comes down on the thickest
-- crowd and walks: a step every StepTime seconds towards where most of them are, and close to the castle along it, to and fro (all
-- of it in view from the wall, and its nose not in the castle). Every PoundEvery-th beat it stands up and comes down with
-- both paws. After Rounds of that (one, when another big show waits for the lane: Services.ActTurns) it goes up again and is drawn anew.
-- It moves nobody (no Grit).
-- Shows: Draw(which way from the turret, seconds); Stars(where they come down, seconds); Come(where, which way it looks, seconds);
--   Walk(from, to, which way, which front paw (1 right, -1 left), seconds); Pound(where, which way, seconds up, how wide); Gone(where); Home().
-- Piloted (Pilot, below; docs/design-review/piloting): somebody turns the sky until its stars sit on the drawing of a bear (Util.StarTurn), and presses.
--   Sky(which way from the turret, its number, the right side (degrees right, up), good ones in a row, where a bear would land); Turn(how it is turned, where a bear
--   would land); Bear(where, which way it looks, how big, how well drawn, is it the Great Bear, which joke (0: none)); Landed(where, how many, how big, how well, great?);
--   Gone(where); Dawn().
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local PilotMoves = require(Util.PilotMoves)
local StarTurn = require(Util.StarTurn)
local ActTurns = require(script.Parent.Parent.ActTurns)
local V3 = Vector3.new
local UP = Vector3.yAxis
local StarBear = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function StarBear.Start(t)
	t.Volley, t.Beats, t.Side, t.Paw, t.Idle = 0, 0, 1, 1, 0
	t.Spent, t.Pounded = os.clock(), os.clock()
end

local function pay(t, now, share)
	local shot = t:Shot(t:Budget(math.min(now - t.Spent, t.A.Bank) * t._rate) * share)
	t.Spent = now
	return shot
end


---------------------------------------------------------------- while it is drawn
local function stars(t, now, m, aim)
	local A = t.A
	local list = t:Seen()
	local points = {}
	for i = 1, A.Stars do
		local p
		if t:Manned() or #list == 0 then
			local a = i / A.Stars * 6.28 + t.Volley
			p = aim + V3(math.cos(a), 0, math.sin(a)) * (i == 1 and 0 or A.StarRadius * 0.8)
		else
			p = ActAim.Crowd(t, i == 1 and m or list[t.Rng:NextInteger(1, #list)], A.StarRadius, A.StarFly)
		end
		points[i] = t:Ground(p.X, p.Z)
	end
	t:Show("Stars", points, A.StarFly)
	local shot = pay(t, now, A.StarShare)
	local part = shot.Total / A.Stars
	for i, p in ipairs(points) do
		t:Later(A.StarFly + (i - 1) * 0.07, function()
			t:Blast(p + UP, A.StarRadius, part, { Shot = shot, Kind = "Star" })
			if i == A.Stars then t:Done(shot) end
		end)
	end
	return A.Volley
end

---------------------------------------------------------------- the bear
-- Its middle, moved out until none of it (looking along dir) is in the castle. (size: 1 = as by itself)
local function clear(t, p, dir, size)
	size = size or 1
	return ActAim.Clear(t, p, t.A.Wide * size + 1, nil, dir * (t.A.Long - t.A.Wide) * size)
end

-- where it comes down on a crowd round c: looking at the castle
local function lands(t, c, size)
	t.Dir = -unit(flat(c - t.Foot), t.Front)
	-- (too near the wall for all of it: it comes down along it)
	local far, out = ActAim.Wall(t, c)
	if far < t.A.Long * size + 1 then t.Dir = V3(-out.Z, 0, out.X) * t.Side end
	t.Bear = clear(t, c, t.Dir, size)
end

local function come(t, now, m, aim)
	local A = t.A
	lands(t, m and ActAim.Crowd(t, m, A.ComeRadius, A.ComeTime) or aim, 1)
	t.Beats = 0
	t:Show("Come", t.Bear, t.Dir, A.ComeTime)
	local at, shot = t.Bear, pay(t, now, 1)
	t.Pounded = now
	t:Later(A.ComeTime, function()
		t:Blast(at + UP, A.ComeRadius, shot.Left, { Shot = shot, From = at + UP * 15 })
		t:Done(shot)
	end)
	return A.ComeTime + 0.35
end

-- one step on, towards c
local function step(t, c, size, man)
	local A = t.A
	local from = t.Bear
	local far, out = ActAim.Wall(t, c)
	local want
	if far < A.Long * size + 5 then
		-- along the castle, to and fro past them
		local side = V3(-out.Z, 0, out.X)
		if flat(from - c):Dot(side) * t.Side > A.Stride * size * (man and 2.5 or 1.2) then t.Side = -t.Side end
		want = side * t.Side
	else
		want = unit(flat(c - from), t.Dir)
	end
	-- it turns A.Turn degrees a step at most
	local ang = math.atan2(t.Dir:Cross(want).Y, t.Dir:Dot(want))
	ang = math.clamp(ang, -math.rad(A.Turn), math.rad(A.Turn))
	t.Dir = CFrame.Angles(0, ang, 0) * t.Dir
	local d = flat(c - from) - t.Dir * A.Paws * size
	local go = t.Dir * math.clamp(d:Dot(t.Dir), A.Stride * size * (man and -0.4 or 0.3), A.Stride * size)
	local aside = d - t.Dir * d:Dot(t.Dir)
	if aside.Magnitude > 4 * size then aside = aside.Unit * 4 * size end
	t.Bear = clear(t, from + go + aside, t.Dir, size)
	t.Paw = -t.Paw
	t:Show("Walk", from, t.Bear, t.Dir, t.Paw, A.StepTime)
end

-- where a paw comes down: in front of it, and a bit over to where they are (they stand close to the castle, it doesn't)
local function paw(t, c, size)
	local at = t.Bear + t.Dir * t.A.Paws * size
	local d = flat(c - at)
	return at + unit(d, t.Dir) * math.min(d.Magnitude, t.A.Over)
end

local function walk(t, now, m, aim)
	local A = t.A
	local c = m and ActAim.Crowd(t, m, A.StepRadius, A.StepTime) or aim
	step(t, c, 1, t:Manned() ~= nil) -- (a gunner: its paws stay where he points)
	local shot = pay(t, now, A.StepShare)
	local at = paw(t, c, 1)
	t:Later(A.StepTime * 0.85, function()
		t:Blast(at + UP, A.StepRadius, shot.Left, { Shot = shot, From = at + UP * 12 })
		t:Done(shot)
	end)
	return A.StepTime
end

local function pound(t, now)
	local A = t.A
	local at = t.Bear + t.Dir * A.Paws * 1.3
	t:Show("Pound", t.Bear, t.Dir, A.Rear, A.PoundRadius)
	local shot = t:Shot(t:Budget(math.min(now - t.Pounded, A.Bank) * t._rate) * A.PoundShare)
	t.Pounded, t.Spent = now, now
	t:Later(A.Rear, function()
		t:Blast(at + UP, A.PoundRadius, shot.Left, { Shot = shot, From = at + UP * 20 })
		t:Done(shot)
	end)
	return A.PoundTime
end

---------------------------------------------------------------- piloted
local Pilot = {}
StarBear.Pilot = Pilot
local LOOK = 0.2   -- seconds between two looks where the thickest of them are
local TURNS = 24   -- degrees they may have gone round the castle before the next sky comes up somewhere else

-- t.Sky = { No, U, V (the right side: Util.StarTurn), Up = when it is there, Best = stars that have sat, Fell = when some of them fell last }, t.Over = { At = where a bear would land, N = how many
-- there }, t.Walks = { Left = steps, At = when the next, Shot, Size }, t.Owed = seconds of its act there are to pay for
local function over(t, now)
	local P = t.A.Pilot
	local O = t.Over
	if O and now < O.Look then return O end
	local all = {}
	for _, m in ipairs(t:Seen()) do table.insert(all, ActAim.Lead(m, P.Come)) end
	local best = PilotMoves.Spots(all, P.Radius, 1)[1]
	local at = best and t:Ground(best.X, best.Z) or O and O.At or t:Ground(t.Foot.X + t.Front.X * 40, t.Foot.Z + t.Front.Z * 40)
	t.Over = { At = at, N = best and best.N or 0, Look = now + LOOK }
	return t.Over
end

-- a new sky, the stars in a heap again
local function dusk(t, p, now, wait)
	local P, O = t.A.Pilot, over(t, now)
	-- (beside them: behind them it would hide whoever comes)
	local dir = CFrame.Angles(0, -math.rad(P.Beside), 0) * unit(flat(O.At - t.Foot), t.Front)
	if not t.SkyDir or t.SkyDir:Dot(dir) < math.cos(math.rad(TURNS)) then t.SkyDir = dir end
	t.Skies = (t.Skies or 0) + 1
	local S = StarTurn.Next(p.X, p.Y, t.Rng:NextNumber(0, 2 * math.pi), t.Rng:NextNumber(P.Far[1], P.Far[2]), P.Most)
	S.No, S.Up, S.Best, S.Fell = t.Skies, now + wait, 0, 0
	t.Sky = S
	t:Show("Sky", t.SkyDir, S.No, S.U, S.V, t.Good, O.At)
end

local function gone(t)
	if not t.Bear then return end
	t:Show("Gone", t.Bear)
	if t.Walks then
		if t.Owed then t.Owed += t.Walks.Shot.Left end -- (the steps it didn't get to: for the next one)
		t:Done(t.Walks.Shot)
	end
	t.Bear, t.Walks = nil, nil
end

function Pilot.Start(t, p)
	gone(t)
	if t.Up then t:Show("Home") end
	t.Up, t.Volley, t.Owed, t.Good, t.Told, t.Over = false, 0, 0, 0, 0, nil
	dusk(t, p, os.clock(), t.A.Pilot.First)
end

-- every star that finds its place for the first time under this sky: one comes down on somebody
local function falls(t, n)
	local A, P = t.A, t.A.Pilot
	local list, points = t:Seen(), {}
	if #list == 0 then return end
	for i = 1, n do points[i] = ActAim.Crowd(t, list[t.Rng:NextInteger(1, #list)], A.StarRadius, A.StarFly) points[i] = t:Ground(points[i].X, points[i].Z) end
	t:Show("Stars", points, A.StarFly)
	local shot = t:Shot(math.min(P.Star * n * t._rate, t.Owed))
	t.Owed -= shot.Total
	local part = shot.Total / n
	for i, at in ipairs(points) do
		t:Later(A.StarFly + (i - 1) * 0.07, function()
			t:Blast(at + UP, A.StarRadius, part, { Shot = shot, Kind = "Star" })
			if i == n then t:Done(shot) end
		end)
	end
end

function Pilot.Press(t, p, now)
	local A, P, S = t.A, t.A.Pilot, t.Sky
	if not S or now < S.Up then return end
	local _, _, off = StarTurn.Off(p.X, p.Y, S)
	local well = StarTurn.Well(off, P)
	local good = well >= P.Gold
	t.Good = good and t.Good + 1 or 0
	local great = t.Good >= P.Row
	if great then t.Good = 0 end
	local joke = well <= 0 and S.No % P.Jokes + 1 or 0
	local size = StarTurn.Size(well, great, P)
	gone(t)
	local O = over(t, now)
	lands(t, O.At, size)
	local at = t.Bear
	ActTurns.Ask(t, now, at, A.Long * size, P.Come + P.Steps * A.StepTime)
	t:Show("Bear", at, t.Dir, size, well, great, joke)
	local shot = t:Shot(t:Budget(math.min(t.Owed, P.Keep * t._rate)))
	t.Owed = math.max(t.Owed - shot.Total, 0)
	if O.N > 0 then p:Score(great and 1 or well, P.Score) end
	local W = { Left = great and P.GreatSteps or P.Steps, At = now + P.Come + 0.35, Shot = shot, Size = size }
	t.Walks = W
	t:Later(P.Come, function()
		local n = t:Blast(at + UP, P.Radius * size, shot.Total * P.Land, { Shot = shot, From = at + UP * 15 * size })
		t:Show("Landed", at, n, size, well, great)
		if t.Walks ~= W then
			t.Owed += shot.Left
			t:Done(shot)
		end
	end)
	t.Sky = nil
	t.Next = now + P.Next
end

function Pilot.Step(t, p, now, dt)
	local A, P = t.A, t.A.Pilot
	t.Idle = now + A.Stay
	t.Owed = math.min(t.Owed + dt * t._rate, A.Bank * t._rate)
	local O, S, W = over(t, now), t.Sky, t.Walks
	t:Aim(O.At + UP * 30)
	if S then
		local _, _, off = StarTurn.Off(p.X, p.Y, S)
		local sit = now >= S.Up and StarTurn.Sitting(off, S.No, P) or 0
		if sit > S.Best and now >= S.Fell + P.Falls then
			S.Fell = now
			falls(t, sit - S.Best)
			S.Best = sit
		end
		if now >= t.Told + P.Tell then
			t.Told = now
			t:Show("Turn", p.X, p.Y, O.At)
		end
	elseif now >= t.Next then
		dusk(t, p, now, 0)
	end
	-- the bear walks on by itself
	if W and now >= W.At then
		if W.Left == 0 then
			gone(t)
			return
		end
		W.Left -= 1
		W.At = now + A.StepTime
		step(t, O.At, W.Size, false)
		local at, shot, left = paw(t, O.At, W.Size), W.Shot, W.Left
		t:Later(A.StepTime * 0.85, function() t:Blast(at + UP, A.StepRadius * W.Size, shot.Left / (left + 1), { Shot = shot, From = at + UP * 12 }) end)
	end
end

-- the sky goes down; somebody draws the next one by hand again
function Pilot.Rest(t)
	gone(t)
	t:Show("Dawn")
	t.Sky, t.Over, t.Volley, t.Beats, t.Up = nil, nil, 0, 0, false
	t.Spent, t.Pounded = os.clock(), os.clock()
	ActTurns.Leave(t)
end

function StarBear.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.StepRadius)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	if not t.Bear then
		if t.Volley == 0 then
			t.Up = true
			t:Show("Draw", unit(flat(aim - t.Foot), t.Front), A.Volleys * A.Volley)
		end
		if t.Volley < A.Volleys then
			t.Volley += 1
			return stars(t, now, m, aim)
		end
		-- (is there room for it on the lane? Else more stars)
		if not ActTurns.Ask(t, now, aim, A.Long, A.ComeTime + A.PoundEvery * A.StepTime) then return stars(t, now, m, aim) end
		return come(t, now, m, aim)
	end
	t.Beats += 1
	local round = t.Beats % A.PoundEvery == 1 and t.Beats > 1
	if t.Beats > A.PoundEvery * A.Rounds or round and ActTurns.Wanted(t, now) then
		t:Show("Gone", t.Bear)
		t.Bear, t.Volley = nil, 0
		ActTurns.Leave(t)
		return A.Leave
	end
	ActTurns.Stay(t, now, t.Bear, A.PoundTime + A.StepTime)
	if t.Beats % A.PoundEvery == 0 then return pound(t, now) end
	return walk(t, now, m, aim)
end

function StarBear.Stop(t) ActTurns.Leave(t) end

function StarBear.Step(t, now)
	if t.Up and now > t.Idle then
		if t.Bear then t:Show("Gone", t.Bear) end
		t:Show("Home")
		t.Bear, t.Volley, t.Up = nil, 0, false
		ActTurns.Leave(t)
	end
end

return StarBear
