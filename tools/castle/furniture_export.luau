--!nocheck
-- furniture_export.luau: castle furniture as JSON for furniture_render.js (docs/design-review/castle/furniture/). Repo root:
--   lune run tools/castle/furniture_export.luau pieces out.json [style|mix [tier [Group,Group]]]
--   lune run tools/castle/furniture_export.luau rooms out.json "theme,style,tier,seed,open sides,hatch" ...
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CF, Data, Parts = require("./load_furniture").load()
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

-- a stand-in room: what BUILD.md part C describes, roughly (the real cubes are made elsewhere)
local LOOK = {
	Timber = { wall = "#efe0c0", band = "#8a5630", post = "#6b4226", floor = { "#b98a57", "#ab7d4b" }, out = "#8f6236", trim = "#63431f" },
	Stone = { wall = "#d5d9e2", band = "#5f7fae", post = "#9aa0ad", floor = { "#a87b4c", "#99703f" }, out = "#a5a199", trim = "#d8d0bf" },
	Sandstone = { wall = "#f0d6a8", band = "#b5663b", post = "#cf9a5c", floor = { "#c98f5a", "#ba8049" }, out = "#d9b074", trim = "#b27042" },
	Marble = { wall = "#f4ecec", band = "#e3b04b", post = "#e6dfd1", floor = { "#d8c3a8", "#c9b192" }, out = "#ece7dc", trim = "#e0ae49" },
}
local rooms = {}
for i = 3, #args do
	local a = string.split(args[i], ",")
	local theme, style, tier, seed = a[1], a[2], tonumber(a[3]) or a[3], tonumber(a[4]) or 1
	local open = {}
	for d in string.gmatch(a[5] or "1", "%d") do open[tonumber(d)] = true end
	local sx, sz = tonumber(a[7]) or 12, tonumber(a[8]) or 12
	local room = { Size = V3(sx, 9, sz), Wall = 1.5, Floor = 0.75, Style = style, Tier = tier, Open = open, Hatch = a[6] == "h" or nil }
	local items = CF.Room(room, theme, seed)
	local L = LOOK[style]
	local shell = {}
	local function push(x, y, z, w, h, d, c, neon, tag) table.insert(shell, { x, y, z, w, h, d, c, neon == true, tag }) end
	local hx, hz, y0, y1 = sx / 2 - 1.5, sz / 2 - 1.5, -4.5, 3.75
	local nb = math.floor(hz * 2 / 0.75 + 0.5)
	for k = 0, nb - 1 do push(0, y0 - 0.2, -hz + (k + 0.5) * 0.75, hx * 2, 0.4, 0.75, L.floor[k % 2 + 1], false, "floor") end
	push(0, y0 - 0.3, 0, sx, 0.4, sz, L.trim, false, "floor")
	-- walls: 1.5 thick, with a door (3 wide, 6 high) where a side is open and a window (3 x 3) where it isn't
	for s = 1, 4 do
		local along = (s == 1 or s == 3) and hx or hz
		local wall = (s == 1 or s == 3) and hz or hx
		local sign = (s == 3 or s == 2) and 1 or -1
		local function seg(u0, u1, v0, v1, color, inset, thick, neon)
			local n = wall + (inset or 0) + (thick or 1.5) / 2
			local u, w = (u0 + u1) / 2, u1 - u0
			if s == 1 or s == 3 then push(u, (v0 + v1) / 2, sign * n, w, v1 - v0, thick or 1.5, color, neon, "wall" .. s)
			else push(sign * n, (v0 + v1) / 2, u, thick or 1.5, v1 - v0, w, color, neon, "wall" .. s) end
		end
		local e = (s == 1 or s == 3) and along + 1.5 or along
		local g0, g1, h0, h1 = -1.5, 1.5, y0 + 3, y0 + 6
		if open[s] then g0, g1, h0, h1 = -1.5, 1.5, y0, y0 + 6 end
		seg(-e, g0, y0 - 0.3, 4.5, L.wall) seg(g1, e, y0 - 0.3, 4.5, L.wall)
		seg(g0, g1, h1, 4.5, L.wall)
		if not open[s] then
			seg(g0, g1, y0 - 0.3, h0, L.wall)
			seg(g0, g1, h0, h1, "#ffe2a0", 0.6, 0.3, true)
			seg(-0.1, 0.1, h0, h1, L.band, 0.35, 0.2) seg(g0, g1, h0 + 1.4, h0 + 1.6, L.band, 0.35, 0.2)
			seg(g0 - 0.2, g1 + 0.2, h0 - 0.2, h0, L.band, -0.12, 0.3)
		end
		-- a skirting, a band, posts in the corners
		for _, r in ipairs({ { -along, g0 }, { g1, along } }) do seg(r[1], r[2], y0, y0 + 0.6, L.band, -0.06, 0.1) seg(r[1], r[2], y1 - 0.5, y1, L.band, -0.06, 0.1) end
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
	table.insert(rooms, { theme = Data.Themes[theme].Name, style = style, tier = Data.Tiers[tier] or tier, shell = shell, items = list, size = { sx, 9, sz } })
end
fs.writeFile(out, serde.encode("json", rooms))
