-- ChestMaw: the Hungry Chest's mouth while somebody pilots it (Controllers.TurretShows.HungryChest and TurretPilots.HungryChest): it lies wide open at
-- the foot of the wall, its tongue out over the lane like a carpet, three gold coins on its rim. Coins go out in a trail; then it shuts, chews,
-- spits out who still lives and opens again, and the coins fly back.
--   Props(show)       the things it needs, into show.Props
--   Lie(s, at, yaw)   it comes up there; at = nil: it goes back into the ground
--   Coin(s, to, toss) the next coin flies there; Lick(s) the first one is in it; Ripe(s, on) it can hardly wait; Bite(s) it shuts, now; Snap(s, list, lands, seconds) those it has in it, and when they come out
--   Mouth(s)          where things fly out of it; Step(s, dt, now); Cleanup(s)
-- s.Maw = { A, At, Turn, T0 (up from), Down?, ShutAt, Coins = { { A, Out? = { From, To, T0, Toss }, Back? } }, In = teeth that shine (the pilot's own client sets it) }
-- s.Mine = this client is its pilot.
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local WOOD, WOOD2, DARK, GOLD, GOLD2 = hex("a3622f"), hex("8a4f25"), hex("2a1620"), hex("f7ca45"), hex("f0b429")
local WHITE, RED, RED2, GUM = hex("fbf7ea"), hex("d63a4c"), hex("a82a3c"), hex("8c2440")
local EARTH, DUST = { hex("8f6236"), hex("7fae4a"), hex("6e4b26") }, hex("d8cfae")
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
local WIDE = 98    -- degrees the lid stands open
local SHUT = 0.12  -- seconds it takes to come down
local OPEN = 0.17  -- and to go up again, that long before the next bite
local SINK = 0.4   -- seconds to go back into the ground
local SPIT = 0.5   -- seconds a monster flies out again
local TEETH = 8

local ChestMaw = { Teeth = TEETH }

---------------------------------------------------------------- what it is made of: 1 = from the middle to the side
function ChestMaw.Props(P)
	function P.Maw(k)
		k:Group("Low", nil, 0, 0, 0)
		k:Box("Low", "Floor", 0, 0.04, 0, 1.84, 0.08, 1.62, DARK)
		k:Box("Low", "Gum", 0, 0.1, 0.72, 1.7, 0.2, 0.18, GUM)
		k:Box("Low", "Throat", 0, 0.09, 0.42, 0.78, 0.04, 0.52, GUM)
		k:Box("Low", "Throat", 0, 0.1, 0.46, 0.5, 0.04, 0.34, hex("12080f"))
		for s = -1, 1, 2 do
			k:Box("Low", "Gum", s * 0.8, 0.1, 0, 0.18, 0.2, 1.56, GUM)
			k:Box("Low", "Gum", s * 0.58, 0.1, -0.74, 0.52, 0.2, 0.16, GUM)
			k:Box("Low", "Plank", s * 0.97, 0.06, 0, 0.2, 0.32, 1.86, WOOD2)
			k:Box("Low", "Rim", s * 0.95, 0.2, 0, 0.2, 0.1, 1.9, GOLD)
			k:Box("Low", "Plank", s * 0.62, 0.06, -0.88, 0.62, 0.32, 0.18, WOOD2)
			k:Box("Low", "Rim", s * 0.62, 0.2, -0.86, 0.66, 0.1, 0.22, GOLD)
			k:Box("Low", "Corner", s * 0.93, 0.13, -0.86, 0.32, 0.36, 0.32, GOLD2)
			local n = s < 0 and 0 or 1
			k:Box("Low", "T" .. (1 + n), s * 0.42, 0.3, -0.83, 0.24, 0.24, 0.12, WHITE, { rz = 45 })
			k:Box("Low", "T" .. (3 + n), s * 0.7, 0.3, -0.83, 0.24, 0.24, 0.12, WHITE, { rz = 45 })
			k:Box("Low", "T" .. (5 + n), s * 0.92, 0.3, -0.46, 0.26, 0.26, 0.12, WHITE, { ry = 90, rz = 45 })
			k:Box("Low", "T" .. (7 + n), s * 0.92, 0.3, -0.05, 0.26, 0.26, 0.12, WHITE, { ry = 90, rz = 45 })
		end
		k:Box("Low", "Rim", 0, 0.1, 0.86, 1.9, 0.24, 0.16, GOLD)
		-- the tongue: out of the throat, over the rim and down onto the lane
		k:Group("Tongue", nil, 0, 0.12, 0.3)
		k:Box("Tongue", "Tongue", 0, 0.14, -0.22, 0.5, 0.1, 1.1, RED)
		k:Box("Tongue", "Tongue", 0, 0.19, -0.84, 0.52, 0.12, 0.28, RED)
		k:Box("Tongue", "Tongue", 0, 0.11, -1.08, 0.52, 0.09, 0.36, RED, { rx = -30 })
		k:Box("Tongue", "Tongue", 0, 0.035, -1.38, 0.5, 0.07, 0.36, RED)
		k:Box("Tongue", "Tongue", 0, 0.035, -1.56, 0.34, 0.07, 0.16, RED)
		k:Box("Tongue", "Crease", 0, 0.196, -0.22, 0.05, 0.02, 1.02, RED2)
		k:Box("Tongue", "Crease", 0, 0.074, -1.36, 0.05, 0.02, 0.32, RED2)
		-- the lid
		k:Group("Up", nil, 0, 0.12, 0.85)
		k:Box("Up", "Lid", 0, 0.4, 0, 1.92, 0.4, 1.76, WOOD)
		k:Box("Up", "Lid", 0, 0.68, 0, 1.88, 0.2, 1.36, WOOD2)
		k:Box("Up", "Lid", 0, 0.82, 0, 1.84, 0.12, 0.8, WOOD)
		k:Box("Up", "Band", 0, 0.24, 0, 2.04, 0.14, 1.88, GOLD)
		k:Box("Up", "Palate", 0, 0.165, 0, 1.72, 0.03, 1.56, GUM)
		k:Box("Up", "Groove", 0, 0.885, 0.13, 1.8, 0.012, 0.025, DARK)
		k:Box("Up", "Groove", 0, 0.885, -0.13, 1.8, 0.012, 0.025, DARK)
		k:Box("Up", "Groove", 0, 0.785, 0.54, 1.84, 0.012, 0.025, DARK)
		k:Box("Up", "Groove", 0, 0.605, 0.78, 1.86, 0.012, 0.025, DARK)
		k:Box("Up", "Gem", 0, 0.9, 0, 0.24, 0.1, 0.24, RED, { ry = 45 })
		k:Box("Up", "Gem", 0, 0.88, 0, 0.32, 0.08, 0.32, GOLD, { ry = 45 })
		for s = -1, 1, 2 do
			k:Box("Up", "Strap", s * 0.58, 0.82, 0, 0.22, 0.15, 0.86, GOLD)
			for z = -1, 1 do k:Box("Up", "Rivet", s * 0.58, 0.9, z * 0.28, 0.09, 0.05, 0.09, GOLD2) end
			k:Box("Up", "Strap", s * 0.58, 0.42, 0, 0.24, 0.42, 1.84, GOLD)
			k:Box("Up", "Strap", s * 0.58, 0.7, 0, 0.24, 0.22, 1.42, GOLD)
			k:Box("Up", "Eye", s * 0.3, 0.46, -0.9, 0.3, 0.2, 0.06, hex("ffe14a"), { mat = NEON })
			k:Box("Up", "Pupil", s * 0.26, 0.46, -0.94, 0.09, 0.2, 0.04, DARK)
		end
		k:Box("Up", "Lock", 0, 0.26, -0.96, 0.36, 0.34, 0.1, GOLD2)
		for i = -1.5, 1.5 do k:Box("Up", "Tooth", i * 0.42, 0.13, -0.8, 0.26, 0.26, 0.12, WHITE, { rz = 45 }) end
	end

	function P.BigCoin(k) -- 1 wide, standing up
		k:Disc(nil, "Coin", 0, 0, 0, 1, 0.16, GOLD2, { rx = 90 })
		k:Disc(nil, "Coin", 0, 0, 0, 0.78, 0.2, GOLD, { rx = 90 })
		k:Box(nil, "Mark", 0, 0, 0, 0.16, 0.44, 0.24, GOLD2)
	end

	function P.Gums(k) -- its upper teeth, as its pilot sees them from in there: 1 stud = 1 stud, 5 in front of your eyes
		k:Box(nil, "Palate", 0, 4.9, 0.1, 17, 8, 0.2, GUM)
		k:Box(nil, "Ridge", 0, 1.5, 0, 17, 0.5, 0.3, RED2)
		k:Box(nil, "Ridge", 0, 1.12, -0.04, 17, 0.34, 0.34, RED)
		for i = -4, 4 do k:Box(nil, "Tooth", i * 1.42, 0.86, -0.1, 0.92, 0.92, 0.26, WHITE, { rz = 45 }) end
	end
end

---------------------------------------------------------------- what happens to it
local function up(s, M, x, y, z) return (CF(M.At) * M.Turn):PointToWorldSpace(V3(x, y, z) * s.A.Bite) end

function ChestMaw.Mouth(s)
	return up(s, s.Maw, 0, 0.45, -0.5)
end

local function free(s)
	local M = s.Maw
	s.Maw = nil
	s:Free(M.A)
	for _, c in ipairs(M.Coins) do s:Free(c.A) end
end

function ChestMaw.Lie(s, at, yaw)
	local M = s.Maw
	if not at then
		if M and not M.Down then
			M.Down = s.At
			s:Burst(M.At + V3(0, 0.4, 0), EARTH, 10, { Speed = 13, Size = 0.8, Ground = M.At.Y })
		end
		return
	end
	if not M then
		local a = s:Actor("Maw", 1)
		if not a then return end
		M = { A = a, Coins = {}, ShutAt = -9, In = 0, Lit = -1 }
		s.Maw = M
		for i = 1, s.A.Pilot.Coins do
			local c = s:Actor("BigCoin", 1)
			if c then M.Coins[i] = { A = c, Spin = i } end
		end
		s:Sound("ChestOpen", at)
	end
	M.At, M.Turn, M.T0, M.Down = at, CFrame.lookAt(Vector3.zero, V3(-sin(yaw), 0, -math.cos(yaw))), s.At, nil
	s:Burst(at + V3(0, 0.4, 0), EARTH, 18, { Speed = 18, Size = 0.9, Ground = at.Y })
	for i = 1, 6 do s:Dust(at + V3(math.cos(i * 1.047), 0.05, sin(i * 1.047)) * s.A.Bite, 1, DUST, 2.4) end
end

function ChestMaw.Coin(s, to, toss)
	for _, c in ipairs(s.Maw.Coins) do
		if not c.Out then
			c.Out, c.Back = { From = c.At or up(s, s.Maw, 0.6, 0.6, -0.7), To = to, T0 = s.At, Toss = toss }, nil
			s:Sound("ChestBait", to, { Speed = 1.15 })
			s:Later(toss, function()
				if not s.Maw then return end
				s:Sound("ChestBait", to, { Speed = 1.5, Volume = 0.7 })
				s:Ring(to, s.A.Pilot.Lure.R, 0.45, GOLD, 0.8)
				s:Spark(to + V3(0, 1.5, 0), 5, GOLD, 1.2)
			end)
			return
		end
	end
end

-- the first one is in it: the tongue ripples
function ChestMaw.Lick(s)
	s.Maw.LickAt = s.At
	s:Sound("ChestMunch", s.Maw.At, { Speed = 1.35, Volume = 0.7 })
end

-- it can hardly wait: lid and tongue tremble till it shuts (false: the first one climbed out again)
function ChestMaw.Ripe(s, on)
	local M = s.Maw
	M.Ripe = on and s.At or nil
	s:Sound(on and "ChestMunch" or "ChestSpit", M.At, { Speed = on and 1.6 or 0.6 })
	if on then s:Burst(up(s, M, 0, 0.3, -0.9), { WHITE, hex("56b8ec") }, 6, { Speed = 8, Size = 0.4 }) end -- (its mouth waters)
end

function ChestMaw.Bite(s)
	local M = s.Maw
	M.ShutAt, M.Ripe = s.At, nil
	s:Later(SHUT * 0.8, function()
		if s.Maw ~= M then return end
		local at, wide = M.At, s.A.Bite
		s:Sound("ChestSnap", at)
		s:Ring(at, wide * 1.6, 0.35, DUST, 2.2)
		s:Burst(up(s, M, 0, 0.25, -0.9), { GOLD, GOLD2, EARTH[1], WHITE }, 22, { Speed = 24, Size = 0.8, Ground = at.Y })
		for i = 1, 6 do s:Dust(at + V3(math.cos(i * 1.047), 0.05, sin(i * 1.047)) * wide, 2, DUST, 2.4) end
		for _, c in ipairs(M.Coins) do if c.Out then c.Back = s.At + s.A.Pilot.Chew - 0.45 end end
	end)
end

-- (what it has in it is out of sight till it opens again)
function ChestMaw.Snap(s, list, lands, seconds)
	local M, n = s.Maw, #list
	for i, m in ipairs(list) do
		local land, late, turn = lands[i], (n - i) * 0.05, i * 2.1
		s:Carry(m, seconds, function(_, t, h)
			local left = seconds - t - late
			if left > SPIT then return nil end
			local f = math.clamp(1 - left / SPIT, 0, 1)
			local from, to = up(s, M, 0, 0.3, -0.6), land + V3(0, 0.6 * h.Size, 0)
			local p = from:Lerp(to, f) + V3(0, (5 + 0.2 * (to - from).Magnitude) * 4 * f * (1 - f), 0)
			return CF(p) * ANG(f * 11 + turn, turn, 0) * ANG(rad(-90) * f, 0, 0)
		end)
		s:Later(math.max(seconds - late - SPIT, 0), function()
			s:Sound("ChestSpit", M.At, { Speed = 0.9 + i * 0.05 })
			s:Burst(up(s, M, 0, 0.3, -0.7), { WHITE, hex("56b8ec") }, 2, { Speed = 9, Size = 0.4 })
		end)
		s:Later(seconds - late, function() s:Dust(land, 2, DUST, 1.2) end)
	end
end

---------------------------------------------------------------- every frame
-- 0 = shut, 1 = wide open
function ChestMaw.Gape(s, now): number
	local M = s.Maw
	if not M then return 1 end
	local t, chew = now - M.ShutAt, s.A.Pilot.Chew
	if t < SHUT then return 1 - (t / SHUT) ^ 2 end
	if t < chew - OPEN then return 0 end
	return math.min((t - chew + OPEN) / OPEN, 1)
end

function ChestMaw.Step(s, dt, now)
	local M = s.Maw
	if not M then return end
	local R = s.A.Bite
	local k = math.clamp((now - M.T0) / s.A.Pilot.Rise, 0, 1)
	k = 1 - (1 - k) ^ 3
	if M.Down then
		k = 1 - ((now - M.Down) / SINK) ^ 2
		if k <= 0 then free(s) return end
	end
	local gape, t = ChestMaw.Gape(s, now), now - M.ShutAt
	local chewing = gape == 0
	local lid, tilt, hop = WIDE * gape * k + 1.5 * sin(now * 1.7) * gape, 0, 0
	if M.Ripe then
		lid -= 7 + 2.2 * sin(now * 38)
		tilt = rad(0.8) * sin(now * 31)
	end
	if chewing then
		local c = t * 13
		lid = 15 * math.abs(sin(c))
		tilt, hop = rad(2.5) * sin(c), 0.025 * math.abs(sin(c))
		local bite = math.floor(c / math.pi)
		if bite ~= M.Chewed and bite > 0 then
			M.Chewed = bite
			s:Sound("ChestMunch", M.At)
			s:Dust(up(s, M, bite % 2 == 0 and 0.6 or -0.6, 0.2, -0.95), 2, DUST, 1.6)
		end
	else M.Chewed = 0 end
	M.A.CF = CF(M.At + V3(0, (0.34 * (k - 1) + hop) * R, 0)) * M.Turn * ANG(0, 0, tilt)
	M.A.Size = R
	-- (it swings right through its pilot's eyes: away with it for that moment, the teeth before your eyes do the biting)
	M.A.Groups.Up.CF = s.Mine and lid > 20 and lid < WIDE - 2.5 and CF(0, -400, 0) or ANG(rad(lid), 0, 0)
	-- the tongue waits outside; it is pulled in for the bite
	local l = math.min((now - (M.LickAt or -9)) / 0.4, 1)
	local lick = sin(l * math.pi) + (M.Ripe and 0.25 * sin(now * 33) or 0)
	M.A.Groups.Tongue.CF = CF(0, 0, 0.75 * (1 - gape) * R) * ANG(rad(1.2) * sin(now * 2.3) + rad(9) * lick, rad(2.5) * sin(now * 1.6), 0)
	-- a tooth shines for so many in it
	local lit = math.clamp(math.floor(M.In + 1e-6), 0, TEETH)
	if lit ~= M.Lit then
		for i = 1, TEETH do if (i <= lit) ~= (i <= M.Lit) or M.Lit < 0 then s:Colour("T" .. i, i <= lit and hex("ffd83a") or WHITE, M.A, i <= lit and NEON or SMOOTH) end end
		M.Lit = lit
	end
	-- the coins: on its rim, in the air, in the lane turning round and round, and back
	for i, c in ipairs(M.Coins) do
		local home = up(s, M, 0.6 + 0.2 * (i - 2), 0.42 + 0.012 * sin(now * 2.6 + i), -0.72)
		local at, size, o = home, 0.21 * R * k, c.Out
		if o then
			local f = (now - o.T0) / o.Toss
			local lies = o.To + V3(0, 1.9 + 0.25 * sin(now * 3.1 + i), 0)
			if f < 1 then
				at = o.From:Lerp(lies, f) + V3(0, (4 + 0.12 * (o.To - o.From).Magnitude) * 4 * f * (1 - f), 0)
			else at = lies end
			size = (0.21 + 0.12 * math.clamp(f, 0, 1)) * R
			local back = c.Back or o.T0 + o.Toss + s.A.Pilot.Lies
			if now >= back then
				local b = math.min((now - back) / 0.35, 1)
				at = lies:Lerp(home, b) + V3(0, 7 * 4 * b * (1 - b), 0)
				size = (0.33 - 0.12 * b) * R
				if b >= 1 then c.Out, c.Back = nil, nil end
			end
		end
		-- (its own coins are under the lid while it is shut)
		c.At = at
		c.A.Size = (o or gape > 0.5) and size or 0
		c.A.CF = CF(at) * ANG(0, now * (o and 5 or 1.8) + c.Spin * 0.7, 0)
	end
end

function ChestMaw.Cleanup(s)
	if s.Maw then free(s) end
end

return ChestMaw
