-- Disco Ball: spins over the lane while its spots of light sweep the ground; when the beat drops everyone in the light dances.
--   States: Floor = the middle of the dance floor (Vector3, on the ground; the lights glide there), On = monsters are in reach,
--   DropAt = server time of the next drop (the ball winds up over the last 1.5 s).
--   Drop(at, radius, seconds): the beat drops there; the monsters it catches get their HoldKind "Dance" from the server.
-- The spots are where Util.ShowMath.Spot(i, A.Spots, server time, A.Spread) says, on both sides; A.SpotRadius is how big.
local RS = game:GetService("ReplicatedStorage")
local ShowMath = require(RS.Shared.Util.ShowMath)
local BPS = require(RS.Shared.Data.TurretShow).Held.BeatsPerSecond

local COLOURS = { Color3.fromHex("ff4fa8"), Color3.fromHex("38cfff"), Color3.fromHex("ffd23a"), Color3.fromHex("9a5cff"), Color3.fromHex("5dff9a") }
local ANG, rad = CFrame.Angles, math.rad
local WIND = 1.5

local Show = { On = {} }

function Show.Setup(s)
	s.Spin, s.Light = 0, 0
	s.Tiles = {}
	for i = 1, 4 do s.Tiles[i] = s.Groups["Tile" .. i].Parts[1] end
end

function Show.On.Drop(s, at, radius, seconds)
	s.DropEnds = s.At + seconds
	s.DropAt, s.DropRadius = at, radius
	s:Sound("DiscoDrop")
	local ball = s:Point("Ball", 0, 4.5, -1.95)
	for i, c in ipairs(COLOURS) do
		s:Later((i - 1) * 0.07, function() s:Ring(at, radius * (0.55 + i * 0.09), 0.45, c, 1.6) end)
	end
	s:Burst(ball, COLOURS, 40, { Speed = 26, Size = 0.45, Up = 0.5, Life = 1.4, Ground = at.Y })
	-- the ball drops on its chain and bounces back up
	s:Play("Drop", 0.9, function(k)
		s.Groups.Cord.CF = CFrame.new(0, -0.8 * s.Scale * math.exp(-3.2 * k) * math.cos(k * 11) * math.min(k * 9, 1), 0)
	end, function() s.Groups.Cord.CF = CFrame.identity end)
end

function Show.Step(s, dt, now)
	local g, st = s.Groups, s.State
	local whole, part = ShowMath.Beat(now, BPS)
	local party = s.DropEnds and now < s.DropEnds
	if s.DropEnds and not party then s.DropEnds = nil end
	local wind = type(st.DropAt) == "number" and st.DropAt > now and math.clamp(1 - (st.DropAt - now) / WIND, 0, 1) or 0
	local on = st.On ~= false and st.On ~= nil or party

	-- the ball: turns, faster and faster before the drop; the shades nod to the beat
	s.Spin += dt * (party and 5 or 0.8 + 9 * wind * wind)
	g.Ball.CF = ANG(0, s.Spin, 0)
	local nod = math.exp(-part * 5)
	g.Shades.CF = ANG(rad(on and -9 or -3) * nod, 0, 0)
	if not s.Plays.Drop then g.Cord.CF = ANG(rad(2) * math.sin(now * 1.3), 0, rad(3) * math.sin(now * 1.7)) end

	-- the speakers thump, the floor changes colour on the beat
	g.Cones.CF = CFrame.new(0, 0, on and -0.16 * s.Scale * nod or 0)
	local step = wind > 0.5 and math.floor(now * BPS * 4) or whole
	if step ~= s.LastStep then
		s.LastStep = step
		for i, tile in ipairs(s.Tiles) do tile.Color = COLOURS[(step + i) % 4 + 1] end
		if on and whole ~= s.LastBeat then
			s:Sound("DiscoKick", nil, { Volume = party and 1 or 0.45 })
			if party then s:Ring(s.DropAt, s.DropRadius, 0.35, COLOURS[whole % #COLOURS + 1], 1) end
		end
		s.LastBeat = whole
	end

	-- the lights
	s.Light += ((on and 1 or 0) - s.Light) * math.min(dt * 5, 1)
	local n = s.A.Spots or 5
	if s.Low then n = math.min(n, 3) end
	if s.Light < 0.05 then
		if s.Lit then
			s.Lit = false
			s:Dark()
		end
		return
	end
	s.Lit = true
	local to = typeof(st.Floor) == "Vector3" and st.Floor or s:Floor(0, (s.Item.Stats and s.Item.Stats.Range or 40) * 0.45)
	s.Mid = s.Mid and s.Mid:Lerp(to, math.min(dt * 3, 1)) or to
	local ball = s:Point("Ball", 0, 4.5, -1.95)
	local radius = (s.A.SpotRadius or 5) * (party and 1.25 + 0.25 * nod or 1)
	for i = 1, n do
		local x, z = ShowMath.Spot(i, n, now, s.A.Spread or 14)
		local at = Vector3.new(s.Mid.X + x, s.Mid.Y, s.Mid.Z + z)
		local c = COLOURS[(i + (party and whole or 0)) % #COLOURS + 1]
		local fade = math.floor((1 - s.Light) * 5 + 0.5) / 5
		s:Spot("Spot" .. i, at, radius, c, 0.45 + 0.55 * fade)
		s:Beam("Beam" .. i, ball, at, 0.5 * s.Scale, radius * 1.7, c, math.min((party and 0.5 or 0.68) + 0.4 * fade, 1))
	end
end

return Show
