-- Furniture: the bedroom. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	StrawBed = { -- a frame full of straw, a patched blanket and a hen that won't move
		Mount = "Floor", Size = { 11, 10, 14 }, Solid = { 0, 0, 0, 11, 4, 14 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 10 }) do b(x, 0, 0, 1, 5, 1, "wood-2") b(x, 0, 13, 1, 8, 1, "wood-2") b(x, 1, 1, 1, 2, 12, "wood") end
			b(1, 1, 0, 9, 2, 1, "wood+1") b(1, 3, 13, 9, 2, 1, "wood+1") b(1, 6, 13, 9, 1, 1, "wood") b(1, 0, 1, 9, 2, 12, "wood-1")
			b(1, 2, 1, 9, 1, 12, "straw") b(3, 2, 0, 2, 1, 1, "straw-1") b(8, 1, 0, 1, 2, 1, "straw-1") b(0, 3, 10, 1, 1, 2, "straw") b(10, 3, 3, 1, 1, 2, "straw") b(10, 2, 7, 1, 1, 1, "straw-1")
			b(1, 3, 9, 9, 1, 4, "straw+1") b(1, 3, 10, 5, 2, 3, "linen") b(6, 3, 10, 4, 1, 3, "linen-1") b(2, 4, 11, 3, 1, 1, "linen-1")
			b(1, 3, 1, 9, 1, 8, "cloth") b(0, 2, 2, 1, 2, 6, "cloth") b(0, 1, 3, 1, 1, 3, "cloth-1")
			b(2, 3, 1, 2, 1, 2, "accent") b(7, 3, 5, 3, 1, 3, "linen-1") b(1, 3, 6, 2, 1, 2, "cloth+2") b(0, 2, 5, 1, 2, 2, "accent")
			-- the hen
			b(4, 4, 3, 4, 2, 4, "white") b(4, 6, 6, 4, 1, 1, "white") b(5, 6, 7, 2, 2, 1, "white-1") b(3, 4, 4, 1, 1, 2, "white-1") b(8, 4, 4, 1, 1, 2, "white-1")
			b(5, 6, 2, 2, 3, 2, "white") v.dot(5, 9, 2, "red") b(6, 9, 2, 1, 1, 2, "red") b(5, 7, 1, 2, 1, 1, "orange") v.dot(6, 6, 1, "red") b(5, 8, 2, 1, 1, 1, "ink") b(6, 8, 2, 1, 1, 1, "ink")
		end,
	},
	CosyBed = { -- a thick duvet and a cat asleep on it
		Mount = "Floor", Size = { 12, 12, 14 }, Solid = { 0, 0, 0, 12, 5, 14 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 12, 4, 1, "wood") b(1, 4, 0, 10, 1, 1, "wood+1") b(0, 0, 13, 12, 9, 1, "wood") b(1, 9, 13, 10, 1, 1, "wood") b(3, 10, 13, 6, 1, 1, "wood") b(5, 11, 13, 2, 1, 1, "trim")
			v.front(3, 1, 0, { "h....h", ".h..h.", "..hh.." }, { h = "wood-2" }) b(0, 9, 13, 1, 1, 1, "trim") b(11, 9, 13, 1, 1, 1, "trim") b(0, 4, 0, 1, 1, 1, "trim") b(11, 4, 0, 1, 1, 1, "trim")
			b(0, 1, 1, 12, 2, 12, "wood-1") b(0, 3, 1, 12, 1, 12, "white")
			b(1, 4, 10, 4, 2, 3, "white") b(7, 4, 10, 4, 2, 3, "white") b(2, 6, 11, 3, 1, 2, "linen") b(7, 6, 11, 3, 1, 2, "linen")
			b(0, 4, 1, 12, 1, 8, "cloth") b(1, 5, 1, 10, 1, 7, "cloth") b(0, 2, 2, 1, 2, 7, "cloth") b(11, 2, 2, 1, 2, 7, "cloth") b(0, 4, 8, 12, 1, 1, "accent") b(0, 2, 8, 1, 2, 1, "accent") b(11, 2, 8, 1, 2, 1, "accent") b(1, 5, 8, 10, 1, 1, "accent")
			for _, x in ipairs({ 2, 9 }) do b(x, 5, 1, 1, 1, 7, "cloth+2") end b(0, 2, 5, 1, 2, 1, "cloth+2") b(11, 2, 5, 1, 2, 1, "cloth+2")
			-- the cat, rolled up
			b(4, 6, 2, 5, 2, 5, "orange") b(5, 8, 3, 4, 1, 3, "orange") b(3, 6, 1, 3, 3, 3, "orange") v.dot(3, 9, 2, "orange-1") v.dot(5, 9, 2, "orange-1")
			b(3, 7, 1, 1, 1, 1, "ink") b(5, 7, 1, 1, 1, 1, "ink") v.dot(4, 6, 1, "pink") b(6, 6, 1, 3, 1, 1, "orange-1") v.dot(9, 6, 1, "white") b(9, 6, 2, 1, 1, 2, "orange-1")
			b(6, 8, 3, 1, 1, 3, "orange-2") b(8, 7, 2, 1, 1, 5, "orange-2")
		end,
	},
	PosterBed = { -- a four-poster with somebody in it: a nightcap at one end, two bare feet at the other
		Mount = "Floor", Size = { 14, 20, 14 }, Solid = { 0, 0, 0, 14, 6, 14 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 17, 0, 14, 1, 14, "wood-1") b(1, 18, 1, 12, 1, 12, "cloth-1") b(4, 19, 4, 6, 1, 6, "cloth-1") b(1, 16, 1, 12, 1, 12, "cloth-2")
			for _, z in ipairs({ 0, 13 }) do v.front(0, 15, z, { "CCCCCCCCCCCCCC", ".TCCTCCCCTCCT." }, { C = "cloth", T = "trim" }) end
			for _, x in ipairs({ 0, 13 }) do v.side(x, 15, 0, { "CCCCCCCCCCCCCC", ".TCCTCCCCTCCT." }, { C = "cloth", T = "trim" }) end
			for _, x in ipairs({ 0, 13 }) do
				for _, z in ipairs({ 0, 13 }) do b(x, 0, z, 1, 19, 1, "wood") v.dot(x, 19, z, "trim") v.dot(x, 6, z, "trim") end
				b(x, 5, 10, 1, 10, 3, "cloth") b(x, 9, 10, 1, 1, 3, "trim") b(x, 6, 1, 1, 9, 2, "cloth") b(x, 9, 1, 1, 1, 2, "trim")
			end
			for _, x in ipairs({ 1, 11 }) do b(x, 9, 0, 2, 6, 1, "cloth") b(x, 9, 0, 2, 1, 1, "trim") end b(1, 6, 0, 1, 3, 1, "cloth") b(12, 6, 0, 1, 3, 1, "cloth")
			b(1, 1, 13, 12, 14, 1, "wood") b(3, 7, 13, 8, 6, 1, "cloth-1") v.front(5, 8, 13, { "T..T", "TTTT", "TTTT" }, { T = "trim" })
			b(1, 1, 1, 12, 3, 12, "wood-1") b(1, 0, 0, 12, 4, 1, "wood") b(1, 4, 0, 12, 1, 1, "trim") b(3, 1, 0, 3, 2, 1, "wood-1") b(8, 1, 0, 3, 2, 1, "wood-1")
			b(1, 4, 1, 12, 1, 12, "white") b(2, 5, 9, 10, 2, 4, "white")
			b(1, 5, 1, 12, 1, 8, "cloth+1") b(3, 6, 2, 8, 2, 7, "cloth+1") b(4, 8, 3, 6, 1, 5, "cloth+1") b(1, 5, 8, 12, 1, 1, "accent") b(3, 6, 8, 8, 2, 1, "accent") b(4, 8, 8, 6, 1, 1, "accent")
			for _, x in ipairs({ 4, 8 }) do b(x, 5, 1, 2, 3, 2, "skin") b(x, 8, 1, 2, 1, 1, "skin-1") b(x + 1 - x // 8, 8, 1, 1, 1, 1, "skin") end
			b(5, 7, 9, 4, 4, 4, "skin") b(6, 8, 8, 2, 2, 1, "pink") b(5, 9, 9, 1, 1, 1, "ink") b(8, 9, 9, 1, 1, 1, "ink") b(4, 7, 9, 6, 1, 1, "white") b(5, 11, 9, 4, 1, 4, "accent") b(6, 12, 10, 3, 1, 3, "accent") b(9, 10, 10, 1, 3, 2, "accent") v.dot(9, 9, 10, "white")
		end,
	},
	StarBed = { -- a moon for a headboard, a bed on light, a small galaxy turning over it
		Mount = "Floor", Size = { 14, 20, 14 }, Solid = { 0, 0, 0, 14, 5, 14 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(2, 0, 2, 10, 1, 10, "glow") b(1, 1, 0, 12, 1, 14, "wood") b(0, 2, 0, 14, 1, 14, "trim") b(0, 3, 0, 14, 1, 13, "white")
			v.ball(0, 3, 13, 14, 14, 1, "void") b(1, 3, 13, 12, 4, 1, "void")
			v.front(1, 5, 13, { "...MMMMM....", ".MMMMMMMM...", ".MMMM.......", "MMMM........", "MMM.........", "MMM.........", "MMMM........", ".MMMM....M..", ".MMMMMMMMM..", "...MMMMM...." }, { M = "star" })
			for _, p in ipairs({ { 8, 12 }, { 10, 9 }, { 7, 9 }, { 11, 12 } }) do v.dot(p[1], p[2], 13, "star") end
			b(1, 4, 9, 5, 2, 3, "white") b(8, 4, 9, 5, 2, 3, "white") b(2, 6, 10, 3, 1, 2, "accent+2") b(9, 6, 10, 3, 1, 2, "accent+2")
			b(0, 4, 0, 14, 1, 8, "void") b(0, 3, 0, 14, 1, 1, "void") b(0, 4, 8, 14, 1, 1, "glow") b(0, 3, 1, 1, 1, 7, "void") b(13, 3, 1, 1, 1, 7, "void")
			for _, p in ipairs({ { 1, 1 }, { 4, 3 }, { 7, 1 }, { 10, 5 }, { 12, 2 }, { 2, 6 }, { 6, 5 } }) do v.dot(p[1], 4, p[2], "star") end b(9, 4, 2, 2, 1, 2, "violet") b(3, 4, 4, 1, 1, 2, "violet")
			for _, x in ipairs({ 2, 6, 11 }) do v.dot(x, 3, 0, "star") end
			-- the galaxy: two arms round a bright middle
			v.plan(1, 17, 1, {
				".....gggg...", "...gg....g..", "..g.......g.", ".v...vv...g.", ".v..vssv..g.", ".v..vssv..g.", ".v...vv...g.", ".v.......g..", "..v....gg...", "...vvvv.....",
			}, { g = "glow", v = "violet", s = "star" })
			b(5, 16, 5, 3, 3, 2, "star") b(6, 16, 4, 1, 3, 4, "star") b(6, 19, 5, 1, 1, 2, "star")
			b(10, 11, 2, 3, 3, 3, "accent") b(9, 12, 1, 5, 1, 5, "trim") b(10, 12, 2, 3, 1, 3, "accent") b(1, 13, 3, 2, 2, 2, "sky") v.dot(2, 14, 3, "white") v.dot(4, 15, 9, "star") v.dot(12, 16, 8, "star") v.dot(3, 10, 5, "star") v.dot(8, 13, 7, "star")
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
