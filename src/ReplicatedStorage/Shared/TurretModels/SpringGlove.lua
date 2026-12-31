-- Spring Glove (Common): a tiny boxing ring (canvas, four corner posts, two ropes) with a big red boxing glove on a spring in
-- the middle of it, held up like a boxer's fist.
-- Groups: Head (turns) > S1 .. S14 (the bars of the spring, from the canvas up: Y runs along each) and Glove (from its cuff:
--   Y points out of the knuckles).
return function(k)
	local C = k.C
	local RED, DEEP = Color3.fromHex("e23b2e"), Color3.fromHex("b32a24")

	-- the ring
	k:Box(nil, "Ring", 0, 0.45, 0, 3.6, 0.9, 3.6, C.DarkBlue)
	k:Trim(0.34, 3.6, 3.6)
	k:Box(nil, "Canvas", 0, 0.95, 0, 3.3, 0.14, 3.3, C.Cream[1])
	for i, p in ipairs({ { -1, -1, C.Red }, { 1, -1, C.White }, { 1, 1, C.Blue }, { -1, 1, C.White } }) do
		k:Box(nil, "Post", p[1] * 1.6, 1.4, p[2] * 1.6, 0.36, 1.2, 0.36, p[3])
	end
	-- the ropes: one square of each colour
	for i, y in ipairs({ 1.35, 1.75 }) do
		local colour = i == 1 and C.White or C.Red
		k:Mirror(function(s)
			k:Box(nil, "Rope", s * 1.6, y, 0, 0.12, 0.12, 3, colour)
			k:Box(nil, "Rope", 0, y, s * 1.6, 3, 0.12, 0.12, colour)
		end)
	end

	k:Group("Head", nil, 0, 1, 0)
	-- the spring: a square coil, four bars a turn, from the middle of the canvas up into the cuff
	local N, R, UP = 14, 0.62, 0.125
	local function corner(i)
		local a = math.rad(45 + i * 90)
		return math.cos(a) * R, 1.1 + i * UP, 0.2 + math.sin(a) * R
	end
	for i = 1, N do
		local x0, y0, z0 = corner(i - 1)
		local x1, y1, z1 = corner(i)
		local dx, dz = x1 - x0, z1 - z0
		local long = math.sqrt(dx * dx + UP * UP + dz * dz)
		-- (its Y along the bar: laid down to the side it runs to)
		local tip = math.deg(math.acos(UP / long))
		local turn = math.abs(dx) > math.abs(dz) and { rz = dx > 0 and -tip or tip } or { rx = dz > 0 and tip or -tip }
		k:Group("S" .. i, "Head", x0, y0, z0, turn)
		k:Box("S" .. i, "Coil", (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, 0.24, long + 0.2, 0.24, C.Steel, turn)
	end

	-- the glove, knuckles up: rounded off in steps, the thumb folded across one side
	local y, z = 2.85, 0.2
	k:Group("Glove", "Head", 0, y, z)
	k:Box("Glove", "Cuff", 0, y + 0.35, z, 1.5, 0.8, 1.4, C.White)
	k:Box("Glove", "Band", 0, y + 0.3, z, 1.62, 0.26, 1.52, C.Blue)
	k:Box("Glove", "Wrist", 0, y + 0.95, z, 1.75, 0.5, 1.6, DEEP)
	k:Box("Glove", "Palm", 0, y + 1.75, z, 2.15, 1.3, 1.95, RED)
	k:Box("Glove", "Fist", 0, y + 2.45, z, 2.5, 1.2, 1.8, RED)
	k:Box("Glove", "Fist", 0, y + 2.45, z, 2.1, 1.35, 2.2, RED)
	k:Box("Glove", "Knuckles", 0, y + 3.15, z, 1.8, 0.5, 1.5, RED)
	for i = 0, 2 do -- the laces
		k:Box("Glove", "Lace", 0, y + 0.95 + i * 0.4, z - 0.86 - math.min(i, 1) * 0.16, 0.8 - i * 0.12, 0.16, 0.1, C.White, { rz = i % 2 == 0 and 14 or -14 })
	end
	-- the thumb stands off, with a dark gap to the fist
	k:Box("Glove", "Gap", -1.12, y + 1.9, z - 0.53, 0.3, 1.2, 0.8, DEEP, { rz = 14 })
	k:Box("Glove", "Thumb", -1.5, y + 1.75, z - 0.55, 0.72, 1.35, 0.95, RED, { rz = 20 })
	k:Box("Glove", "ThumbTip", -1.62, y + 2.35, z - 0.55, 0.62, 0.55, 0.8, RED, { rz = -8 })
	k:Box("Glove", "Shine", 0.35, y + 3.42, z - 0.2, 0.9, 0.08, 0.5, k.Tone(RED, 0.45))
	k:Muzzle(0, 4.6, -0.8)
end
