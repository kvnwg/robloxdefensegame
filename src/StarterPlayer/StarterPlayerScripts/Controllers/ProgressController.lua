-- ProgressController (Luxury pass 5): client copy of the progress snapshot (daily streak, quests,
-- achievements, titles, roll skins) from Remotes.ProgressUpdate, plus:
--   * ProgressController.Request(action, arg) -> ok, message (Remotes.ProgressRequest; updates the snapshot)
--   * ProgressController.Get(), .Changed, .ResetIn() (seconds until the next UTC day)
--   * ProgressController.RewardText(rewards, cashMult) / StyleTitle(label, title) shared by the panels
--   * animates every "TitleShimmer" tagged title label (server title tags and panel previews)
--   * opens the daily calendar once on join when a reward is waiting (lobby only, Data.DailyRewards.AutoPopup)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Data = ReplicatedStorage.Shared.Data
local DailyRewards = require(Data.DailyRewards)
local Titles = require(Data.Titles)
local GameConfig = require(Data.GameConfig)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local player = Players.LocalPlayer
local snapshot = {}
local receivedAt = os.clock()
local changed = Instance.new("BindableEvent")

local ProgressController = {}
ProgressController.Changed = changed.Event

local function set(snap)
	if type(snap) == "table" then
		snapshot = snap
		receivedAt = os.clock()
		changed:Fire(snapshot)
	end
end

function ProgressController.Get()
	return snapshot
end

function ProgressController.ResetIn()
	return math.max(0, (tonumber(snapshot.ResetIn) or 0) - (os.clock() - receivedAt))
end

function ProgressController.Request(action, arg)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProgressRequest")
	local okCall, ok, msg, snap = pcall(remote.InvokeServer, remote, action, arg)
	if not okCall then
		return false, "Connection error"
	end
	set(snap)
	return ok, msg
end

-- "+600 Coins  +1 Trait Reroll" for a reward list (Coins x coinMult, like the server).
function ProgressController.RewardText(rewards, coinMult, sep)
	local parts = {}
	for _, r in ipairs(rewards or {}) do
		local n = math.floor(tonumber(r.Amount) or 0)
		if r.Kind == "Coins" or r.Kind == "Cash" then
			table.insert(parts, "+" .. NumberFormat.Short(math.floor(n * (coinMult or 1))) .. " Coins")
		elseif r.Kind == "TraitRerolls" then
			table.insert(parts, "+" .. n .. (n == 1 and " Reroll" or " Rerolls"))
		elseif r.Kind == "Potion" then
			local p = GameConfig.Potions and GameConfig.Potions[r.PotionId]
			table.insert(parts, "+" .. n .. " " .. (p and p.Name or "Potion") .. (n == 1 and "" or "s"))
		elseif r.Kind == "SpinTicket" then
			table.insert(parts, "+" .. n .. (n == 1 and " Lucky Spin" or " Lucky Spins"))
		elseif r.Kind == "FreeRebirth" then
			table.insert(parts, n > 1 and (n .. " FREE REBIRTHS") or "FREE REBIRTH")
		end
	end
	return table.concat(parts, sep or "  ")
end

-- Data.Icons key for a reward.
function ProgressController.RewardIcon(r)
	if not r then return "Gift" end
	if r.Kind == "Potion" then
		local p = GameConfig.Potions and GameConfig.Potions[r.PotionId]
		return p and p.Icon or "Potion"
	end
	return ((r.Kind == "Coins" or r.Kind == "Cash") and "Coin") or (r.Kind == "TraitRerolls" and "Reroll") or (r.Kind == "SpinTicket" and "SpinTicket")
		or (r.Kind == "FreeRebirth" and "FreeRebirth") or "Gift"
end

-- Short name of one reward ("Speed Potion", "Lucky Spins", "Free Rebirth")
function ProgressController.RewardName(r)
	if not r then return "" end
	if r.Kind == "Potion" then
		local p = GameConfig.Potions and GameConfig.Potions[r.PotionId]
		return p and p.Name or "Potion"
	end
	return ({ Coins = "Coins", Cash = "Coins", TraitRerolls = "Trait Rerolls", SpinTicket = "Lucky Spins", FreeRebirth = "Free Rebirth" })[r.Kind] or "Reward"
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(90, 255, 120)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 220, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 80)),
})

-- Styles a TextLabel like the server's head tag for a Data.Titles entry (nil = plain muted text).
function ProgressController.StyleTitle(label, title)
	for _, c in ipairs(label:GetChildren()) do
		if c:IsA("UIGradient") then c:Destroy() end
	end
	CollectionService:RemoveTag(label, "TitleShimmer")
	if not title then return end
	label.Text = title.Text
	label.TextColor3 = Color3.new(1, 1, 1)
	local style = title.Style or "Plain"
	if style == "Plain" or style == "Glow" then
		label.TextColor3 = title.Color or Color3.new(1, 1, 1)
	else
		local g = Instance.new("UIGradient")
		local cs = title.Colors or { title.Color or Color3.new(1, 1, 1), Color3.new(1, 1, 1) }
		if style == "Rainbow" then
			g.Color = RAINBOW
		elseif style == "Shimmer" then
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, cs[1]), ColorSequenceKeypoint.new(0.5, cs[2] or cs[1]), ColorSequenceKeypoint.new(1, cs[1]),
			})
		else
			g.Color = ColorSequence.new(cs[1], cs[2] or cs[1])
		end
		g.Parent = label
		if style == "Shimmer" or style == "Rainbow" then
			CollectionService:AddTag(label, "TitleShimmer")
		end
	end
end

function ProgressController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("ProgressUpdate").OnClientEvent:Connect(set)
	task.spawn(function()
		player:GetAttribute("DataLoaded")
		for _ = 1, 30 do
			if player:GetAttribute("DataLoaded") then break end
			task.wait(0.5)
		end
		ProgressController.Request("Get")
	end)

	-- shimmer / rainbow titles: slide the gradient across the text
	local speed = (Titles.Tag.ShimmerSpeed or 90) / 360
	RunService.RenderStepped:Connect(function()
		local x = ((os.clock() * speed) % 2) - 1
		for _, label in ipairs(CollectionService:GetTagged("TitleShimmer")) do
			local g = label:FindFirstChildOfClass("UIGradient")
			if g then g.Offset = Vector2.new(x, 0) end
		end
	end)

	-- daily calendar popup on join (lobby only)
	if DailyRewards.AutoPopup then
		task.spawn(function()
			-- not under the loading screen (its reveal glides over the lobby): count from when it is gone
			local waitUntil = os.clock() + 25
			while player:GetAttribute("LoadingDone") ~= true and os.clock() < waitUntil do
				task.wait(0.25)
			end
			task.wait(DailyRewards.AutoPopupDelay or 4)
			for _ = 1, 20 do
				if player:GetAttribute("DailyClaimable") ~= nil then break end
				task.wait(0.5)
			end
			local runState = ReplicatedStorage:FindFirstChild("RunState")
			if player:GetAttribute("DailyClaimable") == true and runState and runState:GetAttribute("Mode") ~= "Run" then
				local ok, menu = pcall(require, script.Parent.ProgressMenuController)
				if ok and menu.Open then menu.Open("Daily") end
			end
		end)
	end
end

return ProgressController
