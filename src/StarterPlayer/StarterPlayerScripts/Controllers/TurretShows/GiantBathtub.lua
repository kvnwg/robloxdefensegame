-- Giant Bathtub: the duck bobs, the shower drips, bubbles rise and float off to the monsters. Then the tub leans back and tips: the
-- water goes over the edge of the wall and rolls out as a wave with a crest of foam, wider and wider, the duck riding on top and
-- growing as it goes. Where the wave runs out the duck hops on by itself; then, plop, it is back in the tub.
-- Piloted, its pilot rides the wave: the duck is bigger, slides along the crest (s.Slid; their own client sets s.SlideTo), hops ahead of the wave
-- onto their heads (Hop, Stomp) and at the end dives into the crowd (Controllers.TurretPilots.GiantBathtub).
-- From the act (Services.Acts.GiantBathtub): Bubbles, Pop, Tip, Wash, Quack, Squash (listed there).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis

local DEEP, WATER, LIGHT, FOAM = Color3.fromHex("2b8fd6"), Color3.fromHex("49b4ea"), Color3.fromHex("8fdcf7"), Color3.fromHex("ffffff")
local YELLOW, WET = Color3.fromHex("ffd21f"), Color3.fromHex("3f7fb0")
local PIECES = 7           -- the wave is so many pieces side by side (each 4.2 studs wide as built)
local HIGH = 1.35          -- how big a piece is drawn
local DUCK = { 1, 1.75 }   -- how big the duck is on the wave, at the tub and at the end (x its size in the tub)
local RIDDEN = 1.3         -- and with a pilot, so much bigger still
local WETS, DRY = 4, 3     -- wet patches it leaves behind; seconds they stay

local Show = { On = {}, OnSet = {}, Props = {} }

function Show.Props.Bubble(k)
	k:Ball(nil, "Bubble", 0, 0, 0, 2, Color3.fromHex("bfeaff"), { transp = 0.5 })
	k:Ball(nil, "Shine", -0.4, 0.45, -0.5, 0.55, FOAM)
	k:Ball(nil, "Shine", 0.45, -0.35, -0.65, 0.3, Color3.fromHex("ff9fd0"))
end
function Show.Props.Crest(k) -- one piece of the wave, rolling to -Z; y 0 is the ground
	k:Box(nil, "Water", 0, 0.75, 0.9, 4.4, 1.7, 4.6, DEEP)
	k:Box(nil, "Water", 0, 2, 0.2, 4.34, 1.5, 3, WATER, { rx = 12 })
	k:Box(nil, "Water", 0, 3.1, -0.7, 4.38, 1.2, 1.9, LIGHT, { rx = 26 })
	k:Box(nil, "Foam", 0, 3.75, -1.35, 4.44, 0.8, 1.5, FOAM, { rx = 30 })
	k:Box(nil, "Foam", 0.9, 2.9, -2.05, 1.5, 0.8, 0.8, FOAM, { rx = 40 })
	k:Box(nil, "Foam", -0.7, 0.3, -1.9, 2.9, 0.7, 1.2, FOAM)
	k:Box(nil, "Tail", 0, 0.12, 5.6, 4.36, 0.22, 6, LIGHT, { transp = 0.45 })
end
function Show.Props.Splash(k)
	k:Box(nil, "Water", 0, 0, 0, 2, 2, 2, WATER)
	k:Box(nil, "Water", 0.7, 0.7, 0.4, 1.3, 1.3, 1.3, LIGHT)
	k:Box(nil, "Water", -0.8, -0.5, -0.5, 1.2, 1.2, 1.2, FOAM)
end
function Show.Props.Duck(k)
	local D, D2, B = YELLOW, Color3.fromHex("ffc107"), Color3.fromHex("ff7f1f")
	k:Box(nil, "DuckBody", 0, 0.5, 0.05, 1.7, 1.05, 1.9, D)
	k:Box(nil, "DuckTail", 0, 1.15, 0.95, 0.8, 0.5, 0.55, D2, { rx = 24 })
	k:Group("Wings", nil, 0, 0.8, 0)
	k:Mirror(function(s) k:Box("Wings", "DuckWing", s * 0.95, 0.65, 0.15, 0.3, 0.7, 1.1, D2, { rx = 12 }) end)
	k:Box(nil, "DuckHead", 0, 1.6, -0.5, 1.25, 1.15, 1.15, D)
	k:Box(nil, "Beak", 0, 1.4, -1.25, 0.95, 0.24, 0.6, B, { rx = 8 })
	k:Box(nil, "Beak", 0, 1.18, -1.2, 0.72, 0.2, 0.5, k.C.Red)
	k:Mirror(function(s) k:Box(nil, "Eye", s * 0.36, 1.78, -1.08, 0.22, 0.34, 0.08, k.C.Ink) end)
	k:Box(nil, "CapFrill", 0, 2.1, -0.46, 1.6, 0.24, 1.5, FOAM)
	k:Box(nil, "Cap", 0, 2.38, -0.42, 1.36, 0.42, 1.26, Color3.fromHex("ff6fae"))
end

---------------------------------------------------------------- bubbles
function Show.On.Bubbles(s, points, fly)
	s:Sound("TubBlow")
	for i, to in ipairs(points) do
		local from = s:Point("Tub", (i - 2) * 1.1, 3.6, -0.6)
		local far = (to - from).Magnitude
		s:Throw("Bubble", { from, to }, { 0, fly * (0.94 + 0.03 * i) }, { 0, 4 + far * 0.12 }, { Radius = 1, Studs = 1.15 + 0.2 * (i % 3), Upright = true })
	end
end
function Show.On.Pop(s, at, n)
	s:Sound("TubPop", at)
	s:Burst(at, { LIGHT, FOAM }, 6, { Speed = 9, Up = 1.6, Size = 0.42, Life = 0.4 })
	s:Spark(at, 5, LIGHT, 1.8)
	s:Ring(s:Ground(at.X, at.Z), s.A.Bubbles.Radius, 0.24, LIGHT, 1.2)
	if n > 0 then s:Dust(at, 2, FOAM, 1.6) end
end

---------------------------------------------------------------- the wave
local function inTub(s, size) -- (a group's size isn't handed on to the one it carries)
	s.Groups.Duck.Size, s.Groups.Face.Size = size, size
end
local function endWave(s)
	for _, a in ipairs(s.Crest) do s:Free(a) end
	table.clear(s.Crest)
	s.Wave = nil
end
local function noDuck(s)
	s:Free(s.Rider)
	s.Rider = nil
end

function Show.Setup(s) s.Crest, s.Ridden, s.Slid = {}, 1, 0 end

-- it leans back and tips over (its pilot's client does that at once; the rest comes with the server's word)
function Show.On.Lean(s, seconds)
	s.Tips = seconds
	s:Sound("TubTip")
	s:Play("Tip", seconds + 1.5, function() end)
end

function Show.On.Tip(s, down, way, roll, ridden)
	endWave(s)
	noDuck(s)
	s.Ridden, s.Slid, s.SlideTo, s.Hopped, s.Jump = ridden and RIDDEN or 1, 0, 0, nil, nil
	local tips = ridden and s.A.Pilot.Tip or s.A.Tip
	local lip = math.min(tips, down) * 0.62 -- (seconds until the first water is over the rim)
	local lean = s.Plays.Tip
	if not (lean and s.At - lean.T0 < 0.6) then Show.On.Lean(s, tips) end
	s:Later(lip, function()
		s.Plays.Plop = nil
		s:Sound("TubPour")
		inTub(s, 0)
		s.Rider = s:Actor("Duck", DUCK[1])
	end)
	local far = ActPath.Length(way)
	s.Wave = { From = s.At + down, Lip = s.At + lip, Way = way, Far = far, Time = roll, Next = 0, Wet = 0 }
	-- the water on its way down
	for i = 1, 12 do
		s:Later(lip + (i - 1) * 0.045, function()
			local side = ((i * 5) % 12 - 5.5) / 5.5
			local from = s:Point("Tub", side * 1.6, 3.1, -1.1)
			local on = ActPath.At(way, 1)
			local dir = select(2, ActPath.At(way, 1))
			local to = on + V3(-dir.Z, 0, dir.X) * side * s.A.Wide[1] * 0.45
			s:Throw("Splash", { from, to }, { 0, math.max(down - lip, 0.18) }, { 0, 1.5 }, { Radius = 1.6, Studs = 1.5 + 0.4 * (i % 3), OnEnd = function(p)
				if i % 2 == 0 then s:Burst(p + UP * 0.5, { FOAM, LIGHT }, 3, { Speed = 12, Up = 2.2, Size = 0.7, Life = 0.5 }) end
			end })
		end)
	end
	s:Later(down, function()
		s:Sound("TubWave", ActPath.At(way, 4))
		s:Shake(0.8, 0.5)
		for i = 1, PIECES do s.Crest[i] = s:Actor("Crest", HIGH / s.Scale) end
	end)
end

function Show.On.Wash(s, list)
	for i, m in ipairs(list) do
		local root = i <= 5 and m.Parent and m.PrimaryPart
		if root then
			s:Burst(root.Position + UP, { FOAM, LIGHT }, 4, { Speed = 12, Up = 2.6, Size = 0.6, Life = 0.55 })
			if i <= 2 then s:Sound("TubSplash", root.Position) end
		end
	end
end

function Show.On.Quack(s, from, to, seconds, high)
	s:Sound("TubQuack", from)
	s.Rider = s.Rider or s:Actor("Duck", DUCK[2])
	-- (from where it is drawn: a hop may still be in the air)
	if high and s.Rider and s.Rider.CF then from = s.Rider.CF.Position end
	s.Jump = { From = from, To = to, T0 = s.At, D = seconds, High = high or 5.5 }
	s.Hopped = nil
end

-- piloted: off the crest, ahead of it, and down
function Show.On.Board(s) s.Ridden = RIDDEN end
function Show.OnSet.Slide(s, v) if not s.Pilot then s.SlideTo = v or 0 end end
function Show.On.Hop(s, seconds)
	s.Hopped = { T0 = s.At, D = seconds }
	if s.Rider and s.Rider.CF then
		s:Sound("TubQuack", s.Rider.CF.Position)
		s:Burst(s.Rider.CF.Position, { FOAM, LIGHT }, 5, { Speed = 9, Up = 1.4, Size = 0.6, Life = 0.4 })
	end
end
function Show.On.Stomp(s, at, n)
	if n > 0 then
		s:Sound("TubSquash", at)
		s:Ring(at, s.A.Pilot.Radius * 1.15, 0.3, YELLOW, 2)
		s:Burst(at + UP, { YELLOW, LIGHT, FOAM }, 9, { Speed = 13, Up = 2.4, Size = 0.75, Life = 0.55, Spread = 3 })
		s:Shake(0.45, 0.14, at)
		s:Play("Boing", 0.3, function() end)
	else
		s:Sound("TubPlop", at)
		s:Burst(at + UP, { FOAM, LIGHT }, 8, { Speed = 7, Up = 3.2, Size = 0.6, Life = 0.6 })
		s:Play("Dunk", s.A.Pilot.Plop, function() end)
	end
end

function Show.On.Squash(s, at, n, wide)
	s:Sound("TubSquash", at)
	s:Ring(at, wide or s.A.Duck.Radius * 1.2, 0.35, LIGHT, 2.2)
	if wide then
		s:Ring(at, wide * 0.6, 0.45, FOAM, 3)
		s:Burst(at + UP, { WATER, LIGHT, FOAM }, 14, { Speed = 17, Up = 3.4, Size = 1.1, Life = 0.8, Spread = 4 })
		s:Shake(1, 0.3, at)
	end
	s:Burst(at + UP, { YELLOW, LIGHT, FOAM }, 12, { Speed = 13, Up = 2.4, Size = 0.75, Life = 0.6, Spread = 3 })
	s:Dust(at + UP, 4, FOAM, 2.6)
	s:Shake(0.6, 0.18, at)
	s:Play("Flat", 0.4, function() end, function()
		if s.Jump and s.At > s.Jump.T0 + s.Jump.D then -- (that was the last one: home, plop)
			local rider = s.Rider and s.Rider.CF
			noDuck(s)
			s.Jump = nil
			if rider then s:Dust(rider.Position + UP * 2, 6, FOAM, 2.6) end
			s:Sound("TubPlop")
			s:Play("Plop", 0.6, function(k, st)
				inTub(st, k < 0.5 and 0.2 + 1.8 * k or 1)
			end, function(st) inTub(st, 1) end)
			s:Burst(s:Point("Tub", 0, 3.4, 0), { FOAM, LIGHT }, 6, { Speed = 8, Up = 3, Size = 0.5, Life = 0.6 })
		end
	end)
end

local function wave(s, w, now, dt)
	local k = (now - w.From) / w.Time
	if now < w.From then
		-- the duck comes over the rim with the water
		if s.Rider then
			local a, b = s:Point("Head", 0, 4.4, 0.25), ActPath.At(w.Way, 2) + UP * 3
			local u = math.clamp((now - w.Lip) / math.max(w.From - w.Lip, 0.05), 0, 1)
			local dir = select(2, ActPath.At(w.Way, 1))
			local p = a:Lerp(b, u) + UP * 2.5 * sin(u * math.pi)
			s.Rider.Size = DUCK[1] * s.Scale * s.Ridden
			s.Rider.CF = CFrame.lookAt(p, p + dir) * ANG(rad(-30) * u, 0, rad(12) * sin(u * 9))
		end
		return
	end
	if k > 1.12 then endWave(s) return end
	local u = math.min(k, 1)
	local far, wide = PilotMoves.Wave(s.A, w.Far, u)
	local at, dir = ActPath.At(w.Way, far)
	local side = V3(-dir.Z, 0, dir.X)
	local rise = math.min(k * 9, 1) * (1 - math.max((k - 0.86) / 0.26, 0) ^ 2) -- (it rears up, and sinks away at the end)
	local face = CFrame.lookAt(Vector3.zero, dir)
	for i = 1, PIECES do
		local a = s.Crest[i]
		if a then
			local x = (i - (PIECES + 1) / 2) / (PIECES / 2)
			local roll = sin(now * 7 + i * 1.7)
			local p = at + side * x * (wide / 2 - 2.4) - dir * (x * x * 2.2 + 0.5 * roll) -- (a piece is 6 studs wide)
			p = V3(p.X, s:Ground(p.X, p.Z).Y, p.Z)
			a.Size = HIGH * (0.92 + 0.1 * roll)
			a.CF = CF(p - UP * 4.4 * HIGH * (1 - rise) - UP * 0.25) * face * ANG(rad(5) * roll, rad(-9) * x, rad(3) * sin(now * 5 + i))
		end
	end
	if now > w.Next and k < 1 then
		w.Next = now + 0.09
		local x = (math.floor(now * 11) * 3 % 7 - 3) / 3.5
		local p = at + side * x * wide / 2 + dir * 1.5 + UP * 3.6
		s:Burst(p, { FOAM, LIGHT }, 3, { Speed = 10, Up = 2.2, Size = 0.6, Life = 0.5 })
		s:Dust(p - UP * 2.6 + dir * 1.5, 1, FOAM, 2.8)
	end
	if w.Wet < WETS and far > w.Far * (w.Wet + 0.5) / WETS then
		w.Wet += 1
		s.WetAt = s.WetAt or {}
		s.WetAt[w.Wet] = { At = at, R = wide * 0.42, T = now }
	end
	if s.Rider and not s.Jump then
		local size = (DUCK[1] + (DUCK[2] - DUCK[1]) * u) * s.Scale * s.Ridden
		-- (ridden: where on the crest, and off it: a hop goes P.Ahead studs in front of the wave, which catches up with it)
		local was, P = s.Slid, s.A.Pilot
		s.Slid += ((s.SlideTo or 0) - s.Slid) * math.min(dt * 14, 1)
		local lean = dt > 0 and math.clamp((s.Slid - was) / dt, -3, 3) or 0
		local h, off, up, nose = s.Hopped, 0, 3.1 * HIGH * rise + 0.35 * sin(now * 8), 9 * sin(now * 6)
		if h then
			local j = (now - h.T0) / h.D
			if j < 1 then
				off, up, nose = P.Ahead * j, up * (1 - j) + 8.5 * sin(j * math.pi), 26 * math.cos(j * math.pi)
			else
				local b = (now - h.T0 - h.D) / 0.24 -- (back up onto it)
				off, up = P.Ahead * math.max(1 - b, 0), up * math.min(b, 1) + 2.6 * sin(math.min(b, 1) * math.pi)
				if b >= 1 then s.Hopped = nil end
			end
		end
		local boing, dunk = s.Plays.Boing, s.Plays.Dunk
		if boing then size *= 1 + 0.22 * sin((now - boing.T0) / boing.D * math.pi * 2) * (1 - (now - boing.T0) / boing.D) end
		if dunk then up -= 2.4 * sin(math.clamp((now - dunk.T0) / dunk.D, 0, 1) * math.pi) end
		s.Rider.Size = size
		local p = at + side * PilotMoves.Crest(s.Slid, wide) + UP * up + dir * (off - 0.6)
		s.Rider.CF = CF(p) * face * ANG(rad(nose), rad(10) * sin(now * 3) - rad(14) * lean, rad(11) * sin(now * 4.3) * (s.Ridden > 1 and 0.4 or 1) - rad(13) * lean)
		local flap = s.Rider.Groups.Wings
		if flap then flap.CF = CF(0, 0.12 * size * sin(now * 24), 0) end
	end
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	-- the tub: leans back, tips right over, hangs a moment, and rocks itself upright
	local tip = s.Plays.Tip
	local lean = 0
	if tip then
		local t, T = now - tip.T0, s.Tips or s.A.Tip
		local back = 0.35 * T
		if t < back then lean = 13 * sin(t / back * math.pi / 2)
		elseif t < T then lean = 13 - 116 * ((t - back) / (T - back)) ^ 1.7
		elseif t < T + 0.55 then lean = -103 + 4 * sin((t - T) * 30) * (1 - (t - T) / 0.55)
		else
			local u = (t - T - 0.55) / 0.95
			lean = -103 * (1 - u) ^ 2 * math.cos(u * 7)
		end
	end
	g.Tub.CF = ANG(rad(lean), 0, 0)
	g.Foam.CF = CF(0, 0.05 * f * sin(now * 2.2), 0) * ANG(rad(2) * sin(now * 1.7), 0, rad(2.5) * sin(now * 1.3))
	g.Duck.CF = CF(0, 0.12 * f * sin(now * 2.4), 0) * ANG(rad(5) * sin(now * 1.9), rad(9) * sin(now * 0.8), rad(6) * sin(now * 1.5))
	g.Face.CF = ANG(rad(4) * sin(now * 1.2), rad(24) * sin(now * 0.55) * math.abs(sin(now * 0.31)), 0)
	g.Shower.CF = ANG(0, 0, tip and rad(2) * sin(now * 28) * math.max(1 - (now - tip.T0) / 1.2, 0) or 0)

	-- it drips, and little bubbles rise
	if now > (s.Drip or 0) then
		s.Drip = now + 0.16
		s.Nth = (s.Nth or 0) + 1
		local x = (s.Nth * 7 % 5 - 2) * 0.24
		if g.Shower.Size ~= 0 then s:Cube(s:Point("Shower", x, 6.25, (s.Nth * 3 % 5 - 2) * 0.24), 0.2 * f, LIGHT, 0.45, { G = 60 }) end
		if s.Nth % 4 == 0 and not tip then
			local from = s:Point("Tub", (s.Nth % 3 - 1) * 1.1, 3.4, -0.4)
			s:Throw("Bubble", { from, from + V3(sin(s.Nth) * 2.5, 6 + s.Nth % 3, math.cos(s.Nth * 2) * 2.5) }, { 0, 1.7 }, { 0, 0 },
				{ Radius = 1, Studs = 0.32 + 0.14 * (s.Nth % 3), Upright = true, OnEnd = function(p) s:Spark(p, 2, LIGHT, 1) end })
		end
	end

	if s.Wave then wave(s, s.Wave, now, dt) end
	local h = s.Jump
	if h and s.Rider then
		local k = math.clamp((now - h.T0) / h.D, 0, 1)
		local flat = s.Plays.Flat and 1 - (now - s.Plays.Flat.T0) / s.Plays.Flat.D or 0
		local d = h.To - h.From
		d = V3(d.X, 0, d.Z)
		s.Dir = d.Magnitude > 0.5 and d.Unit or s.Dir or V3(0, 0, -1)
		local p = h.From:Lerp(h.To, k) + UP * (h.High * sin(k * math.pi) - 0.9 * math.max(flat, 0))
		s.Rider.Size = DUCK[2] * f * s.Ridden
		s.Rider.CF = CFrame.lookAt(p, p + s.Dir) * ANG(h.High > 8 and -k * math.pi * 2 or rad(24) * math.cos(k * math.pi), 0, rad(8) * sin(flat * 12) * math.max(flat, 0))
		s.Rider.Groups.Wings.CF = CF(0, 0.2 * f * sin(now * 40), 0)
	end
	for i, e in pairs(s.WetAt or {}) do
		local k = (now - e.T) / DRY
		if k >= 1 then
			s:Spot("Wet" .. i)
			s.WetAt[i] = nil
		else
			s:Spot("Wet" .. i, e.At, e.R, WET, 0.62 + 0.38 * k)
		end
	end
end

function Show.Cleanup(s)
	endWave(s)
	noDuck(s)
end

return Show
