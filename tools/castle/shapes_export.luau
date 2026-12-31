--!nocheck
-- shapes_export.luau: every shape a castle is built of, in cubes, as JSON for render.js. From the repo root:
--   lune run tools/castle/shapes_export.luau out.json [mesh | cubes | plain] [look only: words of scene names]
-- A scene is a list of { x, y, z, sx, sy, sz, "#colour", neon, yaw } boxes (studs, radians).
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Draw = require("./draw")
local CastleParts, Data = Draw.Parts, Draw.Data
local C = Data.Cube

local MODE = process.args[2] or "mesh"
local only = {}
for k = 3, #process.args do table.insert(only, process.args[k]) end
local scenes = {}
-- p = { Shape, Style, Seed, Roof, Ways, At = { x, y, z studs of the middle of its foot }, Turn, Health, Hits, Carried, Keep }
local function add(scene, p)
	if #only > 0 then
		local wanted = false
		for _, w in ipairs(only) do wanted = wanted or scene:find(w, 1, true) ~= nil end
		if not wanted then return end
	end
	scenes[scene] = scenes[scene] or {}
	Draw.Part(scenes[scene], p, MODE)
end

local STYLES = { "Stone", "Timber", "Sandstone", "Marble" }
for i, st in ipairs(STYLES) do
	local z = (i - 1) * 40
	-- one of each in a row, for every style; and all four of one shape side by side
	local x = 0
	local function row(shape, p)
		local cells = Data.Build.Shapes[shape].Cells
		x += cells[1] * C / 2
		p = p or {}
		p.Shape, p.Style, p.Seed = shape, st, i
		p.At = { x, 0, 0 }
		add("row" .. st, p)
		local q = table.clone(p)
		q.At = { (i - 2.5) * (cells[1] * C + 7), 0, 0 }
		add("all" .. shape .. (p.Name or ""), q)
		x += cells[1] * C / 2 + 5
	end
	row("Wall")
	row("SlantWall")
	row("Gate")
	row("Room", { Ways = { Doors = { { 1, 5 } }, Up = { { 14, 14, Lean = 3 } } } })
	row("TowerRound")
	row("TowerRound", { Name = "Door", Ways = { Doors = { { 1, 9 } } } })
	row("TowerRound", { Name = "Roof", Roof = "Pointed" })
	row("TowerSquare")
	row("TowerSquare", { Name = "Roof", Roof = "Pointed", Ways = { Doors = { { 1, 7 } } } })
	row("Bridge")
	row("Stairs")
	row("Gate", { Name = "Roof", Roof = "Pointed" })
end
fs.writeFile(process.args[1] or "shapes.json", serde.encode("json", scenes))
