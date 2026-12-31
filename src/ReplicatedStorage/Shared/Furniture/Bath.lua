-- Furniture: the bath. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	ClawTub = { -- toes at one end, a duck in the middle, somebody singing at the other
		Mount = "Floor", Size = { 14, 22, 11 }, Solid = { 0, 0, 0, 14, 8, 11 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 1, 11 }) do for _, z in ipairs({ 1, 8 }) do b(x, 0, z, 2, 2, 2, "trim") end end
			b(1, 2, 1, 12, 1, 9, "white") b(0, 3, 0, 14, 4, 11, "white") b(0, 7, 0, 14, 1, 11, "white+1") b(0, 5, 0, 14, 1, 11, "cloth") b(1, 7, 1, 12, 1, 9, "water")
			for _, p in ipairs({ { 2, 1, 4, 2, 3 }, { 6, 6, 5, 2, 4 }, { 3, 5, 3, 3, 4 }, { 9, 1, 3, 1, 3 }, { 10, 6, 2, 1, 3 }, { 6, 2, 2, 1, 2 } }) do b(p[1], 7, p[2], p[3], 1 + p[4], p[5], p[4] == 3 and "white-1" or "white") end
			b(1, 7, 1, 1, 2, 2, "white") v.dot(7, 10, 7, "white") v.dot(4, 9, 0, "white") b(3, 6, 0, 1, 1, 1, "white") b(3, 5, 0, 1, 1, 1, "white")
			-- the singer, with a brush for a microphone
			b(1, 8, 4, 3, 5, 4, "skin") b(1, 11, 4, 3, 3, 4, "brown") b(1, 10, 4, 3, 2, 3, "skin") b(2, 12, 3, 2, 1, 1, "skin") b(2, 11, 3, 1, 1, 1, "ink") b(3, 11, 3, 1, 1, 1, "skin") b(2, 10, 3, 2, 1, 1, "red") b(1, 12, 4, 3, 1, 3, "skin") b(1, 13, 4, 3, 1, 4, "brown") b(1, 14, 5, 2, 1, 2, "white") b(4, 8, 3, 1, 2, 1, "skin") b(4, 10, 3, 1, 2, 1, "wood+2") v.dot(4, 12, 3, "white")
			b(11, 8, 3, 1, 3, 1, "skin") b(11, 8, 6, 1, 3, 1, "skin") b(11, 10, 2, 1, 1, 1, "skin+1") b(11, 10, 7, 1, 1, 1, "skin+1")
			-- the duck
			b(7, 8, 2, 4, 2, 3, "yellow") b(8, 10, 2, 2, 2, 2, "yellow") b(10, 10, 2, 1, 1, 2, "orange") v.dot(9, 11, 2, "ink") b(7, 10, 3, 1, 1, 1, "yellow")
			-- the shower
			b(13, 8, 8, 1, 12, 1, "copper") b(9, 20, 8, 5, 1, 1, "copper") b(8, 18, 6, 4, 1, 4, "trim") b(9, 19, 7, 2, 1, 2, "trim") b(13, 9, 7, 1, 2, 1, "red") for _, p in ipairs({ { 8, 6, 15 }, { 10, 9, 14 }, { 11, 7, 16 }, { 9, 8, 12 } }) do b(p[1], p[3], p[2], 1, 2, 1, "sky") end b(13, 21, 8, 1, 1, 1, "trim")
		end,
	},
	RoyalLoo = { -- occupied for the length of one chapter, by the look of it
		Mount = "Floor", Size = { 8, 16, 8 }, Solid = { 0, 0, 1, 8, 6, 7 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 8, 5, 7, "wood") b(0, 5, 1, 8, 1, 7, "wood+1") b(2, 5, 2, 4, 1, 3, "ink") b(1, 1, 1, 6, 3, 1, "wood-1") b(3, 0, 0, 2, 1, 1, "cloth")
			b(1, 6, 6, 6, 6, 1, "wood-1") b(2, 7, 6, 4, 4, 1, "wood+1") b(0, 6, 7, 8, 9, 1, "wood") b(1, 15, 7, 6, 1, 1, "trim") v.front(2, 11, 7, { ".yy.", "yy..", "yy..", ".yy." }, { y = "flame" })
			b(0, 6, 2, 1, 2, 2, "white") v.dot(0, 8, 2, "white") v.dot(0, 5, 0, "white") b(0, 3, 0, 1, 3, 1, "white") b(6, 6, 1, 2, 1, 2, "purple") b(6, 7, 1, 2, 1, 2, "paper") b(7, 6, 5, 1, 2, 1, "white") v.dot(7, 8, 5, "flame")
		end,
	},
	WashStand = {
		Mount = "Floor", Size = { 8, 17, 6 }, Solid = { 0, 0, 0, 8, 8, 6 },
		Draw = function(v)
			local b = v.box
			v.legs(0, 1, 8, 5, 6, "wood-1") b(0, 2, 1, 8, 1, 5, "wood") b(0, 6, 1, 8, 1, 5, "wood+1") b(1, 7, 1, 5, 2, 4, "white") b(1, 8, 1, 5, 1, 4, "cloth") b(2, 8, 2, 3, 1, 2, "water")
			b(6, 7, 3, 2, 3, 2, "accent") b(6, 10, 3, 1, 1, 2, "accent") v.dot(5, 9, 3, "accent") b(1, 3, 2, 3, 2, 3, "cloth") b(1, 4, 2, 3, 1, 3, "white") b(5, 3, 2, 2, 2, 2, "straw")
			v.front(1, 9, 5, { ".TTTT.", "TsssST", "TssSsT", "TsSssT", "TSsssT", "TssssT", ".TTTT." }, { T = "trim", s = "sky", S = "white" }) b(3, 7, 5, 2, 2, 1, "trim")
			b(0, 3, 0, 1, 3, 1, "white") b(0, 5, 0, 1, 1, 2, "white")
		end,
	},
	TowelLadder = {
		Mount = "Floor", Size = { 6, 14, 4 },
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 5 }) do b(x, 0, 0, 1, 4, 1, "wood") b(x, 4, 1, 1, 5, 1, "wood") b(x, 9, 2, 1, 5, 1, "wood") end
			b(1, 3, 0, 4, 1, 1, "wood-1") b(1, 7, 1, 4, 1, 1, "wood-1") b(1, 12, 2, 4, 1, 1, "wood-1")
			b(1, 8, 1, 3, 5, 1, "cloth") b(1, 9, 1, 3, 1, 1, "white") b(1, 13, 2, 3, 1, 1, "cloth") b(2, 4, 0, 3, 4, 1, "white") b(2, 5, 0, 3, 1, 1, "accent") b(2, 8, 1, 3, 1, 1, "white")
			b(1, 1, 0, 1, 2, 1, "pink") b(3, 0, 1, 2, 2, 2, "yellow") v.dot(3, 2, 1, "orange") b(4, 2, 1, 1, 2, 2, "yellow") v.dot(4, 3, 1, "ink")
		end,
	},
	DuckShelf = { -- strictly by rank
		Mount = "Wall", Size = { 7, 12, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 7, 1, 3, "wood") b(0, 6, 0, 7, 1, 3, "wood") b(0, 0, 2, 7, 7, 1, "wood-1")
			local function duck(x, y, c) b(x, y, 0, 3, 2, 2, c) b(x, y + 2, 0, 2, 1, 2, c) v.dot(x, y + 2, 0, "ink") v.dot(x + 1, y + 2, 0, "ink") b(x, y + 1, 0, 2, 1, 1, "orange") end
			duck(0, 1, "yellow") duck(4, 1, "soot") b(0, 4, 0, 2, 1, 2, "cloth") duck(2, 7, "yellow") b(2, 10, 0, 2, 1, 2, "gold") v.dot(2, 11, 0, "gold") v.dot(3, 11, 1, "gold") v.dot(4, 9, 1, "yellow")
		end,
	},
	TowelGhost = { -- it is only a towel. It is only a towel
		Mount = "Floor", Size = { 6, 14, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 4, 1, 3, "wood-1") b(2, 1, 2, 1, 2, 1, "wood") b(0, 3, 0, 6, 7, 5, "white") b(0, 2, 0, 1, 1, 2, "white") b(2, 2, 0, 2, 1, 1, "white") b(5, 2, 1, 1, 1, 2, "white") b(3, 2, 4, 2, 1, 1, "white") b(0, 2, 3, 1, 1, 1, "white") b(1, 10, 1, 4, 2, 3, "white") b(0, 9, 0, 6, 1, 1, "white+1") v.cut(0, 8, 0, 1, 2, 1) v.cut(5, 8, 0, 1, 2, 1)
			b(1, 7, 0, 1, 2, 1, "ink") b(4, 7, 0, 1, 2, 1, "ink") b(2, 5, 0, 2, 1, 1, "ink") b(0, 4, 0, 6, 1, 5, "cloth") b(1, 12, 1, 4, 1, 3, "accent") b(2, 13, 2, 2, 1, 1, "yellow") v.dot(3, 12, 0, "orange") v.cut(3, 12, 0, 1, 1, 1)
		end,
	},
}
