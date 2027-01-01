--!nocheck
-- cube_tests.luau: tests of what castle parts are drawn as (Util.CastleParts, CastleShapes, CastleMasonry, CastleSeams). From the
-- repo root:   lune run tools/castle/cube_tests.luau [k/n]       k/n = only the k-th of n shares of it (all of them: everything)
-- The parts: every shape on its own in every style and variant with each roof, and every different part of whole castles (the
--   samples of Data.CastleParts and random ones), the styles in turn. For each of them:
--   the cubes: no cell twice, each in one stone, each stone in one section, none empty, the same on every machine
--   what its looks count on beside them is there
--   what is drawn: a stone, its pieces and its single cubes fill the same box; a part looks the same as one mesh, as the meshes
--     of its sections and as stones (rays); nothing too thin; rough boxes cover the same cells
--   crumbling, with hits from several sides, with and without something on top: nothing ever floats, what stands matches the
--     health, it starts where it is hit, what is left at 1% still bars the way; building back up
-- Whole castles: no cube of one part in a cube of another; no two colours in one plane anywhere (that would flicker), over all
--   parts together; what stops a player (CastleGrid.Solids) is what one sees, doorways and hatches are open and nothing else is.
-- How long the maths takes.
-- "Nothing floats" is proved, not sampled: each cube has a support that is allowed by the rule written here (touches) and that
-- goes after it.
local process = require("@lune/process")
local R = require("./rules")
local loader = require("./load")
local Draw = require("./draw")
local CP, Data, Masonry, Shapes, Lay = Draw.Parts, Draw.Data, Draw.Masonry, Draw.Shapes, select(6, loader.load())
local Planned, Random = require("./planned")(R), require("./random_castle")(R)
local task = require("@lune/task")
local V3 = require("@lune/roblox").Vector3.new
local CUBE, B = Data.Cube, Data.Build
local STEP, ROWS, PER = B.Step, B.Rows, Lay.PerFrame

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
		if failed <= 60 then print("FAIL  " .. text) end
	end
	return ok
end
local began = os.clock()
local function took(what)
	print(("  [%s: %.0f s]"):format(what, os.clock() - began))
	began = os.clock()
end

local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
local OWN = {} -- rolled structures with stonework of their own
for id, own in pairs(Data.Styles) do if own.Like then table.insert(OWN, id) end end
table.sort(OWN)
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local WAYS = { { -1, 0, 0 }, { 1, 0, 0 }, { 0, -1, 0 }, { 0, 1, 0 }, { 0, 0, -1 }, { 0, 0, 1 } }

---------------------------------------------------------------- the castles, and the parts looked at closely
local castles = {} -- { Name, { { Part, Looks, Plan, Id } }, ix, ways }
local DYES, TEETH, ROOFS, SIGNS = {}, {}, {}, table.clone(R.Trims.SignOrder)
for id in pairs(R.Trims.Dyes) do table.insert(DYES, id) end
table.sort(DYES)
for _, id in ipairs(R.Trims.TopOrder) do table.insert(R.Trims.Tops[id].Kind == "Roof" and ROOFS or TEETH, id) end
table.insert(SIGNS, "GalaxyHall") table.insert(SIGNS, "None")
check(#TEETH == 8 and #ROOFS == 3 and #DYES == 10, "the tops and dyes: " .. #TEETH .. " " .. #ROOFS .. " " .. #DYES)
local function dressed(i, pointed) -- what part i of a castle that wears everything there is wears
	local top = pointed and ROOFS[i % 3 + 1] or TEETH[i % #TEETH + 1]
	return table.concat({ top, DYES[i * 3 % 10 + 1], DYES[i * 7 % 10 + 1], SIGNS[i % #SIGNS + 1] }, "/")
end
local function castle(name, ix, parts, opts, styles, all)
	local ways = R.Ways.Of(ix, opts or {})
	local list = {}
	for i, p in ipairs(parts) do
		local looks = R.Seams.Of(ix, ways, p.Id)
		local text = R.Seams.Text(looks)
		check(R.Seams.Text(R.Seams.Read(text)) == text, name .. ": what lies round " .. p.Shape .. " " .. i .. " reads as something else: " .. text)
		list[i] = { Part = p, Looks = R.Seams.Read(text), Cuts = ways.Cuts[p.Id], Style = styles and styles[(i - 1) % #styles + 1] or p.Style or "Stone", Seed = i }
		if all then
			local looks, text = list[i].Looks or {}, dressed(i, looks.Pointed)
			list[i].Looks, list[i].Worn = looks, text
			looks.Trim = R.Trim.Of(list[i].Style, text)
			check(looks.Trim ~= nil, name .. ": " .. text .. " can't be worn")
		end
	end
	table.insert(castles, { Name = name, List = list, Ix = ix })
end
local function planOf(c, pause) return CP.Plan(c.Part.Shape, c.Style, c.Seed, nil, pause, c.Looks) end -- (its looks say whether it has a roof)
for _, name in ipairs({ "Ring", "Star", "Summit" }) do
	local ix, list, opts = Planned[name]()
	castle(name, ix, list, opts, name ~= "Summit" and STYLES or nil)
end
do -- parts that stick out over the one below, over every side and corner, and next to a neighbour
	local rows = {
		{ "Gate", 0, 2 }, { "Room", 0, 0, 1 }, { "Wall", 12, 0 }, { "Room", 11, -1, 1 }, { "Wall", 24, 0 }, { "Wall", 24, 6 }, { "Room", 24, 0, 1 },
		{ "TowerSquare", 36, 0 }, { "Room", 35, -1, 1 }, { "Room", 48, 0 }, { "Room", 45, -3, 1 }, { "TowerSquare", 60, 0 }, { "TowerRound", 59, -1, 1 },
		{ "Gate", 72, 2 }, { "TowerRound", 72, 0, 1 }, { "Wall", 84, 0, 0, 1 }, { "Wall", 86, 0 }, { "Room", 84, -2, 1 }, { "Gate", 98, 0, 0, 1 }, { "Room", 96, 0, 1 },
	}
	local list = {}
	for i, r in ipairs(rows) do list[i] = { Id = i, Shape = r[1], X = r[2], Z = r[3], Level = r[4] or 0, Turn = r[5] or 0, Roof = i % 3 == 0 and "Pointed" or "Battlements" } end
	castle("Jetties", R.Graph.Index(list), list, nil, STYLES)
	castle("Jetties dressed", R.Graph.Index(list), list, nil, { "Marble", "Stone", "Timber", "Sandstone" }, true)
end
for n, name in ipairs({ "Star", "Ring" }) do -- with the tops, colours and signs a player can choose (Data.CastleTrims)
	local ix, list, opts = Planned[name]()
	for i, p in ipairs(list) do if i % 2 == n % 2 then p.Roof = "Pointed" end end
	castle(name .. " dressed", ix, list, opts, { STYLES[n + 2], STYLES[n] }, true)
end
for seed = 1, 4 do
	local ix, list = Random(seed * 11, 35, { High = 0.45 })
	for i, p in ipairs(list) do if i % 3 == 0 then p.Roof = "Pointed" end end
	castle("random " .. seed, ix, list, nil, { STYLES[seed], STYLES[seed % 4 + 1] })
end

local owned = #castles + 1
if #OWN > 0 then
	local ix, list, opts = Planned.Ring()
	castle("Ring own", ix, list, opts, OWN)
	ix, list, opts = Planned.Star()
	castle("Star own", ix, list, opts, OWN)
end

local LOOKS = {} -- { Shape, Style, Seed, Roof, Looks, Name }
for _, shape in ipairs(B.Order) do
	local body = B.Shapes[shape].Body
	for s, style in ipairs(STYLES) do
		for seed = 1, shape == "Wall" and Data.Faces or Data.Variants do
			for _, roof in ipairs({ "Battlements", "Pointed", "Flat" }) do
				if roof == "Battlements" or roof == "Flat" and s == seed or roof == "Pointed" and (body == "Hollow" or body == "Round") then
					table.insert(LOOKS, { Shape = shape, Style = style, Seed = seed, Roof = roof, Alone = true, Name = table.concat({ shape, style, tostring(seed), roof }, " ") })
				end
			end
		end
	end
end
for _, shape in ipairs(B.Order) do
	for _, style in ipairs(OWN) do
		for seed = 1, shape == "Wall" and Data.Faces or Data.Variants do
			table.insert(LOOKS, { Shape = shape, Style = style, Seed = seed, Roof = "Battlements", Alone = true, Name = table.concat({ shape, style, tostring(seed) }, " ") })
		end
	end
end
do
	local seen, n = {}, 0
	for k, c in ipairs(castles) do
		for i, p in ipairs(c.List) do
			local key = p.Part.Shape .. R.Seams.Text(p.Looks) .. (p.Worn or "") .. (k >= owned and p.Style or "")
			if not seen[key] then
				seen[key] = true
				n += 1
				table.insert(LOOKS, { Shape = p.Part.Shape, Style = (p.Worn or k >= owned) and p.Style or STYLES[n % 4 + 1], Seed = p.Seed, Roof = p.Looks.Pointed and "Pointed" or "Battlements", Looks = p.Looks, Name = ("%s %d (%s)"):format(c.Name, i, p.Part.Shape) })
			end
		end
	end
	print(("%d castles, %d parts looked at closely, %d of them out of castles"):format(#castles, #LOOKS, n))
end
local function cubesOf(l, from, pause) return (from or CP).Cubes(l.Shape, l.Style, l.Seed, not l.Looks and l.Roof or nil, pause, l.Looks) end
local function some(n, seed, one) -- a set without about one in `one` of 1..n
	local set, r = {}, seed
	for i = 1, n do
		r = (r * 16807) % 2147483647
		set[i] = r % one > 0 or nil
	end
	return set
end
-- a look's meshes (or one of its sections') where they lie in the part: { x, y, z, sx, sy, sz, color, yaw }
local function placed(plan, l, k, kind)
	local out = {}
	local ox, oy, oz, t = CP.LookAt(plan, l)
	local c, s = ({ 1, 0, -1, 0 })[t + 1], ({ 0, 1, 0, -1 })[t + 1]
	for n, list in ipairs({ CP.Mesh(plan, l, k) }) do
		if not kind or kind == n then
			for _, b in ipairs(list) do
				local yaw, sx, sz = b[9], b[4], b[6]
				if yaw then yaw -= t * math.pi / 2 elseif t % 2 == 1 then sx, sz = sz, sx end
				table.insert(out, { ox + b[1] * c - b[3] * s, oy + b[2], oz + b[1] * s + b[3] * c, sx, b[5], sz, b[7], yaw, plan.Looks[l].Name })
			end
		end
	end
	return out
end

---------------------------------------------------------------- two colours in one plane
-- boxes = { x, y, z, sx, sy, sz, color, yaw, name }, all in one space -> how many places, and which, as a text
local THIN = 0.07 -- a strip narrower than this isn't seen
local function flickers(boxes)
	local classes = {}
	for _, b in ipairs(boxes) do -- by how they are turned (a quarter turn is the same grid)
		local yaw = (b[8] or 0) % (math.pi / 2)
		if yaw > math.pi / 2 - 1e-4 then yaw = 0 end
		local key = math.floor(yaw * 1000 + 0.5)
		local c = classes[key]
		if not c then
			c = { Cos = math.cos(yaw), Sin = math.sin(yaw), Yaw = yaw }
			classes[key] = c
		end
		local quarter = math.floor(((b[8] or 0) - yaw) / (math.pi / 2) + 0.5) % 2 == 1
		table.insert(c, { b[1] * c.Cos - b[3] * c.Sin, b[2], b[1] * c.Sin + b[3] * c.Cos, quarter and b[6] or b[4], b[5], quarter and b[4] or b[6], b[7], b })
	end
	local count, kinds, names = 0, {}, {}
	-- (what may hide it: any box, turned or not)
	local GRID = 3
	local cells = {}
	for _, b in ipairs(boxes) do
		local r = b[8] and (b[4] + b[6]) / 2
		local ex, ez = r or b[4] / 2, r or b[6] / 2
		for x = math.floor((b[1] - ex) / GRID), math.floor((b[1] + ex) / GRID) do
			for y = math.floor((b[2] - b[5] / 2) / GRID), math.floor((b[2] + b[5] / 2) / GRID) do
				for z = math.floor((b[3] - ez) / GRID), math.floor((b[3] + ez) / GRID) do
					local k = (x + 200) + (y + 200) * 500 + (z + 200) * 250000
					local list = cells[k]
					if list then list[#list + 1] = b else cells[k] = { b } end
				end
			end
		end
	end
	local function hiddenAt(x, y, z, i, j)
		for _, o in ipairs(cells[(math.floor(x / GRID) + 200) + (math.floor(y / GRID) + 200) * 500 + (math.floor(z / GRID) + 200) * 250000] or {}) do
			if o ~= i and o ~= j and math.abs(o[2] - y) < o[5] / 2 then
				local dx, dz = x - o[1], z - o[3]
				if o[8] then
					local c, s = math.cos(o[8]), math.sin(o[8])
					dx, dz = dx * c - dz * s, dx * s + dz * c
				end
				if math.abs(dx) < o[4] / 2 and math.abs(dz) < o[6] / 2 then return true end
			end
		end
		return false
	end
	for _, class in pairs(classes) do
		local near = {}
		for n, b in ipairs(class) do
			for x = math.floor((b[1] - b[4] / 2) / GRID), math.floor((b[1] + b[4] / 2) / GRID) do
				for y = math.floor((b[2] - b[5] / 2) / GRID), math.floor((b[2] + b[5] / 2) / GRID) do
					for z = math.floor((b[3] - b[6] / 2) / GRID), math.floor((b[3] + b[6] / 2) / GRID) do
						local k = (x + 200) + (y + 200) * 500 + (z + 200) * 250000
						local list = near[k]
						if list then list[#list + 1] = n else near[k] = { n } end
					end
				end
			end
		end
		local done = {}
		for _, list in pairs(near) do
			for p, i in ipairs(list) do
				for q = p + 1, #list do
					local j = list[q]
					local a, b = class[i], class[j]
					if a[7] ~= b[7] and math.abs(a[1] - b[1]) < (a[4] + b[4]) / 2 - THIN and math.abs(a[2] - b[2]) < (a[5] + b[5]) / 2 - THIN
						and math.abs(a[3] - b[3]) < (a[6] + b[6]) / 2 - THIN and not done[i * 65536 + j] then
						done[i * 65536 + j] = true
						for axis = 1, 3 do
							for sign = -1, 1, 2 do
								local face = a[axis] + sign * a[axis + 3] / 2
								if math.abs(face - (b[axis] + sign * b[axis + 3] / 2)) < 0.004 and not (axis == 2 and sign == -1) then
									-- (seen = not right behind another box; a strip of a few hundredths at the end of it does not count)
									local open, seen = nil, 0
									for _, f in ipairs({ 0.13, 0.36, 0.5 }) do
										local v = {}
										for w = 1, 3 do
											local lo, hi = math.max(a[w] - a[w + 3] / 2, b[w] - b[w + 3] / 2), math.min(a[w] + a[w + 3] / 2, b[w] + b[w + 3] / 2)
											v[w] = lo + (hi - lo) * f
										end
										v[axis] = face + sign * 0.07
										local x, z = v[1] * class.Cos + v[3] * class.Sin, v[3] * class.Cos - v[1] * class.Sin
										if not hiddenAt(x, v[2], z, a[8], b[8]) then open, seen = { x, v[2], z }, seen + 1 end
									end
									if seen >= 2 then
										count += 1
										local x, y = tostring(a[8][9]), tostring(b[8][9])
										local kind = math.min(1, #x) > 0 and x < y and x .. " / " .. y or y .. " / " .. x
										if not kinds[kind] then
											kinds[kind] = { 0, ("%.2f, %.2f, %.2f axis %d"):format(open[1], open[2], open[3], axis) }
											table.insert(names, kind)
										end
										kinds[kind][1] += 1
									end
								end
							end
						end
					end
				end
			end
		end
	end
	table.sort(names, function(a, b) return kinds[a][1] > kinds[b][1] end)
	for n, kind in ipairs(names) do names[n] = ("%d x %s at %s"):format(kinds[kind][1], kind, kinds[kind][2]) end
	return count, table.concat(names, "\n        ", 1, math.min(#names, 12))
end

---------------------------------------------------------------- cubes, stones, sections, and what is drawn
local BUDGET = { Wall = { 12000, 14 }, Bridge = { 12000, 14 }, Stairs = { 12000, 14 }, SlantWall = { 12000, 14 } } -- triangles, parts drawn (BUILD.md part E)
local ROOM = { 18000, 24 }
local costs, order_ = {}, {}
for number, l in ipairs(LOOKS) do
	if not mine() then continue end
	local cubes, name = cubesOf(l), l.Name
	local n = cubes.N
	local seen, twice, first = {}, 0, nil
	for i = 1, n do
		local f = cubes.Stones[cubes.Of[i]].F
		local k = Lay.Key(cubes.X[i], cubes.Y[i], cubes.Z[i]) + (f or 0) * PER
		if seen[k] or cubes.At(cubes.X[i], cubes.Y[i], cubes.Z[i], f) ~= i then
			twice += 1
			first = first or ("%d,%d,%d of grid %d"):format(cubes.X[i], cubes.Y[i], cubes.Z[i], f or 0)
		end
		seen[k] = true
	end
	check(twice == 0, ("%s: %d cells twice, first %s"):format(name, twice, tostring(first)))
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
		big = math.max(big, section.N)
		if section.From ~= after + 1 or section.To - section.From + 1 ~= section.N then wrong += 1 end
		after = section.To
		check(section.N > 0 and #section.Stones > 0, name .. ": section " .. k .. " is empty")
		for i = section.From, section.To do if cubes.SectionOf[cubes.Of[i]] ~= k then wrong += 1 end end
	end
	check(inStone == n and inSection == n and wrong == 0, ("%s: %d cubes, %d in stones, %d in sections, %d wrong"):format(name, n, inStone, inSection, wrong))
	-- a stone that isn't drawn because nothing of it shows (its look counts on what lies beside it): cubes on every side of it,
	-- or another part
	local bare, whose = 0, nil
	for _, st in ipairs(cubes.Stones) do
		if st.Hidden then
			for x = st.X0 - 1, st.X1 + 1 do for y = math.max(st.Y0 - 1, 0), st.Y1 + 1 do for z = st.Z0 - 1, st.Z1 + 1 do
				local out = ((x < st.X0 or x > st.X1) and 1 or 0) + ((y < st.Y0 or y > st.Y1) and 1 or 0) + ((z < st.Z0 or z > st.Z1) and 1 or 0)
				local own = st.F or x >= 0 and z >= 0 and x < cubes.Cells[1] and z < cubes.Cells[3]
				local k = out == 1 and own and cubes.At(x, y, z, st.F)
				if out == 1 and own and (not k or cubes.Stones[cubes.Of[k]].Low) then
					bare += 1
					whose = whose or ("%s beside %d,%d,%d of grid %d"):format(st.Role, x, y, z, st.F or 0)
				end
			end end end
		end
	end
	check(bare == 0, ("%s: %d sides of stones that aren't drawn show, first %s"):format(name, bare, tostring(whose)))
	-- the same again from a fresh copy of the module, also when it is spread over frames
	if l.Alone and l.Seed == 1 or number % 9 == 0 then
		local fresh = loader.load()
		local again = cubesOf(l, fresh, function() end)
		local same = again.N == n
		for i = 1, n do if again.X[i] ~= cubes.X[i] or again.Y[i] ~= cubes.Y[i] or again.Z[i] ~= cubes.Z[i] or again.Of[i] ~= cubes.Of[i] then same = false break end end
		for k in ipairs(cubes.Looks) do if fresh.Print(again, k) ~= CP.Print(cubes, k) then same = false end end
		check(same, name .. ": not the same twice")
	end

	------------------------------------------------------------ what is drawn
	local gone = some(n, 7 + number, 3)
	local volumeOff, coverOff, thin, low = 0, 0, 0, 0
	for s, st in ipairs(cubes.Stones) do
		local x, y, z, sx, sy, sz, yaw = CP.StoneFrame(cubes, s)
		if math.min(sx, sy, sz) < ((st.Role == "Slit" or st.Role == "Screen") and 0.1 or 0.2) then thin += 1 whose = st.Role end
		if y - sy / 2 < -cubes.Cells[2] * CUBE / 2 - 1e-3 then low += 1 end
		local c, d = math.cos(yaw or 0), math.sin(yaw or 0)
		local sum, stand, inPieces, a, b = 0, 0, 0, 0, 0
		for i = cubes.First[s], cubes.First[s + 1] - 1 do
			local cx, cy, cz, ax, ay, az = CP.CubeFrame(cubes, i)
			sum += ax * ay * az
			local dx, dz = cx - x, cz - z
			dx, dz = dx * c - dz * d, dx * d + dz * c
			if math.abs(dx) + ax / 2 > sx / 2 + 1e-6 or math.abs(cy - y) + ay / 2 > sy / 2 + 1e-6 or math.abs(dz) + az / 2 > sz / 2 + 1e-6 then volumeOff += 1 end
			if gone[i] then
				stand += 1
				a += ax * ay * az
			end
		end
		if math.abs(sum - sx * sy * sz) > 1e-6 then volumeOff += 1 end
		-- in pieces: every standing cube in one of them, the same box as its cubes
		for _, p in ipairs(CP.StoneBoxes(cubes, s, gone)) do
			for px = p[1], p[4] do for py = p[2], p[5] do for pz = p[3], p[6] do
				local i = cubes.At(px, py, pz, st.F)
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
	check(thin == 0 and low == 0, ("%s: %d stones too thin (%s), %d in the ground"):format(name, thin, tostring(whose), low))

	local boxes, parts, held, hung = {}, 0, 0, 0 -- (held = the boxes of the brackets under what sticks out over it, hung = its cloth: on top of its budget)
	local sections = {}
	for look, own in ipairs(cubes.Looks) do
		local whole = placed(cubes, look)
		parts += 1 + (#placed(cubes, look, nil, 2) > 0 and 1 or 0)
		table.move(whole, 1, #whole, #boxes + 1, boxes)
		if own.Name:sub(1, 5) == "Jetty" then held += #whole end
		if own.Name:match("^%a+"):match("^Banner") or own.Name:match("^Pennant") or own.Name:match("^Flag") then hung += #whole end
		for q, k in ipairs(own.Sections) do
			sections[k] = placed(cubes, look, q)
			local flat = 0
			for _, b in ipairs(sections[k]) do if math.min(b[4], b[5], b[6]) < 0.05 then flat += 1 end end
			check(flat == 0, ("%s: %d boxes of a section of %s are too thin"):format(name, flat, own.Name))
		end
	end
	local budget = BUDGET[l.Shape] or ROOM
	check((#boxes - held - hung) * 12 <= budget[1] * 1.1 and held * 12 <= 3000 and hung * 12 <= 2400, ("%s: %d triangles, %d of them brackets, %d cloth"):format(name, #boxes * 12, held * 12, hung * 12))
	do -- (also out of a castle: the parts beside it may be down)
		local count, at = flickers(boxes)
		check(count == 0, ("%s: %d places with two colours in one plane:\n        %s"):format(name, count, at))
	end

	-- the same to the eye, as stones, as a mesh of each section and as one mesh: what a ray from outside, or from inside a
	-- room, meets first
	do
		local sets = { {}, {}, {} }
		local function put(set, b, color)
			local yaw = b[8] or 0
			table.insert(sets[set], { b[1], b[2], b[3], b[4], b[5], b[6], tostring(color), math.cos(yaw), math.sin(yaw) })
		end
		local dark = CP.Color(l.Style, "Core", 1)
		for k, section in ipairs(cubes.Sections) do
			for _, s in ipairs(section.Stones) do
				if not cubes.Stones[s].Hidden then
					local x, y, z, sx, sy, sz, yaw = CP.StoneFrame(cubes, s)
					put(1, { x, y, z, sx, sy, sz, nil, yaw }, CP.StoneColor(cubes, s))
				end
			end
			for _, b in ipairs(CP.Core(cubes, k)) do put(1, { b[1], b[2], b[3], b[4], b[5], b[6], nil, b[9] }, dark) end
			for _, b in ipairs(sections[k]) do put(2, b, b[7]) end
		end
		for _, b in ipairs(boxes) do put(3, b, b[7]) end
		local function meets(list, o, d)
			local best, color = math.huge, "nothing"
			for _, b in ipairs(list) do
				local px, pz, dx, dz = o[1] - b[1], o[3] - b[3], d[1], d[3]
				if b[9] ~= 0 then
					px, pz, dx, dz = px * b[8] - pz * b[9], px * b[9] + pz * b[8], dx * b[8] - dz * b[9], dx * b[9] + dz * b[8]
				end
				local py = o[2] - b[2]
				local t0, t1 = 0, best
				local p, q = (-b[4] / 2 - px) / dx, (b[4] / 2 - px) / dx
				if p > q then p, q = q, p end
				if p > t0 then t0 = p end
				if q < t1 then t1 = q end
				if t0 < t1 then
					p, q = (-b[5] / 2 - py) / d[2], (b[5] / 2 - py) / d[2]
					if p > q then p, q = q, p end
					if p > t0 then t0 = p end
					if q < t1 then t1 = q end
					if t0 < t1 then
						p, q = (-b[6] / 2 - pz) / dz, (b[6] / 2 - pz) / dz
						if p > q then p, q = q, p end
						if p > t0 then t0 = p end
						if q < t1 then t1 = q end
						if t0 < t1 and t0 > 0 then best, color = t0, b[7] end
					end
				end
			end
			return color, best < math.huge and ("%.2f,%.2f,%.2f"):format(o[1] + d[1] * best, o[2] + d[2] * best, o[3] + d[3] * best) or ""
		end
		local r = 7 + number
		local function rnd()
			r = (r * 16807) % 2147483647
			return r / 2147483647 - 0.5
		end
		local hx, hy, hz = cubes.Cells[1] * CUBE / 2, cubes.Cells[2] * CUBE / 2, cubes.Cells[3] * CUBE / 2
		local differ = {}
		local RAYS, broken, whole = l.Alone and 700 or 250, 0, 0 -- (a joined end is only seen when the part beside it is gone)
		for ray = 1, RAYS do
			local o, to
			if B.Shapes[l.Shape].Floor and ray % 2 == 0 then
				o, to = { rnd() * (B.Shapes[l.Shape].Gate and 8.4 or hx * 1.4), rnd() * 9, rnd() * hz * 1.4 }, { rnd() * 40, rnd() * 40, rnd() * 40 }
			else
				local a, e = rnd() * 6.283, 0.5 + rnd() * 1.2
				o = { 30 * math.cos(a) * math.cos(e), 30 * math.sin(e), 30 * math.sin(a) * math.cos(e) }
				to = { rnd() * 2 * hx, rnd() * 2 * hy, rnd() * 2 * hz }
			end
			local d = { to[1] - o[1] + 1e-7, to[2] - o[2] + 1e-7, to[3] - o[3] + 1e-7 }
			local a, da = meets(sets[1], o, d)
			local b, db = meets(sets[2], o, d)
			local c = meets(sets[3], o, d)
			if a ~= b then
				broken += 1
				if broken <= 6 and os and process.env.RAY then print(name, ("from %.1f %.1f %.1f to %.1f %.1f %.1f"):format(o[1], o[2], o[3], to[1], to[2], to[3]), a, b, da, db) end
				differ[a .. " / " .. b] = (differ[a .. " / " .. b] or 0) + 1
			end
			if b ~= c then whole += 1 end
		end
		-- (a few rays end deep in a joint, where stones have a side and a mesh has mortar)
		check(broken <= RAYS * (l.Alone and 0.01 or 0.04), ("%s: a section looks different once it is stones: %d of %d rays"):format(name, broken, RAYS))
		if broken > RAYS * (l.Alone and 0.01 or 0.04) then local most, n = nil, 0 for k, v in pairs(differ) do if v > n then most, n = k, v end end print("       most often", n, most) end
		-- (one or two rays in 250 go a quarter of a stud down a joint in one of them and end on its edge in the other)
		check(whole <= 3, ("%s: a part looks different once it is sections: %d of %d rays"):format(name, whole, RAYS))
	end

	-- rough boxes: whole and with holes, over the same cells
	local rough = 0
	for _, standing in ipairs({ false, gone }) do
		for _, own in ipairs(cubes.Looks) do
			local whole = CP.Plain(cubes, own.Sections, standing or nil)
			if not standing then rough += #whole end
			local miss = 0
			for _, k in ipairs(own.Sections) do
				for i = cubes.Sections[k].From, cubes.Sections[k].To do
					if not cubes.Stones[cubes.Of[i]].Hidden and (not standing or standing[i]) then
						local x, y, z = CP.CubeFrame(cubes, i)
						local got = false
						for _, b in ipairs(whole) do
							local dx, dz = x - b[1], z - b[3]
							if b[9] then
								local c, s = math.cos(b[9]), math.sin(b[9])
								dx, dz = dx * c - dz * s, dx * s + dz * c
							end
							if math.abs(dx) < b[4] / 2 + 0.1 and math.abs(b[2] - y) < b[5] / 2 + 0.1 and math.abs(dz) < b[6] / 2 + 0.1 then got = true break end
						end
						if not got then miss += 1 end
					end
				end
			end
			check(miss == 0, name .. ": " .. miss .. " cubes outside the rough boxes of " .. own.Name)
		end
	end
	local id = l.Shape .. " " .. l.Roof
	local e = costs[id]
	if not e then
		e = {}
		costs[id] = e
		table.insert(order_, id)
	end
	for k, v in ipairs({ n, #boxes, #boxes * 12, rough, #cubes.Sections, parts, big }) do
		e[k] = e[k] or { math.huge, 0 }
		e[k][1], e[k][2] = math.min(e[k][1], v), math.max(e[k][2], v)
	end
end
took("looks")
print("per part: cubes, boxes in its meshes, triangles (12 a box, the merge leaves out what lies inside), rough boxes, sections, parts whole, cubes in its biggest section")
for _, id in ipairs(order_) do
	local text = {}
	for k, v in ipairs(costs[id]) do text[k] = v[1] == v[2] and tostring(v[1]) or v[1] .. "-" .. v[2] end
	print(("  %-24s "):format(id) .. table.concat(text, " | "))
end

---------------------------------------------------------------- whole castles
for _, c in ipairs(castles) do
	if not mine() then continue end
	local at, both, first, boxes, cubesHere = {}, 0, nil, {}, {}
	for i, p in ipairs(c.List) do
		local part = p.Part
		local S = B.Shapes[part.Shape]
		local cubes = CP.Fill(planOf(p))
		local w, d = R.Grid.Size(part.Shape, part.Turn)
		local X, Y, Z = (part.X + w / 2) * STEP * CUBE, (part.Level * ROWS + S.Cells[2] / 2) * CUBE, (part.Z + d / 2) * STEP * CUBE
		local _, _, _, yaw = R.Grid.Centre(part)
		local co, si = math.cos(yaw), math.sin(yaw)
		local solids, there = R.Grid.Solids(part.Shape, p.Cuts), {}
		local label = ("%s, part %d (%s)"):format(c.Name, i, part.Shape)
		cubesHere[i] = function(k) return cubes.Stones[cubes.Of[k]].Role .. " of " .. cubes.Looks[cubes.Sections[cubes.SectionOf[cubes.Of[k]]].Look].Name end
		-- no cube in a cube of another part, no cube in the way
		local loose, by = 0, nil
		local n = S.Cells
		for k = 1, cubes.N do
			local x, y, z = CP.CubeFrame(cubes, k)
			local wx, wz = X + x * co + z * si, Z - x * si + z * co
			local key = math.floor(wx / CUBE) .. "," .. math.floor((Y + y) / CUBE) .. "," .. math.floor(wz / CUBE)
			-- (the slanted wall itself, and what stops one there, cuts the corners of the steps beside it)
			local slanted = part.Shape == "SlantWall" and cubes.Stones[cubes.Of[k]].F ~= nil
			if at[key] and at[key] // 65536 ~= i and not slanted then
				local o = at[key]
				both += 1
				first = first or ("%s of %s (%s) at %d,%d,%d in %d %s"):format(cubes.Stones[cubes.Of[k]].Role, label, cubes.Looks[cubes.Sections[cubes.SectionOf[cubes.Of[k]]].Look].Name,
					cubes.X[k], cubes.Y[k], cubes.Z[k], o // 65536, c.List[o // 65536].Part.Shape .. " " .. cubesHere[o // 65536](o % 65536))
			end
			if not slanted then at[key] = i * 65536 + k end
			local cx, cy, cz = x / CUBE + n[1] / 2, y / CUBE + n[2] / 2, z / CUBE + n[3] / 2
			there[math.floor(cx) + math.floor(cy) * 100 + math.floor(cz) * 10000] = true
			if cy < ROWS then -- more than a cube outside of everything solid?
				local near = false
				for _, b in ipairs(solids) do
					for _, o in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
						if R.InBox(b, cx + o[1], cy, cz + o[2]) or R.InBox(b, cx + o[1], cy + 1, cz + o[2]) or R.InBox(b, cx + o[1], cy - 1, cz + o[2]) then near = true break end
					end
					if near then break end
				end
				local role, look = cubes.Stones[cubes.Of[k]].Role, cubes.Looks[cubes.Sections[cubes.SectionOf[cubes.Of[k]]].Look]
				if not near and role ~= "Ladder" and not role:find("~") and cy < 6 and not look.Lift and look.Name:sub(1, 4) ~= "Leg_" then
					loose += 1
					by = by or ("%s at %.0f,%.0f,%.0f"):format(role, cx - 0.5, cy - 0.5, cz - 0.5)
				end
			end
		end
		check(loose == 0, ("%s: %d cubes to walk through, first %s"):format(label, loose, tostring(by)))
		-- what is solid is there to be seen: a cube in or beside every solid cell (glass counts)
		local empty, where = 0, nil
		for _, b in ipairs(solids) do
			if not b.Ramp and not b.Yaw then
				for x = math.ceil(b[1]), math.floor(b[4]) - 1 do for y = math.ceil(b[2]), math.min(math.floor(b[5]), ROWS) - 1 do for z = math.ceil(b[3]), math.floor(b[6]) - 1 do
					local near = false
					for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do near = near or there[x + dx + (y + dy) * 100 + (z + dz) * 10000] end end end
					if not near then
						empty += 1
						where = where or ("%d,%d,%d"):format(x, y, z)
					end
				end end end
			end
		end
		check(empty < 100, ("%s: %d solid cells with nothing to see, first %s"):format(label, empty, tostring(where)))
		-- doorways and hatches are open
		local shut, what = 0, nil
		local function open(x0, y0, z0, x1, y1, z1, allowed)
			for x = x0, x1 - 1 do for y = y0, y1 - 1 do for z = z0, z1 - 1 do
				local k = cubes.At(x, y, z)
				local role = k and cubes.Stones[cubes.Of[k]].Role
				if k and role ~= "Ladder" and not (allowed and allowed(x, y, z)) then
					shut += 1
					what = what or ("%s at %d,%d,%d"):format(role, x, y, z)
				end
			end end end
		end
		for _, door in ipairs(p.Cuts.Doors or {}) do
			local side, a, t = door[1], door[2], S.Thick or S.Inside and 2 or 0
			if S.Floor and t > 0 then
				local e, top = a + B.Door.Width, B.Door.Top
				local function arch(x, y, z) -- (the two top rows' corners)
					local u = (side == 1 or side == 3) and x or z
					return y >= top - 2 and (u < a + 2 or u >= e - 2)
				end
				if side == 1 then open(a, 1, 0, e, top, t, arch) elseif side == 3 then open(a, 1, n[3] - t, e, top, n[3], arch)
				elseif side == 4 then open(0, 1, a, t, top, e, arch) else open(n[1] - t, 1, a, n[1], top, e, arch) end
			end
		end
		for _, h in ipairs(p.Cuts.Up or {}) do open(h[1], S.Ceiling or 15, h[2], h[1] + B.Hatch, ROWS, h[2] + B.Hatch) end
		for _, h in ipairs(p.Cuts.Down or {}) do open(h[1], 0, h[2], h[1] + B.Hatch, 1, h[2] + B.Hatch) end
		check(shut == 0, ("%s: %d cubes in its doorways and hatches, first %s"):format(label, shut, tostring(what)))
		for look in ipairs(cubes.Looks) do
			for _, b in ipairs(placed(cubes, look)) do
				table.insert(boxes, { X + b[1] * co + b[3] * si, Y + b[2], Z - b[1] * si + b[3] * co, b[4], b[5], b[6], b[7], (b[8] or 0) + yaw, i .. " " .. part.Shape .. " " .. b[9] })
			end
		end
	end
	check(both == 0, ("%s: %d cubes in cubes of another part, first %s"):format(c.Name, both, tostring(first)))
	local count, seenAt = flickers(boxes)
	check(count == 0, ("%s: %d places with two colours in one plane:\n        %s"):format(c.Name, count, seenAt))
	print(("%s: %d parts, %d boxes, %d places with two colours in one plane"):format(c.Name, #c.List, #boxes, count))
end
took("castles")

---------------------------------------------------------------- crumbling
-- May cube i rest on cube j? 1 = yes, 2 = yes, but sideways, false = no. Right under it always. A cube with nothing under it in
-- the whole part hangs: on its neighbours in the row, or on a roof's step below (one down, one across). So do those of row `deck`
-- that carry something: they lie like a lintel between the posts under its corners. Cloth hangs from cloth over and beside it.
local function touches(cubes, i, j, deck)
	local dy, dx, dz = cubes.Y[j] - cubes.Y[i], cubes.PX[j] - cubes.PX[i], cubes.PZ[j] - cubes.PZ[i]
	local d = math.sqrt(dx * dx + dz * dz)
	if dy == -1 and d < 0.01 then return 1 end
	if cubes.Stones[cubes.Of[i]].Hang then return math.abs(dy) == 1 and d < 0.01 and 2 or dy == 0 and d < 1.31 and 2 or dy == -1 and d < 1.11 and 1 end
	if cubes.Y[i] ~= deck and cubes.Under[i] ~= 0 then return false end
	if dy == 0 then return d < 1.31 and 2 end
	return dy == -1 and d < 1.11 and 1
end

local function hitSets(cubes)
	local z, x = cubes.Cells[3] * CUBE / 2, cubes.Cells[1] * CUBE / 2
	return {
		none = {},
		front = { V3(-2, -2, -z), V3(2.5, -1.5, -z) },
		corner = { V3(-x, -2, -z) },
		side = { V3(x, -1, 0) },
		round = { V3(0, -2, -z), V3(0, -2, z), V3(-x, -2, 0), V3(x, -2, 0) },
	}
end
local function carriedSets(l)
	local n = B.Shapes[l.Shape].Cells
	local x, z = n[1] * CUBE / 2, n[3] * CUBE / 2
	local sets = { nothing = false }
	if l.Roof ~= "Pointed" and B.Shapes[l.Shape].Top then
		sets.part = { { Min = V3(-x, 6, -z), Max = V3(x, 18, z) } }
		sets.turret = { { Min = V3(-1.5, 6, -1.5), Max = V3(1.5, 9.5, 1.5) } }
	end
	return sets
end

local FAR = 30 -- cells: how far what carries something may hang between its posts
local orders = 0
local function proved(cubes, order, standing, reach, deck, label)
	orders += 1
	local place = {}
	for k, i in ipairs(order) do place[i] = k end
	local bad, far, first = 0, 0, nil
	for _, i in ipairs(order) do
		if not cubes.Root[i] then
			local j = order.Rests[i]
			local how = j and j ~= 0 and touches(cubes, i, j, deck)
			if not how or not place[j] or place[j] <= place[i] or (standing and not standing[j]) then
				bad += 1
				first = first or ("%s at %d,%d,%d"):format(cubes.Stones[cubes.Of[i]].Role, cubes.X[i], cubes.Y[i], cubes.Z[i])
			end
			local r, k = 0, i -- how far out it hangs
			while r <= reach and k ~= 0 and not cubes.Root[k] and (order.Rests[k] or 0) ~= 0 and touches(cubes, k, order.Rests[k], deck) == 2 do
				r += 1
				k = order.Rests[k]
			end
			far = math.max(far, r)
		end
	end
	check(bad == 0, ("%s: %d cubes float at some point, first %s"):format(label, bad, tostring(first)))
	check(far <= reach, label .. ": a cube hangs " .. far .. " cubes out")
	return place
end

-- Is there a way through what is left on the ground? From one side to the other, for a wall; from outside to the middle, for a room.
-- Its open doorways don't count.
local function through(cubes, l, stays)
	local S, n = B.Shapes[l.Shape], cubes.Cells
	if S.Body == "Arch" then return false end -- (one walks under a bridge)
	local F = 2 -- points a cell
	local blocked = {}
	for i in pairs(stays) do
		if cubes.Y[i] <= 1 then
			local x, z, f = cubes.PX[i] + 0.5, cubes.PZ[i] + 0.5, cubes.Stones[cubes.Of[i]].F
			local yaw = f and cubes.Frames[f].Yaw or 0
			local c, s = math.cos(yaw), math.sin(yaw)
			local role = cubes.Stones[cubes.Of[i]].Role
			local wide = (role == "Grate" or role == "GratePoint") and 1.6 or 0.56 -- (nobody fits between the bars)
			for a = math.floor((x - 2) * F), math.ceil((x + 2) * F) do
				for b = math.floor((z - 2) * F), math.ceil((z + 2) * F) do
					local dx, dz = (a + 0.5) / F - x, (b + 0.5) / F - z
					dx, dz = dx * c - dz * s, dx * s + dz * c
					if math.abs(dx) < wide and math.abs(dz) < wide then blocked[a * 1000 + b] = true end
				end
			end
		end
	end
	for _, door in ipairs(l.Looks and l.Looks.Doors or l.Shape == "Room" and { { 1, 9 } } or {}) do
		local side, u0, u1, t = door[1], door[2], door[2] + B.Door.Width, 4
		local x0, x1, z0, z1 = u0, u1, 0, t
		if side == 3 then z0, z1 = n[3] - t, n[3] elseif side == 2 then x0, x1, z0, z1 = n[1] - t, n[1], u0, u1 elseif side == 4 then x0, x1, z0, z1 = 0, t, u0, u1 end
		for a = x0 * F, x1 * F - 1 do for b = z0 * F, z1 * F - 1 do blocked[a * 1000 + b] = true end end
	end
	local from, goal
	if S.Body == "Solid" then from, goal = { n[1] / 2, 0.25 - 1 }, function(x, z) return z > n[3] end
	elseif S.Body == "Stairs" then from, goal = { 0.25 - 1, n[3] / 2 }, function(x, z) return x > n[1] end
	elseif S.Body == "Slant" then from, goal = { n[1] - 0.75, 0.75 }, function(x, z) return z - x > S.Band[2] + 1 end
	elseif S.Gate then from, goal = { n[1] / 2, 0.25 - 1 }, function(x, z) return z > n[3] / 2 end
	else from, goal = { -0.75, -0.75 }, function(x, z) return math.abs(x - n[1] / 2) < 2 and math.abs(z - n[3] / 2) < 2 end end
	local out = (S.Body == "Hollow" or S.Body == "Round") and not S.Gate and 1 or 0 -- (round a room; a wall ends where the next part begins)
	local function inside(a, b)
		local x, z = (a + 0.5) / F, (b + 0.5) / F
		local sx, sz = S.Body == "Solid" and 1 or out, S.Body == "Stairs" and 0 or 1
		if S.Body == "Stairs" then return x > -1 and x < n[1] + 1 and z > 0 and z < n[3] end
		if S.Body == "Slant" then return x > 0 and x < n[1] and z > 0 and z < n[3] end
		if S.Gate or S.Body == "Solid" then return x > 0 and x < n[1] and z > -1 and z < n[3] + 1 end
		return x > -sx and x < n[1] + sx and z > -sz and z < n[3] + sz
	end
	local been, queue = {}, {}
	local function go(a, b)
		local k = a * 1000 + b
		if been[k] or blocked[k] or not inside(a, b) then return end
		been[k] = true
		queue[#queue + 1] = { a, b }
	end
	go(math.floor(from[1] * F), math.floor(from[2] * F))
	while #queue > 0 do
		local q = table.remove(queue)
		if goal((q[1] + 0.5) / F, (q[2] + 0.5) / F) then return true end
		for _, d in ipairs(SIDES) do go(q[1] + d[1], q[2] + d[2]) end
	end
	return false
end

for number, l in ipairs(LOOKS) do
	if not mine() then continue end
	local cubes = cubesOf(l)
	local n, NZ = cubes.N, cubes.Cells[3]
	for hitName, hits in pairs(hitSets(cubes)) do
		if not l.Alone and hitName ~= "front" and (hitName ~= "round" or number % 3 > 0) then continue end
		for carryName, carried in pairs(carriedSets(l)) do
			local label = l.Name .. ", hits " .. hitName .. ", carries " .. carryName
			local order = CP.Order(cubes, hits, carried or nil)
			local once, dup = {}, 0
			for _, i in ipairs(order) do if once[i] then dup += 1 end once[i] = true end
			check(#order == n and dup == 0, label .. ": the order isn't every cube once")
			local reach = carried and FAR or cubes.Reach
			local deck = carried and cubes.Cells[2] - 1 or nil
			proved(cubes, order, nil, reach, deck, label)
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
			local stays = {}
			for k = n - last + 1, n do stays[order[k]] = true end
			check(not through(cubes, l, stays), label .. ": there is a way through what is left")
			-- it starts where it is hit
			if hitName == "front" and carryName == "nothing" and l.Roof ~= "Pointed" and NZ >= 12 then
				local a, b = 0, 0
				for k = 1, n do
					local z = cubes.PZ[order[k]]
					if k <= n * 0.15 then a += z / math.floor(n * 0.15) end
					b += z / n
				end
				check(a < b - 0.3, ("%s: the front doesn't go first (%.2f, %.2f)"):format(label, a, b))
			end
			-- a new hit half way: only standing cubes, still nothing floats
			if hitName == "front" then
				local half = {}
				for k = n // 2 + 1, n do half[order[k]] = true end
				local re = CP.Order(cubes, { V3(0, -2, NZ * CUBE / 2) }, carried or nil, half)
				check(#re == n - n // 2, label .. ": the new order has " .. #re .. " cubes")
				proved(cubes, re, half, reach, deck, label .. ", hit again half way")
			end
		end
	end
	-- building back up
	local rise = CP.Rise(cubes, nil)
	check(#rise == n, l.Name .. ": rise has " .. #rise)
	local standing, bad = {}, 0
	for _, i in ipairs(rise) do
		local held = cubes.Root[i]
		if not held then
			local _, list = CP.Supports(cubes, i, standing)
			for _, s in ipairs(list) do if touches(cubes, i, s[1]) then held = true break end end
		end
		if not held then bad += 1 end
		standing[i] = true
	end
	check(bad == 0, ("%s: %d cubes come before what they rest on"):format(l.Name, bad))
	local half = some(n, 11, 2)
	local missing = 0
	for i = 1, n do if not half[i] then missing += 1 end end
	check(#CP.Rise(cubes, half) == missing, l.Name .. ": rise of what is missing")
end
print(("crumbling: %d orders proved from the first to the last cube"):format(orders))
took("crumbling")

---------------------------------------------------------------- the looks baked beforehand
---------------------------------------------------------------- a turret that hangs under what sticks out: no bracket in it
if mine() then
	local c = nil
	for _, one in ipairs(castles) do if one.Name == "Jetties" then c = one end end
	local ways, C, hung, less = R.Ways.Of(c.Ix, {}), Data.Cube, 0, 0
	local function under(p, more) -- the brackets of a part (cells), how many cubes the slab over them has, and what is written on it
		local drawn = R.Seams.Drawn(c.Ix, ways, p.Part.Id, nil, c.Ix, more)
		local looks = R.Seams.Read(drawn.Seams)
		check(R.Seams.Text(looks) == drawn.Seams, "a turret under brackets reads as something else: " .. drawn.Seams)
		local cubes, list, slab = CP.Cubes(p.Part.Shape, "Stone", 1, nil, nil, looks), {}, 0
		for i = 1, cubes.N do
			if cubes.Stones[cubes.Of[i]].Lap then
				if cubes.Y[i] < 15 then table.insert(list, { cubes.PX[i], cubes.Y[i], cubes.PZ[i] }) else slab += 1 end
			end
		end
		return list, slab, drawn.Seams, looks
	end
	for _, p in ipairs(c.List) do
		local all, slab, text, looks = under(p)
		if #all == 0 then continue end
		local n = B.Shapes[p.Part.Shape].Cells
		local w, d = n[1] / 2 * C, n[3] / 2 * C
		for s = 1, 4 do
			if #(looks.Juts[s] or {}) == 0 then continue end
			for _, at in ipairs({ -0.6, 0, 0.35 }) do
				for _, high in ipairs({ -3.2, 2.5 }) do -- well below them, and up between them
					local half, out = 1.6, 1.9
					local x, z = at * w, at * d
					if s == 1 then z = -d - out elseif s == 3 then z = d + out elseif s == 2 then x = w + out else x = -w - out end
					local box = { x - half, high - half, z - half, x + half, high + half, z + half }
					local list, slab2, text2 = under(p, { box })
					hung += 1
					local label = ("%s, a turret on side %d at %g, %g up"):format(p.Part.Shape, s, at, high)
					for _, q in ipairs(list) do
						local cx, cy, cz = q[1] * C - w, q[2] * C - n[2] / 2 * C, q[3] * C - d
						if not check(cx + C <= box[1] + 0.01 or cx >= box[4] - 0.01 or cy + C <= box[2] + 0.01 or cy >= box[5] - 0.01 or cz + C <= box[3] + 0.01 or cz >= box[6] - 0.01, label .. ": a bracket goes through it") then break end
					end
					check(slab2 == slab, label .. ": the slab over the brackets has changed")
					if high < 0 then check(#list == #all, label .. ": brackets are gone though it hangs below them") end
					if #list < #all then less += 1 end
				end
			end
		end
	end
	check(hung > 60 and less > 20, ("turrets under brackets: %d hung up, %d of them made room"):format(hung, less))
	took("turrets under brackets")
end

if mine() then
	local names, count, boxes = {}, 0, 0
	for _, one in ipairs(R.Seams.Common(R.Ways)) do
		for l, look in ipairs(CP.Plan(one.Shape, "Stone", one.Seed, nil, nil, one.Looks).Looks) do
			if not names[look.Name] then
				names[look.Name] = true
				count += 1
				local a, b = CP.Mesh(CP.Plan(one.Shape, "Stone", one.Seed, nil, nil, one.Looks), l)
				boxes += #a + #b
			end
		end
	end
	local found, all = 0, 0
	for _, c in ipairs(castles) do
		if c.Name:find("random") then
			for _, p in ipairs(c.List) do
				local plan = CP.Plan(p.Part.Shape, "Stone", p.Seed, nil, nil, p.Looks)
				for _, look in ipairs(plan.Looks) do
					all += 1
					if names[look.Name] then found += 1 end
				end
			end
		end
	end
	print(("baked beforehand: %d looks a style (%d boxes); a castle nobody planned finds %.0f%% of its looks there"):format(count, boxes, found / all * 100))
	check(found / all > 0.5, "the baked looks are of no use to a castle nobody planned")
end

---------------------------------------------------------------- how long it takes
print("time per call, plain-Luau vectors (Lune, no native code)")
local L = require("@lune/luau").load(require("@lune/fs").readFile("tools/castle/plain_math.luau"))()
local LIMIT = 3 -- ms
for _, l in ipairs({ { Shape = "Wall", Style = "Stone" }, { Shape = "SlantWall", Style = "Marble" }, { Shape = "Gate", Style = "Stone" }, { Shape = "Room", Style = "Timber", Roof = "Pointed" }, { Shape = "TowerRound", Style = "Sandstone", Roof = "Pointed" } }) do
	if not mine() then continue end
	l.Seed, l.Roof = 1, l.Roof or "Battlements"
	-- a look nobody needed yet: how long in all, and the longest stretch between two pauses (best of a few runs)
	local all, stretches = math.huge, {}
	local cubes, fresh
	local z = B.Shapes[l.Shape].Cells[3] * CUBE / 2
	local hits = { L.Vector3.new(-2, -3, -z), L.Vector3.new(2, -3, -z), L.Vector3.new(0, -2, -z) }
	for run = 1, 30 do
		if run > 8 then
			local far = 0
			for _, ms in ipairs(stretches) do far = math.max(far, ms) end
			if far < LIMIT then break end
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
		local plan = fresh.Plan(l.Shape, l.Style, l.Seed, l.Roof, pause)
		pause()
		cubes = fresh.Fill(plan, pause)
		pause()
		fresh.Rise(cubes, nil, pause)
		pause()
		all = math.min(all, (os.clock() - start) * 1000)
	end
	local far = 0
	for _, ms in ipairs(stretches) do far = math.max(far, ms) end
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
	-- (an order is spread over frames too)
	local function longest(there)
		local best, worst = {}, math.huge
		for try = 1, 200 do
			local last, k = os.clock(), 0
			local function rest()
				k += 1
				best[k] = math.min(best[k] or math.huge, os.clock() - last)
				last = os.clock()
			end
			fresh.Order(cubes, hits, nil, there, rest)
			rest()
			if try % 20 == 0 then
				worst = 0
				for _, v in ipairs(best) do worst = math.max(worst, v) end
				if worst * 1000 < LIMIT * 0.7 then break end
				task.wait(0.5)
			end
		end
		return worst * 1000
	end
	print(("  %s %s: an order in one go %.2f ms, of a half %.2f"):format(l.Shape, l.Roof, time(function() fresh.Order(cubes, hits) end), time(function() fresh.Order(cubes, hits, nil, half) end)))
	local t = {
		["the longest stretch of an order"] = longest(nil), ["the longest stretch of an order of a half"] = longest(half),
		["a section's mortar"] = time(function() fresh.Core(cubes, 1, half) end), ["a section in rough boxes"] = time(function() fresh.Plain(cubes, 1, half) end),
		["a section's mesh"] = time(function() fresh.Mesh(cubes, 1, 1) end), ["the longest stretch of a new part"] = far,
	}
	local text = {}
	for what, ms in pairs(t) do
		table.insert(text, ("%s %.2f"):format(what, ms))
		check(ms < LIMIT, ("%s %s: %s takes %.2f ms"):format(l.Shape, l.Roof, what, ms))
	end
	table.sort(text)
	print(("  %s %s: a new part %.1f ms in all, spread over frames; "):format(l.Shape, l.Roof, all) .. table.concat(text, ", "))
end

took("times")
print(("part %d of %d, %d pieces of work: %d checks, %d failed"):format(PART, PARTS, taken, checks, failed))
if failed > 0 then process.exit(1) end
