-- Pop-Up Book (Shared.Turrets.PopUpBook): a book as big as the field lies open in front of the castle, on the page of the wave
-- (Act.Pages by its number), up over the building when that is where most of them hover, and whoever lives on that page fights:
--   Shark    leaps on the thickest crowd                   Ship     a broadside: five cannonballs on five of them
--   Knight   charges from one edge to the other            Volcano  a handful of burning rocks
--   Dino     walks to the thickest crowd and stomps        Wolf     blows at them, a cone as long as the book
-- State: Page (a word of Act.Pages), Book = the middle of the book's near edge, looking along its spine (nil: shut).
-- Shows: Open(where, which way, seconds); Leap(where to, seconds) for the shark and the dinosaur; Volley(where, a point for each, seconds one falls, seconds
--   between two); Charge(from, to, seconds); Blow(where to, seconds).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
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

local function leap(t, list, L)
	local to = thick(t, list, L.Pack, L.Least)
	to = paper(t, to)
	local seconds = math.clamp(flat(to - t.At).Magnitude / L.Speed, L.Least, L.Most)
	t.At = to
	t:Show("Leap", to, seconds)
	local spend = t:Budget(t.A.Every)
	t:Later(seconds, function() t:Blast(to + UP, L.Radius, spend, { From = to }) end)
end
function PAGE.Shark(t, list) leap(t, list, t.A.Shark) end
function PAGE.Dino(t, list) leap(t, list, t.A.Dino) end

local function volley(t, list, L, kind)
	local shot = t:Shot(t:Budget(t.A.Every))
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
	table.insert(t.Runs, { Way = { a, b }, Far = (b - a).Magnitude, At = 0, T0 = now, Shot = t:Shot(t:Budget(A.Every)), Hit = {} })
end

function PAGE.Wolf(t, list)
	local L = t.A.Wolf
	local to = thick(t, list, 12, 0.3)
	local dir = flat(to - t.At)
	dir = dir.Magnitude > 1 and dir.Unit or -t.Book.Dir
	t:Show("Blow", to, L.Seconds)
	local spend, from = t:Budget(t.A.Every), t.At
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

return PopUpBook
