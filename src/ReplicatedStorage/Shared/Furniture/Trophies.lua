-- Furniture: the trophy room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	DragonSkull = { -- the light in the eyes came with it. So did the boot
		Mount = "Floor", Size = { 14, 20, 13 }, Solid = { 1, 0, 2, 12, 13, 11 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(1, 0, 3, 6, 1, 10, "wood-1") b(2, 1, 4, 5, 2, 9, "wood") b(5, 1, 3, 2, 2, 1, "trim")
			b(3, 3, 1, 4, 1, 11, "bone-1") b(3, 4, 7, 4, 3, 5, "bone-1") b(4, 4, 2, 3, 2, 5, "ink")
			b(3, 6, 0, 4, 3, 7, "bone") b(4, 9, 1, 3, 2, 6, "bone+1") b(6, 11, 3, 1, 1, 4, "bone+1") b(4, 8, 0, 1, 1, 1, "ink") b(4, 10, 1, 1, 1, 1, "bone")
			b(3, 4, 0, 1, 2, 1, "white") b(5, 5, 0, 1, 1, 1, "white") b(3, 5, 3, 1, 1, 1, "white") b(3, 4, 5, 1, 2, 1, "white") b(3, 4, 2, 1, 1, 1, "white") b(6, 4, 1, 1, 1, 1, "white")
			b(2, 7, 6, 5, 7, 7, "bone") b(3, 14, 7, 4, 1, 6, "bone+1") b(2, 10, 6, 3, 3, 1, "ink") b(2, 10, 6, 1, 2, 3, "ink") b(3, 11, 6, 1, 1, 1, v.pick("ember", "ember", "glow")) b(2, 13, 5, 4, 1, 2, "bone-1") b(1, 8, 9, 1, 3, 2, "bone-1")
			b(1, 12, 8, 2, 3, 3, "bone-2") b(0, 14, 9, 2, 3, 3, "bone-2") b(0, 17, 10, 1, 2, 2, "bone-1") b(0, 19, 11, 1, 1, 1, "bone") b(6, 15, 8, 1, 1, 5, "bone-2") b(6, 16, 10, 1, 1, 3, "bone-2")
			v.mirror()
			b(8, 10, 1, 1, 1, 3, "bone-2") b(7, 11, 5, 1, 1, 2, "bone-2") b(10, 7, 6, 1, 2, 1, "bone-2") -- cracks
			b(6, 4, 0, 2, 1, 3, "brown") b(6, 5, 2, 2, 1, 2, "brown-1") b(11, 14, 8, 1, 2, 1, "white") v.dot(11, 16, 8, "flame")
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
		Mount = "Floor", Size = { 8, 18, 6 }, Solid = { 0, 0, 0, 8, 14, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 8, 1, 6, "wood-1") b(1, 1, 2, 2, 3, 3, "brown-1") b(5, 1, 2, 2, 3, 3, "brown-1") b(1, 1, 1, 2, 1, 1, "brown-1") b(5, 1, 1, 2, 1, 1, "brown-1")
			b(1, 4, 2, 6, 6, 4, "brown") b(2, 5, 1, 4, 4, 1, "tan") b(0, 7, 1, 1, 3, 3, "brown") b(7, 7, 1, 1, 3, 3, "brown") b(0, 7, 0, 2, 1, 2, "brown-1") b(6, 7, 0, 2, 1, 2, "brown-1")
			b(2, 10, 1, 4, 4, 4, "brown") b(3, 10, 0, 2, 2, 1, "tan") v.dot(3, 11, 0, "ink") v.dot(4, 11, 0, "ink") v.dot(2, 12, 1, "ink") v.dot(5, 12, 1, "ink") b(1, 13, 2, 1, 2, 1, "brown") b(6, 13, 2, 1, 2, 1, "brown")
			b(2, 14, 1, 4, 1, 4, "cloth") b(3, 15, 2, 2, 1, 2, "accent") b(3, 16, 2, 2, 1, 2, "cloth") v.dot(3, 17, 2, "white") v.dot(4, 17, 2, "white")
			b(0, 8, 0, 2, 1, 2, "trim") b(0, 9, 0, 1, 2, 1, "sky") b(1, 9, 1, 1, 1, 1, "pink") b(2, 9, 1, 4, 1, 1, "red")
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
		Mount = "Wall", Size = { 7, 9, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 4, 7, 9, 1, "wood-1") b(1, 1, 3, 5, 7, 1, "wood") b(1, 2, 1, 5, 5, 2, "brown") b(2, 2, 0, 3, 2, 1, "pink") v.dot(2, 3, 0, "pink-2") v.dot(4, 3, 0, "pink-2") b(1, 2, 0, 1, 2, 1, "bone") b(5, 2, 0, 1, 2, 1, "bone")
			v.dot(1, 5, 1, "ink") v.dot(5, 5, 1, "ink") b(0, 6, 2, 1, 2, 1, "brown-1") b(6, 6, 2, 1, 2, 1, "brown-1") b(3, 7, 1, 1, 1, 2, "soot") b(2, 5, 1, 1, 1, 1, "white") v.dot(4, 5, 1, "white") v.dot(3, 4, 1, "brown+1")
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
