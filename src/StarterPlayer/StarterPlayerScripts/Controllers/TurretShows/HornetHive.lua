-- Hornet Hive: fat striped hornets circle the nest. On the attack they shoot off in a stream, each at its own monster, jab it
-- with a pop and swing back home. Every kill pops one more out of the hole: the nest swells and shakes.
-- From the act (Services.Acts.HornetHive): Sting(monsters, one for each hornet, seconds till the first sting; then one every
--   Act.Apart). State: Swarm = hornets now.
-- With a pilot they fly in a string behind the first one (s.Lead: your own pointer, or what Track(where) says) and jab whoever they brush
--   (Show.Jab, from your own screen; for others Jab(monsters)).
local Heads = require(script.Parent.Parent.TurretFx.Heads)
local YELLOW, BLACK, WING = Color3.fromHex("ffc21f"), Color3.fromHex("2b2320"), Color3.fromHex("eaf6ff")
local POP = { Color3.fromHex("ffd84a"), Color3.fromHex("ffffff"), Color3.fromHex("ff8a2b") }
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local SIZE = 1.25 -- of a hornet
local HOME = 0.7  -- seconds it swings back in

local Show = { On = {}, OnSet = {}, Props = {} }

function Show.Props.Hornet(k)
	k:Box(nil, "HornetChest", 0, 0, -0.2, 0.6, 0.6, 0.6, YELLOW)
	k:Box(nil, "HornetHead", 0, 0.06, -0.72, 0.62, 0.56, 0.5, BLACK)
	k:Mirror(function(s)
		k:Box(nil, "HornetEye", s * 0.2, 0.14, -0.99, 0.24, 0.22, 0.06, Color3.fromHex("ff4a2e"), { rz = s * 20 })
		local w = k:Group(s > 0 and "WingR" or "WingL", nil, s * 0.2, 0.3, -0.15)
		k:Box(w, "HornetWing", s * 0.72, 0.36, 0, 1.05, 0.07, 0.56, WING, { ry = s * -16, transp = 0.25 })
	end)
	k:Group("Tail", nil, 0, 0, 0.1)
	k:Box("Tail", "HornetTail", 0, -0.05, 0.4, 0.74, 0.7, 0.36, YELLOW)
	k:Box("Tail", "HornetBand", 0, -0.05, 0.68, 0.78, 0.74, 0.24, BLACK)
	k:Box("Tail", "HornetTail", 0, -0.08, 0.92, 0.62, 0.58, 0.28, YELLOW)
	k:Box("Tail", "HornetBand", 0, -0.1, 1.14, 0.42, 0.4, 0.2, BLACK)
	k:Box("Tail", "HornetSting", 0, -0.12, 1.4, 0.14, 0.14, 0.4, k.C.Steel)
end

-- the bump on the head of somebody they stung (with a pilot: it stays till they can sting there again)
function Show.Props.Welt(k)
	k:Box(nil, "Welt", 0, 0.2, 0, 0.8, 0.5, 0.8, Color3.fromHex("ff5a4a"))
	k:Box(nil, "Welt", 0, 0.55, 0, 0.46, 0.36, 0.46, Color3.fromHex("ff9d8c"))
end

-- where hornet i circles when it is home
local function round(s, i, now)
	local hole = s:Point("Nest", 0, 4, -0.35)
	local a = now * (2.1 + i % 3 * 0.35) * (i % 2 == 0 and 1 or -1) + i * 2.4
	local r = (2.7 + i % 4 * 0.55) * s.Scale
	return hole + V3(cos(a) * r, (sin(now * 2.7 + i * 1.7) * 0.9 + (i % 3 - 1) * 1.1) * s.Scale, sin(a) * r)
end

-- where it stings: the monster's face, on the side the hornet comes from
local function middle(b, last)
	local m = b.Prey
	local p = m and m.Parent and m.PrimaryPart
	if not p then return last end
	local at = p.Position + V3(0, p.Size.Y * 0.3, 0)
	local d = V3(b.From.X - at.X, 0, b.From.Z - at.Z)
	return d.Magnitude > 0.5 and at + d.Unit * (p.Size.X * 0.5 + 0.6) or at
end

function Show.Setup(s)
	s.Bugs, s.Welts = {}, {}
	s.Fat = 0
end

local function born(s, i)
	local a = s:Actor("Hornet", SIZE)
	if not a then return nil end
	local b = { A = a, I = i, At = s:Point("Nest", 0, 3.42, -2.1), Look = V3(0, 0, -1), Born = s.At }
	s.Bugs[i] = b
	return b
end

function Show.OnSet.Swarm(s, n)
	n = n or s.A.Hornets
	if s.Known and n > s.Known then
		s:Sound("HiveGrow")
		local at = s:Point("Nest", 0, 3.42, -2.1)
		s:Burst(at, POP, 4, { Speed = 7, Size = 0.3 })
		s:Play("Swell", 0.5, function(k) s.Swell = sin(k * math.pi) * 0.13 end, function() s.Swell = 0 end)
	end
	s.Known = n
end

function Show.On.Sting(s, list, fly)
	s:Sound("HiveBuzz")
	s:Play("Spit", 0.3, function(k) s.Spit = sin(k * math.pi) end, function() s.Spit = 0 end)
	for i, m in ipairs(list) do
		local b = s.Bugs[i]
		if b then
			b.From, b.Prey, b.T0, b.T1 = b.At, m or nil, s.At + (i - 1) * s.A.Apart * 0.5, s.At + fly + (i - 1) * s.A.Apart
			b.Goal = middle(b, b.At)
			b.Side = V3(sin(i * 2.4), 0.5 + 0.35 * cos(i * 1.7), cos(i * 3.1)) * (2.2 + i % 3)
			b.Stung = false
		end
	end
end

---------------------------------------------------------------- with a pilot
-- the first of them is at `at` (on the ground): the others come after it the way it went
function Show.Lead(s, at, now)
	local L = s.Lead
	if not L then
		L = { Way = {}, Speed = 0 }
		s.Lead = L
	end
	local last = L.Way[#L.Way]
	if last and now > last.T then
		L.Speed += ((at - last.At).Magnitude / (now - last.T) - L.Speed) * math.min((now - last.T) * 8, 1)
	end
	L.At = at
	table.insert(L.Way, { At = at, T = now })
	while #L.Way > 2 and now - L.Way[2].T > 1.2 do table.remove(L.Way, 1) end
	if L.Speed > 14 and now - (L.Hum or 0) > 0.55 then
		L.Hum = now
		s:Sound("HiveBuzz", at, { Speed = 0.9 + math.min(L.Speed, 70) * 0.006 })
	end
end

-- where the first of them was at time t
function Show.Ago(L, t)
	local way = L.Way
	for n = #way, 2, -1 do
		local a, b = way[n - 1], way[n]
		if t >= a.T then return a.At:Lerp(b.At, math.clamp((t - a.T) / math.max(b.T - a.T, 1e-3), 0, 1)) end
	end
	return way[1].At
end

-- hornet i in the string; standing still they swarm round it
local function strung(s, L, i, now)
	local at = Show.Ago(L, now - (i - 1) * s.A.Pilot.String)
	local a = now * (5 + i % 3 * 1.1) * (i % 2 == 0 and 1 or -1) + i * 2.4
	local r = (0.5 + 1.9 * math.max(1 - L.Speed / 30, 0)) * (0.7 + i % 3 * 0.3)
	return at + V3(cos(a) * r, s.A.Pilot.Up + sin(now * 6 + i * 1.7) * (0.4 + 0.3 * r), sin(a) * r)
end

local WELTS = 16 -- bumps at once, less for every hornet (what moves in a frame stays about the same)

-- one of them is stung: the next hornet jabs at it out of the string
function Show.Jab(s, m)
	local n = #s.Bugs
	if n == 0 then return end
	s.Jabs = (s.Jabs or 0) % n + 1
	local b = s.Bugs[s.Jabs]
	b.From, b.Prey = b.At, m
	b.Dart, b.Goal = s.At, middle(b, b.At)
	s:Burst(b.Goal, POP, 2, { Speed = 8, Size = 0.34, Life = 0.35 })
	s:Spark(b.Goal, 3, POP[1], 0.9)
	s:Sound("HiveSting", b.Goal, { Speed = 0.94 + 0.12 * math.random() })
	if #s.Welts < (WELTS - n * 0.7) * (s.Low and 0.5 or 1) then
		local a = s:Actor("Welt", 0.2)
		if a then table.insert(s.Welts, { A = a, M = m, From = s.At, Till = s.At + (m:GetAttribute("IsBoss") and s.A.Pilot.AgainBoss or s.A.Pilot.Again) }) end
	end
end

local function welts(s, now)
	for i = #s.Welts, 1, -1 do
		local w = s.Welts[i]
		if not w.M.Parent or now >= w.Till or not s.Lead then
			s:Free(w.A)
			table.remove(s.Welts, i)
		else
			local k, left = (now - w.From) / 0.22, (w.Till - now) / 0.2
			local head, off, wide = Heads.Of(w.M)
			local pop = k < 1 and k * (1 + 0.9 * sin(k * math.pi)) or 1 + 0.08 * sin(now * 16)
			w.A.CF = head.CFrame * off * ANG(0, 0, 0.18)
			w.A.Size = math.clamp(wide * 0.5, 0.7, 2.6) * math.max(pop * math.min(left, 1), 0.05)
		end
	end
end

function Show.On.Track(s, at)
	s.Told = { At = at, Till = s.At + 4 }
end

function Show.On.Jab(s, list)
	for i, m in ipairs(list) do
		if m and i <= 4 then Show.Jab(s, m) end
	end
end

local DART = 0.24 -- seconds a jab out of the string takes
local STREAK = 4 -- pieces of the streak behind them

function Show.Step(s, dt, now)
	local g = s.Groups
	-- (somebody else's: after what the server says)
	local told = s.Told
	if told and not s.Mine then
		if now > told.Till or not s.Model:GetAttribute("Piloting") then
			s.Told, s.Lead = nil, nil
		else
			local from = s.Lead and s.Lead.At or told.At
			Show.Lead(s, from:Lerp(told.At, 1 - math.exp(-10 * dt)), now)
		end
	end
	local lead = s.Lead
	-- (a yellow streak where they went)
	for i = 1, STREAK do
		local a = lead and lead.Speed > 8 and Show.Ago(lead, now - (i - 1) * 0.07)
		local b = a and Show.Ago(lead, now - i * 0.07)
		if b and (b - a).Magnitude > 0.2 then
			local up = V3(0, s.A.Pilot.Up, 0)
			s:Beam("Streak" .. i, a + up, b + up, 1.3 * (1 - (i - 1) / STREAK), 1.3 * (1 - i / STREAK), POP[1], 0.05 + 0.13 * i)
		else
			s:Beam("Streak" .. i)
		end
	end
	welts(s, now)
	s.Large = (s.Large or 1) + ((lead and s.A.Pilot.Big or 1) - (s.Large or 1)) * math.min(dt * 5, 1)
	local n = s.Known or s.A.Hornets
	if s.Low then n = math.min(n, 6) end
	for i = #s.Bugs, n + 1, -1 do -- (a new wave: the others go in to sleep)
		s:Free(s.Bugs[i].A)
		s.Bugs[i] = nil
	end
	for i = 1, n do
		local b = s.Bugs[i] or born(s, i)
		if not b then break end
		local at, look = nil, nil
		if b.T1 and now < b.T1 + HOME then
			if now < b.T1 then -- out: swings wide, then straight in
				b.Goal = middle(b, b.Goal)
				local k = math.clamp((now - b.T0) / (b.T1 - b.T0), 0, 1)
				local e = k * k * (3 - 2 * k)
				at = b.From:Lerp(b.Goal, e) + b.Side * sin(k * math.pi) * (1 - 0.4 * k)
				look = b.Goal - b.At
			else
				if not b.Stung then
					b.Stung, b.Back = true, b.Goal
					s:Burst(b.Goal, POP, 1, { Speed = 7, Size = 0.32, Life = 0.35 })
					s:Spark(b.Goal, 3, POP[1], 0.8)
					s:Sound("HiveSting", b.Goal)
				end
				local k = (now - b.T1) / HOME
				local e = k < 0.18 and 0 or ((k - 0.18) / 0.82) ^ 1.4
				local up = V3(0, 3.2 * sin(math.min(k * 1.3, 1) * math.pi) * s.Scale, 0)
				at = b.Back:Lerp(round(s, i, now), e) + up
				look = k < 0.18 and b.Look or at - b.At
			end
		elseif lead then
			b.T1 = nil
			local want = strung(s, lead, i, now)
			at = b.At:Lerp(want, 1 - math.exp(-16 * dt))
			look = at - b.At
			if b.Dart then
				local k = (now - b.Dart) / DART
				if k >= 1 then b.Dart = nil else
					b.Goal = middle(b, b.Goal)
					at = want:Lerp(b.Goal, sin(k * math.pi) ^ 0.6)
					look = b.Goal - b.At
				end
			end
		else
			b.T1, b.Dart = nil, nil
			local home = round(s, i, now)
			-- (comes out of the hole, and never jumps)
			at = b.At:Lerp(home, 1 - math.exp(-7 * dt))
			look = at - b.At
		end
		if look.Magnitude > 0.02 then
			local flat = V3(look.X, look.Y * 0.5, look.Z)
			if flat.Magnitude > 0.02 then b.Look = b.Look:Lerp(flat.Unit, 1 - math.exp(-14 * dt)) end
		end
		if b.Look.Magnitude < 0.05 then b.Look = V3(0, 0, -1) end
		b.At = at
		-- the jab: tail first, right when it stings
		local hit = b.T1 or b.Dart and b.Dart + DART / 2
		local jab = hit and math.max(1 - math.abs(now - hit) / 0.13, 0) or 0
		local a = b.A
		a.CF = CFrame.lookAt(at, at + b.Look) * ANG(rad(-75) * jab, 0, rad(10) * sin(now * 5 + i))
		a.Size = SIZE * s.Large * s.Scale * math.clamp((now - b.Born) / 0.25, 0.2, 1)
		local flap = rad(34) * sin(now * 70 + i)
		a.Groups.WingL.CF, a.Groups.WingR.CF = ANG(0, 0, -flap - 0.25), ANG(0, 0, flap + 0.25)
		a.Groups.Tail.CF = ANG(rad(24 + 8 * sin(now * 9 + i)) * (1 - jab) + rad(60) * jab, 0, 0)
	end
	-- the nest swings, hums, and is fatter the more of them live in it
	local spit, k = s.Spit or 0, (n - s.A.Hornets) / math.max(s.A.Most - s.A.Hornets, 1)
	s.Fat += (k - s.Fat) * math.min(dt * 5, 1)
	local hum = rad(0.9 + 1.2 * s.Fat)
	g.Nest.CF = ANG(rad(3) * sin(now * 1.6) + rad(11) * spit + hum * sin(now * 43), 0, rad(3.5) * sin(now * 1.3) + hum * sin(now * 37))
	g.Nest.Size = 0.94 + 0.16 * s.Fat + (s.Swell or 0) + 0.012 * sin(now * 6)
	g.Boot.CF = ANG(0, 0, rad(7) * sin(now * 3.1) + rad(16) * spit)
	g.Leaf.CF = ANG(rad(6) * sin(now * 1.9), 0, rad(5) * sin(now * 2.3))
end

return Show
