--!nocheck
-- bake_furniture.luau: merges the castle furniture into meshes (docs/design-review/castle/BUILD.md part D). For the PC session:
-- in Studio, Edit mode, run this whole file in the command bar or with the MCP's run_code, once src/ is synced
-- (Shared.Data.CastleFurniture, Shared.Util.CastleFurniture, the folder Shared.Furniture).
--
-- What it makes: ReplicatedStorage.CastleFurniture (Folder) > one Folder per look, named like Piece(...).Look, with
--   "Solid" = everything but what glows, one union, colours per face; "Glow" = what glows (Neon), only when there is any.
-- A part's attribute Off (a CFrame) is its place seen from the piece's origin: Controllers.CastleCubes.Decor puts a copy at
-- pieceCF * Off.
-- Same way as MonsterKitBake and CastleCubes.Bake: GeometryService:UnionAsync, UsePartColor off, the pieces it merges destroyed.
--
-- It works for SECONDS at most and then says how many looks are left: run it again until it says "all baked". Looks that are
-- there and haven't changed are skipped (attribute Sum), looks no piece has any more are removed. Nothing else is left behind.
-- Start over: delete ReplicatedStorage.CastleFurniture. All looks together are many (about 1,600): try MOST = 100 first and see
-- how long it takes and how much bigger the place gets. Looks that STYLES, RANKS or MOST leave out stay as they are.
local SECONDS = 60 -- a run (the MCP gives up on a long one)
local STYLES = nil -- nil = all, or { Timber = true, Stone = true }
local RANKS = nil -- nil = all, or { [1] = true, [2] = true } (1 = Common to Rare, 2 = Epic to Mythic, 3 = Divine to Infinite)
local MOST = nil -- nil = all, or a number: no more than this many looks in the folder

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GeometryService = game:GetService("GeometryService")

local shared = ReplicatedStorage.Shared:Clone() -- a fresh copy: require keeps what it loaded first
local CF = require(shared.Util.CastleFurniture)
local Data = require(shared.Data.CastleFurniture)

local home = ReplicatedStorage:FindFirstChild(Data.Folder)
if not home then
	home = Instance.new("Folder")
	home.Name = Data.Folder
	home.Parent = ReplicatedStorage
end

local function sum(boxes) -- changes when any box or colour does
	local h = 7
	for _, b in ipairs(boxes) do
		for i = 1, 6 do h = (h * 131 + math.floor(b[i] * 1000 + 0.5) % 100003) % 2147483647 end
		local c = b[7]
		h = (h * 131 + math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)) % 2147483647
		h = (h * 131 + (b[8] and 1 or 0)) % 2147483647
	end
	return h
end

local function box(b, less)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = b[8] and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Color, p.Size, p.CFrame = b[7], Vector3.new(b[4] - less, b[5] - less, b[6] - less), CFrame.new(b[1], b[2], b[3])
	return p
end

local function merge(boxes, name) -- -> part or nil, why
	local why
	for _, less in ipairs({ 0, 0.004 }) do -- (cubes that only share an edge can upset it: then once more, a hair smaller)
		local first, rest = nil, {}
		for i, b in ipairs(boxes) do
			local p = box(b, i % 2 == 0 and less or 0)
			if first then rest[#rest + 1] = p else first = p end
		end
		local made = first
		if #rest > 0 then
			local ok, res = pcall(function()
				return GeometryService:UnionAsync(first, rest, {
					CollisionFidelity = Enum.CollisionFidelity.Box,
					RenderFidelity = Enum.RenderFidelity.Precise,
					SplitApart = false,
				})
			end)
			made = ok and type(res) == "table" and res[1] or nil
			why = not made and tostring(res) or nil
			first:Destroy()
			for _, p in ipairs(rest) do p:Destroy() end
			if made then made.UsePartColor = false end
		end
		if made then
			made.Name = name
			made.Anchored, made.CanCollide, made.CanTouch, made.CanQuery = true, false, false, false
			made.CastShadow = name == "Solid"
			made.Material = name == "Glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic
			return made
		end
	end
	return nil, why
end

local began = os.clock()
local wanted, exists, todo = {}, {}, {}
local kept, made, parts, removed, failed = 0, 0, 0, 0, {}
local triangles, most, mostLook, counted = 0, 0, "", 0
for _, l in ipairs(CF.Looks()) do
	exists[l.Look] = true
	if (not MOST or kept + #todo < MOST) and (not STYLES or STYLES[l.Style]) and (not RANKS or RANKS[Data.RankOf[l.Tier]]) then
		local piece = CF.Piece(l.Id, l.Style, l.Tier)
		wanted[l.Look] = sum(piece.Boxes)
		local there = home:FindFirstChild(l.Look)
		if there and there:GetAttribute("Sum") == wanted[l.Look] then
			kept += 1
		else
			todo[#todo + 1] = { l.Look, piece }
		end
	end
end
for _, old in ipairs(home:GetChildren()) do
	if not exists[old.Name] then
		old:Destroy()
		removed += 1
	end
end

local left = #todo
for _, t in ipairs(todo) do
	if os.clock() - began > SECONDS then break end
	local look, piece = t[1], t[2]
	left -= 1
	local solid, glow = {}, {}
	for _, b in ipairs(piece.Boxes) do table.insert(b[8] and glow or solid, b) end
	local folder = Instance.new("Folder")
	folder.Name = look
	local why
	for _, set in ipairs({ { solid, "Solid" }, { glow, "Glow" } }) do
		if #set[1] > 0 and not why then
			local part, reason = merge(set[1], set[2])
			if part then
				part:SetAttribute("Off", part.CFrame)
				part.Parent = folder
			else
				why = reason or "no result"
			end
		end
	end
	if why then
		folder:Destroy()
		failed[#failed + 1] = look .. ": " .. why
	else
		folder:SetAttribute("Sum", wanted[look])
		local old = home:FindFirstChild(look)
		if old then old:Destroy() end
		folder.Parent = home
		made += 1
	end
	task.wait()
end

for _, folder in ipairs(home:GetChildren()) do
	local own = 0
	for _, p in ipairs(folder:GetChildren()) do
		parts += 1
		local ok, n = pcall(function() return p.TriangleCount end)
		own += ok and n or 12
	end
	triangles += own
	counted += 1
	if own > most then most, mostLook = own, folder.Name end
end
shared:Destroy()

print(("[Furniture] %d looks made, %d were there, %d removed, %d failed, %d left, in %.1f s"):format(made, kept, removed, #failed, left, os.clock() - began))
print(("[Furniture] ReplicatedStorage.%s: %d looks, %d parts, %d triangles, at most %d in one (%s)"):format(Data.Folder, counted, parts, triangles, most, mostLook))
for i = 1, math.min(10, #failed) do warn("[Furniture] failed: " .. failed[i]) end
print(left > 0 and "[Furniture] run it again" or #failed > 0 and "[Furniture] all tried, some failed (they are tried again next time)" or "[Furniture] all baked")
