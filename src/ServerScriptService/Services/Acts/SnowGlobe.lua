-- Snow Globe (Shared.Turrets.SnowGlobe): snow clouds fly from it and burst over the crowd; every Act.ShakeEvery seconds a dome of glass
-- comes down over the thickest of it and the lane in there is upside down: who his Grit lets go falls up (held, kind "Upside",
-- drawn by TurretFx.Held), bumps his head on the glass, and falls down again. The ground stays where it is. Who is too heavy
-- (bosses, Tanks) gets the same hits from the snow.
-- Piloted (Act.Pilot): the pilot puts the globe over a place (the button goes down: down is up), shakes it (Util.PilotMoves Shake), and lets go: bang. All
-- that isn't used up by the shaking goes into the bang.
-- Shows: Grab(where), Rattle(to which side: x, z; how many shakes), Bang(where, monsters under it, shakes, how good); Snow(from, to, seconds); Flurry(where, monsters hit); Shake(where, seconds until it turns over, seconds they are up); Bump(where, monsters hit);
--   Fall(where, monsters hit).
local V3 = Vector3.new
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim, PilotMoves = require(Util.ActAim), require(Util.PilotMoves)
local SnowGlobe = {}

function SnowGlobe.Start(t)
	t.Next, t.Busy = os.clock() + 2, 0
end
function SnowGlobe.WaveStart(t)
	t.Next = os.clock() + 2
end

local function living(list)
	local out = {}
	for _, m in ipairs(list) do if m.Health > 0 then table.insert(out, m) end end
	return out
end

local function shake(t, now, m, aim)
	local A = t.A
	if m then aim = ActAim.Crowd(t, m, A.Radius, A.Warn) end
	t:Aim(aim)
	local at = t:Ground(aim.X, aim.Z)
	t.Next, t.Busy = now + A.ShakeEvery, now + A.Warn + A.Up
	local shot = t:Shot(t:Budget(A.ShakeEvery * t._rate) * A.ShakeShare) -- (however fast it is, it turns over no oftener, so that it holds nobody longer: each is worth more)
	t:Show("Shake", at, A.Warn, A.Up)
	t:Later(A.Warn, function()
		local list = t:Near(at + V3(0, 1, 0), A.Radius)
		for _, o in ipairs(list) do t:Hold(o, "Upside", A.Up) end
		t:Later(A.Up * 0.35, function()
			t:Show("Bump", at, (t:Share(living(list), shot.Total * A.TopShare, { Shot = shot, From = at })))
		end)
		t:Later(A.Up, function()
			t:Show("Fall", at, (t:Share(living(list), shot.Left, { Shot = shot, Kind = "Snow", From = at + V3(0, 30, 0) })))
			t:Done(shot)
		end)
	end)
end

function SnowGlobe.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return nil end
	if now >= t.Next then
		shake(t, now, m, aim)
		return A.Every
	end
	-- (while it is upside down the snow comes out of it by itself; the head stays on the lane it shakes)
	local from = now < t.Busy and t.Pos + V3(0, 4, 0) or t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, A.SnowRadius, A.SnowFly) end
	local at = t:Ground(aim.X, aim.Z)
	t:Show("Snow", from, at, A.SnowFly)
	local spend = t:Budget(A.Every) * A.SnowShare
	t:Later(A.SnowFly, function()
		t:Show("Flurry", at, (t:Blast(at + V3(0, 1, 0), A.SnowRadius, spend, { Kind = "Snow", From = at + V3(0, 20, 0) })))
	end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
SnowGlobe.Pilot = Pilot

local function under(t, at)
	return t:Near(at + V3(0, 1, 0), t.A.Radius)
end

local function grab(t, p, now)
	local P, at = t.A.Pilot, p:Spot(t)
	local G = { At = at, From = now, Hand = {}, Shakes = 0, NextAt = 0, Save = 0, Up = {} }
	PilotMoves.Shake(G.Hand, p.X, p.Y, P.Stroke)
	t.Hand, t.Want = G, nil
	t:Aim(at)
	t:Show("Grab", at)
	-- (it is put over them three times as often as it turns the lane over by itself: only those in the middle fall up, so that they are held no longer for it)
	local list = under(t, at)
	table.sort(list, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	for i = 1, math.min(#list, math.max(math.ceil(#list * P.Lift), P.LiftLeast)) do
		if t:Hold(list[i], "Globe", P.Up + P.Fall) > 0 then table.insert(G.Up, list[i]) end
	end
end

-- as many as the best place within reach has
local function most(t)
	local points = {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	local _, n = PilotMoves.Spots(points, t.A.Radius, 1)
	return math.max(n, 1)
end

local function bang(t, p, now)
	local G, A, P = t.Hand, t.A, t.A.Pilot
	t.Hand, t.Ready = nil, now + P.Fall + P.Next
	for _, m in ipairs(G.Up) do if m.Health > 0 then t:Unhold(m, P.Fall) end end
	local n = 0
	for _, m in ipairs(under(t, G.At)) do if (m.Position - G.At).Magnitude <= A.Radius + 1 then n += 1 end end
	-- (how many of those it could have had, and how well it was shaken; half of them is no half good job)
	local good = math.min(n / most(t), 1) ^ P.Sharp * (0.1 + 0.9 * math.min(G.Shakes / P.Shakes, 1))
	t:Show("Bang", G.At, n, G.Shakes, math.round(good * 100) / 100)
	local shot = t:Shot(t:Budget(p:Due(t) + G.Save))
	t:Later(P.Fall, function()
		t:Share(living(under(t, G.At)), shot.Left, { Shot = shot, Kind = "Snow", From = G.At + V3(0, 30, 0) })
		t:Done(shot)
	end)
	if p.Playing then p:Score(good, n > 0 and P.Score.Slam or P.Score.Miss) end
end

function Pilot.Start(t)
	t.Hand, t.Want, t.Ready = nil, nil, 0
end
function Pilot.Rest(t, p)
	if t.Hand then bang(t, p, os.clock()) end
	t.Want, t.Next = nil, os.clock() + 0.4
end

function Pilot.Press(t, p, now)
	if t.Hand then return end
	if now >= t.Ready then grab(t, p, now) else t.Want = now end
end
function Pilot.Release(t, p, now)
	t.Want = nil
	if t.Hand then t.Hand.Let = true end
end

function Pilot.Step(t, p, now)
	local P, G = t.A.Pilot, t.Hand
	if not G then
		if t.Want and now >= t.Ready then grab(t, p, now) else t:Aim(p:Spot(t)) end
		return
	end
	if PilotMoves.Shake(G.Hand, p.X, p.Y, P.Stroke) and now >= G.NextAt and G.Shakes < 3 * P.Shakes then
		G.Shakes += 1
		G.NextAt = now + P.Gap
		t:Show("Rattle", math.round(G.Hand.X * 100) / 100, math.round(G.Hand.Z * 100) / 100, G.Shakes)
		local due = p:Due(t)
		G.Save += due * (1 - P.Rattle)
		t:Share(living(under(t, G.At)), t:Budget(due * P.Rattle), { Kind = "Snow", From = G.At + V3(0, 15, 0) })
	end
	if G.Let and now >= G.From + P.Least or now >= G.From + P.Up then bang(t, p, now) end
end

return SnowGlobe
