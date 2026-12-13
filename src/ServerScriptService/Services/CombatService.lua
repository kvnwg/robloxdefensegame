-- CombatService: player health, regeneration and respawning, and enemies attacking players.
-- Player max health grows with the wave at the same rate as enemy damage (GameConfig.Combat),
-- so late waves stay fair. Enemies within AggroRadius attack a player and give up past LeashRadius.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local EnemyService = require(script.Parent.EnemyService)
local AugmentService = require(script.Parent.AugmentService)

local RunState = RS:WaitForChild("RunState")
local C = GameConfig.Combat

local CombatService = {}
local lastHit = {} -- [Player] = os.clock()

local function maxHealthFor(wave)
	return math.floor(C.PlayerMaxHealth * C.PlayerHealthGrowthPerWave ^ (math.max(1, wave) - 1))
end

local function humanoidOf(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return hum, root end
	return nil
end

local function applyMaxHealth(player)
	local hum = humanoidOf(player)
	if not hum then return end
	local newMax = math.floor(maxHealthFor(RunState:GetAttribute("Wave") or 1) * AugmentService:ParamMult(player, "PlayerBoost", "HealthMult"))
	if hum.MaxHealth ~= newMax then
		local frac = hum.Health / hum.MaxHealth
		hum.MaxHealth = newMax
		hum.Health = newMax * frac
	end
end

-- Enemy target provider: targets are players.
local function flatDist(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local provider = {
	Find = function(state)
		local best, bestD = nil, C.AggroRadius
		for _, p in ipairs(Players:GetPlayers()) do
			local hum, root = humanoidOf(p)
			if hum then
				local d = flatDist(root.Position, state.Ground)
				if d < bestD and math.abs(root.Position.Y - state.Ground.Y) < 12 then best, bestD = p, d end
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
	Damage = function(player, amount)
		local hum = humanoidOf(player)
		if hum then
			lastHit[player] = os.clock()
			hum:TakeDamage(amount * C.DamageTakenMult)
		end
	end,
	Alive = function(player, state)
		local _, root = humanoidOf(player)
		return root ~= nil and flatDist(root.Position, state.Ground) <= C.LeashRadius
	end,
}

function CombatService:Init()
	Players.RespawnTime = C.RespawnSeconds
	EnemyService:AddTargetProvider(provider)

	local function onCharacter(player, character)
		local hum = character:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.BreakJointsOnDeath = false
		-- the default Health script is replaced by our regen below
		local hs = character:FindFirstChild("Health")
		if hs then hs:Destroy() end
		applyMaxHealth(player)
		hum.Health = hum.MaxHealth
	end
	local function onPlayer(player)
		player.CharacterAdded:Connect(function(ch) onCharacter(player, ch) end)
		if player.Character then task.spawn(onCharacter, player, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
	Players.PlayerRemoving:Connect(function(p) lastHit[p] = nil end)

	AugmentService:OnPicked(function(p) applyMaxHealth(p) end)
	RunState:GetAttributeChangedSignal("Wave"):Connect(function()
		for _, p in ipairs(Players:GetPlayers()) do applyMaxHealth(p) end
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
