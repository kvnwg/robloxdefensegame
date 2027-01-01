-- Piloting the Frog King (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are his tongue. A click and it shoots at whoever is
-- nearest to the ring, and what stands beside them sticks to it too. Nobody there: a mouthful of mud. Full, the ring is as wide as his belly:
-- the next click is the jump. Click again as he lands and he bounces on to where the ring is then, twice at most.
-- The tongue, the jump, the landing and the bounces are here at once; what he bit and whom he hit comes from the server.
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, PINK, GREEN = Color3.fromHex("ffffff"), Color3.fromHex("ff7fb0"), Color3.fromHex("8fe36b")
local HIGH = 6 -- studs over the ground from which on somebody flies

local Way = { On = {} }

function Way.Start(k)
	-- Jump = { X, Z (from his foot), Lands, N = bounces so far, Down, Want }, as on the server (Services.Acts.FrogKing)
	k.My = { Next = 0, Lift = 0, Busy = 0 }
end

-- the nearest to the ring, seen from above; flyers first
local function nearest(k, x: number, z: number)
	local best, bestD
	for _, m in ipairs(k:Monsters()) do
		local d = math.sqrt((m.Position.X - x) ^ 2 + (m.Position.Z - z) ^ 2) - m.R
		if d <= k.P.Reach and not m.Model:GetAttribute("GoneKind") then
			if m.Position.Y - k.Spot.Y > HIGH then d -= 100 end
			if d < (bestD or math.huge) then best, bestD = m, d end
		end
	end
	return best
end

-- from a point (studs from his foot) towards the ring, at most `far` studs: where that is on the ground
local function reach(k, ax: number, az: number, far: number)
	local x, z = k.X - ax, k.Y - az
	local d = math.sqrt(x * x + z * z)
	if d > far then x, z = x * far / d, z * far / d end
	return k.S:Ground(k.Foot.X + ax + x, k.Foot.Z + az + z)
end

local function off(k, to: Vector3, wait: number, air: number, n: number)
	local my, P = k.My, k.P
	my.Jump = { X = to.X - k.Foot.X, Z = to.Z - k.Foot.Z, To = to, Lands = k.Now + wait + air, From = k.Now, N = n }
	my.Busy = my.Jump.Lands + P.Lie + P.Home
	my.Want = nil
end

local function jump(k)
	local P = k.P
	local to = reach(k, 0, 0, k.A.Leap)
	k:Aim(to)
	off(k, to, P.Crouch, P.Air, 0)
	k:Do("Leap", to, P.Crouch, P.Air, P.Lie, P.Home)
	k:Kick(-3, 0, 0.6)
	k:Punch(6)
	k:Buzz("Knock")
end

local function bounce(k, J)
	local P = k.P
	local to = J.Want.To
	local late = math.abs(J.Want.At - J.Lands)
	off(k, to, 0, P.Air, J.N + 1)
	k:Do("Boing", to, P.Air, P.Lie, P.Home)
	k:Kick(-2.5, 0, 0.4)
	k:Punch(5)
	k:Buzz("Knock")
	k.My.Boing = k.Now
	if late <= P.Sharp then k:Word("BOING!", C.Gold, true) else k:Word("BOING", C.Text) end
end

local function tongue(k)
	local P, my = k.P, k.My
	my.Want, my.Next = nil, k.Now + P.Every
	local m = nearest(k, k.Foot.X + k.X, k.Foot.Z + k.Y)
	local to = m and m.Position or k.Spot
	k:Aim(to)
	k:Do("Tongue", to, P.Tongue)
	k:Kick(-0.9, (math.random() - 0.5) * 0.8, -0.25)
	k:Buzz("PlaceTick")
end

function Way.Press(k)
	local P, my, J = k.P, k.My, k.My.Jump
	if J and k.Now < my.Busy - P.Home then
		if J.N < P.Bounces and not J.Want and k.Now >= J.Lands - P.Early then
			J.Want = { At = k.Now, To = reach(k, J.X, J.Z, P.Far) }
			if J.Down then bounce(k, J) else k:Sound("AssembleTick", { Speed = 1.3 }) end
		else
			k:Sound("FrogBurp", { Speed = 1.9, Volume = 0.35 }) -- (a squeak: too soon)
		end
		return
	end
	if k.Now < my.Busy or k.S.Away or k.Now < my.Next then
		my.Want = k.Now
		k:Sound("FrogBurp", { Speed = 2.1, Volume = 0.25 })
		return
	end
	if my.Full then jump(k) else tongue(k) end
end

---------------------------------------------------------------- what the server says
function Way.On.Tongue(k) return k.Playing end

function Way.On.Bite(k, list)
	if not k.Playing then return end
	local n = #list
	k:Kick(0.8 * n, 0, 0.15 * n)
	k:Buzz(n >= 2 and "Light" or "PlaceTick")
	if n >= k.A.Mouthful then k:Word("MOUTHFUL!", PINK) end
end

function Way.On.Lick(k, _, mud)
	if mud and k.Playing then k:Word("PTUI!", Color3.fromHex("d8b48a")) end
end

function Way.On.Leap(k, to, crouch, air)
	if not k.Playing then return end
	if k.My.Jump then return true end
	off(k, to, crouch, air, 0) -- (he was full before I knew)
end

function Way.On.Boing(k) return k.My.Jump ~= nil end

function Way.On.Flop(k, _, _, n)
	if not k.My.Told then return end -- (one of his own)
	k.My.Told -= 1
	if k.My.Told == 0 then k.My.Told = nil end
	if n >= k.P.Good and k.Now - (k.My.Boing or 0) > 0.6 then k:Word("SPLAT!", GREEN, true) end
	return true
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, k.P.Camera, k.My, k.S, k.Now
	local J = my.Jump
	if J and now >= my.Busy then J, my.Jump = nil, nil end
	-- he lands
	if J and not J.Down and now >= J.Lands then
		J.Down = true
		k:Do("Flop", J.To, k.A.Flop)
		my.Told = (my.Told or 0) + 1
		k:Kick(4, 0, -0.8)
		k:Punch(-7)
		k:Buzz("Burst")
		if J.Want then
			bounce(k, J)
			J = my.Jump
		end
	end
	local full = (s.State.Fat or 0) >= 0.99
	if full and not my.Full and not J and k.Playing then
		k:Word("FULL! JUMP!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.8 })
		k:Buzz("Light")
	end
	if my.Full ~= full then my.Full = full end
	local free = now >= my.Busy and not s.Away
	if free and my.Want and now >= my.Next then
		local late = now - my.Want
		my.Want = nil
		if late < P.Home + P.Every then if full then jump(k) else tongue(k) end end
	end

	my.Lift += ((J and now < my.Busy - P.Home and 1 or 0) - my.Lift) * (1 - math.exp(-6 * dt))
	k.Round = not J and P.Sticky or nil -- (right at the castle's foot, too, the ring stays over the gauge)
	local cf = PilotAim.Look(k, CAM.Lift * my.Lift)
	local far = PilotAim.Thick(k, cf, k.Spot)
	local got
	if J then
		local can = J.N < P.Bounces and now < J.Lands + P.Lie
		k:Label(can and P.Bounce or nil)
		if can then
			-- where he would bounce to, and a ring that closes in on him: click when it is shut
			local to = J.Want and J.Want.To or reach(k, J.X, J.Z, P.Far)
			local left = math.max(J.Lands - now, 0) / P.Air
			local open = now >= J.Lands - P.Sharp * 1.5
			s:Spot("Aim", to, k.A.Flop, J.Want and C.Gold or PINK, J.Want and 0.05 or 0.2, k.A.Flop - 0.45 * far, true)
			local r = 2 + (k.A.Flop - 1) * left
			s:Spot("Time", J.To, r + 0.5, open and C.Gold or WHITE, open and 0.05 or 0.3, r, true)
		else
			s:Spot("Aim")
			s:Spot("Time")
		end
	else
		s:Spot("Time")
		k:Label(full and P.Jump or nil)
		if full then
			local to = reach(k, 0, 0, k.A.Leap)
			s:Spot("Aim", to, k.A.Flop, C.Gold, 0.15, k.A.Flop - 0.5 * far, true)
		else
			got = nearest(k, k.Foot.X + k.X, k.Foot.Z + k.Y)
			s:Spot("Aim", k.Spot, P.Sticky, got and PINK or WHITE, got and 0.05 or 0.4, P.Sticky - 0.32 * far, true)
		end
		if free then k:Aim(k.Spot) end
	end
	k.Show.Here(s, got and k.Playing and got.Model or nil, now)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S:Spot("Time")
	k.Show.Here(k.S)
end

return Way
