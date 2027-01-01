-- Piloting Playtime (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are the child, and it is long past bedtime. Hold the button and your hand
-- plays: the car drives, the dinosaur hops, the aeroplane swoops, wherever you point, through all of them. Footsteps! The door opens: let go before it does, as
-- late as you dare, and whoever looks in sees you asleep. When they have gone, you tip the whole toy box out over them.
-- The toy is moved here with the server's own maths (Util.PilotMoves), and whom it hits is counted here as well; what they see at the door the server says.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")
local UP = Vector3.yAxis

local Way = { On = {} }

function Way.Start(k)
	local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + k.X, k.Foot.Z + k.Y, k.P.Near)
	k.My = { Look = k.Yaw, No = 1, N = 0, Row = 0, Hit = {}, T = { X = x, Z = z, Lx = x, Lz = z, Ox = k.Foot.X, Oz = k.Foot.Z } }
end

local function place(k) return k.S:Ground(k.My.T.X, k.My.T.Z) end

local function begin(k)
	local my = k.My
	my.Down, my.Want, my.Beat = true, nil, k.Now + k.P.Beat * 0.5
	my.T.Lx, my.T.Lz = my.T.X, my.T.Z
	k:Do("Toy", k.P.Toys[my.No], place(k), 0)
	k:Kick(-1.2, 0, 0.3)
	k:Buzz("PlaceTick")
end

function Way.Press(k)
	local my = k.My
	if my.Door and k.Now >= my.Door then -- (not while they look)
		my.Want = true
		k:Buzz("Error")
		k:Sound("PlayBlock", { Volume = 0.3, Speed = 1.6 })
	else
		begin(k)
	end
end
function Way.Release(k)
	local my = k.My
	my.Want = nil
	if not my.Down then return end
	my.Down = false
	k:Do("Up", place(k))
	k:Kick(0.8)
	k:Buzz("Light")
end

-- whom it ran over since the last time
local function beat(k)
	local my, P = k.My, k.P
	local T, kind = my.T, P.Toys[my.No]
	local ax, az, dx, dz = T.Lx, T.Lz, T.X - T.Lx, T.Z - T.Lz
	local len2, n = math.max(dx * dx + dz * dz, 1e-6), 0
	for _, m in ipairs(k:Monsters()) do
		local p = m.Position
		local u = math.clamp(((p.X - ax) * dx + (p.Z - az) * dz) / len2, 0, 1)
		if (Vector3.new(ax + dx * u, p.Y, az + dz * u) - p).Magnitude <= P.Wide[kind] / 2 + m.R and k.Now >= (my.Hit[m.Model] or 0) then
			my.Hit[m.Model] = k.Now + P.Again
			n += 1
		end
	end
	T.Lx, T.Lz, my.Beat = T.X, T.Z, k.Now + P.Beat
	my.N += n
	local at = place(k)
	k:Do("Toy", kind, at, n)
	if n > 0 then
		k:Kick(-0.5 - 0.12 * math.min(n, 9), 0.5 * (my.N % 2 == 0 and 1 or -1))
		k:Buzz("Light")
		if my.N >= 3 and k.Now >= (my.Quiet or 0) then k:Word("x" .. my.N, my.N >= 30 and GOLD or WHITE, false, at + UP * 21) end
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Toy() return true end -- (you have seen it already)
function Way.On.Up() return true end
function Way.On.Steps(k, secs)
	k.My.Door = k.Now + secs
	return false
end
local SEEN = { { "BUSTED!", nil, "Error" }, { "PHEW!", WHITE, "Light" }, { "JUST IN TIME!", GOLD, "PlaceLockSmall" } }
function Way.On.Look(k, seen)
	local my, w = k.My, SEEN[seen]
	if seen == 1 then my.Down = false end
	my.Seen, my.Row = seen, seen == 3 and my.Row + 1 or 0
	k:Word(w[1], w[2] or C.TextDim, seen == 3)
	k:Buzz(w[3])
	if seen == 3 then k:Sound("RevealPop", { Speed = 0.9 + 0.08 * math.min(my.Row, 5) }) end
	k:Kick(seen == 1 and 2 or -0.6, seen == 1 and 2 or 0)
	return false
end
function Way.On.Box(k, at, n, row)
	local P = k.P
	k.S:Later(P.Tip, function()
		if k.Stopped then return end
		local hit = k:Count(at, P.BoxRadius)
		local best = row > 0 and row % P.Days == 0
		k.My.Quiet = k.Now + 0.75
		k:Word(hit == 0 and "TIDY UP!" or (best and "BEST DAY EVER! x" or "TOYS! x") .. hit, hit == 0 and C.TextDim or GOLD, hit > 0, at + UP * 14)
		k:Kick(-3 - 0.4 * n, 0, -1)
		k:Punch(5 + n)
		k:Buzz("Burst")
	end)
	return false
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s = k.P, PilotAim.Cam(k), k.My, k.S
	local T = my.T
	PilotAim.Hand(k, my.Look, P.Near)
	-- the picture turns when your hand goes off to the side, and the child shuffles after it
	local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(k.X, 0, k.Y)) - my.Look)
	local loose = math.rad(CAM.Loose)
	if math.abs(off) > loose then my.Look = PilotMath.Wrap(my.Look + (off - math.sign(off) * loose) * (1 - math.exp(-CAM.Turn * dt))) end
	local dir = PilotMath.Dir(my.Look)
	if s.Kid and dir:Dot(s.Kid.Want) < 0.99 then s.Kid.Want, s.Kid.To = dir, s:Horizon(dir, 21) end

	PilotMoves.Follow(T, k.Spot.X, k.Spot.Z, dt, P.Speed, P.Soft, k.Range)
	local at = place(k)
	k:Aim(at)
	local e = s.Game
	if e and e.Kind == "Hand" then e.At = at end
	-- is somebody coming?
	local left = my.Door and my.Door - k.Now
	if left and left <= -P.Look then
		my.Door, my.Seen, my.No, my.N, left = nil, nil, my.No % #P.Toys + 1, 0, nil
		if my.Want and k.Held then begin(k) end
	end
	if my.Down and not (left and left <= 0) and k.Now >= my.Beat then beat(k) end
	k:Label(left and (left > 0 and my.Down and P.Let or P.Hush) or nil)
	-- where the box will be tipped out
	local cf
	do
		local ahead = k.Foot + dir * 30 -- (the lane, not the wall it may stand on)
		local y = s:Ground(ahead.X, ahead.Z).Y
		my.Floor = (my.Floor or y) + (y - (my.Floor or y)) * (1 - math.exp(-3 * dt))
		local floor = my.Floor
		local high = math.max(CAM.Up, k.Foot.Y - floor + CAM.Up * 0.6)
		local eye = k.Foot + dir * (P.Near - high / math.tan(math.rad(CAM.Look + CAM.Under)))
		eye = Vector3.new(eye.X, floor + high, eye.Z)
		cf = CFrame.lookAt(eye, eye + dir) * CFrame.Angles(-math.rad(CAM.Look), 0, 0)
	end
	local thick = 0.35 * PilotAim.Thick(k, cf, at)
	if left and not my.Down then
		local n = k:Count(at, P.BoxRadius)
		s:Spot("Box", at, P.BoxRadius, n >= P.Full * P.Good and GOLD or WHITE, 0.1, P.BoxRadius - thick)
	else
		s:Spot("Box")
	end
	s:Spot("Toy", k.Spot, 1.6, WHITE, 0.1, 0, true)
	return cf, CAM.Fov, at
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Spot("Box")
	k.S:Spot("Toy")
	k:Label(nil)
end

return Way
