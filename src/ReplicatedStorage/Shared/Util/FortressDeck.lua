-- FortressDeck: stacking on fortresses (user request 2026-12-16: "i cant place large fortresses ontop of eacother. but
-- i should be able to"). A fortress (D19) carries other pieces on its deck: the roof height of its plain rooms,
-- item.Fortress.Deck studs above its floor. A piece stands on the deck where a standing room is under it, and the
-- towers and the keep under it are cut down to the deck (PlacementService decks, ItemModels.FortressCell). This module
-- is shared by the server (PlacementService) and the build preview (PlacementRules.Snap, BuildController), so both
-- find the same spot.
--   RectIn(frame, cf, size) -> { x0, x1, z0, z1 }: a box's footprint in a fortress's own frame (exact for a box turned
--     like the fortress or a quarter turn from it, which is how pieces stack)
--   Overlap(r, cx, cz, half) -> the floor area that footprint shares with a room's square (0 when they only touch)
--   Of(model) -> a placed fortress model's deck, or nil:
--     { Model, Item, Frame (hitbox CFrame), Floor, Top (deck height), Cells = { { Index, X, Z, Half, H, Down } } }
--   Under(info, cf, size, minArea) -> the standing rooms under a box (each shares at least minArea with it)
--   Covered(info, cf, size) -> every standing room a box overlaps at all (the ones that get cut down to the deck)

local FortressDeck = {}

-- footprint of a box (cf = its centre, size) in the frame's object space
function FortressDeck.RectIn(frame: CFrame, cf: CFrame, size: Vector3)
	local hx, hz = size.X / 2, size.Z / 2
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, k in ipairs({ { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz } }) do
		local p = frame:PointToObjectSpace(cf:PointToWorldSpace(Vector3.new(k[1], 0, k[2])))
		x0, x1 = math.min(x0, p.X), math.max(x1, p.X)
		z0, z1 = math.min(z0, p.Z), math.max(z1, p.Z)
	end
	return { x0, x1, z0, z1 }
end

-- shared area of a footprint rect and the square of a room (centre cx, cz, half width); slivers thinner than a
-- quarter stud don't count (pieces that only touch a room's side)
function FortressDeck.Overlap(r, cx: number, cz: number, half: number): number
	local w = math.min(r[2], cx + half) - math.max(r[1], cx - half)
	local d = math.min(r[4], cz + half) - math.max(r[3], cz - half)
	if w <= 0.25 or d <= 0.25 then return 0 end
	return w * d
end

local catalog
function FortressDeck.Of(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not model:GetAttribute("Fortress") then return nil end
	local hb = model.PrimaryPart
	catalog = catalog or require(script.Parent:WaitForChild("ItemCatalog"))
	local item = catalog.Get(model:GetAttribute("ItemId") or "")
	local F = item and item.Fortress
	if not hb or not F or not F.Deck then return nil end
	local down = {}
	for s in string.gmatch(tostring(model:GetAttribute("CellsDown") or ""), "%d+") do down[tonumber(s)] = true end
	local floor = hb.Position.Y - hb.Size.Y / 2
	local cells = {}
	for i, c in ipairs(F.Cells) do
		cells[i] = { Index = i, X = c.X, Z = c.Z, Half = F.Cell / 2, H = c.H, Down = down[i] == true }
	end
	return { Model = model, Item = item, Frame = hb.CFrame, Floor = floor, Top = floor + F.Deck, Cells = cells }
end

function FortressDeck.Under(info, cf: CFrame, size: Vector3, minArea: number?)
	local r = FortressDeck.RectIn(info.Frame, cf, size)
	local list = {}
	for _, c in ipairs(info.Cells) do
		if not c.Down then
			local a = FortressDeck.Overlap(r, c.X, c.Z, c.Half)
			if a > 0 and a >= (minArea or 0) then table.insert(list, c) end
		end
	end
	return list
end

function FortressDeck.Covered(info, cf: CFrame, size: Vector3)
	return FortressDeck.Under(info, cf, size, 0)
end

return FortressDeck
