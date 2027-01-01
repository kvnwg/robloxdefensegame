-- ChessBoard: how the Chess Master's men move when somebody plays him (Services.Acts.ChessMaster, Controllers.TurretPilots.ChessMaster): which squares
-- a man may go to, and whom that hits. The server and the client of whoever plays both use it, so what lights up is what counts. Pure maths.
-- Places on the board: U studs from its left edge, V studs from its near one; squares F (file, 1 to 8 from the left) and R (rank, 1 = the nearest).
-- men = { { F, R } }: 1 to 4 the pawns, 5 the knight, 6 the rook, 7 the queen. points = the monsters { { U, V, R } } (R = how big).
-- A move: { F, R, Pawns = { [no] = { F, R } }? (the pawns go all four together), Line = true? (it runs there and hits whoever is in its way) }.
local ChessBoard = {}

local KNIGHT, ROOK = 5, 6
local LEAPS = { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }
local LINES = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } -- (the first four: the rook's)
local STEPS = { { 0, 1 }, { 1, 1 }, { -1, 1 }, { 0, 2 } }
ChessBoard.Group = { 1, 1, 1, 1, 2, 3, 4 } -- who rests together

-- board = the CFrame of its near edge's middle, looking along its files; S = studs of a square
function ChessBoard.Put(board: CFrame, S: number, p: Vector3): (number, number)
	local d, out, side = p - board.Position, board.LookVector, board.RightVector
	return d.X * side.X + d.Z * side.Z + 4 * S, d.X * out.X + d.Z * out.Z
end
function ChessBoard.At(board: CFrame, S: number, f: number, r: number): Vector3
	return board.Position + board.RightVector * ((f - 4.5) * S) + board.LookVector * ((r - 0.5) * S)
end

local function stands(men, f: number, r: number): number?
	for no, man in ipairs(men) do if man.F == f and man.R == r then return no end end
	return nil
end

-- the man under your hand: the nearest one within `near` studs of u, v that may(no) move
function ChessBoard.Pick(men, u: number, v: number, S: number, near: number, may): number?
	local best, bestD = nil, near * near
	for no, man in ipairs(men) do
		local d = ((man.F - 0.5) * S - u) ^ 2 + ((man.R - 0.5) * S - v) ^ 2
		if d <= bestD and may(no) then best, bestD = no, d end
	end
	return best
end

-- All four take the same step; who gets over the last rank begins again at the first. One who can't go (a man in his way, the edge) stays.
local function pawns(men, no: number, moves)
	for _, s in ipairs(STEPS) do
		local to = {}
		for i = 1, 4 do
			local f, r = men[i].F + s[1], (men[i].R + s[2] - 1) % 8 + 1
			if f >= 1 and f <= 8 then to[i] = { F = f, R = r } end
		end
		repeat
			local stuck = false
			for i = 1, 4 do
				local at = to[i]
				local there = at and stands(men, at.F, at.R)
				if there and not (there <= 4 and to[there]) then to[i], stuck = nil, true end
			end
		until not stuck
		if to[no] then table.insert(moves, { F = to[no].F, R = to[no].R, Pawns = to }) end
	end
end

-- Where no may go. wall(f, r, df, dr) -> how many squares a man who runs that way gets before a wall (nil: none there)
function ChessBoard.Moves(men, no: number, wall)
	local man, moves = men[no], {}
	if no <= 4 then
		pawns(men, no, moves)
	elseif no == KNIGHT then
		for _, s in ipairs(LEAPS) do
			local f, r = man.F + s[1], man.R + s[2]
			if f >= 1 and f <= 8 and r >= 1 and r <= 8 and not stands(men, f, r) then table.insert(moves, { F = f, R = r }) end
		end
	else
		for i = 1, no == ROOK and 4 or 8 do
			local df, dr = LINES[i][1], LINES[i][2]
			local far = math.min(wall(man.F, man.R, df, dr) or 8, 7)
			for s = 1, far do
				local f, r = man.F + df * s, man.R + dr * s
				if f < 1 or f > 8 or r < 1 or r > 8 or stands(men, f, r) then break end
				table.insert(moves, { F = f, R = r, Line = true })
			end
		end
	end
	return moves
end

-- the one you let him go over: the nearest to u, v, within `near` studs, and nearer than his own square (nil: he goes back)
function ChessBoard.Drop(man, moves, u: number, v: number, S: number, near: number)
	local function off(f, r) return ((f - 0.5) * S - u) ^ 2 + ((r - 0.5) * S - v) ^ 2 end
	local best, bestD = nil, math.min(near * near, off(man.F, man.R))
	for _, m in ipairs(moves) do
		local d = off(m.F, m.R)
		if d < bestD then best, bestD = m, d end
	end
	return best
end

-- How many it hits; A = the act (Square, PawnRadius, KnightRadius). king = a point: is that one among them?
function ChessBoard.Hits(men, no: number, move, points, A, king): (number, boolean)
	local S, n, check = A.Square, 0, false
	if move.Line then
		local a = men[no]
		local au, av = (a.F - 0.5) * S, (a.R - 0.5) * S
		local du, dv = (move.F - a.F) * S, (move.R - a.R) * S
		local long = du * du + dv * dv
		for _, p in ipairs(points) do
			local k = math.clamp(((p.U - au) * du + (p.V - av) * dv) / long, 0, 1)
			if (p.U - au - du * k) ^ 2 + (p.V - av - dv * k) ^ 2 <= (S / 2 + p.R) ^ 2 then
				n += 1
				check = check or p == king
			end
		end
		return n, check
	end
	local at, r = move.Pawns or { move }, move.Pawns and A.PawnRadius or A.KnightRadius
	for _, p in ipairs(points) do
		for _, to in pairs(at) do
			if ((to.F - 0.5) * S - p.U) ^ 2 + ((to.R - 0.5) * S - p.V) ^ 2 <= (r + p.R) ^ 2 then
				n += 1
				check = check or p == king
				break
			end
		end
	end
	return n, check
end

-- The best move there is for those who may(no) move: how many it hits, whose, and which. king, worth: a check counts as so many more
function ChessBoard.Best(men, may, wall, points, A, king, worth: number?): (number, number?, any)
	local best, bestNo, bestMove, top = 0, nil, nil, 0
	for no = 1, #men do
		if (no == 1 or no > 4) and may(no) then
			-- (the pawns go together: whichever can go)
			local list = ChessBoard.Moves(men, no, wall)
			for i = 2, no == 1 and 4 or 1 do
				for _, m in ipairs(ChessBoard.Moves(men, i, wall)) do
					m.Who = i
					table.insert(list, m)
				end
			end
			for _, m in ipairs(list) do
				local n, check = ChessBoard.Hits(men, no, m, points, A, king)
				local value = n + (check and worth or 0)
				if value > top then best, bestNo, bestMove, top = n, m.Who or no, m, value end
			end
		end
	end
	return best, bestNo, bestMove
end

return ChessBoard
