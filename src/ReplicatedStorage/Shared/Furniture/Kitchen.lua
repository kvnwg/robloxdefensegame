-- Furniture: the kitchen and the dining hall. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	CookHearth = { -- a stone hearth up to the beams, a stew pot over the fire and sausages drying on the hood
		Mount = "Floor", Size = { 14, 26, 9 }, Solid = true, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 1, 9, "rock-2") b(0, 1, 2, 3, 9, 7, "rock") b(11, 1, 2, 3, 9, 7, "rock") b(3, 1, 8, 8, 9, 1, "soot")
			for _, p in ipairs({ { 0, 2, 2 }, { 1, 5, 1 }, { 0, 7, 2 }, { 12, 1, 2 }, { 11, 4, 1 }, { 12, 6, 2 } }) do b(p[1], p[2], 2, p[3], 1, 1, "rock-1") end b(1, 3, 2, 2, 1, 1, "rock+1") b(11, 8, 2, 2, 1, 1, "rock+1") b(0, 4, 4, 1, 1, 2, "rock-1") b(13, 5, 5, 1, 1, 2, "rock-1")
			b(0, 10, 1, 14, 2, 8, "wood") b(0, 10, 1, 14, 1, 1, "wood-1") b(2, 10, 1, 1, 1, 1, "trim") b(11, 10, 1, 1, 1, 1, "trim")
			b(1, 12, 2, 12, 3, 7, "rock") b(2, 15, 3, 10, 3, 6, "rock") b(3, 18, 4, 8, 3, 5, "rock") b(4, 21, 5, 6, 5, 4, "rock") b(3, 24, 4, 8, 1, 5, "rock-1")
			b(2, 13, 2, 2, 1, 1, "rock-1") b(8, 14, 2, 3, 1, 1, "rock+1") b(4, 16, 3, 2, 1, 1, "rock+1") b(8, 17, 3, 2, 1, 1, "rock-1") b(5, 19, 4, 2, 1, 1, "rock-1") b(7, 22, 5, 2, 1, 1, "rock+1")
			-- the fire, and the pot on its chain
			b(3, 1, 3, 8, 1, 4, "wood-3") b(4, 2, 3, 6, 1, 3, "fire") b(5, 3, 4, 4, 1, 2, "flame") v.dot(4, 3, 3, "flame") v.dot(9, 3, 4, "fire") v.dot(10, 2, 3, "ember") v.dot(3, 2, 4, "ember")
			b(4, 5, 2, 6, 3, 5, "iron") b(5, 4, 3, 4, 1, 3, "iron-1") b(4, 8, 2, 6, 1, 5, "iron-1") b(5, 8, 3, 4, 1, 3, "orange") v.dot(5, 8, 3, "green") v.dot(8, 8, 4, "bone") v.dot(6, 8, 5, "red") b(9, 8, 3, 1, 2, 1, "wood+1") b(6, 9, 5, 1, 1, 1, "iron")
			-- sausages, and what stands on the mantel
			for i, x in ipairs({ 1, 3, 10, 12 }) do b(x, 8 - i % 2, 0, 1, 2 + i % 2, 1, "red-1") v.dot(x, 8 - i % 2, 0, "red+1") v.dot(x, 10, 0, "linen") end
			b(1, 12, 1, 2, 2, 1, "accent") b(4, 12, 1, 1, 3, 1, "copper") b(6, 12, 1, 3, 3, 1, "white") b(7, 13, 1, 1, 1, 1, "sky") b(10, 12, 1, 1, 1, 1, "grey") v.dot(11, 12, 1, "grey+1") v.dot(12, 12, 1, "yellow")
			b(13, 1, 1, 1, 7, 1, "iron") b(12, 1, 0, 2, 2, 1, "iron-1")
		end,
	},
	KitchenCounter = { -- a cake with a bite out of it, a fish that has seen better days, a mouse at home in the cupboard
		Mount = "Floor", Size = { 12, 11, 6 }, Solid = { 0, 0, 0, 12, 7, 6 }, Spot = "Middle", Tops = { { 8, 7, 1, 4, 4 } },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 12, 1, 5, "wood-2") b(0, 1, 0, 12, 5, 6, "wood") b(0, 6, 0, 12, 1, 6, "rock+1")
			b(1, 2, 0, 3, 3, 1, "cloth") b(5, 2, 0, 3, 3, 1, "cloth") b(9, 1, 0, 2, 3, 1, "ink") v.dot(3, 3, 0, "trim") v.dot(5, 3, 0, "trim")
			v.dot(9, 1, 0, "grey") v.dot(9, 2, 0, "pink") -- the mouse
			b(0, 7, 1, 5, 1, 4, "white") b(1, 8, 1, 4, 2, 4, "pink") b(1, 10, 1, 4, 1, 4, "white") b(1, 9, 1, 4, 1, 4, "bone") b(3, 8, 1, 2, 3, 2, "brown") v.cut(4, 8, 1, 1, 3, 2) v.cut(3, 10, 1, 1, 1, 2) v.dot(2, 10, 3, "red")
			b(5, 7, 0, 3, 1, 3, "wood+2") b(5, 8, 1, 2, 1, 1, "sky-1") v.dot(7, 8, 0, "sky-1") v.dot(7, 8, 2, "sky-1") v.dot(5, 8, 1, "ink")
			b(6, 7, 4, 2, 3, 2, "copper") b(6, 10, 4, 2, 1, 2, "green")
		end,
	},
	CheeseCupboard = { -- the big one has a tenant
		Mount = "Floor", Size = { 8, 17, 5 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 16, 5, "wood") b(7, 0, 0, 1, 16, 5, "wood") b(0, 0, 4, 8, 16, 1, "wood-3")
			for _, y in ipairs({ 0, 7, 12 }) do b(0, y, 0, 8, 1, 5, "wood+1") end
			b(0, 16, 0, 8, 1, 5, "wood-1") b(3, 16, 0, 2, 1, 1, "trim")
			-- a wheel with a slice out of it, the mouse in the hole
			v.front(1, 1, 1, { ".yyy..", "yyoyy.", "yyyy..", "yhyy..", "yhyyyy", ".yyyy." }, { y = "yellow", o = "yellow-3", h = "ink" }, 3)
			v.front(1, 1, 0, { ".rrr..", "r...r.", "r.....", "r.....", "r....r", ".rrrr." }, { r = "red" })
			v.dot(2, 2, 1, "grey+1") v.dot(2, 3, 1, "grey+1") v.dot(2, 2, 0, "pink") b(5, 1, 0, 2, 1, 1, "yellow+1")
			b(1, 8, 1, 2, 3, 2, "red-1") b(1, 8, 1, 2, 1, 2, "bone") b(4, 8, 1, 3, 2, 3, "tan") b(4, 10, 1, 3, 1, 3, "tan+1") b(5, 10, 1, 1, 1, 1, "brown")
			b(1, 13, 1, 2, 1, 2, "sky") b(1, 14, 1, 2, 1, 2, "wood-1") b(4, 13, 1, 1, 3, 2, "green") b(6, 13, 1, 1, 2, 2, "accent")
		end,
	},
	PumpSink = { -- the washing-up, day four
		Mount = "Floor", Size = { 8, 15, 6 }, Solid = { 0, 0, 0, 8, 7, 6 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 8, 2, 5, "rock-1") b(0, 2, 0, 8, 4, 6, "rock") b(0, 5, 0, 8, 1, 6, "rock+1") b(1, 5, 1, 5, 1, 3, "water") v.dot(2, 5, 1, "white") v.dot(4, 5, 2, "white")
			b(1, 3, 0, 1, 1, 1, "rock-1") b(5, 2, 0, 2, 1, 1, "rock-1")
			b(3, 6, 5, 1, 5, 1, "iron") b(3, 9, 3, 1, 1, 2, "iron") v.dot(3, 8, 3, "iron") b(3, 11, 4, 1, 1, 2, "iron") b(2, 11, 4, 1, 2, 1, "red")
			b(3, 6, 3, 1, 2, 1, "sky")
			local plates = { "white", "cloth", "white", "accent", "white", "cloth" }
			for i, c in ipairs(plates) do b(5 + i % 2, 5 + i, 2, 2, 1, 3, c) end
			b(5, 12, 2, 2, 2, 2, "accent-1") v.dot(5, 14, 2, "white")
		end,
	},
	FeastTable = { -- a boar with an apple, a pie, a table cloth that has been through things, and a guest who came early
		Mount = "Floor", Size = { 18, 12, 16 }, Solid = { 0, 0, 0, 18, 6, 16 }, Tops = { { 13, 6, 4, 4, 4 } }, Island = true,
		Draw = function(v)
			local b = v.box
			local function chair(x, w, back, c) -- its back to the front or to the back of the canvas
				local z, zb = back and 12 or 0, back and 15 or 0
				v.legs(x, z, w, 4, 3, "wood-2") b(x, 3, z, w, 1, 4, "wood+1") b(x, 4, zb, w, 5, 1, "wood") b(x + 1, 5, zb, w - 2, 3, 1, c) b(x + 1, 4, back and 12 or 1, w - 2, 1, 3, c)
			end
			chair(2, 4, false, "cloth") chair(12, 4, false, "cloth") chair(1, 4, true, "accent") chair(13, 4, true, "accent")
			-- the host's chair, and the guest
			b(6, 0, 12, 6, 4, 4, "wood-1") b(6, 4, 15, 6, 7, 1, "wood") b(7, 5, 15, 4, 5, 1, "cloth") b(6, 11, 15, 1, 1, 1, "trim") b(11, 11, 15, 1, 1, 1, "trim") b(8, 11, 15, 2, 1, 1, "trim")
			b(8, 4, 13, 2, 1, 2, "bone-1") b(8, 5, 13, 2, 3, 1, "bone") b(7, 7, 13, 4, 1, 1, "bone") b(7, 6, 11, 1, 1, 3, "bone") b(10, 6, 11, 1, 1, 3, "bone") b(7, 8, 12, 4, 3, 3, "white") b(7, 9, 12, 1, 1, 1, "ink") b(10, 9, 12, 1, 1, 1, "ink") b(8, 8, 12, 2, 1, 1, "bone-2") b(8, 7, 12, 2, 1, 1, "red")
			-- the table
			for _, x in ipairs({ 2, 14 }) do b(x, 0, 5, 2, 5, 6, "wood-1") b(x, 0, 4, 2, 1, 8, "wood-2") end b(4, 1, 7, 10, 1, 2, "wood-2")
			b(1, 5, 4, 16, 1, 8, "wood") b(4, 5, 4, 9, 1, 8, "cloth") b(4, 3, 4, 9, 2, 1, "cloth") b(4, 3, 11, 9, 2, 1, "cloth") v.front(4, 2, 4, { "C.CC.CC.C" }, { C = "trim" }) v.front(4, 2, 11, { "CC.C.CC.C" }, { C = "trim" }) b(9, 4, 4, 2, 1, 1, "purple")
			b(5, 6, 6, 7, 1, 4, "trim+1") b(7, 7, 6, 4, 3, 4, "brown") b(7, 7, 6, 4, 1, 4, "brown-1") b(5, 7, 7, 2, 2, 2, "brown+1") v.dot(6, 9, 7, "brown") v.dot(6, 9, 8, "brown") b(4, 7, 7, 1, 1, 2, "red") b(5, 7, 6, 1, 1, 1, "green") b(11, 7, 9, 1, 1, 1, "green") b(11, 7, 7, 1, 2, 1, "bone") b(8, 10, 7, 2, 1, 2, "brown+1")
			b(1, 6, 6, 3, 1, 3, "tan") b(1, 7, 6, 3, 1, 3, "tan+1") v.dot(2, 7, 7, "red") v.cut(3, 6, 6, 1, 2, 1)
			b(14, 6, 9, 1, 3, 1, "trim") b(13, 8, 9, 3, 1, 1, "trim") for _, x in ipairs({ 13, 14, 15 }) do v.dot(x, 9, 9, "white") v.dot(x, 10, 9, "flame") end
			b(3, 6, 4, 2, 1, 1, "white") b(2, 6, 10, 2, 1, 1, "white") b(8, 6, 11, 2, 1, 1, "trim") b(6, 6, 4, 1, 2, 1, "trim") b(12, 6, 11, 1, 2, 1, "trim") b(10, 6, 4, 2, 1, 1, "yellow")
		end,
	},
	CakeCart = { -- three floors of cake and one fork that couldn't wait
		Mount = "Floor", Size = { 7, 16, 7 }, Solid = { 0, 0, 0, 7, 14, 7 },
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 0, 5 }) do b(x, 0, 0, 2, 2, 1, "trim") b(x, 0, 6, 2, 2, 1, "trim") end
			b(0, 2, 0, 7, 1, 7, "wood") b(0, 3, 0, 7, 1, 7, "white")
			b(0, 4, 0, 7, 3, 7, "pink") b(0, 6, 0, 7, 1, 7, "white") b(1, 7, 1, 5, 3, 5, "cloth+2") b(1, 9, 1, 5, 1, 5, "white") b(2, 10, 2, 3, 2, 3, "pink") b(2, 11, 2, 3, 1, 3, "white")
			v.front(0, 5, 0, { "W.WW.WW" }, { W = "white" }) v.front(1, 8, 1, { "W.W.W" }, { W = "white" })
			v.cut(5, 4, 0, 2, 3, 2) b(4, 4, 0, 1, 2, 2, "tan") b(5, 4, 2, 2, 2, 1, "tan") b(5, 4, 1, 1, 1, 1, "tan")
			b(3, 12, 3, 1, 2, 1, "red") v.dot(3, 14, 3, "green") b(0, 7, 5, 1, 2, 1, "steel")
		end,
	},
	OgreChair = { -- made for a guest of honour, with his bone still on it
		Mount = "Floor", Size = { 7, 14, 7 }, Solid = { 0, 0, 0, 7, 5, 7 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 2, 4, 2, "wood-1") b(5, 0, 0, 2, 4, 2, "wood-1") b(0, 0, 5, 2, 12, 2, "wood-1") b(5, 0, 5, 2, 12, 2, "wood-1")
			b(0, 4, 0, 7, 1, 7, "wood") b(1, 5, 1, 5, 1, 4, "cloth") b(0, 8, 5, 7, 5, 1, "wood") b(1, 9, 5, 5, 3, 1, "cloth") b(2, 13, 5, 3, 1, 1, "trim")
			b(0, 12, 5, 1, 2, 2, "bone") b(6, 12, 5, 1, 2, 2, "bone") b(0, 6, 1, 1, 1, 4, "wood+1") b(6, 6, 1, 1, 1, 4, "wood+1") b(0, 5, 1, 1, 1, 1, "wood") b(6, 5, 1, 1, 1, 1, "wood")
			b(2, 6, 2, 3, 1, 1, "bone") v.dot(1, 6, 1, "bone") v.dot(1, 6, 3, "bone") b(4, 6, 1, 2, 1, 1, "bone") v.dot(5, 6, 3, "bone") b(3, 10, 4, 1, 1, 1, "ink") v.cut(3, 10, 4, 1, 1, 1)
		end,
	},
	BottleRack = { -- the middle one is a very small ship
		Mount = "Floor", Size = { 9, 15, 4 }, Solid = { 0, 0, 0, 9, 12, 4 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 13, 4, "wood") b(8, 0, 0, 1, 13, 4, "wood") b(0, 0, 3, 9, 13, 1, "wood-3") for _, y in ipairs({ 0, 6, 12 }) do b(0, y, 0, 9, 1, 4, "wood+1") end
			local function bottle(x, y, c, tall) b(x, y, 1, 2, tall, 2, c) b(x, y + tall, 1, 1, 2, 1, c) v.dot(x, y + tall + 1, 1, "red") b(x, y + 1, 1, 2, 1, 1, "paper") end
			bottle(1, 1, "green", 3) bottle(3, 1, "red-1", 2) bottle(6, 1, "green-1", 3) bottle(1, 7, "purple", 2) bottle(6, 7, "teal", 3) bottle(4, 7, "accent", 2) v.cut(4, 7, 0, 2, 5, 3) b(4, 7, 1, 1, 3, 2, "accent") v.dot(4, 10, 1, "accent") v.dot(4, 11, 1, "red")
			b(1, 13, 1, 5, 2, 2, "sky") b(6, 13, 1, 1, 1, 1, "sky") b(7, 13, 1, 1, 1, 1, "wood-1") b(2, 13, 1, 3, 1, 1, "brown") v.dot(3, 14, 1, "white") v.dot(4, 14, 1, "white")
		end,
	},
	PanRack = { -- copper pans and a ham nobody owns up to
		Mount = "Ceiling", Size = { 14, 6, 3 }, Hold = { 14, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(0, 5, 1, 14, 1, 1, "wood-1") v.dot(0, 5, 0, "trim") v.dot(13, 5, 0, "trim")
			v.front(0, 0, 1, { ".ii.", ".cc.", "cCCc", "cCCc", ".cc." }, { i = "iron", c = "copper", C = "copper+2" }) v.front(0, 0, 0, { "....", ".cc.", "c..c", "c..c", ".cc." }, { c = "copper" })
			v.front(10, 0, 1, { ".ww.", ".ss.", "sSSs", "sSSs", ".ss." }, { w = "wood", s = "iron", S = "iron+2" }) v.front(10, 0, 0, { "....", ".ss.", "s..s", "s..s", ".ss." }, { s = "iron" })
			b(6, 3, 1, 1, 2, 1, "bone") b(5, 1, 0, 3, 2, 3, "pink-1") b(6, 0, 1, 1, 1, 1, "pink-1") b(5, 2, 0, 3, 1, 3, "red-1") b(8, 3, 1, 1, 2, 1, "white") b(8, 2, 1, 1, 1, 1, "white-1")
		end,
	},
	SpiceShelf = { -- salt, pepper, and the one nobody opens
		Mount = "Wall", Size = { 7, 10, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 7, 1, 3, "wood") b(0, 5, 0, 7, 1, 3, "wood") b(0, 0, 2, 1, 9, 1, "wood-1") b(6, 0, 2, 1, 9, 1, "wood-1") b(0, 0, 2, 7, 6, 1, "wood-2")
			local function jar(x, y, c, w, h) b(x, y, 0, w, h, 2, c) b(x, y + h, 0, w, 1, 2, "white") end
			jar(0, 1, "red", 2, 2) jar(3, 1, "yellow", 1, 2) jar(5, 1, "leaf", 2, 1)
			jar(1, 6, "purple", 2, 2) v.dot(1, 7, 0, "white") v.dot(2, 7, 0, "white") v.dot(1, 6, 0, "ink") v.dot(2, 6, 0, "ink") jar(4, 6, "orange", 1, 2) jar(6, 6, "brown", 1, 1)
		end,
	},
	BreadBasket = { -- the mouse says it came with the basket
		Mount = "Floor", Size = { 6, 11, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 5, 5, "tan-1") b(0, 1, 0, 6, 1, 5, "tan+1") b(0, 3, 0, 6, 1, 5, "tan+1") b(0, 4, 0, 6, 1, 5, "cloth") v.cut(1, 4, 1, 4, 1, 3) b(1, 4, 1, 4, 1, 3, "white")
			b(1, 4, 2, 1, 5, 2, "straw-1") v.dot(1, 6, 2, "straw+2") v.dot(1, 8, 2, "straw+2") b(4, 4, 3, 1, 7, 1, "straw-1") v.dot(4, 7, 3, "straw+2") v.dot(4, 9, 3, "straw+2") b(2, 5, 3, 2, 2, 1, "brown") b(2, 6, 3, 2, 1, 1, "brown+2")
			b(3, 5, 1, 2, 2, 1, "grey+1") v.dot(3, 7, 1, "pink") v.dot(4, 7, 1, "pink") v.dot(3, 6, 0, "ink") v.cut(3, 6, 0, 1, 1, 1) v.dot(3, 6, 1, "ink") v.dot(4, 5, 0, "pink") v.dot(4, 5, 1, "grey+2")
			v.front(1, 0, 0, { "a..a", "aa.a" }, { a = "tan" })
		end,
	},
	SkeletonWaiter = { -- the soup has been ready since the siege
		Mount = "Floor", Size = { 6, 17, 5 }, Solid = { 1, 0, 1, 4, 14, 3 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 2, 1, 5, 1, "bone") b(4, 0, 2, 1, 5, 1, "bone") b(1, 0, 1, 1, 1, 2, "ink") b(4, 0, 1, 1, 1, 2, "ink") b(1, 4, 2, 4, 2, 2, "ink")
			b(1, 6, 2, 4, 5, 2, "ink") b(2, 6, 1, 2, 4, 1, "white") v.dot(2, 9, 1, "cloth") v.dot(3, 9, 1, "cloth") v.dot(2, 7, 1, "trim") v.dot(3, 8, 1, "white") b(1, 4, 3, 1, 2, 2, "ink") b(4, 4, 3, 1, 2, 2, "ink")
			b(1, 11, 1, 4, 4, 3, "bone") v.dot(1, 13, 1, "ink") v.dot(4, 13, 1, "ink") b(2, 11, 1, 2, 1, 1, "bone-2") v.dot(4, 14, 1, "ink") b(1, 15, 1, 4, 1, 3, "bone+1")
			b(5, 7, 2, 1, 4, 1, "ink") b(5, 10, 1, 1, 1, 1, "ink") b(0, 7, 2, 1, 4, 1, "ink") b(0, 7, 1, 1, 1, 1, "bone") b(0, 5, 0, 1, 3, 1, "white")
			b(3, 11, 0, 3, 1, 1, "trim") b(3, 10, 0, 3, 1, 2, "trim") b(4, 11, 0, 2, 2, 1, "trim+1") v.dot(5, 13, 0, "trim") v.cut(3, 11, 0, 1, 1, 1)
		end,
	},
}
