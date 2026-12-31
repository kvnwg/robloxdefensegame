-- Genie Lamp (Shared.Turrets.GenieLamp): a wish for every wave, by its number, so everybody can learn what comes next.
--   Fist    a fist of smoke comes down out of the sky on the thickest crowd, left and right in turn
--   Anvils  a handful of anvils falls on the crowd, one after another
--   You     three golden copies of the owner run out and whirl their swords (Services.TurretHelpers); the genie claps meanwhile
-- Piloted (Act.Pilot): he is in his lamp until the pilot has rubbed it, then he holds up three wishes; the pilot picks one, and it comes where
-- it catches the most (Util.PilotMoves Spots). The one they had last sleeps. How well it suited the crowd counts (p:Score).
-- Its own: state Rub (0 to 1: how far out he is); shows Offer(which one sleeps, 0: none), Granted(which one, how well it suits 0-1, did he pick it
-- himself), Trio(where they land, seconds they fly), and Fist, Hit, Anvil, Clang as below.
-- State: Wish = "Fist", "Anvils" or "You". Shows: Fist(where, seconds until it lands, 1 or -1: which hand); Hit(where, how wide,
--   monsters hit); Anvil(where, seconds it falls); Clang(where, monsters hit); You(number, from, a monster or its home, studs a second, seconds it
--   stays out at most); Whirl(number, where, monsters hit); Poof(number, where); Clap(the monster, where).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local GenieLamp = {}

local function wish(t, n)
	local W = t.A.Wishes
	t.Wish = W[(n - 1) % #W + 1]
	t:Set("Wish", t.Wish)
end

local function sendHome(t)
	for _, h in ipairs(table.clone(t:Helpers())) do
		t:Dismiss(h)
		t:Show("Poof", h.No, h.At)
	end
end

function GenieLamp.Start(t)
	t.Hand = 1
	wish(t, 1)
end
function GenieLamp.WaveStart(t, n)
	sendHome(t)
	wish(t, n)
end
function GenieLamp.WaveEnd(t, n)
	sendHome(t)
	wish(t, n + 1) -- (he shows already what comes next)
end

local WISH = {}

function WISH.Fist(t)
	local F = t.A.Fist
	local m, aim = t:Pick("Pack", F.Pack)
	if not aim then return false end
	if m then aim = ActAim.Crowd(t, m, F.Pack, F.Warn) end
	t:Aim(aim)
	local at = t:Ground(aim.X, aim.Z)
	t.Hand = -t.Hand
	t:Show("Fist", at, F.Warn, t.Hand)
	local spend = t:Budget(t.A.Every)
	t:Later(F.Warn, function()
		t:Show("Hit", at, F.Radius, (t:Blast(at + V3(0, 1, 0), F.Radius, spend, { From = at + V3(0, 30, 0) })))
	end)
	return true
end

function WISH.Anvils(t)
	local R = t.A.Anvils
	local m, aim = t:Pick("Pack", R.Spread)
	if not aim then return false end
	t:Aim(aim)
	local shot = t:Shot(t:Budget(t.A.Every))
	local prey = t:Near(aim, m and R.Spread or R.Radius * 2)
	t.Rng:Shuffle(prey)
	local apart = t.A.Every / R.Count
	for i = 1, R.Count do
		t:Later((i - 1) * apart, function()
			local o = prey[(i - 1) % math.max(#prey, 1) + 1]
			local to = o and o.Health > 0 and ActAim.Lead(o, R.Fall) or aim + V3((i % 3 - 1) * R.Radius, 0, (i % 2) * R.Radius)
			local at = t:Ground(to.X, to.Z)
			t:Show("Anvil", at, R.Fall)
			t:Later(R.Fall, function()
				t:Show("Clang", at, (t:Blast(at + V3(0, 1, 0), R.Radius, shot.Total / R.Count, { Shot = shot, From = at + V3(0, 20, 0) })))
				if i == R.Count then t:Done(shot) end
			end)
		end)
	end
	return true
end

function WISH.You(t)
	local Y = t.A.You
	local m, aim = t:Pick("First")
	if not aim then return false end
	t:Aim(aim)
	if #t:Helpers() < Y.Count and t:Room(Y.Count) then
		local h = t:Send({ Say = "You", At = t:Edge(aim - t.Foot), Speed = Y.Speed, Delay = 0.5, Life = Y.Life, Reach = Y.Reach, Most = Y.Count,
			OnReach = function(h)
				local n = t:Blast(h.At + V3(0, 1, 0), Y.Radius, t:Budget(Y.Share * Y.Swing), { From = h.At })
				t:Show("Whirl", h.No, h.At, n)
				return Y.Swing
			end,
			OnHome = function(h) t:Show("Poof", h.No, h.At) end,
		})
		if h then return true end
	end
	m = m or t:Near(aim, Y.Clap)[1]
	if m then aim = m.Position end
	t:Show("Clap", m and m.Model, aim)
	-- (whatever the three don't use: far ones they can't reach, a flyer, a wall in the way)
	t:Blast(aim, Y.Clap, t:Budget(t.A.Every * math.max(1 - Y.Share * #t:Helpers(), 0.1)))
	return true
end

function GenieLamp.Act(t)
	return WISH[t.Wish](t) and t.A.Every or nil
end

---------------------------------------------------------------- piloted
local Pilot = {}
GenieLamp.Pilot = Pilot

local function rub(t, now) -- back into the lamp
	t.Rubs, t.RubFrom, t.OutAt = 0, now, nil
	t:Set("Rub", 0)
end

function Pilot.Start(t, p)
	sendHome(t)
	t.Rubbed, t.WishedAt, t.AimAt, t.Hand = {}, -1, 0, t.Hand or 1
	PilotMoves.Stroke(t.Rubbed, p.X, t.A.Pilot.Stroke)
	rub(t, os.clock())
	t:Show("Offer", t.Slept or 0)
end
function Pilot.Rest(t)
	t.Slept, t.OutAt = nil, nil
	t:Set("Rub", nil)
end

-- where a wish would come, and how many it would catch
local function spots(t, w)
	local points = {}
	for _, m in ipairs(t:Seen(w.Reach)) do table.insert(points, m.Position) end
	return PilotMoves.Spots(points, w.Radius, w.Count)
end

local GRANT = {}
function GRANT.Fist(t, P, w, list, shot)
	local at = t:Ground(list[1].X, list[1].Z)
	t.Hand = -t.Hand
	t:Show("Fist", at, P.Warn, t.Hand)
	t:Later(P.Warn, function()
		t:Show("Hit", at, w.Radius, (t:Blast(at + V3(0, 1, 0), w.Radius, shot.Total, { Shot = shot, From = at + V3(0, 30, 0) })))
		t:Done(shot)
	end)
end
function GRANT.Anvils(t, P, w, list, shot)
	for i, s in ipairs(list) do
		local at = t:Ground(s.X, s.Z)
		t:Later((i - 1) * P.Apart, function() t:Show("Anvil", at, P.Fall) end)
		t:Later((i - 1) * P.Apart + P.Fall, function()
			t:Show("Clang", at, (t:Blast(at + V3(0, 1, 0), w.Radius, shot.Total / #list, { Shot = shot, From = at + V3(0, 20, 0) })))
			if i == #list then t:Done(shot) end
		end)
	end
end
function GRANT.You(t, P, w, list, shot)
	local down = {}
	for i, s in ipairs(list) do down[i] = t:Ground(s.X, s.Z) end
	t:Show("Trio", down, P.Leap)
	for n = 1, P.Whirls do
		t:Later(P.Leap + (n - 1) * P.Whirl, function()
			for _, at in ipairs(down) do t:Blast(at + V3(0, 1, 0), w.Radius, shot.Total / #down / P.Whirls, { Shot = shot, From = at }) end
			if n == P.Whirls then t:Done(shot) end
		end)
	end
end

local function grant(t, p, now, i, himself)
	local P = t.A.Pilot
	local w = P.Wishes[i]
	local list, n = spots(t, w)
	local best = n
	for k, o in ipairs(P.Wishes) do
		if k ~= i and k ~= t.Slept then best = math.max(best, (select(2, spots(t, o)))) end
	end
	local fit = best > 0 and n / best or 1
	local well = best > 0 and math.clamp((fit - P.Poor) / (P.Fits - P.Poor), 0, 1) or p.Skill
	if himself then
		p:Score(0, P.Score.Waited)
	else
		p:Score(1 - (t.OutAt - t.RubFrom - P.Quick) / (P.Slow - P.Quick), P.Score.Rub)
		p:Score(well, P.Score.Wish)
	end
	t.Slept, t.WishedAt = i, now
	t:Show("Granted", i, well, himself == true)
	local shot = t:Shot(t:Budget(p:Due(t)))
	if #list > 0 then GRANT[w.Key](t, P, w, list, shot) else t:Done(shot) end
	rub(t, now)
	t:Show("Offer", i)
end

function Pilot.Press(t, p, now)
	local P = t.A.Pilot
	-- (the last strokes may still be on their way here)
	if t.Rubs < P.Rubs - 2 or now - t.WishedAt < P.Least then return end
	local i = p.X < -P.Sides and 1 or p.X > P.Sides and 3 or 2
	if i == t.Slept then return end
	t.OutAt = t.OutAt or now
	grant(t, p, now, i)
end

function Pilot.Step(t, p, now)
	local P = t.A.Pilot
	if not t.OutAt then
		if PilotMoves.Stroke(t.Rubbed, p.X, P.Stroke) then
			t.Rubs += 1
			t:Set("Rub", math.min(t.Rubs / P.Rubs, 1))
			if t.Rubs >= P.Rubs then t.OutAt = now end
		end
	else
		PilotMoves.Stroke(t.Rubbed, p.X, P.Stroke)
		if now - t.OutAt > P.Patience then grant(t, p, now, t.Slept == 2 and 3 or 2, true) end
	end
	-- he looks at the crowd
	if now >= t.AimAt then
		t.AimAt = now + 0.15
		local x, z, n = 0, 0, 0
		for _, m in ipairs(t:Seen()) do x, z, n = x + m.Position.X, z + m.Position.Z, n + 1 end
		if n > 0 then t:Aim(V3(x / n, t.Foot.Y, z / n)) end
	end
end

return GenieLamp
