-- EnemyService: spawns enemies, walks them to the Core along pathfinding routes, and
-- makes them attack it. Paths are computed once per spawn point and cached
-- (InvalidatePaths() recomputes them, e.g. after structures are placed).
-- Enemies are anchored models moved together each frame with BulkMoveTo.

local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local EnemyModels = require(script.Parent.EnemyModels)
local CoreService = require(script.Parent.CoreService)

local RunState = RS:WaitForChild("RunState")

local PATH_PARAMS = { AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 8 }
local SPREAD = 3 -- random sideways offset so enemies don't walk single file

local EnemyService = {}
EnemyService.Died = Instance.new("BindableEvent") -- (enemyState, killedByPlayer: boolean)

local enemies = {}   -- [model] = state
local count = 0
local pathCache = {} -- [spawnPart] = { Vector3 }
local folder
local rng = Random.new()
local currentBoss -- state of the boss shown on the HUD

local function setCount(n)
	count = n
	RunState:SetAttribute("EnemiesAlive", n)
end

local function updateBossHud()
	if currentBoss and enemies[currentBoss.Model] then
		RunState:SetAttribute("BossName", currentBoss.Data.Name)
		RunState:SetAttribute("BossHealth", math.ceil(currentBoss.Health))
		RunState:SetAttribute("BossMaxHealth", currentBoss.MaxHealth)
	else
		currentBoss = nil
		RunState:SetAttribute("BossName", "")
		RunState:SetAttribute("BossHealth", 0)
		RunState:SetAttribute("BossMaxHealth", 0)
	end
end

-- Point just outside the Core on the side facing `from`.
local function coreApproachPoint(from: Vector3): Vector3
	local center = CoreService:GetPosition()
	local dir = Vector3.new(from.X - center.X, 0, from.Z - center.Z)
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, 1)
	local p = center + dir * (CoreService:GetRadius() + 4)
	return Vector3.new(p.X, from.Y, p.Z)
end

local function computePath(spawnPart): { Vector3 }
	local start = spawnPart.Position
	local goal = coreApproachPoint(start)
	local path = PathfindingService:CreatePath(PATH_PARAMS)
	local ok = pcall(function() path:ComputeAsync(start, goal) end)
	local points = {}
	if ok and path.Status == Enum.PathStatus.Success then
		for _, wp in ipairs(path:GetWaypoints()) do
			table.insert(points, Vector3.new(wp.Position.X, 0, wp.Position.Z))
		end
	else
		warn("[EnemyService] No path from " .. spawnPart.Name .. ", walking straight.")
		points = { Vector3.new(start.X, 0, start.Z), Vector3.new(goal.X, 0, goal.Z) }
	end
	return points
end

local function getPath(spawnPart)
	if not pathCache[spawnPart] then
		pathCache[spawnPart] = computePath(spawnPart)
	end
	return pathCache[spawnPart]
end

function EnemyService:InvalidatePaths()
	table.clear(pathCache)
end

function EnemyService:PrecomputePaths()
	for _, sp in ipairs(self:GetSpawns()) do getPath(sp) end
end

function EnemyService:GetSpawns()
	return workspace.Map.EnemySpawns:GetChildren()
end

-- stats = { Health, Damage, Speed }
function EnemyService:Spawn(enemy, spawnPart, stats)
	local model = EnemyModels.Create(enemy)
	local points
	if enemy.Flying then
		local s = spawnPart.Position
		local g = coreApproachPoint(s)
		points = { Vector3.new(s.X, 0, s.Z), Vector3.new(g.X, 0, g.Z) }
	else
		points = getPath(spawnPart)
	end
	local offset = Vector3.new(rng:NextNumber(-SPREAD, SPREAD), 0, rng:NextNumber(-SPREAD, SPREAD))
	local height = EnemyModels.RootHeight(enemy)
	local pos = points[1] + offset + Vector3.new(0, height, 0)

	local state = {
		Model = model, Root = model.PrimaryPart, Data = enemy,
		Health = stats.Health, MaxHealth = stats.Health,
		Damage = stats.Damage, Speed = stats.Speed, AttackRate = enemy.AttackRate,
		Points = points, Index = 2, Offset = offset, Height = height,
		Position = pos, Attacking = false, NextAttack = 0,
		StopDistance = CoreService:GetRadius() + EnemyModels.Radius(enemy) + 1,
		Bob = rng:NextNumber(0, math.pi * 2),
		Fill = model.PrimaryPart.HealthBar.Back.Fill,
	}
	model:PivotTo(CFrame.new(pos))
	model:SetAttribute("Health", state.Health)
	model:SetAttribute("MaxHealth", state.MaxHealth)
	model.Parent = folder

	enemies[model] = state
	setCount(count + 1)
	if enemy.IsBoss then
		currentBoss = state
		updateBossHud()
	end
	return state
end

local function remove(state, killedByPlayer)
	if not enemies[state.Model] then return end
	enemies[state.Model] = nil
	setCount(count - 1)
	state.Model:Destroy()
	if state == currentBoss then
		currentBoss = nil
		-- show another living boss if there is one
		for _, s in pairs(enemies) do
			if s.Data.IsBoss then currentBoss = s break end
		end
		updateBossHud()
	end
	EnemyService.Died:Fire(state, killedByPlayer)
end

-- Deals damage. Returns true if this killed the enemy.
function EnemyService:Damage(state, amount: number): boolean
	if not enemies[state.Model] or amount <= 0 then return false end
	state.Health -= amount
	if state.Health <= 0 then
		remove(state, true)
		return true
	end
	state.Model:SetAttribute("Health", state.Health)
	state.Fill.Size = UDim2.fromScale(math.clamp(state.Health / state.MaxHealth, 0, 1), 1)
	if state == currentBoss then updateBossHud() end
	return false
end

function EnemyService:GetEnemies()
	return enemies
end

function EnemyService:Count(): number
	return count
end

-- Kills every enemy (counts as kills).
function EnemyService:KillAll()
	for _, s in pairs(enemies) do
		self:Damage(s, math.huge)
	end
end

-- Removes every enemy without rewards (run ended).
function EnemyService:ClearAll()
	for _, s in pairs(enemies) do
		remove(s, false)
	end
end

local function step(dt)
	local now = os.clock()
	local corePos = CoreService:GetPosition()
	local parts, cframes = {}, {}
	for _, s in pairs(enemies) do
		local flatPos = Vector3.new(s.Position.X, 0, s.Position.Z)
		local toCore = Vector3.new(corePos.X, 0, corePos.Z) - flatPos
		if not s.Attacking then
			if toCore.Magnitude <= s.StopDistance or s.Index > #s.Points then
				s.Attacking = true
			else
				local target = s.Points[s.Index] + s.Offset
				local delta = target - flatPos
				local move = s.Speed * dt
				local dir
				if delta.Magnitude <= move then
					flatPos = target
					s.Index += 1
					dir = delta
				else
					dir = delta.Unit
					flatPos += dir * move
				end
				s.Facing = dir.Magnitude > 0.001 and dir.Unit or s.Facing
			end
		end
		if s.Attacking then
			s.Facing = toCore.Magnitude > 0.001 and toCore.Unit or s.Facing
			if now >= s.NextAttack and CoreService:IsAlive() then
				s.NextAttack = now + 1 / s.AttackRate
				CoreService:Damage(s.Damage)
			end
		end
		s.Bob += dt * (s.Attacking and 10 or 8)
		local bobY = s.Data.Flying and math.sin(s.Bob * 0.4) * 0.8 or math.abs(math.sin(s.Bob)) * 0.4 * s.Data.Size
		s.Position = flatPos + Vector3.new(0, s.Height, 0)
		local facing = s.Facing or Vector3.new(0, 0, -1)
		table.insert(parts, s.Root)
		table.insert(cframes, CFrame.lookAt(s.Position + Vector3.new(0, bobY, 0), s.Position + Vector3.new(0, bobY, 0) + facing))
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function EnemyService:Init()
	folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(step)
end

return EnemyService
