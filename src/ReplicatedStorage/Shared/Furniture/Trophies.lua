-- Furniture: the trophy room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	DragonSkull = { -- the light in the eyes came with it
		Mount = "Floor", Size = { 12, 14, 8 }, Solid = { 1, 0, 1, 10, 10, 7 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(1, 0, 2, 10, 1, 6, "wood-1") b(2, 1, 3, 8, 2, 5, "wood") b(4, 1, 2, 4, 1, 1, "trim")
			b(3, 4, 0, 6, 2, 6, "bone") b(2, 5, 3, 8, 5, 5, "bone") b(3, 6, 0, 6, 1, 4, "bone+1") b(3, 10, 4, 6, 1, 4, "bone+1") b(3, 3, 1, 6, 1, 6, "bone-1")
			b(2, 7, 3, 3, 2, 1, "ink") b(7, 7, 3, 3, 2, 1, "ink") b(3, 7, 3, 1, 1, 1, v.pick("ember", "ember", "glow")) b(8, 7, 3, 1, 1, 1, v.pick("ember", "ember", "glow")) v.dot(4, 6, 0, "ink") v.dot(7, 6, 0, "ink")
			for _, x in ipairs({ 3, 5, 6, 8 }) do v.dot(x, 3, 0, "white") v.dot(x, 4, 0, "white") end b(4, 4, 0, 1, 1, 1, "ink") b(7, 4, 0, 1, 1, 1, "ink")
			b(1, 9, 5, 1, 2, 2, "bone-2") b(0, 10, 6, 1, 3, 2, "bone-2") b(0, 13, 7, 1, 1, 1, "bone-1") b(10, 9, 5, 1, 2, 2, "bone-2") b(11, 10, 6, 1, 3, 2, "bone-2") b(11, 13, 7, 1, 1, 1, "bone-1") b(5, 11, 5, 2, 1, 3, "bone-2")
			b(9, 5, 3, 1, 1, 1, "ink") b(2, 5, 3, 1, 1, 1, "ink")
		end,
	},
	TrophyCase = { -- first, first, first, and one for taking part
		Mount = "Floor", Size = { 10, 17, 5 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 10, 4, 5, "wood") b(1, 1, 0, 3, 2, 1, "wood+1") b(6, 1, 0, 3, 2, 1, "wood+1") v.dot(3, 2, 0, "trim") v.dot(6, 2, 0, "trim") b(0, 4, 0, 1, 12, 5, "wood") b(9, 4, 0, 1, 12, 5, "wood") b(0, 4, 4, 10, 12, 1, "cloth-1") b(0, 10, 0, 10, 1, 5, "wood+1") b(0, 16, 0, 10, 1, 5, "wood-1") b(4, 16, 0, 2, 1, 1, "trim")
			b(3, 4, 1, 4, 1, 3, "ink") b(4, 5, 2, 2, 1, 1, "gold") b(3, 6, 1, 4, 3, 3, "gold") b(2, 7, 2, 1, 2, 1, "gold-1") b(7, 7, 2, 1, 2, 1, "gold-1") b(4, 7, 1, 1, 1, 1, "gold+2")
			b(1, 11, 1, 2, 1, 2, "ink") b(1, 12, 1, 2, 3, 2, "steel+1") b(4, 11, 1, 2, 1, 2, "ink") b(4, 12, 2, 2, 3, 1, "copper") v.dot(4, 15, 2, "copper") b(7, 11, 1, 1, 1, 1, "ink") v.dot(7, 12, 1, "pink") b(8, 11, 1, 1, 2, 1, "paper")
			v.dot(1, 4, 1, "copper") v.dot(8, 4, 1, "steel")
		end,
	},
	PartyBear = { -- stuffed, but it has not let that spoil the evening
		Mount = "Floor", Size = { 10, 18, 7 }, Solid = { 1, 0, 1, 8, 14, 6 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 8, 1, 6, "wood-1") b(2, 1, 2, 2, 3, 4, "brown-1") b(6, 1, 2, 2, 3, 4, "brown-1") b(2, 1, 1, 2, 1, 1, "brown-1") b(6, 1, 1, 2, 1, 1, "brown-1")
			b(2, 4, 2, 6, 6, 4, "brown") b(3, 5, 1, 4, 4, 1, "tan") b(1, 7, 1, 1, 3, 3, "brown") b(8, 7, 1, 1, 3, 3, "brown") b(0, 7, 0, 2, 1, 2, "brown-1") b(8, 7, 0, 2, 1, 2, "brown-1")
			b(3, 10, 1, 4, 4, 4, "brown") b(4, 10, 0, 2, 2, 1, "tan") v.dot(4, 11, 0, "ink") v.dot(5, 11, 0, "ink") v.dot(3, 12, 1, "ink") v.dot(6, 12, 1, "ink") b(2, 13, 2, 1, 2, 1, "brown") b(7, 13, 2, 1, 2, 1, "brown")
			b(3, 14, 1, 4, 1, 4, "cloth") b(4, 15, 2, 2, 1, 2, "accent") b(4, 16, 2, 2, 1, 2, "cloth") v.dot(4, 17, 2, "white") v.dot(5, 17, 2, "white")
			b(0, 8, 0, 3, 1, 3, "trim") b(0, 9, 0, 1, 2, 1, "sky") b(2, 9, 1, 1, 1, 1, "pink") b(3, 9, 1, 4, 1, 1, "red")
		end,
	},
	SlimeMount = { -- the antlers are borrowed
		Mount = "Wall", Size = { 7, 11, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 4, 7, 9, 1, "wood-1") b(1, 1, 3, 5, 7, 1, "wood") b(2, 0, 3, 3, 1, 1, "trim")
			b(1, 2, 0, 5, 4, 3, "slime") b(2, 6, 0, 3, 1, 3, "slime+1") b(2, 1, 1, 3, 1, 2, "slime-1") b(2, 4, 0, 1, 2, 1, "white") b(4, 4, 0, 1, 2, 1, "white") v.dot(2, 4, 0, "ink") v.dot(4, 4, 0, "ink")
			b(2, 3, 0, 3, 1, 1, "ink") b(3, 2, 0, 1, 2, 1, "pink") v.dot(1, 5, 0, "slime+3")
			for _, s in ipairs({ { 1, 0 }, { 5, 6 } }) do b(s[1], 6, 1, 1, 3, 1, "bone") b(s[2], 8, 1, 1, 3, 1, "bone") v.dot(s[1], 10, 1, "bone") end
		end,
	},
	BoarMount = {
		Mount = "Wall", Size = { 7, 9, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 5, 7, 9, 1, "wood-1") b(1, 1, 4, 5, 7, 1, "wood") b(1, 2, 1, 5, 5, 3, "brown") b(2, 2, 0, 3, 2, 1, "pink") v.dot(2, 3, 0, "pink-2") v.dot(4, 3, 0, "pink-2") b(1, 2, 0, 1, 2, 1, "bone") b(5, 2, 0, 1, 2, 1, "bone")
			v.dot(1, 5, 1, "ink") v.dot(5, 5, 1, "ink") b(0, 6, 2, 1, 2, 1, "brown-1") b(6, 6, 2, 1, 2, 1, "brown-1") b(3, 7, 1, 1, 1, 3, "soot") b(2, 5, 1, 1, 1, 1, "white") v.dot(4, 5, 1, "white") v.dot(3, 4, 1, "brown+1")
		end,
	},
	FishMount = { -- sings if you walk past
		Mount = "Wall", Size = { 7, 8, 3 },
		Draw = function(v)
			v.box(0, 0, 2, 7, 8, 1, "wood-1") v.box(1, 1, 2, 5, 6, 1, "wood+1") v.box(2, 0, 1, 3, 1, 1, "trim")
			v.front(0, 1, 0, { "..ooo..", ".tttt.o", "tWWttoo", "tWittoo", "rrttto.", ".rwwt.o" }, { t = "teal", W = "white", i = "ink", o = "orange", r = "red", w = "teal+3" }, 2)
			v.dot(4, 3, 0, "orange+1")
		end,
	},
	HeroBust = { -- the moustache was added later
		Mount = "Floor", Size = { 6, 15, 5 }, Solid = { 0, 0, 0, 6, 8, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "rock-1") b(1, 1, 1, 4, 5, 3, "rock") b(0, 6, 0, 6, 1, 5, "rock+1") b(1, 3, 0, 4, 1, 1, "trim")
			b(0, 7, 1, 6, 2, 3, "white") b(1, 9, 1, 4, 5, 3, "white") b(1, 9, 1, 4, 1, 2, "white-1") b(1, 12, 1, 1, 1, 1, "white-3") b(4, 12, 1, 1, 1, 1, "white-3") b(2, 11, 0, 2, 1, 1, "white+1") b(1, 10, 0, 4, 1, 1, "ink") v.dot(0, 11, 1, "ink") v.dot(5, 11, 1, "ink")
			b(1, 13, 0, 4, 1, 1, "leaf") b(0, 13, 1, 1, 1, 3, "leaf") b(5, 13, 1, 1, 1, 3, "leaf") v.dot(2, 13, 0, "trim") b(1, 14, 1, 4, 1, 3, "white") b(2, 7, 0, 2, 1, 1, "cloth") v.dot(2, 6, 0, "trim") v.dot(3, 6, 0, "trim")
		end,
	},
}
