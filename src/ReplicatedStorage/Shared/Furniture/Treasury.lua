-- Furniture: the treasury. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	GoldPile = { -- somebody went in for the crown and nearly made it out
		Mount = "Floor", Size = { 13, 11, 8 }, Solid = { 1, 0, 1, 10, 5, 7 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 13, 1, 8, "gold-1") b(1, 1, 0, 11, 1, 8, "gold") b(1, 2, 1, 10, 1, 7, "gold+1") b(2, 3, 2, 8, 1, 6, "gold") b(3, 4, 3, 6, 1, 5, "gold+1") b(4, 5, 4, 4, 1, 4, "gold")
			v.cut(0, 0, 0, 1, 1, 2) v.cut(12, 0, 0, 1, 1, 1) v.cut(1, 1, 0, 1, 1, 1) v.cut(11, 1, 0, 1, 1, 3) v.cut(9, 3, 2, 1, 1, 2)
			-- crown
			b(4, 6, 4, 4, 1, 4, "trim+1") b(4, 7, 4, 4, 1, 4, "trim+1") v.cut(5, 6, 5, 2, 2, 2) for _, p in ipairs({ { 4, 4 }, { 7, 4 }, { 4, 7 }, { 7, 7 } }) do b(p[1], 8, p[2], 1, 1, 1, "trim+1") end b(5, 7, 4, 2, 1, 1, "red")
			-- the arm
			b(10, 2, 3, 1, 5, 1, "bone") b(9, 6, 3, 3, 1, 1, "bone") v.dot(9, 7, 3, "bone") v.dot(11, 7, 3, "bone") v.dot(10, 7, 3, "gold+2") v.dot(10, 8, 3, "gold+2") v.dot(10, 4, 3, "bone-2")
			-- sword, goblet, gems
			b(2, 3, 4, 1, 7, 1, "steel+1") b(1, 8, 4, 3, 1, 1, "trim-1") b(2, 9, 4, 1, 2, 1, "purple") b(1, 2, 1, 1, 1, 1, "heart") b(5, 2, 0, 1, 1, 1, "spark") b(7, 4, 2, 2, 1, 1, "goo") b(8, 2, 0, 2, 1, 1, "violet") b(11, 1, 5, 1, 2, 2, "accent")
		end,
	},
	MimicChest = { -- please don't pat it
		Mount = "Floor", Size = { 9, 11, 7 }, Solid = { 0, 0, 0, 9, 7, 7 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 9, 4, 6, "wood") b(0, 0, 0, 1, 4, 1, "trim") b(8, 0, 0, 1, 4, 1, "trim") b(0, 3, 0, 9, 1, 6, "trim") b(1, 3, 1, 7, 1, 4, "red-2")
			b(0, 5, 4, 9, 5, 3, "wood") b(0, 5, 4, 9, 1, 3, "trim") b(0, 5, 4, 1, 5, 1, "trim") b(8, 5, 4, 1, 5, 1, "trim") b(1, 6, 4, 7, 3, 1, "red-2") b(1, 4, 5, 7, 1, 1, "red-2") b(0, 10, 5, 9, 1, 2, "wood-1")
			for _, x in ipairs({ 1, 3, 5, 7 }) do b(x, 4, 0, 1, 1, 1, "bone") b(x, 7, 3, 1, 2, 1, "bone") end
			b(2, 8, 4, 2, 2, 1, "yellow") b(5, 8, 4, 2, 2, 1, "yellow") v.dot(3, 8, 3, "ink") v.dot(5, 8, 3, "ink")
			b(3, 4, 1, 3, 1, 4, "pink") b(3, 1, 0, 3, 4, 1, "pink") b(4, 1, 0, 1, 4, 1, "pink-1") b(6, 4, 2, 2, 1, 2, "gold") v.dot(1, 4, 3, "gold") v.dot(2, 4, 2, "gold+1")
		end,
	},
	PiggyBank = { -- knows about the hammer
		Mount = "Floor", Size = { 8, 9, 8 }, Solid = { 1, 1, 1, 6, 7, 7 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 2, 2, 2, 2, "pink-1") b(5, 0, 2, 2, 2, 2, "pink-1") b(1, 0, 5, 2, 2, 2, "pink-1") b(5, 0, 5, 2, 2, 2, "pink-1")
			v.ball(0, 1, 1, 8, 8, 7, "pink") b(2, 3, 0, 4, 2, 2, "pink+1") v.dot(3, 4, 0, "pink-2") v.dot(4, 4, 0, "pink-2") b(1, 5, 1, 2, 2, 1, "white") b(5, 5, 1, 2, 2, 1, "white") v.dot(2, 5, 1, "ink") v.dot(5, 5, 1, "ink")
			b(0, 7, 2, 2, 2, 1, "pink-1") b(6, 7, 2, 2, 2, 1, "pink-1") b(3, 8, 3, 2, 1, 3, "ink") b(3, 8, 3, 1, 1, 3, "gold")
			v.dot(1, 4, 1, "sky")
		end,
	},
	GemPedestal = {
		Mount = "Floor", Size = { 5, 14, 5 }, Solid = { 0, 0, 0, 5, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 5, 1, 5, "rock-1") b(1, 1, 1, 3, 5, 3, "rock") b(1, 3, 1, 3, 1, 3, "rock-1") b(0, 6, 0, 5, 1, 5, "rock+1") b(1, 7, 1, 3, 1, 3, "cloth") for _, x in ipairs({ 0, 4 }) do v.dot(x, 7, 0, "trim") v.dot(x, 7, 4, "trim") end
			local gem, deep = v.pick("purple", "heart", "glow"), v.pick("purple-1", "ember", "star")
			b(2, 8, 2, 1, 6, 1, deep) b(1, 9, 1, 3, 4, 3, gem) b(0, 10, 1, 5, 2, 3, deep) b(1, 10, 0, 3, 2, 5, deep) v.dot(1, 11, 0, "white") v.dot(1, 12, 1, "white")
		end,
	},
	DuckScales = { -- one rubber duck outweighs the lot
		Mount = "Floor", Size = { 12, 14, 5 }, Solid = { 4, 0, 0, 4, 13, 5 },
		Draw = function(v)
			local b = v.box
			b(4, 0, 0, 4, 1, 5, "wood-1") b(5, 1, 1, 2, 1, 3, "trim") b(5, 2, 2, 2, 9, 1, "trim") b(5, 11, 1, 2, 2, 3, "trim+1") v.dot(5, 13, 2, "red") v.dot(6, 13, 2, "red")
			b(2, 11, 2, 4, 1, 1, "trim") b(1, 12, 2, 2, 1, 1, "trim") b(6, 10, 2, 3, 1, 1, "trim") b(9, 9, 2, 2, 1, 1, "trim")
			b(1, 8, 2, 1, 4, 1, "iron") b(10, 5, 2, 1, 4, 1, "iron") b(0, 7, 0, 4, 1, 5, "trim+1") b(8, 4, 0, 4, 1, 5, "trim+1")
			b(0, 8, 1, 4, 1, 3, "gold") b(0, 9, 1, 1, 1, 2, "gold+1") b(2, 9, 1, 2, 1, 2, "gold+1") v.dot(2, 10, 1, "gold")
			b(9, 5, 1, 3, 2, 3, "yellow") b(8, 6, 1, 2, 2, 2, "yellow+1") v.dot(8, 7, 0, "ink") b(8, 6, 0, 1, 1, 1, "orange") v.cut(8, 7, 0, 1, 1, 1) v.dot(8, 7, 1, "ink")
		end,
	},
	VaultDoor = { -- a safe in the wall. The door has been open since lunch
		Mount = "Wall", Size = { 7, 8, 4 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 3, 7, 8, 1, "iron") b(1, 1, 3, 5, 6, 1, "ink") b(1, 1, 2, 5, 1, 2, "gold") b(1, 2, 3, 4, 2, 1, "gold") b(2, 4, 3, 2, 1, 1, "gold+1") v.dot(4, 2, 2, "heart") v.dot(2, 2, 2, "gold+1") b(4, 4, 3, 1, 1, 1, "spark")
			b(0, 1, 0, 1, 6, 3, "steel") b(0, 0, 2, 7, 1, 1, "iron+1") b(0, 7, 2, 7, 1, 1, "iron+1") b(0, 1, 0, 1, 6, 1, "steel-1") b(1, 3, 0, 1, 2, 1, "trim") b(5, 1, 2, 2, 6, 1, "iron+1") v.cut(5, 1, 2, 1, 6, 1) b(1, 1, 2, 5, 1, 1, "gold") b(0, 3, 1, 1, 2, 1, "trim")
		end,
	},
	GoldenGoose = { -- one egg a day, never on Mondays
		Mount = "Floor", Size = { 6, 13, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 2, 5, "brown") b(0, 1, 0, 6, 1, 5, "straw") v.dot(1, 0, 0, "straw-1") v.dot(4, 0, 0, "straw-1") b(1, 2, 1, 5, 4, 4, "white") b(3, 3, 1, 3, 2, 4, "white-1") b(0, 2, 0, 2, 2, 2, "gold") b(0, 4, 0, 1, 1, 1, "gold+2") v.cut(0, 4, 0, 1, 1, 1)
			b(1, 6, 2, 2, 5, 2, "white") b(1, 9, 1, 2, 3, 3, "white") v.dot(1, 11, 1, "ink") v.dot(2, 11, 1, "ink") b(1, 10, 0, 2, 1, 1, "orange") b(1, 12, 1, 2, 1, 2, "gold") b(1, 7, 1, 2, 1, 1, "cloth") v.dot(1, 6, 1, "cloth") b(5, 2, 0, 1, 2, 1, "gold-1") v.dot(5, 6, 4, "white")
		end,
	},
}
