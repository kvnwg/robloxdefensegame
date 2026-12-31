-- Furniture: the treasury. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	GoldPile = { -- somebody went in for the crown and nearly made it out
		Mount = "Floor", Size = { 14, 11, 8 }, Solid = { 2, 0, 1, 10, 5, 7 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 1, 8, "gold-1") b(1, 1, 0, 12, 1, 8, "gold") b(2, 2, 1, 10, 1, 7, "gold+1") b(3, 3, 2, 8, 1, 6, "gold") b(4, 4, 3, 6, 1, 5, "gold+1") b(5, 5, 4, 4, 1, 4, "gold")
			v.cut(0, 0, 0, 1, 1, 2) v.cut(13, 0, 0, 1, 1, 1) v.cut(1, 1, 0, 2, 1, 1) v.cut(12, 1, 0, 1, 1, 3) v.cut(10, 3, 2, 1, 1, 2)
			-- crown
			b(5, 6, 4, 4, 1, 4, "trim+1") b(5, 7, 4, 4, 1, 4, "trim+1") v.cut(6, 6, 5, 2, 2, 2) for _, p in ipairs({ { 5, 4 }, { 8, 4 }, { 5, 7 }, { 8, 7 } }) do b(p[1], 8, p[2], 1, 1, 1, "trim+1") end b(6, 7, 4, 2, 1, 1, "red")
			-- the arm
			b(11, 2, 3, 1, 5, 1, "bone") b(10, 6, 3, 3, 1, 1, "bone") v.dot(10, 7, 3, "bone") v.dot(12, 7, 3, "bone") v.dot(11, 7, 3, "gold+2") v.dot(11, 8, 3, "gold+2") v.dot(11, 4, 3, "bone-2")
			-- sword, goblet, gems
			b(3, 3, 4, 1, 7, 1, "steel+1") b(2, 8, 4, 3, 1, 1, "trim-1") b(3, 9, 4, 1, 2, 1, "purple") b(2, 2, 1, 1, 1, 1, "heart") b(6, 2, 0, 1, 1, 1, "spark") b(8, 4, 2, 2, 1, 1, "goo") b(9, 2, 0, 2, 1, 1, "violet") b(12, 1, 5, 1, 2, 2, "accent")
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
		Mount = "Floor", Size = { 8, 9, 9 }, Solid = { 1, 1, 1, 6, 7, 7 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 2, 2, 2, 2, "pink-1") b(5, 0, 2, 2, 2, 2, "pink-1") b(1, 0, 6, 2, 2, 2, "pink-1") b(5, 0, 6, 2, 2, 2, "pink-1")
			v.ball(0, 1, 1, 8, 8, 8, "pink") b(2, 3, 0, 4, 2, 2, "pink+1") v.dot(3, 4, 0, "pink-2") v.dot(4, 4, 0, "pink-2") b(1, 5, 1, 2, 2, 1, "white") b(5, 5, 1, 2, 2, 1, "white") v.dot(2, 5, 0, "ink") v.dot(5, 5, 0, "ink")
			b(0, 7, 2, 2, 2, 1, "pink-1") b(6, 7, 2, 2, 2, 1, "pink-1") b(3, 8, 4, 2, 1, 3, "ink") b(3, 8, 4, 1, 1, 3, "gold")
			v.dot(1, 4, 1, "sky")
		end,
	},
	GemPedestal = {
		Mount = "Floor", Size = { 6, 14, 6 }, Solid = { 0, 0, 0, 6, 7, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 6, "rock-1") b(1, 1, 1, 4, 5, 4, "rock") b(1, 3, 1, 4, 1, 4, "rock-1") b(0, 6, 0, 6, 1, 6, "rock+1") b(1, 7, 1, 4, 1, 4, "cloth") v.dot(1, 7, 1, "trim") v.dot(4, 7, 1, "trim") v.dot(1, 7, 4, "trim") v.dot(4, 7, 4, "trim")
			local gem, deep = v.pick("purple", "heart", "glow"), v.pick("purple-1", "ember", "star")
			b(2, 9, 2, 2, 1, 2, deep) b(1, 10, 1, 4, 2, 4, gem) b(2, 12, 2, 2, 1, 2, deep) b(2, 10, 0, 2, 2, 1, deep) b(2, 10, 5, 2, 2, 1, deep) b(2, 8, 2, 2, 1, 2, gem) b(1, 11, 1, 1, 1, 1, "white")
		end,
	},
	DuckScales = { -- one rubber duck outweighs the lot
		Mount = "Floor", Size = { 12, 14, 5 },
		Draw = function(v)
			local b = v.box
			b(4, 0, 0, 4, 1, 5, "wood-1") b(5, 1, 1, 2, 1, 3, "trim") b(5, 2, 2, 2, 9, 1, "trim") b(5, 11, 1, 2, 2, 3, "trim+1") v.dot(5, 13, 2, "red") v.dot(6, 13, 2, "red")
			b(2, 11, 2, 4, 1, 1, "trim") b(1, 12, 2, 2, 1, 1, "trim") b(6, 10, 2, 3, 1, 1, "trim") b(9, 9, 2, 2, 1, 1, "trim")
			b(1, 8, 2, 1, 4, 1, "iron") b(10, 5, 2, 1, 4, 1, "iron") b(0, 7, 0, 4, 1, 5, "trim+1") b(8, 4, 0, 4, 1, 5, "trim+1")
			b(0, 8, 1, 4, 1, 3, "gold") b(0, 9, 1, 1, 1, 2, "gold+1") b(2, 9, 1, 2, 1, 2, "gold+1") v.dot(2, 10, 1, "gold")
			b(9, 5, 1, 3, 2, 3, "yellow") b(8, 6, 1, 2, 2, 2, "yellow+1") v.dot(8, 7, 0, "ink") b(8, 6, 0, 1, 1, 1, "orange") v.cut(8, 7, 0, 1, 1, 1) v.dot(8, 7, 1, "ink")
		end,
	},
	VaultDoor = { -- there is nothing behind it but wall. Don't tell the thieves
		Mount = "Wall", Size = { 12, 12, 3 }, At = 3.2,
		Draw = function(v)
			v.tube(0, 0, 2, 12, 12, 1, "iron", "z") v.tube(1, 1, 1, 10, 10, 1, "steel", "z") v.tube(3, 3, 1, 6, 6, 1, "steel-1", "z") v.tube(4, 4, 0, 4, 4, 1, "trim", "z") v.box(5, 5, 0, 2, 2, 1, "iron")
			for _, p in ipairs({ { 5, 1 }, { 6, 10 }, { 1, 6 }, { 10, 5 }, { 2, 2 }, { 9, 9 }, { 2, 9 }, { 9, 2 } }) do v.dot(p[1], p[2], 1, "trim") end
			v.box(3, 5, 0, 1, 2, 1, "trim") v.box(8, 5, 0, 1, 2, 1, "trim") v.box(5, 8, 0, 2, 1, 1, "trim") v.box(5, 3, 0, 2, 1, 1, "trim")
		end,
	},
}
