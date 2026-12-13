-- MonetizationService (Phase 18): game passes and developer products (ids in Data.Monetization).
-- ProcessReceipt is idempotent: granted receipt ids are stored in the profile (ProcessedReceipts) and
-- the profile is saved before PurchaseGranted is returned. Pass ownership -> data.OwnedPasses[key].
-- Remotes.MonetizationRequest (RemoteFunction): ("ToggleAutoRoll") with the AutoRoll pass,
-- ("TestGrant", key) Studio only, for items whose Id is still 0.
-- Player attributes: Pass_<key> = true, Revives (banked revives), AutoRollOn.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Monetization = require(RS.Shared.Data:WaitForChild("Monetization"))

local DataService = require(script.Parent.DataService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local ProgressionService = require(script.Parent.ProgressionService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")
local IS_STUDIO = RunService:IsStudio()

local MonetizationService = {}
local productById = {}
for key, p in pairs(Monetization.Products) do if p.Id ~= 0 then productById[p.Id] = key end end
local passById = {}
for key, p in pairs(Monetization.GamePasses) do if p.Id ~= 0 then passById[p.Id] = key end end

function MonetizationService:HasPass(player, key)
	local d = DataService:GetData(player)
	return d ~= nil and d.OwnedPasses ~= nil and d.OwnedPasses[key] == true
end

local function syncAttrs(player)
	local d = DataService:GetData(player)
	if not d then return end
	for key in pairs(Monetization.GamePasses) do
		player:SetAttribute("Pass_" .. key, (d.OwnedPasses and d.OwnedPasses[key]) or nil)
	end
	player:SetAttribute("Revives", d.Revives or 0)
end

local function setPass(player, key)
	local d = DataService:GetData(player)
	if not d then return end
	d.OwnedPasses = d.OwnedPasses or {}
	d.OwnedPasses[key] = true
	syncAttrs(player)
	RunPlayerService:Sync(player) -- slots / reveal speed
	ProgressionService:Send(player)
end

-- Applies banked Auto Roll time to the player's current run.
local function applyAutoRoll(player)
	local d = DataService:GetData(player)
	local st = RunPlayerService:Get(player)
	local state = RunState:GetAttribute("State")
	if not d or not st or (d.AutoRollSeconds or 0) <= 0 or (state ~= "Intermission" and state ~= "Wave") then return end
	local now = workspace:GetServerTimeNow()
	st.AutoRollUntil = math.max(now, st.AutoRollUntil) + d.AutoRollSeconds
	d.AutoRollSeconds = 0
	player:SetAttribute("AutoRollUntil", st.AutoRollUntil)
end

local function grant(player, key)
	local p = Monetization.Products[key]
	local d = DataService:GetData(player)
	if not p or not d then return false end
	local g = p.Grant
	if g.Kind == "Potion" or g.Kind == "TraitRerolls" then
		require(script.Parent.MetaService):Grant(player, g)
	elseif g.Kind == "AutoRoll" then
		d.AutoRollSeconds = (d.AutoRollSeconds or 0) + g.Seconds
		applyAutoRoll(player)
	elseif g.Kind == "Revive" then
		d.Revives = (d.Revives or 0) + 1
		syncAttrs(player)
	end
	return true
end

-- Revive tokens: RunManager calls this when every player is dead (D7). Returns true if a revive was used.
function MonetizationService:ConsumeRevive()
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d and (d.Revives or 0) > 0 then
			d.Revives -= 1
			syncAttrs(p)
			return true, p
		end
	end
	return false
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local d = DataService:GetData(player)
	if not d then return Enum.ProductPurchaseDecision.NotProcessedYet end
	d.ProcessedReceipts = d.ProcessedReceipts or {}
	if table.find(d.ProcessedReceipts, info.PurchaseId) then return Enum.ProductPurchaseDecision.PurchaseGranted end
	local key = productById[info.ProductId]
	if not key then
		warn("[MonetizationService] Unknown product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not grant(player, key) then return Enum.ProductPurchaseDecision.NotProcessedYet end
	table.insert(d.ProcessedReceipts, info.PurchaseId)
	while #d.ProcessedReceipts > Monetization.MaxStoredReceipts do table.remove(d.ProcessedReceipts, 1) end
	if not DataService:SaveNow(player) then
		warn("[MonetizationService] Save after purchase failed; Roblox will retry the receipt")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function checkPasses(player)
	local d = DataService:GetData(player)
	if not d then return end
	d.OwnedPasses = d.OwnedPasses or {}
	for key, p in pairs(Monetization.GamePasses) do
		if p.Id ~= 0 and not d.OwnedPasses[key] then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, p.Id)
			if ok and owns then d.OwnedPasses[key] = true end
		end
	end
	syncAttrs(player)
	RunPlayerService:Sync(player)
end

function MonetizationService:Request(player, action, arg)
	if action == "ToggleAutoRoll" then
		if not self:HasPass(player, "AutoRoll") then return false, "Needs the Auto Roll pass" end
		player:SetAttribute("AutoRollOn", not player:GetAttribute("AutoRollOn") or nil)
		return true, player:GetAttribute("AutoRollOn") and "Auto Roll ON" or "Auto Roll OFF"
	elseif action == "TestGrant" and IS_STUDIO and type(arg) == "string" then
		if Monetization.GamePasses[arg] then setPass(player, arg) return true, "Test: pass granted" end
		if Monetization.Products[arg] then
			return grant(player, arg), "Test: " .. Monetization.Products[arg].Name .. " granted"
		end
	end
	return false, "Bad request"
end

function MonetizationService:Init()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = passById[passId]
		if purchased and key then setPass(player, key) end
	end)
	Remotes.MonetizationRequest.OnServerInvoke = function(player, action, arg)
		if not require(script.Parent.RateLimit)(player, "Monetization", 0.3) then return false, "Slow down" end
		local ok, a, b = pcall(self.Request, self, player, action, arg)
		if not ok then warn("[MonetizationService] " .. tostring(a)) return false, "Error" end
		return a, b
	end
	DataService.ProfileLoaded.Event:Connect(function(p) task.spawn(checkPasses, p) end)
	for p in pairs(DataService.Profiles) do task.spawn(checkPasses, p) end
	-- banked Auto Roll time is used when a run starts
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		if RunState:GetAttribute("State") == "Intermission" then
			for _, p in ipairs(Players:GetPlayers()) do applyAutoRoll(p) end
		end
	end)
end

return MonetizationService
