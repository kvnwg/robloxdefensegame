-- RunBuffService: short buffs that count real time during a run. Today: the potions monsters drop
-- (Data.PotionDrops, user 2026-12-16). Every kill gives every player in the run their own chance of a drop. A drop
-- applies itself at once (no bag, no USE button): LuckService multiplies Luck (GetLuck) and roll speed
-- (RevealSeconds) by the active buffs, in solo AND in co-op (unlike the potions you buy, D5). A second drop of a
-- buff you already have adds its time, up to the buff's MaxSeconds. Buffs end with their timer or with the run,
-- and are not saved.
-- Clients: the player attribute RunBuff_<id> = when it ends (workspace:GetServerTimeNow()), and Remotes.PotionDrop
-- ({ Id, EndsAt, Added, From }) to the player who got one, for the moment (Controllers.PotionDropController).
-- Every drop is printed in the Output: who, which potion, and the kills since their last drop.
-- Keep this module free of top-level service requires: LuckService requires it, and RunPlayerService requires
-- LuckService, so the services it needs are required inside functions.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local PotionDrops = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("PotionDrops"))

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunBuffService = {}

local ATTR = "RunBuff_"
local active = {} -- [Player] = { [buffId] = endsAt (server time) }
local killsSince = {} -- [Player] = kills in runs since that player's last drop (for the log)
local chanceOverride = nil -- the debug toggle: the drop chance used instead of PotionDrops.Chance
local rng = Random.new()
local remote

local function now()
	return workspace:GetServerTimeNow()
end

local function runPlayers()
	return require(script.Parent.RunPlayerService)
end

-- the player is in a run that is going (has a run state, and the run isn't over)
local function inRun(player)
	local st = RunState:GetAttribute("State")
	return (st == "Intermission" or st == "Wave") and runPlayers():Get(player) ~= nil
end

-- Luck, roll speed and the rest follow the buffs at once (player attributes Luck, RevealSeconds; the auto roller
-- reads LuckService live)
local function sync(player)
	if player.Parent then
		runPlayers():Sync(player)
	end
end

-- seconds a drop of this buff can still add before its cap
local function room(player, id)
	local def = PotionDrops.Buffs[id]
	if not def then return 0 end
	local b = active[player]
	local left = b and b[id] and math.max(0, b[id] - now()) or 0
	return math.max(0, (def.MaxSeconds or def.Seconds) - left)
end

-- a buff from the pool by weight, among those with room for at least MinRoomShare of a drop (nil = none has)
local function pick(player)
	local total, list = 0, {}
	for _, e in ipairs(PotionDrops.Pool) do
		local def = PotionDrops.Buffs[e.Id]
		if def and (e.Weight or 0) > 0 and room(player, e.Id) >= def.Seconds * (PotionDrops.MinRoomShare or 0) then
			total += e.Weight
			table.insert(list, e)
		end
	end
	if total <= 0 then return nil end
	local r = rng:NextNumber() * total
	for _, e in ipairs(list) do
		r -= e.Weight
		if r <= 0 then return e.Id end
	end
	return list[#list].Id
end

local function log(player, id, added, note)
	local def = PotionDrops.Buffs[id]
	print(("[PotionDrops] %s got a %s (+%ds, %d kills since their last drop%s)"):format(
		player.Name, def and def.Name or tostring(id), math.floor(added + 0.5), killsSince[player] or 0, note or ""))
end

-- Product of one effect field (LuckMult, RevealMult) over the player's active buffs (1 without any).
function RunBuffService:Mult(player, field: string): number
	local b = active[player]
	if not b then return 1 end
	local t = now()
	local m = 1
	for id, endsAt in pairs(b) do
		if endsAt > t then
			local v = PotionDrops.Buffs[id] and PotionDrops.Buffs[id][field]
			if type(v) == "number" then m *= v end
		end
	end
	return m
end

-- When this buff ends for the player (server time), or nil.
function RunBuffService:EndsAt(player, id: string): number?
	local b = active[player]
	local t = b and b[id]
	if t and t > now() then return t end
	return nil
end

-- Starts a buff or adds to its timer (up to MaxSeconds). from = where it dropped (Vector3, for the moment).
-- force (debug) plays the moment even when the timer is full. Returns the seconds added (0 outside a run).
function RunBuffService:Give(player, id: string, from: Vector3?, force: boolean?): number
	local def = PotionDrops.Buffs[id]
	if not def or not inRun(player) then return 0 end
	local t = now()
	local b = active[player]
	if not b then
		b = {}
		active[player] = b
	end
	local endsAt = math.max(b[id] or t, t)
	local add = math.clamp(def.Seconds, 0, room(player, id))
	if add <= 0 and not force then return 0 end
	endsAt += add
	b[id] = endsAt
	-- the moment first, so the client knows a slot is coming before the timer shows up
	if remote then
		remote:FireClient(player, { Id = id, EndsAt = endsAt, Added = add, From = typeof(from) == "Vector3" and from or nil })
	end
	player:SetAttribute(ATTR .. id, endsAt)
	sync(player)
	return add
end

-- Ends every buff of the player (or of everyone).
function RunBuffService:Clear(player)
	local b = active[player]
	if not b then return end
	active[player] = nil
	if player.Parent then
		for id in pairs(b) do player:SetAttribute(ATTR .. id, nil) end
	end
	sync(player)
end

function RunBuffService:ClearAll()
	for p in pairs(active) do self:Clear(p) end
end

-- One kill: every player in the run gets their own chance of a drop (cheap: one random number each).
local function onKill(enemyState)
	local chance = chanceOverride or PotionDrops.Chance
	local rps = runPlayers()
	for _, p in ipairs(Players:GetPlayers()) do
		if rps:Get(p) then
			killsSince[p] = (killsSince[p] or 0) + 1
			if rng:NextNumber() < chance then
				local id = pick(p)
				if id then
					local added = RunBuffService:Give(p, id, enemyState.Position or enemyState.Ground)
					if added > 0 then
						log(p, id, added)
						killsSince[p] = 0
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- debug (RunManager DEBUG, Studio only)
-- Drop chance 100% <-> normal. Tells the player with a toast.
function RunBuffService:ToggleDebugChance(player)
	chanceOverride = (chanceOverride == nil) and PotionDrops.DebugChance or nil
	local c = chanceOverride or PotionDrops.Chance
	local text = ("Potion drops: %s%% a kill%s"):format(tostring(math.floor(c * 1000 + 0.5) / 10), chanceOverride and " (debug)" or "")
	print("[PotionDrops] " .. text)
	local notify = Remotes:FindFirstChild("Notify")
	if notify and player then notify:FireClient(player, text, "info") end
end

-- Gives the player this potion as if the monster nearest to them dropped it (in front of them when there is none).
function RunBuffService:DebugDrop(player, id)
	if not player then return end
	if not PotionDrops.Buffs[id] then id = PotionDrops.Pool[1].Id end
	if not inRun(player) then
		local notify = Remotes:FindFirstChild("Notify")
		if notify then notify:FireClient(player, "Potion drops work during a run", "error") end
		return
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local from, best
	if hrp then
		for _, s in pairs(require(script.Parent.EnemyService):GetEnemies()) do
			local pos = s.Position
			if pos then
				local d = (pos - hrp.Position).Magnitude
				if not best or d < best then best, from = d, pos end
			end
		end
		from = from or (hrp.Position + hrp.CFrame.LookVector * 14)
	end
	local added = self:Give(player, id, from, true)
	log(player, id, added, ", debug")
end

function RunBuffService:Init()
	remote = Remotes:FindFirstChild("PotionDrop")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "PotionDrop"
		remote.Parent = Remotes
	end
	require(script.Parent.EnemyService).Died.Event:Connect(function(enemyState, killed)
		if killed then onKill(enemyState) end
	end)
	-- buffs end with the run
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if st == "GameOver" or st == "Cleared" or st == "Idle" then self:ClearAll() end
	end)
	Players.PlayerRemoving:Connect(function(p)
		active[p] = nil
		killsSince[p] = nil
	end)
	-- timers: a buff that ran out ends (the attribute goes, Luck and roll speed drop back)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local t = now()
			for p, b in pairs(active) do
				local ended = false
				for id, endsAt in pairs(b) do
					if endsAt <= t then
						b[id] = nil
						ended = true
						if p.Parent then p:SetAttribute(ATTR .. id, nil) end
					end
				end
				if ended then
					if next(b) == nil then active[p] = nil end
					sync(p)
				end
			end
		end
	end)
end

return RunBuffService
