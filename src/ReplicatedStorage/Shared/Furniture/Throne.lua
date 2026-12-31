-- Furniture: the throne room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	FrogThrone = { -- His Majesty is waiting for a kiss
		Mount = "Floor", Size = { 12, 19, 8 }, Solid = { 0, 0, 0, 12, 6, 8 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 12, 1, 8, "rock") b(1, 1, 1, 10, 1, 7, "rock+1") b(4, 1, 0, 4, 1, 8, "cloth") b(4, 0, 0, 4, 1, 1, "cloth")
			b(2, 2, 2, 8, 3, 6, "wood") b(3, 5, 2, 6, 1, 5, "cloth") b(2, 5, 2, 1, 2, 5, "trim") b(9, 5, 2, 1, 2, 5, "trim") b(2, 2, 2, 8, 1, 1, "trim") v.dot(2, 7, 2, "trim+1") v.dot(9, 7, 2, "trim+1")
			b(2, 5, 7, 8, 11, 1, "wood") b(3, 6, 6, 6, 9, 1, "cloth") b(2, 6, 6, 1, 11, 2, "trim") b(9, 6, 6, 1, 11, 2, "trim") b(2, 15, 6, 8, 1, 2, "trim") b(4, 16, 6, 4, 1, 2, "trim") b(5, 17, 6, 2, 1, 2, v.pick("cloth", "heart", "glow")) b(5, 18, 6, 2, 1, 1, "trim") v.dot(2, 17, 6, "trim+1") v.dot(9, 17, 6, "trim+1")
			if v.unreal() then b(0, 10, 7, 1, 5, 1, "glow") b(11, 10, 7, 1, 5, 1, "glow") b(0, 1, 0, 1, 1, 1, "glow") b(11, 1, 0, 1, 1, 1, "glow") end
			-- the frog
			b(4, 6, 3, 4, 3, 3, "green") b(4, 6, 2, 1, 1, 2, "green-1") b(7, 6, 2, 1, 1, 2, "green-1") b(5, 6, 3, 2, 2, 1, "green+3") b(4, 9, 3, 4, 2, 3, "green") b(4, 9, 3, 4, 1, 1, "green+3") b(4, 11, 3, 1, 1, 1, "white") b(7, 11, 3, 1, 1, 1, "white") b(5, 11, 4, 2, 1, 2, "gold") v.dot(5, 12, 4, "gold") v.dot(6, 12, 5, "gold") b(4, 9, 2, 4, 1, 1, "red-1") v.cut(4, 9, 2, 4, 1, 1)
			v.dot(4, 11, 4, "green") v.dot(7, 11, 4, "green") b(4, 11, 2, 1, 1, 1, "ink") b(7, 11, 2, 1, 1, 1, "ink")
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
