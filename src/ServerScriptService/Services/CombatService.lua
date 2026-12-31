-- CombatService: player health, regeneration, respawning, and enemies attacking players.
-- There is no Core (D7): enemies hunt the players. Player max health grows with the wave at the
-- same rate as enemy damage (GameConfig.Combat), times the world's Worlds.<w>.PlayerHealthMult and
-- the Health bonuses (upgrade tree "CoreHealth" branch, Rebirth Stats "CoreHealth" (solo); the ids
-- are kept for saves).
-- Respawning is done here (Players.CharacterAutoLoads is off) so a run can hold respawns while
-- the revive offer is open. AllDead fires when every player is dead at the same time during a run.
-- RunState: PlayersAlive, PlayersInRun.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local EnemyService = require(script.Parent.EnemyService)

local RunState = RS:WaitForChild("RunState")
local C = GameConfig.Combat

local CombatService = {}
CombatService.AllDead = Instance.new("BindableEvent")

local lastHit = {}  -- [Player] = os.clock()
local shield = {}   -- [Player] = true: next character gets a revive ForceField
local hold = false  -- true while respawns are held (revive offer open)

local function inRun()
	local s = RunState:GetAttribute("State")
	return s == "Wave" or s == "Intermission"
end

local function humanoidOf(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return hum, root end
	return nil
end

-- Health bonus multiplier for a player (the old Core health bonuses now raise player health).
local function bonusMult(player)
	local mult = 1
	pcall(function()
		mult *= 1 + require(script.Parent.LuckService):UpgradeValue(player, "CoreHealth")
	end)
	if RunState:GetAttribute("IsCoop") ~= true then
		pcall(function()
			local d = require(script.Parent.DataService):GetData(player)
			local lv = d and type(d.RebirthStats) == "table" and tonumber(d.RebirthStats.CoreHealth) or 0
			mult *= 1 + require(Data.RebirthStats).Effect("CoreHealth", lv)
		end)
	end
	return mult
end

local function worldMult()
	local order = RunState:GetAttribute("WorldOrder")
	local w = order and Worlds.List[order]
	return (w and w.PlayerHealthMult) or 1
end

local function maxHealthFor(player)
	local wave = RunState:GetAttribute("Wave") or 1
	local inLobby = RunState:GetAttribute("State") == "Idle"
	local base = C.PlayerMaxHealth * C.PlayerHealthGrowthPerWave ^ (math.max(1, wave) - 1)
	if not inLobby then base *= worldMult() * bonusMult(player) end
	return math.max(1, math.floor(base))
end

local function applyMaxHealth(player)
	local hum = humanoidOf(player)
	if not hum then return end
	local newMax = maxHealthFor(player)
	if hum.MaxHealth ~= newMax then
		local frac = hum.Health / hum.MaxHealth
		hum.MaxHealth = newMax
		hum.Health = newMax * frac
	end
end

local function countAlive()
	local alive = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if humanoidOf(p) then alive += 1 end
	end
	return alive
end

local function publish()
	RunState:SetAttribute("PlayersAlive", countAlive())
	RunState:SetAttribute("PlayersInRun", #Players:GetPlayers())
end

local function checkAllDead()
	publish()
	if inRun() and #Players:GetPlayers() > 0 and countAlive() == 0 then
		CombatService.AllDead:Fire()
	end
end

-- Enemy target provider: players within AggroRadius (kept until LeashRadius).
local function flatDist(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

-- Attack slots (GameConfig.Horde): only MaxAttackersPerPlayer enemies at a time can hurt a player, so a horde
-- surrounding you doesn't multiply its damage by the crowd size. attackers[player][state] = last hit time.
local HORDE = GameConfig.Horde or {}
local attackers = {}
local function takeSlot(player, state)
	local max = HORDE.MaxAttackersPerPlayer
	if not max or not state or (state.Data and state.Data.IsBoss) then return true end
	local now, win = os.clock(), HORDE.AttackerWindow or 1.6
	local list = attackers[player]
	if not list then
		list = setmetatable({}, { __mode = "k" })
		attackers[player] = list
	end
	local n = 0
	for st, t in pairs(list) do
		if now - t > win or not (st.Model and st.Model.Parent) then list[st] = nil else n += 1 end
	end
	if list[state] or n < max then
		list[state] = now
		return true
	end
	return false
end
Players.PlayerRemoving:Connect(function(p) attackers[p] = nil end)

-- A monster's hit on a player: the rare-pull shield, the attack slots (noSlot: a power's hit, like a charge or a
-- blast, isn't a swing and needs no slot), Iron Skin, and the share of the hit a player takes (state.HitMult).
local function hurt(player, amount, state, noSlot)
	local hum = humanoidOf(player)
	if (tonumber(player:GetAttribute("PullShieldUntil")) or 0) > workspace:GetServerTimeNow() then
		return -- a rare-pull cutscene is playing for them (CombatService:PullShield)
	end
	if hum and (noSlot or takeSlot(player, state)) then
		lastHit[player] = os.clock()
		local reduction = 0
		pcall(function()
			reduction = require(script.Parent.AugmentService):Sum(player, "CoreDamageReduction", "Reduction")
		end)
		reduction = math.clamp(reduction, 0, C.MaxDamageReduction)
		-- WaveMath.PlayerHitMult, set at spawn (the last boss of a world has its own: 2 hits to kill you)
		local mult = (state and state.HitMult)
			or ((state and state.Data and state.Data.IsBoss) and C.BossDamageTakenMult or C.DamageTakenMult)
		hum:TakeDamage(amount * mult * (1 - reduction))
	end
end

local provider = {
	Find = function(state)
		local best, bestD = nil, C.AggroRadius
		for _, p in ipairs(Players:GetPlayers()) do
			local hum, root = humanoidOf(p)
			if hum then
				local d = flatDist(root.Position, state.Ground)
				if d < bestD and math.abs(root.Position.Y - state.Ground.Y - (state.Over or 0)) < C.ReachHeight then best, bestD = p, d end
			end
		end
		return best
	end,
	Distance = function(player, pos)
		local _, root = humanoidOf(player)
		return root and math.max(0, flatDist(root.Position, pos) - 1) or math.huge
	end,
	ClosestPoint = function(player, pos)
		local _, root = humanoidOf(player)
		return root and Vector3.new(root.Position.X, pos.Y, root.Position.Z) or pos
	end,
	Damage = function(player, amount, state)
		hurt(player, amount, state, false)
	end,
	Alive = function(player, state)
		local hum, root = humanoidOf(player)
		return hum ~= nil and flatDist(root.Position, state.Ground) <= C.LeashRadius
			and math.abs(root.Position.Y - state.Ground.Y - (state.Over or 0)) < C.ReachHeight -- (Over: a flyer over a castle)
	end,
}

-- Hunt provider for EnemyService: the nearest living player's root part (optionally within maxDist).
local hunt = {
	Nearest = function(pos, maxDist)
		local best, bestD = nil, maxDist or math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local _, root = humanoidOf(p)
			if root then
				local d = flatDist(root.Position, pos)
				if d < bestD then best, bestD = root, d end
			end
		end
		return best
	end,
	Alive = function(root)
		local ch = root and root.Parent
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0 and root:IsDescendantOf(workspace)
	end,
}

local function loadCharacter(player)
	if player.Parent then
		local ok, err = pcall(function() player:LoadCharacter() end)
		if not ok then warn("[CombatService] LoadCharacter: " .. tostring(err)) end
	end
end

local function scheduleRespawn(player, character)
	task.delay(C.RespawnSeconds, function()
		while hold and player.Parent and player.Character == character do task.wait(0.25) end
		if player.Parent and player.Character == character then loadCharacter(player) end
	end)
end

-- Rare-pull cutscenes (Shared.Util.PullMoment): nobody should die blind. The player can't be hurt for `seconds`:
-- player attribute PullShieldUntil (server time) for the monster hits above, and an invisible ForceField
-- "PullShield" on the character for every other damage (Humanoid:TakeDamage respects it).
local pullShieldToken = {}
function CombatService:PullShield(player, seconds)
	seconds = math.max(tonumber(seconds) or 0, 0)
	local untilT = workspace:GetServerTimeNow() + seconds
	player:SetAttribute("PullShieldUntil", math.max(tonumber(player:GetAttribute("PullShieldUntil")) or 0, untilT))
	local char = player.Character
	if not char then
		return
	end
	local ff = char:FindFirstChild("PullShield")
	if not ff then
		ff = Instance.new("ForceField")
		ff.Name = "PullShield"
		ff.Visible = false
		ff.Parent = char
	end
	local my = (pullShieldToken[player] or 0) + 1
	pullShieldToken[player] = my
	task.delay(seconds, function()
		if pullShieldToken[player] == my then
			pullShieldToken[player] = nil
			if ff.Parent then
				ff:Destroy()
			end
		end
	end)
end

-- Monster powers (Services.MonsterPowers): a charge, a blast, a slam or a shot hits a player for `amount` (the monster's
-- Damage x the power's multiplier) with the same rules as a swing. noSlot: it doesn't take one of the attack slots.
function CombatService:HitPlayer(player, amount: number, state, noSlot: boolean?)
	if not (amount > 0) or not inRun() then return end
	hurt(player, amount, state, noSlot == true)
end

-- The player whose character this root part (or any part of the character) belongs to.
function CombatService:PlayerOf(part)
	local model = part and part:FindFirstAncestorOfClass("Model")
	return model and Players:GetPlayerFromCharacter(model) or nil
end

-- Living players' root parts within `radius` studs (flat) of `pos` and within C.ReachHeight of it (or every living
-- player in reach of a flyer's attack when height is ignored): { { Player, Root } }.
function CombatService:PlayersNear(pos: Vector3, radius: number, ignoreHeight: boolean?)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local hum, root = humanoidOf(p)
		if hum and flatDist(root.Position, pos) <= radius
			and (ignoreHeight or math.abs(root.Position.Y - pos.Y) < C.ReachHeight) then
			table.insert(out, { Player = p, Root = root })
		end
	end
	return out
end

function CombatService:IsAlive(player)
	return humanoidOf(player) ~= nil
end

function CombatService:AliveCount()
	return countAlive()
end

function CombatService:RefreshMaxHealth()
	for _, p in ipairs(Players:GetPlayers()) do applyMaxHealth(p) end
end

-- Holds (true) or releases (false) respawns. Releasing respawns the dead after RespawnSeconds.
function CombatService:SetHold(on)
	hold = on == true
end

-- Respawns every dead player right away with a short ForceField (revives, run start).
function CombatService:ReviveAll()
	hold = false
	for _, p in ipairs(Players:GetPlayers()) do
		if not humanoidOf(p) then
			shield[p] = true
			task.spawn(loadCharacter, p)
		end
	end
end

-- Everyone back at the map's spawn, alive, at full health and with the revive shield: a lost wave gamble
-- (Services.WaveGamble), whether they went down or the wave clock ran out on them.
function CombatService:BackToSpawn()
	local map = workspace:FindFirstChild("Map")
	local spawnPart = map and map:FindFirstChild("PlayerSpawn", true)
	for _, p in ipairs(Players:GetPlayers()) do
		local hum = humanoidOf(p)
		if hum then
			pcall(function() require(script.Parent.ManningService):Dismount(p, "moved") end) -- off a manned turret first
			if spawnPart then hum.Parent:PivotTo(spawnPart.CFrame + Vector3.new(0, 4, 0)) end
			lastHit[p] = nil
			applyMaxHealth(p)
			hum.Health = hum.MaxHealth
			local ff = Instance.new("ForceField")
			ff.Parent = hum.Parent
			game:GetService("Debris"):AddItem(ff, C.ReviveShieldSeconds)
		end
	end
	self:ReviveAll() -- the dead (they respawn at the same spot)
end

-- Run start: release holds, revive the dead, everyone at full (new) max health.
function CombatService:ResetRun()
	self:ReviveAll()
	for _, p in ipairs(Players:GetPlayers()) do
		lastHit[p] = nil
		local hum = humanoidOf(p)
		if hum then
			applyMaxHealth(p)
			hum.Health = hum.MaxHealth
		end
	end
	publish()
end

-- Debug: hurts every living player (or only `only`, the admin panel's TOOLS) by a fraction of their max health (1 = kill).
function CombatService:HurtAll(fraction, only)
	for _, p in ipairs(only and { only } or Players:GetPlayers()) do
		local hum = humanoidOf(p)
		if hum then
			local ff = hum.Parent:FindFirstChildOfClass("ForceField")
			if ff then ff:Destroy() end
			hum.Health = math.max(0, hum.Health - hum.MaxHealth * fraction)
		end
	end
end

function CombatService:Init()
	Players.RespawnTime = C.RespawnSeconds
	Players.CharacterAutoLoads = false
	EnemyService:AddTargetProvider(provider)
	EnemyService:SetHuntProvider(hunt)

	local function onCharacter(player, character)
		local hum = character:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.BreakJointsOnDeath = false
		-- the default Health script is replaced by our regen below
		local hs = character:FindFirstChild("Health")
		if hs then hs:Destroy() end
		applyMaxHealth(player)
		hum.Health = hum.MaxHealth
		if shield[player] then
			shield[player] = nil
			local ff = Instance.new("ForceField")
			ff.Parent = character
			game:GetService("Debris"):AddItem(ff, C.ReviveShieldSeconds)
		end
		hum.Died:Connect(function()
			lastHit[player] = nil
			scheduleRespawn(player, character)
			checkAllDead()
		end)
		publish()
	end
	local function onPlayer(player)
		player.CharacterAdded:Connect(function(ch) onCharacter(player, ch) end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		else
			task.spawn(loadCharacter, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
	Players.PlayerRemoving:Connect(function(p)
		lastHit[p] = nil
		shield[p] = nil
		task.defer(checkAllDead)
	end)

	RunState:GetAttributeChangedSignal("Wave"):Connect(function() self:RefreshMaxHealth() end)
	RunState:GetAttributeChangedSignal("WorldOrder"):Connect(function() self:RefreshMaxHealth() end)
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		self:RefreshMaxHealth()
		publish()
	end)

	-- out-of-combat regeneration
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, p in ipairs(Players:GetPlayers()) do
				local hum = humanoidOf(p)
				if hum and hum.Health < hum.MaxHealth and now - (lastHit[p] or 0) >= C.RegenDelaySeconds and now - (p:GetAttribute("EnvHurtAt") or 0) >= C.RegenDelaySeconds then
					hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * C.RegenPerSecond)
				end
			end
		end
	end)
end

return CombatService
