-- Star Bear (Shared.Turrets.StarBear): Act.Volleys times a handful of shooting stars while the bear is drawn, then it comes down on the thickest
-- crowd and walks: a step every StepTime seconds towards where most of them are, and close to the castle along it, to and fro (all
-- of it in view from the wall, and its nose not in the castle). Every PoundEvery-th beat it stands up and comes down with
-- both paws. After Rounds of that (one, when another big show waits for the lane: Services.ActTurns) it goes up again and is drawn anew.
-- It moves nobody (no Grit).
-- Shows: Draw(which way from the turret, seconds); Stars(where they come down, seconds); Come(where, which way it looks, seconds);
--   Walk(from, to, which way, which front paw (1 right, -1 left), seconds); Pound(where, which way, seconds up, how wide); Gone(where); Home().
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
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
	local shot = t:Shot(t:Budget(math.min(now - t.Spent, t.A.Bank)) * share)
	t.Spent = now
	return shot
end

local function edge(t, out) return flat(t:Edge(out) - t.Foot).Magnitude end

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
-- Its middle, moved out until none of it (looking along dir) is in the castle.
local function clear(t, p, dir)
	local A = t.A
	local out = unit(flat(p - t.Foot), t.Front)
	local need = edge(t, out) + A.Wide + (A.Long - A.Wide) * math.max(0, -dir:Dot(out))
	local q = t.Foot + out * math.max(flat(p - t.Foot).Magnitude, need)
	return t:Ground(q.X, q.Z)
end

local function come(t, now, m, aim)
	local A = t.A
	local c = m and ActAim.Crowd(t, m, A.ComeRadius, A.ComeTime) or aim
	local out = unit(flat(c - t.Foot), t.Front)
	t.Dir = -out
	-- (too near for all of it: it comes down sideways)
	if flat(c - t.Foot).Magnitude < edge(t, out) + A.Long then t.Dir = V3(-out.Z, 0, out.X) * t.Side end
	t.Bear = clear(t, c, t.Dir)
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

local function walk(t, now, m, aim)
	local A = t.A
	local c = m and ActAim.Crowd(t, m, A.StepRadius, A.StepTime) or aim
	local from = t.Bear
	local out = unit(flat(c - t.Foot), t.Front)
	local man = t:Manned() ~= nil -- (a gunner: its paws stay where he points)
	local want
	if flat(c - t.Foot).Magnitude < edge(t, out) + A.Long + 4 then
		-- along the castle, to and fro past them
		local side = V3(-out.Z, 0, out.X)
		if flat(from - c):Dot(side) * t.Side > A.Stride * (man and 2.5 or 1.2) then t.Side = -t.Side end
		want = side * t.Side
	else
		want = unit(flat(c - from), t.Dir)
	end
	-- it turns A.Turn degrees a step at most
	local ang = math.atan2(t.Dir:Cross(want).Y, t.Dir:Dot(want))
	ang = math.clamp(ang, -math.rad(A.Turn), math.rad(A.Turn))
	t.Dir = CFrame.Angles(0, ang, 0) * t.Dir
	local d = flat(c - from) - t.Dir * A.Paws
	local go = t.Dir * math.clamp(d:Dot(t.Dir), A.Stride * (man and -0.4 or 0.3), A.Stride)
	local aside = d - t.Dir * d:Dot(t.Dir)
	if aside.Magnitude > 4 then aside = aside.Unit * 4 end
	t.Bear = clear(t, from + go + aside, t.Dir)
	t.Paw = -t.Paw
	t:Show("Walk", from, t.Bear, t.Dir, t.Paw, A.StepTime)
	local shot = pay(t, now, A.StepShare)
	local at = t.Bear + t.Dir * A.Paws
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
	local shot = t:Shot(t:Budget(math.min(now - t.Pounded, A.Bank)) * A.PoundShare)
	t.Pounded, t.Spent = now, now
	t:Later(A.Rear, function()
		t:Blast(at + UP, A.PoundRadius, shot.Left, { Shot = shot, From = at + UP * 20 })
		t:Done(shot)
	end)
	return A.PoundTime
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
