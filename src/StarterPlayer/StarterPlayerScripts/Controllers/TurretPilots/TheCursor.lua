-- Piloting The Cursor (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the pointer out there is your own mouse. Hold and pull a box open round them (it
-- says how many are in it; gold: hardly any better one), let go, and they hang under the pointer in a bunch, kicking. The bin has popped up
-- beside them: swing them over it. Too slow, and they slip off; a boss can't be moved (IN USE). After three good boxes the computer has had enough: the
-- next one you pull is a blue screen, and it falls flat on everybody in it.
-- The pointer and the box are yours at once (Util.CursorBox is the server's own sum); what hangs there, and the bin, the server says.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local CursorBox = require(RS.Shared.Util.CursorBox)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local V3, UP = Vector3.new, Vector3.yAxis
local GOLD, SKY = Color3.fromHex("ffd35f"), Color3.fromHex("a9d6ff")
local LOOKS = 0.06 -- seconds from one count of who is in the box to the next

local Way = { On = {} }

function Way.Start(k)
	-- Way = up on the screen (CursorBox.Turn), Far = how far out it looks; A, Dir = the corner and the way out while the box is open; N = how many are in it, Best = in the best one there is; Bin = where it stands while they hang there
	local way = V3(k.X, 0, k.Y)
	k.My = { N = 0, Look = 0, Busy = 0, Way = way.Magnitude > 1 and way.Unit or PilotMath.Dir(k.Yaw) }
end

function Way.Stop(k)
	local H = k.S.Hand
	if H then H.Mine, H.Lean, H.Hang = nil, nil, nil end
	if k.S.Box then k.S.Box.Gold = nil end
	k.S:Spot("Bin")
	k:Label(nil)
end

function Way.Press(k)
	local my = k.My
	if my.A or my.Bin or k.Now < my.Busy or not k.Spot then return end
	my.A, my.Dir, my.N, my.Gold = k.Spot, my.Way, 0, false
	my.Best = CursorBox.Best(k:Monsters(), my.Dir, k.A)
	k:Do("Corner", my.A, my.Dir)
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local my = k.My
	if not my.A then return end
	local box = CursorBox.Of(my.A, k.Spot, my.Dir, k.A)
	local n = math.max(box.W, box.D) >= k.P.Least and #CursorBox.In(k:Monsters(), box) or 0
	k:Do("Shut", k.Spot, n)
	my.A, my.Shut = nil, true
	k:Label(nil)
	k:Kick(n > 0 and 0.8 or 0.2, 0, 0)
	if n == 0 then
		k:Word("NOTHING SELECTED", C.TextDim, false, k.Spot + UP * 10)
		k:Buzz("Error")
	else
		k:Buzz(my.Gold and "PlaceLockSmall" or "Light")
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Mine(k, at)
	if at then k:Cut(0.5) end
	return false
end
function Way.On.Mouse() return true end
function Way.On.Corner() return true end
function Way.On.Shut() return true end

-- (hands in your lap, it works by itself: nothing to say)
function Way.On.Grab(k, list, _, _, bin)
	if not k.Playing then return false end
	k.My.Bin, k.My.BinAt = bin, k.Now
	k:Kick(-0.25 * math.min(#list, 6), 0, 0)
	k:Buzz("Light")
	return false
end
function Way.On.Busy(k, _, at)
	if not k.Playing then return false end
	k:Word("FILE IN USE!", C.TextDim, false, at + UP * 10)
	k:Buzz("Error")
	return false
end
function Way.On.Dunk(k)
	k.My.Bin = nil
	k:Kick(1, 0, 0)
	return false
end
function Way.On.Slip(k, list)
	local my, L = k.My, k.S.Files
	if L and L.N <= #list then my.Bin = nil end
	k:Word("OOPS!", C.TextDim, false, k.Spot and k.Spot + UP * 12)
	return false
end
function Way.On.Slam(k, at, n)
	if n == 0 or not k.Playing then return false end
	local much = math.min(n / k.A.Files, 1)
	k:Word("DELETED! x" .. n, much > 0.7 and GOLD or C.Text, much > 0.7, at + UP * 20)
	k:Kick(-1 - 2.2 * much, 0, -0.5 - much)
	k:Punch(2 + 4 * much)
	k:Buzz(much > 0.7 and "Burst" or "Knock")
	return false
end
function Way.On.Blue(k, _, _, _, _, seconds)
	k.My.Busy = k.Now + seconds
	k:Kick(1.5, 0, 0.8)
	return false
end
function Way.On.Fatal(k, mid, n)
	k:Word("FATAL ERROR! x" .. n, GOLD, true, mid + UP * 16)
	k:Kick(-5, 0, -2)
	k:Punch(9)
	k:Buzz("Burst")
	return false
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, my, s = k.P, k.My, k.S
	local CAM = PilotAim.Cam(k)
	PilotAim.Hand(k, PilotMath.Yaw(my.Way), P.Near)
	local G = k.Glide
	k:Aim(k.Spot)
	-- the picture, from high up: it stands still while you pull
	local out = math.sqrt(G.X * G.X + G.Z * G.Z)
	if not my.A then
		my.Way = CursorBox.Turn(my.Way, G.X, G.Z, P.Loose)
		if my.Bin then out = (out + (my.Bin - k.Foot).Magnitude) / 2 end
		out = math.clamp(out * CAM.More, CAM.Out[1], CAM.Out[2])
		my.Far = my.Far and my.Far + (out - my.Far) * (1 - math.exp(-CAM.Turn * dt)) or out
	end
	local eye = k.Foot - my.Way * CAM.Back * k.Scale + UP * CAM.Up * k.Scale
	local cf = CFrame.lookAt(eye, V3(k.Foot.X, k.Spot.Y, k.Foot.Z) + my.Way * (my.Far or out))
	local H = s.Hand
	if not H then
		k.Show.On.Mine(s, k.Spot)
		H = s.Hand
	end
	-- (it lies back so that you see all of it from up here, and goes up with them)
	H.Mine, H.At = true, k.Spot
	H.Lean = math.asin(math.clamp(-cf.LookVector.Y, 0, 1)) * 0.8
	H.Hang = (H.Hang or 0) + ((my.Bin and 13 or 0) - (H.Hang or 0)) * (1 - math.exp(-10 * dt))
	s.Facing = CFrame.lookAt(V3(), my.Way)
	-- the box
	local o = s.Box
	if my.A and o then
		local box = CursorBox.Of(my.A, k.Spot, my.Dir, k.A)
		o.B = box.Side * (math.abs(box.DX) < 0.2 and 0.2 or box.DX) + box.Way * (math.abs(box.DZ) < 0.2 and 0.2 or box.DZ)
		if k.Now >= my.Look then
			my.Look = k.Now + LOOKS
			local n, was = #CursorBox.In(k:Monsters(), box), my.N
			local gold = n > 1 and n >= P.Gold * P.Good * math.min(my.Best, P.Full)
			if gold and not my.Gold then
				k:Sound("AssembleTick", { Volume = 0.9, Speed = 1.3 })
				k:Buzz("Light")
			elseif n > was then
				k:Sound("RollTick", { Volume = 0.35, Speed = 1 + 0.02 * n })
			end
			my.N, my.Gold, o.Gold = n, gold, gold and GOLD or nil
			k:Label(n > 0 and "x" .. n or nil)
		end
	end
	-- the bin's mouth
	if my.Bin then
		local pulse = 0.5 + 0.5 * math.sin(k.Now * 9)
		local far = PilotAim.Thick(k, cf, my.Bin)
		s:Spot("Bin", my.Bin, P.Mouth, GOLD:Lerp(SKY, pulse * 0.4), 0.1 + 0.2 * pulse, P.Mouth - 0.7 * far, true)
		if k.Now > my.BinAt + P.Carry + 0.6 then my.Bin = nil end -- (a message got lost)
	else
		s:Spot("Bin")
	end
	return cf, CAM.Fov, k.Foot + my.Way * 40
end

return Way
