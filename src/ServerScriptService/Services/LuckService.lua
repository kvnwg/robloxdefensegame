-- LuckService: Total Luck and other per-player numbers that depend on permanent progress.
-- Solo: die x upgrade tree x rebirths x Index bonus x potions x run bonuses.
-- Co-op (RunState.IsCoop): the world's CoopPreset replaces all personal boosts (D5).

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Dice = require(Data:WaitForChild("Dice"))
local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))

local DataService = require(script.Parent.DataService)

local RunState = RS:WaitForChild("RunState")

local LuckService = {}

local function isCoop()
	return RunState:GetAttribute("IsCoop") == true
end

local function world()
	local order = RunState:GetAttribute("WorldOrder") or 1
	return Worlds.List[order] or Worlds.List[1]
end

-- Upgrade level, from the profile (solo) or the world's co-op preset.
function LuckService:UpgradeLevel(player, nodeId: string): number
	if isCoop() then
		local preset = world().CoopPreset
		return preset and preset.UpgradeLevels and preset.UpgradeLevels[nodeId] or 0
	end
	local data = DataService:GetData(player)
	return data and data.Upgrades[nodeId] or 0
end

local function upgradeValue(player, nodeId)
	local node = UpgradeTree.ById[nodeId]
	return node and node.PerLevel * LuckService:UpgradeLevel(player, nodeId) or 0
end

-- Luck before the roll chain. runMult = run-only bonuses (augments, run upgrades).
function LuckService:GetLuck(player, runMult: number?): number
	runMult = runMult or 1
	if isCoop() then
		local preset = world().CoopPreset
		return (preset and preset.Luck or 1) * runMult
	end
	local data = DataService:GetData(player)
	if not data then return runMult end
	local die = Dice.ById[data.EquippedDie] or Dice.List[1]
	local luck = die.Luck
	luck *= 1 + upgradeValue(player, "Luck")
	luck *= 1 + GameConfig.Rebirth.LuckPerRebirth * (data.Rebirths or 0)
	luck *= data.IndexLuckMult or 1                 -- Phase 6 Index rewards
	if (data.Boosts.Luck2x or 0) > 0 then luck *= 2 end -- potions
	return luck * runMult
end

-- Seconds per roll (reveal pacing and min time between rolls).
function LuckService:RevealSeconds(player): number
	local node = UpgradeTree.ById.RollSpeed
	local mult = math.max(node.MinMultiplier or 0.3, 1 - node.PerLevel * self:UpgradeLevel(player, "RollSpeed"))
	local data = DataService:GetData(player)
	if data and data.OwnedPasses and data.OwnedPasses.QuickRoll then mult *= 0.5 end -- Quick Roll pass (stacks)
	return GameConfig.Reveal.BaseSeconds * mult
end

function LuckService:InventorySlots(player): number
	local slots = GameConfig.Run.BaseInventorySlots + 5 * self:UpgradeLevel(player, "Storage")
	local data = DataService:GetData(player)
	local pass = data and data.OwnedPasses and data.OwnedPasses.ExtraSlots and 20 or 0 -- +20 Slots pass
	return slots + pass
end

function LuckService:StartingCoins(player): number
	return GameConfig.Run.StartingCoins + 100 * self:UpgradeLevel(player, "StartingCoins")
end

-- Cash earned multiplier: Money upgrade x rebirths x 2x Cash pass (solo); co-op uses the preset Money level only.
function LuckService:CashMultiplier(player): number
	local mult = 1 + upgradeValue(player, "Money")
	if isCoop() then return mult end
	local data = DataService:GetData(player)
	if not data then return mult end
	mult *= 1 + GameConfig.Rebirth.CashPerRebirth * (data.Rebirths or 0)
	if data.OwnedPasses and data.OwnedPasses.DoubleCash then mult *= 2 end -- Phase 18
	return mult
end

return LuckService
