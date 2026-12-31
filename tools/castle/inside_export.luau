--!nocheck
-- inside_export.luau: castle parts with what stands in them, as JSON for render.js. From the repo root:
--   lune run tools/castle/inside_export.luau out.json "name=shape,style,tier,seed,theme,doors,up,down" ...
--       doors "1:9+2:7w" = side : first cell (w = walled up), up and down "16.16+2.2" = hatches (x.z); theme "" = by the seed.
--       "Room,Stone,3,12,Library,1:9+3:9,16.16"
-- Two scenes each: name, and name_open without what lies above its walls' upper edge (to look in from above). Prints what stands there.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local V3 = require("@lune/roblox").Vector3.new
local CF, FData, Data, _, CastleParts = require("./load_furniture").load()
local Draw = require("./draw")
local CUBE = Data.Cube

local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local r3 = function(n) return math.floor(n * 1000 + 0.5) / 1000 end
local function squares(text)
	local list = {}
	for x, z in string.gmatch(text or "", "(%d+)%.(%d+)") do table.insert(list, { tonumber(x), tonumber(z), Lean = 3 }) end
	return list
end

local scenes = {}
for n = 2, #process.args do
	local name, rest = process.args[n]:match("^([^=]+)=(.*)$")
	local a = string.split(rest, ",")
	local shape, style, tier, seed, theme = a[1], a[2], tonumber(a[3]) or 1, tonumber(a[4]) or 1, a[5] ~= "" and a[5] or nil
	local ways = { Doors = {}, Walled = {}, Joins = {}, Up = squares(a[7]), Down = squares(a[8]) }
	for s, u, w in string.gmatch(a[6] or "", "(%d):(%d+)(w?)") do table.insert(w == "" and ways.Doors or ways.Walled, { tonumber(s), tonumber(u) }) end
	local out = {}
	Draw.Part(out, { Shape = shape, Style = style, Seed = seed, Ways = ways, At = { 0, 0, 0 }, Turn = 0, Roof = "Flat" }, "mesh")
	local room = CastleParts.Inside(shape, style, seed, ways)
	room.Style, room.Tier = style, tier
	local items = CF.Room(room, theme, seed)
	local names, boxes = {}, 0
	for _, it in ipairs(items) do
		table.insert(names, it.Id)
		local yaw = math.atan2(-it.CF.RightVector.Z, it.CF.RightVector.X)
		for _, b in ipairs(CF.Piece(it.Id, it.Style, it.Tier).Boxes) do
			boxes += 1
			local at = it.CF * V3(b[1], b[2], b[3])
			table.insert(out, { r3(at.X), r3(at.Y + room.Size.Y / 2), r3(at.Z), b[4], b[5], b[6], hex(b[7]), b[8] == true, r3(yaw) })
		end
	end
	scenes[name] = out
	local open, top = {}, room.Size.Y - room.Floor - (room.Beams and 1.5 or 0.1)
	for _, b in ipairs(out) do if b[2] < top then table.insert(open, b) end end
	scenes[name .. "_open"] = open
	print(("%-10s %s, %s, tier %d, seed %d, %s: %d pieces, %d boxes, %d triangles: %s"):format(name, shape, style, tier, seed,
		CF.ThemeFor(shape, theme, seed), #items, boxes, boxes * 12, table.concat(names, " ")))
end
fs.writeFile(process.args[1], serde.encode("json", scenes))
