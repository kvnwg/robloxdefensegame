-- Jack-in-the-Box: as the tune starts Jack ducks into his box and the lid shuts. The crank turns, the lid jumps with every note
-- and he peeks out; the notes fly at the monsters and sting. At "Pop!" he shoots out over the crowd, twice his size, and yells:
-- confetti, a ring over the ground, everybody runs. The rest of the tune he swings back into place.
-- From the act (Services.Acts.JackInTheBox): Note(which of the tune, where it lands, seconds in the air); Pop(where, studs round
--   it, seconds until he is there, 0 to 1 of the tune played). With a pilot: Track(where he would land).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local TEAL, GOLD, PINK, PURPLE = Color3.fromHex("22c1b0"), Color3.fromHex("ffc93a"), Color3.fromHex("ff6fa3"), Color3.fromHex("8a45d6")
local PARTY = { TEAL, GOLD, PINK, PURPLE }
local HOLD, BACK = 0.6, 0.55 -- seconds he yells out there, and takes to come home
local BIG = { 1.7, 2.5 }     -- how big he is out there: after a short tune, after the whole one
local OVER = 1.6             -- studs over the heads he stops, times his size
local PIECES, RINGS = 5, 6   -- of his neck, as in the model

local Show = { On = {}, Props = {} }

-- a note of music, 1 in radius: one, or two joined
local function note(colour, two)
	return function(k)
		local w = two and 0.55 or 0
		k:Ball(nil, "Head", -0.2 - w, -0.65, 0, 0.72, colour)
		k:Box(nil, "Stem", 0.06 - w, 0.1, 0, 0.18, 1.5, 0.22, colour)
		if two then
			k:Ball(nil, "Head", -0.2 + w, -0.65, 0, 0.72, colour)
			k:Box(nil, "Stem", 0.06 + w, 0.1, 0, 0.18, 1.5, 0.22, colour)
			k:Box(nil, "Beam", 0.06, 0.8, 0, 1.28, 0.32, 0.24, colour)
		else
			k:Box(nil, "Flag", 0.34, 0.68, 0, 0.62, 0.3, 0.22, colour, { rz = -28 })
			k:Box(nil, "Flag", 0.6, 0.4, 0, 0.26, 0.5, 0.22, colour, { rz = -10 })
		end
	end
end
Show.Props.Note1 = note(GOLD, false)
Show.Props.Note2 = note(PINK, true)
Show.Props.Note3 = note(TEAL, false)
Show.Props.Note4 = note(Color3.fromHex("b478ff"), true)

-- Jack is `size` big: his mouth (open: 0 to 1) and gloves (apart, up: studs; wave: degrees) go with him
local function dress(s, size, open, apart, up, wave)
	local g = s.Groups
	g.Jack.Size, g.Mouth.Size, g.HandL.Size, g.HandR.Size = size, size, size, size
	g.Mouth.Long = size * (1 + 1.5 * open)
	g.Mouth.CF = CFrame.new(g.Mouth.Rel.Position * (size - 1))
	for i, name in ipairs({ "HandL", "HandR" }) do
		local side = i * 2 - 3
		local rel = g[name].Rel.Position
		g[name].CF = CFrame.new(rel * (size - 1) + Vector3.new(side * apart, up, 0) * s.Scale * size) * ANG(0, 0, rad(-side * wave))
	end
end

-- the neck from the box to his collar: up out of the box, over, and into him from below, like a rope of rubber
local function neck(s, collar: CFrame, size)
	local a, d = s:Point("Head", 0, 2.35, 0.1), collar.Position
	local far = (d - a).Magnitude
	local b, c = a + UP * math.min(far * 0.45, 11), d - collar.UpVector * math.min(far * 0.4, 7)
	local function at(u)
		local v = 1 - u
		return a * (v * v * v) + b * (3 * v * v * u) + c * (3 * v * u * u) + d * (u * u * u)
	end
	local was = a
	for i = 1, PIECES do
		local p = at(i / PIECES)
		s:Reach("C" .. i, was, p, 0.095) -- (a little longer than its share: no gap where it bends)
		s.Groups["C" .. i].Size = size
		was = p
	end
	for i = 1, RINGS do
		local ring, u = "N" .. i, (i - 0.5) / RINGS
		local p, way = at(u), at(u + 0.02) - at(u - 0.02)
		if way.Magnitude < 1e-3 then way = UP end
		local side = way:Cross(math.abs(way.Unit.Y) > 0.98 and Vector3.zAxis or UP).Unit
		s:Put(ring, CFrame.fromMatrix(p, side, way.Unit))
		s.Groups[ring].Size = size
	end
end

-- a note is played: its sound, and the lid jumps
function Show.Chime(s, which)
	s.In = which < s.A.PopAt
	s.Heard, s.Beat = s.At, s.At
	s:Sound("JackNote", nil, { Speed = 0.9 * 2 ^ (s.A.Tune[which][1] / 12) })
end

function Show.On.Note(s, which, at, fly)
	s.Turns = (s.Turns or 0) + 1
	Show.Chime(s, which)
	Show.Toss(s, which, at, fly)
end

-- and flies at somebody
function Show.Toss(s, which, at, fly)
	local from = s:Point("Head", 0, 2.7, -0.6)
	s:Throw("Note" .. (which % 4 + 1), { from, at }, { 0, fly }, { 0, 2 + (at - from).Magnitude * 0.08 }, {
		Radius = 1, Studs = 1.25, Upright = true, Turn = (s.Groups.Head.World or s.Hitbox.CFrame).Rotation,
		OnEnd = function(p)
			s:Spark(p, 5, PARTY[which % 4 + 1], 1.3)
			s:Burst(p, { PARTY[which % 4 + 1] }, 2, { Speed = 7, Size = 0.3, Life = 0.4 })
		end,
	})
end

function Show.On.Track() end

function Show.On.Pop(s, at, radius, jump, much)
	local P = s.Model:GetAttribute("Piloting") and s.A.Pilot -- (a pilot has the next tune to play: he yells short, and is back soon)
	Show.Pop(s, at, radius, jump, much, P and P.Yell or HOLD, P and P.Home or BACK)
end

function Show.Pop(s, at, radius, jump, much, HOLD, BACK)
	local g = s.Groups
	local big = BIG[1] + (BIG[2] - BIG[1]) * much
	local whole = jump + HOLD + BACK
	local yelled = false
	s.In, s.Down = false, 0
	s:Sound("JackPop")
	s:Dust(s:Point("Head", 0, 2.6, 0), 5, GOLD, 1.2)
	s:Burst(s:Point("Head", 0, 3, 0), PARTY, 8, { Speed = 8, Up = 2, Size = 0.35, Life = 0.7 })
	s:Play("Pop", whole, function(k)
		local t = k * whole
		local home = s:Home("Jack")
		local flat = Vector3.new(at.X - home.X, 0, at.Z - home.Z)
		local dir = flat.Magnitude > 0.1 and flat.Unit or -Vector3.zAxis
		local out = at + UP * (3.5 + OVER * big) - dir * math.min(1.8 * big, flat.Magnitude * 0.5)
		local look = CFrame.lookAt(out, out + dir * 2 - UP * 0.7)
		g.Lid.CF = ANG(rad(-14) * sin(t * 30) * math.max(1 - t * 2, 0), 0, 0)
		local cf, size, open, apart, up, wave
		if t < jump then
			local u = 1 - (1 - t / jump) ^ 2
			cf = home:Lerp(look, u)
			size, open, apart, up, wave = 0.6 + (big - 0.6) * u, u, 0.2 * u, 0.3 * u, 20 * u
		elseif t < jump + HOLD then
			-- he yells: he swells with it and shakes all over
			local u = (t - jump) / HOLD
			size = big * (1 + 0.1 * sin(u * math.pi))
			cf = look * CFrame.new(0, 0, -0.5 * sin(u * math.pi)) * ANG(rad(4) * sin(t * 47), rad(16) * sin(t * 13), rad(6) * sin(t * 43))
			open, apart, up, wave = 1, 0.35, 0.7 + 0.08 * sin(t * 40), 24 + 14 * sin(t * 34)
			if not yelled then
				yelled = true
				s:Sound("JackYell", at)
				s:Ring(at, radius, 0.4, GOLD, 2.2)
				s:Later(0.14, function() s:Ring(at, radius * 0.8, 0.4, PINK, 1.6) end)
				s:Burst(at + UP * 4, PARTY, 14, { Speed = 12, Up = 1, Size = 0.45, Life = 0.9, Ground = at.Y })
			end
		else
			local u = (t - jump - HOLD) / BACK
			local e = 1 - (1 - u) ^ 3
			cf = look:Lerp(home, e) * ANG(rad(18) * sin(u * 20) * (1 - u), 0, rad(14) * sin(u * 16) * (1 - u))
			size, open, apart, up, wave = big + (1 - big) * e, 1 - e, 0.35 * (1 - e), 0.7 * (1 - e), 24 * (1 - e)
		end
		s:Put("Jack", cf)
		dress(s, size, open, apart, up, wave)
		neck(s, cf, math.min(size, 1 + (size - 1) * 0.6))
	end, function()
		s:Put("Jack")
		s:Sound("JackHome")
	end)
end

function Show.Step(s, dt, now)
	local g = s.Groups
	local winding = s.In and now - (s.Heard or 0) < 3
	-- the crank: a quarter turn a note
	if not s.Hand then s.Angle = (s.Angle or 0) + ((s.Turns or 0) * 90 - (s.Angle or 0)) * math.min(dt * 12, 1) end -- (s.Hand: your own does it)
	g.Crank.CF = ANG(rad(-s.Angle), 0, 0)
	if s.Plays.Pop then return end
	-- into the box and out again
	local was = s.Down or 0
	s.Down = math.clamp(was + (winding and dt * 5 or -dt * 2.5), 0, 1)
	local d = s.Down
	if was < 1 and d >= 1 then s:Sound("JackShut") end
	local beat = math.max(1 - (now - (s.Beat or 0)) / 0.2, 0) ^ 0.7
	g.Lid.CF = ANG(rad(-90 * d + 46 * d * beat), 0, 0)
	local size = 1 - 0.5 * d
	-- (in the box he is half his size: down at its bottom, and his eyes over the rim with every note)
	local low = 2.25 - 1.15 * beat
	local bounce = 0.14 * math.abs(sin(now * 3.1)) * (1 - d)
	g.Jack.CF = CFrame.new(0, (bounce - low * d) * s.Scale, 0) * ANG(rad(4) * sin(now * 2.3), rad(12) * sin(now * 1.1) * (1 - d), rad(9) * sin(now * 1.9) * (1 - d))
	dress(s, size, 0, 0, 0.1 * sin(now * 4) * (1 - d), 12 * sin(now * 4) * (1 - d))
	neck(s, s:Home("Jack") * g.Jack.CF, d > 0.4 and 0.02 or 1)
end

return Show
