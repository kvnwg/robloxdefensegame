-- Furniture for any wall: pictures, clocks, flags, curtains. How a piece is written: Furniture.Canvas. Size = cubes.
local function frame(v, w, h, c)
	v.box(0, 0, 0, w, h, 2, c) v.box(1, 1, 0, w - 2, h - 2, 1, nil)
end
return {
	SlimePortrait = { -- the founder
		Mount = "Wall", Size = { 9, 11, 2 },
		Draw = function(v)
			frame(v, 9, 11, "trim")
			v.front(1, 1, 1, { "bbbbbbb", "bbyybyb", "bbyyyyb", "bsssssb", "swissiw", "sssssss", "sskkkss", "sssssss", "ccctccc" }, { b = "wood-2", y = "gold", s = "slime", w = "white", i = "ink", k = "ink", c = "red", t = "gold" })
		end,
	},
	AdmiralDuck = { -- never lost a battle. Never went to one
		Mount = "Wall", Size = { 9, 11, 2 },
		Draw = function(v)
			frame(v, 9, 11, "wood-1")
			v.front(1, 1, 1, { "sssssss", "siiiiis", "iiiyiii", "syyyyys", "sywiyys", "oooyyys", "syyyyys", "rryyyrr", "rtrrrtr" }, { s = "sky", i = "ink", y = "yellow", w = "white", o = "orange", r = "blue", t = "gold" })
		end,
	},
	CastlePainting = {
		Mount = "Wall", Size = { 13, 9, 2 },
		Draw = function(v)
			frame(v, 13, 9, "trim")
			v.front(1, 1, 1, { "sssssssssyy", "ssrssssssyy", "ssrssrsssss", "sgggsgssmss", "sgkgggsmmms", "lggkgglmmml", "llllppllvvl" }, { s = "sky", y = "yellow", r = "red", g = "stone+1", k = "ink", m = "purple", l = "green", p = "tan", v = "leaf" })
		end,
	},
	SeaPainting = { -- something has eaten the back half of the ship
		Mount = "Wall", Size = { 12, 9, 2 },
		Draw = function(v)
			frame(v, 12, 9, "wood")
			v.front(1, 1, 1, { "oooooyyooo", "owwooyyooo", "owwwoooppo", "owwoooppip", "bbbbooppkp", "tbbbttpppp", "ttttttttpp" }, { o = "orange", w = "white", y = "yellow", b = "brown", p = "purple", i = "white", k = "ink", t = "teal" })
		end,
	},
	HouseBanner = {
		Mount = "Wall", Size = { 6, 14, 2 }, Sway = true,
		Draw = function(v)
			v.box(0, 13, 0, 6, 1, 1, "wood-1") v.front(0, 0, 1, { "CCCCCC", "CCCCCC", "CAAAAC", "CACCAC", "CAAAAC", "CCAACC", "CCAACC", "CAAAAC", "CCCCCC", "AAAAAA", "CCCCCC", "CC..CC", "C....C" }, { C = "cloth", A = "accent" })
			v.dot(0, 13, 1, "trim") v.dot(5, 13, 1, "trim")
		end,
	},
	CuckooClock = {
		Mount = "Wall", Size = { 7, 13, 4 },
		Draw = function(v)
			local b = v.box
			b(1, 4, 2, 5, 6, 2, "wood") b(0, 10, 1, 7, 1, 3, "wood-1") b(1, 11, 1, 5, 1, 3, "wood-1") b(2, 12, 1, 3, 1, 3, "wood-1") b(2, 4, 1, 3, 3, 1, "white") b(3, 5, 1, 1, 2, 1, "ink") v.dot(4, 5, 1, "ink") b(3, 8, 2, 2, 2, 1, "ink") b(3, 8, 0, 1, 1, 2, "yellow") v.dot(3, 8, 0, "orange") b(3, 9, 1, 1, 1, 1, "yellow")
			b(1, 1, 3, 1, 3, 1, "trim") b(5, 0, 3, 1, 4, 1, "trim") b(5, 0, 2, 1, 2, 1, "wood-2") b(1, 1, 2, 1, 1, 1, "wood-2") v.dot(1, 7, 1, "leaf") v.dot(5, 7, 1, "leaf") b(3, 2, 2, 1, 2, 1, "trim") b(3, 1, 2, 1, 1, 1, "trim+1")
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
		Mount = "Wall", Size = { 9, 7, 3 },
		Draw = function(v)
			local b = v.box
			b(0, 1, 0, 9, 1, 3, "wood") b(1, 0, 2, 1, 1, 1, "wood-1") b(7, 0, 2, 1, 1, 1, "wood-1") b(0, 2, 0, 2, 2, 2, "accent") b(0, 4, 0, 2, 2, 2, "leaf") v.dot(1, 6, 1, "pink") v.dot(0, 5, 0, "pink") v.books(3, 2, 0, 3, 4, 2, 6) b(7, 2, 0, 2, 2, 2, "slime") v.dot(7, 3, 0, "ink") v.dot(8, 3, 0, "ink") v.dot(7, 4, 0, "gold") v.dot(8, 4, 1, "gold")
		end,
	},
}
