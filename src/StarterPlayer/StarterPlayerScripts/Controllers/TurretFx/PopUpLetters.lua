-- TurretFx PopUpLetters: the words of the Pop-Up Book's pages in letters as tall as houses (Controllers.TurretShows.PopUpBook while somebody pilots it), cut out
-- of thick paper with a white edge like everything in that book, and the paper hand on a stick that reads them. In studs; a letter stands on y 0 and is
-- read from +Z, x to the right; the hand's finger tip is at 0, 0, 0.
local hex = Color3.fromHex
local WHITE, INK, RED, BARK = hex("ffffff"), hex("2b2a33"), hex("d63a46"), hex("8a5a34")

local Letters = { Props = {} }

-- one after the other, so that no two beside each other are the same
Letters.Colours = { hex("e8404c"), hex("ffb52e"), hex("2f8fe0"), hex("45b04a"), hex("9a55d8") }
Letters.Tall, Letters.Thick = 11, 2 -- studs

-- the strokes: { x, y, wide, high, turned (degrees) }; a letter is 7 wide and 11 tall
local LEFT, RIGHT = { -2.5, 5.5, 2, 11 }, { 2.5, 5.5, 2, 11 }
local TOP, MID, LOW = { 0, 10, 7, 2 }, { 0, 5.5, 7, 2 }, { 0, 1, 7, 2 }
local ABC = {
	A = { { -2.5, 5, 2, 10 }, { 2.5, 5, 2, 10 }, { 0, 10, 5, 2 }, { 0, 4.8, 4, 2 } },
	C = { LEFT, { 0.5, 10, 6, 2 }, { 0.5, 1, 6, 2 } },
	D = { LEFT, { -0.4, 10, 5, 2 }, { -0.4, 1, 5, 2 }, { 2.6, 5.5, 2, 7.8 } },
	F = { LEFT, { 0.5, 10, 6, 2 }, { 0, 5.6, 4.6, 2 } },
	G = { LEFT, { 0.5, 10, 6, 2 }, { 0.5, 1, 6, 2 }, { 2.5, 3.2, 2, 4.4 }, { 1.7, 5, 3.4, 2 } },
	H = { LEFT, RIGHT, MID },
	I = { { 0, 5.5, 2.3, 11 }, { 0, 10, 5.4, 2 }, { 0, 1, 5.4, 2 } },
	K = { LEFT, { 1.1, 7.9, 2.1, 6.9, -40 }, { 1.1, 3.1, 2.1, 6.9, 40 } },
	L = { LEFT, { 0.5, 1, 6, 2 } },
	N = { LEFT, RIGHT, { 0, 5.5, 2, 11.2, 25 } },
	O = { LEFT, RIGHT, TOP, LOW },
	P = { LEFT, { 0.3, 10, 5.6, 2 }, { 0.3, 5, 5.6, 2 }, { 2.6, 7.5, 2, 5 } },
	R = { LEFT, { 0.3, 10, 5.6, 2 }, { 0.3, 5.6, 5.6, 2 }, { 2.6, 7.8, 2, 4.6 }, { 1.7, 2.5, 2.1, 6, 24 } },
	S = { TOP, MID, LOW, { -2.5, 7.8, 2, 4.4 }, { 2.5, 3.2, 2, 4.4 } },
	T = { { 0, 10, 7.6, 2 }, { 0, 5, 2.3, 10 } },
	V = { { -1.6, 5.5, 2.1, 11, 17 }, { 1.6, 5.5, 2.1, 11, -17 } },
	W = { { -2.9, 5.5, 2, 11, 5 }, { 2.9, 5.5, 2, 11, -5 }, { -1, 3.6, 1.9, 7, -14 }, { 1, 3.6, 1.9, 7, 14 } },
}
for ch, strokes in pairs(ABC) do
	Letters.Props["Letter" .. ch] = function(k)
		for _, s in ipairs(strokes) do
			k:Box(nil, "Ink", s[1], s[2], 0, s[3], s[4], Letters.Thick, WHITE, { rz = s[5] })
			k:Box(nil, "Edge", s[1], s[2], -0.1, s[3] + 0.9, s[4] + 0.9, 1, WHITE, { rz = s[5] })
		end
	end
end

-- a pointing hand on a stick, as the one a teacher has at the blackboard
function Letters.Props.Finger(k)
	local function paper(x, y, w, h, rz, d)
		k:Box(nil, "Hand", x, y, 0, w, h, d or 1.6, WHITE, { rz = rz })
		k:Box(nil, "Line", x, y, 0, w + 0.7, h + 0.7, 0.9, INK, { rz = rz })
	end
	paper(0, 3.6, 1.7, 7.2)                       -- the finger
	paper(1.5, 8.2, 4.8, 3.4)                     -- the hand
	paper(2.5, 6.3, 2.9, 1.2, 0, 2)               -- the others, rolled in
	paper(-1.5, 7.6, 1.3, 3, 40)                  -- the thumb
	k:Box(nil, "Cuff", 1.5, 10.6, 0, 5.4, 1.4, 2.4, RED)
	k:Box(nil, "Stick", 1.5, 13.6, 0, 0.9, 4.6, 0.9, BARK)
end

return Letters
