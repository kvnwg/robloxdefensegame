-- Furniture: the armoury and the workshop. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep).
return {
	ArmourStand = { -- an empty suit of armour. Empty, except for the eyes
		Mount = "Floor", Size = { 6, 18, 5 }, Solid = { 0, 0, 0, 6, 16, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 6, 1, 5, "wood-1") b(1, 1, 1, 2, 5, 3, "steel-1") b(3, 1, 1, 2, 5, 3, "steel-1") b(3, 1, 1, 1, 4, 3, "soot") v.cut(2, 1, 1, 2, 1, 1) b(1, 3, 0, 1, 1, 1, "trim") b(4, 3, 0, 1, 1, 1, "trim")
			b(1, 6, 1, 4, 5, 3, "steel") b(1, 6, 1, 4, 1, 3, "trim") b(2, 7, 0, 2, 3, 1, "cloth") v.dot(2, 9, 0, "trim") v.dot(3, 8, 0, "trim")
			b(0, 9, 1, 1, 2, 3, "steel+1") b(5, 9, 1, 1, 2, 3, "steel+1") b(0, 6, 1, 1, 3, 2, "steel-1") b(5, 6, 1, 1, 3, 2, "steel-1")
			b(1, 11, 1, 4, 4, 3, "steel") b(1, 13, 0, 4, 1, 1, "ink") v.dot(1, 13, 0, "flame") v.dot(4, 13, 0, "flame") b(1, 12, 0, 4, 1, 1, "steel-1") b(1, 14, 0, 4, 1, 1, "steel+1")
			b(2, 15, 1, 2, 2, 4, "cloth") b(2, 17, 2, 2, 1, 3, "cloth") b(2, 12, 4, 2, 3, 1, "cloth")
		end,
	},
	WeaponRack = { -- a sword, an axe, a mace and a loaf of bread
		Mount = "Floor", Size = { 12, 13, 4 }, Solid = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 1, 9, 3, "wood-1") b(11, 0, 1, 1, 9, 3, "wood-1") b(0, 0, 0, 12, 2, 4, "wood") b(0, 6, 2, 12, 1, 2, "wood") b(0, 8, 3, 12, 1, 1, "wood-1")
			b(1, 2, 1, 1, 1, 1, "trim") b(1, 3, 1, 1, 2, 1, "wood-2") b(0, 5, 1, 3, 1, 1, "trim") b(1, 6, 1, 1, 6, 1, "steel+1") -- sword
			b(4, 2, 1, 1, 9, 1, "wood+1") b(3, 8, 1, 1, 3, 1, "steel") b(5, 8, 1, 1, 3, 1, "steel") b(2, 8, 1, 1, 4, 1, "steel+1") b(6, 9, 1, 1, 1, 1, "steel+1") -- axe
			b(7, 2, 1, 1, 5, 1, "wood+1") b(6, 7, 0, 3, 3, 3, "iron") v.dot(7, 10, 1, "steel") v.dot(6, 8, 0, "steel") v.dot(8, 8, 0, "steel") v.dot(7, 9, 0, "steel") -- mace
			v.front(9, 2, 0, { ".s", "ss", "sw", "ws", "ss", "sw", "ws", "ss", "sw", "ws", "s." }, { s = "straw-1", w = "straw+3" }, 2) -- the loaf
		end,
	},
	TrainingDummy = { -- has a brave face painted on
		Mount = "Floor", Size = { 9, 16, 5 }, Solid = { 3, 0, 1, 3, 14, 3 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 2, 5, 1, 1, "wood-1") b(4, 0, 0, 1, 1, 5, "wood-1") b(4, 1, 2, 1, 4, 1, "wood")
			b(2, 4, 1, 5, 5, 3, "straw") b(2, 6, 1, 5, 1, 3, "brown") b(0, 7, 2, 9, 1, 1, "wood") b(0, 6, 1, 1, 3, 3, "straw-1") b(8, 6, 1, 1, 3, 3, "straw-1")
			b(3, 7, 0, 3, 2, 1, "white") v.dot(4, 7, 0, "red") v.dot(3, 3, 1, "straw-1") v.dot(6, 3, 2, "straw-1")
			b(3, 9, 1, 3, 4, 3, "linen") v.dot(3, 11, 1, "ink") v.dot(5, 11, 1, "ink") b(3, 9, 1, 3, 1, 1, "red") v.dot(4, 10, 1, "pink")
			b(2, 13, 0, 5, 1, 5, "iron") b(3, 14, 1, 3, 2, 3, "iron") b(1, 5, 0, 2, 1, 1, "wood+1") v.dot(1, 5, 0, "red") b(6, 5, 0, 1, 1, 1, "wood+1") v.dot(6, 4, 0, "cloth")
			b(6, 11, 0, 1, 1, 2, "wood+1") v.dot(6, 12, 0, "cloth")
		end,
	},
	Grindstone = {
		Mount = "Floor", Size = { 7, 11, 8 }, Solid = { 0, 0, 1, 7, 8, 7 },
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 1, 5 }) do b(x, 0, 2, 1, 6, 1, "wood-1") b(x, 0, 6, 1, 6, 1, "wood-1") b(x, 5, 2, 1, 1, 5, "wood") end
			b(1, 1, 4, 5, 1, 1, "wood-1")
			v.tube(2, 2, 1, 3, 7, 7, "stone", "x") v.tube(2, 4, 3, 3, 3, 3, "stone-2", "x") b(0, 5, 4, 7, 1, 1, "trim") b(0, 3, 4, 1, 3, 1, "trim")
			-- the sword on it, sparks
			b(3, 9, 0, 1, 1, 5, "steel+1") b(2, 9, 5, 3, 1, 1, "trim") b(3, 9, 6, 1, 1, 2, "wood-2") v.dot(3, 9, 1, "flame") v.dot(2, 10, 2, "flame") v.dot(4, 10, 0, "fire") v.dot(4, 9, 1, "flame")
		end,
	},
	ArrowBasket = { -- arrows by the dozen and one bow that is too big for anybody
		Mount = "Floor", Size = { 6, 16, 5 },
		Draw = function(v)
			local b = v.box
			b(2, 0, 0, 4, 6, 5, "tan") b(2, 1, 0, 4, 1, 5, "brown") b(2, 4, 0, 4, 1, 5, "brown") b(3, 5, 1, 2, 1, 3, "ink")
			for i, p in ipairs({ { 2, 1, 5 }, { 4, 1, 4 }, { 3, 3, 6 }, { 5, 2, 5 } }) do
				b(p[1], 5, p[2], 1, p[3], 1, "wood+2") b(p[1], 5 + p[3], p[2], 1, 2, 1, i % 2 == 0 and "cloth" or "accent")
			end
			v.side(0, 0, 0, { "...ww", "..ww.", ".ww..", ".w...", "ww...", "w....", "tt...", "tt...", "tt...", "w....", "ww...", ".w...", ".ww..", "..ww.", "...ww" }, { w = "wood", t = "trim" }, 1)
			b(0, 1, 4, 1, 13, 1, "white")
		end,
	},
	ShieldWall = {
		Mount = "Wall", Size = { 7, 11, 3 },
		Draw = function(v)
			v.front(0, 0, 2, { "ss...ss", "sss.sss", "ss...ss", ".w...w.", "..w.w..", "...w...", "..w.w..", ".w...w.", ".w...w.", "w.....w", "t.....t" }, { s = "steel+1", t = "trim", w = "wood" })
			v.front(1, 2, 1, { ".TTT.", "TCCCT", "TCCCT", "TCCCT", ".TTT." }, { T = "trim", C = "cloth" }) v.front(1, 2, 0, { ".....", "..A..", ".ATA.", "..A..", "....." }, { T = "trim+1", A = "accent" })
		end,
	},
	HelmetShelf = { -- a knight's, a raider's, and the cook's best saucepan
		Mount = "Wall", Size = { 7, 15, 4 }, At = 4.4,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 7, 1, 4, "wood") b(0, 7, 0, 7, 1, 4, "wood") b(0, 0, 3, 7, 14, 1, "wood-1")
			b(2, 8, 0, 4, 4, 3, "steel") b(2, 9, 0, 4, 1, 1, "ink") b(2, 8, 0, 4, 1, 1, "steel-1") b(2, 10, 0, 4, 1, 1, "steel+1") b(3, 12, 0, 2, 2, 3, "cloth") b(3, 14, 1, 2, 1, 2, "cloth")
			b(0, 1, 0, 3, 2, 3, "iron") b(1, 3, 0, 1, 1, 3, "trim") b(1, 1, 0, 1, 1, 1, "trim") b(0, 3, 1, 1, 2, 1, "bone") b(2, 3, 1, 1, 2, 1, "bone")
			b(4, 1, 0, 3, 3, 3, "copper") b(4, 4, 0, 3, 1, 3, "copper+1") v.dot(5, 5, 1, "copper-1") b(4, 2, 0, 3, 1, 1, "copper-1") b(3, 3, 1, 1, 1, 1, "wood-2")
		end,
	},
	-- the workshop ------------------------------------------------------------------------------------------------
	Workbench = { -- a clockwork duck nearly finished, the saw still in the plank
		Mount = "Floor", Size = { 14, 21, 7 }, Solid = { 0, 0, 0, 14, 7, 7 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 2, 5, 7, "wood-1") b(12, 0, 0, 2, 5, 7, "wood-1") b(0, 5, 0, 14, 2, 7, "wood+1") b(2, 1, 1, 10, 1, 6, "wood-1") b(9, 2, 0, 3, 3, 6, "wood") b(10, 3, 0, 1, 1, 1, "trim") b(3, 2, 2, 4, 2, 3, "cloth") b(3, 3, 2, 4, 1, 3, "cloth-1") b(4, 4, 3, 2, 1, 1, "iron")
			b(0, 7, 0, 5, 1, 2, "tan+1") b(5, 7, 0, 1, 1, 2, "straw") v.dot(6, 6, 0, "straw") b(2, 8, 0, 1, 1, 1, "steel+1") b(2, 8, 1, 1, 2, 3, "steel+1") b(2, 8, 4, 1, 3, 1, "red")
			-- the duck
			b(5, 7, 2, 5, 3, 4, "yellow") b(4, 9, 3, 1, 2, 2, "yellow") b(8, 10, 2, 3, 3, 3, "yellow") b(11, 10, 3, 1, 1, 2, "orange") v.dot(10, 12, 2, "ink") b(6, 8, 1, 3, 1, 1, "trim") b(6, 8, 1, 1, 1, 1, "trim-1") b(6, 10, 3, 1, 2, 1, "trim") b(5, 12, 3, 3, 1, 1, "trim") b(8, 13, 3, 2, 1, 1, "copper") b(7, 9, 1, 1, 1, 1, "trim")
			-- the board: everything has its place, and one thing is missing
			b(0, 7, 6, 14, 13, 1, "wood-1") b(0, 20, 5, 14, 1, 2, "wood") b(0, 7, 6, 1, 13, 1, "wood") b(13, 7, 6, 1, 13, 1, "wood")
			b(2, 13, 5, 1, 5, 1, "wood+2") b(1, 17, 5, 3, 2, 1, "steel") b(5, 15, 5, 4, 1, 1, "steel+1") b(5, 16, 5, 3, 1, 1, "steel+1") b(8, 16, 5, 1, 2, 1, "red") b(5, 18, 5, 4, 1, 1, "wood+2") v.front(10, 14, 6, { ".ww", "www", "ww." }, { w = "white" }) b(10, 18, 5, 1, 1, 1, "trim") b(12, 17, 5, 1, 2, 1, "iron") b(11, 13, 5, 2, 1, 1, "paper")
		end,
	},
	ToolWall = { -- one tool is missing. It always is
		Mount = "Wall", Size = { 7, 12, 2 },
		Draw = function(v)
			v.box(0, 0, 1, 7, 12, 1, "wood") v.box(1, 1, 1, 5, 10, 1, "tan")
			v.front(1, 6, 0, { "iii.c", "iii.c", ".w.cc", ".w.cc", ".w..r" }, { i = "iron", w = "wood-1", c = "steel", r = "red" })
			v.front(1, 1, 0, { "ss...", "ss...", "ss...", ".r..." }, { s = "steel+1", r = "red" }) v.front(3, 1, 1, { "xxx", ".x.", ".x.", ".x." }, { x = "tan-3" })
		end,
	},
	ClockworkKnight = { -- one arm to go
		Mount = "Floor", Size = { 8, 17, 6 }, Solid = { 1, 0, 1, 6, 15, 4 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 2, 5, 3, "copper-1") b(5, 0, 1, 2, 5, 3, "copper-1") b(1, 0, 0, 2, 1, 1, "copper-1") b(5, 0, 0, 2, 1, 1, "copper-1") b(1, 3, 1, 2, 1, 3, "iron") b(5, 3, 1, 2, 1, 3, "iron")
			b(1, 5, 1, 6, 5, 4, "copper") b(2, 6, 1, 4, 3, 1, "ink") b(2, 6, 1, 2, 2, 1, "gold") b(4, 7, 1, 2, 2, 1, "steel") v.dot(3, 7, 1, "gold-2") v.dot(5, 8, 1, "steel-2")
			b(0, 5, 2, 1, 5, 2, "copper+1") b(0, 4, 1, 1, 2, 3, "iron") b(7, 8, 2, 1, 1, 1, "iron") v.dot(7, 7, 2, "red")
			b(2, 10, 2, 4, 1, 2, "iron") b(1, 11, 0, 6, 4, 5, "copper") b(1, 12, 0, 6, 1, 1, "ink") b(2, 12, 0, 1, 1, 1, "spark") v.dot(5, 12, 0, "soot") b(3, 15, 1, 2, 1, 3, "copper+1") v.dot(3, 16, 2, "red")
			b(3, 7, 5, 1, 1, 1, "trim") b(2, 13, 0, 1, 1, 1, "copper+1") b(5, 13, 0, 1, 1, 1, "copper+1")
		end,
	},
	BeaverSaw = { -- the saw broke, so they hired a specialist
		Mount = "Floor", Size = { 13, 9, 6 }, Solid = { 0, 0, 0, 13, 5, 6 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			for _, x in ipairs({ 1, 10 }) do b(x, 0, 0, 1, 3, 1, "wood-1") b(x, 0, 4, 1, 3, 1, "wood-1") b(x, 3, 1, 1, 1, 3, "wood-1") end
			b(0, 4, 1, 13, 1, 3, "tan+1") b(5, 4, 1, 2, 1, 1, "tan-1") v.cut(5, 4, 1, 2, 1, 1) b(4, 0, 1, 3, 1, 2, "straw") b(5, 1, 1, 1, 1, 1, "straw+1")
			b(6, 5, 1, 4, 3, 3, "brown") b(4, 6, 1, 3, 3, 3, "brown+1") b(4, 5, 1, 1, 1, 2, "white") b(3, 6, 1, 1, 2, 3, "brown-1") v.dot(4, 8, 1, "ink") v.dot(3, 7, 2, "ink") b(5, 8, 3, 1, 1, 1, "brown-1") b(10, 5, 1, 3, 1, 3, "soot")
			b(6, 8, 1, 1, 1, 3, "brown+1")
		end,
	},
	Blueprint = { -- trebuchet, version nine
		Mount = "Floor", Size = { 9, 15, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 0, 1, 14, 1, "wood-1") b(7, 0, 0, 1, 14, 1, "wood-1") b(4, 0, 4, 1, 4, 1, "wood-1") b(4, 4, 3, 1, 4, 1, "wood-1") b(4, 8, 2, 1, 6, 1, "wood-1") b(0, 4, 0, 9, 1, 2, "wood")
			b(0, 5, 1, 9, 9, 1, "blue-1") b(3, 14, 0, 3, 1, 2, "wood")
			v.front(1, 6, 0, { "w.....w", "ww.....", "..ww...", "...ww..", "..w.ww.", ".w...w.", "wwwwwww" }, { w = "white" })
			v.front(1, 5, 0, { ".......", "......." }, {}) b(1, 5, 0, 1, 1, 1, "red")
		end,
	},
	PaintPots = { -- the cat has been helping
		Mount = "Floor", Size = { 6, 13, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 3, 3, 3, "steel") b(0, 2, 0, 3, 1, 3, "red") v.dot(1, 1, 0, "red") b(3, 0, 1, 3, 3, 3, "steel-1") b(3, 2, 1, 3, 1, 3, "blue") v.dot(4, 1, 1, "blue") v.dot(4, 0, 1, "blue") b(1, 3, 1, 3, 3, 3, "steel") b(1, 5, 1, 3, 1, 3, "yellow") v.dot(1, 4, 1, "yellow") v.dot(3, 4, 1, "yellow") v.dot(3, 3, 1, "yellow")
			b(1, 6, 1, 3, 3, 3, "white") b(1, 9, 1, 3, 2, 3, "white") v.dot(1, 11, 2, "white") v.dot(3, 11, 2, "pink") v.dot(1, 10, 1, "ink") v.dot(3, 10, 1, "ink") v.dot(2, 9, 1, "pink") b(1, 6, 1, 1, 1, 1, "blue") b(3, 6, 1, 1, 1, 1, "red") b(4, 6, 3, 1, 1, 1, "white") b(5, 6, 3, 1, 5, 1, "white") b(5, 10, 3, 1, 2, 1, "blue")
			b(0, 3, 0, 1, 5, 1, "wood+1") b(0, 8, 0, 1, 1, 1, "trim") b(0, 9, 0, 1, 2, 1, "red") v.dot(5, 0, 0, "blue")
		end,
	},
	ArmsWall = { -- the big sword is for show. The loaf is not
		Mount = "Floor", Size = { 14, 25, 6 }, Solid = { 0, 0, 0, 14, 25, 6 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 0, 14, 1, 6, "wood-2") b(0, 1, 1, 14, 5, 5, "wood") b(0, 6, 0, 14, 1, 6, "wood+1") b(0, 7, 5, 14, 17, 1, "wood-1") for _, x in ipairs({ 0, 13 }) do b(x, 7, 4, 1, 17, 2, "wood") v.dot(x, 24, 4, "trim") end b(0, 23, 4, 14, 1, 2, "wood") b(5, 24, 4, 4, 1, 1, "trim") for _, x in ipairs({ 2, 6, 10 }) do b(x - 1, 2, 0, 4, 3, 1, "wood+1") v.dot(x, 3, 0, "trim") v.dot(x + 1, 3, 0, "trim") end
			-- two halberds, crossed
			for i = 0, 11 do local x = i // 1 b(1 + x, 8 + i, 4, 1, 2, 1, "wood+3") b(12 - x, 8 + i, 4, 1, 2, 1, "wood+3") end
			b(10, 19, 3, 3, 3, 1, "steel") b(12, 18, 3, 1, 5, 1, "steel+1") b(1, 19, 3, 3, 3, 1, "steel") b(1, 18, 3, 1, 5, 1, "steel+1")
			-- the sword
			b(6, 9, 3, 2, 2, 2, "trim") b(6, 7, 3, 2, 1, 2, "trim+1") b(6, 8, 3, 2, 2, 1, "cloth") b(4, 11, 2, 6, 1, 3, "trim") b(4, 10, 2, 1, 1, 2, "trim+1") b(9, 10, 2, 1, 1, 2, "trim+1") b(6, 11, 1, 2, 1, 1, v.pick("cloth", "heart", "glow")) b(5, 12, 3, 4, 9, 1, "steel+1") b(6, 12, 2, 2, 8, 1, "steel+2") b(6, 21, 3, 2, 1, 1, "steel+1")
			-- shields left and right
			v.tube(0, 11, 2, 5, 5, 2, "cloth", "z") v.tube(1, 12, 1, 3, 3, 1, "trim", "z") v.dot(1, 14, 2, "accent") b(10, 11, 2, 4, 4, 2, "accent") b(11, 10, 2, 2, 1, 2, "accent") b(10, 14, 1, 4, 1, 1, "trim") b(11, 12, 1, 1, 1, 1, "ink") v.dot(13, 12, 1, "ink") b(11, 11, 1, 2, 1, 1, "red")
			-- on the chest: a helmet somebody is in, a mace, the loaf
			b(0, 7, 1, 4, 3, 3, "steel") b(0, 8, 1, 4, 1, 1, "ink") v.dot(1, 8, 1, "flame") v.dot(3, 8, 1, "flame") b(1, 10, 2, 2, 1, 1, "red") b(9, 7, 0, 5, 2, 2, "tan-1") b(9, 8, 0, 5, 1, 2, "tan+1") b(10, 8, 0, 1, 1, 1, "straw") b(12, 8, 0, 1, 1, 1, "straw") b(10, 7, 3, 2, 2, 1, "iron") b(12, 7, 3, 2, 1, 1, "wood+2")
		end,
	},
}
