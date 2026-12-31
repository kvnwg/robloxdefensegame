-- Furniture: the nursery for a baby dragon. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	DragonNest = { -- asleep at last. Walk softly
		Mount = "Floor", Size = { 13, 11, 8 }, Solid = { 1, 0, 1, 11, 4, 7 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			v.tube(0, 0, 0, 13, 3, 8, "brown", "y") v.tube(0, 1, 0, 13, 1, 8, "straw-1", "y") v.tube(1, 2, 1, 11, 1, 6, "straw", "y") v.dot(4, 2, 0, "straw") v.dot(9, 2, 0, "straw+1") v.dot(1, 2, 1, "straw+1") v.dot(11, 3, 5, "straw")
			-- the dragon, curled round an egg
			b(3, 3, 2, 7, 3, 4, "dragon") b(4, 6, 3, 5, 1, 2, "dragon") b(1, 3, 1, 4, 3, 3, "dragon") b(0, 3, 1, 2, 2, 2, "dragon+1") v.dot(0, 5, 1, "dragon-1") b(2, 5, 0, 1, 1, 1, "ink") v.cut(2, 5, 0, 1, 1, 1) b(2, 4, 1, 2, 1, 1, "ink") b(3, 6, 1, 1, 2, 1, "bone") b(3, 6, 3, 1, 2, 1, "bone")
			for _, x in ipairs({ 5, 7, 9 }) do v.dot(x, 7, 3, "accent") end b(9, 3, 1, 3, 2, 2, "dragon") b(7, 3, 0, 3, 1, 1, "dragon-1") v.dot(6, 3, 0, "accent") b(6, 5, 1, 3, 3, 1, "cloth") b(7, 8, 1, 3, 1, 1, "cloth") b(5, 4, 1, 1, 2, 1, "dragon-1")
			b(10, 3, 5, 2, 3, 2, "white") v.dot(10, 4, 5, "cloth") v.dot(11, 5, 5, "cloth") b(2, 3, 5, 2, 3, 2, "accent") v.dot(2, 4, 5, "white")
			b(0, 6, 1, 1, 1, 1, "grey+2") b(0, 8, 0, 1, 1, 1, "grey+3")
		end,
	},
	HatchingEgg = { -- somebody is deciding whether to come out
		Mount = "Floor", Size = { 9, 12, 8 }, Solid = { 1, 0, 1, 7, 8, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 9, 1, 8, "cloth") b(1, 1, 1, 7, 1, 6, "cloth+1") for _, x in ipairs({ 0, 8 }) do v.dot(x, 1, 0, "trim") v.dot(x, 1, 7, "trim") end
			v.ball(1, 1, 0, 7, 11, 8, "bone") b(2, 3, 1, 2, 2, 1, "teal") b(6, 5, 1, 1, 2, 2, "teal") b(1, 5, 3, 1, 2, 2, "teal") b(3, 9, 1, 2, 1, 2, "teal") b(6, 2, 2, 2, 1, 2, "teal")
			b(2, 7, 0, 5, 2, 2, "ink") v.cut(2, 7, 0, 5, 2, 1) v.dot(3, 8, 1, "yellow") v.dot(5, 8, 1, "yellow") v.dot(2, 9, 1, "ink") v.dot(6, 6, 0, "ink") v.dot(4, 6, 0, "ink") v.dot(5, 5, 0, "ink")
		end,
	},
	SingedCrib = { -- the third crib this month
		Mount = "Floor", Size = { 12, 13, 7 }, Solid = { 0, 0, 0, 12, 8, 7 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 9, 1, "wood") b(11, 0, 0, 1, 9, 1, "wood") b(0, 0, 6, 1, 10, 1, "wood") b(11, 0, 6, 1, 10, 1, "wood") b(0, 1, 1, 12, 1, 5, "wood-1") b(0, 1, 0, 12, 2, 1, "wood") b(0, 1, 6, 12, 2, 1, "wood") b(0, 7, 0, 12, 1, 1, "wood+1") b(0, 7, 6, 12, 1, 1, "wood+1") b(0, 7, 1, 1, 1, 5, "wood+1") b(11, 7, 1, 1, 1, 5, "wood+1")
			for _, x in ipairs({ 2, 4, 6, 8, 10 }) do b(x, 3, 0, 1, 4, 1, "white") b(x, 3, 6, 1, 4, 1, "white") end b(8, 5, 0, 1, 3, 1, "ink") b(10, 6, 0, 1, 2, 1, "ink") v.cut(8, 3, 0, 1, 2, 1) b(9, 7, 0, 1, 1, 1, "ink")
			b(1, 2, 1, 10, 2, 5, "cloth") b(1, 4, 1, 3, 1, 5, "white")
			b(4, 4, 2, 4, 3, 3, "dragon") b(3, 7, 1, 4, 4, 4, "dragon") b(3, 7, 0, 4, 2, 1, "dragon+1") v.dot(3, 9, 1, "white") v.dot(6, 9, 1, "white") b(3, 9, 0, 1, 1, 1, "ink") b(6, 9, 0, 1, 1, 1, "ink") b(3, 11, 3, 1, 2, 1, "bone") b(6, 11, 3, 1, 2, 1, "bone") v.dot(4, 8, 0, "ink") v.dot(5, 8, 0, "ink")
			b(4, 11, 2, 2, 1, 2, "accent") v.dot(9, 8, 0, "fire") b(8, 9, 1, 1, 1, 1, "grey+2")
		end,
	},
	RockingDragon = {
		Mount = "Floor", Size = { 13, 13, 5 }, Solid = { 2, 0, 1, 9, 7, 3 },
		Draw = function(v)
			local b = v.box
			for _, z in ipairs({ 0, 4 }) do b(2, 0, z, 9, 1, 1, "wood-1") b(0, 1, z, 3, 1, 1, "wood-1") b(10, 1, z, 3, 1, 1, "wood-1") b(4, 1, z, 1, 4, 1, "red-1") b(9, 1, z, 1, 4, 1, "red-1") end
			b(3, 4, 1, 8, 3, 3, "red") b(3, 4, 1, 8, 1, 3, "accent") b(6, 7, 1, 3, 1, 3, "cloth-1") b(2, 6, 1, 3, 4, 3, "red") b(0, 8, 1, 4, 3, 3, "red") b(0, 8, 1, 2, 1, 3, "red+2") v.dot(2, 10, 1, "ink") v.dot(0, 9, 1, "ink") b(3, 11, 1, 1, 2, 1, "white") b(3, 11, 3, 1, 2, 1, "white") b(2, 9, 0, 1, 1, 5, "wood-2")
			b(5, 7, 0, 1, 3, 1, "accent") b(6, 8, 0, 2, 2, 1, "accent") b(5, 7, 4, 1, 3, 1, "accent") b(6, 8, 4, 2, 2, 1, "accent") b(11, 6, 2, 1, 3, 1, "red") b(12, 8, 2, 1, 2, 1, "accent") v.dot(4, 10, 2, "accent") v.dot(5, 8, 2, "accent")
		end,
	},
	BlockTower = {
		Mount = "Floor", Size = { 9, 12, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 3, 3, 3, "red") b(3, 0, 1, 3, 3, 3, "blue") b(1, 3, 0, 3, 3, 3, "yellow") b(2, 6, 1, 3, 3, 3, "green") b(2, 9, 1, 2, 2, 2, "pink") v.dot(2, 11, 1, "white")
			v.front(0, 0, 0, { "w.w", "www", ".w." }, { w = "white" }) v.dot(4, 1, 1, "white") v.dot(2, 4, 0, "ink") b(2, 7, 1, 1, 1, 1, "white") b(4, 7, 1, 1, 1, 1, "white")
			v.ball(5, 0, 0, 4, 4, 4, "orange") b(5, 1, 0, 4, 1, 4, "white") v.cut(5, 1, 0, 1, 1, 1) v.cut(8, 1, 0, 1, 1, 1) v.cut(8, 1, 3, 1, 1, 1)
		end,
	},
	StarMobile = { -- sheep, moon, sheep, star
		Mount = "Ceiling", Size = { 10, 7, 10 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(4, 5, 4, 1, 2, 1, "white") b(0, 5, 4, 10, 1, 1, "wood+1") b(4, 5, 0, 1, 1, 10, "wood+1")
			v.dot(0, 4, 4, "white") b(0, 2, 3, 2, 2, 3, "white") v.dot(0, 3, 3, "ink") v.dot(9, 4, 4, "white") b(8, 2, 3, 2, 2, 3, "white") v.dot(9, 3, 3, "ink")
			v.dot(4, 4, 0, "white") v.front(3, 1, 0, { ".mm", "mm.", ".mm" }, { m = "star" }) v.dot(4, 4, 9, "white") b(3, 2, 9, 3, 1, 1, "flame") b(4, 1, 9, 1, 3, 1, "flame") b(4, 3, 4, 1, 2, 1, "white") b(4, 2, 4, 1, 1, 1, "cloth")
		end,
	},
}
