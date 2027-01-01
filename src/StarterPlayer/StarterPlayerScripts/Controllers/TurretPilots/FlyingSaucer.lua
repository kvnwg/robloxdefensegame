-- Piloting the Flying Saucer (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you fly it. It hangs on your hand as if on a spring, so it comes
-- late and swings past. Hold: the beam, and whoever is under it goes up, and the cow. Let go: they fly on as fast as you were going, come down, and the
-- cow slides on through the crowd like a bowling ball. So: pick her up, get going along the row they stand in, let go before you are there. A track on the
-- ground runs ahead of you, where she would go now; gold: hardly any better one.
-- It flies here with the server's own maths (Util.SaucerFlight), at once; what hangs there falls the moment you let go.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local SaucerFlight = require(RS.Shared.Util.SaucerFlight)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local V3, UP = Vector3.new, Vector3.yAxis
local WHITE, GOLD, MINT = Color3.fromHex("ffffff"), Color3.fromHex("ffd35f"), Color3.fromHex("6fe8c8")
local PULL, OFF = 0.25, 14 -- of the difference to where the server has it, each time it says so; studs apart: over there at once
local DOTS = 4            -- along the way down to the ring
local STEPS = 4           -- rings that run along the track

local Way = { On = {} }

function Way.Start(k)
	-- On = it is yours; X, Z, VX, VZ = SaucerFlight; Was = where it was; Beam = since when the beam is on; Falls = what you let go of last
	k.My = { Was = {}, Look = 0 }
end

local function untrack(s)
	s:Spot("Land")
	for i = 1, STEPS do s:Spot("Way" .. i) end
	for i = 1, DOTS do s:Spot("Dot" .. i) end
end

function Way.Stop(k)
	local R = k.S.Ride
	if R then R.Mine = nil end
	k.S:Spot("Aim")
	untrack(k.S)
	k:Label(nil)
end

-- what would fall if you let go now: how many, and is the cow among them
local function load(k): (number, boolean)
	local R, M = k.S.Ride, k.S.Moo
	return R and R.N or 0, M ~= nil and M.Mode == "Up"
end

-- where it would come down, and stop: in front of a wall
local function lands(k): (Vector3, Vector3)
	local s, my = k.S, k.My
	local x, z, x2, z2 = SaucerFlight.Lands(my, k.P)
	local dx, dz = x2 - x, z2 - z
	x, z = PilotMoves.Clear(k.Foot, x, z, k.P.Near - 4) -- (never on its own castle)
	local mid = s:Ground(x, z)
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1 then return mid, mid end
	local wall = k:Wall(x, mid.Y + 2, z, dx / len, dz / len, len, 3)
	local far = (wall or len) / len
	return mid, s:Ground(x + dx * far, z + dz * far)
end

function Way.Press(k)
	local my = k.My
	if not my.On or my.Beam then return end
	my.Beam = k.Now
	k:Do("Ray", true)
	k:Kick(-0.8, 0, 0.2)
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local my, P, s = k.My, k.P, k.S
	if not my.Beam then return end
	my.Beam = nil
	k:Do("Ray", false)
	k:Label(nil)
	local n, cow = load(k)
	if n == 0 and not cow then return end
	local mid, stop = lands(k)
	local way = stop - mid
	local side = way.Magnitude > 1 and V3(-way.Z, 0, way.X).Unit or UP * 0
	local list, places = {}, {}
	for i = 1, k.A.Lift do
		local e = s.Ride.Hang[i]
		if e then
			local j = #list + 1
			local to = mid + way * (j / (n + 1)) + side * (j % 2 == 0 and P.Aside or -P.Aside)
			list[j], places[j] = e.M, s:Ground(to.X, to.Z)
		end
	end
	k:Do("Drop", mid, P.Fall, cow, list, places, stop)
	my.Falls = { At = mid, Stop = stop, T = k.Now + P.Fall, N = n, Cow = cow }
	k:Kick(1.6, 0, -0.5)
	k:Buzz("Light")
end

---------------------------------------------------------------- what the server says
function Way.On.Steer(k, at)
	local my = k.My
	my.On, my.X, my.Z, my.VX, my.VZ, my.Since = true, at.X, at.Z, 0, 0, k.Now
	my.Eye = nil
	k:Cut(0.7)
	return false
end

-- where mine was when the server's was there: the difference goes, a bit at a time
function Way.On.Track(k, at, _, cow)
	local my, M = k.My, k.S.Moo
	if not my.On then return false end
	if M and M.Mode == "Grass" then M.To = cow end
	local best
	for _, w in ipairs(my.Was) do
		if not best or math.abs(w.T - k.S.At) < math.abs(best.T - k.S.At) then best = w end
	end
	if best then
		local dx, dz = at.X - best.X, at.Z - best.Z
		local pull = dx * dx + dz * dz > OFF * OFF and 1 or PULL
		my.X, my.Z = my.X + dx * pull, my.Z + dz * pull
		for _, w in ipairs(my.Was) do w.X, w.Z = w.X + dx * pull, w.Z + dz * pull end
	end
	return true
end

function Way.On.Ray(k) return k.My.On == true end -- (mine is on already, or off)

function Way.On.Lift(k, list)
	local my = k.My
	my.Pops = (my.Pops or 0) + 1
	k:Kick(-0.3 * math.min(#list, 5), 0, 0)
	k:Buzz(#list >= 4 and "PlaceLockSmall" or "PlaceTick")
	return false
end

function Way.On.CowUp(k)
	local w, dir = k.S.Ship, PilotMath.Dir(k.Glide and k.Glide.Look or k.Yaw)
	k:Word("MOO!", C.Text, false, w and w.P - UP * 9 + V3(-dir.Z, 0, dir.X) * 15 or nil)
	k:Buzz("PlaceLockSmall")
	return false
end

function Way.On.Drop(k, mid, _, _, _, _, stop)
	local F = k.My.Falls
	if F and not F.Down then F.At, F.Stop = mid, stop end -- (not on the castle: it knows better)
	return false
end

local function bang(k, F)
	local r = SaucerFlight.Wide(k.P, F.N, F.Cow)
	local n = SaucerFlight.On(k:Monsters(), F.At.X, F.At.Z, F.Stop.X, F.Stop.Z, r)
	local much = math.clamp(n / 14, 0, 1)
	F.Down = k.Now
	k:Do("Bomb", F.At, F.Stop, r, n, much, F.Cow)
	k:Kick(-1.5 - 3 * much, 0, -0.5 - much)
	k:Punch(3 + 7 * much)
	k:Buzz(n == 0 and "Light" or much > 0.6 and "Burst" or "Knock")
end

function Way.On.Bomb(k, mid, stop, _, n, well, cow)
	local F, over = k.My.Falls, mid:Lerp(stop, 0.5) + UP * 9
	if n == 0 then
		k:Word(cow and "MOO?" or "WHOOPS", C.TextDim, false, over)
	elseif well >= 0.75 then
		k:Word((cow and "STRIKE! x" or "BOMBS AWAY! x") .. n, GOLD, true, over)
		k:Sound("RevealPop", { Speed = 0.85 })
	elseif well >= 0.35 then
		k:Word((cow and "MOO-SPLAT! x" or "SPLAT! x") .. n, C.Text, false, over)
	end
	return F ~= nil and F.Down ~= nil
end

---------------------------------------------------------------- every frame
-- your hand moves the point it flies to over the ground, like a cursor, seen the way the picture looks
local function hand(k, dt, CAM)
	local P, my, G = k.P, k.My, k.Glide
	local dir = PilotMath.Dir(G.Look)
	local gx, gz = -PilotMath.Wrap(k.Yaw - G.Look) * P.Glide[1], k.Pitch * P.Glide[2]
	G.X += -dir.Z * gx + dir.X * gz
	G.Z += dir.X * gx + dir.Z * gz
	local far = math.sqrt(G.X * G.X + G.Z * G.Z)
	if far > k.Range then G.X, G.Z = G.X * k.Range / far, G.Z * k.Range / far end
	local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + G.X, k.Foot.Z + G.Z, P.Near)
	G.X, G.Z = x - k.Foot.X, z - k.Foot.Z
	k.Spot = k.S:Ground(x, z)
	k:Point(G.X, G.Z)
	-- the picture turns with it round the castle
	-- (right beside the castle a small way round it is a big turn: slowly there)
	local out = V3(my.X - k.Foot.X, 0, my.Z - k.Foot.Z)
	local off = PilotMath.Wrap(PilotMath.Yaw(out) + math.rad(CAM.Past) - G.Look)
	local loose, turn = math.rad(CAM.Loose), CAM.Turn * math.clamp(out.Magnitude / 60, 0.2, 1)
	if math.abs(off) > loose then G.Look = PilotMath.Wrap(G.Look + (off - math.sign(off) * loose) * (1 - math.exp(-turn * dt))) end
	k.Yaw, k.Pitch = G.Look, 0
end

-- the way it would all go now: down the arc, a ring where it lands, the track it slides along
local function track(k, cf)
	local P, my, s = k.P, k.My, k.S
	local n, cow = load(k)
	if not my.Beam or n == 0 and not cow then
		untrack(s)
		my.Gold = nil
		return
	end
	local at, stop = lands(k)
	local r = SaucerFlight.Wide(P, n, cow)
	if k.Now >= my.Look then
		my.Look = k.Now + 0.08
		local list, was = k:Monsters(), my.Gold
		local there = SaucerFlight.On(list, at.X, at.Z, stop.X, stop.Z, r)
		my.Gold = there > 1 and there >= (was and 0.75 or 0.85) * P.Good * math.min(SaucerFlight.Best(list, r, P), P.Full)
		if my.Gold and not was then
			k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.25 })
			k:Buzz("Light")
		end
	end
	local far = PilotAim.Thick(k, cf, at)
	local colour = my.Gold and GOLD or WHITE
	local clear = my.Gold and 0.05 or 0.25
	s:Spot("Land", at, r, colour, clear, r - 0.45 * far, true)
	-- (arrows of light run along the track)
	local way = stop - at
	local len = way.Magnitude
	for i = 1, STEPS do
		local u = (i - 1 + k.Now * 3 % 1) / STEPS
		if len > r * 0.6 then s:Spot("Way" .. i, at + way * u + way.Unit * r * 0.5, r * (0.62 - 0.3 * u), colour, clear + 0.45 * u, r * (0.62 - 0.3 * u) - 0.5 * far, true) else s:Spot("Way" .. i) end
	end
	local from = s.Ship and s.Ship.P - UP * 9 or at + UP * 15
	for i = 1, DOTS do
		local u = (i + k.Now * 2.5 % 1) / (DOTS + 1)
		s:Spot("Dot" .. i, V3(from.X + (at.X - from.X) * u, from.Y + (at.Y - from.Y) * u * u, from.Z + (at.Z - from.Z) * u), 0.55, colour, 0.15, nil, true)
	end
end

function Way.Step(k, dt)
	local P, my, s, now = k.P, k.My, k.S, k.Now
	local CAM = PilotAim.Cam(k)
	if not my.On then
		local cf = PilotAim.Look(k) -- (the first move of your hand: out it comes)
		k.Far = nil
		return cf, CAM.Fov, k.Foot + UP * 6
	end
	if not k.Glide then k.Glide = { X = my.X - k.Foot.X, Z = my.Z - k.Foot.Z, Look = k.Yaw + math.rad(CAM.Past) } k.Yaw, k.Pitch = k.Glide.Look, 0 end
	local R = s.Ride
	if not R then
		k.Show.On.Steer(s, s:Ground(my.X, my.Z))
		R = s.Ride
	end
	hand(k, dt, CAM)
	SaucerFlight.Fly(my, k.Spot.X, k.Spot.Z, dt, P)
	table.insert(my.Was, { T = now, X = my.X, Z = my.Z })
	if #my.Was > 40 then table.remove(my.Was, 1) end
	R.Mine, R.X, R.Z, R.VX, R.VZ = true, my.X, my.Z, my.VX, my.VZ
	local ground = s:Ground(my.X, my.Z)
	k:Aim(ground)
	local F = my.Falls
	if F and not F.Down and now >= F.T then bang(k, F) end

	-- behind it and over it, looking down past its rim at the ground under it
	local dir, tip = PilotMath.Dir(k.Glide.Look), math.rad(CAM.Tip)
	-- (a phone: how fast it comes your way, and how far on your side of it you point. Its track and the pointer would lie under the gauge)
	local toward = math.max(-(my.VX * dir.X + my.VZ * dir.Z), 0)
	local near = math.max(-((k.Spot.X - my.X) * dir.X + (k.Spot.Z - my.Z) * dir.Z), 0)
	local lead = math.max(toward * (CAM.Lead or 0), near * (CAM.Near or 0))
	local see = ground + V3(my.VX, 0, my.VZ) * CAM.Ahead - dir * lead
	my.Eye = my.Eye and my.Eye:Lerp(see, 1 - math.exp(-CAM.Follow * dt)) or see
	local fast = math.sqrt(my.VX * my.VX + my.VZ * my.VZ) / P.Speed
	local off = CAM.Fast * fast + (CAM.Toward or 0) * lead
	my.Off = (my.Off or 0) + (off - (my.Off or 0)) * (1 - math.exp(-(CAM.Ease or 3) * dt))
	local eye = my.Eye - dir * (CAM.Back + my.Off) + UP * (CAM.Up + 0.7 * my.Off)
	local cf = CFrame.lookAt(eye, eye + dir * math.cos(tip) - UP * math.sin(tip))
	-- where you want it to go; whom the beam would take
	local far = PilotAim.Thick(k, cf, k.Spot)
	s:Spot("Aim", k.Spot, 1.5, MINT, 0.15, 1.5 - 0.3 * far, true)
	track(k, cf)
	local n, cow = load(k)
	local hangs = my.Beam and (n > 0 or cow)
	k:Label(hangs and P.Drop or nil, hangs and "Up" or nil)
	return cf, CAM.Fov, my.Eye + UP * 10
end

return Way
