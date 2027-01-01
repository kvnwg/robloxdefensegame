-- Piloting Boss on a Leash (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are the boss you beat, and that is your ball. Point and it gallops
-- there, over everybody in its way. A press throws the ball where you point: be there when it comes down. You catch it in the air and land on them with
-- all your weight, bigger after every catch; the third time you are as big as you ever were.
-- Where it runs and what it catches is this client's own at once (the server runs after the same point with the same legs); who is hit is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")

local Way = { On = {} }

function Way.Start(k)
	k.My = { Look = k.Yaw, Hit = {}, Row = 0, Gone = 0, Busy = 0, Done = {} }
	k.Glide = { X = k.X, Z = k.Y, Look = k.Yaw, Far = 0 }
	k.Pitch = 0
end

local function flat(a, b): number return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end

---------------------------------------------------------------- the ball
local function throw(k)
	local my, P, D = k.My, k.P, k.S.Dog
	my.Want = nil
	local far = flat(k.Spot, D.At)
	my.Ball = { At = k.Spot, Far = far, T1 = k.Now + P.Fly[1] + P.Fly[2] * far }
	k:Do("Throw", k.Spot, P.Fly[1] + P.Fly[2] * far)
	k:Kick(1.6, 0, 0.4)
	k:Punch(2)
	k:Buzz("PlaceTick")
end

local function ready(k): boolean
	local my, D = k.My, k.S.Dog
	return D ~= nil and D.Own and not D.Out and not my.Ball and k.Now >= my.Gone and k.Now >= my.Busy
end

function Way.Press(k)
	if ready(k) then throw(k) return end
	k.My.Want = k.Now
	k:Sound("PetBark", { Volume = 0.3, Speed = 1.25 }) -- (it has no ball: it barks)
	k:Buzz("Light")
end

local function thump(k, kind)
	local P, D = k.P, k.S.Dog
	if k.Stopped or not D or k.Now - (k.My.Done.Not or -9) < 0.8 then return end
	local big = kind >= P.Row
	local n = k:Count(D.At, big and P.True.Rings[2] or P.Slam[kind + 1])
	k.My.Done.Thump = k.Now
	k:Do("Thump", D.At, kind, n)
	local much = big and 1 or math.min(n / P.Full, 1) * 0.7
	k:Kick(-1.5 - 4 * much, (math.random() - 0.5) * 2 * much, -0.5 - 1.5 * much)
	k:Punch(3 + 9 * much)
	k:Buzz(n > 0 and "Burst" or "PlaceLockSmall")
end

-- it comes down: is it there?
local function down(k)
	local my, P, D = k.My, k.P, k.S.Dog
	local B = my.Ball
	my.Ball = nil
	if flat(D.At, B.At) > P.Catch then
		my.Gone, my.Done.Miss = k.Now + P.Back, k.Now
		k:Do("Miss", B.At)
		k:Buzz("Error")
		return
	end
	local kind = 0
	my.Was = my.Row
	if B.Far >= P.Far then
		my.Row += 1
		kind = my.Row
	end
	local wait = P.Bound
	if kind >= P.Row then
		my.Row, wait = 0, P.True.Wait
		my.Busy = k.Now + wait + P.True.After
		my.Wide = k.Now + wait * P.Camera.Dive -- (back and up with it, and down with it)
	end
	my.Gone, my.Done.Catch = k.Now + wait, k.Now
	k:Do("Catch", D.At, kind)
	k:Kick(2.4, 0, 0.6)
	k:Buzz("PlaceLockSmall")
	k.S:Later(wait, function() thump(k, kind) end)
end

---------------------------------------------------------------- what the server says
function Way.On.Out(k, at, secs)
	k.Show.Out(k.S, at, secs, at ~= nil)
	local my = k.My
	my.Ball, my.Row, my.Gone, my.Busy, my.Want = nil, 0, 0, 0, nil
	if at then
		my.Eye = nil
		k:Cut(0.7)
		k:Kick(-2, 0, -1)
		k:Punch(6)
		k:Buzz("PlaceLockSmall")
	end
	return true
end
function Way.On.Throw(k) return k.Playing end
function Way.On.Catch(k, _, kind)
	local my = k.My
	if k.Now - (my.Done.Catch or -9) < 0.6 then return true end -- (it was here at once)
	my.Row, my.Ball = kind % k.P.Row, nil
	if kind >= k.P.Row then
		my.Busy = k.Now + k.P.True.Wait + k.P.True.After
		my.Wide = k.Now + k.P.True.Wait * k.P.Camera.Dive
	end
	return false
end
function Way.On.Thump(k, _, kind, n)
	local my, P = k.My, k.P
	if k.Playing then
		if kind >= P.Row then
			k:Word(n > 0 and "WHO'S A GOOD BOSS! x" .. n or "GOOD BOSS!", GOLD, true)
			k:Sound("RevealPop", { Speed = 0.7 })
		elseif kind == 0 then
			k:Word("TOO EASY!", C.TextDim)
		elseif n == 0 then
			k:Word("CATCH!", WHITE)
		else
			k:Word((kind == 1 and "CATCH! x" or "AND AGAIN! x") .. n, GOLD, n >= P.Full * 0.5)
			k:Sound("RevealPop", { Speed = 0.9 + 0.15 * kind })
		end
	end
	return k.Now - (my.Done.Thump or -9) < 0.6
end
function Way.On.Miss(k)
	local my = k.My
	if k.Playing then k:Word("SQUEAK!", C.TextDim) end
	if k.Now - (my.Done.Miss or -9) < 0.6 then return true end
	if k.Now - (my.Done.Catch or -9) < 0.6 then my.Row, my.Busy, my.Done.Not = my.Was, 0, k.Now end -- (it looked like a catch from here)
	my.Ball, my.Gone = nil, k.Now + k.P.Back
	return false
end

---------------------------------------------------------------- every frame
-- whoever it runs over: a clink, a knock
local function trample(k, D)
	local my, P, n = k.My, k.P, 0
	local r = P.Wide[D.Row + 1] / 2
	for _, m in ipairs(k:Monsters()) do
		if k.Now >= (my.Hit[m.Model] or 0) and flat(m.Position, D.At) <= r + m.R then
			my.Hit[m.Model] = k.Now + P.Again
			n += 1
			if n <= 2 then k.S:Dust(m.Position, 1, WHITE, 1.6) end
		end
	end
	if n > 0 then
		k:Sound("PlayBlock", { Volume = 0.3, Speed = 0.8 + 0.1 * math.min(n, 5) })
		k:Kick(-0.25 * math.min(n, 4), (math.random() - 0.5) * 1.4, 0)
		k:Buzz("Light")
	end
end

function Way.Step(k, dt)
	local my, P, CAM, s = k.My, k.P, PilotAim.Cam(k), k.S
	local D, G = s.Dog, k.Glide
	-- your hand moves the point over the ground, like a cursor
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	k.Yaw, k.Pitch = G.Look, 0
	if not D or not D.Own then -- (at home: any move of your hand calls it)
		if math.abs(gx) + math.abs(gz) > 0.05 then
			my.Poke = not my.Poke
			local on = dir * (my.Poke and 28 or 29)
			G.X, G.Z = on.X, on.Z
			k:Point(G.X, G.Z)
		end
		s:Spot("Aim")
		return k:Lane({ Back = 15, Up = 18, Side = 6, Ahead = 24 }), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local hx, hz = D.X - k.Foot.X, D.Z - k.Foot.Z
	local lead = math.sqrt((G.X - hx) ^ 2 + (G.Z - hz) ^ 2)
	if lead > P.Lead then G.X, G.Z = hx + (G.X - hx) * P.Lead / lead, hz + (G.Z - hz) * P.Lead / lead end
	local far, most = math.sqrt(G.X * G.X + G.Z * G.Z), k.A.Chain - P.Slack
	if far > most then G.X, G.Z = G.X * most / far, G.Z * most / far end
	k.Spot = s:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	if not D.Out then
		if k.Now >= my.Busy then
			PilotMoves.Walk(D, k.Spot.X, k.Spot.Z, dt, P, function(x, z, dx, dz, max) return k:Wall(x, D.At.Y + 1, z, dx, dz, max, P.Body) end)
			-- (round a corner the server's may have gone the other way: then over to it)
			local real = s.State.Dog
			if typeof(real) == "Vector3" and flat(real, D.At) > P.Apart then
				local pull = 1 - math.exp(-5 * dt)
				D.X, D.Z = D.X + (real.X - D.X) * pull, D.Z + (real.Z - D.Z) * pull
			end
			D.At = s:Ground(D.X, D.Z)
			if D.VX * D.VX + D.VZ * D.VZ > 64 then trample(k, D) end
		else
			D.VX, D.VZ = 0, 0
		end
		if my.Ball and k.Now >= my.Ball.T1 then down(k)
		elseif my.Want and ready(k) then
			if k.Now - my.Want < 0.6 then throw(k) else my.Want = nil end
		end
	end
	k:Label(my.Ball and P.Fetch or nil)
	s:Spot("Aim", k.Spot, 1.5, my.Ball and GOLD or WHITE, 0.1, 0.8)
	-- the picture goes with it, and slowly turns to where it is seen from the castle
	local out = math.sqrt(hx * hx + hz * hz)
	if out > 12 then
		local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(hx, 0, hz)) - G.Look)
		G.Look = PilotMath.Wrap(G.Look + off * (1 - math.exp(-CAM.Turn * math.clamp((out - 12) / 30, 0, 1) * dt))) -- (right at the castle it would spin)
		k.Yaw = G.Look
		dir = PilotMath.Dir(G.Look)
	end
	local to = my.Ball and my.Ball.At or k.Spot
	local at = D.At + (to - D.At) * Vector3.new(0.35, 0, 0.35)
	at -= dir * math.max((D.At - to):Dot(dir), 0) * 0.42 -- (towards the castle: further, or the keys would lie over it)
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-CAM.Follow * dt)) or at
	-- (close to the castle it looks down over the wall; further off the bigger it is)
	local close = math.clamp(1 - (out - 16) / 20, 0, 1)
	my.Close = my.Close and my.Close + (close - my.Close) * (1 - math.exp(-3 * dt)) or close
	local w = (k.Now < (my.Wide or 0) and CAM.Wide or 1) * (1 + 0.06 * my.Row)
	my.W = (my.W or 1) + (w - (my.W or 1)) * (1 - math.exp(-(w > (my.W or 1) and 11 or 6) * dt))
	local back, up = CAM.Back + (CAM.Close[1] - CAM.Back) * my.Close, CAM.Up + (CAM.Close[2] - CAM.Up) * my.Close
	local eye = my.Eye - dir * (back * my.W) + Vector3.new(0, up * my.W, 0)
	return CFrame.lookAt(eye, my.Eye + dir * CAM.Ahead + Vector3.new(0, 3 + 22 * (my.W - 1), 0)), CAM.Fov, D.At + Vector3.new(0, 7, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Spot("Aim")
	k:Label(nil)
	k.Show.Out(k.S)
end

return Way
