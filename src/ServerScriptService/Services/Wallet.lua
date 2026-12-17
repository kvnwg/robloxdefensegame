-- Wallet (D17, user request 2026-12-15: "upgrades should be coins. not cash. theres not reliable source of cash"):
-- Coins are the game's one currency, kept in the profile (data.Coins) between runs. They come from kills, wave and
-- world clears, boss bounties, selling items, daily rewards, quests and the Lucky Spin, and they buy Dice and the
-- upgrade tree. Only a rebirth resets them. The balance is mirrored in the player attribute "Coins".
-- Infinite Coins (admin panel, D32): while the server-set player attribute AdminInfiniteCoins is true, spending never
-- takes anything and the Coins attribute holds Data.Admin.InfiniteCoins (every Coins label writes "∞", every price
-- check passes). The real balance stays saved underneath (kills still add to it) and shows again when it goes off.
local RS = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local Admin = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Admin"))

local Wallet = {}
local INF = Admin.InfiniteCoins or 1e300

local function infinite(player)
	return player:GetAttribute("AdminInfiniteCoins") == true
end

local function mirror(player, d)
	player:SetAttribute("Coins", infinite(player) and INF or math.floor(tonumber(d.Coins) or 0))
end

function Wallet.Get(player): number
	if infinite(player) then return INF end
	local d = DataService:GetData(player)
	return d and (tonumber(d.Coins) or 0) or 0
end

-- The saved balance, also while Infinite Coins is on.
function Wallet.Real(player): number
	local d = DataService:GetData(player)
	return d and (tonumber(d.Coins) or 0) or 0
end

-- Infinite Coins on / off (admin panel; AdminService checks who asks).
function Wallet.SetInfinite(player, on: boolean)
	player:SetAttribute("AdminInfiniteCoins", on == true or nil)
	Wallet.Sync(player)
end

function Wallet.IsInfinite(player): boolean
	return infinite(player)
end

-- Adds whole Coins; returns the amount added (0 for bad amounts or before the profile has loaded).
function Wallet.Add(player, amount: number): number
	local d = DataService:GetData(player)
	amount = tonumber(amount) or 0
	if not d or amount ~= amount or amount == math.huge or amount < 1 then return 0 end
	amount = math.floor(amount)
	d.Coins = (tonumber(d.Coins) or 0) + amount
	d.TotalCoinsEarned = (tonumber(d.TotalCoinsEarned) or 0) + amount
	mirror(player, d)
	return amount
end

-- Takes `amount` Coins if the player has them. Returns true when paid.
function Wallet.Spend(player, amount: number): boolean
	local d = DataService:GetData(player)
	if not d or type(amount) ~= "number" or amount ~= amount or amount < 0 or amount == math.huge then return false end
	if infinite(player) then mirror(player, d) return true end -- Infinite Coins: paid, nothing taken
	if (tonumber(d.Coins) or 0) < amount then return false end
	d.Coins -= amount
	mirror(player, d)
	return true
end

-- Sets the balance (rebirth reset, Studio debug).
function Wallet.Set(player, amount: number)
	local d = DataService:GetData(player)
	if not d then return end
	d.Coins = math.max(0, math.floor(tonumber(amount) or 0))
	mirror(player, d)
end

function Wallet.Sync(player)
	local d = DataService:GetData(player)
	if d then mirror(player, d) end
end

-- One-time move of the old Cash balance into Coins (profiles from before D17).
function Wallet.Migrate(player)
	local d = DataService:GetData(player)
	if not d then return end
	if d.Cash ~= nil then
		d.Coins = (tonumber(d.Coins) or 0) + math.max(0, math.floor(tonumber(d.Cash) or 0))
		d.Cash = nil
	end
	if d.TotalCashEarned ~= nil then
		d.TotalCoinsEarned = (tonumber(d.TotalCoinsEarned) or 0) + (tonumber(d.TotalCashEarned) or 0)
		d.TotalCashEarned = nil
	end
	mirror(player, d)
end

return Wallet
