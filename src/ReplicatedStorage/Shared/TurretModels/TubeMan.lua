-- Wobbly Tube Man (Common): an inflatable man in red and orange rings on a black fan, bent like a noodle, one arm in the air,
-- one flopping over, silly face, streamers for hair and fingers.
-- Groups: Head (all of him; turns) > B1 > B2 > B3 > B4 (his body, ring by ring, each bends on the last) > Face;
--   B4 > R1 > R2 > R3 > R4 > R5 and L1 .. L5 (his arms, shoulder to fingers). Y runs along every piece: the show stretches
--   the arms.
return function(k)
	local C = k.C
	local RED, ORANGE = Color3.fromHex("ee4a2c"), Color3.fromHex("ff8a2b")
	local HAIR = { C.Yellow, C.Sky }
	local sin, cos, rad = math.sin, math.cos, math.rad

	-- one piece of tube from x, y, leaning a degrees to +X; returns where it ends
	local function piece(name, outer, x, y, a, long, wide, colour)
		local dx, dy = sin(rad(a)), cos(rad(a))
		k:Group(name, outer, x, y, 0, { rz = -a })
		k:Disc(name, "Tube", x + dx * long / 2, y + dy * long / 2, 0, wide, long + 0.2, colour, { rz = -a })
		return x + dx * long, y + dy * long
	end

	-- the fan
	k:Disc(nil, "Fan", 0, 0.4, 0, 3.6, 0.8, C.DarkIron)
	k:Trim(0.3, 3.6, 3.6, { round = true })
	k:Disc(nil, "Rim", 0, 0.86, 0, 2.9, 0.22, C.Yellow)
	k:Box(nil, "Plug", 1.5, 0.5, 1.1, 0.7, 0.5, 0.7, C.Yellow, { ry = 45 })

	k:Group("Head", nil, 0, 0.9, 0)
	-- the body
	local x, y = 0, 0.85
	x, y = piece("B1", "Head", x, y, -12, 0.95, 1.75, RED)
	x, y = piece("B2", "B1", x, y, 6, 0.9, 1.62, ORANGE)
	x, y = piece("B3", "B2", x, y, 22, 0.9, 1.52, RED)
	x, y = piece("B4", "B3", x, y, 6, 0.9, 1.44, ORANGE)

	-- the face (at u across it, v above its chin)
	local lean = -10
	k:Group("Face", "B4", x, y, 0, { rz = -lean })
	local function at(u, v) return x + u * cos(rad(lean)) + v * sin(rad(lean)), y - u * sin(rad(lean)) + v * cos(rad(lean)) end
	local function put(name, u, v, z, w, h, d, colour, turn)
		local px, py = at(u, v)
		k:Box("Face", name, px, py, z, w, h, d, colour, { rz = -lean + (turn or 0) })
	end
	local hx, hy = at(0, 0.72)
	k:Disc("Face", "Skull", hx, hy, 0, 1.66, 1.6, RED, { rz = -lean })
	put("Eye", 0.42, 0.98, -0.77, 0.62, 0.7, 0.2, C.White, 8)
	put("Eye", -0.42, 0.98, -0.77, 0.52, 0.56, 0.2, C.White, -6)
	put("Pupil", 0.36, 0.84, -0.88, 0.26, 0.28, 0.08, C.Ink)
	put("Pupil", -0.36, 1.08, -0.88, 0.24, 0.26, 0.08, C.Ink)
	put("Mouth", 0, 0.32, -0.79, 0.92, 0.4, 0.14, C.Ink)
	put("Teeth", 0, 0.44, -0.85, 0.7, 0.14, 0.08, C.White)
	for i, h in ipairs({ { -0.62, -0.2, 24 }, { -0.22, 0.3, 8 }, { 0.22, -0.15, -7 }, { 0.62, 0.2, -22 } }) do
		put("Hair", h[1], 2, h[2], 0.24, 1.15, 0.24, HAIR[i % 2 + 1], h[3])
	end

	-- the arms: +X up in the air, -X out and over
	local cx, cy = x - 0.35, y - 0.5
	for side, bends in pairs({ R = { 72, 42, 4, 26 }, L = { -76, -48, -100, -150 } }) do
		local s = side == "R" and 1 or -1
		local ax, ay, outer = cx + s * 0.6, cy, "B4"
		for i, a in ipairs(bends) do
			local name, long = side .. i, i == 4 and 0.85 or 1
			local ex, ey = piece(name, outer, ax, ay, a, long, 0.88 - i * 0.05, i % 2 == 1 and ORANGE or RED)
			if i == 4 then -- three streamers for fingers
				local hand = side .. 5
				k:Group(hand, name, ex, ey, 0, { rz = -a })
				for f = -1, 1 do
					local b = rad(a + f * 26)
					k:Box(hand, "Finger", ex + sin(b) * 0.36, ey + cos(b) * 0.36, 0, 0.22, 0.85, 0.2 + f % 2 * 0.05, HAIR[f % 2 + 1], { rz = -(a + f * 26) })
				end
			end
			ax, ay, outer = ex, ey, name
		end
	end
	k:Muzzle(0, 4.4, -0.8)
end
