-- Chess Master: a chess king who plays the lane. He rolls a board of eight times eight squares out over it, with men as tall as houses, and
-- moves them by the rules: pawns step (and take aslant), the knight jumps, the rook charges, the queen sweeps. Whoever stands where
-- a man comes down, or in its way, is hurt. Every tenth move is checkmate: the whole board kicks. (When no move by the rules hits
-- anybody he picks the man up and puts it where he likes. He cheats.) Act: Services.Acts.ChessMaster.
return {
	Id = "ChessMaster", Name = "Chess Master", Category = "Turret", Chance = 1e16, World = nil,
	Description = "Plays the whole lane like a chessboard, with men as tall as houses. Pawns step, the knight jumps, the rook charges, the queen sweeps. Checkmate.",
	Color = Color3.fromRGB(226, 70, 86),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Chess Master", Blurb = "A move a second on a board as big as the lane: pawns step, the knight jumps, the rook charges, the queen sweeps. Then checkmate",
		Every = 1, Range = 88, Full = 34, Bank = 12, Lob = true,
		Tags = {
			{ Key = "Area", Label = "PLAYS THE LANE", Color = "Gold", Detail = "The board covers 64 by 64 studs, and he moves it when the crowd is somewhere else" },
			{ Key = "Pierce", Label = "ROOK AND QUEEN", Color = "Orange", Detail = "They run through everybody on their way across the board. Walls stop them" },
			{ Key = "Mate", Label = "CHECKMATE", Color = "Purple", Detail = "Every tenth move the whole board kicks, and everyone on it is hit" },
		},
		-- its own numbers
		Square = 8,            -- studs; the board is eight by eight
		Wall = 2,              -- studs behind the first rank that still count as on it: whoever is pressed against the wall
		Lay = 0.9,             -- seconds to roll it out
		Stay = 5,              -- seconds without anybody until he packs up
		Again = 4,             -- he doesn't move the board again sooner
		-- who moves, over and over (P the pawns, all four at once; N the knight; R the rook; Q the queen); then checkmate
		Order = { "P", "N", "P", "R", "N", "P", "Q", "N", "R" },
		Home = { { 3, 2 }, { 4, 2 }, { 5, 2 }, { 6, 2 }, { 7, 1 }, { 1, 1 }, { 4, 1 } }, -- file, rank of the four pawns, knight, rook, queen
		Step = 0.42, Jump = 0.62, Slide = 72, -- seconds of a pawn's step and a knight's jump; studs a second
		PawnRadius = 5, KnightRadius = 9,
		Share = { P = 0.8, N = 0.85, R = 1, Q = 1.35, M = 2.4 }, -- seconds of its DPS each move is worth
		Mate = 1.7,            -- seconds checkmate takes; the kick runs from the first rank to the last
		MateFrom = 0.55, MateRank = 0.07,
		Cheats = 0.4,          -- a move by the rules that hits less than this share of what he could hit elsewhere: he cheats
	},
}
