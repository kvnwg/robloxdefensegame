-- Piloting the Wobbly Tube Man (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): left, right, left, right. Every time you go over to
-- the other side an arm comes down there; go back just as it has slapped down and he swings better and better, like a swing you pump.
-- Too hasty and he ties himself in a knot. You float high behind him; the picture leans with him and dips with every slap.
-- The slap starts the moment you go over, on whoever stands there on your screen; the server says a moment later where it really comes down.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local TurretAimController = require(script.Parent.Parent.TurretAimController)
local C = UIKit.T.Color
local ROW = { [4] = "IN THE SWING!", [9] = "WILD!", [15] = "UNSTOPPABLE!" }

local Way = { On = {} }

function Way.Start(k)
	k.Front = PilotMath.Yaw(k.Hitbox.CFrame.LookVector)
	k.Facing = k.Yaw
	k.Side, k.DownAt, k.FreeAt, k.Row, k.Lean = nil, -1, 0, 0, 0
end

-- where he faces (the server turns him to the crowd; TurretAimController turns him here)
local function facing(k): number
	return PilotMath.Wrap(k.Front + (TurretAimController.YawOf(k.Model) or 0))
end

-- the thick of the crowd on that side, as the server picks it (Services.Acts.TubeMan)
local function crowd(k, side: number): Vector3
	local P, way = k.P, facing(k)
	local there = {}
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - k.Foot.X, m.Position.Z - k.Foot.Z
		if dx * dx + dz * dz <= k.Range * k.Range then
			local off = -math.deg(PilotMath.Wrap(PilotMath.Yaw(Vector3.new(dx, 0, dz)) - way)) * side
			if off >= -P.Middle and off <= P.Side then table.insert(there, m.Position) end
		end
	end
	local best, at = 0, nil
	for i = 1, #there, math.max(1, #there // 24) do
		local n = 0
		for _, b in ipairs(there) do if (b - there[i]).Magnitude <= 6 then n += 1 end end
		if n > best then best, at = n, there[i] end
	end
	return at or k.Foot + PilotMath.Dir(way - math.rad(40) * side) * P.Nobody
end

local function swing(k, side: number, now: number)
	local P = k.P
	local good = k.Skill
	local seconds = P.Swing + (P.SwingQuick - P.Swing) * good
	local aim = crowd(k, side)
	local hand = k.S:Ground(aim.X, aim.Z)
	local off = Vector3.new(hand.X - k.Foot.X, 0, hand.Z - k.Foot.Z)
	local far = math.max(off.Magnitude, 0.1)
	local bend = hand - off / far * math.min(P.Arm + (P.ArmMost - P.Arm) * good, far * 0.7)
	local inTime = k.Side ~= nil and now - k.DownAt <= P.InTime
	k.Row = inTime and k.Row + 1 or 0
	k.Side, k.DownAt = side, now + seconds
	k:Do("Swing", side, hand + off / far * 1.5 * good, bend, seconds, good)
	k:Kick(0.6, side * -(1 + 1.5 * good))
	k:Buzz("Light")
	k.S:Later(seconds, function() -- it is down: the picture dips
		if k.Stopped then return end
		k:Kick(-1.6 - 2.4 * good, side * 0.8, 0.3 + 0.5 * good)
		k:Punch(2 + 4 * good)
		k:Buzz(good > 0.6 and "PlaceLockSmall" or "PlaceTick")
	end)
	if ROW[k.Row] then k:Word(ROW[k.Row], C.Gold, k.Row > 4) end
end

local function knot(k, side: number, now: number)
	k.Side, k.FreeAt, k.Row = side, now + k.P.Knot, 0
	k:Do("Knot", k.P.Knot)
	k:Kick(1, side * 5)
	k:Buzz("Error")
	k:Word("KNOT!", C.Red)
end

-- the server's word: the same swing, a little later and with its own eyes
function Way.On.Swing(k, side, hand, bend, _, good)
	if k.Side ~= side then return true end
	k.Show.Retarget(k.S, side, hand, bend, good)
	return true
end

function Way.On.Knot() return true end

function Way.Step(k, dt)
	local P, CAM = k.P, k.P.Camera
	local now = os.clock()
	local side = k.X > P.Over and 1 or k.X < -P.Over and -1 or nil
	if not k.Playing then k.Side, k.Row = nil, 0 end -- (the server begins afresh as well)
	if k.Playing and side and side ~= k.Side and now >= k.FreeAt then
		if now < k.DownAt - P.Early then knot(k, side, now) else swing(k, side, now) end
	end
	-- the picture: high behind him, round with him to the crowd, over to the side he swings to
	k.Facing += PilotMath.Wrap(facing(k) - k.Facing) * (1 - math.exp(-3 * dt))
	k.Lean += ((k.Playing and k.Side or 0) - k.Lean) * (1 - math.exp(-7 * dt))
	local dir = PilotMath.Dir(k.Facing)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot - dir * (CAM.Back * k.Scale) + right * (CAM.Sway * k.Lean) + Vector3.new(0, CAM.Up * k.Scale, 0)
	k.Far = k.S:Ground(k.Foot.X + dir.X * CAM.Ahead, k.Foot.Z + dir.Z * CAM.Ahead)
	local cf = CFrame.lookAt(eye, k.Foot + dir * CAM.Ahead + right * (2 * k.Lean) + Vector3.new(0, CAM.Low, 0))
	return cf * CFrame.Angles(0, 0, math.rad(-CAM.Lean) * k.Lean), nil, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.Stopped = true
end

return Way
