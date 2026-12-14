-- AugmentService: run-long augments (Data.Augments). After every boss wave each player picks
-- 1 of GameConfig.AugmentChoices random augments (non-stackable ones they own are not offered).
-- Other services ask for the combined effect of a player's picks:
--   :Mult(player, effect) -> product of Params.Mult per pick   (1 if none)
--   :Sum(player, effect, param) -> sum of Params[param] per pick (0 if none)
--   :Has(player, effect)
--   :AnySum(effect, param) / :AnyHas(effect) -> across every player in the run
-- Picks are saved in solo checkpoints (Serialize / Restore).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Augments = require(Data:WaitForChild("Augments"))
local GameConfig = require(Data:WaitForChild("GameConfig"))

local Remotes = RS:WaitForChild("Remotes")

local AugmentService = {}
local picks = {}   -- [Player] = { [augId] = count }
local offers = {}  -- [Player] = { ids }
local rng = Random.new()
local pickedListeners = {}

function AugmentService:OnPicked(fn) table.insert(pickedListeners, fn) end

local function list(player) return picks[player] or {} end

function AugmentService:Count(player, augId) return list(player)[augId] or 0 end

function AugmentService:Mult(player, effect)
	local m = 1
	for id, n in pairs(list(player)) do
		local a = Augments.ById[id]
		if a and a.Effect == effect then m *= (a.Params.Mult or 1) ^ n end
	end
	return m
end

function AugmentService:ParamMult(player, effect, param)
	local m = 1
	for id, n in pairs(list(player)) do
		local a = Augments.ById[id]
		if a and a.Effect == effect then m *= (a.Params[param] or 1) ^ n end
	end
	return m
end

function AugmentService:Sum(player, effect, param)
	local v = 0
	for id, n in pairs(list(player)) do
		local a = Augments.ById[id]
		if a and a.Effect == effect then v += (a.Params[param] or 0) * n end
	end
	return v
end

function AugmentService:Has(player, effect)
	for id in pairs(list(player)) do
		local a = Augments.ById[id]
		if a and a.Effect == effect then return a end
	end
	return nil
end

function AugmentService:AnySum(effect, param)
	local v = 0
	for p in pairs(picks) do v += self:Sum(p, effect, param) end
	return v
end

function AugmentService:AnyHas(effect)
	for p in pairs(picks) do
		local a = self:Has(p, effect)
		if a then return a, p end
	end
	return nil
end

local function syncAttr(player)
	local names = {}
	for id, n in pairs(list(player)) do
		table.insert(names, n > 1 and (id .. "x" .. n) or id)
	end
	table.sort(names)
	player:SetAttribute("Augments", table.concat(names, ","))
end

local function rollOffer(player)
	local pool, total = {}, 0
	for _, a in ipairs(Augments.List) do
		if (a.Weight or 0) > 0 and (a.Stackable or AugmentService:Count(player, a.Id) == 0) then -- Weight 0 = retired
			table.insert(pool, a)
			total += a.Weight
		end
	end
	local chosen = {}
	for _ = 1, math.min(GameConfig.AugmentChoices, #pool) do
		local r = rng:NextNumber() * total
		for i, a in ipairs(pool) do
			r -= a.Weight
			if r <= 0 or i == #pool then
				table.insert(chosen, a.Id)
				total -= a.Weight
				table.remove(pool, i)
				break
			end
		end
	end
	return chosen
end

local function apply(player, id)
	local p = picks[player] or {}
	picks[player] = p
	p[id] = (p[id] or 0) + 1
	syncAttr(player)
	for _, fn in ipairs(pickedListeners) do task.spawn(fn, player, id) end
end

-- Offers augments to every player and yields until all picked (or the timer runs out).
-- isCurrent() lets the caller abort if the run ended meanwhile.
function AugmentService:OfferAll(isCurrent)
	local deadline = workspace:GetServerTimeNow() + GameConfig.AugmentPickSeconds
	for _, player in ipairs(Players:GetPlayers()) do
		offers[player] = rollOffer(player)
		Remotes.AugmentOffer:FireClient(player, offers[player], deadline)
	end
	while workspace:GetServerTimeNow() < deadline and isCurrent() do
		if next(offers) == nil then break end
		task.wait(0.25)
	end
	for player, ids in pairs(offers) do
		if player.Parent and #ids > 0 then apply(player, ids[rng:NextInteger(1, #ids)]) end
		Remotes.AugmentOffer:FireClient(player, nil, 0)
	end
	table.clear(offers)
end

function AugmentService:Pick(player, id)
	local ids = offers[player]
	if not ids or type(id) ~= "string" or not table.find(ids, id) then return end
	offers[player] = nil
	apply(player, id)
	Remotes.AugmentOffer:FireClient(player, nil, 0)
end

function AugmentService:Reset()
	table.clear(picks)
	table.clear(offers)
	for _, p in ipairs(Players:GetPlayers()) do syncAttr(p) end
end

function AugmentService:Serialize(player)
	local out = {}
	for id, n in pairs(list(player)) do out[id] = n end
	return out
end

function AugmentService:Restore(player, saved)
	for id, n in pairs(saved or {}) do
		if Augments.ById[id] then
			for _ = 1, n do apply(player, id) end
		end
	end
end

function AugmentService:Init()
	Remotes.AugmentPick.OnServerEvent:Connect(function(player, id) self:Pick(player, id) end)
	Players.PlayerRemoving:Connect(function(p)
		picks[p] = nil
		offers[p] = nil
	end)
end

return AugmentService
