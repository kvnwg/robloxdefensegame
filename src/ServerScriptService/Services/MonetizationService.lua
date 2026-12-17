-- MonetizationService (Phase 18): game passes and developer products (ids in Data.Monetization).
-- ProcessReceipt is idempotent: granted receipt ids are stored in the profile (ProcessedReceipts) and
-- the profile is saved before PurchaseGranted is returned. Pass ownership -> data.OwnedPasses[key].
-- Remotes.MonetizationRequest (RemoteFunction): ("TestGrant", key) Studio only, for items whose Id is still 0.
-- Auto Roll is free (RollService); old OwnedPasses.AutoRoll / AutoRollSeconds profile fields are ignored.
-- Player attributes: Pass_<key> = true, Revives (banked revives), Jackpots / MegaJackpots (stored jackpot spins,
-- profile Jackpots = { Jackpot = n, Mega = n }), VIP (Double Roll pass: chat tag on clients, a trail here).
-- ("UseJackpot", "Jackpot" | "Mega") queues one spin for the player's next roll (RollService:QueueJackpot).
-- ("CollectAll") with the Collect All pass (D31): pays every pile of the player's gold on the ground at once, between
-- waves only (CoinDropService:CollectFor); without the pass it is refused.
-- ("Prompt", key) opens the Roblox purchase prompt from the server, refused for a paid random item (Random in the
-- data) when PolicyService says the player's paid random items are restricted (attribute PaidRandomRestricted; set
-- the workspace attribute ForcePaidRandomRestricted in Studio to test it). TestGrant follows the same rule.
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
	local J = d.Jackpots or {}
	for tier, def in pairs(Monetization.Jackpots) do
		player:SetAttribute(def.Attr, J[tier] or 0)
	end
	local vip = false
	for key, p in pairs(Monetization.GamePasses) do
		if p.Vip and d.OwnedPasses and d.OwnedPasses[key] then vip = true end
	end
	if player:GetAttribute("VIP") ~= (vip or nil) then player:SetAttribute("VIP", vip or nil) end
end
MonetizationService.Sync = syncAttrs

-- VIP trail (Double Roll pass): a gold-to-white streak from the hips while the character moves.
local function vipTrail(character)
	local root = character and character:WaitForChild("HumanoidRootPart", 10)
	if not root or root:FindFirstChild("VipTrail") then return end
	local a0 = Instance.new("Attachment"); a0.Name = "VipTrailTop"; a0.Position = Vector3.new(0, 0.9, 0); a0.Parent = root
	local a1 = Instance.new("Attachment"); a1.Name = "VipTrailBottom"; a1.Position = Vector3.new(0, -0.9, 0); a1.Parent = root
	local t = Instance.new("Trail")
	t.Name = "VipTrail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = 0.45
	t.MinLength = 0.1
	t.LightEmission = 0.6
	t.FaceCamera = true
	t.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 64)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
	})
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	t.Parent = root
end
local function watchVip(player)
	local function apply()
		if player:GetAttribute("VIP") and player.Character then task.spawn(vipTrail, player.Character) end
	end
	player.CharacterAdded:Connect(function() task.defer(apply) end)
	player:GetAttributeChangedSignal("VIP"):Connect(apply)
	apply()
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

local function grant(player, key)
	local p = Monetization.Products[key]
	local d = DataService:GetData(player)
	if not p or not d then return false end
	local g = p.Grant
	if g.Kind == "Jackpot" and Monetization.Jackpots[g.Tier] then
		d.Jackpots = d.Jackpots or {}
		d.Jackpots[g.Tier] = (d.Jackpots[g.Tier] or 0) + (g.Amount or 1)
		syncAttrs(player)
	elseif g.Kind == "Potion" or g.Kind == "TraitRerolls" then
		require(script.Parent.MetaService):Grant(player, g)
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

-- Roblox paid random items policy: look it up once per player; unknown or failed counts as restricted (safe side)
local PolicyService = game:GetService("PolicyService")
local function checkPolicy(player)
	player:SetAttribute("PaidRandomRestricted", true)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	local restricted = not ok or type(info) ~= "table" or info.ArePaidRandomItemsRestricted == true
	if IS_STUDIO and workspace:GetAttribute("ForcePaidRandomRestricted") == true then restricted = true end
	if not ok then warn("[MonetizationService] policy lookup failed: " .. tostring(info)) end
	if player.Parent then player:SetAttribute("PaidRandomRestricted", restricted) end
end
local function blocked(player, entry)
	return entry ~= nil and entry.Random ~= nil and player:GetAttribute("PaidRandomRestricted") ~= false
end
local UNAVAILABLE = "Sorry, this item is unavailable in your region"

function MonetizationService:Request(player, action, arg)
	if action == "UseJackpot" and type(arg) == "string" and Monetization.Jackpots[arg] then
		return require(script.Parent.RollService):QueueJackpot(player, arg)
	end
	if action == "CollectAll" then
		if not MonetizationService:HasPass(player, "CollectAll") then return false, "Get the Collect All pass first" end
		return require(script.Parent.CoinDropService):CollectFor(player)
	end
	if action == "Prompt" and type(arg) == "string" then
		local entry, isPass = Monetization.Entry(arg)
		if not entry then return false, "Bad request" end
		if blocked(player, entry) then return false, UNAVAILABLE end
		if (entry.Id or 0) == 0 then return false, "Coming soon" end
		if isPass then
			MarketplaceService:PromptGamePassPurchase(player, entry.Id)
		else
			MarketplaceService:PromptProductPurchase(player, entry.Id)
		end
		return true
	end
	if action == "TestGrant" and IS_STUDIO and type(arg) == "string" then
		if blocked(player, (Monetization.Entry(arg))) then return false, UNAVAILABLE end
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
	Players.PlayerAdded:Connect(watchVip)
	for _, p in ipairs(Players:GetPlayers()) do watchVip(p) end
	Players.PlayerAdded:Connect(function(p) task.spawn(checkPolicy, p) end)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(checkPolicy, p) end
	if IS_STUDIO then -- re-check when the Studio test switch flips
		workspace:GetAttributeChangedSignal("ForcePaidRandomRestricted"):Connect(function()
			for _, p in ipairs(Players:GetPlayers()) do task.spawn(checkPolicy, p) end
		end)
	end
end

return MonetizationService
