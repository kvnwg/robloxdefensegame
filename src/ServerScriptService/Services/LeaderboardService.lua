-- LeaderboardService: lobby leaderboards (Data.Lobby.Leaderboards): rarest pull, highest wave, rebirths.
-- Values come from the live profiles (Stats.RarestPullN/RarestPullId, Stats.HighestWave, Rebirths).
-- Each board is an OrderedDataStore (key = UserId). Changed values are written every WriteSeconds and
-- when a profile is released; the top list is read every RefreshSeconds and merged with the players in
-- this server. If DataStores are unavailable (unpublished place / Studio without API access) the boards
-- show this server's players only.
-- Output for clients: ReplicatedStorage.Leaderboards attributes <BoardId> = JSON list of
--   { Rank, UserId, Name, Value, Text, Sub, Tier }, plus UpdatedAt (server time).
-- RarestPull values are integers: floor(log10(N) * 1000) * 1000 + item slot (items sorted by Id),
-- so the item can be named again from the stored value.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Util = RS.Shared:WaitForChild("Util")
local Lobby = require(Data:WaitForChild("Lobby"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))

local DataService = require(script.Parent.DataService)

local CFG = Lobby.Leaderboards
local LeaderboardService = {}

local folder
local stores = {}     -- [boardId] = OrderedDataStore
local useStores = false
local written = {}    -- [userId] = { [boardId] = value }
local names = {}      -- [userId] = display name
local dirty = false

-- stable item slots for the rarest-pull encoding
local slotOf, idOfSlot = {}, {}
do
	local ids = {}
	for _, it in ipairs(ItemCatalog.All) do table.insert(ids, it.Id) end
	table.sort(ids)
	for i, id in ipairs(ids) do
		slotOf[id] = i
		idOfSlot[i] = id
	end
end

local function valueFor(boardId, data)
	local stats = data.Stats or {}
	if boardId == "HighestWave" then
		return math.floor(tonumber(stats.HighestWave) or 0)
	elseif boardId == "Rebirths" then
		return math.floor(tonumber(data.Rebirths) or 0)
	elseif boardId == "RarestPull" then
		local n = tonumber(stats.RarestPullN) or 0
		if n < 1 then return 0 end
		return math.floor(math.log10(n) * 1000) * 1000 + (slotOf[stats.RarestPullId or ""] or 0)
	end
	return 0
end

local function describe(boardId, value)
	if boardId == "RarestPull" then
		local item = ItemCatalog.ById[idOfSlot[value % 1000] or ""]
		local n = item and item.Chance or 10 ^ (math.floor(value / 1000) / 1000)
		return NumberFormat.Odds(n), item and item.Name or "Unknown item", item and item.Rarity or nil
	elseif boardId == "HighestWave" then
		return "Wave " .. tostring(value), nil, nil
	end
	return tostring(value) .. (value == 1 and " rebirth" or " rebirths"), nil, nil
end

local function nameFor(userId)
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	if names[userId] then return names[userId] end
	local name = "Player " .. tostring(userId)
	if userId > 0 then
		local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
		if ok and n then name = n end
	end
	names[userId] = name
	return name
end

local function writePlayer(userId, data)
	if not useStores or userId <= 0 or not data then return end
	local w = written[userId] or {}
	written[userId] = w
	for _, b in ipairs(CFG.Boards) do
		local v = valueFor(b.Id, data)
		if v > 0 and w[b.Id] ~= v and stores[b.Id] then
			local ok, err = pcall(function() stores[b.Id]:SetAsync(tostring(userId), v) end)
			if ok then
				w[b.Id] = v
			else
				warn("[LeaderboardService] write " .. b.Id .. " failed: " .. tostring(err))
			end
		end
	end
end

local function readBoard(b)
	local entries, byId = {}, {}
	if useStores and stores[b.Id] then
		local ok, pages = pcall(function() return stores[b.Id]:GetSortedAsync(false, CFG.Top) end)
		if ok and pages then
			for _, e in ipairs(pages:GetCurrentPage()) do
				local uid = tonumber(e.key)
				if uid and not byId[uid] then
					local entry = { UserId = uid, Value = tonumber(e.value) or 0 }
					byId[uid] = entry
					table.insert(entries, entry)
				end
			end
		else
			warn("[LeaderboardService] read " .. b.Id .. " failed: " .. tostring(pages))
		end
	end
	-- this server's players are always shown with their newest values
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		local v = d and valueFor(b.Id, d) or 0
		if v > 0 then
			local e = byId[p.UserId]
			if e then
				e.Value = math.max(e.Value, v)
			else
				e = { UserId = p.UserId, Value = v }
				byId[p.UserId] = e
				table.insert(entries, e)
			end
		end
	end
	table.sort(entries, function(a, c) return a.Value > c.Value end)
	local out = {}
	for i = 1, math.min(CFG.Top, #entries) do
		local e = entries[i]
		local text, sub, tier = describe(b.Id, e.Value)
		table.insert(out, { Rank = i, UserId = e.UserId, Name = nameFor(e.UserId), Value = e.Value, Text = text, Sub = sub, Tier = tier })
	end
	folder:SetAttribute(b.Id, HttpService:JSONEncode(out))
end

function LeaderboardService:Refresh()
	dirty = false
	for _, b in ipairs(CFG.Boards) do
		local ok, err = pcall(readBoard, b)
		if not ok then warn("[LeaderboardService] " .. tostring(err)) end
	end
	folder:SetAttribute("UpdatedAt", workspace:GetServerTimeNow())
	folder:SetAttribute("Live", useStores)
end

function LeaderboardService:WriteAll()
	for _, p in ipairs(Players:GetPlayers()) do
		writePlayer(p.UserId, DataService:GetData(p))
	end
end

-- Ask for an early refresh (e.g. a new profile loaded); rate limited in the loop.
function LeaderboardService:MarkDirty()
	dirty = true
end

function LeaderboardService:Init()
	folder = RS:FindFirstChild("Leaderboards") or Instance.new("Folder")
	folder.Name = "Leaderboards"
	folder.Parent = RS

	if not DataService.MockMode then
		local ok, err = pcall(function()
			for _, b in ipairs(CFG.Boards) do
				stores[b.Id] = DataStoreService:GetOrderedDataStore(CFG.StorePrefix .. b.Id .. CFG.StoreVersion)
			end
		end)
		useStores = ok
		if not ok then warn("[LeaderboardService] OrderedDataStores unavailable: " .. tostring(err)) end
	end

	table.insert(DataService.BeforeRelease, function(player, data)
		local uid = player.UserId
		task.spawn(writePlayer, uid, data)
	end)
	DataService.ProfileLoaded.Event:Connect(function() dirty = true end)
	Players.PlayerRemoving:Connect(function(p)
		task.delay(5, function() written[p.UserId] = nil end)
	end)

	task.spawn(function()
		local nextRead, nextWrite, lastRead = os.clock() + 3, os.clock() + CFG.WriteSeconds, -math.huge
		while true do
			task.wait(1)
			local t = os.clock()
			if t >= nextWrite then
				nextWrite = t + CFG.WriteSeconds
				self:WriteAll()
			end
			-- reads only matter where the lobby boards exist
			if workspace:FindFirstChild("Lobby") and (t >= nextRead or (dirty and t - lastRead > 15)) then
				nextRead = t + CFG.RefreshSeconds
				lastRead = t
				self:Refresh()
			end
		end
	end)
end

return LeaderboardService
