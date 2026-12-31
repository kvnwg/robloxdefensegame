-- The Fisherman (Shared.Turrets.TheFisherman): casts at the biggest monster he hasn't had lately, hoists it up on his line (t:Take
-- with To: gone from the lane) and drops it where the crowd is thickest: it lands hard and so do the ones under it. What is too
-- heavy (a boss, or one that shrugs it off) is tugged at where it stands.
-- Shows: Cast(monster or false, where, seconds till the hook is there); Reel(monster, from, to, seconds); Drop(where, how wide, hits);
-- Tug(monster, where, seconds, the last one?) for every jerk on the line of one that is too heavy; Miss() when nothing bit.
local TheFisherman = {}

function TheFisherman.Start(t)
	t.Had, t.Casts = {}, 0
end

-- the biggest one (its health at the start), not one it had a moment ago; now and then the boss
local function choose(t, now, near)
	local A = t.A
	local best, boss
	for _, m in ipairs(t:Seen()) do
		if m.Data.IsBoss then boss = m end
		if not m.Data.IsBoss and (t.Had[m] or 0) <= now and (not near or (m.Position - near).Magnitude < 9)
			and (not best or m.MaxHealth > best.MaxHealth) then best = m end
	end
	if boss and (not best or t.Casts % A.BossEvery == 0) and not near then best = boss end
	return best
end

-- where the crowd will be when it comes down (they walk on meanwhile)
local function crowd(t)
	local m, at = t:Pick("Pack", t.A.Blast)
	if not at then return nil end
	if m and not t:Manned() and not m.Target and m.Facing then at += m.Facing * m.Speed * t.A.Reel end
	return t:Ground(at.X, at.Z)
end

local function landed(t, shot, m)
	local A = t.A
	local at = m.Ground
	t:Hurt(m, A.Own, { Shot = shot, Kind = "Drop" })
	local others = {}
	for _, x in ipairs(t:Near(at, A.Blast)) do if x ~= m then table.insert(others, x) end end
	local n = t:Share(others, shot.Left, { Shot = shot, Kind = "Drop", From = at })
	t:Done(shot)
	t:Show("Drop", at, A.Blast, n)
end

local function bite(t, m, at)
	local A, now = t.A, os.clock()
	if not m or m.Health <= 0 or m.Gone then m = choose(t, now, at) or choose(t, now) end
	if not m then t:Show("Miss") return end
	local shot = t:Shot(t:Budget(A.Every))
	local from = m.Position
	local s, land = t:Take(m, "Hooked", A.Reel, { To = crowd(t) or m.Ground, Over = true, Arc = A.High,
		OnBack = function(x) landed(t, shot, x) end })
	if s > 0 then
		t.Had[m] = now + A.Again
		t:Show("Reel", m, from, land, s)
		return
	end
	t.Had[m] = not m.Data.IsBoss and now + A.Again or nil
	for i = 1, A.Tugs do
		t:Later(A.TugFor * (i - 1) / A.Tugs, function()
			t:Show("Tug", m, m.Health > 0 and m.Position or from, A.TugFor / A.Tugs, i == A.Tugs)
			t:Hurt(m, shot.Total / A.Tugs, { Shot = shot, Kind = "Drop" })
			if i == A.Tugs then t:Done(shot) end
		end)
	end
end

function TheFisherman.Act(t, now)
	local A = t.A
	t.Casts += 1
	for m, at in pairs(t.Had) do if at <= now then t.Had[m] = nil end end
	local aim = t:Manned()
	local m = choose(t, now, aim) or t:Pick("Closest")
	aim = m and m.Position or aim
	if not aim then return nil end
	t:Aim(aim)
	t:Show("Cast", m, aim, A.Cast)
	t:Later(A.Cast, function() bite(t, m, aim) end)
	return A.Every
end

return TheFisherman
