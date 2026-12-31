--!nocheck
-- furniture_export.luau: castle furniture as JSON for furniture_render.js (docs/design-review/castle/furniture/). Repo root:
--   lune run tools/castle/furniture_export.luau pieces out.json [style|mix [tier [Group,Group]]]
--   lune run tools/castle/furniture_export.luau rooms out.json "theme,style,tier,seed" ...      in the castle's own rooms
--       "theme,style,tier,seed,134"   with doors in sides 1, 3 and 4;   "theme,style,tier,seed,13,ladder"   and the ladder
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CF, Data, _, _, CastleParts = require("./load_furniture").load()
local V3 = roblox.Vector3.new
local args = process.args
local mode, out = args[1], args[2]

local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local r3 = function(n) return math.floor(n * 1000 + 0.5) / 1000 end

if mode == "pieces" then
	-- "mix" = every group in a style of its own, every piece in a tier it comes in
	local list = {}
	local style, tier, only = args[3] or "mix", tonumber(args[4]) or args[4], args[5]
	local styles, comes, order = { "Timber", "Stone", "Sandstone", "Marble" }, {}, CF.Ids()
	for _, l in ipairs(CF.Looks()) do
		if not comes[l.Id] or Data.RankOf[l.Tier] == 2 then comes[l.Id] = comes[l.Id] and Data.RankOf[comes[l.Id]] == 2 and comes[l.Id] or l.Tier end
	end
	local function group(id) return table.find(Data.Groups, CF.Def(id).Group) end
	if style == "mix" then
		table.sort(order, function(a, b)
			if group(a) ~= group(b) then return group(a) < group(b) end
			return a < b
		end)
	end
	for _, id in ipairs(order) do
		local def = CF.Def(id)
		if not only or table.find(string.split(only, ","), def.Group) then
			local p = CF.Piece(id, style == "mix" and styles[group(id) % 4 + 1] or style, tier or comes[id])
			local boxes = {}
			for _, b in ipairs(p.Boxes) do
				table.insert(boxes, { r3(b[1]), r3(b[2]), r3(b[3]), r3(b[4]), r3(b[5]), r3(b[6]), hex(b[7]), b[8] == true })
			end
			print(("%-16s %3d boxes  %2d x %2d x %2d %s%s"):format(id, #p.Boxes, def.Size[1], def.Size[2], def.Size[3], p.Look, p.Outside > 0 and "  OUTSIDE " .. p.Outside or ""))
			table.insert(list, { id = id, group = def.Group, mount = p.Mount, flat = p.Flat, size = { p.Size.X, p.Size.Y, p.Size.Z }, boxes = boxes })
		end
	end
	fs.writeFile(out, serde.encode("json", list))
	print(#list, "pieces")
	return
end

-- the castle's room as its stones are drawn (Util.CastleParts), each with the side it belongs to: "wall1" to "wall4", "floor"
-- or "top" (ceiling and beams), so that the picture can leave some out
local rooms = {}
for i = 3, #args do
	local a = string.split(args[i], ",")
	local theme, style, tier, seed = a[1], a[2], tonumber(a[3]) or a[3], tonumber(a[4]) or 1
	local room = table.clone(CastleParts.Inside("Room"))
	room.Style, room.Tier, room.Open = style, tier, { true }
	for n in string.gmatch(a[5] or "", "%d") do room.Open[tonumber(n)] = true end
	room.Hatch = a[6] == "ladder" or nil
	local items = CF.Room(room, theme, seed)
	local ways = CastleParts.Ways(room.Open, room.Hatch)
	local cubes = CastleParts.Cubes("Room", style, seed, "Flat", nil, ways)
	local shell = {}
	local hx, hz = room.Size.X / 2 - room.Wall, room.Size.Z / 2 - room.Wall
	local function push(x, y, z, w, h, d, c, neon, role)
		local tag = role == "Ladder" and "ladder" or (role == "Beam" or y > room.Size.Y / 2 - room.Floor) and "top" or z < -hz and "wall1" or x > hx and "wall2" or z > hz and "wall3" or x < -hx and "wall4" or "floor"
		table.insert(shell, { r3(x), r3(y), r3(z), r3(w), r3(h), r3(d), hex(c), neon == true, tag })
	end
	for k, section in ipairs(cubes.Sections) do
		for _, s in ipairs(section.Stones) do
			local st = cubes.Stones[s]
			if not st.Hidden then
				local x, y, z, w, h, d = CastleParts.StoneFrame(cubes, s)
				push(x, y, z, w, h, d, CastleParts.StoneColor(cubes, s), st.Role == "Window", st.Role)
			end
		end
		for _, b in ipairs(CastleParts.Core(cubes, k)) do push(b[1], b[2], b[3], b[4], b[5], b[6], CastleParts.Color(style, "Core", 1)) end
	end
	local boxes = 0
	local list = {}
	for _, it in ipairs(items) do
		local p = CF.Piece(it.Id, it.Style, it.Tier)
		boxes += #p.Boxes
		local c = it.CF
		local rv, bv = c.RightVector, -c.LookVector
		local bs = {}
		for _, b in ipairs(p.Boxes) do
			local at = c * V3(b[1], b[2], b[3])
			local turned = math.abs(rv.X) < 0.5
			table.insert(bs, { r3(at.X), r3(at.Y), r3(at.Z), turned and b[6] or b[4], b[5], turned and b[4] or b[6], hex(b[7]), b[8] == true })
		end
		table.insert(list, { id = it.Id, mount = p.Mount, side = it.Side, boxes = bs })
	end
	local names = {}
	for _, it in ipairs(items) do table.insert(names, it.Id) end
	print(("%-10s %-9s %-9s seed %3d: %2d pieces, %3d boxes, %4d triangles: %s"):format(theme, style, tostring(a[3]), seed, #items, boxes, boxes * 12, table.concat(names, " ")))
	table.insert(rooms, { theme = Data.Themes[theme].Name, style = style, tier = Data.Tiers[tier] or tier, shell = shell, items = list, floor = room.Ground - room.Size.Y / 2, wall = room.Wall, size = { room.Size.X, room.Size.Y, room.Size.Z } })
end
fs.writeFile(out, serde.encode("json", rooms))
