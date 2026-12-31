-- The Party Cake: wobbles like jelly, its candles flickering. Then they take off, one after the other, each with a note of the birthday
-- tune: up in a curl with sparks behind it, over the top and down on a monster, where it bursts in its own colour. New candles pop up
-- out of the icing. With every wave it gets one more, with a shower of confetti: the tune gets longer.
-- From the act (Services.Acts.PartyCake): Fire(number of the first candle, who each one is after (monster or false), where that is, seconds
--   till that first one goes, seconds between two, seconds in the air, how wide a bang is). State Candles = how many it has (1 to 20).
--   Piloted: Hats(number of the first one, who gets one each) party hats on their heads (TurretFx.PartyHats), Hats() = they fall off; Party(as Fire)
--   the rockets for them.
local PartyHats = require(script.Parent.Parent.TurretFx.PartyHats)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local WAX = { hex("e8413f"), hex("3f8fe8"), hex("8a55d6"), hex("ff8a2b"), hex("3fb85a") } -- as in the model
local PALE = { hex("ff9f8c"), hex("9fd0ff"), hex("cfa8ff"), hex("ffd257"), hex("a6ec9a") }
local CREAM, GOLD, FLAME, PINK, TURQ = hex("fff6e6"), hex("ffd257"), hex("ffb52e"), hex("ff86b0"), hex("4fc9c4")
local NEON = Enum.Material.Neon
local MOST = 20
local G, A, B, C, D, E, F, G2 = 0.75, 0.842, 0.944, 1, 1.122, 1.26, 1.335, 1.5 -- the notes, as speeds of the sound
local TUNE = { G, G, A, G, C, B, G, G, A, G, D, C, G, G, G2, E, C, B, A, F }
local BACK = 0.75 -- seconds after a candle has gone until there is a new one

local Show = { On = {}, OnSet = {}, Props = {} }
PartyHats.Props(Show.Props)

for i = 1, 5 do -- a candle with fins, 2 long, its nose up
	Show.Props["Rocket" .. i] = function(k)
		k:Box(nil, "Wax", 0, 0, 0, 0.62, 1.7, 0.62, WAX[i])
		k:Box(nil, "Stripe", 0, 0.3, 0, 0.7, 0.34, 0.7, CREAM)
		k:Box(nil, "Nose", 0, 0.98, 0, 0.5, 0.5, 0.5, GOLD, { rx = 45, rz = 35 })
		k:Box(nil, "Fins", 0, -0.62, 0, 1.5, 0.55, 0.14, CREAM)
		k:Box(nil, "Fins", 0, -0.62, 0, 0.14, 0.55, 1.5, CREAM)
		k:Box(nil, "Fire", 0, -1.15, 0, 0.5, 0.7, 0.5, FLAME, { mat = NEON, ry = 45 })
	end
	-- the flash of its bang: a star with spikes all round, 1 in radius
	Show.Props["Star" .. i] = function(k)
		k:Box(nil, "Ray", 0, 0, 0, 0.17, 2, 0.17, PALE[i], { mat = NEON })
		for n = 0, 4 do -- (twelve spikes, evenly all round)
			local a = n * 1.2566
			k:Box(nil, "Ray", 0, 0, 0, 0.2, 2, 0.2, n % 2 == 0 and WAX[i] or PALE[i],
				{ mat = NEON, rx = math.deg(math.atan2(2 * math.cos(a), 1)), rz = -math.deg(math.asin(0.894 * sin(a))) })
		end
		k:Box(nil, "Core", 0, 0, 0, 0.42, 0.42, 0.42, CREAM, { mat = NEON, rx = 45, rz = 35 })
	end
end

function Show.Setup(s)
	s.Rockets, s.Flashes, s.GoneTill, s.Bob, s.BobV = {}, {}, {}, 0, 0
	s.N = s.State.Candles or 1
end

-- one candle more: it pops up, and there is confetti
function Show.OnSet.Candles(s, n)
	n = tonumber(n) or 1
	local before = s.N
	s.N = n
	if n <= before then return end
	for i = before + 1, n do s.GoneTill[i] = s.At + 0.15 end
	s:Sound("CakeCandle")
	s.BobV -= 5
	local top = s:Point("Top", 0, 6.4, 0)
	s:Burst(top, { PINK, TURQ, GOLD, WAX[1], WAX[2], CREAM }, 24, { Speed = 17, Up = 2.2, Size = 0.4, Life = 1.3 })
end

local function whereIs(r)
	local m = r.M
	local b = m and m.Parent and m.PrimaryPart
	if b then r.To = V3(b.Position.X, r.High and b.Position.Y or r.To.Y, b.Position.Z) end
	return r.To
end

local function fire(s, party, first, mobs, points, wait, gap, fly, wide)
	for i, p in ipairs(points) do
		local no = first + i - 1
		local colour = (no - 1) % 5 + 1
		s:Later(wait + (i - 1) * gap, function()
			local g = s.Groups["C" .. no]
			local from = g and g.World and g.World.Position or s:Point("Top", 0, 6, 0)
			s.GoneTill[no] = s.At + BACK
			s.BobV -= 3.4
			s:Sound("CakeNote", nil, { Speed = TUNE[no] or 1 })
			if i == 1 then s:Sound("CakeWhoosh") end
			s:Spark(from, 3, FLAME, 0.9)
			s:Dust(from, 1, CREAM, 0.9)
			local floor = s:Ground(p.X, p.Z)
			local out = V3(from.X - s.Hitbox.Position.X, 0, from.Z - s.Hitbox.Position.Z)
			local a = s:Actor("Rocket" .. colour, 0)
			table.insert(s.Rockets, { A = a or nil, M = mobs and mobs[i] or nil, To = p, High = p.Y - floor.Y > 4, From = from, T0 = s.At, T1 = s.At + fly,
				Party = party, No = no, Out = out * 2.4, Up = 13 + 5 * (no * 0.618 % 1), Spin = no * 2.4, C = colour, R = wide,
				Size = (0.72 + 0.075 * math.max(wide - 5.5, 0)) * s.Scale, Next = 0 })
		end)
	end
end

-- piloted: a hat each, with a note of the tune
function Show.On.Hats(s, first, mobs)
	if not first then PartyHats.Off(s) return end
	for i, m in ipairs(mobs) do
		if m then
			local no = first + i - 1
			PartyHats.Give(s, no, m, s:Point("Top", 0, 6.4, 0))
			s:Sound("CakeNote", nil, { Speed = TUNE[(no - 1) % MOST + 1] })
		end
	end
end
function Show.On.Fire(s, ...) fire(s, false, ...) end
function Show.On.Party(s, ...) fire(s, true, ...) end

local function burst(s, r)
	local p = r.To + V3(0, 1.2, 0)
	local big = math.clamp((r.R - 5.5) / 3, 0, 1)
	s:Sound("CakeBang", p, { Speed = 1.15 - 0.35 * big })
	s:Burst(p, { WAX[r.C], PALE[r.C] }, 9 + math.floor(12 * big), { Speed = 19 + 6 * big, Size = 0.6 + 0.2 * big, Up = 0.9, Life = 0.6 })
	local a = s:Actor("Star" .. r.C, 0)
	if a then table.insert(s.Flashes, { A = a, At = p + V3(0, 1.8, 0), T0 = r.T1, R = r.R * 0.7, Turn = r.Spin }) end
	s:Spark(p, 4 + math.floor(4 * big), PALE[r.C], 1.5)
	s:Ring(r.High and p or s:Ground(p.X, p.Z), r.R, 0.3, WAX[r.C], 1 + 0.5 * big)
	if r.Party then
		PartyHats.Off(s, r.M)
		if s.OnBang then s.OnBang(r.No) end -- (the pilot's own camera)
	end
end

local function bend(a, b, c, d, k) -- (a curve through the air)
	local q = 1 - k
	return a * (q * q * q) + b * (3 * q * q * k) + c * (3 * q * k * k) + d * (k * k * k)
end

function Show.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	-- jelly: every rocket gives it a push, the tiers follow one another
	s.BobV += (-s.Bob * 240 - s.BobV * 9) * dt
	s.Bob = math.clamp(s.Bob + s.BobV * dt, -0.35, 0.35)
	local lean = rad(1.6) * sin(now * 2.1)
	for i, name in ipairs({ "Cake", "Mid", "Top" }) do
		local b = s.Bob * (0.6 + 0.25 * i)
		g[name].Long = 1 + b * 0.5 + 0.012 * sin(now * 3 - i)
		g[name].CF = ANG(lean * sin(now * 1.3 - i * 0.6), 0, rad(1.6) * i * 0.6 * sin(now * 2.1 - i * 0.7) + rad(6) * s.Bob * (i - 1))
	end
	-- its candles: those it has, those that have just gone, new ones that pop up
	for i = 1, MOST do
		local c = g["C" .. i]
		local size = 0
		if i <= math.max(s.N, s.Extra or 0) then
			local back = now - (s.GoneTill[i] or -9)
			if back >= 0 then
				local k = math.min(back / 0.3, 1)
				size = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
			end
		end
		c.Size = size
		c.CF = ANG(rad(5) * sin(now * 3.3 + i), 0, rad(5) * sin(now * 2.7 + i * 1.7))
	end
	PartyHats.Step(s, dt, now)
	-- the flashes of their bangs
	for i = #s.Flashes, 1, -1 do
		local f = s.Flashes[i]
		local k = (now - f.T0) / 0.3
		if k >= 1 then
			s:Free(f.A)
			table.remove(s.Flashes, i)
		else
			f.A.CF = CF(f.At) * ANG(f.Turn, f.Turn * 2 + k * 0.8, 0)
			f.A.Size = f.R * (k < 0.35 and 0.35 + 0.65 * k / 0.35 or 1 - ((k - 0.35) / 0.65) ^ 2)
		end
	end
	-- the rockets
	for i = #s.Rockets, 1, -1 do
		local r = s.Rockets[i]
		local k = (now - r.T0) / (r.T1 - r.T0)
		local to = whereIs(r)
		if k >= 1 then
			if r.A then s:Free(r.A) end
			table.remove(s.Rockets, i)
			if now - r.T1 < 0.4 then burst(s, r) end
		else
			k = math.max(k, 0)
			local far = (to - r.From).Magnitude
			local b, c = r.From + r.Out + V3(0, r.Up + 0.1 * far, 0), to + V3(0, r.Up * 1.5 + 0.12 * far, 0) - (to - r.From) * 0.15
			local function at(q)
				local curl = 1.5 * sin(q * math.pi) * (1 - 0.6 * q)
				return bend(r.From, b, c, to, q) + V3(math.cos(q * 11 + r.Spin), 0, sin(q * 11 + r.Spin)) * curl
			end
			local e = k ^ 1.12
			local pos = at(e)
			if r.A then
				local way = at(math.min(e + 0.02, 1)) - pos
				if way.Magnitude > 1e-3 then r.Way = way.Unit end
				local dir = r.Way or Vector3.yAxis
				local side = math.abs(dir.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
				-- (its nose is +Y: from looking along the way, a quarter turn)
				r.A.CF = CFrame.lookAt(pos, pos + dir, side) * ANG(rad(-90), 0, 0) * ANG(0, now * 9, 0)
				r.A.Size = r.Size * math.min(0.5 + k * 5, 1)
			end
			if now >= r.Next then
				r.Next = now + 0.055
				s:Spark(pos, 1, PALE[r.C], 1.1)
				if s.N <= 8 or i % 2 == 0 then s:Cube(pos, 0.42, k < 0.5 and FLAME or WAX[r.C], 0.3, { Glow = k < 0.5 }) end
			end
		end
	end
end

function Show.Cleanup(s)
	for _, r in ipairs(s.Rockets) do if r.A then s:Free(r.A) end end
	for _, f in ipairs(s.Flashes) do s:Free(f.A) end
	table.clear(s.Rockets)
	table.clear(s.Flashes)
	PartyHats.Cleanup(s)
end

return Show
