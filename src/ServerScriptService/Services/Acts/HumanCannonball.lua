-- Human Cannonball (Shared.Turrets.HumanCannonball): fires whoever climbed into it (t:Ride) at their aim: one big slam where they land.
-- Nobody in it, or nowhere safe to land near there: the dummy flies into the crowd, slams down and bounces on for a second one.
-- Shows: Fire(where it comes down, where it bounces to or false, seconds in the air, studs high, is it a player, seconds to the next).
-- Piloted (Act.Pilot): you are the shot, again and again (t:Trip, Services.HumanShot: out, down with a slam, back on the rope). One flight is one
-- click, one place to steer to and as many somersaults as you dare; it counts by how many you found of the thickest place there was and how many
-- somersaults you finished of those there was time for. Who does nothing isn't fired: then the dummy goes, past their ears.
-- Shows: Boom(seconds in the air), Slam(where, studs wide, somersaults, on your feet), Home(), Cough(); state Act_Out = the pilot is out on the rope.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local RideMath = require(game:GetService("ReplicatedStorage").Shared.Util.RideMath)
local HumanCannonball = {}

function HumanCannonball.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Slam)
	if not aim then return nil end
	t:Aim(aim)
	local shot = t:Shot(t:Budget(A.Every))
	local you = t:Ride(aim, A.High, A.Fly)
	if you then
		t:Show("Fire", you, false, A.Fly, A.High, true, A.Every)
		t:Later(A.Fly, function()
			t:Blast(you, A.You, shot.Total, { Shot = shot, Kind = "Crash" })
			t:Done(shot)
		end)
		return A.Every
	end
	if m and not t:Manned() then aim = ActAim.Crowd(t, m, A.Slam, A.Fly) end
	local at = t:Ground(aim.X, aim.Z)
	-- it bounces on to where the most of them are, never back at the castle and not into a wall
	local out, most, on = Vector3.new(at.X - t.Foot.X, 0, at.Z - t.Foot.Z), -1, at
	out = out.Magnitude > 0.1 and out.Unit or Vector3.new(0, 0, -1)
	for _, deg in ipairs({ 0, 45, -45, 90, -90 }) do
		local a = math.rad(deg)
		local way = t:Path(at, Vector3.new(out.X * math.cos(a) - out.Z * math.sin(a), 0, out.X * math.sin(a) + out.Z * math.cos(a)), A.Bounce, 1, 0)
		local to = ActPath.At(way, ActPath.Length(way))
		local n = #t:Near(to, A.Bump)
		if n > most then most, on = n, to end
	end
	t:Show("Fire", at, on, A.Fly, A.High, false, A.Every)
	t:Later(A.Fly, function() t:Blast(at, A.Slam, shot.Total * A.First, { Shot = shot, Kind = "Crash" }) end)
	t:Later(A.Fly + A.Hop, function()
		t:Blast(on, A.Bump, shot.Left, { Shot = shot, Kind = "Crash" })
		t:Done(shot)
	end)
	return A.Every
end

---------------------------------------------------------------- its pilot
local Pilot = {}
HumanCannonball.Pilot = Pilot

function Pilot.Start(t)
	t.Air = t.Air or { Ready = 0 }
	t.Air.Want = nil -- (when a click came too soon)
end

-- how good a place it is: how many are in reach of it, out of the most one could have had
local function found(t, spot: Vector3): number
	local _, _, most = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, t.A.You)
	return math.clamp(#t:Near(spot, t.A.You) / math.max(most, 1), 0, 1)
end

local function slam(t, p, spot: Vector3, seconds: number, flips: number, clean: boolean)
	local A, P = t.A, t.A.Pilot
	t:Show("Slam", spot, A.You, flips, clean)
	if not p.Playing then return end
	local good = found(t, spot)
	t:Blast(spot, A.You, p:Due(t), { Kind = "Crash" })
	if clean then
		local J = P.Toss
		for _, m in ipairs(t:Near(spot, A.You)) do
			local d = Vector3.new(m.Position.X - spot.X, 0, m.Position.Z - spot.Z)
			if m.Health > 0 then t:Move(m, m.Ground + (d.Magnitude > 0.1 and d.Unit or Vector3.zero) * J[1], J[2] + J[3] * flips, J[4]) end
		end
	end
	local W = P.Score
	local well = good * W.Aim
	if clean then
		well += (1 - W.Aim) * math.min(flips / math.floor((seconds - 0.1) / P.Flip), 1) * (good > 0 and 1 or 0)
	else
		well *= W.Belly
	end
	p:Score(well, W.Weight)
end

function Pilot.Press(t, p, now)
	local air, P = t.Air, t.A.Pilot
	if air.Trip then
		if not air.Trip:Flip() then air.Want = now end
		return
	end
	if now < air.Ready then air.Want = now return end
	air.Want = nil
	local far = math.sqrt(p.X * p.X + p.Y * p.Y)
	local s = RideMath.Lasts(far, t.Range, P.Air)
	local function over()
		air.Trip, air.Ready = nil, os.clock() + P.Load
		t:Set("Out", nil)
	end
	air.Trip = t:Trip(t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y), RideMath.Lasts(far, t.Range, P.High), s, {
		Speed = P.Speed, Lock = P.Lock, Flip = P.Flip, Stay = P.Stay, Flat = P.Flat, Back = P.Back, Hop = P.Hop,
		Down = function(spot, flips, clean) slam(t, p, spot, s, flips, clean) end,
		Home = function() over() t:Show("Home") end, Gone = over,
	})
	if air.Trip then
		t:Aim(air.Trip.Spot)
		t:Set("Out", true)
		t:Show("Boom", s)
	else
		air.Ready = now + 0.4
		t:Show("Cough")
	end
end

function Pilot.Step(t, p, now, dt)
	local at, air = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y), t.Air
	if air.Want and not air.Trip and now >= air.Ready then
		if now - air.Want < t.A.Pilot.Early then Pilot.Press(t, p, now) end
		air.Want = nil
	end
	if t.Air.Trip then t.Air.Trip:Steer(at, dt) else t:Aim(at) end
end

return HumanCannonball
