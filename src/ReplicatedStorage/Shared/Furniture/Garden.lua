-- Furniture: the garden room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	FlowerBed = { -- the gnome does the weeding. The snail is on the other side
		Mount = "Floor", Size = { 14, 19, 11 }, Solid = { 0, 0, 0, 14, 5, 11 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 4, 11, "wood") b(0, 1, 0, 14, 1, 11, "wood+1") b(1, 3, 1, 12, 1, 9, "soil") b(1, 4, 1, 12, 1, 9, "leaf") for _, x in ipairs({ 0, 13 }) do for _, z in ipairs({ 0, 10 }) do b(x, 0, z, 1, 5, 1, "wood-1") end end
			local function tulip(x, z, h, c) b(x, 5, z, 1, h, 1, "leaf+1") b(x, 5 + h, z, 1, 2, 1, c) b(x - 1, 6 + h, z, 1, 1, 1, c) b(x + 1, 6 + h, z, 1, 1, 1, c) end
			tulip(2, 2, 2, "red") tulip(5, 5, 4, "yellow") tulip(12, 2, 3, "pink") tulip(2, 6, 4, "purple") tulip(11, 6, 4, "accent") b(5, 5, 1, 2, 1, 2, "leaf-1") b(10, 5, 4, 2, 1, 1, "leaf-1") b(3, 5, 4, 1, 2, 1, "leaf-1")
			-- an arch of roses at the back
			for _, x in ipairs({ 1, 12 }) do b(x, 5, 9, 1, 11, 1, "white-1") b(x, 7, 9, 1, 3, 2, "leaf") b(x, 12, 9, 1, 3, 2, "leaf-1") end b(2, 15, 9, 10, 2, 1, "leaf") b(1, 16, 9, 12, 1, 2, "leaf") b(3, 17, 9, 8, 1, 1, "leaf-1") b(5, 18, 9, 4, 1, 1, "leaf") for _, x in ipairs({ 4, 9 }) do b(x, 5, 10, 1, 10, 1, "white-1") end b(2, 10, 10, 10, 1, 1, "white-1")
			for i, p in ipairs({ { 1, 8 }, { 12, 13 }, { 3, 16 }, { 7, 17 }, { 10, 16 }, { 1, 13 }, { 12, 8 }, { 5, 15 } }) do b(p[1], p[2], 8, i % 3 == 0 and 2 or 1, 1, 1, i % 2 == 0 and "red" or "pink") end
			-- the gnome
			b(7, 5, 1, 3, 3, 3, "cloth") b(7, 6, 0, 3, 3, 1, "white") b(7, 8, 1, 3, 2, 3, "skin") b(7, 10, 1, 3, 1, 3, "red") b(8, 11, 1, 2, 2, 2, "red") v.dot(8, 13, 1, "red") v.dot(7, 9, 1, "ink") v.dot(9, 9, 1, "ink") v.dot(8, 9, 0, "pink") b(10, 5, 1, 1, 6, 1, "wood+2") b(10, 10, 0, 1, 1, 2, "steel")
			b(3, 4, 0, 2, 1, 1, "accent") v.dot(5, 4, 0, "tan") v.dot(3, 5, 0, "accent-1")
		end,
	},
	SmilingSunflower = {
		Mount = "Floor", Size = { 9, 18, 5 }, Solid = { 2, 0, 0, 5, 5, 5 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 0, 5, 1, 5, "cloth-1") b(2, 1, 0, 5, 3, 5, "cloth") b(2, 3, 0, 5, 1, 5, "accent") b(3, 4, 1, 3, 1, 3, "soil") b(4, 4, 2, 1, 7, 1, "leaf") b(2, 6, 2, 2, 1, 1, "leaf+1") b(1, 7, 2, 2, 1, 1, "leaf+1") b(5, 8, 2, 2, 1, 1, "leaf+1") b(6, 9, 2, 2, 1, 1, "leaf+1")
			v.front(0, 9, 1, { "..y.y.y..", ".yyyyyyy.", "yybbbbbyy", ".ybibiby.", "yybbbbbyy", ".ybiiiby.", "yybbbbbyy", ".yyyyyyy.", "..y.y.y.." }, { y = "yellow", b = "brown", i = "ink" })
			b(2, 11, 2, 5, 5, 1, "yellow-2")
		end,
	},
	SnapPlant = { -- the other boot is still being looked for
		Mount = "Floor", Size = { 9, 15, 8 }, Solid = { 1, 0, 1, 7, 6, 7 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 2, 5, 4, 5, "rock-1") b(1, 3, 1, 7, 1, 7, "rock") b(2, 4, 2, 5, 1, 5, "soil") b(4, 5, 4, 1, 4, 2, "leaf") b(1, 5, 3, 3, 1, 2, "leaf-1") b(5, 5, 4, 3, 1, 2, "leaf-1") b(0, 6, 3, 2, 1, 2, "leaf") b(7, 6, 4, 2, 1, 2, "leaf")
			b(1, 8, 1, 7, 2, 6, "purple") b(1, 12, 2, 7, 3, 5, "purple") b(1, 10, 6, 7, 2, 1, "purple-1") b(2, 10, 1, 5, 1, 5, "red-1") b(2, 11, 2, 5, 1, 4, "red-2")
			for _, x in ipairs({ 1, 3, 5, 7 }) do v.dot(x, 10, 1, "white") v.dot(x, 11, 2, "white") end b(2, 13, 1, 1, 1, 1, "goo") b(6, 13, 1, 1, 1, 1, "goo") v.dot(4, 14, 3, "goo") v.dot(4, 13, 2, "goo-1")
			b(4, 10, 0, 2, 1, 3, "brown-1") b(4, 11, 1, 2, 1, 1, "brown-1") v.dot(4, 10, 0, "brown+1") v.dot(5, 10, 0, "brown+1")
		end,
	},
	FrogFountain = {
		Mount = "Floor", Size = { 16, 13, 16 }, Solid = { 0, 0, 0, 16, 4, 16 }, Island = true,
		Draw = function(v)
			local b = v.box
			v.tube(0, 0, 0, 16, 3, 16, "rock", "y") v.tube(0, 3, 0, 16, 1, 16, "rock+1", "y") v.tube(1, 3, 1, 14, 1, 14, "water", "y") v.tube(5, 3, 5, 6, 2, 6, "rock-1", "y") v.tube(4, 5, 4, 8, 1, 8, "rock+1", "y")
			b(5, 6, 6, 6, 3, 5, "green") b(5, 6, 5, 6, 1, 1, "green+2") b(5, 9, 6, 2, 2, 2, "green") b(9, 9, 6, 2, 2, 2, "green") b(5, 10, 5, 2, 1, 1, "white") b(9, 10, 5, 2, 1, 1, "white") b(6, 10, 5, 1, 1, 1, "ink") b(9, 10, 5, 1, 1, 1, "ink") b(5, 8, 5, 6, 1, 1, "green+3") b(5, 7, 5, 6, 1, 1, "green-2") b(4, 6, 5, 1, 1, 3, "green-1") b(11, 6, 5, 1, 1, 3, "green-1")
			b(6, 9, 8, 4, 2, 3, "trim") v.cut(7, 10, 9, 2, 1, 1) b(6, 11, 8, 1, 1, 1, "trim") b(9, 11, 8, 1, 1, 1, "trim") b(6, 11, 10, 1, 1, 1, "trim") b(9, 11, 10, 1, 1, 1, "trim") v.dot(6, 12, 8, "red") v.dot(9, 12, 8, "red")
			b(7, 7, 3, 2, 1, 2, "sky") b(7, 4, 2, 2, 4, 1, "sky") b(6, 4, 2, 4, 1, 1, "white")
			b(2, 4, 5, 2, 1, 2, "leaf") b(2, 5, 5, 1, 1, 1, "pink") b(12, 4, 10, 2, 1, 2, "leaf") b(11, 4, 3, 2, 1, 1, "leaf") b(4, 4, 11, 2, 1, 2, "leaf-1") b(4, 5, 11, 1, 1, 1, "yellow") b(12, 4, 6, 1, 1, 2, "orange") v.dot(12, 5, 7, "orange") -- (that is a goldfish, coming up for air)
			b(14, 4, 7, 1, 1, 2, "green") v.dot(14, 5, 7, "green+1")
		end,
	},
	PumpkinHouse = { -- let to a family of mice
		Mount = "Floor", Size = { 9, 10, 8 }, Solid = { 1, 0, 1, 7, 6, 7 },
		Draw = function(v)
			local b = v.box
			v.ball(0, 0, 0, 9, 8, 8, "orange") b(2, 1, 0, 1, 6, 1, "orange-1") v.cut(2, 1, 0, 1, 6, 1) b(3, 0, 0, 3, 4, 1, "wood-1") b(4, 0, 0, 1, 3, 1, "ink") v.dot(4, 0, 0, "grey") b(6, 4, 0, 1, 1, 1, "flame") b(1, 3, 1, 1, 2, 1, "flame")
			b(4, 7, 3, 1, 2, 2, "leaf-1") b(5, 8, 3, 2, 1, 2, "leaf") b(2, 7, 5, 1, 2, 1, "red-1") v.dot(2, 9, 5, "grey+2") b(2, 0, 0, 1, 1, 1, "leaf") b(6, 0, 0, 2, 1, 1, "leaf")
		end,
	},
	RoseTrellis = {
		Mount = "Wall", Size = { 7, 15, 2 }, At = 3.6,
		Draw = function(v)
			v.front(0, 0, 1, {
				".w...w.", "wwwwwww", ".w...w.", ".w...w.", ".w...w.", "wwwwwww", ".w...w.", ".w...w.", ".w...w.", "wwwwwww", ".w...w.", ".w...w.", ".w...w.", "wwwwwww", ".w...w.",
			}, { w = "white" })
			v.front(0, 0, 0, {
				"....ll.", "ll.lrl.", "lrl.l..", ".ll.ll.", "..ll.l.", "bbblrl.", "bBb.ll.", "ll.ll..", "rll....", "l.ll.lr", "..lrlll", "l..ll..", "rll....", "llll.ll", ".lllll.",
			}, { l = "leaf", r = "cloth", b = "brown", B = "sky" })
		end,
	},
	HangingFern = {
		Mount = "Ceiling", Size = { 8, 6, 8 }, Hold = { 2, 2 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(3, 5, 3, 2, 1, 2, "wood-1") for _, p in ipairs({ { 2, 2 }, { 5, 2 }, { 2, 5 }, { 5, 5 } }) do v.dot(p[1], 4, p[2], "linen-2") end
			b(2, 2, 2, 4, 1, 4, "accent") b(2, 1, 2, 4, 1, 4, "accent-1") b(1, 3, 1, 6, 1, 6, "leaf") b(2, 3, 2, 4, 1, 4, "leaf+1")
			b(0, 2, 2, 1, 1, 3, "leaf") b(0, 0, 3, 1, 2, 1, "leaf") b(7, 2, 3, 1, 1, 3, "leaf") b(7, 0, 4, 1, 2, 1, "leaf") b(2, 2, 0, 3, 1, 1, "leaf") b(3, 0, 0, 1, 2, 1, "leaf") v.dot(3, 0, 0, "pink") b(4, 1, 7, 1, 2, 1, "leaf") v.dot(0, 0, 3, "pink") v.dot(7, 0, 4, "pink")
		end,
	},
	PartyCactus = { -- hug at your own risk
		Mount = "Floor", Size = { 6, 15, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 4, 3, 3, "accent") b(1, 2, 0, 4, 1, 5, "accent+1") b(1, 3, 1, 4, 1, 3, "straw") b(2, 4, 1, 3, 8, 3, "leaf") v.dot(2, 8, 1, "ink") v.dot(4, 8, 1, "ink") b(2, 9, 0, 3, 1, 1, "ink") v.cut(2, 9, 0, 3, 1, 1) b(2, 6, 1, 3, 1, 1, "ink") v.dot(2, 6, 1, "leaf") v.dot(3, 7, 1, "pink")
			b(0, 6, 2, 2, 1, 1, "leaf") b(0, 7, 2, 1, 3, 1, "leaf") v.dot(0, 10, 2, "pink") b(5, 5, 2, 1, 4, 1, "leaf") b(5, 9, 2, 1, 1, 1, "leaf+1") b(2, 10, 0, 1, 1, 1, "leaf+2") v.dot(4, 5, 1, "white") v.dot(2, 5, 1, "white") v.dot(3, 10, 1, "white") v.cut(2, 10, 0, 1, 1, 1)
			b(2, 12, 1, 3, 1, 3, "cloth") b(3, 13, 2, 1, 1, 1, "white") v.dot(3, 14, 2, "cloth")
		end,
	},
}
