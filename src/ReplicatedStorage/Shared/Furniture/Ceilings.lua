-- Furniture that hangs from the ceiling of any room: chandeliers and stranger things. All of it is at most 8 cubes high, so people walk
-- under it, and the top two rows (its neck) use at most the 4 cubes in the middle of its depth: they go up between two beams.
-- How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	WheelChandelier = { -- a cartwheel that has gone up in the world
		Mount = "Ceiling", Size = { 15, 8, 15 }, Hold = { 3, 3 }, Sway = true,
		Draw = function(v)
			local b = v.box
			v.tube(0, 1, 0, 15, 1, 15, "wood", "y") v.tube(2, 1, 2, 11, 1, 11, nil, "y") b(1, 1, 7, 13, 1, 1, "wood+1") b(7, 1, 1, 1, 1, 13, "wood+1") v.tube(5, 1, 5, 5, 1, 5, "wood-1", "y") b(6, 0, 6, 3, 1, 3, "wood-1")
			b(7, 2, 7, 1, 6, 1, "iron") b(6, 7, 6, 3, 1, 3, "iron-1") for i = 1, 4 do v.dot(2 + i, 1 + i, 7, "linen-2") v.dot(12 - i, 1 + i, 7, "linen-2") end
			for _, p in ipairs({ { 7, 0 }, { 7, 14 }, { 0, 7 }, { 14, 7 }, { 2, 2 }, { 12, 2 }, { 2, 12 }, { 12, 12 } }) do b(p[1], 2, p[2], 1, 2, 1, "white") v.dot(p[1], 4, p[2], "flame") end v.dot(4, 0, 2, "white") v.dot(10, 0, 12, "white")
		end,
	},
	GoldChandelier = {
		Mount = "Ceiling", Size = { 17, 8, 17 }, Hold = { 3, 3 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(8, 1, 8, 1, 7, 1, "trim-1") b(7, 7, 7, 3, 1, 3, "trim") b(7, 1, 7, 3, 2, 3, "trim") b(6, 5, 6, 5, 1, 5, "trim") b(8, 0, 8, 1, 1, 1, "sky+1")
			b(1, 2, 8, 15, 1, 1, "trim") b(8, 2, 1, 1, 1, 15, "trim") v.tube(2, 2, 2, 13, 1, 13, "trim+1", "y") v.tube(3, 2, 3, 11, 1, 11, nil, "y") b(2, 2, 8, 13, 1, 1, "trim") b(8, 2, 2, 1, 1, 13, "trim") b(7, 1, 7, 3, 2, 3, "trim")
			for _, p in ipairs({ { 8, 0 }, { 8, 16 }, { 0, 8 }, { 16, 8 }, { 3, 3 }, { 13, 3 }, { 3, 13 }, { 13, 13 } }) do b(p[1], 2, p[2], 1, 1, 1, "trim") b(p[1], 3, p[2], 1, 2, 1, "white") v.dot(p[1], 5, p[2], "flame") v.dot(p[1], 1, p[2], "sky+1") end
			for _, p in ipairs({ { 6, 6 }, { 10, 6 }, { 6, 10 }, { 10, 10 } }) do v.dot(p[1], 6, p[2], "flame") v.dot(p[1], 4, p[2], "sky+1") end
		end,
	},
	LittleGalaxy = { -- turns once a year. Nobody has seen it move
		Mount = "Ceiling", Size = { 17, 8, 17 }, Hold = { 4, 4 }, Sway = true,
		Draw = function(v)
			v.plan(0, 2, 0, { ".................", ".................", ".................", ".....gggg.....vv.", "...gggggggg...vv.", "..ggg....gg...vv.", ".ggg......g....v.", ".gg.......g....v.", ".gg...vv.gg...vv.", ".g....v.......vv.", ".g....v......vvv.", ".gg...vv....vvv..", ".gg...vvvvvvvv...", ".gg.....vvvv.....", ".................", ".................", "................." }, { g = "glow", v = "violet", s = "star" })
			v.box(6, 1, 7, 5, 3, 3, "star") v.box(7, 1, 6, 3, 3, 5, "star") v.box(7, 0, 7, 3, 5, 3, "star") v.box(8, 5, 8, 1, 3, 1, "violet") v.dot(8, 7, 7, "violet") v.dot(7, 7, 8, "violet")
			v.box(1, 1, 2, 3, 3, 3, "blue") v.box(1, 2, 2, 2, 1, 1, "green") v.dot(3, 3, 3, "white") v.box(13, 0, 12, 3, 3, 3, "accent") v.box(12, 1, 11, 5, 1, 5, "trim") v.box(13, 1, 12, 3, 1, 3, "accent") v.box(12, 2, 3, 2, 2, 2, "red")
			v.dot(4, 0, 13, "star") v.dot(15, 3, 6, "star") v.dot(3, 4, 9, "star") v.dot(10, 5, 3, "star") v.dot(6, 0, 1, "star")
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
		Mount = "Ceiling", Size = { 15, 8, 15 }, Hold = { 3, 3 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(7, 2, 7, 1, 6, 1, "iron") b(6, 7, 6, 3, 1, 3, "iron-1") b(2, 2, 7, 11, 1, 1, "bone") b(7, 2, 2, 1, 1, 11, "bone") b(6, 1, 6, 3, 2, 3, "bone-1") for _, x in ipairs({ 5, 9 }) do b(x, 1, 7, 1, 3, 1, "bone-1") b(7, 1, x, 1, 3, 1, "bone-1") end
			for _, p in ipairs({ { 0, 6 }, { 11, 6 }, { 6, 0 }, { 6, 11 } }) do
				b(p[1], 1, p[2], 4 - p[2] // 7, 3, 4 - p[1] // 7, "bone") b(p[1] + 1, 0, p[2] + 1, 2, 1, 1, "bone-1") b(p[1] + 1, 4, p[2] + 1, 1, 1, 1, "white") v.dot(p[1] + 1, 5, p[2] + 1, "flame")
			end
			b(6, 2, 0, 1, 1, 1, "ink") b(8, 2, 0, 1, 1, 1, "ink") b(0, 2, 6, 1, 1, 1, "ink") b(0, 2, 8, 1, 1, 1, "ink") b(14, 2, 6, 1, 1, 1, "ink") b(14, 2, 8, 1, 1, 1, "ink") b(6, 2, 14, 1, 1, 1, "ink") b(8, 2, 14, 1, 1, 1, "ink") b(12, 2, 6, 1, 1, 1, "ink") b(3, 2, 6, 1, 1, 1, "ink")
		end,
	},
	ToyAirship = {
		Mount = "Ceiling", Size = { 18, 8, 8 }, Sway = true, Hold = { 8, 1 },
		Draw = function(v)
			local b = v.box
			v.tube(0, 2, 1, 16, 5, 6, "cloth", "x") v.cut(0, 2, 1, 1, 1, 6) v.cut(0, 6, 1, 1, 1, 6) v.cut(15, 2, 1, 1, 1, 6) for _, x in ipairs({ 3, 7, 11 }) do v.tube(x, 2, 1, 2, 5, 6, "linen", "x") end b(14, 6, 3, 3, 1, 2, "accent") b(15, 3, 0, 2, 1, 8, "accent") b(16, 3, 3, 2, 3, 2, "accent")
			b(5, 0, 3, 7, 2, 2, "wood") b(5, 1, 3, 7, 1, 2, "wood+1") b(12, 0, 3, 1, 1, 2, "trim") b(13, 0, 2, 1, 1, 4, "wood-2") for _, x in ipairs({ 6, 8, 10 }) do v.dot(x, 1, 3, "sky") end b(4, 7, 3, 1, 1, 1, "linen-2") b(11, 7, 3, 1, 1, 1, "linen-2") v.dot(0, 4, 3, "trim") v.dot(0, 4, 4, "trim") b(5, 1, 2, 1, 1, 1, "grey") -- (the pilot is a mouse)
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
	StuffedCroc = { -- not stuffed. Patient
		Mount = "Ceiling", Size = { 24, 7, 7 }, Hold = { 12, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(8, 1, 1, 9, 3, 5, "green") b(8, 1, 1, 9, 1, 5, "green+3") b(17, 2, 2, 4, 2, 3, "green") b(21, 3, 3, 3, 1, 1, "green") b(17, 2, 2, 4, 1, 3, "green+3") for x = 9, 19, 2 do b(x, 4, 3, 1, 1, 1, "green-2") end
			b(4, 1, 1, 4, 3, 5, "green") b(0, 2, 1, 5, 1, 5, "green") b(0, 0, 1, 4, 1, 5, "green") b(0, 1, 2, 4, 1, 3, "red-2") for _, x in ipairs({ 0, 2 }) do v.dot(x, 1, 1, "white") v.dot(x, 1, 5, "white") end v.dot(4, 1, 1, "green") b(4, 4, 1, 2, 1, 2, "green") b(4, 4, 4, 2, 1, 2, "green") v.dot(4, 4, 1, "yellow") v.dot(4, 4, 5, "yellow") v.dot(0, 3, 2, "green") v.dot(0, 3, 4, "green")
			for _, x in ipairs({ 9, 15 }) do b(x, 0, 0, 2, 2, 1, "green-1") b(x, 0, 6, 2, 2, 1, "green-1") end
			for _, x in ipairs({ 6, 17 }) do b(x, 4, 3, 1, 3, 1, "linen-2") b(x, 0 + x // 17, 1 + x // 17, 1, 4 - x // 17, 5 - x // 17 * 2, "linen-1") end
		end,
	},
}
