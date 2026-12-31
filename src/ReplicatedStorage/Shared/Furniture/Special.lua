-- Furniture for the special rooms (PROPOSAL.md): the Forge, the Barracks, the Storm Spire. How a piece is written:
-- Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	ForgeHearth = {
		Mount = "Floor", Size = { 14, 19, 8 }, Solid = { 0, 0, 1, 14, 19, 7 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 10, 6, 7, "rock-1") b(0, 5, 0, 10, 1, 8, "rock") b(1, 2, 1, 3, 2, 1, "rock+1") b(6, 1, 1, 2, 1, 1, "rock") b(5, 3, 1, 2, 1, 1, "rock+1") b(1, 6, 1, 8, 1, 6, "ember") b(2, 6, 2, 3, 2, 3, "fire") b(5, 7, 3, 3, 1, 2, "fire") b(3, 8, 3, 1, 1, 1, "flame") b(6, 7, 2, 1, 1, 1, "flame") b(1, 6, 1, 2, 1, 2, "soot") b(7, 6, 5, 2, 1, 2, "soot")
			b(0, 6, 7, 10, 6, 1, "rock-2") b(0, 6, 4, 1, 6, 4, "rock-1") b(9, 6, 4, 1, 6, 4, "rock-1") b(0, 12, 2, 10, 2, 6, "iron") b(1, 14, 3, 8, 2, 5, "iron+1") b(3, 16, 4, 4, 3, 4, "rock") v.dot(2, 13, 2, "iron+2") v.dot(7, 13, 2, "iron+2")
			b(6, 7, 0, 1, 1, 3, "ember") b(6, 7, 0, 1, 1, 1, "steel")
			b(10, 4, 3, 4, 1, 4, "wood") b(10, 5, 3, 4, 2, 4, "red-1") b(10, 7, 3, 4, 1, 4, "wood") b(13, 0, 3, 1, 4, 1, "wood-1") b(13, 0, 6, 1, 4, 1, "wood-1") b(12, 8, 4, 2, 1, 1, "wood+1") b(10, 0, 2, 3, 3, 3, "steel-1") b(10, 2, 2, 3, 1, 3, "water")
		end,
	},
	Anvil = { -- the blade is still too hot to argue with
		Mount = "Floor", Size = { 10, 10, 6 }, Solid = { 1, 0, 0, 8, 8, 6 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 0, 6, 3, 6, "brown") b(3, 2, 1, 4, 1, 4, "brown+1") b(2, 1, 0, 6, 1, 6, "iron") b(3, 3, 1, 4, 1, 4, "iron-1") b(4, 4, 1, 2, 1, 4, "iron-1") b(2, 5, 1, 6, 2, 4, "iron") b(0, 6, 2, 2, 1, 2, "iron") b(8, 6, 1, 1, 1, 4, "iron") b(2, 6, 1, 6, 1, 4, "iron+1")
			b(3, 7, 2, 5, 1, 1, "fire") v.dot(2, 7, 2, "flame") b(8, 7, 2, 2, 1, 1, "wood-1") b(4, 7, 4, 1, 1, 1, "steel") b(4, 7, 3, 2, 2, 2, "steel+1") b(6, 8, 4, 3, 1, 1, "wood+1") v.dot(3, 9, 1, "flame") v.dot(6, 8, 0, "fire")
		end,
	},
	SwordRowTrough = {
		Mount = "Floor", Size = { 12, 11, 5 }, Solid = { 0, 0, 0, 12, 5, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 12, 1, 5, "wood-2") b(0, 1, 0, 12, 4, 5, "wood") b(0, 2, 0, 12, 1, 5, "iron") b(1, 4, 1, 10, 1, 3, "water") for i, x in ipairs({ 2, 5, 8 }) do b(x, 4, 2, 1, 4, 1, "steel+1") b(x - 1, 8, 2, 3, 1, 1, i == 2 and "copper" or "trim") b(x, 9, 2, 1, 2, 1, "wood-2") end v.dot(10, 6, 2, "white") v.dot(10, 8, 3, "white-1") v.dot(9, 5, 1, "white")
		end,
	},
	BunkBed = { -- boots off, says the sign. Boots on, says the top bunk
		Mount = "Floor", Size = { 14, 18, 7 }, Solid = { 0, 0, 0, 14, 12, 7 }, Spot = "Corner", Cover = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 13 }) do for _, z in ipairs({ 0, 6 }) do b(x, 0, z, 1, 14, 1, "wood-1") end b(x, 12, 1, 1, 1, 5, "wood-1") end
			for i, y in ipairs({ 2, 9 }) do b(1, y, 0, 12, 1, 7, "wood") b(1, y + 1, 0, 12, 1, 7, "white") b(1, y + 2, 1, 2, 1, 5, "white") b(4, y + 2, 0, 9, 1, 7, i == 1 and "cloth" or "accent") b(5, y + 1, 0, 8, 1, 1, i == 1 and "cloth" or "accent") end
			b(5, 12, 1, 7, 2, 4, "accent") b(12, 12, 1, 1, 3, 2, "brown-1") b(12, 12, 4, 1, 3, 2, "brown-1") b(2, 12, 2, 2, 3, 3, "skin") b(2, 14, 2, 2, 2, 3, "steel") v.dot(3, 13, 2, "ink") b(4, 12, 2, 1, 1, 2, "tan-1")
			b(6, 5, 2, 3, 2, 2, "tan") b(6, 7, 2, 1, 2, 2, "tan") v.dot(6, 7, 2, "ink") v.dot(6, 8, 2, "tan-1") b(7, 6, 1, 1, 1, 1, "tan-1")
			b(9, 0, 1, 2, 2, 1, "brown-1") b(9, 0, 0, 2, 1, 1, "brown-1") b(2, 0, 0, 5, 2, 3, "wood+1") v.dot(4, 1, 0, "trim") b(11, 3, 0, 1, 8, 1, "wood+1")
		end,
	},
	CardTable = { -- five aces, and a dagger to settle it
		Mount = "Floor", Size = { 9, 10, 8 }, Solid = { 1, 0, 1, 7, 6, 6 },
		Draw = function(v)
			local b = v.box
			b(3, 0, 3, 3, 1, 3, "wood-1") b(4, 1, 4, 1, 4, 1, "wood-1") v.tube(0, 5, 0, 9, 1, 8, "wood", "y") v.tube(1, 5, 1, 7, 1, 6, "leaf", "y") v.tube(0, 4, 0, 9, 1, 8, "wood-1", "y")
			b(2, 6, 1, 1, 1, 1, "white") b(4, 6, 1, 1, 1, 1, "white") b(5, 6, 2, 1, 1, 1, "red") b(3, 6, 5, 1, 1, 2, "white") b(1, 6, 3, 1, 1, 2, "white") b(5, 6, 5, 2, 1, 2, "gold") b(5, 7, 5, 1, 1, 1, "gold+1") b(6, 6, 1, 2, 2, 2, "copper") b(6, 8, 1, 2, 1, 2, "white") b(3, 6, 3, 1, 2, 1, "steel+1") b(2, 8, 3, 3, 1, 1, "trim") v.dot(3, 9, 3, "red")
		end,
	},
	SockLine = {
		Mount = "Ceiling", Size = { 16, 6, 2 }, Hold = { 14, 1 }, Sway = true,
		Draw = function(v)
			v.box(0, 5, 0, 1, 1, 1, "wood-1") v.box(15, 5, 0, 1, 1, 1, "wood-1") v.box(0, 4, 0, 16, 1, 1, "white")
			v.front(0, 0, 0, { "rr..wwwww.aa..gg", "rr..wrwrw.aa..gg", "ww..wwwww.cc..gg", "rrr.ww.ww.aaa.gg" }, { r = "red", w = "white", a = "accent", c = "cloth", g = "grey" })
		end,
	},
	StormCoil = {
		Mount = "Floor", Size = { 11, 19, 8 }, Solid = { 2, 0, 0, 7, 14, 8 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			v.tube(1, 0, 0, 9, 2, 8, "iron", "y") v.tube(1, 2, 0, 9, 1, 8, "trim", "y") b(4, 3, 3, 3, 10, 2, "soot") for y = 3, 11, 2 do v.tube(3, y, 1, 5, 1, 6, "copper", "y") end
			v.tube(2, 13, 1, 7, 1, 6, "copper+1", "y") b(4, 14, 3, 3, 3, 3, "spark") b(5, 13, 4, 1, 5, 1, "spark") b(3, 15, 4, 5, 1, 1, "spark") b(5, 15, 2, 1, 1, 5, "white") v.cut(5, 15, 2, 1, 1, 1) v.cut(5, 15, 6, 1, 1, 1)
			v.dot(2, 16, 3, "spark") v.dot(1, 17, 3, "spark") v.dot(1, 18, 3, "spark") v.dot(9, 14, 3, "spark") v.dot(10, 13, 3, "spark") v.dot(10, 12, 3, "spark") v.dot(9, 11, 3, "spark") v.dot(8, 17, 5, "spark") v.dot(9, 18, 5, "spark") b(3, 1, 0, 1, 1, 1, "heart") b(7, 1, 0, 1, 1, 1, "goo")
		end,
	},
	JarBattery = { -- the pickles are in the one that doesn't hum
		Mount = "Floor", Size = { 11, 10, 5 }, Solid = { 0, 0, 0, 11, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 11, 2, 5, "wood") b(0, 1, 0, 11, 1, 5, "wood-1") for i, x in ipairs({ 0, 4, 8 }) do b(x, 2, 1, 3, 4, 3, i == 3 and "leaf+1" or "sky") if i < 3 then b(x + 1, 2, 1, 1, 3, 1, "spark") end b(x, 6, 1, 3, 1, 3, "copper") b(x + 1, 7, 2, 1, 2, 1, "copper") end b(1, 9, 2, 5, 1, 1, "copper") v.dot(3, 8, 2, "spark") b(8, 3, 1, 1, 2, 1, "green") b(10, 3, 1, 1, 2, 1, "green")
			b(4, 0, 0, 3, 1, 1, "yellow") v.dot(5, 0, 0, "ink")
		end,
	},
}
