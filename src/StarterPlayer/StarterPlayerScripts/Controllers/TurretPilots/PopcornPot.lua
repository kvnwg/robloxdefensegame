-- Piloting the Popcorn Pot (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): keep the fire. Hold: hotter, let go: cooler. It rains where you
-- point; a meter beside it says how hot the pot is: keep it in the gold and it pours golden popcorn. Too cold, a kernel now and then; too hot, and the
-- whole pot goes up, black and all over the place.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local COLD, GOLD, HOT = Color3.fromHex("8fd3ff"), Color3.fromHex("ffcf33"), Color3.fromHex("ff5a36")

local Way = { On = {} }

function Way.Start(k)
	k.Flame, k.Heat = 0, k.P.After
	k.Golden, k.Best = 0, 0 -- seconds in the gold in one go
end

function Way.Press(k)
	k.Flare = os.clock()
	k:Sound("CornToss", { Volume = 0.35, Speed = 1.5 })
	k:Kick(0.5, 0, 0.1)
	k:Buzz("Light")
	k.S:Burst(k.S:Point(nil, 0, 1.3, -1.4), { GOLD, HOT }, 4, { Speed = 7, Size = 0.35, Life = 0.4 })
end

function Way.Release(k)
	k:Sound("CornPop", { Volume = 0.25, Speed = 0.6 })
end

local function burn(k)
	k.BurntAt = os.clock()
	k.Flame, k.Heat, k.Golden = 0, k.P.After, 0
	k:Word("BURNT!", C.Red, true)
	k:Kick(-4, 5, -0.8)
	k:Punch(9)
	k:Buzz("Error")
	k:Let()
end

---------------------------------------------------------------- what the server says
function Way.On.Rain(k, _, points, heat, burnt)
	if not k.Playing then return end
	if burnt and not (k.BurntAt and os.clock() - k.BurntAt < 1) then burn(k) end
	if not burnt and heat >= k.P.Good[1] then k:Kick(0.35, 0, 0) end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, s = k.P, k.P.Camera, k.S
	local cf = k:Over(CAM)
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	k:Aim(k.Spot)
	local now = os.clock()
	if k.Playing or k.Held then
		k.Flame, k.Heat = PilotMath.Heat(k.Flame, k.Heat, k.Held, dt, P.Heat)
		if k.Heat >= P.Burns then burn(k) end
	end
	s.Flame = k.Flame
	local good = k.Heat >= P.Good[1] and k.Heat <= P.Good[2]
	local n = good and k.Playing and k:Count(k.Spot, P.Ring[2]) or 0
	k.Golden = n > 0 and k.Golden + dt or 0
	-- it pours: say so once, and again for keeping it up
	if k.Golden >= 1 and k.Golden - dt < 1 then
		k:Word("GOLDEN!", C.Gold)
		k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.2 })
		k:Buzz("PlaceLockSmall")
	elseif k.Golden >= 4 and k.Golden - dt < 4 then
		k:Word("POPCORN PARTY!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 1.1 })
		k:Punch(5)
	end
	-- where it rains: as wide as it is hot; the meter beside it says how hot
	local far = 1 + (k.Spot - cf.Position).Magnitude / 40
	local wide = P.Ring[1] + (P.Ring[2] - P.Ring[1]) * k.Heat
	local hot = k.Heat > P.Good[2]
	local colour = good and GOLD or hot and HOT or COLD
	if hot and math.floor(now * 14) % 2 == 0 then colour = GOLD end
	s:Spot("Mine", k.Spot, wide + 0.4 * far, colour, 0.05, wide)
	local side = cf.RightVector * (P.Ring[2] + 0.5)
	k:Meter(k.Heat, P.Good[1], P.Good[2], k.Spot + side + Vector3.new(0, 3, 0))
	local shake = hot and (k.Heat - P.Good[2]) * 5 or 0
	return cf * CFrame.Angles(0, 0, math.rad(shake) * math.sin(now * 47)), CAM.Fov - 4 * math.min(k.Golden / 4, 1), k.Foot + Vector3.new(0, 4.5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S.Flame = nil
	k:Meter(nil)
	k.S:Spot("Mine")
end

return Way
