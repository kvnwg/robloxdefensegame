-- The Monster Flinger (Shared.Turrets.MonsterFlinger): the trunk grabs a big one from nearby (t:Take with To: gone from the lane),
-- whirls it round and throws it at the crowd, flat: a t:Blast where it comes down, then it skids on away from the elephant and
-- hits everything on the way. One Shot pays for all of it, and how big the monster is decides how wide and how much. With only
-- a boss about (or one that shrugs it off) the trunk slaps it.
-- Shows: Reach(monster or false, where, seconds till the trunk is there); Fling(monster, from, where it comes down, where the skid
--   ends, how big, seconds in all); Crash(where, how wide, hits); Slap(monster or false, where, seconds, the last one?); Miss().
-- Piloted (Act.Pilot): a press grabs one, and round it goes for as long as the button is held, faster and faster (Util.PilotMoves Turns); let go
-- and it flies the way it points at just then, into the thickest of those who stand about there, and skids on. The longer it went round, the
-- wider and further. Nobody that way: it flies round the world and comes down where it stood. What it can't lift is slapped, the same way.
-- Shows: Reach as above; Whirl(monster or false, from where, seconds at most, the way it points at first, yaw); Toss(monster, where it comes down,
--   where the skid ends, how big, seconds in the air, seconds it skids, 0 to 1 of the speed, yaw); World(monster, where it comes down, seconds
--   in all, seconds it falls, yaw); Crash and Slap as above.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local MonsterFlinger = {}

function MonsterFlinger.Start(t)
	t.Had, t.Throws = {}, 0
end

local function big(t, m)
	return math.clamp(m.Radius / t.A.Normal, t.A.Small, t.A.Big)
end

-- a big one that isn't far: 1x as big counts as much as 14 studs nearer; else the boss; else one it has only just thrown
local function choose(t, now, near)
	local best, bestD, boss, any
	for _, m in ipairs(t:Seen()) do
		if m.Data.IsBoss then boss = m elseif not m.Gone and (not near or (m.Position - near).Magnitude < 16) then
			local d = (m.Position - t.Pos).Magnitude - 14 * big(t, m)
			if (t.Had[m] or 0) > now then any = any or m elseif d < (bestD or math.huge) then best, bestD = m, d end
		end
	end
	return best or boss or any, boss
end

-- where it should come down: on the crowd (or the boss) where that will be by then
local function target(t, m, boss)
	local A = t.A
	local x, at
	if boss and not t:Manned() and t.Throws % A.AtBoss == 0 then x, at = boss, boss.Position else x, at = t:Pick("Pack", A.Blast) end
	if not at then return m.Ground end
	if x and not t:Manned() and not x.Target and x.Facing then at += x.Facing * x.Speed * (A.Whirl + A.Fly) end
	return t:Ground(at.X, at.Z)
end

local function crash(t, at, wide, list, seconds, shot)
	local n = t:Share(list, seconds, { Shot = shot, Kind = "Crash", From = at })
	t:Show("Crash", at, wide, n)
end

local function slap(t, m, at, shot)
	local A = t.A
	for i = 1, A.Slaps do
		t:Later(A.SlapFor * (i - 1) / A.Slaps, function()
			t:Show("Slap", m, m.Health > 0 and m.Position or at, A.SlapFor / A.Slaps, i == A.Slaps)
			t:Hurt(m, shot.Total / A.Slaps, { Shot = shot, Kind = "Crash" })
			if i == A.Slaps then t:Done(shot) end
		end)
	end
end

local function grab(t, m, at)
	local A, now = t.A, os.clock()
	local boss
	if not m or m.Health <= 0 or m.Gone then m = choose(t, now, at) or choose(t, now) end
	if not m then t:Show("Miss") return end
	_, boss = choose(t, now)
	local size = big(t, m)
	local shot = t:Shot(t:Budget(A.Every) * (m.Data.IsBoss and 1 or size))
	local from = m.Position
	local down = target(t, m, boss)
	local way = Vector3.new(down.X - t.Foot.X, 0, down.Z - t.Foot.Z)
	way = way.Magnitude > 1 and way.Unit or t.Front
	local goal = down + way * A.Skid
	local s, ends = t:Take(m, "Thrown", A.Whirl + A.Fly + A.Slide, { To = t:Ground(goal.X, goal.Z), Over = true, Arc = A.High })
	t.Had[m] = not m.Data.IsBoss and now + A.Again or nil
	if s <= 0 then return slap(t, m, from, shot) end
	-- (it may come out short of there: then it comes down short too)
	local back = ends - way * A.Skid
	down = t:Ground(back.X, back.Z)
	local wide = A.Blast * size
	t:Show("Fling", m, from, down, ends, size, s)
	local slide = math.min(A.Slide, s * 0.25)
	t:Later(s - slide, function()
		t:Hurt(m, A.Own, { Shot = shot, Kind = "Crash" })
		crash(t, down, wide, t:Near(down, wide), shot.Left * A.Land, shot)
	end)
	t:Later(s - slide * 0.4, function()
		local rest = {}
		for _, x in ipairs(t:Along(down, ends, wide)) do
			if not shot.Hit[x] then table.insert(rest, x) end
		end
		crash(t, ends, wide / 2, rest, shot.Left, shot)
		t:Done(shot)
	end)
end

function MonsterFlinger.Act(t, now)
	local A = t.A
	t.Throws += 1
	for m, at in pairs(t.Had) do if at <= now then t.Had[m] = nil end end
	local m = choose(t, now, t:Manned()) or choose(t, now)
	if not m then return nil end
	local at = m.Position
	t:Aim(at)
	t:Show("Reach", m, at, A.Grab)
	t:Later(A.Grab, function() grab(t, m, at) end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
MonsterFlinger.Pilot = Pilot

-- whom the trunk goes for, best first: the biggest one near where you look, else the nearest to that; a boss when there is nobody it can lift
local function wanted(t, at, now)
	local P, list = t.A.Pilot, {}
	for _, m in ipairs(t:Seen()) do
		if not m.Gone then
			local d = math.sqrt((m.Position.X - at.X) ^ 2 + (m.Position.Z - at.Z) ^ 2)
			local v = d <= P.Snap and 1000 + 100 * big(t, m) - d or -d
			if m.Data.IsBoss then v -= 3000 elseif (t.Had[m] or 0) > now then v -= 2000 end
			table.insert(list, { m, v })
		end
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	return list
end

-- it goes into the crowd that way, or round the world
local function toss(t, p, now, yaw, sw)
	local A, P, m = t.A, t.A.Pilot, sw.On
	local much = math.min(PilotMoves.Turns(now - sw.From, P.Once, P.Twice) / 2, 1)
	local size = big(t, m)
	local wide = A.Blast * size * (P.Wide[1] + (P.Wide[2] - P.Wide[1]) * much)
	local shot = t:Shot(p:Due(t))
	local left = math.max(sw.Till - now, 0.2)
	local others, all = {}, {}
	for _, x in ipairs(t:Seen()) do
		if x ~= m and not x.Gone then table.insert(others, x) end
	end
	local x, z = PilotMoves.Thickest(others, t.Foot.X, t.Foot.Z, yaw, math.rad(P.Aim), t.Range, wide * 0.8)
	if not x then
		-- nobody that way: up and away, and down again where it was
		local at = t:Ground(sw.Home.X, sw.Home.Z)
		sw.Ends = at
		t:Show("World", m, at, left, P.World, yaw)
		t:Later(left - 0.03, function()
			crash(t, at, P.Drop, t:Near(at, P.Drop), shot.Left * (1 - P.Own), shot)
			t:Hurt(m, shot.Left, { Shot = shot, Kind = "Crash" })
			t:Done(shot)
		end)
		if p.Playing then p:Score(0, P.Score.Wrong) end
		return
	end
	local fly = math.min(P.Fly, left * 0.55)
	local slide = math.min(P.Slide, left - fly)
	local down = t:Ground(x, z)
	local way = Vector3.new(x - t.Foot.X, 0, z - t.Foot.Z)
	way = way.Magnitude > 1 and way.Unit or PilotMath.Dir(yaw)
	local goal = down + way * (P.Skid[1] + (P.Skid[2] - P.Skid[1]) * much)
	local ends = t:Ground(goal.X, goal.Z)
	sw.Ends = ends
	t:Show("Toss", m, down, ends, size, fly, slide, much, yaw)
	-- (as good as the thickest place there is)
	local _, _, most = PilotMoves.Thickest(others, t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, wide * 0.8)
	local first
	t:Later(fly, function()
		first = t:Near(down, wide)
		for _, e in ipairs(first) do all[e] = true end
		crash(t, down, wide, first, shot.Left * A.Land, shot)
		t:Hurt(m, math.min(A.Own, shot.Left * P.Own), { Shot = shot, Kind = "Crash" })
	end)
	t:Later(fly + slide * 0.6, function()
		local rest = {}
		for _, e in ipairs(t:Along(down, ends, wide)) do
			if not shot.Hit[e] and not all[e] then table.insert(rest, e) end
		end
		crash(t, ends, wide / 2, rest, shot.Left, shot)
		t:Done(shot)
		if p.Playing then
			p:Score(math.min((#first + #rest) / math.clamp(most, 1, P.Good), 1) ^ 1.5 * (0.35 + 0.65 * much), P.Score.Fling)
		end
	end)
	t:Later(fly + slide, function() t:Back(m, ends) end)
end

-- the trunk alone went round: whom it couldn't lift gets it
local function whack(t, p, now, yaw, sw)
	local P, m = t.A.Pilot, sw.Heavy
	local much = math.min(PilotMoves.Turns(now - sw.From, P.Once, P.Twice) / 2, 1)
	if m.Health <= 0 or m.Gone then m = t:Pick("Closest") end
	if not m then return end
	local shot = t:Shot(p:Due(t))
	local d = m.Position - t.Foot
	local off = math.abs(PilotMath.Wrap(PilotMath.Yaw(d) - yaw)) - math.atan2(m.Radius or 1, math.sqrt(d.X * d.X + d.Z * d.Z))
	t:Show("Slap", m, m.Position, P.Slap, true)
	t:Later(P.Slap * 0.6, function()
		local _, killed = t:Hurt(m, shot.Left, { Shot = shot, Kind = "Crash" })
		if shot.Left > 0 and not killed then t:Share(t:Near(m.Ground, t.A.Blast), shot.Left, { Shot = shot, Kind = "Crash" }) end
		t:Done(shot)
	end)
	if p.Playing then p:Score(off <= math.rad(P.Aim) and 0.35 + 0.65 * much or 0, P.Score.Slap) end
end

local function letGo(t, p, now, yaw)
	local sw = t.Swing
	t.Swing = nil
	if sw.On then toss(t, p, now, yaw, sw) elseif sw.Heavy then whack(t, p, now, yaw, sw) end
end

local function seize(t, now)
	local P, sw = t.A.Pilot, t.Swing
	local list = wanted(t, sw.At, now)
	for i = 1, math.min(#list, 4) do
		local m = list[i][1]
		if m.Data.IsBoss then break end
		local from = m.Position
		local home = m.Ground
		local s = t:Take(m, "Thrown", P.Most + P.Fly + P.Slide, { Over = true, Arc = t.A.High, To = function() return sw.Ends or home end })
		if s > 0 then
			t.Had[m] = now + P.Again
			sw.On, sw.Home, sw.From, sw.Till = m, home, now, now + s
			sw.Most = math.clamp(s - P.Fly - P.Slide, P.Least, P.Most)
			sw.Yaw = PilotMath.Yaw(from - t.Foot)
			t:Show("Whirl", m, from, sw.Most, sw.Yaw)
			return
		end
	end
	local m = list[1] and list[1][1]
	if not m then
		t.Swing = nil
		t:Show("Miss")
		return
	end
	sw.Heavy, sw.From, sw.Most, sw.Yaw = m, now, P.Most, PilotMath.Yaw(m.Position - t.Foot)
	t:Show("Whirl", false, m.Position, P.Most, sw.Yaw)
end

function Pilot.Press(t, p, now)
	if t.Swing then return end
	local P = t.A.Pilot
	local at = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	for m, till in pairs(t.Had) do if till <= now then t.Had[m] = nil end end
	local first = wanted(t, at, now)[1]
	t.Swing = { At = at, Grab = now + P.Grab }
	t:Show("Reach", first and first[1] or false, first and first[1].Position or at, P.Grab)
end

function Pilot.Release(t, p, now)
	local sw = t.Swing
	if not sw then return end
	sw.Let = PilotMath.Yaw(Vector3.new(p.X, 0, p.Y)) -- (while it goes round, the pointer says where it points at)
	if sw.From and now - sw.From >= t.A.Pilot.Least then letGo(t, p, now, sw.Let) end
end

function Pilot.Step(t, p, now)
	local P, sw = t.A.Pilot, t.Swing
	if not sw then
		t:Aim(t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y))
	elseif not sw.From then
		if now >= sw.Grab then seize(t, now) end
	elseif sw.Let and now - sw.From >= P.Least then
		-- (let go before it was round there at all: a short one, the way it stood)
		letGo(t, p, now, sw.Yaw)
	elseif now - sw.From >= sw.Most + P.Slack then
		letGo(t, p, now, sw.Yaw - 2 * math.pi * PilotMoves.Turns(sw.Most, P.Once, P.Twice))
	end
end

-- (got off with one in the trunk: it is let go)
function Pilot.Rest(t, p)
	local sw = t.Swing
	if sw and sw.From then letGo(t, p, os.clock(), sw.Yaw) end
	t.Swing = nil
end

return MonsterFlinger
