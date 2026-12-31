-- Wobbly Tube Man (Shared.Turrets.TubeMan): flops now one arm, now the other over the monsters: the nearest mostly, every
-- third time just anybody. The end of the arm lands flat and hits what is under it.
-- Shows: Flop(which arm: 1 right, 2 left; where the hand lands, where the part of the arm that lies flat begins, seconds).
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

return TubeMan
