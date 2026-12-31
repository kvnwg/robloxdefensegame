-- The Fisherman (Shared.Turrets.TheFisherman): casts at the biggest monster he hasn't had lately, hoists it up on his line (t:Take
-- with To: gone from the lane) and drops it where the crowd is thickest: it lands hard and so do the ones under it. What is too
-- heavy (a boss, or one that shrugs it off) is tugged at where it stands.
-- Shows: Cast(monster or false, where, seconds till the hook is there); Reel(monster, from, to, seconds); Drop(where, how wide, hits);
-- Tug(monster, where, seconds, the last one?) for every jerk on the line of one that is too heavy; Miss() when nothing bit.
-- Piloted (Act.Pilot): a press casts at the ring, the biggest one there bites and hangs on the line for as long as the button is held (the line
-- holds Hold seconds), over the ring wherever that goes; let go and it falls on whoever stands there. The longer it was pulled up, the wider
-- it hits. Nobody at the ring: an old boot, which flies at the nearest ones. Too heavy: he tugs while you hold on.
-- Shows: Cast as above; Hang(monster, from, seconds the line holds); Track(where it hangs over the ground), 8 times a second; Let(where, how far
-- up it is 0-1, seconds it falls, true when it slipped off by itself); Drop and Tug as above; Boot(from, to, seconds).
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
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

-- seconds in the air: quicker when he fishes quicker (somebody is on him), or the next bite would come while this one still hangs there
local function reel(t): number
	return t.A.Reel / math.max(t._rate, 1)
end

-- where the crowd will be when it comes down (they walk on meanwhile)
local function crowd(t)
	local m, at = t:Pick("Pack", t.A.Blast)
	if not at then return nil end
	if m and not t:Manned() and not m.Target and m.Facing then at += m.Facing * m.Speed * reel(t) end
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
	local s, land = t:Take(m, "Hooked", reel(t), { To = crowd(t) or m.Ground, Over = true, Arc = A.High,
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

---------------------------------------------------------------- piloted
local Pilot = {}
TheFisherman.Pilot = Pilot

local function spot(t, p): Vector3
	return t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
end

-- who is at the ring: the biggest one he can lift; else a boss; else one that hung there a moment ago (it holds on to the ground now)
local function bites(t, at, now)
	local P = t.A.Pilot
	local best, boss, again
	for _, m in ipairs(t:Seen()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		local r = P.Snap + (m.Radius or 1) * 0.5
		if dx * dx + dz * dz <= r * r then
			if m.Data.IsBoss then boss = m elseif (t.Had[m] or 0) > now then again = m
			elseif not best or m.MaxHealth > best.MaxHealth then best = m end
		end
	end
	return best or boss or again
end

-- so wide it lands, from so far up (0 to 1)
local function wide(P, up): number
	return P.BlastLow + (P.BlastHigh - P.BlastLow) * up
end

-- it is off the hook: it falls, and whoever is under it feels it
local function letGo(t, p, now, slipped)
	local P, line = t.A.Pilot, t.Fishing
	t.Fishing = nil
	local m = line.On
	if not m or line.Heavy then return end
	local up = math.clamp((now - line.From) / P.Rise, 0, 1)
	local falls = P.Fall * math.sqrt(0.15 + 0.85 * up)
	line.Shot, line.Up = t:Shot(p:Due(t)), up
	t:Show("Let", t:Ground(line.X, line.Z), up, falls, slipped or false)
	t:Later(falls, function() t:Back(m) end)
end

-- it is down (in OnBack: also when somebody took the turret away meanwhile)
local function lands(t, p, line, m)
	local A, P = t.A, t.A.Pilot
	local shot, up = line.Shot or t:Shot(p:Due(t)), line.Up or 0
	if t.Fishing == line then t.Fishing = nil end
	local at, r = m.Ground, wide(P, up)
	t:Hurt(m, A.Own, { Shot = shot, Kind = "Drop" })
	local others = {}
	for _, x in ipairs(t:Near(at, r)) do if x ~= m then table.insert(others, x) end end
	local n = t:Share(others, shot.Left, { Shot = shot, Kind = "Drop", From = at })
	t:Done(shot)
	t:Show("Drop", at, r, n)
	if p.Playing then -- (as good as the best place there was, if that is a crowd worth it)
		local _, thick = t:Pick("Pack", r)
		local most = thick and #t:Near(thick, r) or 0
		p:Score(math.min(#others / math.max(most, P.Good), 1) ^ P.Score.Sharp * (0.2 + 0.8 * up), P.Score.Drop)
	end
end

local function hook(t, p, now)
	local P, line = t.A.Pilot, t.Fishing
	local m = bites(t, line.At, now)
	if not m then -- an old boot
		t.Fishing = nil
		local near = t:Pick("Closest", nil, t:Near(line.At, 20)) or t:Pick("Closest")
		local to = near and near.Position or line.At
		local shot = t:Shot(p:Due(t))
		t:Show("Boot", line.At, near and t:Ground(to.X, to.Z) or line.At, P.Boot)
		p:Score(0, P.Score.Boot)
		t:Later(P.Boot, function()
			t:Blast(near and near.Health > 0 and near.Position or to, P.BlastLow, shot.Left, { Shot = shot, Kind = "Drop" })
			t:Done(shot)
		end)
		return
	end
	line.On, line.From, line.X, line.Z = m, now, m.Position.X, m.Position.Z
	line.Ox, line.Oz, line.Said = line.X, line.Z, now
	local from = m.Position
	t.Had[m] = now + P.Again
	local s = t:Take(m, "Hooked", P.Hold + P.Fall, { Over = true, Arc = P.High,
		To = function() return t:Ground(line.X, line.Z) end,
		OnBack = function(x) lands(t, p, line, x) end })
	if s > P.Least + P.Fall then
		line.Till = now + s - P.Fall
		t:Show("Hang", m, from, s - P.Fall)
	elseif s > 0 then -- (hardly any grit left: straight down again)
		line.Till = now
		t:Show("Hang", m, from, P.Least)
	else
		line.Heavy, line.Tugs, line.Next = true, 0, now
	end
end

local function tug(t, p, now)
	local P, line = t.A.Pilot, t.Fishing
	local m = line.On
	line.Tugs += 1
	line.Next = now + P.Tug
	local last = line.Tugs >= P.Tugs or line.Let ~= nil
	t:Show("Tug", m, m.Position, P.Tug, last)
	local shot = t:Shot(p:Due(t))
	t:Hurt(m, shot.Left, { Shot = shot, Kind = "Drop" })
	t:Done(shot)
	p:Score(m.Data.IsBoss and P.Score.TugIs or 0.4, P.Score.Tug)
	if last then t.Fishing = nil end
end

function Pilot.Press(t, p, now)
	if t.Fishing then return end
	local P = t.A.Pilot
	local at = spot(t, p)
	for m, till in pairs(t.Had) do if till <= now then t.Had[m] = nil end end
	t.Fishing = { At = at, Bites = now + P.Cast }
	t:Show("Cast", false, at, P.Cast)
end

function Pilot.Release(t, _, now)
	if t.Fishing then t.Fishing.Let = now end
end

function Pilot.Step(t, p, now, dt)
	local P, line = t.A.Pilot, t.Fishing
	local at = spot(t, p)
	if not line then t:Aim(at) return end
	if not line.On then
		if now >= line.Bites then hook(t, p, now) end
	elseif line.Heavy then
		if line.On.Health <= 0 then t.Fishing = nil elseif now >= line.Next then tug(t, p, now) end
	else
		PilotMoves.Follow(line, at.X, at.Z, dt, P.Carry, P.Soft, P.Reach)
		t:Aim(t:Ground(line.X, line.Z))
		if now >= line.Till or line.Let and now - line.From >= P.Least then
			letGo(t, p, now, not line.Let)
		elseif now - line.Said >= 0.12 then
			line.Said = now
			t:Show("Track", t:Ground(line.X, line.Z))
		end
	end
end

-- (got off with one on the line: it comes down)
function Pilot.Rest(t, p)
	if t.Fishing and t.Fishing.On and not t.Fishing.Heavy then letGo(t, p, os.clock(), true) end
	t.Fishing = nil
end

return TheFisherman
