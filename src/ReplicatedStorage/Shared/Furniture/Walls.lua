-- Furniture for any wall: pictures, clocks, flags, curtains. How a piece is written: Furniture.Canvas. Size = cubes.
local function frame(v, w, h, c)
	v.box(0, 0, 0, w, h, 2, c) v.box(1, 1, 0, w - 2, h - 2, 1, nil)
end
return {
	SlimePortrait = { -- the founder
		Mount = "Wall", Size = { 7, 10, 2 },
		Draw = function(v)
			frame(v, 7, 10, "trim")
			v.front(1, 1, 1, { "bybyb", "byyyb", "bsssb", "sssss", "wisiw", "sssss", "skkks", "ccycc" }, { b = "wood-2", y = "gold", s = "slime", w = "white", i = "ink", k = "ink", c = "red" })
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
		Mount = "Wall", Size = { 13, 9, 2 },
		Draw = function(v)
			frame(v, 13, 9, "trim")
			v.front(1, 1, 1, { "sssssssssyy", "ssrssssssyy", "ssrssrsssss", "sgggsgssmss", "sgkgggsmmms", "lggkgglmmml", "llllppllvvl" }, { s = "sky", y = "yellow", r = "red", g = "stone+1", k = "ink", m = "purple", l = "green", p = "tan", v = "leaf" })
		end,
	},
	SeaPainting = { -- something has eaten the front half of the ship
		Mount = "Wall", Size = { 7, 11, 2 },
		Draw = function(v)
			frame(v, 7, 11, "wood")
			v.front(1, 1, 1, { "ooyyo", "owyyo", "owwoo", "owwoo", "obooo", "bbbpp", "bbpwp", "tppip", "ttppp" }, { o = "orange", w = "white", y = "yellow", b = "brown", p = "purple", i = "ink", t = "teal" })
		end,
	},
	HouseBanner = { -- a tower, because it is one
		Mount = "Wall", Size = { 5, 13, 2 }, Sway = true,
		Draw = function(v)
			v.box(0, 12, 0, 5, 1, 1, "wood-1") v.front(0, 0, 1, { "CCCCC", "ACACA", "AAAAA", "CAIAC", "CAAAC", "CAAAC", "AAAAA", "CCCCC", "TTTTT", "CCCCC", "CC.CC", "C...C" }, { C = "cloth", A = "accent", I = "ink", T = "trim" })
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
	Curtains = { -- round the window; they go when a door opens there
		Mount = "Wall", Size = { 16, 13, 2 }, Window = 4.6, Sway = true,
		Draw = function(v)
			v.box(0, 12, 0, 16, 1, 1, "wood-1") v.dot(0, 12, 1, "trim") v.dot(15, 12, 1, "trim") v.box(1, 11, 0, 14, 1, 2, "cloth")
			v.front(1, 0, 1, { "CKCC......CCKC", "CKC........CKC", "CKC........CKC", "CKC........CKC", "CK..........KC", "TT..........TT", "CKC........CKC", "CKC........CKC", "CKC........CKC", "CKC........CKC", "AAA........AAA" }, { C = "cloth", K = "cloth-1", T = "trim", A = "accent" })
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
}
