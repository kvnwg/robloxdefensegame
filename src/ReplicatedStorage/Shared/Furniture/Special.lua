-- Furniture for the special rooms (PROPOSAL.md): the Forge, the Barracks, the Storm Spire. How a piece is written:
-- Furniture.Canvas. Size = cubes (wide, high, deep) as seen from the front.
return {
	ForgeHearth = {
		Mount = "Floor", Size = { 14, 26, 10 }, Solid = { 0, 0, 1, 14, 26, 9 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 11, 6, 9, "rock-1") b(0, 6, 0, 11, 1, 10, "rock") b(1, 2, 1, 3, 2, 1, "rock+1") b(7, 1, 1, 2, 1, 1, "rock") b(6, 4, 1, 2, 1, 1, "rock+1") b(4, 0, 1, 3, 3, 1, "ink") b(5, 0, 1, 1, 1, 1, "ember")
			b(1, 7, 1, 9, 1, 8, "ember") b(2, 7, 2, 7, 2, 6, "ember") b(2, 8, 3, 5, 2, 4, "fire") b(6, 8, 4, 3, 2, 3, "fire") b(3, 10, 4, 3, 2, 2, "fire") b(4, 10, 4, 1, 3, 1, "flame") b(7, 9, 3, 1, 2, 1, "flame") b(3, 9, 3, 2, 1, 1, "flame") b(1, 7, 1, 2, 1, 2, "soot") b(8, 7, 7, 2, 1, 2, "soot")
			b(0, 7, 9, 11, 9, 1, "rock-2") for _, x in ipairs({ 0, 10 }) do b(x, 7, 5, 1, 9, 5, "rock-1") b(x, 10, 5, 1, 1, 2, "rock+1") end b(0, 16, 2, 11, 2, 8, "iron") b(1, 18, 3, 9, 2, 7, "iron+1") b(2, 20, 4, 7, 2, 6, "iron") b(3, 22, 5, 5, 4, 5, "rock") b(3, 25, 5, 5, 1, 5, "rock-1") for _, x in ipairs({ 1, 4, 6, 9 }) do v.dot(x, 17, 2, "iron+2") end b(5, 23, 5, 2, 1, 1, "rock+1")
			b(7, 8, 0, 1, 1, 4, "ember") b(7, 8, 0, 1, 1, 1, "steel") b(2, 13, 1, 1, 3, 1, "iron-1") b(2, 11, 1, 1, 2, 1, "steel") b(8, 14, 1, 1, 2, 1, "iron-1") b(7, 12, 1, 3, 2, 1, "steel-1")
			-- the bellows have a face by now; the trough steams
			b(11, 6, 3, 3, 1, 5, "wood") b(11, 7, 3, 3, 3, 5, "red-1") b(11, 10, 3, 3, 1, 5, "wood") b(13, 0, 3, 1, 6, 1, "wood-1") b(13, 0, 7, 1, 6, 1, "wood-1") b(13, 11, 4, 1, 2, 1, "wood+1") b(11, 8, 3, 1, 1, 1, "ink") b(13, 8, 3, 1, 1, 1, "ink") b(11, 0, 1, 2, 4, 4, "steel-1") b(11, 3, 1, 2, 1, 4, "water") b(12, 3, 1, 1, 1, 1, "steel-1")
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
		Mount = "Floor", Size = { 14, 24, 9 }, Solid = { 0, 0, 0, 14, 20, 9 }, Spot = "Corner", Cover = true,
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 13 }) do for _, z in ipairs({ 0, 8 }) do b(x, 0, z, 1, 21, 1, "wood-1") v.dot(x, 21, z, "trim") end for _, y in ipairs({ 4, 11, 18 }) do b(x, y, 1, 1, 2, 7, "wood-1") end end
			for i, y in ipairs({ 2, 9, 16 }) do local c = ({ "cloth", "accent", "green" })[i] b(1, y, 0, 12, 1, 9, "wood") b(1, y + 1, 0, 12, 1, 9, "white") b(1, y + 2, 1, 3, 1, 7, "white") b(5, y + 2, 0, 8, 1, 9, c) b(6, y + 1, 0, 6, 1, 1, c) b(5, y + 2, 0, 1, 1, 9, c .. "+2") end
			-- top: helmet and boots stay on. Middle: a snorer. Bottom: the dog
			b(6, 19, 2, 6, 2, 5, "green") b(12, 19, 2, 1, 3, 2, "brown-1") b(12, 19, 5, 1, 3, 2, "brown-1") b(2, 19, 3, 3, 3, 4, "skin") b(2, 21, 3, 3, 2, 4, "steel") b(1, 21, 2, 4, 1, 1, "steel-1") v.dot(4, 20, 2, "pink") b(3, 23, 3, 1, 1, 4, "red")
			b(6, 12, 2, 6, 2, 6, "accent") b(2, 12, 3, 3, 3, 4, "skin") b(2, 13, 2, 1, 1, 1, "ink") b(4, 13, 2, 1, 1, 1, "ink") v.cut(2, 13, 2, 3, 1, 1) b(2, 13, 3, 1, 1, 1, "ink") b(4, 13, 3, 1, 1, 1, "ink") b(3, 12, 2, 1, 1, 1, "pink") b(2, 15, 3, 3, 1, 4, "orange") b(5, 14, 0, 1, 1, 1, "white") b(6, 15, 0, 2, 1, 1, "white")
			b(6, 5, 2, 5, 3, 3, "tan") b(5, 6, 1, 3, 3, 3, "tan") b(5, 7, 1, 1, 1, 1, "ink") b(7, 7, 1, 1, 1, 1, "ink") b(6, 6, 0, 1, 1, 1, "tan+1") v.dot(6, 7, 0, "ink") b(5, 9, 2, 1, 1, 1, "brown") b(7, 9, 2, 1, 1, 1, "brown") b(11, 6, 3, 1, 2, 1, "tan-1")
			-- the ladder, boots, a box, the sign
			for _, x in ipairs({ 10, 12 }) do b(x, 0, 0, 1, 20, 1, "wood+1") end for y = 1, 19, 3 do b(11, y, 0, 1, 1, 1, "wood+2") end b(7, 0, 0, 2, 1, 2, "brown-1") b(7, 1, 1, 2, 1, 1, "brown-1") b(1, 0, 1, 5, 2, 4, "wood+1") b(3, 1, 0, 1, 1, 1, "trim") b(0, 13, 0, 1, 2, 1, "paper")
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
		Mount = "Floor", Size = { 14, 26, 11 }, Solid = { 1, 0, 0, 12, 21, 11 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			v.tube(1, 0, 0, 12, 2, 11, "iron", "y") v.tube(1, 2, 0, 12, 1, 11, "trim", "y") v.tube(2, 3, 1, 10, 1, 9, "iron+1", "y") b(5, 4, 4, 4, 14, 3, "soot") for y = 5, 15, 2 do v.tube(4, y, 2, 6, 1, 7, "copper", "y") end
			v.tube(2, 18, 1, 10, 1, 9, "copper+1", "y") v.tube(3, 17, 2, 8, 1, 7, "copper-1", "y") v.ball(4, 19, 3, 6, 5, 5, "spark") b(6, 24, 5, 2, 2, 1, "spark") b(3, 21, 5, 1, 1, 1, "white") b(10, 21, 5, 1, 1, 1, "white") b(6, 21, 2, 2, 1, 1, "white")
			-- it finds its own way down
			for _, p in ipairs({ { 2, 22 }, { 1, 23 }, { 0, 24 }, { 11, 20 }, { 12, 19 }, { 12, 18 }, { 11, 17 }, { 12, 16 }, { 13, 15 }, { 13, 14 }, { 12, 13 }, { 12, 12 }, { 1, 19 }, { 0, 18 }, { 1, 17 }, { 1, 16 }, { 0, 15 } }) do v.dot(p[1], p[2], 4, "spark") end
			b(4, 1, 0, 2, 1, 1, "heart") b(8, 1, 0, 2, 1, 1, "goo") b(0, 0, 0, 2, 6, 2, "iron-1") b(0, 6, 0, 1, 3, 1, "red") b(0, 4, 0, 2, 1, 1, "yellow") b(12, 0, 0, 2, 4, 2, "steel") b(12, 4, 0, 2, 1, 2, "spark")
		end,
	},
	IceChest = { -- somebody has moved in
		Mount = "Floor", Size = { 13, 13, 9 }, Solid = { 0, 0, 0, 13, 7, 9 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 13, 1, 9, "wood-1") b(0, 1, 0, 13, 6, 9, "sky") b(0, 1, 0, 4, 3, 9, "sky+2") b(9, 1, 0, 4, 3, 9, "sky-1") b(4, 4, 0, 5, 3, 9, "sky+1") b(4, 1, 0, 5, 3, 1, "sky+3")
			v.cut(1, 6, 1, 11, 1, 7) b(1, 5, 1, 11, 1, 7, "white") for i, x in ipairs({ 0, 2, 5, 8, 11 }) do b(x, 7 - i % 3 - 1, 0, 1, i % 3 + 1, 1, "white") end
			-- a penguin in its bath of snow, and what is left of the fish
			b(4, 6, 3, 5, 5, 4, "ink") b(5, 6, 2, 3, 4, 1, "white") b(4, 11, 3, 5, 2, 4, "ink") v.dot(5, 10, 2, "white") v.dot(7, 10, 2, "white") b(6, 9, 1, 1, 1, 1, "orange") v.dot(3, 8, 4, "ink") v.dot(9, 8, 4, "ink") v.dot(3, 9, 4, "ink") v.dot(10, 9, 4, "ink")
			b(4, 10, 2, 5, 1, 1, "ink") v.dot(5, 10, 2, "white") v.dot(7, 10, 2, "white") b(11, 6, 4, 1, 3, 1, "bone") b(10, 9, 4, 3, 1, 1, "bone") v.dot(11, 7, 3, "bone")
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
