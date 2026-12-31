-- Furniture: the garden room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	FlowerBed = { -- the gnome does the weeding. The snail is on the other side
		Mount = "Floor", Size = { 13, 11, 7 }, Solid = { 0, 0, 0, 13, 4, 7 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 13, 3, 7, "wood") b(0, 1, 0, 13, 1, 7, "wood+1") b(1, 2, 1, 11, 1, 5, "soil") b(1, 3, 1, 11, 1, 5, "leaf") b(0, 0, 0, 1, 4, 1, "wood-1") b(12, 0, 0, 1, 4, 1, "wood-1")
			local function tulip(x, z, h, c) b(x, 4, z, 1, h, 1, "leaf+1") b(x, 4 + h, z, 1, 2, 1, c) b(x - 1, 5 + h, z, 1, 1, 1, c) b(x + 1, 5 + h, z, 1, 1, 1, c) end
			tulip(2, 2, 2, "red") tulip(5, 4, 4, "yellow") tulip(11, 2, 3, "pink") tulip(9, 5, 3, "accent") tulip(2, 5, 4, "purple") b(4, 4, 1, 2, 1, 2, "leaf-1") b(10, 4, 4, 2, 1, 2, "leaf-1")
			b(7, 4, 1, 3, 3, 2, "cloth") b(7, 5, 1, 3, 2, 1, "white") b(7, 7, 1, 3, 1, 2, "skin") b(7, 8, 1, 3, 1, 2, "red") b(8, 9, 1, 1, 2, 2, "red") v.dot(7, 7, 1, "ink") v.dot(9, 7, 1, "ink") v.dot(8, 7, 0, "pink")
			b(4, 3, 0, 2, 1, 1, "accent") v.dot(6, 3, 0, "tan")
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
		Mount = "Floor", Size = { 10, 12, 8 }, Solid = { 0, 0, 0, 10, 4, 8 }, Spot = "Middle", Island = true,
		Draw = function(v)
			local b = v.box
			v.tube(0, 0, 0, 10, 3, 8, "rock", "y") v.tube(0, 3, 0, 10, 1, 8, "rock+1", "y") v.tube(1, 3, 1, 8, 1, 6, "water", "y") b(4, 3, 3, 2, 3, 3, "rock-1") b(3, 5, 2, 4, 1, 4, "rock+1")
			b(3, 6, 2, 4, 2, 4, "green") b(3, 8, 3, 1, 1, 1, "green") b(6, 8, 3, 1, 1, 1, "green") v.dot(3, 8, 2, "white") v.dot(6, 8, 2, "white") b(3, 6, 2, 4, 1, 1, "green+2") b(4, 9, 3, 2, 1, 2, "trim") v.dot(4, 10, 3, "trim") v.dot(5, 10, 4, "trim")
			b(4, 7, 1, 1, 1, 1, "sky") b(4, 4, 0, 1, 3, 1, "sky") b(8, 4, 3, 1, 1, 2, "pink") b(1, 4, 5, 2, 1, 1, "leaf") v.dot(2, 4, 2, "leaf") v.dot(4, 6, 1, "sky")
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
