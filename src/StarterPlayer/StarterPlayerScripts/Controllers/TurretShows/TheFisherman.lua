-- The Fisherman: swings the rod back and casts; the float flies out on its line. Then he pulls: the rod bends double, the reel
-- rattles, and the monster itself (s:Carry) sails up into the sky upside down, kicking, and comes down on its friends. A boss only
-- jerks the line until it snaps back.
-- From the act (Services.Acts.TheFisherman): Cast(monster or false, where, seconds till the hook is there); Reel(monster, from, to,
--   seconds); Drop(where, how wide, monsters hit); Tug(monster, where, seconds, the last one?); Miss().
-- With a pilot: Cast; Hang(monster, from, seconds the line holds): it is pulled up and hangs there kicking; Track(where): over that place;
--   Let(where, how far up 0-1, seconds it falls, slipped off by itself?); Boot(from, to, seconds): only an old boot.
local EARTH = { Color3.fromHex("8a6a44"), Color3.fromHex("a5834f"), Color3.fromHex("7fae4a") }
local DUST, WATER = Color3.fromHex("e6dcc4"), Color3.fromHex("a9e2f7")
local LINE = Color3.fromHex("fffaf0")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local THICK = 0.13 -- of the line: seen from the next lane
local LET_GO = 0.74 -- of the time in the air: then it falls

local Show = { On = {}, Props = {} }

function Show.Props.Float(k)
	k:Ball(nil, "FloatBall", 0, 0, 0, 0.95, k.C.Red)
	k:Disc(nil, "FloatCap", 0, 0.34, 0, 0.7, 0.34, k.C.White)
	k:Box(nil, "FloatHook", 0, -0.75, 0, 0.13, 0.6, 0.13, k.C.Steel)
	k:Box(nil, "FloatHook", 0, -1.05, -0.17, 0.13, 0.13, 0.45, k.C.Steel)
end

function Show.Props.Boot(k)
	k:Box(nil, "Shaft", 0, 0.45, 0.35, 0.95, 1.7, 0.95, Color3.fromHex("6b4a30"))
	k:Box(nil, "Cuff", 0, 1.2, 0.35, 1.15, 0.3, 1.15, Color3.fromHex("8a6a44"))
	k:Box(nil, "Foot", 0, -0.4, -0.25, 0.95, 0.75, 1.9, Color3.fromHex("5c3f29"))
	k:Box(nil, "Sole", 0, -0.85, -0.25, 1.05, 0.22, 2.05, Color3.fromHex("33261d"))
	k:Box(nil, "Toe", 0, -0.35, -1.25, 0.6, 0.35, 0.2, k.C.Skin) -- (a hole in it)
	k:Box(nil, "Weed", 0.3, 0.7, -0.2, 0.3, 1.1, 0.2, Color3.fromHex("5f9a3a"), { rz = 14 })
end

local function tip(s) return s:Point("Rod3", 1.05, 6.92, -5.38) end

-- the line from the tip of the rod to a point; sag: how much it hangs through
local function line(s, to, sag)
	local a = tip(s)
	local p = {}
	for i = 0, 6 do
		local k = i / 6
		p[i + 1] = a:Lerp(to, k) - V3(0, 4 * sag * k * (1 - k), 0)
	end
	s:Rope("Line", p, THICK * s.Scale, THICK * s.Scale, LINE)
end

-- the rod: up = degrees it is lifted (less than 0: put down), bend = degrees each of its pieces gives way
local function rod(s, up, bend)
	local g = s.Groups
	g.Rod.CF, g.Rod2.CF, g.Rod3.CF = ANG(rad(up), 0, 0), ANG(rad(-bend), 0, 0), ANG(rad(-bend * 1.3), 0, 0)
	-- (the float hangs straight down whatever the rod does)
	g.Hook.CF = ANG(rad(-up + bend * 2.3), 0, 0)
end

local function out(s, on)
	s.Groups.Hook.Size = on and 0 or 1
	if not on then
		s:Rope("Line")
		s:Free(s.Float)
		s.Float = nil
	end
end

-- the line is in: the float pops up at the tip again
local function home(s)
	s.Busy = false
	out(s, false)
	s:Play("Float", 0.35, function(k) s.Groups.Hook.Size = k * (1.7 - 0.7 * k) end, function() s.Groups.Hook.Size = 1 end)
end

function Show.On.Cast(s, m, at, seconds)
	local g = s.Groups
	s:Sound("RodCast")
	s:Stop("Float")
	s:Stop("Snap")
	s.Busy = true
	s.CastNo = (s.CastNo or 0) + 1
	local no = s.CastNo
	s:Play("Cast", seconds, function(k)
		if k < 0.45 then -- back over his shoulder
			local t = sin(k / 0.45 * math.pi / 2)
			rod(s, 62 * t, -8 * t)
			g.Body.CF = ANG(rad(9) * t, 0, 0)
			return
		end
		local t = (k - 0.45) / 0.55
		local whip = math.min(t * 3, 1)
		rod(s, 62 - 84 * whip, 14 * sin(whip * math.pi))
		g.Body.CF = ANG(rad(9 - 19 * whip), 0, 0)
		if not s.Float then
			out(s, true)
			s.Float = s:Actor("Float", 1.2)
		end
		local to = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position or at
		local a = tip(s)
		local p = a:Lerp(to, t) + V3(0, 12 * t * (1 - t), 0)
		if s.Float then s.Float.CF = CF(p) * ANG(t * 14, 0, 0) end
		line(s, p, 3 * (1 - t))
	end)
	-- (nothing came after it: he reels it in)
	s:Later(seconds + 0.5, function() if s.Busy and s.CastNo == no and not s.Plays.Reel and not s.Plays.Tug and not s.Plays.Snap then home(s) end end)
end

function Show.On.Reel(s, m, from, to, seconds)
	local g = s.Groups
	s.Busy = true
	s:Stop("Cast")
	s:Stop("Float")
	out(s, true)
	s:Sound("RodHook", from)
	s:Sound("RodReel")
	for i = 1, 2 do s:Later(seconds * 0.26 * i, function() s:Sound("RodReel") end) end
	s:Burst(from, EARTH, 6, { Speed = 9, Size = 0.4, Ground = from.Y - 2 })
	s:Dust(from, 4, DUST, 1.1)
	-- up over the wall in a steep arc past the rod, then down on the others
	if not s.Float then s.Float = s:Actor("Float", 1.2) end
	local a = tip(s)
	local high = math.max(a.Y + 3, to.Y + s.A.High)
	local over = V3(to.X * 0.55 + a.X * 0.45, high, to.Z * 0.55 + a.Z * 0.45)
	local last = from
	local function hook(k) -- where the hook is (over the monster's middle by half of it)
		if k < LET_GO then
			local t = k / LET_GO
			local u = 1 - (1 - t) ^ 1.8
			local p = from:Lerp(over, u)
			return V3(p.X, from.Y + (high - from.Y) * sin(u * math.pi / 2), p.Z)
		end
		local t = (k - LET_GO) / (1 - LET_GO)
		return V3(over.X + (to.X - over.X) * t, over.Y + (to.Y - over.Y) * t * t + 2.2 * t * (1 - t), over.Z + (to.Z - over.Z) * t)
	end
	local spin = (s.Carried or 0) % 2 == 0 and 1 or -1
	s.Carried = (s.Carried or 0) + 1
	s:Carry(m, seconds, function(k, t, h)
		local p = hook(k)
		local up = math.min(k / 0.12, 1)
		if k < LET_GO then -- hangs by its boots
			return CF(p - V3(0, (h.Mid + 0.25 * h.Size) * up, 0)) * ANG(0, spin * t * 3.2, 0) * ANG(rad(180) * up + 0.35 * sin(t * 9) * up, 0, 0)
		end
		local f = (k - LET_GO) / (1 - LET_GO)
		return CF(p - V3(0, h.Mid * (1 - f), 0) + V3(0, 0.6 * h.Size * f, 0)) * ANG(0, spin * t * 3.2, 0) * ANG(rad(180 + 90 * f), 0, 0)
	end)
	s:Play("Reel", seconds, function(k)
		local t = k * seconds
		local p = hook(math.min(k, LET_GO))
		last = p
		if k < LET_GO then
			local pull = math.min(k / 0.1, 1)
			local pump = sin(t * 13)
			rod(s, -8 + 30 * k / LET_GO + 5 * pump, 24 * pull * (1 - 0.45 * k) + 4 * pump)
			g.Body.CF = ANG(rad(-6 + 22 * pull * k + 2 * pump), 0, 0)
			g.Reel.CF = ANG(-t * 26, 0, 0)
			line(s, p, 0)
			if s.Float then s.Float.CF = CF(p) * ANG(t * 3, t * 5, 0) end
		else -- lets go: the rod springs back up, the empty line whips home
			local f = (k - LET_GO) / (1 - LET_GO)
			rod(s, 24 * (1 - f) + 16 * sin(f * 9) * (1 - f), -12 * sin(f * 12) * (1 - f))
			g.Body.CF = ANG(rad(10) * (1 - f), 0, 0)
			if f < 0.8 then
				local p = last:Lerp(tip(s) - V3(0, 2, 0), f / 0.8)
				line(s, p, 4 * f)
				if s.Float then s.Float.CF = CF(p) * ANG(f * 20, 0, 0) end
			elseif s.Busy then
				home(s)
			end
		end
	end, function()
		if s.Busy then home(s) end
		rod(s, 0, 0)
	end)
end

function Show.On.Drop(s, at, wide, n)
	s:Burst(at + V3(0, 0.5, 0), EARTH, 16, { Speed = 13, Size = 0.6, Ground = at.Y })
	s:Dust(at, 9, DUST, 2.2)
	s:Ring(at, wide, 0.35, DUST, 1.3)
	s:Sound("FishDrop", at)
	if n > 2 then -- a good one: he nods
		s:Play("Nod", 0.5, function(k) s.Groups.Face.CF = ANG(rad(-14) * math.abs(sin(k * math.pi * 2)), 0, 0) end)
	end
end

function Show.On.Tug(s, m, at, seconds, last)
	local g = s.Groups
	s.Busy = true
	s:Stop("Cast")
	s:Stop("Float")
	out(s, true)
	s:Sound("RodSnap")
	s:Burst(at, EARTH, 4, { Speed = 8, Size = 0.4 })
	s:Play("Tug", seconds, function(k)
		local to = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position or at
		local jerk = math.exp(-4 * k) -- it pulls back
		rod(s, 10 * (1 - jerk) - 14 * jerk, 30 * (0.55 + 0.45 * jerk))
		g.Body.CF = ANG(rad(9 * (1 - jerk) - 17 * jerk), 0, rad(3) * sin(k * 30) * jerk)
		g.Reel.CF = ANG(k * 9 * jerk, 0, 0)
		local a = tip(s)
		local p = {}
		for i = 0, 6 do -- (the line hums)
			local q = i / 6
			p[i + 1] = a:Lerp(to, q) + V3(0, 0.5 * sin(q * math.pi * 3 + k * 60) * jerk * sin(q * math.pi), 0)
		end
		s:Rope("Line", p, THICK * s.Scale, THICK * s.Scale, LINE)
	end, function()
		if last then
			home(s)
			s:Play("Snap", 0.4, function(k) rod(s, 34 * (1 - k) * math.cos(k * 14), -10 * (1 - k)) end, function() rod(s, 0, 0) end)
		end
	end)
	s:Later(seconds + 0.4, function() if s.Busy and not s.Plays.Tug and not s.Plays.Reel and not s.Plays.Cast then home(s) end end)
end

function Show.On.Miss(s)
	home(s)
	s:Play("Nod", 0.8, function(k) s.Groups.Face.CF = ANG(0, rad(18) * sin(k * math.pi * 4) * (1 - k), 0) end)
end

---------------------------------------------------------------- with a pilot
-- The catch hangs on the line over the ground at h.X, h.Z, higher and higher (h.Up 0 to 1). h.Where() says where to (your own ring, or what the
-- server says); it swings behind.
function Show.Hoist(s, m, from, seconds, where)
	local g, P = s.Groups, s.A.Pilot
	s.Busy = true
	s:Stop("Cast")
	s:Stop("Float")
	s:Stop("Snap")
	out(s, true)
	s:Sound("RodHook", from)
	s:Burst(from, EARTH, 6, { Speed = 9, Size = 0.4, Ground = from.Y - 2 })
	s:Dust(from, 4, DUST, 1.1)
	if not s.Float then s.Float = s:Actor("Float", 1.2) end
	s.Carried = (s.Carried or 0) + 1
	local spin = s.Carried % 2 == 0 and 1 or -1
	local h = { From = from, X = from.X, Z = from.Z, Floor = s:Ground(from.X, from.Z).Y, LagX = 0, LagZ = 0, Up = 0, Where = where, Since = s.At }
	s.Hung = h
	h.High = function()
		local u = 1 - (1 - math.min(h.Up, 1)) ^ 2
		return from.Y + (h.Floor + P.High - from.Y) * u
	end
	-- the monster: by its boots on the hook, then it falls, turning over
	s:Carry(m, seconds + P.Fall + 1, function(_, t, body)
		local up = math.min(t / 0.14, 1)
		local fall = h.Fall
		if not fall then
			local lean = ANG(0.055 * h.LagZ, 0, -0.055 * h.LagX)
			return CF(h.X, h.High(), h.Z) * lean * CF(0, -(body.Mid + 0.25 * body.Size) * up, 0)
				* ANG(0, spin * t * 2.6, 0) * ANG(rad(180) * up + 0.35 * sin(t * 11) * up, 0, 0)
		end
		local k = math.clamp((workspace:GetServerTimeNow() - fall.At) / fall.For, 0, 1)
		local y0 = fall.Y - body.Mid
		return CF(fall.To.X, y0 + (fall.To.Y + 0.6 * body.Size - y0) * k * k, fall.To.Z)
			* ANG(0, spin * (fall.At - h.Since) * 2.6, 0) * ANG(rad(180 + 90 * k), 0, 0)
	end)
	local was, click = 0, 0
	s:Play("Reel", seconds + 0.6, function(k)
		local t = k * (seconds + 0.6)
		local dt = math.max(t - was, 1e-3)
		was = t
		local to = where()
		local near = h.Own and 1 or 1 - math.exp(-9 * dt)
		local x, z = h.X + (to.X - h.X) * near, h.Z + (to.Z - h.Z) * near
		-- (how it lags behind: a weight on a string)
		local vx, vz = math.clamp((x - h.X) / dt, -40, 40), math.clamp((z - h.Z) / dt, -40, 40)
		h.SwingX, h.SwingZ = (h.SwingX or 0) + ((vx * 0.4 - h.LagX) * 60 - (h.SwingX or 0) * 5) * dt, (h.SwingZ or 0) + ((vz * 0.4 - h.LagZ) * 60 - (h.SwingZ or 0) * 5) * dt
		h.LagX += h.SwingX * dt
		h.LagZ += h.SwingZ * dt
		h.X, h.Z, h.Floor, h.Up = x, z, to.Y, math.min(t / P.Rise, 1)
		local pull, pump = math.min(t / 0.12, 1), sin(t * 15) * (1 - 0.7 * h.Up)
		rod(s, -10 + 34 * h.Up + 6 * pump, 26 * pull - 6 * h.Up + 5 * pump)
		g.Body.CF = ANG(rad(-7 + 20 * h.Up + 2 * pump), 0, rad(-3) * math.clamp(h.LagX * 0.1, -2, 2))
		if h.Up < 1 then g.Reel.CF = ANG(-t * 30, 0, 0) end
		if h.Up < 1 and t >= click then
			click = t + 0.24
			s:Sound("RodReel", nil, { Speed = 1 + 0.35 * h.Up })
		end
		local at = V3(h.X, h.High(), h.Z)
		h.At = at
		line(s, at, 0)
		if s.Float then s.Float.CF = CF(at) * ANG(0, t * 3, 0) end
	end, function() -- (what became of it got lost on the way here)
		if s.Hung == h and not h.Fall then Show.Fall(s, h, V3(h.X, h.Floor, h.Z), 0.3) end
	end)
	return h
end

-- off the hook: it falls to `to`, the rod springs up and the empty line whips home
function Show.Fall(s, h, to, seconds)
	if h.Fall then return end
	h.Fall = { At = s.At, For = math.max(seconds, 0.05), To = to, Y = h.At and h.At.Y or h.High() }
	s:Stop("Reel")
	local from = h.At or V3(h.X, h.High(), h.Z)
	s:Sound("RodSnap")
	s:Play("Snap", 0.42, function(k)
		rod(s, 24 * (1 - k) + 16 * sin(k * 9) * (1 - k), -14 * sin(k * 12) * (1 - k))
		s.Groups.Body.CF = ANG(rad(13) * (1 - k), 0, 0)
		if k < 0.8 then
			local p = from:Lerp(tip(s) - V3(0, 2, 0), k / 0.8)
			line(s, p, 4 * k)
			if s.Float then s.Float.CF = CF(p) * ANG(k * 20, 0, 0) end
		elseif s.Busy then
			home(s)
		end
	end, function()
		if s.Busy then home(s) end
		rod(s, 0, 0)
	end)
end

function Show.On.Hang(s, m, from, seconds)
	local h
	h = Show.Hoist(s, m, from, seconds, function() return h and h.To or from end)
	h.To = s:Ground(from.X, from.Z)
end

function Show.On.Track(s, at)
	if s.Hung then s.Hung.To = at end
end

function Show.On.Let(s, at, _, seconds)
	if s.Hung then Show.Fall(s, s.Hung, at, seconds) end
end

function Show.On.Boot(s, from, to, seconds)
	out(s, true)
	s:Stop("Cast")
	s.Busy = true
	s:Sound("RodSnap")
	s:Burst(from, EARTH, 5, { Speed = 8, Size = 0.4, Ground = from.Y })
	s:Throw("Boot", { from + V3(0, 1, 0), to + V3(0, 0.9, 0) }, { 0, seconds }, { 0, 9 }, {
		Radius = 0.9, OnEnd = function(p)
			s:Sound("TubeFlop", p, { Speed = 0.7 })
			s:Dust(p, 5, DUST, 1.4)
			s:Burst(p, { WATER, EARTH[1] }, 6, { Speed = 7, Size = 0.35, Ground = p.Y })
		end,
	})
	s:Play("Snap", 0.45, function(k)
		rod(s, 30 * sin(math.min(k * 1.6, 1) * math.pi) * (1 - 0.5 * k), -12 * (1 - k))
		if k < 0.6 then line(s, from:Lerp(tip(s) - V3(0, 2, 0), k / 0.6), 5 * k) elseif s.Busy then home(s) end
		if s.Float and k < 0.6 then s.Float.CF = CF(from:Lerp(tip(s) - V3(0, 2, 0), k / 0.6)) end
	end, function()
		if s.Busy then home(s) end
		rod(s, 0, 0)
	end)
	s:Play("Nod", 0.9, function(k) s.Groups.Face.CF = ANG(0, rad(22) * sin(k * math.pi * 4) * (1 - k), 0) end) -- (he shakes his head)
end

function Show.Step(s, _, now)
	local g = s.Groups
	-- the last catch never stops kicking
	local kick = math.max(sin(now * 1.3), 0) ^ 3
	g.Catch.CF = ANG(rad(16) * sin(now * 23) * kick, 0, rad(12) * sin(now * 17) * kick) * CF(0, 0.16 * kick * s.Scale, 0)
	if kick > 0.95 and not s.Splashed then s:Dust(s:Point("Catch", 1.35, 2, 1.2), 2, WATER, 0.7) end
	s.Splashed = kick > 0.95
	if s.Busy or s.Plays.Reel or s.Plays.Snap or s.Plays.Tug or s.Plays.Cast then return end
	-- waits for a bite: the float bobs, his hat nods
	rod(s, 2.5 * sin(now * 1.7), 1.5 * sin(now * 1.7 + 0.6))
	g.Hook.CF *= ANG(rad(7) * sin(now * 2.3), 0, rad(9) * sin(now * 1.9))
	g.Body.CF = ANG(rad(2) * sin(now * 1.7), 0, 0)
	if not s.Plays.Nod then g.Face.CF = ANG(rad(-3 + 3 * sin(now * 0.9)), rad(9) * sin(now * 0.6), 0) end
end

function Show.Cleanup(s)
	s.Busy = false
end

return Show
