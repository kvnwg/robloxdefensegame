-- BigDie: the Dice Thrower's die while somebody pilots it (Controllers.TurretShows.DiceThrower and TurretPilots.DiceThrower; how it lies and rolls:
-- Util.DieRoll), and the big hand that cheats a little.
--   Props(show, pips)              Hand and Card1 to Card6, into show.Props (pips = where the dots of a number are)
--   Toss(s, no, L, actor, foot)    it flies out of the cup -> d, for s.Dice[no]; d.Top follows L
--   Pose(s, d, now) -> its CFrame, its size (0 to 1); the thuds and the dust come by themselves
--   Hand(s, d, side, now, push)    the hand is beside that side of it (push = when it pushed last); Hand(s): away
--   Card(s, d, n, now)             the number that would come up, over the die; Card(s): away
local RS = game:GetService("ReplicatedStorage")
local DieRoll = require(RS.Shared.Util.DieRoll)
local PilotMath = require(RS.Shared.Util.PilotMath)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local UP = Vector3.yAxis
local GLOVE, SEAM, SLEEVE, GOLD, INK = hex("fffaf0"), hex("d9d2c4"), hex("8d47e0"), hex("ffd35f"), hex("3a2a1c")
local DUST, GRASS = hex("e2d8c0"), hex("7fae4a")
local TURNS = 2       -- turns in the air
local HIGH = 3        -- studs over the straight line, at least (higher and it leaves the pilot's picture)
local SHOVE = 0.26    -- seconds a push of the hand takes

local BigDie = {}

function BigDie.Props(P, pips)
	-- a cartoon glove that points along -Z: its finger tip at 0, 0, 0
	P.Hand = function(k)
		k:Box(nil, "Glove", 0, 0, 0.5, 0.56, 0.56, 1, GLOVE)              -- the finger
		k:Box(nil, "Glove", 0, 0, 0.03, 0.44, 0.44, 0.24, GLOVE)
		k:Box(nil, "Glove", 0, -0.1, 1.72, 1.9, 1, 1.5, GLOVE)            -- the hand
		for i = -1, 1 do k:Box(nil, "Glove", i * 0.58, -0.5, 1.16, 0.52, 0.56, 0.84, GLOVE) end -- (the others are curled up)
		k:Box(nil, "Glove", -1.1, 0.34, 1.5, 0.46, 0.5, 1.1, GLOVE, { ry = 28, rx = 18 }) -- the thumb
		for i = -1, 1 do k:Box(nil, "Seam", i * 0.46, 0.41, 1.85, 0.12, 0.06, 0.9, SEAM) end
		k:Box(nil, "Cuff", 0, -0.1, 2.6, 2.3, 1.36, 0.42, GOLD)
		k:Box(nil, "Sleeve", 0, -0.1, 3.2, 1.9, 1.12, 0.9, SLEEVE)
	end
	-- a card with a number of dots, facing +Z, 1 across
	for n, list in ipairs(pips) do
		P["Card" .. n] = function(k)
			k:Box(nil, "Frame", 0, 0, 0, 1.06, 1.06, 0.1, INK)
			k:Box(nil, "Face", 0, 0, 0.05, 0.94, 0.94, 0.08, n == 6 and GOLD or GLOVE)
			for _, p in ipairs(list) do k:Box(nil, "Dot", p[1] * 0.27, -p[2] * 0.27, 0.1, 0.2, 0.2, 0.06, INK) end
		end
	end
end

function BigDie.Toss(s, L, actor, foot)
	local d = { A = actor, L = L, T0 = s.At, Foot = foot, Half = L.Size / 2, Full = L.Size, Top = DieRoll.Top(L), Heard = -1, From = s:Point("Cup", 0, 4.7, -0.9) }
	d.At = d.From
	local to = foot + V3(L.X, L.Size / 2, L.Z)
	local flat = V3(to.X - d.From.X, 0, to.Z - d.From.Z)
	d.To, d.High = to, HIGH + flat.Magnitude * 0.07
	d.Axis = UP:Cross(PilotMath.Dir(L.Yaw))
	return d
end

-- it comes down on something
local function thud(s, d, at, hard)
	local floor = s:Ground(at.X, at.Z)
	s:Sound(hard and "DiceLand" or "DiceRattle", floor, not hard and { Speed = 0.7, Volume = 1.4 } or nil)
	s:Ring(floor, d.Half * (hard and 2.1 or 1.7), 0.32, DUST, hard and 2.4 or 1.6)
	s:Dust(floor + UP, hard and 6 or 4, DUST, 2.2)
	s:Burst(floor + UP * 0.5, { DUST, GRASS }, hard and 9 or 5, { Speed = 11, Up = 2.6, Size = 0.55, Life = 0.55, Ground = floor.Y })
	s:Shake(hard and 0.5 or 0.28, 0.2, at)
	if d.OnThud then d.OnThud(hard) end
end

function BigDie.Pose(s, d, now)
	local L = d.L
	local t = now - L.T0
	d.Top = DieRoll.Top(L)
	if t < L.Air then
		local k = math.max(t / L.Air, 0)
		local grow = math.min(0.4 + k * 1.6, 1)
		local at = d.From:Lerp(d.To, k) + UP * (4 * d.High * k * (1 - k))
		d.At = at
		return CF(at) * CFrame.fromAxisAngle(d.Axis, -(1 - k) * TURNS * 2 * math.pi) * DieRoll.Pose(L, now, Vector3.zero, 0).Rotation, grow
	end
	local down = 0
	for _, tip in ipairs(L.Tips) do if now >= tip.End then down += 1 end end
	local cf = DieRoll.Pose(L, now, d.Foot, d.Half)
	d.At = cf.Position
	if down > d.Heard then
		thud(s, d, cf.Position, d.Heard < 0)
		d.Heard = down
	end
	return cf, 1
end

function BigDie.Hand(s, d, side: number?, now: number?, push: number?)
	if not d then
		s:Free(s.HandA)
		s.HandA, s.HandCF = nil, nil
		return
	end
	if not s.HandA then
		s.HandA = s:Actor("Hand", 0) or nil
		s.HandT = now
	end
	local a = s.HandA
	if not a then return end
	local x, z = DieRoll.At(d.L, now)
	local dir = PilotMath.Dir(d.L.Yaw)
	local out = side == 1 and dir or side == 2 and V3(-dir.Z, 0, dir.X) or side == 3 and -dir or V3(dir.Z, 0, -dir.X)
	local k = push and math.clamp((now - push) / SHOVE, 0, 1) or 1
	local shove = k < 1 and sin(k * math.pi) or 0
	-- the finger tip: at the upper edge of that side, tapping at it; a push goes right through
	local gap = 0.9 + 0.45 * sin(now * 9) - 2.6 * shove
	local tip = d.Foot + V3(x, 0, z) + out * (d.Half + gap) + UP * (d.Half * 1.45 + 0.8 * shove)
	local want = CFrame.lookAt(tip, tip - out - UP * (0.35 - 0.6 * shove))
	local dt = math.clamp(now - (s.HandT or now), 0, 0.1)
	s.HandT = now
	s.HandCF = s.HandCF and s.HandCF:Lerp(want, 1 - math.exp(-24 * dt)) or want
	a.CF = s.HandCF
	a.Size += (1.75 - a.Size) * (1 - math.exp(-20 * dt))
end

function BigDie.Card(s, d, n: number?, now: number?)
	if s.CardN ~= n or not d then
		s:Free(s.CardA)
		s.CardA, s.CardN = nil, nil
	end
	if not d or not n then return end
	if not s.CardA then
		s.CardA, s.CardN, s.CardT = s:Actor("Card" .. n, 0) or nil, n, now
	end
	if not s.CardA then return end
	local k = math.min((now - s.CardT) / 0.14, 1)
	local at = d.At + UP * (d.Half * 1.6 + 1.7 + 0.2 * sin(now * 5))
	local eye = workspace.CurrentCamera.CFrame
	s.CardA.CF = CFrame.lookAt(at, at - eye.LookVector, eye.UpVector) * CF(0, 0, 0) * ANG(0, math.pi, 0) * ANG(0, 0, rad(4) * sin(now * 7))
	s.CardA.Size = 2.8 * (1 + 0.35 * sin(k * math.pi)) * math.min(k * 2, 1)
end

return BigDie
