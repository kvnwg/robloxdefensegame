-- Shrink Lamp (Shared.Turrets.ShrinkLamp): its light glides over the lane after the thickest crowd and burns who stands in it, all
-- the time. Whoever it touches shrinks for Act.Tiny seconds, if his Grit can pay for it: slow legs, and everybody's hits on him count
-- half as much again (the act watches his health and pays that from its own purse, so it is part of its DPS). A player who runs
-- over a tiny one squashes it flat: a squeak and a hit, once each time it is tiny.
-- States: Spot = the middle of the light on the ground (it glides there at Act.Fly studs a second), or nil: the lamp is off.
-- Piloted (Act.Pilot): the pilot pulls a ring of light round them: Spot is its middle, state Wide its radius (nil: nobody plays it); show Zap(where,
--   radius, monsters in it, how good a fit it was from 0 to 1, a boss is in it, those that were tiny already and go flat (at most Pilot.Flat)).
-- Shows: Shrink(monsters that just shrank (at most 12)); Squeak(the monster, where).
-- On the monster (for every client, Data.TurretShow Attr): TinyUntil (server time) and TinyTo (share of its size).
local Players = game:GetService("Players")
local V3 = Vector3.new
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local Attr = require(RS.Shared.Data.TurretShow).Attr
local EnemyService = require(script.Parent.Parent.EnemyService)
local ShrinkLamp = {}

function ShrinkLamp.Start(t)
	t.Tiny, t.Count = {}, 0
end

local function grow(t, m)
	if not t.Tiny[m] then return end
	t.Tiny[m] = nil
	t.Count -= 1
	m.TinyBy = nil
end

function ShrinkLamp.Stop(t)
	for m in pairs(t.Tiny) do
		m.Model:SetAttribute(Attr.Tiny, nil)
		m.TinyBy = nil
	end
	table.clear(t.Tiny)
	t.Count = 0
end

local function shrink(t, m, now)
	local A = t.A
	if m.TinyBy or t.Count >= A.Most or now < (m.NextTiny or 0) or m.Held or m.Knock then return false end
	if not EnemyService:PayStop(m, A.Grit) then return false end -- (it has been held or stopped a lot lately)
	m.TinyBy, m.NextTiny = t.Obj, now + A.Tiny + A.Again
	t.Tiny[m] = { Until = now + A.Tiny, Was = m.Health }
	t.Count += 1
	t:Slow(m, A.Slow, A.Tiny)
	m.Model:SetAttribute(Attr.TinyTo, m.Data.IsBoss and A.BossTo or A.To)
	m.Model:SetAttribute(Attr.Tiny, math.floor((workspace:GetServerTimeNow() + A.Tiny) * 100) / 100)
	return true
end

-- (its own hits aren't counted again)
local function own(t, m)
	local r = t.Tiny[m]
	if r then r.Was = m.Health end
end

function ShrinkLamp.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Light)
	if not aim then
		t.Spot = nil
		t:Set("Spot", nil)
		return nil
	end
	if m and not t:Manned() then aim = ActAim.Crowd(t, m, A.Light, 0.2) end
	t.Goal = t:Ground(aim.X, aim.Z)
	if not t.Spot then t.Spot = t.Goal end
	t:Aim(t.Spot)
	local lit, new = {}, {}
	for _, o in ipairs(t:Near(t.Spot, A.Light)) do
		table.insert(lit, o)
		if shrink(t, o, now) then table.insert(new, o.Model) end
	end
	if #new > 0 then t:Show("Shrink", new) end
	t:Share(lit, t:Budget(A.Every * A.Share), { Kind = "Light" })
	for _, o in ipairs(lit) do own(t, o) end
	return A.Every
end

---------------------------------------------------------------- the pilot's ring
local Pilot = {}
ShrinkLamp.Pilot = Pilot

function Pilot.Start(t)
	t.Goal, t.Hoop = nil, nil
end
function Pilot.Rest(t)
	t.Hoop = nil
	t:Set("Wide", nil)
end

local function radius(t, at): number
	local P, h = t.A.Pilot, t.Hoop
	return math.clamp(V3(at.X - h.X, 0, at.Z - h.Z).Magnitude, P.Least, P.Wide)
end

function Pilot.Press(t, p) t.Hoop = p:Spot(t) end

function Pilot.Release(t, p, now)
	local at, P, A = t.Hoop, t.A.Pilot, t.A
	if not at then return end
	local r = radius(t, p:Spot(t))
	t.Hoop = nil
	local points = {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	local _, fit = PilotMoves.Hoop(points, at.X, at.Z, r, P)
	local most = PilotMoves.BestHoop(points, P)
	local list, new, flat, boss = t:Near(at, r), {}, {}, false
	for _, m in ipairs(list) do
		local tiny = t.Tiny[m]
		if tiny and not tiny.Flat and #flat < P.Flat and not m.Data.IsBoss then -- (tiny already: flat)
			tiny.Flat = true
			table.insert(flat, m.Model)
		elseif shrink(t, m, now) then
			table.insert(new, m.Model)
			boss = boss or m.Data.IsBoss == true
		end
	end
	local good = most > 0 and math.clamp((fit / most - P.Poor) / (P.Fits - P.Poor), 0, 1) or 0
	t:Show("Zap", at, math.round(r * 10) / 10, #list, math.round(good * 100) / 100, boss, flat)
	if #new > 0 then t:Show("Shrink", new) end
	local shot = t:Shot(t:Budget(p:Due(t)) * A.Share)
	t:Share(list, shot.Left, { Shot = shot, Kind = "Light" })
	t:Done(shot)
	for _, m in ipairs(list) do own(t, m) end
	if most > 0 then p:Score(good, #list > 0 and P.Score.Zap or P.Score.Miss) end
end

function Pilot.Step(t, p, now)
	local at = p:Spot(t)
	local r = t.Hoop and radius(t, at) or t.A.Pilot.Dim
	t.Spot = t.Hoop or at
	t:Aim(t.Spot)
	if now >= (t.LensAt or 0) then
		t.LensAt = now + 0.1
		t:Set("Spot", V3(math.round(t.Spot.X * 4) / 4, t.Spot.Y, math.round(t.Spot.Z * 4) / 4))
		t:Set("Wide", math.round(r * 2) / 2)
	end
end

-- somebody runs over one
local function squish(t, now)
	local A = t.A
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local p = root and root.Position
		if p then
			for m, r in pairs(t.Tiny) do
				local g = m.Ground
				if not r.Flat and not m.Data.IsBoss and not m.Data.Flying and math.abs(p.Y - g.Y - 3) < 4 and V3(p.X - g.X, 0, p.Z - g.Z).Magnitude < A.SquishReach then
					r.Flat = true
					t:Show("Squeak", m.Model, g)
					t:Hurt(m, A.Squish, { From = p })
					own(t, m)
				end
			end
		end
	end
end

function ShrinkLamp.Step(t, now, dt)
	local A = t.A
	if t.Spot and t.Goal then -- (nobody plays it)
		local d = V3(t.Goal.X - t.Spot.X, 0, t.Goal.Z - t.Spot.Z)
		if d.Magnitude > 0.3 then
			local p = t.Spot + d.Unit * math.min(d.Magnitude, A.Fly * dt)
			t.Spot = t:Ground(p.X, p.Z)
		end
		local sent = t.Sent
		if not sent or now >= t.SendAt and (sent - t.Spot).Magnitude > 0.6 then
			t.Sent, t.SendAt = t.Spot, now + 0.2
			t:Set("Spot", t.Spot)
		end
	else
		t.Sent = nil
	end
	for m, r in pairs(t.Tiny) do
		if now >= r.Until or m.Health <= 0 or not EnemyService:IsAlive(m) then
			grow(t, m)
		else
			local lost = r.Was - m.Health
			r.Was = m.Health
			if lost > 0 then
				t:Hurt(m, lost / math.max(t.Dps, 1e-9) * A.More, { Kind = "Light" })
				own(t, m)
			end
		end
	end
	if t.Count > 0 and now >= (t.Feet or 0) then
		t.Feet = now + 0.1
		squish(t, now)
	end
end

return ShrinkLamp
