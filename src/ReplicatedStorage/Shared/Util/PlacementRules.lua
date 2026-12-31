-- PlacementRules: shared placement math, used by the server to decide and by the client to
-- preview. Placed things always stand level: the hitbox sits on the highest ground under the
-- footprint and a foundation fills the gap down to the lowest ground.
--   GroundPlacement(item, x, z, rotationDeg, ignore) -> result | nil, reason
--     result = { CFrame (hitbox center), Size, Top, MinGround, FoundationHeight }
--   SlotPlacement(item, hostModel, slotName) -> result | nil, reason
--   Free mounts (user request 2026-12-31, "let turrets stick to sides of walls"; GameConfig.Placement.Mounts, maths in
--   Util.MountMath): a turret on any side of a wall or room, at any height, or anywhere on its top.
--     mount = { Face = "+X"|"-X"|"+Z"|"-Z"|"Top", U, V }
--     MountHit(hostModel, origin, direction) -> point, normal | nil: where a ray meets it (room by room on a fortress)
--     MountAt(item, hostModel, point, normal) -> mount | nil, reason: the place for a turret pointed at there
--     MountPlacement(item, hostModel, mount, ignore, again) -> result | nil, reason (result.Mount = the mount)
--     MountRefit(item, hostModel, mount) -> the nearest place this turret has there now | nil, reason
--     MountFloor(item, hostModel, mount) -> the turret's floor there (CFrame), its mount, studs off the wall | nil, reason
--     MountCell(hostModel, mount) -> the fortress room it is on | nil
--     BracketFor(item, hostModel, result, slotName) -> the bracket in place (a Model, not parented) | nil
--     RidersFit(from, to, half, riders, ignore) -> true | nil, reason: may a structure (half its height: half) move from
--       one CFrame to another with the turrets mounted on it (riders: their models)?
--   Connects(item) -> true if the item joins other structures (GameConfig.Placement.Connect.Kinds)
--   Snap(item, x, z, rotationDeg) -> x, z, rotationDeg, info | nil
--     Universal connections: any connectable structure snaps flush against a side of any placed
--     connectable structure (straight or a quarter turn, whichever is closer to the player's
--     rotation), magnet to the corners and the centre of that side, else slides along it in grid
--     steps. info = { HostId, Host, Side = {sx, sz}, BaseY } (BaseY: the host's floor height).
--     Pointing inside a placed structure's footprint stacks the piece on it (info.Stack, BaseY = its top). On a fortress
--     it goes on the deck, the roof height of its plain rooms (Util.FortressDeck), over at least one standing room;
--     fortresses stack too (user request 2026-12-16).

local RS = game:GetService("ReplicatedStorage")
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local ItemModels = require(script.Parent:WaitForChild("ItemModels"))
local FortressDeck = require(script.Parent:WaitForChild("FortressDeck"))
local ItemCatalog = require(script.Parent:WaitForChild("ItemCatalog"))
local MountMath = require(script.Parent:WaitForChild("MountMath"))
local CastleBody = require(script.Parent:WaitForChild("CastleBody"))

local P = GameConfig.Placement
local PlacementRules = {}
local C = P.Connect

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

function PlacementRules.GroundHeight(x: number, z: number): number?
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), rayParams)
	return hit and hit.Position.Y or nil
end

local function spawnPoints()
	local list = {}
	local rs = RS:FindFirstChild("RunState")
	if rs then
		for name, v in pairs(rs:GetAttributes()) do
			if typeof(v) == "Vector3" and string.sub(name, 1, 8) == "SpawnPos" then table.insert(list, v) end
		end
	end
	return list
end

local function overlapParams()
	local list = {}
	local placed = workspace:FindFirstChild("Placed")
	if placed then table.insert(list, placed) end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, n in ipairs({ "Gates", "CoopShop" }) do
			local c = map:FindFirstChild(n)
			if c then table.insert(list, c) end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = list
	return op
end

-- True if the box overlaps another placed thing, a gate or the co-op shop. Placed things block only
-- with their hitbox (footprint): decorations that stick out (ledges, braces, steps) never block, so
-- connected structures can sit flush (their hidden seams: PlacementService refreshSeams).
-- ignore: an Instance, or a list of Instances (e.g. a thing being moved and what's mounted on it).
local function ignored(p, ignore)
	if not ignore then return false end
	if typeof(ignore) == "Instance" then return p:IsDescendantOf(ignore) end
	for _, i in ipairs(ignore) do
		if p:IsDescendantOf(i) then return true end
	end
	return false
end
PlacementRules.Ignored = ignored

-- deckY (optional): the box stands at this height on top of things. A fortress whose deck is at or under it doesn't
-- block with its whole hitbox: its towers and keep under the box are cut down to the deck (PlacementService decks).
local DECK_TOL = (P.Fall and P.Fall.Tolerance) or 0.35
local function belowDeck(m, deckY)
	if not deckY or not m:GetAttribute("Fortress") then return false end
	local hb, deck = m.PrimaryPart, m:GetAttribute("Deck")
	return hb ~= nil and type(deck) == "number" and hb.Position.Y - hb.Size.Y / 2 + deck <= deckY + DECK_TOL
end

-- Spiked rings (user request 2026-12-17, "i should be able to place turrets withjin spike rings"): a ring's middle is
-- open ground. A ground turret can stand there when its whole footprint lies inside the ring's open middle
-- (ItemModels.SpikeClear) and its floor is not under the ring's floor (on a slope the ring stands on a foundation,
-- and a turret inside it stands on that); a ring can go round turrets standing like that. Monsters still can't get
-- into a ring (a solid disc to them, D26), so they can't reach the turrets inside until it is gone (PlacementService).
local FLOOR_TOL = 0.5

-- true if the footprint (box cf, size) lies inside the circle (centre c, radius r), seen from above
local function insideCircle(cf: CFrame, size: Vector3, c: Vector3, r: number): boolean
	local hx, hz = size.X / 2, size.Z / 2
	for _, o in ipairs({ { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz } }) do
		local w = cf * Vector3.new(o[1], 0, o[2])
		local dx, dz = w.X - c.X, w.Z - c.Z
		if dx * dx + dz * dz > r * r then return false end
	end
	return true
end

-- a placed spiked ring model: its centre, the radius of its open middle and its floor height (else nil)
local function ringOf(m)
	if m:GetAttribute("Kind") ~= "Spikes" then return nil end
	local hb = m.PrimaryPart
	local item = hb and ItemCatalog.ById[m:GetAttribute("ItemId") or ""]
	if not item then return nil end
	return hb.Position, ItemModels.SpikeClear(item), hb.Position.Y - hb.Size.Y / 2
end

-- True if a ground turret with this hitbox (cf, size) stands inside the placed ring model ringModel.
function PlacementRules.InRing(ringModel, cf: CFrame, size: Vector3): boolean
	local c, r, floor = ringOf(ringModel)
	return c ~= nil and cf.Y - size.Y / 2 >= floor - FLOOR_TOL and insideCircle(cf, size, c, r)
end

-- The floor of a placed ring whose open middle holds this footprint (the highest, if rings overlap), else nil.
function PlacementRules.RingFloorAt(cf: CFrame, size: Vector3): number?
	local folder = workspace:FindFirstChild("Placed")
	local best
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		if m:IsA("Model") then
			local c, r, floor = ringOf(m)
			if c and insideCircle(cf, size, c, r) and (not best or floor > best) then best = floor end
		end
	end
	return best
end

-- placing (optional): the item being placed. A turret is let into a ring, and a ring round turrets.
local function letThrough(m, cf: CFrame, size: Vector3, placing): boolean
	if not placing then return false end
	if placing.Category == "Turret" then
		return PlacementRules.InRing(m, cf, size)
	elseif placing.Kind == "Spikes" and m:GetAttribute("Category") == "Turret" then
		local hb = m.PrimaryPart
		return hb ~= nil and hb.Position.Y - hb.Size.Y / 2 >= cf.Y - size.Y / 2 - FLOOR_TOL
			and insideCircle(hb.CFrame, hb.Size, cf.Position, ItemModels.SpikeClear(placing))
	end
	return false
end

function PlacementRules.Overlaps(cf: CFrame, size: Vector3, ignore, deckY: number?, placing): (boolean, BasePart?)
	local parts = workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.3, 0.3, 0.3), overlapParams())
	local placedFolder = workspace:FindFirstChild("Placed")
	for _, p in ipairs(parts) do
		if not ignored(p, ignore) then
			if not (placedFolder and p:IsDescendantOf(placedFolder)) then return true, p end
			local m = p.Parent
			if m and m:IsA("Model") and m.PrimaryPart == p and not belowDeck(m, deckY)
				and not letThrough(m, cf, size, placing) then
				return true, p
			end
		end
	end
	return false
end

-- baseY (optional): floor height to match (a connected neighbour's floor). Used when the ground under
-- the footprint is not above it and the foundation stays within MaxFoundation.
-- stacked = true: baseY is the top of the structure underneath (stacking, user request 2026-12-13):
-- no foundation and no ground checks, the piece stands on the one below.
function PlacementRules.GroundPlacement(item, x: number, z: number, rot: number, ignore, baseY: number?, stacked: boolean?)
	if item.Category == "Turret" and not table.find(item.Mounts or {}, "Ground") then
		return nil, "This turret must go on a room or platform"
	end
	if x ~= x or z ~= z or rot ~= rot then return nil, "Bad position" end
	local size = ItemModels.Size(item)
	if Vector2.new(x, z).Magnitude > P.MaxRadius then return nil, "Too far from the base" end
	for _, sp in ipairs(spawnPoints()) do
		if Vector2.new(x - sp.X, z - sp.Z).Magnitude < P.SpawnClearance then return nil, "Too close to an enemy gate" end
	end
	local rotCF = CFrame.Angles(0, math.rad(rot), 0)
	if stacked and type(baseY) == "number" and baseY == baseY then
		local gy = PlacementRules.GroundHeight(x, z) or 0
		if baseY + size.Y - gy > (C.MaxStackHeight or 40) then return nil, "Too high to stack" end
		local cf = CFrame.new(x, baseY + size.Y / 2, z) * rotCF
		if PlacementRules.Overlaps(cf, size, ignore, baseY, item) then return nil, "Something is in the way" end
		return { CFrame = cf, Size = size, Top = baseY, MinGround = baseY, FoundationHeight = 0, Stacked = true }
	end
	local hx, hz = size.X / 2, size.Z / 2
	local top, low = -math.huge, math.huge
	for _, o in ipairs({ { 0, 0 }, { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz }, { 0, -hz }, { 0, hz }, { -hx, 0 }, { hx, 0 } }) do
		local w = rotCF * Vector3.new(o[1], 0, o[2])
		local gy = PlacementRules.GroundHeight(x + w.X, z + w.Z)
		if not gy then return nil, "No ground here" end
		top = math.max(top, gy)
		low = math.min(low, gy)
	end
	-- a turret inside a spiked ring stands on the ring's floor (a ring on a slope stands on a foundation)
	if item.Category == "Turret" and type(baseY) ~= "number" then
		baseY = PlacementRules.RingFloorAt(CFrame.new(x, 0, z) * rotCF, size)
	end
	if type(baseY) == "number" and baseY == baseY and baseY >= top - 0.5 and baseY - low <= P.MaxFoundation then
		top = baseY
	end
	if top - low > P.MaxFoundation then return nil, "Too steep here" end
	local cf = CFrame.new(x, top + size.Y / 2, z) * rotCF
	if PlacementRules.Overlaps(cf, size, ignore, nil, item) then return nil, "Something is in the way" end
	return { CFrame = cf, Size = size, Top = top, MinGround = low, FoundationHeight = top - low }
end

-- Slot attachment on a placed room/platform; slot type from the name (Slot_Roof_1 / Slot_Wall_2).
-- ignore (optional): more things to leave out of the overlap check (a turret being moved).
function PlacementRules.SlotPlacement(item, host, slotName: string, ignore)
	if item.Category ~= "Turret" then return nil, "Only turrets go in slots" end
	if typeof(host) ~= "Instance" or type(slotName) ~= "string" then return nil, "No slot there" end
	local hb = host.PrimaryPart
	local a = hb and hb:FindFirstChild(slotName)
	if not a or not a:IsA("Attachment") then return nil, "No slot there" end
	local slotType = string.match(slotName, "^Slot_(%a+)_")
	if not table.find(item.Mounts or {}, slotType) then return nil, item.Name .. " can't be mounted on a " .. string.lower(slotType or "?") end
	if host:GetAttribute("Used_" .. slotName) then return nil, "That slot is taken" end
	if a:GetAttribute("Down") then return nil, "That room has fallen" end -- a fortress room in rubble
	local size = ItemModels.Size(item)
	-- a turret wider than the slots were made for hangs further out, so its back stays where a small one's is
	-- (2026-12-31: every size can hang on a wall)
	local out = slotType == "Wall" and math.max(0, (size.Z - P.TurretSize.Z) / 2) or 0
	local cf = a.WorldCFrame * CFrame.new(0, size.Y / 2, -out)
	local skip = { host }
	if typeof(ignore) == "Instance" then table.insert(skip, ignore)
	elseif type(ignore) == "table" then for _, i in ipairs(ignore) do table.insert(skip, i) end end
	local blocked, hit = PlacementRules.Overlaps(cf, size, skip)
	if blocked then
		local m = hit and hit.Parent
		if m and m:IsA("Model") and m:GetAttribute("Category") == "Turret" then return nil, "Too close to another turret" end
		return nil, "A connected structure blocks that slot"
	end
	return { CFrame = cf, Size = size, FoundationHeight = 0, Out = out }
end

---------------------------------------------------------------- free mounts (GameConfig.Placement.Mounts)
local M = P.Mounts

local function numberSet(text)
	local t = {}
	for n in string.gmatch(tostring(text or ""), "%d+") do t[tonumber(n)] = true end
	return t
end

-- A placed structure as Util.MountMath reads it (nil: no turret can hang on it), and its item. Read from the model, so
-- the server and the preview see the same: a fortress's fallen rooms and the ones cut down to its deck too.
local function mountHost(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not M.Enabled then return nil end
	local hb = model.PrimaryPart
	if hb and CastleBody.Of(model) then return CastleBody.Host(model) end -- a castle part (GameConfig.Castle.On)
	local item = hb and ItemCatalog.ById[model:GetAttribute("ItemId") or ""]
	local mode = item and item.Category == "Structure" and M.Kinds[item.Kind]
	if not mode then return nil end
	local size = hb.Size
	local host = { X = size.X, Y = size.Y, Z = size.Z, Mode = mode, Inset = M.TopInset[item.Fortress and "Fortress" or item.Kind] or 0 }
	if item.Fortress then
		local deck = FortressDeck.Of(model)
		if not deck then return nil end
		local low = numberSet(model:GetAttribute("Decked"))
		host.Cells = {}
		for i, c in ipairs(deck.Cells) do
			local d = item.Fortress.Cells[i]
			local h = low[i] and math.min(c.H, deck.Top - deck.Floor) or c.H
			local dw, dh = ItemModels.Door(2 * c.Half, h)
			host.Cells[i] = { Index = i, X = c.X, Z = c.Z, Half = c.Half, H = h, Down = c.Down, Face = d.Face,
				Door = { W = dw, H = dh }, Parapet = (d.Tower or d.Keep) and not low[i] or false }
		end
	elseif item.Kind == "Room" then
		local dw, dh = ItemModels.Door(size.X, size.Y)
		host.Door = { W = dw, H = dh }
	end
	return host, item
end

function PlacementRules.MountHit(model, origin: Vector3, direction: Vector3): (Vector3?, Vector3?)
	local host = mountHost(model)
	if not host or direction.Magnitude < 1e-3 then return nil end
	local cf = model.PrimaryPart.CFrame * CFrame.new(0, -host.Y / 2, 0)
	local o, d = cf:PointToObjectSpace(origin), cf:VectorToObjectSpace(direction.Unit)
	local t, nx, ny, nz = MountMath.Hit(host, o.X, o.Y, o.Z, d.X, d.Y, d.Z)
	if not t then return nil end
	return cf:PointToWorldSpace(o + d * t), cf:VectorToWorldSpace(Vector3.new(nx, ny, nz))
end

function PlacementRules.MountAt(item, model, point: Vector3, normal: Vector3)
	if not item or item.Category ~= "Turret" then return nil end
	local host = mountHost(model)
	if not host then return nil end
	local cf = model.PrimaryPart.CFrame * CFrame.new(0, -host.Y / 2, 0)
	local p, n = cf:PointToObjectSpace(point), cf:VectorToObjectSpace(normal)
	local mount, why = MountMath.At(host, ItemModels.Size(item).X, p.X, p.Y, p.Z, n.X, n.Y, n.Z)
	if not mount then return nil, why end
	return mount
end

function PlacementRules.MountRefit(item, model, mount)
	local host, m = mountHost(model), MountMath.Clean(mount)
	if not host or not m then return nil, "Turrets can't go there" end
	local fit, why = MountMath.Fit(host, ItemModels.Size(item).X, m)
	if not fit then return nil, why end
	return fit
end

function PlacementRules.MountFloor(item, model, mount)
	local fit, why = PlacementRules.MountRefit(item, model, mount)
	if not fit then return nil, why end
	local host = mountHost(model)
	local size = ItemModels.Size(item)
	local x, y, z, off = MountMath.Spot(host, fit, size.X, size.Y)
	return model.PrimaryPart.CFrame * CFrame.new(x, y - host.Y / 2, z) * CFrame.Angles(0, math.rad(MountMath.Yaw(fit.Face)), 0),
		fit, off
end

function PlacementRules.MountCell(model, mount): number?
	local host, m = mountHost(model), MountMath.Clean(mount)
	local cell = host and m and MountMath.CellOf(host, m)
	return cell and cell.Index or nil
end

-- What a mounted turret's box (cf, size) runs into: "Turret", "Structure", "Map" or nil. As Overlaps, but another
-- fortress counts room by room (its hitbox is as high as its highest tower, and a turret may hang over a low or a
-- fallen room). floor: the host's floor; a piece standing on a fortress's deck has its towers cut down under it, for
-- everything else they count at full height, because they grow back.
local function mountBlocked(cf: CFrame, size: Vector3, skip, floor: number): string?
	local placed = workspace:FindFirstChild("Placed")
	local box = size - Vector3.new(0.3, 0.3, 0.3)
	for _, p in ipairs(workspace:GetPartBoundsInBox(cf, box, overlapParams())) do
		if not ignored(p, skip) then
			if not (placed and p:IsDescendantOf(placed)) then return "Map" end
			local m = p.Parent
			if m and m:IsA("Model") and m.PrimaryPart == p then
				local deck = FortressDeck.Of(m)
				local hit = true
				if deck then
					hit = false
					local low = floor >= deck.Top - DECK_TOL and numberSet(m:GetAttribute("Decked")) or {}
					for _, c in ipairs(FortressDeck.Under(deck, cf, box)) do
						local top = low[c.Index] and deck.Top or deck.Floor + c.H
						if cf.Y - box.Y / 2 < top then hit = true end
					end
				end
				if hit then return m:GetAttribute("Category") == "Turret" and "Turret" or "Structure" end
			end
		end
	end
	return nil
end

-- a hill that rises over the floor of a mounted turret (a wall dug into a slope)
local function hillOver(floor: CFrame, size: Vector3): boolean
	for _, o in ipairs({ { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local w = floor * Vector3.new(o[1] * size.X / 2, 0, o[2] * size.Z / 2)
		local gy = PlacementRules.GroundHeight(w.X, w.Z)
		if gy and gy > floor.Y + M.GroundTolerance then return true end
	end
	return false
end

-- again = true: a turret that already hangs there is put back (its structure moved, fell or was rebuilt, a checkpoint
-- loads): no free room is asked for under it, so something built under its bracket since doesn't throw it off.
function PlacementRules.MountPlacement(item, model, mount, ignore, again: boolean?)
	if item.Category ~= "Turret" then return nil, "Only turrets go there" end
	local m = MountMath.Clean(mount)
	local floor, fit, off = PlacementRules.MountFloor(item, model, m)
	if not floor then return nil, fit end
	if not MountMath.Same(fit, m) then return nil, "Too close to the edge" end
	local host = mountHost(model)
	local size = ItemModels.Size(item)
	if MountMath.OverDoor(host, fit, size.X) then return nil, "That would block the door" end
	local skip = { model }
	if typeof(ignore) == "Instance" then table.insert(skip, ignore)
	elseif type(ignore) == "table" then for _, i in ipairs(ignore) do table.insert(skip, i) end end
	local clear = MountMath.IsSide(fit.Face) and not again and M.Clear or 0
	local hit = mountBlocked(floor * CFrame.new(0, (size.Y - clear) / 2, 0), size + Vector3.new(0, clear, 0), skip,
		model.PrimaryPart.Position.Y - host.Y / 2)
	if hit then
		return nil, hit == "Turret" and "Too close to another turret" or hit == "Structure" and "Another structure is in the way"
			or "Something is in the way"
	end
	if hillOver(floor, size) then return nil, "The ground is in the way" end
	return { CFrame = floor * CFrame.new(0, size.Y / 2, 0), Size = size, FoundationHeight = 0, Mount = fit, Out = off }
end

-- A structure moves with the turrets mounted on it: would one of them run into something at the new spot? from / to:
-- the structure's hitbox CFrame now and there; riders: the turrets' models; ignore: everything that moves along.
function PlacementRules.RidersFit(from: CFrame, to: CFrame, half: number, riders, ignore)
	for _, r in ipairs(riders) do
		local hb = r.PrimaryPart
		if hb then
			local cf = to * from:ToObjectSpace(hb.CFrame)
			if mountBlocked(cf, hb.Size, ignore, to.Y - half) then return nil, "A turret on it would hit something there" end
			if hillOver(cf * CFrame.new(0, -hb.Size.Y / 2, 0), hb.Size) then return nil, "The ground is in the way of a turret on it" end
		end
	end
	return true
end

-- The bracket a placed turret needs (ItemModels.Bracket), where it goes: always on a side; on top only of a wall or
-- barricade (a roof or a deck is flat and wide enough); in a room's wall slot when the turret is wider than its ledge.
function PlacementRules.BracketFor(item, model, result, slotName: string?)
	local host, hostItem = mountHost(model)
	if not host or not result then return nil end
	local size = result.Size
	local face, o
	local sink = 0
	if result.Mount then
		face = result.Mount.Face
		if face == "Top" then
			if hostItem.Fortress or not (hostItem.Kind == "Wall" or hostItem.Kind == "Barricade") then return nil end
			o = { Width = host.X, Thick = host.Z }
		else
			local cell = MountMath.CellOf(host, result.Mount)
			local alongZ = face == "+X" or face == "-X"
			o = { Width = cell and 2 * cell.Half or (alongZ and host.Z or host.X), Off = result.Out }
		end
	elseif slotName and string.find(slotName, "^Slot_Wall") and size.X > M.LedgeWidth then
		-- its back stands half a stud in the wall, as every turret's in a wall slot does; a hair lower than the ledge, so
		-- the two tops don't flicker
		face, o, sink = "+X", { Width = size.X, Off = -0.5 }, 0.04
	else
		return nil
	end
	local bracket = ItemModels.Bracket(item, hostItem, face, o)
	bracket:PivotTo(result.CFrame * CFrame.new(0, -size.Y / 2 - sink, 0))
	return bracket
end

local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

function PlacementRules.Connects(item): boolean
	return item ~= nil and item.Category == "Structure" and C.Kinds[item.Kind] == true
end

-- Position along a host side of length L for a piece of length n: magnets at both flush ends
-- and the centre (and the extra ones, e.g. a fortress's rooms), otherwise grid steps; c is the wanted position (host space).
local function slide(c: number, L: number, n: number, extra): number
	local half = math.abs(L - n) / 2
	local v = math.clamp(c, -half, half)
	for _, m in ipairs({ -half, 0, half }) do
		if math.abs(v - m) <= C.Magnet then return m end
	end
	for _, m in ipairs(extra or {}) do
		if math.abs(m) <= half and math.abs(v - m) <= C.Magnet then return m end
	end
	local g = P.GridSize or 2
	return math.clamp(math.round(v / g) * g, -half, half)
end

-- magnets for a piece of length n on a fortress's rooms along one axis (centres at cs, room width cell): centred on a
-- room, or flush with its sides
local function roomMagnets(cs, cell: number, n: number)
	local list = {}
	for _, x in ipairs(cs) do
		table.insert(list, x)
		if n < cell then
			table.insert(list, x - (cell - n) / 2)
			table.insert(list, x + (cell - n) / 2)
		end
	end
	return list
end

-- Number of connectable placed structures whose footprint touches the box (contacts).
local function contacts(cf: CFrame, size: Vector3, ignore): number
	local placed = workspace:FindFirstChild("Placed")
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { placed }
	local n, seen = 0, {}
	for _, p in ipairs(workspace:GetPartBoundsInBox(cf, size + Vector3.new(0.4, -0.4, 0.4), op)) do
		local m = p.Parent
		if m and not seen[m] and m:IsA("Model") and m.PrimaryPart == p and C.Kinds[m:GetAttribute("Kind")] and not CastleBody.Of(m) and not ignored(p, ignore) then
			seen[m] = true
			n += 1
		end
	end
	return n
end

-- ignore (optional): an Instance or list of Instances that are not snap hosts (a structure being moved).
function PlacementRules.Snap(item, x: number, z: number, rot: number, ignore)
	local placed = workspace:FindFirstChild("Placed")
	if not placed or not PlacementRules.Connects(item) then return x, z, rot, nil end
	local size = ItemModels.Size(item)
	local cands = {}
	for _, m in ipairs(placed:GetChildren()) do
		local hb = m:IsA("Model") and m.PrimaryPart
		if hb and C.Kinds[m:GetAttribute("Kind")] and not CastleBody.Of(m) and not ignored(hb, ignore) then
			local hcf, hs = hb.CFrame, hb.Size
			local reach = (Vector2.new(hs.X, hs.Z).Magnitude + Vector2.new(size.X, size.Z).Magnitude) / 2 + C.Distance
			if Vector2.new(hcf.X - x, hcf.Z - z).Magnitude <= reach then
				local _, hry = hcf:ToEulerAnglesYXZ()
				local hostRot = math.deg(hry)
				local rel = (rot - hostRot) % 180
				local quarter = (rel >= 45 and rel < 135) and 90 or 0
				local w = quarter == 90 and size.Z or size.X -- extent along host X
				local d = quarter == 90 and size.X or size.Z -- extent along host Z
				local lp = hcf:PointToObjectSpace(Vector3.new(x, hcf.Y, z))
				-- stacking: pointing inside the host's footprint puts the piece on top of it. A fortress carries it on
				-- its deck (the plain rooms' roof), over at least one standing room (user request 2026-12-16)
				if math.abs(lp.X) <= hs.X / 2 and math.abs(lp.Z) <= hs.Z / 2 then
					local deck = FortressDeck.Of(m)
					local mx, mz
					if deck then
						local F = deck.Item.Fortress
						local xs, zs = {}, {}
						for i = 1, F.Nx do xs[i] = (i - (F.Nx + 1) / 2) * F.Cell end
						for j = 1, F.Nz do zs[j] = (j - (F.Nz + 1) / 2) * F.Cell end
						mx, mz = roomMagnets(xs, F.Cell, w), roomMagnets(zs, F.Cell, d)
					end
					local ox, oz = slide(lp.X, hs.X, w, mx), slide(lp.Z, hs.Z, d, mz)
					local wp = hcf:PointToWorldSpace(Vector3.new(ox, 0, oz))
					local topY = deck and deck.Top or hcf.Y + hs.Y / 2
					local ccf = CFrame.new(wp.X, topY + size.Y / 2, wp.Z) * CFrame.Angles(0, math.rad(hostRot + quarter), 0)
					if not deck or #FortressDeck.Under(deck, ccf, size, P.Fall and P.Fall.MinOverlapArea or 1) > 0 then
						table.insert(cands, {
							Score = -10, X = wp.X, Z = wp.Z, Rot = (hostRot + quarter) % 360, CF = ccf,
							Info = { HostId = m:GetAttribute("PlacedId"), Host = m, Side = { 0, 1 }, BaseY = topY, Stack = true },
						})
					end
				end
				for _, side in ipairs(SIDES) do
					local sx, sz = side[1], side[2]
					local ox, oz, perpErr, perpHalf, alongErr
					if sx ~= 0 then
						ox = sx * (hs.X + w) / 2
						oz = slide(lp.Z, hs.Z, d)
						perpErr, perpHalf, alongErr = math.abs(lp.X - ox), w / 2, math.abs(lp.Z - oz)
					else
						ox = slide(lp.X, hs.X, w)
						oz = sz * (hs.Z + d) / 2
						perpErr, perpHalf, alongErr = math.abs(lp.Z - oz), d / 2, math.abs(lp.X - ox)
					end
					if perpErr <= perpHalf + C.Distance and alongErr <= C.Distance + 0.01 then
						local wp = hcf:PointToWorldSpace(Vector3.new(ox, 0, oz))
						local baseY = hcf.Y - hs.Y / 2
						table.insert(cands, {
							Score = perpErr + alongErr, X = wp.X, Z = wp.Z, Rot = (hostRot + quarter) % 360,
							CF = CFrame.new(wp.X, baseY + size.Y / 2, wp.Z) * CFrame.Angles(0, math.rad(hostRot + quarter), 0),
							Info = { HostId = m:GetAttribute("PlacedId"), Host = m, Side = side, BaseY = baseY },
						})
					end
				end
			end
		end
	end
	-- Barracks (Data.Barracks): never stacked and nothing stacks on one; snapped, its gate keeps facing the way the
	-- player turned it (the sides only keep the quarter turn) and never faces into the structure it snaps to.
	do
		local kept = {}
		for _, c in ipairs(cands) do
			local onBarracks = c.Info.Host and c.Info.Host:GetAttribute("Kind") == "Barracks"
			if not (c.Info.Stack and (item.Kind == "Barracks" or onBarracks)) then
				if item.Kind == "Barracks" and not c.Info.Stack then
					local function off(a, b) return math.abs((a - b + 180) % 360 - 180) end
					local r = c.Rot
					if off(r + 180, rot) < off(r, rot) then r = (r + 180) % 360 end
					local hb = c.Info.Host.PrimaryPart
					local toHost = hb.CFrame:VectorToWorldSpace(Vector3.new(-c.Info.Side[1], 0, -c.Info.Side[2]))
					if CFrame.Angles(0, math.rad(r), 0).LookVector:Dot(toHost) > 0.5 then r = (r + 180) % 360 end
					c.Rot = r
					c.CF = CFrame.new(c.CF.Position) * CFrame.Angles(0, math.rad(r), 0)
				end
				table.insert(kept, c)
			end
		end
		cands = kept
	end
	if #cands == 0 then return x, z, rot, nil end
	table.sort(cands, function(a, b) return a.Score < b.Score end)
	-- among the close candidates, the spot that touches the most neighbours wins (fills gaps flush)
	local best, bestValue = nil, math.huge
	for _, c in ipairs(cands) do
		if c.Score > cands[1].Score + C.Distance then break end
		-- spots blocked by something else are skipped (unless every spot is blocked)
		local value = c.Score - C.ContactBonus * contacts(c.CF, size, ignore)
		if PlacementRules.Overlaps(c.CF, size, ignore, c.Info.Stack and c.Info.BaseY or nil) then value += 1000 end
		if value < bestValue then
			best, bestValue = c, value
		end
	end
	return best.X, best.Z, best.Rot, best.Info
end

return PlacementRules
