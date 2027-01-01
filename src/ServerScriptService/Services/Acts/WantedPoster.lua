-- Wanted Poster (Shared.Turrets.WantedPoster): the sheriff shoots with both guns in turn, the WANTED one first, else the monster
-- furthest along; the bullet bounces on to a few more. At high noon he empties both guns at a dozen of them.
-- WANTED: the toughest monster he sees when the wave gets going, never a boss, and none that another poster has. Whatever anybody
-- does to it, he adds as much again: the act watches its health and pays the same from his own purse (so all of that is part of
-- his DPS, and one hit stays under the hit limit). When it is dead it pays (t:Coins). It runs a third faster while it is wanted.
-- Piloted (Act.Pilot): the pilot fires his guns; every shot puts something aside. Again and again somebody in front of them puts on a black hat and a
-- mask (t.Mask). Shot in time, both guns go off on that one and those round it with all that was put aside; else it shoots the sheriff's hat off.
-- Its own shows: Mask(the bandit, seconds until it draws, or false: nobody any more); Gotcha(monsters the bullets go to, one after another, seconds it took);
--   Drew(the bandit).
-- Shows: Shot(gun 1 or 2, monsters or points the bullet goes to, one after another); Noon(monsters (at most 12), seconds until the
--   first shot); Wanted(the monster, where, is it new?); Paid(where, did it pay?).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local WantedPoster = {}

local function forget(t)
	local w = t.Wanted
	if w then
		w.WantedBy = nil
		if w.WantedSpeed then w.Speed, w.WantedSpeed = w.WantedSpeed, nil end
	end
	t.Wanted = nil
end

function WantedPoster.Start(t)
	t.Gun, t.Noon, t.Named = 1, os.clock() + t.A.NoonEvery, false
end
function WantedPoster.WaveStart(t)
	forget(t)
	t.Named, t.Noon = false, os.clock() + t.A.NoonEvery
end
WantedPoster.WaveEnd = forget
WantedPoster.Stop = forget

-- the poster gets its face: one a wave
local function name(t)
	local best
	for _, m in ipairs(t:Seen()) do
		if not m.Data.IsBoss and not m.WantedBy and (not best or m.MaxHealth > best.MaxHealth) then best = m end
	end
	if not best then return end
	t.Named, t.Wanted = true, best
	best.WantedBy, best.WantedSpeed = t.Obj, best.Speed
	best.Speed *= t.A.Runs
	t.Was, t.Told = best.Health, os.clock() + t.A.Tell
	t:Show("Wanted", best.Model, best.Position, true)
end

local function hurt(t, m, seconds, opts)
	if m == t.Wanted then seconds *= 1 + t.A.Double end
	t:Hurt(m, seconds, opts)
	if m == t.Wanted then t.Was = m.Health end -- (his own hit has its double in it already)
end

-- a bullet: at m, and on to the nearest ones it hasn't met
local function shoot(t, m, seconds, bounces)
	local list, had = { m }, { [m] = true }
	for _ = 1, bounces do
		local at = m.Position
		local nextOne, best
		for _, o in ipairs(t:Near(at, t.A.BounceBy)) do
			if not had[o] then
				local d = (o.Position - at).Magnitude
				if d < (best or math.huge) then nextOne, best = o, d end
			end
		end
		if not nextOne then break end
		m = nextOne
		had[m] = true
		table.insert(list, m)
	end
	local shot = t:Shot(seconds)
	for i, o in ipairs(list) do
		hurt(t, o, shot.Total / #list, { Shot = shot, Single = i == 1 or nil, Kind = "Bullet" })
	end
	t:Done(shot)
	return list
end

local function bodies(list)
	local out = {}
	for i, m in ipairs(list) do out[i] = m.Model end
	return out
end

local function noon(t, now)
	local A = t.A
	local list = t:Seen()
	if #list == 0 then return false end
	t.Noon = now + A.NoonEvery
	t.Busy = now + A.NoonWarn + A.NoonShots * A.NoonApart + 0.15
	t.Rng:Shuffle(list)
	if t.Wanted and t.Wanted.Health > 0 then
		local i = table.find(list, t.Wanted)
		if i then list[1], list[i] = list[i], list[1] end
	end
	local n = A.NoonShots
	local targets = {}
	for i = 1, n do targets[i] = list[(i - 1) % #list + 1] end
	t:Show("Noon", bodies(targets), A.NoonWarn)
	local shot = t:Shot(A.NoonSpend)
	for i = 1, n do
		t:Later(A.NoonWarn + (i - 1) * A.NoonApart, function()
			local m = targets[i]
			if m.Health <= 0 or m.Gone then m = t:Seen()[1] end
			if m then hurt(t, m, shot.Total / n, { Shot = shot, Kind = "Bullet" }) end
			if i == n then t:Done(shot) end
		end)
	end
	return true
end

function WantedPoster.Act(t, now)
	local A = t.A
	if now < (t.Busy or 0) then return A.Every end
	local man = t:Manned()
	local m, aim = t:Pick("First")
	if not aim then return nil end
	if not man and t.Wanted and table.find(t:Seen(), t.Wanted) then m, aim = t.Wanted, t.Wanted.Position end
	t:Aim(aim)
	if now >= t.Noon and noon(t, now) then return A.Every end
	if not m then
		m = t:Near(aim, 5)[1]
		if not m then -- (the gunner's bullet hits the ground)
			t:Show("Shot", t.Gun, { aim })
			t.Gun = 3 - t.Gun
			return A.Every
		end
	end
	t:Show("Shot", t.Gun, bodies(shoot(t, m, t:Budget(A.Every * A.Share), A.Bounces)))
	t.Gun = 3 - t.Gun
	return A.Every
end

function WantedPoster.Step(t, now)
	local A = t.A
	if not t.Named then
		if now >= (t.Glance or 0) then
			t.Glance = now + 0.3
			name(t)
		end
		return
	end
	local w = t.Wanted
	if not w then return end
	if w.Health > 0 then
		local lost = t.Was - w.Health
		t.Was = w.Health
		if lost > 0 then
			t:Hurt(w, lost / math.max(t.Dps, 1e-9) * A.Double, { Kind = "Bullet" })
			t.Was = w.Health
		end
		if now >= t.Told and w.Health > 0 then
			t.Told = now + A.Tell
			t:Show("Wanted", w.Model, w.Position, false)
		end
	end
	if w.Health <= 0 then
		local at = w.Ground
		forget(t)
		t:Show("Paid", at, t:Coins(A.Pays, at) > 0)
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
WantedPoster.Pilot = Pilot

function Pilot.Start(t)
	t.Mask, t.NextMask, t.LastMask, t.Saved, t.ShotAt = nil, os.clock() + 0.3, nil, 0, 0
end
function Pilot.Rest(t)
	if t.Mask then t:Show("Mask", false) end
	t.Mask = nil
end

-- somebody puts a mask on: in front of the pilot, in the middle of others, never a boss
local function hide(t, p, now)
	local P = t.A.Pilot
	local look = V3(p.X, 0, p.Y)
	look = look.Magnitude > 0.5 and look.Unit or t.Front
	local seen, front = t:Seen(), {}
	for _, far in ipairs({ P.Least, 0 }) do
		for _, m in ipairs(seen) do
			local d = V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
			if not m.Data.IsBoss and m ~= t.LastMask and d.Magnitude > far and d.Unit:Dot(look) > math.cos(math.rad(P.Arc)) then table.insert(front, m) end
		end
		if #front > 0 then break end
	end
	if #front == 0 then return end
	local best, most = nil, -1
	for _ = 1, 3 do
		local m = front[t.Rng:NextInteger(1, #front)]
		local n = #t:Near(m.Position, P.Crowded)
		if n > most then best, most = m, n end
	end
	t.Mask, t.LastMask = { M = best, At = now }, best
	t:Show("Mask", best.Model, P.Draws)
end

local function gotcha(t, p, now, seconds)
	local P, m, took = t.A.Pilot, t.Mask.M, now - t.Mask.At
	t.Mask, t.NextMask = nil, now + P.Again
	p:Score(1 - math.max(took - P.Quick, 0) / (P.Draws - P.Quick), P.Score.Found)
	local others = {}
	for _, o in ipairs(t:Near(m.Position, P.Round)) do if o ~= m then table.insert(others, o) end end
	t.Rng:Shuffle(others)
	local list = { m, m }
	for i = 3, P.Bullets do list[i] = others[(i - 3) % math.max(#others, 1) + 1] or m end
	t:Show("Gotcha", bodies(list), math.floor(took * 100) / 100)
	local shot = t:Shot(seconds)
	for i, o in ipairs(list) do
		t:Later((i - 1) * P.Apart, function()
			if o.Health <= 0 or o.Gone then o = t:Near(m.Position, P.Round)[1] end
			if o then hurt(t, o, shot.Total / P.Bullets, { Shot = shot, Kind = "Bullet" }) end
			if i == P.Bullets then t:Done(shot) end
		end)
	end
end

function Pilot.Press(t, p, now)
	local P = t.A.Pilot
	if now < t.ShotAt then return end
	t.ShotAt = now + P.Every * 0.8 -- (two messages can come closer together than they were sent)
	local at = p:Spot(t)
	t:Aim(at)
	local due = p:Due(t)
	local mask = t.Mask and t.Mask.M
	if mask and mask.Health > 0 and V3(mask.Position.X - at.X, 0, mask.Position.Z - at.Z).Magnitude <= P.Grab + (mask.Radius or 1) + P.Late then
		local seconds = t:Budget(due + t.Saved)
		t.Saved = 0
		gotcha(t, p, now, seconds)
		return
	end
	local m = ActAim.Grab(t, at, P.Grab)
	local save = math.min(m and due * P.Save or due, math.max(P.Most - t.Saved, 0)) -- (a shot at nobody is only put aside)
	t.Saved += save
	if m then
		p:Score(p.Skill, P.Score.Shot) -- (it keeps what you have)
		t:Show("Shot", t.Gun, bodies(shoot(t, m, due - save, t.A.Bounces)))
	else
		t:Show("Shot", t.Gun, { at })
	end
	t.Gun = 3 - t.Gun
end

function Pilot.Step(t, p, now)
	t:Aim(p:Spot(t))
	local mask = t.Mask
	if mask then
		if mask.M.Health <= 0 or mask.M.Gone then
			t.Mask, t.NextMask = nil, now + t.A.Pilot.Again
			t:Show("Mask", false)
		elseif now - mask.At >= t.A.Pilot.Draws then
			t.Mask, t.NextMask = nil, now + t.A.Pilot.Again
			t:Show("Drew", mask.M.Model)
			p:Score(0, t.A.Pilot.Score.Late)
		end
	elseif now >= t.NextMask then
		t.NextMask = now + 0.2
		hide(t, p, now)
	end
end

return WantedPoster
