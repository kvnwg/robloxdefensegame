-- Pop-Up Book: the bookworm reads in his little book, and out there one as big as the field falls open. Its cards stand up on their
-- hinges and somebody made of paper gets up with them. With every wave the page turns: the cards lie down, a sheet of 26 by 44
-- studs goes over, and the next ones pop up. What the pages look like: TurretFx.PopUpPages.
-- Piloted, the page's word stands there in letters that fall over like dominoes (TurretFx.PopUpLetters), and whoever lives on the page only comes out when
-- they all lie. s.Mine = where your own finger is (Controllers.TurretPilots.PopUpBook); s.Abc.List = the letters: { P, D, Fall (when), Sure } to push over.
-- From the act (Services.Acts.PopUpBook): Open, Leap, Volley, Charge, Blow, Word, Fall, Finger, Hush, and the states Book and Page (listed there).
local Pages = require(script.Parent.Parent.TurretFx.PopUpPages)
local Letters = require(script.Parent.Parent.TurretFx.PopUpLetters)
local ANG, CF, V3, rad, sin, cos, pi = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos, math.pi
local UP = Vector3.yAxis
local WHITE, FOAM, INK = Color3.fromHex("ffffff"), Color3.fromHex("a8e2ff"), Color3.fromHex("2b2a33")
local GOLD, RED, LAVA = Color3.fromHex("ffd35f"), Color3.fromHex("d63a46"), Color3.fromHex("ff6a1f")
local PAPER = { WHITE, Color3.fromHex("fff6df"), GOLD }

local RISE, APART, FOLD = 0.34, 0.05, 0.2      -- seconds a card takes to stand up, between two of them, and to lie down again
local TURN = 0.62                             -- seconds the sheet takes to go over
local SHUT = 0.5                              -- seconds to shut the book and take it away

for name, build in pairs(Letters.Props) do Pages.Props[name] = build end
local Show = { On = {}, OnSet = {}, Props = Pages.Props }

local function back(k) -- 0 to 1, a little too far on the way
	local u = k - 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
end
local function smooth(k) return k * k * (3 - 2 * k) end
local function flat(v) return V3(v.X, 0, v.Z) end
local function towards(d, want, k)
	local v = d:Lerp(want, math.min(k, 1))
	return v.Magnitude > 0.05 and v.Unit or want
end

---------------------------------------------------------------- the big book
-- (it lies on the ground, or up over the building, where the act laid it)
local function paper(s, b, p)
	local ground = s:Ground(p.X, p.Z)
	return b.Up and V3(p.X, math.max(b.Up, ground.Y), p.Z) or ground
end
local function place(s, b, u, v) return paper(s, b, b.CF * V3(u, 0, -v)) end

local function put(s, b, page, at) -- the cards and the star of a page, up from the moment `at` on
	b.Page, b.PopAt, b.Down = page, at, nil
	local h = s.A.Home[page]
	b.Set = s:Actor(page .. "Set", 1 / s.Scale)
	local a = s:Actor(page, 1 / s.Scale)
	b.Star = a and { A = a, Kind = page, P = place(s, b, h[1], h[2]), D = -b.CF.LookVector, Since = at }
	if a and page == "Ship" then -- (her guns look to her right)
		local d = flat(b.Mid.Position - b.Star.P).Unit
		b.Star.D = V3(d.Z, 0, -d.X)
	end
	b.Popped = 0
end

local function clear(s, b)
	for _, a in ipairs({ b.Set or false, b.Star and b.Star.A or false }) do if a then s:Free(a) end end
	b.Set, b.Star = nil, nil
	for i = 1, 4 do s:Rope("Wind" .. i) end
	s:Rope("Wake")
end

local function free(s, b)
	clear(s, b)
	for _, a in ipairs({ b.L or false, b.R or false, b.Leaf or false }) do if a then s:Free(a) end end
end

local function paint(s, a, page, name)
	if a then s:Colour(name or "Print", Pages.Look[page].Print, a) end
end

---------------------------------------------------------------- its word in letters (piloted)
local LAY, SINK = 0.8, 0.25 -- seconds a letter lies there, and until it is gone
local HAND = 1.1           -- times the size of the paper hand

local function hush(s) -- they lie down where they are
	local w = s.Abc
	if not w then return end
	s.Abc, w.Gone = nil, s.At
	table.insert(s.Words, w)
end

function Show.On.Word(s, points)
	hush(s)
	local b = s.Book
	local text = (b and (b.Next and b.Down and b.Next or b.Page) or s.State.Page or ""):upper()
	local w = { List = {}, T0 = s.At }
	for i, p in ipairs(points) do
		local a = s:Actor("Letter" .. text:sub(i, i), 1 / s.Scale)
		if a then s:Colour("Ink", Letters.Colours[(i + #text) % #Letters.Colours + 1], a) end
		w.List[i] = { A = a, P = p, T0 = s.At + (i - 1) * 0.05, Yaw = rad((i * 7 % 5 - 2) * 4) }
	end
	s.Abc = w
end

function Show.On.Fall(s, which, dirs)
	local w, N = s.Abc, s.A.Pilot.Letters
	if not w then return end
	for k, i in ipairs(which) do
		local l = w.List[i]
		if l then
			if not l.Fall then l.Fall, l.D, l.No = s.At + (k - 1) * N.Next, dirs[k], k end
			l.Sure = true
			w.Last = l
		end
	end
	s.Jab = s.At
end
function Show.On.Finger(s, from, to, seconds) s.Hand = { From = from, To = to, T0 = s.At, D = seconds } end
function Show.On.Hush(s)
	hush(s)
	s.Hand = nil
end

local function gone(s, w)
	for _, l in ipairs(w.List) do if l.A then s:Free(l.A) l.A = nil end end
end

local function letter(s, w, l, look, now)
	local a = l.A
	if not a then return false end
	local up = w.Gone and 1 - math.clamp((now - w.Gone) / FOLD, 0, 1) or 1
	local N = s.A.Pilot.Letters
	local t = l.Fall and now - l.Fall or -1
	if up <= 0 or t > N.Fall + LAY + SINK then
		s:Free(a)
		l.A = nil
		return false
	end
	local e = math.clamp((now - l.T0) / RISE, 0, 1)
	if e > 0 and not l.Popped then
		l.Popped = true
		s:Sound("BookPop", l.P, { Speed = 0.8 + 0.07 * (now - w.T0) / 0.05 })
		s:Dust(l.P + UP, 1, WHITE, 3)
	end
	a.Size = up
	if t < 0 then
		if e <= 0 then
			a.CF = nil
			return true
		end
		-- up on its hinge; then it only breathes a little
		a.CF = CFrame.lookAt(l.P, l.P + look) * ANG(e < 1 and pi / 2 * (1 - back(e)) or 0, l.Yaw, rad(1.5) * sin(now * 2 + l.P.X))
		return true
	end
	-- over it goes, faster and faster; it turns so that it comes down flat
	local u = math.clamp(t / N.Fall, 0, 1)
	local d = l.D
	local lean = u < 1 and pi / 2 * (0.12 * u + 0.88 * u ^ 2.6) or pi / 2 - rad(13) * math.exp(-(t - N.Fall) * 9) * math.abs(sin((t - N.Fall) * 19))
	local side = V3(-look.Z, 0, look.X)
	local turn = math.atan2(d:Dot(side), d:Dot(look)) -- (how far to the right of straight away from you)
	if turn > pi / 2 then turn -= pi elseif turn < -pi / 2 then turn += pi end
	local sink = math.clamp((t - N.Fall - LAY) / SINK, 0, 1)
	if u >= 1 and not l.Lay then
		l.Lay = true
		local m = l.P + d * Letters.Tall * 0.55
		s:Dust(m + UP, 2, WHITE, 4.5)
		s:Dust(l.P + d * Letters.Tall + UP, 1, WHITE, 4)
		s:Burst(m + UP, PAPER, 6, { Speed = 17, Up = 2.4, Size = 0.8, Life = 0.45 })
		s:Shake(0.32, 0.16, m)
		s:Sound("BookBoom", m, { Speed = 0.72 + 0.07 * math.min(l.No or 1, 7) })
	end
	local yaw = l.Yaw * (1 - u) - turn * math.min(u * 1.6, 1)
	a.CF = CF(l.P + UP * (Letters.Thick / 2 * sin(lean) - (Letters.Thick + 0.6) * sink)) * CFrame.fromAxisAngle(UP:Cross(d), lean) * (CFrame.lookAt(Vector3.zero, look) * ANG(0, yaw, 0))
	return true
end

local function words(s, now)
	local look = s.Book and flat(s.Book.CF.LookVector).Unit or V3(0, 0, -1)
	if s.Abc then for _, l in ipairs(s.Abc.List) do letter(s, s.Abc, l, look, now) end end
	for i = #s.Words, 1, -1 do
		local any = false
		for _, l in ipairs(s.Words[i].List) do any = letter(s, s.Words[i], l, look, now) or any end
		if not any then table.remove(s.Words, i) end
	end
	-- the hand that reads: it comes from the right, as your own would, its flat side to whoever looks down on it
	local at, h = s.Mine, s.Hand
	if not at and h then at = h.From:Lerp(h.To, math.clamp((now - h.T0) / h.D, 0, 1)) end
	if at and not s.Finger then s.Finger = s:Actor("Finger", HAND / s.Scale) end
	if s.Finger then
		if at then
			local jab = math.max(1 - (now - (s.Jab or -9)) / 0.22, 0)
			local side = V3(-look.Z, 0, look.X)
			local up = (UP * (0.62 - 0.3 * jab) - look * (0.1 + 0.3 * jab) + side * (0.8 + 0.05 * sin(now * 3))).Unit
			local right = up:Cross(look * 0.5 - UP).Unit
			s.Finger.CF = CFrame.fromMatrix(at + UP * (1.2 + 0.3 * sin(now * 4)), right, up)
		else
			s:Free(s.Finger)
			s.Finger = nil
		end
	end
end

local function open(s, cf, seconds)
	hush(s)
	if s.Book then s.Book.Gone = s.At table.insert(s.Shut, s.Book) end
	local page = s.State.Page or s.A.Pages[1]
	local up = cf.Y > s:Ground(cf.X, cf.Z).Y + 2 and cf.Y or nil
	local far = cf * V3(0, 0, -s.A.Deep)
	local lie = up and cf or CFrame.lookAt(s:Ground(cf.X, cf.Z), s:Ground(far.X, far.Z)) -- (it lies on the slope there)
	local b = { CF = lie, Up = up, Mid = lie * CF(0, 0, -s.A.Deep / 2), T0 = s.At, D = seconds, L = s:Actor("HalfL", 1 / s.Scale), R = s:Actor("HalfR", 1 / s.Scale) }
	paint(s, b.L, page)
	paint(s, b.R, page)
	put(s, b, page, s.At + seconds * 0.8)
	s.Book = b
end

local function turn(s, page)
	local b = s.Book
	if not b or b.Page == page then return end
	hush(s)
	b.Down, b.Old, b.Next = s.At, b.Page, page
	if b.Leaf then s:Free(b.Leaf) end
	b.Leaf, b.LeafAt = s:Actor("Leaf", 1 / s.Scale), s.At + FOLD * 0.7
	paint(s, b.Leaf, b.Old, "Old")
	paint(s, b.Leaf, page, "New")
	s:Sound("BookPage", b.Mid.Position)
end

function Show.Setup(s)
	s.Shut, s.Words = {}, {}
	if s.State.Page then s:Colour("MiniCard", Pages.Look[s.State.Page].Mini) end
	if s.State.Book then open(s, s.State.Book, 0) end
end

function Show.On.Open(s, at, dir, seconds)
	local b = s.Book
	if b and s.At - b.T0 < 0.3 and (flat(b.CF.Position) - flat(at)).Magnitude < 1 then return end -- (the state was here first)
	open(s, CFrame.lookAt(at, at + dir), seconds)
	s:Sound("BookOpen", at)
end
function Show.OnSet.Book(s, cf)
	if cf == nil then
		if s.Book then
			hush(s)
			s.Book.Gone = s.At
			table.insert(s.Shut, s.Book)
			s.Book = nil
			s:Sound("BookShut")
		end
	elseif not s.Book then
		open(s, cf, s.A.Open)
		s:Sound("BookOpen", cf.Position)
	end
end
function Show.OnSet.Page(s, page)
	if not page then return end
	s:Play("Flip", 0.6, function() end)
	s:Later(0.3, function() s:Colour("MiniCard", Pages.Look[page].Mini) end)
	turn(s, page)
end

local function book(s, b, now)
	local t = now - b.T0
	-- it flies out of the turret, shut; then it falls open
	local fly = b.D > 0 and math.clamp(t / (b.D * 0.42), 0, 1) or 1
	local k = b.D > 0 and math.clamp((t - b.D * 0.36) / (b.D * 0.5), 0, 1) or 1
	local size, high = 0.12 + 0.88 * smooth(fly), 0
	local at = b.Mid
	if b.Gone then
		local u = math.clamp((now - b.Gone) / SHUT, 0, 1)
		k = 1 - math.clamp(u * 1.8, 0, 1)
		size = 1 - 0.9 * math.clamp((u - 0.5) * 2, 0, 1)
	elseif fly < 1 then
		local from = s:Point("Mini", 0, 3.6, -0.85)
		at = CF(from:Lerp(b.Mid.Position, smooth(fly))) * b.Mid.Rotation
		high = 40 * fly * (1 - fly)
	end
	local over = pi * (1 - k * k)
	if b.R then b.R.CF, b.R.Size = at + UP * high, size end
	if b.L then b.L.CF, b.L.Size = (at + UP * (high + 0.4 * (1 - k))) * ANG(0, 0, -over), size end
	if k >= 1 and not b.Lay and not b.Gone then
		b.Lay = true
		if b.D > 0 then
			for i = 0, 3 do s:Dust(b.Mid * V3(-25, 1, -18 + i * 12), 2, WHITE, 4) end
			s:Shake(0.4, 0.25, b.Mid.Position)
		end
	end

	-- a sheet goes over
	local leaf = b.Leaf
	if leaf then
		local u = math.clamp((now - b.LeafAt) / TURN, 0, 1)
		if now < b.LeafAt then
			leaf.CF = nil
		else
			if not b.Under then b.Under = true clear(s, b) paint(s, b.R, b.Next) end
			local e = smooth(u)
			leaf.CF = b.Mid * ANG(0, 0, pi * e)
			local bend = leaf.Groups
			bend.Outer.CF = ANG(0, 0, -rad(62) * sin(u * pi)) -- (its outer half hangs back)
			if u >= 1 then
				s:Free(leaf)
				b.Leaf, b.Under = nil, nil
				paint(s, b.L, b.Next)
				put(s, b, b.Next, now)
				s:Dust(b.Mid * V3(-20, 1, 0), 3, WHITE, 4)
			end
		end
	end

	-- the cards on their hinges
	local up = 1
	if b.Down then up = 1 - math.clamp((now - b.Down) / FOLD, 0, 1) end
	if b.Gone then up = 1 - math.clamp((now - b.Gone) / FOLD, 0, 1) end
	local set = b.Set
	if set then
		if now < b.PopAt or up <= 0 then
			set.CF = nil
		else
			set.CF = b.CF
			local wet = b.Page == "Shark" or b.Page == "Ship"
			local blown = b.Star and b.Star.Kind == "Wolf" and b.Star.Job
			for i, c in ipairs(set.List) do
				local e = math.clamp((now - b.PopAt - (i - 1) * APART) / RISE, 0, 1)
				if e > 0 and b.Popped < i then
					b.Popped = i
					s:Sound("BookPop", b.Mid.Position)
				end
				local lie = e < 1 and back(e) or 1
				if up < 1 then lie = up end
				local cf = ANG(pi / 2 * (1 - lie), 0, 0)
				if wet and i <= 3 and e >= 1 then cf = CF(1.5 * sin(now * 1.9 + i * 2), 0, 0) * cf end
				if blown and i <= 3 then cf *= ANG(0, 0, rad(5) * sin(now * 40 + i)) end
				c.CF = cf
			end
		end
	end
end

---------------------------------------------------------------- who lives on the pages; each returns where it is
local STAR = {}

local function wet(s, at, n)
	s:Ring(at, 10, 0.4, WHITE, 2.4)
	s:Burst(at + UP, { WHITE, FOAM, Pages.Look.Shark.Print }, n, { Speed = 20, Up = 3.2, Size = 1, Life = 0.6 })
	for i = 0, 2 do s:Dust(at + V3(cos(i * 2.1) * 4, 1, sin(i * 2.1) * 4), 1, WHITE, 4) end
end

function STAR.Shark(s, st, now, dt)
	local j, G = st.Job, st.A.Groups
	local jaw = G.Jaw
	G.Tail.CF = ANG(0, rad(24) * sin(now * (j and 22 or 7)), 0)
	if j then
		local u = math.clamp((now - j.T0) / j.D, 0, 1)
		st.D = towards(st.D, j.Dir, dt * 14)
		if not j.Out and u > 0.14 then
			j.Out = true
			wet(s, j.From:Lerp(j.To, u), 8)
			s:Sound("BookShark", j.From)
		end
		s:Rope("Wake")
		jaw.CF = ANG(-rad(46) * math.min(u * 4, 1) * (u < 0.9 and 1 or 0), 0, 0)
		if u >= 1 then
			st.P, st.Job, st.Since = j.To, nil, now
			wet(s, j.To, 12)
			s:Shake(0.55, 0.25, j.To)
			s:Sound("BookBite", j.To)
		end
		local p = j.From:Lerp(j.To, u)
		return CFrame.lookAt(p, p + st.D) * CF(0, -6 + 58 * u * (1 - u), 0) * ANG(rad(58) * cos(u * pi), 0, 0)
	end
	-- under the page: only its fin goes round and round
	jaw.CF = CFrame.identity
	local t = now - st.Since
	local r, a = 6.5 * math.min(t * 1.6, 1), t * 2.3
	local side = V3(-st.D.Z, 0, st.D.X)
	local function on(w) return st.P + (st.D * sin(w) + side * (1 - cos(w))) * r end
	local p, q = on(a), on(a + 0.1)
	local d = (q - p).Magnitude > 0.01 and (q - p).Unit or st.D
	st.Swim, st.Way = p, d
	if t > 0.25 then
		local trail = {}
		for i = 0, 4 do trail[i + 1] = on(a - 0.1 - i * 0.24) + UP * 0.35 end
		s:Rope("Wake", trail, 1.3, 0.3, WHITE)
	end
	return CFrame.lookAt(p, p + d) * CF(0, -4.6 - 1.4 * math.max(1 - t * 3, 0), 0) * ANG(0, 0, rad(-9))
end

function STAR.Dino(s, st, now, dt)
	local j, G = st.Job, st.A.Groups
	local lean, high, bite, look = 0, 0, 0, 0
	local step = 0
	if j then
		local u = math.clamp((now - j.T0) / j.D, 0, 1)
		st.D = towards(st.D, j.Dir, dt * 12)
		st.P = j.From:Lerp(j.To, u)
		if u < 0.45 then
			step = sin(u / 0.45 * 4 * pi)
			high, lean = math.abs(step) * 1.2, rad(-10)
		else
			local v = (u - 0.45) / 0.55
			high, lean = 34 * v * (1 - v), rad(14) * cos(v * pi)
			step = 0.5 * sin(v * pi)
		end
		bite = rad(26) * u
		if u >= 1 then
			st.Job, st.Since = nil, now
			s:Ring(j.To, s.A.Dino.Radius, 0.4, WHITE, 3)
			s:Burst(j.To + UP, PAPER, 12, { Speed = 20, Up = 2.6, Size = 1, Life = 0.55 })
			for i = 0, 3 do s:Dust(j.To + V3(cos(i * pi / 2) * 6, 1, sin(i * pi / 2) * 6), 1, WHITE, 4.6) end
			s:Shake(0.8, 0.3, j.To)
			s:Sound("BookStomp", j.To)
			s:Sound("BookRoar", j.To)
		end
	else
		-- down in the knees, then it roars
		local t = now - st.Since
		if t < 0.2 then high = -1.3 * sin(t / 0.2 * pi) end
		local r = t > 0.1 and t < 0.75 and sin((t - 0.1) / 0.65 * pi) or 0
		look, bite = rad(20) * r, rad(38) * r + rad(4)
		lean = rad(2) * sin(now * 2)
	end
	G.LegL.CF, G.LegR.CF = ANG(rad(34) * step, 0, 0) * CF(0, math.max(-high, 0) * 0.8, 0), ANG(-rad(34) * step, 0, 0) * CF(0, math.max(-high, 0) * 0.8, 0)
	G.Head.CF = ANG(look, 0, 0)
	G.Jaw.CF = ANG(-bite, 0, 0)
	G.Tail.CF = ANG(-lean * 1.4, rad(16) * sin(now * 5), 0)
	return CFrame.lookAt(st.P, st.P + st.D) * CF(0, high, 0) * ANG(lean, 0, 0)
end

function STAR.Knight(s, st, now, dt)
	local j, G = st.Job, st.A.Groups
	local high, lean, gait, dip, rear = 0, 0, 0, 0, 0
	if j then
		local u = math.clamp((now - j.T0) / j.D, 0, 1)
		st.D = towards(st.D, j.Dir, dt * 20)
		st.P = j.From:Lerp(j.To, u)
		gait = now * 24
		high, lean = math.abs(sin(gait / 2)) * 1.1, rad(5) * sin(gait)
		dip = 1
		if now > (st.Puff or 0) then
			st.Puff = now + 0.07
			s:Dust(st.P - st.D * 4 + UP, 1, WHITE, 3.4)
			s:Burst(st.P - st.D * 3 + UP * 0.5, PAPER, 2, { Speed = 10, Up = 1.8, Size = 0.7, Life = 0.4 })
			s:Sound("BookGallop", st.P)
		end
		if u >= 1 then st.Job, st.Since, st.Turn = nil, now, st.D end
	else
		-- round on its hind legs, and it looks where the next one stands
		local t = math.max(now - st.Since, 0)
		local want = flat(s.Book and s.Book.Mid.Position - st.P or st.D)
		if want.Magnitude > 1 then
			if st.D:Dot(want.Unit) < -0.9 then st.D = (st.D + V3(st.D.Z, 0, -st.D.X) * 0.4).Unit end
			st.D = towards(st.D, want.Unit, dt * 9)
		end
		rear = t < 0.5 and sin(t / 0.5 * pi) or 0
		dip = math.max(1 - t * 5, 0)
	end
	local a, b = j and rad(42) * sin(gait) or rad(50) * rear, j and rad(42) * sin(gait + 2.4) or -rad(24) * rear
	G.LegF.CF, G.LegB.CF = ANG(a, 0, 0), ANG(b, 0, 0)
	G.Neck.CF = ANG(-rad(12) * dip + rad(3) * sin(now * 2.6), 0, 0)
	G.Rider.CF = ANG(-rad(10) * dip, 0, 0)
	G.Lance.CF = ANG(rad(48) * (1 - dip) + rad(8) * dip, -rad(10) * dip, 0)
	return CFrame.lookAt(st.P, st.P + st.D) * CF(0, high, 3.4) * ANG(lean + rad(30) * rear, 0, 0) * CF(0, 0, -3.4)
end

function STAR.Ship(s, st, now, dt)
	local G = st.A.Groups
	if st.Want then st.D = towards(st.D, st.Want, dt * 5) end
	local kick = math.max(1 - (now - (st.Kick or -9)) / 0.7, 0)
	G.Sail.CF = CF(0.5 * kick, 0, 0) * ANG(0, 0, rad(3) * sin(now * 1.3))
	G.Flag.CF = ANG(0, rad(16) * sin(now * 6), 0)
	return CFrame.lookAt(st.P, st.P + st.D) * CF(-1.6 * kick * kick, -0.9 + 0.5 * sin(now * 1.9), 0)
		* ANG(rad(3) * sin(now * 1.5), 0, rad(3) * sin(now * 1.9) + rad(11) * kick * kick)
end

function STAR.Volcano(s, st, now)
	local t = now - (st.Kick or -9)
	local fat = t < 0.6 and math.exp(-t * 6) * 0.12 * cos(t * 26) or 0
	st.Fat = 1 + fat
	if now > (st.Puff or 0) then
		st.Puff = now + 0.3
		s:Dust(st.P + V3(sin(now * 7), 12, cos(now * 5)), 1, t < 0.8 and INK or Color3.fromHex("b8a4b0"), t < 0.8 and 5 or 3.4)
	end
	return CFrame.lookAt(st.P, st.P + flat(s.Book and s.Book.Mid.Position - st.P or st.D).Unit) * CF(0, t < 0.5 and 0.35 * sin(now * 60) * (1 - t * 2) or 0, 0)
end

local BREATH = 0.35 -- seconds he breathes in before he blows again
function STAR.Wolf(s, st, now, dt)
	local j, G = st.Job, st.A.Groups
	local puff, lean = 1, 0
	if st.Want then st.D = towards(st.D, st.Want, dt * 8) end
	if j then
		local u = (now - j.T0) / j.D
		puff, lean = 1.7 - 0.8 * u, rad(-13) * math.min(u * 6, 1)
		local mouth = st.P + st.D * 7.5 + UP * 9.4
		local side = V3(-st.D.Z, 0, st.D.X)
		for i = 1, 4 do
			local a = rad((i - 2.5) * 16)
			local d = (st.D * cos(a) + side * sin(a))
			local pts = {}
			for q = 0, 7 do
				local far = math.clamp((u * 1.5 - i % 2 * 0.12) * s.A.Wolf.Long - q * 2.8, 0, s.A.Wolf.Long)
				local w = far * 0.26 - now * 9 + i * 2
				pts[q + 1] = mouth + d * far - UP * math.min(far * 0.3, 7) + (side * cos(w) + UP * sin(w)) * (0.5 + far * 0.05)
			end
			s:Rope("Wind" .. i, pts, 0.95, 0.12, i % 2 == 0 and FOAM or WHITE)
		end
		if now > (st.Puff or 0) then
			st.Puff = now + 0.05
			st.No = (st.No or 0) + 1
			local a = rad(((st.No * 0.618) % 1 - 0.5) * 56)
			local d = (st.D * cos(a) + side * sin(a))
			local p = st.P + d * (8 + (st.No * 0.37) % 1 * 14)
			p = V3(p.X, st.P.Y, p.Z)
			s:Cube(p + UP * (1.5 + st.No % 3), 0.9, PAPER[st.No % 3 + 1], 0.55, { V = d * 52 + UP * 7, G = 14, Spin = 3 })
			if st.No % 3 == 0 then s:Dust(p + UP, 1, WHITE, 3.6) end
		end
		if u >= 1 then
			st.Job, st.Since = nil, now
			for i = 1, 4 do s:Rope("Wind" .. i) end
		end
	else
		local t = math.clamp((now - st.Since) / BREATH, 0, 1)
		puff, lean = 0.9 + 0.75 * smooth(t), rad(9) * smooth(t)
	end
	G.Cheeks.CF = CF(0, 0, 0.9 * (1.3 - puff)) -- (they come out as he fills up)
	G.Head.CF = ANG(-lean * 0.5, 0, 0)
	st.Fat = 0.97 + 0.05 * puff
	return CFrame.lookAt(st.P, st.P + st.D) * ANG(lean, 0, 0)
end

local function star(s, b, now, dt)
	local st = b.Star
	if not st then return end
	local e = math.clamp((now - b.PopAt) / RISE, 0, 1)
	if now < b.PopAt then
		st.A.CF = nil
		return
	end
	-- (piloted it stays in the page until it is called)
	local calm = s.Model:GetAttribute("Piloting") and now >= (st.Till or 0)
	st.Out = math.clamp((st.Out or 1) + (calm and -dt / 0.2 or dt / 0.12), 0, 1)
	if st.Out <= 0 then
		if st.A.CF then
			st.A.CF = nil
			s:Rope("Wake")
		end
		return
	end
	local cf = STAR[st.Kind](s, st, now, dt)
	local up = b.Down and 1 - math.clamp((now - b.Down) / FOLD, 0, 1) or b.Gone and 1 - math.clamp((now - b.Gone) / FOLD, 0, 1) or 1
	local k = math.min(e < 1 and back(e) or 1, up, st.Out)
	st.A.Size = (st.Fat or 1) * math.max(k, 0)
	st.A.CF = k < 1 and cf * ANG(-pi / 2 * (1 - k), 0, 0) or cf
end

---------------------------------------------------------------- what the act says
local function hero(s, a, b, seconds)
	local st = s.Book and s.Book.Star
	if not st or st.Kind ~= a and st.Kind ~= b then return nil end
	if s.Model:GetAttribute("Piloting") then -- out of the page: out of the last letter that fell
		st.Till = s.At + seconds + 0.5
		local l = s.Abc and s.Abc.Last
		if l and (a == "Shark") then st.P, st.Swim = l.P + l.D * 7, nil end
	end
	return st
end
local function read(s) -- the little page jumps, and he looks up
	s:Play("Read", 0.45, function() end)
end
local function dirTo(st, to)
	local d = flat(to - st.P)
	return d.Magnitude > 1 and d.Unit or st.D
end

function Show.On.Leap(s, to, seconds)
	read(s)
	local st = hero(s, "Shark", "Dino", seconds)
	if not st then return end
	if st.Kind == "Shark" and st.Swim then st.P, st.D = st.Swim, st.Way end
	st.Job = { From = st.P, To = to, T0 = s.At, D = seconds, Dir = dirTo(st, to) }
end

function Show.On.Charge(s, from, to, seconds)
	read(s)
	local st = hero(s, "Knight", nil, seconds)
	if not st then return end
	st.P = from
	st.Job = { From = from, To = to, T0 = s.At, D = seconds, Dir = dirTo(st, to) }
	s:Sound("BookHorn", from)
	s:Shake(0.3, seconds, to)
end

local function land(s, kind, at)
	s:Sound("BookBoom", at)
	s:Ring(at, kind == "Ship" and 6 or 5.5, 0.3, kind == "Ship" and WHITE or LAVA, 1.8)
	s:Burst(at + UP * 0.6, kind == "Ship" and { WHITE, FOAM, INK } or { LAVA, GOLD, INK }, 5, { Speed = 16, Up = 2.4, Size = 0.85, Life = 0.45 })
	s:Dust(at + UP, 1, kind == "Ship" and WHITE or INK, 3.6)
end

function Show.On.Volley(s, from, points, fall, gap)
	read(s)
	local st = hero(s, "Ship", "Volcano", 0.6)
	if not st then return end
	local mid = Vector3.zero
	for _, p in ipairs(points) do mid += p / #points end
	local kind = st.Kind
	local d = dirTo(st, mid)
	st.Kick = s.At
	if kind == "Ship" then
		st.Want = V3(d.Z, 0, -d.X) -- (her guns look to her right)
	else
		s:Sound("BookErupt", from)
		s:Shake(0.45, 0.3, from)
		s:Burst(from + UP * 11, { LAVA, GOLD }, 8, { Speed = 17, Up = 4, Size = 0.9, Life = 0.7, Ground = from.Y })
	end
	for i, p in ipairs(points) do
		s:Later((i - 1) * gap, function()
			local a = from + UP * 11
			if kind == "Ship" then
				local side = V3(-d.Z, 0, d.X)
				a = st.P + d * 5.5 + side * ((i % 3 - 1) * 4) + UP * 2.4
				s:Sound("BookGun", a)
				s:Dust(a + d * 1.5, 1, WHITE, 3)
				s:Spark(a + d, 2, GOLD, 1.6)
			end
			local far = (p - a).Magnitude
			s:Throw(kind == "Ship" and "Ball" or "Rock", { a, p }, { 0, fall }, { 0, kind == "Ship" and 2 + far * 0.12 or 9 + far * 0.2 }, {
				Radius = 1, Studs = kind == "Ship" and 1.25 or 1.35, OnEnd = function(at) land(s, kind, at) end })
		end)
	end
end

function Show.On.Blow(s, to, seconds)
	read(s)
	local st = hero(s, "Wolf", nil, seconds)
	if not st then return end
	st.Want = dirTo(st, to)
	st.Job = { T0 = s.At, D = seconds }
	s:Sound("BookBlow", st.P)
	s:Shake(0.3, seconds, st.P + st.D * 20)
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	if s.Book then
		book(s, s.Book, now)
		star(s, s.Book, now, dt)
	end
	words(s, now)
	for i = #s.Shut, 1, -1 do
		local b = s.Shut[i]
		book(s, b, now)
		star(s, b, now, dt)
		if now - b.Gone >= SHUT then
			s:Dust(b.Mid.Position + UP, 4, WHITE, 5)
			free(s, b)
			table.remove(s.Shut, i)
		end
	end

	-- the worm: his eyes run along the lines, and up when somebody jumps out of the book
	local said = s.Plays.Read and math.clamp((now - s.Plays.Read.T0) / s.Plays.Read.D, 0, 1)
	local up = said and sin(said * pi) or 0
	local line = now * 0.9 % 1
	local along = line < 0.85 and -1 + 2 * line / 0.85 or 1 - 2 * (line - 0.85) / 0.15
	g.Pupils.CF = CF(0.13 * f * along * (1 - up), (-0.09 + 0.2 * up) * f, 0)
	g.Neck.CF = CF(0, 0.12 * f * up, 0) * ANG(rad(4) * up - rad(5) * (1 - up), 0, rad(3) * sin(now * 1.4))
	g.Face.CF = ANG(rad(-7) * (1 - up), rad(-6) * along * (1 - up), rad(4) * sin(now * 1.4 + 1))
	g.Cap.CF = ANG(0, 0, rad(-5) * up + rad(3) * sin(now * 1.4 - 0.6))
	g.Tail.CF = ANG(0, rad(18) * sin(now * 3.2), 0)
	-- the page he turns, and what stands on it
	local flip = s.Plays.Flip and math.clamp((now - s.Plays.Flip.T0) / s.Plays.Flip.D, 0, 1)
	g.Leaf.Size = flip and 1 or 0
	g.Leaf.CF = ANG(0, 0, pi * smooth(flip or 0) * 0.96)
	local lie = flip and math.max(1 - flip * 5, (flip - 0.75) * 4, 0) or 1
	g.Mini.CF = CF(0, 0.35 * f * up, 0) * ANG(pi / 2 * (1 - lie) - rad(10) * up, 0, rad(7) * up * sin(now * 20))
end

function Show.Cleanup(s)
	for _, b in ipairs(s.Shut) do free(s, b) end
	if s.Book then free(s, s.Book) end
	if s.Abc then gone(s, s.Abc) end
	for _, w in ipairs(s.Words) do gone(s, w) end
	if s.Finger then s:Free(s.Finger) end
	s.Shut, s.Book, s.Words, s.Abc, s.Finger = {}, nil, {}, nil, nil
end

return Show
