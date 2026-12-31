-- Furniture for any wall: pictures, clocks, flags, curtains. How a piece is written: Furniture.Canvas. Size = cubes.
local function frame(v, w, h, c)
	v.box(0, 0, 0, w, h, 2, c) v.box(1, 1, 0, w - 2, h - 2, 1, nil)
end
return {
	SlimePortrait = { -- the founder
		Mount = "Wall", Size = { 7, 10, 2 },
		Draw = function(v)
			frame(v, 7, 10, "trim")
			v.front(1, 1, 1, { "bybyb", "byyyb", "bsssb", "swsws", "sisis", "sssss", "sipis", "ccycc" }, { b = "wood-2", y = "gold", s = "slime", w = "white", i = "ink", p = "pink", c = "red" })
		end,
	},
	AdmiralDuck = { -- never lost a battle. Never went to one
		Mount = "Wall", Size = { 7, 10, 2 },
		Draw = function(v)
			frame(v, 7, 10, "wood-1")
			v.front(1, 1, 1, { "siiis", "iiyii", "syyys", "syiyy", "ooyys", "syyys", "ryyyr", "rtrtr" }, { s = "sky", i = "ink", y = "yellow", o = "orange", r = "blue", t = "gold" })
		end,
	},
	CastlePainting = {
		Mount = "Wall", Size = { 7, 10, 2 },
		Draw = function(v)
			frame(v, 7, 10, "trim")
			v.front(1, 1, 1, { "syysr", "ryyss", "gsgsg", "ggggg", "gkgkg", "ggggg", "ggkgg", "llpll" }, { s = "sky", y = "yellow", r = "red", g = "stone+1", k = "ink", l = "leaf", p = "tan" })
		end,
	},
	SeaPainting = { -- the ship is fine. The sea is not
		Mount = "Wall", Size = { 7, 11, 2 },
		Draw = function(v)
			frame(v, 7, 11, "wood")
			v.front(1, 1, 1, { "osoyy", "owoyy", "owwoo", "owwwp", "osoop", "bbbbp", "tbbtp", "ttppp", "tptpt" }, { o = "orange", w = "white", y = "yellow", s = "brown-2", b = "brown", p = "purple", t = "teal" })
		end,
	},
	HouseBanner = { -- a tower, because it is one
		Mount = "Wall", Size = { 5, 13, 2 }, Sway = true,
		Draw = function(v)
			v.box(0, 12, 0, 5, 1, 1, "wood-1") v.front(0, 0, 1, { "TTTTT", "CCCCC", "ACACA", "AAAAA", "CAAAC", "CAIAC", "CAIAC", "CCCCC", "TTTTT", "CCCCC", "CC.CC", "C...C" }, { C = "cloth", A = "accent", I = "ink", T = "trim" })
			v.dot(0, 12, 1, "trim") v.dot(4, 12, 1, "trim")
		end,
	},
	CuckooClock = {
		Mount = "Wall", Size = { 7, 13, 4 },
		Draw = function(v)
			local b = v.box
			b(1, 4, 2, 5, 6, 2, "wood") b(0, 10, 1, 7, 1, 3, "wood-1") b(1, 11, 1, 5, 1, 3, "wood-1") b(2, 12, 1, 3, 1, 3, "wood-1") b(2, 4, 1, 3, 3, 1, "white") b(3, 5, 1, 1, 2, 1, "ink") v.dot(4, 5, 1, "ink") b(3, 8, 2, 1, 2, 1, "ink") b(3, 8, 0, 1, 1, 2, "yellow") b(3, 9, 0, 1, 1, 2, "yellow") v.dot(3, 9, 0, "ink") v.dot(3, 8, 0, "orange")
			b(1, 1, 3, 1, 3, 1, "trim") b(5, 0, 3, 1, 4, 1, "trim") b(5, 0, 2, 1, 2, 1, "wood-2") b(1, 1, 2, 1, 1, 1, "wood-2") v.dot(1, 8, 1, "leaf") v.dot(5, 8, 1, "leaf") v.dot(1, 9, 1, "pink") v.dot(5, 9, 1, "pink") b(3, 2, 2, 1, 2, 1, "trim") b(3, 1, 2, 1, 1, 1, "trim+1")
		end,
	},
	Curtains = { -- round the window; they go when a door opens there. Somebody is behind the left one
		Mount = "Wall", Size = { 16, 22, 2 }, Window = 5.2, Sway = true,
		Draw = function(v)
			local b = v.box
			b(0, 21, 0, 16, 1, 1, "wood-1") v.dot(0, 21, 1, "trim") v.dot(15, 21, 1, "trim") b(0, 18, 0, 16, 3, 2, "cloth") v.front(0, 17, 0, { "C.CC.CC.C.CC.CCC" }, { C = "accent" }) for x = 2, 14, 3 do b(x, 18, 0, 1, 3, 1, "cloth-1") end
			for _, x in ipairs({ 0, 12 }) do b(x, 1, 1, 4, 17, 1, "cloth") b(x + 1, 1, 1, 1, 17, 1, "cloth-1") end b(3, 6, 1, 1, 5, 1, nil) b(12, 6, 1, 1, 5, 1, nil) b(0, 8, 0, 3, 1, 2, "trim") b(13, 8, 0, 3, 1, 2, "trim")
			b(0, 1, 1, 4, 1, 1, "accent") b(12, 1, 1, 4, 1, 1, "accent") b(0, 0, 0, 1, 1, 2, "brown") b(2, 0, 0, 1, 1, 2, "brown") b(1, 11, 0, 2, 5, 1, "cloth+1") b(1, 13, 0, 1, 1, 1, "pink")
		end,
	},
	PartyFlags = {
		Mount = "Wall", Size = { 17, 4, 1 }, Over = true, Sway = true,
		Draw = function(v)
			v.front(0, 0, 0, { "ww...........ww..", "wCCCwww.wwwPPPwww", ".CC.AAwwwTT.P.AAA", "....A....T.....A." }, { w = "white", C = "cloth", A = "accent", T = "trim", P = "pink" })
		end,
	},
	OverDoorAntlers = {
		Mount = "Wall", Size = { 14, 4, 3 }, Over = true,
		Draw = function(v)
			v.box(5, 0, 2, 4, 4, 1, "wood-1") v.box(6, 0, 0, 2, 2, 2, "bone") v.dot(6, 1, 0, "ink") v.dot(7, 1, 0, "ink")
			v.front(0, 0, 1, { "b.b.b....b.b.b", "bbb.b....b.bbb", ".bbbbb..bbbbb.", "....bb..bb...." }, { b = "bone-1" })
		end,
	},
	KnickKnacks = {
		Mount = "Wall", Size = { 7, 7, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 1, 0, 7, 1, 3, "wood") b(1, 0, 2, 1, 1, 1, "wood-1") b(5, 0, 2, 1, 1, 1, "wood-1") b(0, 2, 0, 2, 2, 2, "accent") b(0, 4, 0, 2, 2, 2, "leaf") v.dot(1, 6, 1, "pink") v.dot(0, 5, 0, "pink") b(2, 2, 0, 1, 4, 2, "red") b(3, 2, 0, 1, 3, 2, "blue") b(5, 2, 0, 2, 2, 2, "slime") v.dot(5, 3, 0, "ink") v.dot(6, 3, 0, "ink") v.dot(5, 4, 0, "gold") v.dot(6, 4, 1, "gold")
		end,
	},
	HandCandle = { -- the last lodger, still useful
		Mount = "Wall", Size = { 4, 10, 4 },
		Draw = function(v)
			local b = v.box
			b(0, 1, 3, 4, 4, 1, "wood-1") v.dot(0, 1, 3, "trim") v.dot(3, 1, 3, "trim") v.dot(0, 4, 3, "trim") v.dot(3, 4, 3, "trim") b(1, 2, 2, 2, 2, 1, "cloth") b(1, 2, 1, 2, 2, 1, "bone")
			b(1, 1, 0, 2, 7, 1, "white") v.dot(1, 8, 0, "white") v.dot(1, 9, 0, "flame") v.dot(2, 8, 0, "fire") v.dot(2, 7, 0, "white")
			b(0, 2, 0, 3, 1, 1, "bone") b(0, 4, 0, 3, 1, 1, "bone") b(3, 2, 0, 1, 3, 2, "bone") b(0, 2, 1, 1, 1, 1, "bone") b(0, 4, 1, 1, 1, 1, "bone")
		end,
	},
	CatClock = { -- the tail keeps time, the eyes keep watch
		Mount = "Wall", Size = { 5, 13, 2 },
		Draw = function(v)
			v.front(0, 0, 1, { "k...k", "kkkkk", "kkkkk", "kkkkk", "kkkkk", "kkkkk", "wwwww", "wwiww", "wwiiw", "wwwww", "kkkkk", "..k..", ".kk.." }, { k = "soot", w = "white", i = "ink" })
			v.front(0, 7, 0, { "y...y", "k...k", "..p..", ".www." }, { y = "yellow", k = "soot", p = "pink", w = "white" }) v.dot(1, 10, 0, "ink") v.dot(3, 10, 0, "ink") v.dot(0, 10, 0, "yellow") v.dot(4, 10, 0, "yellow") v.front(0, 7, 0, { ".....", "....." }, {}) v.box(1, 6, 0, 3, 1, 1, "cloth") v.dot(2, 6, 0, "trim") v.dot(4, 0, 1, "soot") v.cut(4, 0, 1, 1, 1, 1)
		end,
	},
	SmallShield = {
		Mount = "Wall", Size = { 5, 7, 2 },
		Draw = function(v)
			v.front(0, 0, 0, { "TTTTT", "TCACT", "TAAAT", "TCACT", "TCACT", ".TCT.", "..T.." }, { T = "trim", C = "cloth", A = "accent" }) v.box(1, 2, 1, 3, 4, 1, "wood-1")
		end,
	},
	SleepyBats = { -- night shift
		Mount = "Wall", Size = { 15, 4, 2 }, Over = true,
		Draw = function(v)
			v.box(0, 3, 1, 15, 1, 1, "wood")
			for i = 0, 3 do
				local x, c = i * 4, i % 2 == 0 and "purple" or "brown"
				v.box(x, 1, 1, 3, 3, 1, c) v.box(x, 2, 0, 3, 1, 1, c .. "-2") v.box(x, 1, 0, 3, 1, 1, c) v.dot(x + 1, 3, 0, "tan") v.dot(x, 0, 1, c .. "-2") v.dot(x + 2, 0, 1, c .. "-2")
				v.dot(x, 1, 0, i == 1 and "yellow" or "ink") v.dot(x + 2, 1, 0, i == 1 and "yellow" or "ink")
			end
			v.box(8, 0, 0, 3, 1, 2, "red") v.dot(9, 0, 0, "white")
		end,
	},
	SwordfishOver = { -- it came with the door
		Mount = "Wall", Size = { 16, 4, 3 }, Over = true,
		Draw = function(v)
			v.box(6, 0, 2, 7, 3, 1, "wood-1")
			v.front(0, 0, 1, { "......bbb.....b.", ".....bbbbbbb.bb.", "nnnnbbibbbbbbbb.", "......wwwwww..bb" }, { b = "blue", i = "ink", w = "white", n = "bone" })
			v.front(0, 0, 0, { "................", "......bbbbb.....", ".....bibbbbb....", ".......www......" }, { b = "blue", i = "ink", w = "white" }) v.dot(7, 1, 0, "white")
		end,
	},
	GiantFork = { -- the ogre wants it back
		Mount = "Wall", Size = { 16, 4, 3 }, Over = true,
		Draw = function(v)
			local b = v.box
			b(0, 0, 1, 6, 1, 1, "steel") b(0, 3, 1, 6, 1, 1, "steel") b(5, 0, 1, 2, 4, 1, "steel") b(7, 1, 1, 2, 2, 1, "steel") b(9, 1, 1, 6, 2, 1, "wood") b(15, 1, 1, 1, 2, 1, "trim") b(9, 1, 1, 1, 2, 1, "trim")
			v.ball(1, 0, 0, 4, 4, 3, "brown") b(1, 3, 0, 3, 1, 2, "red") v.dot(1, 2, 0, "red") v.dot(3, 2, 0, "red") b(12, 1, 2, 1, 2, 1, "iron") b(6, 1, 2, 1, 2, 1, "iron")
		end,
	},
	IvyGarland = {
		Mount = "Wall", Size = { 17, 4, 2 }, Over = true,
		Draw = function(v)
			v.front(0, 0, 1, { "ggg...........ggg", "gLggLg.....gLggLg", ".gggLggLggLgLggg.", "..L.g.ggLgg.g.L.." }, { g = "leaf", L = "green" })
			v.dot(1, 2, 0, "pink") v.dot(4, 1, 0, "accent") v.dot(8, 1, 0, "pink") v.dot(12, 1, 0, "accent") v.dot(15, 2, 0, "pink") v.dot(6, 1, 0, "yellow") v.dot(10, 1, 0, "yellow")
		end,
	},
	KnittingSpider = { -- a scarf for eight necks
		Mount = "Wall", Size = { 5, 13, 3 },
		Draw = function(v)
			local b = v.box
			b(2, 9, 2, 1, 4, 1, "white") b(1, 12, 2, 3, 1, 1, "white") b(1, 5, 1, 3, 4, 2, "purple") b(1, 6, 0, 3, 2, 1, "purple")
			v.dot(1, 7, 0, "white") v.dot(3, 7, 0, "white") v.dot(1, 6, 0, "ink") v.dot(3, 6, 0, "ink") v.dot(2, 6, 0, "purple-1")
			v.dot(0, 8, 2, "purple-2") v.dot(4, 8, 2, "purple-2") b(0, 6, 1, 1, 1, 2, "purple-2") b(4, 6, 1, 1, 1, 2, "purple-2") b(0, 4, 1, 1, 1, 2, "purple-2") b(4, 4, 1, 1, 1, 2, "purple-2")
			b(1, 0, 2, 3, 5, 1, "red") b(1, 3, 2, 3, 1, 1, "white") b(1, 1, 2, 3, 1, 1, "white") v.dot(1, 5, 1, "steel") v.dot(3, 5, 1, "steel")
		end,
	},
	OtherHalf = { -- of the one with the antlers
		Mount = "Wall", Size = { 7, 9, 5 },
		Draw = function(v)
			local b = v.box
			b(0, 1, 4, 7, 8, 1, "wood-1") b(0, 8, 4, 1, 1, 1, "trim") b(6, 8, 4, 1, 1, 1, "trim")
			b(1, 3, 1, 5, 4, 3, "brown") b(2, 7, 1, 3, 1, 3, "brown") b(2, 3, 0, 3, 4, 1, "brown") v.front(2, 4, 0, { "w.w", "www", ".w." }, { w = "white" }) b(3, 6, 0, 1, 2, 1, "brown-2")
			b(1, 1, 1, 2, 2, 2, "brown-1") b(4, 1, 1, 2, 2, 2, "brown-1") b(1, 0, 1, 2, 1, 2, "ink") b(4, 0, 1, 2, 1, 2, "ink")
		end,
	},
	BirdHouse = { -- rent: one worm a week
		Mount = "Wall", Size = { 5, 10, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 2, 1, 3, 5, 4, "wood+1") b(0, 6, 0, 5, 1, 5, "red") b(1, 7, 0, 3, 1, 5, "red") b(2, 8, 0, 1, 1, 5, "red-1") b(1, 4, 1, 3, 2, 1, "ink") b(1, 4, 1, 3, 1, 1, "yellow") b(1, 5, 1, 3, 1, 1, "yellow")
			v.dot(1, 5, 1, "ink") v.dot(3, 5, 1, "ink") v.dot(2, 4, 0, "orange") b(2, 2, 0, 1, 1, 1, "wood-1") b(2, 0, 4, 1, 2, 1, "wood-1") v.dot(2, 3, 1, "white")
		end,
	},
	ComplaintBox = { -- it reads them. It eats them
		Mount = "Wall", Size = { 5, 9, 4 },
		Draw = function(v)
			local b = v.box
			b(0, 1, 1, 5, 6, 3, "blue") b(0, 7, 0, 5, 1, 4, "blue-1") b(0, 4, 1, 5, 2, 1, "ink") v.dot(1, 5, 1, "goo") v.dot(3, 5, 1, "goo") b(0, 4, 1, 1, 1, 1, "white") v.dot(2, 4, 1, "white") v.dot(4, 4, 1, "white")
			b(1, 1, 0, 3, 2, 1, "paper") v.dot(2, 2, 0, "red") v.dot(3, 3, 0, "paper") b(1, 8, 2, 2, 1, 1, "paper") b(1, 0, 1, 1, 1, 1, "paper-1")
		end,
	},
	ButterflyBoard = {
		Mount = "Wall", Size = { 5, 9, 2 },
		Draw = function(v)
			v.box(0, 0, 1, 5, 9, 1, "wood-1")
			v.front(0, 0, 0, { ".....", "o.i.o", "ooioo", "yoioy", ".oio.", "p...p", "ppipp", "tpipt", "....." }, { o = "orange", y = "yellow", i = "ink", p = "purple", t = "pink" }) v.box(1, 5, 1, 3, 2, 1, "paper") v.box(1, 1, 1, 3, 2, 1, "paper")
		end,
	},
	ServantBell = { -- please don't
		Mount = "Wall", Size = { 5, 12, 5 },
		Draw = function(v)
			local b = v.box
			b(1, 9, 4, 3, 3, 1, "wood-1") b(2, 11, 1, 1, 1, 3, "iron") b(2, 10, 1, 1, 1, 1, "iron") b(1, 8, 1, 3, 2, 3, "gold") b(1, 6, 1, 3, 2, 3, "gold") b(0, 5, 0, 5, 1, 5, "gold+1") b(0, 5, 4, 5, 1, 1, nil) b(1, 7, 1, 3, 1, 3, "gold-1") b(2, 4, 2, 1, 1, 1, "iron-1")
			b(2, 1, 2, 1, 3, 1, "linen") b(2, 0, 2, 1, 1, 1, "red") b(2, 2, 2, 1, 1, 1, "red")
		end,
	},
	AxeTarget = { -- nearly
		Mount = "Wall", Size = { 5, 9, 4 },
		Draw = function(v)
			v.front(0, 1, 3, { ".www.", "wrrrw", "wrwrw", "wrrrw", ".www." }, { w = "white", r = "red" })
			v.box(3, 5, 1, 1, 3, 2, "steel") v.box(3, 6, 0, 1, 1, 4, "steel+1") v.box(3, 1, 1, 1, 5, 1, "wood+1") v.dot(3, 0, 1, "trim") v.box(3, 7, 2, 1, 1, 1, "steel")
		end,
	},
	TheatreMasks = { -- one of them has seen the bill
		Mount = "Wall", Size = { 5, 12, 2 },
		Draw = function(v)
			v.box(1, 5, 1, 3, 2, 1, "cloth")
			v.front(0, 6, 1, { "yyyyy", "yyyyy", "yyyyy", "yyyyy", "yyyyy", ".yyy." }, { y = "yellow" }) v.front(0, 6, 0, { "yyyyy", "yiyiy", "yyyyy", "iyyyi", "yiiiy", "....." }, { y = "yellow", i = "ink" })
			v.front(0, 0, 1, { "bbbbb", "bbbbb", "bbbbb", "bbbbb", "bbbbb", ".bbb." }, { b = "sky" }) v.front(0, 0, 0, { "bbbbb", "bibib", "bwbbb", "biiib", "ibbbi", "....." }, { b = "sky", i = "ink", w = "blue" })
		end,
	},
	KnightTapestry = { -- the knight ran away. The snail tells it differently
		Mount = "Wall", Size = { 13, 21, 2 }, Sway = true, At = 5.4,
		Draw = function(v)
			v.box(0, 20, 0, 13, 1, 1, "wood-1") v.dot(0, 20, 1, "trim") v.dot(12, 20, 1, "trim") v.box(3, 20, 1, 1, 1, 1, "trim") v.box(9, 20, 1, 1, 1, 1, "trim")
			v.front(0, 0, 1, {
				"TTTTTTTTTTTTT", "TCCCCCCCCCCCT", "TCCCCCCoooCCT", "TCCCCCoowooCT", "TCaCaCowoooCT", "TCaCaCooowoCT", "TaiaiCowwooCT", "TaaaaaoooooCT", "TCaaaaaaaaaaT", "TgggggggggggT",
				"TCCCCCrrCCCCT", "TsCCCssssCCsT", "TsCCCsiisCCsT", "TCsssssssssCT", "TCCCCssssCCCT", "TCCCssCCssCCT", "TCCssCCCCsCCT", "TgggggggggggT", "TTTTTTTTTTTTT", "T.T.T.T.T.T.T",
			}, { T = "trim", C = "cloth", o = "orange", w = "orange+2", a = "tan+1", i = "ink", g = "leaf", s = "steel", r = "red" })
		end,
	},
	LongBanner = {
		Mount = "Wall", Size = { 7, 23, 2 }, Sway = true, At = 5.6,
		Draw = function(v)
			v.box(0, 22, 0, 7, 1, 1, "wood-1") v.dot(0, 22, 1, "trim") v.dot(6, 22, 1, "trim")
			v.box(0, 4, 1, 7, 18, 1, "cloth") v.box(0, 21, 1, 7, 1, 1, "trim") v.box(0, 4, 1, 1, 17, 1, "trim") v.box(6, 4, 1, 1, 17, 1, "trim") v.front(0, 0, 1, { "TCCCCCT", ".TCCCT.", "..TCT..", "...T..." }, { T = "trim", C = "cloth" })
			v.front(1, 7, 1, { "..A..", "..A..", ".AAA.", "AAAAA", "AiAiA", "AAAAA", ".AiA.", ".A.A.", ".....", "A.A.A", ".AAA.", "..A.." }, { A = "accent", i = "ink" }) -- a castle ghost
		end,
	},
	CowPortrait = { -- the founder
		Mount = "Wall", Size = { 11, 14, 2 },
		Draw = function(v)
			v.box(0, 0, 0, 11, 14, 2, "trim")
			v.front(1, 1, 0, { ".........", ".y.....y.", ".ywwwwwy.", "wwwwiiwww", "..wwiiw..", "..iwwwi..", "..ppppp..", "..pkpkp..", "..ppppp..", "WWWWWWWWW", "ccctttccc", "ccccccccc" }, { y = "bone", w = "white", i = "ink", p = "pink", k = "red-2", W = "linen", c = "purple", t = "gold" })
			for y = 1, 12 do for x = 1, 9 do if v.cells[1 + x + 11 * y] == "trim" then v.dot(x, y, 0, "teal-2") end end end
			v.cut(1, 1, 0, 9, 12, 0) for _, p in ipairs({ { 0, 0 }, { 10, 0 }, { 0, 13 }, { 10, 13 } }) do v.dot(p[1], p[2], 0, "trim+2") end
		end,
	},
	HighShelf = { -- out of reach, says the cook. The mouse has other information
		Mount = "Wall", Size = { 15, 6, 4 }, At = 8.6,
		Draw = function(v)
			local b = v.box
			b(0, 1, 0, 15, 1, 4, "wood+1") b(1, 0, 2, 1, 1, 2, "wood-1") b(13, 0, 2, 1, 1, 2, "wood-1") b(0, 2, 1, 3, 3, 3, "copper") b(1, 5, 2, 1, 1, 1, "copper+1") b(3, 3, 2, 1, 1, 1, "copper-1")
			b(5, 2, 1, 2, 3, 2, "accent") b(5, 5, 1, 2, 1, 2, "white") b(8, 2, 1, 3, 2, 3, "yellow") b(8, 2, 1, 1, 1, 1, "ink") b(10, 4, 2, 1, 1, 1, "yellow+1") b(8, 4, 2, 1, 1, 2, "grey") b(9, 4, 2, 1, 1, 1, "pink") b(12, 2, 1, 1, 4, 2, "green") b(13, 2, 1, 2, 2, 2, "sky") b(13, 4, 1, 2, 1, 2, "linen") b(4, 0, 0, 1, 2, 1, "leaf") b(4, 2, 0, 1, 1, 2, "leaf")
		end,
	},
}
