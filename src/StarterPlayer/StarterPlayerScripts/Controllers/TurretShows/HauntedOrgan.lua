-- Haunted Organ: the gloves hop from key to key, the bellows heave in time, and out of every pipe that is played squeezes a ghost in
-- the shape of a note: a round head singing, with its stem and its flag streaming after it. It flies out over the lane, swoops down
-- and glides on through them. At the end of a tune all the pipes blow, a stave of five lines unrolls down the lane, and seven
-- of them ride it, up and down like on paper.
-- From the act (Services.Acts.HauntedOrgan): Note, Chorus, Hit (listed there).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis

local function hex(...)
	local list = {}
	for i, h in ipairs({ ... }) do list[i] = Color3.fromHex(h) end
	return list
end
-- from the lowest pipe to the highest
local GHOST = hex("8d5bff", "6d7dff", "3fb6ff", "2fe3d0", "5df58c", "cbff52", "ff74cd")
local INK, WHITE, LINE = Color3.fromHex("241527"), Color3.fromHex("ffffff"), Color3.fromHex("fff2c2")
local HALFTONES = { -8, -7, -5, -4, -2, 0, 1 }       -- C sharp, D, E, F, G, A, B flat
local PITCH = 3                                       -- (its sound is played this fast for an A)
local PIPE = { "Pipe1", "Pipe2", "Pipe3", "Pipe4", "Pipe5", "Pipe6", "Pipe7" }
local BIG = { 1.5, 1.35, 1.2, 1.1, 1, 0.92, 0.85 }   -- how big its ghosts are: the lowest is a bass
local LINES, APART, TILT = 5, 2.1, 0.45                -- the stave: lines, studs between them, and how much each one is higher than the last
local PIECES = 8                                      -- a line is this many pieces
local BETWEEN = 5.6                                   -- studs from one rider to the next
local GLIDE = 0.34                                    -- seconds a note takes along the ground

local Show = { On = {}, Props = {} }

function Show.Props.Note(k) -- (in studs) flies to -Z; its stem and flag trail
	k:Ball(nil, "NoteBody", 0, 1.2, 0, 2.3, WHITE, { glow = true })
	k:Disc(nil, "NoteMouth", 0, 0.82, -1.02, 0.86, 0.3, INK, { axis = "Z" })
	k:Mirror(function(s) k:Box(nil, "NoteEye", s * 0.46, 1.62, -0.98, 0.34, 0.58, 0.26, INK, { rz = s * -10 }) end)
	local g = k:Group("Stem", nil, 0.95, 1.5, 0.1)
	k:Box(g, "NoteBody", 0.95, 3.2, 0.1, 0.42, 3.6, 0.42, WHITE, { glow = true })
	local f = k:Group("Flag", "Stem", 0.95, 4.9, 0.1)
	k:Box(f, "NoteBody", 0.95, 4.3, 0.95, 0.36, 0.8, 2, WHITE, { glow = true, rx = 34 })
end

---------------------------------------------------------------- playing
local function key(s, pipe, hold)
	s:Play("Key" .. pipe, math.max(hold, 0.16), function() end)
	-- the low half of the tune is the left hand's
	local hand = pipe <= 5 and "L" or "R"
	s.Hand[hand] = { X = (pipe - 4) * 0.43, From = (s.Hand[hand] or {}).X or (hand == "L" and -0.86 or 0.86), T0 = s.At }
end

local function pipeTop(s, i)
	local n = math.abs(i - 4)
	return s:Point(PIPE[i], (i - 4) * 0.5, 8.3 - n * 0.72, 0.3 - n * n * 0.05)
end

local function spook(s, pipe, size)
	local a = s:Actor("Note", size / s.Scale)
	if a then s:Colour("NoteBody", GHOST[pipe], a) end
	return a
end

function Show.Setup(s)
	s.Notes, s.Hand, s.Beat = {}, {}, 0.9
	s.Riders = {}
end

function Show.On.Note(s, pipe, beats, beat, a, z, fly)
	key(s, pipe, beats * beat * 0.8)
	s.Beat, s.Busy = beat, s.At
	local high = 2 ^ (HALFTONES[pipe] / 12)
	s:Sound("OrganNote", nil, { Speed = PITCH * high, Volume = beats >= 1 and 1.3 or 1 })
	s:Sound("OrganReed", nil, { Speed = high })
	local top = pipeTop(s, pipe)
	s:Spark(top, 3, GHOST[pipe], 1.6)
	local size = BIG[pipe] * (beats >= 1 and 1.35 or 1)
	local body = spook(s, pipe, size)
	if not body then return end
	table.insert(s.Notes, { A = body, Pipe = pipe, Size = size, From = top, To = a, End = z, T0 = s.At, Fly = fly, No = (s.Count or 0) })
	s.Count = (s.Count or 0) + 1
end

---------------------------------------------------------------- the chorus
local function clear(s)
	for i = 1, LINES do s:Rope("Line" .. i) end
	for i, a in pairs(s.Riders) do
		s:Free(a)
		s.Riders[i] = nil
	end
	s.Ride = nil
end

function Show.On.Chorus(s, way, wait, seconds)
	clear(s)
	s.Busy = s.At
	local far = ActPath.Length(way)
	s.Ride = { Way = way, Far = far, T0 = s.At, From = s.At + wait, Speed = far / seconds, Wait = wait }
	for i = 1, 7 do key(s, i, wait) end
	s:Sound("OrganChord")
	s:Shake(0.6, wait)
	s:Play("Chord", wait + 0.5, function() end)
	for i = 1, 7 do s:Dust(pipeTop(s, i), 1, GHOST[i], 1.8) end
	s:Later(wait, function() s:Sound("OrganRide") end)
end

function Show.On.Hit(s, list)
	for i, m in ipairs(list) do
		local root = i <= 7 and m.Parent and m.PrimaryPart
		if root then
			local c = GHOST[(i * 3) % 7 + 1]
			s:Spark(root.Position + UP * 1.5, 5, c, 2.4)
			if i <= 2 then s:Burst(root.Position + UP, { c, WHITE }, 4, { Speed = 15, Up = 2.6, Size = 0.6, Life = 0.4 }) end
			if i <= 2 then s:Sound("OrganPass", root.Position) end
		end
	end
end

-- a point of the stave: d studs along it, line -2 (low) to 2 (high); it ripples
local function on(s, r, d, line, now)
	local p, dir = ActPath.At(r.Way, math.clamp(d, 0, r.Far))
	if d > r.Far then p += dir * (d - r.Far) end
	local side = V3(-dir.Z, 0, dir.X)
	return p + side * (line * APART) + UP * (2.6 + line * TILT + 0.55 * sin(d * 0.16 - now * 7)), dir
end

local function ride(s, r, now)
	local unrolled = math.clamp((now - r.T0) / r.Wait, 0, 1)
	local lead = (now - r.From) * r.Speed + 6         -- (the first rider)
	local tail = math.max(lead - 7 * BETWEEN - 12, 0) -- the stave is rolled up behind the last one
	local head = r.Far * unrolled * (2 - unrolled) + 4
	if tail >= head then return clear(s) end
	local top = s:Point("Head", 0, 6.4, 0.2)
	for i = 1, LINES do
		local line, points = i - 3, {}
		local n = tail <= 0 and PIECES - 1 or PIECES
		for j = 0, n do
			points[j + 1] = on(s, r, tail + (head - tail) * j / n, line, now)
		end
		if tail <= 0 then table.insert(points, 1, top + s.Hitbox.CFrame.RightVector * line * 0.9) end -- (out of the pipes)
		s:Rope("Line" .. i, points, 0.42, 0.42, LINE, true)
	end
	for i = 1, 7 do
		local d = lead - (i - 1) * BETWEEN
		local a = s.Riders[i]
		if a == nil and now >= r.From - 0.35 and d > -8 then
			a = spook(s, i, BIG[i] * 1.5) or false
			s.Riders[i] = a
		end
		if a then
			-- they come down the first piece out of the pipes, then ride; at the end they fly up and are gone
			local line = ((i * 3) % 7 - 3) * 0.75
			local p, dir = on(s, r, math.max(d, 0), line, now)
			local over = math.clamp((d - r.Far) / 14, 0, 1)
			local size = BIG[i] * 1.5 * (1 - over)
			if d < 0 then
				local u = math.clamp((d + 8) / 8, 0, 1)
				p, size = top:Lerp(p, u) + UP * 3 * sin(u * math.pi), size * (0.3 + 0.7 * u)
			end
			if over >= 1 then
				a.CF = nil
			else
				a.Size = size
				local hop = math.abs(sin(now * 8 + i * 0.9))
				a.CF = CFrame.lookAt(p + UP * (0.5 + 1.1 * hop + 14 * over * over), p + UP * (0.5 + 1.1 * hop + 20 * over * over) + dir * 4) * ANG(0, 0, rad(12) * sin(now * 8 + i))
				a.Groups.Stem.CF = ANG(rad(24 + 10 * sin(now * 10 + i)), 0, 0)
				a.Groups.Flag.CF = ANG(rad(24) * sin(now * 16 + i), 0, 0)
			end
		end
	end
end

---------------------------------------------------------------- the notes in the air
local function notes(s, now)
	for i = #s.Notes, 1, -1 do
		local n = s.Notes[i]
		local a = n.A
		local k = (now - n.T0) / n.Fly
		local p, q, size, back = nil, nil, 1, 0
		local d = n.To - n.From
		if k < 1 then
			local function at(u)
				local v = 1 - u
				local over = n.From + d * 0.35 + UP * (5 + d.Magnitude * 0.14) -- (up out of the pipe, over, and down in a swoop)
				local low = n.To - (n.End - n.To) * 0.8 + UP * 5
				return n.From * v ^ 3 + over * (3 * v * v * u) + low * (3 * v * u * u) + n.To * u ^ 3
			end
			p, q = at(k), at(math.min(k + 0.03, 1.03))
			size = 0.25 + 0.75 * math.min(k * 4, 1)
			back = math.min(k * 4, 1)
		else
			local g = (k - 1) * n.Fly / GLIDE
			if g >= 1 then
				s:Free(a)
				table.remove(s.Notes, i)
				s:Dust(n.End + UP, 2, GHOST[n.Pipe], 1.6)
				continue
			end
			if not n.Down then
				n.Down = true
				s:Sound("OrganPass", n.To)
				s:Ring(s:Ground(n.To.X, n.To.Z), 5 * n.Size, 0.3, GHOST[n.Pipe], 1.4)
			end
			local way = n.End - n.To
			p = n.To + way * g + UP * (3.5 * g * g)
			q = p + way.Unit * 2 + UP * (1.6 * g)
			size, back = 1 - 0.55 * g * g, 1
		end
		a.Size = n.Size * size
		a.CF = CFrame.lookAt(p, q) * ANG(0, 0, rad(16) * sin(now * 9 + n.No))
		a.Groups.Stem.CF = ANG(rad(38 + 12 * sin(now * 11 + n.No)) * back, 0, 0)
		a.Groups.Flag.CF = ANG(rad(26) * sin(now * 17 + n.No), 0, 0)
		if now > (n.Mist or 0) then
			n.Mist = now + 0.05
			s:Spark(p + UP * 0.8, 1, GHOST[n.Pipe], 1.1)
		end
	end
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	notes(s, now)
	if s.Ride then ride(s, s.Ride, now) end

	local quiet = now - (s.Busy or 0) > 2.2
	local chord = s.Plays.Chord and (now - s.Plays.Chord.T0) / s.Plays.Chord.D
	for i = 1, 7 do
		local p = s.Plays["Key" .. i]
		local k = p and math.clamp((now - p.T0) / p.D, 0, 1)
		local down = k and math.min(k * 8, 1) * math.clamp((1 - k) * 5, 0, 1) or 0
		g["Key" .. i].CF = ANG(rad(-13) * down, 0, 0)
		-- the pipe swallows, stretches, and wobbles back
		local pipe = g["Pipe" .. i]
		if k then
			local t = now - p.T0
			local swell = 0.2 * sin(math.min(t / 0.3, 1) * math.pi * 2 - math.pi) * -1
			if t > 0.3 then swell = 0.05 * sin(t * 40) * (1 - k) end
			if t < 0.15 then swell = -math.abs(swell) else swell = math.abs(swell) end
			pipe.Long, pipe.Size = 1 + swell, 1 - swell * 0.5
			pipe.CF = ANG(0, 0, rad(3) * sin(t * 34) * (1 - k))
		else
			pipe.Long, pipe.Size, pipe.CF = 1, 1, CFrame.identity
		end
	end
	-- the hands
	for _, h in ipairs({ "L", "R" }) do
		local to = s.Hand[h]
		local rest = h == "L" and -0.86 or 0.86
		local x, y, dip = rest, 0.12 + 0.12 * sin(now * 2.2 + (h == "L" and 0 or 2)), 0
		if chord then
			local up = math.clamp(chord * 3 - 1.6, 0, 1)
			y, dip = -0.05 + 0.75 * up, 1 - up
		elseif to and not quiet then
			local k = math.clamp((now - to.T0) / 0.1, 0, 1)
			x = to.From + (to.X - to.From) * k
			y = 0.45 * sin(k * math.pi) + 0.14 * math.clamp((now - to.T0 - 0.2) * 4, 0, 1)
			dip = math.clamp(1 - (now - to.T0 - 0.1) * 5, 0, 1) * k
		end
		g["Glove" .. h].CF = CF((x - rest) * f, (y - 0.1 * dip) * f, 0) * ANG(rad(-16) * dip, 0, rad(5) * sin(now * 3 + rest))
	end
	-- the bellows heave once a beat; the eyes look after the hands, or at the lane
	s.Heave = (s.Heave or 0) + dt / (quiet and 1.6 or s.Beat) * math.pi
	g.Bellows.Long = 1 - 0.3 * math.abs(sin(s.Heave)) - (chord and 0.25 * math.min(chord * 3, 1) or 0)
	local look = s.Hand.L and not quiet and math.clamp((s.Hand.L.X + 0.4) * 0.12, -0.12, 0.12) or 0.1 * sin(now * 0.9)
	s.Glance = (s.Glance or 0) + (look - (s.Glance or 0)) * math.min(dt * 12, 1)
	g.Pupils.CF = CF(s.Glance * f, (quiet and 0.04 * sin(now) or -0.1) * f, 0)
	-- behind it the wheel turns that works them
	g.Wheel.CF = ANG(0, 0, -2 * s.Heave)
	-- it rocks with the tune, and holds still while the chorus is out there (there is enough to move then)
	s.Rock = (s.Rock or 0) + ((s.Ride and not chord and 0 or 1) - (s.Rock or 0)) * math.min(dt * 5, 1)
	if s.Rock < 0.02 then s.Rock = 0 end
	local rock = quiet and 0.5 * sin(now * 1.1) or 2.2 * sin(s.Heave)
	g.Head.CF = ANG(rad(chord and -5 * sin(math.min(chord * 2, 1) * math.pi) or 0), 0, rad(rock * s.Rock))
end

function Show.Cleanup(s)
	clear(s)
	for _, n in ipairs(s.Notes) do s:Free(n.A) end
	table.clear(s.Notes)
end

return Show
