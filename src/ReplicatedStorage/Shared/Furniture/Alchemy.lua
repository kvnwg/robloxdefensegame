-- Furniture: the alchemist's lab. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	AlchemyBench = { -- green goes through the pipe and comes out purple. Nobody knows why
		Mount = "Floor", Size = { 14, 23, 7 }, Solid = { 0, 0, 0, 14, 7, 7 }, Spot = "Middle", Tops = { { 0, 7, 1, 3, 4 } }, Cover = true,
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 14, 7, 6, "wood-1") b(0, 6, 0, 14, 1, 7, "wood") b(1, 1, 1, 12, 1, 5, "wood-1") b(2, 2, 2, 3, 2, 3, "accent") b(2, 4, 3, 2, 1, 2, "soil") b(6, 2, 1, 5, 1, 3, "cloth") b(6, 3, 1, 4, 1, 3, "paper") b(6, 4, 2, 4, 1, 2, "red-1") b(12, 2, 2, 1, 3, 1, "goo")
			b(0, 7, 6, 14, 12, 1, "wood-2") b(0, 19, 3, 14, 1, 4, "wood+1") b(0, 20, 6, 14, 1, 1, "wood-1") b(0, 7, 6, 1, 13, 1, "wood-1") b(13, 7, 6, 1, 13, 1, "wood-1") b(1, 12, 5, 2, 3, 1, "paper") b(1, 13, 5, 1, 1, 1, "red") b(2, 14, 5, 1, 1, 1, "ink")
			-- the burner and the big flask
			b(4, 7, 1, 5, 1, 5, "iron") b(5, 8, 2, 3, 1, 3, "fire") for _, x in ipairs({ 4, 8 }) do for _, z in ipairs({ 1, 5 }) do b(x, 8, z, 1, 1, 1, "iron") end end
			v.ball(3, 9, 0, 7, 7, 6, "goo") b(4, 14, 1, 5, 1, 4, "sky") b(5, 15, 2, 3, 1, 2, "sky") b(6, 16, 2, 1, 2, 2, "sky") b(4, 12, 0, 1, 1, 1, "goo+2") b(5, 11, 0, 1, 2, 1, "white") v.dot(7, 12, 0, "goo+3")
			-- the pipe, round and round, into the jar
			b(6, 18, 2, 6, 1, 2, "copper") b(11, 11, 2, 1, 7, 2, "copper-1") for y = 12, 16, 2 do b(10, y, 1, 3, 1, 4, "copper") end
			b(10, 7, 1, 4, 3, 4, "violet") b(10, 10, 1, 4, 1, 4, "sky") b(9, 7, 0, 1, 1, 1, "paper")
			-- the shelf
			b(1, 20, 4, 2, 2, 2, "goo") b(1, 22, 4, 1, 1, 1, "wood-1") b(4, 20, 4, 3, 2, 2, "bone") b(4, 21, 4, 1, 1, 1, "ink") b(6, 21, 4, 1, 1, 1, "ink") b(8, 20, 4, 1, 3, 1, "heart") b(10, 20, 4, 2, 2, 2, "accent") b(12, 20, 5, 1, 2, 1, "sky")
		end,
	},
	Cauldron = { -- the frog is the test subject and also the assistant
		Mount = "Floor", Size = { 8, 12, 8 }, Solid = { 0, 0, 0, 8, 7, 8 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 6, 1, 1, "wood-1") b(2, 0, 3, 4, 1, 1, "wood-2") b(1, 0, 6, 6, 1, 1, "wood-1") b(3, 0, 0, 1, 1, 8, "wood") b(2, 1, 0, 4, 1, 3, "fire") b(3, 1, 0, 1, 1, 1, "flame") v.dot(4, 2, 0, "flame")
			v.tube(1, 1, 1, 6, 1, 6, "soot", "y") v.tube(0, 2, 0, 8, 4, 8, "soot", "y") v.tube(1, 6, 1, 6, 1, 6, "soot+1", "y") v.tube(2, 6, 2, 4, 1, 4, "goo", "y") b(3, 1, 0, 2, 1, 1, "fire") b(2, 1, 1, 4, 1, 1, "fire")
			b(3, 7, 2, 1, 1, 1, "goo") b(5, 7, 3, 1, 1, 1, "white") v.dot(5, 7, 2, "ink") v.dot(4, 8, 3, "goo") v.dot(4, 7, 3, "goo")
			b(5, 7, 5, 1, 5, 1, "wood+1") b(0, 4, 3, 1, 1, 2, "trim") b(7, 4, 3, 1, 1, 2, "trim") b(3, 3, 0, 2, 2, 1, "trim") v.dot(3, 4, 0, "ink") v.dot(4, 4, 0, "ink")
			b(0, 7, 2, 3, 2, 3, "green") v.dot(1, 6, 3, "soot+1") b(0, 6, 3, 1, 1, 2, "soot+1") b(0, 9, 2, 1, 1, 1, "white") v.dot(2, 9, 2, "white") b(0, 7, 2, 3, 1, 1, "green+2") v.dot(0, 9, 3, "green") v.dot(2, 9, 3, "green")
		end,
	},
	SpecimenShelf = { -- a brain with a bow, a tentacle that waves, an eye that follows
		Mount = "Floor", Size = { 9, 17, 5 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 17, 5, "wood") b(8, 0, 0, 1, 17, 5, "wood") b(0, 0, 4, 9, 17, 1, "wood-3") for _, y in ipairs({ 0, 6, 11, 16 }) do b(0, y, 0, 9, 1, 5, "wood+1") end
			b(1, 1, 0, 4, 4, 4, "sky-1") b(2, 2, 0, 2, 2, 1, "pink") v.dot(2, 4, 0, "red") b(1, 5, 0, 4, 1, 4, "wood-1") b(3, 3, 0, 1, 1, 1, "pink-1")
			b(6, 1, 0, 2, 3, 3, "goo") b(6, 4, 1, 2, 1, 2, "wood-1")
			b(1, 7, 1, 3, 3, 3, "sky-1") b(2, 7, 1, 1, 2, 1, "purple") v.dot(3, 8, 1, "purple") b(1, 10, 1, 3, 1, 3, "wood-1") b(5, 7, 1, 3, 3, 3, "white") b(6, 8, 0, 1, 1, 1, "ink") b(5, 8, 1, 3, 1, 1, "teal")
			b(1, 12, 1, 2, 3, 2, "heart") b(4, 12, 1, 1, 3, 2, "accent") b(6, 12, 1, 2, 2, 2, "bone") v.dot(6, 13, 0, "ink") v.dot(7, 13, 0, "ink") v.cut(6, 13, 0, 2, 1, 1) v.dot(6, 13, 1, "ink") v.dot(7, 13, 1, "bone") v.dot(7, 12, 1, "bone-1")
		end,
	},
	GlowShrooms = { -- somebody has put a door in the big one
		Mount = "Floor", Size = { 6, 11, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "soil") b(0, 1, 0, 6, 1, 5, "leaf") v.cut(0, 1, 0, 1, 1, 1) v.cut(5, 1, 0, 1, 1, 2)
			b(1, 2, 1, 3, 4, 3, "white") b(2, 2, 0, 1, 2, 1, "wood") b(2, 2, 1, 1, 2, 1, "wood") v.cut(2, 2, 0, 1, 2, 1) v.dot(1, 5, 1, "flame")
			b(0, 6, 0, 5, 2, 5, "red") v.cut(0, 6, 0, 1, 1, 1) b(1, 8, 1, 3, 1, 3, "red") v.dot(1, 7, 0, "white") v.dot(3, 6, 0, "white") v.dot(0, 7, 2, "white") v.dot(4, 7, 3, "white") v.dot(2, 8, 1, "white") v.dot(3, 9, 3, "grey") b(3, 9, 3, 1, 2, 1, "grey")
			b(5, 2, 2, 1, 2, 1, "white") b(4, 4, 1, 2, 1, 3, "goo") b(5, 5, 2, 1, 1, 1, "goo") b(0, 2, 0, 1, 1, 1, "white") v.dot(0, 3, 0, "goo") v.dot(4, 2, 0, "spark") v.dot(5, 2, 4, "spark")
		end,
	},
	PotionShelf = {
		Mount = "Wall", Size = { 7, 15, 3 }, At = 4.3,
		Draw = function(v)
			local b = v.box
			for _, y in ipairs({ 0, 5, 10 }) do b(0, y, 0, 7, 1, 3, "wood") end b(0, 0, 2, 7, 14, 1, "wood-2") b(0, 0, 2, 1, 14, 1, "wood-1") b(6, 0, 2, 1, 14, 1, "wood-1")
			local function flask(x, y, c, w) b(x, y, 0, w, 2, 2, c) b(x + w // 2, y + 2, 0, 1, 1, 1, "sky") v.dot(x + w // 2, y + 3, 0, "wood+2") end
			flask(0, 1, "goo", 3) flask(4, 1, "heart", 2) v.dot(6, 1, 0, "bone")
			flask(1, 6, "violet", 2) b(4, 6, 0, 1, 2, 1, "flame") v.dot(4, 8, 0, "wood+2") b(6, 6, 0, 1, 3, 1, "teal")
			b(0, 11, 0, 2, 2, 2, "bone") v.dot(1, 11, 0, "bone-1") v.dot(1, 12, 0, "ink") v.dot(0, 12, 0, "ink") v.dot(0, 11, 0, "bone-1") flask(3, 11, "spark", 3)
		end,
	},
	HerbRack = { -- the third bundle is a bat
		Mount = "Ceiling", Size = { 12, 6, 4 }, Hold = { 10, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(0, 5, 1, 12, 1, 1, "wood")
			b(1, 4, 1, 1, 1, 1, "straw") b(0, 1, 0, 3, 3, 3, "leaf") b(0, 1, 0, 1, 1, 1, "leaf-1") b(4, 4, 1, 1, 1, 1, "straw") b(3, 2, 1, 2, 2, 2, "purple") b(4, 1, 1, 1, 1, 1, "purple-1")
			b(6, 2, 0, 2, 3, 2, "soot") b(5, 1, 0, 1, 3, 2, "purple-2") b(8, 1, 0, 1, 3, 2, "purple-2") v.dot(6, 1, 0, "soot") v.dot(7, 1, 0, "soot") v.dot(6, 2, 0, "yellow") v.dot(7, 2, 0, "yellow")
			b(10, 3, 1, 1, 2, 1, "straw") b(9, 2, 0, 3, 2, 3, "red") b(10, 1, 1, 1, 1, 1, "white")
		end,
	},
}
