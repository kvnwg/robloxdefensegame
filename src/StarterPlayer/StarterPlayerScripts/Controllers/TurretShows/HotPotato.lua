-- The Hot Potato: the big one throws the little one from mitt to mitt (hot, hot, hot), then flings it at the monsters. They throw it on
-- to each other: every time it is fatter, redder and ticks faster, and the round of light under it shows how far the bang will reach.
-- Then it goes off in a shower of mash and chips.
-- From the act (Services.Acts.HotPotato): Toss(number, monster, where, seconds till it leaves the mitt, seconds in the air);
--   Pass(number, monster, where, seconds in the air, throws so far); Bang(number, where, studs, throws).
-- Piloted: Lob for Toss (the bang then reaches as far as Act.Pilot says). Whoever had it goes on smoking.
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local SKIN, SKIN2, CRACK, FIRE, SPARK = hex("f08a3c"), hex("e07a30"), hex("ffd23a"), hex("ff6a2b"), hex("ffe066")
local RED, RED2 = hex("ff4a26"), hex("e2331c")
local MASH, CHIPS, STEAM = hex("ffeeb4"), hex("ffc93a"), hex("fbf3e2")
local SOOT = hex("4a4650")
local WHITE, INK = hex("fbf6ea"), hex("2b2a33")
local NEON = Enum.Material.Neon
local BEAT = 0.42 -- seconds from one mitt to the other
local SMOKERS = 5 -- so many of those who had it smoke

local Show = { On = {}, Props = {} }

-- lumpy, with a face that would rather be somewhere else (front -Z)
local function spud(k, a, b, crack)
	k:Box(nil, "Spud", 0, 0, 0, 1.7, 1.75, 1.4, a)
	k:Box(nil, "Spud", 0.1, -0.12, 0, 2.3, 1.2, 1.2, b)
	k:Box(nil, "Spud", -0.1, 0.1, 0, 1.15, 2.2, 1.1, b)
	k:Box(nil, "Spud", 0, 0, 0, 1.3, 1.35, 1.7, a)
	k:Box(nil, "Crack", 0.9, 0.05, 0, 0.18, 1.32, 1.3, crack, { mat = NEON, rz = -16 })
	k:Mirror(function(s)
		k:Box(nil, "Eye", s * 0.34, 0.25, -0.86, 0.52, 0.56, 0.1, WHITE)
		k:Box(nil, "Pupil", s * 0.28, 0.18, -0.92, 0.22, 0.26, 0.08, INK)
	end)
	k:Box(nil, "Mouth", 0, -0.35, -0.87, 0.7, 0.24, 0.08, INK)
	k:Box(nil, "Fuse", 0, 1.3, 0, 0.16, 0.6, 0.16, MASH, { rz = -14 })
	k:Box(nil, "Spark", 0.1, 1.68, 0, 0.44, 0.44, 0.44, CRACK, { mat = NEON, ry = 45, rz = 30 })
end
function Show.Props.Spud(k) spud(k, SKIN, SKIN2, CRACK) end
function Show.Props.Red(k) spud(k, RED, RED2, CRACK) end

function Show.Setup(s) s.Spuds = {} end

-- over the head of whoever has it
local function over(p, last)
	local m = p.M
	local b = m and m.Parent and m.PrimaryPart
	if not b then return p.At and p.At + V3(0, 1.2, 0) or last end
	return b.Position + V3(0, b.Size.Y * 0.5 + 1.3, 0)
end

-- how far the bang reaches after n throws
local function wide(s, p): number
	local P = s.A.Pilot
	if p.Piloted then return P.Bang[1] + (P.Bang[2] - P.Bang[1]) * math.min(p.N / P.Throws, 1) end
	return s.A.Bang + s.A.Wider * p.N
end

local function drop(s, no)
	local p = s.Spuds[no]
	if not p then return end
	s:Free(p.A)
	s:Spot("Bang" .. no % 4)
	s.Spuds[no] = nil
end

function Show.On.Toss(s, no, m, at, wait, fly, piloted)
	drop(s, no)
	local g = s.Groups
	s:Play("Swing", wait + 0.3, function(k)
		local w = wait / (wait + 0.3)
		local e = k < w and k / w or -1.5 * (1 - (k - w) / (1 - w)) ^ 1.5
		g.ArmR.CF = ANG(rad(48) * e, 0, 0) -- back, then flung forward
		g.ArmL.CF = ANG(rad(-14) * math.max(e, 0), rad(-20) * math.abs(e), 0)
		g.Body.CF = ANG(rad(9) * e, 0, 0)
		if k < w then
			g.Spud.CF = CF(0, 1.3 * e * s.Scale, 0.9 * e * s.Scale)
		else
			g.Spud.Size = 0
		end
	end, function() s.Empty = s.At + 0.25 end)
	s:Later(wait, function()
		local a = s:Actor("Spud", 0)
		if not a then return end
		local from = s:Point("Head", 1.5, 4.2, -2.4)
		s:Sound("PotatoToss", from)
		s:Spark(from, 4, SPARK, 1)
		s.Spuds[no] = { A = a, M = m or nil, At = at, From = from, T0 = s.At, T1 = s.At + fly, High = 6, N = 0, Pos = from, Fat = 0.7, Next = 0, Tick = 0, Ends = s.At + fly + 1.5,
			Had = { m or nil }, Sooty = 0, Piloted = piloted }
	end)
end

function Show.On.Lob(s, no, m, at, wait, fly) Show.On.Toss(s, no, m, at, wait, fly, true) end

function Show.On.Pass(s, no, m, at, seconds, n)
	local p = s.Spuds[no]
	if not p then return end
	p.From, p.M, p.At, p.T0, p.T1, p.N = p.Pos, m or nil, at, s.At, s.At + seconds, n
	p.High, p.Ends = 3.4, s.At + seconds + 1.5
	if m then
		table.insert(p.Had, m)
		if #p.Had > SMOKERS then table.remove(p.Had, 1) end
	end
	if n >= 3 and not p.Red then
		local a = s:Actor("Red", 0)
		if a then
			s:Free(p.A)
			p.A, p.Red = a, true
		end
	end
	p.Puff = s.At
	s:Sound("PotatoToss", p.Pos, { Speed = 1.15 + 0.07 * n, Volume = 0.7 })
	s:Burst(p.Pos, { SPARK, FIRE }, 3, { Speed = 8, Size = 0.32, Life = 0.4 })
end

function Show.On.Bang(s, no, at, r, n)
	drop(s, no)
	local floor = s:Ground(at.X, at.Z)
	local k = 0.6 + 0.1 * n
	s:Sound("PotatoBang", at, { Speed = 1.25 - 0.06 * n, Volume = k })
	s:Burst(floor + V3(0, 1.5, 0), { MASH, CHIPS, FIRE }, 9 + 3 * n, { Speed = 14 + 2.6 * n, Size = 0.5 + 0.1 * n, Up = 1.1, Ground = floor.Y })
	s:Dust(floor + V3(0, 1.2, 0), 5 + n, STEAM, 2 + 0.3 * n)
	s:Spark(floor + V3(0, 1.5, 0), 5 + n, SPARK, 1.4)
	s:Ring(floor, r, 0.34, FIRE, 1.1 + 0.16 * n)
	s:Ring(floor, r * 0.65, 0.26, SPARK, 0.8)
end

function Show.Step(s, _, now)
	local g, sc = s.Groups, s.Scale
	-- hot, hot, hot: from mitt to mitt
	if not s.Plays.Swing then
		local beat = now / BEAT
		local k, right = beat % 1, math.floor(beat) % 2 == 0
		local side = right and 1 or -1
		if s.Empty and now < s.Empty then g.Spud.Size = 0 else
			-- (a new one hops up from the coals)
			local new = s.Empty and math.min((now - s.Empty) / 0.3, 1) or 1
			g.Spud.Size = new
			g.Spud.CF = CF(((right and k or 1 - k) - 1) * 3.2 * sc, 1.9 * 4 * k * (1 - k) * sc, 0) * ANG(now * 5, 0, now * 7 * side)
		end
		local from, to = right and "ArmL" or "ArmR", right and "ArmR" or "ArmL"
		g[from].CF = ANG(rad(14) * sin(math.min(k * 3, 1) * math.pi), 0, 0) -- up it goes
		g[to].CF = ANG(rad(-10) * math.max(1 - (1 - k) * 4, 0), 0, 0) -- and down
		g.Body.CF = ANG(0, 0, rad(-4) * side * math.cos(k * math.pi))
		g.Body.Size = 1 + 0.012 * sin(now * 15)
	end
	g.Butter.CF = CF(0.12 * sin(now * 1.9) * sc, 0, 0) * ANG(0, rad(9) * sin(now * 1.4), rad(6) * sin(now * 2.6))
	for no, p in pairs(s.Spuds) do
		if now > p.Ends then drop(s, no) else
			local to = over(p, p.Pos)
			local k = math.clamp((now - p.T0) / (p.T1 - p.T0), 0, 1)
			local pos
			if k < 1 then
				pos = p.From:Lerp(to, k) + V3(0, 4 * p.High * k * (1 - k), 0)
			else -- hops in its hands
				pos = to + V3(0, 0.7 * math.abs(sin((now - p.T1) * 15)), 0)
			end
			p.Pos = pos
			-- fatter with every throw; it swells with every tick, and those come faster and faster
			p.Fat += (0.8 + 0.14 * p.N - p.Fat) * 0.2
			local rate = 3 + 1.5 * p.N
			local beat = now * rate % 1
			local tick = math.floor(now * rate)
			if tick ~= p.Tick then
				p.Tick = tick
				s:Sound("PotatoTick", pos, { Speed = 1 + 0.09 * p.N })
			end
			local a = p.A
			-- (it turns over once on its way, and looks at you from their hands, shaking)
			local back = workspace.CurrentCamera.CFrame.Position - pos
			local face = math.abs(back.X) + math.abs(back.Z) > 0.1 and CF(pos, pos + V3(back.X, 0, back.Z)) or CF(pos)
			a.CF = face * ANG(k < 1 and -2 * math.pi * k or 0, 0, k < 1 and 0 or rad(11) * sin(now * 38))
			a.Size = p.Fat * sc * (1 + 0.16 * (1 - beat) ^ 2)
			local ground = s:Ground(pos.X, pos.Z)
			s:Spot("Bang" .. no % 4, ground, wide(s, p), p.Red and RED or SKIN, 0.86 - 0.03 * p.N)
			if now >= p.Sooty then
				p.Sooty = now + 0.16
				p.Smoke = (p.Smoke or 0) % math.max(#p.Had, 1) + 1
				local m = p.Had[p.Smoke]
				local b = m and m ~= p.M and m.Parent and m.PrimaryPart
				if b then s:Cube(b.Position + V3(0, b.Size.Y * 0.5 + 0.3, 0), 0.75, SOOT, 0.7, { V = V3(0, 5, 0), G = 0 }) end
			end
			if now >= p.Next then
				p.Next = now + 0.07
				s:Cube(pos, 0.42 * p.Fat * sc, p.Red and RED or CRACK, 0.22)
			end
		end
	end
end

function Show.Cleanup(s)
	for no in pairs(s.Spuds) do drop(s, no) end
end

return Show
