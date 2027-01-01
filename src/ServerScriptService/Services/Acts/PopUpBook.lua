-- Pop-Up Book (Shared.Turrets.PopUpBook): a book as big as the field lies open in front of the castle, on the page of the wave
-- (Act.Pages by its number), up over the building when that is where most of them hover, and whoever lives on that page fights:
--   Shark    leaps on the thickest crowd                   Ship     a broadside: five cannonballs on five of them
--   Knight   charges from one edge to the other            Volcano  a handful of burning rocks
--   Dino     walks to the thickest crowd and stomps        Wolf     blows at them, a cone as long as the book
-- State: Page (a word of Act.Pages), Book = the middle of the book's near edge, looking along its spine (nil: shut).
-- Shows: Open(where, which way, seconds); Leap(where to, seconds) for the shark and the dinosaur; Volley(where, a point for each, seconds one falls, seconds
--   between two); Charge(from, to, seconds); Blow(where to, seconds).
-- Piloted (Act.Pilot): the pilot is the finger that reads. The page's word stands on it in letters as tall as houses, in a winding row through the crowd; a
-- letter the finger runs into falls over that way, flat on whoever stands there, and knocks over the next. When they all lie, whoever the word names
-- jumps out with what the letters have put by. Then the next word stands up.
-- Shows: Word(a point for each letter); Fall(which ones, which way each, one after the other); Finger(from, to, seconds); Hush(): letters and finger gone.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local V3 = Vector3.new
local UP = Vector3.yAxis
local PopUpBook = {}

local function flat(v) return V3(v.X, 0, v.Z) end

local function page(t, n)
	local P = t.A.Pages
	t.Page = P[(n - 1) % #P + 1]
	t:Set("Page", t.Page)
	t.At = nil
	t.Wait = t.Book and t.A.Turn or 0
end

function PopUpBook.Start(t)
	t.Idle, t.Laid, t.Runs, t.Wait = 0, -99, {}, 0
	page(t, 1)
end
function PopUpBook.WaveStart(t, n) page(t, n) end

-- in front of the wall, or, for those who hover over its own building, up there with its middle under them
local function open(t, now, aim)
	local A = t.A
	local dir = flat(aim - t.Foot)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local up = ActAim.Over(t, aim)
	local from = up and V3(aim.X, t.Foot.Y, aim.Z) - dir * (A.Deep / 2) or t:Edge(dir) + dir
	t.Book = { From = from, Dir = dir, Side = V3(-dir.Z, 0, dir.X), Up = up }
	t.Laid, t.At, t.Wait = now, nil, 0
	t:Set("Book", CFrame.lookAt(from, from + dir))
	t:Show("Open", from, dir, A.Open)
end

-- the page under a point
local function paper(t, p)
	return t.Book and t.Book.Up and V3(p.X, t.Book.From.Y, p.Z) or t:Ground(p.X, p.Z)
end
-- a place on the page: studs to the right of the spine, studs from the near edge
local function spot(t, u, v)
	return paper(t, t.Book.From + t.Book.Side * u + t.Book.Dir * v)
end
local function on(t, p)
	local d = p - t.Book.From
	return d:Dot(t.Book.Side), d:Dot(t.Book.Dir)
end
local function within(t, p, more)
	local u, v = on(t, p)
	if t.Book.Up and p.Y < t.Book.From.Y then return false end -- (those on foot under it aren't on the page)
	return math.abs(u) < t.A.Wide / 2 + more and v > -4 and v < t.A.Deep + more
end

local function readers(t)
	local list, off = {}, 0
	for _, m in ipairs(t:Seen()) do
		if within(t, m.Position, 2) then table.insert(list, m) else off += 1 end
	end
	return list, off
end

-- the middle of the thickest crowd on the page, where it will be then; a gunner says it themselves
local function thick(t, list, r, seconds)
	if t.Wish then return t.Wish end
	local best, bestN
	for i = 1, #list, math.max(1, math.floor(#list / 25)) do
		local m, n = list[i], 0
		for _, o in ipairs(list) do
			if flat(o.Position - m.Position).Magnitude < r then n += o.Data.IsBoss and 5 or 1 end
		end
		if not best or n > bestN then best, bestN = m, n end
	end
	return best and ActAim.Lead(best, seconds)
end

---------------------------------------------------------------- who lives on the pages
local PAGE = {}

-- what the page's own move may spend (a pilot: what has been put by)
local function purse(t) return t.Own or t:Budget(t.A.Every) end

local function leap(t, list, L)
	local to = thick(t, list, L.Pack, L.Least)
	to = paper(t, to)
	local seconds = math.clamp(flat(to - t.At).Magnitude / L.Speed, L.Least, L.Most)
	t.At = to
	t:Show("Leap", to, seconds)
	local spend = purse(t)
	t:Later(seconds, function() t:Blast(to + UP, L.Radius, spend, { From = to }) end)
end
function PAGE.Shark(t, list) leap(t, list, t.A.Shark) end
function PAGE.Dino(t, list) leap(t, list, t.A.Dino) end

local function volley(t, list, L, kind)
	local shot = t:Shot(purse(t))
	local prey, points = {}, {}
	for _, m in ipairs(list) do
		if not t.Wish or flat(m.Position - t.Wish).Magnitude < 11 then table.insert(prey, m) end
	end
	t.Rng:Shuffle(prey)
	for i = 1, L.Count do
		local m = prey[(i - 1) % math.max(#prey, 1) + 1]
		local p = m and ActAim.Lead(m, L.Fall + (i - 1) * L.Gap) or t.Wish
		if i > #prey then p += V3(t.Rng:NextNumber(-5, 5), 0, t.Rng:NextNumber(-5, 5)) end
		points[i] = paper(t, p)
	end
	t:Show("Volley", t.At, points, L.Fall, L.Gap)
	for i, p in ipairs(points) do
		t:Later(L.Fall + (i - 1) * L.Gap, function()
			t:Blast(p + UP, L.Radius, shot.Total / L.Count, { Shot = shot, From = t.At, Kind = kind })
			if i == L.Count then t:Done(shot) end
		end)
	end
end
function PAGE.Ship(t, list) volley(t, list, t.A.Ship) end
function PAGE.Volcano(t, list) volley(t, list, t.A.Volcano, "Fire") end

function PAGE.Knight(t, list, now)
	local A, L = t.A, t.A.Knight
	local to = thick(t, list, L.Width, 0.35)
	local a = t.At
	local u, v = on(t, a)
	local tu, tv = on(t, to)
	local du, dv = tu - u, tv - v
	if math.abs(du) + math.abs(dv) < 3 then du, dv = -u, A.Deep / 2 - v end
	-- through them and on to the edge
	local far = math.huge
	if du ~= 0 then far = math.min(far, ((du > 0 and 1 or -1) * (A.Wide / 2 - 4) - u) / du) end
	if dv ~= 0 then far = math.min(far, ((dv > 0 and A.Deep - 4 or 1) - v) / dv) end
	far = math.max(far, 0)
	local b = spot(t, u + du * far, v + dv * far)
	if flat(b - a).Magnitude < L.Least then -- (he stands at the edge already: right across to the other side)
		b = spot(t, u > 0 and -A.Wide / 2 + 4 or A.Wide / 2 - 4, math.clamp(tv, 1, A.Deep - 6))
	end
	local seconds = flat(b - a).Magnitude / L.Speed
	t.At = b
	t:Show("Charge", a, b, seconds)
	table.insert(t.Runs, { Way = { a, b }, Far = (b - a).Magnitude, At = 0, T0 = now, Shot = t:Shot(purse(t)), Hit = {} })
end

function PAGE.Wolf(t, list)
	local L = t.A.Wolf
	local to = thick(t, list, 12, 0.3)
	local dir = flat(to - t.At)
	dir = dir.Magnitude > 1 and dir.Unit or -t.Book.Dir
	t:Show("Blow", to, L.Seconds)
	local spend, from = purse(t), t.At
	for i = 1, L.Puffs do
		t:Later(L.Seconds * i / L.Puffs, function()
			local hit = {}
			for _, m in ipairs(t:Seen()) do
				local d = flat(m.Position - from)
				if d.Magnitude < L.Long and (d.Magnitude < 5 or math.deg(math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))) < L.Angle) then table.insert(hit, m) end
			end
			t:Share(hit, spend / L.Puffs, { From = from })
		end)
	end
end

---------------------------------------------------------------- reading
function PopUpBook.Act(t, now)
	local A = t.A
	local aim = ActAim.Thick(t, 14)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	t.Wish = t:Manned()
	if not t.Book then
		open(t, now, aim)
		return A.Open
	end
	if t.Wait > 0 then
		local s = t.Wait
		t.Wait = 0
		return s
	end
	local list, off = readers(t)
	if (#list == 0 or off > #list * 3 or t.Wish and not within(t, t.Wish, 0)) and now - t.Laid > (#list == 0 and A.Soon or A.Again) then
		open(t, now, aim)
		return A.Open
	end
	if #list == 0 then return nil end
	if not t.At then t.At = spot(t, A.Home[t.Page][1], A.Home[t.Page][2]) end
	PAGE[t.Page](t, list, now)
	return A.Every
end

function PopUpBook.Step(t, now)
	local L = t.A.Knight
	for i = #t.Runs, 1, -1 do
		local s = t.Runs[i]
		local d = math.min((now - s.T0) * L.Speed, s.Far)
		local a, b = ActPath.At(s.Way, s.At), ActPath.At(s.Way, d)
		s.At = d
		for _, m in ipairs(t:Along(a + UP * 2, b + UP * 2, L.Width)) do
			if not s.Hit[m] then
				s.Hit[m] = true
				local far = t.Wish and flat(m.Position - t.Wish).Magnitude > 13 and 0.05 or 1
				t:Hurt(m, s.Shot.Total / (m.Data.IsBoss and 1.5 or t.A.Full * 0.5) * far, { Shot = s.Shot, From = a })
			end
		end
		if d >= s.Far then
			t:Done(s.Shot)
			table.remove(t.Runs, i)
		end
	end
	if t.Book and now > t.Idle then
		t.Book, t.At = nil, nil
		t:Set("Book", nil)
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
PopUpBook.Pilot = Pilot

-- t.Story = { X, Z = the finger (studs from the foot), List = { { X, Z, P, Down } } the letters that stand, Left = so many of them, Since, No, Wait = not before
--   then, Lands = when the last that falls lies, Lay = when they all do, Saved = seconds for the one who jumps out, Look, Tell, Said, Page, Book }
function Pilot.Start(t, p)
	t.Story = { X = p.X, Z = p.Y, No = 0, Wait = 0, Saved = 0, Look = 0, Tell = 0, Page = t.Page, Book = t.Book }
	p:Due(t)
end

local function tip(t, F) return paper(t, V3(t.Foot.X + F.X, 0, t.Foot.Z + F.Z)) end

-- the page's word stands up, through the crowd
local function stand(t, F, list, now)
	local L = t.A.Pilot.Letters
	local points = {}
	for i = 1, #list, math.max(1, math.floor(#list / 40)) do
		local u, v = on(t, list[i].Position)
		table.insert(points, { u, v })
	end
	F.No += 1
	local n = #t.Page
	local where = PilotMoves.Letters(n, points, L, F.No % 3 > 0 and 2 + F.No % (n - 2) or nil) -- (every third word without a corner)
	F.List, F.Left, F.Since, F.Lay = {}, n, now, nil
	local at = {}
	for i, w in ipairs(where) do
		at[i] = spot(t, w[1], w[2])
		F.List[i] = { X = at[i].X - t.Foot.X, Z = at[i].Z - t.Foot.Z, P = at[i] }
	end
	t:Show("Word", at)
end

local function good(t, n, share)
	local P = t.A.Pilot
	return math.min(n / math.clamp(#(readers(t)) * share, 1, P.Most), 1)
end

-- a letter lies. push = { Shot } what all those earn that fell with it: together they count as one that hits many
local function slam(t, p, F, l, dir, push, last)
	if t.Story ~= F then
		if push.Shot then t:Done(push.Shot) push.Shot = nil end
		return
	end
	local P = t.A.Pilot
	local L = P.Letters
	local list = t:Along(l.P + UP * 2, l.P + dir * L.Tall + UP * 2, L.Broad)
	if #list > 0 then
		local due = t:Budget(p:Due(t))
		local save = math.clamp(P.SaveMost - F.Saved, 0, due * P.Save)
		F.Saved += save
		if push.Shot then t:Feed(push.Shot, due - save) else push.Shot = t:Shot(due - save) end
		t:Share(list, push.Shot.Left, { Shot = push.Shot, From = l.P })
	end
	if last and push.Shot then
		t:Done(push.Shot)
		push.Shot = nil
	end
	p:Score(good(t, #list, P.Share) ^ P.Strict, P.Score.Letter)
end

-- whoever the word names jumps out, where the finger points if anybody is there
local function jump(t, p, F, now)
	local P = t.A.Pilot
	F.List, F.Lay, F.Wait = nil, nil, now + P.Again
	local list = readers(t)
	if #list == 0 then return end
	local at = tip(t, F)
	t.Wish = #t:Near(at, P.Near) > 0 and at or nil
	local to = thick(t, list, P.Near, 0.4)
	t.Wish = to
	if t.Page == "Shark" or t.Page == "Dino" then t.At = F.Last else t.At = spot(t, t.A.Home[t.Page][1], t.A.Home[t.Page][2]) end
	p:Score(good(t, #t:Near(to, P.Near), P.Crush) ^ P.Strict, P.Score.Star)
	t.Own = t:Budget(p:Due(t)) + F.Saved
	F.Saved = 0
	PAGE[t.Page](t, list, now)
	t.Own, t.Wish, t.At = nil, nil, nil
end

function Pilot.Step(t, p, now, dt)
	local A, P, F = t.A, t.A.Pilot, t.Story
	local L = P.Letters
	t.Idle = now + A.Stay
	PilotMoves.Follow(F, p.X, p.Y, dt, P.Fly, P.Soft)
	t:Aim(tip(t, F))
	if F.Page ~= t.Page or F.Book ~= t.Book then -- (another page, or the book lies somewhere else: the letters went with the old one)
		if F.Page ~= t.Page then F.Wait = now + A.Turn end
		F.Page, F.Book, F.List, F.Lay = t.Page, t.Book, nil, nil
	end
	if F.List then
		local i, dx, dz = PilotMoves.Poke(F.List, F, F.X, F.Z, L)
		if i then
			local falls = PilotMoves.Topple(F.List, i, dx, dz, L)
			local which, dirs, push = {}, {}, {}
			for k, f in ipairs(falls) do
				local l, dir = F.List[f[1]], V3(f[2], 0, f[3])
				l.Down = true
				which[k], dirs[k] = f[1], dir
				t:Later((k - 1) * L.Next + L.Fall, function() slam(t, p, F, l, dir, push, k == #falls) end)
				F.Last = paper(t, l.P + dir * L.Tall * 0.6)
			end
			F.Left -= #falls
			t:Show("Fall", which, dirs)
			F.Lands = math.max(F.Lands or 0, now + (#falls - 1) * L.Next + L.Fall) -- (an earlier, longer row may still be falling)
			if F.Left == 0 then
				F.Lay = F.Lands + P.Beat
				p:Score(math.clamp((P.Slow - (F.Lands - F.Since)) / (P.Slow - P.Quick), 0, 1), P.Score.Word)
			end
		end
		if F.Lay and now >= F.Lay then jump(t, p, F, now) end
	end
	if now >= F.Look then
		F.Look = now + 0.15
		local list = t.Book and readers(t) or {}
		if F.List and F.Left == #F.List and now - F.Since > 1.5 then -- (nobody there any more, or nobody touches it)
			local near = now - F.Since > P.Stay and 0 or 1
			for _, l in ipairs(F.List) do if near == 1 and #t:Near(l.P, L.Tall) > 0 then near = 2 end end
			if near < 2 and #list > 0 then F.List, F.Wait = nil, now end
		end
		if not F.List and now >= F.Wait then
			if #list > 0 then
				stand(t, F, list, now)
			else
				local aim = ActAim.Thick(t, 14)
				if aim and (not t.Book or now - t.Laid > A.Soon) then
					open(t, now, aim)
					F.Book, F.Wait = t.Book, now + A.Open
				end
			end
		end
	end
	if now >= F.Tell then
		F.Tell = now + 0.2
		local at = tip(t, F)
		if not F.Said or (F.Said - at).Magnitude > 0.4 then
			t:Show("Finger", F.Said or at, at, 0.24)
			F.Said = at
		end
	end
end

function Pilot.Rest(t)
	if not t.Story then return end
	t.Story, t.At, t.Wish = nil, nil, nil
	t:Show("Hush")
end

return PopUpBook
