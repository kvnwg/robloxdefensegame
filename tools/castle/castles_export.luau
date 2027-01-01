--!nocheck
-- castles_export.luau: whole castles in cubes, as JSON for render.js. From the repo root:
--   lune run tools/castle/castles_export.luau out.json Ring Star Mine 12:40 ...
-- Ring, Star = Data.CastleParts.Samples; 12:40 = a random castle, seed 12, 40 parts; "row=@Wall,0,0,0,0,Stone,,1;Gate,8,0" = these
-- parts: shape, X, Z, level, turn, style, roof, seed, what it wears (Util.CastleTrim: "Dome/Red/Blue/Star"). A style can be the id of a
-- rolled structure (its look), and a whole castle's has what all of it wears behind a "+": Star=Marble+Dome/Red; for some shapes another one behind an "&":
-- "Star=Stone&Tower:Marble+Dome/Red&Room:Timber". "A@Star=..." = the castle Star as scene A. One scene each, its parts drawn as the game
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
	local sceneName, plain = name:match("^(%w+)@(%w+)$")
	sceneName, name = sceneName or name, plain or name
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
	local wears = {} -- { Shape = the start of its name, Style, Trim }
	for k, e in ipairs(string.split(style, "&")) do
		local shape, text = "", e
		if k > 1 then shape, text = e:match("^(%w+):(.*)$") end
		local s, t = text:match("^([^+]*)%+?(.*)$")
		wears[k] = { Shape = shape, Style = s ~= "" and s or nil, Trim = t ~= "" and t or nil }
	end
	local different = 0
	for i, p in ipairs(parts) do
		local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(ix, ways, p.Id)))
		local x, y, z = R.Grid.Centre(p)
		local w, d = R.Grid.Size(p.Shape, p.Turn)
		x, z = (p.X + w / 2) * STEP * CUBE, (p.Z + d / 2) * STEP * CUBE
		local w = wears[1]
		for _, e in ipairs(wears) do if p.Shape:sub(1, #e.Shape) == e.Shape then w = e end end
		local worn = p.Style or w.Style or "Stone"
		looks = looks or {}
		looks.Trim = R.Trim.Of(worn, p.Trim or w.Trim)
		local plan, count = Draw.Part(out, { Shape = p.Shape, Style = R.Style.Drawn(worn), Seed = p.Seed or i, Ways = looks,
			At = { x, p.Level * ROWS * CUBE, z }, Turn = p.Turn }, "mesh")
		boxes += count
		for _, l in ipairs(plan.Looks) do
			if not names[l.Name] then names[l.Name] = true different += 1 end
		end
	end
	scenes[sceneName] = out
	print(("%-8s %3d parts, %6d boxes, %d different looks"):format(sceneName, #parts, boxes, different))
end
fs.writeFile(process.args[1], serde.encode("json", scenes))
