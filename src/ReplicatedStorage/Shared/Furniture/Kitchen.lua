-- Furniture: the kitchen and the dining hall. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	CookHearth = { -- a stone hearth with a stew pot over the fire and sausages drying on the hood
		Mount = "Floor", Size = { 12, 19, 7 }, Solid = true, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 12, 1, 6, "rock-2") b(0, 1, 2, 2, 8, 5, "rock") b(10, 1, 2, 2, 8, 5, "rock") b(2, 1, 6, 8, 8, 1, "soot")
			b(0, 3, 2, 2, 1, 1, "rock-1") b(1, 6, 2, 1, 1, 1, "rock+1") b(10, 2, 2, 1, 1, 1, "rock+1") b(11, 5, 2, 1, 2, 1, "rock-1")
			b(0, 9, 1, 12, 2, 6, "wood") b(0, 9, 1, 12, 1, 1, "wood-1")
			b(1, 11, 2, 10, 3, 5, "rock") b(2, 14, 3, 8, 2, 4, "rock") b(3, 16, 4, 6, 3, 3, "rock") b(3, 12, 2, 2, 1, 1, "rock-1") b(7, 13, 2, 2, 1, 1, "rock+1") b(5, 17, 4, 2, 1, 1, "rock-1")
			-- fire, pot
			b(3, 1, 3, 6, 1, 3, "wood-3") b(4, 2, 3, 4, 1, 2, "fire") b(5, 3, 4, 2, 1, 1, "flame") v.dot(3, 2, 4, "flame") v.dot(8, 3, 4, "fire")
			b(3, 4, 2, 6, 3, 4, "iron") b(3, 7, 2, 6, 1, 4, "iron-1") b(4, 7, 3, 4, 1, 2, "orange") v.dot(5, 7, 3, "green") v.dot(7, 7, 4, "bone") b(8, 7, 3, 1, 2, 1, "wood+1")
			-- sausages
			for i, x in ipairs({ 1, 3, 8, 10 }) do b(x, 8 - i % 2, 0, 1, 2 + i % 2, 1, "red-1") v.dot(x, 8 - i % 2, 0, "red+1") end
			b(5, 11, 1, 2, 2, 1, "accent") v.dot(5, 13, 1, "white")
		end,
	},
	KitchenCounter = { -- a cake with a bite out of it, a fish that has seen better days, a mouse at home in the cupboard
		Mount = "Floor", Size = { 12, 11, 6 }, Solid = { 0, 0, 0, 12, 7, 6 }, Spot = "Middle", Tops = { { 9, 7, 1, 3, 4 } },
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 12, 1, 5, "wood-2") b(0, 1, 0, 12, 5, 6, "wood") b(0, 6, 0, 12, 1, 6, "rock+1")
			b(1, 2, 0, 3, 3, 1, "cloth") b(5, 2, 0, 3, 3, 1, "cloth") b(9, 1, 0, 2, 3, 1, "ink") v.dot(3, 3, 0, "trim") v.dot(5, 3, 0, "trim")
			v.dot(9, 1, 0, "grey") v.dot(9, 2, 0, "pink") -- the mouse
			b(0, 7, 1, 5, 1, 4, "white") b(1, 8, 1, 4, 2, 4, "pink") b(1, 10, 1, 4, 1, 4, "white") b(1, 9, 1, 4, 1, 4, "bone") b(3, 8, 1, 2, 3, 2, "brown") v.cut(4, 8, 1, 1, 3, 2) v.cut(3, 10, 1, 1, 1, 2) v.dot(2, 10, 3, "red")
			b(5, 7, 0, 4, 1, 3, "wood+2") b(5, 8, 1, 3, 1, 1, "sky-1") v.dot(8, 8, 0, "sky-1") v.dot(8, 8, 2, "sky-1") v.dot(5, 8, 1, "ink")
			b(6, 7, 4, 2, 3, 2, "copper") b(6, 10, 4, 2, 1, 2, "green")
		end,
	},
	CheeseCupboard = { -- one cheese, one very large mouse hole, one owner looking out of it
		Mount = "Floor", Size = { 8, 17, 5 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 1, 16, 5, "wood") b(7, 0, 0, 1, 16, 5, "wood") b(0, 0, 4, 8, 16, 1, "wood-2")
			for _, y in ipairs({ 0, 6, 11 }) do b(0, y, 0, 8, 1, 5, "wood+1") end
			b(0, 16, 0, 8, 1, 5, "wood-1")
			b(1, 1, 1, 6, 5, 3, "yellow") b(1, 1, 0, 6, 5, 1, "yellow") b(2, 1, 0, 4, 4, 1, "yellow+1") b(3, 1, 0, 2, 2, 2, "ink") v.dot(5, 4, 0, "yellow-2") v.dot(2, 3, 0, "yellow-2") v.dot(1, 5, 0, "red")
			v.dot(3, 1, 1, "grey+1") v.dot(4, 1, 1, "grey+1") v.dot(3, 1, 0, "pink")
			b(1, 7, 1, 2, 3, 2, "red-1") b(1, 7, 1, 2, 1, 2, "bone") b(4, 7, 1, 3, 2, 3, "tan") b(4, 9, 1, 3, 1, 3, "tan+1") b(5, 9, 1, 1, 1, 1, "brown")
			b(1, 12, 1, 2, 2, 2, "sky") b(1, 14, 1, 2, 1, 2, "wood-1") b(4, 12, 1, 1, 3, 2, "green") b(6, 12, 1, 1, 2, 2, "accent")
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
	FeastTable = { -- a boar with an apple, a pie, goblets, and a table cloth that has been through things
		Mount = "Floor", Size = { 14, 11, 8 }, Solid = { 0, 0, 0, 14, 6, 8 }, Spot = "Middle", Tops = { { 0, 6, 2, 3, 4 } }, Island = true,
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 14, 8, 5, "wood-1") b(0, 5, 0, 14, 1, 8, "wood")
			b(3, 5, 0, 8, 1, 8, "cloth") b(3, 3, 0, 8, 2, 1, "cloth") v.front(3, 2, 0, { "C.CC.CC." }, { C = "trim" })
			b(1, 4, 1, 12, 1, 6, "wood-2")
			b(4, 6, 1, 7, 1, 6, "trim+1") b(5, 7, 2, 5, 3, 4, "brown") b(5, 7, 2, 5, 1, 4, "brown-1") b(3, 7, 3, 2, 2, 2, "brown+1") v.dot(3, 9, 3, "brown") v.dot(3, 9, 4, "brown") b(3, 7, 2, 1, 1, 1, "red") v.dot(4, 9, 2, "ink")
			b(6, 7, 1, 3, 1, 1, "green") b(10, 7, 5, 1, 1, 1, "green") b(9, 10, 3, 1, 1, 2, "bone")
			b(11, 6, 1, 3, 1, 3, "tan") b(11, 7, 1, 3, 1, 3, "tan+1") v.dot(12, 7, 2, "red") v.cut(11, 6, 1, 1, 2, 1)
			b(12, 6, 5, 1, 2, 1, "trim") v.dot(12, 8, 5, "purple") b(11, 6, 6, 1, 3, 1, "white") v.dot(11, 9, 6, "flame")
		end,
	},
	CakeCart = { -- three floors of cake and one fork that couldn't wait
		Mount = "Floor", Size = { 7, 16, 7 },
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
	BottleRack = { -- one of them is a message in a bottle, one is a very small ship
		Mount = "Floor", Size = { 9, 14, 4 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 9, 13, 4, "wood") b(0, 13, 0, 9, 1, 4, "wood-1")
			local colors = { "green", "red-1", "purple", "green-1", "sky", "red-1", "accent", "green", "purple", "green", "red", "teal" }
			for i = 0, 11 do
				local x, y = i % 3 * 3 + 0, i // 3 * 3 + 1
				b(x + (x == 0 and 1 or 0), y, 0, 2, 2, 2, "ink") b(x + (x == 0 and 1 or 0), y, 0, 1, 1, 2, colors[i + 1])
			end
			b(3, 7, 0, 2, 2, 2, "sky") v.dot(3, 7, 0, "wood-2") v.dot(4, 7, 0, "wood-2") v.dot(3, 8, 0, "white") b(6, 1, 0, 2, 1, 1, "paper")
		end,
	},
	PanRack = { -- copper pans and a ham nobody owns up to
		Mount = "Ceiling", Size = { 12, 6, 4 }, Hold = { 10, 1 }, Sway = true,
		Draw = function(v)
			local b = v.box
			b(1, 5, 1, 1, 1, 1, "iron") b(10, 5, 1, 1, 1, 1, "iron") b(0, 4, 1, 12, 1, 1, "wood-1")
			b(0, 1, 0, 3, 2, 3, "copper") b(1, 3, 1, 1, 1, 1, "iron") b(1, 2, 0, 1, 1, 1, "copper+1")
			b(4, 0, 1, 2, 3, 2, "pink-1") b(4, 0, 1, 2, 1, 2, "red-1") b(4, 3, 1, 1, 1, 1, "bone") b(7, 1, 0, 2, 2, 3, "iron") b(7, 3, 1, 1, 1, 1, "iron-1")
			b(10, 2, 0, 2, 1, 3, "copper") b(10, 3, 1, 1, 1, 1, "iron") b(10, 1, 1, 1, 1, 1, "white") b(9, 3, 1, 1, 1, 1, "white")
		end,
	},
	SpiceShelf = {
		Mount = "Wall", Size = { 8, 7, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 2, 0, 8, 1, 3, "wood") b(0, 1, 2, 1, 1, 1, "wood-1") b(7, 1, 2, 1, 1, 1, "wood-1")
			for i, c in ipairs({ "red", "yellow", "green", "orange" }) do b(i * 2 - 2, 3, 0, 1, 2, 2, c) b(i * 2 - 2, 5, 0, 1, 1, 2, "white") end
			b(7, 3, 1, 1, 3, 1, "purple") b(2, 0, 1, 1, 2, 1, "white") b(3, 1, 1, 1, 1, 1, "white-1") b(5, 0, 1, 1, 2, 1, "red") v.dot(5, 1, 0, "red-1") v.dot(4, 6, 1, "green")
		end,
	},
}
