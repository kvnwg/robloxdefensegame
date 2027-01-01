-- Piloting the Chess Master (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): your move. Hold the button over one of the men and he is in your
-- hand; the squares he may go to light up, by the rules (Util.ChessBoard); carry him over one and let go: down he comes, on whoever stands there. The
-- pawns go all four together, the knight jumps, the rook and the queen run through everybody in their way. Who has just moved sits down for a moment, so
-- it is somebody else's turn. One monster wears a crown: hit it three times (CHECK!) and it is mate, the whole board kicks.
-- The men move here at once, with the same rules as on the server; who was hit is the server's word.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local ChessBoard = require(RS.Shared.Util.ChessBoard)
local UIKit = require(script.Parent.Parent.UIKit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")
local OVER = Vector3.new(0, 11, 0)
local LOOK = 0.15 -- seconds from one look at whom a move would hit to the next
local GROUP = ChessBoard.Group

local Way = { On = {} }

function Way.Start(k)
	k.My = { Look = k.Yaw, Nap = { 0, 0, 0, 0 }, Lock = 0, LookAt = 0, TookAt = 0, N = 0, Best = 0, Row = 0 }
	k.Glide = nil
	local out = PilotMath.Dir(k.Yaw) * 22
	k:Point(out.X, out.Z)
end

local function walls(k)
	local S, board = k.A.Square, k.S.Board
	return function(f, r, df, dr)
		local one, from = math.sqrt(df * df + dr * dr) * S, ChessBoard.At(board, S, f, r)
		local d = (ChessBoard.At(board, S, f + df, r + dr) - from).Unit
		local far = k:Wall(from.X, from.Y + 4, from.Z, d.X, d.Z, one * 8, 3)
		return far and math.floor(far / one) or nil
	end
end

local function floor(k, p: Vector3): Vector3
	local y = k.S:Ground(p.X, p.Z).Y
	return Vector3.new(p.X, (k.S.Up and math.max(k.S.Board.Y, y) or y) + 0.25, p.Z)
end

---------------------------------------------------------------- your hand
function Way.Press(k)
	local my, no = k.My, k.My.Over
	if not k.S.Board or my.No or not no or k.Now < my.Lock or k.Now < my.TookAt + k.P.Again then
		k:Sound("ChessPut", { Volume = 0.35, Speed = 0.7 }) -- (nobody there who could: a knock on the board)
		return
	end
	my.No, my.TookAt, my.To, my.LookAt = no, k.Now, nil, 0
	my.Moves = ChessBoard.Moves(my.Men, no, walls(k))
	k:Do("Take", no)
	k:Kick(0.9, 0, 0.3)
	k:Punch(-1.5)
	k:Buzz("PlaceTick")
end

local function drop(k): any
	local my, S = k.My, k.A.Square
	local u, v = ChessBoard.Put(k.S.Board, S, k.Spot)
	return ChessBoard.Drop(my.Men[my.No], my.Moves, u, v, S, k.P.Drop)
end

function Way.Release(k)
	local my, s, A, P = k.My, k.S, k.A, k.P
	local no = my.No
	if not no or not s.Board then return end
	local to, from = drop(k), ChessBoard.At(s.Board, A.Square, my.Men[no].F, my.Men[no].R)
	my.No, s.Light = nil, nil
	if not to then
		k:Do("Back", no)
		k:Buzz("Error")
		-- (carried off to where he may not go)
		if Vector3.new(k.Spot.X - from.X, 0, k.Spot.Z - from.Z).Magnitude > A.Square * 1.2 then k:Word("NO CHEATING!", C.TextDim, false, floor(k, k.Spot) + OVER) end
		return
	end
	local at = ChessBoard.At(s.Board, A.Square, to.F, to.R)
	my.Wait = { No = no, To = at, At = k.Now, Who = { no }, Old = { from } }
	my.Nap[GROUP[no]] = k.Now + P.Rest
	local long = P.Fall
	if to.Line then
		long = (at - from).Magnitude / A.Slide
		k:Do("Slide", no, { from, at }, long)
		k:Kick(-1, 0, -0.7)
		k:Punch(4)
	else
		local who, where = { no }, { at }
		for i, sq in pairs(to.Pawns or {}) do
			if i ~= no then
				table.insert(who, i)
				table.insert(where, ChessBoard.At(s.Board, A.Square, sq.F, sq.R))
				table.insert(my.Wait.Who, i)
				table.insert(my.Wait.Old, ChessBoard.At(s.Board, A.Square, my.Men[i].F, my.Men[i].R))
			end
		end
		k:Do("Jump", who, where, long, true)
	end
	my.Lands = { At = k.Now + long, Much = math.min(my.N / 12, 1), Pawn = no <= 4 }
	k:Buzz("Light")
end

---------------------------------------------------------------- what the server says
function Way.On.Lay(k)
	k.My.No, k.My.Nap, k.S.Light = nil, { 0, 0, 0, 0 }, nil
	return false
end
function Way.On.Take(k) return k.Playing end
function Way.On.Back(k, no)
	if k.My.No == no then k.My.No, k.S.Light = nil, nil end
	return false
end
-- (the move you made already)
local function same(k, no: number, at: Vector3): boolean
	local w = k.My.Wait
	k.My.Wait = nil
	return w ~= nil and w.No == no and (w.To - at).Magnitude < 2
end
function Way.On.Jump(k, who, where) return same(k, who[1], where[1]) end
function Way.On.Slide(k, no, way) return same(k, no, way[#way]) end

function Way.On.Hit(k, at, n, well, check)
	if not k.Playing then return false end
	local my, over = k.My, floor(k, at) + OVER
	my.Row = n > 0 and well >= 1 and my.Row + 1 or 0
	if check and check >= k.P.Checks then return false end -- (the next word is a bigger one)
	if check then
		k:Word(check == 1 and "CHECK! x" .. n or "CHECK AGAIN! x" .. n, GOLD, true, over)
		k:Sound("RevealPop", { Speed = 0.9 + 0.15 * check, Volume = 0.8 })
		k:Buzz("PlaceLockSmall")
	elseif n == 0 then
		k:Word("BLUNDER!", C.TextDim, false, over)
	elseif well >= 1 then
		k:Word("BRILLIANT! x" .. n, GOLD, my.Row >= 3, over)
	else
		k:Word("x" .. n, WHITE, false, over)
	end
	return false
end

function Way.On.Mate(k)
	local my = k.My
	if not k.Playing then return false end
	my.No, k.S.Light, my.Nap = nil, nil, { 0, 0, 0, 0 }
	my.Lock = k.Now + k.A.Mate
	my.Mate = k.Now + k.A.MateFrom
	return false
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, A, S, s, my = k.P, k.A, k.A.Square, k.S, k.My
	local CAM = PilotAim.Cam(k)
	local board = s.Board
	if board and board ~= my.Board then
		my.Look = PilotMath.Yaw(board.LookVector)
		if my.Board then k:Cut(0.55) end
		my.Board = board
	end
	PilotAim.Hand(k, my.Look)
	s.Nap = k.Playing and my.Nap or nil
	if my.No and not k.Playing then my.No, s.Light = nil, nil end -- (it fights by itself again)

	local over
	if board then
		my.Men = k.Show.Where(s)
		local u, v = ChessBoard.Put(board, S, k.Spot)
		if my.No then
			local man = my.Men[my.No]
			local to = drop(k)
			if k.Now >= my.LookAt or to ~= my.To then
				local points = {}
				for _, m in ipairs(k:Monsters()) do
					local a, b = ChessBoard.Put(board, S, m.Position)
					table.insert(points, { U = a, V = b, R = m.R })
				end
				if k.Now >= my.LookAt then
					my.LookAt = k.Now + LOOK
					my.Best = ChessBoard.Best(my.Men, function(i) return GROUP[i] == GROUP[my.No] or k.Now >= my.Nap[GROUP[i]] end, walls(k), points, A)
				end
				my.N = to and ChessBoard.Hits(my.Men, my.No, to, points, A) or 0
				if to and to ~= my.To then
					k:Sound("AssembleTick", { Volume = 0.6, Speed = 1 + 0.05 * math.min(my.N, 16) })
					k:Buzz("PlaceTick")
				end
				my.To = to
			end
			-- (he snaps to the square a little)
			local hand = floor(k, k.Spot)
			if to then hand = hand:Lerp(floor(k, ChessBoard.At(board, S, to.F, to.R)), 0.6) end
			for _, m in ipairs(s.Men) do if m.No == my.No and m.Lift then m.Lift.Hand = hand end end
			local good = my.N > 0 and my.N >= my.Best * P.Good
			local L = s.Light
			if not L or L.Moves ~= my.Moves then s.Light = { Moves = my.Moves, From = { F = man.F, R = man.R } } L = s.Light end
			L.To, L.Good = to, good
		else
			over = k.Now >= my.Lock and ChessBoard.Pick(my.Men, u, v, S, P.Pick, function(i) return k.Now >= my.Nap[GROUP[i]] end) or nil
			if over and over ~= my.Over then k:Sound("AssembleTick", { Volume = 0.3, Speed = 0.8 }) end
		end
	end
	my.Over, s.Pick = over, over
	if over then
		local m = my.Men[over]
		s:Spot("Pick", floor(k, ChessBoard.At(board, S, m.F, m.R)), 4.6, WHITE, 0.1, 3.9, true)
	else
		s:Spot("Pick")
	end
	s:Spot("Hand", k.Spot, 1, WHITE, 0, 0, true)
	k:Aim(k.Spot)

	-- he is down
	local L = my.Lands
	if L and k.Now >= L.At then
		my.Lands = nil
		k:Kick(-1 - 2.2 * L.Much - (L.Pawn and 0 or 0.8), 0, -0.4 - 0.5 * L.Much)
		k:Punch(2 + 4 * L.Much)
		k:Buzz("PlaceLockSmall")
	end
	if my.Mate and k.Now >= my.Mate then
		my.Mate = nil
		k:Kick(-5, 0, -2)
		k:Punch(13)
		k:Buzz("Burst")
		k:Word("CHECKMATE!", GOLD, true)
		k:Sound("RevealPop", { Speed = 0.75 })
	end
	-- a move the server knows nothing of: back to where they stood
	local w = my.Wait
	if w and k.Now > w.At + 1.2 then
		my.Wait = nil
		if board then k:Do("Jump", w.Who, w.Old, 0.4, true) end
	end

	-- over his shoulder, the board as big as it can be, its near edge just over the gauge; it stands still
	local near = board or CFrame.lookAt(Vector3.zero, PilotMath.Dir(my.Look)) + s:Ground(k.Foot.X, k.Foot.Z) + PilotMath.Dir(my.Look) * 6
	local high = CAM.Up + math.max(k.Foot.Y - near.Y, 0)
	local down = math.atan2(high, CAM.Back) - math.atan((2 * CAM.Near - 1) * math.tan(math.rad(CAM.Fov) / 2))
	return near * CFrame.new(0, high, CAM.Back) * CFrame.Angles(-down, 0, 0), CAM.Fov, near * Vector3.new(0, 5, -4 * S)
end

function Way.Stop(k)
	local s = k.S
	s.Light, s.Pick, s.Nap = nil, nil, nil
	s:Spot("Pick")
	s:Spot("Hand")
end

return Way
