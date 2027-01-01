-- Piloting the Tornado Jar (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you swing the storm about. It is heavy: it swings past where your
-- hand is and has to turn round. On the far side of the crowd something lies about (a campfire, a heap of snow, logs, a cow): go and get it, right through
-- them, and the next one lies on the other side again. With three in it, it glows, and in the thick of them everything flies out. No button.
-- The storm and what it takes along are here at once, with the same maths as on the server (Util.PilotMoves); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local UP = Vector3.yAxis
local WHITE = Color3.fromHex("ffffff")
local NAMES = { F = { "FIRE!", Color3.fromHex("ff8a2e") }, S = { "SNOW!", Color3.fromHex("bfe3f7") }, L = { "LOGS!", Color3.fromHex("e0a868") }, C = { "MOOO!", Color3.fromHex("ff9db0") } }

local Way = { On = {} }

function Way.Start(k)
	-- F = where it is and how fast it goes (studs from the foot), Look = which way the picture looks, At = where its middle is, Beat = the next hits,
	-- Roof = how high over the ground the server has it, High = here, a moment later
	k.My = { F = nil, Look = k.Yaw, At = nil, Beat = 0, Word = 0, Roof = 0, High = 0 }
	k.Glide = nil
end

---------------------------------------------------------------- what the server says
function Way.On.Go(k, _, to)
	local F = k.My.F
	if not F or not k.Playing then return end
	k.My.Roof = to.Y - k.S:Ground(to.X, to.Z).Y -- (it climbs over its own building)
	-- (mine is a little ahead of the server's: only if it is far off, or it stands still)
	local dx, dz = to.X - k.Foot.X - F.X, to.Z - k.Foot.Z - F.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far > 14 then
		F.X += dx * 0.5
		F.Z += dz * 0.5
	end
end

function Way.On.Pick(k, kind, n)
	if not k.Playing then return end
	local full = #(k.S.State.Load or "") >= k.P.Holds
	if n == 0 then k:Word("JUST AIR!", C.TextDim) elseif not full then k:Word(NAMES[kind][1], NAMES[kind][2]) end
	k:Buzz("PlaceLock")
	k:Punch(3)
end

function Way.On.Burst(k, _, n)
	if not k.Playing then return end
	k:Punch(13)
	k:Kick(-3, (math.random() - 0.5) * 4, 1.4)
	k:Buzz("Burst")
	k:Word(n >= 8 and ("WHOOOSH! x%d"):format(n) or "WHOOOSH!", C.Gold, true)
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local F, foot = my.F, k.Foot
	if not F then
		local at = s.Foot or foot + PilotMath.Dir(k.Yaw) * 12
		F = { X = at.X - foot.X, Z = at.Z - foot.Z, Vx = 0, Vz = 0 }
		my.F, my.Focus = F, at
		k.Glide = { X = F.X, Z = F.Z, Look = k.Yaw, Far = 20 }
	end
	-- your hand: never farther ahead of it than a leash
	local G = k.Glide
	local right, up = -PilotMath.Wrap(k.Yaw - my.Look), k.Pitch
	local dir = PilotMath.Dir(my.Look)
	local gx, gz = right * P.Glide[1], up * P.Glide[2]
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local dx, dz = G.X - F.X, G.Z - F.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far > P.Leash then G.X, G.Z = F.X + dx * P.Leash / far, F.Z + dz * P.Leash / far end
	far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z, far = G.X * k.Range / far, G.Z * k.Range / far, k.Range end
	k:Point(G.X, G.Z)
	-- the storm
	local out = s.Storm ~= nil and s.Leg ~= nil and s.Leg.Kind == "Go"
	if k.Playing and out then
		PilotMoves.Drift(F, G.X, G.Z, dt, P.Speed, P.Gain, P.Soft)
	elseif s.Foot then
		F.X, F.Z, F.Vx, F.Vz = s.Foot.X - foot.X, s.Foot.Z - foot.Z, 0, 0
	end
	my.High += (my.Roof - my.High) * (1 - math.exp(-9 * dt))
	local at = s:Ground(foot.X + F.X, foot.Z + F.Z) + UP * my.High
	s.Mine = k.Playing and out and at or nil
	k.Spot = at
	if k.Playing and out then
		k:Aim(at + UP * 6)
		s:Spot("Hand", s:Ground(foot.X + G.X, foot.Z + G.Z), 2.4, WHITE, 0.25, 1.5, true)
		local thing = s.Thing
		if thing and not thing.Taken and (thing.At.X - at.X) ^ 2 + (thing.At.Z - at.Z) ^ 2 <= P.Pick ^ 2 then
			s.At = now
			k.Show.Fetch(s)
			k:Kick(-0.8, (math.random() - 0.5) * 1.5, 0.4)
		end
		if now >= my.Beat then
			my.Beat = now + 1 / P.Ticks
			local n = 0
			for _, m in ipairs(k:Monsters()) do
				if (m.Position.X - at.X) ^ 2 + (m.Position.Z - at.Z) ^ 2 <= (k.A.Radius + m.R) ^ 2 then
					n += 1
					if n <= 5 then s:Spark(m.Position + UP * 1.5, 2, WHITE, 1.6) end
				end
			end
			if n > 0 then
				k:Kick(math.min(0.1 * n, 0.8), (math.random() - 0.5) * math.min(0.2 * n, 1.4))
				k:Buzz(n >= 5 and "PlaceLockSmall" or "PlaceTick")
			end
		end
		if #(s.State.Load or "") >= P.Holds then
			if not my.Full then k:Word("INTO THEM!", C.Gold) end
			my.Full = true
		else
			my.Full = false
		end
	else
		s:Spot("Hand")
	end
	-- the picture: from up high beside the jar, along the lane; it stays with the crowd, and the storm swings through it
	local focus = at
	local sum, n = Vector3.zero, 0
	for _, m in ipairs(k:Monsters()) do
		if (m.Position - at).Magnitude < 60 then sum, n = sum + m.Position, n + 1 end
	end
	if n > 0 then
		local mid = sum / n
		focus = at:Lerp(Vector3.new(mid.X, at.Y, mid.Z), CAM.Crowd)
	end
	my.Focus = my.Focus:Lerp(focus, 1 - math.exp(-CAM.Along * dt))
	local off = my.Focus - foot
	if off.X * off.X + off.Z * off.Z > 324 then my.Look = PilotMath.Wrap(my.Look + PilotMath.Wrap(PilotMath.Yaw(off) - my.Look) * (1 - math.exp(-CAM.Turn * dt))) end
	k.Yaw, k.Pitch = my.Look, 0
	dir = PilotMath.Dir(my.Look)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local close = 1 - math.clamp((off.Magnitude - 14) / 16, 0, 1) -- (1: they stand at the foot of the wall)
	local by = CAM.By * close
	-- (the storm nearer to the jar than the crowd: a little more of the near side, or it stands behind the gauge)
	my.Low = (my.Low or 0) + (math.clamp((my.Focus - at):Dot(dir) - 4, 0, 16) * CAM.Down - (my.Low or 0)) * (1 - math.exp(-3 * dt))
	local mid = my.Focus - dir * (CAM.Near * (1 - close * 1.1) + my.Low) - side * CAM.Off -- (the gauge and the buttons are at the bottom)
	return CFrame.lookAt(mid - dir * (CAM.Back - by * 0.4) + side * (CAM.Side + by) + UP * CAM.Up, mid), CAM.Fov, my.Focus + UP * 6
end

function Way.Stop(k)
	k.S.Mine = nil
	k.S:Spot("Hand")
	k.S:Spot("Thing")
end

return Way
