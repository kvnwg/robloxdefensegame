--!nocheck
-- cube_tests.luau: tests of Util.CastleParts (castle parts made of cubes). From the repo root:
--   lune run tools/castle/cube_tests.luau
-- Every shape, style, seed and roof, with hits from several sides and with and without something carried:
--   the cubes (counts, no cell twice, the same on every run), the blocks (each cube in exactly one, no block over an
--   empty cell), what stands at every step of the crumbling (nothing floats, the count matches the health, what carries
--   goes late, the last row spans the part and is what is left at 5% and 1%), the order it builds back up in, the
--   sizes in studs (inside the part's box but for battlements and roofs), and how long the maths takes.
-- The rule for "floats" is checked here on its own, not with the module's: see grounded().
local roblox = require("@lune/roblox")
local loader = require("./load")
local CP, Data = loader.load()
local V3 = roblox.Vector3.new

local checks, failed = 0, 0
local function check(ok, text)
	checks += 1
	if not ok then
		failed += 1
		if failed <= 25 then print("FAIL  " .. text) end
	end
end

local LOOKS = {}
for _, st in ipairs({ "Timber", "Stone", "Sandstone", "Marble" }) do
	for seed = 1, Data.Variants do
		table.insert(LOOKS, { "Wall", st, seed, "Battlements" })
		table.insert(LOOKS, { "Wall", st, seed, "Flat" })
		for _, roof in ipairs(Data.Roofs) do table.insert(LOOKS, { "Room", st, seed, roof }) end
	end
end
local function nameOf(l) return table.concat({ l[1], l[2], tostring(l[3]), l[4] }, " ") end

-- A standing cube is held when it is on the ground, or a standing cube is right under it, or (floors, cornices, lintels
-- and roofs only) it hangs: a chain of standing cubes in its own row, at most Reach long, or for a roof the step under
-- it, leads to one that is held. Worked out by flooding from the ground.
local function grounded(cubes, standing, reach)
	local at = {}
	for i, c in ipairs(cubes) do
		if standing[i] then at[c.X .. "," .. c.Y .. "," .. c.Z] = i end
	end
	local dist = {}
	local rows = {}
	for i, c in ipairs(cubes) do
		if standing[i] then
			rows[c.Y] = rows[c.Y] or {}
			table.insert(rows[c.Y], i)
		end
	end
	local floating = {}
	for y = 0, cubes.Tallest do
		local row = rows[y] or {}
		for _, i in ipairs(row) do
			local c = cubes[i]
			local held = y == 0
			local below = at[c.X .. "," .. (y - 1) .. "," .. c.Z]
			if below and dist[below] then held = true end
			if not held and c.Role == "Roof" and y > cubes.Cells[2] then
				for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					local k = at[(c.X + d[1]) .. "," .. (y - 1) .. "," .. (c.Z + d[2])]
					if k and dist[k] then held = true end
				end
			end
			if held then dist[i] = 0 end
		end
		for r = 1, reach do
			local new = {}
			for _, i in ipairs(row) do
				local c = cubes[i]
				if not dist[i] and c.Hang then
					for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
						local k = at[(c.X + d[1]) .. "," .. y .. "," .. (c.Z + d[2])]
						if k and dist[k] and dist[k] < r then new[i] = r end
					end
				end
			end
			for i, v in pairs(new) do dist[i] = v end
		end
		for _, i in ipairs(row) do
			if not dist[i] then table.insert(floating, i) end
		end
	end
	return floating
end

---------------------------------------------------------------- cubes
print("cubes and blocks per part")
local seen = {}
for _, l in ipairs(LOOKS) do
	local cubes = CP.Cubes(l[1], l[2], l[3], l[4])
	local n = #cubes
	local cells, roles, doubled = {}, {}, 0
	for _, c in ipairs(cubes) do
		local k = c.X .. "," .. c.Y .. "," .. c.Z
		if cells[k] then doubled += 1 end
		cells[k] = true
		roles[c.Role] = (roles[c.Role] or 0) + 1
	end
	check(doubled == 0, nameOf(l) .. ": " .. doubled .. " cells twice")
	local want = l[1] == "Wall" and 8 * 6 * 3 + (l[4] == "Battlements" and 8 or 0)
		or (8 * 6 * 8 - 6 * 5 * 6 - 6) + ({ Battlements = 12, Flat = 0, Pointed = 128 })[l[4]]
	check(n == want, ("%s: %d cubes, want %d"):format(nameOf(l), n, want))
	if l[1] == "Room" then
		check(roles.Window == 12, nameOf(l) .. ": windows " .. tostring(roles.Window))
		for x = 3, 4 do for y = 1, 3 do check(not cubes.At(x, y, 0), nameOf(l) .. ": the doorway is filled") end end
		for x = 1, 6 do for z = 1, 6 do for y = 0, 4 do check(not cubes.At(x, y, z), nameOf(l) .. ": the inside is filled") end end end
	end
	-- the same again from a fresh copy of the module
	local again = loader.load().Cubes(l[1], l[2], l[3], l[4])
	local same = #again == n
	for i, c in ipairs(cubes) do
		local d = again[i]
		if not d or d.X ~= c.X or d.Y ~= c.Y or d.Z ~= c.Z or d.Shade ~= c.Shade or d.Tint ~= c.Tint or d.Inset ~= c.Inset or d.Stone ~= c.Stone then same = false break end
	end
	check(same, nameOf(l) .. ": not the same twice")

	-- blocks: whole, and with a random third of the cubes gone
	local function blocksOk(standing, label)
		local inBox, bad, count = {}, 0, 0
		local boxes = CP.Boxes(cubes, standing)
		for _, b in ipairs(boxes) do
			if #b.Cubes ~= b.W * b.H * b.D then bad += 1 end
			for _, i in ipairs(b.Cubes) do
				if inBox[i] or (standing and not standing[i]) or cubes[i].Stone ~= b.Stone then bad += 1 end
				inBox[i] = true
				count += 1
			end
		end
		local stand = 0
		for i = 1, n do if not standing or standing[i] then stand += 1 end end
		check(bad == 0 and count == stand, ("%s %s: blocks cover %d of %d cubes, %d wrong"):format(nameOf(l), label, count, stand, bad))
		return #boxes
	end
	local whole = blocksOk(nil, "whole")
	check(whole == #cubes.Stones, nameOf(l) .. ": " .. whole .. " blocks for " .. #cubes.Stones .. " stones")
	local some, r = {}, 7
	for i = 1, n do r = (r * 16807) % 2147483647 some[i] = r % 3 > 0 or nil end
	blocksOk(some, "with holes")

	-- sizes: in the part's box (battlements and roofs above it), nothing thinner than a third of a cube but doorsteps
	local hx, hy, hz = cubes.Cells[1] * Data.Cube / 2, cubes.Cells[2] * Data.Cube / 2, cubes.Cells[3] * Data.Cube / 2
	local function inside(what, x, y, z, sx, sy, sz, above, low)
		local eave = above and Data.Eave * Data.Cube or 0
		check(math.abs(x) + sx / 2 <= hx + eave + 1e-3 and math.abs(z) + sz / 2 <= hz + eave + 1e-3 and y - sy / 2 >= -hy - 1e-3
			and (above or y + sy / 2 <= hy + 1e-3), nameOf(l) .. ": " .. what .. " sticks out")
		check(math.min(sx, sz) >= 0.4 and sy >= (low and 0.2 or 0.4), nameOf(l) .. ": " .. what .. " is too thin")
	end
	for i, c in ipairs(cubes) do
		local x, y, z, sx, sy, sz = CP.CubeFrame(cubes, i)
		inside("cube " .. i, x, y, z, sx, sy, sz, c.Role == "Roof" or c.Role == "Merlon", c.Low)
	end
	local core = CP.Core(cubes)
	for k, b in ipairs(core) do inside("filling " .. k, b[1], b[2], b[3], b[4], b[5], b[6], false) end
	local id = l[1] .. " " .. l[4]
	local s = seen[id] or { n, 1e9, 0, #core }
	seen[id] = s
	s[2], s[3] = math.min(s[2], whole), math.max(s[3], whole)
end
for id, s in pairs(seen) do print(("  %-18s %3d cubes, %d to %d blocks + %d of filling when whole"):format(id, s[1], s[2], s[3], s[4])) end

---------------------------------------------------------------- crumbling
local function hitSets(cubes)
	local z = cubes.Cells[3] * Data.Cube / 2
	local x = cubes.Cells[1] * Data.Cube / 2
	return {
		none = {},
		front = { V3(-2, -2, -z), V3(2.5, -1.5, -z) },
		corner = { V3(-x, -2, -z) },
		back = { V3(0, -2, z) },
		side = { V3(x, -1, 0) },
		round = { V3(0, -2, -z), V3(0, -2, z), V3(-x, -2, 0), V3(x, -2, 0) },
	}
end
local function carriedSets(l)
	local sets = { nothing = false }
	if l[4] == "Flat" then
		if l[1] == "Room" then
			sets.room = { { Min = V3(-6, 4.5, -6), Max = V3(6, 13.5, 6) } }
			sets.half = { { Min = V3(0, 4.5, -6), Max = V3(12, 13.5, 6) } }
		end
		sets.turret = { { Min = V3(-1.5, 4.5, -1.5), Max = V3(1.5, 8, 1.5) } }
	end
	local z = l[1] == "Room" and 6 or 2.25
	sets.bracket = { { Min = V3(1.6, 0.1, z), Max = V3(4.4, 3, z + 3) } }
	return sets
end

local floats, steps, lateBad = 0, 0, 0
for _, l in ipairs(LOOKS) do
	local cubes = CP.Cubes(l[1], l[2], l[3], l[4])
	local n = #cubes
	for hitName, hits in pairs(hitSets(cubes)) do
		for carryName, carried in pairs(carriedSets(l)) do
			local label = nameOf(l) .. ", hits " .. hitName .. ", carries " .. carryName
			local order = CP.Order(cubes, hits, carried or nil)
			local once, dup = {}, 0
			for _, i in ipairs(order) do if once[i] then dup += 1 end once[i] = true end
			check(#order == n and dup == 0, label .. ": the order isn't every cube once")
			-- Standing: matches the health, never 0 above 0 health
			local last = order.Last
			for _, h in ipairs({ 1, 0.75, 0.5, 0.25, 0.05, 0.01, 0 }) do
				local k = CP.Standing(order, h)
				if h == 1 then check(k == n, label .. ": not whole at 100%")
				elseif h == 0 then check(k == 0, label .. ": cubes left at 0%")
				elseif h <= 0.05 then check(k == last and k > 0, label .. ": " .. k .. " cubes at " .. h)
				else
					local share = (k - last) / (n - last)
					check(math.abs(share - (h - 0.05) / 0.95) <= 1.5 / (n - last), label .. ": " .. k .. " cubes at " .. h)
				end
			end
			-- the last row: the whole width of the part, on the ground
			local cols, onGround = {}, true
			for k = n - last + 1, n do
				local c = cubes[order[k]]
				if c.Y > 0 and carryName == "nothing" then onGround = false end
				if c.Y == 0 then cols[c.X] = true end
			end
			local span = true
			for x = 0, cubes.Cells[1] - 1 do if not cols[x] then span = false end end
			check(onGround and span, label .. ": the last row doesn't span the part")
			if l[1] == "Room" then
				for x = 0, 7 do
					for z = 0, 7 do
						if x == 0 or x == 7 or z == 0 or z == 7 then
							local i, found = cubes.At(x, 0, z), false
							for k = n - last + 1, n do if order[k] == i then found = true break end end
							check(found, label .. ": a gap in the last ring")
						end
					end
				end
			end
			-- nothing floats, at any step (every step for seed 1, every 7th for the others)
			local standing = {}
			for i = 1, n do standing[i] = true end
			check(#grounded(cubes, standing, Data.Crumble.Reach) == 0, label .. ": floats while whole")
			local every = l[3] == 1 and 1 or 7
			for k, i in ipairs(order) do
				standing[i] = nil
				if k % every == 0 and k < n then
					steps += 1
					-- (what carries something may hang further out: between the posts that hold it)
					local f = grounded(cubes, standing, (carried and 6 or Data.Crumble.Reach))
					if #f > 0 then
						floats += 1
						if floats <= 5 then
							local c = cubes[f[1]]
							print(("  floats: %s, after %d: %s at %d,%d,%d"):format(label, k, c.Role, c.X, c.Y, c.Z))
						end
					end
				end
			end
			-- what carries goes late: the cubes right under a carried room outlive every cube of the walls that isn't a post
			if carryName == "room" then
				local place = {}
				for k, i in ipairs(order) do place[i] = k end
				local firstDeck = math.huge
				for i, c in ipairs(cubes) do if c.Y == 5 then firstDeck = math.min(firstDeck, place[i]) end end
				for i, c in ipairs(cubes) do
					local corner = (c.X == 0 or c.X == 7) and (c.Z == 0 or c.Z == 7)
					if c.Y >= 1 and c.Y <= 4 and not corner and place[i] > firstDeck then lateBad += 1 end
				end
			end
			-- hit where it is: with hits in front, the first 15% to go are nearer the front than the average cube
			if hitName == "front" and carryName == "nothing" and l[4] ~= "Pointed" then
				local a, b = 0, 0
				for k = 1, n do
					b += cubes[order[k]].Z / n
					if k <= n * 0.15 then a += cubes[order[k]].Z / math.floor(n * 0.15) end
				end
				check(a < b - 0.2, ("%s: the front doesn't go first (%.2f, %.2f)"):format(label, a, b))
			end
			-- a new hit half way: only standing cubes, still nothing floats
			if l[3] == 1 then
				local half = {}
				for k = n // 2 + 1, n do half[order[k]] = true end
				local re = CP.Order(cubes, { V3(0, -2, cubes.Cells[3] * Data.Cube / 2) }, carried or nil, half)
				check(#re == n - n // 2, label .. ": the new order has " .. #re .. " cubes")
				for k, i in ipairs(re) do
					half[i] = nil
					if k % 5 == 0 and k < #re and #grounded(cubes, half, (carried and 6 or Data.Crumble.Reach)) > 0 then floats += 1 end
				end
			end
		end
	end
end
check(floats == 0, floats .. " steps with something floating")
check(lateBad == 0, lateBad .. " wall cubes outlive the deck that carries a room")
print(("crumbling: %d steps looked at, %d with something floating"):format(steps, floats))

---------------------------------------------------------------- building back up
for _, l in ipairs(LOOKS) do
	local cubes = CP.Cubes(l[1], l[2], l[3], l[4])
	local rise = CP.Rise(cubes, nil)
	check(#rise == #cubes, nameOf(l) .. ": rise has " .. #rise)
	local standing, bad = {}, 0
	for k, i in ipairs(rise) do
		standing[i] = true
		if (l[3] == 1 or k % 9 == 0) and #grounded(cubes, standing, Data.Crumble.Reach) > 0 then bad += 1 end
	end
	check(bad == 0, nameOf(l) .. ": " .. bad .. " steps of the rebuild float")
	-- only what is missing
	local half = {}
	for i = 1, #cubes, 2 do half[i] = true end
	local part = CP.Rise(cubes, half)
	check(#part == #cubes // 2, nameOf(l) .. ": rise of a half")
end

---------------------------------------------------------------- how long it takes
print("time per call, plain-Luau vectors (Lune, no native code)")
local L = require("@lune/luau").load(require("@lune/fs").readFile("tools/anim/luau_math.luau"))()
local slow = {}
for _, l in ipairs({ { "Wall", "Stone", 1, "Battlements" }, { "Room", "Stone", 1, "Flat" }, { "Room", "Stone", 1, "Pointed" } }) do
	local fresh = loader.load(L.Vector3)
	local t0 = os.clock()
	local cubes = fresh.Cubes(l[1], l[2], l[3], l[4])
	local build = os.clock() - t0
	local hits = { L.Vector3.new(-2, -2, -6), L.Vector3.new(2, -2, -6), L.Vector3.new(0, -1, -6) }
	local order = fresh.Order(cubes, hits)
	local half = {}
	for k = #cubes // 2, #cubes do half[order[k]] = true end
	local function time(fn)
		local best = math.huge
		for _ = 1, 40 do
			local a = os.clock()
			fn()
			best = math.min(best, os.clock() - a)
		end
		return best * 1000
	end
	local a, b, c, d = time(function() fresh.Boxes(cubes) end), time(function() fresh.Boxes(cubes, half) end),
		time(function() fresh.Order(cubes, hits, nil, half) end), time(function() fresh.Core(cubes, half) end)
	local e = time(function() fresh.Order(cubes, hits) end)
	print(("  %-18s cubes %.2f ms (once per look), blocks %.2f whole / %.2f half, order %.2f whole / %.2f half, filling %.2f ms"):format(l[1] .. " " .. l[4], build * 1000, a, b, e, c, d))
	for _, t in ipairs({ a, b, c, d, e }) do table.insert(slow, t) end
end
check(math.max(table.unpack(slow)) < 1, ("a call takes %.2f ms"):format(math.max(table.unpack(slow))))

print(("%d checks, %d failed"):format(checks, failed))
if failed > 0 then require("@lune/process").exit(1) end
