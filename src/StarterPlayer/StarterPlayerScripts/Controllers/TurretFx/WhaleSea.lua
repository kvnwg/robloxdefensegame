-- WhaleSea: what the Land Whale's pilot swims in (Controllers.TurretPilots.LandWhale): to them the ground is water. The lawn is the surface, bright and
-- seen from below; feet stand on it, and what a gardener lost hangs and lies around. Only on the pilot's own screen, and only while their camera is
-- under the ground (from above the ground hides it anyway, but for the dips). Everything big is Neon: no sun gets down there.
--   Props(show)               the things it needs, into show.Props
--   Fill(s, at, night)        there it is, its surface at `at`; at = nil: gone
--   Feet(s, list)             who stands on it: { { At, Lit } }, the nearest first; Lit = in the way it would jump
--   Way(s, from, dir, on, good)   the way it would jump, as a lane of light on the surface; `on` = seconds (its arrows run on); good = gold: many stand on it
--   Light(s, eye, now)        shafts of light near the camera
--   Free(s)
-- s.Sea = { Set, Things, Feet, Lane, At, Night, Good }
local WhaleSea = {}
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex

local WIDE = 150        -- studs from the turret to the end of it
local TOP = -0.7        -- the surface, studs under the ground
local FEET, ARROWS = 26, 6
local GAP = 11          -- studs between two arrows
local FAR = CF(0, -600, 0)
-- day and night: the surface, the glints on it, the water from the top down, the bottom
local COLOURS = {
	Day = { Top = hex("22a2bf"), Glint = hex("c9f6f4"), Side1 = hex("2f9fc0"), Side2 = hex("1f7aa6"), Side3 = hex("175a86"), Bed = hex("12466c"), Root = hex("7a5a3a"), Carrot = hex("ff8a2b"), Bone = hex("d9e6d6") },
	Night = { Top = hex("245b8f"), Glint = hex("7fb4e6"), Side1 = hex("1b4676"), Side2 = hex("14335b"), Side3 = hex("0f2545"), Bed = hex("0b1b36"), Root = hex("453a44"), Carrot = hex("a8593c"), Bone = hex("8fa3bd") },
}
local SHADE, GOLD, FOAM = hex("16345c"), hex("ffc93a"), hex("e6fbff")

function WhaleSea.Props(P)
	local D = COLOURS.Day
	function P.Sea(k)
		local flat = { glow = true, shadow = false, transp = 0.32 }
		k:Box(nil, "Top", 0, TOP, 0, 2 * WIDE + 20, 0.4, 2 * WIDE + 20, D.Top, flat)
		for i = 0, 11 do
			local a = i * 30
			local x, z = sin(rad(a)) * WIDE, math.cos(rad(a)) * WIDE
			local o = { glow = true, shadow = false, ry = a }
			k:Box(nil, "Side1", x, TOP - 7, z, 84, 14, 2, D.Side1, o)
			k:Box(nil, "Side2", x, TOP - 23, z, 84, 18, 2, D.Side2, o)
			k:Box(nil, "Side3", x, TOP - 43, z, 84, 22, 2, D.Side3, o)
		end
		k:Box(nil, "Bed", 0, TOP - 55, 0, 2 * WIDE + 20, 2, 2 * WIDE + 20, D.Bed, { glow = true, shadow = false })
		k:Group("Glints", nil, 0, 0, 0)
		for i = 1, 16 do -- (light that runs over the surface)
			local a, r = i * 2.4, 16 + 6.5 * i
			k:Box("Glints", "Glint", sin(a) * r, TOP - 0.35, math.cos(a) * r, 13 + (i % 4) * 5, 0.1, 1 + (i % 3) * 0.7, D.Glint, { glow = true, shadow = false, transp = 0.55, ry = i * 37 })
		end
	end
	function P.Roots(k) -- a tuft of roots under the lawn
		for i = 1, 5 do
			local a, r = i * 72, i == 1 and 0 or 2.6
			local x, z = sin(rad(a)) * r, math.cos(rad(a)) * r
			local long = 4 + (i * 1.9) % 5
			k:Box(nil, "Root", x, -long / 2, z, 0.9, long, 0.9, D.Root, { rx = 9 * math.cos(rad(a)), rz = -9 * sin(rad(a)), ry = i * 20, shadow = false })
			k:Box(nil, "Root", x * 1.5, -long - 1, z * 1.5, 0.5, 3, 0.5, D.Root, { rx = 24 * math.cos(rad(a)), rz = -24 * sin(rad(a)), shadow = false })
		end
	end
	function P.Carrots(k) -- somebody's vegetable bed, from below
		for i = -1, 1 do
			local x, long = i * 4.6, 6 + (i + 1) * 1.3 % 2
			k:Box(nil, "Carrot", x, -long * 0.3, i * 0.8, 2.6, long * 0.6, 2.6, D.Carrot, { shadow = false, ry = 20 * i })
			k:Box(nil, "Carrot", x, -long * 0.75, i * 0.8, 1.7, long * 0.4, 1.7, D.Carrot, { shadow = false, ry = 20 * i + 15 })
			k:Box(nil, "Carrot", x, -long * 1.05, i * 0.8, 0.9, long * 0.3, 0.9, D.Carrot, { shadow = false, ry = 20 * i + 30 })
			k:Box(nil, "Root", x, -long * 1.3, i * 0.8, 0.3, long * 0.3, 0.3, D.Root, { shadow = false, rz = 8 })
		end
	end
	function P.Bones(k) -- somebody who was here before
		k:Box(nil, "Bone", 0, 0, 0, 1.2, 1.2, 26, D.Bone, { shadow = false })
		for i = 0, 5 do
			k:Mirror(function(e)
				local w = 7 - math.abs(i - 2) * 1.1
				k:Box(nil, "Bone", e * w * 0.5, -0.6, -8 + i * 3.6, w, 0.8, 0.9, D.Bone, { rz = e * -14, shadow = false })
				k:Box(nil, "Bone", e * w, -w * 0.45, -8 + i * 3.6, 0.8, w * 0.7, 0.9, D.Bone, { rz = e * 12, shadow = false })
			end)
		end
		k:Box(nil, "Bone", 0, 0.6, -16.5, 6.4, 5, 7.4, D.Bone, { shadow = false })
		k:Box(nil, "Bone", 0, -2.8, -17.6, 5, 1.2, 7.4, D.Bone, { rx = 14, shadow = false })
		k:Mirror(function(e) k:Ball(nil, "Socket", e * 2.7, 1.2, -18, 2.4, SHADE, { shadow = false }) end)
	end
	function P.Feet(k)
		for i = 1, FEET do
			k:Group("F" .. i, nil, 0, 0, 0)
			k:Disc("F" .. i, "Foot", 0, 0, 0, 4.2, 0.12, SHADE, { transp = 0.12, shadow = false })
			k:Group("L" .. i, nil, 0, 0, 0)
			k:Disc("L" .. i, "Lit", 0, 0, 0, 5.2, 0.12, GOLD, { transp = 0.1, glow = true, shadow = false })
		end
	end
	function P.Arrows(k)
		local o = { transp = 0.15, glow = true, shadow = false }
		for i = 1, ARROWS do
			k:Group("A" .. i, nil, 0, 0, 0)
			k:Mirror(function(e) k:Box("A" .. i, "Lane", e * 3.3, 0, 1.7, 8.2, 0.14, 2.8, FOAM, { transp = 0.15, glow = true, shadow = false, ry = e * -28 }) end)
		end
		k:Mirror(function(e) k:Box(nil, "Lane", e * 8.3, 0, -33, 1.1, 0.12, 66, FOAM, o) end)
		k:Box(nil, "Lane", 0, 0.1, -33, 15.5, 0.1, 66, FOAM, { transp = 0.7, glow = true, shadow = false })
	end
end

-- where things hang down from the lawn: the way from the turret (degrees), studs out, what (roots, if nothing else)
local ROOTS = { { 20, 34 }, { -48, 52, "Carrots" }, { 75, 60 }, { -15, 78 }, { 130, 46, "Carrots" }, { -120, 58 }, { 40, 92, "Carrots" }, { -80, 90 }, { 175, 74 } }

local function paint(s, sea, night)
	if sea.Night == night then return end
	sea.Night = night
	local C = night and COLOURS.Night or COLOURS.Day
	for _, name in ipairs({ "Top", "Glint", "Side1", "Side2", "Side3", "Bed" }) do s:Colour(name, C[name], sea.Set) end
	for _, a in ipairs(sea.Things) do
		s:Colour("Root", C.Root, a)
		s:Colour("Bone", C.Bone, a)
		s:Colour("Carrot", C.Carrot, a)
	end
end

function WhaleSea.Fill(s, at, night)
	local sea = s.Sea
	if not at then
		if sea and sea.In then
			sea.In = false
			for _, a in ipairs(sea.All) do a.CF = nil end
			for i = 1, 4 do s:Beam("Shaft" .. i) end
		end
		return
	end
	if not sea then
		local one = 1 / s.Scale
		sea = { Set = s:Actor("Sea", one), Feet = s:Actor("Feet", one), Lane = s:Actor("Arrows", one), Things = {}, At = at }
		if not (sea.Set and sea.Feet and sea.Lane) then return end
		s.Sea = sea
		local bones = s:Actor("Bones", one)
		if bones then
			bones.Lies = CF(at) * ANG(0, rad(-30), 0) * CF(0, -46, -66) * ANG(rad(-12), rad(70), rad(24))
			table.insert(sea.Things, bones)
		end
		for i, e in ipairs(ROOTS) do
			local a = s:Actor(e[3] or "Roots", one)
			if a then
				a.Lies = CF(at) * ANG(0, rad(e[1]), 0) * CF(0, TOP, -e[2]) * ANG(0, i * 1.7, 0)
				table.insert(sea.Things, a)
			end
		end
		sea.All = table.clone(sea.Things)
		for _, a in ipairs({ sea.Set, sea.Feet, sea.Lane }) do table.insert(sea.All, a) end
	end
	if not sea.In then
		sea.In = true
		sea.Set.CF = CF(at)
		for _, a in ipairs(sea.Things) do a.CF = a.Lies end
	end
	paint(s, sea, night == true)
	sea.Set.Groups.Glints.CF = CF(3 * sin(s.At * 0.7), 0.1 * sin(s.At * 2), 3 * sin(s.At * 0.5 + 1)) * ANG(0, 0.05 * sin(s.At * 0.6), 0)
end

function WhaleSea.Feet(s, list)
	local sea = s.Sea
	if not sea or not sea.In then return end
	local a = sea.Feet
	a.CF = CF(sea.At)
	for i = 1, FEET do
		local e = list[i]
		local at = e and CF(e.At.X - sea.At.X, TOP - 0.45, e.At.Z - sea.At.Z) or FAR
		a.Groups["F" .. i].CF = e and not e.Lit and at or FAR
		a.Groups["L" .. i].CF = e and e.Lit and at or FAR
	end
end

function WhaleSea.Way(s, from, dir, on, good)
	local sea = s.Sea
	if not sea or not sea.In then return end
	local a = sea.Lane
	if not from then
		a.CF = nil
		return
	end
	local at = V3(from.X, sea.At.Y + TOP - 0.7, from.Z)
	a.CF = CFrame.lookAt(at, at + dir)
	good = good == true
	if sea.Good ~= good then
		sea.Good = good
		s:Colour("Lane", good and GOLD or FOAM, a)
	end
	for i = 1, ARROWS do a.Groups["A" .. i].CF = CF(0, 0, -4 - ((i - 1) * GAP + on * 16) % (ARROWS * GAP)) end
end

function WhaleSea.Light(s, eye: Vector3, dir: Vector3, now: number)
	local sea = s.Sea
	if not sea or not sea.In then return end
	local side = V3(-dir.Z, 0, dir.X)
	for i = 1, 4 do -- (each stands where it is until the camera has gone past it)
		local want = eye + dir * (30 + 14 * i) + side * ((i - 2.5) * 22)
		local x, z = math.floor(want.X / 24 + 0.5) * 24, math.floor(want.Z / 24 + 0.5) * 24
		local top = V3(x, sea.At.Y + TOP - 0.5, z)
		s:Beam("Shaft" .. i, top, top + V3(9, -38, 5), 3 + i % 2 * 2, 11, FOAM, 0.78 + 0.04 * math.floor(2 * sin(now * 0.8 + i)))
	end
end

function WhaleSea.Free(s)
	local sea = s.Sea
	if not sea then return end
	for i = 1, 4 do s:Beam("Shaft" .. i) end
	for _, a in ipairs(sea.All) do s:Free(a) end
	s.Sea = nil
end

return WhaleSea
