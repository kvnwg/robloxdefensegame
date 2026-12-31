-- Wanted Poster (Shared.Turrets.WantedPoster): the sheriff shoots with both guns in turn, the WANTED one first, else the monster
-- furthest along; the bullet bounces on to a few more. At high noon he empties both guns at a dozen of them.
-- WANTED: the toughest monster he sees when the wave gets going, never a boss, and none that another poster has. Whatever anybody
-- does to it, he adds as much again: the act watches its health and pays the same from his own purse (so all of that is part of
-- his DPS, and one hit stays under the hit limit). When it is dead it pays (t:Coins). It runs a third faster while it is wanted.
-- Shows: Shot(gun 1 or 2, monsters or points the bullet goes to, one after another); Noon(monsters (at most 12), seconds until the
--   first shot); Wanted(the monster, where, is it new?); Paid(where, did it pay?).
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

return WantedPoster
