-- The Cursor (Infinite): an old cream-coloured computer on a desk, with a face on its screen. In front of it a white mouse with a headset
-- shoves a computer mouse about; over it hangs what that moves: a pointer of white pixels with a dark edge, as tall as the rest together.
-- Groups: Cursor (about its tip; the show sends it out over the lane, three times as big), Face (the face on the screen), Mouse (the
--   mouse and its puck) > EarL, EarR; Drive (the flap of the disk drive).
return function(k)
	local C = k.C
	local hex = Color3.fromHex
	local CASE, CASE2 = { hex("f3e6c8"), hex("ecdcb8") }, hex("d8c59c")
	local SCREEN, GLOW = hex("14304f"), hex("8df6ff")
	local EDGE, WHITE = hex("1d2233"), hex("ffffff")
	local FUR, FUR2, PINK, HEAD = hex("fbf7f2"), hex("e4dcd6"), hex("ff9fb4"), hex("ff3f8e")

	k:Slab(nil, "Desk", 0, 0.4, 0, 3.7, 0.8, 3.7, hex("8a5a3a"), { cap = hex("b98052") })
	k:Trim(0.34, 3.7, 3.7)
	k:Box(nil, "Mat", 0.35, 0.86, -1, 2.7, 0.12, 1.55, hex("2d4fc4"))

	-- the computer: a drive with a flap, the monitor on it
	k:Box(nil, "Drive", 0, 1.3, 0.85, 3.2, 0.95, 1.8, CASE)
	k:Box(nil, "Slot", 0.75, 1.42, -0.08, 1.15, 0.16, 0.1, EDGE)
	k:Group("Drive", nil, -0.95, 1.36, -0.08)
	k:Box("Drive", "Lamp", -0.95, 1.36, -0.08, 0.3, 0.3, 0.12, hex("58ff8a"), { glow = true })
	k:Box(nil, "Neck", 0, 1.9, 0.85, 1.6, 0.34, 1.2, CASE2)
	k:Box(nil, "Case", 0, 3.3, 0.7, 3.3, 2.6, 1.3, CASE)
	k:Box(nil, "Hump", 0, 3.25, 1.62, 2.4, 1.8, 0.8, CASE2)
	k:Box(nil, "Gilt", 0, 4.64, 0.7, 3.1, 0.16, 1.1, C.Gold)
	k:Box(nil, "Bezel", 0, 3.4, 0, 2.7, 1.98, 0.16, CASE2)
	k:Box(nil, "Screen", 0, 3.4, -0.06, 2.4, 1.7, 0.14, SCREEN)
	k:Group("Face", nil, 0, 3.4, -0.15)
	k:Mirror(function(s) k:Box("Face", "Eye", s * 0.55, 3.62, -0.15, 0.34, 0.6, 0.1, GLOW, { glow = true }) end)
	k:Box("Face", "Mouth", 0, 2.98, -0.15, 0.8, 0.2, 0.1, GLOW, { glow = true })
	k:Mirror(function(s) k:Box("Face", "Mouth", s * 0.48, 3.12, -0.15, 0.2, 0.2, 0.1, GLOW, { glow = true }) end)

	-- the mouse at the mouse
	k:Group("Mouse", nil, 0.5, 0.92, -1)
	k:Box("Mouse", "Puck", 0.05, 1.12, -1.35, 0.8, 0.36, 0.62, WHITE)
	k:Box("Mouse", "Button", 0.05, 1.32, -1.5, 0.66, 0.1, 0.26, HEAD)
	k:Box("Mouse", "Body", 0.05, 1.38, -0.72, 0.86, 0.95, 0.62, FUR)
	k:Box("Mouse", "Head", 0.05, 2.1, -0.82, 1.05, 0.72, 0.82, FUR)
	k:Box("Mouse", "Snout", 0.05, 1.96, -1.3, 0.42, 0.32, 0.24, FUR2)
	k:Box("Mouse", "Nose", 0.05, 2.08, -1.44, 0.2, 0.16, 0.1, HEAD)
	k:Mirror(function(s)
		k:Box("Mouse", "Pupil", 0.05 + s * 0.3, 2.22, -1.24, 0.16, 0.24, 0.06, C.Ink)
		k:Box("Mouse", "Arm", 0.05 + s * 0.38, 1.42, -1.1, 0.2, 0.2, 0.62, FUR2)
		local e = s > 0 and "EarR" or "EarL"
		k:Group(e, "Mouse", 0.05 + s * 0.45, 2.42, -0.78)
		k:Disc(e, "Ear", 0.05 + s * 0.62, 2.72, -0.76, 0.78, 0.16, PINK, { axis = "Z" })
	end)
	k:Box("Mouse", "Mic", 0.42, 1.86, -1.42, 0.5, 0.12, 0.12, HEAD, { ry = 24 })
	k:Box("Mouse", "Band", 0.05, 2.53, -0.8, 1.24, 0.16, 0.26, HEAD)

	-- the pointer: rows of pixels from its tip down, white ones on a dark one (they stand out on both sides)
	local x0, y0, z, h = 1.25, 9.1, 0.1, 0.42
	k:Group("Cursor", nil, x0, y0, z)
	for i = 0, 7 do
		local w = 0.42 * (i + 1) + 0.24
		local y = y0 - h * (i + 0.5)
		k:Box("Cursor", "Edge", x0 - w / 2, y, z, w, h, 0.6, EDGE)
		if i > 0 then k:Box("Cursor", "Pixel", x0 - w / 2 - 0.02, y - 0.04, z, w - 0.54, h, 0.86, WHITE) end
	end
	k:Box("Cursor", "Edge", x0 - 0.72, y0 - h * 8.5, z, 1.44, h, 0.6, EDGE)
	k:Box("Cursor", "Pixel", x0 - 0.66, y0 - h * 8.4, z, 0.74, h * 1.1, 0.86, WHITE)
	k:Box("Cursor", "Edge", x0 - 1.95, y0 - h * 9.1, z, 1.0, 1.9, 0.6, EDGE, { rz = 24 })
	k:Box("Cursor", "Pixel", x0 - 1.85, y0 - h * 8.7, z, 0.46, 1.8, 0.86, WHITE, { rz = 24 })
	k:Muzzle(0, 4.6, -1)
end
