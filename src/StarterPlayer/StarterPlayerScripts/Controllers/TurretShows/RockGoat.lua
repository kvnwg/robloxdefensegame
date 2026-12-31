-- Rock Goat: rears up on its hind legs, comes down and headbutts the boulder off its ledge; the boulder flies, thumps down, hops
-- on over the ground, slower and slower, and falls apart. The next one pops up. In between the goat chews.
-- From the act (Services.Acts.RockGoat): Butt(where it aims, seconds it winds up); Rock(from, seconds in the air, how high,
--   corners of the way it rolls, seconds it rolls: it slows down evenly); Thump(where, monsters hit) when it lands on some.
-- With a pilot (Act.Pilot): Back(in so many seconds, nil: not after all): step by step backwards, head down, shaking at the end; Run(run-up 0-1, then as Rock, the boulder's
--   radius): the charge; Thump(.., how far round); Rolled(monsters hit in all): with nobody he sits there and sees stars. On the pilot's own
--   screen it flies at once, and Show.Redirect sends it where the server says a moment later.
local SAND = { Color3.fromHex("cf9660"), Color3.fromHex("bd834e"), Color3.fromHex("dca873") } -- (as in its model)
local DUST = Color3.fromHex("cfc6b4")
local ANG, rad = CFrame.Angles, math.rad

local Show = { On = {}, Props = {} }

function Show.Props.Boulder(k)
	k:Lump(nil, "Boulder", 0, 0, 0, 1.35, SAND)
end

-- up on the hind legs (0 to 1), and how far the horns are down (0 to 1)
local function pose(s, up: number, down: number)
	local g = s.Groups
	g.Body.CF = ANG(rad(34) * up - rad(7) * down, 0, 0) * CFrame.new(0, 0, -0.28 * s.Scale * down)
	g.Fore.CF = ANG(rad(-62) * up, 0, 0)
	g.Neck.CF = ANG(rad(16) * up - rad(48) * down, 0, 0)
end

function Show.On.Butt(s, _, wind)
	s:Sound("GoatSnort")
	s:Play("Butt", wind, function(u)
		-- up in the first two thirds, then down on it
		local up = u < 0.65 and 1 - (1 - u / 0.65) ^ 2 or 1 - ((u - 0.65) / 0.35) ^ 2
		pose(s, up, u > 0.65 and ((u - 0.65) / 0.35) ^ 2 or 0)
	end)
end

-- the boulder leaves the ledge `wait` seconds from now (a pilot's charge), so big (nil: as by itself)
local function boulder(s, from, air, high, way, roll, wait, studs)
	local ledge = s:Point("Boulder", 0, 0.83, -1.55) -- (it leaves from there, not from the goat's mouth)
	local n, big = 0, studs and studs / s.A.Radius or 1
	local function lands(at)
		n += 1
		s:Dust(at, n == 1 and 6 or 4, DUST, (n == 1 and 1.4 or 1) * big)
		s:Burst(at, SAND, n == 1 and math.floor(4 * big) or 2, { Speed = 9 * math.sqrt(big), Size = 0.35 * math.sqrt(big), Life = 0.6 })
		s:Sound("StoneBounce", at, { Speed = (0.94 + n * 0.06) / big ^ 0.35, Volume = (1.15 - n * 0.15) * big ^ 0.5 })
	end
	local rock = s:Throw("Boulder", { ledge, way[1] }, { wait, wait + air }, { 0, high }, {
		Radius = 0.62, Way = way, Roll = roll, Slow = true, Hops = { 4, 1.8 * big }, OnLand = lands, OnHop = lands,
		OnEnd = function(at)
			s:Burst(at, SAND, math.floor(8 * big), { Speed = 13, Size = 0.5 * math.sqrt(big) })
			s:Dust(at, 6, DUST, 1.2)
			s:Sound("StoneBreak", at)
		end,
	})
	s:Grow(rock, studs or s.A.Radius) -- (as big as it hits: from the ledge it swells in the air, so it reads from far off)
	-- the next stone
	s:Later(wait + (studs and 0.2 or 0.55), function()
		s:Play("Next", 0.3, function(k)
			local g = s.Groups.Boulder
			g.Size = 0.35 + 0.65 * k
			g.CF = CFrame.new(0, (k - 1) * 0.9 * s.Scale + math.sin(k * math.pi) * 0.35 * s.Scale, 0) * ANG(0, 0, (1 - k) * 2)
		end, function()
			s.Groups.Boulder.Size, s.Groups.Boulder.CF = 1, CFrame.identity
		end)
	end)
	return rock
end

function Show.On.Rock(s, from, air, high, way, roll)
	s:Stop("Butt")
	s.Groups.Boulder.Size = 0
	s:Sound("GoatButt", from)
	s:Dust(from, 4, DUST, 0.8)
	s:Play("After", 0.4, function(k) pose(s, 0, (1 - k) ^ 2) end)
	boulder(s, from, air, high, way, roll, 0)
end

-- how far round it the landing hurt
function Show.On.Thump(s, at, n, wide)
	if n > 0 then s:Ring(s:Ground(at.X, at.Z), wide or s.A.Blast, 0.3, DUST, 0.7) end
end

---------------------------------------------------------------- with a pilot
local BACK = 2.7   -- studs he can back up (the ledge ends there: his tail is over the edge)
local STEP = 0.17  -- seconds a step
local STAR = Color3.fromHex("ffd23a")

-- u of a run-up: that far back, head going down, a hop with every step
local function backed(s, u: number, seconds: number, shake: number)
	local g = s.Groups
	local hop = math.abs(math.sin(seconds / STEP * math.pi)) * (1 - shake)
	g.Body.CF = CFrame.new(0.07 * s.Scale * shake * math.sin(seconds * 50), 0.22 * s.Scale * hop, BACK * s.Scale * u) * ANG(rad(-9) * u, 0, rad(5) * math.sin(seconds / STEP * math.pi) * (1 - shake))
	g.Fore.CF = ANG(rad(24) * math.sin(seconds / STEP * math.pi) - rad(16) * shake * math.max(math.sin(seconds * 16), 0), 0, 0)
	g.Neck.CF = ANG(rad(-34) * u + rad(3) * math.sin(seconds * 50) * shake, 0, 0)
end

function Show.On.Back(s, after)
	local P = s.A.Pilot
	local all, stamped = P.RunUp + P.Wait + (after or 0), 0
	if not after then -- (let go before he had begun)
		s:Stop("Back")
		pose(s, 0, 0)
		return
	end
	s:Stop("Butt")
	s:Stop("After")
	s:Stop("Dizzy")
	s:Sound("GoatSnort", nil, { Volume = 0.7, Speed = 1.15 })
	s:Play("Back", all + 0.3, function(k)
		local t = k * (all + 0.3) - after
		if t < 0 then return end -- (the next boulder is still coming)
		local u = math.min(t / P.RunUp, 1)
		-- (a first quick step at once: the button is heard and seen)
		backed(s, math.max(u, math.min(t * 3, 0.14)), t, u >= 1 and 1 or 0)
		local n = math.floor(t / (u < 1 and STEP or STEP * 0.6))
		if n ~= stamped then
			stamped = n
			s:Dust(s:Point("Head", (n % 2 - 0.5) * 1, 1.7, 0.7 + BACK * u), 2, DUST, 0.5 + 0.5 * u)
			s:Sound("StoneBounce", nil, { Volume = 0.35, Speed = 1.7 + 0.6 * u })
		end
	end, function() pose(s, 0, 0) end)
end

function Show.On.Run(s, u, from, air, high, way, roll, studs)
	local P = s.A.Pilot
	local wait = P.Charge
	s:Stop("Butt")
	s:Stop("Back")
	s:Play("Butt", wait, function(k) -- the charge: from there to the front, faster and faster
		local g, left = s.Groups, 1 - k * k
		g.Body.CF = CFrame.new(0, 0.3 * s.Scale * math.sin(k * math.pi), (BACK * u * left - 0.5 * k) * s.Scale) * ANG(rad(-14) * k, 0, 0)
		g.Fore.CF = ANG(rad(-40) * math.sin(k * math.pi), 0, 0)
		g.Neck.CF = ANG(rad(-34) * u - rad(20) * k, 0, 0)
	end, function()
		s.Groups.Boulder.Size = 0
		s:Sound("GoatButt", from, { Volume = 0.8 + 0.6 * u, Speed = 1.15 - 0.35 * u })
		s:Dust(from, 4 + math.floor(6 * u), DUST, 0.8 + 0.8 * u)
		if u > 0.5 then s:Burst(from, SAND, 5, { Speed = 12, Size = 0.35, Life = 0.6 }) end
		s:Play("After", 0.35, function(k) pose(s, 0.35 * u * math.sin(k * math.pi), (1 - k) ^ 2) end)
	end)
	s.Flying = boulder(s, from, air, high, way, roll, wait, studs)
end

-- the boulder in the air goes where the server sends it (at the time s.At)
function Show.Redirect(s, _, air, high, way, roll)
	local wait = s.A.Pilot.Charge
	s:Redirect(s.Flying, { s:Point("Boulder", 0, 0.83, -1.55), way[1] }, { wait, wait + air }, { 0, high }, { Way = way, Roll = roll })
end

-- nobody there: he sits down and sees stars
function Show.On.Rolled(s, n)
	if n > 0 or s.Plays.Back or s.Plays.Butt then return end
	s:Sound("GoatSnort", nil, { Speed = 0.72 })
	local spun = 0
	s:Play("Dizzy", 1.1, function(k)
		local g, down = s.Groups, math.min(k * 6, 1) * math.min((1 - k) * 6, 1)
		g.Body.CF = ANG(rad(30) * down, 0, rad(4) * math.sin(k * 14) * down)
		g.Fore.CF = ANG(rad(-30) * down, 0, 0)
		g.Neck.CF = ANG(rad(-18) * down, rad(22) * math.sin(k * 14) * down, rad(16) * math.cos(k * 14) * down)
		local i = math.floor(k * 12)
		if i ~= spun then
			spun = i
			local a = i * 0.9
			s:Cube(s:Point("Neck", math.cos(a) * 1.3, 6.6, -0.6 + math.sin(a) * 1.3), 0.3, STAR, 0.5, { Glow = true, Spin = 3 })
		end
	end, function() pose(s, 0, 0) end)
end

function Show.Step(s, _, now)
	if s.Plays.Butt or s.Plays.After or s.Plays.Back or s.Plays.Dizzy then return end
	-- chewing, and a look round now and then
	local g = s.Groups
	g.Body.CF = CFrame.identity
	g.Fore.CF = CFrame.identity
	g.Neck.CF = ANG(rad(2.5) * math.sin(now * 7), rad(14) * math.clamp(math.sin(now * 0.9) * 3, -1, 1), rad(3) * math.sin(now * 3.5))
end

return Show
