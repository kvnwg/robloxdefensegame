-- Furniture: the war room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	MapTable = { -- our castle, their camp, and where the cook lost his keys
		Mount = "Floor", Size = { 14, 11, 8 }, Solid = { 0, 0, 0, 14, 6, 8 }, Spot = "Middle", Island = true,
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 2, 4, 6, "wood-1") b(11, 0, 1, 2, 4, 6, "wood-1") b(3, 1, 3, 8, 1, 2, "wood-1") b(0, 4, 0, 14, 1, 8, "wood") b(0, 5, 0, 14, 1, 8, "wood+1") b(3, 4, 0, 1, 1, 1, "trim") b(10, 4, 0, 1, 1, 1, "trim")
			v.plan(1, 5, 1, { "pppppppppppp", "pggggwwwgggp", "pgggGGwwwggp", "pggrrggwwggp", "pgggrrrrrrgp", "pppppppppppp" }, { p = "paper", g = "green", G = "leaf", w = "water", r = "tan" })
			b(2, 6, 4, 2, 2, 2, "stone+1") v.dot(2, 8, 4, "stone+1") v.dot(3, 8, 5, "stone+1") b(3, 8, 4, 1, 2, 1, "wood-1") v.dot(4, 9, 4, "blue") v.cut(4, 9, 4, 1, 1, 1) b(3, 9, 4, 2, 1, 1, "blue")
			for _, p in ipairs({ { 10, 5 }, { 9, 2 }, { 12, 3 } }) do b(p[1], 6, p[2], 1, 1, 1, "soot") b(p[1], 7, p[2], 1, 1, 1, "red") end b(10, 6, 5, 1, 3, 1, "wood-1") b(11, 8, 5, 1, 1, 1, "red")
			b(6, 6, 1, 1, 1, 1, "blue") b(5, 6, 2, 1, 1, 1, "blue") b(7, 6, 2, 1, 2, 1, "blue") b(12, 6, 6, 1, 3, 1, "white") v.dot(12, 9, 6, "flame") b(0, 6, 0, 1, 2, 1, "steel") b(1, 6, 6, 2, 1, 1, "gold")
		end,
	},
	SheepCatapult = { -- morale is mixed
		Mount = "Floor", Size = { 8, 13, 9 }, Solid = { 0, 0, 0, 8, 6, 9 },
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 6 }) do b(x, 0, 0, 2, 2, 2, "wood-1") b(x, 0, 7, 2, 2, 2, "wood-1") b(x, 2, 0, 1, 1, 9, "wood") b(x + 1, 2, 0, 1, 1, 9, "wood") b(x, 3, 3, 2, 4, 1, "wood") v.dot(x == 0 and 0 or 7, 1, 0, "trim") v.dot(x == 0 and 0 or 7, 1, 8, "trim") end
			b(2, 2, 0, 4, 1, 1, "wood") b(2, 2, 8, 4, 1, 1, "wood") b(0, 7, 3, 8, 1, 1, "trim") b(3, 4, 2, 2, 1, 2, "wood+1") b(3, 5, 4, 2, 1, 2, "wood+1") b(3, 6, 6, 2, 1, 1, "wood+1") b(2, 6, 6, 4, 1, 3, "wood-1")
			b(2, 7, 5, 4, 3, 4, "white") b(2, 10, 6, 4, 1, 2, "white-1") b(3, 8, 4, 2, 2, 1, "soot") v.dot(3, 9, 3, "white") v.dot(4, 9, 3, "white") v.cut(3, 9, 3, 2, 1, 1) v.dot(3, 9, 4, "white") v.dot(4, 9, 4, "white") b(3, 10, 5, 2, 1, 1, "white") b(2, 9, 4, 1, 1, 1, "soot") b(5, 9, 4, 1, 1, 1, "soot") b(3, 11, 5, 2, 1, 2, "iron") 
		end,
	},
	Spyglass = {
		Mount = "Floor", Size = { 7, 16, 9 },
		Draw = function(v)
			local b = v.box
			b(3, 6, 4, 1, 3, 1, "trim") b(3, 4, 3, 1, 3, 1, "wood") b(3, 2, 2, 1, 2, 1, "wood") b(3, 0, 1, 1, 2, 1, "wood") b(2, 4, 5, 1, 3, 1, "wood") b(1, 2, 6, 1, 2, 1, "wood") b(0, 0, 7, 1, 2, 1, "wood") b(4, 4, 5, 1, 3, 1, "wood") b(5, 2, 6, 1, 2, 1, "wood") b(6, 0, 7, 1, 2, 1, "wood")
			b(2, 8, 1, 2, 2, 2, "trim") b(2, 9, 2, 3, 2, 3, "cloth") b(2, 10, 4, 3, 3, 2, "cloth") b(1, 11, 6, 5, 4, 1, "trim") b(2, 12, 7, 3, 3, 1, "cloth+1") b(1, 12, 8, 5, 4, 1, "trim") b(2, 13, 8, 3, 2, 1, "sky") b(2, 10, 3, 3, 1, 1, "trim")
		end,
	},
	PlanBoard = { -- it all leads back to the slime
		Mount = "Wall", Size = { 12, 9, 2 },
		Draw = function(v)
			v.box(0, 0, 1, 12, 9, 1, "wood-1") v.box(1, 1, 1, 10, 7, 1, "tan")
			v.front(1, 1, 0, { "ppp....ppp", "pgp....pbp", "ppprrrrppp", "..r....r..", "pppr..rppp", "pop.rr.psp", "ppp....ppp" }, { p = "paper", g = "slime", b = "blue", o = "orange", s = "grey", r = "red" })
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
}
