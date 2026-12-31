-- Furniture: the library. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	Bookcase = { -- a skull keeps the place between two books
		Mount = "Floor", Size = { 8, 19, 4 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 18, 4, "wood") b(7, 0, 0, 1, 18, 4, "wood") b(1, 0, 3, 6, 18, 1, "wood-3")
			for _, y in ipairs({ 1, 5, 9, 13, 17 }) do b(1, y, 0, 6, 1, 4, "wood+1") end
			b(0, 0, 0, 8, 1, 4, "wood-1") b(0, 18, 0, 8, 1, 4, "wood-1") b(3, 18, 0, 2, 1, 1, "trim")
			v.books(1, 2, 1, 6, 3, 2, 3) v.books(1, 6, 1, 6, 3, 2, 8) v.books(1, 14, 1, 6, 3, 2, 5) v.books(4, 10, 1, 3, 3, 2, 12)
			b(1, 10, 0, 3, 3, 3, "bone") b(1, 11, 0, 1, 1, 1, "ink") b(3, 11, 0, 1, 1, 1, "ink") b(1, 10, 0, 1, 1, 1, "bone-2") v.dot(3, 10, 0, "bone-2")
		end,
	},
	LadderCase = { -- more books than anyone needs, a ladder on rails, a cat that lives on top
		Mount = "Floor", Size = { 14, 19, 7 }, Solid = { 0, 0, 3, 14, 19, 4 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 6, 13 }) do b(x, 0, 3, 1, 16, 4, "wood") end
			b(0, 0, 6, 14, 16, 1, "wood-3") b(0, 0, 3, 14, 1, 4, "wood-1") b(0, 15, 2, 14, 1, 5, "wood-1") b(0, 14, 2, 14, 1, 1, "trim")
			for _, y in ipairs({ 4, 8, 12 }) do b(1, y, 3, 12, 1, 4, "wood+1") end
			v.books(1, 1, 4, 5, 3, 2, 21) v.books(1, 5, 4, 5, 3, 2, 4) v.books(1, 9, 4, 5, 3, 2, 15) v.books(1, 13, 4, 5, 2, 2, 7)
			v.books(7, 1, 4, 6, 3, 2, 31) v.books(7, 5, 4, 6, 3, 2, 18) v.books(7, 9, 4, 6, 3, 2, 9) v.books(7, 13, 4, 6, 2, 2, 26)
			for _, x in ipairs({ 8, 11 }) do b(x, 0, 0, 1, 5, 1, "wood+2") b(x, 5, 1, 1, 9, 1, "wood+2") end
			for _, y in ipairs({ 2, 4 }) do b(9, y, 0, 2, 1, 1, "wood+1") end
			for _, y in ipairs({ 6, 8, 10, 12 }) do b(9, y, 1, 2, 1, 1, "wood+1") end
			-- the cat
			b(2, 16, 3, 4, 2, 2, "soot") b(1, 16, 3, 2, 2, 2, "soot") b(1, 18, 4, 1, 1, 1, "soot") v.dot(3, 18, 4, "soot") b(1, 17, 3, 1, 1, 1, "yellow") v.dot(2, 16, 3, "pink") b(6, 12, 2, 1, 5, 1, "soot")
			b(9, 16, 4, 3, 1, 2, "cloth") b(9, 17, 4, 3, 1, 2, "accent")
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
			b(1, 0, 3, 5, 1, 1, "wood-1") b(3, 0, 1, 1, 1, 5, "wood-1") b(3, 1, 3, 1, 3, 1, "trim")
			v.ball(1, 4, 1, 5, 6, 5, "blue") b(1, 6, 1, 2, 2, 1, "green") b(3, 5, 1, 1, 1, 1, "green") b(1, 6, 2, 1, 3, 2, "green") b(4, 7, 1, 2, 1, 1, "yellow-1") b(5, 6, 2, 1, 2, 2, "green") b(3, 9, 2, 2, 1, 2, "white")
			b(0, 6, 3, 1, 2, 1, "trim") b(6, 6, 3, 1, 2, 1, "trim") b(0, 8, 3, 1, 3, 1, "trim") b(6, 8, 3, 1, 3, 1, "trim") b(0, 4, 3, 1, 2, 1, "trim") b(6, 4, 3, 1, 2, 1, "trim") b(1, 3, 3, 5, 1, 1, "trim") b(1, 10, 3, 5, 1, 1, "trim") v.dot(3, 11, 3, "red")
		end,
	},
	WatchingBook = { -- chained up for a reason: it reads you
		Mount = "Floor", Size = { 6, 12, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 6, "wood-1") b(1, 1, 1, 4, 1, 4, "wood") b(2, 2, 2, 2, 5, 2, "wood") b(0, 7, 1, 6, 1, 4, "wood-1") b(0, 8, 3, 6, 1, 3, "wood-1")
			b(0, 8, 0, 6, 1, 4, "purple-1") b(0, 9, 1, 6, 1, 5, "purple-1") b(0, 10, 3, 6, 1, 3, "purple-1") b(0, 11, 5, 6, 1, 1, "purple-1")
			b(1, 9, 1, 4, 1, 2, "white") b(1, 10, 3, 4, 1, 2, "white") b(2, 9, 1, 2, 1, 1, "heart") b(2, 10, 3, 2, 1, 1, "heart") b(2, 9, 2, 2, 1, 1, "ink") b(2, 10, 3, 2, 1, 1, "ink") v.cut(0, 11, 0, 6, 1, 5)
			b(0, 8, 0, 6, 1, 1, "white") v.dot(1, 7, 0, "white") v.dot(4, 7, 0, "white") b(5, 3, 1, 1, 4, 1, "iron") b(4, 2, 1, 1, 1, 1, "iron")
		end,
	},
	BookPile = { -- a mouse with glasses has got to chapter two
		Mount = "Floor", Size = { 7, 12, 6 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 0, 6, 1, 5, "cloth") b(1, 1, 0, 6, 1, 5, "paper") b(0, 2, 1, 6, 1, 5, "accent") b(1, 3, 0, 5, 1, 5, "purple") b(1, 4, 0, 5, 1, 5, "paper") b(1, 5, 1, 6, 1, 4, "leaf") b(1, 6, 0, 5, 1, 5, "red")
			b(2, 7, 2, 3, 3, 3, "grey") b(2, 10, 3, 1, 2, 1, "grey") b(4, 10, 3, 1, 2, 1, "grey") b(2, 10, 3, 1, 1, 1, "pink") v.dot(4, 10, 3, "pink") b(2, 9, 1, 1, 1, 1, "ink") b(4, 9, 1, 1, 1, 1, "ink") v.dot(3, 9, 1, "trim") v.dot(3, 8, 1, "pink")
			b(2, 7, 0, 3, 1, 2, "paper") b(5, 7, 4, 2, 1, 1, "pink")
		end,
	},
	ScrollCabinet = {
		Mount = "Floor", Size = { 9, 11, 5 }, Solid = true, Tops = { { 0, 9, 0, 4, 4 } },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 9, 9, 5, "wood") b(0, 8, 0, 9, 1, 5, "wood-1") b(0, 0, 0, 9, 1, 5, "wood-2")
			for i = 0, 5 do
				local x, y = i % 3 * 3, i // 3 * 4 + 1
				b(x + (x == 0 and 1 or 0), y, 0, 2, 3, 3, "ink") b(x + (x == 0 and 1 or 0), y, 0, 1, 1, 3, "paper") if i ~= 2 then v.dot(x + (x == 0 and 2 or 1), y, 0, "paper-1") v.dot(x + (x == 0 and 1 or 0), y + 1, 0, i % 2 == 0 and "red" or "paper") end
			end
			b(5, 9, 1, 4, 1, 1, "paper") b(6, 9, 1, 1, 1, 1, "cloth") b(5, 9, 3, 4, 1, 1, "paper-1") b(5, 10, 2, 4, 1, 1, "paper")
		end,
	},
	FlyingBooks = { -- they do this when nobody is reading
		Mount = "Ceiling", Size = { 12, 5, 10 }, Sway = true, Hold = { 4, 4 },
		Draw = function(v)
			local function book(x, y, z, c, turn)
				if turn then
					v.box(x, y, z + 2, 3, 1, 1, c) v.box(x, y + 1, z, 3, 1, 2, "paper") v.box(x, y + 1, z + 3, 3, 1, 2, "paper") v.box(x, y, z + 1, 3, 1, 1, c) v.box(x, y, z + 3, 3, 1, 1, c)
				else
					v.box(x + 1, y, z, 3, 1, 3, c) v.box(x, y + 1, z, 2, 1, 3, "paper") v.box(x + 3, y + 1, z, 2, 1, 3, "paper")
				end
			end
			book(0, 1, 0, "cloth") book(7, 3, 1, "accent", true) book(5, 0, 5, "purple") book(0, 3, 5, "leaf", true)
			v.dot(5, 3, 1, "glow") v.dot(10, 1, 7, "glow") v.dot(4, 1, 4, "star") v.dot(6, 4, 8, "star") v.dot(11, 2, 3, "star")
		end,
	},
}
