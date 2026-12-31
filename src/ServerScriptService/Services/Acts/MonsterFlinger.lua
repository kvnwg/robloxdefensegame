-- The Monster Flinger (Shared.Turrets.MonsterFlinger): the trunk grabs a big one from nearby (t:Take with To: gone from the lane),
-- whirls it round and throws it at the crowd, flat: a t:Blast where it comes down, then it skids on away from the elephant and
-- hits everything on the way. One Shot pays for all of it, and how big the monster is decides how wide and how much. With only
-- a boss about (or one that shrugs it off) the trunk slaps it.
-- Shows: Reach(monster or false, where, seconds till the trunk is there); Fling(monster, from, where it comes down, where the skid
--   ends, how big, seconds in all); Crash(where, how wide, hits); Slap(monster or false, where, seconds, the last one?); Miss().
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

return MonsterFlinger
