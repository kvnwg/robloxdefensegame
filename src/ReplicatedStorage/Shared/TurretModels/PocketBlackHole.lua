-- Pocket Black Hole (Infinite): the back pocket of a giant pair of jeans, stitches, rivets and all, and out of it looks a small black hole
-- with big eyes and glowing cheeks, a hoop of light round it. A sock, a coin and a planet it hasn't eaten yet go round it.
-- Groups: Pocket (it sags when the hole gets heavy), Hole (the show sends it out) > Halo, Eyes, Mouth; Orbit (what goes round it).
-- (the show builds the big one out over the lane with the same function: big = true, 10 studs across)
local hex = Color3.fromHex
local DARK = { hex("0d0818"), hex("120a20") }
local FIRE = { hex("fffbe6"), hex("ffdf6b"), hex("ffa02e"), hex("ff5a2e"), hex("d92f8a"), hex("7a35e0") } -- white hot at its head, cold at its tail

local function heat(k) -- 0 to 1 along it
	local x = k * (#FIRE - 1) + 1
	local i = math.min(math.floor(x), #FIRE - 1)
	return FIRE[i]:Lerp(FIRE[i + 1], x - i)
end
local WHITE, PINK, IRIS, TONGUE = hex("ffffff"), hex("ff4fa3"), hex("7b3dff"), hex("ff6f86")

-- a hole of radius r about x, y, z
local function hole(k, top, x, y, z, r, big)
	k:Lump(top, "Hole", x, y, z, r * 2, DARK)
	k:Group("Halo", top, x, y, z)
	local n = big and 14 or 10
	k:Round(n, r * 1.22, function(i, a, hx, hz)
		local d = r * (i % 2 == 0 and 0.17 or 0.2)
		k:Box("Halo", "Halo", x + hx, y + hz, z, r * 2.4 * math.pi / n * 1.12, d, d, heat((i - 1) / (n - 1)), { rz = -a, glow = true, shadow = false })
	end)
	if big then -- the flat ring of what it hasn't swallowed yet
		k:Group("Disc", top, x, y, z)
		k:Round(12, r * 1.75, function(i, a, hx, hz)
			local w = r * (i % 3 == 0 and 0.42 or i % 3 == 1 and 0.3 or 0.36)
			k:Box("Disc", "Disc", x + hx, y, z + hz, w * 1.8, w * 0.6, w, heat((i - 1) / 11), { ry = a, glow = true, shadow = false })
		end)
	end
	k:Group("Eyes", top, x, y + r * 0.2, z - r)
	k:Mirror(function(s)
		k:Box("Eyes", "Eye", x + s * r * 0.36, y + r * 0.22, z - r, r * 0.5, r * 0.62, r * 0.16, WHITE, { glow = true, shadow = false })
		k:Box("Eyes", "Iris", x + s * r * 0.3, y + r * 0.16, z - r * 1.09, r * 0.26, r * 0.36, r * 0.1, IRIS)
	end)
	k:Mirror(function(s) k:Box(top, "Cheek", x + s * r * 0.62, y - r * 0.26, z - r * 0.94, r * 0.26, r * 0.14, r * 0.16, PINK, { glow = true, shadow = false }) end)
	k:Group("Mouth", top, x, y - r * 0.36, z - r)
	k:Box("Mouth", "Mouth", x, y - r * 0.36, z - r, r * 0.42, r * 0.26, r * 0.18, TONGUE)
end

return function(k, big)
	if big then return hole(k, nil, 0, 0, 0, 5, true) end
	local DENIM, DENIM2, FADED = hex("3b66b5"), hex("315699"), hex("6d97de")
	local STITCH, COPPER = hex("ffb02e"), hex("e08a4a")
	k:Slab(nil, "Foot", 0, 0.4, 0, 3.7, 0.8, 3.7, hex("4b4a6b"), { cap = hex("7470a6") })
	k:Trim(0.34, 3.7, 3.7)

	-- the pocket: a back, a front that narrows to a point, its hem and its stitches
	k:Group("Pocket", nil, 0, 0.8, 0)
	k:Box("Pocket", "Back", 0, 2.35, 1.15, 3.9, 3.1, 0.3, DENIM2)
	k:Box("Pocket", "Stitch", 0, 3.55, 1.34, 3.5, 0.12, 0.1, STITCH) -- (what you see from your wall)
	k:Box("Pocket", "Patch", 0, 2.4, 1.36, 2.2, 1.3, 0.16, hex("c98549"))
	k:Box("Pocket", "PatchMark", 0, 2.4, 1.42, 1.5, 0.7, 0.16, hex("8a5228"))
	k:Mirror(function(s) k:Box("Pocket", "Side", s * 1.72, 2.01, 0.1, 0.34, 2.26, 1.9, DENIM2) end)
	k:Box("Pocket", "Front", 0, 2.25, -0.95, 3.9, 1.9, 0.36, DENIM)
	k:Box("Pocket", "Front", 0, 1.06, -0.95, 2.7, 0.5, 0.36, DENIM)
	k:Box("Pocket", "Hem", 0, 3.02, -1.02, 4.06, 0.5, 0.46, FADED)
	k:Box("Pocket", "Stitch", 0, 2.7, -1.15, 3.6, 0.12, 0.1, STITCH)
	k:Mirror(function(s)
		k:Box("Pocket", "Stitch", s * 0.74, 1.98, -1.15, 1.7, 0.14, 0.12, STITCH, { rz = s * 34 }) -- (the seagull)
		k:Disc("Pocket", "Rivet", s * 1.72, 3.02, -1.28, 0.36, 0.16, COPPER, { axis = "Z" })
	end)
	k:Box("Pocket", "Tag", 2.02, 2.1, -0.95, 0.3, 0.42, 0.26, hex("ff4b4b"))

	k:Group("Hole", nil, 0, 4.35, 0)
	hole(k, "Hole", 0, 4.35, 0, 1.42)

	k:Group("Orbit", nil, 0, 4.5, 0)
	k:Box("Orbit", "Coin", 2.6, 5.4, 0, 0.5, 0.5, 0.16, k.C.Gold, { ry = 30 })
	k:Box("Orbit", "Planet", -2.5, 5.2, 0.9, 0.62, 0.62, 0.62, hex("4fd6c0"), { rz = 20 })
	k:Box("Orbit", "Hoop", -2.5, 5.2, 0.9, 1.15, 0.12, 1.15, hex("ffd98a"), { rz = 20 })
	k:Muzzle(0, 4.4, -1.6)
end
