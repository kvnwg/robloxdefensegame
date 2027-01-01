-- Piloting the Two Doors (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the blue door hangs in the sky and goes wherever you point. A press, and the red one opens
-- in the grass under it: whoever stands there falls in at the bottom and out at the top, in again, out again, round and round and faster and faster. Then you pull the
-- blue one away, and they rain on somebody else.
-- The doors answer in the same frame; who fell in, and where they really come down, the server says (Services.Acts.TwoDoors runs the same falls).
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffd35f")
local RED, BLUE = Color3.fromHex("ff6b5e"), Color3.fromHex("6db4ff")

local Way = { On = {} }

function Way.Start(k)
	local dir = PilotMath.Dir(k.Yaw)
	k.Glide = { X = dir.X * 30, Z = dir.Z * 30, Look = k.Yaw }
	local at = k.S.State.Door or k.Foot
	-- (Eye = what the picture is about, Head = the way it looks)
	k.My = { X = at.X, Z = at.Z, Ready = 0, Row = 0, In = 0 }
end

local function sky(k): Vector3
	return k.S:Ground(k.My.X, k.My.Z)
end
local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function open(k)
	local my = k.My
	local at = k.Spot
	my.Trap = { At = at, Lap = 0, NextAt = k.Now + k.P.Drop, N = k:Count(at, k.P.Wide) }
	my.Want, my.Done = nil, nil
	k:Do("Hatch", at)
	k:Kick(-1.4, 0, 0.4)
	k:Punch(3)
	k:Buzz("PlaceTick")
end

local function nobody(k, stuck)
	local my, at = k.My, k.My.Trap.At
	my.Trap, my.Ready, my.Done, my.Row = nil, k.Now + 0.05 + k.P.Next, k.Now, 0
	k:Do("Shut", at, stuck)
	k:Word(stuck and "STUCK!" or "NOBODY FELL FOR IT", stuck and WHITE or C.TextDim)
	k:Kick(1.2, stuck and 2 or 0)
	k:Buzz(stuck and "PlaceLockSmall" or "Error")
end

local function rain(k, to, secs)
	local my, P = k.My, k.P
	local laps = my.Trap.Lap
	my.Trap, my.Ready, my.Done = nil, k.Now + secs + P.Next, k.Now
	my.Down = { At = to, Till = k.Now + secs + 0.35 }
	k:Do("Out", to, secs, laps)
	k:Label(nil)
	k.S:Later(secs, function()
		if k.Stopped then return end
		local n = k:Count(to, k.A.Splash) + (my.N or 0)
		local much = math.min(laps / P.Good, 1) * math.min(n / P.Full, 1)
		k:Kick(-2 - 3 * much, 0, -0.5 - much)
		k:Punch(4 + 8 * much)
		k:Buzz(much > 0.6 and "Burst" or "PlaceLockSmall")
		my.Row = much > 0.6 and my.Row + 1 or 0
		if much > 0.6 then
			k:Word((my.Row >= 3 and "DOWNPOUR! x" or "MONSTER RAIN! x") .. n, GOLD, true)
			k:Sound("RevealPop", { Speed = 0.8 + 0.06 * math.min(my.Row, 5) })
		else
			k:Word("SPLAT! x" .. n, WHITE)
		end
		my.N = nil
	end)
end

function Way.Press(k)
	if not k.Spot then return end
	if not k.My.Trap and k.Now >= k.My.Ready then open(k) else k.My.Want = true end
end

---------------------------------------------------------------- what the server says
local function mine(k): boolean -- (you have seen it already)
	return k.My.Trap ~= nil or k.Now - (k.My.Done or 0) < 1
end
function Way.On.Hatch(k) return mine(k) end
function Way.On.Lap(k) return mine(k) end
function Way.On.Fell(k, list) -- (who it is: they are drawn by the show, in the falls of this side)
	k.My.N = #list
	if k.My.Trap then k.My.Trap.Fell = true end
end
function Way.On.Shut(k, _, stuck)
	if k.My.Trap then nobody(k, stuck) end
	return true
end
function Way.On.Out(k, to, secs, _, lands)
	if k.S.Fell then k.S.Fell.Lands = lands end
	-- (the door was somewhere else on the server: it is where they land that counts)
	if k.My.Trap then
		rain(k, to, secs)
		if k.S.Fell then k.S.Fell.Lands = lands end
	end
	return mine(k)
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, G = k.P, PilotAim.Cam(k), k.My, k.S, k.Glide
	-- your hand moves the point over the ground, like a cursor
	local dir = PilotMath.Dir(my.Head or G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	k.Yaw, k.Pitch = G.Look, 0
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far end
	local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + G.X, k.Foot.Z + G.Z, P.Near)
	G.X, G.Z = x - k.Foot.X, z - k.Foot.Z
	k.Spot = s:Ground(x, z)
	k:Point(G.X, G.Z)
	my.Ox, my.Oz = my.Trap and my.Trap.At.X, my.Trap and my.Trap.At.Z
	PilotMoves.Follow(my, k.Foot.X + k.X, k.Foot.Z + k.Y, dt, P.Fly, P.Soft, my.Trap and P.Pull or nil)
	local under = sky(k)
	s.Mine = k.Playing and under or nil

	if my.Want and not my.Trap and k.Now >= my.Ready then open(k) end
	local T = my.Trap
	if T and k.Now >= T.NextAt then
		if T.Lap == 0 and T.N == 0 then
			nobody(k, false)
		elseif flat(under, T.At) <= P.Over and T.Lap < #P.Laps - 1 then
			T.Lap += 1
			T.NextAt += P.Laps[T.Lap]
			k:Do("Lap", T.Lap, under, P.Laps[T.Lap])
			if T.Lap > 1 then
				local good = T.Lap > P.Good
				k:Word(good and "NOW AWAY WITH THEM!" or tostring(T.Lap - 1), good and GOLD or WHITE, good)
				k:Kick(0.8 + 0.3 * T.Lap, 0, 0.1)
				k:Punch(1 + T.Lap)
				k:Buzz("Light")
			end
		else
			rain(k, flat(under, T.At) <= P.Over and T.At or under, P.Laps[math.min(T.Lap + 1, #P.Laps)])
		end
	end
	T = my.Trap
	-- where the trapdoor would open, and how many are there; while it is open: where they would come down
	if T then
		k:Aim(T.At)
		local away = flat(under, T.At) > P.Over
		s:Spot("Under", under, k.A.Splash, away and GOLD or BLUE, away and 0.1 or 0.45, k.A.Splash - 0.8)
	else
		local n = k:Count(k.Spot, P.Wide)
		k:Aim(k.Spot)
		s:Spot("Under", k.Spot, P.Wide, n >= P.Eats * 0.7 and GOLD or RED, 0.1, P.Wide - 0.8)
	end

	-- the picture goes with your hand, seen from the castle; while they fall it keeps both doors in it (the nearer one over the gauge)
	local at = k.Spot
	local too = T and T.At or my.Down and k.Now < my.Down.Till and my.Down.At -- (and where they come down)
	if too then
		local apart = k.Spot - too
		at = (k.Spot + too) / 2 - dir * math.abs(apart.X * dir.X + apart.Z * dir.Z) / 2
	end
	local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(G.X, 0, G.Z)) - G.Look)
	G.Look = PilotMath.Wrap(G.Look + off * (1 - math.exp(-(too and 0.3 or 1) * CAM.Turn * dt)))
	k.Yaw = G.Look
	dir = PilotMath.Dir(G.Look)
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-(too and 1.6 or 1) * CAM.Follow * dt)) or at
	local eye = my.Eye - dir * CAM.Back + Vector3.new(0, CAM.Up, 0)
	-- (past its own castle and well over its roof, not through it)
	local over = k.Foot.Y + k.Hitbox.Size.Y * 1.25 + 14 - eye.Y
	eye += Vector3.new(0, math.max(over, 0) * math.clamp((26 - flat(eye, k.Foot)) / 16, 0, 1), 0)
	local deep = (my.Eye - k.Foot):Dot(dir)
	eye += Vector3.new(dir.Z, 0, -dir.X) * CAM.Past * math.clamp((CAM.Back + 2 - deep) / 24, 0, 1)
	my.Head = PilotMath.Yaw((my.Eye - eye) * Vector3.new(1, 0, 1))
	return CFrame.lookAt(eye, my.Eye + Vector3.new(0, CAM.High0, 0)), CAM.Fov, my.Eye + Vector3.new(0, 8, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S.Mine = nil
	k.S:Spot("Under")
end

return Way
