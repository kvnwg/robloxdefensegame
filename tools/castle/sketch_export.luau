--!nocheck
-- sketch_export.luau: Util.CastleSketch beside the real looks, as JSON for render.js, and what the sketches count. From the repo root:
--   lune run tools/castle/sketch_export.luau out.json [boxes a part, default 40]
-- Scenes: <Shape> = that shape in the four styles, the real ones behind; Castle<Name> = Data.CastleParts.Samples, drawn of sketches.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Draw = require("./draw")
local R = require("./rules")
local MOST = tonumber(process.args[2] or 40)
local V3, C = R.V3, R.Data.Cube
local scenes, count = {}, {}

local function sketch(out, shape, style, cuts, at)
	local list = R.Sketch.Of(shape, style, cuts, MOST)
	for _, b in ipairs(list) do
		local cf = at * b.CFrame
		local _, yaw = cf:ToOrientation()
		table.insert(out, { cf.X, cf.Y, cf.Z, b.Size.X, b.Size.Y, b.Size.Z, Draw.Hex(b.Color), false, yaw })
	end
	return #list
end
local CF = require("@lune/roblox").CFrame
for _, shape in ipairs(R.Build.Order) do
	for _, roof in ipairs({ "", "Roof" }) do
		if roof == "Roof" and not (shape == "Room" or shape == "TowerSquare" or shape == "TowerRound" or shape == "Gate") then continue end
		local out = {}
		local cells = R.Build.Shapes[shape].Cells
		for i, st in ipairs(R.Build.Styles) do
			local x = (i - 2.5) * (cells[1] * C + 6)
			local doors = R.Build.Shapes[shape].Doors and shape ~= "Gate" and i % 2 == 1 and { { 1, (cells[1] - 6) // 2 // 3 * 3 } } or {}
			Draw.Part(out, { Shape = shape, Style = st, Seed = i, Roof = roof == "Roof" and "Pointed" or nil, Ways = { Doors = doors }, At = { x, 0, cells[3] * C + 8 } }, "mesh")
			local n = sketch(out, shape, st, { Doors = doors, Pointed = roof == "Roof" or nil }, CF.new(x, 6, 0))
			count[shape .. roof] = math.max(count[shape .. roof] or 0, n)
		end
		scenes[shape .. roof] = out
	end
end
for name, rows in pairs(R.Data.Samples) do
	local list, out, open = {}, {}, {}
	for i, q in ipairs(rows) do list[i] = { Id = i, Shape = q[1], X = q[2], Z = q[3], Level = q[4] or 0, Turn = q[5] or 0, Style = q[6], Roof = q[7] or "Battlements" } end
	for _, way in ipairs(rows.Open or {}) do open[way] = true end
	local ix = R.Graph.Index(list)
	local ways = R.Ways.Of(ix, { Open = open })
	local t0, n = os.clock(), 0
	for i, q in ipairs(list) do n += sketch(out, q.Shape, q.Style or "Stone", ways.Cuts[i], (R.Body.Cells(q))) end
	print(("%s: %d parts, %d boxes, %.2f ms"):format(name, #list, n, (os.clock() - t0) * 1000))
	scenes["Castle" .. name] = out
end
for k, n in pairs(count) do print(k, n) end
fs.writeFile(process.args[1] or "sketch.json", serde.encode("json", scenes))
