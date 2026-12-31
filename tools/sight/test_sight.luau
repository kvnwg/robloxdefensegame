--!nocheck
-- test_sight.luau: checks Util.TurretSight (D38, turrets need a clear line) outside Studio with Lune, using the game's
-- real GameConfig.Placement.Sight. Run from the repo root:
--   lune run tools/sight/test_sight.luau            (the cases, the ring check and the cost numbers)
-- Exits non-zero on a failure.
local process = require("@lune/process")
local L = require("../balance/loader")
local Sight = L.require(L.shared.Util.TurretSight)
local GameConfig = L.require(L.shared.Data.GameConfig)
local S = GameConfig.Placement.Sight

local fails, passes = 0, 0
local function check(name, ok, extra)
	if ok then
		passes += 1
		print("ok    " .. name)
	else
		fails += 1
		print("FAIL  " .. name .. (extra and ("  (" .. tostring(extra) .. ")") or ""))
	end
end

-- a CFrame stand-in: TurretSight reads only Position, XVector and ZVector (Roblox: CFrame.Angles(0, yaw, 0))
local function cf(x, y, z, yawDeg)
	local a = math.rad(yawDeg or 0)
	return {
		Position = { X = x, Y = y, Z = z },
		XVector = { X = math.cos(a), Y = 0, Z = -math.sin(a) },
		ZVector = { X = math.sin(a), Y = 0, Z = math.cos(a) },
	}
end
local function v3(x, y, z) return { X = x, Y = y, Z = z } end

-- Lune has no Random: a small seeded generator (Park-Miller) so every run checks the same scenes
local function newRng(seed)
	local s = seed % 2147483647
	if s <= 0 then s += 2147483646 end
	local r = {}
	function r:NextNumber(a, b)
		s = (s * 16807) % 2147483647
		local u = s / 2147483647
		if a == nil then return u end
		return a + (b - a) * u
	end
	function r:NextInteger(a, b)
		return a + math.min(b - a, math.floor(self:NextNumber() * (b - a + 1)))
	end
	return r
end

-- items as ItemCatalog leaves them (only what TurretSight reads)
local WALL = { Category = "Structure", Kind = "Wall" }
local ROOM = { Category = "Structure", Kind = "Room" }
local PLATFORM = { Category = "Structure", Kind = "Platform" }
local RING = { Category = "Structure", Kind = "Spikes", Round = true }
local ARCH = { Category = "Structure", Kind = "AxeArch",
	Solids = { { X = -5, Z = 0, W = 2, D = 2 }, { X = 5, Z = 0, W = 2, D = 2 } } }
-- an Epic fortress wall: 2 x 1 rooms of 11 studs, 8 tall (GameConfig.Placement.Fortress)
local FORT = { Category = "Structure", Kind = "Wall",
	Fortress = { Nx = 2, Nz = 1, Cell = 11, Deck = 8, Cells = { { X = -5.5, Z = 0, H = 8 }, { X = 5.5, Z = 0, H = 8 } } } }

local function fortCells(dead)
	local out = {}
	for i, c in ipairs(FORT.Fortress.Cells) do
		out[i] = { Index = i, X = c.X, Z = c.Z, Half = FORT.Fortress.Cell / 2, H = c.H, Dead = dead and dead[i] or false }
	end
	return out
end

-- a ground monster standing at (x, z): centre RootHeight above the ground, head 0.8 x that above the centre
local function monster(x, z, rootH, ground)
	ground = ground or 0
	local cy = ground + rootH
	return x, cy, z, cy + rootH * S.Head
end
local function sees(view, x, cy, z, hy) return Sight.Sees(view, x, cy, z, hy) end

-- the eye of a turret whose hitbox (4 x 5 x 4) stands with its bottom at y0
local function eyeAt(x, y0, z) return x, y0 + 2.5 + S.EyeUp, z end

---------------------------------------------------------------- cases
do -- 1. a tall wall between
	local wall = Sight.Piece("wall", cf(0, 3, 10), v3(8, 6, 1), WALL, "Wall")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local view = Sight.View(ex, ey, ez, { wall }, nil, 100)
	check("tall wall: a monster right behind it is hidden", not sees(view, monster(0, 20, 2.5)))
	check("tall wall: a monster to the side is seen", sees(view, monster(12, 20, 2.5)))
	check("tall wall: a monster in front of it is seen", sees(view, monster(0, 6, 2.5)))
	local f = Sight.FirstHit(view, 0, 2.5, 40)
	check("tall wall: a pierce line stops at its face (z 9.5)", f and math.abs(f * 40 - 9.5) < 0.05, f and f * 40)
end

do -- 2. a low wall the shot passes over (turret on a roof 8 up)
	local wall = Sight.Piece("wall", cf(0, 2, 10), v3(8, 4, 1), WALL, "Wall")
	local ex, ey, ez = eyeAt(0, 8, 0)
	local view = Sight.View(ex, ey, ez, { wall }, nil, 100)
	check("low wall, high turret: the shot passes over it", sees(view, monster(0, 30, 2.5)))
end

do -- 3. a ground turret behind a 4-stud wall: a 5-stud monster's head shows close behind it, not far away
	local wall = Sight.Piece("wall", cf(0, 2, 10), v3(8, 4, 1), WALL, "Wall")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local view = Sight.View(ex, ey, ez, { wall }, nil, 100)
	check("low wall: head over it at 15 studs", sees(view, monster(0, 15, 2.5)))
	check("low wall: hidden at 30 studs", not sees(view, monster(0, 30, 2.5)))
end

do -- 4. a roof turret over its own room
	local room = Sight.Piece("room", cf(0, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local ex, ey, ez = eyeAt(0, 8, 0)
	local mx, my, mz, mh = monster(0, 8, 2.5) -- hitting the room's wall from outside
	local blind = Sight.View(ex, ey, ez, { room }, nil, 100)
	check("roof turret: without the rule its own room hides the monster", not sees(blind, mx, my, mz, mh))
	local view = Sight.View(ex, ey, ez, { room }, Sight.Chain({ room }, room), 100)
	check("roof turret: shoots down past its own room", sees(view, mx, my, mz, mh))
end

do -- 5. a two-room stack: the turret on the top room shoots down past both
	local low = Sight.Piece("low", cf(0, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local top = Sight.Piece("top", cf(0, 12, 0), v3(12, 8, 12), ROOM, "Room")
	local pieces = { low, top }
	local chain = Sight.Chain(pieces, top)
	check("stack: the chain holds both rooms", chain[low] and chain[top])
	local ex, ey, ez = eyeAt(0, 16, 0)
	local mx, my, mz, mh = monster(0, 7.5, 2.5) -- hitting the lower room's wall
	check("stack: seen past both rooms", sees(Sight.View(ex, ey, ez, pieces, chain, 100), mx, my, mz, mh))
	check("stack: the lower room alone would hide it", not sees(Sight.View(ex, ey, ez, pieces, { [top] = true }, 100), mx, my, mz, mh))
	-- a room next to the stack is someone else's wall: it blocks
	local side = Sight.Piece("side", cf(0, 4, 12), v3(12, 8, 12), ROOM, "Room")
	check("stack: a neighbour room isn't part of the chain", not Sight.Chain({ low, top, side }, top)[side])
	local view = Sight.View(ex, ey, ez, { low, top, side }, Sight.Chain({ low, top, side }, top), 100)
	check("stack: the neighbour hides a monster right behind it", not sees(view, monster(0, 20, 2.5)))
	check("stack: ...but not one far behind it", sees(view, monster(0, 60, 2.5)))
end

do -- 6. a fortress with a fallen room
	local ex, ey, ez = eyeAt(0, 0, -20)
	local whole = Sight.Piece("fort", cf(0, 4, 0), v3(22, 8, 11), FORT, "Wall", fortCells())
	check("fortress: one box per standing room", #whole.Boxes == 2)
	local view = Sight.View(ex, ey, ez, { whole }, nil, 100)
	check("fortress: its right room hides a monster behind it", not sees(view, monster(5.5, 20, 2.5)))
	local broken = Sight.Piece("fort", cf(0, 4, 0), v3(22, 8, 11), FORT, "Wall", fortCells({ false, true }))
	local view2 = Sight.View(ex, ey, ez, { broken }, nil, 100)
	check("fortress: the right room fell, so that monster is seen", sees(view2, monster(5.5, 20, 2.5)))
	check("fortress: the left room still hides its monster", not sees(view2, monster(-5.5, 20, 2.5)))
	-- a room cut down to the deck is only that high
	local cells = fortCells()
	cells[2].H, cells[2].Deck = 12, true
	local tall = Sight.Piece("fort", cf(0, 6, 0), v3(22, 12, 11), FORT, "Wall", cells)
	check("fortress: a room cut down to the deck is deck high", tall.Boxes[2].Y1 - tall.Bottom == FORT.Fortress.Deck)
	-- a room stacked on its deck: the turret on that room shoots past the fortress
	local onTop = Sight.Piece("onTop", cf(5.5, 12, 0), v3(10, 8, 10), ROOM, "Room")
	local whole8 = Sight.Piece("fort", cf(0, 4, 0), v3(22, 8, 11), FORT, "Wall", fortCells())
	local chain = Sight.Chain({ whole8, onTop }, onTop)
	check("fortress: a room on its deck stands on it (chain)", chain[whole8] == true)
	local chain2 = Sight.Chain({ broken, onTop }, onTop)
	check("fortress: not over its fallen room", chain2[broken] == nil)
end

do -- 7. a turret inside a spiked ring shoots out over it
	local ring = Sight.Piece("ring", cf(0, 2, 0), v3(22, 4, 22), RING, "Spikes")
	check("spiked ring: no sight boxes", #ring.Boxes == 0)
	local ex, ey, ez = eyeAt(0, 0, 0)
	check("spiked ring: seen over it", sees(Sight.View(ex, ey, ez, { ring }, nil, 100), monster(0, 20, 2.5)))
end

do -- 8. a tall monster's head over a wall
	local wall = Sight.Piece("wall", cf(0, 2.5, 10), v3(8, 5, 1), WALL, "Wall")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local view = Sight.View(ex, ey, ez, { wall }, nil, 100)
	check("tall monster: its head shows over a 5-stud wall", sees(view, monster(0, 14, 5)))
	check("small monster: hidden there", not sees(view, monster(0, 14, 1.5)))
end

do -- 9. flyers
	local low = Sight.Piece("low", cf(0, 2, 10), v3(8, 4, 1), WALL, "Wall")
	local tall = Sight.Piece("tall", cf(0, 4, 10), v3(8, 8, 1), WALL, "Wall")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local fx, fy, fz = 0, 10, 30 -- hovering 10 up (8 + 2 x size)
	local fh = fy + 1.5 * S.FlyerHead
	check("flyer: seen above a low wall", sees(Sight.View(ex, ey, ez, { low }, nil, 100), fx, fy, fz, fh))
	check("flyer: hidden far behind a tall wall", not sees(Sight.View(ex, ey, ez, { tall }, nil, 100), fx, fy, fz, fh))
	check("flyer: seen right over the tall wall", sees(Sight.View(ex, ey, ez, { tall }, nil, 100), 0, 10, 12, 11.2))
end

do -- 10. platforms block with their deck only
	local plat = Sight.Piece("plat", cf(0, 3.5, 10), v3(12, 7, 12), PLATFORM, "Platform")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local view = Sight.View(ex, ey, ez, { plat }, nil, 100)
	check("platform: the shot passes under its deck", sees(view, monster(0, 22, 2.5)))
	check("platform: a flyer over it is behind the deck", not sees(view, 0, 10, 12, 11.2))
end

do -- 11. axe arches block with their legs only
	local arch = Sight.Piece("arch", cf(0, 5, 10), v3(12, 10, 2), ARCH, "AxeArch")
	local ex, ey, ez = eyeAt(0, 0, 0)
	local view = Sight.View(ex, ey, ez, { arch }, nil, 100)
	check("arch: two leg boxes", #arch.Boxes == 2)
	check("arch: seen through the opening", sees(view, monster(0, 20, 2.5)))
	check("arch: hidden behind a leg", not sees(view, monster(10, 20, 2.5)))
end

do -- 12. turrets never block; the eye inside a box never blocks
	check("a turret makes no sight boxes", Sight.Mode({ Category = "Turret" }, "Turret") == false)
	local room = Sight.Piece("room", cf(0, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local view = Sight.View(0, 3.5, 0, { room }, nil, 100)
	check("an eye inside a box isn't blocked by it", view.Count == 0 and sees(view, monster(0, 30, 2.5)))
end

do -- 12b. Sight.Joined (off by default): a turret on a room also shoots past the rooms joined to it
	local a = Sight.Piece("a", cf(0, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local b = Sight.Piece("b", cf(12, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local far = Sight.Piece("far", cf(40, 4, 0), v3(12, 8, 12), ROOM, "Room")
	local tall = Sight.Piece("tall", cf(-12, 10, 0), v3(12, 20, 12), ROOM, "Room") -- taller than the eye
	local all = { a, b, far, tall }
	check("joined: off by default", S.Joined ~= true and not Sight.Chain(all, a, 11.5)[b])
	S.Joined = true
	local set = Sight.Chain(all, a, 11.5)
	S.Joined = false
	check("joined: on, the room beside it counts", set[b] == true)
	check("joined: on, a room 40 studs away doesn't", set[far] == nil)
	check("joined: on, a joined room taller than the eye doesn't", set[tall] == nil)
end

do -- 13. who throws over walls (Lob) and who doesn't, and that the quirk tags say so. Old turrets: the Mortars. New ones: Act.Lob, and one
	-- whose own tag already says it (Act.NoLobTag) needs no second
	local ItemCatalog = L.require(L.shared.Util.ItemCatalog)
	local TurretPower = L.require(L.shared.Util.TurretPower)
	local lobbing, wrong, untagged = 0, {}, {}
	local function look(item)
		if item.Category ~= "Turret" then return end
		local should = item.Act and item.Act.Lob == true or not item.Act and item.Role == "Mortar"
		if (item.Lob == true) ~= should then table.insert(wrong, item.Id) end
		if not should then return end
		lobbing += 1
		local has = item.Act and item.Act.NoLobTag
		for _, q in ipairs(TurretPower.Quirks(item)) do
			if q.Label == "LOBS" or q.Label == "OVER WALLS" then has = true end
		end
		if not has then table.insert(untagged, item.Id) end
	end
	for _, item in ipairs(ItemCatalog.All) do look(item) end
	for _, item in pairs(ItemCatalog.Old) do look(item) end
	check(("those that throw over walls do, no other (%d do) %s"):format(lobbing, table.concat(wrong, " ")), lobbing > 0 and #wrong == 0)
	check("their quirk tags say so " .. table.concat(untagged, " "), #untagged == 0)
	check("a spiked ring, launch pad, bell and brazier never block",
		Sight.Mode({ Category = "Structure" }, "Spikes") == false and Sight.Mode({ Category = "Structure" }, "LaunchPad") == false
			and Sight.Mode({ Category = "Structure" }, "Bell") == false and Sight.Mode({ Category = "Structure" }, "Brazier") == false)
end

---------------------------------------------------------------- the ring shows the server's rule
local rng = newRng(19)
local function scene(seed)
	local r = newRng(seed)
	local pieces = {}
	for i = 1, 6 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 45)
		local yaw = r:NextNumber(0, 360)
		local kind = r:NextInteger(1, 3)
		if kind == 1 then
			local h = r:NextNumber(2, 9)
			table.insert(pieces, Sight.Piece(i, cf(math.cos(a) * d, h / 2, math.sin(a) * d, yaw), v3(r:NextNumber(4, 14), h, 1), WALL, "Wall"))
		elseif kind == 2 then
			table.insert(pieces, Sight.Piece(i, cf(math.cos(a) * d, 4, math.sin(a) * d, yaw), v3(12, 8, 12), ROOM, "Room"))
		else
			table.insert(pieces, Sight.Piece(i, cf(math.cos(a) * d, 4, math.sin(a) * d, yaw), v3(22, 8, 11), FORT, "Wall",
				fortCells({ r:NextNumber() < 0.5, false })))
		end
	end
	return pieces
end

do
	local R = S.Ring
	local agree, total, bad = 0, 0, nil
	for seed = 1, 30 do
		local pieces = scene(seed)
		local eyeY = seed % 3 == 0 and 11.5 or 3.5 -- every third scene: a turret on a roof 8 up (ground stays 0)
		local view = Sight.View(0, eyeY, 0, pieces, nil, 80)
		for _ = 1, 400 do
			local th = rng:NextNumber(-math.pi, math.pi)
			local s = rng:NextNumber(1, 80)
			local list = Sight.BlindAt(view, th, 80, R.CentreY, R.HeadY, 0)
			local inBlind, edge = false, false
			for _, iv in ipairs(list) do
				if s >= iv[1] and s <= iv[2] then inBlind = true end
				if math.abs(s - iv[1]) < 0.02 or math.abs(s - iv[2]) < 0.02 then edge = true end
			end
			if not edge then
				local x, z = math.cos(th) * s, math.sin(th) * s
				local seen = Sight.Sees(view, x, R.CentreY, z, R.HeadY)
				total += 1
				if seen ~= inBlind then
					agree += 1
				elseif not bad then
					bad = ("seed %d th %.3f s %.2f ring %s server %s"):format(seed, th, s, tostring(inBlind), tostring(seen))
				end
			end
		end
	end
	check(("ring = server rule at %d random points"):format(total), agree == total, bad)
end

do -- the drawn triangles cover the blind area (area check) and stay within the budget
	local R = S.Ring
	local worst = 0
	local maxTris = 0
	for seed = 31, 50 do
		local pieces = scene(seed)
		local view = Sight.View(0, 3.5, 0, pieces, nil, 70)
		local tris = Sight.Shade(view, 70, 0)
		maxTris = math.max(maxTris, #tris)
		local area = 0
		for _, t in ipairs(tris) do
			area += math.abs((t[3] - t[1]) * (t[6] - t[2]) - (t[5] - t[1]) * (t[4] - t[2])) / 2
		end
		local n, sum = 3600, 0
		for i = 0, n - 1 do
			local th = -math.pi + (i + 0.5) / n * math.pi * 2
			for _, iv in ipairs(Sight.BlindAt(view, th, 70, R.CentreY, R.HeadY, R.MinLength)) do
				sum += (iv[2] ^ 2 - iv[1] ^ 2) / 2 * (math.pi * 2 / n)
			end
		end
		local err = sum > 1 and math.abs(area - sum) / sum or math.abs(area - sum)
		worst = math.max(worst, err)
	end
	do -- walls on every side: blind all the way round (the shading must close its circle)
		local box = {
			Sight.Piece("n", cf(0, 4, -10), v3(22, 8, 1), WALL, "Wall"), Sight.Piece("s", cf(0, 4, 10), v3(22, 8, 1), WALL, "Wall"),
			Sight.Piece("w", cf(-10, 4, 0), v3(1, 8, 22), WALL, "Wall"), Sight.Piece("e", cf(10, 4, 0), v3(1, 8, 22), WALL, "Wall"),
		}
		local view = Sight.View(0, 3.5, 0, box, nil, 60)
		local tris = Sight.Shade(view, 60, 0)
		local area = 0
		for _, t in ipairs(tris) do
			area += math.abs((t[3] - t[1]) * (t[6] - t[2]) - (t[5] - t[1]) * (t[4] - t[2])) / 2
		end
		local n, sum = 3600, 0
		for i = 0, n - 1 do
			local th = -math.pi + (i + 0.5) / n * math.pi * 2
			for _, iv in ipairs(Sight.BlindAt(view, th, 60, R.CentreY, R.HeadY, R.MinLength)) do
				sum += (iv[2] ^ 2 - iv[1] ^ 2) / 2 * (math.pi * 2 / n)
			end
		end
		check(("walled in: shading closes the circle (area %.0f of %.0f)"):format(area, sum), math.abs(area - sum) / sum < 0.03)
	end
	check(("ring shading area within 3%% of the blind area (worst %.2f%%)"):format(worst * 100), worst < 0.03)
	check(("ring shading at most %d triangles (most %d)"):format(S.Ring.MaxTriangles, maxTris), maxTris <= S.Ring.MaxTriangles)
end

---------------------------------------------------------------- cost: 300 monsters, 12 turrets, 12 structures
do
	local r = newRng(7)
	local pieces = {}
	for i = 1, 12 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(10, 60)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local pick = i % 3
		if pick == 0 then
			table.insert(pieces, Sight.Piece(i, cf(x, 3, z, r:NextNumber(0, 360)), v3(12, 6, 1), WALL, "Wall"))
		elseif pick == 1 then
			table.insert(pieces, Sight.Piece(i, cf(x, 4, z, r:NextNumber(0, 360)), v3(12, 8, 12), ROOM, "Room"))
		else
			table.insert(pieces, Sight.Piece(i, cf(x, 4, z, r:NextNumber(0, 360)), v3(22, 8, 11), FORT, "Wall", fortCells()))
		end
	end
	local turrets = {}
	for i = 1, 12 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 50)
		local range = ({ 40, 60, 95, 140 })[i % 4 + 1]
		table.insert(turrets, { X = math.cos(a) * d, Z = math.sin(a) * d, Range = range })
	end
	local monsters = {}
	for i = 1, 300 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(5, 160)
		table.insert(monsters, { math.cos(a) * d, 2.5, math.sin(a) * d, 4.5 })
	end
	local t0 = os.clock()
	local views = {}
	for i, t in ipairs(turrets) do
		views[i] = Sight.View(t.X, 3.5, t.Z, pieces, nil, t.Range * S.Margin + 8)
	end
	local buildMs = (os.clock() - t0) * 1000 / #turrets
	local passes, tests0, inRangeTotal, seenTotal = 0, Sight.Tests, 0, 0
	t0 = os.clock()
	for _ = 1, 50 do
		for i, t in ipairs(turrets) do
			passes += 1
			local v = views[i]
			for _, m in ipairs(monsters) do
				local dx, dz = m[1] - t.X, m[3] - t.Z
				if dx * dx + dz * dz <= t.Range * t.Range then
					inRangeTotal += 1
					if Sight.Sees(v, m[1], m[2], m[3], m[4]) then seenTotal += 1 end
				end
			end
		end
	end
	local passMs = (os.clock() - t0) * 1000 / passes
	local tests = (Sight.Tests - tests0) / passes
	print(("cost: %d box tests a look on average (%.0f monsters in range, %.0f of them seen), %.3f ms a look in Lune,")
		:format(math.floor(tests + 0.5), inRangeTotal / passes, seenTotal / passes, passMs))
	print(("      a view rebuilt in %.3f ms (once per placement change per turret)"):format(buildMs))
	local worstTests = 0
	for i, t in ipairs(turrets) do
		local before = Sight.Tests
		for _, m in ipairs(monsters) do
			local dx, dz = m[1] - t.X, m[3] - t.Z
			if dx * dx + dz * dz <= t.Range * t.Range then Sight.Sees(views[i], m[1], m[2], m[3], m[4]) end
		end
		worstTests = math.max(worstTests, Sight.Tests - before)
	end
	print(("      the busiest turret: %d box tests in one look (cap %d)"):format(worstTests, S.MaxTests))
	check("cost: a look stays under the cap", worstTests < S.MaxTests)
	-- the ring
	t0 = os.clock()
	local tris
	for _ = 1, 20 do tris = Sight.Shade(Sight.View(0, 3.5, 0, pieces, nil, 95), 95, 0) end
	print(("ring: %d triangles for a 95-stud ring among 12 structures, %.2f ms to work out in Lune"):format(#tris, (os.clock() - t0) * 1000 / 20))
end

print(("%d passed, %d failed"):format(passes, fails))
process.exit(fails > 0 and 1 or 0)
