--!nocheck
-- furniture_tests.luau: checks Util.CastleFurniture and every piece (docs/design-review/castle/BUILD.md part D). Repo root:
--   lune run tools/castle/furniture_tests.luau            all checks, 2 seeds of every room
--   lune run tools/castle/furniture_tests.luau 8          8 seeds; "8 5" = seeds 5 to 12 (to spread them over processes)
-- The checks are written apart from the module: they look at the boxes that will be drawn, not at what Room believes.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CF, Data, Parts, Canvas, CastleParts = require("./load_furniture").load()
local V3 = roblox.Vector3.new
local SEEDS, FROM = tonumber(process.args[1]) or 2, tonumber(process.args[2]) or 1
local E = 1e-3
local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
local TODAY = CastleParts.Inside("Room") -- the castle's own room (Data.CastleParts)
local function today(style, tier, open, hatch) -- what Controllers.CastleCubes.Decor asks for
	local room = table.clone(TODAY)
	room.Style, room.Tier, room.Open, room.Hatch = style, tier, open or {}, hatch
	return room
end

-- pieces with cubes in the air on purpose: magic, sparks, steam, snoring
local FLOAT = { "Anvil", "BeeHive", "Cauldron", "DragonNest", "FlyingBooks", "FrogThrone", "GrumpyCloud", "LittleGalaxy", "MugWithFace", "StarBed", "StormCoil", "Grindstone" }

local bad, shown = 0, {}
local function fail(kind, text)
	bad += 1
	shown[kind] = (shown[kind] or 0) + 1
	if shown[kind] <= 5 then print("  FAIL " .. kind .. ": " .. text) end
end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

---------------------------------------------------------------- 1. the pieces
print("pieces")
do
	local used = {}
	for _, T in pairs(Data.Themes) do
		for _, list in ipairs({ T.Hero, T.Key, T.Fill, T.Wall, T.Ceiling, T.Rug, T.Top or {} }) do
			for _, e in ipairs(list) do
				local id = type(e) == "table" and e[1] or e
				used[id] = true
				if not CF.Def(id) then fail("unknown piece", id) end
			end
		end
	end
	for _, list in pairs(Data.Shared) do
		for _, e in ipairs(list) do
			local id = type(e) == "table" and e[1] or e
			used[id] = true
			if not CF.Def(id) then fail("unknown piece", id) end
		end
	end
	local looks, most, total, neon, loose = {}, 0, 0, 0, {}
	local mounts = {}
	for _, id in ipairs(CF.Ids()) do
		local def = CF.Def(id)
		mounts[def.Mount] = (mounts[def.Mount] or 0) + 1
		if not used[id] then fail("never used", id) end
		if string.find(string.lower(id), "barrel") or string.find(string.lower(id), "crate") or string.find(string.lower(id), "lamp") then fail("boring", id) end
		for rank, tier in ipairs({ 1, 5, 9 }) do
			-- the merged boxes show the same cubes as the drawing
			local v = Canvas.new(def.Size, rank)
			def.Draw(v)
			local W, H, D = v.W, v.H, v.D
			local function at(x, y, z)
				if x < 0 or y < 0 or z < 0 or x >= W or y >= H or z >= D then return nil end
				return v.cells[1 + x + W * (y + H * z)]
			end
			local cover = {}
			for _, b in ipairs(Canvas.merge(v, def.Mount)) do
				for z = b[3], b[3] + b[6] - 1 do for y = b[2], b[2] + b[5] - 1 do for x = b[1], b[1] + b[4] - 1 do
					local i = 1 + x + W * (y + H * z)
					cover[i] = cover[i] or {}
					cover[i][b[7]] = true
				end end end
			end
			local cubes = 0
			for z = 0, D - 1 do for y = 0, H - 1 do for x = 0, W - 1 do
				local c, i = at(x, y, z), 1 + x + W * (y + H * z)
				if c then
					cubes += 1
					local hidden = at(x - 1, y, z) and at(x + 1, y, z) and (at(x, y, z - 1)) and (at(x, y, z + 1) or (def.Mount == "Wall" and z == D - 1))
						and (at(x, y - 1, z) or (def.Mount == "Floor" and y == 0)) and (at(x, y + 1, z) or (def.Mount == "Ceiling" and y == H - 1))
					if not hidden and not (cover[i] and cover[i][c] and count(cover[i]) == 1) then fail("wrong cube", id .. " " .. x .. "," .. y .. "," .. z) end
				elseif cover[i] then
					fail("cube too many", id .. " " .. x .. "," .. y .. "," .. z)
				end
			end end end
			if def.Mount == "Ceiling" then -- it goes up between two beams, and people walk under it
				if H * Data.Cube > TODAY.Size.Y - TODAY.Ground - TODAY.Floor - Data.Keep.WayHeight + E then fail("hangs too low", id .. " " .. H) end
				local neck, rows = Data.Layout.Neck / Data.Cube, TODAY.Beams.Down / Data.Cube
				for z = 0, D - 1 do for y = H - rows, H - 1 do for x = 0, W - 1 do
					if at(x, y, z) and math.abs(z + 0.5 - D / 2) + 0.5 > neck / 2 + E then fail("no room between the beams", id .. " " .. x .. "," .. y .. "," .. z) end
				end end end
			end
			if v.outside > 0 then fail("drawn outside its size", id .. " rank " .. rank .. ": " .. v.outside) end
			-- does every cube hang together with the side it is fixed by? (neighbours, also over an edge)
			local seen, queue, reached = {}, {}, 0
			for z = 0, D - 1 do for y = 0, H - 1 do for x = 0, W - 1 do
				if at(x, y, z) and ((def.Mount == "Floor" and y == 0) or (def.Mount == "Wall" and z == D - 1) or (def.Mount == "Ceiling" and y == H - 1)) then
					seen[1 + x + W * (y + H * z)] = true
					queue[#queue + 1] = { x, y, z }
				end
			end end end
			if #queue == 0 then fail("touches nothing", id .. " rank " .. rank) end
			while #queue > 0 do
				local q = table.remove(queue)
				reached += 1
				for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
					local x, y, z = q[1] + dx, q[2] + dy, q[3] + dz
					local i = 1 + x + W * (y + H * z)
					if at(x, y, z) and not seen[i] then seen[i] = true queue[#queue + 1] = { x, y, z } end
				end end end
			end
			if reached < cubes then loose[id] = math.max(loose[id] or 0, cubes - reached) end
			for _, style in ipairs(STYLES) do
				local p = CF.Piece(id, style, tier)
				if not looks[p.Look] then
					looks[p.Look] = p
					total += #p.Boxes
					most = math.max(most, #p.Boxes)
					for _, b in ipairs(p.Boxes) do
						if b[8] then neon += 1 end
						if b[4] <= 0 or b[5] <= 0 or b[6] <= 0 then fail("flat box", id) end
						local lo, hi = -p.Size.Y / 2, p.Size.Y / 2
						if p.Mount == "Floor" then lo, hi = 0, p.Size.Y elseif p.Mount == "Ceiling" then lo, hi = -p.Size.Y, 0 end
						local z0, z1 = -p.Size.Z / 2, p.Size.Z / 2
						if p.Mount == "Wall" then z0, z1 = -p.Size.Z, 0 end
						if b[1] - b[4] / 2 < -p.Size.X / 2 - E or b[1] + b[4] / 2 > p.Size.X / 2 + E or b[2] - b[5] / 2 < lo - E or b[2] + b[5] / 2 > hi + E
							or b[3] - b[6] / 2 < z0 - E or b[3] + b[6] / 2 > z1 + E then fail("box outside its size", id) end
					end
					if p.Mount == "Floor" and not p.Flat and not p.Solid and p.Size.X * p.Size.Y * p.Size.Z > 40 then fail("big but not solid", id) end
				elseif looks[p.Look] ~= p then
					fail("two pieces with one look", p.Look)
				end
			end
		end
	end
	print(("  %d pieces (%d floor, %d wall, %d ceiling), %d looks, %.1f boxes on average, at most %d, %d boxes glow"):format(#CF.Ids(), mounts.Floor, mounts.Wall,
		mounts.Ceiling, count(looks), total / count(looks), most, neon))
	local names = {}
	for id, n in pairs(loose) do table.insert(names, id .. " " .. n) end
	table.sort(names)
	print("  with cubes that float: " .. table.concat(names, ", "))
	for id in pairs(loose) do
		if not table.find(FLOAT, id) then fail("floating cubes", id .. ": a mistake, or add it to FLOAT") end
	end
	print(("  themes: %d by chance, %d special"):format(#CF.Themes(), #CF.Themes(true) - #CF.Themes()))
end

---------------------------------------------------------------- 2. rooms
local function boxesOf(item) -- what will be drawn, in the part's space: { x0, y0, z0, x1, y1, z1 }
	local p = CF.Piece(item.Id, item.Style, item.Tier)
	local out, all = {}, nil
	for _, b in ipairs(p.Boxes) do
		local at = item.CF * V3(b[1], b[2], b[3])
		local r, u, l = item.CF.RightVector, item.CF.UpVector, item.CF.LookVector
		local hx = (math.abs(r.X) * b[4] + math.abs(u.X) * b[5] + math.abs(l.X) * b[6]) / 2
		local hy = (math.abs(r.Y) * b[4] + math.abs(u.Y) * b[5] + math.abs(l.Y) * b[6]) / 2
		local hz = (math.abs(r.Z) * b[4] + math.abs(u.Z) * b[5] + math.abs(l.Z) * b[6]) / 2
		local box = { at.X - hx, at.Y - hy, at.Z - hz, at.X + hx, at.Y + hy, at.Z + hz }
		out[#out + 1] = box
		if not all then all = table.clone(box) else
			for i = 1, 3 do all[i] = math.min(all[i], box[i]) all[i + 3] = math.max(all[i + 3], box[i + 3]) end
		end
	end
	return out, all, p
end
local function hit(a, b)
	return a[1] < b[4] - E and b[1] < a[4] - E and a[2] < b[5] - E and b[2] < a[5] - E and a[3] < b[6] - E and b[3] < a[6] - E
end
local function text(list)
	local t = {}
	for _, it in ipairs(list) do
		local cells = {}
		for _, c in ipairs(it.Cells) do cells[#cells + 1] = table.concat(c, ".") end
		t[#t + 1] = it.Id .. "|" .. tostring(it.CF) .. "|" .. tostring(it.Side) .. "|" .. tostring(it.On) .. "|" .. table.concat(cells, " ")
	end
	return table.concat(t, "\n")
end

local stats = { rooms = 0, most = 0, boxes = 0, least = 99, bySides = {}, hero = {}, heroOf = {} }
local function check(room, theme, seed, name)
	local ok, items = pcall(CF.Room, room, theme, seed)
	if not ok then fail("error", name .. ": " .. tostring(items)) return {} end
	stats.rooms += 1
	local hx, hz = room.Size.X / 2 - room.Wall, room.Size.Z / 2 - room.Wall
	local bottom, top = -room.Size.Y / 2 + (room.Ground or 0), room.Size.Y / 2 - room.Floor
	local boxes = 0
	local things = {}
	local beams = {}
	for n, b in ipairs(room.Beams or {}) do beams[n] = { -hx, top - room.Beams.Down, b[1], hx, top, b[2] } end
	for i, it in ipairs(items) do
		local bs, all, p = boxesOf(it)
		boxes += #bs
		things[i] = { it, bs, all, p }
		if all[1] < -hx - E or all[4] > hx + E or all[3] < -hz - E or all[6] > hz + E or all[2] < bottom - E or all[5] > top + E then
			fail("outside the room", name .. ": " .. it.Id)
		end
		if all[5] > top - (room.Beams and room.Beams.Down or 0) + E then
			for _, k in ipairs(beams) do
				for _, b in ipairs(bs) do
					if hit(b, k) then fail("in a beam", name .. ": " .. it.Id) break end
				end
			end
		end
		-- no picture in front of a window
		local win, s = room.Window or Data.Window, it.Side
		if p.Mount == "Wall" and s ~= 1 and not room.Open[s] and not Data.Keep.AllSides and not CF.Def(it.Id).Window then
			local a, z0, z1 = win.Width / 2, bottom + win.From, bottom + win.To
			if hit(all, s == 3 and { -a, z0, -99, a, z1, 99 } or { -99, z0, -a, 99, z1, a }) then fail("in front of a window", name .. ": " .. it.Id) end
		end
		-- it stands on or hangs from something
		if it.On then
			local under, area = 0, 0
			for _, b in ipairs(bs) do
				if b[2] < all[2] + E then area += (b[4] - b[1]) * (b[6] - b[3]) end
			end
			for _, other in ipairs(things) do
				if other[1].Id == it.On then
					for _, h in ipairs(other[2]) do
						if math.abs(h[5] - all[2]) < 0.02 then
							under += math.max(0, math.min(h[4], all[4]) - math.max(h[1], all[1])) * math.max(0, math.min(h[6], all[6]) - math.max(h[3], all[3]))
						end
					end
				end
			end
			if under < (all[4] - all[1]) * (all[6] - all[3]) * 0.6 then fail("not on its table", name .. ": " .. it.Id .. " on " .. it.On) end
		elseif p.Mount == "Floor" then
			if math.abs(all[2] - bottom) > E then fail("not on the floor", name .. ": " .. it.Id) end
		elseif p.Mount == "Ceiling" then
			if math.abs(all[5] - top) > E then fail("not at the ceiling", name .. ": " .. it.Id) end
		else
			local gap = it.Side == 1 and all[3] + hz or it.Side == 2 and hx - all[4] or it.Side == 3 and hz - all[6] or it.Side == 4 and all[1] + hx or 9
			if math.abs(gap) > E then fail("not on the wall", name .. ": " .. it.Id .. " " .. gap) end
		end
		-- the cells it belongs to are real ones, in the floor, the walls or the ceiling
		if #it.Cells == 0 then fail("no cells", name .. ": " .. it.Id) end
		local C = Parts.Cube
		for _, c in ipairs(it.Cells) do
			local x, y, z = c[1] * C - room.Size.X / 2, c[2] * C - room.Size.Y / 2, c[3] * C - room.Size.Z / 2
			local inside = x >= -hx - E and x + C <= hx + E and z >= -hz - E and z + C <= hz + E and y >= bottom + E and y + C <= top + E
			if c[1] % 1 ~= 0 or c[2] % 1 ~= 0 or c[3] % 1 ~= 0 or x < -room.Size.X / 2 - E or y < -room.Size.Y / 2 - E or z < -room.Size.Z / 2 - E
				or x + C > room.Size.X / 2 + C or y + C > room.Size.Y / 2 + C or z + C > room.Size.Z / 2 + C or (inside and (room.Size.X / C) % 1 == 0 and (room.Wall / C) % 1 == 0) then
				fail("odd cell", name .. ": " .. it.Id .. " " .. table.concat(c, ","))
				break
			end
		end
	end
	-- nothing overlaps (what stands on a table is looked at box by box)
	for i = 1, #things do
		for k = i + 1, #things do
			local a, b = things[i], things[k]
			if hit(a[3], b[3]) then
				if a[1].On or b[1].On then
					for _, p in ipairs(a[2]) do
						for _, q in ipairs(b[2]) do
							if hit(p, q) then fail("overlap", name .. ": " .. a[1].Id .. " and " .. b[1].Id) break end
						end
					end
				else
					fail("overlap", name .. ": " .. a[1].Id .. " and " .. b[1].Id)
				end
			end
		end
	end
	-- free: the openings, the hatch
	local function free(zone, what)
		for _, t in ipairs(things) do
			if not t[4].Flat and hit(t[3], zone) then fail(what .. " blocked", name .. ": " .. t[1].Id) end
		end
	end
	local high, wayHigh = math.min(top, bottom + 6), math.min(top, bottom + 5.25)
	local starts = { { 0, 0 } }
	for s = 1, 4 do
		if s == 1 or room.Open[s] or Data.Keep.AllSides then
			local n = (s == 1 or s == 3) and hz or hx
			local sign = (s == 2 or s == 3) and 1 or -1
			if s == 1 or s == 3 then free({ -2.25, bottom, math.min(sign * n, sign * (n - 2)), 2.25, high, math.max(sign * n, sign * (n - 2)) }, "side " .. s)
			else free({ math.min(sign * n, sign * (n - 2)), bottom, -2.25, math.max(sign * n, sign * (n - 2)), high, 2.25 }, "side " .. s) end
			local m = math.max(0, n - 1.5)
			table.insert(starts, (s == 1 or s == 3) and { 0, sign * m } or { sign * m, 0 })
		end
	end
	if room.Hatch then
		local h = type(room.Hatch) == "table" and room.Hatch or nil
		local sx, sz = h and h[3] or math.min(3, hx * 2), h and (h[4] or h[3]) or math.min(3, hz * 2)
		local x, z = h and h[1] or hx - sx / 2, h and h[2] or hz - sz / 2
		free({ x - sx / 2, bottom, z - sz / 2, x + sx / 2, top, z + sz / 2 }, "hatch")
		for _, t in ipairs(things) do
			if t[4].Flat and hit(t[3], { x - sx / 2, bottom, z - sz / 2, x + sx / 2, top, z + sz / 2 }) then fail("rug on the hatch", name) end
		end
		table.insert(starts, { x, z })
	end
	-- a square of 3 x 3 studs, 5.25 high (a player is 5), can be pushed from every opening to every other (a step of a quarter stud at a time)
	if hx >= 1.5 and hz >= 1.5 then
		local island = false
		for _, t in ipairs(things) do
			if t[4].Mount == "Floor" and not t[4].Flat and t[1].Side == nil and not t[1].On then island = true end
		end
		if island then table.remove(starts, 1) end -- (a table in the middle of a big room: the way goes round it)
		-- (every quarter stud, and exactly where the openings are)
		local function line(half, extra)
			local at = {}
			for i = -math.floor(half / 0.25), math.floor(half / 0.25) do at[#at + 1] = i * 0.25 end
			for _, x in ipairs(extra) do if not table.find(at, x) then at[#at + 1] = x end end
			table.sort(at)
			return at
		end
		local ex, ez = {}, {}
		for i, p in ipairs(starts) do ex[i], ez[i] = p[1], p[2] end
		local xs, zs = line(hx - 1.5, ex), line(hz - 1.5, ez)
		local blocked, W = {}, #xs
		for _, t in ipairs(things) do
			local b = t[3]
			if not t[4].Flat and b[2] < wayHigh - E then
				for k, z in ipairs(zs) do
					if z + 1.5 > b[3] + E and z - 1.5 < b[6] - E then
						for i, x in ipairs(xs) do
							if x + 1.5 > b[1] + E and x - 1.5 < b[4] - E then blocked[i + W * k] = true end
						end
					end
				end
			end
		end
		local function node(p) return table.find(xs, p[1]), table.find(zs, p[2]) end
		local si, sk = node(starts[1])
		local seen, queue = { [si + W * sk] = true }, { { si, sk } }
		if blocked[si + W * sk] then fail("no way", name .. ": the start is blocked") end
		while #queue > 0 do
			local q = table.remove(queue)
			for d = 1, 4 do
				local i, k = q[1] + (d == 1 and 1 or d == 2 and -1 or 0), q[2] + (d == 3 and 1 or d == 4 and -1 or 0)
				if i >= 1 and i <= W and k >= 1 and k <= #zs and not blocked[i + W * k] and not seen[i + W * k] then
					seen[i + W * k] = true
					queue[#queue + 1] = { i, k }
				end
			end
		end
		for n = 2, #starts do
			local i, k = node(starts[n])
			if not seen[i + W * k] then fail("no way", name .. ": to opening " .. n) end
		end
	end
	if #items > 14 then fail("too many pieces", name .. ": " .. #items) end
	if boxes * 12 > 5000 then fail("too many triangles", name .. ": " .. boxes * 12) end
	stats.most, stats.boxes = math.max(stats.most, #items), math.max(stats.boxes, boxes)
	return items, boxes
end

print("rooms of today (Data.CastleParts), every theme, tier, set of open sides, with and without a hatch")
do -- what Inside says is what the room is made of: no stone of it reaches into the space where furniture stands, but the beams
	local hx, hz, y0, y1 = TODAY.Size.X / 2 - TODAY.Wall, TODAY.Size.Z / 2 - TODAY.Wall, TODAY.Ground - TODAY.Size.Y / 2, TODAY.Size.Y / 2 - TODAY.Floor
	local stones, beams = 0, 0
	for _, style in ipairs(STYLES) do
		for seed = 1, Parts.Variants do
			for _, roof in ipairs(Parts.Roofs) do
				local cubes = CastleParts.Cubes("Room", style, seed, roof)
				for n, st in ipairs(cubes.Stones) do
					stones += 1
					local x, y, z, sx, sy, sz = CastleParts.StoneFrame(cubes, n)
					if math.abs(x) - sx / 2 < hx - E and math.abs(z) - sz / 2 < hz - E and y - sy / 2 < y1 - E and y + sy / 2 > y0 + E then
						local own = false
						for _, b in ipairs(TODAY.Beams) do own = own or (z - sz / 2 > b[1] - E and z + sz / 2 < b[2] + E and y - sy / 2 > y1 - TODAY.Beams.Down - E) end
						beams += own and 1 or 0
						if not own then fail("a stone in the room", ("%s %s at %.2f %.2f %.2f"):format(style, st.Role, x, y, z)) end
					end
					if st.Role == "Window" then
						local u, w = math.abs(x) > math.abs(z) and z or x, math.abs(x) > math.abs(z) and sz or sx
						if math.abs(u) + w / 2 > TODAY.Window.Width / 2 + E or y - sy / 2 < y0 + TODAY.Window.From - E or y + sy / 2 > y0 + TODAY.Window.To + E then
							fail("the window is elsewhere", ("%s at %.2f %.2f"):format(style, u, y))
						end
					end
				end
			end
		end
	end
	print(("  %.4g x %.4g x %.4g studs inside (high, wide, deep), %d beams; %d stones looked at: none in the way"):format(y1 - y0, hx * 2, hz * 2, #TODAY.Beams, stones))
	if beams == 0 then fail("no beams", "Inside says there are") end
end
local moved, stayed, pushed = 0, 0, 0
local heroLess, twice = 0, 0
local digest = 7
local function mix(s) for i = 1, #s do digest = (digest * 131 + string.byte(s, i)) % 2147483647 end end
for _, all in ipairs({ false, true }) do
	Data.Keep.AllSides = all
	for seed = FROM, FROM + (all and math.ceil(SEEDS / 3) or SEEDS) - 1 do
		for t, theme in ipairs(CF.Themes(true)) do
			for tier = 1, 10 do
				local before = {}
				for mask = 0, 15 do
					for hatch = 0, 1 do
						local open, sides = {}, 0
						for s = 1, 4 do
							if math.floor(mask / 2 ^ (s - 1)) % 2 == 1 then open[s] = true end
							if s == 1 or open[s] or all then sides += 1 end
						end
						local style = STYLES[(seed + tier + t) % 4 + 1]
						local room = today(style, tier, open, hatch == 1 or nil)
						local name = ("%s %s %d seed %d open %d hatch %d"):format(theme, style, tier, seed, mask, hatch)
						local items, boxes = check(room, theme, seed, name)
						mix(text(items))
						local S = stats.bySides[sides] or { n = 0, sum = 0, least = 99, boxes = 0 }
						stats.bySides[sides] = S
						S.n, S.sum, S.least, S.boxes = S.n + 1, S.sum + #items, math.min(S.least, #items), S.boxes + (boxes or 0)
						if #items < ((hatch == 1 and sides >= 3) and 3 or 4) then fail("a bare room", name .. ": " .. #items) end
						local hero = false
						for _, it in ipairs(items) do
							for _, h in ipairs(Data.Themes[theme].Hero) do
								if it.Id == (type(h) == "table" and h[1] or h) then hero = true end
							end
						end
						if not hero then
							heroLess += 1
							stats.hero[theme] = stats.hero[theme] or {}
							stats.hero[theme][sides .. (hatch == 1 and "h" or "")] = (stats.hero[theme][sides .. (hatch == 1 and "h" or "")] or 0) + 1
						end
						-- the same again: the same
						if (mask + hatch + tier) % 7 == 0 then
							twice += 1
							if text(CF.Room(room, theme, seed)) ~= text(items) then fail("not the same twice", name) end
							for _, other in ipairs(STYLES) do -- a style only changes the colours
								local o = CF.Room(today(other, tier, open, room.Hatch), theme, seed)
								if text(o) ~= text(items) then fail("the style moves things", name) end
							end
						end
						-- how much stays where it was when a side opens
						if hatch == 0 and not all then
							local here = {}
							for _, it in ipairs(items) do here[it.Id .. tostring(it.CF)] = true end
							before[mask] = { here, items }
							for s = 2, 4 do
								local less = mask - 2 ^ (s - 1)
								if open[s] and before[less] then
									for _, it in ipairs(before[less][2]) do
										if here[it.Id .. tostring(it.CF)] then
											stayed += 1
										else -- it went: was the new opening in its way?
											local _, b = boxesOf(it)
											local n, sign = 4.5, s == 4 and -1 or 1
											local door = s == 3 and { -2.25, -9, n - 2, 2.25, 9, n } or { math.min(sign * n, sign * (n - 2)), -9, -2.25, math.max(sign * n, sign * (n - 2)), 9, 2.25 }
											local way = s == 3 and { -1.5, -9, 0, 1.5, 9, n } or { math.min(0, sign * n), -9, -1.5, math.max(0, sign * n), 9, 1.5 }
											if hit(b, door) or hit(b, way) then pushed += 1 else moved += 1 end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
end
Data.Keep.AllSides = false
do -- every piece must come: 40 more seeds a theme and tier, only the front open
	local rooms, seen = 0, {}
	for _, theme in ipairs(CF.Themes(true)) do
		for tier = 1, 10 do
			for seed = 1, 40 do
				rooms += 1
				local style = ({ "Timber", "Stone", "Sandstone", "Marble" })[seed % 4 + 1]
				for _, p in ipairs(CF.Room(today(style, tier), theme, FROM * 1000 + seed * 7 + tier)) do
					seen[p.Id] = (seen[p.Id] or 0) + 1
				end
			end
		end
	end
	local never, rare = {}, nil
	for _, id in ipairs(CF.Ids()) do
		if not seen[id] then never[#never + 1] = id elseif not rare or seen[id] < seen[rare] then rare = id end
	end
	print(("  every piece comes in %d rooms with one door: %s (the rarest: %s, %d times)"):format(rooms, #never == 0 and "yes" or "NO", rare, seen[rare]))
	if #never > 0 then fail("never in a room", table.concat(never, ", ")) end
end
print(("  %d rooms, at most %d pieces and %d boxes (%d triangles); %d worked out twice and in 4 styles"):format(stats.rooms, stats.most, stats.boxes, stats.boxes * 12, twice))
for sides = 1, 4 do
	local S = stats.bySides[sides]
	print(("  %d side%s to keep free: %.1f pieces and %.0f triangles on average, at least %d pieces"):format(sides, sides == 1 and "" or "s", S.sum / S.n, S.boxes / S.n * 12, S.least))
end
print(("  the theme's big piece is missing in %d of %d"):format(heroLess, stats.rooms))
for _, theme in ipairs(CF.Themes(true)) do
	if stats.hero[theme] then
		local t = {}
		for k, n in pairs(stats.hero[theme]) do t[#t + 1] = k .. ": " .. n end
		table.sort(t)
		print("    " .. theme .. " (sides, h = hatch) " .. table.concat(t, ", "))
	end
end
do
	local n = stayed + moved + pushed
	print(("  when one more side opens: %.0f%% of the pieces stay where they are, %.0f%% stood in the way, %.0f%% make room for those"):format(100 * stayed / n, 100 * pushed / n, 100 * moved / n))
end
print("  digest of all rooms: " .. digest .. " (the same in every run with these seeds)")

---------------------------------------------------------------- 3. odd rooms
print("rooms of odd sizes")
do
	local was, n, big = stats.rooms, 0, 0
	local x = 4242 + FROM
	local function rnd(a, b) x = (x * 16807) % 2147483647 return a + (b - a) * (x / 2147483647) end
	local themes = CF.Themes(true)
	for i = 1, 1500 * SEEDS do
		local open = {}
		for s = 1, 4 do open[s] = rnd(0, 1) < 0.5 or nil end
		local whole = i % 2 == 0
		local function size(a, b) local v = rnd(a, b) return whole and math.floor(v / 1.5) * 1.5 or v end
		local room = { Size = V3(size(1, 42), size(1, 22), size(1, 42)), Wall = whole and 1.5 or rnd(0.2, 2), Floor = whole and 0.75 or rnd(0.2, 2), Style = i % 5 == 0 and "Candy" or STYLES[i % 4 + 1],
			Tier = i % 3 == 0 and Data.Tiers[i % 10 + 1] or i % 10 + 1, Open = open, Ground = i % 4 == 0 and 0.75 or nil, Hatch = i % 3 == 0 or nil }
		local hx, hz = room.Size.X / 2 - room.Wall, room.Size.Z / 2 - room.Wall
		if i % 6 == 0 and hx > 2 and hz > 2 then room.Hatch = { rnd(-hx + 1.5, hx - 1.5), rnd(-hz + 1.5, hz - 1.5), 3, 3 } end
		local items = check(room, themes[i % #themes + 1], i, ("%s %.1f x %.1f x %.1f"):format(themes[i % #themes + 1], room.Size.X, room.Size.Y, room.Size.Z))
		n += #items
		if room.Size.X > 24 and room.Size.Z > 24 and room.Size.Y > 8 then
			big = math.max(big, #items)
		end
	end
	print(("  %d rooms from 1 to 42 studs, %.1f pieces on average, up to %d in the big ones"):format(stats.rooms - was, n / (stats.rooms - was), big))
	for _, odd in ipairs({ { nil, 1 }, { "", 1 }, { "Nonsense", 1 }, { nil, -5 }, { nil, 0 / 0 }, { nil, 1e300 }, { nil, 0.5 }, { nil, "a" } }) do
		local ok, r = pcall(CF.Room, { Size = V3(12, 9, 12), Wall = 1.5, Floor = 1.5, Style = "Stone", Tier = "Mythic" }, odd[1], odd[2])
		if not ok then fail("error", "Room with theme " .. tostring(odd[1]) .. ", seed " .. tostring(odd[2]) .. ": " .. tostring(r)) end
		if (odd[1] == "" or odd[1] == "Nonsense") and ok and #r > 0 then fail("furnished", "theme " .. odd[1]) end
	end
	if CF.Piece("Nonsense", "Stone", 1) ~= nil or CF.Look("Nonsense") ~= nil then fail("error", "a piece that isn't there") end
end

---------------------------------------------------------------- 4. themes next to each other
print("themes")
do
	local seen, same = {}, 0
	for castle = 1, 60 do
		local at = {}
		for y = 0, 2 do for z = 0, 4 do for x = 0, 4 do
			local n = {}
			for _, d in ipairs({ { -1, 0, 0 }, { 0, -1, 0 }, { 0, 0, -1 } }) do n[#n + 1] = at[(x + d[1]) .. "," .. (y + d[2]) .. "," .. (z + d[3])] end
			local theme = CF.Theme(castle * 1000 + y * 100 + z * 10 + x, n)
			if table.find(n, theme) then same += 1 fail("neighbours alike", theme) end
			if Data.Themes[theme].Special then fail("a special room by chance", theme) end
			at[x .. "," .. y .. "," .. z] = theme
			seen[theme] = (seen[theme] or 0) + 1
		end end end
	end
	local lo, hi = 1e9, 0
	for _, n in pairs(seen) do lo, hi = math.min(lo, n), math.max(hi, n) end
	print(("  60 castles of 75 rooms: %d alike next to each other; all %d themes come, each %d to %d times"):format(same, count(seen), lo, hi))
	if count(seen) ~= #CF.Themes() then fail("a theme never comes", tostring(count(seen))) end
end

---------------------------------------------------------------- 5. how long it takes
do
	local themes = CF.Themes(true)
	local t0, n = os.clock(), 0
	local worst = 0
	for i = 1, 400 do
		local a = os.clock()
		CF.Room(today("Stone", i % 10 + 1, { true }), themes[i % #themes + 1], i)
		worst = math.max(worst, os.clock() - a)
		n += 1
	end
	print(("time here (Lune): Room %.2f ms on average, %.1f ms at most"):format((os.clock() - t0) / n * 1000, worst * 1000))
	-- three rooms at a time, each waiting wherever it may: the same as in one go
	local longest, waits, rooms = 0, 0, 0
	for i = 1, 60 do
		local work = {}
		for k = 1, 3 do
			local open = { true, [k + 1] = i % 2 == 0 or nil }
			local theme, seed, tier = themes[(i + k) % #themes + 1], i * 3 + k, (i + k) % 10 + 1
			local slow = today("Marble", tier, open, i % 5 == 0 or nil)
			slow.Pause = coroutine.yield
			local item = { Want = text(CF.Room(today("Marble", tier, open, i % 5 == 0 or nil), theme, seed)) }
			item.Run = coroutine.create(function() item.Got = text(CF.Room(slow, theme, seed)) end)
			table.insert(work, item)
		end
		local busy = true
		while busy do
			busy = false
			for _, item in ipairs(work) do
				if coroutine.status(item.Run) ~= "dead" then
					busy = true
					local a = os.clock()
					local ok, why = coroutine.resume(item.Run)
					longest = math.max(longest, os.clock() - a)
					waits += 1
					if not ok then fail("a room that waits", tostring(why)) end
				end
			end
		end
		for _, item in ipairs(work) do
			rooms += 1
			if item.Got ~= item.Want then fail("a room that waits", "not the same as in one go") end
		end
	end
	print(("  with Pause: %.0f places to wait in a room, %.1f ms at most between two of them; the same rooms"):format(waits / rooms, longest * 1000))
	local fresh = require("./load_furniture").load()
	local a, m = os.clock(), 0
	local slow = 0
	for _, id in ipairs(fresh.Ids()) do
		local b = os.clock()
		fresh.Piece(id, "Marble", 9)
		slow = math.max(slow, os.clock() - b)
		m += 1
	end
	print(("  Piece the first time %.2f ms on average, %.1f ms at most; after that it is kept"):format((os.clock() - a) / m * 1000, slow * 1000))
end

---------------------------------------------------------------- 6. the bake script, in a made-up Studio
print("bake script (made-up Studio: the calls, not the meshes)")
do
	local fs, luau = require("@lune/fs"), require("@lune/luau")
	local alive, unions = 0, 0
	local broken = {} -- looks whose union fails
	local function inst(class)
		local o, kids, attr, props = {}, {}, {}, { ClassName = class, Name = class }
		if class == "Part" or class == "Union" then alive += 1 end
		local m = {}
		function m.GetChildren() return table.clone(kids) end
		function m.FindFirstChild(_, name) for _, k in ipairs(kids) do if k.Name == name then return k end end return nil end
		function m.SetAttribute(_, k, v) attr[k] = v end
		function m.GetAttribute(_, k) return attr[k] end
		function m.Destroy()
			o.Parent = nil
			if (class == "Part" or class == "Union") and not props.Gone then props.Gone = true alive -= 1 end
			for _, k in ipairs(table.clone(kids)) do k:Destroy() end
		end
		return setmetatable(o, {
			__index = function(_, k)
				if k == "_kids" then return kids end
				if k == "TriangleCount" and class ~= "Union" then error("no TriangleCount") end
				return m[k] or props[k] or m.FindFirstChild(nil, k)
			end,
			__newindex = function(_, k, v)
				if k == "Parent" then
					if props.Parent then table.remove(props.Parent._kids, table.find(props.Parent._kids, o)) end
					if v then table.insert(v._kids, o) end
				end
				props[k] = v
			end,
		})
	end
	local storage = inst("ReplicatedStorage")
	local now = 0
	local shared = { Util = { CastleFurniture = "util" }, Data = { CastleFurniture = "data" }, Destroy = function() end }
	storage.Shared = { Clone = function() return shared end }
	local geometry = { UnionAsync = function(_, first, rest, opts)
		assert(first and #rest > 0 and opts.SplitApart == false)
		unions += 1
		now += 0.05
		if broken[first.Color] then error("made-up failure") end
		local u = inst("Union")
		u.TriangleCount = 12 * (#rest + 1)
		return { u }
	end }
	local out = {}
	local function run()
		out = {}
		local env = setmetatable({
			game = { GetService = function(_, n) return n == "ReplicatedStorage" and storage or geometry end },
			Instance = { new = inst }, Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return k end }) end }),
			Vector3 = roblox.Vector3, CFrame = roblox.CFrame, task = { wait = function() end }, os = { clock = function() return now end },
			require = function(x) return x == "util" and CF or Data end,
			print = function(t) out[#out + 1] = t end, warn = function(t) out[#out + 1] = t end,
		}, { __index = _G })
		luau.load(fs.readFile("tools/castle/bake_furniture.luau"), { debugName = "bake", environment = env })()
	end
	local looks, boxes = CF.Looks(), 0
	local solids, glows = 0, 0
	for _, l in ipairs(looks) do
		local p = CF.Piece(l.Id, l.Style, l.Tier)
		if p.Look ~= l.Look then fail("bake", "Looks says " .. l.Look .. ", Piece " .. p.Look) end
		boxes += #p.Boxes
		local s, g = 0, 0
		for _, b in ipairs(p.Boxes) do if b[8] then g = 1 else s = 1 end end
		solids += s
		glows += g
	end
	local runs = 0
	repeat
		run()
		runs += 1
	until runs > 50 or not string.find(out[#out], "run it again")
	local home = storage:FindFirstChild(Data.Folder)
	if #home:GetChildren() ~= #looks then fail("bake", #home:GetChildren() .. " looks made of " .. #looks) end
	if alive ~= solids + glows then fail("bake", "parts left behind: " .. alive .. " instead of " .. solids + glows) end
	-- again: nothing to do; an old look goes; one that changed is made again; a failure is told and leaves the rest alone
	local before = unions
	run()
	if unions ~= before then fail("bake", "made again though nothing changed") end
	local old = inst("Folder")
	old.Name = "OldLook"
	old.Parent = home
	home:FindFirstChild(looks[1].Look):SetAttribute("Sum", 1)
	run()
	if home:FindFirstChild("OldLook") or unions > before + 2 or unions == before then fail("bake", "old or changed looks") end
	local first = CF.Piece(looks[1].Id, looks[1].Style, looks[1].Tier)
	home:FindFirstChild(looks[1].Look):SetAttribute("Sum", 1)
	broken[first.Boxes[1][7]] = true
	run()
	if not string.find(table.concat(out, " "), "1 failed") or #home:GetChildren() ~= #looks then fail("bake", "a failure: " .. table.concat(out, " ")) end
	print(("  %d looks a room can ask for (of all rooms, styles and tiers): %d meshes, %d boxes, at most %d triangles; %d runs; nothing left behind"):format(
		#looks, solids + glows, boxes, boxes * 12, runs))
end

print(bad == 0 and "ALL PASSED" or (bad .. " FAILED"))
if bad > 0 then process.exit(1) end
