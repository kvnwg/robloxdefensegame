-- Wobbly Tube Man (Shared.Turrets.TubeMan): flops now one arm, now the other over the monsters: the nearest mostly, every
-- third time just anybody. The end of the arm lands flat and hits what is under it.
-- Shows: Flop(which arm: 1 right, 2 left; where the hand lands, where the part of the arm that lies flat begins, seconds).
-- Piloted (Act.Pilot): the lever swings him left and right. Every change of side brings that side's arm down on the thick of the crowd
-- there. Turned round just when it has landed he swings on, longer and fatter arms, quicker (Skill); turned round too soon he ties himself
-- in a knot. Which way is the middle he finds himself: he turns slowly to the crowd.
-- Shows: Swing(side: 1 right, -1 left; hand, bend, seconds, how good the swing is 0-1), Knot(seconds).
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local TubeMan = {}

function TubeMan.Start(t)
	t.N = 0
end

function TubeMan.Act(t)
	local A = t.A
	local target, aim = t:Pick("Closest")
	if not aim then return nil end
	t.N += 1
	if t.N % A.Wild == 0 and not t:Manned() then
		local list = t:Seen()
		target = list[math.random(#list)]
		aim = target.Position
	end
	-- where it will be when the arm is down
	if target and target.Facing and not target.Target then aim += target.Facing * (target.Speed * A.Swing) end
	t:Aim(aim)
	local hand = t:Ground(aim.X, aim.Z)
	local off = V3(hand.X - t.Foot.X, 0, hand.Z - t.Foot.Z)
	local far = math.max(off.Magnitude, 0.1)
	local bend = hand - off / far * math.min(A.Arm, far * 0.6)
	t:Show("Flop", t.N % 2 + 1, hand, bend, A.Swing)
	t:Later(A.Swing, function() t:Share(t:Along(bend, hand, A.Width), t:Budget(A.Every), { From = hand }) end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
TubeMan.Pilot = Pilot

function Pilot.Start(t)
	t.Way, t.Side, t.DownAt, t.FreeAt, t.AimAt = PilotMath.Yaw(t.Front), nil, -1, 0, 0
end

-- where he faces: the middle of the crowd, turning slowly
local function face(t, now, dt)
	local x, z, n = 0, 0, 0
	for _, m in ipairs(t:Seen()) do
		local dx, dz = m.Position.X - t.Foot.X, m.Position.Z - t.Foot.Z
		local far = math.max(math.sqrt(dx * dx + dz * dz), 1)
		x, z, n = x + dx / far, z + dz / far, n + 1
	end
	if n > 0 and x * x + z * z > 0.04 * n * n then
		t.Way = PilotMath.Turn(t.Way, PilotMath.Yaw(V3(x, 0, z)), t.A.Pilot.Turn * dt)
	end
	if now >= t.AimAt then
		t.AimAt = now + 0.15
		t:Aim(t.Foot + PilotMath.Dir(t.Way) * 30)
	end
end

local function slap(t, p, side, now)
	local A, P = t.A, t.A.Pilot
	local skill = p.Skill
	local swing = P.Swing + (P.SwingQuick - P.Swing) * skill
	local there = {}
	for _, m in ipairs(t:Seen()) do
		local off = -math.deg(PilotMath.Wrap(PilotMath.Yaw(V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)) - t.Way)) * side -- (+: on that side)
		if off >= -P.Middle and off <= P.Side then table.insert(there, m) end
	end
	local target, aim = t:Pick("Pack", 6, there)
	if target then
		if target.Facing and not target.Target then aim += target.Facing * (target.Speed * swing) end
	else
		aim = t.Foot + PilotMath.Dir(t.Way - math.rad(40) * side) * P.Nobody
	end
	local hand = t:Ground(aim.X, aim.Z)
	local off = V3(hand.X - t.Foot.X, 0, hand.Z - t.Foot.Z)
	local far = math.max(off.Magnitude, 0.1)
	local bend = hand - off / far * math.min(P.Arm + (P.ArmMost - P.Arm) * skill, far * 0.7)
	hand += off / far * 1.5 * skill
	local inTime = t.Side ~= nil and now - t.DownAt <= P.InTime
	t.Side, t.DownAt = side, now + swing
	t:Show("Swing", side, hand, bend, swing, skill)
	t:Later(swing, function()
		local n = t:Share(t:Along(bend, hand, P.Width + (P.WidthMost - P.Width) * skill), t:Budget(p:Due(t)), { From = hand })
		if n == 0 then return end
		if inTime then p:Score(1, P.Score.InTime) else p:Score(P.Score.SlowIs, P.Score.Slow) end
	end)
end

function Pilot.Step(t, p, now, dt)
	local P = t.A.Pilot
	face(t, now, dt)
	local side = p.X > P.Over and 1 or p.X < -P.Over and -1 or nil
	if not side or side == t.Side or now < t.FreeAt then return end
	if now < t.DownAt - P.Early then
		-- the arm wasn't down yet: he is in a knot, and has to begin again
		t.Side, t.FreeAt = side, now + P.Knot
		p:Score(0, P.Score.Knot)
		t:Show("Knot", P.Knot)
		return
	end
	slap(t, p, side, now)
end

return TubeMan
