-- Furniture: what only towers have. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
-- Spiral...: one step of the shelf that winds up a round tower's wall (Data.CastleFurniture, a theme's Spiral): each hangs on one of
-- its sixteen sides, so no wider than 7. They all have the same board, at the same height, so that they read as one long shelf.
local function step(v)
	v.box(0, 1, 0, 7, 1, 3, "wood+1")
	v.box(0, 0, 1, 7, 1, 2, "wood-1")
	v.box(3, 0, 0, 1, 1, 1, "trim")
end

return {
	SpiralBooks = {
		Mount = "Wall", Size = { 7, 6, 3 },
		Draw = function(v)
			step(v)
			v.books(0, 2, 1, 7, 4, 2, 23)
		end,
	},
	SpiralTomes = {
		Mount = "Wall", Size = { 7, 6, 3 },
		Draw = function(v)
			step(v)
			v.books(2, 2, 1, 5, 4, 2, 91)
			v.box(0, 2, 0, 2, 1, 2, "trim") v.box(0, 3, 0, 1, 2, 1, "white") v.dot(0, 5, 0, "flame")
		end,
	},
	SpiralReader = { -- volume seven is missing. Volume eight mentions it a lot
		Mount = "Wall", Size = { 7, 6, 3 },
		Draw = function(v)
			step(v)
			v.books(0, 2, 1, 4, 4, 2, 58)
			v.box(4, 2, 0, 3, 1, 3, "cloth") v.box(4, 3, 1, 3, 1, 2, "paper") v.box(4, 4, 0, 2, 1, 2, "accent") v.box(5, 5, 1, 1, 1, 1, "white") v.dot(5, 5, 0, "ink")
		end,
	},
	SpiralCat = { -- it was let in once
		Mount = "Wall", Size = { 7, 7, 3 },
		Draw = function(v)
			step(v)
			v.box(0, 2, 1, 1, 4, 2, "teal") v.box(1, 2, 0, 4, 2, 3, "orange") v.box(4, 3, 0, 3, 2, 3, "orange") v.box(4, 5, 1, 1, 1, 1, "orange-1") v.box(6, 5, 1, 1, 1, 1, "orange-1") v.box(4, 3, 0, 1, 1, 1, "white") v.box(2, 3, 0, 1, 1, 3, "orange-1") v.box(5, 2, 0, 2, 1, 2, "white")
			v.box(1, 0, 0, 1, 2, 1, "orange-1") v.dot(5, 4, 0, "ink")
		end,
	},
	SpiralPotions = {
		Mount = "Wall", Size = { 7, 6, 3 },
		Draw = function(v)
			step(v)
			v.box(0, 2, 0, 2, 2, 2, "goo") v.box(0, 4, 0, 1, 1, 1, "wood+2") v.box(2, 2, 1, 1, 3, 1, "heart") v.dot(2, 5, 1, "wood+2") v.box(3, 2, 0, 2, 1, 2, "violet") v.box(3, 3, 0, 1, 2, 1, "violet") v.dot(3, 5, 0, "wood+2") v.box(5, 2, 1, 2, 3, 2, "bone") v.dot(5, 3, 1, "ink") v.dot(6, 3, 1, "ink")
		end,
	},
	SpiralGlobe = { -- everything past the river is guessed
		Mount = "Wall", Size = { 7, 7, 3 },
		Draw = function(v)
			step(v)
			v.box(0, 2, 1, 2, 1, 2, "red") v.box(0, 3, 1, 3, 1, 2, "paper") v.box(0, 4, 1, 2, 1, 2, "blue") v.box(4, 2, 0, 2, 1, 2, "trim") v.box(3, 3, 0, 3, 3, 3, "water") v.box(3, 4, 0, 2, 2, 1, "green") v.box(5, 3, 0, 1, 1, 2, "green") v.box(4, 6, 1, 1, 1, 1, "trim") v.box(6, 3, 1, 1, 3, 1, "trim")
		end,
	},
	SpiralMouse = { -- somebody lives here. Rent: one crumb
		Mount = "Wall", Size = { 7, 8, 3 },
		Draw = function(v)
			step(v)
			v.books(0, 2, 1, 1, 4, 2, 5)
			v.box(1, 2, 0, 5, 3, 3, "linen") v.box(1, 5, 0, 5, 1, 3, "red") v.box(2, 6, 0, 3, 1, 3, "red") v.box(3, 7, 0, 1, 1, 3, "red-1") v.box(2, 2, 0, 1, 2, 1, "wood") v.dot(4, 3, 0, "flame") v.box(4, 2, 0, 1, 1, 1, "wood-1") v.dot(3, 6, 0, "ink")
			v.box(6, 2, 0, 1, 1, 2, "grey") v.dot(6, 3, 1, "grey") v.dot(6, 3, 0, "pink")
		end,
	},
	LookoutDesk = { -- monsters seen today, in rows of five. The chalk is nearly gone
		Mount = "Floor", Size = { 14, 21, 7 }, Solid = { 0, 0, 0, 14, 8, 7 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 14, 6, 6, "wood-1") b(0, 6, 0, 14, 1, 7, "wood+1") b(1, 5, 0, 12, 1, 5, "wood") b(3, 5, 0, 2, 1, 1, "trim") b(9, 5, 0, 2, 1, 1, "trim") b(0, 1, 5, 14, 1, 1, "wood-1")
			-- the board: tally marks and a monster, drawn from memory
			b(0, 8, 5, 14, 12, 2, "wood-1") b(1, 9, 5, 12, 10, 1, "leaf-4") b(5, 20, 5, 4, 1, 2, "trim") b(1, 7, 5, 1, 1, 1, "wood-1") b(12, 7, 5, 1, 1, 1, "wood-1")
			v.front(1, 9, 5, {
				"............", ".w.w.w.wwwww", ".w.w.w.w.w.w", ".w.w.w.w.w.w", "............", ".rrrr...w.w.", "rrwrwr..w.w.", "rrrrrr..www.", "rwwwwr....w.", ".r..r.....w.",
			}, { w = "white", r = "pink" })
			-- the map with our tower on it, a compass, a cup, the spyglass, a bell to press
			b(1, 7, 0, 8, 1, 4, "paper") b(2, 7, 1, 2, 1, 2, "green") b(6, 7, 0, 1, 1, 4, "water") b(3, 8, 2, 1, 2, 1, "stone+1") v.dot(3, 10, 2, "blue") b(0, 7, 0, 1, 2, 1, "red") b(1, 7, 3, 1, 1, 1, "gold")
			b(10, 7, 3, 3, 1, 1, "trim") b(10, 7, 2, 3, 2, 1, "cloth") v.cut(10, 8, 3, 3, 1, 1) b(9, 7, 2, 1, 2, 1, "trim") b(13, 7, 2, 1, 2, 1, "sky") b(11, 7, 0, 2, 1, 2, "gold") v.dot(12, 8, 0, "red") b(9, 7, 4, 1, 2, 1, "white") v.dot(9, 8, 4, "brown")
			-- the lunch under it
			b(2, 0, 2, 4, 3, 3, "straw-1") b(2, 3, 2, 4, 1, 3, "linen") b(3, 4, 3, 2, 1, 1, "orange") v.dot(5, 4, 2, "leaf")
		end,
	},
	PigeonPost = { -- express, ordinary, and Gerald
		Mount = "Floor", Size = { 14, 22, 6 }, Solid = { 0, 0, 0, 14, 18, 6 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 4, 6, "wood") b(0, 4, 0, 14, 1, 6, "wood+1") b(0, 5, 1, 14, 13, 5, "wood-1") for _, x in ipairs({ 1, 8 }) do b(x, 1, 0, 5, 2, 1, "wood-1") b(x + 2, 2, 0, 1, 1, 1, "trim") end
			-- three rows of four holes
			for _, y in ipairs({ 5, 9, 13 }) do for _, x in ipairs({ 1, 4, 7, 10 }) do b(x + 0, y + 1, 1, 3, 3, 2, "ink") b(x + 2, y, 1, 1, 4, 1, "wood+1") end end
			for _, y in ipairs({ 5, 9, 13 }) do b(0, y, 1, 14, 1, 2, "wood+1") v.cut(1, y + 1, 1, 2, 3, 1) v.cut(4, y + 1, 1, 2, 3, 1) v.cut(7, y + 1, 1, 2, 3, 1) v.cut(10, y + 1, 1, 2, 3, 1) end
			b(0, 5, 1, 1, 13, 2, "wood+1") b(12, 5, 1, 2, 13, 2, "wood+1") b(0, 17, 0, 14, 1, 6, "wood+1") b(1, 18, 1, 12, 1, 5, "cloth") b(3, 19, 2, 8, 1, 4, "cloth-1") b(6, 20, 3, 2, 1, 2, "trim")
			local function pigeon(x, y, c, wing)
				b(x, y, 1, 2, 2, 2, c) b(x, y + 2, 1, 1, 1, 2, c) v.dot(x, y + 2, 1, "ink") b(x, y + 1, 0, 1, 1, 1, "orange") b(x + 1, y, 1, 1, 1, 1, wing)
			end
			pigeon(1, 6, "grey", "grey-2") pigeon(7, 6, "white", "white-2") pigeon(4, 10, "grey+1", "grey-1") pigeon(10, 10, "sky-1", "sky-3") pigeon(1, 14, "tan", "tan-2") pigeon(7, 14, "grey", "grey-2")
			b(4, 6, 1, 2, 2, 2, "paper") v.dot(5, 6, 1, "red") b(10, 6, 1, 2, 1, 2, "paper") b(1, 10, 1, 2, 2, 2, "paper") v.dot(1, 11, 1, "blue") b(7, 10, 1, 2, 1, 2, "straw") b(7, 11, 1, 1, 1, 1, "white") b(10, 14, 1, 2, 1, 2, "paper") b(4, 14, 1, 2, 1, 2, "paper") v.dot(4, 15, 1, "red")
			b(0, 13, 1, 1, 2, 1, "trim") -- Gerald is a duck
			b(9, 19, 1, 4, 2, 3, "yellow") b(9, 21, 1, 2, 1, 2, "yellow") b(8, 20, 1, 1, 1, 2, "orange") v.dot(9, 21, 1, "ink")
			-- letters, a scale, a stamp
			b(1, 5, 0, 3, 1, 1, "paper") b(9, 5, 0, 1, 1, 1, "red") b(5, 5, 0, 2, 1, 1, "gold")
		end,
	},
	LetterSacks = { -- to the king, urgent, from the king
		Mount = "Floor", Size = { 8, 11, 6 }, Solid = { 0, 0, 0, 8, 6, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 5, 5, 5, "tan") b(0, 5, 2, 4, 1, 3, "tan-1") b(1, 6, 2, 3, 1, 3, "paper") b(0, 7, 3, 2, 1, 1, "paper") b(2, 7, 3, 1, 1, 2, "white") b(1, 2, 0, 3, 2, 1, "paper") v.dot(2, 3, 0, "red") v.cut(0, 4, 1, 1, 1, 1)
			b(5, 0, 2, 3, 4, 4, "tan+1") b(5, 4, 3, 3, 1, 2, "paper") v.dot(7, 5, 3, "red") b(5, 0, 0, 2, 1, 2, "paper") v.dot(6, 0, 0, "blue") b(5, 3, 2, 3, 1, 1, "red")
			b(3, 8, 3, 2, 2, 2, "grey") b(4, 7, 3, 2, 2, 2, "grey") b(3, 10, 3, 1, 1, 1, "grey") b(2, 9, 3, 1, 1, 1, "orange") v.dot(3, 9, 3, "ink") b(5, 9, 4, 1, 1, 1, "grey-2")
		end,
	},
	SnackGull = { -- the lookout's sandwich, a moment ago
		Mount = "Floor", Size = { 7, 14, 5 }, Solid = { 1, 0, 1, 4, 14, 4 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 4, 1, 4, "wood-1") b(2, 1, 2, 2, 6, 2, "wood") b(2, 3, 2, 2, 1, 2, "linen") b(2, 5, 2, 2, 1, 2, "linen") b(1, 7, 1, 4, 1, 4, "wood+1")
			b(2, 8, 2, 1, 1, 1, "orange") b(4, 8, 2, 1, 1, 1, "orange") b(1, 9, 1, 4, 2, 4, "white") b(1, 11, 1, 2, 3, 3, "white") b(3, 10, 1, 3, 1, 4, "grey") b(5, 11, 2, 2, 1, 2, "ink") v.dot(2, 12, 1, "ink") b(0, 11, 1, 1, 1, 2, "yellow") b(0, 12, 0, 2, 1, 1, "straw") b(0, 11, 0, 2, 1, 1, "leaf") b(0, 10, 0, 2, 1, 1, "straw")
		end,
	},
	AlarmBell = { -- the rope says PULL. The rope is chewed
		Mount = "Ceiling", Size = { 7, 7, 7 }, Hold = { 5, 1 },
		Draw = function(v)
			local b = v.box
			b(1, 6, 3, 5, 1, 1, "wood") b(2, 5, 2, 3, 1, 3, "gold-1") v.tube(1, 2, 1, 5, 3, 5, "gold", "y") v.tube(1, 3, 1, 5, 1, 5, "red", "y") v.tube(0, 1, 0, 7, 1, 7, "gold+1", "y")
			b(3, 0, 3, 1, 1, 1, "iron") b(3, 0, 0, 1, 1, 1, "tan") v.dot(3, 1, 0, "tan+1")
		end,
	},
}
