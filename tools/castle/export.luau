--!nocheck
-- export.luau: castle parts as JSON for render.js (the pictures in docs/design-review/castle/). From the repo root:
--   lune run tools/castle/export.luau out.json [cubes | blocks]
-- cubes = as the merged looks and the single cubes draw it, blocks = as it is drawn when nothing can be merged.
-- Every scene is a list of { x, y, z, sx, sy, sz, "#colour", neon } boxes: exactly the cubes, blocks and filling the
-- controller draws (Util.CastleParts CubeFrame / BoxFrame / Core, the same colours).
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CastleParts, Data = require("./load").load()
local V3 = roblox.Vector3.new

local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end

local scenes = {}
-- one part at (px, py, pz), turned by yaw quarter turns, at a health share
local MODE = process.args[2] or "cubes"
local function add(scene, shape, style, seed, roof, px, py, pz, turns, health, hits, carried)
	local cubes = CastleParts.Cubes(shape, style, seed, roof)
	local out = scenes[scene] or {}
	scenes[scene] = out
	local h2 = cubes.Cells[2] * Data.Cube / 2
	local function push(x, y, z, sx, sy, sz, role, shade, tint)
		for _ = 1, turns or 0 do x, z, sx, sz = z, -x, sz, sx end
		table.insert(out, { px + x, py + y + h2, pz + z, sx, sy, sz, hex(CastleParts.Color(style, role, shade, tint)), role == "Window" })
	end
	local standing = nil
	if health and health < 1 then
		local order = CastleParts.Order(cubes, hits or {}, carried)
		standing = {}
		for i = #order - CastleParts.Standing(order, health) + 1, #order do standing[order[i]] = true end
	end
	local blocks, singles = 0, 0
	if MODE == "cubes" then
		for i, c in ipairs(cubes) do
			if not standing or standing[i] then
				local x, y, z, sx, sy, sz = CastleParts.CubeFrame(cubes, i)
				push(x, y, z, sx, sy, sz, c.Role, c.Shade, c.Tint)
				singles += 1
			end
		end
	else
		for _, b in ipairs(CastleParts.Boxes(cubes, standing)) do
			local x, y, z, sx, sy, sz = CastleParts.BoxFrame(cubes, b)
			local st = cubes.Stones[b.Stone]
			push(x, y, z, sx, sy, sz, st.Role, st.Shade)
			blocks += 1
		end
	end
	local core = CastleParts.Core(cubes, standing)
	for _, b in ipairs(core) do
		push(b[1], b[2], b[3], b[4], b[5], b[6], "Core", 1)
	end
	print(("%-10s %-5s %-9s %-11s %4d%%: %3d cubes, %3d blocks + %3d single + %d core"):format(scene, shape, style, roof, (health or 1) * 100, #cubes, blocks, singles, #core))
end

local front = { V3(-2, -1.5, -6), V3(2, -1.5, -6) }
local wallHits = { V3(-2.5, -1.5, -2.25), V3(1.5, -1.5, -2.25) }
for i, st in ipairs({ "Timber", "Stone", "Sandstone", "Marble" }) do
	local x = (i - 2.5) * 27
	add("styles", "Room", st, i, "Battlements", x, 0, 0)
	add("styles", "Wall", st, i, "Battlements", x + 12, 0, 0)
end
add("whole", "Wall", "Stone", 1, "Battlements", -12, 0, 0)
add("whole", "Room", "Stone", 1, "Pointed", 2, 0, 0)
add("whole", "Wall", "Timber", 2, "Battlements", 14, 0, 0)
for i, h in ipairs({ 1, 0.6, 0.25, 0.05 }) do
	add("wall", "Wall", "Timber", 2, "Battlements", (i - 2.5) * 17, 0, 0, 0, h, wallHits)
	add("room", "Room", "Stone", 1, "Pointed", (i - 2.5) * 21, 0, 0, 0, h, front)
	local up = { { Min = V3(-6, 4.5, -6), Max = V3(6, 13.5, 6) } }
	add("stack", "Room", "Stone", 1, "Flat", (i - 2.5) * 21, 0, 0, 0, h, front, up)
	add("stack", "Room", "Marble", 3, "Pointed", (i - 2.5) * 21, 9, 0, 0, 1)
end
-- a corner of a castle
for i = 1, 3 do add("castle", "Wall", "Stone", i, "Battlements", -12 * i + 0, 0, 0) end
add("castle", "Room", "Stone", 5, "Flat", 6 - 6, 0, 0)
add("castle", "Room", "Stone", 4, "Flat", 0, 9, 0)
add("castle", "Room", "Marble", 4, "Pointed", 0, 18, 0)
for i = 1, 2 do add("castle", "Wall", "Timber", i, "Battlements", 12 * i, 0, 0) end
add("castle", "Room", "Timber", 2, "Pointed", 36, 0, 0)

fs.writeFile(process.args[1] or "castle.json", serde.encode("json", scenes))
