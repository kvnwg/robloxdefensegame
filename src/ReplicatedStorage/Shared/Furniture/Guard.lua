-- Furniture: the guards' things along the passage of a gate. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep)
-- as seen from the front; at most 5 deep (2 studs), so that there is room to walk through.
return {
	NappingGuard = { -- on duty since the wall was built
		Mount = "Floor", Size = { 8, 15, 5 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 5, 1, 4, "wood-1") b(1, 1, 2, 1, 2, 1, "wood") b(5, 1, 2, 1, 2, 1, "wood") b(1, 1, 4, 5, 2, 1, "wood") b(1, 3, 1, 5, 1, 4, "wood+1")
			-- legs out, hands folded, chin on the chest
			b(1, 4, 0, 2, 1, 4, "steel") b(4, 4, 0, 2, 1, 4, "steel") b(1, 0, 0, 2, 4, 1, "steel-1") b(4, 0, 0, 2, 4, 1, "steel-1") b(1, 0, 0, 2, 1, 1, "iron") b(4, 0, 0, 2, 1, 1, "iron")
			b(1, 5, 2, 5, 4, 3, "steel") b(2, 5, 1, 3, 3, 1, "cloth") b(3, 6, 1, 1, 1, 1, "trim") b(0, 6, 2, 1, 3, 3, "steel-1") b(6, 6, 2, 1, 3, 3, "steel-1") b(1, 5, 1, 1, 1, 1, "iron") b(5, 5, 1, 1, 1, 1, "iron")
			b(2, 8, 1, 4, 4, 3, "steel+1") b(2, 9, 0, 4, 2, 1, "steel") b(2, 10, 0, 4, 1, 1, "ink") b(3, 12, 2, 1, 2, 2, "red") b(4, 12, 3, 1, 1, 2, "red-1")
			-- the spear is awake
			b(7, 0, 3, 1, 12, 1, "wood+2") b(7, 12, 3, 1, 2, 1, "white") v.dot(7, 14, 3, "white") b(7, 11, 2, 1, 1, 1, "red")
			b(0, 9, 2, 1, 2, 2, "yellow") v.dot(0, 10, 1, "orange") v.dot(0, 11, 3, "yellow") -- (somebody has moved in on the shoulder)
		end,
	},
	GuardTable = { -- soup of the day, since Tuesday
		Mount = "Floor", Size = { 8, 9, 5 }, Solid = { 0, 0, 0, 8, 7, 5 },
		Draw = function(v)
			local b = v.box
			b(3, 0, 1, 2, 5, 3, "wood-1") b(2, 0, 0, 4, 1, 5, "wood-2") b(0, 5, 0, 8, 1, 5, "wood+1") b(1, 4, 1, 6, 1, 3, "wood")
			b(1, 6, 1, 3, 1, 3, "copper") b(1, 7, 1, 3, 1, 3, "leaf+1") b(2, 7, 2, 1, 1, 1, "orange") v.dot(1, 7, 3, "white") b(3, 7, 2, 1, 2, 1, "wood+2")
			b(5, 6, 0, 2, 1, 2, "paper") v.dot(5, 6, 0, "red") b(6, 6, 3, 1, 2, 1, "white") v.dot(6, 7, 3, "brown") b(5, 6, 3, 1, 1, 1, "straw") v.dot(7, 6, 0, "white")
		end,
	},
	GuardStool = { -- the helmet leaks. The daisies don't mind
		Mount = "Floor", Size = { 5, 10, 4 }, Solid = { 0, 0, 0, 5, 7, 4 },
		Draw = function(v)
			local b = v.box
			v.legs(0, 0, 5, 4, 3, "wood-1") b(0, 3, 0, 5, 1, 4, "wood+1") b(1, 1, 1, 3, 1, 2, "wood")
			b(1, 4, 0, 3, 2, 3, "steel") b(0, 5, 0, 5, 1, 4, "steel-1") b(1, 6, 1, 3, 1, 2, "soil") b(1, 7, 1, 1, 2, 1, "leaf") b(3, 7, 2, 1, 1, 1, "leaf") b(1, 8, 1, 1, 1, 1, "white") v.dot(1, 9, 1, "yellow") b(3, 8, 2, 1, 1, 1, "pink") b(2, 7, 1, 1, 1, 1, "yellow")
		end,
	},
	KeyHooks = { -- front door, back door, treasury, fish
		Mount = "Wall", Size = { 9, 9, 2 },
		Draw = function(v)
			local b = v.box
			b(0, 7, 1, 9, 2, 1, "wood") b(0, 8, 0, 9, 1, 1, "wood+1") for _, x in ipairs({ 1, 3, 5, 7 }) do v.dot(x, 7, 0, "iron") end
			v.front(0, 0, 0, { "ggg.s.b.b", "g.g.s..b.", "ggg.s.bbb", ".g..ssbbb", ".gg.s.bib", ".g..ss.b.", ".gg......" }, { g = "gold", s = "steel", b = "sky-1", i = "ink" })
		end,
	},
	ShooMat = { -- for the monsters. They can't read it either
		Mount = "Floor", Size = { 19, 1, 9 }, Flat = true,
		Draw = function(v)
			v.box(0, 0, 0, 19, 1, 9, "cloth") v.box(1, 0, 1, 17, 1, 7, "straw")
			v.plan(2, 0, 2, { "iii.i.i.iii.iii", "i...i.i.i.i.i.i", "iii.iii.i.i.i.i", "..i.i.i.i.i.i.i", "iii.i.i.iii.iii" }, { i = "ink" })
		end,
	},
}
