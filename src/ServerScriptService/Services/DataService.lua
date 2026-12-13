-- DataService: loads, autosaves and releases each player's permanent profile.
-- Session locking: a profile is locked to one server (JobId) while in use, so two
-- servers can never both write the same player's data. All DataStore calls retry
-- with backoff. If DataStores are unavailable (unpublished place or Studio API
-- access off) it falls back to an in-memory store so Studio playtests still work.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Template = require(script.Parent.ProfileTemplate)

local STORE_NAME = "PlayerProfiles_v1"
local KEY_PREFIX = "User_"          -- fixed pattern so RTBF deletion can find it
local AUTOSAVE_SECONDS = 60
local LOCK_STALE_SECONDS = 300      -- a lock older than this is from a dead server
local LOAD_ATTEMPTS = 8             -- tries while another server holds the lock
local LOAD_RETRY_SECONDS = 4
local REQUEST_RETRIES = 5
local MAX_RECEIPTS = 100

local DataService = {}
DataService.Profiles = {}  -- [Player] = profile
DataService.MockMode = false
DataService.ProfileLoaded = Instance.new("BindableEvent")

local jobId = game.JobId ~= "" and game.JobId or ("Studio-" .. HttpService:GenerateGUID(false))
local store
local mockStore = {}  -- key -> stored value (MockMode only)

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = deepCopy(v) end
	return c
end

-- Fill keys from the template that the saved data is missing.
local function reconcile(data, template)
	for k, v in pairs(template) do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

-- Run fn with retries and exponential backoff. Returns ok, result.
local function withRetries(label, fn)
	local lastErr
	for attempt = 1, REQUEST_RETRIES do
		local ok, result = pcall(fn)
		if ok then return true, result end
		lastErr = result
		warn(("[DataService] %s failed (try %d/%d): %s"):format(label, attempt, REQUEST_RETRIES, tostring(result)))
		task.wait(math.min(2 ^ attempt, 16))
	end
	return false, lastErr
end

-- UpdateAsync, or the in-memory equivalent in MockMode.
local function update(key, userId, transform)
	if DataService.MockMode then
		local new = transform(deepCopy(mockStore[key]))
		if new ~= nil then mockStore[key] = deepCopy(new) end
		return true, new
	end
	return withRetries("UpdateAsync " .. key, function()
		return store:UpdateAsync(key, function(old)
			local new = transform(old)
			if new == nil then return nil end -- cancel write
			return new, { userId }
		end)
	end)
end

local function detectMode()
	if game.GameId == 0 then
		DataService.MockMode = true
		warn("[DataService] Place is not published: using in-memory saves (data resets each playtest).")
		return
	end
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(STORE_NAME)
		store:GetAsync(KEY_PREFIX .. "0")
	end)
	if not ok then
		DataService.MockMode = true
		warn("[DataService] DataStores unavailable (" .. tostring(err) .. "). Using in-memory saves. In Studio, turn on Game Settings > Security > Enable Studio Access to API Services.")
	end
end

local function loadProfile(player)
	local key = KEY_PREFIX .. player.UserId
	for attempt = 1, LOAD_ATTEMPTS do
		local lockedElsewhere = false
		local ok, saved = update(key, player.UserId, function(old)
			old = old or { Data = nil, Lock = nil }
			local lock = old.Lock
			if lock and lock.JobId ~= jobId and os.time() - (lock.Time or 0) < LOCK_STALE_SECONDS then
				lockedElsewhere = true
				return nil
			end
			old.Lock = { JobId = jobId, Time = os.time() }
			return old
		end)
		if not ok then
			return nil, "DataStore error"
		end
		if not lockedElsewhere and saved then
			local data = saved.Data or deepCopy(Template)
			reconcile(data, Template)
			if data.Stats.FirstJoin == 0 then data.Stats.FirstJoin = os.time() end
			return { Data = data, Key = key, UserId = player.UserId, JoinedAt = os.clock(), Released = false }
		end
		if not player:IsDescendantOf(Players) then return nil, "left" end
		task.wait(LOAD_RETRY_SECONDS)
	end
	return nil, "locked"
end

-- Writes the profile. release = true also clears the lock.
-- Returns "ok", "error" (DataStore failed, will retry next save) or
-- "lost" (another server owns the lock; nothing was written).
local function saveProfile(profile, release)
	if profile.Released then return "ok" end
	if release then profile.Releasing = true elseif profile.Releasing then return "ok" end
	local lostLock = false
	local ok = update(profile.Key, profile.UserId, function(old)
		if profile.Releasing and not release then return nil end -- a release is in flight: cancel this write
		old = old or {}
		if old.Lock and old.Lock.JobId ~= jobId then
			lostLock = true
			return nil
		end
		old.Data = profile.Data
		old.Lock = (not release) and { JobId = jobId, Time = os.time() } or nil
		return old
	end)
	if release then profile.Released = true end
	if lostLock then
		warn("[DataService] Lost session lock for " .. profile.Key .. "; not saving.")
		return "lost"
	end
	return ok and "ok" or "error"
end

local function onPlayerAdded(player)
	local profile, reason = loadProfile(player)
	if not profile then
		if reason ~= "left" then
			player:Kick(reason == "locked"
				and "Your data is still in use on another server. Please rejoin in a moment."
				or "Could not load your data. Please rejoin.")
		end
		return
	end
	if not player:IsDescendantOf(Players) then
		saveProfile(profile, true)
		return
	end
	DataService.Profiles[player] = profile
	player:SetAttribute("DataLoaded", true)
	DataService.ProfileLoaded:Fire(player, profile)
end

local function onPlayerRemoving(player)
	local profile = DataService.Profiles[player]
	if not profile then return end
	for _, fn in ipairs(DataService.BeforeRelease) do pcall(fn, player, profile.Data) end
	DataService.Profiles[player] = nil
	profile.Data.Stats.PlaytimeSeconds += math.floor(os.clock() - profile.JoinedAt)
	saveProfile(profile, true)
end

-- Public API ------------------------------------------------------------

-- Returns the live data table for a player, or nil if not loaded yet.
-- Functions(player, data) run just before a profile is released (player leaving or server closing).
DataService.BeforeRelease = {}

function DataService:GetData(player)
	local profile = self.Profiles[player]
	return profile and profile.Data
end

-- Yields until the player's data is loaded (or timeout / player leaves).
function DataService:WaitForData(player, timeout)
	local deadline = os.clock() + (timeout or 30)
	while not self.Profiles[player] do
		if os.clock() > deadline or not player:IsDescendantOf(Players) then return nil end
		task.wait(0.1)
	end
	return self.Profiles[player].Data
end

-- Saves immediately (e.g. after a purchase). Returns true on success.
function DataService:SaveNow(player)
	local profile = self.Profiles[player]
	return profile ~= nil and saveProfile(profile, false) == "ok"
end

-- Records a receipt id. Returns false if it was already granted.
function DataService:MarkReceipt(player, receiptId)
	local data = self:GetData(player)
	if not data then return false end
	for _, id in ipairs(data.ProcessedReceipts) do
		if id == receiptId then return false end
	end
	table.insert(data.ProcessedReceipts, receiptId)
	while #data.ProcessedReceipts > MAX_RECEIPTS do
		table.remove(data.ProcessedReceipts, 1)
	end
	return true
end

function DataService:Init()
	detectMode()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player, profile in pairs(self.Profiles) do
				task.spawn(function()
					if saveProfile(profile, false) == "lost" and self.Profiles[player] == profile then
						-- Another server took the lock: stop using this copy.
						self.Profiles[player] = nil
						player:Kick("Your data was opened on another server.")
					end
				end)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player, profile in pairs(self.Profiles) do
			for _, fn in ipairs(DataService.BeforeRelease) do pcall(fn, player, profile.Data) end
			pending += 1
			self.Profiles[player] = nil
			task.spawn(function()
				saveProfile(profile, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do task.wait(0.1) end
	end)
end

return DataService
