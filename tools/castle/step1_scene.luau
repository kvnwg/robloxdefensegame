--!nocheck
-- step1_scene.luau: generated castles as boxes for render.js, for the picture docs/design-review/castle/step1.jpg.
--   lune run tools/castle/step1_scene.luau <out.json> Ring Star <seed>:<parts> ...
-- For every castle n: "n all" (the whole of it), "n s0", "n s1", ... (cut open in the middle of that storey). Green = a doorway,
-- white = a ladder, orange = one way through on foot, all inside or on top, from the room farthest off to the highest place.
local R = require("./rules")
local Build = require("./random_castle")(R)
local W = require("./walker")(R)
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local G, B, CUBE = R.Grid, R.Build, R.Data.Cube
local ROWS, STEP = B.Rows, B.Step
local COLOUR = { Wall = { 0xC9, 0xC1, 0xB2 }, SlantWall = { 0xC9, 0xC1, 0xB2 }, Gate = { 0xB9, 0x6A, 0x52 }, Room = { 0xE3, 0xCF, 0xA6 }, TowerRound = { 0x9F, 0xB3, 0xC8 },
	TowerSquare = { 0x86, 0x9D, 0xB5 }, Bridge = { 0xA8, 0x83, 0x5C }, Stairs = { 0xB7, 0xA0, 0x80 } }

local function colour(p)
	local c, f = COLOUR[p.Shape], 0.94 + (p.Id * 7 % 5) * 0.03
	return ("#%02x%02x%02x"):format(math.min(255, c[1] * f), math.min(255, c[2] * f), math.min(255, c[3] * f))
end

-- one part as boxes { x0, y0, z0, x1, y1, z1 } in cubes: runs of its columns, joined along x
local function boxes(p, ways)
	local w = W.World({ p }, { Cuts = { [p.Id] = ways.Cuts[p.Id] }, List = {} })
	local sw, sd = G.Size(p.Shape, p.Turn)
	local out, base = {}, p.Level * ROWS
	for z = p.Z * STEP - 1, (p.Z + sd) * STEP do
		local open = {}
		for x = p.X * STEP - 1, (p.X + sw) * STEP + 1 do
			local runs, from = {}, nil
			for y = base, base + ROWS * 2 do
				local s = w.Solid(x, y, z) and y < base + ROWS * 2
				if s and not from then from = y elseif not s and from then runs[from .. ":" .. y], from = { from, y }, nil end
			end
			for k, b in pairs(open) do if not runs[k] then b[4] = x table.insert(out, b) open[k] = nil end end
			for k, r in pairs(runs) do if not open[k] then open[k] = { x, r[1], z, x, r[2], z + 1 } end end
		end
	end
	return out
end

local scenes, report = {}, {}
for n = 2, #process.args do
	local seed, count = process.args[n]:match("(%d+):(%d+)")
	local ix, parts
	if seed then ix, parts = Build(tonumber(seed), tonumber(count), { High = 0.4 }) else ix, parts = require("./planned")(R)[process.args[n]]() end
	local ways = R.Ways.Of(ix, {})
	local world = W.World(parts, ways)
	local top = 0
	for _, p in ipairs(parts) do top = math.max(top, p.Level) end
	-- where one walks: a breadth-first search over the cubes, never on the grass
	local ladder = {}
	for _, l in ipairs(world.Ladders) do
		local low, high = {}, {}
		for x = l.X - 2, l.X + B.Hatch + 1 do
			for z = l.Z - 2, l.Z + B.Hatch + 1 do
				local a, b = world.Node(x, z, l.Level * ROWS + 1), world.Node(x, z, (l.Level + 1) * ROWS + 1)
				if a then table.insert(low, a) end
				if b and not (x >= l.X and x < l.X + B.Hatch and z >= l.Z and z < l.Z + B.Hatch) then table.insert(high, b) end
			end
		end
		if l.Free then
			for _, a in ipairs(low) do ladder[a] = ladder[a] or {} table.insert(ladder[a], high) end
			for _, b in ipairs(high) do ladder[b] = ladder[b] or {} table.insert(ladder[b], low) end
		end
	end
	local function within(x, z)
		for _, p in ipairs(parts) do
			local w, d = G.Size(p.Shape, p.Turn)
			if p.Level == 0 and x >= p.X * STEP and z >= p.Z * STEP and x < (p.X + w) * STEP and z < (p.Z + d) * STEP then return true end
		end
		return false
	end
	local function search(start)
		local came, list, i, far = { [start] = 0 }, { start }, 1, { [start] = 0 }
		while list[i] do
			local a = list[i]
			local x, y, z = world.At(a)
			local function go(b)
				if not b or came[b] then return end
				local bx, by, bz = world.At(b)
				if by < 1 and not within(bx, bz) then return end
				came[b], far[b] = a, far[a] + 1
				table.insert(list, b)
			end
			for _, o in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do go(world.Node(x + o[1], z + o[2], y)) end
			for _, to in ipairs(ladder[a] or {}) do for _, m in ipairs(to) do go(m) end end
			i += 1
		end
		return came, list, far
	end
	-- from the highest walk to the room farthest off on foot
	local best
	for _, p in ipairs(parts) do
		local sw, sd = G.Size(p.Shape, p.Turn)
		local a
		for _, o in ipairs({ { 0, 0 }, { -5, 5 }, { 5, 5 }, { 5, -5 }, { -5, -5 } }) do -- (a hatch may be in the middle)
			a = a or world.Node((p.X + sw / 2) * STEP // 1 + o[1], (p.Z + sd / 2) * STEP // 1 + o[2], (p.Level + 1) * ROWS)
		end
		if a and p.Level == top then
			local came, list, far = search(a)
			local reach = 0
			for _, q in ipairs(parts) do
				if B.Shapes[q.Shape].Body == "Hollow" or B.Shapes[q.Shape].Body == "Round" then
					local w, d = G.Size(q.Shape, q.Turn)
					local b = world.Node((q.X + w / 2) * STEP // 1, (q.Z + d / 2) * STEP // 1, q.Level * ROWS + 1)
					if b and came[b] and (not best or far[b] > best.Far) then best = { Far = far[b], At = b, Came = came, Of = q.Id, To = p.Id } end
					if b and came[b] then reach += 1 end
				end
			end
			if best then best.Reach = reach end
		end
	end
	local path = {}
	if best then
		local at = best.At
		while at ~= 0 do table.insert(path, { world.At(at) }) at = best.Came[at] end
	end
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, p in ipairs(parts) do
		local a, _, b, c, _, d = G.Box(p)
		x0, z0, x1, z1 = math.min(x0, a), math.min(z0, b), math.max(x1, c), math.max(z1, d)
	end
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	local solid = {}
	for _, p in ipairs(parts) do solid[p] = boxes(p, ways) end
	local function scene(cut)
		local out = {}
		local function add(a, y0, b, c, y1, d, col, neon)
			table.insert(out, { (a + c) / 2 * CUBE - mx, (y0 + y1) / 2 * CUBE, (b + d) / 2 * CUBE - mz, (c - a) * CUBE, (y1 - y0) * CUBE, (d - b) * CUBE, col, neon or false })
		end
		local hi = cut and cut * ROWS + 9 or 1e9
		for _, p in ipairs(parts) do
			for _, b in ipairs(solid[p]) do if b[2] < hi then add(b[1], b[2], b[3], b[4], math.min(b[5], hi), b[6], colour(p)) end end
		end
		for _, way in ipairs(ways.List) do
			if not way.Shut then
				if way.X then
					local y = way.Level * ROWS
					if way.Level == cut then
						add(way.X + 1, y + 1, way.Z + 1, way.X + B.Hatch - 1, math.min(y + ROWS + 3, hi + 2), way.Z + B.Hatch - 1, "#ffffff", true)
					end
				elseif cut == way.Level and way.At and way.Side then
					local p = ix.Parts[way.A]
					local w, d = G.Size(p.Shape, p.Turn)
					local ax, az, bx, bz = p.X * STEP, p.Z * STEP, (p.X + w) * STEP, (p.Z + d) * STEP
					local n, y = B.Door.Width or 6, way.Level * ROWS + 1
					if way.Side == 1 then ax, bx, az, bz = way.At, way.At + n, az - 1, az + 2
					elseif way.Side == 3 then ax, bx, az, bz = way.At, way.At + n, bz - 2, bz + 1
					elseif way.Side == 2 then az, bz, ax, bx = way.At, way.At + n, bx - 2, bx + 1
					else az, bz, ax, bx = way.At, way.At + n, ax - 1, ax + 2 end
					add(ax, y, az, bx, y + 0.5, bz, "#35c96b", true)
				end
			end
		end
		for i, q in ipairs(path) do
			local storey = q[2] // ROWS
			if (cut == nil or storey == cut) and i % 2 == 0 then add(q[1], q[2] + 0.6, q[3], q[1] + 1.4, q[2] + 1.4, q[3] + 1.4, "#ff6a00", true) end
		end
		return out
	end
	local name = tostring(n - 1)
	scenes[name .. " all"] = scene(nil)
	for s = 0, top do scenes[name .. " s" .. s] = scene(s) end
	local count2 = {}
	for _, way in ipairs(ways.List) do if not way.Shut then count2[way.Kind] = (count2[way.Kind] or 0) + 1 end end
	report[name] = { Of = process.args[n], Parts = #parts, Storeys = top + 1, Width = x1 - x0, Depth = z1 - z0, Steps = #path, Rooms = best and best.Reach, Ways = count2 }
	print(name, serde.encode("json", report[name]))
end
fs.writeFile(process.args[1], serde.encode("json", scenes))
