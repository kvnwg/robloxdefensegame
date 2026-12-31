-- Furniture that hangs from the ceiling of any room: chandeliers and stranger things. All of it is 6 cubes high, so people walk
-- under it, and the top two rows (its neck) use at most the 4 cubes in the middle of its depth: they go up between two beams.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	WheelChandelier = { -- a cartwheel that has gone up in the world
		Mount = "Ceiling", Size = { 11, 6, 11 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			v.plan(0, 0, 0, { "...wwwww...", ".ww..w..ww.", ".w...w...w.", "w....w....w", "w....w....w", "wwwwwdwwwww", "w....w....w", "w....w....w", ".w...w...w.", ".ww..w..ww.", "...wwwww..." }, { w = "wood", d = "wood-1" })
			b(5, 0, 5, 1, 6, 1, "iron") for i = 1, 3 do v.dot(1 + i, i, 5, "linen-2") v.dot(9 - i, i, 5, "linen-2") end for _, p in ipairs({ { 5, 0 }, { 5, 10 }, { 0, 5 }, { 10, 5 }, { 2, 1 }, { 8, 1 }, { 2, 9 }, { 8, 9 } }) do b(p[1], 1, p[2], 1, 1, 1, "white") v.dot(p[1], 2, p[2], "flame") end
		end,
	},
	GoldChandelier = {
		Mount = "Ceiling", Size = { 11, 6, 11 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(4, 0, 4, 3, 2, 3, "trim") b(5, 0, 5, 1, 6, 1, "trim-1") b(4, 4, 4, 3, 1, 3, "trim+1") b(0, 1, 5, 11, 1, 1, "trim") b(5, 1, 0, 1, 1, 11, "trim") b(2, 1, 2, 7, 1, 1, "trim+1") b(2, 1, 8, 7, 1, 1, "trim+1") b(2, 1, 2, 1, 1, 7, "trim+1") b(8, 1, 2, 1, 1, 7, "trim+1")
			for _, p in ipairs({ { 5, 0 }, { 5, 10 }, { 0, 5 }, { 10, 5 }, { 2, 2 }, { 8, 2 }, { 2, 8 }, { 8, 8 } }) do b(p[1], 2, p[2], 1, 1, 1, "white") v.dot(p[1], 3, p[2], "flame") v.dot(p[1], 0, p[2], "sky+1") end
		end,
	},
	LittleGalaxy = { -- turns once a year. Nobody has seen it move
		Mount = "Ceiling", Size = { 11, 6, 11 }, Hold = { 4, 4 }, Sway = true,
		Draw = function(v)
			v.plan(0, 1, 0, { ".....vv....", ".......v...", "...ggg..v..", "..g...g..v.", ".g..ssg..v.", "g..vsss.v..", "g..v.ss.v..", ".g..v..v...", "..g..vv....", "...gg......", "..........." }, { g = "glow", v = "violet", s = "star" })
			v.box(4, 0, 4, 2, 3, 2, "star") v.box(0, 1, 0, 2, 2, 2, "blue") v.dot(1, 2, 0, "green") v.dot(0, 1, 1, "green") v.box(8, 0, 8, 2, 2, 2, "accent") v.box(7, 0, 9, 4, 1, 1, "trim") v.cut(8, 0, 9, 2, 1, 1) v.box(8, 0, 9, 2, 1, 1, "accent")
			v.box(5, 4, 5, 1, 2, 1, "violet") v.dot(3, 3, 8, "star") v.dot(9, 2, 1, "star") v.dot(5, 3, 5, "star") v.dot(1, 0, 8, "star")
		end,
	},
	GrumpyCloud = { -- waters whatever stands under it, whether asked to or not
		Mount = "Ceiling", Size = { 9, 6, 6 }, Hold = { 5, 3 },
		Draw = function(v)
			local b = v.box
			b(1, 1, 0, 7, 3, 5, "white") b(0, 1, 1, 9, 2, 4, "white") b(2, 4, 1, 5, 1, 4, "white") b(3, 5, 1, 3, 1, 3, "white") b(1, 1, 1, 7, 1, 5, "grey+2") b(0, 1, 1, 9, 1, 4, "grey+2")
			v.front(1, 1, 0, { "i.....i", "wi...iw", "..iii.." }, { i = "ink", w = "white+1" })
			for _, p in ipairs({ { 1, 2 }, { 3, 1 }, { 5, 4 }, { 7, 3 }, { 2, 4 } }) do v.dot(p[1], 0, p[2], "water") end
			b(6, 0, 1, 2, 1, 1, "flame")
		end,
	},
	PaperDragon = { -- made in class. Everybody painted one piece
		Mount = "Ceiling", Size = { 15, 6, 4 }, Hold = { 13, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			for i, y in ipairs({ 2, 2, 3, 3, 2, 1, 1, 1, 2, 3, 3 }) do
				b(3 + i, y, 1, 1, 2, 2, (i - 1) // 2 % 2 == 0 and "red" or "orange") if i % 2 == 0 then v.dot(3 + i, y + 2, 1, "yellow") end
			end
			b(14, 5, 1, 1, 1, 1, "yellow") v.dot(13, 5, 1, "yellow") b(0, 1, 0, 4, 3, 3, "red") b(0, 4, 0, 4, 1, 3, "orange") b(0, 3, 0, 1, 1, 1, "white") b(3, 3, 0, 1, 1, 1, "white") v.dot(1, 3, 0, "ink") v.dot(2, 3, 0, "ink")
			b(0, 1, 0, 4, 1, 1, "white") v.dot(1, 1, 0, "red-2") v.dot(3, 1, 0, "red-2") b(1, 0, 0, 2, 1, 1, "yellow") b(0, 5, 1, 1, 1, 1, "yellow") b(3, 5, 1, 1, 1, 1, "yellow") b(2, 5, 2, 1, 1, 1, "paper") v.dot(8, 5, 2, "paper") v.dot(8, 4, 2, "paper") v.dot(8, 3, 2, "paper") b(13, 5, 2, 1, 1, 1, "paper")
		end,
	},
	UpsideTea = { -- tea is at four. Mind the ceiling
		Mount = "Ceiling", Size = { 9, 6, 9 }, Hold = { 3, 3 },
		Draw = function(v)
			local b = v.box
			b(3, 5, 3, 3, 1, 3, "wood") b(4, 4, 4, 1, 1, 1, "wood") b(1, 3, 0, 7, 1, 9, "cloth") b(0, 3, 1, 9, 1, 7, "cloth") b(2, 3, 2, 5, 1, 5, "accent")
			b(1, 0, 3, 3, 3, 3, "white") b(1, 1, 3, 3, 1, 3, "pink") b(2, 0, 4, 1, 1, 1, "trim") b(4, 1, 4, 1, 1, 1, "white") v.dot(0, 1, 4, "white") v.dot(0, 0, 4, "white")
			b(5, 1, 1, 2, 2, 2, "sky") v.dot(7, 2, 1, "sky") b(5, 1, 1, 2, 1, 2, "brown") b(5, 1, 5, 3, 2, 3, "tan+2") b(5, 0, 5, 3, 1, 3, "pink") b(6, 0, 6, 1, 1, 1, "red") v.dot(2, 2, 1, "trim") v.dot(3, 2, 1, "trim")
		end,
	},
	BoneChandelier = { -- volunteers only
		Mount = "Ceiling", Size = { 11, 6, 11 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(5, 2, 5, 1, 4, 1, "iron") b(1, 1, 5, 9, 1, 1, "bone") b(5, 1, 1, 1, 1, 9, "bone")
			for _, p in ipairs({ { 0, 4 }, { 8, 4 }, { 4, 0 }, { 4, 8 } }) do
				b(p[1], 0, p[2], 3, 3, 3, "bone") b(p[1] + 1, 3, p[2] + 1, 1, 1, 1, "flame") b(p[1], 0, p[2], 3, 1, 3, "bone-1")
			end
			b(4, 1, 0, 1, 1, 1, "ink") b(6, 1, 0, 1, 1, 1, "ink") b(0, 1, 4, 1, 1, 1, "ink") b(0, 1, 6, 1, 1, 1, "ink") b(8, 1, 4, 1, 1, 1, "ink") b(10, 1, 4, 1, 1, 1, "ink") b(4, 1, 8, 1, 1, 1, "ink") b(6, 1, 8, 1, 1, 1, "ink") b(4, 0, 4, 3, 1, 3, "bone-1")
		end,
	},
	ToyAirship = { -- the pilot is a mouse
		Mount = "Ceiling", Size = { 11, 6, 6 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(3, 5, 2, 1, 1, 1, "linen") b(6, 5, 2, 1, 1, 1, "linen") b(1, 3, 1, 8, 1, 4, "cloth") b(2, 2, 0, 6, 2, 5, "cloth") b(2, 4, 1, 6, 1, 3, "cloth") for _, x in ipairs({ 3, 6 }) do b(x, 2, 0, 1, 2, 5, "linen") b(x, 4, 1, 1, 1, 3, "linen") end b(0, 3, 2, 1, 1, 2, "trim") b(9, 2, 2, 2, 3, 1, "accent") b(9, 3, 0, 1, 1, 5, "accent")
			b(3, 0, 1, 5, 1, 3, "wood") b(3, 1, 1, 1, 1, 3, "wood-1") b(7, 1, 1, 1, 1, 3, "wood-1") b(8, 0, 2, 1, 2, 1, "trim") b(4, 1, 1, 2, 1, 2, "grey") v.dot(4, 1, 0, "pink") v.dot(4, 1, 1, "ink") v.dot(5, 1, 1, "grey") b(4, 0, 0, 1, 1, 1, "wood")
		end,
	},
	BeeHive = { -- honey, and what guards it
		Mount = "Ceiling", Size = { 9, 6, 9 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(4, 5, 4, 1, 1, 1, "wood-1") v.tube(3, 4, 3, 3, 1, 3, "straw", "y") v.tube(1, 2, 1, 7, 2, 7, "yellow-1", "y") v.tube(1, 3, 1, 7, 1, 7, "straw", "y") v.tube(2, 1, 2, 5, 1, 5, "straw", "y") v.tube(3, 0, 3, 3, 1, 3, "yellow-1", "y")
			b(3, 2, 1, 3, 2, 1, "ink") b(4, 0, 1, 1, 2, 1, "orange")
			for _, p in ipairs({ { 0, 1, 0 }, { 7, 2, 1 }, { 1, 0, 6 } }) do
				b(p[1], p[2], p[3], 2, 1, 1, "yellow") v.dot(p[1], p[2], p[3], "ink") v.dot(p[1] + 1, p[2] + 1, p[3], "white")
			end
		end,
	},
}
