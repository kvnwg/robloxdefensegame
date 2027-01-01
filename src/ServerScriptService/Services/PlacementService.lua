-- PlacementService: places, tracks, damages and removes the turrets and structures players
-- put down. The server re-checks everything with PlacementRules (shared with the client
-- preview). No per-type limit (D4 retired 2026-12-13): any mix of turrets up to the placement cap.
-- Placement.Limits caps placed turrets/structures by rebirths (LuckService:PlaceLimits).
-- Placed items leave the inventory and come back when picked up; destroyed items are gone for good.
-- EquipBestRequest: swap weaker placed turrets for better bag ones and fill free turret slots.
-- Also tells EnemyService which structures enemies should attack (blocking or attracting).
-- Sell (SellPlacedRequest): the owner sells a placed thing for its sell value (x PlacedSellFrac x
-- SellValueMult augments). The turrets mounted on a structure that is sold or picked up fall the way they do when it
-- is destroyed (RemoveAndDrop / DropTurret, whoever owns them; user request 2026-12-19: "i just sold an item with
-- turrets on top and the turrets just disappeared. as mentioned beofer they need ot just fall down"). Until then
-- they went back to the bag (or were sold with it when the bag was full), so on the map they just vanished.
-- Model attributes for the client info card: Kills (TurretService counts them), SellValue (base).
-- Falling stacks (user request 2026-12-15, GameConfig.Placement.Fall): a stacked piece stands on everything under its
-- footprint whose top meets its floor; once the last of those is gone (destroyed, sold, picked up, moved) it drops onto
-- the highest thing below it or the ground, takes fall damage, and players where it lands are moved out of the way.
-- The fallen piece is rebuilt at the landing spot with model attributes FallDrop (studs) and FallAt (server time) so
-- clients animate the drop (PlaceAssemblyController).
-- Fortress stacking (user request 2026-12-16, "i cant place large fortresses ontop of eacother. but i should be able
-- to"): a fortress carries stacked pieces (fortresses too) on its deck, the roof height of its plain rooms
-- (Util.FortressDeck). It holds a piece up while a standing room is under it; its towers and keep under a piece are cut
-- down to the deck and grow back when the piece goes (DECKS below).
-- Free mounts (user request 2026-12-31, "let turrets stick to sides of walls"; GameConfig.Placement.Mounts,
-- PlacementRules.MountPlacement): a mounted turret sits in a slot (o.Slot) or anywhere on a side or the top of its host
-- (o.Mount = { Face, U, V } in the host's own space). Both live with the host the same way: SEATS below. A request
-- carries { HostId, Slot } or { HostId, Mount }, and a turret's model tells clients its mount (MountFace, MountU, MountV).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Util = RS.Shared:WaitForChild("Util")
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemModels = require(Util:WaitForChild("ItemModels"))
local ItemStats = require(Util:WaitForChild("ItemStats"))
local TurretPower = require(Util:WaitForChild("TurretPower"))
local PlacementRules = require(Util:WaitForChild("PlacementRules"))
local SpecialRooms = require(Util:WaitForChild("RoomRules"))
local FortressDeck = require(Util:WaitForChild("FortressDeck"))
local TurretSight = require(Util:WaitForChild("TurretSight"))

local EnemyService = require(script.Parent.EnemyService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local AugmentService = require(script.Parent.AugmentService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")
local P = GameConfig.Placement

local PlacementService = {}
-- Plain callback lists (BindableEvents would copy the obj tables, which are cyclic).
local addedListeners, removedListeners = {}, {}
function PlacementService:OnAdded(fn) table.insert(addedListeners, fn) end
function PlacementService:OnRemoved(fn) table.insert(removedListeners, fn) end
local function emit(list, obj)
	for _, fn in ipairs(list) do task.spawn(fn, obj) end
end

local placed = {} -- [id] = obj
local folder

-- Sight (D38, Util.TurretSight): turrets need a clear line. sightVer goes up whenever a structure's sight boxes can
-- change (placed, removed, a fortress room falling or cut down to the deck or growing back); TurretService builds a
-- turret's view again when it does (PlacementService:SightPieces / SightSkip below).
local sightVer = 0
local function sightChanged() sightVer += 1 end

local function notify(player, text, kind)
	if player and player.Parent then Remotes.Notify:FireClient(player, text, kind or "info") end
end

-- what happens to stacks, printed in Studio playtests only (for the checks in docs/design-review/fortress-stacking/)
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local function log(...)
	if IS_STUDIO then print("[Stacking]", ...) end
end

local function runActive()
	local st = RunState:GetAttribute("State")
	return st == "Intermission" or st == "Wave"
end

function PlacementService:GetAll() return placed end
function PlacementService:Get(id) return placed[id] end

function PlacementService:CountFor(player)
	local n = 0
	for _, o in pairs(placed) do if o.Owner == player then n += 1 end end
	return n
end

-- placed turrets / structures of one player (Placement.Limits)
-- turrets, structures
function PlacementService:CountKinds(player)
	local t, s = 0, 0
	for _, o in pairs(placed) do
		if o.Owner == player then
			if o.Category == "Turret" then t += 1
			elseif o.Category == "Structure" then s += 1 end
		end
	end
	if self.CastleRooms then s += self.CastleRooms(player) end -- (a castle's special rooms take one each: CastleService)
	return t, s
end

-- player attributes for the HUD: TurretsPlaced/TurretLimit, StructuresPlaced/StructureLimit
function PlacementService:SyncLimits(player)
	if not player or not player.Parent then return end
	local maxT, maxS = require(script.Parent.LuckService):PlaceLimits(player)
	local t, s = self:CountKinds(player)
	player:SetAttribute("TurretLimit", maxT)
	player:SetAttribute("StructureLimit", maxS)
	player:SetAttribute("TurretsPlaced", t)
	player:SetAttribute("StructuresPlaced", s)
end

-- item.Solids (axe arches, lightning fences): one footing under each solid part instead of a slab under it all
local function addFoundation(model, result, item)
	if result.FoundationHeight <= 0.2 then return end
	local h = result.Top - result.MinGround + 1
	for _, b in ipairs((item and item.Solids) or { { X = 0, Z = 0, W = result.Size.X, D = result.Size.Z } }) do
		local f = Instance.new("Part")
		f.Name = "Foundation"
		f.Anchored = true
		f.Material = P.FoundationMaterial
		f.Color = P.FoundationColor
		f.Size = Vector3.new(b.W, h, b.D)
		f.CFrame = result.CFrame * CFrame.new(b.X, -result.Size.Y / 2 - h / 2, b.Z)
		f.TopSurface = Enum.SurfaceType.Smooth
		f.Parent = model
	end
end

-- Seamless connections: decoration parts of a ground structure that end up inside a connected
-- neighbour's footprint (wall-slot ledges and braces, ladder steps, tier crystals) are hidden, and
-- shown again when that neighbour goes. Hitboxes, foundations and mounted turrets are untouched.
local SEAM_PAD = 0.2
local ON_TOP_DEPTH = 0.8 -- how far under a turret on a wall top its battlements are looked for (a wall's are lower than its hitbox)
local placeOrder = 0
local function connectable(obj)
	return obj and not obj.Host and obj.Category == "Structure" and P.Connect.Kinds[obj.Kind] == true and obj.Model.Parent ~= nil
end

local function insideBox(pos: Vector3, cf: CFrame, size: Vector3): boolean
	local l = cf:PointToObjectSpace(pos)
	return math.abs(l.X) < size.X / 2 + SEAM_PAD and math.abs(l.Z) < size.Z / 2 + SEAM_PAD
		and math.abs(l.Y) < size.Y / 2 + SEAM_PAD
end

-- inside o's solid shape: its footprint box, or for a fortress one of its standing rooms at its height now (a room
-- under a stacked piece is only as tall as the deck, and the space over a fallen room is open)
local function insideObj(pos: Vector3, o): boolean
	if not insideBox(pos, o.CFrame, o.Size) then return false end
	if not o.Cells then return true end
	local l = o.CFrame:PointToObjectSpace(pos)
	local y0, deck = -o.Size.Y / 2, o.Item.Fortress.Deck or o.Size.Y
	for _, c in ipairs(o.Cells) do
		if not c.Dead and math.abs(l.X - c.X) < c.Half + SEAM_PAD and math.abs(l.Z - c.Z) < c.Half + SEAM_PAD
			and l.Y < y0 + (c.Deck and deck or c.H) + SEAM_PAD then
			return true
		end
	end
	return false
end

local function setSeamHidden(part: BasePart, hidden: boolean)
	local was = part:GetAttribute("SeamT")
	if hidden and was == nil then
		part:SetAttribute("SeamT", part.Transparency)
		part:SetAttribute("SeamC", part.CanCollide)
		part.Transparency, part.CanCollide = 1, false
		for _, d in ipairs(part:GetDescendants()) do
			if (d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Decal") or d:IsA("Texture")) then
				d:SetAttribute("SeamE", true)
				if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 else d.Enabled = false end
			end
		end
	elseif not hidden and was ~= nil then
		part.Transparency, part.CanCollide = was, part:GetAttribute("SeamC") ~= false
		part:SetAttribute("SeamT", nil)
		part:SetAttribute("SeamC", nil)
		for _, d in ipairs(part:GetDescendants()) do
			if d:GetAttribute("SeamE") then
				d:SetAttribute("SeamE", nil)
				if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 0 else d.Enabled = true end
			end
		end
	end
end

-- Upright post (corner/end post): tall and thin.
local function isPost(part: BasePart): boolean
	local sz = part.Size
	return sz.Y >= 2 and sz.Y >= 2 * math.max(sz.X, sz.Z) and part.CFrame.UpVector.Y > 0.9
end

local function postNear(other, part: BasePart): boolean
	local r1 = math.max(part.Size.X, part.Size.Z) / 2
	for _, q in ipairs(other.Model:GetDescendants()) do
		if q:IsA("BasePart") and q:GetAttribute("SeamT") == nil and q ~= other.Model.PrimaryPart and isPost(q) then
			local d = Vector2.new(q.Position.X - part.Position.X, q.Position.Z - part.Position.Z).Magnitude
			-- (side by side, at the same height: a piece stacked on another keeps its own posts)
			local over = math.min(q.Position.Y + q.Size.Y / 2, part.Position.Y + part.Size.Y / 2)
				- math.max(q.Position.Y - q.Size.Y / 2, part.Position.Y - part.Size.Y / 2)
			if d < r1 + math.max(q.Size.X, q.Size.Z) / 2 + 0.6 and over > 0.5 * math.min(q.Size.Y, part.Size.Y) then return true end
		end
	end
	return false
end

local refreshPassages -- defined below (passages between rooms)

local function refreshSeams(obj)
	if obj.Castle or not connectable(obj) then return end
	local hb = obj.Model.PrimaryPart
	if not hb then return end
	local reach = Vector2.new(obj.Size.X, obj.Size.Z).Magnitude / 2 + 4
	local near = {}
	for _, o in pairs(placed) do
		if o ~= obj and connectable(o) then
			local r = reach + Vector2.new(o.Size.X, o.Size.Z).Magnitude / 2
			if Vector2.new(o.CFrame.X - obj.CFrame.X, o.CFrame.Z - obj.CFrame.Z).Magnitude <= r then
				table.insert(near, o)
			end
		end
	end
	-- turrets standing on its top (free mounts): the battlements, spikes and crystals under them give way
	local onTop = {}
	for _, ch in pairs(obj.Children) do
		if ch.Mount and ch.Mount.Face == "Top" and not ch.Dead then
			table.insert(onTop, { CFrame = ch.CFrame * CFrame.new(0, -ON_TOP_DEPTH / 2, 0), Size = ch.Size + Vector3.new(0, ON_TOP_DEPTH, 0) })
		end
	end
	local passages = obj.Model:FindFirstChild("Passages")
	for _, part in ipairs(obj.Model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= hb and part.Name ~= "Foundation" and part:GetAttribute("PassT") == nil
			and not (passages and part:IsDescendantOf(passages)) then
			local hide = false
			for _, o in ipairs(near) do
				if insideObj(part.Position, o) then hide = true break end
			end
			-- a joint shows one post: the later piece drops a post that doubles its neighbour's
			if not hide and isPost(part) then
				for _, o in ipairs(near) do
					if (o.Order or 0) < (obj.Order or 0) and postNear(o, part) then hide = true break end
				end
			end
			-- (only what is not solid: a hidden part stops colliding)
			if not hide and #onTop > 0 and not part.CanCollide and part:GetAttribute("SeamC") ~= true then
				for _, b in ipairs(onTop) do
					if insideBox(part.Position, b.CFrame, b.Size) then hide = true break end
				end
			end
			setSeamHidden(part, hide)
		end
	end
	refreshPassages(obj)
end

---------------------------------------------------------------- passages between rooms
-- Rooms that touch get a way through (user request 2026-12-14: "when structures are built on each other, create ways
-- or doorways so that each room can get to the other room"):
--  * side by side on the same floor: a doorway is cut through both shared walls (or, when one room's front door is on
--    the shared side, the other room's wall is opened in line with that door);
--  * a room stacked on a room: a hatch through the lower roof and the upper floor, and a ladder (an invisible
--    TrussPart to climb, wooden rails and rungs to see).
-- The original wall / roof / floor part is hidden (attributes PassT / PassC) and rebuilt with gaps from clones in the
-- room model's "Passages" folder; it all comes back when the neighbour goes. Tunables: GameConfig.Placement.Passages.
local PASS = P.Passages or {}

local function isRoom(o)
	return connectable(o) and o.Kind == "Room" and not o.Item.Fortress -- fortresses have their own inner doors
end

-- world-space footprint rect { x0, x1, z0, z1 } (rooms turn in quarter turns) and bottom / top heights
local function rectOf(o)
	local cf, s = o.CFrame, o.Size
	local rx, lk = cf.RightVector, cf.LookVector
	local hx = math.abs(rx.X) * s.X / 2 + math.abs(lk.X) * s.Z / 2
	local hz = math.abs(rx.Z) * s.X / 2 + math.abs(lk.Z) * s.Z / 2
	return { cf.X - hx, cf.X + hx, cf.Z - hz, cf.Z + hz }, cf.Y - s.Y / 2
end

local function shrink(r, d) return { r[1] + d, r[2] - d, r[3] + d, r[4] - d } end
local function intersect(a, b) return { math.max(a[1], b[1]), math.min(a[2], b[2]), math.max(a[3], b[3]), math.min(a[4], b[4]) } end

-- which wall of room o faces the world direction dir: WallR (+X), WallL (-X), WallBack (+Z), Front (-Z, the door)
local function sideFacing(o, dir)
	local v = o.CFrame:VectorToObjectSpace(dir)
	if math.abs(v.X) > math.abs(v.Z) then return v.X > 0 and "WallR" or "WallL" end
	return v.Z > 0 and "WallBack" or "Front"
end

local function doorOf(o) -- world centre, width, height of a room's front door (ItemModels buildRoom)
	local X, Y = o.Size.X, o.Size.Y
	local w = X >= 24 and 6 or 4
	local h = math.min(X >= 24 and 8 or 6, Y - 1.2 - 1.5)
	return o.CFrame:PointToWorldSpace(Vector3.new(0, 0, -o.Size.Z / 2)), w, h
end

local function passFolder(o)
	local f = o.Model:FindFirstChild("Passages")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Passages"
		f.Parent = o.Model
	end
	return f
end

local function hidePart(part, hidden)
	if hidden and part:GetAttribute("PassT") == nil then
		part:SetAttribute("PassT", part.Transparency)
		part:SetAttribute("PassC", part.CanCollide)
		part.Transparency, part.CanCollide = 1, false
	elseif not hidden and part:GetAttribute("PassT") ~= nil then
		part.Transparency, part.CanCollide = part:GetAttribute("PassT"), part:GetAttribute("PassC") ~= false
		part:SetAttribute("PassT", nil)
		part:SetAttribute("PassC", nil)
	end
end

local function piece(src, name, size, cf, parent)
	local p = src:Clone()
	for k in pairs(p:GetAttributes()) do p:SetAttribute(k, nil) end
	p:ClearAllChildren()
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = src:GetAttribute("PassT") or src.Transparency
	p.CanCollide = src:GetAttribute("PassC") ~= false
	p.Parent = parent
	return p
end

-- Replaces box part src by pieces that leave out the given local XZ rects (holes in a roof / floor). Returns parts.
local function boxWithHoles(src, holes, parent)
	local hx, hz = src.Size.X / 2, src.Size.Z / 2
	local xs, zs = { -hx, hx }, { -hz, hz }
	for _, h in ipairs(holes) do
		table.insert(xs, math.clamp(h[1], -hx, hx)) table.insert(xs, math.clamp(h[2], -hx, hx))
		table.insert(zs, math.clamp(h[3], -hz, hz)) table.insert(zs, math.clamp(h[4], -hz, hz))
	end
	table.sort(xs) table.sort(zs)
	local function inHole(x, z)
		for _, h in ipairs(holes) do
			if x > h[1] and x < h[2] and z > h[3] and z < h[4] then return true end
		end
		return false
	end
	local out = {}
	for j = 1, #zs - 1 do
		local z0, z1 = zs[j], zs[j + 1]
		if z1 - z0 > 0.02 then
			local runStart = nil
			for i = 1, #xs do
				local solid = i < #xs and xs[i + 1] - xs[i] > 0.02 and not inHole((xs[i] + xs[i + 1]) / 2, (z0 + z1) / 2)
				if solid and not runStart then runStart = xs[i] end
				local skip = i < #xs and xs[i + 1] - xs[i] <= 0.02
				if runStart and not solid and not skip then
					local x0, x1 = runStart, xs[i]
					table.insert(out, piece(src, src.Name .. "Cut", Vector3.new(x1 - x0, src.Size.Y, z1 - z0),
						src.CFrame * CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2), parent))
					runStart = nil
				end
			end
		end
	end
	return out
end

-- Replaces wall part src by pieces with doorway gaps; gaps = { { u (along the long axis, local), w, h } }.
local function wallWithGaps(src, gaps, parent)
	local alongX = src.Size.X >= src.Size.Z
	local L = alongX and src.Size.X or src.Size.Z
	local H = src.Size.Y
	local function at(u, y)
		return src.CFrame * (alongX and CFrame.new(u, y, 0) or CFrame.new(0, y, u))
	end
	local function sz(len, h)
		return alongX and Vector3.new(len, h, src.Size.Z) or Vector3.new(src.Size.X, h, len)
	end
	table.sort(gaps, function(a, b) return a[1] < b[1] end)
	local out, cursor = {}, -L / 2
	for _, g in ipairs(gaps) do
		local a = math.clamp(g[1] - g[2] / 2, -L / 2 + 0.4, L / 2 - 0.4)
		local b = math.clamp(g[1] + g[2] / 2, -L / 2 + 0.4, L / 2 - 0.4)
		if b - a > 1 and a >= cursor then
			if a - cursor > 0.02 then table.insert(out, piece(src, src.Name .. "Cut", sz(a - cursor, H), at((cursor + a) / 2, 0), parent)) end
			local h = math.min(g[3], H - 0.6)
			table.insert(out, piece(src, src.Name .. "Lintel", sz(b - a, H - h), at((a + b) / 2, -H / 2 + h + (H - h) / 2), parent))
			cursor = b
		end
	end
	if L / 2 - cursor > 0.02 then table.insert(out, piece(src, src.Name .. "Cut", sz(L / 2 - cursor, H), at((cursor + L / 2) / 2, 0), parent)) end
	return out
end

-- hatch between a lower room lo and a room up stacked on it: world rect { x0, x1, z0, z1 } and the lower room's back
-- direction (the ladder leans on that side), or nil if they don't overlap enough
local function hatchFor(lo, up)
	local inset = 0.3 + 1 + 0.2 -- wall inset + wall thickness + margin (buildRoom)
	local q = intersect(shrink((rectOf(lo)), inset), shrink((rectOf(up)), inset))
	local S = PASS.Hatch or 4
	if q[2] - q[1] < S or q[4] - q[3] < S then return nil end
	local back = -lo.CFrame.LookVector -- local +Z
	local cx, cz = (q[1] + q[2]) / 2, (q[3] + q[4]) / 2
	local r
	if math.abs(back.X) > math.abs(back.Z) then
		r = back.X > 0 and { q[2] - S, q[2], cz - S / 2, cz + S / 2 } or { q[1], q[1] + S, cz - S / 2, cz + S / 2 }
		back = Vector3.new(back.X > 0 and 1 or -1, 0, 0)
	else
		r = back.Z > 0 and { cx - S / 2, cx + S / 2, q[4] - S, q[4] } or { cx - S / 2, cx + S / 2, q[3], q[3] + S }
		back = Vector3.new(0, 0, back.Z > 0 and 1 or -1)
	end
	return r, back
end

-- world rect -> local XZ rect of a part
local function localRect(part, r)
	local a = part.CFrame:PointToObjectSpace(Vector3.new(r[1], part.Position.Y, r[3]))
	local b = part.CFrame:PointToObjectSpace(Vector3.new(r[2], part.Position.Y, r[4]))
	return { math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z) }
end

local function buildLadder(lo, up, r, back, parent)
	local bottom = lo.CFrame.Y - lo.Size.Y / 2 + 0.6
	local top = up.CFrame.Y - up.Size.Y / 2 + 0.6 + (PASS.LadderLift or 2.6)
	local h = math.ceil((top - bottom) / 2) * 2
	local cx, cz = (r[1] + r[2]) / 2, (r[3] + r[4]) / 2
	local pos = Vector3.new(cx, bottom + h / 2, cz) + back * ((PASS.Hatch or 4) / 2 - 1)
	local face = CFrame.lookAt(pos, pos - back) -- looks into the room
	local t = Instance.new("TrussPart")
	t.Name = "LadderTruss"
	t.Style = Enum.Style.NoSupports
	t.Size = Vector3.new(2, h, 2)
	t.CFrame = face
	t.Transparency = 1
	t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch = true, true, false, false
	t.Parent = parent
	local function deco(name, size, cf, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.Wood
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	local railH = top - 0.4 - bottom
	for _, s in ipairs({ -1, 1 }) do
		deco("LadderRail", Vector3.new(0.35, railH, 0.35), face * CFrame.new(s * 1.0, -h / 2 + railH / 2, 0.4), PASS.LadderColor or Color3.fromRGB(122, 84, 52))
	end
	local y = 0.9
	while y < railH - 0.3 do
		deco("LadderRung", Vector3.new(2.0, 0.22, 0.3), face * CFrame.new(0, -h / 2 + y, 0.4), PASS.RungColor or Color3.fromRGB(150, 108, 70))
		y += 1.05
	end
end

function refreshPassages(obj)
	if PASS.Enabled == false or not isRoom(obj) then return end
	obj.PassSig = obj.PassSig or {}
	obj.PassParts = obj.PassParts or {}
	local want = {} -- [key] = { sig = string, build = function(folder) -> parts }
	local rect, bottom = rectOf(obj)
	local touch, same = PASS.Touch or 0.6, PASS.SameFloor or 0.75
	local gapsByWall = {}
	local roofHoles, floorHoles, ladders = {}, {}, {}
	for _, o in pairs(placed) do
		if o ~= obj and isRoom(o) then
			local r2, b2 = rectOf(o)
			if math.abs(b2 - bottom) <= same and o.StackedOn ~= obj and obj.StackedOn ~= o then
				-- side by side: find the touching side
				local dir, axisZ, lo, hi
				if math.abs(rect[2] - r2[1]) <= touch then dir, axisZ = Vector3.xAxis, true
				elseif math.abs(rect[1] - r2[2]) <= touch then dir, axisZ = -Vector3.xAxis, true
				elseif math.abs(rect[4] - r2[3]) <= touch then dir, axisZ = Vector3.zAxis, false
				elseif math.abs(rect[3] - r2[4]) <= touch then dir, axisZ = -Vector3.zAxis, false end
				if dir then
					if axisZ then lo, hi = math.max(rect[3], r2[3]), math.min(rect[4], r2[4])
					else lo, hi = math.max(rect[1], r2[1]), math.min(rect[2], r2[2]) end
					if hi - lo >= (PASS.MinShared or 6) then
						local mine, theirs = sideFacing(obj, dir), sideFacing(o, -dir)
						local c, w, h = (lo + hi) / 2, PASS.Width or 4, math.min(PASS.Height or 6, obj.Size.Y - 2.7, o.Size.Y - 2.7)
						local ok = true
						if mine == "Front" or theirs == "Front" then
							local door, dw, dh = doorOf(mine == "Front" and obj or o)
							c, w, h = axisZ and door.Z or door.X, dw, dh
							ok = c - w / 2 >= lo + 0.3 and c + w / 2 <= hi - 0.3 and not (mine == "Front" and theirs == "Front")
						end
						if ok and mine ~= "Front" then
							gapsByWall[mine] = gapsByWall[mine] or {}
							table.insert(gapsByWall[mine], { c = c, axisZ = axisZ, w = w, h = h })
						end
					end
				end
			elseif o.StackedOn == obj then
				local r, back = hatchFor(obj, o)
				if r then
					table.insert(roofHoles, r)
					table.insert(ladders, { up = o, r = r, back = back })
				end
			elseif obj.StackedOn == o then
				local r = hatchFor(o, obj)
				if r then table.insert(floorHoles, r) end
			end
		end
	end
	local function round(v) return math.floor(v * 10 + 0.5) end
	for wallName, gaps in pairs(gapsByWall) do
		local src = obj.Model:FindFirstChild(wallName)
		if src and src:IsA("BasePart") then
			local local_ = {}
			local sig = {}
			for _, g in ipairs(gaps) do
				local wp = g.axisZ and Vector3.new(src.Position.X, src.Position.Y, g.c) or Vector3.new(g.c, src.Position.Y, src.Position.Z)
				local lp = src.CFrame:PointToObjectSpace(wp)
				local u = src.Size.X >= src.Size.Z and lp.X or lp.Z
				table.insert(local_, { u, g.w, g.h })
				table.insert(sig, round(u) .. ":" .. round(g.w) .. ":" .. round(g.h))
			end
			table.sort(sig)
			want[wallName] = { sig = table.concat(sig, ","), src = src, build = function(f) return wallWithGaps(src, local_, f) end }
		end
	end
	local function holesKey(name, holes)
		local src = obj.Model:FindFirstChild(name)
		if not src or not src:IsA("BasePart") or #holes == 0 then return end
		local loc, sig = {}, {}
		for _, r in ipairs(holes) do
			local lr = localRect(src, r)
			table.insert(loc, lr)
			table.insert(sig, round(lr[1]) .. ":" .. round(lr[2]) .. ":" .. round(lr[3]) .. ":" .. round(lr[4]))
		end
		table.sort(sig)
		want[name] = { sig = table.concat(sig, ","), src = src, build = function(f) return boxWithHoles(src, loc, f) end }
	end
	holesKey("Roof", roofHoles)
	holesKey("Floor", floorHoles)
	if #ladders > 0 then
		local sig = {}
		for _, l in ipairs(ladders) do table.insert(sig, l.up.Id .. "@" .. round(l.r[1]) .. ":" .. round(l.r[3])) end
		table.sort(sig)
		want.Ladder = { sig = table.concat(sig, ","), build = function(f)
			for _, l in ipairs(ladders) do buildLadder(obj, l.up, l.r, l.back, f) end
			return {}
		end }
	end
	-- apply: rebuild what changed, restore what is gone
	for key, old in pairs(obj.PassSig) do
		if not want[key] or want[key].sig ~= old then
			local f = obj.Model:FindFirstChild("Passages")
			local sub = f and f:FindFirstChild(key)
			if sub then sub:Destroy() end
			local src = obj.Model:FindFirstChild(key)
			if src and src:IsA("BasePart") then hidePart(src, false) end
			obj.PassSig[key] = nil
		end
	end
	for key, w in pairs(want) do
		if obj.PassSig[key] ~= w.sig then
			local sub = Instance.new("Folder")
			sub.Name = key
			sub.Parent = passFolder(obj)
			if w.src then hidePart(w.src, true) end
			w.build(sub)
			obj.PassSig[key] = w.sig
		end
	end
end

-- Refreshes obj and every connectable neighbour around it (or around a removed obj's spot).
local function refreshSeamsAround(obj)
	refreshSeams(obj)
	local reach = Vector2.new(obj.Size.X, obj.Size.Z).Magnitude / 2 + 4
	for _, o in pairs(placed) do
		if o ~= obj and connectable(o)
			and Vector2.new(o.CFrame.X - obj.CFrame.X, o.CFrame.Z - obj.CFrame.Z).Magnitude <= reach + Vector2.new(o.Size.X, o.Size.Z).Magnitude / 2 then
			refreshSeams(o)
		end
	end
end

local clearing = false -- ClearAll in progress: nothing falls
local isSurface, restsOn, supportsOf

---------------------------------------------------------------- FORTRESSES (GameConfig.Placement.Fortress)
-- A fortress (item.Fortress) is a grid of rooms. o.Cells = { { Index, X, Z, Half, H, Max, Health, Dead } } (object-space
-- centre, half width, height); o.Health is the sum of the standing rooms. An enemy damages the standing room nearest to
-- it; hazards without a position spread their damage over every standing room. A room at 0 collapses: the model's
-- "CellFell" attribute ("index|server time") tells clients to crumble it (FortressFxController), a moment later its parts
-- are put away (kept on the cell; the room stays down for the rest of the run) and rubble takes its place. Turrets on
-- that room drop onto the nearest standing room (DropTurret). The structure is destroyed when its last room falls.
-- Roof slots carry attribute Cell (their room); a fallen room's slots get Down = true and refuse turrets.
-- A room cut down to the deck under a stacked piece has c.Deck = true (DECKS below).
local FORT = P.Fortress or {}

-- the deck: the plain rooms' roof height above the floor, where stacked pieces stand (Util.FortressDeck)
local function deckOf(o) return o.Item.Fortress.Deck or o.Size.Y end
local function cellHeight(o, c) return c.Deck and deckOf(o) or c.H end
local function deckTop(o) return o.CFrame.Y - o.Size.Y / 2 + deckOf(o) end

-- fortresses whose rooms get checked at the start of the next frame (PlacementService:FlushDecks), after whatever
-- caused it has settled (pieces falling off it, the pieces that were on those)
local deckQueue, deckQueued = {}, false
local function queueDecks(o)
	if clearing or not o or not o.Cells or o.Dead then return end
	deckQueue[o] = true
	if not deckQueued then
		deckQueued = true
		task.delay(0, function() PlacementService:FlushDecks() end)
	end
end

-- per-room health fractions (0 = fallen), kept in bag entries and checkpoints
local function cellFracs(o)
	if not o.Cells then return nil end
	local t = {}
	for i, c in ipairs(o.Cells) do
		t[i] = c.Dead and 0 or math.floor(math.clamp(c.Health / c.Max, 0, 1) * 1000 + 0.5) / 1000
	end
	return t
end

-- a turret that keeps what it has become in the bag too (Act.Keep: the dragon out of its egg)
local function keptAct(o)
	return o.Item.Act and o.Item.Act.Keep and o.Entry.Act or nil
end

local function sumCells(o)
	local s = 0
	for _, c in ipairs(o.Cells) do
		if not c.Dead then s += math.max(c.Health, 0) end
	end
	o.Health = s
	if o.Model then o.Model:SetAttribute("Health", s) end
end

-- the standing room nearest to the object-space point lp, and its closest point (object space, y 0)
local function nearestCell(o, lp)
	local best, bp, bc
	for _, c in ipairs(o.Cells) do
		if not c.Dead then
			local p = Vector3.new(math.clamp(lp.X, c.X - c.Half, c.X + c.Half), 0, math.clamp(lp.Z, c.Z - c.Half, c.Z + c.Half))
			local d = (p.X - lp.X) ^ 2 + (p.Z - lp.Z) ^ 2
			if not best or d < best then best, bp, bc = d, p, c end
		end
	end
	return bc, bp
end

-- the lowest roof of the standing rooms (where a turret that drops off a fallen room can land)
local function cellsTop(o)
	local t
	for _, c in ipairs(o.Cells) do
		if not c.Dead then
			local y = o.CFrame.Y - o.Size.Y / 2 + cellHeight(o, c)
			if not t or y < t then t = y end
		end
	end
	return t or (o.CFrame.Y + o.Size.Y / 2)
end

local function markCells(o)
	local down = {}
	for _, c in ipairs(o.Cells) do
		if c.Dead then table.insert(down, c.Index) end
	end
	o.Model:SetAttribute("CellsDown", table.concat(down, ","))
	local hb = o.Model.PrimaryPart
	if hb then
		for _, a in ipairs(hb:GetChildren()) do
			local ci = a:IsA("Attachment") and a:GetAttribute("Cell")
			if ci and o.Cells[ci] then a:SetAttribute("Down", o.Cells[ci].Dead or nil) end
		end
	end
end

-- a fallen room's mound: its floor slab stays, broken blocks of its walls lie on it
local function buildRubble(o, c)
	local m = o.Model
	if m:FindFirstChild("Rubble_" .. c.Index) then return end
	local src = c.Stash or m:FindFirstChild("Cell_" .. c.Index)
	local wall = src and (src:FindFirstChild("WallBack") or src:FindFirstChildWhichIsA("BasePart"))
	local pillar = src and src:FindFirstChild("Pillar")
	local floor = src and src:FindFirstChild("Floor")
	local col = wall and wall.Color or Color3.fromRGB(150, 145, 140)
	local mat = wall and wall.Material or Enum.Material.SmoothPlastic
	local dark = pillar and pillar.Color or col:Lerp(Color3.new(0, 0, 0), 0.3)
	local R = FORT.Rubble or {}
	local f = Instance.new("Model")
	f.Name = "Rubble_" .. c.Index
	local w = c.Half * 2
	local y0 = -o.Size.Y / 2
	local base = o.CFrame * CFrame.new(c.X, y0, c.Z)
	if floor then
		local fl = floor:Clone()
		fl.CFrame = base * CFrame.new(0, 0.3, 0)
		fl.Size = Vector3.new(w - 0.2, 0.6, w - 0.2)
		fl.Parent = f
	end
	local rng = Random.new(c.Index * 7919 + #o.Id)
	for i = 1, R.Pieces or 7 do
		local p = Instance.new(i % 3 == 0 and "WedgePart" or "Part")
		local s = w * rng:NextNumber(0.16, 0.3)
		p.Size = Vector3.new(s, w * (R.Height or 0.18) * rng:NextNumber(0.45, 1), s * rng:NextNumber(0.6, 1.3))
		local lx, lz = rng:NextNumber(-0.3, 0.3) * w, rng:NextNumber(-0.3, 0.3) * w
		p.CFrame = base * CFrame.new(lx, 0.6 + p.Size.Y * 0.38, lz)
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.3, 0.3))
		p.Color = i % 4 == 0 and dark or col
		p.Material = mat
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = s > w * 0.22
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = f
	end
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CanTouch = false, false, false end
	end
	f.Parent = m
end

-- put a fallen room's parts away (rubble in their place) or bring them back
local function setCellShown(o, c, shown)
	local m = o.Model
	if shown then
		if c.Stash then c.Stash.Parent = m c.Stash = nil end
		local r = m:FindFirstChild("Rubble_" .. c.Index)
		if r then r:Destroy() end
		queueDecks(o) -- (a room that rises again is cut down if something stands over it now, or grows back)
	else
		buildRubble(o, c)
		local f = m:FindFirstChild("Cell_" .. c.Index)
		if f then c.Stash = f f.Parent = nil end
	end
end

-- an item entry that rebuilds o as it is now (keeps its damage)
local function keepEntry(o)
	local e = table.clone(o.Entry)
	e.HealthFrac = (o.Health < o.MaxHealth) and math.clamp(o.Health / o.MaxHealth, 0.01, 1) or nil
	e.CellFracs = cellFracs(o)
	return e
end

-- room health from the entry (CellFracs, else HealthFrac for every room); fallen rooms come back as rubble
local function initCells(o, entry)
	local F = o.Item.Fortress
	local W = 0
	for _, c in ipairs(F.Cells) do W += c.Weight or 1 end
	local fr = type(entry.CellFracs) == "table" and #entry.CellFracs == #F.Cells and entry.CellFracs or nil
	local even = math.clamp(tonumber(entry.HealthFrac) or 1, 0.01, 1)
	o.Cells = {}
	local standing = 0
	for i, c in ipairs(F.Cells) do
		local max = o.MaxHealth * (c.Weight or 1) / W
		local f = fr and math.clamp(tonumber(fr[i]) or 1, 0, 1) or even
		o.Cells[i] = { Index = i, X = c.X, Z = c.Z, Half = F.Cell / 2, H = c.H, Max = max, Health = max * f, Dead = f <= 0 }
		if f > 0 then standing += 1 end
	end
	if standing == 0 then -- never a fortress of rubble
		for _, c in ipairs(o.Cells) do c.Dead, c.Health = false, c.Max * 0.01 end
	end
	for _, c in ipairs(o.Cells) do
		if c.Dead then c.Health = 0 setCellShown(o, c, false) end
	end
	markCells(o)
	sumCells(o)
end

---------------------------------------------------------------- FALLING STACKS (geometry)
local FALL = P.Fall or {}
local FALL_TOL = FALL.Tolerance or 0.35
local FALL_MIN_AREA = FALL.MinOverlapArea or 1

local function topOf(o) return o.CFrame.Y + o.Size.Y / 2 end
local function bottomOf(o) return o.CFrame.Y - o.Size.Y / 2 end

-- shared footprint of two placed things (square studs)
local function overlapArea(a, b)
	local r = intersect((rectOf(a)), (rectOf(b)))
	local w, d = r[2] - r[1], r[4] - r[3]
	if w <= 0.25 or d <= 0.25 then return 0 end
	return w * d
end

-- something a stacked piece can stand on: any placed thing on the map that isn't mounted in a slot
function isSurface(q)
	return q ~= nil and not q.Host and not q.Dead and placed[q.Id] == q and q.Model.Parent ~= nil
end

-- does o's footprint cover enough of a standing room of fortress q to stand on its deck?
local function onDeck(o, q)
	local r = FortressDeck.RectIn(q.CFrame, o.CFrame, o.Size)
	for _, c in ipairs(q.Cells) do
		if not c.Dead and FortressDeck.Overlap(r, c.X, c.Z, c.Half) >= FALL_MIN_AREA then return true end
	end
	return false
end

-- does o stand on q (o's floor at q's top, footprints overlapping)? On a fortress: o's floor at its deck, over at least
-- one of its standing rooms (room by room: once the last room under o falls, o falls)
function restsOn(o, q)
	if q.Cells then return math.abs(deckTop(q) - bottomOf(o)) <= FALL_TOL and onDeck(o, q) end
	return math.abs(topOf(q) - bottomOf(o)) <= FALL_TOL and overlapArea(o, q) >= FALL_MIN_AREA
end

-- everything still holding o up, best first: rooms (for the hatch and ladder), then the biggest shared footprint
function supportsOf(o)
	local list = {}
	for _, q in pairs(placed) do
		if q ~= o and isSurface(q) and restsOn(o, q) then table.insert(list, q) end
	end
	table.sort(list, function(a, b)
		local ra, rb = a.Kind == "Room" and 1 or 0, b.Kind == "Room" and 1 or 0
		if ra ~= rb then return ra > rb end
		return overlapArea(o, a) > overlapArea(o, b)
	end)
	return list
end

-- where o comes to rest if it drops straight down: the highest top of a placed thing under its footprint, else the
-- ground (sampled like PlacementRules.GroundPlacement). Returns landing height, the thing it lands on (nil = ground),
-- and the ground's highest and lowest points under it (for the foundation).
local function landingFor(o)
	local cf, s = o.CFrame, o.Size
	local rot = cf.Rotation
	local hx, hz = s.X / 2, s.Z / 2
	local gTop, gLow = -math.huge, math.huge
	for _, d in ipairs({ { 0, 0 }, { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz }, { 0, -hz }, { 0, hz }, { -hx, 0 }, { hx, 0 } }) do
		local w = rot * Vector3.new(d[1], 0, d[2])
		local gy = PlacementRules.GroundHeight(cf.X + w.X, cf.Z + w.Z)
		if gy then gTop, gLow = math.max(gTop, gy), math.min(gLow, gy) end
	end
	if gTop == -math.huge then gTop, gLow = 0, 0 end
	local bottom = bottomOf(o)
	local land, on = gTop, nil
	for _, q in pairs(placed) do
		if q ~= o and isSurface(q) then
			-- a fortress catches it on its deck where a standing room is under it (its towers there are cut down)
			local t = q.Cells and deckTop(q) or topOf(q)
			if t <= bottom + FALL_TOL and t > land + 0.05
				and (q.Cells and onDeck(o, q) or (not q.Cells and overlapArea(o, q) >= FALL_MIN_AREA)) then
				land, on = t, q
			end
		end
	end
	return land, on, gTop, gLow
end

---------------------------------------------------------------- DECKS (fortress stacking)
-- A fortress's standing rooms with something standing over them (any structure on the map whose floor is between the
-- deck and that room's roof, its footprint over the room) are built again cut down to the deck: a flat roof, nothing
-- on top (ItemModels.FortressCell). They grow back to full height once nothing stands over them. c.Deck marks a
-- cut-down room and the model attribute Decked lists them; each rebuilt room folder carries DeckAt (server time) and
-- DeckFrom (its old height) for the client effect (FortressFxController). A room's roof slot moves with its roof and
-- turrets on it are mounted again at the new height (Remount). o.Leaving: the old copy of a fortress that is falling
-- (it doesn't count).

-- the standing rooms of fortress o that something stands over: { [room index] = true }
local function wantedDecks(o)
	local want = {}
	local floor = bottomOf(o)
	local deck = floor + deckOf(o)
	local reach = Vector2.new(o.Size.X, o.Size.Z).Magnitude / 2
	for _, q in pairs(placed) do
		if q ~= o and not q.Leaving and isSurface(q) and q.Category == "Structure" then
			local b = bottomOf(q)
			if b >= deck - FALL_TOL and b < floor + o.Size.Y + FALL_TOL
				and Vector2.new(q.CFrame.X - o.CFrame.X, q.CFrame.Z - o.CFrame.Z).Magnitude <= reach + Vector2.new(q.Size.X, q.Size.Z).Magnitude / 2 then
				local r = FortressDeck.RectIn(o.CFrame, q.CFrame, q.Size)
				for _, c in ipairs(o.Cells) do
					if not c.Dead and b < floor + c.H + FALL_TOL and FortressDeck.Overlap(r, c.X, c.Z, c.Half) > 0 then
						want[c.Index] = true
					end
				end
			end
		end
	end
	return want
end

local function markDecks(o)
	local list = {}
	for _, c in ipairs(o.Cells) do
		if c.Deck then table.insert(list, c.Index) end
	end
	o.Model:SetAttribute("Decked", #list > 0 and table.concat(list, ",") or nil)
end

-- builds room c of fortress o again, cut down to the deck or at full height; quiet: no client effect (a new model)
local function rebuildCell(o, c, decked, quiet)
	local m = o.Model
	local hb = m.PrimaryPart
	if not hb then return end
	local from = cellHeight(o, c)
	local f, slotCF = ItemModels.FortressCell(o.Item, o.Entry.Mutation, c.Index, decked, hb.CFrame)
	if not f then return end
	c.Deck = decked or nil
	sightChanged()
	if not quiet then
		f:SetAttribute("DeckAt", workspace:GetServerTimeNow())
		f:SetAttribute("DeckFrom", from)
	end
	local old = m:FindFirstChild("Cell_" .. c.Index)
	if old then old:Destroy() end
	f.Parent = m
	for _, a in ipairs(hb:GetChildren()) do
		if a:IsA("Attachment") and a:GetAttribute("Cell") == c.Index then a.CFrame = slotCF end
	end
end

-- every fortress that obj (a structure placed, moved, fallen or gone) may stand over, and obj itself if it is one
local function queueDecksNear(obj)
	if clearing or obj.Host or obj.Category ~= "Structure" then return end
	if obj.Cells and not obj.Dead then queueDecks(obj) end
	local reach = Vector2.new(obj.Size.X, obj.Size.Z).Magnitude / 2
	for _, o in pairs(placed) do
		if o ~= obj and o.Cells and not o.Dead
			and Vector2.new(o.CFrame.X - obj.CFrame.X, o.CFrame.Z - obj.CFrame.Z).Magnitude <= reach + Vector2.new(o.Size.X, o.Size.Z).Magnitude / 2 then
			queueDecks(o)
		end
	end
end

-- floor height at (x, z) under fromY, ignoring characters and enemies
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
local function floorAt(x, z, fromY)
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ex, pl.Character) end
	end
	local en = workspace:FindFirstChild("Enemies")
	if en then table.insert(ex, en) end
	local dying = workspace:FindFirstChild("DyingEnemies")
	if dying then table.insert(ex, dying) end
	floorParams.FilterDescendantsInstances = ex
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -(fromY + 400), 0), floorParams)
	return hit and hit.Position.Y
end

-- "doesn't trap the player": anyone standing where a falling piece lands (not riding inside it) is moved just
-- outside its nearest free side, or onto its roof when every side is blocked
local function movePlayersOut(cf: CFrame, size: Vector3, skip)
	local pad, margin = FALL.PlayerPad or 0.8, FALL.PushMargin or 2.5
	local hx, hz = size.X / 2, size.Z / 2
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 and not skip[ch] then
			local l = cf:PointToObjectSpace(hrp.Position)
			if math.abs(l.X) < hx + pad and math.abs(l.Z) < hz + pad and l.Y > -size.Y / 2 - 3 and l.Y < size.Y / 2 + 0.5 then
				local zc, xc = math.clamp(l.Z, -hz, hz), math.clamp(l.X, -hx, hx)
				local sides = {
					{ hx - l.X, Vector3.new(hx + margin, 0, zc) }, { hx + l.X, Vector3.new(-hx - margin, 0, zc) },
					{ hz - l.Z, Vector3.new(xc, 0, hz + margin) }, { hz + l.Z, Vector3.new(xc, 0, -hz - margin) },
				}
				table.sort(sides, function(a, b) return a[1] < b[1] end)
				local lift = hum.HipHeight + hrp.Size.Y / 2 + 0.25
				local dest
				for _, sd in ipairs(sides) do
					local w = cf:PointToWorldSpace(sd[2])
					local fy = floorAt(w.X, w.Z, cf.Y + size.Y / 2 + 12)
					if fy and not PlacementRules.Overlaps(CFrame.new(w.X, fy + 2.7, w.Z), Vector3.new(2.6, 5, 2.6)) then
						dest = Vector3.new(w.X, fy + lift, w.Z)
						break
					end
				end
				dest = dest or Vector3.new(cf.X, cf.Y + size.Y / 2 + lift + 0.5, cf.Z)
				ch:PivotTo(CFrame.new(dest) * hrp.CFrame.Rotation)
			end
		end
	end
end

-- Turrets inside spiked rings (user request 2026-12-17, "i should be able to place turrets withjin spike rings";
-- PlacementRules.InRing): a ground turret in a ring's open middle is shielded by it. Monsters can't get into a ring
-- (a solid disc to them), and while the ring stands they never pick that turret as something to hit (provider Find);
-- when the ring goes, the turret stays where it is and is fair game again.
local function shielded(obj): boolean
	local r = obj.InRing
	return r ~= nil and not r.Dead and placed[r.Id] == r
end

local function markRings(obj)
	if obj.Host or obj.StackedOn then return end
	if obj.Category == "Turret" then
		for _, r in pairs(placed) do
			if r.Kind == "Spikes" and not r.Dead and r.Model.Parent and PlacementRules.InRing(r.Model, obj.CFrame, obj.Size) then
				obj.InRing = r
				return
			end
		end
	elseif obj.Kind == "Spikes" then
		for _, t in pairs(placed) do
			if t.Category == "Turret" and not t.Host and not t.Dead and t ~= obj and not shielded(t)
				and PlacementRules.InRing(obj.Model, t.CFrame, t.Size) then
				t.InRing = obj
			end
		end
	end
end

---------------------------------------------------------------- SEATS
-- Where a mounted turret sits: { Slot = "Slot_Roof_1" } or { Mount = { Face, U, V } } (a placed turret, a record of one or
-- a request all carry the two fields).

-- the seat's placement on hostModel. again: it sat there already (its host moved, fell, was rebuilt or loaded): a free
-- mount goes to the nearest place it still has there (a room cut down to the deck is lower) and asks for no new room
local function seatPlacement(item, hostModel, seat, ignore, again)
	if seat.Mount == nil then return PlacementRules.SlotPlacement(item, hostModel, seat.Slot, ignore) end
	local mount, why = seat.Mount, nil
	if again then
		mount, why = PlacementRules.MountRefit(item, hostModel, mount)
		if not mount then return nil, why end
	end
	return PlacementRules.MountPlacement(item, hostModel, mount, ignore, again)
end

-- the request that puts item where the placed turret o is (a swap, an upgrade): on a free mount as near as its size allows
local function specFor(o, item)
	if o.Host then
		return { HostId = o.Host.Id, Slot = o.Slot,
			Mount = o.Mount and (PlacementRules.MountRefit(item, o.Host.Model, o.Mount) or o.Mount) or nil }
	end
	local _, ry = o.CFrame:ToEulerAnglesYXZ()
	return { X = o.CFrame.X, Z = o.CFrame.Z, Rotation = math.deg(ry) }
end

-- the fortress room of o that ch is mounted on (its index), or nil
local function roomOf(o, ch)
	if not o.Cells then return nil end
	if ch.Mount then return PlacementRules.MountCell(o.Model, ch.Mount) end
	local hb = o.Model.PrimaryPart
	local a = ch.Slot and hb and hb:FindFirstChild(ch.Slot)
	return a and a:GetAttribute("Cell") or nil
end

-- a turret's record: what DropTurret, Fall, Move and Remount need to put it down again
local function recordOf(c)
	return { Entry = keepEntry(c), Item = c.Item, Kills = c.Kills, Owner = c.Owner, CFrame = c.CFrame, Size = c.Size,
		Slot = c.Slot, Mount = c.Mount }
end

-- the attribute on the host's model that says a turret is mounted there (slots: SlotPlacement; the tags: any "Used_")
local function usedKey(o)
	return "Used_" .. (o.Slot or "Mount_" .. string.gsub(o.Id, "%W", ""))
end

-- Creates the model and registers it (no checks; callers validate). result.Mount: a free mount on host (slot nil).
local function spawnPlaced(player, entry, item, result, host, slot, extra)
	local stats = ItemStats.Compute(item, entry.Mutation, entry.Trait)
	local model = ItemModels.Build(item, entry.Mutation)
	local startHp = (stats.Health or 1) * math.clamp(tonumber(entry.HealthFrac) or 1, 0.01, 1) -- picked-up items keep their damage
	model:PivotTo(result.CFrame)
	addFoundation(model, result, item)
	if host then -- what holds it on a wall, in the wall's own look (part of the turret's model: it goes where the turret goes)
		local bracket = PlacementRules.BracketFor(item, host.Model, result, slot)
		if bracket then bracket.Parent = model end
	end
	local id = HttpService:GenerateGUID(false)
	model.Name = item.Id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for k, v in pairs({
		PlacedId = id, Owner = player.UserId, ItemId = item.Id, Category = item.Category,
		Kind = item.Kind or "Turret", Health = startHp, MaxHealth = stats.Health or 1,
		Mutation = entry.Mutation or "", Trait = entry.Trait or "", Kills = 0,
		SellValue = math.floor((tonumber(entry.SellValue) or 0) * (GameConfig.Selling.PlacedSellFrac or 1)),
	}) do model:SetAttribute(k, v) end
	local mount = host and result.Mount or nil
	if mount then
		for k, v in pairs(mount) do model:SetAttribute("Mount" .. k, v) end
	end
	for k, v in pairs(extra or {}) do model:SetAttribute(k, v) end -- set before parenting, so clients see them at once

	local obj = {
		Id = id, Model = model, Item = item, Entry = entry, Owner = player, Stats = stats,
		Health = startHp, MaxHealth = stats.Health or 1,
		Category = item.Category, Kind = item.Kind or "Turret",
		CFrame = result.CFrame, Size = result.Size, Children = {},
		Host = host, Slot = slot, Mount = mount, Kills = 0, StackedOn = result.StackedOn,
	}
	if item.Fortress then
		model:SetAttribute("Fortress", true)
		initCells(obj, entry)
		-- a fortress that fell keeps the rooms cut down that carried pieces (they fall onto it right after)
		if type(result.Decks) == "table" and next(result.Decks) ~= nil then
			for idx in pairs(result.Decks) do
				local c = obj.Cells[idx]
				if c and not c.Dead then rebuildCell(obj, c, true, true) end
			end
			markDecks(obj)
		end
	end
	placeOrder += 1
	obj.Order = placeOrder -- seams: the later of two connected pieces gives up its doubled posts
	-- Mounted turrets never block enemies; everything else on the ground does.
	obj.Blocker = host == nil and result.StackedOn == nil -- stacked pieces sit up high
		and not item.WalkOver -- launch pads (Data.Gadgets): monsters walk over them and never attack them
	obj.Attract = (stats.AttractRadius or 0) > 0 and stats.AttractRadius or nil
	if host then
		host.Children[id] = obj
		host.Model:SetAttribute(usedKey(obj), true)
		if mount and mount.Face == "Top" then refreshSeams(host) end -- battlements under it give way
	end
	model.Parent = folder
	placed[id] = obj
	if obj.Category == "Structure" then sightChanged() end
	if not host then
		refreshSeamsAround(obj)
		queueDecksNear(obj) -- a fortress under it cuts its rooms down to the deck
		markRings(obj)
	end
	emit(addedListeners, obj)
	return obj
end

-- Returns ok, message. again (the server's own swaps only): something sat on that free mount a moment ago (seatPlacement).
function PlacementService:Place(player, uid, spec, again: boolean?)
	if not runActive() then return false, "No run in progress" end
	local st = RunPlayerService:Get(player)
	if not st or type(uid) ~= "string" or type(spec) ~= "table" then return false, "Bad request" end
	local entry
	for _, e in ipairs(st.Inventory) do if e.Uid == uid then entry = e break end end
	if not entry then return false, "Item not in your inventory" end
	local item = ItemCatalog.Get(entry.ItemId)
	if not item or (item.Category ~= "Turret" and item.Category ~= "Structure") then return false, "That item can't be placed" end
	if GameConfig.Castle.On and GameConfig.Castle.Replaces[item.Kind] then return false, "Build your castle from the STRUCTURES button" end
	if self:CountFor(player) >= P.MaxPlacedPerPlayer then return false, "You have placed too many things" end
	do
		local maxT, maxS = require(script.Parent.LuckService):PlaceLimits(player)
		local t, s = self:CountKinds(player)
		-- the next run slot (LuckService:WaveSlots), if this run has one left
		local L = GameConfig.Placement.Limits
		local more = "Rebirth for more"
		local step = tonumber(L.WaveStep) or 0
		local slots = require(script.Parent.LuckService):WaveSlots()
		if step > 0 and slots < (tonumber(L.WaveSlotsMax) or 3) then
			more = ("Clear wave %d or rebirth for more"):format((slots + 1) * step)
		end
		if item.Category == "Turret" and t >= maxT then
			return false, ("Turret limit reached (%d/%d). %s, or pick one up."):format(t, maxT, more)
		elseif item.Category == "Structure" and s >= maxS then
			return false, ("Structure limit reached (%d/%d). %s, or pick one up."):format(s, maxS, more)
		end
	end

	local result, reason, host
	if spec.HostId ~= nil then
		host = placed[spec.HostId]
		if not host then return false, "That spot is gone" end
		if host.Owner ~= player and not host.Castle then return false, "You can only mount on your own rooms" end
		result, reason = seatPlacement(item, host.Model, spec, nil, again)
	else
		local x, z, rot = tonumber(spec.X), tonumber(spec.Z), tonumber(spec.Rotation) or 0
		if not x or not z then return false, "Bad position" end
		-- universal connections: the server snaps the same way the build preview does
		local info
		x, z, rot, info = PlacementRules.Snap(item, x, z, rot % 360)
		result, reason = PlacementRules.GroundPlacement(item, x, z, rot % 360, nil, info and info.BaseY, info and info.Stack)
		if result and info then
			result.ConnectedTo = info.HostId
			if info.Stack then result.StackedOn = placed[info.HostId] end
		end
	end
	if not result then return false, reason end

	local removed = RunPlayerService:RemoveItems(player, { uid })
	if #removed == 0 then return false, "Item not in your inventory" end

	spawnPlaced(player, entry, item, result, host, host and not result.Mount and spec.Slot or nil)
	self:SyncLimits(player)
	-- quest progress (items picked up and placed again don't count twice)
	if not entry.WasPlaced then
		require(script.Parent.Stats).Add(player, item.Category == "Turret" and "TurretsPlaced" or "StructuresPlaced", 1)
	end
	return true, "Placed " .. item.Name
end

-- Removes a placed object (and anything mounted on it). returnToOwner puts items back in the inventory.
function PlacementService:Remove(obj, returnToOwner: boolean)
	if not placed[obj.Id] then return end
	for _, child in pairs(obj.Children) do self:Remove(child, returnToOwner) end
	-- pieces standing on it (found while it is still listed); each falls once nothing else holds it up
	local riders = {}
	if not obj.Host and not clearing then
		for _, o in pairs(placed) do
			if o ~= obj and o.StackedOn ~= nil and not o.Host and (o.StackedOn == obj or restsOn(o, obj)) then table.insert(riders, o) end
		end
	end
	placed[obj.Id] = nil
	if obj.Category == "Structure" then sightChanged() end
	if obj.Host then
		obj.Host.Children[obj.Id] = nil
		if obj.Host.Model.Parent then
			obj.Host.Model:SetAttribute(usedKey(obj), nil)
			if obj.Mount and obj.Mount.Face == "Top" and not clearing then refreshSeams(obj.Host) end
		end
	end
	obj.Dead = true
	if not obj.KeepModel then obj.Model:Destroy() end -- (KeepModel: a broken castle part comes back after the wave)
	if not obj.Host and obj.Category == "Structure" and not obj.Castle then refreshSeamsAround(obj) end
	if returnToOwner and obj.Owner and RunPlayerService:Get(obj.Owner) then
		local e = obj.Entry
		RunPlayerService:AddItem(obj.Owner, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, WasPlaced = true,
			HealthFrac = (obj.Health < obj.MaxHealth) and math.clamp(obj.Health / obj.MaxHealth, 0.01, 1) or nil, CellFracs = cellFracs(obj),
			RunStatId = e.RunStatId, Act = keptAct(obj) }) -- placed again later, it keeps its Run Stats damage (RunStatsService)
	end
	emit(removedListeners, obj)
	if obj.Owner then task.defer(function() self:SyncLimits(obj.Owner) end) end
	-- deferred: callers (tides, a leaving player, selling) loop over the placed list, and a fall adds a new entry
	if #riders > 0 then
		task.defer(function()
			for _, o in ipairs(riders) do self:Settle(o) end
		end)
	end
	if not obj.Host then queueDecksNear(obj) end -- the rooms it stood over grow back
end

---------------------------------------------------------------- CASTLE PARTS (GameConfig.Castle.On, Services.CastleService)
-- A castle part is a placed thing like the others, but the run's and not a player's (Owner = nil: no cap, bag, sale or
-- checkpoint of its own here), with obj.Castle = its id and obj.Hit(obj, amount, src) in place of Damage. CastleService
-- makes the model and the object, and keeps CFrame, Health, Blocker and Standing up to date; everything else (turrets on
-- it, monsters at it, sight, shelter, hazards) goes the way of every structure. With the switch off there are none.
function PlacementService:Adopt(obj)
	placeOrder += 1
	obj.Order = placeOrder
	placed[obj.Id] = obj
	sightChanged()
	emit(addedListeners, obj)
end
function PlacementService:SightChanged() sightChanged() end
function PlacementService:MovePlayersOut(cf: CFrame, size: Vector3, skip) movePlayersOut(cf, size, skip or {}) end
-- a turret on the ground where a castle part is built up again: onto what stands there now (its top is at height y),
-- else beside it, else into the bag, unhurt (over: it is moved to that spot first)
function PlacementService:PutOn(ch, y: number, over: Vector3?)
	local d = recordOf(ch)
	ch.Model:SetAttribute("Replaced", true)
	self:Remove(ch, false)
	local from = d.CFrame.Position
	d.CFrame += Vector3.new(over and over.X - from.X or 0, y - (from.Y - d.Size.Y / 2), over and over.Z - from.Z or 0)
	d.Gentle = true
	return self:DropTurret(d)
end
-- a turret taken off a part (a record of TakeOff) on free mount d.Mount of another host: nil when it doesn't fit there
function PlacementService:Hang(d, host)
	local r = d.Mount and not host.Dead and seatPlacement(d.Item, host.Model, d, nil, true)
	if not r then return nil end
	local c = spawnPlaced(d.Owner, d.Entry, d.Item, r, host, nil)
	c.Kills = d.Kills or 0
	c.Model:SetAttribute("Kills", c.Kills)
	self:SyncLimits(d.Owner)
	return c
end
-- a standing turret back onto a free mount (undo): it stays where it is when it doesn't fit there any more
function PlacementService:HangBack(ch, host, mount)
	local d = recordOf(ch)
	d.Mount, d.Slot = mount, nil
	if not seatPlacement(d.Item, host.Model, d, { ch.Model }, true) then return nil end
	ch.Model:SetAttribute("Replaced", true)
	self:Remove(ch, false)
	return self:Hang(d, host)
end
PlacementService.CastleHost = function(_id) return nil end -- CastleService: the placed thing of castle part id (checkpoints)

---------------------------------------------------------------- FALLING STACKS
-- o lost what held it up: it drops straight down onto the highest thing below it (or the ground). It is rebuilt
-- there with its mounted turrets (FallDrop / FallAt for the client animation), takes fall damage, and whatever
-- stood only on it falls after it (Remove settles them).
function PlacementService:Fall(o)
	if not isSurface(o) then return end
	local land, on, _, gLow = landingFor(o)
	local h = bottomOf(o) - land
	if h <= (FALL.MinDrop or 0.5) then
		o.StackedOn = on -- already resting there (nil: on the ground, it blocks enemies again)
		o.Blocker = on == nil
		return
	end
	local oldCF, size = o.CFrame, o.Size
	local newCF = oldCF - Vector3.new(0, h, 0)
	-- a fortress keeps its cut-down rooms: what stood on them falls onto it right after
	local decks
	if o.Cells then
		decks = {}
		for _, c in ipairs(o.Cells) do
			if c.Deck and not c.Dead then decks[c.Index] = true end
		end
	end
	local result = {
		CFrame = newCF, Size = size, StackedOn = on, Top = land, MinGround = math.min(gLow, land),
		FoundationHeight = on == nil and math.max(0, land - gLow) or 0, Decks = decks,
	}
	o.Leaving = true -- (its old copy doesn't cut down the rooms of anything any more)
	log(("%s fell %.1f studs onto %s"):format(o.Item.Id, h, on and on.Item.Id or "the ground"))
	-- players inside the falling piece drop with it under gravity; anyone where it lands is moved out
	local riding = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local l = oldCF:PointToObjectSpace(hrp.Position)
			if math.abs(l.X) < size.X / 2 and math.abs(l.Z) < size.Z / 2 and math.abs(l.Y) <= size.Y / 2 + 0.5 then
				riding[pl.Character] = true
			end
		end
	end
	local attrs = { FallDrop = h, FallAt = workspace:GetServerTimeNow() }
	local kids, ignore = {}, { o.Model }
	for _, c in pairs(o.Children) do
		table.insert(kids, recordOf(c))
		table.insert(ignore, c.Model)
	end
	local new = spawnPlaced(o.Owner, keepEntry(o), o.Item, result, nil, nil, attrs)
	new.Kills = o.Kills or 0
	new.Model:SetAttribute("Kills", new.Kills)
	local fallen, loose = { new }, {}
	for _, k in ipairs(kids) do
		local r = seatPlacement(k.Item, new.Model, k, ignore, true)
		if r then
			local c = spawnPlaced(k.Owner, k.Entry, k.Item, r, new, k.Slot, attrs)
			c.Kills = k.Kills or 0
			c.Model:SetAttribute("Kills", c.Kills)
			table.insert(fallen, c)
		else
			table.insert(loose, k) -- (something is in its way down here: it drops by itself, below)
		end
	end
	-- out of the whole model, ledges and trim included (the hitbox is smaller than the art)
	local bcf, bsize = new.Model:GetBoundingBox()
	movePlayersOut(bcf, bsize, riding)
	o.Model:SetAttribute("Replaced", true) -- (clients: not picked up, no pickup sound)
	self:Remove(o, false) -- the old copy goes; pieces that stood only on it fall onto the new one
	for _, k in ipairs(loose) do
		if runActive() then
			self:DropTurret(k)
		elseif RunPlayerService:Get(k.Owner) then -- (a checkpoint loading: nothing drops yet)
			RunPlayerService:AddItem(k.Owner, k.Entry)
		end
	end

	-- the landing knocks off health; a piece it breaks goes when it hits the ground
	local frac = math.clamp(h * (FALL.DamagePerStud or 0.025), 0, FALL.MaxDamageFrac or 0.5)
	local tLand = math.sqrt(2 * h / (FALL.Gravity or 110))
	for _, f in ipairs(fallen) do
		local dmg = f.MaxHealth * frac
		if dmg > 0 and f.Health - dmg <= 0 then
			task.delay(tLand, function()
				if f.Dead then return end
				notify(f.Owner, "Your " .. f.Item.Name .. " fell and broke! It is gone for good.", "error")
				self:DestroyAndDrop(f)
			end)
		elseif dmg > 0 and f.Cells then
			self:Damage(f, dmg) -- spread over its rooms
		elseif dmg > 0 then
			f.Health -= dmg
			f.Model:SetAttribute("Health", f.Health)
		end
	end
	if new.Owner then task.defer(function() self:SyncLimits(new.Owner) end) end
	return new
end

-- Turrets mounted on a structure that is being destroyed (user request 2026-12-15: "if the structure that a turret is
-- on dies, the turret just lands onto the next thing underneath it"). TakeMounted records them before the structure
-- goes; DropTurret puts one back where it lands: the nearest free roof slot of the owner's structure under it, else its
-- top right there (a free mount), else the ground there or just beside (Fall.TurretSearch), else its owner's bag. It
-- drops with the falling-stack animation (FallDrop / FallAt) and takes the same fall damage.
function PlacementService:TakeMounted(obj)
	local list = {}
	if clearing then return list end
	for _, c in pairs(obj.Children) do
		if c.Category == "Turret" and not c.Dead then
			table.insert(list, recordOf(c))
		end
	end
	return list
end

local TOP_SPOTS = { Vector3.zero }
for _, r in ipairs({ 3, 6, 9 }) do
	for i = 0, 7 do table.insert(TOP_SPOTS, Vector3.new(math.cos(i * math.pi / 4) * r, 0, math.sin(i * math.pi / 4) * r)) end
end

function PlacementService:DropTurret(d)
	if not runActive() or not d.Owner or not RunPlayerService:Get(d.Owner) then return end
	local x, z = d.CFrame.X, d.CFrame.Z
	local bottom = d.CFrame.Y - d.Size.Y / 2
	local _, ry = d.CFrame:ToEulerAnglesYXZ()
	local rot = math.deg(ry) % 360
	-- the highest structure under it
	local below, belowTop
	for _, q in pairs(placed) do
		if isSurface(q) and q.Category == "Structure" then
			local l = q.CFrame:PointToObjectSpace(Vector3.new(x, q.CFrame.Y, z))
			local t = q.Cells and cellsTop(q) or topOf(q)
			if math.abs(l.X) <= q.Size.X / 2 and math.abs(l.Z) <= q.Size.Z / 2 and t <= bottom + FALL_TOL
				and (not belowTop or t > belowTop) then
				below, belowTop = q, t
			end
		end
	end
	local result, host, slot
	if below and (below.Owner == d.Owner or below.Castle) and below.Model.PrimaryPart then
		local slots = {}
		for _, a in ipairs(below.Model.PrimaryPart:GetChildren()) do
			if a:IsA("Attachment") and string.match(a.Name, "^Slot_Roof_") then table.insert(slots, a) end
		end
		local function dist(a)
			local p = a.WorldPosition
			return (p.X - x) ^ 2 + (p.Z - z) ^ 2
		end
		table.sort(slots, function(a, b) return dist(a) < dist(b) end)
		for _, a in ipairs(slots) do
			local r = PlacementRules.SlotPlacement(d.Item, below.Model, a.Name)
			if r then result, host, slot = r, below, a.Name break end
		end
		if not result then -- no free slot (a wall has none): anywhere on its top where it lands
			-- (on a castle part some of the top may have to stay free, a ladder or a doorway: then the next best spot)
			for _, o in ipairs(below.Castle and TOP_SPOTS or { Vector3.zero }) do
				local mount = PlacementRules.MountAt(d.Item, below.Model, Vector3.new(x, belowTop, z) + o, Vector3.yAxis)
				local r = mount and PlacementRules.MountPlacement(d.Item, below.Model, mount)
				if r then result, host = r, below break end
			end
		end
	end
	if not result then
		local maxR, step = FALL.TurretSearch or 24, FALL.TurretSearchStep or 3
		for r = 0, maxR, step do
			local n = r == 0 and 1 or math.max(8, math.floor(2 * math.pi * r / step))
			local off = math.random() * math.pi * 2
			for i = 0, n - 1 do
				local a = off + i / n * math.pi * 2
				local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
				local res = PlacementRules.GroundPlacement(d.Item, px, pz, rot)
				if res then result = res break end
			end
			if result then break end
		end
	end
	if not result then
		RunPlayerService:AddItem(d.Owner, d.Entry)
		notify(d.Owner, "Your " .. d.Item.Name .. " had nowhere to land: it is back in your bag", "info")
		self:SyncLimits(d.Owner)
		return
	end
	local h = bottom - (result.CFrame.Y - result.Size.Y / 2)
	local attrs = h > (FALL.MinDrop or 0.5) and { FallDrop = h, FallAt = workspace:GetServerTimeNow() } or nil
	local c = spawnPlaced(d.Owner, d.Entry, d.Item, result, host, slot, attrs)
	c.Kills = d.Kills or 0
	c.Model:SetAttribute("Kills", c.Kills)
	local bcf, bsize = c.Model:GetBoundingBox()
	movePlayersOut(bcf, bsize, {})
	self:SyncLimits(d.Owner)
	-- the same fall damage as a falling stack; a turret it breaks goes when it lands
	local dmg = h > 0 and not d.Gentle and c.MaxHealth * math.clamp(h * (FALL.DamagePerStud or 0.025), 0, FALL.MaxDamageFrac or 0.5) or 0
	if dmg > 0 and c.Health - dmg <= 0 then
		task.delay(math.sqrt(2 * h / (FALL.Gravity or 110)), function()
			if c.Dead then return end
			notify(c.Owner, "Your " .. c.Item.Name .. " fell and broke! It is gone for good.", "error")
			self:Remove(c, false)
		end)
	elseif dmg > 0 then
		c.Health -= dmg
		c.Model:SetAttribute("Health", c.Health)
	end
	return c
end

-- obj leaves the map (destroyed, sold, picked up, recalled): the turrets mounted on it don't go with it, whoever placed
-- them. They are taken off without passing through the bag and their DropTurret records are added to drops; the caller
-- drops them once it is done (callers loop over the placed list; RECALL ALL takes a whole batch off first).
-- returnToOwner puts obj itself back in its owner's bag (a pick-up, a recall).
function PlacementService:TakeOff(obj, returnToOwner: boolean, drops)
	for _, d in ipairs(self:TakeMounted(obj)) do table.insert(drops, d) end
	local kids = {}
	for _, c in pairs(obj.Children) do table.insert(kids, c) end
	for _, c in ipairs(kids) do
		if c.Category == "Turret" then
			if c.Model then c.Model:SetAttribute("Replaced", true) end -- (clients: it is rebuilt where it lands, no pickup sound)
			self:Remove(c, false)
		else
			self:Remove(c, true) -- (only turrets go in slots; anything else would go back to its owner's bag)
		end
	end
	self:Remove(obj, returnToOwner)
end

-- obj leaves the map and its turrets fall onto what is under them (DropTurret, deferred to the end of the frame)
function PlacementService:RemoveAndDrop(obj, returnToOwner: boolean)
	local drops = {}
	self:TakeOff(obj, returnToOwner, drops)
	if #drops > 0 then
		task.defer(function()
			for _, d in ipairs(drops) do self:DropTurret(d) end
		end)
	end
	return #drops
end

-- the structure is gone: its turrets drop
function PlacementService:DestroyAndDrop(obj)
	return self:RemoveAndDrop(obj, false)
end

-- o's support (or one of them) went: it keeps standing while anything else holds it up, else it falls.
function PlacementService:Settle(o)
	if not isSurface(o) or o.StackedOn == nil then return end
	local sup = supportsOf(o)
	if sup[1] then
		if not table.find(sup, o.StackedOn) then
			o.StackedOn = sup[1]
			refreshSeamsAround(o) -- the hatch and ladder follow the new support
		end
		return
	end
	self:Fall(o)
end

-- Swamp mud (Mechanics.Sinking): drops = { [structure on the ground] = studs it sinks this step }. Each goes down with
-- everything resting on it: its mounted turrets, and the pieces stacked on it with theirs. A stacked piece goes down
-- as far as the least of its supports went, so one that also stands on something that stays put (a platform) stays
-- too. Until 2026-12-19 only the structure's model moved: its turrets and the pieces on it hung in the air over it
-- (user report "there''s three turrets in the skym remove them"). The records move with the models, so landings, drops
-- and the stack checks see the mud where it is; o.Sunk keeps how far it went (Serialize saves the spot without it).
-- Sight (D38): a sinking wall's box goes down with it and so do the eyes of the turrets on it, so turrets look again
-- (sightChanged) every SINK_SIGHT_STEP studs of mud, not every step.
local SINK_SIGHT_STEP = 0.5
local sunkSinceSight = 0
function PlacementService:Sink(drops)
	local stacked = {}
	for o in pairs(drops) do if o.Castle then drops[o] = nil end end -- (castle parts keep to their lattice: the mud only hurts them)
	for _, o in pairs(placed) do
		if drops[o] == nil and o.StackedOn ~= nil and isSurface(o) then table.insert(stacked, o) end
	end
	table.sort(stacked, function(a, b) return bottomOf(a) < bottomOf(b) end) -- from the foot of each stack up
	for _, o in ipairs(stacked) do
		local least
		for _, q in ipairs(supportsOf(o)) do
			local d = drops[q] or 0
			if not least or d < least then least = d end
		end
		if least and least > 0 then drops[o] = least end
	end
	local most = 0
	for o, dy in pairs(drops) do
		if dy > 0 and not o.Dead and placed[o.Id] == o and o.Model.Parent then
			local down = Vector3.new(0, -dy, 0)
			o.Model:PivotTo(o.Model:GetPivot() + down)
			o.CFrame += down
			o.Sunk = (o.Sunk or 0) + dy
			most = math.max(most, dy)
			for _, c in pairs(o.Children) do
				if not c.Dead and c.Model.Parent then
					c.Model:PivotTo(c.Model:GetPivot() + down)
					c.CFrame += down
				end
			end
		end
	end
	sunkSinceSight += most
	if sunkSinceSight >= SINK_SIGHT_STEP then
		sunkSinceSight = 0
		sightChanged()
	end
end

---------------------------------------------------------------- EQUIP BEST
-- power: DPS x the monsters one shot hits in a crowd (Util.TurretPower), the same ranking as the turret hotbar and
-- SELL UNUSED (2026-12-19; it was DPS x (1 + 0.15 x splash))
local function turretScore(entry, item)
	return (TurretPower.Power(item, entry.Mutation, entry.Trait))
end

local function freeSpot(player, item)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local origin = root and root.Position or Vector3.zero
	local E = P.EquipBest
	for r = E.RingStart, E.RingMax, E.RingStep do
		local n = math.max(6, math.floor(E.PerRing * r / E.RingStart / 2))
		local off = math.random() * math.pi * 2
		for i = 0, n - 1 do
			local a = off + i / n * math.pi * 2
			local x = math.round(origin.X + math.cos(a) * r)
			local z = math.round(origin.Z + math.sin(a) * r)
			local result = PlacementRules.GroundPlacement(item, x, z, 0)
			if result then return { X = x, Z = z, Rotation = 0 } end
		end
	end
	return nil
end

-- Swaps weaker placed turrets for stronger ones from the bag (same spot) and fills free turret
-- slots near the player with the best remaining bag turrets. Returns ok, message.
function PlacementService:EquipBest(player)
	if not runActive() then return false, "No run in progress" end
	local st = RunPlayerService:Get(player)
	if not st then return false, "No run in progress" end
	local maxT = require(script.Parent.LuckService):PlaceLimits(player)
	-- bag turrets, best first
	local bag = {}
	for _, e in ipairs(st.Inventory) do
		local it = ItemCatalog.Get(e.ItemId)
		if it and it.Category == "Turret" then table.insert(bag, { e = e, it = it, s = turretScore(e, it) }) end
	end
	table.sort(bag, function(a, b) return a.s > b.s end)
	local mine = {}
	for _, o in pairs(placed) do
		if o.Owner == player and o.Category == "Turret" then
			table.insert(mine, { o = o, s = TurretPower.Placed(o.Item, o.Model) })
		end
	end
	table.sort(mine, function(a, b) return a.s < b.s end) -- weakest first
	local placedIds = {}
	for _, m in ipairs(mine) do placedIds[m.o.Item.Id] = true end
	local swaps, adds = 0, 0
	local used = {}
	local function nextBetter(minScore, freedId)
		for i, b in ipairs(bag) do
			if not used[i] and b.s > minScore then
				return i, b
			end
		end
	end
	-- 1) swaps in place
	for _, m in ipairs(mine) do
		local o = m.o
		local i, b = nextBetter(m.s, o.Item.Id)
		if not i then break end
		local spec, oldSpec = specFor(o, b.it), specFor(o, o.Item)
		local free = player:GetAttribute("InventoryMax") - #st.Inventory
		if free < 1 or next(o.Children) ~= nil then continue end
		local oldId = o.Item.Id
		self:Remove(o, true)
		placedIds[oldId] = nil
		local ok = self:Place(player, b.e.Uid, spec, true)
		if ok then
			used[i] = true
			placedIds[b.it.Id] = true
			swaps += 1
		else
			-- put the old one back where it was
			for _, e in ipairs(st.Inventory) do
				if e.ItemId == oldId then self:Place(player, e.Uid, oldSpec, true) break end
			end
			placedIds[oldId] = true
		end
	end
	-- 2) fill free turret slots near the player
	local t = self:CountKinds(player)
	while t < maxT do
		local i, b = nextBetter(-1, nil)
		if not i then break end
		used[i] = true
		local spec = freeSpot(player, b.it)
		if spec and self:Place(player, b.e.Uid, spec) then
			placedIds[b.it.Id] = true
			adds += 1
			t += 1
		end
	end
	self:SyncLimits(player)
	if swaps + adds == 0 then
		return false, "Your best turrets are already placed"
	end
	local parts = {}
	if swaps > 0 then table.insert(parts, swaps .. " upgraded") end
	if adds > 0 then table.insert(parts, adds .. " placed") end
	return true, "Equipped best turrets: " .. table.concat(parts, ", ")
end

-- Swaps one of the player's placed turrets for a bag turret on the same spot (hotbar drag onto a turret,
-- user request 2026-12-14). The old one goes back to the bag even when the bag is full (the new one just left it).
-- If the new one doesn't fit there, the old one is put back. Returns ok, message.
function PlacementService:Swap(player, uid, placedId)
	if not runActive() then return false, "No run in progress" end
	local o = type(placedId) == "string" and placed[placedId]
	if not o or o.Dead then return false, "That turret is gone" end
	if o.Owner ~= player then return false, "That turret isn't yours" end
	if o.Category ~= "Turret" then return false, "Drop it on one of your turrets to swap" end
	local st = RunPlayerService:Get(player)
	if not st or type(uid) ~= "string" then return false, "Bad request" end
	local entry
	for _, e in ipairs(st.Inventory) do if e.Uid == uid then entry = e break end end
	local item = entry and ItemCatalog.Get(entry.ItemId)
	if not item or item.Category ~= "Turret" then return false, "Only turrets can be swapped" end
	local spec, oldSpec = specFor(o, item), specFor(o, o.Item)
	local e = o.Entry
	local back = { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, WasPlaced = true,
		HealthFrac = (o.Health < o.MaxHealth) and math.clamp(o.Health / o.MaxHealth, 0.01, 1) or nil, CellFracs = cellFracs(o),
		RunStatId = e.RunStatId, Act = keptAct(o) } -- keeps its Run Stats damage (RunStatsService)
	self:Remove(o, false)
	local ok, msg = self:Place(player, uid, spec, true)
	local returned = RunPlayerService:AddItem(player, back)
	if not ok then
		-- doesn't fit there: put the old one back where it was
		if returned then self:Place(player, returned.Uid, oldSpec, true) end
		return false, msg or "It doesn't fit there"
	end
	return true, "Swapped"
end

-- Picks up one of the player's placed things into the bag. Only the thing itself needs a bag slot: the turrets mounted
-- on a structure fall onto what is under it (RemoveAndDrop), and pieces stacked on it fall too (Settle).
function PlacementService:Pickup(player, id)
	local obj = type(id) == "string" and placed[id]
	if not obj or obj.Dead then return end
	if obj.Owner ~= player then notify(player, "That isn't yours", "error") return end
	local st = RunPlayerService:Get(player)
	if not st then return end
	local free = (player:GetAttribute("InventoryMax") or 0) - #st.Inventory
	if free < 1 then notify(player, "Not enough inventory space", "error") return end
	self:RemoveAndDrop(obj, true)
	notify(player, "Picked up " .. obj.Item.Name, "success")
end

-- Moves one of the player's placed things to a new spot (MOVE on the select card, user request 2026-12-14).
-- spec is a PlaceRequest spec ({ X, Z, Rotation }, { HostId, Slot } or { HostId, Mount }). It keeps its health and
-- kills, turrets mounted on a moved structure move with it (a spot where one of them would run into something is
-- refused), and it never passes through the bag (no cap or bag-space checks).
-- Pieces stacked on top of it have to be moved first. Returns ok, message.
function PlacementService:Move(player, id, spec)
	if not runActive() then return false, "No run in progress" end
	local obj = type(id) == "string" and placed[id]
	if not obj or obj.Dead then return false, "That's gone" end
	if obj.Owner ~= player then return false, "You can only move your own things" end
	if type(spec) ~= "table" then return false, "Bad request" end
	for _, o in pairs(placed) do
		if o.StackedOn == obj then return false, "Move the piece on top of it first" end
	end
	for _, c in pairs(obj.Children) do
		if c.Owner ~= player then return false, "Someone else's turret is mounted on it" end
	end
	local item = obj.Item
	local ignore = { obj.Model }
	for _, c in pairs(obj.Children) do table.insert(ignore, c.Model) end

	local result, reason, host
	if spec.HostId ~= nil then
		host = placed[spec.HostId]
		if not host then return false, "That spot is gone" end
		if host == obj or host.Owner ~= player and not host.Castle then return false, "You can only mount on your own rooms" end
		result, reason = seatPlacement(item, host.Model, spec, ignore)
	else
		local x, z, rot = tonumber(spec.X), tonumber(spec.Z), tonumber(spec.Rotation) or 0
		if not x or not z then return false, "Bad position" end
		local info
		x, z, rot, info = PlacementRules.Snap(item, x, z, rot % 360, ignore)
		result, reason = PlacementRules.GroundPlacement(item, x, z, rot % 360, ignore, info and info.BaseY, info and info.Stack)
		if result and info then
			result.ConnectedTo = info.HostId
			if info.Stack then result.StackedOn = placed[info.HostId] end
		end
	end
	if not result then return false, reason end

	local kids, riders = {}, {}
	for _, c in pairs(obj.Children) do
		table.insert(kids, recordOf(c))
		table.insert(riders, c.Model)
	end
	local fits, why = PlacementRules.RidersFit(obj.CFrame, result.CFrame, obj.Size.Y / 2, riders, ignore)
	if not fits then return false, why end
	local entry, kills = keepEntry(obj), obj.Kills
	self:Remove(obj, false) -- off the map, nothing to the bag (everything is placed again below)

	local new = spawnPlaced(player, entry, item, result, host, host and not result.Mount and spec.Slot or nil)
	new.Kills = kills or 0
	new.Model:SetAttribute("Kills", new.Kills)
	for _, k in ipairs(kids) do
		local r = seatPlacement(k.Item, new.Model, k, nil, true)
		if r then
			local c = spawnPlaced(player, k.Entry, k.Item, r, new, k.Slot)
			c.Kills = k.Kills or 0
			c.Model:SetAttribute("Kills", c.Kills)
		else
			RunPlayerService:AddItem(player, k.Entry) -- (can't happen: RidersFit said it fits) back to the bag
		end
	end
	self:SyncLimits(player)
	return true, "Moved " .. item.Name
end

-- Sells a placed thing for Coins. See the header for what happens to things mounted on it.
function PlacementService:Sell(player, id)
	if not runActive() then notify(player, "No run in progress", "error") return end
	local obj = type(id) == "string" and placed[id]
	if not obj or obj.Dead then return end
	if obj.Owner ~= player then notify(player, "That isn't yours", "error") return end
	if not RunPlayerService:Get(player) then return end

	-- only the thing itself is sold: the turrets mounted on it fall onto what is under it (RemoveAndDrop)
	local total = tonumber(obj.Entry.SellValue) or 0
	local fell = self:RemoveAndDrop(obj, false)

	total = math.floor(total * (GameConfig.Selling.PlacedSellFrac or 1) * AugmentService:Mult(player, "SellValueMult") * (1 + require(script.Parent.LuckService):UpgradeValue(player, "SellValue")))
	if total > 0 then RunPlayerService:AddCoins(player, total) end
	local msg = ("Sold %s for %d Coins"):format(obj.Item.Name, total)
	if fell > 0 then msg ..= (" (%d turret%s on it fell)"):format(fell, fell == 1 and "" or "s") end
	notify(player, msg, "success")
end

-- a fortress room falls (see FORTRESSES): turrets on it drop, clients crumble it, rubble takes its place
function PlacementService:CollapseCell(o, c)
	if c.Dead or o.Dead then return end
	-- pieces standing on its deck (found while the room still stands); each falls once no standing room holds it up
	local riders = {}
	if not clearing then
		for _, q in pairs(placed) do
			if q ~= o and not q.Host and q.StackedOn ~= nil and (q.StackedOn == o or restsOn(q, o)) then table.insert(riders, q) end
		end
	end
	c.Dead, c.Health = true, 0
	sightChanged() -- (a fallen room and its rubble don't block turrets)
	local drops, gone = {}, {}
	for _, ch in pairs(o.Children) do
		if not ch.Dead and roomOf(o, ch) == c.Index then
			if ch.Category == "Turret" then
				table.insert(drops, recordOf(ch))
			end
			table.insert(gone, ch)
		end
	end
	for _, ch in ipairs(gone) do self:Remove(ch, false) end
	markCells(o)
	sumCells(o)
	o.Model:SetAttribute("CellFell", c.Index .. "|" .. string.format("%.2f", workspace:GetServerTimeNow()))
	-- clients copy the room for the crumble first, then its parts go
	task.delay(FORT.HideDelay or 0.3, function()
		if not o.Dead and c.Dead then
			setCellShown(o, c, false)
			refreshSeamsAround(o) -- (neighbours' trim inside the fallen room shows again)
		end
	end)
	if #riders > 0 then
		log(("a room of %s fell under %d stacked piece(s)"):format(o.Item.Id, #riders))
		task.defer(function()
			for _, q in ipairs(riders) do self:Settle(q) end
		end)
	end
	local standing = 0
	for _, q in ipairs(o.Cells) do if not q.Dead then standing += 1 end end
	if o.Owner and standing > 0 and os.clock() - (o.RoomToastAt or 0) > 4 then
		o.RoomToastAt = os.clock()
		notify(o.Owner, ("A room of your %s fell! %d of %d left"):format(o.Item.Name, standing, #o.Cells), "error")
	end
	if #drops > 0 then
		task.delay((FORT.HideDelay or 0.3) + 0.05, function()
			for _, d in ipairs(drops) do self:DropTurret(d) end
		end)
	end
end

---------------------------------------------------------------- SIGHT (D38, Util.TurretSight)
-- The sight pieces of every structure on the map, built again only after sightVer changed. Returns the list and a
-- map obj -> piece.
local sightCache = { Ver = -1, List = {}, By = {} }
function PlacementService:SightVersion() return sightVer end
function PlacementService:SightPieces()
	if sightCache.Ver ~= sightVer then
		local list, by = {}, {}
		for _, o in pairs(placed) do
			if o.Category == "Structure" and not o.Host and not o.Dead and not o.Leaving then
				local p = TurretSight.Piece(o.Id, o.CFrame, o.Size, o.Item, o.Kind, o.Cells, o.Standing)
				table.insert(list, p)
				by[o] = p
			end
		end
		sightCache = { Ver = sightVer, List = list, By = by }
	end
	return sightCache.List, sightCache.By
end

-- What a turret shoots past: the structure it is mounted on and everything holding that one up (TurretSight.Chain),
-- or nil for a turret on the ground.
function PlacementService:SightSkip(obj)
	local host = obj.Host
	if not host then return nil end
	local list, by = self:SightPieces()
	local p = by[host]
	if not p then return nil end
	return TurretSight.Chain(list, p, obj.CFrame.Y + ((P.Sight or {}).EyeUp or 1))
end

function PlacementService:Damage(obj, amount: number, src)
	if obj.Dead or amount <= 0 then return end
	if obj.Hit then obj.Hit(obj, amount, src) return end -- a castle part
	if obj.Cells then
		if amount >= obj.Health then
			for _, c in ipairs(obj.Cells) do c.Health = 0 end
		elseif src and typeof(src.Ground) == "Vector3" then
			-- an enemy hits the room nearest to it
			local lp = obj.CFrame:PointToObjectSpace(Vector3.new(src.Ground.X, obj.CFrame.Y, src.Ground.Z))
			local c = nearestCell(obj, lp)
			if c then
				c.Health -= amount
				if c.Health <= 0 then self:CollapseCell(obj, c) end
			end
		else
			-- hazards: spread over every standing room
			local share = amount / obj.MaxHealth
			for _, c in ipairs(obj.Cells) do
				if not c.Dead then
					c.Health -= c.Max * share
					if c.Health <= 0 then self:CollapseCell(obj, c) end
				end
			end
		end
		if obj.Dead then return end
		sumCells(obj)
		if obj.Health <= 0 then
			notify(obj.Owner, "Your " .. obj.Item.Name .. " was toppled! It is gone for good.", "error")
			self:DestroyAndDrop(obj)
		end
		return
	end
	obj.Health -= amount
	if obj.Health <= 0 then
		notify(obj.Owner, "Your " .. obj.Item.Name .. " was destroyed! It is gone for good.", "error")
		self:DestroyAndDrop(obj) -- turrets mounted on it drop onto what is under them
		return
	end
	obj.Model:SetAttribute("Health", obj.Health)
end

-- How far the Swamp mud took o down from where it was placed (Sink): a stacked piece goes down with what it stands on
-- (the most of its supports, so a restored piece never ends up inside one: at worst it drops back onto it). A
-- checkpoint saves the spot without it: a continued run starts with everything out of the mud again.
local function sunkBy(o, depth)
	depth = depth or 0
	if o.StackedOn == nil or depth > 8 then return o.Sunk or 0 end
	local most = 0
	for _, q in ipairs(supportsOf(o)) do most = math.max(most, sunkBy(q, depth + 1)) end
	return most
end

-- Checkpoint data for one player's placed things (JSON-safe). Hosts come before what is mounted on them.
function PlacementService:Serialize(player)
	local list, keyOf = {}, {}
	local function add(obj)
		if keyOf[obj] then return end
		if obj.Host then add(obj.Host) end
		if obj.Owner ~= player then return end
		local cf = obj.CFrame
		local _, ry = cf:ToEulerAnglesYXZ()
		table.insert(list, {
			ItemId = obj.Entry.ItemId, Mutation = obj.Entry.Mutation, Trait = obj.Entry.Trait, SellValue = obj.Entry.SellValue,
			HealthFrac = math.clamp(obj.Health / obj.MaxHealth, 0.01, 1), CellFracs = cellFracs(obj),
			X = cf.X, Z = cf.Z, Rotation = math.deg(ry), Host = obj.Host and keyOf[obj.Host] or nil, Slot = obj.Slot,
			Castle = obj.Host and obj.Host.Castle or nil, -- on that part of the castle (saved by CastleService, back before these)
			Mount = obj.Mount and { Face = obj.Mount.Face, U = obj.Mount.U, V = obj.Mount.V } or nil,
			BaseY = (not obj.Host) and (cf.Y - obj.Size.Y / 2 + sunkBy(obj)) or nil, -- keeps connected floors level
			Stacked = obj.StackedOn ~= nil or nil,
			Act = obj.Entry.Act, -- a new turret's own state (Services.TurretActs: waves stood, how far it has grown)
		})
		keyOf[obj] = #list
	end
	for _, obj in pairs(placed) do add(obj) end
	return list
end

-- Re-creates placed things from Serialize data (no inventory needed). The ground comes first, then up the stacks (a
-- fortress before what stands on its deck), then the turrets on their hosts, once the rooms under stacked pieces are
-- cut down to the deck. An old turret (before GameConfig.NewTurrets) comes back as the new one that stands in for it in
-- this world (ItemCatalog.StandIn), at its place, or into the bag if that one doesn't fit there. With the castle on
-- (GameConfig.Castle.On), the rooms and walls it takes the place of are gone and their turrets are in the bag.
function PlacementService:Restore(player, list, world: number?)
	local made = {}
	local order = {}
	for i, e in ipairs(list) do
		if type(e) == "table" then table.insert(order, i) end
	end
	local function height(i)
		local e = list[i]
		if e.Host then return math.huge end
		return tonumber(e.BaseY) or -math.huge
	end
	table.sort(order, function(a, b)
		local ha, hb = height(a), height(b)
		if ha ~= hb then return ha < hb end
		return a < b
	end)
	local decked = false
	for _, i in ipairs(order) do
		local e = list[i]
		if e.Host and not decked then
			decked = true
			self:FlushDecks()
		end
		local item = ItemCatalog.Get(e.ItemId) or ItemCatalog.StandIn(e.ItemId, world)
		if item and GameConfig.Castle.On and GameConfig.Castle.Replaces[item.Kind] then
			if SpecialRooms.Of(item) then -- (one of the castle's special rooms now: it is in the bag, to be built)
				RunPlayerService:AddItem(player, { ItemId = item.Id, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, WasPlaced = true })
			end
			item = nil
		end
		if item then
			local entry = { ItemId = item.Id, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, HealthFrac = tonumber(e.HealthFrac),
				CellFracs = type(e.CellFracs) == "table" and e.CellFracs or nil, Uid = HttpService:GenerateGUID(false),
				Act = type(e.Act) == "table" and e.Act or nil }
			local host = e.Host and made[e.Host]
			local result
			if type(e.Castle) == "number" then
				host = self.CastleHost(e.Castle)
				result = host and seatPlacement(item, host.Model, e, nil, true)
			elseif e.Host then
				result = host and seatPlacement(item, host.Model, e, nil, true)
			else
				result = PlacementRules.GroundPlacement(item, e.X, e.Z, e.Rotation or 0, nil, tonumber(e.BaseY), e.Stacked == true)
			end
			if result then
				made[i] = spawnPlaced(player, entry, item, result, host, host and not result.Mount and e.Slot or nil)
			else
				RunPlayerService:AddItem(player, entry) -- spot no longer valid: give it back
			end
		end
	end
	if not decked then self:FlushDecks() end -- (no turrets: still in this frame, so clients never see the rooms pop down)
	-- stacked pieces: find what holds them up now that everything is back (nothing left under one: it drops)
	for i, e in ipairs(list) do
		local o = made[i]
		if o and e.Stacked == true and not e.Host and isSurface(o) then
			local sup = supportsOf(o)
			if sup[1] then
				o.StackedOn, o.Blocker = sup[1], false
				refreshSeamsAround(o) -- hatch and ladder between stacked rooms
			else
				self:Fall(o)
			end
		end
	end
end

-- The rooms of the queued fortresses (queueDecks) are cut down to the deck or grow back; turrets on a room that
-- changed are mounted again at its new height.
function PlacementService:FlushDecks()
	deckQueued = false
	local list = {}
	for o in pairs(deckQueue) do table.insert(list, o) end
	table.clear(deckQueue)
	local moves = {}
	for _, o in ipairs(list) do
		if not o.Dead and placed[o.Id] == o and o.Model.Parent then
			local want = wantedDecks(o)
			local down, up = {}, {}
			for _, c in ipairs(o.Cells) do
				local w = want[c.Index] == true
				if not c.Dead and (c.Deck == true) ~= w then
					rebuildCell(o, c, w)
					table.insert(w and down or up, c.Index)
					for _, ch in pairs(o.Children) do
						if roomOf(o, ch) == c.Index then table.insert(moves, ch) end
					end
				end
			end
			if #down + #up > 0 then
				markDecks(o)
				refreshSeamsAround(o)
				if #down > 0 then log(("%s: rooms %s cut down to the deck"):format(o.Item.Id, table.concat(down, ","))) end
				if #up > 0 then log(("%s: rooms %s grown back"):format(o.Item.Id, table.concat(up, ","))) end
			end
		end
	end
	for _, ch in ipairs(moves) do self:Remount(ch) end
end

-- A turret whose roof moved (its fortress room cut down or grown back) is mounted again on the same slot at the new
-- height, with its health and kills (it slides down or up: FallDrop, negative = up). One that doesn't fit there any
-- more drops like one from a fallen room (DropTurret). One on a room's side stays as it is unless the room ends under it.
function PlacementService:Remount(ch)
	local host = ch.Host
	if ch.Dead or not host or host.Dead or placed[ch.Id] ~= ch then return end
	if ch.Mount then
		local floor = PlacementRules.MountFloor(ch.Item, host.Model, ch.Mount)
		local hb = ch.Model.Parent and ch.Model.PrimaryPart
		if floor and hb and ((floor * CFrame.new(0, ch.Size.Y / 2, 0)).Position - hb.Position).Magnitude < 0.05 then return end
	end
	local d = recordOf(ch)
	local slot = ch.Slot
	local bottom = ch.CFrame.Y - ch.Size.Y / 2
	ch.Model:SetAttribute("Replaced", true) -- (clients: not picked up, no pickup sound)
	self:Remove(ch, false)
	local r = seatPlacement(d.Item, host.Model, d, nil, true)
	if not r then
		self:DropTurret(d)
		return
	end
	local h = bottom - (r.CFrame.Y - r.Size.Y / 2)
	local attrs = math.abs(h) > 0.05 and { FallDrop = h, FallAt = workspace:GetServerTimeNow() } or nil
	local c = spawnPlaced(d.Owner, d.Entry, d.Item, r, host, slot, attrs)
	c.Kills = d.Kills or 0
	c.Model:SetAttribute("Kills", c.Kills)
end

-- One line per placed structure: floor height, what it stands on, its cut-down and fallen rooms (DEBUG "Stack report").
function PlacementService:StackReport()
	local lines, list = {}, {}
	for _, o in pairs(placed) do
		if o.Category == "Structure" and not o.Dead then table.insert(list, o) end
	end
	table.sort(list, function(a, b) return bottomOf(a) < bottomOf(b) end)
	for _, o in ipairs(list) do
		local sup = {}
		for _, q in ipairs(o.StackedOn and supportsOf(o) or {}) do table.insert(sup, q.Item.Id) end
		local decked, fallen, turrets = {}, {}, 0
		for _, c in ipairs(o.Cells or {}) do
			if c.Deck then table.insert(decked, c.Index) end
			if c.Dead then table.insert(fallen, c.Index) end
		end
		for _ in pairs(o.Children) do turrets += 1 end
		table.insert(lines, ("%s (%s) floor %.1f top %.1f%s | on %s | blocks monsters: %s | rooms cut down: %s | rooms fallen: %s | turrets: %d | health %d/%d")
			:format(o.Item.Id, o.Owner and o.Owner.Name or "?", bottomOf(o), o.Cells and deckTop(o) or topOf(o), o.Cells and " (deck)" or "",
				#sup > 0 and table.concat(sup, " + ") or "the ground", tostring(o.Blocker == true),
				#decked > 0 and table.concat(decked, ",") or "-", #fallen > 0 and table.concat(fallen, ",") or "-",
				turrets, math.floor(o.Health + 0.5), math.floor(o.MaxHealth + 0.5)))
	end
	return lines
end

---------------------------------------------------------------- FLOATING TURRETS
-- A safety net (user report 2026-12-19, "there''s three turrets in the skym remove them"). A placed turret always
-- stands on something: a mounted one on its slot or free mount (what it is mounted on still placed, the spot still
-- there and not on a fallen fortress room, its floor at the spot), a ground one on the ground (its floor, or the foot of its
-- foundation, at or under the terrain beneath it). FloatingTurrets(fix) lists every turret that doesn't, and every
-- model in workspace.Placed the server no longer tracks (it would never shoot, sell or go away). With fix: a turret
-- whose slot is still good is mounted on it again (Remount); any other drops as off a destroyed structure (DropTurret:
-- your structure under it, else the ground, else your bag); an untracked model is removed. Runs by itself at the
-- start of every wave (Init: an Output warning per find) and from the admin TOOLS ("Floating turrets" lists, "Drop
-- floating turrets" fixes; RunManager DEBUG FloatingTurrets). Returns one line per find.
local FLOAT_TOL = 0.75 -- studs between a turret's floor and what holds it up before it counts as floating

-- the highest terrain under a footprint (nil: no terrain there)
local function terrainUnder(cf, size)
	local top
	for _, d in ipairs({ { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local w = cf.Rotation * Vector3.new(d[1] * size.X / 2, 0, d[2] * size.Z / 2)
		local gy = PlacementRules.GroundHeight(cf.X + w.X, cf.Z + w.Z)
		if gy and (not top or gy > top) then top = gy end
	end
	return top
end

-- why the placed turret o is in the air (nil: it stands), and true when its slot is still good (mount it there again)
local function floatingWhy(o)
	local m = o.Model
	local hb = m and m.Parent and m.PrimaryPart
	if not hb then return "its model is gone", false end
	local off = hb.Position.Y - o.CFrame.Y -- the model against where the server keeps it
	local moved = math.abs(off) > FLOAT_TOL and ("its model is %.1f studs off its spot"):format(off) or nil
	local bottom = hb.Position.Y - hb.Size.Y / 2
	if o.Host then
		local h = o.Host
		if h.Dead or placed[h.Id] ~= h or not h.Model.Parent then return "what it was mounted on is gone", false end
		if o.Mount then -- on a side or a top: held by its bracket, at its mount's height
			local floor, why = PlacementRules.MountFloor(o.Item, h.Model, o.Mount)
			if not floor then return "its mount is gone (" .. tostring(why) .. ")", false end
			if moved then return moved, true end
			local gap = bottom - floor.Y
			if math.abs(gap) > FLOAT_TOL then
				return ("%.1f studs %s its mount"):format(math.abs(gap), gap > 0 and "over" or "under"), true
			end
			return nil
		end
		local a = h.Model.PrimaryPart and h.Model.PrimaryPart:FindFirstChild(o.Slot or "")
		if not (a and a:IsA("Attachment")) then return "its slot is gone", false end
		if a:GetAttribute("Down") then return "its fortress room has fallen", false end -- (it hangs where the roof was)
		if moved then return moved, true end
		local gap = bottom - a.WorldPosition.Y
		if math.abs(gap) > FLOAT_TOL then
			return ("%.1f studs %s its slot"):format(math.abs(gap), gap > 0 and "over" or "under"), true
		end
		return nil
	end
	if moved then return moved, false end
	local foot = bottom
	for _, p in ipairs(m:GetChildren()) do
		if p.Name == "Foundation" and p:IsA("BasePart") then foot = math.min(foot, p.Position.Y - p.Size.Y / 2) end
	end
	local ground = terrainUnder(hb.CFrame, hb.Size)
	if ground and foot - ground > FLOAT_TOL then return ("%.1f studs over the ground"):format(foot - ground), false end
	return nil
end

function PlacementService:FloatingTurrets(fix: boolean?)
	local lines, drops, remount = {}, {}, {}
	local canFix = fix == true and runActive() -- (DropTurret only lands things during a run)
	local list = {}
	for _, o in pairs(placed) do
		if o.Category == "Turret" and not o.Dead then table.insert(list, o) end
	end
	for _, o in ipairs(list) do
		local why, slotMoved = floatingWhy(o)
		if why then
			local hb = o.Model and o.Model.Parent and o.Model.PrimaryPart
			local at = hb and hb.Position or o.CFrame.Position
			local did = (fix and not canFix) and ": not moved (no run)" or ""
			if canFix and slotMoved then
				table.insert(remount, o)
				did = ": mounted there again"
			elseif canFix then
				local d = recordOf(o)
				d.CFrame = hb and hb.CFrame or o.CFrame -- it falls from where it is seen
				table.insert(drops, d)
				if o.Model then o.Model:SetAttribute("Replaced", true) end -- (clients: no pickup sound)
				self:Remove(o, false)
				did = ": dropped"
			end
			table.insert(lines, ("%s (%s) at (%.0f, %.0f, %.0f): %s%s"):format(o.Item.Id, o.Owner and o.Owner.Name or "?",
				at.X, at.Y, at.Z, why, did))
		end
	end
	for _, o in ipairs(remount) do self:Remount(o) end
	if #drops > 0 then
		task.defer(function()
			for _, d in ipairs(drops) do self:DropTurret(d) end
		end)
	end
	-- models in workspace.Placed the server lost track of
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local id = m:GetAttribute("PlacedId")
		local o = id and placed[id]
		if not (o and o.Model == m) then
			local p = m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position) or Vector3.zero
			table.insert(lines, ("untracked %s %s at (%.0f, %.0f, %.0f)%s"):format(tostring(m:GetAttribute("Category") or m.ClassName),
				m.Name, p.X, p.Y, p.Z, fix and ": removed" or ""))
			if fix then m:Destroy() end
		end
	end
	return lines
end

---------------------------------------------------------------- RECALL ALL
-- RECALL ALL, in the bottom bar of the TURRETS / STRUCTURES panels (user request 2026-12-19, "also within the
-- structures and turrets tab, there should be a butotn to recall all structures"; InventoryController). It does at
-- once what picking each one up would, under the same rules: only your own things, only during a run, one free bag
-- slot each.
--  * kind "Turret": every turret you placed, on the ground or on a roof, goes back to the bag.
--  * kind "Structure": every structure you placed goes back to the bag, keeping its damage as a pickup does. The
--    turrets on them don't come back: they fall (user 2026-12-19, "they need ot just fall down"), as they do off a
--    destroyed structure (DropTurret). Every structure of the batch leaves the map first, so no turret lands on one
--    that is being recalled.
-- A nearly full bag takes as many as fit, and none is lost:
--  * turrets: the most valuable first (1 in N x mutation multiplier, RollService's power: a full bag deletes the lowest
--    first, so the ones taken back are the last it would delete);
--  * structures: from the top of each stack down (a piece standing on another goes before it), the most valuable first
--    on each level. A structure that stays keeps everything of yours under it that holds it up, so nothing of yours
--    falls or takes fall damage. Another player's piece that stood on a recalled one settles as after a pickup.
-- The turrets on a recalled structure fall whoever placed them, as on a pickup or a sale (PlacementService:TakeOff).
-- With the castle on, its special rooms come back too, between waves: plain rooms stand in their place, so nothing of the
-- castle falls and its turrets stay up (CastleService:RoomsBack).
-- Returns { Ok, Msg, Recalled, Total, Dropped }: how many came back, how many were placed, how many turrets fell.

-- what a placed thing is worth to a nearly full bag: its 1 in N x its mutation's multiplier
local function recallWorth(o)
	local m = o.Entry.Mutation and require(Data:WaitForChild("Mutations")).ById[o.Entry.Mutation]
	return (tonumber(o.Item.Chance) or 1) * (m and m.Multiplier or 1)
end

function PlacementService:RecallAll(player, kind)
	if kind ~= "Turret" and kind ~= "Structure" then return { Ok = false, Msg = "Bad request" } end
	if not runActive() then return { Ok = false, Msg = "No run in progress" } end
	local st = RunPlayerService:Get(player)
	if not st then return { Ok = false, Msg = "No run in progress" } end
	local list, worth = {}, {}
	for _, o in pairs(placed) do
		if o.Owner == player and o.Category == kind and not o.Dead then
			table.insert(list, o)
			worth[o] = recallWorth(o)
		end
	end
	local rooms = kind == "Structure" and self.CastleRooms and self.CastleRooms(player) or 0 -- (with the castle: its special rooms)
	local total = #list + rooms
	if total == 0 then return { Ok = false, Msg = "None placed", Recalled = 0, Total = 0 } end
	local free = (tonumber(player:GetAttribute("InventoryMax")) or 0) - #st.Inventory
	if free < 1 then return { Ok = false, Msg = "Bag full", Recalled = 0, Total = total } end

	local recalled, drops = 0, {}
	if kind == "Turret" then
		table.sort(list, function(a, b)
			if worth[a] ~= worth[b] then return worth[a] > worth[b] end
			return a.Id < b.Id
		end)
		for _, o in ipairs(list) do
			if free < 1 then break end
			if placed[o.Id] == o and not o.Dead then
				self:Remove(o, true)
				recalled += 1
				free -= 1
			end
		end
	else
		-- level in its stack: 0 on the ground, else one more than the highest thing holding it up
		local level = {}
		local function levelOf(o, depth)
			if level[o] then return level[o] end
			local l = 0
			if o.StackedOn ~= nil and depth < 32 then
				for _, q in ipairs(supportsOf(o)) do l = math.max(l, levelOf(q, depth + 1) + 1) end
			end
			level[o] = l
			return l
		end
		for _, o in ipairs(list) do levelOf(o, 0) end
		table.sort(list, function(a, b)
			if level[a] ~= level[b] then return level[a] > level[b] end
			if worth[a] ~= worth[b] then return worth[a] > worth[b] end
			return a.Id < b.Id
		end)
		local kept = {} -- yours that stay on the map
		for _, o in ipairs(list) do
			if placed[o.Id] == o and not o.Dead then
				local stay = free < 1
				-- a piece of yours that stays stands on it: it stays too
				for _, k in ipairs(kept) do
					if stay then break end
					stay = k.StackedOn == o or restsOn(k, o)
				end
				if stay then
					table.insert(kept, o)
				else
					self:TakeOff(o, true, drops)
					recalled += 1
					free -= 1
				end
			end
		end
		-- the turrets fall once every structure of the batch is gone, after the pieces that stood on them have settled
		-- (Remove deferred those first), as DestroyAndDrop does
		if #drops > 0 then
			task.defer(function()
				for _, d in ipairs(drops) do self:DropTurret(d) end
			end)
		end
	end
	local why
	if rooms > 0 then
		local n
		n, why = self.CastleRoomsBack(player, free)
		recalled += n
	end
	if recalled == 0 then return { Ok = false, Msg = why or "Couldn't recall", Recalled = 0, Total = total } end
	if IS_STUDIO then
		print(("[RecallAll] %s: %d of %d %s(s) back in the bag, %d turret(s) falling"):format(player.Name, recalled, total,
			string.lower(kind), #drops))
	end
	return { Ok = true, Msg = ("Recalled %d of %d"):format(recalled, total), Recalled = recalled, Total = total, Dropped = #drops }
end

function PlacementService:ClearAll()
	clearing = true -- nothing falls while the map is cleared
	for _, obj in pairs(placed) do
		if not obj.Host then self:Remove(obj, false) end
	end
	for _, obj in pairs(placed) do self:Remove(obj, false) end
	clearing = false
	if self.OnCleared then self.OnCleared() end -- (CastleService: the plan goes with it)
end

-- Flat distance from a point to the object's footprint rectangle, and the closest point on it.
local function closest(obj, pos: Vector3)
	local lp = obj.CFrame:PointToObjectSpace(Vector3.new(pos.X, obj.CFrame.Y, pos.Z))
	if obj.Item.Round then -- a spiked ring: a disc
		local r, d = obj.Size.X / 2, math.sqrt(lp.X * lp.X + lp.Z * lp.Z)
		local p = d > r and Vector3.new(lp.X / d * r, 0, lp.Z / d * r) or Vector3.new(lp.X, 0, lp.Z)
		local wp = obj.CFrame:PointToWorldSpace(p)
		return Vector3.new(wp.X, pos.Y, wp.Z)
	end
	if obj.Cells then -- a fortress: its nearest standing room (enemies walk through the rubble of fallen ones)
		local c, p = nearestCell(obj, lp)
		if c then
			local wp = obj.CFrame:PointToWorldSpace(p)
			return Vector3.new(wp.X, pos.Y, wp.Z)
		end
	end
	if obj.Item.Solids then -- an axe arch or a lightning fence: the nearest of its solid parts (legs, pylons)
		local best, bestD
		for _, b in ipairs(obj.Item.Solids) do
			local c = Vector3.new(math.clamp(lp.X, b.X - b.W / 2, b.X + b.W / 2), 0, math.clamp(lp.Z, b.Z - b.D / 2, b.Z + b.D / 2))
			local d = (c.X - lp.X) ^ 2 + (c.Z - lp.Z) ^ 2
			if not bestD or d < bestD then best, bestD = c, d end
		end
		local wp = obj.CFrame:PointToWorldSpace(best)
		return Vector3.new(wp.X, pos.Y, wp.Z)
	end
	local hx, hz = obj.Size.X / 2, obj.Size.Z / 2
	local c = Vector3.new(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz))
	local wp = obj.CFrame:PointToWorldSpace(c)
	return Vector3.new(wp.X, pos.Y, wp.Z)
end

local function distance(obj, pos)
	local cp = closest(obj, pos)
	return (Vector3.new(cp.X - pos.X, 0, cp.Z - pos.Z)).Magnitude
end

-- the war bell that rang for this monster (EnemyService:Lure, Data.Gadgets.Bell), while its lure lasts
local function luredBy(state)
	local bell = state.LureObj
	if bell and (bell.Dead or os.clock() >= (state.LureUntil or 0)) then
		state.LureObj, bell = nil, nil
	end
	return bell
end

local provider = {
	SkipFlying = true, -- flyers pass over structures
	Find = function(state)
		if state.Data.Abilities and table.find(state.Data.Abilities, "Phase") then return nil end -- ghosts walk through
		local g = state.Ground
		local best, bestScore = nil, math.huge
		for _, obj in pairs(placed) do
			if obj.Blocker and not obj.Castle and not shielded(obj) then -- (castle parts: CastleHunt) a turret inside a standing spiked ring can't be reached
				local d = distance(obj, g)
				if d <= state.Radius + 0.75 then
					if d < bestScore then best, bestScore = obj, d end
				elseif obj.Attract and d <= obj.Attract then
					if d < bestScore then best, bestScore = obj, d end
				end
			end
		end
		-- a war bell that rang for it is a lure too, and the latest call: it beats a decoy, not a structure it touches
		local bell = state.LureObj and luredBy(state)
		if bell and not (best and bestScore <= state.Radius + 0.75) then return bell end
		return best
	end,
	Distance = distance,
	ClosestPoint = closest,
	-- a monster hits placed things for its StructureDamage (WaveMath.StructureDamage), not its hit on players
	Damage = function(obj, amount, s) PlacementService:Damage(obj, (s and s.StructureDamage) or amount, s) end,
	Alive = function(obj, state)
		if obj.Dead or shielded(obj) then return false end -- a ring put round a turret: monsters let go of it
		-- a bell's lure ran out: let go of it, unless it is in reach (then it goes on hitting it)
		if state and state.LureObj == obj and not luredBy(state) then
			return distance(obj, state.Ground) <= state.Radius + GameConfig.Placement.EnemyAttackRange
		end
		return true
	end,
}

-- Monsters can't go inside placed things (user request 2026-12-15, "make it so that monsters cant actually enter
-- the rooms"): EnemyService moves a monster that overlaps one of these footprints to just outside it, and it attacks
-- that thing (EnemyService pushOut). Everything on the ground blocks walking monsters; flyers are only stopped by
-- rooms and fortresses (they fly over walls and turrets); "Phase" ghosts pass through everything. A fortress gives
-- one box per standing room, so monsters still walk over the rubble of a fallen room to the next one. A spiked ring
-- or a flame brazier (item.Round) is a disc of its footprint's width (Round = true, Reach = its radius); an axe arch or
-- a lightning fence is only its legs / pylons (item.Solids), so monsters walk under the arch and between the pylons.
-- Rebuilt at most every SOLID_EVERY seconds (structures rarely change).
local SOLID_EVERY = 0.2
local solidList, solidAt = {}, -math.huge
local solidProvider = {
	TP = provider,
	Solids = function()
		local now = os.clock()
		if now - solidAt < SOLID_EVERY then return solidList end
		solidAt = now
		solidList = {}
		local castle = {} -- parts of a castle, at the end of the list from solidList.Castle on
		for _, obj in pairs(placed) do
			if obj.Blocker and not obj.Dead and obj.Model and obj.Model.Parent then
				local cf = obj.CFrame
				local room = not obj.Castle and (obj.Kind == "Room" or obj.Cells ~= nil)
				local list = obj.Castle and castle or solidList
				local function add(bcf, hx, hz)
					table.insert(list, {
						CF = bcf, X = bcf.X, Z = bcf.Z, HX = hx, HZ = hz, Reach = math.sqrt(hx * hx + hz * hz),
						Obj = obj, Room = room, Castle = obj.Castle,
					})
				end
				if obj.Cells then
					for _, c in ipairs(obj.Cells) do
						if not c.Dead then add(cf * CFrame.new(c.X, 0, c.Z), c.Half, c.Half) end
					end
				elseif obj.Item.Solids then -- axe arches, lightning fences: only their legs / pylons (monsters walk between)
					for _, b in ipairs(obj.Item.Solids) do add(cf * CFrame.new(b.X, 0, b.Z), b.W / 2, b.D / 2) end
				elseif obj.Item.Round then
					local r = obj.Size.X / 2
					table.insert(list, { CF = cf, X = cf.X, Z = cf.Z, HX = r, HZ = r, Reach = r, Round = true, Obj = obj, Room = false, Castle = obj.Castle })
				else
					add(cf, obj.Size.X / 2, obj.Size.Z / 2)
				end
			end
		end
		if #castle > 0 then
			local n = #solidList
			for i, b in ipairs(castle) do solidList[n + i] = b end
			solidList.Castle = n + 1
		end
		return solidList
	end,
}

function PlacementService:Init()
	folder = workspace:FindFirstChild("Placed") or Instance.new("Folder")
	folder.Name = "Placed"
	folder:ClearAllChildren()
	folder.Parent = workspace

	-- spawn positions for the shared no-build check
	for i, sp in ipairs(EnemyService:GetSpawns()) do
		RunState:SetAttribute("SpawnPos" .. i, sp.Position)
	end

	EnemyService:AddTargetProvider(provider)
	EnemyService:SetSolidProvider(solidProvider)

	local last = {}
	Remotes.PlaceRequest.OnServerInvoke = function(player, uid, spec)
		local t = os.clock()
		if last[player] and t - last[player] < 0.25 then return false, "Slow down" end
		last[player] = t
		local ok, a, b
		if type(spec) == "table" and spec.MoveId ~= nil then
			ok, a, b = pcall(self.Move, self, player, spec.MoveId, spec) -- MOVE (uid unused)
		else
			local fn = (type(spec) == "table" and spec.SwapId ~= nil) and self.Swap or self.Place
			ok, a, b = pcall(fn, self, player, uid, type(spec) == "table" and spec.SwapId ~= nil and spec.SwapId or spec)
		end
		if not ok then warn("[PlacementService] " .. tostring(a)) return false, "Couldn't place that" end
		return a, b
	end
	local eqb = Remotes:FindFirstChild("EquipBestRequest") or Instance.new("RemoteFunction")
	eqb.Name = "EquipBestRequest"
	eqb.Parent = Remotes
	eqb.OnServerInvoke = function(player)
		if not require(script.Parent.RateLimit)(player, "EquipBest", 1) then return false, "Slow down" end
		local ok, a, b = pcall(self.EquipBest, self, player)
		if not ok then warn("[PlacementService] EquipBest: " .. tostring(a)) return false, "Couldn't equip" end
		return a, b
	end
	-- RECALL ALL (InventoryController's bottom bar): RecallAllRequest:InvokeServer("Turret" | "Structure") -> the
	-- RecallAll result table; at most one a second per player
	local recall = Remotes:FindFirstChild("RecallAllRequest") or Instance.new("RemoteFunction")
	recall.Name = "RecallAllRequest"
	recall.Parent = Remotes
	recall.OnServerInvoke = function(player, kind)
		if not require(script.Parent.RateLimit)(player, "RecallAll", 1) then return { Ok = false, Msg = "Slow down" } end
		local ok, res = pcall(self.RecallAll, self, player, kind)
		if not ok then warn("[PlacementService] RecallAll: " .. tostring(res)) return { Ok = false, Msg = "Couldn't recall" } end
		return res
	end
	Players.PlayerAdded:Connect(function(p) task.delay(3, function() self:SyncLimits(p) end) end)
	for _, p in ipairs(Players:GetPlayers()) do task.defer(function() self:SyncLimits(p) end) end
	-- run slots (user request 2026-12-18, LuckService:WaveSlots): the caps grow with the waves cleared, so every
	-- player's TurretLimit / StructureLimit follow RunState (a wave cleared, a CONTINUE, an admin jump, the run ending)
	local capsQueued = false
	local function resyncCaps()
		if capsQueued then return end
		capsQueued = true
		task.defer(function()
			capsQueued = false
			for _, p in ipairs(Players:GetPlayers()) do self:SyncLimits(p) end
		end)
	end
	for _, name in ipairs({ "Wave", "WaveLive", "Mode", "GambleWave" }) do
		RunState:GetAttributeChangedSignal(name):Connect(resyncCaps)
	end
	-- the safety net for turrets in the air (FloatingTurrets): checked and put right as every wave starts
	RunState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		if RunState:GetAttribute("WaveLive") ~= true then return end
		task.defer(function()
			local ok, lines = pcall(self.FloatingTurrets, self, true)
			if not ok then warn("[PlacementService] FloatingTurrets: " .. tostring(lines)) return end
			for _, line in ipairs(lines) do warn("[PlacementService] floating check: " .. line) end
		end)
	end)
	Remotes.PickupRequest.OnServerEvent:Connect(function(player, id)
		if not require(script.Parent.RateLimit)(player, "Pickup", 0.25) then return end
		self:Pickup(player, id)
	end)
	Remotes:WaitForChild("SellPlacedRequest").OnServerEvent:Connect(function(player, id)
		if not require(script.Parent.RateLimit)(player, "SellPlaced", GameConfig.Selling.PlacedSellGap or 0.25) then return end
		local ok, err = pcall(self.Sell, self, player, id)
		if not ok then warn("[PlacementService] Sell: " .. tostring(err)) end
	end)

	-- regeneration (1 s tick): turrets with a healing trait (Mending, Immortal). Structures never heal (user request
	-- 2026-12-19, "remove regen on structures"): no regen of their own or from traits (Util.ItemStats), and the Living
	-- Walls augment is retired (an old checkpoint that has it gets nothing from it)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, obj in pairs(placed) do
				local regen = obj.Category ~= "Structure" and (obj.Stats.Regen or 0) or 0
				if regen > 0 and obj.Health < obj.MaxHealth and obj.Model then
					obj.Health = math.min(obj.MaxHealth, obj.Health + regen)
					obj.Model:SetAttribute("Health", obj.Health)
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
		for _, obj in pairs(placed) do
			if obj.Owner == player and not obj.Host then self:Remove(obj, false) end
		end
		for _, obj in pairs(placed) do
			if obj.Owner == player then self:Remove(obj, false) end
		end
	end)
end

return PlacementService
