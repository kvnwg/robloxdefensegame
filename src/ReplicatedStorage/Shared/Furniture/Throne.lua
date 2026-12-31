-- Furniture: the throne room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	FrogThrone = { -- His Majesty is waiting for a kiss
		Mount = "Floor", Size = { 14, 26, 11 }, Solid = { 0, 0, 2, 14, 6, 9 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 1, 11, "rock") b(1, 1, 2, 12, 1, 9, "rock+1") b(4, 0, 0, 6, 1, 11, "cloth") b(4, 1, 2, 6, 1, 9, "cloth") b(4, 0, 0, 1, 1, 2, "trim") b(9, 0, 0, 1, 1, 2, "trim")
			b(1, 2, 4, 12, 4, 7, "wood") b(2, 2, 4, 10, 1, 1, "trim") b(3, 6, 4, 8, 1, 6, "cloth") b(1, 6, 4, 2, 2, 7, "wood") b(11, 6, 4, 2, 2, 7, "wood") b(1, 8, 4, 2, 1, 7, "trim") b(11, 8, 4, 2, 1, 7, "trim") b(1, 8, 4, 2, 1, 1, "trim+1") b(11, 8, 4, 2, 1, 1, "trim+1")
			b(2, 7, 10, 10, 14, 1, "wood") b(3, 7, 9, 8, 13, 1, "cloth") for _, p in ipairs({ { 4, 18 }, { 9, 18 }, { 3, 15 }, { 10, 15 }, { 3, 12 }, { 10, 12 } }) do v.dot(p[1], p[2], 9, "trim") end
			b(1, 9, 9, 1, 14, 2, "trim") b(12, 9, 9, 1, 14, 2, "trim") b(2, 20, 9, 10, 2, 2, "trim") b(3, 22, 9, 8, 1, 2, "trim") b(5, 23, 9, 4, 1, 2, "trim") b(6, 24, 9, 2, 2, 2, "trim+1") b(1, 23, 9, 1, 2, 2, "trim+1") b(12, 23, 9, 1, 2, 2, "trim+1") b(6, 20, 8, 2, 2, 1, v.pick("cloth", "heart", "glow"))
			if v.unreal() then for _, x in ipairs({ 0, 13 }) do b(x, 11, 10, 1, 9, 1, "glow") b(x, 1, 3, 1, 1, 7, "glow") end end
			-- the frog, his cape, his sceptre, and a fly that hasn't noticed
			b(4, 7, 5, 6, 5, 4, "green") b(5, 7, 4, 4, 4, 1, "green+3") b(3, 7, 3, 2, 1, 3, "green-1") b(9, 7, 3, 2, 1, 3, "green-1") b(3, 8, 6, 1, 5, 3, "red") b(10, 8, 6, 1, 5, 3, "red") b(3, 12, 5, 8, 1, 1, "white")
			b(3, 9, 4, 1, 1, 3, "green-1") b(10, 9, 3, 1, 1, 4, "green-1") b(11, 9, 3, 1, 8, 1, "trim") b(11, 17, 3, 1, 1, 1, "heart") b(11, 9, 3, 1, 1, 1, "green-1")
			b(4, 12, 4, 6, 3, 5, "green") b(4, 12, 4, 6, 1, 1, "green+3") b(4, 13, 4, 6, 1, 1, "green-2") b(4, 15, 4, 2, 2, 2, "green") b(8, 15, 4, 2, 2, 2, "green") b(4, 15, 3, 2, 1, 1, "white") b(8, 15, 3, 2, 1, 1, "white") b(5, 15, 3, 1, 1, 1, "ink") b(8, 15, 3, 1, 1, 1, "ink") b(5, 15, 6, 4, 2, 3, "gold") v.cut(6, 16, 6, 2, 1, 3) b(6, 16, 6, 1, 1, 1, "red")
			b(6, 13, 2, 1, 1, 2, "pink") b(6, 14, 1, 1, 1, 1, "soot")
		end,
	},
	CrownCushion = {
		Mount = "Floor", Size = { 6, 14, 5 }, Solid = { 0, 0, 0, 6, 8, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "rock-1") b(1, 1, 1, 4, 5, 3, "rock") b(1, 3, 1, 4, 1, 3, "rock-1") b(0, 6, 0, 6, 1, 5, "rock+1") b(0, 7, 0, 6, 1, 5, "cloth") b(1, 8, 0, 4, 1, 5, "cloth+1") for _, x in ipairs({ 0, 5 }) do v.dot(x, 8, 0, "trim") v.dot(x, 8, 4, "trim") end
			b(0, 9, 0, 6, 2, 5, "gold") v.cut(1, 9, 1, 4, 2, 3) b(1, 9, 1, 4, 1, 3, "cloth-1") for _, x in ipairs({ 0, 5 }) do for _, z in ipairs({ 0, 2, 4 }) do v.dot(x, 11, z, "gold+1") end end b(2, 11, 0, 2, 1, 1, "gold+1") b(2, 12, 0, 2, 1, 1, "red") b(2, 11, 4, 2, 1, 1, "gold+1") v.dot(1, 9, 0, "blue") v.dot(4, 9, 0, "blue") b(2, 9, 0, 2, 1, 1, "red")
		end,
	},
	HornStand = { -- the herald is off sick; the goose is doing it
		Mount = "Floor", Size = { 10, 15, 6 }, Solid = { 2, 0, 1, 5, 9, 4 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 1, 2, 1, 2, "orange") b(5, 0, 1, 2, 1, 2, "orange") b(3, 1, 2, 1, 1, 1, "orange") b(5, 1, 2, 1, 1, 1, "orange") b(2, 2, 1, 5, 4, 4, "white") b(3, 3, 5, 3, 2, 1, "white-1") b(2, 3, 1, 5, 2, 1, "cloth") v.dot(4, 4, 0, "trim")
			b(3, 6, 1, 3, 5, 2, "white") b(3, 10, 0, 3, 3, 3, "white") v.dot(3, 12, 0, "ink") v.dot(5, 12, 0, "ink") b(3, 13, 0, 3, 1, 3, "cloth") b(4, 14, 1, 1, 1, 2, "accent")
			b(6, 10, 0, 1, 1, 1, "orange") b(6, 10, 1, 1, 1, 1, "orange") b(7, 10, 0, 2, 1, 1, "trim") b(9, 9, 0, 1, 3, 2, "trim+1") b(7, 7, 0, 1, 3, 1, "cloth") b(8, 7, 0, 1, 3, 1, "accent")
		end,
	},
	RoyalGong = {
		Mount = "Floor", Size = { 8, 15, 5 }, Solid = { 0, 0, 1, 8, 14, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 1, 5, "wood-1") b(7, 0, 0, 1, 1, 5, "wood-1") b(0, 1, 2, 1, 12, 1, "wood") b(7, 1, 2, 1, 12, 1, "wood") b(0, 13, 2, 8, 1, 1, "cloth") b(0, 14, 2, 1, 1, 1, "trim") b(7, 14, 2, 1, 1, 1, "trim") b(2, 11, 2, 1, 2, 1, "iron") b(5, 11, 2, 1, 2, 1, "iron")
			v.tube(1, 4, 2, 6, 7, 1, "trim", "z") v.tube(2, 5, 1, 4, 5, 1, "trim+1", "z") b(3, 7, 1, 2, 1, 1, "trim-1") b(6, 1, 0, 1, 5, 1, "wood+1") b(5, 5, 0, 3, 2, 1, "red") b(6, 0, 0, 1, 1, 1, "wood+1")
		end,
	},
	RoyalBanner = {
		Mount = "Wall", Size = { 7, 16, 2 }, Sway = true, At = 4.4,
		Draw = function(v)
			v.box(0, 14, 0, 7, 1, 1, "trim") v.dot(3, 15, 0, "trim") v.dot(3, 14, 1, "trim") v.dot(0, 15, 0, "trim+1") v.dot(6, 15, 0, "trim+1")
			v.front(0, 0, 1, { -- a frog, crowned
				"CCCCCCC", "TCCCCCT", "TCtCtCT", "TCtttCT", "TAACAAT", "TAiAiAT", "TAAAAAT", "TAiiiAT", "TCAAACT", "TCCCCCT", "TtttttT", "TCCCCCT", ".TCCCT.", "..TCT..",
			}, { C = "cloth", T = "trim", A = "accent", i = "ink", t = "trim+1" })
		end,
	},
}
