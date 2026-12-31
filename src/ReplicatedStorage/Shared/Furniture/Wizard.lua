-- Furniture: the wizard's study. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	WizardDesk = { -- the hat stays when the wizard goes out. It does most of the work
		Mount = "Floor", Size = { 14, 23, 9 }, Solid = { 0, 0, 0, 14, 8, 9 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 4, 7, 8, "wood") b(10, 0, 1, 4, 7, 8, "wood") b(0, 7, 0, 14, 1, 9, "wood+1") b(4, 5, 6, 6, 2, 3, "wood-1") for _, x in ipairs({ 1, 11 }) do for _, y in ipairs({ 1, 3, 5 }) do b(x - 1, y, 0, 4, 1, 1, "wood-1") b(x, y, 0, 2, 1, 1, "trim") end end
			-- the shelf behind it
			b(0, 8, 8, 14, 13, 1, "wood-2") for _, x in ipairs({ 0, 13 }) do b(x, 8, 5, 1, 13, 3, "wood") v.dot(x, 21, 6, "trim") end b(0, 13, 5, 14, 1, 3, "wood+1") b(0, 17, 5, 14, 1, 3, "wood+1") b(0, 21, 5, 14, 1, 4, "wood-1") b(6, 22, 6, 2, 1, 2, "trim")
			v.books(1, 14, 6, 5, 3, 2, 17) b(6, 14, 6, 2, 2, 2, "goo") v.dot(6, 16, 6, "wood+2") b(9, 14, 6, 3, 2, 2, "bone") b(9, 14, 5, 1, 1, 1, "bone") b(9, 15, 6, 1, 1, 1, "ink") b(11, 15, 6, 1, 1, 1, "ink") v.books(8, 18, 6, 5, 3, 2, 41) b(1, 18, 6, 2, 2, 2, "heart") v.dot(1, 20, 6, "wood+2") b(4, 18, 6, 1, 3, 1, "violet") b(5, 18, 6, 2, 1, 2, "paper")
			-- the hat, wide awake
			b(0, 8, 1, 6, 1, 5, "purple") b(1, 9, 2, 4, 2, 4, "purple") b(1, 9, 2, 4, 1, 1, "trim") b(1, 11, 2, 3, 2, 3, "purple") b(0, 13, 2, 3, 2, 2, "purple") b(0, 14, 1, 1, 1, 2, "purple") b(1, 10, 2, 4, 1, 1, "purple-1") b(2, 11, 1, 1, 1, 1, "white") b(1, 11, 2, 1, 1, 1, "ink") b(3, 11, 2, 1, 1, 1, "ink") v.cut(2, 11, 1, 1, 1, 1) b(4, 8, 0, 1, 1, 1, "star") v.dot(2, 12, 2, "star")
			-- the ball, a book, a quill, letters
			b(7, 8, 3, 3, 1, 3, "trim") v.ball(6, 9, 2, 5, 4, 5, v.pick("violet", "violet", "glow")) v.dot(7, 11, 2, "white") b(6, 8, 0, 4, 1, 2, "paper") b(8, 8, 0, 1, 1, 2, "paper-2") b(5, 7, 0, 2, 1, 1, "paper") b(5, 5, 0, 1, 2, 1, "paper-1") b(10, 8, 6, 1, 4, 1, "white-1") v.dot(10, 12, 6, "white")
			b(5, 0, 1, 4, 3, 3, "wood-1") b(5, 3, 1, 4, 1, 3, "cloth")
		end,
	},
	Orrery = { -- the small one that wobbles is home
		Mount = "Floor", Size = { 11, 15, 8 }, Solid = { 3, 0, 1, 5, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(3, 0, 1, 5, 1, 5, "wood-1") b(4, 1, 2, 3, 1, 3, "wood") b(5, 2, 3, 1, 5, 1, "trim") b(4, 7, 2, 3, 1, 3, "trim") b(5, 8, 3, 1, 1, 1, "trim")
			b(4, 9, 2, 3, 3, 3, "flame") b(5, 12, 3, 1, 1, 1, "fire") b(3, 10, 3, 1, 1, 1, "fire") b(7, 10, 3, 1, 1, 1, "fire") v.dot(4, 12, 3, "flame") v.dot(6, 12, 3, "flame") v.cut(4, 12, 3, 1, 1, 1) v.cut(6, 12, 3, 1, 1, 1) b(5, 10, 1, 1, 1, 1, "fire")
			b(0, 8, 3, 4, 1, 1, "trim") b(0, 9, 2, 2, 2, 2, "blue") v.dot(0, 10, 2, "green") b(7, 7, 3, 4, 1, 1, "trim") b(9, 8, 2, 2, 2, 2, "red") b(5, 7, 0, 1, 1, 2, "trim") b(5, 8, 0, 1, 1, 1, "accent") b(5, 7, 5, 1, 1, 2, "trim") b(5, 8, 6, 1, 1, 1, "trim")
			b(4, 9, 5, 3, 3, 3, "tan") b(3, 10, 5, 5, 1, 3, "accent") b(5, 13, 3, 1, 1, 1, "trim") b(6, 13, 3, 3, 1, 1, "trim") b(8, 14, 3, 1, 1, 1, "white")
		end,
	},
	RudeMirror = { -- not you, it says
		Mount = "Floor", Size = { 9, 18, 4 }, Solid = { 0, 0, 1, 9, 17, 2 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 2, 1, 4, "trim") b(7, 0, 0, 2, 1, 4, "trim") b(1, 1, 1, 7, 1, 2, "trim") b(3, 17, 1, 3, 1, 2, "trim+1")
			v.front(0, 2, 1, {
				"..TTTTT..", ".TmmmmmT.", "TmmmmmmmT", "TmDDmDDmT", "TmffmffmT", "TmfDmDfmT", "TmmmmmmmT", "TmmmMmmmT", "TmmMMmmmT", "TmmmmmmmT", "TmDDDDDmT", "TmDhhDmmT", "TmmhhmmmT", ".TmmmmmT.", "..TTTTT..",
			}, { T = "trim", m = "teal", M = "teal-2", D = "ink", f = "white", h = "heart" }, 2)
		end,
	},
	OwlPerch = { -- one letter, urgent, last Tuesday
		Mount = "Floor", Size = { 6, 17, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 4, 1, 4, "wood-1") b(2, 1, 2, 2, 1, 2, "wood") b(3, 2, 3, 1, 7, 1, "wood") b(0, 9, 3, 6, 1, 1, "wood+1")
			b(1, 10, 1, 4, 4, 4, "brown") b(1, 14, 1, 4, 2, 4, "brown") b(2, 10, 1, 2, 3, 1, "bone") b(1, 14, 0, 2, 2, 1, "white") b(3, 14, 0, 2, 2, 1, "white") v.dot(2, 14, 0, "ink") v.dot(3, 14, 0, "ink") b(2, 13, 0, 2, 1, 1, "orange") b(1, 16, 1, 1, 1, 1, "brown-1") b(4, 16, 1, 1, 1, 1, "brown-1") b(0, 10, 2, 1, 4, 2, "brown-1") b(5, 10, 2, 1, 4, 2, "brown-1") b(2, 9, 1, 1, 1, 1, "orange") v.dot(2, 11, 1, "brown") v.dot(3, 12, 1, "brown")
			b(3, 8, 0, 3, 2, 1, "paper") v.dot(4, 8, 0, "red") b(2, 0, 1, 1, 1, 1, "white")
		end,
	},
	WandStand = {
		Mount = "Floor", Size = { 6, 14, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "wood-1") b(0, 1, 1, 1, 7, 3, "wood") b(5, 1, 1, 1, 7, 3, "wood") b(0, 6, 1, 6, 1, 3, "wood+1") b(0, 3, 1, 6, 1, 3, "wood+1") v.dot(0, 7, 1, "trim") v.dot(5, 7, 1, "trim") b(2, 6, 0, 2, 1, 1, "trim")
			b(1, 1, 2, 1, 9, 1, "wood-2") b(1, 10, 2, 1, 2, 1, "fire") b(3, 1, 2, 1, 11, 1, "bone") b(2, 11, 2, 3, 1, 1, "trim") b(3, 12, 2, 1, 2, 1, "spark") b(4, 1, 3, 1, 8, 1, "wood+2") b(4, 9, 3, 1, 2, 1, "goo") b(2, 1, 1, 1, 7, 1, "red") b(2, 8, 1, 1, 1, 1, "violet") v.dot(2, 7, 1, "white")
		end,
	},
	MoonCheese = { -- a piece of the moon. Someone has tried it
		Mount = "Floor", Size = { 6, 15, 5 }, Solid = { 0, 0, 0, 6, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "wood-1") b(1, 1, 1, 4, 5, 3, "wood") b(0, 6, 0, 6, 1, 5, "trim") b(2, 5, 0, 2, 1, 1, "paper") b(2, 7, 1, 2, 1, 3, "trim")
			v.front(0, 8, 1, { "..yyy.", ".yyyyy", "yyyi..", "yyyy..", "yyyr..", ".yyyyy", "..yyy." }, { y = "yellow+1", i = "ink", r = "red-1" }, 3)
			v.dot(1, 13, 1, "yellow-2") v.dot(0, 11, 1, "yellow-2") v.dot(3, 9, 1, "yellow-2") v.dot(2, 14, 1, "yellow-1") b(4, 10, 2, 2, 2, 1, "grey+1") v.dot(5, 12, 2, "pink") v.dot(5, 11, 1, "ink") v.dot(5, 10, 1, "pink") v.cut(5, 10, 1, 1, 2, 1) v.dot(4, 11, 2, "ink")
		end,
	},
	GreatTelescope = { -- it has found a new star. Or there is a fly on the lens
		Mount = "Floor", Size = { 14, 21, 11 }, Solid = { 2, 0, 1, 11, 10, 9 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			v.tube(1, 0, 0, 12, 1, 11, "wood-1", "y") v.tube(2, 1, 1, 10, 1, 9, "wood", "y") v.tube(3, 2, 2, 8, 1, 7, "trim", "y") b(5, 3, 3, 4, 2, 5, "wood-1") for _, z in ipairs({ 1, 9 }) do b(5, 3, z, 4, 3, 1, "wood") b(6, 6, z, 2, 5, 1, "trim") v.dot(6, 10, z, "trim+1") end
			-- the tube, from the eye (right) up to the lens (left)
			b(12, 3, 4, 2, 2, 3, "ink") b(11, 4, 4, 2, 3, 3, "trim") b(10, 5, 3, 2, 4, 5, "cloth") b(9, 6, 3, 2, 4, 5, "cloth") b(8, 7, 3, 2, 4, 5, "cloth") b(7, 8, 3, 2, 4, 5, "trim") b(5, 9, 3, 3, 5, 5, "cloth") b(4, 11, 3, 3, 5, 5, "cloth") b(3, 12, 2, 3, 5, 7, "cloth") b(2, 14, 2, 3, 5, 7, "cloth") b(1, 16, 2, 3, 4, 7, "trim") b(0, 18, 3, 3, 2, 5, "trim") b(0, 19, 3, 2, 2, 5, v.pick("sky", "spark", "glow")) b(4, 12, 2, 1, 1, 7, "accent") b(3, 13, 2, 1, 1, 1, "star") b(9, 8, 2, 3, 1, 1, "trim") b(9, 9, 2, 1, 1, 1, "trim")
			-- the astronomer is short, so there are books to stand on
			b(11, 1, 0, 3, 1, 3, "red") b(11, 2, 0, 3, 1, 3, "paper") b(10, 0, 0, 4, 1, 4, "teal") b(12, 3, 1, 2, 2, 2, "grey") b(12, 5, 1, 1, 1, 2, "grey") b(13, 5, 1, 1, 1, 1, "purple") b(12, 6, 1, 2, 1, 2, "purple") b(12, 7, 2, 1, 2, 1, "purple") v.dot(12, 4, 0, "pink") b(12, 5, 0, 1, 1, 1, "ink")
			b(0, 1, 1, 2, 3, 1, "paper") b(0, 0, 1, 2, 1, 2, "wood-2") b(1, 1, 7, 1, 7, 1, "paper-1") v.dot(1, 8, 7, "red") b(6, 2, 0, 2, 1, 1, "trim+1")
		end,
	},
}
