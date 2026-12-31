-- Furniture: the bedroom. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	StrawBed = { -- a frame full of straw, a patched blanket and a hen that won't move
		Mount = "Floor", Size = { 13, 9, 8 }, Solid = { 0, 0, 0, 13, 4, 8 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			b(1, 1, 1, 11, 1, 6, "wood-1")
			for _, z in ipairs({ 0, 7 }) do b(0, 0, z, 1, 6, 1, "wood-2") b(12, 0, z, 1, 4, 1, "wood-2") end
			b(0, 2, 1, 1, 3, 6, "wood") b(12, 1, 1, 1, 2, 6, "wood")
			b(1, 2, 0, 11, 1, 8, "straw")
			b(2, 1, 0, 1, 1, 1, "straw-1") b(5, 1, 0, 2, 1, 1, "straw-1") b(10, 1, 0, 1, 1, 1, "straw-1")
			b(1, 3, 1, 3, 1, 6, "linen")
			b(4, 3, 0, 8, 1, 8, "cloth") b(4, 2, 0, 8, 1, 1, "cloth") b(4, 1, 0, 7, 1, 1, "cloth")
			b(5, 1, 0, 2, 2, 1, "accent") b(8, 3, 1, 2, 1, 2, "accent") b(5, 3, 5, 2, 1, 2, "linen-1") b(9, 2, 0, 2, 1, 1, "linen-1")
			-- the hen
			b(7, 4, 3, 4, 2, 3, "white") b(11, 5, 4, 1, 2, 1, "white-1") b(6, 5, 3, 2, 3, 2, "white")
			v.dot(6, 8, 3, "red") v.dot(7, 8, 3, "red") v.dot(5, 6, 3, "orange") v.dot(6, 7, 2, "white") v.dot(6, 7, 3, "ink")
			v.cut(6, 7, 2, 1, 1, 1)
		end,
	},
	CosyBed = { -- a thick duvet and a cat asleep on it
		Mount = "Floor", Size = { 13, 10, 8 }, Solid = { 0, 0, 0, 13, 5, 8 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 8, 8, "wood") b(0, 7, 1, 1, 2, 6, "wood") b(0, 9, 3, 1, 1, 2, "trim")
			b(0, 5, 2, 1, 2, 4, "wood-2") b(12, 0, 0, 1, 5, 8, "wood") b(12, 5, 1, 1, 1, 6, "wood")
			b(1, 1, 0, 11, 2, 8, "wood-1")
			b(1, 3, 0, 11, 1, 8, "white") b(1, 4, 1, 3, 2, 6, "white") b(1, 4, 3, 3, 2, 2, "linen")
			b(4, 4, 0, 8, 1, 8, "cloth") b(5, 2, 0, 7, 2, 1, "cloth") b(4, 4, 0, 1, 1, 8, "accent") b(5, 2, 0, 7, 1, 1, "accent")
			b(6, 4, 0, 1, 1, 8, "cloth+2") b(6, 3, 0, 1, 1, 1, "cloth+2") b(10, 4, 0, 1, 1, 8, "cloth+2") b(10, 3, 0, 1, 1, 1, "cloth+2")
			-- the cat, rolled up
			b(7, 5, 2, 4, 2, 4, "orange") b(8, 7, 3, 3, 1, 2, "orange") b(6, 5, 1, 3, 2, 3, "orange") v.dot(6, 7, 1, "orange-1") v.dot(8, 7, 1, "orange-1")
			v.dot(6, 6, 1, "ink") v.dot(8, 6, 1, "ink") v.dot(7, 5, 1, "pink")
			b(9, 5, 1, 3, 1, 1, "orange-1") v.dot(11, 5, 1, "white") b(9, 7, 3, 1, 1, 2, "orange-2") b(10, 6, 2, 1, 1, 4, "orange-2")
		end,
	},
	PosterBed = { -- a four-poster with somebody in it: a nightcap at one end, two bare feet at the other
		Mount = "Floor", Size = { 13, 18, 8 }, Solid = { 0, 0, 0, 13, 5, 8 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 12 }) do
				for _, z in ipairs({ 0, 7 }) do b(x, 0, z, 1, 17, 1, "wood") v.dot(x, 17, z, "trim") v.dot(x, 9, z, "trim") end
			end
			b(0, 16, 0, 13, 1, 8, "wood-1") b(1, 17, 1, 11, 1, 6, "cloth-1")
			v.front(0, 14, 0, { "CCCCCCCCCCCCC", "TCCTCCTCCTCCT" }, { C = "cloth", T = "trim" })
			for _, x in ipairs({ 1, 10 }) do b(x, 6, 0, 2, 8, 1, "cloth") b(x, 8, 0, 2, 1, 1, "trim") end
			b(1, 5, 7, 11, 11, 1, "cloth-2")
			b(1, 1, 0, 11, 3, 8, "wood-1") b(1, 2, 0, 11, 1, 1, "trim")
			b(1, 4, 0, 11, 1, 7, "white") b(1, 5, 1, 3, 1, 5, "white")
			b(4, 5, 0, 7, 1, 7, "cloth+1") b(4, 4, 0, 7, 1, 1, "cloth+1") b(4, 5, 0, 1, 1, 7, "accent")
			b(5, 6, 1, 5, 2, 5, "cloth+1") b(5, 8, 2, 3, 1, 3, "cloth+1")
			b(10, 5, 1, 1, 3, 2, "skin") b(10, 5, 4, 1, 3, 2, "skin")
			b(2, 6, 2, 3, 2, 3, "skin") v.dot(3, 7, 1, "pink") v.dot(2, 7, 2, "ink") v.dot(4, 7, 2, "ink")
			b(1, 8, 2, 3, 1, 3, "accent") b(1, 9, 3, 2, 1, 1, "accent") b(1, 6, 1, 1, 3, 1, "accent") v.dot(1, 5, 1, "white")
		end,
	},
	StarBed = { -- a moon for a headboard, a bed on light, a small galaxy turning over it
		Mount = "Floor", Size = { 13, 18, 8 }, Solid = { 0, 0, 0, 13, 5, 8 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			b(2, 0, 1, 9, 1, 6, "glow") b(1, 1, 0, 12, 2, 8, "wood") b(0, 2, 0, 13, 1, 8, "trim")
			v.side(0, 3, 0, { "..MMMM..", ".MMMMMM.", "MMM..MMM", "MM....MM", "MM....MM", "MM....MM", "MMM..MMM" }, { M = "star" }, 1)
			b(1, 3, 0, 12, 1, 8, "white") b(1, 4, 1, 3, 1, 6, "white")
			b(4, 4, 0, 9, 1, 8, "void") b(5, 3, 0, 8, 1, 1, "void")
			for _, p in ipairs({ { 5, 1 }, { 7, 4 }, { 9, 2 }, { 11, 6 }, { 12, 1 }, { 8, 6 } }) do v.dot(p[1], 4, p[2], "star") end
			v.dot(6, 3, 0, "star") v.dot(10, 3, 0, "star")
			-- the galaxy: two arms round a bright middle
			v.plan(1, 15, 0, {
				".....ggg....",
				"..vv....gg..",
				".v...vv...g.",
				"v...vssv..g.",
				"v...vssv...g",
				".v...vv...g.",
				"..vv....gg..",
				"....vvv.....",
			}, { g = "glow", v = "violet", s = "star" })
			b(5, 16, 3, 3, 1, 2, "star") b(5, 14, 3, 3, 1, 2, "star")
			b(10, 11, 1, 2, 2, 2, "accent") b(9, 11, 0, 4, 1, 1, "trim") v.cut(10, 11, 0, 2, 1, 1) v.dot(3, 12, 6, "star") v.dot(12, 17, 5, "star") v.dot(2, 17, 1, "star") v.dot(7, 11, 5, "star")
		end,
	},
	Nightstand = { -- a mug with a face on it, a candle, a book kept open by a spoon
		Mount = "Floor", Size = { 6, 10, 5 },
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 6, 5, 2, "wood-2") b(0, 1, 0, 6, 4, 5, "wood") b(0, 5, 0, 6, 1, 5, "wood+1")
			b(1, 2, 0, 4, 2, 1, "wood-1") b(2, 3, 0, 2, 1, 1, "trim")
			b(0, 6, 1, 3, 3, 3, "accent") b(1, 8, 2, 1, 1, 1, "soil") v.dot(0, 7, 1, "ink") v.dot(2, 7, 1, "ink") v.dot(1, 6, 1, "red")
			b(4, 6, 2, 1, 2, 1, "white") v.dot(4, 8, 2, "flame") b(4, 6, 0, 2, 1, 1, "paper") b(3, 6, 0, 1, 1, 1, "cloth")
		end,
	},
	Wardrobe = { -- one door won't close: a sleeve hangs out and two eyes look back
		Mount = "Floor", Size = { 8, 18, 6 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 1, 1, 8, 15, 5, "wood") b(0, 0, 1, 8, 1, 5, "wood-2") b(0, 15, 0, 8, 1, 6, "wood-2") b(1, 16, 1, 6, 1, 4, "wood-1") b(3, 17, 1, 2, 1, 3, "trim")
			b(4, 2, 1, 3, 13, 1, "wood+1") b(5, 3, 1, 1, 5, 1, "cloth-1") b(5, 9, 1, 1, 5, 1, "cloth-1") v.dot(4, 8, 0, "trim")
			b(1, 2, 1, 3, 13, 4, "ink") b(0, 2, 0, 1, 13, 1, "wood+1") b(0, 2, 0, 1, 13, 2, "wood+1")
			v.dot(1, 11, 2, "flame") v.dot(3, 11, 2, "flame") b(1, 2, 1, 3, 1, 1, "cloth") b(2, 1, 0, 1, 5, 1, "accent") b(2, 1, 0, 2, 1, 1, "accent-1")
		end,
	},
	Vanity = { -- a mirror that is making faces
		Mount = "Floor", Size = { 8, 15, 5 }, Solid = { 0, 0, 0, 8, 7, 5 },
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 8, 5, 4, "wood-1") b(0, 4, 0, 8, 2, 5, "wood") b(1, 4, 0, 2, 1, 1, "trim") b(5, 4, 0, 2, 1, 1, "trim") b(0, 6, 0, 8, 1, 5, "wood+1")
			v.front(0, 7, 4, {
				"..TTTT..", ".TssssT.", "TssssssT", "TsiwsisT", "TsswsssT", "TsirrisT", ".TssssT.", "..TTTT..",
			}, { T = "trim", s = "sky", w = "white", i = "ink", r = "red" })
			b(0, 7, 1, 1, 2, 1, "pink") v.dot(0, 9, 1, "trim") b(2, 7, 1, 1, 1, 1, "purple") b(6, 7, 1, 2, 1, 2, "accent") v.dot(6, 8, 1, "white")
		end,
	},
	BunnySlippers = {
		Mount = "Floor", Size = { 6, 4, 4 },
		Draw = function(v)
			for _, x in ipairs({ 0, 4 }) do
				v.box(x, 0, 0, 2, 1, 4, "pink") v.box(x, 1, 0, 2, 1, 2, "pink+1") v.box(x, 2, 1, 1, 2, 1, "pink") v.box(x + 1, 2, 1, 1, 1, 1, "pink")
				v.dot(x, 1, 0, "ink") v.dot(x + 1, 1, 0, "ink")
			end
		end,
	},
}
