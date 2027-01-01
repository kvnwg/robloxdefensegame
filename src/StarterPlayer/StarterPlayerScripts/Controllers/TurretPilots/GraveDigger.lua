-- Piloting the Grave Digger (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are him. He jumps down from his graveyard and walks where you
-- point, a giant among them, and one press swings the shovel once all the way round him. Hit five and one of them goes under: a stone, and somebody
-- knocking under it. Go there and swing beside it, and it climbs out and fights for you. So you walk to and fro between the thickest of them and your graves.
-- Where he walks is this client's own (the server walks after the same point with the same legs, Util.PilotMoves.Walk); who is hit is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD, GHOST = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33"), Color3.fromHex("6dffa6")
local GOOD = 5 -- so many within reach: the ring is gold

local Way = { On = {} }

function Way.Start(k)
	k.My = { Look = k.Yaw, Ready = 0, Row = 0 }
	k.Glide = { X = k.X, Z = k.Y, Look = k.Yaw, Far = 0 }
	k.Pitch = 0
end

-- his graves that can be dug up from where he stands
local function graves(k, at): number
	local n = 0
	for _, g in pairs(k.S.Stones) do
		if not g.Gone and k.Now >= g.T0 + k.P.Ripe and Vector3.new(g.At.X - at.X, 0, g.At.Z - at.Z).Magnitude <= k.P.DigIn then n += 1 end
	end
	return n
end

local function nearest(k, at, far: number): Vector3?
	local best
	for _, g in pairs(k.S.Stones) do
		local d = Vector3.new(g.At.X - at.X, 0, g.At.Z - at.Z).Magnitude
		if not g.Gone and k.Now >= g.T0 + k.P.Ripe and d < far then best, far = g.At, d end
	end
	return best
end

local function swing(k)
	local my, P, M = k.My, k.P, k.S.Man
	my.Want, my.Ready, my.SwungAt = nil, k.Now + P.Next, k.Now
	local n, dug = k:Count(M.At, P.Radius), graves(k, M.At)
	k:Do("Whirl", M.At, n, dug)
	local much = math.min((n + P.Worth * dug) / P.Full, 1)
	k:Kick(0.7, 0, 0.25)
	k:Buzz("PlaceTick")
	k.S:Later(P.Wind, function()
		if k.Stopped then return end
		k:Kick(-1.2 - 2.6 * much, (math.random() - 0.5) * 3 * much, -0.3 - 0.9 * much)
		k:Punch(2 + 7 * much)
		k:Buzz(n >= GOOD and "Burst" or n > 0 and "PlaceLockSmall" or "Light")
	end)
end

function Way.Press(k)
	local my, M = k.My, k.S.Man
	if not M or not M.Own or M.Leap or k.Now < my.Ready then
		my.Want = k.Now
	else
		swing(k)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Leap(k, to, secs)
	k.Show.Leap(k.S, to, secs, to ~= nil)
	if to then
		k.My.Eye = nil
		k:Cut(0.7)
		k:Kick(-2, 0, -1)
		k:Punch(6)
		k:Buzz("PlaceLockSmall")
	end
	return true
end

function Way.On.Whirl(k, at, n, dug)
	if not k.Playing then return end
	local my = k.My
	my.Row = n >= k.P.Full * 0.6 and my.Row + 1 or 0
	if dug > 0 then
		k:Word(dug > 1 and "RISE! x" .. dug or "RISE!", GHOST, true)
		k:Sound("RevealPop", { Speed = 0.75 })
	elseif n >= k.P.Full * 0.6 then
		k:Word("SIX FEET UNDER! x" .. n, C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.85 + 0.06 * math.min(my.Row, 5) })
	elseif n >= GOOD then
		k:Word("CLANG! x" .. n, C.Gold, false)
	elseif n > 0 then
		k:Word("x" .. n, WHITE, false)
	else
		k:Word("ONLY WORMS", C.TextDim, false)
	end
	return k.Now - (my.SwungAt or -9) < 0.5 -- (it was here at once)
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local my, P, CAM, s = k.My, k.P, PilotAim.Cam(k), k.S
	local M, G = s.Man, k.Glide
	-- your hand moves the point over the ground, like a cursor
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	k.Yaw, k.Pitch = G.Look, 0
	if not M or not M.Own then -- (at home: any move of your hand calls him)
		if math.abs(gx) + math.abs(gz) > 0.05 then
			my.Poke = not my.Poke
			local on = dir * (my.Poke and 22 or 23)
			G.X, G.Z = on.X, on.Z
			k:Point(G.X, G.Z)
		end
		s:Spot("Aim")
		s:Spot("Reach")
		return k:Lane({ Back = 11, Up = 13, Side = 6, Ahead = 20 }), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local hx, hz = M.X - k.Foot.X, M.Z - k.Foot.Z
	local lead = math.sqrt((G.X - hx) ^ 2 + (G.Z - hz) ^ 2)
	if lead > P.Lead then G.X, G.Z = hx + (G.X - hx) * P.Lead / lead, hz + (G.Z - hz) * P.Lead / lead end
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far end
	k.Spot = s:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	if not M.Leap then
		PilotMoves.Walk(M, k.Spot.X, k.Spot.Z, dt, P, function(x, z, dx, dz, max) return k:Wall(x, M.At.Y + 1, z, dx, dz, max, P.Body) end)
		M.At = s:Ground(M.X, M.Z)
		if my.Want and k.Now >= my.Ready then
			if k.Now - my.Want < 0.6 then swing(k) else my.Want = nil end
		end
	end
	-- how far the shovel reaches
	local n, dug = k:Count(M.At, P.Radius), graves(k, M.At)
	k:Label(dug > 0 and P.Dig or P.Keys.Button)
	if not M.Leap then
		local ready = k.Now >= my.Ready
		s:Spot("Reach", M.At, P.Radius, dug > 0 and GHOST or n >= GOOD and GOLD or WHITE, ready and (n + dug > 0 and 0.15 or 0.5) or 0.75, P.Radius - 0.6)
	else s:Spot("Reach") end
	s:Spot("Aim", k.Spot, 1.3, WHITE, 0.15, 0.7)
	-- the picture goes with him, and slowly turns to where he is seen from the castle
	local out = math.sqrt(hx * hx + hz * hz)
	if out > 9 then
		local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(hx, 0, hz)) - G.Look)
		G.Look = PilotMath.Wrap(G.Look + off * (1 - math.exp(-CAM.Turn * dt)))
		k.Yaw = G.Look
		dir = PilotMath.Dir(G.Look)
	end
	local at = M.At + (k.Spot - M.At) * Vector3.new(0.3, 0, 0.3)
	-- (your hand between him and the lower edge of the picture: that comes along, out from under the gauge)
	at -= dir * math.max((M.At - k.Spot):Dot(dir), 0) * 0.35
	-- (a grave that waits near him comes into the picture; close to the castle it looks down over the wall)
	local wait = nearest(k, M.At, CAM.Grave)
	if wait then at += (wait - M.At) * Vector3.new(0.35, 0, 0.35) end
	local close = math.clamp(1 - (out - 12) / 18, 0, 1)
	my.Close = my.Close and my.Close + (close - my.Close) * (1 - math.exp(-3 * dt)) or close
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-CAM.Follow * dt)) or at
	local eye = my.Eye - dir * (CAM.Back + (CAM.CloseBack - CAM.Back) * my.Close) + Vector3.new(0, CAM.Up + (CAM.CloseUp - CAM.Up) * my.Close, 0)
	return CFrame.lookAt(eye, my.Eye + dir * CAM.Ahead + Vector3.new(0, 1, 0)), CAM.Fov, M.At + Vector3.new(0, 6, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Spot("Aim")
	k.S:Spot("Reach")
	if k.S.Man then k.Show.Leap(k.S, nil, k.P.Leap) end
end

return Way
