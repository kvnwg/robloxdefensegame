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
-- one part at (px, py, pz), turned by quarter turns, at a health share; keep(cubes, i) = only these cubes (to look inside)
local function add(scene, shape, style, seed, roof, px, py, pz, turns, health, hits, carried, keep)
	local cubes = CastleParts.Cubes(shape, style, seed, roof)
	local out = scenes[scene] or {}
	scenes[scene] = out
	local h2 = cubes.Cells[2] * Data.Cube / 2
	local function push(x, y, z, sx, sy, sz, color, neon)
		for _ = 1, turns or 0 do x, z, sx, sz = z, -x, sz, sx end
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
	local boxes = 0
	for k, section in ipairs(cubes.Sections) do
		if MODE == "plain" then
			local first = k == cubes.Looks[section.Look].Sections[1] -- (a whole look is one set of boxes)
			local every = setmetatable({}, { __index = function() return true end }) -- (hidden stones a break laid open)
			local list = standing and CastleParts.Plain(cubes, k, standing, every) or first and CastleParts.Plain(cubes, cubes.Looks[section.Look].Sections) or {}
			for _, b in ipairs(list) do
				push(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8])
				boxes += 1
			end
		else
			for _, s in ipairs(section.Stones) do
				local st = cubes.Stones[s]
				if standing or not st.Hidden then
					local color, neon = CastleParts.StoneColor(cubes, s), st.Role == "Window"
					if MODE == "cubes" then
						for _, i in ipairs(st.Cubes) do
							if not standing or standing[i] then
								local x, y, z, sx, sy, sz = CastleParts.CubeFrame(cubes, i)
								push(x, y, z, sx, sy, sz, color, neon)
								boxes += 1
							end
						end
					else
						for _, b in ipairs(standing and CastleParts.StoneBoxes(cubes, s, standing) or { false }) do
							local x, y, z, sx, sy, sz = CastleParts.StoneFrame(cubes, s, b or nil)
							push(x, y, z, sx, sy, sz, color, neon)
							boxes += 1
						end
					end
				end
			end
			if MODE ~= "mesh" then
				for _, b in ipairs(CastleParts.Core(cubes, k, standing)) do
					push(b[1], b[2], b[3], b[4], b[5], b[6], CastleParts.Color(style, "Core", 1))
					boxes += 1
				end
			end
		end
	end
	if MODE == "mesh" and not standing then
		for look = 1, #cubes.Looks do
			local solid, glow = CastleParts.Mesh(cubes, look)
			for k = #out, #out - boxes + 1, -1 do out[k] = nil end
			boxes = 0
			for _, b in ipairs(solid) do push(b[1], b[2], b[3], b[4], b[5], b[6], b[7]) end
			for _, b in ipairs(glow) do push(b[1], b[2], b[3], b[4], b[5], b[6], b[7], true) end
		end
	end
	print(("%-10s %-5s %-9s %-11s %4d%%: %4d cubes, %4d boxes"):format(scene, shape, style, roof, (health or 1) * 100, cubes.N, boxes))
end

local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
local front = { V3(-2, -1.5, -6), V3(2, -1.5, -6) }
local wallHits = { V3(-2.5, -1.5, -2.25), V3(1.5, -1.5, -2.25) }
for i, st in ipairs(STYLES) do
	local x = (i - 2.5) * 27
	add("styles", "Room", st, i, "Battlements", x, 0, 0)
	add("styles", "Wall", st, i, "Battlements", x + 12, 0, 0)
	-- one style at a time: a tower of two rooms with a roof, a side view of a room, two walls
	add("look" .. st, "Room", st, 1, "Flat", 0, 0, 0)
	add("look" .. st, "Room", st, 2, "Pointed", 0, 9, 0, 1)
	add("look" .. st, "Wall", st, 1, "Battlements", 12, 0, 0)
	add("look" .. st, "Wall", st, 2, "Battlements", 24, 0, 0)
	-- inside, the roof and the front cut away; and as a player sees it from the door
	add("cut" .. st, "Room", st, 1, "Flat", 0, 0, 0, 0, 1, nil, nil, function(c, k) return c.Z[k] >= 2 and (c.Y[k] < 11 or c.Z[k] > 9) and not (c.Y[k] == 10 and c.Z[k] < 9 and c.Z[k] > 1) end)
	add("inside" .. st, "Room", st, 1, "Flat", 0, 0, 0)
end
add("whole", "Wall", "Stone", 1, "Battlements", -12, 0, 0)
add("whole", "Room", "Stone", 1, "Pointed", 0, 0, 0)
add("whole", "Wall", "Timber", 2, "Battlements", 12, 0, 0)
for i, h in ipairs({ 1, 0.6, 0.25, 0.05 }) do
	add("wall", "Wall", "Timber", 2, "Battlements", (i - 2.5) * 17, 0, 0, 0, h, wallHits)
	add("wall2", "Wall", "Stone", 1, "Battlements", (i - 2.5) * 17, 0, 0, 0, h, wallHits)
	add("room", "Room", "Stone", 1, "Pointed", (i - 2.5) * 21, 0, 0, 0, h, front)
	local up = { { Min = V3(-6, 4.5, -6), Max = V3(6, 13.5, 6) } }
	add("stack", "Room", "Stone", 1, "Flat", (i - 2.5) * 21, 0, 0, 0, h, front, up)
	add("stack", "Room", "Marble", 3, "Pointed", (i - 2.5) * 21, 9, 0, 0, 1)
end
-- a corner of a castle
for i = 1, 3 do add("castle", "Wall", "Stone", i, "Battlements", -12 * i, 0, 0) end
add("castle", "Room", "Stone", 5, "Flat", 0, 0, 0)
add("castle", "Room", "Stone", 4, "Flat", 0, 9, 0)
add("castle", "Room", "Marble", 4, "Pointed", 0, 18, 0)
for i = 1, 2 do add("castle", "Wall", "Timber", i, "Battlements", 12 * i, 0, 0) end
add("castle", "Room", "Timber", 2, "Pointed", 36, 0, 0)

fs.writeFile(process.args[1] or "castle.json", serde.encode("json", scenes))
