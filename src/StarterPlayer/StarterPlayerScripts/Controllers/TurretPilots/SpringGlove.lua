-- Piloting the Spring Glove (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): pool. Your line stops at the first monster on it; from there
-- a second line shows where a punch sends that one, and a ring who it would knock over (gold: two or more). Hit it a bit to the left and it goes
-- off to the right. So it is about which one you take, and on which side.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local UP = Vector3.new(0, 0.25, 0)

local Way = { On = {} }

function Way.Start(k)
	k.Ready, k.Want, k.Gold = 0, nil, 0
end

-- what the server is about to find (Services.Acts.SpringGlove punch): the one it gets, where that one flies, where it lands
local function plan(k)
	local dir = PilotMath.Dir(k.Yaw)
	local reach = k.Range
	local wall = k:Wall(k.Foot.X, k.Foot.Y + 2, k.Foot.Z, dir.X, dir.Z, reach, 0.3)
	local m, side, far = PilotMath.First(k:Monsters(), k.Foot.X, k.Foot.Z, dir, reach, k.P.Slack)
	if wall and m and wall < far then m = nil end
	if not m then return dir, nil end
	if m.R >= k.P.Heavy then return dir, m, k.S:Ground(m.Position.X, m.Position.Z) end
	local way = PilotMath.Carom(dir, side, k.P.Side)
	local x, z = m.Position.X + way.X * k.P.Throw, m.Position.Z + way.Z * k.P.Throw
	return dir, m, k.S:Ground(x, z)
end

local function punch(k)
	local A, P = k.A, k.P
	local dir, m = plan(k)
	k.Ready, k.Want = os.clock() + P.Next, nil
	local from = k.S.Hitbox.Position
	local far = k.Range * 0.8
	local aim = m and m.Position or k.S:Ground(k.Foot.X + dir.X * far, k.Foot.Z + dir.Z * far) + Vector3.new(0, 1.5, 0)
	local fly = math.max((aim - from).Magnitude / A.Speed, 0.05)
	k:Do("Punch", aim, P.Windup, fly)
	k:Kick(-1.2, 0, -0.5)
	k:Punch(4)
	k:Buzz("PlaceTick")
	k.S:Later(P.Windup + fly, function()
		if k.Stopped then return end
		k:Do("Pow", m and m.Position or false)
		if m then
			k:Kick(-2.6, (math.random() - 0.5) * 3, -0.9)
			k:Buzz("Burst")
		else
			k:Word("WHIFF", C.TextDim)
		end
	end)
end

function Way.Press(k)
	if os.clock() >= k.Ready then punch(k) return end
	k.Want = true -- (still on its way home: the next one comes as soon as it is there)
end

---------------------------------------------------------------- what the server says
-- (with your hands in your lap it boxes by itself, and none of that has been shown yet)
function Way.On.Punch(k) return k.Playing end
function Way.On.Pow(k) return k.Playing end

function Way.On.Crash(k, _, n)
	if not k.Playing then return end
	if n >= 5 then
		k:Word("KNOCKOUT!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.95 })
		k:Kick(1.2, 0, 0.3)
	elseif n > 2 then
		k:Word(n .. " DOWN!", C.Gold)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k)
	local CAM = k.P.Camera
	if k.Want and os.clock() >= k.Ready then punch(k) end
	k:Aim(k.Foot + PilotMath.Dir(k.Yaw) * 30)
	local dir, m, lands = plan(k)
	local s = k.S
	local n = 0
	if m then
		for _, o in ipairs(k:Monsters()) do
			if o ~= m and (o.Position.X - lands.X) ^ 2 + (o.Position.Z - lands.Z) ^ 2 <= (k.P.Crash + o.R) ^ 2 then n += 1 end
		end
	end
	local gold = n >= 2
	if gold and k.Gold < 2 then
		k:Sound("AssembleTick", { Volume = 0.6, Speed = 1.3 })
		k:Buzz("Light")
	end
	k.Gold = n
	local colour = gold and C.Gold or WHITE
	local from = s:Ground(k.Foot.X, k.Foot.Z)
	local to = m and s:Ground(m.Position.X, m.Position.Z) or s:Ground(k.Foot.X + dir.X * k.Range, k.Foot.Z + dir.Z * k.Range)
	-- (from a wall the line begins on the ground in front of it)
	s:Beam("Cue", from + dir * 3 + UP, to - dir * (m and m.R or 0) + UP, 0.5, m and 0.5 or 0.2, WHITE, m and 0.35 or 0.7)
	if m and m.R >= k.P.Heavy then
		s:Spot("Ball")
		s:Beam("Flies")
		s:Spot("Lands", lands, k.P.Crash + m.R, colour, gold and 0.1 or 0.45, k.P.Crash + m.R - 0.5)
	elseif m then
		s:Spot("Ball", to, m.R + 0.7, colour, 0.2, m.R + 0.2)
		local over = UP * 14 -- (over their heads: in the crowd nobody would see it on the ground)
		s:Beam("Flies", to + over, lands + over, 0.5, 1.6, colour, 0.15)
		s:Spot("Lands", lands, k.P.Crash, colour, gold and 0.1 or 0.45, k.P.Crash - 0.5)
	else
		s:Spot("Ball")
		s:Beam("Flies")
		s:Spot("Lands")
	end
	return k:Lane(CAM), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.Stopped = true
	for _, name in ipairs({ "Ball", "Lands" }) do k.S:Spot(name) end
	for _, name in ipairs({ "Cue", "Flies" }) do k.S:Beam(name) end
end

return Way
