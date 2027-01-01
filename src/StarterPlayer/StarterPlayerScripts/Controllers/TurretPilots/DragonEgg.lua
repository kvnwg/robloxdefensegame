-- Piloting the Dragon Egg (Controllers.PilotKit; docs/design-review/piloting/PLAN.md). As long as it is an egg you sit on top of it, and whoever is in there
-- kicks: it tips, you lean against it. Kept nicely in the middle it gets hot, and spits when you say so (or by itself); it tips over: a somersault, and up again.
-- Hatched, you ride it, however small it is: it flies on and on, your hand turns it, and as long as you hold it is down low and breathes fire along its way,
-- until it is out of breath. Leaning and flying are here at once, with the same maths as on the server (Util.PilotMoves); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local UP = Vector3.yAxis
local WHITE, HOT = Color3.fromHex("ffffff"), Color3.fromHex("ff8a2e")

local Way = { On = {} }

function Way.Start(k)
	-- Base = which way "straight on" is on the egg, Hand = when your hand last did something, Lean = { A, V }, Kick = when it kicks next, Down = it lies there
	-- until then, Warm = how nicely you sit, a moment on average; F = { X, Z, Yaw, Turn } the dragon in the air, Air = seconds of breath, Out = none left
	-- until you let go, Cam = which way the picture looks
	k.My = { Base = k.Yaw, Was = k.Yaw, Hand = -math.huge, Lean = { A = 0, V = 0 }, Kick = 0, Warm = 0, F = nil, Air = math.huge, Cam = k.Yaw, Egg = k.S.Drawn == 0 }
	k.Glide = nil
end

---------------------------------------------------------------- what the server says
function Way.On.Fell(k) return k.Playing end -- (it fell here already)

function Way.On.Sparks(k, points)
	if not k.Playing then return end
	local my = k.My
	my.Lean.V += k.P.Egg.Back * (math.random() < 0.5 and -1 or 1)
	k:Kick(-1.6, (math.random() - 0.5) * 2, 0.5)
	k:Buzz("PlaceLock")
	if my.Warm > 0.4 then k:Word(my.Warm > 0.75 and #points >= 9 and "TOASTY!" or "WARM!", HOT) end
end

function Way.On.Swoop(k, n, good)
	if not k.Playing then return end
	if n == 0 then
		k:Word("TOASTED GRASS", C.TextDim)
	elseif good >= 0.7 then
		k:Word(("BARBECUE! x%d"):format(n), C.Gold, true)
	else
		k:Word(("ROASTED! x%d"):format(n), HOT)
	end
end

---------------------------------------------------------------- your button
function Way.Press(k)
	local my, s = k.My, k.S
	if my.Egg then
		s.Bump, s.Up = k.Now, 1
		k:Sound("DragonSpit", { Speed = 1.5, Volume = 0.3 }) -- (a hiccup in there; the spit itself follows from the server)
		k:Buzz("PlaceLockSmall")
	elseif my.Air <= k.P.Ride.Least then
		k:Word("HIC!", C.TextDim)
		s:Dust(s.Mouth or s.P or k.Foot, 3, Color3.fromHex("6b6468"), 1.6)
	end
end

function Way.Release(k) k.My.Out = false end

---------------------------------------------------------------- on the egg
local function sit(k, dt)
	local my, s, E, CAM, now = k.My, k.S, k.P.Egg, PilotAim.Cam(k).Egg, k.Now
	local L = my.Lean
	-- it looks where they come from
	local sum, n = Vector3.zero, 0
	for _, m in ipairs(k:Monsters()) do
		local off = m.Position - k.Foot
		if off.Magnitude < k.Range then sum, n = sum + Vector3.new(off.X, 0, off.Z).Unit, n + 1 end
	end
	if n > 0 and sum.Magnitude > 0.3 * n then my.Base = PilotMath.Wrap(my.Base + PilotMath.Wrap(PilotMath.Yaw(sum) - my.Base) * (1 - math.exp(-CAM.Turn * dt))) end
	local right = -PilotMath.Wrap(k.Yaw - my.Was)
	if math.abs(right) > 1e-3 then my.Hand = now end
	k.Yaw, my.Was, k.Pitch = my.Base, my.Base, 0
	local on = now - my.Hand < E.Halt
	local dir = PilotMath.Dir(my.Base)
	local mine = { Lean = L.A, Warm = my.Warm, Look = dir }
	if my.Down then
		if now >= my.Down then
			my.Down, L.A, L.V, my.Kick, my.Hand = nil, 0, 0, now + E.Kicks[1], math.max(my.Hand, now - E.Halt * 0.5)
			k:Point(0, 0)
		end
	elseif on then
		PilotMoves.Balance(L, right, dt, E)
		if now >= my.Kick then
			local first = my.Kick == 0
			my.Kick = now + E.Kicks[1] + (E.Kicks[2] - E.Kicks[1]) * math.random()
			if not first then
				L.V += (E.Kick[1] + (E.Kick[2] - E.Kick[1]) * math.random()) * (math.random() < 0.5 and -1 or 1)
				s.Bump = now
				s:Burst(s:Point("Egg", (L.V > 0 and -1 or 1) * 1.4, 2.6, -0.6), { Color3.fromHex("ffc83d"), Color3.fromHex("e2402f") }, 4, { Speed = 11, Size = 0.4, Up = 1.2 })
				s:Sound("DragonCrack", k.Foot, { Speed = 1.3 })
				k:Kick(0.5, L.V * 1.5, 0.15)
				k:Buzz("PlaceTick")
			end
		end
		if math.abs(L.A) >= E.Over then
			L.A = math.sign(L.A) * E.Over * 1.03
			my.Down, my.Warm = now + E.Up, 0
			k.Show.Tumble(s, math.sign(L.A))
			k:Word("WHOOPS!", WHITE)
			k:Kick(-2, L.A * 6, 0.8)
			k:Buzz("Burst")
		end
		k:Point(L.A * E.Studs, 0)
		local well = math.clamp(1.6 - math.abs(L.A) / E.Good, 0, 1)
		my.Warm += (well - my.Warm) * (1 - math.exp(-2.2 * dt))
	else
		L.A *= math.exp(-3 * dt)
		L.V, my.Kick = 0, 0
		my.Warm *= math.exp(-dt)
	end
	mine.Lean = L.A
	k.Glide = { X = L.A * E.Studs, Z = 0, Look = my.Base }
	s.Mine = k.Playing and mine or nil
	k.Spot = k.Foot
	-- the picture: over your shoulder, down the lane, and it leans a little with you
	local z = k.Scale
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot - dir * CAM.Back * z + side * CAM.Side * z + UP * CAM.Up * z
	local at = k.Foot + dir * CAM.Ahead * z
	return CFrame.lookAt(eye, at) * CFrame.Angles(0, 0, -0.12 * L.A), CAM.Fov, k.Foot + UP * 4 * z
end

---------------------------------------------------------------- in the air
-- the thickest crowd in its reach (where the most stand round one of them)
local function thick(k): Vector3?
	local list = k:Monsters()
	local best, most = nil, 0
	for i = 1, #list, math.max(math.floor(#list / 20), 1) do
		local at = list[i].Position
		if (at - k.Foot).Magnitude < k.Range + 10 then
			local n = k:Count(at, 10)
			if n > most then best, most = at, n end
		end
	end
	return best
end

local function ride(k, dt)
	local my, s, R, CAM, now = k.My, k.S, k.P.Ride, PilotAim.Cam(k).Ride, k.Now
	local form = k.A.Forms[math.max(s.Drawn, 1)]
	local size, breath = form.Size, form.Long / R.Air
	local blow = false
	my.Air = math.min(my.Air, breath)
	if math.abs(PilotMath.Wrap(k.Yaw - my.Was)) > 1e-3 then my.Hand = now end
	if k.Held and not my.Out then
		if my.Air > (my.Blow and 0 or R.Least) then
			blow, my.Hand = true, now
		elseif my.Blow then
			my.Out = true
			k:Word("HIC!", C.TextDim)
			k:Buzz("PlaceTick")
		end
	end
	if blow and not my.Blow then
		k:Kick(-1.2, 0, 0.6)
		k:Punch(5)
		k:Buzz("PlaceLock")
	end
	my.Blow = blow
	my.Air = blow and math.max(my.Air - dt, 0) or math.min(my.Air + R.Refill * dt, breath)
	local on = k.Playing and now - my.Hand < k.P.Halt
	local F = my.F
	if on and not F then
		local at = s.P or k.Foot
		F = { X = at.X - k.Foot.X, Z = at.Z - k.Foot.Z, Yaw = s.P and s.Yaw or k.Yaw, Turn = 0 }
		my.F = F
	elseif not on then
		F, my.F = nil, nil
	end
	if F then
		k.Yaw = PilotMath.Wrap(F.Yaw + math.clamp(PilotMath.Wrap(k.Yaw - F.Yaw), -R.Hand, R.Hand)) -- (your hand is never farther round than that)
		local near = PilotMoves.Fly(F, k.Yaw, dt, blow and R.Swoop or R.Speed, R, k.Range)
		k.Yaw = PilotMath.Wrap(k.Yaw + PilotMath.Wrap(F.Yaw - k.Yaw) * math.min(near * 5 * dt, 1))
		k:Point(F.X, F.Z)
		s.Mine = { At = s:Ground(k.Foot.X + F.X, k.Foot.Z + F.Z), Yaw = F.Yaw, Turn = F.Turn, Blow = blow, Air = my.Air / breath }
		-- flown past them: an arrow says where they are
		if now >= (my.Look or 0) then my.Look, my.Crowd = now + 0.3, thick(k) end
		local over = my.Crowd and Vector3.new(my.Crowd.X - k.Foot.X - F.X, 0, my.Crowd.Z - k.Foot.Z - F.Z)
		local a = over and PilotMath.Yaw(over)
		my.Lost = a ~= nil and over.Magnitude > 12 and math.abs(PilotMath.Wrap(a - F.Yaw)) > (my.Lost and 0.45 or 0.8)
		s.Mine.Over = my.Lost and a or nil
		-- where its fire comes down: a ring that turns gold over a crowd
		local dir = PilotMath.Dir(F.Yaw)
		local reach = PilotMoves.Dive(F, blow, size, dt, R)
		local spot = s:Ground(k.Foot.X + F.X + dir.X * reach, k.Foot.Z + F.Z + dir.Z * reach)
		local n = k:Count(spot, form.Wide / 2)
		s:Spot("Aim", spot, form.Wide / 2, n >= 3 and C.Gold or WHITE, blow and 0.6 or 0.25, form.Wide / 2 - 0.9, true)
		k:Aim(spot)
		if blow and now >= (my.Beat or 0) then
			my.Beat = now + R.Beat
			k:Kick(math.random() * 0.25, (math.random() - 0.5) * 0.5, 0.05)
			if n > 0 then
				k:Kick(math.min(0.07 * n, 0.6), 0)
				k:Buzz(n >= 5 and "PlaceLockSmall" or "PlaceTick")
			end
		end
	else
		s.Mine = nil
		s:Spot("Aim")
	end
	my.Was = k.Yaw
	k.Pitch = 0
	-- the picture: close behind it and over it, down at what lies ahead
	local at = s.P or k.Foot + UP * 4
	k.Spot = s:Ground(at.X, at.Z)
	my.Cam = PilotMath.Wrap(my.Cam + PilotMath.Wrap((F and F.Yaw or k.Yaw) - my.Cam) * (1 - math.exp(-CAM.Follow * dt)))
	my.High = (my.High or at.Y) + (at.Y - (my.High or at.Y)) * (1 - math.exp(-4 * dt))
	local dir = PilotMath.Dir(my.Cam)
	local mid = Vector3.new(at.X, my.High, at.Z)
	local eye = mid - dir * (CAM.Back[1] + CAM.Back[2] * size) + UP * (CAM.Up[1] + CAM.Up[2] * size)
	-- (how much breath there is: beside it, off the end of its shoulder)
	if k.Playing and s.P then k:Meter(my.Air / breath, R.Least / breath, 1, at + (Vector3.new(-dir.Z, 0, dir.X) * 3.4 + UP * 2) * size * k.Scale) else k:Meter() end
	local ahead = Vector3.new(at.X, k.Spot.Y, at.Z) + dir * (CAM.Ahead[1] + CAM.Ahead[2] * size)
	return CFrame.lookAt(eye, ahead) * CFrame.Angles(0, 0, -0.35 * (s.Bank or 0)), CAM.Fov + (blow and 4 or 0), mid + UP * 3
end

function Way.Step(k, dt)
	local my, s = k.My, k.S
	if my.Egg and s.Drawn > 0 then -- (it hatched under you)
		my.Egg, my.Cam, my.Air, k.Glide, s.Mine = false, k.Yaw, math.huge, nil, nil
		k:Word("IT HATCHED!", C.Gold, true)
		k:Punch(10)
		k:Buzz("Burst")
	end
	if my.Egg then return sit(k, dt) end
	return ride(k, dt)
end

function Way.Stop(k)
	k.S.Mine = nil
	k.S:Spot("Aim")
	k:Meter()
end

return Way
