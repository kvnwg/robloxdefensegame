-- Piloting the Snow Globe (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): what everybody does with a snow globe. The button goes down: it comes
-- down over them on its head, and they fall up. Shake it, whichever way: they fly about in there, against the glass, and it snows harder and harder.
-- Let go, and it bangs down on its foot, and they with it. Too long, and it slips out of your hands by itself.
-- The globe hangs on your hand in the same frame, and the shakes are counted here with the server's own maths (Util.PilotMoves Shake).
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffd35f")
local OVER = Vector3.new(0, 24, 0)

local Way = { On = {} }

function Way.Start(k)
	local dir = PilotMath.Dir(k.Yaw)
	k.Glide = { X = dir.X * 30, Z = dir.Z * 30, Look = k.Yaw, Far = 0 }
	k.My = { Ready = 0, Row = 0, Shakes = 0, In = 0, LookAt = 0, Most = 0 }
end

local function grab(k)
	local my = k.My
	my.At, my.From, my.Hand, my.Shakes, my.NextAt, my.Want = k.Spot, k.Now, {}, 0, 0, nil
	my.N = k:Count(my.At, k.A.Radius)
	PilotMoves.Shake(my.Hand, k.X, k.Y, k.P.Stroke)
	k.S.Hand = Vector3.zero
	k:Do("Grab", my.At)
	k:Kick(-1.6, 0, 0.5)
	k:Punch(4)
	k:Buzz("PlaceTick")
	k:Label(k.P.Shake)
end

local function bang(k)
	local my, P = k.My, k.P
	local at, n, shakes = my.At, k:Count(my.At, k.A.Radius), my.Shakes
	my.At, my.Ready, my.Let, my.Done = nil, k.Now + P.Fall + P.Next, nil, k.Now
	k.S.Hand = nil
	k:Label(nil)
	k:Do("Bang", at, n, shakes)
	k:Kick(1.8, 0, 0.6)
	k.S:Later(P.Fall, function()
		if k.Stopped then return end
		local much = math.min(shakes / P.Shakes, 1) * (n > 0 and 1 or 0.3)
		k:Kick(-1.5 - 3 * much, 0, -0.4 - much)
		k:Punch(3 + 9 * much)
		k:Buzz(n == 0 and "Error" or much >= 1 and "Burst" or "PlaceLockSmall")
		my.Row = much >= 1 and my.Row + 1 or 0
		if n == 0 then
			k:Word("NOBODY HOME", C.TextDim)
		elseif shakes == 0 then
			k:Word("SHAKE IT!", WHITE)
		elseif much >= 1 then
			k:Word((my.Row >= 3 and "AVALANCHE! x" or "SNOWSTORM! x") .. n, GOLD, true)
			k:Sound("RevealPop", { Speed = 0.8 + 0.06 * math.min(my.Row, 5) })
		else
			k:Word("x" .. n, WHITE)
		end
	end)
end

function Way.Press(k)
	if not k.Spot or k.My.At then return end
	if k.Now >= k.My.Ready then grab(k) else k.My.Want = true end
end
function Way.Release(k)
	k.My.Want = nil
	if k.My.At then k.My.Let = true end
end

---------------------------------------------------------------- what the server says
local function mine(k): boolean -- (you have seen it already)
	return k.My.At ~= nil or k.Now - (k.My.Done or 0) < 1
end
function Way.On.Grab(k) return mine(k) end
function Way.On.Rattle(k) return mine(k) end
function Way.On.Bang(k) return mine(k) end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, G = k.P, PilotAim.Cam(k), k.My, k.S, k.Glide
	-- your hand moves the point over the ground, like a cursor
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	k.Yaw, k.Pitch = G.Look, 0
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far end
	if not my.At then
		local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + G.X, k.Foot.Z + G.Z, P.Near)
		G.X, G.Z = x - k.Foot.X, z - k.Foot.Z
	end
	k.Spot = s:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	if my.Want and k.Now >= my.Ready then grab(k) end
	if my.At then
		local way = (k.Spot - my.At) * Vector3.new(1, 0, 1)
		s.Hand = way.Magnitude > P.Sway and way.Unit * P.Sway or way
		k:Aim(my.At)
		if PilotMoves.Shake(my.Hand, k.X, k.Y, P.Stroke) and k.Now >= my.NextAt then
			my.NextAt = k.Now + P.Gap
			my.Shakes += 1
			local x, z, full = my.Hand.X, my.Hand.Z, my.Shakes >= P.Shakes
			k:Do("Rattle", x, z, my.Shakes)
			k:Kick(0, 1.4 * (my.Shakes % 2 == 0 and 1 or -1), 0.15)
			k:Buzz("Light")
			if my.Shakes <= P.Shakes then k:Word(full and "NOW BANG IT DOWN!" or tostring(my.Shakes), full and GOLD or WHITE, full, my.At + OVER) end
			if my.Shakes == P.Shakes then k:Sound("ShrinkPop", { Speed = 1.4 }) end
		end
		if my.Let and k.Now >= my.From + P.Least then
			bang(k)
		elseif k.Now >= my.From + P.Up then -- (it slips out of your hands)
			my.Let = nil
			bang(k)
			k:Let()
		end
		s:Spot("Under")
	else
		-- where it would come down, and how many are there
		local n = k:Count(k.Spot, k.A.Radius)
		k:Aim(k.Spot)
		if k.Now >= my.LookAt then -- (gold: as good a place as any)
			my.LookAt = k.Now + 0.4
			local points = {}
			for _, m in ipairs(k:Monsters()) do
				if Vector3.new(m.Position.X - k.Foot.X, 0, m.Position.Z - k.Foot.Z).Magnitude <= k.Range then table.insert(points, m.Position) end
			end
			_, my.Most = PilotMoves.Spots(points, k.A.Radius, 1)
		end
		if my.In < 0.6 then s:Spot("Under", k.Spot, 17, n > 0 and n >= my.Most * 0.8 and GOLD or WHITE, 0.2, 16) end
	end
	-- the picture goes with your hand, seen from the castle. While you hold it: lower, right in front of the glass, and it stands still
	local at = my.At or k.Spot
	if not my.At then
		local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(G.X, 0, G.Z)) - G.Look)
		G.Look = PilotMath.Wrap(G.Look + off * (1 - math.exp(-CAM.Turn * dt)))
		k.Yaw = G.Look
		dir = PilotMath.Dir(G.Look)
	end
	local close = my.At ~= nil or k.Now < my.Ready - P.Next
	my.In += ((close and 1 or 0) - my.In) * (1 - math.exp(-CAM.Follow * dt))
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-CAM.Follow * dt)) or at
	local e = my.In
	local eye = my.Eye - dir * (CAM.Back + (CAM.Close.Back - CAM.Back) * e) + Vector3.new(0, CAM.Up + (CAM.Close.Up - CAM.Up) * e, 0)
	return CFrame.lookAt(eye, my.Eye + Vector3.new(0, CAM.High0 + (CAM.Close.High - CAM.High0) * e, 0)), CAM.Fov, my.Eye + Vector3.new(0, 8, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S.Hand = nil
	k.S:Spot("Under")
	k:Label(nil)
end

return Way
