-- SoldierPoses: how the Barracks' little soldiers move (Controllers.SoldierController animates them; the numbers are
-- here, as plain functions, so they can be checked outside Studio: tools/barracks/harness.luau poses).
--
-- Joints (Services.SoldierModels): HipL, HipR, Waist, ShoulderL, ShoulderR, Wrist. Every pivot is lined up with the
-- soldier's axes (front = -Z), so a pose is a few numbers ("channels"; radians, studs before the soldier's scale):
--   RX / LX   right / left shoulder: + swings the arm forward and up    RZ / LZ  + lifts it out to the side
--   WR        wrist: + tips the weapon back, - tips it forward / down
--   WX        waist: + leans back, - leans forward                       WY  waist: + turns to the left
--   F         upper body forward (studs)        D   upper body down (studs: a dip into a blow)
--   HL / HR   hips: + swings the leg forward
-- A weapon's angle (up from straight ahead, in degrees) = its rest tilt (SoldierModels: spear 78, sword 64, hammer
-- 74, greatsword 60) + RX + WX + WR. The attack poses below were set with that rule and checked in renders
-- (docs/design-review/barracks/).

local SoldierPoses = {}

-- One swing per look (model attribute Attack): Wind is the pose at the top of the wind-up, Strike the blow.
SoldierPoses.Attacks = {
	-- Militia: a spear thrust. Drawn back level, then a lunge that drives it straight out.
	Thrust = {
		Wind = { RX = -0.3, WR = -0.95, WX = 0.1, WY = -0.3, F = -0.25, LX = 0.5, HL = 0.25, HR = -0.25 },
		Strike = { RX = 0.75, WR = -1.85, WX = -0.28, WY = 0.18, F = 0.55, LX = 0.15, HL = 0.5, HR = -0.4 },
	},
	-- Footman, Knight: an overhead chop. The sword raised high and tipped back, the shield up, then down and through.
	Chop = {
		Wind = { RX = 2.2, WR = -0.82, WX = 0.12, WY = -0.15, F = -0.1, LX = 0.45, HL = 0.2, HR = -0.15 },
		Strike = { RX = 1.1, WR = -2.35, WX = -0.3, WY = 0.12, F = 0.35, LX = 0.25, HL = 0.4, HR = -0.3 },
	},
	-- Paladin: a warhammer smash. The hammer high over the shoulder, the body rising, then a dip into the blow.
	Smash = {
		Wind = { RX = 2.5, WR = -1.9, WX = 0.2, WY = -0.1, F = -0.15, D = -0.05, LX = 0.6, LZ = 0.3, HL = 0.25, HR = -0.2 },
		Strike = { RX = 0.95, WR = -2.05, WX = -0.42, WY = 0.1, F = 0.4, D = 0.18, LX = 0.2, HL = 0.45, HR = -0.35 },
	},
	-- Champion: a greatsword sweep. Held level, the body wound to the right, then a cut across to the left.
	Sweep = {
		Wind = { RX = 1.3, WR = -2.2, WX = 0.05, WY = -0.9, F = -0.1, LX = 0.3, LZ = 0.45, HL = 0.2, HR = -0.25 },
		Strike = { RX = 1.25, WR = -2.3, WX = -0.15, WY = 0.8, F = 0.25, LX = 0.15, LZ = 0.6, HL = 0.4, HR = -0.3 },
	},
}

-- Seconds of a swing: wind-up, the blow, held, then back. The hit lands (spark, sound) at Wind + Strike.
SoldierPoses.Timing = { Wind = 0.13, Strike = 0.07, Hold = 0.06, Recover = 0.26 }

-- Standing ready while in a fight (blended in while it has struck in the last few seconds).
SoldierPoses.Guard = { RX = 0.22, WR = -0.25, LX = 0.4, WX = -0.06, HL = 0.16, HR = -0.12, D = 0.04 }

-- Hit taken: the body rocks back and the shield comes up, fading over Seconds.
SoldierPoses.Flinch = { Seconds = 0.24, Pose = { WX = 0.22, LX = 0.35, RX = -0.15, D = 0.05 } }

SoldierPoses.Walk = { Leg = 0.55, Arm = 0.42, WeaponArm = 0.16, Twist = 0.07, Lean = -0.07, Bob = 0.07 }

local CHANNELS = { "RX", "RZ", "WR", "LX", "LZ", "WX", "WY", "F", "D", "HL", "HR" }
SoldierPoses.Channels = CHANNELS

local function easeOut(k) return 1 - (1 - k) * (1 - k) end
local function smooth(k) return k * k * (3 - 2 * k) end

-- out[ch] += pose[ch] * w for every channel of pose
local function add(out, pose, w)
	if not pose or w == 0 then return end
	for ch, v in pairs(pose) do out[ch] = (out[ch] or 0) + v * w end
end
SoldierPoses.Add = add

-- the swing of kind `kind` t seconds after it started (speed > 1 swings faster): adds into out; returns false once
-- the swing is over, and whether the blow has landed (t past Wind + Strike)
function SoldierPoses.Attack(out, kind, t, speed)
	local a = SoldierPoses.Attacks[kind] or SoldierPoses.Attacks.Chop
	local T = SoldierPoses.Timing
	t = t * (speed or 1)
	local w1, w2, w3 = T.Wind, T.Wind + T.Strike, T.Wind + T.Strike + T.Hold
	local total = w3 + T.Recover
	if t < 0 or t >= total then return false, t >= w2 end
	if t < w1 then
		add(out, a.Wind, easeOut(t / w1))
	elseif t < w2 then
		local k = easeOut((t - w1) / T.Strike)
		add(out, a.Wind, 1 - k)
		add(out, a.Strike, k)
	elseif t < w3 then
		add(out, a.Strike, 1)
	else
		add(out, a.Strike, 1 - smooth((t - w3) / T.Recover))
	end
	return true, t >= w2
end

-- walking: phase (radians, one stride = 2 pi), amount 0..1 (how fast, of a full walk)
function SoldierPoses.WalkPose(out, phase, amount)
	if amount <= 0 then return end
	local W = SoldierPoses.Walk
	local s = math.sin(phase)
	out.HL = (out.HL or 0) + s * W.Leg * amount
	out.HR = (out.HR or 0) - s * W.Leg * amount
	out.LX = (out.LX or 0) - s * W.Arm * amount
	out.RX = (out.RX or 0) + s * W.WeaponArm * amount
	out.WY = (out.WY or 0) + s * W.Twist * amount
	out.WX = (out.WX or 0) + W.Lean * amount
	out.D = (out.D or 0) + math.abs(s) * W.Bob * amount
end

-- standing still: a slow breath (t seconds; seed spreads the soldiers out of step)
function SoldierPoses.Idle(out, t, seed)
	local b = math.sin(t * 2.1 + (seed or 0))
	out.WX = (out.WX or 0) + 0.015 * b
	out.LX = (out.LX or 0) + 0.02 * b
	out.RX = (out.RX or 0) - 0.015 * b
	out.D = (out.D or 0) + 0.012 * (1 + b) * 0.5
end

-- channels -> joint transforms: out.HipL ... out.Wrist (CFrames; joints the model lacks are skipped by the caller)
local ANG, CF, YXZ = CFrame.Angles, CFrame.new, CFrame.fromEulerAnglesYXZ
function SoldierPoses.Joints(p, scale, into)
	into = into or {}
	scale = scale or 1
	into.HipL = ANG(p.HL or 0, 0, 0)
	into.HipR = ANG(p.HR or 0, 0, 0)
	into.Waist = CF(0, -(p.D or 0) * scale, -(p.F or 0) * scale) * YXZ(p.WX or 0, p.WY or 0, 0)
	into.ShoulderL = ANG(p.LX or 0, 0, -(p.LZ or 0))
	into.ShoulderR = ANG(p.RX or 0, 0, p.RZ or 0)
	into.Wrist = ANG(p.WR or 0, 0, 0)
	return into
end

return SoldierPoses
