-- Instant Replay (Infinite): an old film projector that watches everything. Its two reels stand on top like the eyes of a frog, holes and
-- all, with a black pupil on the hub; the lens is its snout, a clapperboard its mouth, and a strip of film flutters out behind.
-- Groups: Head (turns to the aim) > ReelL, ReelR (they turn), Pupils, Snout, Clap (the stick of the clapperboard), Crank, Tail.
local hex = Color3.fromHex
local RED, DEEP, BRASS, IVORY = hex("c22a3f"), hex("8f1a33"), hex("f0b545"), hex("fff1d6")
local FILM, INK, WHITE, GLASS = hex("4a2f3c"), hex("1d1a26"), hex("ffffff"), hex("a8ecff")

local function reel(k, name, x, turn)
	k:Group(name, "Head", x, 4.62, -0.2)
	k:Disc(name, "Flange", x, 4.62, -0.5, 2.5, 0.2, IVORY, { axis = "Z" })
	k:Disc(name, "Film", x, 4.62, -0.2, 1.9, 0.44, FILM, { axis = "Z" })
	k:Disc(name, "Flange", x, 4.62, 0.1, 2.5, 0.2, BRASS, { axis = "Z" })
	k:Round(5, 0.86, function(_, _, hx, hy)
		k:Disc(name, "Hole", x + hx, 4.62 + hy, -0.2, 0.44, 0.86, FILM, { axis = "Z" })
	end, turn)
end

return function(k)
	k:Slab(nil, "Foot", 0, 0.4, 0, 3.7, 0.8, 3.7, DEEP, { cap = RED }) -- (the red carpet)
	k:Trim(0.34, 3.7, 3.7)
	k:Box(nil, "Post", 0, 1.3, 0.1, 1.1, 1.2, 1.1, BRASS)

	k:Group("Head", nil, 0, 1.8, 0)
	k:Box("Head", "Body", 0, 2.72, 0.1, 2.7, 1.7, 2.5, RED)
	k:Box("Head", "Top", 0, 3.62, 0.1, 2.9, 0.24, 2.7, BRASS)
	k:Box("Head", "Bottom", 0, 1.88, 0.1, 2.9, 0.24, 2.7, BRASS)
	-- what you see from your wall: slits it breathes through, and the lamp that says it is filming
	for i = 0, 1 do k:Box("Head", "Slit", -0.35, 2.5 + i * 0.44, 1.37, 1.5, 0.2, 0.12, INK) end
	k:Box("Head", "Rec", 0.95, 2.72, 1.38, 0.46, 0.46, 0.2, hex("ff3b3b"), { glow = true, shadow = false })

	reel(k, "ReelL", -1.24, 0)
	reel(k, "ReelR", 1.24, 36)
	k:Group("Pupils", "Head", 0, 4.62, -0.72)
	k:Mirror(function(s)
		k:Disc("Pupils", "Pupil", s * 1.16, 4.58, -0.72, 1.02, 0.22, INK, { axis = "Z" })
		k:Box("Pupils", "Glint", s * 1.16 + 0.2, 4.82, -0.85, 0.3, 0.3, 0.1, WHITE, { glow = true, shadow = false })
	end)

	k:Group("Snout", "Head", 0, 3.06, -1.2)
	k:Disc("Snout", "Barrel", 0, 3.06, -1.5, 0.96, 0.8, INK, { axis = "Z" })
	k:Disc("Snout", "Ring", 0, 3.06, -1.94, 1.18, 0.3, BRASS, { axis = "Z" })
	k:Disc("Snout", "Glass", 0, 3.06, -2.06, 0.8, 0.18, GLASS, { axis = "Z", glow = true, shadow = false })

	-- the clapperboard: the slate is its chin, the stick its upper lip
	k:Box("Head", "Slate", 0, 1.62, -1.6, 2.9, 0.86, 0.36, INK)
	k:Group("Clap", "Head", -1.38, 2.08, -1.62)
	k:Box("Clap", "Stick", 0, 2.24, -1.62, 2.94, 0.34, 0.4, INK)
	for i = -1, 1 do
		k:Box("Head", "Stripe", i * 0.92, 1.88, -1.78, 0.46, 0.26, 0.1, WHITE, { rz = 26 })
		k:Box("Clap", "Stripe", i * 0.92, 2.24, -1.82, 0.46, 0.26, 0.1, WHITE, { rz = -26 })
	end
	k:Box("Head", "Chalk", -0.4, 1.46, -1.78, 1.5, 0.12, 0.08, hex("9fd8c8")) -- (what is written on it)

	k:Group("Crank", "Head", 1.42, 2.8, 0.3)
	k:Box("Crank", "Arm", 1.52, 3.1, 0.3, 0.2, 0.9, 0.26, BRASS)
	k:Box("Crank", "Knob", 1.76, 3.5, 0.3, 0.5, 0.3, 0.3, INK)

	k:Group("Tail", "Head", 0, 3.6, 1.3)
	for i = 0, 2 do
		k:Box("Tail", "Strip", (i % 2 - 0.5) * 0.3, 3.5 - i * 0.7, 1.52 + i * 0.14, 0.86, 0.12, 0.9, i % 2 == 0 and FILM or hex("6b4656"), { rx = 62 + i * 8 })
	end
	k:Muzzle(0, 3.06, -2.2)
end
