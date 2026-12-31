-- Furniture: the war room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	MapTable = { -- our castle, their camp, and where the cook lost his keys
		Mount = "Floor", Size = { 18, 13, 14 }, Solid = { 0, 0, 0, 18, 7, 14 }, Island = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 2, 13 }) do b(x, 0, 3, 3, 4, 8, "wood-1") b(x, 0, 2, 3, 1, 10, "wood-2") end b(5, 1, 6, 8, 1, 2, "wood-1") b(1, 4, 1, 16, 1, 12, "wood") b(0, 5, 0, 18, 1, 14, "wood+1") for _, x in ipairs({ 3, 8, 13 }) do b(x, 4, 0, 2, 1, 1, "wood-1") end v.dot(3, 4, 0, "trim") v.dot(8, 4, 0, "trim") v.dot(13, 4, 0, "trim")
			v.plan(1, 5, 1, {
				"pppppppppppppppp", "pgggggggwwggpppp", "pggGGgggwwwggggp", "pgGGGGgggwwggggp", "pggGGgggggwwgggp", "pgggrrrrrrrrgggp", "pgggrggggggwwggp", "pggrrggpppggwwwp", "pgrrgggpkpgggwwp", "pggggggpppggggwp", "pppgggggggggpppp", "pppppppppppppppp",
			}, { p = "paper", g = "green", G = "leaf", w = "water", r = "tan", k = "red" })
			b(2, 6, 8, 5, 1, 3, "leaf") b(3, 7, 8, 3, 1, 2, "leaf-1") b(4, 8, 9, 1, 1, 1, "white") -- hills
			-- the castle, with a mouse for a general
			b(3, 6, 2, 4, 2, 3, "stone+1") for _, x in ipairs({ 3, 6 }) do b(x, 8, 2, 1, 2, 1, "stone+1") b(x, 8, 4, 1, 1, 1, "stone+1") v.dot(x, 10, 2, "blue") end b(4, 6, 2, 2, 1, 1, "wood-1") b(4, 8, 3, 2, 2, 2, "grey") b(4, 10, 3, 1, 1, 1, "grey") b(5, 10, 4, 1, 1, 1, "grey") b(4, 9, 2, 1, 1, 1, "ink") b(5, 9, 2, 1, 1, 1, "pink")
			-- their camp, our soldiers
			for i, p in ipairs({ { 12, 9 }, { 14, 7 }, { 11, 6 }, { 14, 10 } }) do b(p[1], 6, p[2], 1, 1, 1, "soot") b(p[1], 7, p[2], 1, i % 2 + 1, 1, "red") end b(12, 6, 10, 2, 2, 2, "red-1") b(12, 8, 10, 1, 1, 2, "red-1") b(15, 6, 8, 1, 6, 1, "wood-1") b(13, 10, 8, 2, 2, 1, "red") v.dot(15, 12, 8, "trim")
			for _, p in ipairs({ { 8, 2 }, { 9, 4 }, { 10, 1 }, { 8, 5 } }) do b(p[1], 6, p[2], 1, 1, 1, "blue") b(p[1], 7, p[2], 1, 1, 1, "skin") end b(10, 6, 3, 1, 2, 2, "blue") b(10, 8, 3, 1, 1, 1, "blue")
			b(0, 6, 11, 2, 1, 2, "trim") b(0, 7, 11, 1, 3, 1, "white") v.dot(0, 10, 11, "flame") b(15, 6, 1, 2, 1, 3, "paper") b(16, 7, 1, 1, 1, 1, "red") b(0, 6, 1, 1, 2, 1, "steel") b(0, 6, 5, 2, 1, 1, "gold") b(8, 6, 12, 3, 1, 1, "wood+3") b(13, 6, 3, 1, 2, 1, "accent") b(6, 2, 1, 4, 1, 3, "wood") v.legs(6, 1, 4, 3, 2, "wood-2") b(7, 3, 2, 2, 1, 1, "cloth")
		end,
	},
	SheepCatapult = { -- morale is mixed
		Mount = "Floor", Size = { 8, 13, 8 }, Solid = { 0, 0, 0, 8, 6, 8 },
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 6 }) do b(x, 0, 0, 2, 2, 2, "wood-1") b(x, 0, 6, 2, 2, 2, "wood-1") b(x, 2, 0, 1, 1, 8, "wood") b(x + 1, 2, 0, 1, 1, 8, "wood") b(x, 3, 2, 2, 4, 1, "wood") v.dot(x == 0 and 0 or 7, 1, 0, "trim") v.dot(x == 0 and 0 or 7, 1, 7, "trim") end
			b(2, 2, 0, 4, 1, 1, "wood") b(2, 2, 7, 4, 1, 1, "wood") b(0, 7, 2, 8, 1, 1, "trim") b(3, 3, 1, 2, 1, 2, "wood+1") b(3, 4, 2, 2, 1, 2, "wood+1") b(3, 5, 4, 2, 1, 2, "wood+1") b(2, 6, 4, 4, 1, 4, "wood-1")
			b(2, 7, 4, 4, 3, 4, "white") b(2, 10, 5, 4, 1, 2, "white-1") b(3, 8, 3, 2, 2, 1, "soot") v.dot(3, 9, 3, "white") v.dot(4, 9, 3, "white") b(3, 10, 4, 2, 1, 1, "white") b(2, 9, 3, 1, 1, 1, "soot") b(5, 9, 3, 1, 1, 1, "soot") b(3, 11, 4, 2, 1, 2, "iron") b(2, 10, 4, 4, 1, 3, "white-1") b(3, 11, 4, 2, 2, 2, "iron") b(2, 11, 4, 4, 1, 3, "iron")
		end,
	},
	Spyglass = { -- pointed at the neighbours
		Mount = "Floor", Size = { 7, 16, 8 }, Solid = { 1, 0, 1, 5, 9, 6 },
		Draw = function(v)
			local b = v.box
			b(3, 6, 3, 1, 3, 1, "trim") b(2, 6, 3, 3, 1, 1, "wood-1")
			for i, y in ipairs({ 5, 4, 2, 1, 0 }) do local k = ({ 0, 1, 1, 2, 2 })[i] b(2 - k + (i > 2 and 0 or 0), y, 4, 1, 2, 1, "wood") b(4 + k, y, 4, 1, 2, 1, "wood") b(3, y, 3 - k, 1, 2, 1, "wood") end
			b(3, 9, 0, 1, 1, 1, "ink") b(2, 9, 1, 2, 2, 1, "trim") b(2, 9, 1, 3, 2, 2, "cloth") b(2, 9, 1, 3, 2, 1, "trim") b(2, 10, 3, 3, 3, 1, "cloth") b(1, 11, 4, 5, 3, 1, "trim") b(1, 11, 5, 5, 4, 2, "cloth+1") b(1, 12, 7, 5, 4, 1, "trim") b(2, 13, 7, 3, 2, 1, "sky")
			b(3, 9, 0, 1, 1, 1, "ink")
		end,
	},
	PlanBoard = { -- it all leads back to the slime
		Mount = "Wall", Size = { 7, 11, 2 },
		Draw = function(v)
			v.box(0, 0, 1, 7, 11, 1, "wood-1") v.box(1, 1, 1, 5, 9, 1, "tan")
			v.front(0, 0, 0, { ".......", ".ppp...", ".pbprr.", ".ppp.r.", "...rppp", "...rpop", ".rrrppp", ".r.....", "pppprr.", "pgsgp..", "ppppp.." }, { p = "paper", g = "slime", s = "ink", b = "blue", o = "orange", r = "red" })
		end,
	},
	TinArmy = { -- four rows in step and one who has seen the biscuits
		Mount = "Floor", Size = { 9, 13, 5 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 9, 12, 5, "wood") b(1, 1, 0, 7, 4, 3, "wood-3") b(1, 6, 0, 7, 5, 3, "wood-3") b(0, 12, 0, 9, 1, 5, "wood-1") v.cut(1, 1, 0, 7, 4, 2) v.cut(1, 6, 0, 7, 5, 2)
			for _, x in ipairs({ 1, 3, 5, 7 }) do b(x, 1, 1, 1, 1, 1, "ink") b(x, 2, 1, 1, 1, 1, "blue") b(x, 3, 1, 1, 1, 1, "skin") b(x, 4, 1, 1, 1, 1, "ink") b(x, 6, 1, 1, 1, 1, "ink") b(x, 7, 1, 1, 1, 1, "red") b(x, 8, 1, 1, 1, 1, "skin") b(x, 9, 1, 1, 1, 1, "ink") end
			b(5, 7, 0, 1, 1, 1, "tan+1") b(2, 13, 1, 1, 1, 1, "red")
			v.outside = 0
		end,
	},
	FlagBucket = { -- all the battles we won, and one tablecloth
		Mount = "Floor", Size = { 6, 18, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 0, 4, 5, 4, "wood") b(1, 1, 0, 4, 1, 4, "trim") b(1, 4, 0, 4, 1, 4, "trim") b(2, 4, 1, 2, 1, 2, "ink")
			b(1, 5, 3, 1, 12, 1, "wood+2") v.dot(1, 17, 3, "trim") b(2, 12, 3, 4, 4, 1, "red") v.front(2, 12, 3, { "....", ".yy.", ".yy.", "...." }, { y = "yellow" }) v.cut(5, 13, 3, 1, 2, 1)
			b(4, 5, 2, 1, 7, 1, "wood+2") b(4, 11, 2, 1, 1, 1, "wood+2") b(0, 8, 1, 3, 3, 1, "blue") v.dot(1, 9, 1, "white") b(3, 5, 1, 1, 7, 1, "wood+2") v.dot(3, 12, 1, "trim")
			v.front(3, 6, 0, { "wpw", "pwp", "wpw", "p.p" }, { w = "white", p = "pink" })
		end,
	},
}
