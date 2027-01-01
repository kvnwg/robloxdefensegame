--!nocheck
-- rooms_export.luau: special rooms in cubes with their loose things (Util.RoomModels) standing still, as JSON for render.js. From the repo root:
--   lune run tools/castle/rooms_export.luau out.json Kitchen Forge=Marble "Windmill=Stone+Dome/Red/Blue/Star" ...
-- the castles of rooms_scenes.luau, in another look if one says so (Util.CastleTrim; a style can be a rolled structure's id)
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
require("../gadgets/loader") -- (rules.luau asks for it in the middle of a lookup, where nothing can be loaded)
local R = require("./rules")
local Draw = require("./draw")
local Scenes = require("./rooms_scenes")
local CUBE, ROWS = R.Data.Cube, R.Build.Rows

local scenes = {}
for n = 2, #process.args do
	local name, style, trim = process.args[n]:match("^(%w+)=?([^+]*)%+?(.*)$")
	local S = Scenes(R, name)
	local out = {}
	for i, p in ipairs(S.Parts) do
		local kind = R.RoomRules.KindOf(p)
		local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(S.Index, S.Ways, p.Id))) or {}
		local worn = style ~= "" and style or p.Style
		looks.Trim = R.Trim.Of(worn, trim ~= "" and trim or nil)
		local x, _, z = R.Grid.Centre(p)
		local spots, corner = {}, 0
		if kind then
			local text
			text, corner = S.Dress(p)
			for side, u in text:gmatch("(%d):([-%d.]+)") do table.insert(spots, { Side = tonumber(side), U = tonumber(u) }) end
			looks.Room = R.RoomModels.Over(p.Room, text)
		end
		Draw.Part(out, { Shape = p.Shape, Style = R.Style.Drawn(worn), Seed = p.Seed, Ways = looks, Roof = p.Roof, At = { x, p.Level * ROWS * CUBE, z }, Turn = p.Turn }, "mesh")
		if kind then
			local n = R.RoomRules.Serves((R.RoomRules.Read(p.Room)))
			for _, b in ipairs(R.RoomModels.Boxes(kind, { Dye = R.RoomModels.Dye(worn, trim ~= "" and trim or nil), Spots = spots, Corner = corner, Serves = n, Snacks = { "Bun", "Pie", "Fish" } })) do
				local c, s = b.CFrame.Position, b.Size
				local rx, yaw, rz = b.CFrame:ToOrientation()
				table.insert(out, { x + c.X, (p.Level + 0.5) * ROWS * CUBE + c.Y, z + c.Z, s.X, s.Y, s.Z, Draw.Hex(b.Color), b.Glow == true, yaw, rx, rz })
			end
		end
	end
	scenes[name] = out
	print(name, #out)
end
fs.writeFile(process.args[1], serde.encode("json", scenes))
