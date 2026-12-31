-- Disco Ball: the ball buzzes off its arm on its propeller and hangs over the crowd; its beams turn and burn, everything thumps to
-- the beat, and when the beat drops everyone in the light dances. With nothing to burn for a while it flies home.
-- From the act (Services.Acts.DiscoBall): states Ball = where it hangs (it glides there at A.Fly studs a second), Drop = server
--   time of the next drop (the music builds up A.DropWarn seconds before); Beat(monsters hit or false); Drop(where, monsters that
--   dance). Piloted: state Lamps = so many of the eight round the light are lit; Tap(lamps, on the beat?): a flash, or the record screeches.
--   The beams stand at A.Spin degrees x server time, A.Beams of them, A.Light studs long over the ground.
local RS = game:GetService("ReplicatedStorage")
local ShowMath = require(RS.Shared.Util.ShowMath)
local BPS = require(RS.Shared.Data.TurretShow).Held.BeatsPerSecond

local COLOURS = { Color3.fromHex("ff4fa8"), Color3.fromHex("38cfff"), Color3.fromHex("ffd23a"), Color3.fromHex("9a5cff"), Color3.fromHex("5dff9a") }
local WHITE, DARK = Color3.new(1, 1, 1), Color3.fromHex("3a3350")
local LAMP = Color3.fromHex("ffc21a")
local ANG, rad = CFrame.Angles, math.rad
local HOME_AFTER = 5            -- seconds without a hit before it goes home
local SPOTS = { 0.4, 0.8 }      -- how far out along a beam its spots of light lie (x A.Light), and how wide (x A.Light)
local WIDE = { 0.13, 0.2 }

local Show = { On = {} }

function Show.Setup(s)
	s.Spin, s.Lit, s.Lean = 0, 0, Vector3.zero
	s.LastHit = -math.huge
	s.Tiles = {}
	for i = 1, 4 do s.Tiles[i] = s.Groups["Tile" .. i].Parts[1] end
end

function Show.On.Beat(s, n)
	if n then s.LastHit = s.At end
end

function Show.On.Drop(s, at, _)
	s.LastHit, s.DropEnds, s.DropAt = s.At, s.At + s.A.Dance, at
	s:Sound("DiscoDrop", at)
	for i, c in ipairs(COLOURS) do
		s:Later((i - 1) * 0.07, function() s:Ring(at, s.A.Light * (0.6 + i * 0.08), 0.45, c, 1.6) end)
	end
	s:Burst(s.Pos or at, COLOURS, 40, { Speed = 26, Size = 0.45, Up = 0.5, Life = 1.4, Ground = at.Y })
	s:Play("Drop", 0.9, function(k) -- the ball drops and bounces back up
		s.Dip = -2.2 * math.exp(-3.2 * k) * math.cos(k * 11) * math.min(k * 9, 1)
	end, function() s.Dip = 0 end)
end

-- a tap of the DJ: on the beat everything flashes, beside it the ball jerks back and the record screeches
function Show.On.Tap(s, n, good)
	s.LastHit = s.At
	local at = s.Pos or s:Point("Head", 0, 4.5, -1.95)
	if good then
		s.Flash = s.At
		s:Sound("GenieClap", at, { Speed = 1 + 0.06 * n }) -- (a clap, a little higher with every lamp)
		s:Spark(at, 5, WHITE, 1.4)
		if s.Under then s:Ring(s.Under, s.A.Pilot.Flash, 0.3, COLOURS[n % #COLOURS + 1], 1) end
		if n == 0 and s.Under then s:Burst(at, COLOURS, 6, { Speed = 16, Size = 0.4, Up = 0.6, Life = 1.1, Ground = s.Under.Y }) end
	else
		s:Sound("RollWhoosh", at, { Speed = 2.4 })
		s:Dust(at, 3, Color3.fromHex("6a6480"), 1)
		s:Play("Scratch", 0.4, function(k) s.Back = -7 * math.sin(k * math.pi * 3) * (1 - k) end, function() s.Back = 0 end)
	end
end

-- the eight lamps round the light: n of them lit
local function lamps(s, floor: Vector3?, n: number, now: number)
	if not floor then
		if s.HasLamps then
			s.HasLamps = false
			for i = 1, s.A.Pilot.Lamps do s:Spot("Lamp" .. i) end
		end
		return
	end
	s.HasLamps = true
	local P = s.A.Pilot
	local blink = s.DropEnds and math.floor(now * 8) % 2 == 0
	for i = 1, P.Lamps do
		local a = (i - 1) / P.Lamps * 2 * math.pi - math.pi / 2
		local on = i <= n or s.DropEnds and (i % 2 == 0) == blink
		local new = i == n and s.Flash and math.max(1 - (now - s.Flash) * 4, 0) or 0
		s:Spot("Lamp" .. i, s:Ground(floor.X + math.cos(a) * P.Flash, floor.Z + math.sin(a) * P.Flash), (on and 1.9 or 1.1) + 1.6 * new,
			on and (new > 0.4 and WHITE or LAMP) or DARK, on and 0 or 0.3, nil, true)
	end
end

-- where the ball is: on its arm, or gliding to where the act hangs it
local function fly(s, dt: number, now: number)
	local arm = s:Point("Head", 0, 4.5, -1.95)
	local goal = s.Mine or s.State.Ball -- (its own pilot moves it at once)
	local out = typeof(goal) == "Vector3" and (now - s.LastHit < HOME_AFTER or s.State.Lamps ~= nil)
	local to = out and goal or arm
	if not s.Pos then
		if not out then return arm, false end
		s.Pos = arm
	end
	local d = to - s.Pos
	local far = d.Magnitude
	-- as fast as the act moves it, faster when it is far behind (setting out, going home)
	local step = math.min(far, math.max(s.A.Fly * 1.2, far * (s.State.Lamps and 7 or 2.4)) * dt)
	if far > 1e-3 then s.Pos += d.Unit * step end
	if not out and far < 0.3 then
		s.Pos, s.Lean = nil, Vector3.zero
		return arm, false
	end
	local lean = far > 0.5 and d.Unit * math.min(far * 0.05, 0.4) or Vector3.zero
	s.Lean = s.Lean:Lerp(lean, math.min(dt * 5, 1))
	return s.Pos, true
end

function Show.Step(s, dt, now)
	local g, st, A = s.Groups, s.State, s.A
	local whole, part = ShowMath.Beat(now, BPS)
	local nod = math.exp(-part * 5)
	local party = s.DropEnds and now < s.DropEnds
	if s.DropEnds and not party then s.DropEnds = nil end
	local on = party or now - s.LastHit < 1.2
	local wind = type(st.Drop) == "number" and st.Drop > now and math.clamp(1 - (st.Drop - now) / A.DropWarn, 0, 1) or 0

	-- the ball: flies, turns (faster and faster before the drop); the shades nod to the beat
	local at, away = fly(s, dt, now)
	if away then
		at += Vector3.new(0, 0.35 * math.sin(now * 2.6) + (s.Dip or 0), 0)
		local tilt = CFrame.new(at) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(s.Lean + Vector3.new(1e-4, 0, 0)).Unit, s.Lean.Magnitude)
		s:Put("Flyer", tilt * s.Hitbox.CFrame.Rotation)
		g.Flyer.CF = CFrame.identity
	else
		s:Put("Flyer")
		g.Flyer.CF = ANG(rad(2) * math.sin(now * 1.3), 0, rad(3) * math.sin(now * 1.7))
	end
	s.Rotor = (s.Rotor or 0) + dt * (away and 26 or 1.2)
	g.Rotor.CF = ANG(0, s.Rotor, 0)
	s.Spin += dt * (party and 5 or 0.8 + 9 * wind * wind)
	s.Spin += dt * (s.Back or 0)
	g.Ball.CF = ANG(0, s.Spin, 0)
	local flash = s.Flash and math.exp(-6 * (now - s.Flash)) or 0
	g.Shades.CF = ANG(rad(on and -9 or -3) * nod, 0, 0)

	-- the speakers thump, the floor changes colour on the beat, the ball glints
	g.Cones.CF = CFrame.new(0, 0, on and -0.16 * s.Scale * nod or 0)
	local step = wind > 0.5 and math.floor(now * BPS * 4) or whole
	if step ~= s.LastStep then
		s.LastStep = step
		for i, tile in ipairs(s.Tiles) do tile.Color = COLOURS[(step + i) % 4 + 1] end
		if on and whole ~= s.LastBeat then
			s:Sound("DiscoKick", at, { Volume = party and 1 or s.Mine and 0.8 or 0.45 })
			s:Spark(at, 3, WHITE, 1)
			if party then s:Ring(s.DropAt, A.Light, 0.35, COLOURS[whole % #COLOURS + 1], 1) end
		end
		s.LastBeat = whole
	end

	-- piloted: the lamps
	local lit = st.Lamps
	s.Under = away and lit and s:Ground(at.X, at.Z) or nil
	lamps(s, s.Under, s.Mine and s.MyLamps or lit or 0, now)

	-- the beams and their spots, only while it hangs over them
	s.Lit += ((away and typeof(st.Ball) == "Vector3" and (st.Ball - at).Magnitude < 14 and (on and 1 or 0.55) or 0) - s.Lit) * math.min(dt * 5, 1)
	if s.Lit < 0.05 then
		if s.Burning then
			s.Burning = false
			s:Dark()
		end
		return
	end
	s.Burning = true
	local floor = st.Ball.Y - A.Hang
	local dim = math.floor((1 - s.Lit) * 5 + 0.5) / 5
	local big = (party and 1.15 + 0.3 * nod or 1) * (1 + 0.5 * flash)
	for i = 1, A.Beams do
		local a = rad(A.Spin) * now + i * 2 * math.pi / A.Beams
		local x, z = math.cos(a), math.sin(a)
		local c = COLOURS[(i + (party and whole or 0)) % #COLOURS + 1]
		for n, share in ipairs(SPOTS) do
			if n == 2 or not s.Low and not lit then
				local r = A.Light * share
				s:Spot("Spot" .. i .. n, Vector3.new(at.X + x * r, floor, at.Z + z * r), A.Light * WIDE[n] * big, c, (lit and 0.62 or 0.42) + (lit and 0.36 or 0.5) * dim)
			end
		end
		local r = A.Light * SPOTS[2]
		s:Beam("Beam" .. i, at, Vector3.new(at.X + x * r, floor, at.Z + z * r), 0.7 * s.Scale, A.Light * WIDE[2] * 2.2 * big, c,
			math.min((party and 0.55 or 0.68) + 0.3 * dim - 0.25 * flash, 1))
	end
end

return Show
