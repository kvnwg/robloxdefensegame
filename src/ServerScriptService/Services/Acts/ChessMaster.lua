-- Chess Master (Shared.Turrets.ChessMaster): lays a board of 8 x 8 squares over the lane, from the foot of the wall towards the thickest crowd (up
-- over its own building when that is where they hover), and
-- makes a move a second with one kind of man after the other, each time the one by the rules that hits the most. Men stand in each
-- other's way as in chess, and walls stop the rook and the queen. If somewhere else there is far more to hit, the man is put there
-- through the air. After the last of Act.Order comes checkmate, for everyone on the board, and all go home.
-- Shows: Lay(where, which way, seconds): the board rolls out; Jump(numbers of the men, the squares they go to, seconds, by the rules?); Slide(number of the man, the corners of its way, seconds); Mate().
-- Men: 1 to 4 the pawns, 5 the knight, 6 the rook, 7 the queen. State: Board = the middle of the board's near edge, looking along its files (nil: none).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local V3 = Vector3.new
local UP = Vector3.yAxis
local KNIGHT, ROOK, QUEEN = 5, 6, 7
local LEAPS = { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }
local LINES = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } -- (the first four: the rook's)
local ChessMaster = {}

local function flat(v) return V3(v.X, 0, v.Z) end

function ChessMaster.Start(t)
	t.Turn, t.Slides, t.Idle, t.Laid = 0, {}, 0, -99
end

---------------------------------------------------------------- the board
local function square(t, f, r)
	local b, S = t.Board, t.A.Square
	return b.From + b.Side * ((f - 4.5) * S) + b.Dir * ((r - 0.5) * S)
end

local function home(t)
	t.Men = {}
	for i, at in ipairs(t.A.Home) do t.Men[i] = { F = at[1], R = at[2] } end
end

-- in front of the wall, or, for those who hover over its own building, up there with its middle under them
local function lay(t, now, aim)
	local dir = flat(aim - t.Foot)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local up = ActAim.Over(t, aim)
	local from = up and V3(aim.X, t.Foot.Y, aim.Z) - dir * (4 * t.A.Square) or t:Edge(dir) + dir * 0.5
	t.Board = { From = from, Dir = dir, Side = V3(-dir.Z, 0, dir.X), Up = up }
	t.Laid = now
	home(t)
	local cf = CFrame.lookAt(from, from + dir)
	t:Set("Board", cf)
	t:Show("Lay", cf.Position, dir, t.A.Lay)
end

-- which square a point is on, or nil
local function on(t, p)
	local b, S = t.Board, t.A.Square
	local d = p - b.From
	if b.Up and d.Y < 0 then return nil end -- (those on foot under it aren't on the board)
	-- (whoever is pressed against the wall stands a step behind the first rank: that is on it too)
	local far = d:Dot(b.Dir)
	local f, r = math.floor(d:Dot(b.Side) / S + 4) + 1, math.floor((far > -t.A.Wall and math.max(far, 0) or far) / S) + 1
	if f >= 1 and f <= 8 and r >= 1 and r <= 8 then return f, r end
	return nil
end

-- With a gunner it is their aim that counts: whoever is farther from it only gets a scratch when something runs over them.
local function scale(t, m)
	return t.Wish and flat(m.Position - t.Wish).Magnitude > 13 and 0.05 or 1
end

-- how much there is to hit on every square, on the whole board, and off it
local function census(t)
	local n, all, off = {}, 0, 0
	for i = 1, 64 do n[i] = 0 end
	local wf, wr
	if t.Wish then wf, wr = on(t, t.Wish) end
	if wf then n[(wr - 1) * 8 + wf], all = 0.01, 0.01 end
	for _, m in ipairs(t:Seen()) do
		local f, r = on(t, m.Position)
		if scale(t, m) < 1 then
			continue
		elseif f then
			n[(r - 1) * 8 + f] += m.Data.IsBoss and 5 or 1
			all += 1
		else
			off += 1
		end
	end
	return n, all, off
end

---------------------------------------------------------------- the moves
local function free(t, f, r)
	if f < 1 or f > 8 or r < 1 or r > 8 then return false end
	for _, man in ipairs(t.Men) do if man.F == f and man.R == r then return false end end
	return true
end

-- the best square to jump to: one of the man's own, or (when he cheats) any
local function jump(t, man, steps, n)
	local best, bestN = nil, 0
	for _, s in ipairs(steps) do
		local f, r = man.F + s[1], man.R + s[2]
		if free(t, f, r) and n[(r - 1) * 8 + f] > bestN then best, bestN = { f, r }, n[(r - 1) * 8 + f] end
	end
	local any, anyN = nil, 0
	for i = 1, 64 do
		if n[i] > anyN and free(t, (i - 1) % 8 + 1, math.floor((i - 1) / 8) + 1) then any, anyN = { (i - 1) % 8 + 1, math.floor((i - 1) / 8) + 1 }, n[i] end
	end
	if not any then return nil end
	if bestN < anyN * t.A.Cheats then return any, false end
	return best, true
end

-- lets the men land: everyone round them shares what the move is worth
local function land(t, list, seconds, radius, worth, legal)
	local who, where = {}, {}
	for i, no in ipairs(list) do
		who[i], where[i] = no, square(t, t.Men[no].F, t.Men[no].R)
	end
	t:Show("Jump", who, where, seconds, legal)
	local shot = t:Shot(t:Budget(worth))
	t:Later(seconds, function()
		local hit, seen = {}, {}
		for _, p in ipairs(where) do
			for _, m in ipairs(t:Near(p + UP * 2, radius)) do
				if not seen[m] and scale(t, m) == 1 then
					seen[m] = true
					table.insert(hit, m)
				end
			end
		end
		t:Share(hit, shot.Total, { Shot = shot, From = where[1] })
		t:Done(shot)
	end)
end

local function pawns(t, n)
	local list = {}
	local legal = true
	for i = 1, 4 do
		local man = t.Men[i]
		local to, fair = jump(t, man, man.R <= 2 and { { 0, 1 }, { 1, 1 }, { -1, 1 }, { 0, 2 } } or { { 0, 1 }, { 1, 1 }, { -1, 1 } }, n)
		if to then
			man.F, man.R = to[1], to[2]
			n[(to[2] - 1) * 8 + to[1]] = 0 -- (the next one goes elsewhere)
			legal = legal and fair
			table.insert(list, i)
		end
	end
	if #list > 0 then land(t, list, t.A.Step, t.A.PawnRadius, t.A.Share.P, legal) end
	return #list > 0
end

-- the best line for the rook or the queen from its square, as far as it can go: not through a man or a wall. Whoever stands round it
-- when it sets off counts too
local function line(t, man, lines, n)
	local S = t.A.Square
	local best, bestN = nil, 0
	local own = n[(man.R - 1) * 8 + man.F]
	for i = 1, lines do
		local df, dr = LINES[i][1], LINES[i][2]
		local one = math.sqrt(df * df + dr * dr) * S
		local from = square(t, man.F, man.R)
		local wall = t:Bounce(from + UP * 4, square(t, man.F + df, man.R + dr) - from, one * 8, 3)
		local far = wall and flat(wall - from).Magnitude or math.huge
		local sum = own
		for s = 1, 7 do
			local f, r = man.F + df * s, man.R + dr * s
			if not free(t, f, r) or one * s > far then break end
			sum += n[(r - 1) * 8 + f]
			-- (a square with nobody on it is worth a run of up to four)
			if sum > 0 and sum + math.min(s, 4) * 0.01 > bestN then best, bestN = { f, r }, sum + math.min(s, 4) * 0.01 end
		end
	end
	return best
end

local function slide(t, now, no, legs, n)
	local A = t.A
	local man = t.Men[no]
	local way = { square(t, man.F, man.R) }
	for _ = 1, legs do
		local to = line(t, man, no == ROOK and 4 or 8, n)
		if not to then break end
		-- (what it ran over once doesn't pull it back)
		local df, dr = math.sign(to[1] - man.F), math.sign(to[2] - man.R)
		local f, r = man.F, man.R
		n[(r - 1) * 8 + f] = 0
		repeat
			f, r = f + df, r + dr
			n[(r - 1) * 8 + f] = 0
		until f == to[1] and r == to[2]
		man.F, man.R = to[1], to[2]
		table.insert(way, square(t, f, r))
	end
	if #way == 1 then
		-- nobody in reach: put down in the thick of it, that hurts too
		local to = jump(t, man, {}, n)
		if not to then return false end
		man.F, man.R = to[1], to[2]
		land(t, { no }, A.Jump, A.KnightRadius, A.Share.N, false)
		return true
	end
	local far = ActPath.Length(way)
	local worth = no == ROOK and A.Share.R or A.Share.Q
	table.insert(t.Slides, { Way = way, Far = far, At = 0, T0 = now, Shot = t:Shot(t:Budget(worth)), Hit = {} })
	t:Show("Slide", no, way, far / A.Slide)
	return true
end

local function mate(t, now)
	local A = t.A
	t:Show("Mate")
	local shot = t:Shot(t:Budget(A.Share.M))
	local _, all = census(t)
	local each = shot.Total / math.max(all, 8)
	for r = 1, 8 do
		t:Later(A.MateFrom + r * A.MateRank, function()
			for _, m in ipairs(t:Seen()) do
				local _, rank = on(t, m.Position)
				if rank == r and not shot.Hit[m] then t:Hurt(m, each * (m.Data.IsBoss and 5 or 1) * scale(t, m), { Shot = shot, From = square(t, 4, r) }) end
			end
			if r == 8 then t:Done(shot) end
		end)
	end
	home(t)
end

---------------------------------------------------------------- a move a second
function ChessMaster.Act(t, now)
	local A = t.A
	local aim = ActAim.Thick(t, 14)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	if not t.Board then
		lay(t, now, aim)
		return A.Lay
	end
	t.Wish = t:Manned()
	local n, all, off = census(t)
	if (all == 0 or off > all * 3 or t.Wish and not on(t, t.Wish)) and now - t.Laid > A.Again then
		lay(t, now, aim)
		return A.Lay
	end
	if all == 0 then return nil end
	-- whose turn it is; who has nothing to do is passed over
	for _ = 1, 3 do
		t.Turn += 1
		local kind = A.Order[t.Turn]
		if not kind then
			t.Turn = 0
			mate(t, now)
			return A.Mate
		elseif kind == "P" then
			if pawns(t, n) then return A.Every end
		elseif kind == "N" then
			local knight = t.Men[KNIGHT]
			local to, legal = jump(t, knight, LEAPS, n)
			if to then
				knight.F, knight.R = to[1], to[2]
				land(t, { KNIGHT }, A.Jump, A.KnightRadius, A.Share.N, legal)
				return A.Every
			end
		elseif slide(t, now, kind == "R" and ROOK or QUEEN, kind == "R" and 1 or 3, n) then
			return A.Every
		end
	end
	return 0.3
end

function ChessMaster.Step(t, now)
	local A = t.A
	for i = #t.Slides, 1, -1 do
		local s = t.Slides[i]
		local d = math.min((now - s.T0) * A.Slide, s.Far)
		local a, b = ActPath.At(s.Way, s.At), ActPath.At(s.Way, d)
		s.At = d
		for _, m in ipairs(t:Along(a + UP * 2, b + UP * 2, A.Square)) do
			if not s.Hit[m] then
				s.Hit[m] = true
				t:Hurt(m, s.Shot.Total / (m.Data.IsBoss and 2 or A.Full * 0.45) * scale(t, m), { Shot = s.Shot, From = a })
			end
		end
		if d >= s.Far then
			t:Done(s.Shot)
			table.remove(t.Slides, i)
		end
	end
	if t.Board and now > t.Idle then
		t.Board, t.Turn = nil, 0
		t:Set("Board", nil)
	end
end

return ChessMaster
