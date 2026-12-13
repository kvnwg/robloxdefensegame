-- EnemyService: spawns enemies, walks them to the Core along pathfinding routes over the
-- terrain, and makes them attack it. Routes are computed once per spawn point and cached
-- (InvalidatePaths() recomputes them, e.g. after structures are placed). Long routes are
-- split into legs through intermediate nodes so each path request stays short.
-- Enemies are anchored models moved together each frame with BulkMoveTo.

local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local EnemyModels = require(script.Parent.EnemyModels)
local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local CoreService = require(script.Parent.CoreService)

local RunState = RS:WaitForChild("RunState")

local PATH_PARAMS = { AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 8 }
local SPREAD = 3         -- random sideways offset so enemies don't walk single file
local LEG_LENGTH = 160   -- max straight-line length of one path request
local NUDGES = { 40, -40, 80, -80, 120, -120 }
local FLY_STEP = 24

local EnemyService = {}
EnemyService.Died = Instance.new("BindableEvent") -- (enemyState, killedByPlayer: boolean, source)

local enemies = {}   -- [model] = state
local count = 0
local pathCache = {} -- [spawnPart] = { Vector3 } ground points
local folder
local rng = Random.new()
local currentBoss -- state of the boss shown on the HUD

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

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

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Height of the ground (terrain or plaza) at x, z.
function EnemyService:GroundY(x: number, z: number): number
	rayParams.FilterDescendantsInstances = { workspace.Terrain, workspace.Map:FindFirstChild("Plaza") }
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), rayParams)
	return hit and hit.Position.Y or 0
end

local function ground(x, z)
	return Vector3.new(x, EnemyService:GroundY(x, z), z)
end

-- Point just outside the Core on the side facing `from`.
local function coreApproachPoint(from: Vector3): Vector3
	local center = CoreService:GetPosition()
	local dir = flat(from - center)
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, 1)
	local p = center + dir * (CoreService:GetRadius() + 4)
	return ground(p.X, p.Z)
end

local function computeLeg(a: Vector3, b: Vector3)
	local path = PathfindingService:CreatePath(PATH_PARAMS)
	local ok = pcall(function() path:ComputeAsync(a, b) end)
	if ok and path.Status == Enum.PathStatus.Success then
		local pts = {}
		for _, wp in ipairs(path:GetWaypoints()) do table.insert(pts, wp.Position) end
		return pts
	end
	return nil
end

-- Intermediate nodes for a route. Manual nodes: parts in <spawn>.Route named 1, 2, ...
local function routeNodes(spawnPart, goal)
	local nodes = {}
	local manual = spawnPart:FindFirstChild("Route")
	if manual then
		local parts = manual:GetChildren()
		table.sort(parts, function(a, b) return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0) end)
		for _, p in ipairs(parts) do table.insert(nodes, p.Position) end
	else
		local start = spawnPart.Position
		local legs = math.max(1, math.ceil(flat(goal - start).Magnitude / LEG_LENGTH))
		for i = 1, legs - 1 do
			local p = start:Lerp(goal, i / legs)
			table.insert(nodes, ground(p.X, p.Z))
		end
	end
	table.insert(nodes, goal)
	return nodes
end

local function computePath(spawnPart): { Vector3 }
	local start = ground(spawnPart.Position.X, spawnPart.Position.Z)
	local goal = coreApproachPoint(start)
	local nodes = routeNodes(spawnPart, goal)
	local points = { start }
	for i, node in ipairs(nodes) do
		local from = points[#points]
		local leg = computeLeg(from, node)
		if not leg and i < #nodes then
			local side = flat(node - from).Unit:Cross(Vector3.yAxis)
			for _, off in ipairs(NUDGES) do
				local p = node + side * off
				leg = computeLeg(from, ground(p.X, p.Z))
				if leg then break end
			end
		end
		if not leg then
			warn(("[EnemyService] %s: leg %d has no path, walking straight."):format(spawnPart.Name, i))
			leg = { from, node }
		end
		for j = 2, #leg do table.insert(points, ground(leg[j].X, leg[j].Z)) end -- snap onto the ground
	end
	return points
end

-- Flyers go straight, following the land's contour.
local function flyingPath(spawnPart): { Vector3 }
	local start = spawnPart.Position
	local goal = coreApproachPoint(start)
	local steps = math.max(1, math.ceil(flat(goal - start).Magnitude / FLY_STEP))
	local raw = {}
	for i = 0, steps do
		local p = start:Lerp(goal, i / steps)
		raw[i + 1] = ground(p.X, p.Z)
	end
	local pts = {}
	for i, p in ipairs(raw) do
		local y = math.max(p.Y, (raw[i - 1] or p).Y, (raw[i + 1] or p).Y)
		pts[i] = Vector3.new(p.X, y, p.Z)
	end
	return pts
end

local function getPath(spawnPart, flying)
	local key = flying and ("fly:" .. spawnPart:GetFullName()) or spawnPart
	if not pathCache[key] then
		pathCache[key] = flying and flyingPath(spawnPart) or computePath(spawnPart)
	end
	return pathCache[key]
end

function EnemyService:InvalidatePaths()
	table.clear(pathCache)
end

function EnemyService:PrecomputePaths()
	for _, sp in ipairs(self:GetSpawns()) do
		getPath(sp, false)
		getPath(sp, true)
	end
end

-- For tests/tools: the cached ground route for a spawn.
function EnemyService:GetRoute(spawnPart, flying)
	return getPath(spawnPart, flying)
end

function EnemyService:GetSpawns()
	return workspace.Map.EnemySpawns:GetChildren()
end

-- stats = { Health, Damage, Speed }
function EnemyService:Spawn(enemy, spawnPart, stats)
	local model = EnemyModels.Create(enemy)
	local points = getPath(spawnPart, enemy.Flying)
	local offset = Vector3.new(rng:NextNumber(-SPREAD, SPREAD), 0, rng:NextNumber(-SPREAD, SPREAD))
	local height = EnemyModels.RootHeight(enemy)
	local g = points[1] + offset

	local state = {
		Model = model, Root = model.PrimaryPart, Data = enemy,
		Health = stats.Health, MaxHealth = stats.Health,
		Damage = stats.Damage, Speed = stats.Speed, AttackRate = enemy.AttackRate,
		Points = points, Index = 2, Offset = offset, Height = height,
		Ground = g, Position = g + Vector3.new(0, height, 0), Attacking = false, NextAttack = 0,
		StopDistance = CoreService:GetRadius() + EnemyModels.Radius(enemy) + 1,
		Bob = rng:NextNumber(0, math.pi * 2),
		Radius = EnemyModels.Radius(enemy), SlowUntil = 0, SlowFactor = 1, NextScan = 0,
		Fill = model.PrimaryPart.HealthBar.Back.Fill,
	}
	model:PivotTo(CFrame.new(state.Position))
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

local function remove(state, killedByPlayer, source)
	if not enemies[state.Model] then return end
	enemies[state.Model] = nil
	setCount(count - 1)
	state.Model:Destroy()
	if state == currentBoss then
		currentBoss = nil
		for _, s in pairs(enemies) do
			if s.Data.IsBoss then currentBoss = s break end
		end
		updateBossHud()
	end
	EnemyService.Died:Fire(state, killedByPlayer, source)
end

-- Damage numbers: damage is summed per enemy and sent every DamageNumbers.BatchSeconds on the
-- DamageFx unreliable remote as a list of { position, amount, flags }.
-- flags = kind (1 Turret, 2 Mine, 3 Weapon, 4 Other) + 8 if big hit + 16 if boss.
local FX_KIND = { Turret = 1, Mine = 2, Weapon = 3, Other = 4 }
local pendingFx = {} -- [state] = { Amount, Kind, Pos }
local function queueFx(state, amount, source)
	if amount <= 0 or amount ~= amount or amount == math.huge then return end
	local kind = source and (source.Kind or (source.Player and "Weapon")) or "Other"
	local p = pendingFx[state]
	if not p then
		p = { Amount = 0 }
		pendingFx[state] = p
	end
	p.Amount += amount
	p.Kind = kind
	p.Pos = state.Position + Vector3.new(0, (state.Height or 2) * 0.8, 0)
end

local function flushFx(remote)
	if not next(pendingFx) then return end
	local cfg = GameConfig.DamageNumbers
	local batch = {}
	for state, p in pairs(pendingFx) do
		local flags = FX_KIND[p.Kind] or 4
		if state.Data.IsBoss then flags += 16 end
		if p.Amount >= state.MaxHealth * cfg.BigHitFraction then flags += 8 end
		table.insert(batch, { p.Pos, p.Amount, flags })
		if #batch >= cfg.MaxPerPacket then
			remote:FireAllClients(batch)
			batch = {}
		end
	end
	table.clear(pendingFx)
	if #batch > 0 then remote:FireAllClients(batch) end
end

-- Deals damage. Returns true if this killed the enemy.
-- source = { Player, CoinBonus, Kind? ("Turret" | "Mine" | "Weapon") } of whoever dealt the damage (optional).
-- The client drives the health bar fill from the Health attribute (EnemyHealthBarController).
function EnemyService:Damage(state, amount: number, source): boolean
	if not enemies[state.Model] or amount <= 0 then return false end
	queueFx(state, math.min(amount, state.Health), source)
	state.Health -= amount
	if state.Health <= 0 then
		state.Model:SetAttribute("Health", 0)
		remove(state, true, source)
		return true
	end
	state.Model:SetAttribute("Health", state.Health)
	if state == currentBoss then updateBossHud() end
	return false
end

-- Slows an enemy (factor < 1) for a while; the strongest active slow wins.
function EnemyService:Slow(state, factor: number, duration: number)
	local now = os.clock()
	if now > state.SlowUntil or factor < state.SlowFactor then state.SlowFactor = factor end
	state.SlowUntil = math.max(state.SlowUntil, now + duration)
end

-- Things enemies attack instead of the Core (structures from PlacementService, players from CombatService).
-- provider = { Find(state) -> target?, Distance(target, groundPos) -> studs, ClosestPoint(target, groundPos) -> Vector3,
--              Damage(target, amount, state), Alive(target, state) -> boolean }
-- Providers are asked in the order they were added; the first one that finds a target wins.
local providers = {}
function EnemyService:AddTargetProvider(provider)
	table.insert(providers, provider)
end

local function findTarget(state)
	for _, p in ipairs(providers) do
		local t = p.Find(state)
		if t then return t, p end
	end
	return nil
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
		local g = s.Ground
		local toCore = flat(corePos - g)
		local speed = s.Speed * (now < s.SlowUntil and s.SlowFactor or 1)
		-- structures in the way (or attracting) get attacked first
		if #providers > 0 and not s.Data.Flying and not s.Attacking then
			if s.Target and not s.TP.Alive(s.Target, s) then s.Target = nil end
			if not s.Target and now >= s.NextScan then
				s.NextScan = now + 0.25
				s.Target, s.TP = findTarget(s)
			end
		end
		local busy = false
		if s.Target then
			busy = true
			local reach = s.Radius + GameConfig.Placement.EnemyAttackRange
			if s.TP.Distance(s.Target, g) > reach then
				local cp = s.TP.ClosestPoint(s.Target, g)
				local d = flat(cp - g)
				local move = speed * dt
				local step = d.Magnitude > 0 and d.Unit * math.min(move, d.Magnitude) or Vector3.zero
				local ng = g + step
				g = Vector3.new(ng.X, EnemyService:GroundY(ng.X, ng.Z), ng.Z)
				if d.Magnitude > 0.05 then s.Facing = d.Unit end
			else
				local cp = s.TP.ClosestPoint(s.Target, g)
				local d = flat(cp - g)
				if d.Magnitude > 0.05 then s.Facing = d.Unit end
				if now >= s.NextAttack then
					s.NextAttack = now + 1 / s.AttackRate
					s.TP.Damage(s.Target, s.Damage, s)
				end
			end
		end
		if not s.Attacking and not busy then
			if toCore.Magnitude <= s.StopDistance or s.Index > #s.Points then
				s.Attacking = true
			else
				local target = s.Points[s.Index] + s.Offset
				local delta = target - g
				local move = speed * dt
				if delta.Magnitude <= move then
					g = target
					s.Index += 1
				else
					g += delta.Unit * move
				end
				local fd = flat(delta)
				if fd.Magnitude > 0.05 then s.Facing = fd.Unit end
			end
		end
		if s.Attacking and not busy then
			if toCore.Magnitude > 0.001 then s.Facing = toCore.Unit end
			if now >= s.NextAttack and CoreService:IsAlive() then
				s.NextAttack = now + 1 / s.AttackRate
				CoreService:Damage(s.Damage)
			end
		end
		s.Bob += dt * ((s.Attacking or busy) and 10 or 8)
		local bobY = s.Data.Flying and math.sin(s.Bob * 0.4) * 0.8 or math.abs(math.sin(s.Bob)) * 0.4 * s.Data.Size
		s.Ground = g
		s.Position = g + Vector3.new(0, s.Height, 0)
		local p = s.Position + Vector3.new(0, bobY, 0)
		table.insert(parts, s.Root)
		table.insert(cframes, CFrame.lookAt(p, p + (s.Facing or Vector3.new(0, 0, -1))))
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

	local fxRemote = RS:WaitForChild("Remotes"):WaitForChild("DamageFx")
	task.spawn(function()
		while true do
			task.wait(GameConfig.DamageNumbers.BatchSeconds)
			local ok, err = pcall(flushFx, fxRemote)
			if not ok then
				table.clear(pendingFx)
				warn("[EnemyService] DamageFx: " .. tostring(err))
			end
		end
	end)
end

return EnemyService
