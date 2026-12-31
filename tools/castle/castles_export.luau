--!nocheck
-- castles_export.luau: whole castles in cubes, as JSON for render.js. From the repo root:
--   lune run tools/castle/castles_export.luau out.json Ring Star Mine 12:40 ...
-- Ring, Star = Data.CastleParts.Samples; 12:40 = a random castle, seed 12, 40 parts; "row=@Wall,0,0,0,0,Stone,,1;Gate,8,0" = these
-- parts: shape, X, Z, level, turn, style, roof, seed, what it wears (Util.CastleTrim: "Dome/Red/Blue/Star"). A style can be the id of a
-- rolled structure (its look), and a whole castle's has what all of it wears behind a "+": Star=Marble+Dome/Red. One scene each, its parts drawn as the game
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
	if style:sub(1, 1) == "@" then
		parts, opts = {}, {}
		for i, row in ipairs(string.split(style:sub(2), ";")) do
			local a = string.split(row, ",")
			parts[i] = { Id = i, Shape = a[1], X = tonumber(a[2]), Z = tonumber(a[3]), Level = tonumber(a[4]) or 0, Turn = tonumber(a[5]) or 0,
				Style = a[6] ~= "" and a[6] or nil, Roof = a[7] ~= "" and a[7] or nil, Seed = tonumber(a[8]), Trim = a[9] }
		end
		ix, style = R.Graph.Index(parts), ""
	elseif seed then ix, parts = Build(tonumber(seed), tonumber(count), { High = 0.4 }) else ix, parts, opts = Planned[name]() end
	-- a roof on what nothing stands on and nobody needs to walk on
	local over = {}
	for _, p in ipairs(parts) do for id in pairs(R.Graph.Below(ix, p)) do over[id] = true end end
	for i, p in ipairs(parts) do
		local body = R.Build.Shapes[p.Shape].Body
		if not p.Roof and not over[p.Id] and (body == "Round" or body == "Hollow") and p.Shape ~= "Gate" and p.Level > 0 then p.Roof = "Pointed" end
	end
	local ways = R.Ways.Of(ix, opts or {})
	local out, names, boxes = {}, {}, 0
	local all
	style, all = style:match("^([^+]*)%+?(.*)$")
	local different = 0
	for i, p in ipairs(parts) do
		local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(ix, ways, p.Id)))
		local x, y, z = R.Grid.Centre(p)
		local w, d = R.Grid.Size(p.Shape, p.Turn)
		x, z = (p.X + w / 2) * STEP * CUBE, (p.Z + d / 2) * STEP * CUBE
		local worn = p.Style or (style ~= "" and style) or "Stone"
		looks = looks or {}
		looks.Trim = R.Trim.Of(worn, p.Trim or all)
		local plan, count = Draw.Part(out, { Shape = p.Shape, Style = R.Style.Drawn(worn), Seed = p.Seed or i, Ways = looks,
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
