--!nocheck
-- cube_tests.luau: tests of Util.CastleParts and Util.CastleMasonry (castle parts made of cubes). From the repo root:
--   lune run tools/castle/cube_tests.luau [k/n]       k/n = only the k-th of n shares of it (all of them together: everything)
-- The shell of a room: for every set of open sides, with and without a hatch up and a hole for the ladder from below, in every
--   style and variant: the inside, the doorways, the hatch and the way to them free, the walls without a gap anywhere else, a
--   window in every closed side, the ladder from floor to floor; what its looks count on beside them is there.
-- Every shape, style, variant and roof:
--   the cubes (how many, no cell twice, the same on every machine), stones and sections (each cube in one stone, each stone in
--   one section, none empty)
--   what is drawn: a stone, its pieces and its single cubes fill the same box; a part looks the same as one mesh, as the meshes
--   of its sections and as stones (rays); the mesh has every stone that shows and nothing
--   that sticks out, is too thin or lies in one plane with another colour (that would flicker); rough boxes cover the same cells
--   crumbling, with hits from several sides and with and without something on top: nothing ever floats, what stands matches the
--   health, it starts where it is hit, what carries goes late, the last row spans the part and is what is left at 5% and 1%
--   (rooms: also with every set of open sides and hatches)
--   building back up, and how long the maths takes.
-- "Nothing floats" is proved, not sampled: each cube has a support that is allowed by the rule written here (touches) and that
-- goes after it. A few parts are also looked at step by step from the ground up (grounded), without the module's word for it.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local loader = require("./load")
local CP, Data, Masonry = loader.load()
local task = require("@lune/task")
local V3 = roblox.Vector3.new
local CUBE = Data.Cube
local R = Data.Shapes.Room

local PART, PARTS = (process.args[1] or "1/1"):match("^(%d+)/(%d+)$")
PART, PARTS = tonumber(PART), tonumber(PARTS)
assert(PART and PART >= 1 and PART <= PARTS, "the argument is k/n, such as 2/4")
local turn, taken = 0, 0
local function mine() -- is the next piece of work this share's?
	turn += 1
	local yes = turn % PARTS == PART - 1
	if yes then taken += 1 end
	return yes
end

local checks, failed = 0, 0
local function check(ok, text)
	checks += 1
	if not ok then
		failed += 1
		if failed <= 25 then print("FAIL  " .. text) end
	end
end
local began = os.clock()
local function took(what)
	print(("  [%s: %.0f s]"):format(what, os.clock() - began))
	began = os.clock()
end

local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
-- every way in and out of a room: { open sides, hatch, hole in the floor }
local WAYS = {}
for set = 0, 15 do
	local open = {}
	for side = 1, 4 do if bit32.btest(set, 2 ^ (side - 1)) then table.insert(open, side) end end
	for _, h in ipairs({ { false, false }, { true, false }, { false, true }, { true, true } }) do table.insert(WAYS, { table.concat(open, ","), h[1], h[2] }) end
end
-- the parts looked at closely: { shape, style, seed, roof, ways }. A room of each roof is closed, open on some sides or on all
local LOOKS = {}
for _, st in ipairs(STYLES) do
	for seed = 1, Data.Variants do
		table.insert(LOOKS, { "Wall", st, seed, "Battlements" })
		table.insert(LOOKS, { "Wall", st, seed, "Flat" })
		table.insert(LOOKS, { "Room", st, seed, "Battlements", { "1", false, false } })
		table.insert(LOOKS, { "Room", st, seed, "Pointed", { seed == 1 and "" or "2,4", false, true } })
		table.insert(LOOKS, { "Room", st, seed, "Flat", { seed == 1 and "1,2,3,4" or "3", true, seed == 1 } })
	end
end
local function nameOf(l)
	local w = l[5]
	return table.concat({ l[1], l[2], tostring(l[3]), l[4] }, " ") .. (w and " open " .. (w[1] == "" and "-" or w[1]) .. (w[2] and " hatch" or "") .. (w[3] and " hole" or "") or "")
end
local function cubesOf(l, from, pause) return (from or CP).Cubes(l[1], l[2], l[3], l[4], pause, l[5] and CP.Ways(l[5][1], l[5][2], l[5][3]) or nil) end
local function some(n, seed, one) -- a set without about one in `one` of 1..n
	local set, r = {}, seed
	for i = 1, n do
		r = (r * 16807) % 2147483647
		set[i] = r % one > 0 or nil
	end
	return set
end

---------------------------------------------------------------- the shell of a room, with every set of ways in and out
local NX, NY = R.Cells[1], R.Cells[2]
local T, H = R.Thick, R.Hatch
-- a cell of side s, seen from outside as the front: u along it, d deep
local function sideCell(s, u, d)
	if s == 1 then return u, d elseif s == 2 then return NX - 1 - d, u elseif s == 3 then return NX - 1 - u, NX - 1 - d end
	return d, NX - 1 - u
end
local function inOpening(O, u, y) -- 1 = in it, 2 = beside its arch
	local a, t = (NX - O.Width) / 2, (NX - O.Arch) / 2
	if u < a or u >= NX - a or y < O.From or y > O.To then return false end
	return (y < O.To or (u >= t and u < NX - t)) and 1 or 2
end
local function inHatch(x, z) return x >= H.X[1] and x <= H.X[2] and z >= H.Z[1] and z <= H.Z[2] end
local function onLadder(x, y, z)
	if z ~= NX - 1 - T or x < H.Ladder[1] or x > H.Ladder[2] then return false end
	return x == H.Ladder[1] or x == H.Ladder[2] or y % H.Step == 0
end
check(R.Beams[1] >= T and R.Beams[#R.Beams] < NX - T, "beams in the walls")
local shells = 0
for _, st in ipairs(STYLES) do
	for seed = 1, Data.Variants do
		for w, ways in ipairs(WAYS) do
			if mine() then
				shells += 1
				local l = { "Room", st, seed, Data.Roofs[w % 3 + 1], ways }
				local cubes, name = cubesOf(l), nameOf(l)
				local open, bad, first = CP.Ways(ways[1]), {}, {}
				local function count(what, x, y, z)
					bad[what] = (bad[what] or 0) + 1
					first[what] = first[what] or ("%d, %d, %d"):format(x, y, z)
				end
				local seen, beams = {}, 0
				for i = 1, cubes.N do
					local x, y, z = cubes.X[i], cubes.Y[i], cubes.Z[i]
					local k = x .. "," .. y .. "," .. z
					if seen[k] or cubes.At(x, y, z) ~= i then count("cells twice", x, y, z) end
					seen[k] = true
					if y < NY and (x < 0 or z < 0 or x >= NX or z >= NX) then count("cubes outside its box", x, y, z) end
				end
				for x = 0, NX - 1 do for z = 0, NX - 1 do for y = 0, NY - 1 do
					local i = cubes.At(x, y, z)
					local role = i and cubes.Stones[cubes.Of[i]].Role
					local wall = x < T or z < T or x >= NX - T or z >= NX - T
					local ladder = onLadder(x, y, z) and (ways[2] and y > 0 or ways[3] and y == 0)
					if ladder then
						if role ~= "Ladder" then count("cells of the ladder missing", x, y, z) end
					elseif role == "Ladder" then
						count("cubes of a ladder where none goes", x, y, z)
					elseif not wall then
						local hole = inHatch(x, z) and (y >= NY - 2 and ways[2] or y == 0 and ways[3])
						if hole then
							if i then count("cubes in the hatch", x, y, z) end
						elseif y == 0 or y == NY - 1 then
							if not i then count("holes in the floor or the ceiling", x, y, z) end
						elseif y == NY - 2 then
							if role == "Beam" then beams += 1 elseif i then count("cubes under the ceiling", x, y, z) end
						elseif i then
							count("cubes in the way inside", x, y, z)
						end
					end
				end end end
				for side = 1, 4 do
					local glass = 0
					for u = 0, NX - 1 do for y = 0, NY - 1 do for d = 0, T - 1 do
						local x, z = sideCell(side, u, d)
						local i = cubes.At(x, y, z)
						local role = i and cubes.Stones[cubes.Of[i]].Role
						local at = inOpening(open[side] and R.Door or R.Window, u, y)
						if at == 1 and open[side] then
							if i then count("cubes in a doorway", x, y, z) end
						elseif at == 1 then
							if d == 0 and role ~= "Window" and role ~= "Screen" or d > 0 and i then count("window cells not a window", x, y, z) end
							if role == "Window" then glass += 1 end
						elseif not i then
							count("holes in the walls", x, y, z)
						elseif role == "Window" then
							count("panes outside a window", x, y, z)
						end
					end end end
					check(open[side] and glass == 0 or not open[side] and glass >= 18, name .. ": side " .. side .. " has " .. glass .. " cells of glass")
				end
				check(beams >= 60, name .. ": " .. beams .. " cubes of beams")
				-- What a look takes for always there is there; and what is beside it otherwise is only what is put up in a room or on top
				for _, look in ipairs(cubes.Looks) do
					for key, s in pairs(look.Piece.Lay.At) do
						if s == Masonry.Away then
							local x, y, z = key % 64 - 4, key // 64 % 64 - 4, key // 4096 - 4
							assert(Masonry.Key(x, y, z) == key)
							for _ = 1, look.Turn do x, z = NX - 1 - z, x end
							local i = cubes.At(x, y, z)
							if not i or cubes.Stones[cubes.Of[i]].Low then count(look.Name .. " counts on cubes that aren't there", x, y, z) end
						end
					end
				end
				for what, n in pairs(bad) do check(false, ("%s: %d %s, first at %s"):format(name, n, what, first[what])) end
				check(next(bad) == nil, name .. ": the shell isn't right")
			end
		end
	end
end
print(("shells: %d rooms looked at cell by cell"):format(shells))
took("shells")
do
	local names, twice = {}, 0
	local all = CP.Looks()
	for _, l in ipairs(all) do
		if names[l.Name] or l.Cubes.Looks[l.Look].Name ~= l.Name then twice += 1 end
		names[l.Name] = true
	end
	check(twice == 0 and #all <= 60, ("%d looks to bake, %d of them twice"):format(#all, twice))
	for _, l in ipairs(LOOKS) do
		for _, look in ipairs(cubesOf(l).Looks) do check(names[look.Name], look.Name .. " isn't in the list of looks to bake") end
	end
	local at = CP.Inside("Room").HatchAt
	check(at[1] == 5.25 and at[2] == 5.25 and at[3] == 4.5 and at[4] == 4.5, "the hatch isn't where BUILD.md part E has it")
end

---------------------------------------------------------------- cubes, stones, sections
local WANT = { -- cubes: at least, at most
	["Wall Battlements"] = { 2350, 2450 }, ["Wall Flat"] = { 2250, 2350 },
	["Room Flat"] = { 3100, 3700 }, ["Room Battlements"] = { 3500, 3800 }, ["Room Pointed"] = { 4300, 4700 },
}
local BUDGET = { Wall = { 12000, 14 }, Room = { 18000, 24 } } -- triangles, parts drawn (BUILD.md part E)
local seen, list = {}, {}
for number, l in ipairs(LOOKS) do
	if not mine() then continue end
	local cubes, name, id = cubesOf(l), nameOf(l), l[1] .. " " .. l[4]
	local n = cubes.N
	check(n >= WANT[id][1] and n <= WANT[id][2], ("%s: %d cubes, want %d to %d"):format(name, n, WANT[id][1], WANT[id][2]))
	local inStone, inSection, wrong, big = 0, 0, 0, 0
	for s, st in ipairs(cubes.Stones) do
		local from, to = cubes.First[s], cubes.First[s + 1] - 1
		inStone += to + 1 - from
		if to + 1 - from ~= (st.X1 - st.X0 + 1) * (st.Y1 - st.Y0 + 1) * (st.Z1 - st.Z0 + 1) then wrong += 1 end
		for i = from, to do
			if cubes.Of[i] ~= s then wrong += 1 end
			if cubes.X[i] < st.X0 or cubes.X[i] > st.X1 or cubes.Y[i] < st.Y0 or cubes.Y[i] > st.Y1 or cubes.Z[i] < st.Z0 or cubes.Z[i] > st.Z1 then wrong += 1 end
		end
		if not table.find(cubes.Sections[cubes.SectionOf[s]].Stones, s) then wrong += 1 end
	end
	local after = 0
	for k, section in ipairs(cubes.Sections) do
		inSection += section.N
		if section.From ~= after + 1 or section.To - section.From + 1 ~= section.N then wrong += 1 end
		after = section.To
		check(section.N > 0 and #section.Stones > 0, name .. ": section " .. k .. " is empty")
		local lo, hi = { 99, 99, 99 }, { -99, -99, -99 }
		for i = section.From, section.To do
			for a, v in ipairs({ cubes.X[i], cubes.Y[i], cubes.Z[i] }) do lo[a], hi[a] = math.min(lo[a], v), math.max(hi[a], v) end
			if cubes.SectionOf[cubes.Of[i]] ~= k then wrong += 1 end
		end
		for a = 1, 3 do big = math.max(big, hi[a] - lo[a] + 1) end
	end
	check(inStone == n and inSection == n and wrong == 0, ("%s: %d cubes, %d in stones, %d in sections, %d wrong"):format(name, n, inStone, inSection, wrong))
	-- the same again from a fresh copy of the module, also when it is spread over frames
	local fresh = loader.load()
	local again = cubesOf(l, fresh, function() end)
	local same = again.N == n
	for i = 1, n do if again.X[i] ~= cubes.X[i] or again.Y[i] ~= cubes.Y[i] or again.Z[i] ~= cubes.Z[i] or again.Of[i] ~= cubes.Of[i] then same = false break end end
	for k in ipairs(cubes.Looks) do if fresh.Print(again, k) ~= CP.Print(cubes, k) then same = false end end
	check(same, name .. ": not the same twice")

	------------------------------------------------------------ what is drawn
	local hx, hy, hz = cubes.Cells[1] * CUBE / 2, cubes.Cells[2] * CUBE / 2, cubes.Cells[3] * CUBE / 2
	local eave = 2 * CUBE + 0.01
	local function box(what, b, top, thin)
		local out = top and eave or 1e-3
		check(math.abs(b[1]) + b[4] / 2 <= hx + out and math.abs(b[3]) + b[6] / 2 <= hz + out and b[2] - b[5] / 2 >= -hy - 1e-3 and (top or b[2] + b[5] / 2 <= hy + 1e-3),
			name .. ": " .. what .. " sticks out")
		check(math.min(b[4], b[5], b[6]) >= thin, ("%s: %s is %.3f thin"):format(name, what, math.min(b[4], b[5], b[6])))
	end
	local gone = some(n, 7 + number, 3)
	local volumeOff, coverOff = 0, 0
	for s, st in ipairs(cubes.Stones) do
		local x, y, z, sx, sy, sz = CP.StoneFrame(cubes, s)
		box("stone " .. s .. " " .. st.Role, { x, y, z, sx, sy, sz }, st.Top, st.Role == "Slit" and 0.1 or 0.22)
		local sum = 0
		for i = cubes.First[s], cubes.First[s + 1] - 1 do
			local cx, cy, cz, ax, ay, az = CP.CubeFrame(cubes, i)
			sum += ax * ay * az
			if math.abs(cx - x) + ax / 2 > sx / 2 + 1e-6 or math.abs(cy - y) + ay / 2 > sy / 2 + 1e-6 or math.abs(cz - z) + az / 2 > sz / 2 + 1e-6 then volumeOff += 1 end
		end
		if math.abs(sum - sx * sy * sz) > 1e-6 then volumeOff += 1 end
		-- in pieces: every standing cube in one of them, the same box as its cubes
		local stand, inPieces, a, b = 0, 0, 0, 0
		for i = cubes.First[s], cubes.First[s + 1] - 1 do
			if gone[i] then
				stand += 1
				local _, _, _, ax, ay, az = CP.CubeFrame(cubes, i)
				a += ax * ay * az
			end
		end
		for _, p in ipairs(CP.StoneBoxes(cubes, s, gone)) do
			for px = p[1], p[4] do for py = p[2], p[5] do for pz = p[3], p[6] do
				local i = cubes.At(px, py, pz)
				if not i or not gone[i] or cubes.Of[i] ~= s then coverOff += 1 end
				inPieces += 1
			end end end
			local _, _, _, ax, ay, az = CP.StoneFrame(cubes, s, p)
			b += ax * ay * az
		end
		if stand ~= inPieces or math.abs(a - b) > 1e-6 then coverOff += 1 end
	end
	check(volumeOff == 0, name .. ": " .. volumeOff .. " stones aren't their cubes")
	check(coverOff == 0, name .. ": " .. coverOff .. " broken stones aren't what stands of them")

	local boxes, parts = {}, 0
	local function placed(look, k, kind) -- a look's mesh, or that of one of its sections, where it is drawn
		local out = {}
		for n, list in ipairs({ CP.Mesh(cubes, look, k) }) do
			if not kind or kind == n then for _, b in ipairs(list) do table.insert(out, CP.Turned(b, cubes.Looks[look].Turn)) end end
		end
		return out
	end
	for look, own in ipairs(cubes.Looks) do
		local whole = placed(look)
		parts += 1 + (#placed(look, nil, 2) > 0 and 1 or 0)
		table.move(whole, 1, #whole, #boxes + 1, boxes)
		local bySection = 0
		for _, k in ipairs(own.Sections) do
			local some = placed(look, k)
			bySection += #some
			for _, b in ipairs(some) do box("mesh of section " .. k, b, own.Top, 0.05) end
		end
		check(bySection >= #whole, name .. ": the sections have fewer boxes than the whole")
	end
	local shown = 0
	for _, st in ipairs(cubes.Stones) do if not st.Hidden then shown += 1 end end
	check(#boxes >= shown, name .. ": the mesh has " .. #boxes .. " boxes for " .. shown .. " stones that show")
	check(#boxes * 12 <= BUDGET[l[1]][1] and parts <= BUDGET[l[1]][2], ("%s: %d triangles in %d parts"):format(name, #boxes * 12, parts))
	-- two colours in one plane, both to be seen
	local THIN = 0.07 -- a strip narrower than this isn't seen
	local flicker, first = 0, nil
	local row = table.clone(boxes)
	table.sort(row, function(a, b) return a[1] - a[4] / 2 < b[1] - b[4] / 2 end)
	for i, a in ipairs(row) do
		for j = i + 1, #row do
			local b = row[j]
			if b[1] - b[4] / 2 >= a[1] + a[4] / 2 - THIN then break end
			if a[7] ~= b[7] and math.abs(a[1] - b[1]) < (a[4] + b[4]) / 2 - THIN and math.abs(a[2] - b[2]) < (a[5] + b[5]) / 2 - THIN
				and math.abs(a[3] - b[3]) < (a[6] + b[6]) / 2 - THIN then
				for axis = 1, 3 do
					for sign = -1, 1, 2 do
						local face = a[axis] + sign * a[axis + 3] / 2
						if math.abs(face - (b[axis] + sign * b[axis + 3] / 2)) < 0.004 and not (axis == 2 and sign == -1) then
							-- (seen = not right behind another box; a strip of a few hundredths at the end of it does not count)
							local open, seen = nil, 0
							for _, f in ipairs({ 0.13, 0.36, 0.5 }) do
								local p = {}
								for q = 1, 3 do
									local lo, hi = math.max(a[q] - a[q + 3] / 2, b[q] - b[q + 3] / 2), math.min(a[q] + a[q + 3] / 2, b[q] + b[q + 3] / 2)
									p[q] = lo + (hi - lo) * f
								end
								p[axis] = face + sign * 0.07
								local covered = false
								for k, o in ipairs(row) do
									if k ~= i and k ~= j and math.abs(o[1] - p[1]) < o[4] / 2 and math.abs(o[2] - p[2]) < o[5] / 2 and math.abs(o[3] - p[3]) < o[6] / 2 then covered = true break end
								end
								if not covered then open, seen = p, seen + 1 end
							end
							if seen >= 2 then
								flicker += 1
								first = first or ("%.2f, %.2f, %.2f"):format(open[1], open[2], open[3])
							end
						end
					end
				end
			end
		end
	end
	check(flicker == 0, ("%s: %d places with two colours in one plane, first at %s"):format(name, flicker, tostring(first)))

	-- the same to the eye, as stones, as a mesh of each section and as one mesh: what a ray from outside, or from inside a
	-- room, meets first
	do
		local ways = { {}, {}, {} }
		local function put(way, b, color) table.insert(ways[way], { b[1], b[2], b[3], b[4], b[5], b[6], tostring(color) }) end
		for k, section in ipairs(cubes.Sections) do
			for _, s in ipairs(section.Stones) do
				if not cubes.Stones[s].Hidden then put(1, { CP.StoneFrame(cubes, s) }, CP.StoneColor(cubes, s)) end
			end
			for _, b in ipairs(CP.Core(cubes, k)) do put(1, b, CP.Color(l[2], "Core", 1)) end
			for _, b in ipairs(placed(section.Look, k)) do put(2, b, b[7]) end
		end
		for _, b in ipairs(boxes) do put(3, b, b[7]) end
		local function meets(list, o, d)
			local best, color = math.huge, "nothing"
			for _, b in ipairs(list) do
				local t0, t1 = 0, best
				for a = 1, 3 do
					local p, q = (b[a] - b[a + 3] / 2 - o[a]) / d[a], (b[a] + b[a + 3] / 2 - o[a]) / d[a]
					t0, t1 = math.max(t0, math.min(p, q)), math.min(t1, math.max(p, q))
					if t0 >= t1 then break end
				end
				if t0 < t1 and t0 > 0 then best, color = t0, b[7] end
			end
			return color
		end
		local r = 7
		local function rnd()
			r = (r * 16807) % 2147483647
			return r / 2147483647 - 0.5
		end
		local RAYS, broken, whole = 1000, 0, 0
		for ray = 1, RAYS do
			local o, to
			if l[1] == "Room" and ray % 2 == 0 then
				o, to = { rnd() * 14, rnd() * 9, rnd() * 14 }, { rnd() * 40, rnd() * 40, rnd() * 40 }
			else
				local a, e = rnd() * 6.283, 0.5 + rnd() * 1.2
				o = { 30 * math.cos(a) * math.cos(e), 30 * math.sin(e), 30 * math.sin(a) * math.cos(e) }
				to = { rnd() * 2 * hx, rnd() * 2 * hy, rnd() * 2 * hz }
			end
			local d = { to[1] - o[1] + 1e-7, to[2] - o[2] + 1e-7, to[3] - o[3] + 1e-7 }
			local a, b, c = meets(ways[1], o, d), meets(ways[2], o, d), meets(ways[3], o, d)
			if a ~= b then broken += 1 end
			if b ~= c then whole += 1 end
		end
		-- (a few rays end deep in a joint, where stones have a side and a mesh has mortar)
		check(broken <= RAYS * 0.005, ("%s: a section looks different once it is stones: %d of %d rays"):format(name, broken, RAYS))
		check(whole <= RAYS * 0.002, ("%s: a part looks different once it is sections: %d of %d rays"):format(name, whole, RAYS))
	end

	-- rough boxes: whole and with holes, over the same cells
	local rough = 0
	for _, standing in ipairs({ false, gone }) do
		for look, own in ipairs(cubes.Looks) do
			local whole = CP.Plain(cubes, own.Sections, standing or nil)
			if not standing then rough += #whole end
			for _, b in ipairs(whole) do box("a rough box", b, own.Top, 0.2) end
			local miss = 0
			for _, k in ipairs(own.Sections) do
				for i = cubes.Sections[k].From, cubes.Sections[k].To do
					local st = cubes.Stones[cubes.Of[i]]
					if not st.Hidden then
						local x, y, z = CP.CubeFrame(cubes, i)
						local got = false
						for _, b in ipairs(whole) do if math.abs(b[1] - x) < b[4] / 2 + 0.1 and math.abs(b[2] - y) < b[5] / 2 + 0.1 and math.abs(b[3] - z) < b[6] / 2 + 0.1 then got = true break end end
						if got ~= (not standing or standing[i] == true) and not (standing and got) then miss += 1 end
					end
				end
			end
			check(miss == 0, name .. ": " .. miss .. " cubes outside the rough boxes")
		end
	end
	local e = seen[id] or { { 1e9, 0 }, { 1e9, 0 }, { 1e9, 0 }, { 1e9, 0 }, #cubes.Sections, parts, big }
	if not seen[id] then table.insert(list, id) end
	seen[id] = e
	for k, v in ipairs({ n, #boxes, #boxes * 12, rough }) do e[k][1], e[k][2] = math.min(e[k][1], v), math.max(e[k][2], v) end
	e[5], e[6], e[7] = math.max(e[5], #cubes.Sections), math.max(e[6], parts), math.max(e[7], big)
end
took("looks")
print("per part: cubes, boxes in its mesh, triangles (12 a box, the merge leaves out what lies inside), rough boxes, sections, parts whole")
for _, id in ipairs(list) do
	local e = seen[id]
	print(("  %-18s %d-%d cubes, %d-%d boxes, %d-%d triangles, %d-%d rough boxes, %d sections of at most %d cells, %d parts"):format(id, e[1][1], e[1][2], e[2][1], e[2][2],
		e[3][1], e[3][2], e[4][1], e[4][2], e[5], e[7], e[6]))
end

---------------------------------------------------------------- crumbling
-- May cube i rest on cube j? 1 = yes, 2 = yes, but sideways, false = no. Right under it always. A cube with nothing under it in
-- the whole part hangs: on its neighbours in the row, or on a roof's step below (one down, one across). So do those of row `deck`
-- that carry something: they lie like a lintel between the posts under its corners.
local function touches(cubes, i, j, deck)
	local dx, dy, dz = cubes.X[j] - cubes.X[i], cubes.Y[j] - cubes.Y[i], cubes.Z[j] - cubes.Z[i]
	if dy == -1 and dx == 0 and dz == 0 then return 1 end
	if cubes.Y[i] ~= deck and cubes.At(cubes.X[i], cubes.Y[i] - 1, cubes.Z[i]) then return false end
	if math.abs(dx) + math.abs(dz) ~= 1 then return false end
	if dy == 0 then return 2 end
	return dy == -1 and cubes.Y[i] > cubes.Cells[2] and 1
end

-- the standing cubes that aren't held, found by flooding up from the ground
local function grounded(cubes, standing, reach, deck)
	local rows, dist = {}, {}
	for i = 1, cubes.N do
		if standing[i] then
			local y = cubes.Y[i]
			rows[y] = rows[y] or {}
			table.insert(rows[y], i)
		end
	end
	local floating = 0
	local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	for y = 0, cubes.Tallest do
		local left = {}
		for _, i in ipairs(rows[y] or {}) do
			local x, z = cubes.X[i], cubes.Z[i]
			local below = cubes.At(x, y - 1, z)
			local held = y == 0 or (below and dist[below] ~= nil)
			if not held and not below and y > cubes.Cells[2] then
				for _, d in ipairs(SIDES) do
					local k = cubes.At(x + d[1], y - 1, z + d[2])
					if k and dist[k] then held = true end
				end
			end
			if held then dist[i] = 0 else table.insert(left, i) end
		end
		for r = 1, reach do
			local new = {}
			for _, i in ipairs(left) do
				if not dist[i] and (y == deck or not cubes.At(cubes.X[i], y - 1, cubes.Z[i])) then
					for _, d in ipairs(SIDES) do
						local k = cubes.At(cubes.X[i] + d[1], y, cubes.Z[i] + d[2])
						if k and dist[k] and dist[k] < r then new[i] = r end
					end
				end
			end
			for i, v in pairs(new) do dist[i] = v end
		end
		for _, i in ipairs(left) do if not dist[i] then floating += 1 end end
	end
	return floating
end

local function hitSets(cubes)
	local z, x = cubes.Cells[3] * CUBE / 2, cubes.Cells[1] * CUBE / 2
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
			sets.room = { { Min = V3(-9, 6, -9), Max = V3(9, 18, 9) } }
			sets.half = { { Min = V3(0, 6, -9), Max = V3(18, 18, 9) } }
		end
		sets.turret = { { Min = V3(-1.5, 6, -1.5), Max = V3(1.5, 9.5, 1.5) } }
	end
	local z = l[1] == "Room" and 9 or 2.25
	sets.bracket = { { Min = V3(1.6, 0.1, z), Max = V3(4.4, 3, z + 3) } }
	return sets
end

local FAR = 26 -- cells: how far what carries something may hang between its posts
local orders, looked = 0, 0
local function proved(cubes, order, standing, reach, deck, label)
	orders += 1
	local place, n = {}, #order
	for k, i in ipairs(order) do place[i] = k end
	local bad, far = 0, 0
	for _, i in ipairs(order) do
		local j = order.Rests[i]
		if cubes.Y[i] > 0 then
			local how = j and j ~= 0 and touches(cubes, i, j, deck)
			if not how or not place[j] or place[j] <= place[i] or (standing and not standing[j]) then bad += 1 end
			local r, k = 0, i -- how far out it hangs
			while r <= reach and k ~= 0 and cubes.Y[k] > 0 and (order.Rests[k] or 0) ~= 0 and touches(cubes, k, order.Rests[k], deck) == 2 do
				r += 1
				k = order.Rests[k]
			end
			far = math.max(far, r)
		end
	end
	check(bad == 0, label .. ": " .. bad .. " cubes float at some point")
	check(far <= reach, label .. ": a cube hangs " .. far .. " cubes out")
	return place, n
end

-- the same parts, and a flat room with each set of ways, the styles in turn
local CRUMBLE = table.clone(LOOKS)
for w, ways in ipairs(WAYS) do table.insert(CRUMBLE, { "Room", STYLES[(w + w // 4) % 4 + 1], w // 8 % 2 + 1, "Flat", ways }) end
for number, l in ipairs(CRUMBLE) do
	local all = number <= #LOOKS
	for hitName, hits in pairs(hitSets(cubesOf(l))) do
		if (all or hitName == "front" or hitName == "corner" or hitName == "none") and mine() then
		local cubes = cubesOf(l)
		local n, NX, NZ = cubes.N, cubes.Cells[1], cubes.Cells[3]
		for carryName, carried in pairs(carriedSets(l)) do
			local label = nameOf(l) .. ", hits " .. hitName .. ", carries " .. carryName
			local order = CP.Order(cubes, hits, carried or nil)
			local once, dup = {}, 0
			for _, i in ipairs(order) do if once[i] then dup += 1 end once[i] = true end
			check(#order == n and dup == 0, label .. ": the order isn't every cube once")
			local reach = carried and FAR or Data.Crumble.Reach
			local deck = carried and math.min(math.floor(carried[1].Min.Y / CUBE + cubes.Cells[2] / 2 + 0.01), cubes.Cells[2] - 1) or nil
			local place = proved(cubes, order, nil, reach, deck, label)
			-- Standing: matches the health, never 0 above 0 health
			local last = order.Last
			for _, h in ipairs({ 1, 0.75, 0.5, 0.25, 0.05, 0.01, 0.0001, 0 }) do
				local k = CP.Standing(order, h)
				if h == 1 then check(k == n, label .. ": not whole at 100%")
				elseif h == 0 then check(k == 0, label .. ": cubes left at 0%")
				elseif h <= Data.LastFrac then check(k == last and k > 0, label .. ": " .. k .. " cubes at " .. h)
				else
					local share = (k - last) / (n - last)
					check(math.abs(share - (h - Data.LastFrac) / (1 - Data.LastFrac)) <= 1.5 / (n - last), label .. ": " .. k .. " cubes at " .. h)
				end
			end
			-- the last ones: two rows, the whole width of the part (a room: all the way round)
			local stays, high = {}, 0
			for k = n - last + 1, n do
				local i = order[k]
				if cubes.Y[i] == 0 then stays[i] = true elseif cubes.Y[i] > 1 then high += 1 end
			end
			check(high == 0 or carryName ~= "nothing", label .. ": the last ones aren't the lowest two rows")
			local gaps = 0
			for x = 0, NX - 1 do
				if l[1] == "Wall" then
					local any = false
					for z = 0, NZ - 1 do any = any or stays[cubes.At(x, 0, z)] end
					if not any then gaps += 1 end
				else
					for z = 0, NZ - 1 do
						if (x == 0 or x == NX - 1 or z == 0 or z == NZ - 1) and not stays[cubes.At(x, 0, z)] then gaps += 1 end
					end
				end
			end
			check(gaps == 0, label .. ": " .. gaps .. " gaps in the last row")
			-- what carries goes late: the deck under a room outlives every cube of the walls that isn't a post
			if carryName == "room" then
				local firstDeck, late = math.huge, 0
				for x = 0, NX - 1 do for z = 0, NZ - 1 do
					local i = cubes.At(x, cubes.Cells[2] - 1, z)
					if i then firstDeck = math.min(firstDeck, place[i]) end
				end end
				for i = 1, n do
					local corner = (cubes.X[i] < 2 or cubes.X[i] > NX - 3) and (cubes.Z[i] < 2 or cubes.Z[i] > NZ - 3)
					if cubes.Y[i] >= 2 and cubes.Y[i] < cubes.Cells[2] - 2 and not corner and place[i] > firstDeck then late += 1 end
				end
				check(late == 0, label .. ": " .. late .. " wall cubes outlive the deck that carries a room")
			end
			-- it starts where it is hit: the first 2% of a room are all on that side, and so is most of the first 15%
			if hitName == "front" and carryName == "nothing" and l[4] ~= "Pointed" then
				local inFront, a, b = 0, 0, 0
				for k = 1, n do
					local z = cubes.Z[order[k]]
					if k <= n * 0.02 and z >= NZ / 2 and l[1] == "Room" then inFront += 1 end
					if k <= n * 0.15 then a += z / math.floor(n * 0.15) end
					b += z / n
				end
				check(inFront == 0, label .. ": " .. inFront .. " of the first cubes go on the far side")
				check(a < b - 0.3, ("%s: the front doesn't go first (%.2f, %.2f)"):format(label, a, b))
			end
			-- a new hit half way: only standing cubes, still nothing floats
			if hitName == "front" or hitName == "none" then
				local half = {}
				for k = n // 2 + 1, n do half[order[k]] = true end
				local re = CP.Order(cubes, { V3(0, -2, NZ * CUBE / 2) }, carried or nil, half)
				check(#re == n - n // 2, label .. ": the new order has " .. #re .. " cubes")
				proved(cubes, re, half, reach, deck, label .. ", hit again half way")
			end
			-- and without the module's word for it
			if (number % 7 == 1 or l[5] and l[5][2] and number % 5 == 0) and hitName ~= "side" and hitName ~= "back" then
				local standing, floats = {}, 0
				for i = 1, n do standing[i] = true end
				floats += grounded(cubes, standing, reach, deck)
				for k, i in ipairs(order) do
					standing[i] = nil
					if k % 160 == 0 then
						looked += 1
						floats += grounded(cubes, standing, reach, deck)
					end
				end
				check(floats == 0, label .. ": " .. floats .. " cubes float, looked at from the ground up")
			end
		end
		end
	end
end
print(("crumbling: %d orders proved from the first to the last cube, %d states looked at from the ground up"):format(orders, looked))
took("crumbling")

---------------------------------------------------------------- building back up
for number, l in ipairs(CRUMBLE) do
	if (number > #LOOKS and number % 4 > 0) or not mine() then continue end
	local cubes = cubesOf(l)
	local rise = CP.Rise(cubes, nil)
	check(#rise == cubes.N, nameOf(l) .. ": rise has " .. #rise)
	local standing, bad, up = {}, 0, 0
	for k, i in ipairs(rise) do
		local x, y, z = cubes.X[i], cubes.Y[i], cubes.Z[i]
		local held = y == 0
		for _, d in ipairs({ { 0, -1, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 1, -1, 0 }, { -1, -1, 0 }, { 0, -1, 1 }, { 0, -1, -1 } }) do
			local j = not held and cubes.At(x + d[1], y + d[2], z + d[3])
			if j and standing[j] and touches(cubes, i, j) then held = true end
		end
		if not held then bad += 1 end
		standing[i] = true
		if k % 100 == 0 then up += grounded(cubes, standing, Data.Crumble.Reach) end
	end
	check(bad == 0 and up == 0, ("%s: %d cubes come before what they rest on, %d float on the way"):format(nameOf(l), bad, up))
	local half = some(cubes.N, 11, 2)
	local missing = 0
	for i = 1, cubes.N do if not half[i] then missing += 1 end end
	check(#CP.Rise(cubes, half) == missing, nameOf(l) .. ": rise of what is missing")
end

---------------------------------------------------------------- how long it takes
took("building back up")
print("time per call, plain-Luau vectors (Lune, no native code)")
local L = require("@lune/luau").load(require("@lune/fs").readFile("tools/castle/plain_math.luau"))()
local LIMIT = 3 -- ms
for _, l in ipairs({ { "Wall", "Stone", 1, "Battlements" }, { "Room", "Timber", 1, "Flat", { "1,3", true, true } }, { "Room", "Sandstone", 1, "Pointed", { "", false, true } } }) do
	if not mine() then continue end
	-- a look nobody needed yet: how long in all, and the longest stretch between two pauses (best of a few runs)
	local all, stretches = math.huge, {}
	local cubes, fresh
	local hits = { L.Vector3.new(-2, -3, -9), L.Vector3.new(2, -3, -9), L.Vector3.new(0, -2, -9) }
	for run = 1, 30 do
		if run > 10 then
			if math.max(table.unpack(stretches)) < LIMIT then break end
			task.wait(0.5)
		end
		fresh = loader.load(L.Vector3)
		local start = os.clock()
		local at, k = start, 0
		local function pause() -- (each stretch at its best of all the runs: other programs on this machine don't count)
			k += 1
			stretches[k] = math.min(stretches[k] or math.huge, (os.clock() - at) * 1000)
			at = os.clock()
		end
		cubes = cubesOf(l, fresh, pause)
		pause()
		for k in ipairs(cubes.Looks) do fresh.Print(cubes, k, pause) end -- (does it still fit what was baked?)
		pause()
		fresh.Rise(cubes, nil, pause)
		pause()
		all = math.min(all, (os.clock() - start) * 1000)
	end
	local order = fresh.Order(cubes, hits)
	local half = {}
	for k = cubes.N // 2, cubes.N do half[order[k]] = true end
	local function time(fn)
		local best = math.huge
		for try = 1, 6 do -- (other programs on this machine slow it down: over the limit it waits a while and tries again)
			for _ = 1, 40 do
				local a = os.clock()
				fn()
				best = math.min(best, os.clock() - a)
			end
			if best * 1000 < LIMIT then break end
			task.wait(2)
		end
		return best * 1000
	end
	local t = {
		["order"] = time(function() fresh.Order(cubes, hits) end), ["order of a half"] = time(function() fresh.Order(cubes, hits, nil, half) end),
		["rise"] = time(function() fresh.Rise(cubes, half) end),
		["a section's mortar"] = time(function() fresh.Core(cubes, 1, half) end), ["a section in rough boxes"] = time(function() fresh.Plain(cubes, 1, half) end),
		["a whole look in rough boxes"] = time(function() fresh.Plain(cubes, cubes.Looks[1].Sections) end),
		["a section's mesh"] = time(function() fresh.Mesh(cubes, 1, 1) end), ["the longest stretch of a new look"] = math.max(table.unpack(stretches)),
	}
	local text = {}
	for what, ms in pairs(t) do
		table.insert(text, ("%s %.2f"):format(what, ms))
		check(ms < LIMIT, ("%s %s: %s takes %.2f ms"):format(l[1], l[4], what, ms))
	end
	table.sort(text)
	print(("  %s %s: a new look %.1f ms in all, spread over frames; "):format(l[1], l[4], all) .. table.concat(text, ", "))
end

took("times")
print(("part %d of %d, %d pieces of work: %d checks, %d failed"):format(PART, PARTS, taken, checks, failed))
if failed > 0 then process.exit(1) end
