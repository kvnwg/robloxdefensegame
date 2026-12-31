-- Piloting the Log Roller (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a tower of logs. The next one swings over the pile on its crane;
-- press when it is over the middle and it drops. Four straight ones and they all roll out where you point, two abreast. One too far off and the
-- whole pile comes down by itself and goes all over the place.
-- What swings is what the show has (its s.Crane): the press tells the server how long that one has been swinging (Since).
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local UP = Vector3.new(0, 0.25, 0)

local Way = { On = {} }

-- beside the pile
local function say(k, text: string, colour: Color3, big: boolean?)
	k:Word(text, colour, big, k.S:Point("Head", -10, 4.6, -0.6))
end

function Way.Start(k)
	k.Row, k.Lean = 0, 0
end

-- how long the one on the hook has been swinging, nil when there is none
function Way.Since(k)
	local c = k.S.Crane
	local since = c and os.clock() - c.Hung
	return since and since >= 0 and since or nil
end

function Way.Press(k)
	local since, P = Way.Since(k), k.P
	-- the hook lets go, with or without a log
	k:Sound("AssembleTick", { Volume = 0.5, Speed = since and 0.7 or 0.55 })
	if not since then return end
	local n = k.S.Crane.N
	local off = PilotMath.Swing(since, P.Swing[1] + (P.Swing[2] - P.Swing[1]) * (n - 1) / (P.Logs - 1)) * (n % 2 == 0 and -1 or 1)
	if n == 1 then k.Lean = 0 end
	k.Lean += off
	local slips = math.abs(off) > P.Slips or math.abs(k.Lean) > P.Lean
	k:Do("Drop", n, off, slips)
	k:Buzz("PlaceTick")
	local straight = math.abs(off) <= P.Straight
	k.Row = straight and k.Row + 1 or 0
	k.S:Later(0.13, function()
		if k.Stopped then return end
		k:Kick(straight and 1.4 or 0.8, straight and 0 or off * 2.5, 0.25)
		k:Buzz(straight and "PlaceLockSmall" or "Light")
		if slips then
			say(k, "WHOOPS!", C.Red)
			k:Kick(0, off * 5, 0)
		elseif straight then
			k:Sound("AssembleTick", { Volume = 0.8, Speed = 0.9 + 0.1 * math.min(k.Row, 8) })
			say(k, k.Row >= P.Logs and "PERFECT x" .. k.Row .. "!" or "PERFECT!", C.Gold, k.Row >= P.Logs)
		end
	end)
end

---------------------------------------------------------------- what the server says
function Way.On.Drop() return true end

function Way.On.Timber(k, list, _, wild)
	k:Kick(-3, 0, -0.8)
	k:Punch(wild and 5 or 9)
	k:Buzz("Burst")
	if not wild and #list >= k.P.Logs then say(k, "TIMBER!", C.Gold, true) end
end

function Way.On.Bonk(k) k:Kick(0.35) end

---------------------------------------------------------------- every frame
function Way.Step(k)
	local CAM, A = k.P.Camera, k.A
	local dir = PilotMath.Dir(k.Yaw)
	k:Aim(k.Foot + dir * 30)
	-- where they will go: as wide as two of them
	local high = math.clamp((k.Foot.Y - k.S:Ground(k.Foot.X + dir.X * 6, k.Foot.Z + dir.Z * 6).Y) / A.HighAt, 0, 1)
	local far = math.min(6 + A.Length[1] + (A.Length[2] - A.Length[1]) * high, 60)
	local side = Vector3.new(-dir.Z, 0, dir.X) * (A.Half * 2)
	local ready = (k.S.Crane and k.S.Crane.N or 1) >= k.P.Logs
	for i = -1, 1, 2 do
		local from, to = k.Foot + dir * 7 + side * i, k.Foot + dir * far + side * i
		k.S:Beam("Lane" .. i, k.S:Ground(from.X, from.Z) + UP, k.S:Ground(to.X, to.Z) + UP, 0.5, 0.9, ready and C.Gold or WHITE, ready and 0.2 or 0.5)
	end
	return k:Lane(CAM), CAM.Fov, k.Foot + Vector3.new(0, 6 * k.Scale, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Beam("Lane-1")
	k.S:Beam("Lane1")
end

return Way
