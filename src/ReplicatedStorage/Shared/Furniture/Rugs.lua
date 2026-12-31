-- Rugs: one flat layer (Data.CastleFurniture.RugStep high), written as seen from above, the top row at the back.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, 1, deep).
return {
	WovenRug = {
		Mount = "Floor", Flat = true, Size = { 12, 1, 9 },
		Draw = function(v)
			v.plan(0, 0, 0, { "l.l.l.l.l.l.", "CCCCCCCCCCCC", "CAAAAAAAAAAC", "CAACAAAACAAC", "CACTCAACTCAC", "CAACAAAACAAC", "CAAAAAAAAAAC", "CCCCCCCCCCCC", ".l.l.l.l.l.l" }, { C = "cloth", A = "accent", T = "trim", l = "linen" })
		end,
	},
	RoundRug = {
		Mount = "Floor", Flat = true, Size = { 12, 1, 12 },
		Draw = function(v)
			v.tube(0, 0, 0, 12, 1, 12, "cloth-1", "y") v.tube(1, 0, 1, 10, 1, 10, "cloth", "y") v.tube(2, 0, 2, 8, 1, 8, "linen", "y") v.tube(3, 0, 3, 6, 1, 6, "cloth+1", "y") v.tube(4, 0, 4, 4, 1, 4, "accent", "y")
		end,
	},
	RoyalCarpet = {
		Mount = "Floor", Flat = true, Size = { 8, 1, 14 },
		Draw = function(v)
			v.box(0, 0, 0, 8, 1, 14, "trim") v.box(1, 0, 0, 6, 1, 14, "cloth") for z = 1, 12, 4 do v.box(3, 0, z, 2, 1, 2, "trim+1") v.dot(2, 0, z + 2, "cloth-1") v.dot(5, 0, z + 2, "cloth-1") end
		end,
	},
	BearRug = { -- was told to lie down for a minute
		Mount = "Floor", Flat = true, Size = { 13, 1, 12 },
		Draw = function(v)
			v.plan(0, 0, 0, { "bb.........bb", "bbb..bbb..bbb", ".bbbbbbbbbbb.", "..bbbbbbbbb..", "..bbtttttbb..", "..bbtttttbb..", "..bbtttttbb..", ".bbbbbbbbbbb.", "bbbb.bbb.bbbb", "bb.bbbbbbb.bb", "...bwibiwb...", "....bkkkb...." }, { b = "brown", t = "brown+1", w = "white", i = "ink", k = "tan" })
		end,
	},
	RuneCircle = { -- don't stand in the middle on a Thursday
		Mount = "Floor", Flat = true, Size = { 13, 1, 13 },
		Draw = function(v)
			v.tube(0, 0, 0, 13, 1, 13, "void", "y")
			v.plan(1, 0, 1, { "...ggggg...", "..g.....g..", ".g.......g.", "g....w....g", "g...www...g", "g..wwgww..g", "g...www...g", "g....w....g", ".g.......g.", "..g.....g..", "...ggggg..." }, { g = "glow", w = "violet" })
			for _, p in ipairs({ { 6, 2 }, { 6, 10 }, { 2, 6 }, { 10, 6 } }) do v.dot(p[1], 0, p[2], "glow") end
		end,
	},
	StarRug = {
		Mount = "Floor", Flat = true, Size = { 13, 1, 13 },
		Draw = function(v)
			v.plan(0, 0, 0, { "......y......", ".....yyy.....", ".....yyy.....", "yyyyyyyyyyyyy", ".yywyyyyywyy.", "..yyyyyyyyy..", "...ywyyywy...", "...yywwwyy...", "..yyyyyyyyy..", "..yyyy.yyyy..", ".yyy.....yyy.", ".y.........y." }, { y = "yellow", w = "ink" })
		end,
	},
	BathMat = {
		Mount = "Floor", Flat = true, Size = { 10, 1, 7 },
		Draw = function(v)
			v.box(0, 0, 0, 10, 1, 7, "cloth+1") v.box(1, 0, 1, 8, 1, 5, "white") v.front(0, 0, 0, {}, {}) v.plan(2, 0, 2, { "yy.oo.", "yyyy..", ".yy..." }, { y = "yellow", o = "orange" })
		end,
	},
}
