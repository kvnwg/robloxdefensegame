-- Wanted Poster: the sheriff fires both guns in turn, his bullets flash from monster to monster. At high noon he lets his hands
-- hang, a tumbleweed blows by, and he empties both guns at once. The one that is WANTED wears a gold star, kicks up dust as it
-- runs, and its face is on the poster; when it is down it rains gold and he lifts his hat.
-- From the act (Services.Acts.WantedPoster): Shot(gun, monsters or points in turn); Noon(monsters, seconds until the first shot);
--   Wanted(monster, where, is it new); Paid(where, did it pay).
-- Piloted: Mask(the bandit, seconds until it draws, or false); Gotcha(monsters the bullets go to, seconds it took); Drew(the bandit).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP, V3 = Vector3.yAxis, Vector3.new

local SHOT = Color3.fromHex("ffb82e")
local FLASH, GOLD, RED = Color3.fromHex("fff0a0"), Color3.fromHex("ffd35f"), Color3.fromHex("ff4632")
local DUST, WEED = Color3.fromHex("d9c49a"), Color3.fromHex("a87a3e")
local LEG = 0.035      -- seconds from one monster to the next
local GLOW = 0.17      -- seconds a bullet's trace stays
local TRACES = 16      -- traces at once
local GUNS = { { "ArmL", -1 }, { "ArmR", 1 } }
local TIP = { X = 0.9, MidX = -0.8, Y = 3.08, Z = -3.33 } -- the guns' muzzles in the model (seen from the middle of the sheriff)

local Show = { On = {}, Props = {} }

function Show.Props.Star(k) -- over the wanted one's head: a star and an arrow
	for i = 0, 2 do
		k:Box(nil, "Star", 0, 2, 0, 2.5, 0.28, 0.3, GOLD, { rz = i * 60 + 30 })
		k:Box(nil, "Star", 0, 2, 0, 1.6, 0.56, 0.3, GOLD, { rz = i * 60 + 30 })
	end
	k:Disc(nil, "Badge", 0, 2, 0, 0.8, 0.5, RED, { axis = "Z" })
	k:Box(nil, "Arrow", 0, 0.5, 0, 0.44, 0.7, 0.36, RED)
	k:Box(nil, "Arrow", 0, 0, 0, 0.78, 0.78, 0.36, RED, { rz = 45 })
end
function Show.Props.Bill(k) -- a copy of the poster on its way
	k:Box(nil, "Paper", 0, 0, 0, 1.5, 1.9, 0.1, Color3.fromHex("f3dcae"))
	k:Box(nil, "Ink", 0, 0.65, 0, 1.2, 0.3, 0.14, Color3.fromHex("3c2417"))
	k:Box(nil, "Ink", 0, -0.15, 0, 0.8, 0.8, 0.14, RED)
end
function Show.Props.Weed(k) -- a tumbleweed, 1 in radius
	for i = 1, 6 do k:Box(nil, "Twig", 0, 0, 0, 1.75, 0.2, 1.1, WEED, { rx = i * 53, ry = i * 31, rz = i * 77 }) end
end
function Show.Props.Coin(k)
	k:Disc(nil, "Coin", 0, 0, 0, 1.5, 0.35, GOLD, { axis = "Z" })
	k:Disc(nil, "Coin", 0, 0, 0, 1, 0.45, Color3.fromHex("f0b030"), { axis = "Z" })
end

function Show.Props.Bandit(k) -- a black hat and a mask for a head 1.6 wide; 0 = the top of the head
	local INK, INK2 = Color3.fromHex("23202b"), Color3.fromHex("3a3546")
	k:Box(nil, "Brim", 0, 0.1, 0, 3.7, 0.24, 3.1, INK)
	k:Box(nil, "Brim", 1.75, 0.3, 0, 0.36, 0.5, 2.5, INK)
	k:Box(nil, "Brim", -1.75, 0.3, 0, 0.36, 0.5, 2.5, INK)
	k:Box(nil, "Crown", 0, 0.85, 0.05, 1.9, 1.4, 1.7, INK2)
	k:Box(nil, "Band", 0, 0.42, 0.05, 1.98, 0.34, 1.78, RED)
	k:Box(nil, "Mask", 0, -0.92, -0.06, 1.8, 0.62, 1.66, RED)
	k:Box(nil, "Mask", 0, -1.28, -0.72, 0.95, 0.95, 0.3, RED, { rz = 45 })
end
function Show.Props.Pistol(k) -- its muzzle to -Z
	k:Box(nil, "Barrel", 0, 0.2, -0.9, 0.34, 0.4, 1.9, Color3.fromHex("8b93a6"))
	k:Box(nil, "Drum", 0, 0.16, 0.05, 0.6, 0.56, 0.7, Color3.fromHex("59616f"))
	k:Box(nil, "Grip", 0, -0.4, 0.4, 0.36, 0.95, 0.46, Color3.fromHex("6d3f22"), { rx = -18 })
end

local function spot(v) -- the middle of a monster, or the point itself; nil: gone
	if typeof(v) == "Vector3" then return v end
	local root = v and v.Parent and v.PrimaryPart
	return root and root.Position or nil
end

local function trace(s, a, b, wide)
	s.Trace = (s.Trace or 0) % TRACES + 1
	local name, stamp = "Trace" .. s.Trace, s.At
	s.Fired[name] = stamp
	s:Beam(name, a, b, wide * 0.55, wide, SHOT, 0)
	s:Later(GLOW, function() if s.Fired[name] == stamp then s:Beam(name) end end)
end

local function muzzle(s, gun)
	return s:Point(GUNS[gun][1], TIP.MidX + GUNS[gun][2] * TIP.X, TIP.Y, TIP.Z)
end

local function fire(s, gun, list, big)
	local from = muzzle(s, gun)
	s:Play("Kick" .. gun, big and 0.12 or 0.26, function() end)
	s:Cube(CFrame.new(from) * ANG(0, 0, s.At * 9), (big and 1.7 or 1.2) * s.Scale * 0.6, FLASH, 0.07, { Glow = true, Shrink = false })
	s:Cube(from + UP * 0.4, 0.34, GOLD, 0.5, { V = V3(GUNS[gun][2] * 5, 9, 2), G = 40, Spin = 3 }) -- the empty case
	local a = from
	for i, v in ipairs(list) do
		local b = spot(v)
		if b then
			local p, q = a, b
			s:Later((i - 1) * LEG, function()
				trace(s, p, q, big and 1.7 or i == 1 and 1.1 or 0.9)
				s:Spark(q, i == 1 and 5 or 3, FLASH, 1.4)
				s:Cube(CFrame.new(q) * ANG(i, s.At * 7, 0), big and 2.6 or 1.5, FLASH, 0.09, { Glow = true, Shrink = false })
				s:Burst(q, { GOLD, SHOT }, big and 6 or 3, { Speed = big and 12 or 9, Up = 2, Size = big and 0.55 or 0.4, Life = 0.4 })
				if big then
					local floor = s:Ground(q.X, q.Z)
					s:Ring(floor, 4.5, 0.25, GOLD, 1.4)
					s:Dust(floor + UP * 0.6, 2, DUST, 1.8)
				end
				if i == 2 then s:Sound("WantedPing", q) end
			end)
			a = b
		end
	end
end

function Show.Setup(s) s.Fired, s.Pitch = {}, 0 end

-- the bullet's other monsters: for its pilot, who has seen it reach the first one already
function Show.Bounce(s, list)
	local a = spot(list[1])
	for i = 2, #list do
		local b = spot(list[i])
		if a and b then
			local p, q = a, b
			s:Later((i - 2) * LEG, function()
				trace(s, p, q, 0.9)
				s:Spark(q, 3, FLASH, 1.4)
				s:Cube(CFrame.new(q) * ANG(i, s.At * 7, 0), 1.5, FLASH, 0.09, { Glow = true, Shrink = false })
				s:Burst(q, { GOLD, SHOT }, 3, { Speed = 9, Up = 2, Size = 0.4, Life = 0.4 })
				if i == 2 then s:Sound("WantedPing", q) end
			end)
		end
		a = b or a
	end
end

local function lookAt(s, v)
	local p = spot(v)
	if not p then return end
	local d = p - s:Point("Head", TIP.MidX, 2.8, 0)
	s.WantPitch = math.clamp(math.atan2(d.Y, V3(d.X, 0, d.Z).Magnitude), rad(-55), rad(25))
end

function Show.On.Shot(s, gun, list)
	lookAt(s, list[1])
	s:Sound("WantedShot")
	fire(s, gun, list, false)
end

function Show.On.Noon(s, list, warn)
	s:Sound("WantedNoon")
	s.Noon = s.At + warn
	s:Play("Draw", warn, function() end)
	-- a tumbleweed blows across in front of him
	local a, b = s:Floor(-13, 11), s:Floor(13, 13)
	s:Throw("Weed", { a + UP * 1.4, a }, { 0, 0.05 }, { 0, 0 }, { Radius = 1, Studs = 1.5, Way = { a, b }, Roll = 2.1, Hops = { 5, 2.4 } })
	for i, v in ipairs(list) do
		s:Later(warn + (i - 1) * s.A.NoonApart, function()
			lookAt(s, v)
			s:Sound("WantedBang")
			fire(s, i % 2 + 1, { v }, true)
			s:Shake(0.45, 0.12)
			if i % 3 == 1 and not s.Pilot then s:Dust(muzzle(s, i % 2 + 1), 2, Color3.fromHex("efe6d6"), 1.6) end
		end)
	end
	s:Later(warn + #list * s.A.NoonApart + 0.05, function() s:Play("Twirl", 0.55, function() end) end)
end

---------------------------------------------------------------- the bandit
local function onHead(m) -- where a hat sits, and how much bigger than on a head 1.6 wide
	local head = m.Parent and m:FindFirstChild("Head")
	if head and head:IsA("BasePart") then return head.CFrame * CFrame.new(0, head.Size.Y / 2, 0), math.max(head.Size.X, head.Size.Z) / 1.6 end
	local root = m.Parent and m.PrimaryPart
	if not root then return nil end
	local r = tonumber(m:GetAttribute("Radius")) or 1.5
	return root.CFrame * CFrame.new(0, r * 0.9, 0), r / 1.3
end

local function unmask(s, thrown)
	local b = s.Bandit
	if not b then return end
	s.Bandit = nil
	s:Spot("Bandit")
	s:Free(b.Gun)
	if not (thrown and b.Hat) then s:Free(b.Hat) return end
	-- the hat flies off, turning
	local from, size, side = b.Hat.CF, b.Hat.Size, s.At % 2 < 1 and 1 or -1
	s:Play("HatOff", 0.8, function(k)
		b.Hat.CF = from * CFrame.new(5 * side * k, 9 * k - 11 * k * k, 0) * ANG(k * 7, 0, k * 11 * side)
		b.Hat.Size = size * (k > 0.8 and math.max((1 - k) / 0.2, 0.05) or 1)
	end, function(st) st:Free(b.Hat) end)
end

function Show.On.Mask(s, m, seconds)
	unmask(s, false)
	if not (m and m.Parent) then return end
	s.Bandit = { M = m, At = s.At, For = seconds, Hat = s:Actor("Bandit", 1), Hops = 0 }
	-- a new face goes up on the poster
	s:Sound("WantedNew", nil, { Volume = 0.5 })
	s:Play("NewFace", 0.4, function(k, st)
		st.Groups.Mug.CF = ANG(0, 0, rad(16) * sin(k * 16) * (1 - k))
	end)
end

-- shot in time (its pilot sees this at once): the hat flies, a star stamps down on it
function Show.Caught(s, m)
	local at = spot(m)
	unmask(s, true)
	if not at then return end
	s:Sound("WantedBang")
	s:Spark(at + UP, 14, GOLD, 2.4)
	s:Ring(s:Ground(at.X, at.Z), 7, 0.35, GOLD, 2)
	s:Cube(CFrame.new(at) * ANG(0.6, s.At * 7, 0.4), 4.4, FLASH, 0.12, { Glow = true, Shrink = false })
end

function Show.On.Gotcha(s, list)
	if s.Bandit then Show.Caught(s, list[1]) end
	for i, v in ipairs(list) do
		s:Later((i - 1) * s.A.Pilot.Apart, function()
			lookAt(s, v)
			s:Sound("WantedBang")
			fire(s, i % 2 + 1, { v }, true)
			s:Shake(0.45, 0.12)
			if i % 3 == 1 and not s.Pilot then s:Dust(muzzle(s, i % 2 + 1), 2, Color3.fromHex("efe6d6"), 1.6) end
		end)
	end
	s:Later(#list * s.A.Pilot.Apart + 0.05, function() s:Play("Twirl", 0.55, function() end) end)
end

-- too late: it shoots, the sheriff's hat jumps off his head, turns over and comes down on it again
function Show.On.Drew(s, m)
	local b = s.Bandit
	local from = b and b.Gun and b.Gun.CF and b.Gun.CF.Position or spot(m)
	unmask(s, false)
	if from then
		s:Sound("WantedShot", from, { Speed = 1.5 })
		s:Cube(from, 1.6, FLASH, 0.1, { Glow = true, Shrink = false })
		s:Dust(from, 3, Color3.fromHex("efe6d6"), 1.4)
		trace(s, from, s:Point("Hat", TIP.MidX, 5.6, 0), 0.9)
	end
	s:Sound("WantedPing")
	s:Play("Hat", 1.1, function(k, st)
		local up = sin(k * math.pi)
		st.Groups.Hat.CF = CFrame.new(0.8 * sin(k * 6) * (1 - k) * st.Scale, 3.6 * up * st.Scale, 0) * ANG(k * math.pi * 4, k * 5, 0)
	end)
end

local function bandit(s, b, now)
	local m = b.M
	local at, size = onHead(m)
	if not at or m:GetAttribute("Dead") then unmask(s, false) return end
	local P, t = s.A.Pilot, now - b.At
	-- it keeps still, more or less; then its hat jumps; then it reaches for its gun and a red ring blinks round it
	local hop = 0
	if t > P.Hint[1] then
		local u = (t - P.Hint[1]) % 0.8 / 0.4
		if u < 1 then hop = sin(u * math.pi) end
	end
	local pop = math.min(t / 0.18, 1)
	if b.Hat then
		b.Hat.Size = size * (0.4 + 0.6 * pop + 0.35 * sin(pop * math.pi))
		b.Hat.CF = at * CFrame.new(0, 1.1 * hop * size, 0) * ANG(rad(-14) * hop, rad(8) * sin(now * 3.1), rad(5) * sin(now * 4.7))
	end
	if t > P.Hint[2] then
		local u = math.min((t - P.Hint[2]) / 0.25, 1)
		b.Gun = b.Gun or s:Actor("Pistol", 1)
		local floor = s:Ground(at.X, at.Z)
		s:Spot("Bandit", floor, 2.6 * size + 0.4, RED, 0.25 + 0.35 * (0.5 + 0.5 * sin(now * 18)), 2.6 * size - 0.3)
		if b.Gun then
			local hand = at.Position + UP * -1.4 * size
			local to = s:Point("Hat", TIP.MidX, 5, 0)
			local way = V3(to.X - hand.X, 0, to.Z - hand.Z)
			local dir = way.Magnitude > 0.1 and way.Unit or V3(0, 0, 1)
			hand += dir * 1.6 * size + V3(-dir.Z, 0, dir.X) * 1.1 * size
			b.Gun.Size = 1.15 * size * u
			b.Gun.CF = CFrame.lookAt(hand, to) * ANG(rad(-70) * (1 - u), 0, rad(6) * sin(now * 31))
		end
	end
end

local function unmark(s)
	s:Free(s.Star)
	s.Star, s.Marked = nil, nil
	s:Spot("Wanted")
end

function Show.On.Wanted(s, m, where, new)
	if new then
		-- its face goes up on the poster
		local face = m and m.Parent and (m:FindFirstChild("Head") or m:FindFirstChild("Body") or m.PrimaryPart)
		if face and face:IsA("BasePart") and face.Transparency < 0.9 then
			s:Colour("Face", face.Color)
			s:Colour("Ears", face.Color)
		end
		s:Sound("WantedNew")
		s:Play("NewFace", 0.5, function(k, st)
			local f = k < 0.3 and 1 + 0.7 * (1 - k / 0.3) or 1
			st.Groups.Mug.Size = f
			st.Groups.Look.Size = f
			st.Groups.Mug.CF = ANG(0, 0, rad(14) * sin(k * 18) * (1 - k))
		end, function(st) st.Groups.Mug.Size, st.Groups.Look.Size = 1, 1 end)
		local from = s:Point("Mug", 0.45, 4.25, 0.9)
		local far = (where - from).Magnitude
		s:Throw("Bill", { from, where + UP * 2 }, { 0, 0.55 }, { 0, 2 + far * 0.1 }, { Radius = 1, Studs = 1.7 })
	end
	if m and m.Parent and s.Marked ~= m then
		unmark(s)
		s:Later(new and 0.5 or 0, function()
			if not (m.Parent and m.PrimaryPart) or m:GetAttribute("Dead") then return end
			unmark(s)
			s.Marked, s.Star = m, s:Actor("Star", 0.9)
			s.Pop = s.At
		end)
	end
end

function Show.On.Paid(s, where, paid)
	unmark(s)
	if not paid then return end
	s:Sound("WantedPaid", where)
	s:Ring(where, 9, 0.5, GOLD, 2.2)
	s:Spark(where + UP * 2, 16, GOLD, 2)
	for i = 1, 12 do -- a fountain of gold
		local a = i * 2.4
		local far = 3 + (i * 7 % 5)
		local to = s:Ground(where.X + math.cos(a) * far, where.Z + sin(a) * far)
		s:Throw("Coin", { where + UP * 2, to }, { 0, 0.8 + 0.05 * (i % 4) }, { 0, 7 + i % 4 * 2 }, { Radius = 0.75, Studs = 0.62,
			OnEnd = function(p) if i % 3 == 0 then s:Spark(p + UP * 0.4, 3, GOLD, 1.2) end end })
	end
	s:Play("Hat", 1, function(k, st) -- much obliged
		local e = sin(math.min(k * 1.3, 1) * math.pi)
		st.Groups.Hat.CF = CFrame.new(0, 0.75 * e * st.Scale, -0.3 * e * st.Scale) * ANG(-rad(24) * e, 0, 0)
		st.Groups.Mug.CF = ANG(0, 0, k < 0.6 and k / 0.6 * math.pi * 2 or 0)
	end)
end

function Show.Step(s, dt, now)
	local g = s.Groups
	s.Pitch += ((s.WantPitch or 0) - s.Pitch) * math.min(dt * 14, 1)
	for i, h in ipairs(GUNS) do
		local kick = s.Plays["Kick" .. i]
		local k = kick and math.max(1 - (now - kick.T0) / kick.D, 0) or 0
		local arm = s.Pitch + rad(34) * k * k + rad(3) * sin(now * 3 + i * 2)
		local back = 0.34 * k * s.Scale
		if s.Plays.Draw then -- both hands at his belt, the fingers itch
			local u = math.min((now - s.Plays.Draw.T0) / 0.18, 1)
			arm = arm + (rad(-78) + rad(4) * sin(now * 30 + i * 2) - arm) * u
		elseif s.Plays.Twirl then
			arm += (now - s.Plays.Twirl.T0) / s.Plays.Twirl.D * math.pi * 2
		end
		g[h[1]].CF = CFrame.new(0, 0, back) * ANG(arm, 0, 0)
	end
	if not s.Plays.Hat then
		local low = s.Plays.Draw and 1 or 0
		g.Hat.CF = CFrame.new(0, -0.12 * low * s.Scale + 0.03 * s.Scale * sin(now * 5), 0) * ANG(-rad(13) * low, 0, rad(3) * sin(now * 1.4))
	end
	-- the face on the poster looks about: it knows
	local turn = math.floor(now * 1.1)
	g.Look.CF = CFrame.new(0.13 * s.Scale * ((turn * 7 % 3) - 1), 0, 0)
	if not s.Plays.NewFace and not s.Plays.Hat then g.Mug.CF = ANG(0, 0, rad(2) * sin(now * 2.3)) end

	if s.Bandit then bandit(s, s.Bandit, now) end
	local m = s.Marked
	if not m then return end
	local root = m.Parent and m.PrimaryPart
	if not root or m:GetAttribute("Dead") then unmark(s) return end
	local size = tonumber(m:GetAttribute("Radius")) or 1.5
	local at = root.Position
	local pop = math.min((now - s.Pop) / 0.2, 1)
	if s.Star then
		s.Star.CF = CFrame.new(at + UP * (size * 1.5 + 1.9 + 0.45 * math.abs(sin(now * 5)))) * ANG(0, now * 2.4, 0)
		s.Star.Size = (0.5 + 0.5 * pop) * (s.Pilot and 0.5 or 0.9) * s.Scale * (1 + 0.5 * sin(pop * math.pi))
	end
	local floor = s:Ground(at.X, at.Z)
	if s.Pilot then s:Spot("Wanted") else s:Spot("Wanted", floor, size + 1.1 + 0.25 * sin(now * 8), RED, 0.45) end -- (its pilot looks for the bandit)
	if now > (s.Puff or 0) and s.Was and (at - s.Was).Magnitude > 0.25 then
		s:Dust(floor + UP * 0.4, 2, DUST, 1.1)
		s.Puff, s.Was = now + 0.14, at
	elseif not s.Was then s.Was = at end
end

function Show.Cleanup(s)
	unmark(s)
	unmask(s, false)
end

return Show
