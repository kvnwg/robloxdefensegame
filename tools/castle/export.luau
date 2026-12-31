--!nocheck
-- export.luau: castle parts as JSON for render.js (the pictures in docs/design-review/castle/). From the repo root:
--   lune run tools/castle/export.luau out.json [stones | cubes | mesh | plain]
-- stones = as broken sections are drawn, cubes = every cube on its own, mesh = the boxes the baked meshes are merged from,
-- plain = as whole sections are drawn when nothing can be merged. The first three have to look the same.
-- Every scene is a list of { x, y, z, sx, sy, sz, "#colour", neon } boxes: exactly the ones the controller draws.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CastleParts, Data = require("./load").load()
local V3 = roblox.Vector3.new

local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end

local scenes = {}
local MODE = process.args[2] or "stones"
local W, H = Data.Shapes.Room.Cells[1] * Data.Cube, Data.Shapes.Room.Cells[2] * Data.Cube -- a room's side and storey
local D = Data.Shapes.Wall.Cells[3] * Data.Cube / 2 -- half a wall's thickness
-- what = "Room Stone 1 Flat 1,3 up down": shape, style, seed, roof, the open sides (- = none), a hatch up, one down. The part stands at
-- (px, py, pz), turned by quarter turns, at a health share; keep(cubes, i) = only these cubes (to look inside)
local function add(scene, what, px, py, pz, turns, health, hits, carried, keep)
	local w = string.split(what, " ")
	local shape, style, roof = w[1], w[2], w[4]
	local cubes = CastleParts.Cubes(shape, style, tonumber(w[3]), roof, nil, w[5] and CastleParts.Ways(w[5], table.find(w, "up") ~= nil, table.find(w, "down") ~= nil))
	local out = scenes[scene] or {}
	scenes[scene] = out
	local h2 = cubes.Cells[2] * Data.Cube / 2
	local boxes = 0
	local function push(x, y, z, sx, sy, sz, color, neon)
		for _ = 1, turns or 0 do x, z, sx, sz = z, -x, sz, sx end
		boxes += 1
		table.insert(out, { px + x, py + y + h2, pz + z, sx, sy, sz, hex(color), neon == true })
	end
	local standing = nil
	if (health and health < 1) or keep then
		local order = CastleParts.Order(cubes, hits or {}, carried)
		standing = {}
		for i = #order - CastleParts.Standing(order, health or 1) + 1, #order do
			if not keep or keep(cubes, order[i]) then standing[order[i]] = true end
		end
	end
	if MODE == "mesh" and not standing then
		for l, look in ipairs(cubes.Looks) do
			for n, list in ipairs({ CastleParts.Mesh(cubes, l) }) do
				for _, box in ipairs(list) do
					local b = CastleParts.Turned(box, look.Turn)
					push(b[1], b[2], b[3], b[4], b[5], b[6], b[7], n == 2)
				end
			end
		end
	else
		for k, section in ipairs(cubes.Sections) do
			if MODE == "plain" then
				local first = k == cubes.Looks[section.Look].Sections[1] -- (a whole look is one set of boxes)
				local every = setmetatable({}, { __index = function() return true end }) -- (hidden stones a break laid open)
				local list = standing and CastleParts.Plain(cubes, k, standing, every) or first and CastleParts.Plain(cubes, cubes.Looks[section.Look].Sections) or {}
				for _, b in ipairs(list) do push(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8]) end
			else
				for _, s in ipairs(section.Stones) do
					local st = cubes.Stones[s]
					if standing or not st.Hidden then
						local color, neon = CastleParts.StoneColor(cubes, s), st.Role == "Window"
						if MODE == "cubes" then
							for i = cubes.First[s], cubes.First[s + 1] - 1 do
								if not standing or standing[i] then
									local x, y, z, sx, sy, sz = CastleParts.CubeFrame(cubes, i)
									push(x, y, z, sx, sy, sz, color, neon)
								end
							end
						else
							for _, b in ipairs(standing and CastleParts.StoneBoxes(cubes, s, standing) or { false }) do
								local x, y, z, sx, sy, sz = CastleParts.StoneFrame(cubes, s, b or nil)
								push(x, y, z, sx, sy, sz, color, neon)
							end
						end
					end
				end
				for _, b in ipairs(CastleParts.Core(cubes, k, standing)) do push(b[1], b[2], b[3], b[4], b[5], b[6], CastleParts.Color(style, "Core", 1)) end
			end
		end
	end
	print(("%-14s %-40s %4d%%: %4d cubes, %4d boxes"):format(scene, what, (health or 1) * 100, cubes.N, boxes))
end

local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
local front = { V3(-2, -3, -W / 2), V3(2, -3, -W / 2) }
local wallHits = { V3(-2.5, -3, -D), V3(1.5, -3, -D) }
local up = { { Min = V3(-W / 2, H / 2, -W / 2), Max = V3(W / 2, H * 1.5, W / 2) } }
local function noLid(c, k) return c.Y[k] < 14 or c.Z[k] == 21 and c.X[k] > 16 and c.X[k] < 21 end -- (the ladder stays)
for i, st in ipairs(STYLES) do
	local x = (i - 2.5) * (2 * W + 3)
	add("styles", ("Room %s %d Battlements"):format(st, i), x, 0, 0)
	add("styles", ("Wall %s %d Battlements"):format(st, i), x + W, 0, 0)
	-- one style at a time: a tower of two rooms with a roof, a side view of a room, two walls
	add("look" .. st, ("Room %s 1 Flat"):format(st), 0, 0, 0)
	add("look" .. st, ("Room %s 2 Pointed"):format(st), 0, H, 0, 1)
	add("look" .. st, ("Wall %s 1 Battlements"):format(st), W, 0, 0)
	add("look" .. st, ("Wall %s 2 Battlements"):format(st), 2 * W, 0, 0)
	-- inside, the roof and the front cut away; seen from above without a ceiling, two doors and the ladder; as a player sees it
	add("cut" .. st, ("Room %s 1 Flat 2 up"):format(st), 0, 0, 0, 0, 1, nil, nil, function(c, k) return c.Z[k] >= 2 and (c.Y[k] < 14 or c.Z[k] > 12) end)
	add("open" .. st, ("Room %s 1 Flat 1,2 up"):format(st), 0, 0, 0, 0, 1, nil, nil, noLid)
	add("inside" .. st, ("Room %s 1 Flat 2,3 up"):format(st), 0, 0, 0)
end
add("whole", "Wall Stone 1 Battlements", -W, 0, 0)
add("whole", "Room Stone 1 Pointed", 0, 0, 0)
add("whole", "Wall Timber 2 Battlements", W, 0, 0)
for i, h in ipairs({ 1, 0.6, 0.25, 0.05 }) do
	local x, y = (i - 2.5) * (W + 6), (i - 2.5) * (W + 9)
	add("wall", "Wall Timber 2 Battlements", x, 0, 0, 0, h, wallHits)
	add("wall2", "Wall Stone 1 Battlements", x, 0, 0, 0, h, wallHits)
	add("room", "Room Stone 1 Pointed 1,2", y, 0, 0, 0, h, front)
	add("stack", "Room Stone 1 Flat 1,2 up", y, 0, 0, 0, h, front, up)
	add("stack", "Room Marble 3 Pointed - down", y, H, 0, 0, 1)
end
-- a corner of a castle
for i = 1, 3 do add("castle", ("Wall Stone %d Battlements"):format(i), -W * i, 0, 0) end
add("castle", "Room Stone 5 Flat", 0, 0, 0)
add("castle", "Room Stone 4 Flat -", 0, H, 0)
add("castle", "Room Marble 4 Pointed -", 0, 2 * H, 0)
for i = 1, 2 do add("castle", ("Wall Timber %d Battlements"):format(i), W * i, 0, 0) end
add("castle", "Room Timber 2 Pointed", W * 3, 0, 0)

fs.writeFile(process.args[1] or "castle.json", serde.encode("json", scenes))
