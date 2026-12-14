-- PlacementService: places, tracks, damages and removes the turrets and structures players
-- put down. The server re-checks everything with PlacementRules (shared with the client
-- preview). No per-type limit (D4 retired 2026-12-13): any mix of turrets up to the placement cap.
-- Placement.Limits caps placed turrets/structures by rebirths (LuckService:PlaceLimits).
-- Placed items leave the inventory and come back when picked up; destroyed items are gone for good.
-- EquipBestRequest: swap weaker placed turrets for better bag ones and fill free turret slots.
-- Also tells EnemyService which structures enemies should attack (blocking or attracting).
-- Sell (SellPlacedRequest): the owner sells a placed thing for its sell value (x PlacedSellFrac x
-- SellValueMult augments); the owner's items mounted on it go back to the bag (sold too if the bag
-- is full); other players' mounted items go back to their bags.
-- Model attributes for the client info card: Kills (TurretService counts them), SellValue (base).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Util = RS.Shared:WaitForChild("Util")
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemModels = require(Util:WaitForChild("ItemModels"))
local ItemStats = require(Util:WaitForChild("ItemStats"))
local PlacementRules = require(Util:WaitForChild("PlacementRules"))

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

local function notify(player, text, kind)
	if player and player.Parent then Remotes.Notify:FireClient(player, text, kind or "info") end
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
function PlacementService:CountKinds(player)
	local t, s = 0, 0
	for _, o in pairs(placed) do
		if o.Owner == player then
			if o.Category == "Turret" then t += 1 elseif o.Category == "Structure" then s += 1 end
		end
	end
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

local function addFoundation(model, result)
	if result.FoundationHeight <= 0.2 then return end
	local h = result.Top - result.MinGround + 1
	local f = Instance.new("Part")
	f.Name = "Foundation"
	f.Anchored = true
	f.Material = P.FoundationMaterial
	f.Color = P.FoundationColor
	f.Size = Vector3.new(result.Size.X, h, result.Size.Z)
	f.CFrame = result.CFrame * CFrame.new(0, -result.Size.Y / 2 - h / 2, 0)
	f.TopSurface = Enum.SurfaceType.Smooth
	f.Parent = model
end

-- Seamless connections: decoration parts of a ground structure that end up inside a connected
-- neighbour's footprint (wall-slot ledges and braces, ladder steps, tier crystals) are hidden, and
-- shown again when that neighbour goes. Hitboxes, foundations and mounted turrets are untouched.
local SEAM_PAD = 0.2
local placeOrder = 0
local function connectable(obj)
	return obj and not obj.Host and obj.Category == "Structure" and P.Connect.Kinds[obj.Kind] == true and obj.Model.Parent ~= nil
end

local function insideBox(pos: Vector3, cf: CFrame, size: Vector3): boolean
	local l = cf:PointToObjectSpace(pos)
	return math.abs(l.X) < size.X / 2 + SEAM_PAD and math.abs(l.Z) < size.Z / 2 + SEAM_PAD
		and math.abs(l.Y) < size.Y / 2 + SEAM_PAD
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
			if d < r1 + math.max(q.Size.X, q.Size.Z) / 2 + 0.6 then return true end
		end
	end
	return false
end

local function refreshSeams(obj)
	if not connectable(obj) then return end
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
	for _, part in ipairs(obj.Model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= hb and part.Name ~= "Foundation" then
			local hide = false
			for _, o in ipairs(near) do
				if insideBox(part.Position, o.CFrame, o.Size) then hide = true break end
			end
			-- a joint shows one post: the later piece drops a post that doubles its neighbour's
			if not hide and isPost(part) then
				for _, o in ipairs(near) do
					if (o.Order or 0) < (obj.Order or 0) and postNear(o, part) then hide = true break end
				end
			end
			setSeamHidden(part, hide)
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

-- Creates the model and registers it (no checks; callers validate).
local function spawnPlaced(player, entry, item, result, host, slot)
	local stats = ItemStats.Compute(item, entry.Mutation, entry.Trait)
	local model = ItemModels.Build(item, entry.Mutation)
	local startHp = (stats.Health or 1) * math.clamp(tonumber(entry.HealthFrac) or 1, 0.01, 1) -- picked-up items keep their damage
	model:PivotTo(result.CFrame)
	addFoundation(model, result)
	local id = HttpService:GenerateGUID(false)
	model.Name = item.Id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for k, v in pairs({
		PlacedId = id, Owner = player.UserId, ItemId = item.Id, Category = item.Category,
		Kind = item.Kind or "Turret", Health = startHp, MaxHealth = stats.Health or 1,
		Mutation = entry.Mutation or "", Trait = entry.Trait or "", Kills = 0,
		SellValue = math.floor((tonumber(entry.SellValue) or 0) * (GameConfig.Selling.PlacedSellFrac or 1)),
	}) do model:SetAttribute(k, v) end

	local obj = {
		Id = id, Model = model, Item = item, Entry = entry, Owner = player, Stats = stats,
		Health = startHp, MaxHealth = stats.Health or 1,
		Category = item.Category, Kind = item.Kind or "Turret",
		CFrame = result.CFrame, Size = result.Size, Children = {},
		Host = host, Slot = slot, Kills = 0, StackedOn = result.StackedOn,
	}
	placeOrder += 1
	obj.Order = placeOrder -- seams: the later of two connected pieces gives up its doubled posts
	-- Mounted turrets and mines never block enemies; everything else on the ground does.
	obj.Blocker = host == nil and obj.Kind ~= "Mine" and result.StackedOn == nil -- stacked pieces sit up high
	obj.Attract = (stats.AttractRadius or 0) > 0 and stats.AttractRadius or nil
	if host then
		host.Children[id] = obj
		host.Model:SetAttribute("Used_" .. slot, true)
	end
	model.Parent = folder
	placed[id] = obj
	if not host then refreshSeamsAround(obj) end
	emit(addedListeners, obj)
	return obj
end

-- Returns ok, message.
function PlacementService:Place(player, uid, spec)
	if not runActive() then return false, "No run in progress" end
	local st = RunPlayerService:Get(player)
	if not st or type(uid) ~= "string" or type(spec) ~= "table" then return false, "Bad request" end
	local entry
	for _, e in ipairs(st.Inventory) do if e.Uid == uid then entry = e break end end
	if not entry then return false, "Item not in your inventory" end
	local item = ItemCatalog.Get(entry.ItemId)
	if not item or (item.Category ~= "Turret" and item.Category ~= "Structure") then return false, "That item can't be placed" end
	if self:CountFor(player) >= P.MaxPlacedPerPlayer then return false, "You have placed too many things" end
	do
		local maxT, maxS = require(script.Parent.LuckService):PlaceLimits(player)
		local t, s = self:CountKinds(player)
		if item.Category == "Turret" and t >= maxT then
			return false, ("Turret limit reached (%d/%d). Rebirth for more, or pick one up."):format(t, maxT)
		elseif item.Category == "Structure" and s >= maxS then
			return false, ("Structure limit reached (%d/%d). Rebirth for more, or pick one up."):format(s, maxS)
		end
	end

	local result, reason, host
	if spec.HostId ~= nil then
		host = placed[spec.HostId]
		if not host then return false, "That spot is gone" end
		if host.Owner ~= player then return false, "You can only mount on your own rooms" end
		result, reason = PlacementRules.SlotPlacement(item, host.Model, spec.Slot)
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

	spawnPlaced(player, entry, item, result, host, host and spec.Slot or nil)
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
	placed[obj.Id] = nil
	-- anything stacked on top goes back to its owner's bag (it would float otherwise)
	for _, o in pairs(placed) do
		if o.StackedOn == obj then self:Remove(o, true) end
	end
	if obj.Host then
		obj.Host.Children[obj.Id] = nil
		if obj.Host.Model.Parent then obj.Host.Model:SetAttribute("Used_" .. obj.Slot, nil) end
	end
	obj.Dead = true
	obj.Model:Destroy()
	if not obj.Host and obj.Category == "Structure" then refreshSeamsAround(obj) end
	if returnToOwner and obj.Owner and RunPlayerService:Get(obj.Owner) then
		local e = obj.Entry
		RunPlayerService:AddItem(obj.Owner, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, WasPlaced = true,
			HealthFrac = (obj.Health < obj.MaxHealth) and math.clamp(obj.Health / obj.MaxHealth, 0.01, 1) or nil })
	end
	emit(removedListeners, obj)
	if obj.Owner then task.defer(function() self:SyncLimits(obj.Owner) end) end
end

---------------------------------------------------------------- EQUIP BEST
local function turretScore(entry, item)
	local st = ItemStats.Compute(item, entry.Mutation, entry.Trait)
	return (st.Damage or 0) * (st.FireRate or 0) * (1 + 0.15 * (st.Splash or 0))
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
			table.insert(mine, { o = o, s = turretScore(o.Entry, o.Item) })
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
		local spec
		if o.Host then
			spec = { HostId = o.Host.Id, Slot = o.Slot }
		else
			local _, ry = o.CFrame:ToEulerAnglesYXZ()
			spec = { X = o.CFrame.X, Z = o.CFrame.Z, Rotation = math.deg(ry) }
		end
		local free = player:GetAttribute("InventoryMax") - #st.Inventory
		if free < 1 or next(o.Children) ~= nil then continue end
		local oldId = o.Item.Id
		self:Remove(o, true)
		placedIds[oldId] = nil
		local ok = self:Place(player, b.e.Uid, spec)
		if ok then
			used[i] = true
			placedIds[b.it.Id] = true
			swaps += 1
		else
			-- put the old one back where it was
			for _, e in ipairs(st.Inventory) do
				if e.ItemId == oldId then self:Place(player, e.Uid, spec) break end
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

local function countTree(obj)
	local n = 1
	for _, c in pairs(obj.Children) do n += countTree(c) end
	for _, o in pairs(placed) do
		if o.StackedOn == obj then n += countTree(o) end -- stacked pieces come back too
	end
	return n
end

function PlacementService:Pickup(player, id)
	local obj = type(id) == "string" and placed[id]
	if not obj then return end
	if obj.Owner ~= player then notify(player, "That isn't yours", "error") return end
	local st = RunPlayerService:Get(player)
	if not st then return end
	local need = countTree(obj)
	for _, c in pairs(obj.Children) do
		if c.Owner ~= player then notify(player, "Someone else's turret is mounted on it", "error") return end
	end
	local free = player:GetAttribute("InventoryMax") - #st.Inventory
	if free < need then notify(player, "Not enough inventory space", "error") return end
	self:Remove(obj, true)
	notify(player, "Picked up " .. obj.Item.Name, "success")
end

local function treeValue(obj)
	local v = tonumber(obj.Entry.SellValue) or 0
	for _, c in pairs(obj.Children) do v += treeValue(c) end
	return v
end

-- Sells a placed thing for Coins. See the header for what happens to things mounted on it.
function PlacementService:Sell(player, id)
	if not runActive() then notify(player, "No run in progress", "error") return end
	local obj = type(id) == "string" and placed[id]
	if not obj or obj.Dead then return end
	if obj.Owner ~= player then notify(player, "That isn't yours", "error") return end
	local st = RunPlayerService:Get(player)
	if not st then return end

	local own, others, needOwn = {}, {}, 0
	for _, c in pairs(obj.Children) do
		if c.Owner == player then
			table.insert(own, c)
			needOwn += countTree(c)
		else
			table.insert(others, c)
		end
	end
	local free = (player:GetAttribute("InventoryMax") or 0) - #st.Inventory
	local returnOwn = free >= needOwn

	local total, returned, soldExtra = 0, 0, 0
	for _, c in ipairs(others) do self:Remove(c, true) end
	for _, c in ipairs(own) do
		if returnOwn then
			returned += countTree(c)
			self:Remove(c, true)
		else
			soldExtra += countTree(c)
			total += treeValue(c)
			self:Remove(c, false)
		end
	end
	total += tonumber(obj.Entry.SellValue) or 0
	self:Remove(obj, false)

	total = math.floor(total * (GameConfig.Selling.PlacedSellFrac or 1) * AugmentService:Mult(player, "SellValueMult") * (1 + require(script.Parent.LuckService):UpgradeValue(player, "SellValue")))
	if total > 0 then RunPlayerService:AddCoins(player, total) end
	local msg = ("Sold %s for %d Coins"):format(obj.Item.Name, total)
	if returned > 0 then msg ..= (" (%d mounted item%s back in your bag)"):format(returned, returned == 1 and "" or "s") end
	if soldExtra > 0 then msg ..= (" (bag full: %d mounted item%s sold too)"):format(soldExtra, soldExtra == 1 and "" or "s") end
	notify(player, msg, "success")
end

function PlacementService:Damage(obj, amount: number)
	if obj.Dead or amount <= 0 then return end
	obj.Health -= amount
	if obj.Health <= 0 then
		notify(obj.Owner, "Your " .. obj.Item.Name .. " was destroyed! It is gone for good.", "error")
		self:Remove(obj, false)
		return
	end
	obj.Model:SetAttribute("Health", obj.Health)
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
			HealthFrac = math.clamp(obj.Health / obj.MaxHealth, 0.01, 1),
			X = cf.X, Z = cf.Z, Rotation = math.deg(ry), Host = obj.Host and keyOf[obj.Host] or nil, Slot = obj.Slot,
			BaseY = (not obj.Host) and (cf.Y - obj.Size.Y / 2) or nil, -- keeps connected floors level
			Stacked = obj.StackedOn ~= nil or nil,
		})
		keyOf[obj] = #list
	end
	for _, obj in pairs(placed) do add(obj) end
	return list
end

-- Re-creates placed things from Serialize data (no inventory needed).
function PlacementService:Restore(player, list)
	local made = {}
	for i, e in ipairs(list) do
		local item = ItemCatalog.Get(e.ItemId)
		if item then
			local entry = { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, HealthFrac = tonumber(e.HealthFrac), Uid = HttpService:GenerateGUID(false) }
			local host = e.Host and made[e.Host]
			local result
			if e.Host then
				result = host and PlacementRules.SlotPlacement(item, host.Model, e.Slot)
			else
				result = PlacementRules.GroundPlacement(item, e.X, e.Z, e.Rotation or 0, nil, tonumber(e.BaseY), e.Stacked == true)
			end
			if result then
				made[i] = spawnPlaced(player, entry, item, result, host, host and e.Slot or nil)
			else
				RunPlayerService:AddItem(player, entry) -- spot no longer valid: give it back
			end
		end
	end
end

function PlacementService:ClearAll()
	for _, obj in pairs(placed) do
		if not obj.Host then self:Remove(obj, false) end
	end
	for _, obj in pairs(placed) do self:Remove(obj, false) end
end

-- Flat distance from a point to the object's footprint rectangle, and the closest point on it.
local function closest(obj, pos: Vector3)
	local lp = obj.CFrame:PointToObjectSpace(Vector3.new(pos.X, obj.CFrame.Y, pos.Z))
	local hx, hz = obj.Size.X / 2, obj.Size.Z / 2
	local c = Vector3.new(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz))
	local wp = obj.CFrame:PointToWorldSpace(c)
	return Vector3.new(wp.X, pos.Y, wp.Z)
end

local function distance(obj, pos)
	local cp = closest(obj, pos)
	return (Vector3.new(cp.X - pos.X, 0, cp.Z - pos.Z)).Magnitude
end

local provider = {
	SkipFlying = true, -- flyers pass over structures
	Find = function(state)
		if state.Data.Abilities and table.find(state.Data.Abilities, "Phase") then return nil end -- ghosts walk through
		local g = state.Ground
		local best, bestScore = nil, math.huge
		for _, obj in pairs(placed) do
			if obj.Blocker then
				local d = distance(obj, g)
				if d <= state.Radius + 0.75 then
					if d < bestScore then best, bestScore = obj, d end
				elseif obj.Attract and d <= obj.Attract then
					if d < bestScore then best, bestScore = obj, d end
				end
			end
		end
		return best
	end,
	Distance = distance,
	ClosestPoint = closest,
	Damage = function(obj, amount) PlacementService:Damage(obj, amount) end,
	Alive = function(obj) return not obj.Dead end,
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

	local last = {}
	Remotes.PlaceRequest.OnServerInvoke = function(player, uid, spec)
		local t = os.clock()
		if last[player] and t - last[player] < 0.25 then return false, "Slow down" end
		last[player] = t
		local ok, a, b = pcall(self.Place, self, player, uid, spec)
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
	Players.PlayerAdded:Connect(function(p) task.delay(3, function() self:SyncLimits(p) end) end)
	for _, p in ipairs(Players:GetPlayers()) do task.defer(function() self:SyncLimits(p) end) end
	Remotes.PickupRequest.OnServerEvent:Connect(function(player, id)
		if not require(script.Parent.RateLimit)(player, "Pickup", 0.25) then return end
		self:Pickup(player, id)
	end)
	Remotes:WaitForChild("SellPlacedRequest").OnServerEvent:Connect(function(player, id)
		if not require(script.Parent.RateLimit)(player, "SellPlaced", GameConfig.Selling.PlacedSellGap or 0.25) then return end
		local ok, err = pcall(self.Sell, self, player, id)
		if not ok then warn("[PlacementService] Sell: " .. tostring(err)) end
	end)

	-- regeneration (1 s tick)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, obj in pairs(placed) do
				local regen = obj.Stats.Regen or 0
				if obj.Category == "Structure" then regen += obj.MaxHealth * AugmentService:Sum(obj.Owner, "StructureRegen", "PctPerSecond") end
				if regen > 0 and obj.Health < obj.MaxHealth then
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
