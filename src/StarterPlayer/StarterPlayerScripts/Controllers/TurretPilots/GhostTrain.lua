-- Piloting the Ghost Train (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): drive it, seen from above. It goes where you pull it, and lays its
-- track as it goes, through everybody and through walls. Drive a loop round them: when the track closes, everybody inside is haunted. Hold: full steam.
-- Every few you run over there is a wagon more.
-- The train is where this client has it: the server follows it (Services.Acts.GhostTrain), at most as fast as it can go. Loops close here at once.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local GOLD, WHITE = Color3.fromHex("ffcf33"), Color3.fromHex("ffffff")
local OVER = Vector3.new(0, 2, 0)

local Way = { On = {} }

function Way.Start(k)
	k.My = { Look = k.Yaw, Hit = {}, Row = 0, HandAt = os.clock() }
	k.Pitch = 0
end

function Way.Press(k)
	k:Sound("TrainHorn", { Volume = 0.35, Speed = 2.2 })
	k:Kick(1.4, 0, 0.6)
	k:Punch(3)
	k:Buzz("PlaceLockSmall")
	k.My.HandAt = os.clock()
end
function Way.Release(k)
	k:Sound("TrainChuff", { Volume = 0.5, Speed = 0.5 })
	k.My.HandAt = os.clock()
end

---------------------------------------------------------------- what the server says
-- off it goes (also after a rest)
function Way.On.Depart(k, at, yaw)
	local my, P = k.My, k.P
	k.Show.Depart(k.S, at, yaw, true)
	local dir = PilotMath.Dir(yaw)
	my.Aim = Vector3.new(dir.X, 0, dir.Z) * P.Rein * 0.7
	my.Look, my.Eye, my.HandAt = yaw, nil, os.clock()
	k.Yaw, k.Pitch = yaw, 0
	k:Point(at.X - k.Foot.X, at.Z - k.Foot.Z)
	k:Cut(0.7)
	k:Kick(-2, 0, -1)
	return true
end

-- (the clink of who it runs over is here at once)
function Way.On.Hit(k) return k.Playing end

function Way.On.Loop(k, at, wide, n, good)
	if not k.Playing then return end
	local my, over = k.My, at + OVER
	if k.Now - (my.LoopAt or -9) > 0.6 then k:Do("Loop", at, wide, n, good) end -- (it closed there, not here)
	my.Row = good >= 0.8 and my.Row + 1 or 0
	if n == 0 then
		k:Word("NOBODY GOT ON", C.TextDim, false, over)
	elseif my.Row >= 3 then
		k:Word("GHOST TOWN! x" .. n, C.Gold, true, over)
		k:Sound("RevealPop", { Speed = 0.8 + 0.06 * math.min(my.Row, 6) })
	elseif good >= 0.8 then
		k:Word("ALL ABOARD! x" .. n, C.Gold, true, over)
	else
		k:Word("LOOP! x" .. n, WHITE, false, over)
	end
	return true
end

---------------------------------------------------------------- every frame
-- your hand pulls it: a rein, seen from above; it stays where you leave it, and the train drives on that way
local function hand(k, dt: number): number
	local my, P = k.My, k.P
	local right, up = -PilotMath.Wrap(k.Yaw - my.Look), k.Pitch
	if math.abs(right) + math.abs(up) > 0.002 or k.Held then my.HandAt = os.clock() end
	local dir = PilotMath.Dir(my.Look)
	my.Aim += Vector3.new(-dir.Z, 0, dir.X) * (right * P.Glide[1]) + dir * (up * P.Glide[2])
	if my.Aim.Magnitude > P.Rein then my.Aim = my.Aim.Unit * P.Rein end
	k.Yaw, k.Pitch = my.Look, 0
	return PilotMath.Yaw(my.Aim)
end

local function runOver(k, S)
	local my, P, new = k.My, k.P, {}
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - S.At.X, m.Position.Z - S.At.Z
		if dx * dx + dz * dz <= (P.Wide / 2 + m.R) ^ 2 and k.Now >= (my.Hit[m.Model] or 0) then
			my.Hit[m.Model] = k.Now + P.Again
			table.insert(new, m.Model)
		end
	end
	if #new > 0 then
		k:Do("Hit", new)
		k:Kick(-0.25 * math.min(#new, 4), (math.random() - 0.5) * 1.5, 0)
		k:Buzz("Light")
	end
end

function Way.Step(k, dt)
	local my, P, CAM, s = k.My, k.P, k.P.Camera, k.S
	local S = s.Snake
	local look = PilotMath.Dir(my.Look)
	if not S or not S.Own or S.Ends then -- (waiting for it to come out: any move of your hand calls it)
		if math.abs(PilotMath.Wrap(k.Yaw - (my.Was or k.Yaw))) > 0.002 or k.Held then
			my.Poke = not my.Poke
			k:Point(my.Poke and 1 or 2, 1)
		end
		my.Was = k.Yaw
		return k:Lane({ Back = 10, Up = 16, Side = 0, Ahead = 24 }), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	my.Was = nil
	local want = hand(k, dt)
	if not k.Playing and k.Now - S.Born > 1 then
		k.Show.Off(s) -- (it fights by itself again)
		s:Spot("Aim")
		s:Spot("Close")
	else
		local going = os.clock() - my.HandAt < P.Halt
		local x, z = PilotMoves.Drive(S, want, not going and 0 or k.Held and P.Fast or P.Speed, dt, P, k.Foot.X, k.Foot.Z, k.Range - 1)
		if S.V > 0.5 then
			local laid = PilotMoves.Lay(S, s:Ground(x, z), P)
			k:Point(S.At.X - k.Foot.X, S.At.Z - k.Foot.Z)
			runOver(k, S)
			local first = laid and PilotMoves.Loop(S, P.Close, P)
			if first then
				local mx, mz, area, wide = PilotMoves.Land(S, first)
				if area >= P.Small then
					local n = 0
					for _, m in ipairs(k:Monsters()) do if PilotMoves.Inside(S, first, m.Position.X, m.Position.Z) then n += 1 end end
					S.Mark = #S.Trail
					my.LoopAt = k.Now
					k:Do("Loop", s:Ground(mx, mz), wide, n, math.min(n / P.Full, 1))
					local much = math.min(n / P.Full, 1)
					k:Kick(-1.5 - 2.5 * much, 0, -0.5 - much)
					k:Punch(3 + 7 * much)
					k:Buzz(much > 0.5 and "Burst" or "PlaceLockSmall")
				end
			end
		end
		-- the track you could close it with lights up
		local T, dir = S.Trail, PilotMath.Dir(S.Yaw)
		local ahead, near, point = S.At + dir * 9, 10, nil
		for i = #T - math.ceil(P.Skip / P.Lay), S.Mark + 1, -1 do
			local l = (T[i] - ahead).Magnitude
			if l < near then near, point = l, T[i] end
		end
		if point then s:Spot("Close", point, 1.9 + 0.3 * math.sin(k.Now * 14), GOLD, 0.15) else s:Spot("Close") end
		s:Spot("Aim", s:Ground(S.At.X + my.Aim.X, S.At.Z + my.Aim.Z), 1.5, k.Held and GOLD or WHITE, 0.1, 0.8)
	end
	-- from above, always the same way up
	my.Eye = my.Eye and my.Eye:Lerp(S.At, 1 - math.exp(-CAM.Follow * dt)) or S.At
	local at = my.Eye + my.Aim * 0.35
	local more = math.clamp((S.V - P.Speed) / (P.Fast - P.Speed), 0, 1)
	local eye = my.Eye - look * CAM.Back + Vector3.new(0, CAM.Up + 4 * more, 0)
	return CFrame.lookAt(eye, at + look * CAM.Ahead), CAM.Fov + 5 * more, my.Eye + Vector3.new(0, 4, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S:Spot("Close")
	k.Show.Off(k.S)
end

return Way
