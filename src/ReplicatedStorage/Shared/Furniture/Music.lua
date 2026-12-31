-- Furniture: the music room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	SkeletonPiano = { -- plays requests. Has played the same one since 1204
		Mount = "Floor", Size = { 13, 15, 8 }, Solid = { 0, 0, 3, 13, 10, 5 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(0, 0, 5, 13, 11, 3, "wood") b(0, 11, 5, 13, 1, 3, "wood-1") b(0, 0, 3, 1, 5, 2, "wood-1") b(12, 0, 3, 1, 5, 2, "wood-1") b(0, 4, 3, 13, 1, 2, "wood-1") b(1, 5, 3, 11, 1, 2, "white") b(1, 7, 5, 11, 3, 1, "cloth")
			for _, x in ipairs({ 2, 3, 5, 7, 8, 10 }) do v.dot(x, 5, 4, "ink") end
			b(5, 8, 4, 3, 3, 1, "paper") b(1, 12, 6, 1, 2, 1, "white") v.dot(1, 14, 6, "flame") b(10, 12, 5, 2, 1, 2, "bone")
			-- the pianist turns round
			b(4, 0, 0, 1, 2, 1, "wood-2") b(7, 0, 0, 1, 2, 1, "wood-2") b(4, 0, 2, 1, 2, 1, "wood-2") b(7, 0, 2, 1, 2, 1, "wood-2") b(4, 2, 0, 4, 1, 3, "cloth")
			b(5, 3, 0, 2, 1, 2, "bone-1") b(5, 4, 1, 2, 4, 1, "bone") b(4, 5, 0, 4, 1, 2, "bone") b(4, 7, 0, 4, 1, 2, "bone") b(3, 6, 1, 1, 2, 2, "bone") b(8, 6, 1, 1, 2, 2, "bone") b(3, 6, 2, 1, 1, 2, "bone") b(8, 6, 2, 1, 1, 2, "bone")
			b(4, 8, 0, 4, 3, 3, "bone") b(4, 9, 0, 1, 1, 1, "ink") b(7, 9, 0, 1, 1, 1, "ink") b(5, 8, 0, 2, 1, 1, "bone-2") b(3, 11, 0, 6, 1, 4, "ink") b(4, 12, 0, 4, 3, 3, "ink") b(4, 12, 0, 4, 1, 3, "cloth")
		end,
	},
	PipeOrgan = {
		Mount = "Floor", Size = { 13, 18, 7 }, Solid = true, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 3, 13, 8, 4, "wood") b(0, 7, 2, 13, 1, 5, "wood-1") b(0, 0, 3, 13, 1, 4, "wood-1") b(3, 3, 1, 7, 1, 3, "wood-1") b(3, 4, 1, 7, 1, 2, "white") b(3, 5, 2, 7, 1, 1, "white") for _, x in ipairs({ 4, 6, 7, 9 }) do v.dot(x, 4, 2, "ink") end b(3, 0, 1, 1, 3, 1, "wood-1") b(9, 0, 1, 1, 3, 1, "wood-1") b(5, 1, 2, 3, 1, 1, "trim")
			b(0, 8, 6, 13, 9, 1, "wood-2")
			local tall = { 9, 8, 6, 5, 7, 9, 10, 9, 7, 5, 6, 8, 9 }
			for x = 0, 12 do
				b(x, 8, 4 + x % 2, 1, tall[x + 1], 2 - x % 2, x % 2 == 0 and "trim" or "trim-1") v.dot(x, 9, 4 + x % 2, "ink")
				v.dot(x, 7 + tall[x + 1], 4 + x % 2, v.pick("trim+2", "trim+2", x % 2 == 0 and "glow" or "star"))
			end
			b(0, 17, 5, 3, 1, 2, "wood") b(10, 17, 5, 3, 1, 2, "wood") b(1, 4, 3, 1, 2, 1, "trim") b(11, 4, 3, 1, 2, 1, "trim")
		end,
	},
	Harp = {
		Mount = "Floor", Size = { 9, 17, 4 },
		Draw = function(v)
			v.box(1, 0, 0, 8, 1, 4, "trim-1")
			v.front(0, 1, 1, {
				"....TTTT.", "TTTTT..TT", "TT.s.s..T", ".Ts.s.s.T", ".Ts.s.s.T", ".Ts.s.s.T", ".Ts.s.s.T", ".TTs.s.TT", "..Ts.s.T.", "..TT.s.T.", "...T.sTT.", "...TT.T..", "....TTT..", "....TT...", "....TT...", "....TT...",
			}, { T = "trim", s = "white" }, 1)
			v.front(0, 1, 2, {
				"....TTTT.", "TTTTT..TT", "TT......T", ".T......T", ".T......T", ".T......T", ".T......T", ".TT....TT", "..T....T.", "..TT...T.", "...T..TT.", "...TT.T..", "....TTT..", "....TT...", "....TT...", "....TT...",
			}, { T = "trim" }, 1)
			v.box(0, 14, 0, 2, 2, 1, "cloth") v.dot(8, 12, 1, "heart")
		end,
	},
	DrumKit = { -- the big one is smiling because it knows what is coming
		Mount = "Floor", Size = { 13, 11, 8 }, Solid = { 3, 0, 1, 7, 7, 5 },
		Draw = function(v)
			local b = v.box
			v.tube(3, 0, 1, 7, 7, 5, "cloth", "z") v.tube(3, 0, 1, 7, 7, 1, "trim", "z") v.tube(4, 1, 0, 5, 5, 1, "white", "z") v.dot(5, 4, 0, "ink") v.dot(7, 4, 0, "ink") b(5, 2, 0, 3, 1, 1, "ink") b(6, 2, 0, 1, 1, 1, "red")
			b(0, 2, 2, 3, 3, 3, "accent") b(0, 5, 2, 3, 1, 3, "white") v.dot(0, 0, 2, "iron") b(1, 0, 3, 1, 2, 1, "iron") b(10, 2, 2, 3, 3, 3, "accent") b(10, 5, 2, 3, 1, 3, "white") b(11, 0, 3, 1, 2, 1, "iron") v.cut(0, 0, 2, 1, 1, 1)
			b(1, 0, 6, 1, 9, 1, "iron") b(0, 9, 5, 4, 1, 3, "trim+1") b(11, 0, 6, 1, 8, 1, "iron") b(9, 8, 5, 4, 1, 3, "trim+1") b(4, 7, 3, 4, 1, 1, "wood+2") b(6, 7, 4, 3, 1, 1, "wood+2") v.dot(1, 10, 6, "iron")
		end,
	},
	Gramophone = { -- knows one song, and it is about a goat
		Mount = "Floor", Size = { 8, 16, 7 }, Solid = { 0, 0, 0, 8, 7, 7 },
		Draw = function(v)
			local b = v.box
			v.legs(1, 0, 6, 7, 4, "wood-1") b(1, 3, 0, 6, 1, 7, "wood+1") b(1, 4, 0, 6, 3, 7, "wood") b(2, 5, 0, 4, 1, 1, "trim") b(1, 7, 0, 6, 1, 6, "wood-1") b(2, 7, 1, 4, 1, 4, "ink") b(3, 7, 2, 2, 1, 2, "red") b(7, 5, 3, 1, 1, 1, "trim") b(7, 5, 2, 1, 2, 1, "trim")
			b(4, 7, 6, 1, 4, 1, "trim-1") b(3, 10, 5, 3, 3, 1, "trim-1")
			v.front(0, 8, 3, { "..TTTT..", ".TccccT.", "TcciiccT", "TciiiicT", "TciiiicT", "TcciiccT", ".TccccT.", "..TTTT.." }, { T = "trim", c = "cloth-1", i = "ink" }) b(2, 9, 4, 4, 5, 1, "trim-1")
			v.front(0, 8, 2, { "..TTTT..", ".TccccT.", "Tc....cT", "Tc....cT", "Tc....cT", "Tc....cT", ".TccccT.", "..TTTT.." }, { T = "trim+1", c = "cloth" })
		end,
	},
	LuteWall = {
		Mount = "Wall", Size = { 7, 14, 2 },
		Draw = function(v)
			v.front(0, 0, 0, {
				"wtw....", "wtw....", ".d.iiii", ".d.i..i", ".d.i..i", ".dii.ii", ".dii.ii", ".d.....", ".d.....", "wdww...", "wwww...", "wkkw...", "wkkw...", ".ww....",
			}, { w = "wood+1", t = "trim", d = "wood-2", i = "ink", k = "ink" }, 1)
			v.box(0, 1, 1, 4, 4, 1, "wood-1") v.box(1, 5, 1, 1, 8, 1, "wood-2")
		end,
	},
	TubaPlant = { -- nobody has practised for a while
		Mount = "Floor", Size = { 6, 15, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 0, 1, 4, 1, 3, "trim-1") b(1, 1, 1, 1, 6, 2, "trim") b(4, 1, 1, 1, 6, 2, "trim") b(1, 1, 1, 4, 1, 2, "trim") b(2, 3, 1, 2, 3, 1, "trim-1") v.dot(2, 6, 1, "trim+2") v.dot(3, 6, 1, "trim+2") b(1, 6, 1, 4, 2, 3, "trim") v.cut(2, 6, 1, 2, 1, 1) b(0, 8, 0, 6, 2, 5, "trim+1") b(1, 9, 1, 4, 1, 3, "soil") b(0, 4, 0, 1, 1, 2, "trim+1")
			b(3, 10, 2, 1, 3, 1, "leaf") v.dot(2, 11, 2, "leaf+1") v.dot(4, 10, 2, "leaf+1") v.front(1, 11, 1, { ".pp..", "pyyp.", "pyyp.", ".pp.." }, { p = "pink", y = "yellow" }) b(1, 10, 3, 1, 2, 1, "leaf+1") v.dot(1, 12, 3, "cloth")
			v.dot(5, 12, 3, "ink") b(5, 10, 3, 1, 2, 1, "leaf")
			v.dot(5, 12, 3, "accent")
		end,
	},
}
