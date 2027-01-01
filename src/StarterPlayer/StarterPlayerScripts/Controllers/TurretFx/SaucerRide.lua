-- SaucerRide: the Flying Saucer under somebody's hand (Controllers.TurretShows.FlyingSaucer has the rest of it, and the props). What its pilot and
-- everybody else see: the saucer banks as it flies, whoever it has beamed up swings behind it, and the cow goes up and comes down, again and again.
-- From the act (Services.Acts.FlyingSaucer, Pilot): Steer, Track, Ray, Lift, CowUp, Test, Drop, Slip, Bomb, Graze, Leave (listed there).
-- s.Ride = { X, Z, VX, VZ, Mine = its pilot moves it (Controllers.TurretPilots.FlyingSaucer), T0, From = where it was when it began, Beam = its ray,
--   Hang = { [place] = { M, T0, Fall } }, N = how many hang there, Down = { [monster] = the same, on its way down } }; s.Moo = the cow: { A, Mode = "Grass" | "Up" | "Falls" | "Slides" | "Home", T0, At, From, D }
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis
local hex = Color3.fromHex
local MINT, GOLD, DUST, WHITE, GRASS = hex("6fe8c8"), hex("ffd35f"), hex("e2d6b8"), hex("ffffff"), hex("6fae3e")
local HANGS = 9          -- studs under the saucer's middle they hang
local COW_HANGS = 12.5
local LAG = 0.11         -- of its speed they swing behind it
local GROWS = 0.55       -- seconds until it is as big as that, and there

local function smooth(u) return u * u * (3 - 2 * u) end

local SaucerFlight = require(game:GetService("ReplicatedStorage").Shared.Util.SaucerFlight)

return function(Show, H) -- H.Ship(s), H.Hit(s, tool, ray, n), H.Tools
	local Ride = {}

	function Ride.At(s): Vector3
		local R = s.Ride
		return s:Ground(R.X, R.Z)
	end

	-- where the i-th hangs: a ring of six, three lower down, all of them a bit behind
	local function place(s, i: number, t: number): Vector3
		local R, low = s.Ride, i > 6
		local a = (low and (i - 6) / 3 or i / 6) * 2 * math.pi + t * 1.1
		local r, down = low and 2.6 or 5.4, HANGS + (low and 3.4 or 0)
		local lag = LAG * (down / HANGS)
		return s.Ship.P + V3(cos(a) * r - R.SX * lag, -down, sin(a) * r - R.SZ * lag)
	end
	local function cowAt(s): Vector3
		local R = s.Ride
		return s.Ship.P + V3(-R.SX * LAG * 1.3, -COW_HANGS, -R.SZ * LAG * 1.3)
	end

	---------------------------------------------------------------- from the act
	function Show.On.Steer(s, at)
		local w = H.Ship(s)
		s:Sound("SaucerFly", at)
		s.Ride = { X = at.X, Z = at.Z, VX = 0, VZ = 0, SX = 0, SZ = 0, T0 = s.At, From = w.P, S0 = w.Size, Hang = {}, N = 0, Down = {} }
		w.Leg, w.Ray = nil, nil
		if s.Crop then s.Crop.T0 = -1e6 end -- (its last circle in the grass goes: there are rings to look at now)
	end

	function Show.On.Track(s, at, v, cow)
		local R, M = s.Ride, s.Moo
		if not R then -- (somebody who came later)
			Show.On.Steer(s, at)
			R = s.Ride
		end
		if M and M.Mode == "Grass" then M.To = cow elseif not M then Show.On.Graze(s, cow, 0.01) end
		R.VX, R.VZ = v.X, v.Z
		R.OX, R.OZ = at.X - R.X, at.Z - R.Z -- (over there in the next moments)
	end

	function Show.On.Ray(s, on: boolean)
		local R, w = s.Ride, s.Ship
		if not R or not w then return end
		if on then
			local g = Ride.At(s)
			w.Ray = { At = g, To = g, T0 = s.At, Tests = 1e3, Trip = 0, List = {}, Till = 1e6, Size = s.A.Pilot.Size, Hang = function(i, t)
				local n = 0
				for k = 1, 9 do
					if R.Hang[k] then
						n += 1
						if n == i then return place(s, k, t) end
					end
				end
				return nil
			end }
			R.Hum = s.At
			s:Sound("SaucerBeam", g)
			s:Ring(g, s.A.Pilot.Radius * 1.1, 0.35, MINT, 2)
		elseif w.Ray and w.Ray.Hang then
			w.Ray.Till = s.At - w.Ray.T0
		end
	end

	function Show.On.Lift(s, list, times, places)
		local R = s.Ride
		if not R or not s.Ship then return end
		for n, m in ipairs(list) do
			local start = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
			local i = places[n]
			if start and i then
				local e = { M = m, T0 = s.At }
				R.Hang[i], R.Down[m] = e, nil
				local last, up = start, s.A.Pilot.Up
				s:Carry(m, times[n] + 1, function(_, t, h)
					local f = e.Fall
					if not f then
						if s.Ride ~= R or not s.Ship then return nil end
						local u = smooth(math.min(t / up, 1))
						last = start:Lerp(place(s, i, t), u)
						return CF(last) * ANG(rad(30) * sin(t * 4 + i) * u + 0.02 * R.SZ, i * 2 + t * 1.8, rad(38) * sin(t * 3.1 + i * 2) * u - 0.02 * R.SX)
					end
					local u = math.clamp((workspace:GetServerTimeNow() - f.T0) / f.D, 0, 1)
					f.From = f.From or last
					local to = f.To + UP * h.Mid
					return CF(f.From.X + (to.X - f.From.X) * u, f.From.Y + (to.Y - f.From.Y) * u * u, f.From.Z + (to.Z - f.From.Z) * u) * ANG(rad(330) * u, i * 2, rad(120) * u)
				end)
			end
		end
		R.N = 0
		for _ in pairs(R.Hang) do R.N += 1 end
		if s.Ship.Ray then
			for i = 1, 9 do s.Ship.Ray.List[i] = i <= R.N or nil end
		end
		s:Sound("SaucerLift", Ride.At(s), { Speed = 1 + 0.05 * R.N, Volume = 0.6 })
	end

	-- (its pilot saw it fall at once; then the act says where it really lands)
	local function falls(s, m, land, seconds)
		local R = s.Ride
		if not R then return end
		for i, e in pairs(R.Hang) do
			if e.M == m then
				R.Hang[i], R.Down[m] = nil, e
				R.N -= 1
				e.Fall = { T0 = s.At, D = seconds, To = land }
				return e
			end
		end
		if R.Down[m] then R.Down[m].Fall.To = land end
	end

	function Show.On.Slip(s, list, lands, seconds)
		for i, m in ipairs(list) do
			if m and falls(s, m, lands[i], seconds) then
				s:Later(seconds, function() s:Dust(lands[i] + UP * 0.6, 1, DUST, 2) end)
			end
		end
	end

	function Show.On.Drop(s, mid, seconds, cow, list, lands, stop)
		for i, m in ipairs(list) do if m then falls(s, m, lands[i], seconds) end end
		local M = s.Moo
		if cow and M and M.Mode == "Falls" then
			M.At, M.Stop = mid, stop
		elseif cow and M then
			M.Mode, M.T0, M.D, M.From, M.At, M.Long = "Falls", s.At, seconds, M.A and M.A.CF and M.A.CF.Position or cowAt(s), mid, false
			M.Stop = stop
			s:Sound("SaucerDrop", mid, { Volume = 0.5, Speed = 1.3 })
		end
	end

	function Show.On.Test(s, at, n)
		local w = s.Ship
		local r = w and w.Ray
		if not r or not r.Hang then return end
		r.At, r.To = at, at
		n = math.max(math.floor((s.At - r.T0 - s.A.Up) / s.A.Each), 0) + 1 -- (the tool that is out there now)
		H.Hit(s, H.Tools[n % 3 + 1], r, 1)
	end

	function Show.On.Bomb(s, mid, stop, wide, n, well, cow)
		local P = s.A.Pilot
		local big = 0.35 + 0.65 * (well or 0)
		local way = stop - mid
		if cow then
			local M = s.Moo
			if M and M.Mode == "Falls" then
				M.Mode, M.T0, M.At, M.Stop, M.To = "Slides", s.At, mid, stop, nil
				M.Spin = (way.X > 0 and 1 or -1) * math.min(way.Magnitude / 4, 7)
			end
			s:Sound("SaucerCow", mid)
			if way.Magnitude > 8 then s:Sound("LogRoll", mid) end
		end
		s:Sound("SaucerDrop", mid, { Volume = 0.7 + 0.5 * big })
		s:Shake(0.3 + 0.5 * big, 0.3, mid)
		s:Ring(mid, wide, 0.45, cow and GOLD or DUST, 3)
		s:Burst(mid + UP, { DUST, GRASS, cow and WHITE or MINT }, math.floor(6 + 12 * big), { Speed = 18 + 10 * big, Up = 1.8, Size = 0.9, Life = 0.7, Ground = mid.Y, Spread = wide * 0.5 })
		for i = 1, 4 do s:Dust(mid + V3(cos(i * 1.57), 0.1, sin(i * 1.57)) * wide * 0.55, 1, DUST, 5) end
		-- on it goes, and the lawn with it
		for i = 1, way.Magnitude > 6 and 5 or 0 do
			s:Later(SaucerFlight.When(i / 5.5, P), function()
				local at = mid + way * (i / 5.5)
				s:Burst(at + UP * 0.5, { GRASS, DUST, cow and WHITE or GRASS }, 5, { Speed = 15, Up = 1.9, Size = 0.8, Life = 0.6, Ground = mid.Y, Spread = wide * 0.4 })
				s:Dust(at, 2, DUST, 3.5)
			end)
		end
		if n > 0 then s.Joy = s.At end
	end

	function Show.On.CowUp(s)
		local M = s.Moo
		if not M or M.Mode == "Up" then return end
		M.Mode, M.T0, M.From = "Up", s.At, M.Now or M.At
		s:Sound("SaucerLift", M.From, { Speed = 0.8 })
	end

	-- she comes down out of the saucer as it sets off
	function Show.On.Graze(s, at, seconds)
		if s.Moo then s:Free(s.Moo.A) end
		if s.Cow then s:Free(s.Cow.A) s.Cow = nil s:Beam("Fetch") end
		s.Moo = { A = s:Actor("Cow", 1 / s.Scale), At = at, Mode = "Falls", Long = true, T0 = s.At, D = math.max(seconds, 0.01), Turn = (at.X * 7 + at.Z) % 6 }
	end

	function Show.On.Leave(s)
		Show.On.Ray(s, false)
		local w, M = s.Ship, s.Moo
		if s.Ride and w then -- (as big again as it is by itself)
			w.Leg = { From = w.P, To = Ride.At(s) + UP * H.High, T0 = s.At, D = 0.6, S0 = w.Size, S1 = 1 }
		end
		s.Ride = nil
		if M then M.Mode, M.T0, M.From = "Home", s.At, M.Now or M.At end
	end

	---------------------------------------------------------------- every frame
	-- where the saucer is: w.P, w.Size (true: it is being flown)
	function Ride.Ship(s, w, dt: number, now: number): boolean
		local R, P = s.Ride, s.A.Pilot
		if not R then return false end
		if not R.Mine then
			R.X, R.Z = R.X + R.VX * dt, R.Z + R.VZ * dt
			if R.OX then
				local k = 1 - math.exp(-9 * dt)
				R.X, R.Z = R.X + R.OX * k, R.Z + R.OZ * k
				R.OX, R.OZ = R.OX * (1 - k), R.OZ * (1 - k)
			end
		end
		local soft = 1 - math.exp(-7 * dt)
		R.SX, R.SZ = R.SX + (R.VX - R.SX) * soft, R.SZ + (R.VZ - R.SZ) * soft
		local u = smooth(math.clamp((now - R.T0) / GROWS, 0, 1))
		local at = Ride.At(s) + UP * P.High
		w.P = u < 1 and R.From:Lerp(at, u) + UP * 5 * sin(u * math.pi) or at
		w.Size = R.S0 + (P.Size - R.S0) * u
		if w.Ray and w.Ray.Hang then w.Ray.At = Ride.At(s) w.Ray.To = w.Ray.At end
		return true
	end

	function Ride.Cow(s, dt: number, now: number)
		local M = s.Moo
		if not M then return end
		local a, t = M.A, now - M.T0
		if not a then s.Moo = nil return end
		local G = a.Groups
		local kick, walks = 0, 0
		if M.Mode == "Falls" then
			local u = math.clamp(t / M.D, 0, 1)
			if not M.From then M.From = s.Ship and s.Ship.P - UP * 4 or M.At + UP * 24 end
			local p = M.From:Lerp(M.At, u)
			M.Now = V3(p.X, M.From.Y + (M.At.Y - M.From.Y) * u * u, p.Z)
			a.CF = CF(M.Now) * ANG(0, M.Turn + 4 * (1 - u), 0) * ANG(rad(30) * sin(u * 9) * (1 - u), 0, rad(-340) * (1 - u) * (M.Long and 0 or 1))
			a.Size, kick = M.Long and 0.4 + 0.6 * math.min(u * 2, 1) or 1, 1
			if M.Long and u >= 1 then
				M.Mode, M.T0, M.Long = "Grass", now, false
				s:Sound("SaucerCow", M.At, { Volume = 0.6 })
				s:Ring(M.At, 7, 0.4, DUST, 2)
			end
		elseif M.Mode == "Slides" then -- on her belly, round and round, legs out
			local P = s.A.Pilot
			local u = SaucerFlight.Slid(t, P)
			local p = M.At:Lerp(M.Stop, u)
			M.Now, a.Size, kick = s:Ground(p.X, p.Z), 1, 1
			a.CF = CF(M.Now + UP * (0.9 * math.abs(sin(u * 9)) * (1 - u) - 0.8 * (1 - u))) * ANG(0, M.Turn + M.Spin * u, 0) * ANG(rad(9) * sin(u * 14) * (1 - u), 0, rad(12) * sin(u * 11) * (1 - u))
			if t >= P.Slide then
				M.Mode, M.T0, M.At, M.Turn = "Grass", now, M.Now, M.Turn + M.Spin
			end
		elseif M.Mode == "Grass" then
			if M.To then
				local way = (M.To - M.At) * V3(1, 0, 1)
				if way.Magnitude > 0.3 then
					walks = math.min(way.Magnitude / 2, 1)
					local turn = math.atan2(-way.X, -way.Z)
					M.Turn += ((turn - M.Turn + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-8 * dt))
				end
				local p = M.At:Lerp(M.To, 1 - math.exp(-6 * dt))
				M.At = s:Ground(p.X, p.Z)
			end
			M.Now = M.At
			local hop = math.exp(-t * 7)
			a.Size = 1
			a.CF = CF(M.At) * ANG(0, M.Turn, 0) * CF(0, math.abs(sin(t * 11)) * 1.4 * hop + math.abs(sin(now * 12)) * 0.7 * walks, 0) * ANG(rad(5) * sin(now * 12) * walks, 0, rad(7) * sin(t * 20) * hop)
		elseif M.Mode == "Up" then
			local to = s.Ride and s.Ship and cowAt(s) or M.From + UP * 14
			local u = smooth(math.min(t / 0.4, 1))
			M.Now = M.From:Lerp(to, u)
			local R = s.Ride
			a.Size, kick = 1, 1
			a.CF = CF(M.Now) * ANG(R and 0.014 * R.SZ or 0, 0, R and -0.014 * R.SX or 0) * ANG(rad(12) * sin(t * 5) * u, M.Turn + t * 1.3, rad(14) * sin(t * 4) * u)
		else -- home she goes, small again
			local u = t / 0.6
			if u >= 1 then
				s:Free(a)
				s.Moo = nil
				return
			end
			M.Now = M.From:Lerp(s.Ship and s.Ship.P - UP * 4 or M.From + UP * 20, u * u)
			a.Size, kick = 1 - 0.8 * u * u, 1
			a.CF = CF(M.Now) * ANG(0, M.Turn + u * 9, 0)
		end
		local step = rad(34) * sin(now * 15) * walks
		G.LegsF.CF, G.LegsB.CF = ANG(rad(50) * kick + rad(16) * sin(now * 17) * kick + step, 0, 0), ANG(rad(-50) * kick - rad(16) * sin(now * 15) * kick - step, 0, 0)
		local eats = M.Mode == "Grass" and walks < 0.2 and smooth(math.clamp((t - 0.4) * 2.5, 0, 1)) or 0
		G.CowHead.CF = ANG(rad(-46) * eats + rad(4) * sin(now * 11) * (1 - kick), rad(14) * sin(now * 2.2) * eats, 0)
		G.CowTail.CF = ANG(rad(18) + rad(70) * kick, 0, rad(34) * sin(now * 5))
	end

	function Ride.Free(s)
		if s.Moo then s:Free(s.Moo.A) end
		s.Moo, s.Ride = nil, nil
	end
	return Ride
end
