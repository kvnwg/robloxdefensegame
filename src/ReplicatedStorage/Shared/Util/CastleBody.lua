-- CastleBody: what a castle part is to the rest of the game: the item it stands for, its hitbox, where turrets go on it and what
-- of it stops a shot (castle step 1, docs/design-review/castle/BUILD.md part F). Used by the server (Services.CastleService) and
-- by the client's previews through PlacementRules and SightShade, so both see the same part. Shapes: Data.CastleParts.Build.
--
--   Item(shape, style) -> item    a structure like those of the ItemCatalog (but not in it: it is never rolled): Name, Category,
--       Kind ("Wall", "Room" or "Platform", so everything that knows those knows it), Castle = the shape, Round, Sight
--   Cells(part) -> CFrame, size   the box of its cells, as it is drawn: front = -Z (part = { Shape, X, Z, Level, Turn })
--   Hitbox(part) -> CFrame, size  what monsters walk to and turrets hang on: the same box, but for a slanted wall the wall itself,
--       turned by 45 degrees (its outer face is -Z), and for a bridge only its deck (one walks and builds under it)
--   Things(shape, cuts, bars) -> { { Kind, CFrame, Size, Rail? } }     what a player bumps into and climbs, in the space of
--       Cells(part): "Solid", "Wedge" (a ramp up to +Z), "Ladder" (a truss), "Bars". cuts = CastleWays' Cuts of the part, bars =
--       its bars (those a player passes are only drawn)
--   Of(model) -> shape or nil     is this model a castle part?
--   Host(model) -> host, item     for Util.MountMath. Reads the model's attributes Shape, Style, Doors ("side:from;...", own side
--       and first cell of every doorway) and Keep ("x0,z0,x1,z1;...", cells of its top in front of a door or over a ladder)
--   HostOf(shape, style, doors, keep) -> host, item       the same from the two texts
--   Sides(list), Rects(list)      those two texts, from CastleGrid.Solids' cuts
--   InTheWay(model) -> text       why no part goes where that placed thing stands
--   Standing(share) -> 0..1       how high a part with that share of its health stands, for turrets (GameConfig.Castle.Stumps)
local Shared = script.Parent.Parent
local C = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig")).Castle
local Data = require(Shared.Data:WaitForChild("CastleParts"))
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Style = require(script.Parent:WaitForChild("CastleStyle"))
local B, CUBE = Data.Build, Data.Cube

local CastleBody = {}

local KIND = { Solid = "Wall", Slant = "Wall", Hollow = "Room", Round = "Room", Arch = "Platform", Stairs = "Stairs" }
local BIAS = math.pi / 4 -- a slanted wall's long side is its X axis

-- the wall of a slanted wall in its cells' space: where its middle is, how long and how thick (studs)
local function slant(S)
	local lo, hi = S.Band[1], S.Band[2]
	local mid, half = (lo + hi) / 2, (hi - lo) / 4 -- (as CastleGrid.Solids lays its longest box)
	local x0, x1 = half, S.Cells[1] - mid - half
	local x = (x0 + x1) / 2
	return Vector3.new(x - S.Cells[1] / 2, 0, x + mid - S.Cells[3] / 2) * CUBE, (x1 - x0) * math.sqrt(2) * CUBE, half * 2 * math.sqrt(2) * CUBE
end

-- what stops a shot, in the hitbox's space: { X, Z, W, D, Y0, Y1 } (Y from its foot)
local function sight(S)
	local w, h, d = S.Cells[1] * CUBE, S.Cells[2] * CUBE, S.Cells[3] * CUBE
	if S.Body == "Slant" then
		local _, long, thick = slant(S)
		return { { X = 0, Z = 0, W = long, D = thick, Y0 = 0, Y1 = h } }
	elseif S.Body == "Arch" then
		return { { X = 0, Z = 0, W = w, D = d, Y0 = 0, Y1 = h - S.Deck * CUBE } } -- (its hitbox is the deck)
	elseif S.Body == "Stairs" then
		local list, n = {}, 4 -- (a slope of four blocks and the landing)
		local run = S.Run * CUBE
		for i = 1, n do
			table.insert(list, { X = 0, Z = -d / 2 + (i - 0.5) * run / n, W = w, D = run / n, Y0 = 0, Y1 = h * (i - 0.5) / n })
		end
		table.insert(list, { X = 0, Z = -d / 2 + (run + d) / 2, W = w, D = d - run, Y0 = 0, Y1 = h })
		return list
	elseif S.Body == "Round" then
		-- its rows, those as wide as each other together
		local list, seen = {}, {}
		for i, r in ipairs(S.Rows3) do
			if not seen[r] then
				seen[r] = true
				local far = d / 2 - (i - 1) * 3 * CUBE
				table.insert(list, { X = 0, Z = 0, W = 2 * r * CUBE, D = 2 * far, Y0 = 0, Y1 = h })
			end
		end
		return list
	end
	return { { X = 0, Z = 0, W = w, D = d, Y0 = 0, Y1 = h } }
end

local items = {}
function CastleBody.Item(shape, style)
	local S = Grid.Shape(shape)
	if not S then return nil end
	style = Style.Drawn(style)
	local id = shape .. "/" .. style
	if not items[id] then
		local look = B.Brackets[style] or B.Brackets[B.Styles[1]]
		items[id] = {
			Id = "Castle" .. shape, Name = S.Name, Category = "Structure", Kind = KIND[S.Body], Rarity = "Common", Chance = 1,
			Castle = shape, Round = S.Body == "Round" or nil, Sight = sight(S), Style = look.Style, Color = look.Color, Stats = {},
		}
		if S.Body == "Slant" then
			-- to monsters it reaches half way into the corners at its two ends, so that none squeezes past them
			local _, long, thick = slant(S)
			items[id].Solids = { { X = 0, Z = 0, W = long + (S.Band[2] - S.Band[1]) / 4 * math.sqrt(2) * CUBE, D = thick } }
		end
	end
	return items[id]
end

function CastleBody.Cells(part)
	local S = Grid.Shape(part.Shape)
	local x, y, z, yaw = Grid.Centre(part)
	return CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0), Vector3.new(S.Cells[1], S.Cells[2], S.Cells[3]) * CUBE
end

function CastleBody.Hitbox(part)
	local cf, size = CastleBody.Cells(part)
	local S = Grid.Shape(part.Shape)
	if S.Body == "Arch" then
		local low = S.Deck * CUBE
		return cf * CFrame.new(0, low / 2, 0), Vector3.new(size.X, size.Y - low, size.Z)
	end
	if S.Body ~= "Slant" then return cf, size end
	local at, long, thick = slant(S)
	return cf * CFrame.new(at) * CFrame.Angles(0, -BIAS, 0), Vector3.new(long, size.Y, thick)
end

function CastleBody.Things(shape, cuts, bars)
	local S = Grid.Shape(shape)
	local half = Vector3.new(S.Cells[1], S.Cells[2], S.Cells[3]) / 2
	local out = {}
	-- (a room with no way left breaks one open)
	for _, b in ipairs(bars or {}) do
		if b.Cut then
			cuts = table.clone(cuts or {})
			cuts.Doors = table.clone(cuts.Doors or {})
			table.insert(cuts.Doors, { b.Side, b.From, Key = b.Key })
		end
	end
	local function add(kind, x0, y0, z0, x1, y1, z1, yaw, rail)
		local at = CFrame.new((Vector3.new(x0 + x1, y0 + y1, z0 + z1) / 2 - half) * CUBE)
		if yaw then at *= CFrame.Angles(0, yaw, 0) end
		table.insert(out, { Kind = kind, CFrame = at, Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0) * CUBE, Rail = rail })
	end
	for _, b in ipairs(Grid.Solids(shape, cuts)) do
		add(b.Ramp and "Wedge" or "Solid", b[1], b[2], b[3], b[4], b[5], b[6], b.Yaw, b.Rail)
	end
	local wide = B.Ladder / CUBE
	for _, h in ipairs(cuts and cuts.Up or {}) do
		-- in the middle of the hatch, against the wall it leans on; up to a hand over the floor it leads to
		local x, z = h[1] + (B.Hatch - wide) / 2, h[2] + (B.Hatch - wide) / 2
		if h.Lean == 1 then z = h[2] elseif h.Lean == 3 then z = h[2] + B.Hatch - wide
		elseif h.Lean == 4 then x = h[1] elseif h.Lean == 2 then x = h[1] + B.Hatch - wide end
		add("Ladder", x, S.Floor, z, x + wide, S.Cells[2] + S.Floor, z + wide)
	end
	for _, b in ipairs(bars or {}) do
		if b.Down then
			for _, h in ipairs(cuts and cuts.Down or {}) do
				if h.Key == b.Key then add("Bars", h[1], 0, h[2], h[1] + B.Hatch, S.Floor, h[2] + B.Hatch) end
			end
		elseif not b.Pass then
			local a, e, t = b.From, b.From + B.Door.Width, S.Thick or 2
			if S.Inside then t = (b.Side == 1 or b.Side == 3) and S.Inside[2] or S.Inside[1] end
			local y0, y1 = S.Floor, math.min(B.Door.Top, S.Ceiling)
			if b.Side == 1 then add("Bars", a, y0, 0, e, y1, t)
			elseif b.Side == 3 then add("Bars", a, y0, S.Cells[3] - t, e, y1, S.Cells[3])
			elseif b.Side == 4 then add("Bars", 0, y0, a, t, y1, e)
			else add("Bars", S.Cells[1] - t, y0, a, S.Cells[1], y1, e) end
		end
	end
	return out
end

function CastleBody.Of(model)
	return model:GetAttribute("CastleId") ~= nil and model:GetAttribute("Shape") or nil
end

function CastleBody.Standing(share: number): number
	if not (share > 0) then return 0 end
	return math.clamp(math.ceil(share * C.Stumps - 1e-6), 1, C.Stumps) / C.Stumps
end

---------------------------------------------------------------- WHERE TURRETS GO

function CastleBody.Sides(doors): string
	local out = {}
	for _, d in ipairs(doors) do table.insert(out, d[1] .. ":" .. d[2]) end
	return table.concat(out, ";")
end

function CastleBody.Rects(list): string
	local out = {}
	for _, r in ipairs(list) do table.insert(out, ("%g,%g,%g,%g"):format(r[1], r[2], r[3], r[4])) end
	return table.concat(out, ";")
end

local FACE = { "-Z", "+X", "+Z", "-X" }
function CastleBody.HostOf(shape, style, doors: string, keep: string)
	local S = Grid.Shape(shape)
	local item = CastleBody.Item(shape, style)
	local w, d = S.Cells[1], S.Cells[3]
	local host = { X = w * CUBE, Y = (S.Cells[2] - (S.Deck or 0)) * CUBE, Z = d * CUBE, Mode = S.Mounts, Inset = S.Inset or 0, Flat = S.Flat, Doors = {}, Keep = {} }
	local turn = CFrame.new()
	if S.Body == "Slant" then
		local at, long, thick = slant(S)
		host.X, host.Z = long, thick
		turn = (CFrame.new(at) * CFrame.Angles(0, -BIAS, 0)):Inverse()
	end
	for side, from in string.gmatch(doors, "(%d+):(%-?[%d%.]+)") do
		side, from = tonumber(side), tonumber(from)
		local long = (side == 1 or side == 3) and w or d
		table.insert(host.Doors, { Face = FACE[side], U = (from + B.Door.Width / 2 - long / 2) * CUBE, W = B.Door.Width * CUBE, H = B.Door.Top * CUBE })
	end
	if S.Ends then -- (a gate's own way through)
		local I = S.Inside
		for _, side in ipairs(S.Ends) do
			table.insert(host.Doors, { Face = FACE[side], U = ((I[1] + I[3]) / 2 - w / 2) * CUBE, W = (I[3] - I[1]) * CUBE, H = S.Ceiling * CUBE })
		end
	end
	for x0, z0, x1, z1 in string.gmatch(keep, "(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		x0, z0, x1, z1 = tonumber(x0), tonumber(z0), tonumber(x1), tonumber(z1)
		local mid = turn * (Vector3.new((x0 + x1 - w) / 2, 0, (z0 + z1 - d) / 2) * CUBE)
		local hx, hz = (x1 - x0) / 2 * CUBE - C.KeepSlack, (z1 - z0) / 2 * CUBE - C.KeepSlack
		if hx > 0 and hz > 0 then table.insert(host.Keep, { mid.X - hx, mid.Z - hz, mid.X + hx, mid.Z + hz }) end
	end
	return host, item
end

local hosts = setmetatable({}, { __mode = "k" }) -- [model] = the last one, while its attributes are the same
function CastleBody.Host(model)
	local shape = model:GetAttribute("Shape")
	local S = Grid.Shape(shape)
	if not S or not S.Mounts then return nil end
	local style = model:GetAttribute("Style")
	local item = CastleBody.Item(shape, style)
	local doors, keep = model:GetAttribute("Doors") or "", model:GetAttribute("Keep") or ""
	local was = hosts[model]
	if not (was and was.Item == item and was.Doors == doors and was.Keep == keep) then
		was = { Item = item, Doors = doors, Keep = keep, Host = CastleBody.HostOf(shape, style, doors, keep) }
		hosts[model] = was
	end
	return was.Host, item
end

-- why a part can't go where a placed thing (a turret, a ring ...) stands
function CastleBody.InTheWay(model): string
	local item = require(script.Parent:WaitForChild("ItemCatalog")).Get(model:GetAttribute("ItemId") or "")
	if not item or item.Category == "Turret" then return "A turret is in the way" end
	return "Move the " .. item.Name .. " first"
end

return CastleBody
