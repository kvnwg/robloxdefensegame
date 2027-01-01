-- The Cursor: the mouse shoves its puck and out over the lane the pointer does the same, as tall as a tower: it pulls a box of blue light
-- open round the crowd, picks them up in a bunch, a bin pops up behind them, plop, SLAM; the bin rocks, burps them out again. A
-- boss is clicked at. The third time the computer hangs: its face goes, the pointer sticks with a wheel turning over it, error windows pop up
-- in a row (the way they do), and then they fall over like dominoes until somebody clicks them away.
-- From the act (Services.Acts.TheCursor): Drag, Drop, Slam, Click, Hang, Tip (listed there).
-- Piloted: the pointer goes where somebody's hand does (s.Hand), the box is as big as they pull it, what is in it hangs under the pointer until it is over the
-- bin, and after three good ones the blue screen falls on them: Mine, Mouse, Corner, Shut, Grab, Dunk, Slip, Busy, Blue, Fatal.
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local UP = Vector3.yAxis
local BLUE, SKY, WHITE, INK = hex("2f8dff"), hex("a9d6ff"), hex("ffffff"), hex("1d2233")
local STEEL, STEEL2, STEEL3 = hex("7c8ea6"), hex("9fb2c8"), hex("56657c")
local PAPER, RED, YELLOW, GREY = hex("f1ede2"), hex("ff3b4e"), hex("ffd23a"), hex("b9b6ac")
local DUST = hex("efe6d2")
local BIG = 2.1          -- so many times its size the pointer is out there
local MINE = 1.5         -- (your own, seen from above: it mustn't hide them)
local LEAN = 156         -- degrees it turns over so that its tip points at the ground
local BIN = 13           -- studs the bin is high

local Show = { On = {}, Props = {}, Wide = 110 }

function Show.Props.Sheet(k) k:Box(nil, "Sheet", 0, 0, 0, 1, 1, 1, hex("7cc4ff"), { transp = 0.6, shadow = false }) end
function Show.Props.Bin(k) -- in studs; its lid turns about its back edge
	k:Disc(nil, "Can", 0, 4.8, 0, 9, 9.2, STEEL)
	k:Disc(nil, "Foot", 0, 0.5, 0, 9.6, 1, STEEL3)
	k:Disc(nil, "Rim", 0, 9.3, 0, 10, 0.9, STEEL3)
	k:Disc(nil, "Dark", 0, 9.72, 0, 8.6, 0.16, INK)
	for i = 0, 5 do k:Box(nil, "Rib", 0, 4.9, 0, 9.5, 7.6, 0.8, STEEL2, { ry = i * 30 }) end
	k:Box(nil, "Label", 0, 5.2, 0, 4.6, 4.2, 9.9, PAPER)
	k:Box(nil, "Mark", 0, 5.2, 0, 2.2, 2.2, 10.1, BLUE, { rz = 45 })
	k:Group("Lid", nil, 0, 9.9, -4.8)
	k:Disc("Lid", "Lid", 0, 10.2, 0, 10.4, 0.8, STEEL2)
	k:Disc("Lid", "LidTop", 0, 10.8, 0, 7.4, 0.6, STEEL)
	k:Box("Lid", "Knob", 0, 11.5, 0, 2.6, 0.9, 1, STEEL3)
end
-- 16 wide, 10 high, stands on its lower edge; what is on it goes right through it, so it has two fronts. Its pane is glass: from the
-- wall you look through the whole row of them at the crowd
function Show.Props.Window(k)
	k:Mirror(function(s) k:Box(nil, "Edge", s * 7.8, 5, 0, 0.4, 10, 0.7, INK) end)
	k:Box(nil, "Edge", 0, 0.2, 0, 15.2, 0.4, 0.7, INK)
	k:Box(nil, "Pane", 0, 4.4, 0, 15.2, 8, 0.3, PAPER, { transp = 0.62, shadow = false })
	k:Box(nil, "Title", 0, 9.05, 0, 15.3, 1.3, 0.86, BLUE)
	k:Box(nil, "Close", 6.7, 9.05, 0, 1.3, 1, 0.98, RED)
	k:Box(nil, "Words", 0, 9.05, 0, 6, 0.4, 0.98, SKY)
	k:Disc(nil, "Sign", 5, 5.6, 0, 3.8, 1, RED, { axis = "Z" })
	k:Box(nil, "Cross", 5, 5.6, 0, 2.6, 0.62, 1.16, WHITE, { rz = 45 })
	k:Box(nil, "Cross", 5, 5.6, 0, 2.6, 0.62, 1.12, WHITE, { rz = -45 })
	k:Box(nil, "Words", -2.2, 6.6, 0, 8.6, 0.7, 0.98, GREY)
	k:Box(nil, "Words", -3, 5.1, 0, 7, 0.7, 0.98, GREY)
	k:Box(nil, "Button", 0, 1.9, 0, 5, 1.6, 1.04, STEEL2)
end
-- The blue screen, 1 stud wide and deep (Stretch makes it as big as the box): it lies on its back with its feet at the near edge; what is on it is on both
-- sides, so that you read it while it falls as well. ":(" is as wide as it is high only on a screen of 3 to 2.
function Show.Props.Blue(k)
	k:Box(nil, "Edge", 0, 0, 0, 1, 1, 1, INK)
	k:Box(nil, "Glass", 0, 0, 0, 0.955, 1.3, 0.93, hex("1767d6"))
	for _, y in ipairs({ 0.2, 0 }) do k:Box(nil, "Eye", -0.3, 0, -0.25 + y, 0.055, 1.6, 0.08, WHITE) end
	k:Box(nil, "Mouth", -0.185, 0, -0.15, 0.05, 1.6, 0.17, WHITE)
	k:Box(nil, "Mouth", -0.155, 0, -0.255, 0.05, 1.6, 0.07, WHITE)
	k:Box(nil, "Mouth", -0.155, 0, -0.045, 0.05, 1.6, 0.07, WHITE)
	k:Box(nil, "Words", 0, 0, 0.12, 0.66, 1.55, 0.045, SKY)
	k:Box(nil, "Words", -0.08, 0, 0.21, 0.5, 1.55, 0.045, SKY)
	k:Box(nil, "Bar", 0, 0, 0.34, 0.66, 1.5, 0.07, hex("0d47a1"))
	k:Box(nil, "Done", -0.13, 0, 0.34, 0.4, 1.6, 0.07, WHITE)
end
function Show.Props.Wheel(k) -- the wheel that turns while you wait
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		k:Box(nil, "Dot", math.sin(a) * 2.4, math.cos(a) * 2.4, 0, 1.1, 1.1, 1.1, SKY:Lerp(BLUE, i / 7), { rz = -45 * i })
	end
end

---------------------------------------------------------------- the pointer
-- It goes from place to place: { At = the point its tip is on, T0, D } one after the other; without any it floats over its computer.
local function send(s, at, seconds, wait)
	table.insert(s.Way, { At = at, T0 = s.At + (wait or 0), D = seconds })
end
local function press(s) s.Press = s.At end
local function ease(k) return k * k * (3 - 2 * k) end

function Show.Setup(s)
	s.Way, s.Windows, s.Out = {}, {}, 0
	s.Puck = V3()
	s.Tip = s.Hitbox.Position + UP * 8 -- (a message may come before the first frame)
end

local function pointer(s, dt, now)
	while s.Way[2] and now >= s.Way[2].T0 do
		s.From = s.Tip
		table.remove(s.Way, 1)
	end
	local w = s.Way[1]
	local home = s:Home("Cursor") * CF(V3(0.25 * sin(now * 1.3), 0.3 * sin(now * 1.9), 0) * s.Scale)
	local before = s.Tip or home.Position
	if w and now >= w.T0 then
		if w.Home and now > w.T0 + w.D then
			s.Way = {}
			w = nil
		end
	else
		w = nil
	end
	local want = w and not w.Home and 1 or 0
	local tip = home.Position
	if w then
		local k = ease(math.clamp((now - w.T0) / w.D, 0, 1))
		local from = s.From or home.Position
		tip = from:Lerp(w.Home and home.Position or w.At, k) + UP * (w.High or 0) * 4 * k * (1 - k)
	end
	local H = s.Hand
	if H then
		if H.Mine then H.P = H.At else H.P = H.P and H.P:Lerp(H.At, 1 - math.exp(-9 * dt)) or H.At end
		-- (the first moment it flies out there)
		local k = ease(math.clamp((now - H.T0) / 0.35, 0, 1))
		want, tip = 1, k < 1 and (H.From or home.Position):Lerp(H.P, k) + UP * 24 * k * (1 - k) or H.P
		tip += UP * (H.Hang or 0)
	end
	s.Tip = tip
	s.Out += (want - s.Out) * math.min(dt * 9, 1)
	-- it leans the way it goes, pokes when it clicks, trembles when it hangs
	local v = (tip - before) / math.max(dt, 1e-3)
	local facing = s.Facing or home.Rotation
	local side = facing.RightVector:Dot(v)
	s.Lean = (s.Lean or 0) + (math.clamp(side * 0.5, -32, 32) - (s.Lean or 0)) * math.min(dt * 10, 1)
	local poke = s.Press and now - s.Press or 9
	local down = poke < 0.22 and sin(poke / 0.22 * math.pi) or 0
	local shake = s.Stuck and now < s.Stuck and 0.35 * (math.floor(now * 18) % 2 * 2 - 1) or 0
	local up = s.Out * (2.2 - 2 * down)
	if H and H.Lean then facing *= ANG(-H.Lean, 0, 0) end -- (its pilot looks down on it: it lies back, to be seen from there)
	local turn = home.Rotation:Lerp(facing, s.Out) * ANG(0, 0, rad(LEAN) * s.Out - rad(s.Lean) * s.Out + rad(4) * sin(now * 1.1) * (1 - s.Out))
	s:Put("Cursor", CF(tip + UP * up + V3(shake, 0, 0)) * turn * ANG(rad(-16) * down, 0, 0))
	s.Groups.Cursor.Size = 1 + ((H and H.Mine and MINE or BIG) - 1) * s.Out
	-- the mouse shoves its puck the same way
	local off = home:PointToObjectSpace(tip) / 40
	local puck = s.Out < 0.05 and V3(0.22 * sin(now * 1.3), 0, 0.12 * sin(now * 1.9)) or V3(math.clamp(off.X, -0.7, 0.45), 0, math.clamp(-off.Z * 0.35 - 0.3, -0.3, 0.3))
	s.Puck = s.Puck:Lerp(puck, math.min(dt * 12, 1))
	local g, sc = s.Groups, s.Scale
	local hop = 0.12 * math.abs(sin(now * 16)) * math.min((s.Puck - puck).Magnitude * 6, 1)
	g.Mouse.CF = CF((s.Puck + V3(0, hop - 0.08 * down, 0)) * sc) * ANG(rad(-6) * down, rad(-14) * s.Puck.X, 0)
	local ear = 10 * sin(now * 7) * (now % 2.7 < 0.4 and 1 or 0.2)
	g.EarL.CF, g.EarR.CF = ANG(0, 0, rad(ear)), ANG(0, 0, rad(-ear))
end

local function face(s, now)
	local g, sc = s.Groups, s.Scale
	local hung = s.Stuck and now < s.Stuck
	local see = V3(0, 0, 0)
	if s.Out > 0.2 then
		local v = s:Home("Face"):PointToObjectSpace(s.Tip)
		see = V3(math.clamp(v.X / math.max(math.abs(v.Z), 1), -1, 1) * 0.28, math.clamp(v.Y / math.max(math.abs(v.Z), 1), -1, 1) * 0.16, 0)
	else
		see = V3(0.2 * sin(now * 1.3), 0.06, 0)
	end
	local blink = now % 3.1 < 0.12
	g.Face.CF = CF((hung and V3(0.3 * (math.floor(now * 14) % 3 - 1), 0, 0) or see) * sc) * (hung and ANG(0, 0, rad(180)) or CFrame.identity)
	g.Face.Long = blink and not hung and 0.25 or nil
	g.Drive.Size = math.floor(now * (hung and 12 or s.Out > 0.2 and 7 or 1.5)) % 2 == 0 and 1 or 0
end

---------------------------------------------------------------- drag
local function flat(v) return V3(v.X, 0, v.Z) end

function Show.On.Drag(s, mid, way, first, go, pull)
	local side = V3(-way.Z, 0, way.X)
	local w, d = s.A.Wide / 2, s.A.Deep / 2
	local a, b = mid - way * d + side * w * first, mid + way * d - side * w * first
	s.Facing = CFrame.lookAt(V3(), way)
	s.Way, s.From, s.Stuck = {}, s.Tip, nil
	send(s, s:Ground(a.X, a.Z), go * 0.85)
	send(s, s:Ground(b.X, b.Z), pull, go)
	s.Way[1].High = 6
	s:Sound("CursorFly", s.Tip)
	s.Box = { A = a, Way = way, Side = side, T0 = s.At + go, Till = s.At + go + pull + 0.45, Y = mid.Y, Open = pull }
	s:Later(go, function()
		press(s)
		s:Sound("CursorClick", a)
		s:Ring(s:Ground(a.X, a.Z), 6, 0.25, WHITE, 1)
		s:Sound("CursorDrag", mid)
	end)
	s:Later(go + pull, function()
		if s.Gone then return end
		press(s)
		s:Sound("CursorClick", b, { Speed = 1.2 })
		s:Ring(s:Ground(b.X, b.Z), 6, 0.25, WHITE, 1)
	end)
	s:Later(go + pull + 0.6, function() -- (nobody to drop: home)
		if not s.Gone and not s.Dropping and s.Way[2] == nil then table.insert(s.Way, { Home = true, T0 = s.At + 0.9, D = 0.6 }) end
	end)
end

local function box(s, now)
	local o = s.Box
	if not o or now < o.T0 then return end
	if o.B then o.D = o.B end -- (a pilot's)
	if now >= o.Till then
		s:Free(o.Sheet)
		s:Rope("Low")
		s:Rope("High")
		for i = 1, 4 do s:Rope("Post" .. i) end
		s.Box = nil
		return
	end
	local d = flat(s.Tip - o.A)
	if now > o.T0 + o.Open and not o.D then o.D = d end
	d = o.D or d
	local w, l = d:Dot(o.Side), o.B and d:Dot(o.Way) or math.max(d:Dot(o.Way), 0.2)
	if math.abs(w) < 0.2 then w = 0.2 end
	local late = math.clamp((o.Till - now) / 0.3, 0, 1) -- (then it goes flat)
	local high = (3.4 + 0.3 * sin(now * 20)) * late + 0.1
	local at = V3(o.A.X, o.Y, o.A.Z)
	local p = { at, at + o.Side * w, at + o.Side * w + o.Way * l, at + o.Way * l, at }
	local low, top = {}, {}
	for i, q in ipairs(p) do low[i], top[i] = q + UP * 0.35, q + UP * high end
	local line = o.Gold or BLUE
	s:Rope("Low", low, 0.7, 0.7, line, true)
	s:Rope("High", top, 0.4, 0.4, WHITE, true)
	for i = 1, 4 do s:Rope("Post" .. i, { low[i], top[i] }, 0.7, 0.7, line, true) end
	o.Sheet = o.Sheet or s:Actor("Sheet")
	if o.Sheet then
		o.Sheet.Size = 1
		o.Sheet.Stretch = V3(math.abs(w), 0.12, math.abs(l))
		o.Sheet.CF = CFrame.lookAt(V3(), o.Way) + (at + o.Side * w / 2 + o.Way * l / 2 + UP * 0.3)
	end
end

---------------------------------------------------------------- drop
function Show.On.Drop(s, list, lands, at, stay, slam)
	local tip = s.Tip
	local over = at + UP * (BIN + 13)
	s.Dropping = true
	s.From = tip
	s.Way = { { At = tip + UP * 15, T0 = s.At, D = 0.22 }, { At = over, T0 = s.At + 0.24, D = slam - 0.42, High = 5 }, { Home = true, T0 = s.At + slam + 0.1, D = 0.6 } }
	s:Sound("CursorPick", tip)
	s:Later(0.3, function() s:Sound("CursorFly", tip) end)
	s:Later(slam + 0.05, function() s.Dropping = false end)
	-- the bin pops up, its mouth to them, and opens
	if s.Bin then s:Free(s.Bin.A) end
	local way = s.Facing or CFrame.identity
	s.Bin = { A = s:Actor("Bin"), At = at, Turn = way, T0 = s.At + 0.12, Slam = s.At + slam, Out = s.At + stay - 0.42, Till = s.At + stay + 0.7 }
	s:Later(0.12, function()
		s:Dust(at + UP, 6, DUST, 3.4)
		s:Sound("CursorOut", at, { Speed = 0.8 })
	end)
	local fall = slam - 0.17
	for i, m in ipairs(list) do
		local root = m.PrimaryPart
		local start, turn = root and root.Position or tip, i * 2.4
		local r = i == 1 and 0 or 1.5 + 0.95 * math.sqrt(i)
		local spot = V3(math.cos(turn) * r, -3.4 - (i % 3) * 2, math.sin(turn) * r)
		local land = lands[i]
		s:Carry(m, stay, function(_, t, h)
			if t < fall then -- under the pointer, in a bunch, kicking
				local k = math.clamp(t / 0.24, 0, 1)
				local p = start:Lerp((s.Tip or tip) + spot, ease(k))
				return CF(p) * ANG(rad(25) * sin(t * 22 + turn), turn, rad(35) * sin(t * 17 + turn) * k)
			elseif t < slam + 0.02 then
				local k = (t - fall) / (slam + 0.02 - fall)
				local a = over + spot
				local p = a:Lerp(V3(at.X + spot.X * 0.35, at.Y + BIN * 0.75, at.Z + spot.Z * 0.35), k * k)
				return CF(p) * ANG(rad(300) * k, turn, 0)
			end
			local f = (t - (stay - 0.42) - 0.02 * i) / (0.42 - 0.02 * i)
			if f < 0 then return nil end
			f = math.min(f, 1)
			local a, b = at + UP * BIN, land + UP * 0.6 * h.Size
			return CF(a:Lerp(b, f) + UP * (9 + 3 * (i % 3)) * 4 * f * (1 - f)) * ANG(rad(-420) * f, turn, rad(60) * f)
		end)
	end
end

function Show.On.Slam(s, at)
	local p = at + UP * BIN
	s:Sound("CursorBin", at)
	s:Shake(0.8, 0.3, at)
	s:Ring(at, s.A.Round, 0.35, WHITE, 2)
	s:Burst(p, { PAPER, WHITE, SKY }, 20, { Speed = 24, Up = 1.8, Size = 1, Life = 1, Ground = at.Y, Spread = 4 }) -- (what was in there: paper)
	s:Dust(at + UP, 8, DUST, 4)
end

local function bin(s, now)
	local b = s.Bin
	if not b then return end
	if now >= b.Till or not b.A then
		s:Free(b.A)
		s.Bin = nil
		return
	end
	local t = now - b.T0
	local a = b.A
	if t < 0 then return end
	local k = math.min(t / 0.26, 1) - 1
	local size = 1 + 2.7 * k * k * k + 1.7 * k * k
	local gone = math.clamp((b.Till - now) / 0.2, 0, 1)
	local lid = now < b.Slam and math.clamp(t / 0.3, 0, 1) * math.clamp((b.Slam - now) / 0.08, 0, 1) or now >= b.Out and math.clamp((now - b.Out) / 0.07, 0, 1) * math.clamp((b.Till - 0.25 - now) / 0.2, 0, 1) or 0
	local rock = b.Waits and 4 * sin(now * 6) or now > b.Slam and now < b.Out and 7 * sin(now * 34) or 0 -- (a pilot's waits with its mouth open)
	local hit = now - b.Slam
	local flatter = hit > 0 and hit < 0.3 and 0.6 * sin(hit / 0.3 * math.pi) or 0
	if now >= b.Out and not b.Burp then
		b.Burp = true
		s:Sound("CursorOut", b.At)
		s:Burst(b.At + UP * BIN, { PAPER, SKY }, 10, { Speed = 20, Up = 2.4, Size = 0.8, Life = 0.9, Ground = b.At.Y, Spread = 3 })
	end
	a.Size = math.max(size * gone * BIN / 11, 0.03)
	a.CF = CF(b.At - UP * flatter) * b.Turn * ANG(0, 0, rad(rock))
	a.Groups.Lid.CF = ANG(rad(112) * lid + rad(5) * math.abs(rock) / 7, 0, 0)
end

function Show.On.Click(s, m, at)
	local root = m and m.PrimaryPart
	local p = root and root.Position or at
	s.Facing = CFrame.lookAt(V3(), flat(p - s.Hitbox.Position).Magnitude > 0.1 and flat(p - s.Hitbox.Position).Unit or V3(0, 0, -1))
	if not s.Dropping then
		s.From = s.Tip
		s.Way = { { At = p + UP * 2, T0 = s.At, D = 0.1 }, { Home = true, T0 = s.At + 0.9, D = 0.6 } }
		press(s)
	end
	s:Sound("CursorClick", p, { Speed = 1.1 })
	s:Ring(s:Ground(p.X, p.Z), 8, 0.25, WHITE, 1.4)
	s:Burst(p + UP * 2, { WHITE, BLUE }, 6, { Speed = 18, Size = 0.7, Life = 0.6 })
	s:Shake(0.3, 0.15, p)
end

---------------------------------------------------------------- somebody's own mouse
local function clear(s)
	for _, w in ipairs(s.Windows) do s:Free(w.A) end
	s.Windows = {}
	if s.Wheel then s:Free(s.Wheel) end
	s.Wheel = nil
end

function Show.On.Mine(s, at)
	s.Way, s.Stuck = {}, nil
	if at then
		clear(s)
		s.Hand = { At = at, T0 = s.At, From = s.Tip }
		return
	end
	if not s.Hand then return end
	s.Hand, s.From, s.Files = nil, s.Tip, nil
	s.Way = { { Home = true, T0 = s.At, D = 0.6 } }
	if s.Box and s.Box.Live then s.Box.Till = s.At + 0.2 end
	if s.Bin and s.Bin.Waits then s.Bin.Till = s.At + 0.3 end
end
function Show.On.Mouse(s, at)
	if s.Hand and not s.Hand.Mine then
		s.Hand.At = at
		local way = flat(at - s.Hitbox.Position)
		if way.Magnitude > 1 then s.Facing = CFrame.lookAt(V3(), way.Unit) end
	end
end

-- (the box: Util.CursorBox says how far it goes; its pilot's own client writes box.B every frame, for all others it follows the pointer)
function Show.On.Corner(s, a, way)
	press(s)
	s.Box = { A = a, Way = way, Side = V3(-way.Z, 0, way.X), T0 = s.At, Till = math.huge, Y = a.Y, Open = 0, Live = true, B = V3(0.2, 0, 0.2) }
	s:Sound("CursorClick", a)
	s:Sound("CursorDrag", a)
	s:Ring(a, 6, 0.25, WHITE, 1)
end
function Show.On.Shut(s, b, n)
	local o = s.Box
	press(s)
	if o and o.Live then
		o.Live, o.Till = false, s.At + 0.35
	end
	s:Sound("CursorClick", b, { Speed = n > 0 and 1.2 or 0.8 })
	s:Ring(b, n > 0 and 6 or 3, 0.25, WHITE, 1)
end

local function spotOf(i)
	local turn, r = i * 2.4, i == 1 and 0 or 1.5 + 0.95 * math.sqrt(i)
	return V3(math.cos(turn) * r, -3.4 - (i % 3) * 2, math.sin(turn) * r), turn
end

function Show.On.Grab(s, list, times, places, at)
	s:Sound("CursorPick", s.Tip)
	local L = { T0 = s.At, N = #list }
	s.Files = L
	if s.Hand then s.Hand.Lift = true end
	if s.Bin then s:Free(s.Bin.A) end
	s.Bin = { A = s:Actor("Bin"), At = at, Turn = s.Facing or CFrame.identity, T0 = s.At, Slam = math.huge, Out = math.huge, Till = math.huge, Waits = true }
	s:Dust(at + UP, 6, DUST, 3.4)
	s:Sound("CursorOut", at, { Speed = 0.8 })
	for i, m in ipairs(list) do
		local root = m.PrimaryPart
		local start = root and root.Position or s.Tip
		local spot, turn = spotOf(places[i])
		local e = { M = m }
		L[i] = e
		s:Carry(m, times[i] + 3, function(_, t, h)
			if e.Go then return e.Go(workspace:GetServerTimeNow(), h) end
			local k = math.clamp(t / 0.24, 0, 1)
			-- (they trail behind the pointer)
			e.At = e.At and e.At:Lerp(s.Tip + spot, 0.35) or s.Tip + spot
			local p = start:Lerp(e.At, ease(k))
			return CF(p) * ANG(rad(25) * sin(t * 22 + turn), turn, rad(35) * sin(t * 17 + turn) * k)
		end)
	end
end

-- from where it hangs to a place, in so many seconds from t0; then it is the lane's again
local function falls(s, e, to, t0, d, high, turn)
	local from
	e.Go = function(now, h)
		local k = (now - t0) / d
		from = from or e.At or s.Tip
		if k >= 1 then return nil, true end
		k = math.max(k, 0)
		return CF(from:Lerp(to + UP * 0.6 * h.Size, k) + UP * high * 4 * k * (1 - k)) * ANG(rad(300) * k, turn, 0)
	end
end
local function find(L, m)
	for _, e in ipairs(L or {}) do if e.M == m then return e end end
	return nil
end

function Show.On.Dunk(s, list, lands, at, slam, out)
	local L, b = s.Files, s.Bin
	s.Files = nil
	if s.Hand then s.Hand.Lift = nil end
	s:Sound("CursorFly", s.Tip)
	if b then b.Waits, b.Slam, b.Out, b.Till = nil, s.At + slam, s.At + out - 0.35, s.At + out + 0.5 end
	for i, m in ipairs(list) do
		local e = find(L, m)
		if e then
			local spot, turn = spotOf(i)
			local from, t0, land = nil, s.At, lands[i]
			e.Go = function(now, h)
				from = from or e.At or s.Tip
				local t = now - t0
				if t < slam then
					local k = math.clamp(t / (slam - 0.04), 0, 1)
					return CF(from:Lerp(V3(at.X + spot.X * 0.3, at.Y + BIN * 0.7, at.Z + spot.Z * 0.3), k * k) + UP * 5 * k * (1 - k)) * ANG(rad(300) * k, turn, 0)
				end
				local f = (t - (out - 0.35) - 0.015 * i) / (0.35 - 0.015 * i)
				if f >= 1 then return nil, true end
				if f < 0 then return nil end
				local a, c = at + UP * BIN, land + UP * 0.6 * h.Size
				return CF(a:Lerp(c, f) + UP * (7 + 3 * (i % 3)) * 4 * f * (1 - f)) * ANG(rad(-420) * f, turn, rad(60) * f)
			end
		end
	end
end

function Show.On.Slip(s, list, lands, d)
	local L = s.Files
	for i, m in ipairs(list) do
		local e = find(L, m)
		if e then falls(s, e, lands[i], s.At, d, 1, i * 2.4) end
	end
	s:Sound("CursorFly", s.Tip, { Speed = 0.8 })
	if L then L.N -= #list end
	if L and L.N <= 0 then
		s.Files = nil
		if s.Hand then s.Hand.Lift = nil end
		if s.Bin and s.Bin.Waits then s.Bin.Waits, s.Bin.Till = nil, s.At + 0.4 end
	end
end

function Show.On.Busy(s, m, at)
	local root = m and m.PrimaryPart
	local p = root and root.Position or at
	s:Ring(s:Ground(p.X, p.Z), 8, 0.3, RED, 1.4)
	s:Sound("CursorError", p)
end

-- it stands up at the far edge, looks at you, and falls on its face
function Show.On.Blue(s, mid, way, w, d, seconds)
	if s.Blue then s:Free(s.Blue.A) end
	s.Blue = { A = s:Actor("Blue"), Mid = mid, Way = way, W = w, D = d, T0 = s.At, Fall = seconds, Till = s.At + seconds + 0.9 }
	s.Stuck = s.At + seconds + 0.4
	s:Sound("CursorHang", mid)
end
function Show.On.Fatal(s, mid, n)
	local b = s.Blue
	local w, d = b and b.W / 2 or 20, b and b.D / 2 or 14
	s:Sound("CursorBin", mid, { Speed = 0.7 })
	s:Sound("CursorTip", mid, { Speed = 0.7 })
	s:Shake(1.2, 0.45, mid)
	s:Ring(mid, math.max(w, d) * 1.5, 0.45, SKY, 3)
	s:Burst(mid + UP * 2, { BLUE, SKY, WHITE, INK }, 26, { Speed = 34, Up = 1.6, Size = 1.5, Life = 1.1, Ground = mid.Y, Spread = math.min(w, d) })
	s:Dust(mid + UP, math.max(w, d), DUST, 5)
end
local function blue(s, now)
	local b = s.Blue
	if not b then return end
	if now >= b.Till or not b.A then
		s:Free(b.A)
		s.Blue = nil
		return
	end
	local t = now - b.T0
	local up = math.clamp(t / 0.16, 0, 1)
	local pop = 1 + 2.4 * (up - 1) ^ 3 + 1.4 * (up - 1) ^ 2
	local stand = b.Fall * 0.55
	local f = math.clamp((t - stand) / (b.Fall - stand), 0, 1)
	local gone = math.clamp((b.Till - now) / 0.18, 0, 1)
	local since = t - b.Fall
	local back = since > 0 and since < 0.25 and 4 * sin(since / 0.25 * math.pi) or 0
	-- (it stands at the far edge, its top leaning away a little; its foot is the hinge)
	local hinge = b.Mid + b.Way * b.D / 2 + UP * 0.9
	local deg = 100 - (100 * f * f) + back
	b.A.Size = 1
	b.A.Stretch = V3(math.max(b.W * pop, 0.1), 1.2, math.max(b.D * pop * gone, 0.1))
	b.A.CF = CF(hinge) * CFrame.lookAt(V3(), b.Way) * ANG(rad(deg), 0, 0) * CF(0, 0, b.D * pop / 2)
end

---------------------------------------------------------------- it hangs
function Show.On.Hang(s, first, way, side, n)
	local A = s.A
	clear(s)
	local wait = A.Pop * n + A.Hang
	s.Facing = CFrame.lookAt(V3(), way)
	s.Way, s.From = {}, s.Tip
	send(s, first + (way * A.Step + side) * (n - 1) + side.Unit * 15 + UP * 9, 0.4) -- (beside them, where it hides nobody)
	s.Stuck = s.At + wait
	s.Wheel = s:Actor("Wheel", 1)
	s:Lens(wait + 0.9, { Grey = 0.45, Tint = hex("eaf0ff"), Dark = 0 })
	s:Later(0.05, function() s:Sound("CursorHang", first) end)
	for i = 1, n do
		local p = first + (way * A.Step + side) * (i - 1)
		p = s:Ground(p.X, p.Z)
		local w = { At = p, Turn = CFrame.lookAt(V3(), way), T0 = s.At + A.Pop * i, Tip = s.At + wait + A.Next * (i - 1), Till = s.At + wait + A.Next * (n - 1) + A.Fall + 0.4 + 0.03 * i }
		table.insert(s.Windows, w)
		s:Later(A.Pop * i, function()
			if s.Gone then return end
			w.A = s:Actor("Window")
			s:Sound("CursorError", p, { Speed = 0.9 + 0.06 * i })
		end)
	end
end

function Show.On.Tip(s, first, way, side, n)
	local A = s.A
	s:Free(s.Wheel)
	s.Wheel = nil
	s.Stuck = nil
	s:Sound("CursorFly", first)
	-- the pointer runs along behind them, and clicks them away
	local last = first + (way * A.Step + side) * (n - 1) + UP * 12
	s.From = s.Tip
	s.Way = { { At = last, T0 = s.At, D = A.Next * n + A.Fall }, { Home = true, T0 = s.At + A.Next * n + A.Fall + 0.45, D = 0.6 } }
	s:Later(A.Next * (n - 1) + A.Fall + 0.38, function()
		press(s)
		s:Sound("CursorClick", last)
	end)
	for i = 1, n do
		s:Later(A.Next * (i - 1) + A.Fall, function()
			local p = first + (way * A.Step + side) * (i - 1) + way * A.High / 2
			p = s:Ground(p.X, p.Z)
			s:Sound("CursorTip", p, { Speed = 1.15 - 0.06 * i })
			s:Shake(0.35 + 0.08 * i, 0.22, p)
			s:Dust(p + UP, 5, DUST, 3.4)
			s:Burst(p + UP, { PAPER, BLUE, RED }, 7, { Speed = 22, Up = 2, Size = 0.9, Life = 0.7, Ground = p.Y, Spread = 6 })
		end)
	end
end

local function windows(s, now)
	for i = #s.Windows, 1, -1 do
		local w = s.Windows[i]
		if now >= w.Till + 0.12 then
			s:Free(w.A)
			table.remove(s.Windows, i)
		elseif w.A then
			local k = math.clamp((now - w.T0) / 0.16, 0, 1) - 1
			local size = 1 + 2.4 * k * k * k + 1.4 * k * k
			local f = math.clamp((now - w.Tip) / s.A.Fall, 0, 1)
			local since = now - w.Tip - s.A.Fall
			local back = since > 0 and since < 0.3 and 5 * sin(since / 0.3 * math.pi) or 0
			w.A.Size = math.max(size * math.clamp((w.Till + 0.12 - now) / 0.12, 0, 1), 0.03)
			w.A.CF = CF(w.At + UP * 0.5) * w.Turn * ANG(rad(-88 * f * f * f ^ 0.4 + back), 0, 0)
		end
	end
	if s.Wheel and s.Tip then
		s.Wheel.Size = 1.3
		s.Wheel.CF = CF(s.Tip + UP * 3) * (s.Facing or CFrame.identity) * CF(-6, 2, 0) * ANG(0, 0, rad(-45) * math.floor(now * 12))
	end
end

function Show.Step(s, dt, now)
	pointer(s, dt, now)
	face(s, now)
	box(s, now)
	bin(s, now)
	windows(s, now)
	blue(s, now)
end

function Show.Cleanup(s)
	clear(s)
	if s.Bin then s:Free(s.Bin.A) end
	if s.Box then s:Free(s.Box.Sheet) end
	if s.Blue then s:Free(s.Blue.A) end
	s.Bin, s.Box, s.Blue = nil, nil, nil
end

return Show
