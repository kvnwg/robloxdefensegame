-- Furniture: the wizard's study. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	WizardDesk = { -- the hat stays when the wizard goes out. It does most of the work
		Mount = "Floor", Size = { 13, 14, 7 }, Solid = { 0, 0, 0, 13, 7, 7 }, Spot = "Middle", Tops = { { 9, 7, 2, 4, 4 } },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 4, 6, 6, "wood") b(9, 0, 1, 4, 6, 6, "wood") b(0, 6, 0, 13, 1, 7, "wood+1") b(4, 5, 5, 5, 1, 2, "wood-1") for _, y in ipairs({ 1, 3 }) do b(1, y, 1, 2, 1, 1, "trim") b(10, y, 1, 2, 1, 1, "trim") end b(0, 5, 1, 4, 1, 1, "wood-1") b(9, 5, 1, 4, 1, 1, "wood-1")
			b(4, 7, 0, 5, 1, 3, "paper") b(5, 7, 1, 3, 1, 1, "paper-2") b(4, 6, 0, 2, 1, 1, "paper") v.dot(4, 5, 0, "paper-1")
			b(5, 7, 4, 3, 1, 3, "trim") b(5, 8, 4, 3, 3, 3, v.pick("violet", "violet", "glow")) v.dot(5, 10, 4, "white")
			b(0, 7, 2, 4, 1, 4, "purple") b(1, 8, 3, 3, 2, 3, "purple") b(1, 8, 3, 3, 1, 1, "trim") b(1, 10, 3, 2, 2, 2, "purple") b(0, 12, 3, 2, 1, 2, "purple") v.dot(2, 9, 3, "ink") v.dot(1, 9, 3, "ink")
			b(8, 7, 5, 1, 3, 1, "white-1") v.dot(8, 10, 5, "white")
		end,
	},
	Orrery = { -- the small one that wobbles is home
		Mount = "Floor", Size = { 11, 15, 11 }, Solid = { 3, 0, 3, 5, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(3, 0, 3, 5, 1, 5, "wood-1") b(4, 1, 4, 3, 1, 3, "wood") b(5, 2, 5, 1, 5, 1, "trim") b(4, 7, 4, 3, 1, 3, "trim")
			b(4, 9, 4, 3, 3, 3, "flame") b(5, 8, 5, 1, 5, 1, "flame") b(5, 8, 5, 1, 1, 1, "trim")
			b(0, 8, 5, 4, 1, 1, "trim") b(0, 9, 4, 2, 2, 2, "blue") v.dot(0, 10, 4, "green") b(7, 7, 5, 4, 1, 1, "trim") b(9, 8, 5, 2, 2, 2, "red") b(5, 7, 0, 1, 1, 4, "trim") b(5, 8, 0, 1, 1, 1, "accent") b(5, 8, 7, 1, 1, 4, "trim") b(4, 9, 8, 3, 3, 3, "tan") b(3, 10, 8, 5, 1, 3, "accent") b(4, 9, 8, 3, 1, 3, "tan-1")
			b(5, 13, 5, 1, 1, 1, "trim") b(6, 13, 5, 3, 1, 1, "trim") b(8, 14, 5, 1, 1, 1, "white")
		end,
	},
	RudeMirror = { -- not you, it says
		Mount = "Floor", Size = { 9, 18, 4 }, Solid = { 0, 0, 1, 9, 17, 2 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 2, 1, 4, "trim") b(7, 0, 0, 2, 1, 4, "trim") b(1, 1, 1, 7, 1, 2, "trim") b(3, 17, 1, 3, 1, 2, "trim+1")
			v.front(0, 2, 1, {
				"..TTTTT..", ".TmmmmmT.", "TmmmmmmmT", "TmmmmmmmT", "TmDDmDDmT", "TmffmffmT", "TmmmmmmmT", "TmmmDmmmT", "TmmmmmmmT", "TmDDDDmmT", "TmmmmmDmT", "TmmmmmmmT", "TmmmmmmmT", ".TmmmmmT.", "..TTTTT..",
			}, { T = "trim", m = "teal-1", D = "ink", f = "flame" }, 2)
			v.dot(3, 5, 0, "heart") v.dot(4, 5, 0, "heart") v.dot(1, 9, 0, "trim+1") v.dot(7, 9, 0, "trim+1") v.cut(1, 9, 0, 1, 1, 1) v.cut(7, 9, 0, 1, 1, 1)
		end,
	},
	OwlPerch = { -- one letter, urgent, last Tuesday
		Mount = "Floor", Size = { 8, 17, 6 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 1, 4, 1, 4, "wood-1") b(3, 1, 2, 2, 1, 2, "wood") b(4, 2, 3, 1, 7, 1, "wood") b(1, 9, 3, 6, 1, 1, "wood+1")
			b(2, 10, 1, 4, 4, 4, "brown") b(2, 14, 1, 4, 2, 4, "brown") b(3, 10, 1, 2, 3, 1, "bone") b(2, 14, 0, 2, 2, 1, "white") b(4, 14, 0, 2, 2, 1, "white") v.dot(3, 14, 0, "ink") v.dot(4, 14, 0, "ink") v.dot(3, 13, 0, "orange") b(2, 16, 1, 1, 1, 1, "brown-1") b(5, 16, 1, 1, 1, 1, "brown-1") b(1, 10, 2, 1, 4, 2, "brown-1") b(6, 10, 2, 1, 4, 2, "brown-1") b(3, 9, 1, 1, 1, 1, "orange")
			b(4, 8, 0, 3, 2, 1, "paper") v.dot(5, 8, 0, "red") b(3, 0, 1, 1, 1, 1, "white")
		end,
	},
	WandStand = {
		Mount = "Floor", Size = { 8, 13, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 8, 1, 5, "wood-1") b(0, 1, 1, 1, 7, 3, "wood") b(7, 1, 1, 1, 7, 3, "wood") b(0, 6, 1, 8, 1, 3, "wood+1") b(0, 2, 1, 8, 1, 3, "wood+1")
			for i, p in ipairs({ { 1, "fire", 11 }, { 3, "spark", 12 }, { 5, "goo", 10 }, { 6, "violet", 11 } }) do b(p[1], 3, 2, 1, p[3] - 3, 1, i % 2 == 0 and "bone" or "wood-2") v.dot(p[1], p[3], 2, p[2]) if i == 2 then v.dot(p[1], 12, 1, "star") end end
		end,
	},
}
