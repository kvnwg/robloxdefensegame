-- WeaponService: equips weapons as hotbar Tools and resolves attacks on the server.
-- Equipped weapons leave the inventory (max GameConfig.Weapons.MaxEquipped) and survive
-- respawns; unequipping puts them back. The client only sends AttackRequest(uid, aimPoint);
-- the server checks the cooldown (AttackRate), the range and who is hit.
--   Melee: every enemy inside Range and the arc in front of the player (or only the nearest
--          one unless the weapon has Cleave). Knockback pushes enemies back along their path.
--   Ranged: the first enemy along the aim ray within Range (+Splash around it).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Util = RS.Shared:WaitForChild("Util")
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemModels = require(Util:WaitForChild("ItemModels"))
local ItemStats = require(Util:WaitForChild("ItemStats"))

local EnemyService = require(script.Parent.EnemyService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local AugmentService = require(script.Parent.AugmentService)

local Remotes = RS:WaitForChild("Remotes")
local W = GameConfig.Weapons

local WeaponService = {}
local equipped = {} -- [Player] = { [uid] = { Entry, Item, Stats, NextAttack } }

local function notify(player, text, kind) Remotes.Notify:FireClient(player, text, kind or "info") end

local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

local function giveTool(player, uid, w)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end
	local tool = ItemModels.BuildWeaponTool(w.Item, w.Entry.Mutation)
	tool:SetAttribute("Uid", uid)
	tool.Parent = backpack
end

local function removeTools(player, uid)
	for _, container in ipairs({ player:FindFirstChildOfClass("Backpack"), player.Character }) do
		if container then
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and (uid == nil or t:GetAttribute("Uid") == uid) then t:Destroy() end
			end
		end
	end
end

local function syncAttr(player)
	player:SetAttribute("EquippedCount", count(equipped[player] or {}))
end

function WeaponService:Equip(player, uid)
	local st = RunPlayerService:Get(player)
	if not st or type(uid) ~= "string" then return end
	local list = equipped[player] or {}
	equipped[player] = list
	if count(list) >= W.MaxEquipped then notify(player, ("You can hold %d weapons. Unequip one first."):format(W.MaxEquipped), "error") return end
	local entry
	for _, e in ipairs(st.Inventory) do if e.Uid == uid then entry = e break end end
	local item = entry and ItemCatalog.Get(entry.ItemId)
	if not item or item.Category ~= "Weapon" then return end
	RunPlayerService:RemoveItems(player, { uid })
	local w = { Entry = entry, Item = item, Stats = ItemStats.Compute(item, entry.Mutation, entry.Trait), NextAttack = 0 }
	list[uid] = w
	giveTool(player, uid, w)
	syncAttr(player)
	notify(player, "Equipped " .. item.Name, "success")
end

function WeaponService:Unequip(player, uid)
	local list = equipped[player]
	local w = list and list[uid]
	if not w then return end
	if not RunPlayerService:HasRoom(player) then notify(player, "Inventory full", "error") return end
	list[uid] = nil
	removeTools(player, uid)
	local e = w.Entry
	RunPlayerService:AddItem(player, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue })
	syncAttr(player)
end

function WeaponService:Serialize(player)
	local list = {}
	for _, wpn in pairs(equipped[player] or {}) do
		local e = wpn.Entry
		table.insert(list, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue })
	end
	return list
end

function WeaponService:Restore(player, list)
	equipped[player] = equipped[player] or {}
	for _, e in ipairs(list) do
		local item = ItemCatalog.Get(e.ItemId)
		if item and count(equipped[player]) < W.MaxEquipped then
			local uid = game:GetService("HttpService"):GenerateGUID(false)
			local wpn = { Entry = table.clone(e), Item = item, Stats = ItemStats.Compute(item, e.Mutation, e.Trait), NextAttack = 0 }
			wpn.Entry.Uid = uid
			equipped[player][uid] = wpn
			giveTool(player, uid, wpn)
		end
	end
	syncAttr(player)
end

function WeaponService:ClearAll()
	for player in pairs(equipped) do
		removeTools(player)
		equipped[player] = {}
		syncAttr(player)
	end
end

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

function WeaponService:Attack(player, uid, aim)
	local list = equipped[player]
	local w = list and list[uid]
	if not w or typeof(aim) ~= "Vector3" or aim ~= aim or aim.Magnitude > 1e5 then return end
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	-- the weapon must be the one in the player's hand
	local held = ch:FindFirstChildOfClass("Tool")
	if not held or held:GetAttribute("Uid") ~= uid then return end
	local now = os.clock()
	if now < w.NextAttack then return end
	local stats, item = w.Stats, w.Item
	w.NextAttack = now + 1 / math.max(0.1, stats.AttackRate or 1) * 0.9
	local source = { Player = player, CoinBonus = stats.CoinBonus }
	local origin = root.Position
	local range = (stats.Range or 6) + W.ServerRangeSlack * (item.Kind == "Melee" and 0.3 or 1)
	local dmg = (stats.Damage or 1) * AugmentService:ParamMult(player, "PlayerBoost", "WeaponMult")
	local dir = flat(aim - origin)
	if dir.Magnitude < 0.01 then dir = flat(root.CFrame.LookVector) end
	dir = dir.Unit
	local hits = {}

	if item.Kind == "Melee" then
		local cosArc = math.cos(math.rad(W.MeleeArcDegrees / 2))
		local best, bestD = nil, math.huge
		for _, s in pairs(EnemyService:GetEnemies()) do
			local to = flat(s.Position - origin)
			local d = to.Magnitude - s.Radius
			if d <= range and math.abs(s.Position.Y - origin.Y) < 10 and (to.Magnitude < 0.1 or to.Unit:Dot(dir) >= cosArc) then
				if item.Cleave then table.insert(hits, s) elseif d < bestD then best, bestD = s, d end
			end
		end
		if best then table.insert(hits, best) end
		for _, s in ipairs(hits) do
			EnemyService:Damage(s, dmg, source)
			if item.Knockback and s.Index and s.Index > 2 and not s.Data.IsBoss then
				-- push back toward the previous route point
				local back = s.Points[s.Index - 1] + s.Offset
				local away = back - s.Ground
				if away.Magnitude > 0.1 then
					local step = away.Unit * math.min(math.abs(item.Knockback), away.Magnitude)
					s.Ground += Vector3.new(step.X, 0, step.Z)
				end
			end
		end
		Remotes.TurretFx:FireAllClients(origin + dir * 2, { origin + dir * math.min(range, 6) }, "Slash", item.Color, 0)
	else
		local from = origin + Vector3.new(0, 1.5, 0)
		local aimDir = (aim - from)
		if aimDir.Magnitude < 0.01 then aimDir = dir end
		aimDir = aimDir.Unit
		local best, bestT = nil, math.huge
		for _, s in pairs(EnemyService:GetEnemies()) do
			local rel = s.Position - from
			local t = rel:Dot(aimDir)
			if t > 0 and t <= range then
				local miss = (rel - aimDir * t).Magnitude
				if miss <= s.Radius + W.RangedHitPadding and t < bestT then best, bestT = s, t end
			end
		end
		local hitPos = best and best.Position or from + aimDir * (stats.Range or 40)
		if best then
			if (item.Splash or 0) > 0 then
				for _, s in pairs(EnemyService:GetEnemies()) do
					if (s.Position - hitPos).Magnitude <= item.Splash then EnemyService:Damage(s, dmg, source) end
				end
			else
				EnemyService:Damage(best, dmg, source)
			end
		end
		Remotes.TurretFx:FireAllClients(from + aimDir * 1.5, { hitPos }, "Arrow", item.Color, item.Splash or 0)
	end
end

function WeaponService:Init()
	local RateLimit = require(script.Parent.RateLimit)
	Remotes.EquipRequest.OnServerEvent:Connect(function(p, uid) if RateLimit(p, "Equip", 0.3) then self:Equip(p, uid) end end)
	Remotes.UnequipRequest.OnServerEvent:Connect(function(p, uid) if RateLimit(p, "Equip", 0.3) then self:Unequip(p, uid) end end)
	Remotes.AttackRequest.OnServerEvent:Connect(function(p, uid, aim)
		local ok, err = pcall(self.Attack, self, p, uid, aim)
		if not ok then warn("[WeaponService] " .. tostring(err)) end
	end)
	-- weapons come back after a respawn
	local function onPlayer(player)
		player.CharacterAdded:Connect(function()
			local backpack = player:WaitForChild("Backpack", 10)
			if not backpack then return end
			for uid, w in pairs(equipped[player] or {}) do giveTool(player, uid, w) end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
	Players.PlayerRemoving:Connect(function(p) equipped[p] = nil end)
end

return WeaponService
