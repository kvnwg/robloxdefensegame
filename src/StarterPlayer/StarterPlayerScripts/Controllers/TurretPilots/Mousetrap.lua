-- Piloting the Giant Mousetrap (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): greed. Hold: the trap leaps to your ring and lies there
-- open, a round of cheese on it. A number counts who has come onto it; the cheese gets smaller, the quicker the more there are. One more? Or let
-- go now: SNAP. When the cheese is gone it snaps by itself, on whoever is still there.
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, CHEESE = Color3.fromHex("ffffff"), Color3.fromHex("ffc62e")
local GOOD = 4 -- monsters on it: worth letting go
local OVER = Vector3.new(0, 9, 0) -- the number: over the trap, where you look
local BITE = 2.4 -- the round of cheese: studs wide while it is whole

local Way = { On = {} }

function Way.Start(k)
	k.Ready, k.Want, k.LetGo, k.Caught = 0, nil, false, 0
end

local function leap(k)
	local P = k.P
	local now = os.clock()
	k.Want = nil
	k.Trap = { At = k.Spot, Down = now + P.Fly, Shuts = now + P.Fly + P.Wait, Cheese = 1, Out = now }
	k.Caught = 0
	k:Do("Leap", k.Spot, P.Fly, P.Radius)
	k:Kick(1.2, 0, 0.3)
	k:Buzz("PlaceTick")
end

local function snap(k)
	local trap, P = k.Trap, k.P
	local n = k:Count(trap.At, P.Radius)
	k.Trap, k.SnapAt, k.Ready = nil, os.clock(), os.clock() + P.Next
	k:Do("Snap", trap.At, n, P.Radius)
	local much = math.min(n / P.Full, 1)
	k:Kick(-1.5 - 3 * much, (math.random() - 0.5) * 4 * much, -0.4 - 0.8 * much)
	k:Punch(3 + 8 * much)
	k:Buzz(n >= GOOD and "Burst" or "PlaceLockSmall")
end

function Way.Press(k)
	k.LetGo, k.Want = false, true
	if not k.Trap and k.Spot and os.clock() >= k.Ready then leap(k) end
end

function Way.Release(k)
	k.LetGo = true
	if k.Trap and os.clock() >= k.Trap.Down then snap(k) end
end

---------------------------------------------------------------- what the server says
function Way.On.Leap(k) return k.Playing end

function Way.On.Snap(k, at, n)
	if not k.Playing then return end
	local mine = k.SnapAt and os.clock() - k.SnapAt < 0.6
	if not mine and k.Trap then -- (the cheese was gone there a moment sooner)
		snap(k)
		k:Let()
	end
	k.SnapAt = nil
	local over = at + OVER
	if n >= k.P.Full then
		k:Word(n .. "! JACKPOT!", C.Gold, true, over)
		k:Sound("RevealPop", { Speed = 0.9 })
	elseif n >= GOOD then
		k:Word("SNAP! " .. n, C.Gold, true, over)
	elseif n == 0 then
		k:Word("JUST CHEESE", C.TextDim, false, over)
	end
	return true
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, s = k.P, k.P.Camera, k.S
	local cf = k:Over(CAM)
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	k:Aim(k.Spot)
	local now = os.clock()
	if k.Want and not k.Trap and now >= k.Ready then leap(k) end
	local far = 1 + (k.Spot - cf.Position).Magnitude / 40
	local trap = k.Trap
	s:Spot("Aim", k.Spot, P.Radius, WHITE, trap and 0.75 or 0.25, P.Radius - 0.35 * far)
	if trap and now >= trap.Down then
		local n = k:Count(trap.At, P.Radius)
		if n ~= k.Caught then
			if n > k.Caught then -- one more
				k:Word(tostring(n), n >= GOOD and C.Gold or WHITE, true, trap.At + OVER)
				k:Sound("AssembleTick", { Volume = 0.7, Speed = 0.9 + 0.08 * math.min(n, 12) })
				k:Buzz("Light")
			end
			k.Caught = n
		end
		trap.Cheese -= dt * (P.Eat + P.EatEach * n)
		local left = math.clamp(trap.Cheese, 0, 1)
		local hurry = left < 0.3 and math.floor(now * 14) % 2 == 0
		s:Spot("Cheese", trap.At, P.Radius + 0.25 + BITE * left, hurry and C.Red or CHEESE, 0.05, P.Radius)
		if k.LetGo or trap.Cheese <= 0 or now >= trap.Shuts then
			snap(k)
			k:Let()
		end
	else
		s:Spot("Cheese")
	end
	return cf, CAM.Fov - (trap and 4 * math.min(k.Caught / P.Full, 1) or 0), k.Foot + Vector3.new(0, 4.5 * k.Scale, 0)
end

function Way.Stop(k)
	for _, name in ipairs({ "Aim", "Cheese" }) do k.S:Spot(name) end
end

return Way
