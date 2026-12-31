-- TurretFx PopUpPages: the pages of the Pop-Up Book (Controllers.TurretShows.PopUpBook): for each one the colour it is printed in, what
-- stands up out of it (Set: cards on hinges, one group each) and who lives there (Star). All of it cut out of paper: flat cards
-- with a white edge, and beasts folded out of boxes. In studs; x to the right of the spine, -Z away from the castle, faces -Z.
local hex = Color3.fromHex
local WHITE, PAPER, INK = hex("ffffff"), hex("fff6df"), hex("2b2a33")
local RED, GOLD, ORANGE = hex("d63a46"), hex("ffd35f"), hex("ff8a2b")
local SEA, DEEP = hex("2f8fe0"), hex("1f5fb8")
local LEAF, DARKLEAF = hex("45a83c"), hex("2c7d3a")
local BARK, SAND = hex("8a5a34"), hex("f0cf86")
local LAVA = hex("ff6a1f")

local Pages = { Props = {} }
local P = Pages.Props

-- how each page is printed, and the two colours of the little one the worm reads
Pages.Look = {
	Shark   = { Print = hex("58b8ea"), Mini = SEA },
	Ship    = { Print = hex("3f8fd6"), Mini = hex("a8663a") },
	Knight  = { Print = hex("d3dc74"), Mini = hex("a7afc4") },
	Volcano = { Print = hex("6d4a58"), Mini = LAVA },
	Dino    = { Print = hex("efc873"), Mini = LEAF },
	Wolf    = { Print = hex("6a5aa0"), Mini = hex("8d93a8") },
}

---------------------------------------------------------------- the book: one side each, from the spine outwards; and a page being turned
local W, D = 26, 44
local function half(s)
	return function(k)
		k:Box(nil, "Cover", s * W / 2 + s * 0.6, -0.1, 0, W + 1.2, 0.3, D + 2.4, RED)
		k:Box(nil, "Paper", s * W / 2, -0.02, 0, W - 0.1, 0.34, D, PAPER)
		k:Box(nil, "Print", s * W / 2, 0.03, -3.6, W - 4, 0.34, D - 11.6, WHITE)
		if s < 0 then -- (the front of the book, seen while it is shut: a golden frame and a star)
			for i = -1, 1, 2 do
				k:Box(nil, "Gilt", -W / 2 - 0.6, -0.22, i * 20, W - 2, 0.16, 1.2, GOLD)
				k:Box(nil, "Gilt", -W / 2 - 0.6 + i * 11.4, -0.22, 0, 1.2, 0.16, 38.8, GOLD)
			end
			for i = 0, 1 do k:Box(nil, "Gilt", -W / 2 - 0.6, -0.24 - i * 0.04, 0, 9, 0.16, 9, GOLD, { ry = i * 45 }) end
			k:Disc(nil, "Crest", -W / 2 - 0.6, -0.32, 0, 6, 0.2, RED)
		end
		for i = 0, 1 do k:Box(nil, "Text", s * (W / 2 - 1.5 * i), 0.03, 15.4 + i * 2.6, W - 5 - 3 * i, 0.34, 0.9, hex("b9ab8d")) end
	end
end
P.HalfL, P.HalfR = half(-1), half(1)

function P.Leaf(k) -- lies to the right; its outer half lags behind
	for i, name in ipairs({ "Inner", "Outer" }) do
		k:Group(name, i == 2 and "Inner" or nil, (i - 1) * W / 2, 0, 0)
		local x = (i - 0.5) * W / 2
		k:Box(name, "Sheet", x, 0.3, 0, W / 2 + 0.1, 0.16, D, PAPER)
		k:Box(name, "Old", x - (i == 1 and -0.6 or 0.6), 0.38, -3.6, W / 2 - 1.2, 0.12, D - 11.6, WHITE)
		k:Box(name, "New", x - (i == 1 and -0.6 or 0.6), 0.22, -3.6, W / 2 - 1.2, 0.12, D - 11.6, WHITE)
	end
end

---------------------------------------------------------------- cards
local n = 0
local function hinge(k, x, z)
	n += 1
	local name = "Card" .. n
	k:Group(name, nil, x, 0.2, z)
	return name
end
-- a cut-out: the colour through and through, a white edge round it
-- (thick: other than 0.6 where two of them cross, or their faces flicker)
local function card(k, group, x, y, z, w, h, colour, rz, thick)
	k:Box(group, "Card", x, y, z, w, h, thick or 0.6, colour, { rz = rz })
	k:Box(group, "Cut", x, y, z, w + 0.8, h + 0.8, 0.3, WHITE, { rz = rz })
end
local function round(k, group, x, y, z, across, colour)
	k:Disc(group, "Card", x, y, z, across, 0.6, colour, { axis = "Z" })
	k:Disc(group, "Cut", x, y, z, across + 0.8, 0.3, WHITE, { axis = "Z" })
end
local function waves(k)
	for i, w in ipairs({ { -15, -41, 20, SEA }, { 10, -42.5, 26, DEEP }, { 21, -25, 9, SEA } }) do
		local g = hinge(k, w[1], w[2])
		k:Box(g, "Card", w[1], 1.2, w[2], w[3], 2.4, 0.6, w[4])
		for c = 0, math.floor(w[3] / 6.5) - 1 do
			local x = w[1] - w[3] / 2 + 3.4 + c * 6.5
			k:Box(g, "Card", x, 2.4, w[2], 3.4, 3.4, 0.6, w[4], { rz = 45 })
			k:Box(g, "Cut", x, 2.75, w[2], 3.4, 3.4, 0.3, WHITE, { rz = 45 })
		end
	end
end
local function palm(k, x, z, high)
	local g = hinge(k, x, z)
	card(k, g, x, high / 2, z, 1.1, high, BARK, -4)
	for i = -1, 1 do card(k, g, x + 0.3 + i * 2.5, high + 0.6 - math.abs(i) * 0.7, z + (i == 0 and 0.24 or 0), 5.2, 1.4, i == 0 and LEAF or DARKLEAF, -i * 28, 0.7 + i * 0.04) end
end
local function tree(k, x, z, high)
	local g = hinge(k, x, z)
	k:Box(g, "Card", x, high / 2, z, 1.1, high, 0.6, BARK)
	round(k, g, x, high + 1.6, z, 6, LEAF)
end

function P.SharkSet(k)
	n = 0
	waves(k)
	local g = hinge(k, -17, -43.5)
	round(k, g, -17, 8, -43.5, 7.5, GOLD)
	k:Box(g, "Card", -17, 2.5, -43.5, 0.6, 5, 0.3, WHITE)
	-- a swimming ring and a deck chair somebody left behind
	g = hinge(k, -21, -13)
	k:Disc(g, "Ring", -21, 0.8, -13, 5, 1.1, RED)
	k:Disc(g, "RingIn", -21, 0.85, -13, 2.6, 1.15, WHITE)
end
function P.ShipSet(k)
	n = 0
	waves(k)
	local g = hinge(k, 17, -34)
	k:Disc(g, "Sand", 17, 0.6, -34, 11, 1.2, SAND)
	k:Box(g, "Chest", 14.4, 2, -32.6, 2.6, 1.6, 1.7, BARK, { ry = 20 })
	k:Box(g, "Gold", 14.4, 2.9, -32.6, 2.2, 0.5, 1.4, GOLD, { ry = 20 })
	palm(k, 18.5, -34.5, 7)
end
function P.KnightSet(k)
	n = 0
	local STONE, DARK = hex("a7afc4"), hex("7c86a6")
	local g = hinge(k, 0, -42.5)
	card(k, g, 0, 3, -42.5, 17, 6, STONE)
	for i = -2, 2 do k:Box(g, "Card", i * 3.6, 6.7, -42.5, 1.7, 1.6, 0.6, STONE) end
	card(k, g, 0, 2, -42.3, 4.2, 4, INK)
	for i, s in ipairs({ -1, 1 }) do
		g = hinge(k, s * 11, -41.6)
		card(k, g, s * 11, 5, -41.6, 5.4, 10, DARK)
		k:Box(g, "Card", s * 11, 10, -41.6, 4.6, 4.6, 0.72, RED, { rz = 45 })
		k:Box(g, "Card", s * 11, 6.4, -41.6, 1.2, 2.2, 0.8, INK)
		k:Box(g, "Flag", s * 11 + 1.4, 14.6, -41.6, 2.8, 1.5, 0.3, i == 1 and GOLD or SEA)
		k:Box(g, "Card", s * 11, 14, -41.6, 0.35, 3.4, 0.35, WHITE)
	end
	tree(k, -21.5, -27, 3.4)
	tree(k, 22, -30, 2.6)
end
function P.VolcanoSet(k)
	n = 0
	-- streams of lava over the page, and what is left of a wood
	local g = hinge(k, 8, -24)
	k:Box(g, "Lava", 7, 0.05, -24, 16, 0.3, 2.2, LAVA, { glow = true, ry = 24 })
	k:Box(g, "Lava", -4.6, 0.05, -17.6, 11, 0.34, 1.7, ORANGE, { glow = true, ry = 38 })
	k:Box(g, "Lava", 12, 0.05, -13, 1.8, 0.38, 12, LAVA, { glow = true, ry = -16 })
	for i, t in ipairs({ { -20, -36, 6 }, { -14, -41, 4.6 }, { 22, -10, 4.4 } }) do
		g = hinge(k, t[1], t[2])
		card(k, g, t[1], t[3] / 2, t[2], 1, t[3], INK, 4 - i * 3)
		k:Box(g, "Card", t[1] + 1, t[3] * 0.75, t[2], 0.7, 3, 0.6, INK, { rz = -45 })
		k:Box(g, "Card", t[1] - 0.9, t[3] * 0.9, t[2], 0.6, 2.4, 0.6, INK, { rz = 40 })
	end
end
function P.DinoSet(k)
	n = 0
	palm(k, -20, -39, 9)
	palm(k, -12.5, -42, 6.4)
	palm(k, 21, -40, 8)
	for i, f in ipairs({ { -22, -22 }, { 22.5, -18 } }) do
		local g = hinge(k, f[1], f[2])
		for j = -1, 1 do card(k, g, f[1] + j * 1.4, 1.9 - math.abs(j) * 0.4, f[2] + j * 0.2, 1.1, 4.2, j == 0 and LEAF or DARKLEAF, -j * 32, 0.62 + j * 0.05) end
	end
	-- the nest it looks after
	local g = hinge(k, 18.5, -31)
	k:Disc(g, "Nest", 18.5, 0.5, -31, 7, 1, BARK)
	for i = 0, 2 do k:Ball(g, "Egg", 17 + i * 1.5, 1.7, -31 + (i % 2) * 1.3 - 0.5, 1.9, i == 1 and hex("cdeaa0") or WHITE) end
end
function P.WolfSet(k)
	n = 0
	-- three little houses: straw, sticks, bricks; and the moon
	for i, h in ipairs({ { -20, -20, hex("f2d056"), hex("d9a92e") }, { -18, -34, hex("a5703f"), hex("7b4f2a") }, { -3, -41, hex("c9513e"), hex("7f3040") } }) do
		local g = hinge(k, h[1], h[2])
		card(k, g, h[1], 2.3, h[2], 6.4, 4.6, h[3])
		k:Mirror(function(s) k:Box(g, "Roof", h[1] + s * 2, 5.7, h[2], 5.4, 1.1, 1.6, h[4], { rz = -s * 36 }) end)
		k:Box(g, "Card", h[1], 4.9, h[2], 2.6, 2.6, 0.6, h[3], { rz = 45 })
		k:Box(g, "Door", h[1] - 1, 1.4, h[2], 1.7, 2.8, 0.8, INK)
		k:Box(g, "Window", h[1] + 1.6, 2.9, h[2], 1.4, 1.4, 0.8, GOLD, { glow = true })
	end
	local g = hinge(k, 12, -43.5)
	k:Box(g, "Card", 12, 4, -43.5, 0.6, 8, 0.3, WHITE)
	round(k, g, 12, 11.5, -43.5, 7.5, hex("fff0b8"))
end

---------------------------------------------------------------- who lives there
local function eyes(k, group, x, y, z, w, brow, tilt)
	k:Mirror(function(s)
		k:Box(group, "Eye", s * x, y, z, w, w * 1.2, 0.4, WHITE)
		k:Box(group, "Pupil", s * x * 0.88, y - w * 0.08, z - 0.15, w * 0.48, w * 0.66, 0.4, INK)
		if brow then k:Box(group, "Brow", s * x, y + w * 0.78, z - 0.15, w * 1.4, w * 0.36, 0.5, brow, { rz = s * (tilt or 20) }) end
	end)
end

function P.Shark(k) -- its middle at y 0
	local BLUE, DARK = hex("3f74c8"), hex("2c549c")
	k:Box(nil, "Body", 0, 0.6, 1, 5.6, 4.6, 9, BLUE)
	k:Box(nil, "Belly", 0, -1.9, 1, 5, 1.6, 8.6, WHITE)
	k:Box(nil, "Snout", 0, 1.3, -5, 4.8, 3, 4.4, BLUE, { rx = -9 })
	k:Box(nil, "Gum", 0, -0.35, -5, 4.4, 0.6, 4, hex("ff8fa3"), { rx = -9 })
	k:Mirror(function(s)
		for i = 0, 1 do k:Box(nil, "Tooth", s * (0.75 + i * 1.25), -0.8 - i * 0.1, -6.5 + i * 0.7, 0.9, 1.1, 0.5, WHITE, { rz = 45 }) end
		k:Box(nil, "SideFin", s * 4, -0.7, 0.6, 4, 0.7, 2.4, DARK, { rz = -s * 26, ry = -s * 24 })
	end)
	eyes(k, nil, 1.5, 3, -5.6, 1.3, DARK, 24)
	k:Wedge(nil, "Fin", 0, 5.3, 1.4, 0.9, 5, 4.4, DARK)
	k:Group("Jaw", nil, 0, -1.2, -2.6)
	k:Box("Jaw", "Chin", 0, -1.9, -4.6, 4.2, 1.1, 4.4, WHITE)
	k:Mirror(function(s) k:Box("Jaw", "Tooth", s * 1.1, -1.1, -6.3, 0.9, 0.9, 0.5, WHITE, { rz = 45 }) end)
	k:Group("Tail", nil, 0, 0.6, 5.4)
	k:Box("Tail", "TailBody", 0, 0.6, 7, 3, 2.8, 4.4, BLUE)
	k:Box("Tail", "TailFin", 0, 2.6, 9.6, 0.8, 5, 2, DARK, { rx = 32 })
	k:Box("Tail", "TailFin", 0, -0.8, 9.4, 0.8, 3.4, 1.7, DARK, { rx = -34 })
end

function P.Ship(k) -- its guns look to +X
	local HULL, DARK = hex("a8663a"), hex("7b4526")
	k:Box(nil, "Hull", 0, 2.2, 0, 7, 4.4, 15, HULL)
	k:Box(nil, "Stripe", 0, 3.5, 0, 7.3, 0.8, 15.2, GOLD)
	k:Box(nil, "Bow", 0, 2.9, -8.4, 5, 3.4, 5, HULL, { ry = 45 })
	k:Box(nil, "Sprit", 0, 6, -12, 0.7, 0.7, 7, DARK, { rx = 24 })
	k:Box(nil, "Castle", 0, 5.9, 5.6, 7.2, 3.4, 4.6, DARK)
	k:Box(nil, "Rail", 0, 7.8, 5.6, 7.8, 0.6, 5.2, GOLD)
	for i = -1, 1 do k:Disc(nil, "Gun", 4, 2.2, i * 4, 1.7, 2.4, INK, { axis = "X" }) end
	k:Disc(nil, "Mast", 0, 10, -1, 0.9, 13, DARK)
	k:Group("Sail", nil, 0, 15, -1)
	k:Box("Sail", "Yard", 0, 15, -1, 0.7, 0.7, 12.6, DARK)
	k:Box("Sail", "Cloth", 0.4, 10.6, -1, 0.7, 8, 11.6, WHITE)
	k:Ball("Sail", "Skull", 0.8, 11.4, -1, 4.2, INK)
	k:Box("Sail", "SkullEye", 2.7, 11.7, -1.9, 0.8, 1.1, 1, WHITE)
	k:Box("Sail", "SkullEye", 2.7, 11.7, -0.1, 0.8, 1.1, 1, WHITE)
	k:Box("Sail", "SkullJaw", 1, 9.4, -1, 1.4, 1.3, 2.2, INK)
	k:Group("Flag", nil, 0, 17.4, -1)
	k:Box("Flag", "FlagCloth", 0, 17.4, 0.9, 0.4, 1.8, 3.6, RED)
end
function P.Ball(k) k:Ball(nil, "Shot", 0, 0, 0, 2, INK) end

function P.Knight(k)
	local STEEL, HORSE = hex("d3dbea"), hex("fff0dc")
	k:Box(nil, "Horse", 0, 4.6, 0.6, 3, 3, 7.6, HORSE)
	k:Box(nil, "Blanket", 0, 4.3, 0.9, 3.4, 3.2, 4.6, RED)
	k:Box(nil, "Hem", 0, 2.7, 0.9, 3.6, 0.6, 4.8, GOLD)
	k:Box(nil, "HorseTail", 0, 4.6, 4.9, 0.9, 3.6, 0.9, BARK, { rx = 24 })
	k:Group("Neck", nil, 0, 5.6, -2.8)
	k:Box("Neck", "NeckBody", 0, 7, -3.6, 1.9, 4.2, 2.2, HORSE, { rx = 24 })
	k:Box("Neck", "Muzzle", 0, 8.6, -5.6, 1.8, 1.8, 3.6, HORSE, { rx = 14 })
	k:Box("Neck", "Mane", 0, 7.6, -2.4, 0.7, 4.4, 1, BARK, { rx = 24 })
	k:Mirror(function(s) k:Box("Neck", "HorseEye", s * 0.95, 8.9, -5, 0.2, 0.7, 0.7, INK) end)
	k:Group("LegF", nil, 0, 3.8, -2.2)
	k:Group("LegB", nil, 0, 3.8, 3.4)
	k:Mirror(function(s)
		k:Box("LegF", "Leg", s * 0.95, 1.8, -2.2, 0.95, 3.6, 0.95, HORSE)
		k:Box("LegB", "Leg", s * 0.95, 1.8, 3.4, 0.95, 3.6, 0.95, HORSE)
	end)
	k:Group("Rider", nil, 0, 6, 0.8)
	k:Box("Rider", "Chest", 0, 7.6, 0.8, 2.6, 3.2, 1.9, STEEL)
	k:Box("Rider", "Helmet", 0, 10.1, 0.7, 2.1, 2.1, 2.1, STEEL)
	k:Box("Rider", "Visor", 0, 10.2, -0.4, 1.6, 0.45, 0.4, INK)
	k:Box("Rider", "Plume", 0, 11.9, 1.3, 0.8, 1.8, 2.2, RED, { rx = -20 })
	k:Box("Rider", "Shield", -1.8, 7.4, 0.2, 0.5, 3, 2.6, SEA)
	k:Box("Rider", "Cross", -2.05, 7.4, 0.2, 0.3, 2.2, 0.6, GOLD)
	k:Group("Lance", "Rider", 1.7, 7.4, 0.6)
	k:Disc("Lance", "Pole", 1.7, 7.4, -4.4, 0.9, 12, WHITE, { axis = "Z" })
	k:Disc("Lance", "Pole", 1.7, 7.4, -3.4, 1.05, 2.4, RED, { axis = "Z" })
	k:Disc("Lance", "Guard", 1.7, 7.4, -0.4, 2.4, 0.7, GOLD, { axis = "Z" })
	k:Box("Lance", "Tip", 1.7, 7.4, -10.8, 0.9, 0.9, 1.4, STEEL, { rz = 45 })
end

function P.Volcano(k)
	local ROCK = { hex("7a5563"), hex("8c6270"), hex("6b4756") }
	k:Disc(nil, "Cone", 0, 1.2, 0, 17, 2.8, ROCK)
	k:Disc(nil, "Cone", 0, 4, 0, 13.4, 3.2, ROCK)
	k:Disc(nil, "Cone", 0, 7, 0, 10, 3.2, ROCK)
	k:Disc(nil, "Rim", 0, 9.6, 0, 7.4, 2.2, ROCK)
	k:Disc(nil, "Crater", 0, 10.4, 0, 5.4, 0.8, LAVA, { glow = true })
	-- it runs down in three places
	for i, a in ipairs({ 40, 165, 285 }) do
		local x, z = math.sin(math.rad(a)), math.cos(math.rad(a))
		k:Box(nil, "Stream", x * 3.6, 9.4, z * 3.6, 1.7, 2.8, 0.8, LAVA, { glow = true, ry = a })
		k:Box(nil, "Stream", x * 4.9, 6.8, z * 4.9, 1.5, 3.4, 0.8, i == 2 and LAVA or ORANGE, { glow = true, ry = a })
	end
	eyes(k, nil, 1.9, 6.6, -4.9, 2, INK, 22)
	k:Box(nil, "Mouth", 0, 3.6, -6.5, 4.4, 1.4, 0.9, INK)
	for i = -1, 1, 2 do k:Box(nil, "Tooth", i * 1.1, 4, -6.8, 0.8, 0.8, 0.6, WHITE) end
end
function P.Rock(k)
	k:Ball(nil, "Hot", 0, 0, 0, 2.1, LAVA, { glow = true })
	k:Box(nil, "Crust", 0.5, 0.5, 0.3, 1.3, 1, 1.2, hex("5a3a45"), { rx = 30, rz = 40 })
	k:Box(nil, "Crust", -0.6, -0.4, -0.4, 1, 1.2, 1, hex("5a3a45"), { rx = 60, rz = 10 })
end

function P.Dino(k)
	local SKIN, BELLY, SPOT = hex("ff8f3a"), hex("ffe9b0"), hex("8a4fd0")
	k:Box(nil, "Body", 0, 6.6, 0.6, 4.8, 5.4, 6.2, SKIN, { rx = 18 })
	k:Box(nil, "BellyPlate", 0, 6, -1.7, 3.8, 4.4, 2.4, BELLY, { rx = 18 })
	for i = 0, 2 do k:Box(nil, "Spike", 0, 10 - i * 1.3, 0.6 + i * 2, 0.7, 1.9, 1.9, SPOT, { rx = 45 }) end
	k:Mirror(function(s) k:Box(nil, "Arm", s * 2.3, 6.6, -3.3, 0.8, 0.8, 2, SKIN, { rx = -24 }) end)
	k:Group("Tail", nil, 0, 5.6, 3.4)
	k:Box("Tail", "TailA", 0, 5, 5.4, 3, 2.8, 4.6, SKIN, { rx = 10 })
	k:Box("Tail", "TailB", 0, 4.3, 9, 1.7, 1.6, 4, SKIN, { rx = 4 })
	k:Group("Head", nil, 0, 9.4, -1.6)
	k:Box("Head", "Skull", 0, 11.6, -3.4, 4.4, 3, 6, SKIN)
	k:Box("Head", "NeckBody", 0, 9.6, -1.4, 3.2, 3.6, 3, SKIN, { rx = -20 })
	k:Box("Head", "Teeth", 0, 10, -4.6, 4, 0.6, 3.4, WHITE)
	eyes(k, "Head", 1.4, 13.3, -3.9, 1.5, SPOT, 22)
	k:Group("Jaw", "Head", 0, 9.9, -2.4)
	k:Box("Jaw", "Chin", 0, 9.2, -4.4, 3.8, 1.1, 4.4, SKIN)
	k:Box("Jaw", "Tongue", 0, 9.8, -4.2, 2.4, 0.3, 3.4, hex("ff6f8a"))
	for _, l in ipairs({ { "LegL", -1 }, { "LegR", 1 } }) do
		k:Group(l[1], nil, l[2] * 2.2, 5, 1)
		k:Box(l[1], "Thigh", l[2] * 2.3, 3.8, 1, 2, 4.2, 3, SKIN)
		k:Box(l[1], "Foot", l[2] * 2.4, 0.8, 0, 2.4, 1.6, 4, SKIN)
	end
end

function P.Wolf(k)
	local FUR, DARK, PALE = hex("8d93a8"), hex("666c84"), hex("d9dce8")
	k:Box(nil, "Body", 0, 4.4, 1, 5.6, 7.6, 4.4, FUR, { rx = 8 })
	k:Box(nil, "ChestFur", 0, 4.6, -1.1, 4, 5.6, 1, PALE, { rx = 8 })
	k:Box(nil, "Scarf", 0, 8.4, 0.2, 5.4, 1.4, 4.6, RED)
	k:Box(nil, "ScarfEnd", 1.6, 6.8, -1.9, 1.3, 3, 0.6, RED, { rz = 10 })
	k:Mirror(function(s)
		k:Box(nil, "Paw", s * 2.6, 0.8, -1.4, 2.2, 1.6, 3.6, DARK)
		k:Box(nil, "Arm", s * 3.4, 4.6, -0.6, 1.5, 5, 1.6, DARK, { rx = -18, rz = s * 10 })
	end)
	k:Box(nil, "Brush", 2.4, 2.4, 4.6, 1.8, 1.8, 5, DARK, { rx = 22, ry = 20 })
	k:Group("Head", nil, 0, 9, 0)
	k:Box("Head", "Skull", 0, 11, -0.4, 5.2, 4.2, 4.4, FUR)
	k:Mirror(function(s)
		k:Box("Head", "Ear", s * 1.7, 13.8, 0.4, 1.7, 2.4, 0.9, DARK, { rz = -s * 10 })
		k:Box("Head", "Ruff", s * 2.9, 10.2, 0, 1.3, 2.6, 2.6, PALE, { rz = s * 14 })
	end)
	eyes(k, "Head", 1.2, 11.9, -2.6, 1.4, DARK, 26)
	k:Box("Head", "Snout", 0, 10.1, -4.2, 2.6, 1.9, 3.8, PALE)
	k:Box("Head", "Nose", 0, 11, -6.1, 1.3, 1, 0.9, INK)
	k:Group("Cheeks", "Head", 0, 9.9, -3.6)
	k:Mirror(function(s) k:Ball("Cheeks", "Cheek", s * 1.5, 9.8, -3.8, 2.2, PALE) end)
	k:Disc("Cheeks", "Lips", 0, 9.6, -6.1, 1.5, 0.7, INK, { axis = "Z" })
end

return Pages
