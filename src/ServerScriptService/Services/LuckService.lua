-- LuckService: Total Luck and other per-player numbers that depend on permanent progress.
-- Solo: die x upgrade tree x rebirths x Index bonus x potions x run bonuses.
-- Co-op (RunState.IsCoop): the world's CoopPreset replaces all personal boosts (D5).
-- Potions that monsters drop (RunBuffService) count in solo and in co-op: they are run bonuses, not personal boosts.

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Dice = require(Data:WaitForChild("Dice"))
local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local RebirthStats = require(Data:WaitForChild("RebirthStats"))
local Monetization = require(Data:WaitForChild("Monetization"))

local DataService = require(script.Parent.DataService)
local RunBuffService = require(script.Parent.RunBuffService) -- dropped potions (solo and co-op)

local RunState = RS:WaitForChild("RunState")

local LuckService = {}

local function isCoop()
	return RunState:GetAttribute("IsCoop") == true
end

local function world()
	local order = RunState:GetAttribute("WorldOrder") or 1
	return Worlds.List[order] or Worlds.List[1]
end

-- Rebirth Stats effect (Data.RebirthStats): PerLevel * level from data.RebirthStats; 0 in co-op (D5).
function LuckService:RebirthStat(player, statId: string): number
	if isCoop() then return 0 end
	local data = DataService:GetData(player)
	local lv = data and type(data.RebirthStats) == "table" and tonumber(data.RebirthStats[statId]) or 0
	return RebirthStats.Effect(statId, lv)
end

-- Hexes owned in an upgrade tree branch, from the profile (solo) or the world's co-op preset
-- (CoopPreset.UpgradeLevels is written in old 50-level-tree levels; converted with HexesFromLegacy).
function LuckService:UpgradeLevel(player, nodeId: string): number
	if isCoop() then
		local preset = world().CoopPreset
		local old = preset and preset.UpgradeLevels and preset.UpgradeLevels[nodeId] or 0
		return UpgradeTree.HexesFromLegacy(nodeId, old)
	end
	if typeof(player) ~= "Instance" then return 0 end
	local data = DataService:GetData(player)
	return data and data.Upgrades and data.Upgrades[nodeId] or 0
end

-- Branch total (e.g. 0.6 = +60%) for a player. Solo only; co-op uses the preset (0 for new branches).
function LuckService:UpgradeValue(player, nodeId: string): number
	return UpgradeTree.Total(nodeId, self:UpgradeLevel(player, nodeId))
end

local function upgradeValue(player, nodeId)
	return LuckService:UpgradeValue(player, nodeId)
end

-- Waves cleared in this run, 0 outside runs (WaveSlots below, and the castle's size, Services.CastleService): RunState Wave, less the one being fought;
-- a CONTINUE from the wave-50 checkpoint (Wave 50) has 2, an admin start at wave 60 (Wave 59) has 2. 0 outside runs.
-- The wave gamble (Services.WaveGamble): while a jump is on, the waves jumped over aren't cleared, so the wave it was
-- pressed after counts (RunState GambleFrom) until the wave jumped to is beaten. A lost one moves the run back: RunState
-- WavePeak keeps the highest wave it cleared, so the run keeps its slots.
function LuckService:WavesCleared(): number
	if RunState:GetAttribute("Mode") ~= "Run" then return 0 end
	local cleared = (tonumber(RunState:GetAttribute("Wave")) or 0) - (RunState:GetAttribute("WaveLive") == true and 1 or 0)
	if (tonumber(RunState:GetAttribute("GambleWave")) or 0) > 0 then cleared = tonumber(RunState:GetAttribute("GambleFrom")) or 0 end
	return math.max(cleared, tonumber(RunState:GetAttribute("WavePeak")) or 0)
end

-- Run slots (user request 2026-12-18): 1 more turret and 1 more structure for every Limits.WaveStep (25) waves
-- cleared in this run, at most Limits.WaveSlotsMax (3).
function LuckService:WaveSlots(): number
	local L = GameConfig.Placement.Limits
	local step = tonumber(L.WaveStep) or 0
	if step <= 0 then return 0 end
	return math.clamp(math.floor(self:WavesCleared() / step), 0, tonumber(L.WaveSlotsMax) or 3)
end

-- Placement limits (GameConfig.Placement.Limits): returns maxTurrets, maxStructures.
function LuckService:PlaceLimits(player)
	local L = GameConfig.Placement.Limits
	local rebirths
	if isCoop() then
		local preset = world().CoopPreset
		rebirths = preset and preset.Rebirths or 0
	else
		local data = DataService:GetData(player)
		rebirths = data and data.Rebirths or 0
	end
	local extra = self:WaveSlots()
	return L.BaseTurrets + L.TurretsPerRebirth * rebirths + extra,
		L.BaseStructures + math.floor(rebirths / L.StructureRebirthStep) + extra
end

-- Product of one boost field (GameConfig.Potions: LuckMult, CoinMult, RevealMult, MutationMult) over the
-- player's active potions. Solo only: co-op ignores personal boosts (D5).
function LuckService:BoostMult(player, field: string): number
	if isCoop() then return 1 end
	local data = DataService:GetData(player)
	if not data then return 1 end
	local mult = 1
	for id, def in pairs(GameConfig.Potions) do
		if def[field] and (data.Boosts[id] or 0) > 0 then mult *= def[field] end
	end
	return mult
end

-- Luck before the roll chain. runMult = run-only bonuses (augments).
function LuckService:GetLuck(player, runMult: number?): number
	runMult = (runMult or 1) * RunBuffService:Mult(player, "LuckMult") -- x a dropped Luck potion (co-op too)
	if isCoop() then
		local preset = world().CoopPreset
		return (preset and preset.Luck or 1) * runMult
	end
	local data = DataService:GetData(player)
	if not data then return runMult end
	local die = Dice.ById[data.EquippedDie] or Dice.ById[Dice.Start] or Dice.List[1] -- unknown: the start die, as on a load
	local luck = die.Luck
	luck *= 1 + upgradeValue(player, "Luck")
	luck *= 1 + GameConfig.Rebirth.LuckPerRebirth * (data.Rebirths or 0)
	luck *= data.IndexLuckMult or 1                 -- Phase 6 Index rewards
	luck *= 1 + self:RebirthStat(player, "Luck")      -- Rebirth Stats
	luck *= self:BoostMult(player, "LuckMult") -- Luck / Super Luck potions
	luck *= Monetization.PassMult(data.OwnedPasses, "LuckMult") -- 1.5x / 3x Luck passes, VIP (Double Roll) 1.5x
	return luck * runMult
end

-- Seconds per roll (reveal pacing and min time between rolls).
function LuckService:RevealSeconds(player): number
	local node = UpgradeTree.ById.RollSpeed
	local mult = math.max(node.MinMultiplier or 0.3, 1 - upgradeValue(player, "RollSpeed"))
	local data = DataService:GetData(player)
	if data then mult *= Monetization.PassMult(data.OwnedPasses, "RevealMult") end -- 2x Roll Speed pass (stacks)
	mult *= self:BoostMult(player, "RevealMult") -- Speed potion (solo)
	mult *= RunBuffService:Mult(player, "RevealMult") -- a dropped Roll Speed potion (solo and co-op)
	return GameConfig.Reveal.BaseSeconds * mult
end

function LuckService:InventorySlots(player): number
	local slots = GameConfig.Run.BaseInventorySlots + upgradeValue(player, "Storage")
	local data = DataService:GetData(player)
	local pass = data and data.OwnedPasses and data.OwnedPasses.ExtraSlots and 20 or 0 -- +20 Slots pass
	return slots + pass
end

-- Wave Bonus (D17; was Starting Coins): extra Coins for every wave cleared, from the upgrade tree branch and the
-- Rebirth Stat (both keep the id "StartingCoins" for saves). Solo only.
function LuckService:WaveBonusMult(player): number
	return (1 + upgradeValue(player, "StartingCoins")) * (1 + self:RebirthStat(player, "StartingCoins"))
end

-- Coins earned multiplier (D17; was the Cash multiplier): Coins upgrade branch ("Money") x rebirths x Rebirth Stat
-- (id "Cash") x Coin passes (2x Coins, VIP; Monetization CoinMult) x Coin potion (solo); co-op uses the preset Money
-- level only.
function LuckService:CoinMultiplier(player): number
	local mult = 1 + upgradeValue(player, "Money")
	if isCoop() then return mult end
	local data = DataService:GetData(player)
	if not data then return mult end
	mult *= 1 + GameConfig.Rebirth.CoinsPerRebirth * (data.Rebirths or 0)
	mult *= 1 + self:RebirthStat(player, "Cash") -- Rebirth Stats "Coins"
	mult *= Monetization.PassMult(data.OwnedPasses, "CoinMult") -- 2x Coins pass, VIP (Double Roll) 1.5x
	mult *= self:BoostMult(player, "CoinMult") -- Coin potion
	return mult
end

-- Extra walk / sprint speed in studs per second (WalkSpeed branch). Clients read the WalkBonus attribute.
function LuckService:WalkBonus(player): number
	return upgradeValue(player, "WalkSpeed")
end

return LuckService
