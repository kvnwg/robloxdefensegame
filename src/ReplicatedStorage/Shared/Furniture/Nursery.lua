-- Furniture: the nursery for a baby dragon. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	DragonNest = { -- asleep at last. Walk softly
		Mount = "Floor", Size = { 14, 15, 13 }, Solid = { 0, 0, 1, 14, 5, 12 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			v.tube(0, 0, 0, 14, 4, 13, "brown", "y") v.tube(0, 1, 0, 14, 1, 13, "straw-1", "y") v.tube(0, 3, 0, 14, 1, 13, "straw-1", "y") v.tube(1, 3, 1, 12, 1, 11, "straw", "y") b(4, 2, 0, 2, 1, 1, "straw+1") b(10, 1, 0, 1, 2, 1, "straw") b(12, 4, 9, 1, 1, 2, "straw") b(1, 4, 10, 2, 1, 1, "straw+1") b(3, 0, 0, 1, 2, 1, "brown-1")
			-- the dragon, curled round her eggs
			b(4, 4, 6, 7, 5, 5, "dragon") b(5, 9, 7, 5, 1, 3, "dragon") for _, x in ipairs({ 5, 7, 9 }) do b(x, 10, 8, 1, 1, 1, "accent") end b(3, 4, 7, 1, 3, 3, "dragon")
			b(1, 4, 2, 6, 5, 5, "dragon") b(1, 4, 1, 4, 3, 1, "dragon+2") b(1, 5, 1, 1, 1, 1, "dragon-2") b(4, 5, 1, 1, 1, 1, "dragon-2") b(1, 7, 1, 2, 1, 1, "dragon-2") b(4, 7, 1, 2, 1, 1, "dragon-2") v.cut(1, 7, 1, 5, 1, 1) b(1, 7, 2, 2, 1, 1, "ink") b(5, 7, 2, 2, 1, 1, "ink") for _, x in ipairs({ 1, 5 }) do b(x + x // 5, 9, 4, 1, 2, 2, "bone") b(x + x // 5, 11, 5, 1, 1, 1, "bone-1") end b(3, 9, 3, 2, 1, 2, "accent")
			b(11, 4, 4, 3, 3, 4, "dragon") b(9, 4, 2, 4, 2, 3, "dragon-1") b(7, 4, 1, 3, 1, 2, "dragon-1") b(7, 5, 1, 1, 1, 1, "accent") b(7, 6, 1, 1, 1, 1, "accent")
			b(8, 9, 5, 1, 5, 1, "dragon-1") b(9, 8, 4, 4, 4, 1, "cloth") b(9, 12, 4, 4, 1, 1, "dragon-1") b(13, 9, 4, 1, 3, 1, "dragon-1") b(10, 8, 4, 1, 4, 1, "cloth-1") b(9, 13, 4, 2, 1, 1, "dragon-1") b(9, 7, 4, 1, 1, 1, "cloth")
			b(8, 5, 3, 3, 4, 2, "white") b(9, 9, 3, 1, 1, 1, "white") b(8, 6, 3, 1, 1, 1, "cloth") b(10, 7, 3, 1, 1, 1, "cloth") b(11, 6, 2, 2, 3, 2, "accent") b(11, 7, 2, 1, 1, 1, "white")
			b(0, 8, 0, 1, 1, 1, "grey+2") b(0, 10, 0, 1, 2, 1, "grey+3") b(0, 13, 0, 2, 2, 1, "white")
		end,
	},
	HatchingEgg = { -- it has decided to keep the hat
		Mount = "Floor", Size = { 8, 13, 7 }, Solid = { 0, 0, 0, 8, 7, 7 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 8, 1, 7, "cloth") b(1, 1, 1, 6, 1, 5, "cloth+1") for _, x in ipairs({ 0, 7 }) do v.dot(x, 1, 0, "trim") v.dot(x, 1, 6, "trim") end
			b(1, 2, 1, 6, 4, 5, "bone") b(2, 2, 0, 4, 3, 7, "bone") v.cut(2, 2, 0, 4, 1, 1) b(1, 6, 1, 1, 1, 1, "bone") b(3, 6, 1, 1, 1, 1, "bone") b(6, 6, 1, 1, 2, 1, "bone") b(1, 6, 5, 6, 1, 1, "bone") b(1, 6, 3, 1, 1, 1, "bone") b(6, 6, 3, 1, 1, 1, "bone")
			b(2, 3, 0, 2, 1, 1, "teal") v.dot(5, 4, 0, "teal") v.dot(1, 4, 1, "teal") v.dot(1, 3, 3, "teal") b(6, 3, 3, 1, 2, 2, "teal") v.dot(1, 5, 4, "teal")
			b(2, 6, 2, 4, 5, 3, "dragon") b(2, 7, 1, 4, 2, 1, "dragon+2") b(2, 9, 1, 1, 1, 1, "white") b(5, 9, 1, 1, 1, 1, "white") b(2, 10, 1, 1, 1, 1, "ink") v.cut(2, 10, 1, 1, 1, 1) v.dot(2, 9, 1, "ink") v.dot(5, 9, 1, "ink") b(3, 9, 1, 2, 1, 1, "dragon") v.dot(3, 8, 1, "dragon-2") v.dot(4, 8, 1, "dragon-2") v.dot(3, 7, 0, "pink") b(2, 10, 2, 1, 1, 1, "white") b(5, 10, 2, 1, 1, 1, "white")
			b(1, 11, 1, 6, 1, 5, "bone") b(2, 12, 2, 4, 1, 3, "bone") v.dot(1, 10, 2, "bone") v.dot(6, 10, 3, "bone") v.dot(3, 11, 1, "teal") v.dot(4, 12, 2, "teal") v.dot(1, 11, 4, "teal") v.cut(3, 7, 0, 1, 1, 1)
			b(1, 5, 0, 1, 1, 1, "dragon") b(6, 6, 0, 1, 1, 1, "dragon")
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
		Mount = "Ceiling", Size = { 10, 6, 10 }, Hold = { 1, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(4, 3, 4, 1, 3, 1, "white") b(0, 3, 4, 10, 1, 1, "wood+1") b(4, 3, 0, 1, 1, 10, "wood+1")
			b(0, 1, 3, 2, 2, 3, "white") v.dot(0, 2, 3, "ink") b(8, 1, 3, 2, 2, 3, "white") v.dot(9, 2, 3, "ink")
			v.front(3, 0, 0, { ".mm", "mm.", ".mm" }, { m = "star" }) b(3, 1, 9, 3, 1, 1, "flame") b(4, 0, 9, 1, 3, 1, "flame") b(4, 2, 4, 1, 1, 1, "white") b(4, 1, 4, 1, 1, 1, "cloth")
		end,
	},
	JackInTheBox = { -- it goes off every night at three
		Mount = "Floor", Size = { 6, 15, 5 }, Solid = { 0, 0, 0, 6, 5, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 5, 5, 5, "blue") b(0, 0, 0, 5, 1, 5, "yellow") b(0, 4, 0, 5, 1, 5, "yellow") v.cut(1, 4, 1, 3, 1, 3) b(1, 4, 1, 3, 1, 3, "ink") v.front(1, 1, 0, { ".s.", "sss", "s.s" }, { s = "star" }) v.dot(1, 1, 0, "yellow") v.front(1, 1, 0, { ".y.", "yyy", "y.y" }, { y = "yellow" }) b(5, 2, 2, 1, 1, 1, "red") v.dot(5, 3, 2, "red") b(0, 5, 4, 5, 3, 1, "blue") b(1, 6, 4, 3, 1, 1, "yellow")
			b(2, 5, 2, 1, 1, 1, "white") b(1, 6, 2, 2, 1, 1, "red") b(2, 7, 2, 1, 1, 1, "white") b(1, 8, 1, 3, 1, 3, "red") b(1, 9, 1, 3, 3, 3, "skin") v.dot(1, 11, 1, "ink") v.dot(3, 11, 1, "ink") v.dot(2, 10, 0, "red") v.dot(1, 9, 1, "red") v.dot(2, 9, 1, "red") v.dot(3, 9, 1, "red") b(0, 10, 2, 1, 2, 1, "orange") b(4, 10, 2, 1, 2, 1, "orange") b(1, 12, 1, 3, 1, 3, "purple") b(2, 13, 2, 1, 1, 1, "purple") v.dot(2, 14, 2, "yellow")
		end,
	},
}
