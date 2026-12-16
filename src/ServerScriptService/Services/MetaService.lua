-- MetaService: the daily Lucky Spin, potions and Trait Rerolls (permanent profile items).
-- Remotes.MetaRequest (RemoteFunction):
--   ("Spin")              -> ok, message, prizeIndex     once per GameConfig.LuckySpin.CooldownSeconds, or with a
--                                                         Spin Ticket (data.SpinTickets) while it cools down
--   ("UsePotion", id)     -> ok, message                 adds the potion's time to data.Boosts[id]
--   ("RerollTrait", uid)  -> ok, message, newTraitId     uses 1 Trait Reroll on an item in the bag
-- Potion timers tick down only during a solo run (GameConfig.BoostTimersOnlyInSoloRuns). Player attributes:
-- TraitRerolls, SpinTickets, Potion_<id> (count), Boost_<id> (seconds left), BoostsTicking (bool), NextSpinAt.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Util = RS.Shared:WaitForChild("Util")
local RollMath = require(Util:WaitForChild("RollMath"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))

local DataService = require(script.Parent.DataService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local ProgressionService = require(script.Parent.ProgressionService)

local Remotes = RS:WaitForChild("Remotes")
local MetaService = {}
local rng = Random.new()

function MetaService:Sync(player)
	local d = DataService:GetData(player)
	if not d then return end
	player:SetAttribute("TraitRerolls", d.TraitRerolls or 0)
	player:SetAttribute("SpinTickets", d.SpinTickets or 0)
	for id in pairs(GameConfig.Potions) do
		player:SetAttribute("Potion_" .. id, d.Potions[id] or 0)
		player:SetAttribute("Boost_" .. id, math.floor(d.Boosts[id] or 0))
	end
	player:SetAttribute("NextSpinAt", (d.LuckySpin.LastSpinAt or 0) + GameConfig.LuckySpin.CooldownSeconds)
end

-- Grants one reward { Kind, Amount, PotionId } and returns its text ("+2 Speed Potions"). Coins are multiplied by
-- coinMult (daily / quest scaling). Kinds: Coins (old data: Cash), TraitRerolls, Potion, SpinTicket, FreeRebirth.
local function plural(n, word) return ("%d %s%s"):format(n, word, n == 1 and "" or "s") end
local function grant(player, d, prize, coinMult)
	local amount = math.max(0, math.floor(tonumber(prize.Amount) or 0))
	if prize.Kind == "Coins" or prize.Kind == "Cash" then
		amount = math.floor(amount * (coinMult or 1))
		ProgressionService:AddCoins(player, amount)
		return "+" .. NumberFormat.Short(amount) .. " Coins"
	elseif prize.Kind == "TraitRerolls" then
		d.TraitRerolls = (d.TraitRerolls or 0) + amount
		return "+" .. plural(amount, "Trait Reroll")
	elseif prize.Kind == "Potion" and GameConfig.Potions[prize.PotionId] then
		d.Potions[prize.PotionId] = (d.Potions[prize.PotionId] or 0) + amount
		return "+" .. plural(amount, GameConfig.Potions[prize.PotionId].Name)
	elseif prize.Kind == "SpinTicket" then
		d.SpinTickets = (d.SpinTickets or 0) + amount
		return "+" .. plural(amount, "Lucky Spin")
	elseif prize.Kind == "FreeRebirth" then
		local total = ProgressionService:FreeRebirth(player, amount)
		return ("FREE REBIRTH (Rebirth %d)"):format(total)
	end
	return ""
end
MetaService.GrantOne = function(_, player, prize, coinMult)
	local d = DataService:GetData(player)
	return d and grant(player, d, prize, coinMult) or ""
end

-- Also used by MonetizationService (Phase 18) for purchased items.
MetaService.Grant = function(_, player, prize)
	local d = DataService:GetData(player)
	if not d then return end
	grant(player, d, prize)
	MetaService:Sync(player)
	ProgressionService:Send(player)
end

function MetaService:Request(player, action, arg)
	local d = DataService:GetData(player)
	if not d then return false, "Still loading" end
	if action == "Spin" then
		local cfg = GameConfig.LuckySpin
		local now = os.time()
		local free = now - (d.LuckySpin.LastSpinAt or 0) >= cfg.CooldownSeconds
		if not free and (d.SpinTickets or 0) <= 0 then return false, "Come back later for your next spin" end
		local total = 0
		for _, p in ipairs(cfg.Prizes) do total += p.Weight end
		local r, index = rng:NextNumber() * total, #cfg.Prizes
		for i, p in ipairs(cfg.Prizes) do
			r -= p.Weight
			if r <= 0 then index = i break end
		end
		if free then d.LuckySpin.LastSpinAt = now else d.SpinTickets -= 1 end
		grant(player, d, cfg.Prizes[index])
		self:Sync(player)
		ProgressionService:Send(player)
		return true, "You won " .. cfg.Prizes[index].Label .. "!", index
	elseif action == "UsePotion" then
		local potion = type(arg) == "string" and GameConfig.Potions[arg]
		if not potion then return false, "Unknown potion" end
		if (d.Potions[arg] or 0) <= 0 then return false, "You have none" end
		d.Potions[arg] -= 1
		d.Boosts[arg] = (d.Boosts[arg] or 0) + potion.Seconds
		self:Sync(player)
		RunPlayerService:Sync(player)
		return true, potion.Name .. " active!"
	elseif action == "RerollTrait" then
		if (d.TraitRerolls or 0) <= 0 then return false, "No Trait Rerolls left" end
		local st = RunPlayerService:Get(player)
		if not st or type(arg) ~= "string" then return false, "Not in a run" end
		for _, e in ipairs(st.Inventory) do
			if e.Uid == arg then
				local item = ItemCatalog.Get(e.ItemId)
				local trait = RollMath.RollTrait(item.TraitGroup or item.Category, rng)
				e.Trait = trait.Id
				d.TraitRerolls -= 1
				d.Index.Traits[trait.Id] = (d.Index.Traits[trait.Id] or 0) + 1
				RunPlayerService:SendInventory(player)
				self:Sync(player)
				ProgressionService:CheckIndex(player)
				return true, "New trait: " .. trait.Name, trait.Id
			end
		end
		return false, "Item not in your bag"
	end
	return false, "Bad request"
end

function MetaService:Init()
	Remotes.MetaRequest.OnServerInvoke = function(player, action, arg)
		if not require(script.Parent.RateLimit)(player, "Meta", 0.3) then return false, "Slow down" end
		local ok, a, b, c = pcall(self.Request, self, player, action, arg)
		if not ok then warn("[MetaService] " .. tostring(a)) return false, "Error" end
		return a, b, c
	end
	DataService.ProfileLoaded.Event:Connect(function(player) self:Sync(player) end)
	for player in pairs(DataService.Profiles) do task.spawn(self.Sync, self, player) end
	-- boost timers: online time only, and (GameConfig.BoostTimersOnlyInSoloRuns) only during a solo run
	local RunState = RS:WaitForChild("RunState")
	local RUNNING = { Intermission = true, Wave = true, AugmentPick = true }
	local function ticking()
		if not GameConfig.BoostTimersOnlyInSoloRuns then return true end
		return RunState:GetAttribute("Mode") ~= "Lobby" and RUNNING[RunState:GetAttribute("State")] == true
			and RunState:GetAttribute("IsCoop") ~= true
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local tick = ticking()
			for _, p in ipairs(Players:GetPlayers()) do
				if p:GetAttribute("BoostsTicking") ~= tick then p:SetAttribute("BoostsTicking", tick) end
				local d = tick and DataService:GetData(p)
				if d then
					local changed = false
					for id, secs in pairs(d.Boosts) do
						if secs > 0 then
							d.Boosts[id] = math.max(0, secs - 1)
							changed = true
							if d.Boosts[id] == 0 then RunPlayerService:Sync(p) end
						end
					end
					if changed then
						for id in pairs(GameConfig.Potions) do p:SetAttribute("Boost_" .. id, math.floor(d.Boosts[id] or 0)) end
					end
				end
			end
		end
	end)
end

return MetaService
