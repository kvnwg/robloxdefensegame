-- Piloting the Castle Giant (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): its two arms come up in the middle of them and are yours, one for each
-- hand. Left, right, left, right: four in turn and light runs from fist to fist; both at once and the hands clap round everybody there.
-- Where the arms stand is this client's own (the server moves them after the same point, Util.PilotMoves.Follow); who is hit is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")

local Way = { On = {} }

function Way.Start(k)
	k.My = { Ready = { 0, 0 }, Want = {}, Row = 0, Told = {} } -- (Told: did it charge them? Of the blows the server hasn't answered yet)
	k.Glide = { X = k.X, Z = k.Y, Look = k.Yaw, Far = 0 }
	k.Pitch = 0
end

local function mine(k)
	local M = k.S.Arms
	return M and M.Own and M or nil
end

local function blow(k, side: number)
	local my, P, M = k.My, k.P, mine(k)
	local h = M.Hands[side]
	my.Ready[side], my.Want[side] = k.Now + P.Next, nil
	k.S.At = k.Now
	k.Show.Blow(k.S, side)
	local at = k.Show.Below(k.S, M, side)
	local n, tilt = k:Count(at, P.Radius), side == 1 and 1 or -1
	h.N = n
	k:Kick(0.6, 0, 0.15)
	k:Buzz("PlaceTick")
	local mark = h.T
	k.S:Later(P.Wind, function()
		if k.Stopped or h.T ~= mark then return end -- (it became a clap)
		local much = math.min(n / P.Full, 1)
		local more = n >= P.Good and side ~= my.Side
		my.Row += more and 1 or 0
		table.insert(my.Told, more and 1 or 0)
		my.Side, M.Row = side, my.Row
		k:Kick(-0.8 - 1.6 * much, tilt * (0.8 + 2 * much), -0.2 - 0.5 * much)
		k:Punch(1.5 + 4 * much)
		k:Buzz(n > 0 and "PlaceLockSmall" or "Error")
		if n == 0 then
			k:Word("OW!", C.TextDim)
		elseif my.Row == P.Charge then
			k:Word("NOW BOTH!", GOLD, true)
			k:Sound("RevealPop", { Speed = 1.25 })
		elseif my.Row < P.Charge then
			k:Word("x" .. n, n >= P.Full * 0.6 and GOLD or WHITE)
		end
	end)
end

local function clap(k)
	local my, P, M = k.My, k.P, mine(k)
	local glow = my.Row >= P.Charge
	my.Ready, my.Want, my.Row, my.Side = { k.Now + P.ClapNext, k.Now + P.ClapNext }, {}, 0, nil
	my.Both, my.Told = nil, {}
	k.S.At = k.Now
	local n = k:Count(M.At, k.A.ClapRadius)
	k.Show.Squeeze(k.S, P.ClapWind, glow)
	k:Kick(1.4, 0, 0.7)
	k:Buzz("PlaceTick")
	k.S:Later(P.ClapWind, function()
		if k.Stopped then return end
		local much = math.min(n / P.FullClap, 1)
		k:Kick(-2 - 3 * much, 0, -0.8 - (glow and 1.2 or 0.4) * much)
		k:Punch((glow and 9 or 5) + 6 * much)
		k:Buzz(n > 0 and "Burst" or "Error")
		if n == 0 then
			k:Word("MISSED THE FLY", C.TextDim)
		elseif glow then
			k:Word((n >= P.FullClap * 0.6 and "PANCAKES! x" or "SQUASHED! x") .. n, GOLD, true)
			k:Sound("RevealPop", { Speed = 0.7 })
		else
			k:Word("CLAP! x" .. n, WHITE)
		end
	end)
end

function Way.Press(k, side)
	local my, P, M = k.My, k.P, mine(k)
	local other, early = M and M.Hands[3 - side], my.Want[3 - side]
	if early and k.Now - early <= P.Together then
		my.Both = k.Now
	elseif not M or k.Now < M.T0 + 0.35 then
		my.Want[side] = k.Now
	elseif other.T and not other.Hit and k.Now - other.T <= P.Together then
		clap(k)
	elseif k.Now >= my.Ready[side] then
		blow(k, side)
	else
		my.Want[side] = k.Now
	end
end

-- (the server claps when they were pressed together here, however the messages arrive)
function Way.Since(k, side)
	local M, early = mine(k), k.My.Want[3 - side]
	local other = M and M.Hands[3 - side]
	return early and k.Now - early or other and other.T and k.Now - other.T or nil
end

---------------------------------------------------------------- what the server says
function Way.On.Arms(k, at, edge)
	k.Show.Rise(k.S, at, edge, at ~= nil)
	if at then
		k.My.Eye = nil
		k:Cut(0.7)
		k:Kick(-2.5, 0, -1)
		k:Punch(7)
		k:Buzz("Burst")
	end
	return true
end
function Way.On.Slam(k, _, _, _, row) -- (the server counts; what you have done since goes on top)
	local M, my = mine(k), k.My
	if M and row and #my.Told > 0 then
		table.remove(my.Told, 1)
		for _, more in ipairs(my.Told) do row += more end
		if row >= k.P.Charge and my.Row < k.P.Charge then k:Word("NOW BOTH!", GOLD, true) end
		my.Row, M.Row = row, row
	end
	return M ~= nil
end
function Way.On.Crush(k) return mine(k) ~= nil end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local my, P, CAM, s = k.My, k.P, k.P.Camera, k.S
	local M, G = mine(k), k.Glide
	-- your hand moves the point over the ground, like a cursor
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	k.Yaw, k.Pitch = G.Look, 0
	if not M then -- (any move of your hand calls them)
		if math.abs(gx) + math.abs(gz) > 0.05 then
			my.Poke = not my.Poke
			local on = dir * (my.Poke and 26 or 27)
			G.X, G.Z = on.X, on.Z
			k:Point(G.X, G.Z)
		end
		s:Spot("Left")
		s:Spot("Right")
		s:Spot("Both")
		return k:Lane({ Back = 11, Up = 13, Side = 6, Ahead = 24 }), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far end
	local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + G.X, k.Foot.Z + G.Z, P.Near)
	G.X, G.Z = x - k.Foot.X, z - k.Foot.Z
	k.Spot = s:Ground(x, z)
	k:Point(G.X, G.Z)
	local L, R = M.Hands[1], M.Hands[2]
	local down = L.T and not L.Hit or R.T and not R.Hit
	M.Ox, M.Oz = k.Foot.X, k.Foot.Z
	PilotMoves.Follow(M, x, z, dt, P.Speed * (down and P.Heavy or 1), P.Soft, k.Range)
	M.At = s:Ground(M.X, M.Z)
	-- pressed a little too soon
	if my.Both then
		if k.Now >= math.max(my.Ready[1], my.Ready[2], M.T0 + 0.35) then clap(k) elseif k.Now - my.Both > P.Wait then my.Both = nil end
	else
		for side = 1, 2 do
			local w = my.Want[side]
			if w and k.Now - w > P.Wait then my.Want[side] = nil elseif w and k.Now >= math.max(my.Ready[side], M.T0 + 0.35) then blow(k, side) end
		end
	end
	-- where the fists hit; the one whose turn it is brighter. Charged: where the hands meet
	local glow = my.Row >= P.Charge
	for side, name in ipairs({ "Left", "Right" }) do
		if glow or s.Clap then
			s:Spot(name)
		else
			local at = k.Show.Below(s, M, side)
			local n = k:Count(at, P.Radius)
			s:Spot(name, at, P.Radius, n >= P.Good and GOLD or WHITE, my.Side == side and 0.75 or 0.15, P.Radius - 0.6)
		end
	end
	if glow then s:Spot("Both", M.At, k.A.ClapRadius, GOLD, 0.05 + 0.15 * (k.Now * 6 % 1), k.A.ClapRadius - 1) else s:Spot("Both") end
	-- the picture goes with them, seen from the castle
	local hx, hz = M.X - k.Foot.X, M.Z - k.Foot.Z
	local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(hx, 0, hz)) - G.Look)
	G.Look = PilotMath.Wrap(G.Look + off * (1 - math.exp(-CAM.Turn * dt)))
	k.Yaw = G.Look
	dir = PilotMath.Dir(G.Look)
	local at = M.At + (k.Spot - M.At) * Vector3.new(0.3, 0, 0.3)
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-CAM.Follow * dt)) or at
	local eye = my.Eye - dir * CAM.Back + Vector3.new(0, CAM.Up, 0)
	return CFrame.lookAt(eye, my.Eye + dir * CAM.Ahead), CAM.Fov, M.At + Vector3.new(0, 6, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Spot("Left")
	k.S:Spot("Right")
	k.S:Spot("Both")
	if k.S.Arms then
		k.S.At = workspace:GetServerTimeNow()
		k.Show.Rise(k.S)
	end
end

return Way
