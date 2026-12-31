-- Furniture: the library. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	Bookcase = { -- a skull keeps the place between two books
		Mount = "Floor", Size = { 8, 18, 4 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 17, 4, "wood") b(7, 0, 0, 1, 17, 4, "wood") b(1, 0, 3, 6, 17, 1, "wood-3")
			for _, y in ipairs({ 4, 8, 12, 16 }) do b(1, y, 0, 6, 1, 4, "wood+1") end
			b(0, 0, 0, 8, 1, 4, "wood-1") b(0, 17, 0, 8, 1, 4, "wood-1") b(3, 17, 0, 2, 1, 1, "trim")
			v.books(1, 1, 1, 6, 3, 2, 3) v.books(1, 5, 1, 6, 3, 2, 8) v.books(1, 13, 1, 6, 3, 2, 5) v.books(4, 9, 1, 3, 3, 2, 12)
			b(1, 9, 0, 3, 3, 3, "bone") b(1, 10, 0, 1, 1, 1, "ink") b(3, 10, 0, 1, 1, 1, "ink") b(1, 9, 0, 1, 1, 1, "bone-2") v.dot(3, 9, 0, "bone-2")
		end,
	},
	LadderCase = { -- more books than anyone needs, a ladder on rails, a cat that lives on top
		Mount = "Floor", Size = { 13, 18, 7 }, Solid = { 0, 0, 3, 13, 18, 4 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 6, 12 }) do b(x, 0, 3, 1, 15, 4, "wood") end
			b(0, 0, 6, 13, 15, 1, "wood-3") b(0, 0, 3, 13, 1, 4, "wood-1") b(0, 14, 2, 13, 1, 5, "wood-1") b(0, 13, 2, 13, 1, 1, "trim")
			for _, y in ipairs({ 3, 7, 11 }) do b(1, y, 3, 11, 1, 4, "wood+1") end
			v.books(1, 1, 4, 5, 2, 2, 21) v.books(1, 4, 4, 5, 3, 2, 4) v.books(1, 8, 4, 5, 3, 2, 15) v.books(1, 12, 4, 5, 2, 2, 7)
			v.books(7, 1, 4, 5, 2, 2, 31) v.books(7, 4, 4, 5, 3, 2, 18) v.books(7, 8, 4, 5, 3, 2, 9) v.books(7, 12, 4, 5, 2, 2, 26)
			for _, x in ipairs({ 8, 11 }) do b(x, 0, 0, 1, 5, 1, "wood+2") b(x, 5, 1, 1, 8, 1, "wood+2") end
			for _, y in ipairs({ 2, 4 }) do b(9, y, 0, 2, 1, 1, "wood+1") end
			for _, y in ipairs({ 6, 8, 10, 12 }) do b(9, y, 1, 2, 1, 1, "wood+1") end
			-- the cat
			b(2, 15, 3, 4, 2, 2, "soot") b(1, 15, 3, 2, 2, 2, "soot") b(1, 17, 4, 1, 1, 1, "soot") v.dot(3, 17, 4, "soot") b(1, 16, 3, 1, 1, 1, "yellow") v.dot(2, 15, 3, "pink") b(6, 11, 2, 1, 5, 1, "soot")
			b(9, 15, 4, 3, 1, 2, "cloth") b(9, 16, 4, 3, 1, 2, "accent")
		end,
	},
	ReadingChair = { -- wings to fall asleep between; the book fell asleep first
		Mount = "Floor", Size = { 8, 12, 7 }, Solid = { 0, 0, 0, 8, 5, 7 },
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 8, 7, 1, "wood-1") b(0, 1, 0, 8, 2, 7, "cloth-1") b(1, 3, 0, 6, 2, 6, "cloth+1") b(0, 1, 0, 2, 6, 6, "cloth") b(6, 1, 0, 2, 6, 6, "cloth")
			b(0, 1, 5, 8, 10, 2, "cloth") b(1, 11, 5, 6, 1, 2, "cloth") b(0, 7, 4, 1, 4, 1, "cloth") b(7, 7, 4, 1, 4, 1, "cloth")
			v.dot(3, 9, 5, "trim") v.dot(5, 9, 5, "trim") v.dot(2, 7, 5, "trim") v.dot(4, 7, 5, "trim") v.dot(6, 7, 5, "trim")
			b(0, 6, 0, 1, 1, 1, "trim") b(7, 6, 0, 1, 1, 1, "trim")
			b(3, 5, 1, 3, 1, 3, "accent") b(0, 7, 1, 2, 1, 2, "paper") v.cut(2, 6, 1, 4, 1, 1)
		end,
	},
	Globe = { -- a world with somewhere rude on the back
		Mount = "Floor", Size = { 7, 12, 7 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 3, 5, 1, 1, "wood-1") b(3, 0, 1, 1, 1, 5, "wood-1") b(3, 1, 3, 1, 2, 1, "wood")
			b(2, 4, 1, 3, 5, 5, "blue") b(1, 5, 1, 5, 3, 5, "blue") b(1, 4, 2, 5, 5, 3, "blue")
			v.front(1, 4, 1, { "..g..", "ggg.g", "gg..g", ".g.gg", "..g.." }, { g = "green" }) b(1, 6, 2, 1, 2, 2, "green") b(5, 5, 2, 1, 2, 3, "green") b(2, 8, 2, 3, 1, 3, "white")
			v.front(0, 3, 3, { "..TTT..", ".T...T.", "T.....T", "T.....T", "T.....T", ".T...T.", "..TTT.." }, { T = "trim" }) v.dot(3, 10, 3, "trim") v.dot(3, 11, 3, "red")
		end,
	},
	WatchingBook = { -- chained up for a reason: it reads you
		Mount = "Floor", Size = { 6, 12, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "wood-1") b(1, 1, 1, 4, 1, 3, "wood") b(2, 2, 2, 2, 4, 2, "wood") b(1, 6, 1, 4, 1, 3, "wood-1")
			-- the book leans back; one big eye across both pages
			b(0, 7, 1, 6, 5, 2, "purple") b(0, 6, 0, 6, 1, 3, "purple-1") b(0, 7, 0, 6, 4, 1, "white") v.front(1, 7, 0, { ".ww.", "whhw", "whhw", ".ww." }, { w = "purple-2", h = "heart" }) b(2, 8, 0, 2, 1, 1, "ink")
			for _, x in ipairs({ 0, 2, 4 }) do v.dot(x, 11, 0, "bone") end v.dot(1, 6, 0, "bone") v.dot(3, 6, 0, "bone") v.dot(5, 6, 0, "bone")
			b(5, 3, 1, 1, 4, 1, "iron") b(4, 2, 1, 1, 1, 1, "iron") b(3, 1, 0, 1, 1, 1, "iron") v.dot(4, 1, 0, "iron")
		end,
	},
	BookPile = { -- a mouse with glasses has got to chapter two
		Mount = "Floor", Size = { 6, 12, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "cloth") b(0, 1, 0, 6, 1, 5, "paper") v.dot(0, 1, 0, "cloth") b(1, 2, 0, 5, 1, 5, "accent") b(0, 3, 0, 5, 1, 5, "purple") b(0, 4, 0, 5, 1, 5, "paper") b(1, 5, 0, 5, 1, 4, "leaf") b(0, 6, 0, 5, 1, 5, "red")
			b(1, 7, 2, 3, 3, 3, "grey") b(1, 10, 3, 1, 2, 1, "grey") b(3, 10, 3, 1, 2, 1, "grey") v.dot(1, 10, 3, "pink") v.dot(3, 10, 3, "pink") b(1, 9, 1, 1, 1, 1, "ink") b(3, 9, 1, 1, 1, 1, "ink") v.dot(2, 9, 1, "trim") v.dot(2, 8, 1, "pink")
			b(1, 7, 0, 3, 1, 2, "paper") b(4, 7, 4, 2, 1, 1, "pink")
		end,
	},
	ScrollCabinet = { -- something lives in the one at the bottom
		Mount = "Floor", Size = { 10, 12, 5 }, Solid = { 0, 0, 0, 10, 10, 5 }, Tops = { { 0, 10, 0, 4, 4 } },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 10, 10, 5, "wood") b(0, 0, 0, 10, 1, 5, "wood-2")
			v.front(0, 1, 0, { "wwwwwwwwww", ".pp.pp.kk.", ".pP.pP.kr.", "wwwwwwwwww", ".kk.pp.pp.", ".fk.pP.Pp.", "..........", ".pp.kk.pp.", ".Pp.kf.pP." }, { w = "wood-1", p = "paper", P = "red", k = "ink", r = "paper", f = "ink" })
			v.dot(4, 1, 0, "flame") v.dot(5, 1, 0, "flame") b(7, 7, 0, 2, 1, 1, "paper") v.dot(1, 4, 0, "paper")
			b(5, 10, 1, 5, 1, 1, "paper") b(7, 10, 1, 1, 1, 1, "cloth") b(5, 10, 3, 5, 1, 1, "paper-1") b(5, 11, 2, 5, 1, 1, "paper") b(6, 11, 2, 1, 1, 1, "accent")
		end,
	},
	FlyingBooks = { -- they do this when nobody is reading
		Mount = "Ceiling", Size = { 14, 6, 9 }, Sway = true, Hold = { 4, 4 },
		Draw = function(v)
			local function book(x, y, z, c) -- wings up
				v.box(x + 2, y, z, 1, 1, 4, c) v.box(x + 1, y + 1, z, 1, 1, 4, c) v.box(x + 3, y + 1, z, 1, 1, 4, c) v.box(x, y + 2, z, 1, 1, 4, c) v.box(x + 4, y + 2, z, 1, 1, 4, c)
				v.box(x + 2, y + 1, z, 1, 1, 4, "paper") v.box(x + 1, y + 2, z, 1, 1, 4, "paper") v.box(x + 3, y + 2, z, 1, 1, 4, "paper")
			end
			book(0, 0, 0, "cloth") book(9, 1, 2, "accent") book(3, 1, 5, "red") v.dot(6, 5, 4, "star") v.dot(7, 4, 4, "glow")
			v.dot(7, 1, 1, "glow") v.dot(12, 0, 8, "glow") v.dot(1, 1, 6, "star") v.dot(9, 3, 7, "star") v.dot(7, 3, 4, "star")
		end,
	},
}
