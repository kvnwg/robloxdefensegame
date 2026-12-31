-- EnemyService: spawns enemies and makes them hunt the players (D7: there is no Core).
-- Enemies first walk in from their gate along a cached pathfinding route toward the map centre
-- (routes are computed once per spawn point; InvalidatePaths() recomputes them, e.g. after
-- structures are placed; long routes are split into legs). Once a living player is within
-- GameConfig.Hunt.ChaseRadius, or the route is done, they chase the nearest living player:
-- re-path every Hunt.RepathSeconds (staggered, at most Hunt.MaxRepathsPerFrame per frame) or walk
-- straight when within Hunt.DirectRadius with line of sight. Flyers and "Phase" ghosts always go
-- straight. Target providers (structures in the way / attracting, players in reach) are attacked.
-- Enemies are anchored models moved together each frame with BulkMoveTo.
-- Hit stop (Data.HitReact, Util.HitReactRules): a turret or player hit stops a monster for a moment (no walk, no new
-- swing; its attack timer waits), then it can't be stopped again for a while, so a horde under fire still moves.
-- War bells (Lure) make ground monsters near them turn on the bell for a while; launch pads (Fling) throw monsters back
-- in an arc (Data.Gadgets, StructureEffectService).
-- Grit (Data.Grit, Util.Grit; user request 2026-12-31): one shared limit on everything that holds, slows or moves a
-- monster. Hold, Move, Take, Slow, Fling, a bell's stop and the hit stop are the only ways to do it, and all pay from it.
-- Monster powers (Services.MonsterPowers, Data.MonsterPowers): EnemyService only offers hooks. SetPowers gives it the
-- spawn / death / damage hooks; a monster's state.Drive moves it for a frame (a charge, a burrow, a lit fuse, a shooter
-- standing to shoot); a Knock arc can carry OnLand (a leap); burrowed monsters are left out of GetEnemies(), so turrets,
-- soldiers, structure effects, bells, pads and manned turrets can't target them. A boss wave can have two bosses: the
-- boss bar shows their names joined with " & " and their summed health.

local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local EnemyModels = require(script.Parent.EnemyModels)
local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local Fx = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Fx"))
local HitReact = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("HitReact"))
local HitReactRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("HitReactRules"))
local TurretActRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("TurretActRules"))
local Grit = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("Grit"))
local LaunchPadMath = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("LaunchPadMath"))
local H = GameConfig.Hunt

local RunState = RS:WaitForChild("RunState")
local SpawnRifts = require(script.Parent.SpawnRifts)

local PATH_PARAMS = { AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 8 }
local SPREAD = 3         -- random sideways offset so enemies don't walk single file
local LEG_LENGTH = 160   -- max straight-line length of one path request
local NUDGES = { 40, -40, 80, -80, 120, -120 }
local FLY_STEP = 24

local EnemyService = {}
EnemyService.Died = Instance.new("BindableEvent") -- (enemyState, killedByPlayer: boolean, source)

local enemies = {}   -- [model] = state
local targetable = {} -- enemies minus the burrowed and the taken ones (Take): what GetEnemies() gives turrets, soldiers and structures
local count = 0
local heldCount = 0  -- monsters a turret or a bell is holding now (state.Held): Data.Grit.Share limits them
local waveNow = 1    -- RunState Wave, read once a frame (Grit refills slower in later waves)
local reserved = 0   -- monsters a power is about to spawn (a split, a summon): the wave waits for them too
local pathCache = {} -- [spawnPart] = { Vector3 } ground points
local folder
local dyingFolder -- workspace.DyingEnemies: killed enemies wait here (hidden by clients) until they are destroyed
local rng = Random.new()
local bossList = {} -- living bosses in spawn order (a boss wave can have two), shown together on the HUD
local powers -- Services.MonsterPowers hooks (SetPowers): OnSpawn, OnRemove, Absorb, Interrupt, Clear
local huntProvider -- who the enemies hunt (SetHuntProvider, CombatService)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function setCount(n)
	count = n
	RunState:SetAttribute("EnemiesAlive", n + reserved)
end

-- The boss bar: the living bosses' names joined with " & ", their summed health, and whether any is enraged
-- (RunState BossName, BossHealth, BossMaxHealth, BossEnraged).
local function updateBossHud()
	local names, hp, max, enraged = {}, 0, 0, false
	for i = #bossList, 1, -1 do
		if not enemies[bossList[i].Model] then table.remove(bossList, i) end
	end
	for _, b in ipairs(bossList) do
		table.insert(names, b.Data.Name)
		hp += math.max(0, b.Health)
		max += b.MaxHealth
		if b.Enraged then enraged = true end
	end
	RunState:SetAttribute("BossName", table.concat(names, " & "))
	RunState:SetAttribute("BossHealth", math.ceil(hp))
	RunState:SetAttribute("BossMaxHealth", max)
	RunState:SetAttribute("BossEnraged", enraged)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Height of the ground (terrain or plaza) at x, z. The ground doesn't change during a run, so heights are cached on a
-- GROUND_CELL grid and blended between the four corners (smooth on slopes): a horde of 300 cost ~50 ms of raycasts a
-- second without it. PrecomputePaths (each run start, after the map is swapped in) clears the cache.
local GROUND_CELL = 2
local groundCache = {}
local function rawGroundY(x, z)
	rayParams.FilterDescendantsInstances = { workspace.Terrain, workspace.Map:FindFirstChild("Plaza") }
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), rayParams)
	return hit and hit.Position.Y or 0
end
local function groundCell(ix, iz)
	local key = (ix + 32768) * 65536 + (iz + 32768)
	local y = groundCache[key]
	if y == nil then
		y = rawGroundY(ix * GROUND_CELL, iz * GROUND_CELL)
		groundCache[key] = y
	end
	return y
end
function EnemyService:GroundY(x: number, z: number): number
	local fx, fz = x / GROUND_CELL, z / GROUND_CELL
	local ix, iz = math.floor(fx), math.floor(fz)
	local tx, tz = fx - ix, fz - iz
	local a, b = groundCell(ix, iz), groundCell(ix + 1, iz)
	local c, d = groundCell(ix, iz + 1), groundCell(ix + 1, iz + 1)
	return (a + (b - a) * tx) * (1 - tz) + (c + (d - c) * tx) * tz
end
function EnemyService:ClearGroundCache()
	table.clear(groundCache)
end

local function ground(x, z)
	return Vector3.new(x, EnemyService:GroundY(x, z), z)
end

-- Map centre (the plaza; maps are centred on the origin).
local function mapCenter(): Vector3
	local map = workspace:FindFirstChild("Map")
	local plaza = map and map:FindFirstChild("Plaza")
	if plaza and (plaza:IsA("BasePart") or plaza:IsA("Model")) then
		local p = plaza:IsA("BasePart") and plaza.Position or plaza:GetPivot().Position
		return Vector3.new(p.X, 0, p.Z)
	end
	return Vector3.zero
end

-- End of a gate route: Hunt.RouteEndRadius from the map centre on the side facing `from`.
local function coreApproachPoint(from: Vector3): Vector3
	local center = mapCenter()
	local dir = flat(from - center)
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, 1)
	local p = center + dir * H.RouteEndRadius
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

-- Enemies start GameConfig.Hunt.SpawnDistance studs from the map centre, partway along the gate route (user request
-- 2026-12-14: spawn closer, not at the map edges). The route is cut where it first comes that close; a rift
-- (SpawnRifts) marks the spot while its side is open (Services.SpawnSides). Routes that start closer than that are kept
-- whole.
local function trimPath(points, flying)
	local D = GameConfig.Hunt.SpawnDistance
	if not D or #points < 2 then return points end
	local function dist(p) return math.sqrt(p.X * p.X + p.Z * p.Z) end
	if dist(points[1]) <= D then return points end
	for i = 2, #points do
		local db = dist(points[i])
		if db <= D then
			local a, b = points[i - 1], points[i]
			local da = dist(a)
			local p = a:Lerp(b, math.clamp((da - D) / math.max(da - db, 1e-3), 0, 1))
			local out = { flying and p or ground(p.X, p.Z) }
			for j = i, #points do table.insert(out, points[j]) end
			return out
		end
	end
	return points
end

local function getPath(spawnPart, flying)
	local key = flying and ("fly:" .. spawnPart:GetFullName()) or spawnPart
	if not pathCache[key] then
		local full = flying and flyingPath(spawnPart) or computePath(spawnPart)
		pathCache[key] = trimPath(full, flying)
	end
	return pathCache[key]
end

function EnemyService:InvalidatePaths()
	table.clear(pathCache)
end

function EnemyService:PrecomputePaths()
	table.clear(groundCache) -- a new run (maybe a new map): heights are measured again
	SpawnRifts.Clear() -- a new run (maybe a new map): Services.SpawnSides places the open sides' rifts after this
	for _, sp in ipairs(self:GetSpawns()) do
		getPath(sp, false)
		getPath(sp, true)
	end
end

-- The cached route for a spawn: Services.SpawnSides puts the rift where the ground route starts (tests and tools use it too).
function EnemyService:GetRoute(spawnPart, flying)
	return getPath(spawnPart, flying)
end

-- every side of the map, open or not (the open ones: Services.SpawnSides:Open())
function EnemyService:GetSpawns()
	return workspace.Map.EnemySpawns:GetChildren()
end

-- stats = { Health, Damage, HitMult (share of Damage a player takes), StructureDamage, Speed }, and optionally (monster
-- powers): At = a ground point to appear at instead of the gate route (it hunts at once; no rift burst), Offset = its
-- sideways offset on the route (a Swarm pack walks close together), CoinMult (minions, split copies, elites, a boss
-- pair), Extra = "Summon" / "Split" (spawned by a power: not part of the wave's count), Elite = the Data.Elites id,
-- NoSplit (a copy of itself never splits again), Born = true (it came out of a split or a summon) with BornFrom = "Split"
-- or "Summon" (model attributes Born and BornFrom: clients pick its entrance even when the MonsterFx event is dropped).
function EnemyService:Spawn(enemy, spawnPart, stats)
	local model = EnemyModels.Create(enemy)
	local at = typeof(stats.At) == "Vector3" and ground(stats.At.X, stats.At.Z) or nil
	local points = at and { at } or getPath(spawnPart, enemy.Flying)
	local sp = (GameConfig.Horde and GameConfig.Horde.Spread) or SPREAD
	local offset = typeof(stats.Offset) == "Vector3" and stats.Offset
		or (at and Vector3.zero or Vector3.new(rng:NextNumber(-sp, sp), 0, rng:NextNumber(-sp, sp)))
	local height = EnemyModels.RootHeight(enemy)
	local g = points[1] + offset

	local state = {
		Model = model, Root = model.PrimaryPart, Data = enemy,
		Health = stats.Health, MaxHealth = stats.Health,
		Damage = stats.Damage, HitMult = stats.HitMult, StructureDamage = stats.StructureDamage, Speed = stats.Speed, AttackRate = enemy.AttackRate,
		Points = points, Index = 2, Offset = offset, Height = height,
		Ground = g, Position = g + Vector3.new(0, height, 0), NextAttack = 0,
		Hunting = false, NextRepath = 0, Direct = (enemy.Flying or (enemy.Abilities and table.find(enemy.Abilities, "Phase"))) and true or false,
		Phase = (enemy.Abilities and table.find(enemy.Abilities, "Phase")) and true or false,
		Bob = rng:NextNumber(0, math.pi * 2),
		Radius = EnemyModels.Radius(enemy), SlowUntil = 0, SlowFactor = 1, NextScan = 0,
		StopUntil = 0, ImmuneUntil = 0, -- hit stop (EnemyService:Damage, Data.HitReact)
		Fill = model.PrimaryPart.HealthBar.Back.Fill,
		CoinMult = tonumber(stats.CoinMult) or 1, Extra = stats.Extra, Elite = stats.Elite, NoSplit = stats.NoSplit,
	}
	if at then
		-- out of a split or a summon: it hunts the nearest player at once (D7)
		state.Hunting, state.NextRepath = true, 0
		state.HuntRoot = huntProvider and huntProvider.Nearest(g) or nil
	end
	model:PivotTo(CFrame.new(state.Position))
	if not at then SpawnRifts.Burst(spawnPart) end
	model:SetAttribute("Health", state.Health)
	model:SetAttribute("MaxHealth", state.MaxHealth)
	if stats.Born then
		model:SetAttribute("Born", workspace:GetServerTimeNow())
		model:SetAttribute("BornFrom", stats.BornFrom)
	end
	if stats.Elite then model:SetAttribute("Elite", stats.Elite) end
	model.Parent = folder

	enemies[model] = state
	targetable[model] = state
	setCount(count + 1)
	if enemy.IsBoss then
		table.insert(bossList, state)
	end
	if powers then
		local ok, err = pcall(powers.OnSpawn, state)
		if not ok then warn("[EnemyService] powers OnSpawn: " .. tostring(err)) end
	end
	if enemy.IsBoss then updateBossHud() end
	return state
end

local function remove(state, killedByPlayer, source)
	if not enemies[state.Model] then return end
	enemies[state.Model] = nil
	targetable[state.Model] = nil
	setCount(count - 1)
	if state.Held then
		state.Held = nil
		heldCount -= 1
	end
	local model = state.Model
	if killedByPlayer and dyingFolder then
		-- Clients ragdoll a copy (EnemyRagdollController) and hide the original. The model leaves workspace.Enemies
		-- now (so every "enemy removed" effect plays at once) but is destroyed only Fx.Ragdoll.ServerLinger seconds
		-- later: client signal handlers can run after the change that fired them, and they need the Dead attribute
		-- and the parts to still be there. DeathFrom = where the killing shot came from (the ragdoll flies away from it).
		model:SetAttribute("Dead", true)
		if source and typeof(source.From) == "Vector3" then
			model:SetAttribute("DeathFrom", source.From)
		end
		local body = model:FindFirstChild("Body")
		if body and body:IsA("BasePart") then
			body.CanQuery = false
		end
		model.Parent = dyingFolder
		task.delay((Fx.Ragdoll and Fx.Ragdoll.ServerLinger) or 0.5, function()
			model:Destroy()
		end)
	else
		model:Destroy()
	end
	if state.Data.IsBoss then updateBossHud() end
	-- monster powers on death: a split, a bomber's pop, an Explosive elite's blast (spawns wait for the end of the frame)
	if powers then
		local ok, err = pcall(powers.OnRemove, state, killedByPlayer, source)
		if not ok then warn("[EnemyService] powers OnRemove: " .. tostring(err)) end
	end
	-- Died is a BindableEvent: it copies what it fires and can't copy a table that loops back on itself. A monster's
	-- Target can be a soldier (squad -> soldiers -> soldier) or a room carrying turrets (Children -> Host), so the
	-- listeners get the fields they read, not the live tables (Barracks check 2026-12-17: every kill of a monster
	-- fighting a soldier threw "tables cannot be cyclic", paid nothing and stopped the soldiers' step for that frame)
	EnemyService.Died:Fire({
		Data = state.Data, Model = model, Position = state.Position, Ground = state.Ground,
		Health = state.Health, MaxHealth = state.MaxHealth,
		CoinMult = state.CoinMult, Extra = state.Extra, Elite = state.Elite, -- Coins (RunPlayerService), the play log
	}, killedByPlayer, source and {
		Player = source.Player, CoinBonus = source.CoinBonus, Kind = source.Kind, From = source.From,
	})
end

-- Damage numbers: damage is summed per enemy and sent every DamageNumbers.BatchSeconds on the
-- DamageFx unreliable remote as a list of { position, amount, flags }.
-- flags = kind (1 Turret, 2 Mine, 4 Other) + 8 if big hit + 16 if boss, + 32 if part of a hit was blocked by a front
-- shield (Shielded) and + 64 if a hit went into a Ward or Armored shield (monster powers). Spiked rings, launch pads,
-- axe arches, lightning fences and flame braziers use the Mine colour (orange).
local FX_KIND = { Turret = 1, Mine = 2, Spikes = 2, LaunchPad = 2, AxeArch = 2, ShockFence = 2, Brazier = 2, Other = 4 }
local pendingFx = {} -- [state] = { Amount, Kind, Pos, Flags }
local function queueFx(state, amount, source, flags)
	if amount <= 0 or amount ~= amount or amount == math.huge then return end
	local kind = source and (source.Kind or (source.Player and "Turret")) or "Other"
	local p = pendingFx[state]
	if not p then
		p = { Amount = 0, Flags = 0 }
		pendingFx[state] = p
	end
	p.Amount += amount
	p.Kind = kind
	p.Pos = state.Position + Vector3.new(0, (state.Height or 2) * 0.8, 0)
	if flags and flags ~= 0 then p.Flags = bit32.bor(p.Flags, flags) end
end

local function flushFx(remote)
	if not next(pendingFx) then return end
	local cfg = GameConfig.DamageNumbers
	local batch = {}
	for state, p in pairs(pendingFx) do
		local flags = (FX_KIND[p.Kind] or 4) + (p.Flags or 0)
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

-- Deals damage. Returns true if this killed the enemy, and then what the hit had left past its health (after shields
-- took their part: a turret's overkill carries only that on).
-- source = { Player, CoinBonus, Kind? ("Turret" | "Mine"), From?, Single? } of whoever dealt the damage (optional).
-- Taker = the placed turret that hits, when it may have taken the monster off the lane (Take).
-- Single = a single shot (a turret's direct shot, a soldier's blow): a front shield (Shielded) blocks part of it when
-- it comes from the front (From). A burrowed monster takes no damage (only math.huge: kill all).
-- The client drives the health bar fill from the Health attribute (EnemyHealthBarController).
function EnemyService:Damage(state, amount: number, source): (boolean, number?)
	if not enemies[state.Model] or amount <= 0 then return false end
	if state.Burrowed and amount ~= math.huge then return false end
	-- taken (EnemyService:Take): only what took it can hurt it
	if state.Gone and amount ~= math.huge and not (source and source.Taker ~= nil and source.Taker == state.Gone.By) then return false end
	local shown, flags = amount, 0
	if powers and state.Absorb then
		-- monster powers: a Ward / Armored shield takes the hit first, a front shield blocks part of a single shot
		amount, shown, flags = powers.Absorb(state, amount, source)
	end
	state.LastHitAt = os.clock()
	queueFx(state, math.min(shown, state.Health + (shown - amount)), source, flags)
	if amount <= 0 then return false end -- all of it went into a shield: no health lost, no hit stop
	state.Health -= amount
	if state.Health <= 0 then
		local over = -state.Health
		state.Model:SetAttribute("Health", 0)
		remove(state, true, source)
		return true, over
	end
	state.Model:SetAttribute("Health", state.Health)
	if state.Data.IsBoss then updateBossHud() end
	-- hit stop (Data.HitReact): a turret or player hit stops the monster for StopSeconds (step skips it), unless it is
	-- still immune from its last stop or can't be stopped right now (NoStop: a Tank, a dashing Charge, a Leap in the
	-- air). Its attack timer waits out the stop: a swing that was due comes after it.
	if HitReact.Enabled and HitReactRules.SourceStops(HitReact, source) then
		local now = os.clock()
		local stopUntil, immuneUntil = HitReactRules.TryStop(HitReact, now, state.ImmuneUntil, state.Data.IsBoss, state.NoStop)
		-- it pays from the monster's grit (only the top half of it), unless it is held longer than that anyway
		if stopUntil and stopUntil > (state.HoldUntil or 0) and self:PayStop(state, stopUntil - now) then
			state.StopUntil, state.ImmuneUntil = stopUntil, immuneUntil
			state.NextAttack = math.max(state.NextAttack, now) + (stopUntil - now)
		end
	end
	return false
end

-- Heals a monster (monster powers: a healer's pulse, a Regenerating elite), up to its max health.
function EnemyService:Heal(state, amount: number)
	if not enemies[state.Model] or not (amount > 0) or state.Health >= state.MaxHealth then return end
	state.Health = math.min(state.MaxHealth, state.Health + amount)
	state.Model:SetAttribute("Health", state.Health)
	if state.Data.IsBoss then updateBossHud() end
end

-- The boss bar again (a boss's rage changed: BossEnraged).
function EnemyService:RefreshBossHud()
	updateBossHud()
end

---------------------------------------------------------------- Grit: holding, slowing and moving monsters (Data.Grit)
-- The only ways to stop, slow or move a monster, for turrets, bells, pads and hit stops alike. Each pays from the
-- monster's own allowances (state.Grit, made the first time something works on it), so no mix of them can keep it from
-- walking for good. A monster that has none left shrugs it off (attribute ShrugAt, a short shake on clients).
local function gritOf(state, now)
	local g = state.Grit
	if not g then
		g = Grit.New(now, state.Speed)
		state.Grit = g
		state.GritCost = Grit.Cost(state.Data.IsBoss, state.Elite ~= nil)
	end
	return g, state.GritCost
end

local function shrug(state, now)
	if now < (state.NextShrug or 0) then return end
	state.NextShrug = now + (Grit.Data.ShrugEvery or 1)
	state.Model:SetAttribute("ShrugAt", workspace:GetServerTimeNow())
end

-- Back on the ground after a move: a monster still on its gate route goes on from the point nearest to where it is now
-- (never one it hadn't nearly reached), a hunter looks for its way again.
local ROUTE_BACK, ROUTE_ON = 14, 4 -- route points looked at behind and ahead of the one it was walking to
local function backOnRoute(s)
	s.Chase, s.NextRepath = nil, 0
	if s.Hunting or #s.Points < 2 then return end
	local g, best, bestD = s.Ground, s.Index, math.huge
	for i = math.max(2, s.Index - ROUTE_BACK), math.min(#s.Points, s.Index + ROUTE_ON) do
		local dx, dz = s.Points[i].X + s.Offset.X - g.X, s.Points[i].Z + s.Offset.Z - g.Z
		local d = dx * dx + dz * dz
		if d < bestD then best, bestD = i, d end
	end
	local nxt = s.Points[best + 1]
	if nxt and flat(nxt + s.Offset - g).Magnitude < flat(nxt - s.Points[best]).Magnitude then best += 1 end
	s.Index = best
end

-- The footprints a move of `dist` studs from g could meet: none for ghosts, only rooms for flyers. over = true: it may
-- fly over what its arc clears (their Top is filled in).
local solidProvider
local castle -- Services.CastleHunt (SetCastle): leads monsters round and into a castle; nil without one (GameConfig.Castle.On)
local function solidsNear(s, g, dist, over)
	local out = {}
	if s.Phase or not solidProvider then return out end
	for _, b in ipairs(solidProvider.Solids()) do
		if b.Room or not s.Data.Flying then
			local dx, dz, r = b.X - g.X, b.Z - g.Z, b.Reach + (s.Radius or 2) + dist + 1
			if dx * dx + dz * dz < r * r then
				if over then
					local o = b.Obj
					b.Top = o and o.CFrame and o.Size and o.CFrame.Y + o.Size.Y / 2 or math.huge
				end
				table.insert(out, b)
			end
		end
	end
	return out
end

-- Where a move of a monster to `to` (on the ground) really ends: as far as its Move allowance reaches and at a safe spot:
-- never into or through a placed structure (over = true: over the ones an arc of `arc` studs clears), at most
-- Data.Grit.Move.MaxClimb up or down. Nothing is paid yet (Grit.PayMove). Returns the spot, studs, seconds and arc, or nil.
local function landing(state, g, now, cost, to: Vector3, arc: number, seconds: number, held: number, over: boolean?)
	local from, d = state.Ground, flat(to - state.Ground)
	local dist = d.Magnitude
	local studs, secs = Grit.CanMove(g, now, waveNow, cost, dist, seconds, held)
	if secs <= 0 then return nil end
	if studs <= 0 then return from, 0, secs, arc end
	local M = Grit.Data.Move
	local r = (state.Radius or 2) - 0.25 -- (one that hits a wall stands right against it: it can still be thrown off)
	local land, got, high = LaunchPadMath.FlingLanding(from, d.Unit, studs, {
		MinDist = math.min(M.Min, studs), Radius = r, MaxRadius = math.max(M.MaxRadius, flat(from).Magnitude),
		MaxClimb = M.MaxClimb, Solids = solidsNear(state, from, studs, over),
		GroundY = function(x, z) return EnemyService:GroundY(x, z) end,
		ArcFrac = arc / dist, ArcMin = 0, ArcMax = math.huge,
	})
	if not land then return nil end
	return land, got, math.max(secs * got / studs, M.MinSeconds), high
end

-- A hit stop (Damage) of `seconds`: true when the monster's grit lets it happen.
function EnemyService:PayStop(state, seconds: number): boolean
	local now = os.clock()
	local g, cost = gritOf(state, now)
	return Grit.Stop(g, now, waveNow, cost, seconds)
end

-- Makes a monster stand (dance, slip, sleep, ...) for up to `seconds`; `kind` tells clients how it looks (attributes
-- HoldKind and HoldUntil, server time), `by` = what holds it (kept as state.HoldBy while it does). Returns the seconds it
-- really stands from now: less when its grit runs short, 0 when it shrugs it off, when enough others are held already
-- (Data.Grit.Share), or when it can't be held right now (in the air, underground, a Tank, a dash: NoStop).
function EnemyService:Hold(state, kind: string, seconds: number, by): number
	if not enemies[state.Model] or state.Burrowed or state.Knock or state.Gone or not (seconds > 0) then return 0 end
	local now = os.clock()
	local left = math.max((state.HoldUntil or 0) - now, 0)
	if state.Frozen then return math.min(left, seconds) end -- a rare pull's freeze: it stands anyway
	if state.NoStop or (not state.Held and heldCount >= Grit.MaxHeld(count)) then
		shrug(state, now)
		return 0
	end
	local g, cost = gritOf(state, now)
	local got = Grit.Hold(g, now, waveNow, cost, seconds, left)
	if got <= 0 then
		shrug(state, now)
		return 0
	end
	if not state.Held then
		state.Held = true
		heldCount += 1
	end
	if got > left then
		state.HoldUntil, state.HoldBy = now + got, by
		state.Model:SetAttribute("HoldKind", kind)
		state.Model:SetAttribute("HoldUntil", workspace:GetServerTimeNow() + got)
	end
	return got
end

-- `by` lets go of one it holds before the time is over: it stands for at most `seconds` more, and what it didn't stand goes back to its grit.
function EnemyService:Unhold(state, by, seconds: number)
	local now = os.clock()
	local left = (state.HoldUntil or 0) - now
	if state.HoldBy ~= by or state.Gone or state.Knock or state.Frozen or left <= seconds then return end
	local g, cost = gritOf(state, now)
	Grit.Back(g, cost, left - seconds)
	state.HoldUntil = now + seconds
	state.Model:SetAttribute("HoldUntil", workspace:GetServerTimeNow() + seconds)
end

-- Where a taken monster comes back out: opts.To of its Take, paid from its Move allowance like any move (the time is paid
-- already); with too little of it left it gets only part of the way, with none, or no safe spot: nil, it stays where it was.
local function wayOut(state, opts, to, now)
	if type(to) == "function" then
		local ok, at = pcall(to, state)
		if not ok then warn("[EnemyService] a taken monster's To: " .. tostring(at)) end
		to = ok and at or nil
	end
	if not to then return nil end
	local g, cost = gritOf(state, now)
	local away = Grit.Data.Move.MinSeconds -- (CanMove wants a time: one that is paid)
	local land, studs = landing(state, g, now, cost, to, opts.Over and opts.Arc or 0, away, away, opts.Over)
	if not land or studs <= 0 then return nil end
	Grit.PayMove(g, cost, studs, away, away)
	return land
end

-- Takes a monster off the lane (eaten, lifted, abducted, in the bin) for up to `seconds`, never longer than
-- Data.TurretActRules Hit.MaxGone, paid like a hold. It is NOT a kill and does no damage: it stays alive, still counts for
-- the wave, and comes back when the time is over, whatever happens to the one that took it (Release brings it back early).
-- While it is away nothing can target or hurt it but `by`, the placed turret that took it (source.Taker).
-- opts = { To = where it comes back out: a point on the ground, settled and paid at once, or a function(state) -> point, asked
--          when it comes back (nil: where it was). It gets there as far as its Move allowance and Move's safety rules let it,
--          Over, Arc = true and how many studs high: it may go over the structures such an arc clears,
--          OnBack = fn(state) once it is back }  (just a function: OnBack)
-- Attributes for clients: HoldKind "Gone", HoldUntil and GoneKind = `kind`. Returns the seconds it is gone and where it will
-- come out (not known yet when To is a function: nil); 0: bosses and Tanks are never taken, nor one in the air, underground,
-- with no grit left or only just back.
function EnemyService:Take(state, kind: string, seconds: number, by, opts): (number, Vector3?)
	if not enemies[state.Model] or state.Burrowed or state.Knock or state.Gone or state.Frozen or not (seconds > 0) then return 0, nil end
	local now = os.clock()
	if state.Data.IsBoss or state.NoStop or state.NoFling or now < (state.NextTake or 0) or (not state.Held and heldCount >= Grit.MaxHeld(count)) then
		shrug(state, now)
		return 0, nil
	end
	local most = TurretActRules.Hit.MaxGone
	local g, cost = gritOf(state, now)
	local got = math.min(Grit.Hold(g, now, waveNow, cost, math.min(seconds, most), math.max((state.HoldUntil or 0) - now, 0)), most)
	if got <= 0 then
		shrug(state, now)
		return 0, nil
	end
	if type(opts) == "function" then opts = { OnBack = opts } end
	opts = opts or {}
	if powers and state.Drive then powers.Interrupt(state) end -- a charge or a fuse is cut short
	if not state.Held then
		state.Held = true
		heldCount += 1
	end
	state.HoldUntil, state.HoldBy = math.max(state.HoldUntil or 0, now + got), by
	local out = opts.To
	if out and type(out) ~= "function" then out = wayOut(state, opts, out, now) or state.Ground end
	state.Gone = { By = by, Until = now + got, Opts = opts, Out = out }
	targetable[state.Model] = nil
	state.Model:SetAttribute("GoneKind", kind)
	state.Model:SetAttribute("HoldKind", "Gone")
	state.Model:SetAttribute("HoldUntil", workspace:GetServerTimeNow() + got)
	return got, type(out) ~= "function" and (out or state.Ground) or nil
end

-- A taken monster is back on the lane: at `to` (a point or a function, Take), or where it was (a structure placed there
-- meanwhile pushes it out: pushOut).
local function comeBack(state, now, to)
	local gone = state.Gone
	state.Gone, state.NextTake = nil, now + (TurretActRules.Hit.TakeAgain or 0)
	if not enemies[state.Model] then return end
	local out = to
	if out and out ~= gone.Out or type(out) == "function" then out = wayOut(state, gone.Opts, out, now) end
	if out and flat(out - state.Ground).Magnitude > 0.05 then
		state.Ground = Vector3.new(out.X, state.Data.Flying and state.Ground.Y or EnemyService:GroundY(out.X, out.Z), out.Z)
		state.Position = state.Ground + Vector3.new(0, state.Height, 0)
		state.Jumped = true -- (its model moves this frame, however far it is)
		state.Target = nil
		backOnRoute(state)
	end
	targetable[state.Model] = state
	state.HoldUntil = math.min(state.HoldUntil or now, now)
	state.NextScan, state.NextRepath = 0, 0
	state.Model:SetAttribute("HoldKind", nil)
	state.Model:SetAttribute("HoldUntil", workspace:GetServerTimeNow())
	if gone.Opts.OnBack then
		local ok, err = pcall(gone.Opts.OnBack, state)
		if not ok then warn("[EnemyService] a taken monster's OnBack: " .. tostring(err)) end
	end
end

-- `by` lets go of one monster it took before the time is over: it comes out at `to` (a point or a function; nil: where its
-- Take said). false when `by` hasn't got it.
function EnemyService:Back(state, by, to): boolean
	local gone = state.Gone
	if not gone or gone.By ~= by then return false end
	comeBack(state, os.clock(), to or gone.Out)
	return true
end

-- `by` decides now where one it took will come out when it does (`to` a point, paid at once as in Take). Returns that place, or nil: `by` hasn't got it.
function EnemyService:Settle(state, by, to: Vector3): Vector3?
	local gone = state.Gone
	if not gone or gone.By ~= by then return nil end
	gone.Out = wayOut(state, gone.Opts, to, os.clock()) or state.Ground
	return gone.Out
end

-- Whatever `by` (a placed turret) has taken comes back at once where it was: it is moved, sold, destroyed, or the run ends.
function EnemyService:Release(by)
	local now = os.clock()
	for _, s in pairs(enemies) do
		if s.Gone and s.Gone.By == by then comeBack(s, now) end
	end
end

-- How many monsters are held now, and how many may be (the bench and the tests read it).
function EnemyService:HeldCount(): (number, number)
	return heldCount, Grit.MaxHeld(count)
end

-- Slows an enemy (factor < 1) for a while; the strongest active slow wins, and none goes under Data.Grit.Slow.
function EnemyService:Slow(state, factor: number, duration: number)
	local now = os.clock()
	factor = Grit.Slow(factor)
	if now > state.SlowUntil or factor < state.SlowFactor then state.SlowFactor = factor end
	state.SlowUntil = math.max(state.SlowUntil, now + duration)
end

-- Pushes, pulls or throws a monster to `to` (on the ground) in `seconds`, `arc` studs high at the top (0: it slides).
-- It gets as far as its grit allows and to a safe spot: never into or through a placed structure (opts.Over = true: over
-- the ones its arc clears), at most Data.Grit.Move.MaxClimb up or down. Returns the studs it moves and the seconds that
-- takes; 0, 0 when it shrugs it off, nothing safe is near, or it can't be moved: bosses, Tanks (NoFling), in the air,
-- underground. opts = { Over, Flip (turns a backflip), OnLand (fn(state) when it lands, if it is still alive) }.
function EnemyService:Move(state, to: Vector3, arc: number, seconds: number, _by, opts): (number, number)
	if not enemies[state.Model] or state.Knock or state.Burrowed or state.Frozen or state.Gone then return 0, 0 end
	local now = os.clock()
	if state.Data.IsBoss or state.NoFling then
		shrug(state, now)
		if state.NoFling and powers and powers.Refused then powers.Refused(state, "Fling") end
		return 0, 0
	end
	local from, held = state.Ground, math.max((state.HoldUntil or 0) - now, 0)
	local g, cost = gritOf(state, now)
	local land, studs, secs
	land, studs, secs, arc = landing(state, g, now, cost, to, arc or 0, seconds, held, opts and opts.Over)
	if not land then
		shrug(state, now)
		return 0, 0
	end
	Grit.PayMove(g, cost, studs, secs, held)
	if powers and state.Drive then powers.Interrupt(state) end -- a charge or a fuse is cut short
	local onLand = opts and opts.OnLand
	state.Knock = {
		From = from, To = land, T0 = now, Dur = secs, Arc = arc or 0, Flip = opts and opts.Flip or nil,
		OnLand = function(s)
			backOnRoute(s)
			if onLand then onLand(s) end
		end,
	}
	state.HoldUntil = math.max(state.HoldUntil or 0, now + secs)
	return studs, secs
end
---------------------------------------------------------------- end of the Grit block

-- Things enemies attack (structures from PlacementService, players in reach from CombatService).
-- provider = { Find(state) -> target?, Distance(target, groundPos) -> studs, ClosestPoint(target, groundPos) -> Vector3,
--              Damage(target, amount, state), Alive(target, state) -> boolean, SkipFlying = true? }
-- Providers are asked in the order they were added; the first one that finds a target wins.
-- SkipFlying providers (structures) are ignored by flyers.
local providers = {}
-- Rare-pull CATACLYSM (Shared.Util.PullMoment, RollService): time stops for monsters within `radius` of `center`
-- for `seconds`: they don't move or attack, and the model's Frozen attribute lets clients tint them.
-- Freeze and Knockback are a moment of the game (a rare pull's cutscene, once in an hour or so), not a turret: they don't
-- pay from the monsters' grit and aren't limited by it. Nothing else may use them.
function EnemyService:Freeze(center: Vector3, radius: number, seconds: number): number
	local now, n = os.clock(), 0
	for model, s in pairs(enemies) do
		local d = s.Ground - center
		if Vector3.new(d.X, 0, d.Z).Magnitude <= radius then
			s.HoldUntil = math.max(s.HoldUntil or 0, now + seconds)
			s.Frozen = true
			model:SetAttribute("Frozen", true)
			n += 1
		end
	end
	return n
end

-- ...then the Shatter blasts them `studs` away from `center` over `slide` seconds (bosses x bossMult) and stuns them
-- for `stun` seconds. No damage.
function EnemyService:Knockback(center: Vector3, radius: number, studs: number, stun: number, slide: number, bossMult: number?): number
	local now, n = os.clock(), 0
	for model, s in pairs(enemies) do
		local d = s.Ground - center
		local flatD = Vector3.new(d.X, 0, d.Z)
		if s.Burrowed or s.Gone or (s.Knock and s.Knock.Arc) then continue end -- under the ground, taken, or in the air
		if flatD.Magnitude <= radius or s.Frozen then
			if powers and s.Drive then powers.Interrupt(s) end
			local dir = flatD.Magnitude > 0.1 and flatD.Unit or Vector3.new(math.cos(n), 0, math.sin(n))
			local dist = studs * (s.Data.IsBoss and (bossMult or 0.5) or 1)
			local to = s.Ground + dir * dist
			s.Knock = { From = s.Ground, To = to, T0 = now, Dur = math.max(slide or 0.35, 0.05) }
			s.HoldUntil = now + (stun or 1.5)
			if s.Frozen then
				s.Frozen = false
				model:SetAttribute("Frozen", nil)
			end
			n += 1
		end
	end
	return n
end

function EnemyService:AddTargetProvider(provider)
	table.insert(providers, provider)
end

-- A lure (Tempt): state.Bait = { Obj = the turret that lures it, At = the point on the ground it goes to, Until }. A target
-- like any other: the monster walks there and grabs at it. It only hurts the turret when that stands on the ground (up on a
-- wall there is nothing in reach: what it touches there is the wall, and that comes first anyway).
local BAIT = {
	Distance = function(b, g) return flat(b.At - g).Magnitude end,
	ClosestPoint = function(b) return b.At end,
	Alive = function(b) return not b.Obj.Dead and os.clock() < b.Until end,
	Damage = function(b, amount, s)
		if b.Obj.Blocker and solidProvider then solidProvider.TP.Damage(b.Obj, amount, s) end
	end,
}
local function findTarget(state)
	local bait = state.Bait
	if bait and not BAIT.Alive(bait) then state.Bait, bait = nil, nil end
	if bait and castle and castle.Behind(state, bait, BAIT) then bait = nil end
	for _, p in ipairs(providers) do
		if not (p.SkipFlying and state.Data.Flying) then
			local t = p.Find(state)
			if t and castle and castle.Behind(state, t, p) then t = nil end -- (a castle wall stands between them)
			if bait and solidProvider and p == solidProvider.TP then
				-- as a war bell's: after what it touches, before a decoy and a player in reach; of two calls the nearer one
				local d = t and p.Distance(t, state.Ground)
				if t and (d <= (state.Radius or 2) + 0.75 or t == state.LureObj and d < BAIT.Distance(bait, state.Ground)) then return t, p end
				return bait, BAIT
			end
			if t then return t, p end
		end
	end
	return nil
end

-- Footprints monsters can't enter (PlacementService): { Solids() -> { { CF, X, Z, HX, HZ, Reach, Obj, Room } },
-- TP = the structure target provider }. See pushOut.
function EnemyService:SetSolidProvider(provider)
	solidProvider = provider
end

-- Services.CastleHunt says where monsters go when there is a castle (its hooks are listed there). -> the structures' provider
function EnemyService:SetCastle(hooks)
	castle = hooks
	return solidProvider and solidProvider.TP
end

-- War bells (StructureEffectService, Data.Gadgets.Bell): a ringing bell makes a ground monster turn on it until untilTime
-- (os.clock()): state.LureObj / LureUntil, read by PlacementService's target provider, which ranks the bell as a lure
-- (with the decoys' AttractRadius): after a structure the monster touches and a soldier next to it (the soldiers'
-- provider is first in the list), before a player in reach. When the lure runs out the monster lets go of the bell
-- unless the bell is in reach. It looks for its target again at once (NextScan). While it answers one bell, another
-- bell's call only takes it if that bell is nearer (two bells can't walk a monster back and forth between them).
-- stop (seconds, optional): the shockwave also stops it (no damage), at most once per stopImmune seconds.
function EnemyService:Lure(state, obj, untilTime: number, stop: number?, stopImmune: number?): boolean
	if not enemies[state.Model] or not solidProvider or state.Data.Flying then return false end
	if state.NoLure or state.Burrowed then -- a Tank doesn't answer bells (monster powers); a burrower can't hear them
		if state.NoLure and powers and powers.Refused then powers.Refused(state, "Lure") end
		return false
	end
	local cur, tp = state.LureObj, solidProvider.TP
	if cur and cur ~= obj and not cur.Dead and os.clock() < (state.LureUntil or 0)
		and tp.Distance(cur, state.Ground) <= tp.Distance(obj, state.Ground) then
		return false
	end
	state.LureObj, state.LureUntil = obj, untilTime
	state.NextScan = 0 -- turn at once
	if stop and stop > 0 then
		local now = os.clock()
		if now >= (state.LureStopImmune or 0) then
			local held = self:Hold(state, "Bell", stop, obj) -- (pays from its grit like every hold)
			if held > 0 then state.LureStopImmune = now + held + (stopImmune or 2.5) end
		end
	end
	return true
end

-- A turret that monsters can't resist (the hungry chest): a ground monster goes for the point `at` on the ground by `obj` for
-- up to `seconds`, whatever it was doing, ranked as a ringing bell (Lure): after a structure it touches and a soldier next to
-- it, before a player in reach. It pays from the monster's grit (Data.Grit.Lure), so nothing keeps a horde busy for good.
-- Returns the seconds it goes for it from now: 0 when it can resist. Bosses, Tanks, flyers and ghosts always can.
function EnemyService:Tempt(state, obj, at: Vector3, seconds: number): number
	if not enemies[state.Model] or state.Data.IsBoss or state.Data.Flying or state.Phase or not (seconds > 0) then return 0 end
	if state.NoLure or state.Burrowed or state.Gone or state.Frozen then
		if state.NoLure and powers and powers.Refused then powers.Refused(state, "Lure") end
		return 0
	end
	local now = os.clock()
	local cur = state.Bait and BAIT.Alive(state.Bait) and state.Bait or nil
	if cur and cur.Obj ~= obj and flat(cur.At - state.Ground).Magnitude <= flat(at - state.Ground).Magnitude then return 0 end
	local had = cur and cur.Until - now or 0
	local g, cost = gritOf(state, now)
	local got = Grit.Lure(g, now, waveNow, cost, seconds, had)
	if got <= 0 then return 0 end
	state.Bait = { Obj = obj, At = at, Until = now + got }
	if not cur or cur.Obj ~= obj then state.NextScan = 0 end -- turn at once
	return got
end

-- Launch pads (StructureEffectService, Data.Gadgets.LaunchPad): throws a monster from where it stands to `to` (on the
-- ground, a spot the pad has checked) in `dur` seconds, arc studs high at the top, turning a backflip. It can't move or
-- attack until it has landed and lain still for `stun` seconds; pushOut leaves it alone in the air. Hunters look for
-- their way again on landing. It pays from the monster's grit, all or nothing: too little left and it isn't thrown.
function EnemyService:Fling(state, to: Vector3, arc: number, dur: number, stun: number?): boolean
	if not enemies[state.Model] or state.Knock or state.Burrowed or state.Gone then return false end
	if state.NoFling then -- a Tank can't be thrown (monster powers)
		if powers and powers.Refused then powers.Refused(state, "Fling") end
		return false
	end
	if state.Data.IsBoss then return false end -- (the pads leave bosses alone anyway; nothing else may throw one either)
	local now = os.clock()
	dur = math.max(dur, 0.1)
	local studs, down = flat(to - state.Ground).Magnitude, dur + (stun or 0)
	local held = math.max((state.HoldUntil or 0) - now, 0)
	local g, cost = gritOf(state, now)
	local ok, secs = Grit.CanMove(g, now, waveNow, cost, studs, down, held)
	if ok < studs - 1e-6 or secs < down - 1e-6 then
		shrug(state, now)
		return false
	end
	Grit.PayMove(g, cost, studs, down, held)
	if powers and state.Drive then powers.Interrupt(state) end -- a charge or a fuse is cut short
	state.Knock = { From = state.Ground, To = to, T0 = now, Dur = dur, Arc = arc, Flip = true }
	state.HoldUntil = math.max(state.HoldUntil or 0, now + down)
	state.NextRepath = now + dur
	return true
end

-- Who the enemies hunt (CombatService): { Nearest(groundPos, maxDist?) -> rootPart?, Alive(rootPart) -> boolean }
function EnemyService:SetHuntProvider(provider)
	huntProvider = provider
end

---------------------------------------------------------------- Barracks soldiers (Services.BarracksService)
-- Everything EnemyService does for the Barracks' soldiers is in this block. Their target provider goes first in the
-- list and gives way by itself to a structure the monster touches, so a monster picks, in order: a structure in its
-- way (touching it) > a soldier next to it (Data.Barracks Fight: within MonsterAggro, at most MaxEngaged on one
-- soldier, bosses always) > a structure that lures it (AttractRadius) > a player in reach; with none of those it
-- hunts the nearest player. Soldiers keep out of placed things like monsters do (Solids), and their hits show in
-- the turret colour (damage numbers).
function EnemyService:AddTargetProviderFirst(provider)
	table.insert(providers, 1, provider)
end
function EnemyService:Solids()
	return solidProvider and solidProvider.Solids() or nil
end
FX_KIND.Soldier = FX_KIND.Turret
---------------------------------------------------------------- end of the Barracks block

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Include
local function hasLineOfSight(from: Vector3, to: Vector3): boolean
	local placed = workspace:FindFirstChild("Placed")
	losParams.FilterDescendantsInstances = placed and { workspace.Terrain, placed } or { workspace.Terrain }
	return workspace:Raycast(from, to - from, losParams) == nil
end

-- Async path from the enemy to `goal`; until it arrives the enemy keeps its old chase path (or walks straight).
local pathsInFlight = 0
local function requestChasePath(s, goal: Vector3)
	if s.Pathing then return end
	s.Pathing = true
	pathsInFlight += 1
	task.spawn(function()
		local pts = computeLeg(s.Ground, goal)
		pathsInFlight -= 1
		s.Pathing = false
		if not enemies[s.Model] then return end
		if pts and #pts >= 2 then
			local out = {}
			for i = 2, #pts do out[#out + 1] = ground(pts[i].X, pts[i].Z) end
			s.Chase, s.ChaseIndex = out, 1
		else
			s.Chase = nil -- no path (e.g. walled in): walk straight; structures in the way get attacked
		end
	end)
end

-- Straight move on the ground toward `goal` (x, z). Returns the new ground point and facing.
local function moveStraight(g: Vector3, goal: Vector3, move: number)
	local d = flat(goal - g)
	if d.Magnitude < 0.05 then return g, nil end
	local ng = g + d.Unit * math.min(move, d.Magnitude)
	return Vector3.new(ng.X, EnemyService:GroundY(ng.X, ng.Z), ng.Z), d.Unit
end

-- The monsters turrets, soldiers, structure effects, bells, pads and manned turrets may target: every live monster but
-- the burrowed ones and the ones something has taken off the lane (Take). Read it, never change it.
function EnemyService:GetEnemies()
	return targetable
end

-- Every live monster, burrowed ones too (Services.MonsterPowers). Read it, never change it.
function EnemyService:AllEnemies()
	return enemies
end

function EnemyService:IsAlive(state): boolean
	return state ~= nil and state.Model ~= nil and enemies[state.Model] == state
end

-- Monsters a power is about to spawn (Services.MonsterPowers queues splits and summons for the end of the frame): they
-- count as alive, so a wave can't end between a splitter's death and its copies' spawn.
function EnemyService:Reserve(n: number)
	reserved = math.max(0, reserved + n)
	setCount(count)
end

function EnemyService:Count(): number
	return count + reserved
end

-- Admin monster strength (D32 MONSTERS, user request 2026-12-18: "i should get a slider for monster damage and health,
-- whatever i set it to should be the new strenght for that round in admin"): multipliers on every monster's health and
-- on every hit it lands (players, structures, soldiers, its powers' blasts and shots). RunManager's statsFor applies
-- them to each spawn; a change applies to the monsters alive at once (each keeps its share of health). Lasts until it
-- is set again or the server closes; never saved. RunState AdminMonsterHealth / AdminMonsterDamage show it to clients.
local adminHealth, adminDamage = 1, 1
function EnemyService:AdminMults(): (number, number)
	return adminHealth, adminDamage
end
function EnemyService:SetAdminMults(health: number, damage: number)
	local fh, fd = health / adminHealth, damage / adminDamage
	adminHealth, adminDamage = health, damage
	RunState:SetAttribute("AdminMonsterHealth", health)
	RunState:SetAttribute("AdminMonsterDamage", damage)
	local bossChanged = false
	for model, s in pairs(enemies) do
		if math.abs(fh - 1) > 1e-9 then
			-- MaxHealth first: a client that sees MaxHealth change with Health reads it as a rescale, not a hit (D22).
			-- Whole numbers, as at spawn (RunManager statsFor); the monster keeps its share of health.
			local share = s.Health / math.max(s.MaxHealth, 1e-9)
			s.MaxHealth = math.max(1, math.floor(s.MaxHealth * fh + 0.5))
			s.Health = math.clamp(s.MaxHealth * share, 1, s.MaxHealth)
			model:SetAttribute("MaxHealth", s.MaxHealth)
			model:SetAttribute("Health", s.Health)
			-- a Ward / Armored shield is a share of the monster's health when it is given (Powers.Support): it scales
			-- with it, else every pulse would refill it to its size from before the change
			if s.WardMax then
				s.WardMax *= fh
				s.WardHp = (s.WardHp or 0) * fh
			end
			if s.Data.IsBoss then bossChanged = true end
		end
		if math.abs(fd - 1) > 1e-9 then
			s.Damage = (s.Damage or 0) * fd
			s.StructureDamage = (s.StructureDamage or 0) * fd
		end
	end
	if bossChanged then updateBossHud() end
end

-- Monster powers (Services.MonsterPowers): the hooks, the nearest living player's root, the structure target provider
function EnemyService:SetPowers(p)
	powers = p
end
function EnemyService:NearestPlayer(pos: Vector3, maxDist: number?)
	return huntProvider and huntProvider.Nearest(pos, maxDist) or nil
end
function EnemyService:StructureProvider()
	return solidProvider and solidProvider.TP or nil
end

-- Under the ground (monster powers, Burrow): out of GetEnemies(), takes no damage, sunk `sink` studs below its usual
-- height (clients draw a mound over it), not pushed by the crowd or out of footprints. Model attribute Burrowed.
function EnemyService:SetBurrowed(state, on: boolean, sink: number?)
	if not enemies[state.Model] then return end
	state.Burrowed = on or nil
	state.Sink = on and (sink or 0) or nil
	targetable[state.Model] = (not on) and state or nil
	state.Model:SetAttribute("Burrowed", on or nil)
end

-- live enemies within radius studs (flat) of the map centre or of a living player that have stayed there at least
-- GameConfig.Horde.Rush.Linger seconds: the ones piling up at the base. Monsters walking in to a short-range turret die
-- within a second or two of crossing the radius and don't count (strong-turrets rerun 2026-12-16: with every monster
-- counted, a Beam with 42 studs of reach held the rush back a third of each wave while nothing got near it).
function EnemyService:CountWithin(radius: number): number
	if radius == math.huge then return count end
	local spots = { Vector3.zero }
	for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if hrp then table.insert(spots, hrp.Position) end
	end
	local R = GameConfig.Horde and GameConfig.Horde.Rush
	local linger = (R and R.Linger) or 0
	local t = os.clock()
	local n, r2 = 0, radius * radius
	for _, s in pairs(enemies) do
		local g = s.Ground
		local inside = false
		if g then
			for _, p in ipairs(spots) do
				local dx, dz = g.X - p.X, g.Z - p.Z
				if dx * dx + dz * dz <= r2 then inside = true break end
			end
		end
		if inside then
			s.NearSince = s.NearSince or t
			if t - s.NearSince >= linger then n += 1 end
		else
			s.NearSince = nil
		end
	end
	return n
end

-- Kills every enemy (counts as kills). KillAll on a monster tells its powers not to split or blow up.
function EnemyService:KillAll()
	for _, s in pairs(enemies) do
		s.KillAll = true
		self:Damage(s, math.huge)
	end
end

-- Removes every enemy without rewards (run ended), and whatever a power was about to spawn.
function EnemyService:ClearAll()
	if powers then pcall(powers.Clear) end
	reserved = 0
	for _, s in pairs(enemies) do
		remove(s, false)
	end
	setCount(count)
	table.clear(bossList)
	updateBossHud()
end

-- Removes one monster without a kill: no Coins, no ragdoll (monster powers: a bomber that blew itself up).
function EnemyService:Despawn(state)
	remove(state, false)
end

-- Stuck monsters (the wave clock, GameConfig.Run.WaveClock, user request 2026-12-19): once a second every monster's
-- spot is checked. One that is busy (attacking within reach, a power moving it or standing it to shoot, held, frozen,
-- thrown, burrowed, hit-stopped or hit in the last 2 s) or has moved more than StuckStuds starts its count again from
-- where it is now; StuckSince is when it last did. ClearStuck removes the ones that have been still that long.
local STUCK_HIT = 2 -- seconds: a monster that was hit this recently is in reach of something
local stuckAcc = 0
local function sampleStuck(now)
	local C = GameConfig.Run.WaveClock or {}
	local studs = C.StuckStuds or 4
	local reach = GameConfig.Placement.EnemyAttackRange or 0
	for _, s in pairs(enemies) do
		local g = s.Ground
		if g then
			local busy = s.Knock or s.Drive or s.Burrowed or s.Frozen
				or (s.HoldUntil and now < s.HoldUntil) or now < (s.StopUntil or 0)
				or now - (s.LastHitAt or -math.huge) < STUCK_HIT
			if not busy and s.Target and s.TP then
				local ok, d = pcall(s.TP.Distance, s.Target, g)
				busy = ok and type(d) == "number" and d <= (s.Radius or 2) + reach + 1
			end
			if busy or not s.StuckFrom or flat(g - s.StuckFrom).Magnitude > studs then
				s.StuckFrom, s.StuckSince = g, now
			end
		end
	end
end

-- Removes, without rewards, every non-boss monster that has been stuck for `seconds` (default the wave clock's
-- StuckSeconds): nothing can reach it, so it mustn't cost the run when the wave clock runs out. Returns how many.
function EnemyService:ClearStuck(seconds: number?): number
	local need = seconds or (GameConfig.Run.WaveClock or {}).StuckSeconds or 20
	local now = os.clock()
	sampleStuck(now) -- (up to date: a monster that moved or got busy since the last check isn't stuck)
	local list = {}
	for _, s in pairs(enemies) do
		if not s.Data.IsBoss and not (s.Model and s.Model:GetAttribute("IsBoss"))
			and s.StuckSince and now - s.StuckSince >= need then
			table.insert(list, s)
		end
	end
	for _, s in ipairs(list) do
		remove(s, false)
	end
	if #list > 0 then
		print(("[EnemyService] Removed %d stuck monster(s) (still for %d s or more)"):format(#list, need))
	end
	return #list
end

-- Removes every non-boss enemy without rewards (stuck stragglers that kept a wave from ending).
function EnemyService:ClearStragglers(): number
	local n = 0
	for _, s in pairs(enemies) do
		if not (s.Model and s.Model:GetAttribute("IsBoss")) then
			remove(s, false)
			n += 1
		end
	end
	return n
end

-- Hunting: pick the nearest living player and decide how to reach them (straight or a new path).
local function reevaluateHunt(s)
	s.NextRepath = os.clock() + H.RepathSeconds + rng:NextNumber(0, H.RepathJitter)
	local root = huntProvider and huntProvider.Nearest(s.Ground)
	s.HuntRoot = root
	if not root then return end
	local tp = root.Position
	if s.Data.Flying or (s.Data.Abilities and table.find(s.Data.Abilities, "Phase")) then
		s.Direct = true
	elseif flat(tp - s.Ground).Magnitude <= H.DirectRadius and hasLineOfSight(s.Position, tp) then
		s.Direct = true
	else
		s.Direct = false
		if pathsInFlight < H.MaxPathsInFlight then
			requestChasePath(s, ground(tp.X, tp.Z))
		else
			s.NextRepath = os.clock() + 0.2 -- busy: try again soon
		end
	end
end

-- Personal space: push overlapping enemies apart (GameConfig.Horde.Separation). Spatial grid, one pass per frame;
-- pushes are summed first and applied after, so the order doesn't matter. Ground height is kept (the next move
-- step re-snaps it), so this costs no raycasts.
local SEP = (GameConfig.Horde and GameConfig.Horde.Separation) or {}
local function separate(dt)
	if SEP.Enabled == false then return end
	local cell = SEP.Cell or 8
	local pad, rm = SEP.Padding or 0.8, SEP.RadiusMult or 1
	local grids = { {}, {} }
	local list = {}
	local maxR = 0
	for _, s in pairs(enemies) do
		local r = (s.Radius or 1) * rm + pad
		s.SepR = r
		if r > maxR then maxR = r end
		if s.Knock and s.Knock.Arc then continue end -- thrown by a launch pad or leaping: in the air, out of the crowd
		if s.Burrowed or s.Gone then continue end -- under the ground, or taken off the lane
		local g = s.Ground
		local cx, cz = math.floor(g.X / cell), math.floor(g.Z / cell)
		s.SepCX, s.SepCZ = cx, cz
		local grid = grids[s.Data.Flying and 2 or 1]
		local key = (cx + 2048) * 4096 + (cz + 2048)
		local b = grid[key]
		if not b then
			b = {}
			grid[key] = b
		end
		b[#b + 1] = s
		list[#list + 1] = s
	end
	if #list < 2 then return end
	-- Strength is the share of the overlap removed per 1/60 s; a pass covering dt removes as much as dt*60 of those
	local strength = 1 - (1 - (SEP.Strength or 0.7)) ^ math.max(1, dt * 60)
	local maxStep = (SEP.MaxPushSpeed or 16) * dt
	for _, s in ipairs(list) do
		local g, r = s.Ground, s.SepR
		local grid = grids[s.Data.Flying and 2 or 1]
		local reach = math.ceil((r + maxR) / cell)
		local px, pz = 0, 0
		for dx = -reach, reach do
			for dz = -reach, reach do
				local b = grid[(s.SepCX + dx + 2048) * 4096 + (s.SepCZ + dz + 2048)]
				if b then
					for _, o in ipairs(b) do
						-- bosses plough through the horde: only other bosses push them (a crowd spawning round a boss
						-- at its rift pinned it there for minutes, 2026-12-15)
						if o ~= s and not (s.Data.IsBoss and not o.Data.IsBoss) then
							local og = o.Ground
							local ox, oz = g.X - og.X, g.Z - og.Z
							local min = r + o.SepR
							local d2 = ox * ox + oz * oz
							if d2 < min * min then
								local d = math.sqrt(d2)
								if d < 1e-3 then
									local a = rng:NextNumber(0, math.pi * 2)
									ox, oz, d = math.cos(a), math.sin(a), 1
								end
								local k = (min - math.min(d, min)) * (o.SepR / min) / d -- the smaller one gives way more
								px += ox * k
								pz += oz * k
							end
						end
					end
				end
			end
		end
		px, pz = px * strength, pz * strength
		local m = math.sqrt(px * px + pz * pz)
		if m > maxStep then
			px, pz = px / m * maxStep, pz / m * maxStep
		end
		s.SepPX, s.SepPZ = px, pz
	end
	local nowSep = os.clock()
	for _, s in ipairs(list) do
		-- held (CATACLYSM) and hit-stopped monsters stand their ground; the others give way around them
		if (s.SepPX ~= 0 or s.SepPZ ~= 0) and not (s.HoldUntil and nowSep < s.HoldUntil)
			and not (nowSep < (s.StopUntil or 0)) then
			s.Ground = s.Ground + Vector3.new(s.SepPX, 0, s.SepPZ)
		end
	end
end

-- Monsters never stand inside a placed thing (user request 2026-12-15, "make it so that monsters cant actually enter
-- the rooms"): one that overlaps a footprint (grown by its radius) is moved out the shortest way, and it attacks that
-- thing instead of whatever it was after (a player inside, say). Flyers only collide with rooms; "Phase" ghosts with
-- nothing. A few passes, for monsters between two footprints. Spiked rings (Round) are discs: pushed straight out
-- from their middle.
local function pushOut(s, list, now)
	if s.Phase or s.Burrowed or s.Gone then return end
	local g = s.Ground
	local gx, gz = g.X, g.Z
	local r = s.Radius or 2
	local flying = s.Data.Flying or s.RoomsOnly -- a ploughing boss's charge (monster powers) only stops at rooms
	local blocker
	local n = #list
	if list.Castle and castle and (s.Data.Flying or not castle.Near(g, r)) then n = list.Castle - 1 end -- (castle parts come last)
	for _ = 1, 3 do
		local moved = false
		for i = 1, n do
			local b = list[i]
			if b.Room or not flying or b.Castle and s.RoomsOnly then
				local dx, dz = gx - b.X, gz - b.Z
				local reach = b.Reach + r
				if b.Round and dx * dx + dz * dz < reach * reach then
					local d = math.sqrt(dx * dx + dz * dz)
					if d < 1e-3 then dx, dz, d = 0, -1, 1 end
					gx, gz = b.X + dx / d * reach, b.Z + dz / d * reach
					moved, blocker = true, b.Obj
				elseif dx * dx + dz * dz < reach * reach then
					local lp = b.CF:PointToObjectSpace(Vector3.new(gx, b.CF.Y, gz))
					local ex, ez = b.HX + r, b.HZ + r
					local ax, az = math.abs(lp.X), math.abs(lp.Z)
					if ax < ex and az < ez then
						local nl
						if ex - ax < ez - az then
							nl = Vector3.new(lp.X >= 0 and ex or -ex, 0, lp.Z)
						else
							nl = Vector3.new(lp.X, 0, lp.Z >= 0 and ez or -ez)
						end
						local w = b.CF:PointToWorldSpace(nl)
						gx, gz = w.X, w.Z
						moved, blocker = true, b.Obj
					end
				end
			end
		end
		if not moved then break end
	end
	if blocker then
		s.Ground = Vector3.new(gx, EnemyService:GroundY(gx, gz), gz)
		if blocker.Castle then s.CastleAt = blocker return end -- (what it breaks of a castle: Services.CastleHunt)
		s.BlockedUntil = now + 0.5
		if s.TP ~= solidProvider.TP or not s.Target then
			s.Target, s.TP = blocker, solidProvider.TP
		end
	end
end

local sepAcc = 0 -- separation runs at SEP.Rate (30/s) with the time since its last pass: same push, half the work
local FAR = (GameConfig.Horde and GameConfig.Horde.FarMove) or { Distance = 150, Every = 2 }
local frameNo = 0
local playerSpots = {}
-- while the defence is winning (Horde.Rush: few monsters near the base), monsters far from every player
-- (Rush.FarDistance) walk Rush.FarSpeedMult as fast, so a wave isn't held up by its walk in from the rifts
local RUSH = GameConfig.Horde and GameConfig.Horde.Rush
local rushOn, rushCheck = false, 0

local function step(dt)
	local now = os.clock()
	waveNow = tonumber(RunState:GetAttribute("Wave")) or 1
	local budget = H.MaxRepathsPerFrame
	local parts, cframes = {}, {}
	if RUSH and RUSH.FarSpeedMult and now >= rushCheck then
		rushCheck = now + 0.5
		rushOn = EnemyService:CountWithin(RUSH.Radius or math.huge) < (RUSH.Below or 0)
	end
	local hurry = rushOn and RUSH.FarSpeedMult or 1
	for model, s in pairs(enemies) do
		-- rare-pull CATACLYSM (EnemyService:Freeze / Knockback): pushed monsters slide out, held ones stand still
		local kb = s.Knock
		if kb then
			local k = math.clamp((now - kb.T0) / kb.Dur, 0, 1)
			local p = kb.From:Lerp(kb.To, kb.Arc and k or 1 - (1 - k) ^ 3)
			s.Ground = s.Data.Flying and p or Vector3.new(p.X, EnemyService:GroundY(p.X, p.Z), p.Z)
			if kb.Arc then -- a launch pad's throw (EnemyService:Fling): up and over, a backflip on the way
				local y = kb.From.Y + (kb.To.Y - kb.From.Y) * k + 4 * kb.Arc * k * (1 - k)
				s.Lift, s.Flip = math.max(0, y - s.Ground.Y), kb.Flip and -2 * math.pi * k or nil
			end
			if k >= 1 then
				s.Knock, s.Lift, s.Flip = nil, nil, nil
				if kb.OnLand then kb.OnLand(s) end -- a leap lands (monster powers)
			end
		end
		if s.Gone and now >= s.Gone.Until then -- (Take)
			comeBack(s, now, s.Gone.Out)
			if not enemies[model] then continue end -- (what waited for it killed it)
		end
		if s.HoldUntil then
			if now < s.HoldUntil then
				continue
			end
			s.HoldUntil, s.HoldBy = nil, nil
			if s.Held then
				s.Held = nil
				heldCount -= 1
			end
			if s.Frozen then
				s.Frozen = false
				model:SetAttribute("Frozen", nil)
			end
		end
		-- hit stop (EnemyService:Damage, Data.HitReact): stands still, no walking and no new swing, until StopUntil
		if now < (s.StopUntil or 0) then
			continue
		end
		-- monster powers (Services.MonsterPowers): a charge, a burrow, a lit fuse or a shooter standing to shoot moves the
		-- monster itself this frame (Drive returns true) instead of the walk below
		if s.Drive and s.Drive(s, now, dt) then
			continue
		end
		local g = s.Ground
		local speed = s.Speed * (now < s.SlowUntil and s.SlowFactor or 1) * (s.Far and not s.Data.IsBoss and hurry or 1)
		-- structures in the way (or attracting) and players in reach get attacked
		if s.Target and not s.TP.Alive(s.Target, s) then s.Target = nil end
		if now >= s.NextScan then
			s.NextScan = now + 0.25
			if castle then castle.Look(s, g, now) end
			if #providers > 0 then
				local t, tp = findTarget(s)
				-- a monster held outside a room keeps hitting the room, not the player inside it
				local held = s.BlockedUntil and now < s.BlockedUntil and s.Target and solidProvider and s.TP == solidProvider.TP
				if t and not (held and tp ~= solidProvider.TP) then s.Target, s.TP = t, tp end
			end
			-- leave the gate route once a player is close
			local near = not s.Hunting and huntProvider and huntProvider.Nearest(g, H.ChaseRadius)
			if near then
				s.Hunting = true
				s.NextRepath = 0
				-- head for that player at once: the hunt re-evaluation is capped per frame (MaxRepathsPerFrame), and a
				-- monster without a HuntRoot stands still until its turn; with a 300-monster horde that froze most of them
				-- 60-170 studs out for seconds (strong-turrets rerun 2026-12-16)
				s.HuntRoot = near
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
					-- clients play the monster's attack clip when this changes (EnemyAnimController)
					if s.Model then s.Model:SetAttribute("HitAt", workspace:GetServerTimeNow()) end
				end
			end
		end
		local aim = castle and not busy and castle.Walk(s, g, now)
		if aim then -- led round, or up to what it has to break
			local face
			g, face = moveStraight(g, aim, speed * dt)
			if face then s.Facing = face end
			s.Hunting, s.Chase, s.NextRepath = true, nil, 0
		end
		if not busy and not aim and not s.Hunting then
			-- walking in from the gate along the cached route
			if s.Index > #s.Points then
				s.Hunting = true
				s.NextRepath = 0
				s.HuntRoot = huntProvider and huntProvider.Nearest(g) or nil -- don't stand still until the first re-evaluation
			else
				local target = s.Points[s.Index] + s.Offset
				local delta = target - g
				local move = speed * dt
				if delta.Magnitude <= move then
					g = target
					s.Index += 1
				else
					g += delta.Unit * move
					-- Crowds: separation keeps monsters apart, so two bosses heading for the same waypoint could never
					-- both stand on it, and small ones can't reach a waypoint inside a boss's space; they stalled at
					-- the rift. Near enough counts, and so does being pushed past it (closer to the next point than
					-- the waypoint itself is).
					local nxt = s.Points[s.Index + 1]
					if flat(delta).Magnitude <= (s.SepR or 0)
						or (nxt and flat(nxt + s.Offset - g).Magnitude < flat(nxt - s.Points[s.Index]).Magnitude) then
						s.Index += 1
					end
				end
				local fd = flat(delta)
				if fd.Magnitude > 0.05 then s.Facing = fd.Unit end
			end
		end
		if not busy and not aim and s.Hunting then
			if s.HuntRoot and not (huntProvider and huntProvider.Alive(s.HuntRoot)) then
				s.HuntRoot = nil
				s.Chase = nil
				s.NextRepath = 0 -- target died: pick the next nearest living player
			end
			if now >= s.NextRepath and budget > 0 then
				budget -= 1
				reevaluateHunt(s)
			end
			local root = s.HuntRoot
			if root then
				local move = speed * dt
				local chasePt = s.Chase and s.Chase[s.ChaseIndex]
				if s.Direct or not chasePt then
					local face
					g, face = moveStraight(g, root.Position, move)
					if face then s.Facing = face end
				else
					local delta = chasePt - g
					if delta.Magnitude <= move then
						g = chasePt
						s.ChaseIndex += 1
					else
						g += delta.Unit * move
						local nxt = s.Chase[s.ChaseIndex + 1] -- crowded waypoint (see the gate route above)
						if flat(delta).Magnitude <= (s.SepR or 0)
							or (nxt and flat(nxt - g).Magnitude < flat(nxt - chasePt).Magnitude) then
							s.ChaseIndex += 1
						end
					end
					local fd = flat(delta)
					if fd.Magnitude > 0.05 then s.Facing = fd.Unit end
				end
			end
		end
		if castle and s.Data.Flying then castle.Fly(s, g, dt) end
		s.Bob += dt * (busy and 10 or 8)
		-- monster-kit enemies walk with their own clips / body pose on the client: no extra ground bob here
		s.BobY = s.Data.Flying and math.sin(s.Bob * 0.4) * 0.8 or (s.Data.Kit and 0 or math.abs(math.sin(s.Bob)) * 0.4 * s.Data.Size)
		s.Ground = g
	end
	sepAcc += dt
	if sepAcc >= 1 / (SEP.Rate or 30) then
		separate(math.min(sepAcc, 0.1))
		sepAcc = 0
	end
	-- far monsters' models move every FAR.Every frames, staggered (positions above still update every frame)
	frameNo += 1
	table.clear(playerSpots)
	for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if hrp then table.insert(playerSpots, hrp.Position) end
	end
	local farD2, every = FAR.Distance * FAR.Distance, math.max(1, FAR.Every or 1)
	local hurryD = RUSH and RUSH.FarDistance or FAR.Distance
	local hurryD2 = hurryD * hurryD
	local solids = solidProvider and solidProvider.Solids()
	if solids and #solids == 0 then solids = nil end
	for _, s in pairs(enemies) do
		if solids and not (s.Knock and s.Knock.Arc) then pushOut(s, solids, now) end
		s.Position = s.Ground + Vector3.new(0, s.Height + (s.Lift or 0) - (s.Sink or 0) + (s.Over or 0), 0)
		local move = true
		s.Far = false
		if #playerSpots > 0 then
			local far, minD2 = true, math.huge
			for _, pp in ipairs(playerSpots) do
				local dx, dz = s.Position.X - pp.X, s.Position.Z - pp.Z
				minD2 = math.min(minD2, dx * dx + dz * dz)
			end
			far = minD2 >= farD2
			s.Far = minD2 >= hurryD2 -- walks faster while the defence is winning (Rush)
			if far and every > 1 then
				s.MoveSlot = s.MoveSlot or math.random(0, 11)
				move = s.Jumped or (frameNo + s.MoveSlot) % every == 0
			end
		end
		if move then
			s.Jumped = nil
			local p = s.Position + Vector3.new(0, s.BobY or 0, 0)
			table.insert(parts, s.Root)
			local cf = CFrame.lookAt(p, p + (s.Facing or Vector3.new(0, 0, -1)))
			table.insert(cframes, s.Flip and cf * CFrame.Angles(s.Flip, 0, 0) or cf)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- stuck monsters (the wave clock): checked once a second
	stuckAcc += dt
	if stuckAcc >= 1 then
		stuckAcc = 0
		sampleStuck(now)
	end
end

function EnemyService:Init()
	-- clients' death ragdolls (EnemyRagdollController) use this group: the pieces land on the ground and bump players,
	-- but never collide with each other (pieces joined at a joint overlap; solving those contacts cost ~1 ms a ragdoll)
	local PhysicsService = game:GetService("PhysicsService")
	pcall(function()
		if not PhysicsService:IsCollisionGroupRegistered("Ragdoll") then
			PhysicsService:RegisterCollisionGroup("Ragdoll")
		end
		PhysicsService:CollisionGroupSetCollidable("Ragdoll", "Ragdoll", false)
	end)
	-- The monsters' container is a Model (was a Folder until 2026-12-19): the wave clock's red glow is one Highlight on
	-- it (MonsterAlertController; Roblox draws at most 31 Highlights at once, one per monster can't cover a horde).
	-- Nonatomic streaming makes it behave like a Folder (each monster streams on its own, as before). A Folder of that
	-- name saved in the place is replaced before any monster exists.
	local old = workspace:FindFirstChild("Enemies")
	if old and old:IsA("Model") then
		folder = old
	else
		folder = Instance.new("Model")
		folder.Name = "Enemies"
		pcall(function() folder.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic end)
		pcall(function() folder.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled end)
		if old then
			for _, child in ipairs(old:GetChildren()) do child.Parent = folder end
			old:Destroy()
		end
	end
	folder.Parent = workspace
	dyingFolder = workspace:FindFirstChild("DyingEnemies") or Instance.new("Folder")
	dyingFolder.Name = "DyingEnemies"
	dyingFolder.Parent = workspace
	RunService.Heartbeat:Connect(step)
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		if RunState:GetAttribute("State") == "Idle" then SpawnRifts.Clear() end
	end)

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
