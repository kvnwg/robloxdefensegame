-- Furniture: the music room. How a piece is written: Furniture.Canvas. Size = cubes (wide, high, deep) from the front.
return {
	SkeletonPiano = { -- plays requests. Has played the same one since 1204
		Mount = "Floor", Size = { 14, 17, 13 }, Solid = { 0, 0, 4, 14, 9, 9 }, Spot = "Middle",
		Draw = function(v)
			local b = v.box
			b(1, 0, 5, 1, 4, 1, "trim") b(12, 0, 5, 1, 4, 1, "trim") b(5, 0, 11, 2, 4, 1, "trim") b(0, 4, 6, 14, 4, 7, "wood") v.cut(11, 4, 11, 3, 4, 2) v.cut(13, 4, 9, 1, 4, 2) b(0, 4, 6, 14, 1, 1, "wood-1") b(1, 8, 7, 12, 1, 5, "trim") v.cut(11, 8, 11, 2, 1, 1) b(0, 8, 6, 14, 1, 1, "wood-1")
			b(0, 4, 4, 14, 2, 2, "wood-1") b(1, 6, 4, 12, 1, 2, "white") for _, x in ipairs({ 2, 3, 5, 6, 7, 9, 10, 12 }) do v.dot(x, 6, 5, "ink") end b(0, 6, 4, 1, 1, 2, "wood-1") b(13, 6, 4, 1, 1, 2, "wood-1")
			for i = 0, 7 do b(i, 8 + i, 7, i == 7 and 1 or 2, 1, 6, "wood+1") end b(10, 9, 9, 1, 3, 1, "trim") b(9, 12, 9, 1, 2, 1, "trim") b(8, 14, 9, 1, 1, 1, "trim") for _, x in ipairs({ 5, 8, 11 }) do b(x, 8, 8, 1, 1, 3, "trim+2") end
			b(5, 9, 6, 4, 3, 1, "paper") b(6, 10, 6, 2, 1, 1, "paper-2") b(12, 9, 6, 1, 2, 1, "white") v.dot(12, 11, 6, "flame")
			-- the pianist turns round
			v.legs(5, 0, 4, 3, 2, "wood-2") b(5, 2, 0, 4, 1, 3, "cloth")
			b(6, 3, 0, 2, 1, 2, "bone-1") b(6, 4, 1, 2, 4, 1, "bone") b(5, 5, 0, 4, 1, 2, "bone") b(5, 7, 0, 4, 1, 2, "bone") b(4, 6, 1, 1, 2, 2, "bone") b(9, 6, 1, 1, 2, 2, "bone") b(3, 7, 2, 1, 1, 3, "bone") b(10, 7, 2, 1, 1, 3, "bone")
			b(5, 8, 0, 4, 3, 3, "bone") b(5, 9, 0, 1, 1, 1, "ink") b(8, 9, 0, 1, 1, 1, "ink") b(6, 8, 0, 2, 1, 1, "bone-2") b(4, 11, 0, 6, 1, 4, "ink") b(5, 12, 0, 4, 4, 3, "ink") b(5, 12, 0, 4, 1, 3, "cloth")
		end,
	},
	PipeOrgan = {
		Mount = "Floor", Size = { 14, 26, 9 }, Solid = { 0, 0, 3, 14, 26, 6 }, Spot = "Middle", Cover = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 4, 14, 9, 5, "wood") b(0, 8, 3, 14, 1, 6, "wood-1") b(0, 0, 4, 14, 1, 5, "wood-1") b(3, 4, 1, 8, 1, 3, "wood-1") b(3, 5, 1, 8, 1, 2, "white") b(3, 6, 2, 8, 1, 2, "white") for _, x in ipairs({ 4, 5, 7, 9 }) do v.dot(x, 5, 2, "ink") v.dot(x, 6, 3, "ink") end b(3, 0, 1, 1, 4, 1, "wood-1") b(10, 0, 1, 1, 4, 1, "wood-1") b(5, 0, 2, 4, 1, 2, "trim") b(5, 9, 3, 4, 3, 1, "paper") b(6, 10, 3, 2, 1, 1, "paper-2")
			b(0, 9, 8, 14, 16, 1, "wood-2")
			local tall = { 16, 14, 12, 9, 7, 9, 12, 12, 9, 7, 9, 12, 14, 16 }
			for x = 0, 13 do
				local odd = x % 2
				b(x, 9, 5 + odd, 1, tall[x + 1], 3 - odd, odd == 0 and "trim" or "trim-1") if x % 2 == 0 then v.dot(x, 11, 5, "ink") end
				v.dot(x, 8 + tall[x + 1], 5 + odd, v.pick("trim+2", "trim+2", odd == 0 and "glow" or "star"))
			end
			b(0, 25, 6, 3, 1, 3, "wood") b(11, 25, 6, 3, 1, 3, "wood") b(3, 24, 8, 8, 1, 1, "wood") b(1, 9, 4, 1, 2, 1, "white") v.dot(1, 11, 4, "flame") b(12, 9, 4, 1, 2, 1, "white") v.dot(12, 11, 4, "flame") b(5, 17, 7, 1, 2, 1, "white") b(5, 17, 6, 1, 1, 1, "white") v.dot(5, 18, 6, "orange") -- an owl has moved in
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
	DrumKit = { -- it takes eight arms and no neighbours
		Mount = "Floor", Size = { 14, 18, 12 }, Solid = { 2, 0, 1, 10, 8, 10 }, Spot = "Corner",
		Draw = function(v)
			local b = v.box
			v.tube(3, 0, 1, 8, 8, 5, "cloth", "z") v.tube(3, 0, 1, 8, 8, 1, "trim", "z") v.tube(4, 1, 0, 6, 6, 1, "white", "z") v.dot(5, 4, 0, "ink") v.dot(8, 4, 0, "ink") b(5, 2, 0, 4, 1, 1, "ink") b(6, 2, 0, 1, 1, 1, "red") b(7, 2, 0, 1, 1, 1, "red")
			for _, x in ipairs({ 0, 10 }) do b(x, 2, 6, 4, 4, 4, "accent") b(x, 6, 6, 4, 1, 4, "white") b(x + 1, 0, 7, 1, 2, 1, "iron") b(x + 2, 0, 8, 1, 2, 1, "iron") end for _, x in ipairs({ 3, 8 }) do b(x, 8, 2, 3, 2, 3, "accent") b(x, 10, 2, 3, 1, 3, "white") end
			for _, x in ipairs({ 1, 12 }) do b(x, 0, 4, 1, 11 + x // 12, 1, "iron") b(x - 1, 11 + x // 12, 3, x == 1 and 3 or 2, 1, 3, "trim+1") end b(11, 12, 3, 1, 1, 3, "trim+1")
			-- the drummer
			b(4, 1, 7, 6, 3, 4, "purple-1") b(5, 4, 7, 4, 7, 4, "purple") b(4, 11, 7, 6, 5, 5, "purple") b(5, 16, 8, 4, 1, 3, "purple") b(4, 12, 6, 2, 2, 1, "white") b(8, 12, 6, 2, 2, 1, "white") b(5, 12, 6, 1, 1, 1, "ink") b(8, 12, 6, 1, 1, 1, "ink") b(6, 11, 6, 2, 1, 1, "purple-2") b(4, 15, 7, 6, 1, 1, "red")
			b(3, 6, 8, 2, 1, 2, "purple") b(2, 7, 8, 1, 3, 1, "purple") b(2, 9, 7, 1, 1, 2, "purple") b(1, 9, 5, 1, 1, 2, "wood+3") b(9, 6, 8, 2, 1, 2, "purple") b(11, 7, 8, 1, 2, 1, "purple") b(11, 8, 6, 1, 1, 3, "purple") b(11, 9, 5, 1, 1, 1, "wood+3") b(11, 10, 4, 1, 1, 1, "wood+3")
			b(3, 8, 6, 1, 6, 1, "purple+1") b(2, 14, 5, 1, 1, 2, "purple+1") b(2, 15, 4, 1, 2, 1, "wood+3") b(10, 8, 6, 1, 7, 1, "purple+1") b(11, 15, 5, 1, 1, 2, "purple+1") b(11, 16, 4, 1, 2, 1, "wood+3")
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
