--!nocheck
-- castles_export.luau: whole castles in cubes, as JSON for render.js. From the repo root:
--   lune run tools/castle/castles_export.luau out.json Ring Star Mine 12:40 ...
-- Ring, Star = Data.CastleParts.Samples; 12:40 = a random castle, seed 12, 40 parts. One scene each, its parts drawn as the game
-- draws them (their looks after Util.CastleSeams), and prints what they cost.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local R = require("./rules")
local Draw = require("./draw")
local Build = require("./random_castle")(R)
local Planned = require("./planned")(R)
local CUBE, STEP, ROWS = R.Data.Cube, R.Build.Step, R.Build.Rows

local STYLES = { "Stone", "Timber", "Sandstone", "Marble" }
local scenes = {}
for n = 2, #process.args do
	local arg = process.args[n]
	local name, style = arg:match("^([^=]+)=?(.*)$")
	local seed, count = name:match("(%d+):(%d+)")
	local ix, parts, opts
	if seed then ix, parts = Build(tonumber(seed), tonumber(count), { High = 0.4 }) else ix, parts, opts = Planned[name]() end
	-- a roof on what nothing stands on and nobody needs to walk on
	local over = {}
	for _, p in ipairs(parts) do for id in pairs(R.Graph.Below(ix, p)) do over[id] = true end end
	for i, p in ipairs(parts) do
		local body = R.Build.Shapes[p.Shape].Body
		if not p.Roof and not over[p.Id] and (body == "Round" or body == "Hollow") and p.Shape ~= "Gate" and p.Level > 0 then p.Roof = "Pointed" end
	end
	local ways = R.Ways.Of(ix, opts or {})
	local out, names, boxes = {}, {}, 0
	local different = 0
	for i, p in ipairs(parts) do
		local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(ix, ways, p.Id)))
		local x, y, z = R.Grid.Centre(p)
		local w, d = R.Grid.Size(p.Shape, p.Turn)
		x, z = (p.X + w / 2) * STEP * CUBE, (p.Z + d / 2) * STEP * CUBE
		local plan, count = Draw.Part(out, { Shape = p.Shape, Style = p.Style or (style ~= "" and style) or "Stone", Seed = p.Seed or i, Ways = looks,
			At = { x, p.Level * ROWS * CUBE, z }, Turn = p.Turn }, "mesh")
		boxes += count
		for _, l in ipairs(plan.Looks) do
			if not names[l.Name] then names[l.Name] = true different += 1 end
		end
	end
	scenes[name] = out
	print(("%-8s %3d parts, %6d boxes, %d different looks"):format(name, #parts, boxes, different))
end
fs.writeFile(process.args[1], serde.encode("json", scenes))
