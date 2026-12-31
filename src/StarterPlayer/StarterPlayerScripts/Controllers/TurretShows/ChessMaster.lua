-- Chess Master: a board as big as the lane unfolds rank by rank, and his men stand on it, as tall as houses, each with a face of its own.
-- He pushes a man on the little board in front of him, the big one does the same out there, and he hits his clock. A square lights up
-- where a man will come down. When he cheats, the man goes up in a high arc and he looks the other way. At checkmate he brings both fists
-- down, and a wave runs through the board that throws up everything on it.
-- From the act (Services.Acts.ChessMaster): Lay, Jump, Slide, Mate, and the state Board (listed there).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ANG, CF, V3, rad, sin, pi = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.pi
local UP = Vector3.yAxis
local RED, DEEP, GOLD = Color3.fromHex("d62f43"), Color3.fromHex("8f1a30"), Color3.fromHex("ffcf4d")
local IVORY, NAVY, WHITE, INK = Color3.fromHex("fff0cf"), Color3.fromHex("2d3870"), Color3.fromHex("ffffff"), Color3.fromHex("20162a")
local KIND = { "Pawn", "Pawn", "Pawn", "Pawn", "Knight", "Rook", "Queen" }
local HEAVY = { 0.5, 0.5, 0.5, 0.5, 0.8, 1, 1 }      -- how hard each comes down
local FOLD = 0.3                                    -- seconds one rank takes to fold out
local KICK, KICKS = 3.4, 0.42                        -- how high the kick throws a rank, and for how long

local Show = { On = {}, OnSet = {}, Props = {} }

---------------------------------------------------------------- the things (in studs; a square is 8)
function Show.Props.Rank(k) -- one rank of the board, from its near edge to -Z
	k:Box(nil, "Light", 0, -0.02, -4, 64, 0.34, 8, IVORY)
	for i = 0, 3 do k:Box(nil, "Dark", -28 + i * 16, 0.02, -4, 7.9, 0.36, 7.9, NAVY) end
end

function Show.Props.Mark(k) k:Box(nil, "Mark", 0, 0.24, 0, 7.4, 0.3, 7.4, GOLD, { glow = true, transp = 0.35 }) end

local function face(k, y, z, w)
	k:Mirror(function(s)
		k:Box(nil, "Eye", s * w, y, z, w * 0.95, w * 1.3, 0.3, WHITE)
		k:Box(nil, "Pupil", s * w * 0.86, y - w * 0.1, z - 0.12, w * 0.45, w * 0.7, 0.3, INK)
		k:Box(nil, "Brow", s * w * 0.95, y + w * 0.8, z - 0.1, w * 1.25, w * 0.4, 0.4, DEEP, { rz = s * 16 })
	end)
end

function Show.Props.Pawn(k)
	k:Disc(nil, "Foot", 0, 0.7, 0, 5, 1.4, DEEP)
	k:Disc(nil, "Body", 0, 3, 0, 2.9, 3.4, RED)
	k:Disc(nil, "Collar", 0, 4.9, 0, 4, 0.6, GOLD)
	k:Ball(nil, "HeadBall", 0, 6.6, 0, 3.8, RED)
	face(k, 6.8, -1.75, 0.8)
end

function Show.Props.Knight(k)
	k:Disc(nil, "Foot", 0, 0.8, 0, 5.8, 1.6, DEEP)
	k:Disc(nil, "Collar", 0, 1.9, 0, 4.8, 0.6, GOLD)
	k:Box(nil, "Chest", 0, 4.8, 0.3, 2.8, 5.8, 3.4, RED, { rx = -8 })
	k:Box(nil, "Skull", 0, 8.4, -0.7, 2.6, 3, 3.6, RED, { rx = 18 })
	k:Box(nil, "Snout", 0, 7.6, -3.1, 2.2, 2, 2.8, RED, { rx = 18 })
	k:Box(nil, "Mane", 0, 7, 2, 0.9, 7, 1.5, GOLD, { rx = -10 })
	k:Mirror(function(s)
		k:Box(nil, "Ear", s * 0.8, 10.5, 0.1, 0.7, 1.5, 0.7, DEEP)
		k:Box(nil, "Eye", s * 1.32, 8.9, -1.5, 0.2, 1, 1, WHITE)
		k:Box(nil, "Pupil", s * 1.42, 8.8, -1.7, 0.2, 0.55, 0.5, INK)
	end)
end

function Show.Props.Rook(k)
	k:Disc(nil, "Foot", 0, 0.8, 0, 6.4, 1.6, DEEP)
	k:Disc(nil, "Body", 0, 5, 0, 4.4, 7, RED)
	k:Disc(nil, "Collar", 0, 8.2, 0, 5.4, 0.6, GOLD)
	k:Disc(nil, "Top", 0, 9.3, 0, 5.8, 1.6, RED)
	for i = 0, 3 do
		local a = i * pi / 2 + pi / 4
		k:Box(nil, "Merlon", math.cos(a) * 2.2, 10.9, math.sin(a) * 2.2, 1.6, 1.6, 1.6, RED, { ry = 45 })
	end
	face(k, 6.3, -2.2, 0.9)
end

function Show.Props.Queen(k)
	k:Disc(nil, "Foot", 0, 0.8, 0, 6.6, 1.6, DEEP)
	k:Disc(nil, "Skirt", 0, 3, 0, 4.8, 3, RED)
	k:Disc(nil, "Body", 0, 6.6, 0, 3, 4.6, RED)
	k:Disc(nil, "Collar", 0, 9.1, 0, 4.8, 0.7, GOLD)
	k:Ball(nil, "HeadBall", 0, 11, 0, 3.8, RED)
	for i = 0, 4 do
		local a = i * pi * 0.4
		k:Box(nil, "CrownTip", math.cos(a) * 1.7, 13.2, math.sin(a) * 1.7, 0.8, 1.9, 0.8, GOLD, { ry = -math.deg(a) })
	end
	k:Ball(nil, "Jewel", 0, 13.6, 0, 1.5, GOLD)
	face(k, 11.1, -1.75, 0.8)
end

---------------------------------------------------------------- the board
local function square(s, sq)
	local b, S = s.Board, s.A.Square
	return b * V3((sq[1] - 4.5) * S, 0, -(sq[2] - 0.5) * S)
end

local function upright(p, cf)
	return CFrame.fromMatrix(p, cf.RightVector, UP, cf.RightVector:Cross(UP))
end

-- (the board lies on the ground, each rank on its own, or up over the building, where the act laid it)
local function height(s, x, z)
	local y = s:Ground(x, z).Y
	return s.Up and math.max(s.Board.Y, y) or y
end
local function floor(s, p) return V3(p.X, height(s, p.X, p.Z) + 0.25, p.Z) end

local function shut(s)
	for _, r in ipairs(s.Ranks) do s:Free(r.A) end
	for _, m in ipairs(s.Men) do s:Free(m.A) end
	for _, m in ipairs(s.Marks) do s:Free(m.A) end
	s:Rope("Sash")
	s.Ranks, s.Men, s.Marks, s.Board = {}, {}, {}, nil
end

local function open(s, cf, seconds)
	shut(s)
	s.Board, s.OpenAt, s.Gone, s.Kick = cf, s.At, nil, nil
	s.Up = cf.Y > s:Ground(cf.X, cf.Z).Y + 2
	local S = s.A.Square
	local step = math.max(seconds - FOLD, 0) / 7
	for r = 1, 8 do
		local near, mid = cf * V3(0, 0, -(r - 1) * S), cf * V3(0, 0, -(r - 0.5) * S)
		local edge = upright(V3(near.X, height(s, mid.X, mid.Z), near.Z), cf)
		local a = s:Actor("Rank", 1 / s.Scale)
		if a then
			-- (every other one the other way round, so dark comes to lie next to light)
			table.insert(s.Ranks, { A = a, N = r, Edge = edge, Lie = r % 2 == 0 and CF(0, 0, -S) * ANG(0, pi, 0) or CF(), T0 = s.At + (r - 1) * step })
		end
	end
	for i, sq in ipairs(s.A.Home) do
		local a = s:Actor(KIND[i], 1 / s.Scale)
		if a then
			table.insert(s.Men, { A = a, No = i, At = floor(s, square(s, sq)), From = s.At + (sq[2] - 1) * step + FOLD * 0.7, Turn = (i * 0.37 % 1 - 0.5) * 0.5 })
		end
	end
end

function Show.Setup(s)
	s.Ranks, s.Men, s.Marks = {}, {}, {}
	if s.State.Board then open(s, s.State.Board, 0) end
end

function Show.On.Lay(s, at, dir, seconds)
	open(s, CFrame.lookAt(at, at + dir), seconds)
	s:Sound("ChessLay", at)
end

function Show.OnSet.Board(s, cf)
	if cf == nil then
		if s.Board then s.Gone = s.At end
	elseif not s.Board then
		open(s, cf, 0.5)
	end
end

---------------------------------------------------------------- moves
local function man(s, no)
	for _, m in ipairs(s.Men) do if m.No == no then return m end end
	return nil
end

-- he pushes the little one, then hits his clock (left, right)
local MINI = { P = { "MiniP", -0.35 }, N = { "MiniN", 0.35 }, Q = { "MiniQ", 1.05 } }
local function push(s, kind, high)
	s.Mini, s.PushAt, s.High = MINI[kind], s.At, high
	s.Side = s.Side == "BtnL" and "BtnR" or "BtnL"
	s:Sound("ChessPut")
	s:Later(0.55, function() s:Sound("ChessClock") end)
end

local function mark(s, p, seconds)
	local a = s:Actor("Mark", 1 / s.Scale)
	if a then table.insert(s.Marks, { A = a, At = upright(p, s.Board), T0 = s.At, D = seconds }) end
end

function Show.On.Jump(s, who, where, seconds, legal)
	if not s.Board then return end
	for i, no in ipairs(who) do
		local m = man(s, no)
		local to = floor(s, where[i])
		mark(s, to, seconds)
		if m then
			local far = (to - m.At).Magnitude
			m.Hop = { From = m.At, To = to, T0 = s.At, D = seconds, High = not legal and 20 or no == 5 and 11 or 2.5 + far * 0.12, Spin = not legal }
			m.Slide = nil
		end
	end
	push(s, who[1] == 5 and "N" or who[1] <= 4 and "P" or "Q", not legal)
	if not legal then s:Play("Innocent", 1.5, function() end) end
	if who[1] == 5 then s:Sound("ChessLeap", where[1]) end
end

function Show.On.Slide(s, no, way, seconds)
	if not s.Board then return end
	local m = man(s, no)
	for i, p in ipairs(way) do way[i] = floor(s, p) end
	mark(s, way[#way], seconds)
	if m then
		m.At, m.Hop = way[1], nil
		m.Slide = { Way = way, Far = ActPath.Length(way), T0 = s.At, D = seconds }
	end
	push(s, "Q")
	s:Sound(no == 6 and "ChessCharge" or "ChessSweep", way[1])
	s:Shake(0.2, seconds, way[#way])
end

function Show.On.Mate(s)
	local A = s.A
	s:Play("Slam", A.MateFrom + 0.7, function() end)
	s:Later(A.MateFrom, function()
		s.Kick = s.At
		s:Sound("ChessMate")
		s:Shake(1, 0.8)
		if not s.Board then return end
		s:Ring(s.Board * V3(0, 0, -20), 40, 0.7, GOLD, 3)
		-- everybody goes home on it
		for _, m in ipairs(s.Men) do
			local sq = A.Home[m.No]
			local to = floor(s, square(s, sq))
			m.Slide = nil
			m.Hop = { From = m.At, To = to, T0 = s.At + A.MateRank * sq[2], D = 0.75, High = 9 + (to - m.At).Magnitude * 0.1, Spin = true }
		end
	end)
end

---------------------------------------------------------------- every frame
local function thud(s, m)
	local h = HEAVY[m.No]
	s:Ring(m.At, 4 + 5 * h, 0.35, GOLD, 1.6)
	s:Dust(m.At + UP * 0.5, m.No <= 4 and 1 or 3, WHITE, 2 + 2 * h)
	if m.No > 4 then s:Burst(m.At + UP, { IVORY, NAVY, RED }, 6, { Speed = 17, Up = 2.4, Size = 0.8, Life = 0.45 }) end
	s:Sound(m.No <= 4 and "ChessStep" or "ChessLand", m.At)
	if m.No > 4 then s:Shake(0.45, 0.25, m.At) end
end

local function men(s, now)
	for _, m in ipairs(s.Men) do
		local k = math.clamp((now - m.From) / 0.3, 0, 1)
		local p, lean, wide, spin, high = m.At, 0, 1, m.Turn, 0
		local face = s.Board.LookVector
		if m.Hop and now >= m.Hop.T0 then
			local h = m.Hop
			local u = math.clamp((now - h.T0) / h.D, 0, 1)
			local v = u * u * (3 - 2 * u)
			p = h.From:Lerp(h.To, v)
			high = h.High * 4 * u * (1 - u)
			lean = m.No == 5 and rad(26) * math.cos(u * pi) or rad(-9) * math.cos(u * pi)
			if h.Spin then spin += 2 * pi * v end
			if u >= 1 then
				m.At, m.Hop, m.Down = h.To, nil, now
				thud(s, m)
			end
		elseif m.Slide then
			local run = m.Slide
			local u = math.clamp((now - run.T0) / run.D, 0, 1)
			local d
			p, d = ActPath.At(run.Way, run.Far * u)
			if m.No == 6 then
				face, spin, lean = d, 0, rad(16) * (1 - u ^ 6 * 2.2)   -- (it leans into its charge, and back as it brakes)
			else
				spin = now * 17
			end
			if now > (m.Puff or 0) then
				m.Puff = now + 0.05
				s:Dust(p + UP * 0.6, 1, WHITE, 2.6)
			end
			m.At = p
			if m.No == 7 then
				local trail = {}
				for j = 0, 5 do trail[j + 1] = ActPath.At(run.Way, math.max(run.Far * u - j * 4.5, 0)) + UP * (8.6 - j * 0.5 + 0.7 * sin(now * 20 - j)) end
				s:Rope("Sash", trail, 1.5, 0.3, GOLD, true)
			end
			if u >= 1 then
				m.Slide, m.Down = nil, now
				if m.No == 7 then s:Rope("Sash") end
				thud(s, m)
			end
		end
		-- pressed flat for a moment where it came down; else it stands still
		local t = now - (m.Down or -9)
		if t < 0.3 then wide = 1 + 0.16 * sin(t / 0.3 * pi) elseif not m.Hop and not m.Slide and math.floor(now * 0.8) % 7 + 1 == m.No then
			lean = rad(7) * sin(now * 0.8 % 1 * 4 * pi) -- (one after the other rocks on its foot: my turn?)
		end
		m.A.Size = wide * k * (1 - (s.Gone and math.clamp((now - s.Gone) / 0.35, 0, 1) or 0))
		m.A.CF = CFrame.lookAt(p, p + V3(face.X, 0, face.Z)) * ANG(0, spin, 0) * CF(0, high, 0) * ANG(-lean, 0, 0)
	end
end

local function board(s, now)
	local S = s.A.Square
	for _, r in ipairs(s.Ranks) do
		local k = math.clamp((now - r.T0) / FOLD, 0, 1)
		if s.Gone then k = 1 - math.clamp((now - s.Gone - (8 - r.N) * 0.05) / FOLD, 0, 1) end
		if k <= 0 then
			r.A.CF = nil
		elseif k < 1 then
			-- over its near edge, from standing up to lying flat
			r.A.CF = r.Edge * ANG(rad(150) * (1 - k) ^ 2, 0, 0) * r.Lie
		else
			local t = s.Kick and (now - s.Kick - s.A.MateRank * (r.N - 1)) / KICKS
			if t and t > 0 and t < 1 then
				r.A.CF = CF(0, KICK * sin(t * pi), 0) * r.Edge * CF(0, 0, -S / 2) * ANG(rad(13) * sin(t * 2 * pi), 0, 0) * CF(0, 0, S / 2) * r.Lie
				if not r.Puffed or now - r.Puffed > 1 then
					r.Puffed = now
					for i = -1, 1 do s:Dust((r.Edge * CF(i * 20, 0, -S / 2)).Position + UP, 1, WHITE, 5) end
					s:Burst(s.Board * V3((r.N * 3 % 8 - 4) * S, 1, -(r.N - 0.5) * S), { IVORY, NAVY, GOLD }, 4, { Speed = 24, Up = 3, Size = 1, Life = 0.6 })
				end
			else
				r.A.CF = r.Flat or r.Edge * r.Lie
				r.Flat = r.A.CF
			end
		end
	end
	for i = #s.Marks, 1, -1 do
		local m = s.Marks[i]
		local u = (now - m.T0) / m.D
		if u >= 1 then
			s:Free(m.A)
			table.remove(s.Marks, i)
		else
			m.A.CF, m.A.Size = m.At, 0.4 + 0.6 * math.min(u * 4, 1)
		end
	end
	men(s, now)
	if s.Gone and now - s.Gone > 0.8 then shut(s) end
end

function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	if s.Board then board(s, now) end

	-- his hand: over the board, down on a man, along with it; then the other one hits the clock
	local t = now - (s.PushAt or -9)
	local mini = s.Mini
	local lift, x = 0, 0
	if mini and t < 0.5 then
		local k = math.clamp(t / 0.12, 0, 1)
		x, lift = mini[2] * k, 0.18 - 0.42 * k
		local shove = math.clamp((t - 0.12) / 0.25, 0, 1)
		local up = (s.High and 1.3 or 0.12) * sin(shove * pi)
		g[mini[1]].CF = CF(0, up * f, -0.24 * sin(shove * pi) * f)
		g.HandR.CF = CF(x * f, (lift + up) * f, -0.24 * sin(shove * pi) * f)
	else
		g.HandR.CF = CF(0, (0.18 + 0.07 * sin(now * 3)) * f, 0)
		if mini then g[mini[1]].CF = CFrame.identity end
	end
	local hit = math.clamp((t - 0.42) / 0.3, 0, 1)
	local down = sin(hit * pi)
	local side = s.Side == "BtnL" and -0.29 or 0.29
	g.HandL.CF = CF(0.4 * down * f, -0.3 * down * f, (-0.85 + side) * down * f)
	for _, b in ipairs({ "BtnL", "BtnR" }) do g[b].CF = CF(0, (s.Side == b and hit > 0.4 and -0.12 or 0) * f, 0) end

	-- checkmate: both fists go up, and down on the table
	local tilt, nod = 0, rad(6) + rad(2) * sin(now * 1.3)
	local slam = s.Plays.Slam and now - s.Plays.Slam.T0
	local crown = 0
	if slam then
		local up = math.clamp(slam / 0.35, 0, 1)
		local fall = math.clamp((slam - s.A.MateFrom + 0.1) / 0.1, 0, 1)
		local h = (up * (2 - up)) * (1 - fall)
		g.HandR.CF = CF(0, (2.6 * h - 0.4 * fall) * f, 0)
		g.HandL.CF = CF(-0.2 * f, (2 * h - 1.3 * fall) * f, -0.7 * f)
		nod = rad(-14) * h + rad(14) * fall
		crown = fall > 0 and math.max(sin(math.clamp((slam - s.A.MateFrom) / 0.45, 0, 1) * pi), 0) or 0
	end
	-- caught cheating: he looks away, brows up
	local inno = s.Plays.Innocent and math.clamp((now - s.Plays.Innocent.T0) / s.Plays.Innocent.D, 0, 1)
	local away = inno and math.min(inno * 6, 1) * math.clamp((1 - inno) * 6, 0, 1) or 0
	tilt = rad(9) * away * sin(now * 5)
	g.Brows.CF = CF(0, (0.22 * away + 0.05 * sin(now * 1.7)) * f, 0) * ANG(0, 0, 0)
	g.Crown.CF = CF(0, 0.9 * crown * f, 0) * ANG(rad(12) * crown, 0, rad(10) * crown)
	g.Head.CF = ANG(-nod * (1 - away), rad(38) * away, tilt)
end

function Show.Cleanup(s)
	shut(s)
end

return Show
