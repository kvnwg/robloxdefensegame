-- Rugs: one flat layer (Data.CastleFurniture.RugStep high), written as seen from above, the top row at the back.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, 1, deep).
return {
	WovenRug = {
		Mount = "Floor", Flat = true, Size = { 20, 1, 14 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 0, 18, 1, 14, "cloth") b(2, 0, 1, 16, 1, 12, "accent") b(3, 0, 2, 14, 1, 10, "cloth") for z = 1, 12, 2 do v.dot(0, 0, z, "linen") v.dot(19, 0, z, "linen") end
			for _, x in ipairs({ 6, 13 }) do b(x - 2, 0, 6, 5, 1, 2, "trim") b(x - 1, 0, 5, 3, 1, 4, "trim") b(x, 0, 4, 1, 1, 6, "trim") b(x, 0, 6, 1, 1, 2, "accent") end b(9, 0, 3, 2, 1, 1, "accent") b(9, 0, 10, 2, 1, 1, "accent")
		end,
	},
	RoundRug = {
		Mount = "Floor", Flat = true, Size = { 20, 1, 20 },
		Draw = function(v)
			v.tube(0, 0, 0, 20, 1, 20, "cloth-1", "y") v.tube(1, 0, 1, 18, 1, 18, "cloth", "y") v.tube(4, 0, 4, 12, 1, 12, "linen", "y") v.tube(5, 0, 5, 10, 1, 10, "cloth+1", "y") v.box(8, 0, 8, 4, 1, 4, "accent")
		end,
	},
	RoyalCarpet = { -- from the door to the throne
		Mount = "Floor", Flat = true, Run = true, Size = { 10, 1, 28 },
		Draw = function(v)
			v.box(0, 0, 0, 10, 1, 28, "trim") v.box(1, 0, 0, 8, 1, 28, "cloth") for z = 2, 23, 7 do v.box(4, 0, z, 2, 1, 4, "trim+1") v.box(3, 0, z + 1, 4, 1, 2, "trim+1") v.box(4, 0, z + 1, 2, 1, 2, "cloth-1") end for z = 0, 27, 3 do v.dot(1, 0, z, "cloth-1") v.dot(8, 0, z, "cloth-1") end
		end,
	},
	BearRug = { -- was told to lie down for a minute
		Mount = "Floor", Flat = true, Size = { 20, 1, 19 },
		Draw = function(v)
			v.plan(0, 0, 0, {
				"bbbb............bbbb", "bbbbb....bb....bbbbb", ".bbbbbbbbbbbbbbbbbb.", "..bbbbbbbbbbbbbbbb..", "...bbbbbbbbbbbbbb...", "...bbbttttttttbbb...", "...bbbttttttttbbb...", "...bbbttttttttbbb...", "...bbbttttttttbbb...", "..bbbbttttttttbbbb..",
				".bbbbbbbbbbbbbbbbbb.", "bbbbbbbbbbbbbbbbbbbb", "bbbbb.bbbbbbbb.bbbbb", "bbb..bbbbbbbbbb..bbb", ".....bbbiibbiibb.....", "......bbbbbbbb......", "......bbppppbb......", ".......bkppkb.......", "........bbbb........",
			}, { b = "white", t = "white-1", i = "ink", k = "white-1", p = "pink" })
		end,
	},
	RuneCircle = { -- don't stand in the middle on a Thursday
		Mount = "Floor", Flat = true, Size = { 19, 1, 19 },
		Draw = function(v)
			local b = v.box
			v.tube(0, 0, 0, 19, 1, 19, "void", "y")
			for _, k in ipairs({ 1, 17 }) do b(6, 0, k, 7, 1, 1, "glow") b(k, 0, 6, 1, 1, 7, "glow") end for _, p in ipairs({ { 4, 2 }, { 13, 2 }, { 4, 16 }, { 13, 16 } }) do b(p[1], 0, p[2], 2, 1, 1, "glow") b(p[2], 0, p[1], 1, 1, 2, "glow") end
			for _, x in ipairs({ 3, 15 }) do for _, z in ipairs({ 3, 15 }) do v.dot(x, 0, z, "glow") end end
			b(9, 0, 3, 1, 1, 13, "violet") b(3, 0, 9, 13, 1, 1, "violet") b(7, 0, 7, 5, 1, 5, "violet") b(8, 0, 8, 3, 1, 3, "void") v.dot(9, 0, 9, "glow") for _, p in ipairs({ { 5, 5 }, { 12, 5 }, { 5, 12 }, { 12, 12 } }) do b(p[1], 0, p[2], 2, 1, 2, "violet") end
		end,
	},
	StarRug = {
		Mount = "Floor", Flat = true, Size = { 20, 1, 19 },
		Draw = function(v)
			v.plan(0, 0, 0, {
				".........yy.........", ".........yy.........", "........yyyy........", "........yyyy........", ".......yyyyyy.......", "yyyyyyyyyyyyyyyyyyyy", ".yyyyyyyyyyyyyyyyyy.", "...yyyyiiyyiiyyyy...", "....yyyiiyyiiyyy....", ".....yyyyyyyyyy.....",
				".....ypyyyyyypy.....", ".....yyyiiiiyyy.....", "....yyyyyyyyyyyy....", "....yyyyyyyyyyyy....", "...yyyyyy..yyyyyy...", "...yyyy......yyyy...", "..yyyy........yyyy..", "..yy............yy..", ".y................y.",
			}, { y = "yellow", i = "ink", p = "orange" })
		end,
	},
	BathMat = {
		Mount = "Floor", Flat = true, Size = { 16, 1, 10 },
		Draw = function(v)
			v.box(0, 0, 0, 16, 1, 10, "cloth+1") v.box(1, 0, 1, 14, 1, 8, "white") v.plan(4, 0, 2, { ".yyy....", ".yiyoo..", ".yyy...y", "yyyyyyyy", "yyyyyyy.", ".yyyyy.." }, { y = "yellow", o = "orange", i = "ink" })
		end,
	},
	CheckRug = {
		Mount = "Floor", Flat = true, Size = { 22, 1, 18 },
		Draw = function(v)
			v.box(0, 0, 0, 22, 1, 18, "trim")
			for i = 0, 4 do
				for j = 0, 3 do v.box(1 + i * 4, 0, 1 + j * 4, 4, 1, 4, (i + j) % 2 == 0 and "cloth" or "linen") end
			end
		end,
	},
	EggRug = { -- sunny side up
		Mount = "Floor", Flat = true, Size = { 20, 1, 17 },
		Draw = function(v)
			v.tube(0, 0, 2, 15, 1, 13, "white", "y") v.tube(6, 0, 0, 14, 1, 12, "white", "y") v.tube(6, 0, 7, 11, 1, 10, "white", "y") v.tube(5, 0, 4, 9, 1, 9, "yellow", "y") v.box(7, 0, 9, 2, 1, 2, "yellow+3") v.box(9, 0, 10, 1, 1, 1, "yellow+3")
		end,
	},
	TreasureRug = { -- X marks the draught
		Mount = "Floor", Flat = true, Size = { 22, 1, 16 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 22, 1, 16, "tan+2") b(0, 0, 0, 22, 1, 1, "tan") b(0, 0, 15, 22, 1, 1, "tan") b(0, 0, 0, 1, 1, 16, "tan") b(21, 0, 0, 1, 1, 16, "tan") v.cut(0, 0, 0, 2, 1, 1) v.cut(20, 0, 15, 2, 1, 1) v.cut(21, 0, 6, 1, 1, 1)
			b(1, 0, 9, 6, 1, 6, "blue") b(1, 0, 8, 3, 1, 1, "blue") b(7, 0, 12, 2, 1, 3, "blue") b(3, 0, 11, 2, 1, 1, "white") b(3, 0, 12, 1, 1, 1, "white") b(12, 0, 10, 5, 1, 3, "leaf") b(13, 0, 13, 3, 1, 1, "leaf") b(4, 0, 2, 4, 1, 3, "leaf")
			for _, p in ipairs({ { 9, 4 }, { 11, 4 }, { 12, 6 }, { 11, 8 }, { 13, 8 }, { 15, 7 }, { 8, 6 } }) do v.dot(p[1], 0, p[2], "soil") end
			for i = 0, 4 do b(15 + i, 0, 1 + i, 1, 1, 1, "red") b(19 - i, 0, 1 + i, 1, 1, 1, "red") b(15 + i, 0, 2 + i, 1, 1, 1, "red") b(19 - i, 0, 2 + i, 1, 1, 1, "red") end
		end,
	},
}
