--!nocheck
-- fake_furniture.luau: a stand-in for Shared.Util.CastleFurniture with the same interface and four plain pieces, only so that
-- controller_sim.luau can test the drawing hook (Controllers.CastleCubes.Decor) by itself. Nothing in the game uses it.
local F = {}
local PIECES = {
	Rug = { Size = Vector3.new(6, 0.1, 6), Mount = "Floor", Flat = true, Boxes = { { 0, 0.05, 0, 6, 0.1, 6, Color3.new(0.8, 0.2, 0.2) } } },
	Chest = { Size = Vector3.new(3, 2, 1.5), Mount = "Floor", Solid = { 0, 1, 0, 3, 2, 1.5 },
		Boxes = { { 0, 0.75, 0, 3, 1.5, 1.5, Color3.new(0.5, 0.3, 0.1) }, { 0, 1.75, 0, 3, 0.5, 1.5, Color3.new(0.6, 0.4, 0.1) } } },
	Banner = { Size = Vector3.new(1.5, 4, 0.2), Mount = "Wall", Sway = true, Boxes = { { 0, 0, -0.1, 1.5, 4, 0.2, Color3.new(0.1, 0.2, 0.8) } } },
	Lamp = { Size = Vector3.new(1, 1.5, 1), Mount = "Ceiling", Sway = true,
		Boxes = { { 0, -0.5, 0, 0.2, 1, 0.2, Color3.new(0.2, 0.2, 0.2) }, { 0, -1.2, 0, 0.8, 0.6, 0.8, Color3.new(1, 0.8, 0.4), true } } },
}
for id, p in pairs(PIECES) do p.Look = "Fake_" .. id end
F.Asked = {} -- what Room was asked

function F.Piece(id) return PIECES[id] end
function F.Look(id) return PIECES[id].Look end
function F.Theme(seed) return seed % 2 == 0 and "Hall" or "Store" end
function F.Room(room, theme, seed)
	table.insert(F.Asked, { room, theme, seed })
	if theme == "" then return {} end
	if theme == "Broken" then error("no such theme") end
	local h, w, slab = room.Size / 2, room.Wall, room.Floor
	local low, high = -h.Y + (room.Ground or 0), h.Y - slab
	local function cells(x0, x1, y0, y1, z0, z1)
		local list = {}
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do table.insert(list, { x, y, z }) end end end
		return list
	end
	return {
		{ Id = "Rug", Style = room.Style, Tier = room.Tier, CF = CFrame.new(0, low, 0), Cells = cells(8, 15, 0, 0, 8, 15) },
		{ Id = "Chest", Style = room.Style, Tier = room.Tier, CF = CFrame.new(-2.5, low, h.Z - w - 0.75), Side = 3, Cells = cells(7, 10, 0, 0, 20, 21) },
		{ Id = "Banner", Style = room.Style, Tier = room.Tier, CF = CFrame.new(3.5, 0.5, h.Z - w), Side = 3, Cells = cells(16, 17, 6, 11, 22, 22) },
		{ Id = "Lamp", Style = room.Style, Tier = room.Tier, CF = CFrame.new(0, high, 0), Cells = cells(11, 12, 15, 15, 11, 12) },
	}
end
return F
