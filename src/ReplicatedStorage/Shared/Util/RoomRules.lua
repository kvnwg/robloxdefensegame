-- RoomRules: the rules of a castle's special rooms (Kitchen, Forge, Windmill, Water Spout ...; numbers: Data.CastleRooms; plan:
-- docs/design-review/castle/COMBOS.md part 11). Plain maths on castle parts (Util.CastleGraph), the same on the server and in
-- the build screen. A part { Shape, X, Z, Level, Turn, ... } that is one has Room = the bag entry it was built from, as text.
--
--   On() -> do they work? (GameConfig.Castle.On and Combos, both)
--   Kind(item or item id) -> room id, record     what that structure is, built or not yet, whatever the switches say
--   Of(item or item id) -> room id, record       the same if one can place it now, else nil
--   Write(entry) -> text      Read(text) -> item, mutation, trait, sell value      Entry(text) -> a bag entry      KindOf(part) -> room id
--   ShapeOf(text) -> the castle part it is, nil for what isn't one      Find(bag, text, used?) -> the bag entry to put it up again with
--   Serves(item) -> how many turrets (coat rooms: outer sides)
--   Fits(room id, turret's item id) -> does it work for that one?
--   Reach(ix, part) -> { [Id] = true }           the parts whose turrets it serves: itself, those joined to its sides, on it, under it
--   Outer(ix, part) -> { side }                  its own sides (1 front, 2 right, 3 back, 4 left) with nothing against them, front first
--   Work(ix, turrets) -> of, by                  who serves whom: turrets = { { Id, Item = item id, On = part id, At = Vector3, Half? } };
--       Half = half its width, only on the ground (no On): right up against the room it counts too (Data Beside).
--       of[part id] = { turret id }, by[turret id] = { [room id] = part id }. The nearest first; one of a kind is enough for a turret
--   Wets(ix, part) -> { { Side, CFrame, Size } }  coat rooms: where it goes, a box in front of each side it uses, on the ground
--   Pairs(a, b) -> { { From = 1 or 2, Coat } }    what two turrets (item ids) or a coat room (room id) do together: who brings
--       the coat (From) that the other one sets off
--   Signs(item id) -> { { Sign, Gives = true or nil } }   the little pictures on its card (Data.Combos Signs): what it brings, what it can use
--   Links(ix or nil, turrets, parts, mine) -> { { From, To = { Part = id } or { Turret = turret }, Color, Far } }     what works with what, the
--       nearest first, for what is in your hand: parts = { [part id] = true }, mine = { [turret id] = true }; turrets as Work has them, with
--       Range; ix = the castle with what is in your hand (nil: only turrets). Always from the giver to the taker
--   Wants(ix, turrets, parts, mine, links) -> { { Part = id } or { Turret = turret }, .., Color, Far }     what would work with what is in your hand if
--       it were put there, and doesn't yet (no line of links): a room with a place free, a turret nobody of its kind serves. Nearest first
--   Swapped(part, item) -> the look the part has once it is that room: its own, unless what it wore was that of the room it was
--   Label(item) -> "Kitchen", "Feeds hungry turrets"      what cards call it, nil for what isn't a room one can place now
--   Stat(item) -> 3, "TURRETS FED"      the number on its card, nil for what isn't a room
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleRooms"))
local GameConfig = require(Shared.Data:WaitForChild("GameConfig"))
local Combos = require(Shared.Data:WaitForChild("Combos"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build
local ItemCatalog = require(script.Parent:WaitForChild("ItemCatalog"))
local Rarities = require(Shared.Data:WaitForChild("Rarities"))
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Body = require(script.Parent:WaitForChild("CastleBody"))

local RoomRules = {}

function RoomRules.On(): boolean
	return GameConfig.Castle.On == true and GameConfig.Combos == true
end

function RoomRules.Kind(item)
	local id = type(item) == "table" and item.Id or item
	local entry = type(id) == "string" and Data.Items[id]
	if not entry then return nil end
	return entry[1], Data.Rooms[entry[1]]
end

function RoomRules.Of(item)
	if not RoomRules.On() then return nil end
	local kind, R = RoomRules.Kind(item)
	if R and R.Built then return kind, R end
	return nil
end

---------------------------------------------------------------- the bag entry it was

function RoomRules.Write(entry): string
	return ("%s|%s|%s|%d"):format(entry.ItemId, entry.Mutation or "", entry.Trait or "", math.clamp(math.floor(tonumber(entry.SellValue) or 0), 0, 2 ^ 53))
end

function RoomRules.Read(text: any)
	if type(text) ~= "string" or #text > 120 then return nil end
	local id, mutation, trait, worth = string.match(text, "^([%w_]+)|([%w_ ]*)|([%w_ ]*)|(%d+)$")
	local item = id and Data.Items[id] and ItemCatalog.Get(id)
	if not item then return nil end
	return item, mutation ~= "" and mutation or nil, trait ~= "" and trait or nil, tonumber(worth)
end

function RoomRules.Entry(text: any)
	local item, mutation, trait, worth = RoomRules.Read(text)
	return item and { ItemId = item.Id, Mutation = mutation, Trait = trait, SellValue = worth, WasPlaced = true } or nil
end

local kinds = {} -- [text] = room id (asked for all the time)
function RoomRules.KindOf(part): string?
	local text = part.Room
	if not text then return nil end
	if kinds[text] == nil then
		local item = RoomRules.Read(text)
		kinds[text] = item and Data.Items[item.Id][1] or false
	end
	return kinds[text] or nil
end

-- the shape of the part it is, for what a save says it was
function RoomRules.ShapeOf(text: any): string?
	local item = RoomRules.Read(text)
	return item and Data.Rooms[Data.Items[item.Id][1]].Shape or nil
end

-- the bag's entry for a room of that kind: the very same one (text), else the same item, else the rarest. bag = { entry }; not (by Uid) those in used
function RoomRules.Find(bag, text: string, used)
	local item = RoomRules.Read(text)
	if not item then return nil end
	local kind = Data.Items[item.Id][1]
	local best, rank
	for _, e in ipairs(bag) do
		local k = RoomRules.Of(e.ItemId)
		if k == kind and not (used and used[e.Uid]) then
			local own = ItemCatalog.Get(e.ItemId)
			local r = RoomRules.Write(e) == text and 1e300 or e.ItemId == item.Id and 1e299 or own.Chance
			if not rank or r > rank then best, rank = e, r end
		end
	end
	return best
end

---------------------------------------------------------------- whom it serves

function RoomRules.Serves(item): number
	local tier = item and Rarities.ById[item.Rarity]
	local n = 1
	for _, s in ipairs(Data.Serves) do if tier and tier.Order >= s[1] then n = s[2] end end
	return n
end

function RoomRules.Fits(kind: string, id: string): boolean
	local R, T = Data.Rooms[kind], Combos.Turrets[id]
	return R ~= nil and R.Goes ~= nil and T ~= nil and table.find(T.Goes, R.Goes) ~= nil
end

function RoomRules.Reach(ix, part)
	local out = { [part.Id] = true }
	for _, t in ipairs(Graph.Touching(ix, part)) do out[t.Id] = true end
	for id in pairs((Graph.Below(ix, part))) do out[id] = true end
	local over = ix.At[part.Level + 1]
	if over then
		for _, c in ipairs((Grid.Mask(part.Shape, part.Turn))) do
			local id = over[Grid.Key(part.X + c[1], part.Z + c[2])]
			if id then out[id] = true end
		end
	end
	return out
end

local FRONT_FIRST = { 1, 2, 4, 3 }
function RoomRules.Outer(ix, part)
	local taken, out = {}, {}
	for _, t in ipairs(Graph.Touching(ix, part)) do taken[Grid.LocalSide(t.Side, part.Turn)] = true end
	for _, side in ipairs(FRONT_FIRST) do if not taken[side] then table.insert(out, side) end end
	return out
end

local function middle(part): Vector3
	local x, y, z = Grid.Centre(part)
	return Vector3.new(x, y, z)
end

-- a turret on the ground, right up against a room that stands there too
local function against(part, t): boolean
	if t.On or not t.Half or part.Level ~= 0 or Data.Beside <= 0 then return false end
	local cf, size = Body.Cells(part)
	local rel = cf:PointToObjectSpace(t.At)
	local x, z = math.max(math.abs(rel.X) - size.X / 2, 0), math.max(math.abs(rel.Z) - size.Z / 2, 0)
	return math.sqrt(x * x + z * z) <= t.Half + Data.Beside
end

function RoomRules.Work(ix, turrets)
	local of, by, rooms = {}, {}, {}
	for id, p in pairs(ix.Parts) do
		local kind = RoomRules.KindOf(p)
		if kind then table.insert(rooms, { Id = id, Part = p, Kind = kind }) end
	end
	table.sort(rooms, function(a, b) return a.Id < b.Id end)
	for _, r in ipairs(rooms) do
		local list = {}
		of[r.Id] = list
		local R = Data.Rooms[r.Kind]
		if R.Goes then
			local reach, at, near = RoomRules.Reach(ix, r.Part), middle(r.Part), {}
			for i, t in ipairs(turrets) do
				if (t.On and reach[t.On] or against(r.Part, t)) and RoomRules.Fits(r.Kind, t.Item) and not (by[t.Id] and by[t.Id][r.Kind]) then
					table.insert(near, { t, (t.At - at).Magnitude, i })
				end
			end
			table.sort(near, function(a, b)
				if math.abs(a[2] - b[2]) > 0.01 then return a[2] < b[2] end
				return a[3] < b[3]
			end)
			for i = 1, math.min(#near, RoomRules.Serves((RoomRules.Read(r.Part.Room)))) do
				local t = near[i][1]
				table.insert(list, t.Id)
				by[t.Id] = by[t.Id] or {}
				by[t.Id][r.Kind] = r.Id
			end
		end
	end
	return of, by
end

---------------------------------------------------------------- the coat rooms

local AWAY = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
function RoomRules.Wets(ix, part)
	local R, out = Data.Rooms[RoomRules.KindOf(part) or ""], {}
	if not R or not R.Coat then return out end
	local sides, cf, size = RoomRules.Outer(ix, part), Body.Cells(part)
	for i = 1, math.min(#sides, RoomRules.Serves((RoomRules.Read(part.Room)))) do
		local side = sides[i]
		local d = AWAY[side]
		local deep, wide = math.abs(d.X) > 0 and size.X or size.Z, math.abs(d.X) > 0 and size.Z or size.X
		local face = cf * CFrame.lookAlong(d * (deep / 2), d) -- (looks out of that side)
		local at = CFrame.new(0, -face.Position.Y, 0) * face * CFrame.new(0, 0, -R.Out / 2)
		table.insert(out, { Side = side, Face = face, CFrame = at, Size = Vector3.new(wide + R.Spread * 2, R.High * 2, R.Out) })
	end
	return out
end

local function brings(id): string?
	local R = Data.Rooms[id]
	return R and R.Coat or Combos.Brings[id]
end
local function has(hits, force): boolean -- (a turret's Hits: one for all of its hits, or by kind)
	if type(hits) ~= "table" then return hits == force end
	for _, h in pairs(hits) do if h == force then return true end end
	return false
end
local function setsOff(id, coat): boolean
	local T = Combos.Turrets[id]
	for _, what in ipairs(T and Combos.SetBy[coat] or {}) do
		if Combos.Brings[id] == what or has(T.Hits, what) then return true end
		if what == "Food" and T.Food or what == "Throws" and T.Throws or what == "Lightning" and Combos.Lightning[id] then return true end
	end
	return false
end
function RoomRules.Pairs(a: string, b: string)
	local out = {}
	local x, y = brings(a), brings(b)
	if x and setsOff(b, x) then table.insert(out, { From = 1, Coat = x }) end
	if y and setsOff(a, y) then table.insert(out, { From = 2, Coat = y }) end
	return out
end

function RoomRules.Signs(id: string)
	local out = {}
	if not GameConfig.Combos then return out end
	local kind = RoomRules.Of(id)
	local brought = (kind or Combos.Turrets[id]) and brings(kind or id)
	for _, sign in ipairs(Combos.Signs.Order) do
		if sign == (brought or kind) then
			table.insert(out, { Sign = sign, Gives = true })
		elseif Data.Rooms[sign] then
			if RoomRules.On() and Data.Rooms[sign].Built and RoomRules.Fits(sign, id) then table.insert(out, { Sign = sign }) end
		elseif setsOff(id, sign) then
			table.insert(out, { Sign = sign })
		end
	end
	return out
end

---------------------------------------------------------------- before one is placed

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

function RoomRules.Links(ix, turrets, parts, mine)
	local out, byId = {}, {}
	for _, t in ipairs(turrets) do byId[t.Id] = t end
	for id, list in pairs(ix and RoomRules.Work(ix, turrets) or {}) do
		local part = ix.Parts[id]
		local kind = RoomRules.KindOf(part)
		local R, at = Data.Rooms[kind], middle(part)
		local function link(t)
			if parts[id] or mine[t.Id] or t.On and parts[t.On] then
				table.insert(out, { From = { Part = id }, To = { Turret = t }, Color = R.Color, Far = (t.At - at).Magnitude })
			end
		end
		for _, t in ipairs(list) do link(byId[t]) end
		if R.Coat then -- (whoever sets it off and reaches where it goes)
			for _, t in ipairs(turrets) do
				local near = false
				for _, w in ipairs(setsOff(t.Item, R.Coat) and RoomRules.Wets(ix, part) or {}) do
					near = near or flat(w.CFrame.Position - t.At).Magnitude <= (t.Range or 0) + R.Out / 2
				end
				if near then link(t) end
			end
		end
	end
	for _, a in ipairs(turrets) do
		for _, b in ipairs(mine[a.Id] and turrets or {}) do
			local far = flat(a.At - b.At).Magnitude
			-- (two in your hand: once)
			if a.Id ~= b.Id and not (mine[b.Id] and tostring(b.Id) < tostring(a.Id)) and far <= math.max(a.Range or 0, b.Range or 0) then
				for _, p in ipairs(RoomRules.Pairs(a.Item, b.Item)) do
					table.insert(out, { From = { Turret = p.From == 1 and a or b }, To = { Turret = p.From == 1 and b or a }, Color = Combos.CoatColours[p.Coat], Far = far })
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.Far < b.Far end)
	return out
end

function RoomRules.Wants(ix, turrets, parts, mine, links)
	local out, tied = {}, {}
	if not ix then return out end
	for _, l in ipairs(links) do
		for _, e in ipairs({ l.From, l.To }) do tied[e.Part or "t" .. tostring(e.Turret.Id)] = true end
	end
	local of, by = RoomRules.Work(ix, turrets)
	for id, part in pairs(ix.Parts) do
		local kind = RoomRules.KindOf(part)
		local R = Data.Rooms[kind or ""]
		if R and R.Goes and #of[id] < RoomRules.Serves((RoomRules.Read(part.Room))) then
			for _, t in ipairs(turrets) do
				local one = parts[id] and not mine[t.Id] and { Turret = t } or mine[t.Id] and not parts[id] and { Part = id } or nil
				local key = one and (one.Part or "t" .. tostring(t.Id))
				if one and not tied[key] and RoomRules.Fits(kind, t.Item) and not (by[t.Id] and by[t.Id][kind]) then
					tied[key] = true -- (each once)
					one.Color, one.Far = R.Color, (t.At - middle(part)).Magnitude
					table.insert(out, one)
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.Far < b.Far end)
	return out
end

function RoomRules.Swapped(part, item): string?
	local was = RoomRules.Read(part.Room)
	return was and part.Style == was.Id and item.Id or part.Style
end

function RoomRules.Label(item)
	local _, R = RoomRules.Of(item)
	if not R then return nil end
	return R.Name, R.Role
end

function RoomRules.Stat(item)
	local _, R = RoomRules.Of(item)
	if not R then return nil end
	return RoomRules.Serves(item), R.Unit
end

return RoomRules
