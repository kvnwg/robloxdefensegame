-- Furniture that hangs from the ceiling of any room: chandeliers. They hang above people's heads: at most 4 cubes high.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	WheelChandelier = { -- a cartwheel that has gone up in the world
		Mount = "Ceiling", Size = { 11, 4, 11 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			v.plan(0, 0, 0, { "...wwwww...", ".ww..w..ww.", ".w...w...w.", "w....w....w", "w....w....w", "wwwwwdwwwww", "w....w....w", "w....w....w", ".w...w...w.", ".ww..w..ww.", "...wwwww..." }, { w = "wood", d = "wood-1" })
			b(5, 0, 5, 1, 4, 1, "iron") for _, p in ipairs({ { 5, 0 }, { 5, 10 }, { 0, 5 }, { 10, 5 }, { 2, 1 }, { 8, 1 }, { 2, 9 }, { 8, 9 } }) do b(p[1], 1, p[2], 1, 1, 1, "white") v.dot(p[1], 2, p[2], "flame") end
		end,
	},
	GoldChandelier = {
		Mount = "Ceiling", Size = { 11, 4, 11 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(4, 0, 4, 3, 2, 3, "trim") b(5, 0, 5, 1, 4, 1, "trim-1") b(0, 1, 5, 11, 1, 1, "trim") b(5, 1, 0, 1, 1, 11, "trim") b(2, 1, 2, 7, 1, 1, "trim+1") b(2, 1, 8, 7, 1, 1, "trim+1") b(2, 1, 2, 1, 1, 7, "trim+1") b(8, 1, 2, 1, 1, 7, "trim+1")
			for _, p in ipairs({ { 5, 0 }, { 5, 10 }, { 0, 5 }, { 10, 5 }, { 2, 2 }, { 8, 2 }, { 2, 8 }, { 8, 8 } }) do b(p[1], 2, p[2], 1, 1, 1, "white") v.dot(p[1], 3, p[2], "flame") v.dot(p[1], 0, p[2], "sky+1") end
		end,
	},
	LittleGalaxy = { -- turns once a year. Nobody has seen it move
		Mount = "Ceiling", Size = { 14, 4, 14 }, Hold = { 4, 4 }, Sway = true,
		Draw = function(v)
			v.plan(0, 1, 0, {
				".....ggg......", "...gg...v.....", "..g...vvv.....", ".g...v.....g..", ".g..v...v...g.", "g..v..sss.v..g", "g..v.ssssv.v.g", "g.v.vssss.v..g", "g..v.sss..v..g", ".g...v...v..g.", "..g.....v...g.", ".....vvv...g..", ".....v...gg...", "......ggg.....",
			}, { g = "glow", v = "violet", s = "star" })
			v.box(6, 2, 6, 2, 1, 2, "star") v.box(6, 0, 6, 2, 1, 2, "star") v.box(2, 0, 9, 2, 2, 2, "blue") v.dot(2, 1, 9, "green") v.box(10, 0, 3, 2, 2, 2, "accent") v.dot(9, 0, 4, "trim") v.dot(12, 0, 3, "trim") v.dot(4, 3, 2, "star") v.dot(11, 3, 10, "star") v.dot(1, 2, 3, "star")
		end,
	},
}
