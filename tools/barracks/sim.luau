--!nocheck
-- sim.luau: runs Services.BarracksService outside Studio, on a fake clock, against stand-ins for EnemyService
-- (monsters that walk in down a lane, pick what to fight through the same target providers in the same order, hit
-- back, are pushed out of the barracks' footprint and stop for 0.2 s when a soldier hits them, like Data.HitReact)
-- and PlacementService (placed barracks). It prints the service's own [Barracks] Output lines with the sim time and,
-- per scenario, a summary: kills, damage, soldiers lost and trained again, monsters held, leaked, the barracks' own
-- damage, and what the step costs in this VM (Lune; Studio's numbers come from the workspace attribute SoldierStepMs).
-- Run from the repo root:
--   lune run tools/barracks/sim.luau [hold|stress|move|all] [quiet]
--     hold    one barracks of each look against a stream of monsters of a world and wave it might meet
--     stress  three top barracks at three times their squads (DEBUG SoldierStress) in a 300-monster crowd
--     move    a barracks moved and then sold mid-fight (the squad follows it, then is gone)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local realClock = os.clock
local MODE = process.args[1] or "all"
local QUIET = process.args[2] == "quiet"

---------------------------------------------------------------- methods Lune's instances don't have
roblox.implementMethod("Model", "ScaleTo", function(self, s)
	local pivot = self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			d.Size = d.Size * s
			d.CFrame = pivot * (rel - rel.Position + rel.Position * s)
		end
	end
end)
roblox.implementMethod("Model", "GetPivot", function(self) return self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new() end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local pivot = self.PrimaryPart and self.PrimaryPart.CFrame or roblox.CFrame.new()
	local rel = cf * pivot:Inverse()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = rel * d.CFrame end
	end
end)
pcall(function()
	roblox.implementProperty("Attachment", "WorldCFrame", function(self)
		local p = self.Parent
		return (p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()) * self.CFrame
	end, function(self, v)
		local p = self.Parent
		self.CFrame = (p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()):Inverse() * v
	end)
	roblox.implementProperty("Attachment", "WorldPosition", function(self)
		local p = self.Parent
		return ((p and p:IsA("BasePart") and p.CFrame or roblox.CFrame.new()) * self.CFrame).Position
	end)
end)

local clock = 0
local dm = roblox.Instance.new("DataModel")
local WS = dm:GetService("Workspace")
roblox.implementMethod("Workspace", "GetServerTimeNow", function() return 1e6 + clock end)
roblox.implementMethod("Workspace", "BulkMoveTo", function(_, parts, cfs)
	for i, p in ipairs(parts) do p.CFrame = cfs[i] end
end)

---------------------------------------------------------------- a fake task scheduler on the fake clock
local timers, deferred = {}, {}
local function runTasks()
	for i = #timers, 1, -1 do
		local t = timers[i]
		if clock >= t.At then
			table.remove(timers, i)
			t.F(table.unpack(t.A, 1, t.A.n))
		end
	end
	while #deferred > 0 do
		local d = table.remove(deferred, 1)
		d.F(table.unpack(d.A, 1, d.A.n))
	end
end

local lines = {}
local env = {
	Color3 = roblox.Color3, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange, UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Enum = roblox.Enum, Instance = roblox.Instance,
	BrickColor = roblox.BrickColor, Rect = roblox.Rect, Font = roblox.Font, PhysicalProperties = roblox.PhysicalProperties,
	TweenInfo = setmetatable({}, { __index = function() return function() return {} end end }),
	typeof = roblox.typeof or typeof, tick = function() return clock end, time = function() return clock end,
	warn = function(...) print("WARN", ...) end,
	print = function(...)
		local s = table.concat(table.pack(...), " ", 1, select("#", ...))
		table.insert(lines, s)
		if not QUIET then print(string.format("[t=%6.2f] %s", clock, s)) end
	end,
	os = setmetatable({ clock = function() return clock end }, { __index = os }),
	task = {
		wait = function() end,
		spawn = function(f, ...) f(...) end,
		defer = function(f, ...) table.insert(deferred, { F = f, A = table.pack(...) }) end,
		delay = function(t, f, ...) table.insert(timers, { At = clock + (t or 0), F = f, A = table.pack(...) }) end,
	},
	math = math, string = string, table = table,
}
env.workspace = WS

---------------------------------------------------------------- module tree over src/, with stand-ins
local DIRS, FILES = {}, {}
local function scan(path)
	DIRS[path] = true
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then scan(sub) elseif f:match("%.lua$") then FILES[sub] = fs.readFile(sub) end
	end
end
scan("src/ReplicatedStorage")
scan("src/ServerScriptService/Services")
local cache = {}
local requireInst
local function node(path, name, parent)
	local isDir = DIRS[path] == true
	return setmetatable({ __path = path, Name = name, Parent = parent }, { __index = function(t, k)
		if k == "WaitForChild" or k == "FindFirstChild" then return function(_, child) return t[child] end end
		if k == "GetChildren" then
			return function()
				local out = {}
				for p in pairs(FILES) do
					local dir, base = p:match("^(.*)/([^/]+)%.lua$")
					if dir == path then table.insert(out, t[base]) end
				end
				return out
			end
		end
		if isDir then
			local sub = path .. "/" .. k
			if DIRS[sub] or FILES[sub .. ".lua"] then
				local child = node(DIRS[sub] and sub or sub .. ".lua", k, t)
				rawset(t, k, child)
				return child
			end
		end
		return nil
	end })
end
requireInst = function(inst)
	if type(inst) ~= "table" or not inst.__path then error("require of a non-module: " .. tostring(inst)) end
	local path = inst.__path
	if cache[path] ~= nil then return cache[path] end
	local src = FILES[path] or error("no module at " .. path)
	local moduleEnv = setmetatable({}, { __index = function(_, k) local v = env[k] if v ~= nil then return v end return _G[k] end })
	for k, v in pairs(env) do moduleEnv[k] = v end -- (raw: imports like Color3.fromRGB skip __index)
	moduleEnv.script, moduleEnv.require = inst, requireInst
	local result = luau.load(src, { debugName = path, environment = moduleEnv })()
	cache[path] = result
	return result
end
local RS = node("src/ReplicatedStorage", "ReplicatedStorage", nil)
local SERVICES = "src/ServerScriptService/Services/"
local services = node("src/ServerScriptService/Services", "Services", node("src/ServerScriptService", "ServerScriptService", nil))

local heartbeat
local fakePlayers = {}
env.game = setmetatable({}, { __index = function(_, k)
	if k == "GetService" then
		return function(_, name)
			if name == "ReplicatedStorage" then return RS end
			if name == "Workspace" then return WS end
			if name == "RunService" then
				return { Heartbeat = { Connect = function(_, fn) heartbeat = fn return {} end }, IsStudio = function() return true end }
			end
			if name == "Players" then
				return { PlayerRemoving = { Connect = function() return {} end }, GetPlayers = function() return fakePlayers end }
			end
			return setmetatable({}, { __index = function() return function() end end })
		end
	end
end })

local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local function flat(v) return V3(v.X, 0, v.Z) end

---------------------------------------------------------------- stand-in EnemyService
local ES = { enemies = {}, providers = {} }
local structureProvider -- the barracks themselves (touching), after the soldiers'
local solids = {}
function ES:GetEnemies() return self.enemies end
function ES:GroundY() return 0 end
function ES:AddTargetProvider(p) table.insert(self.providers, p) end
function ES:AddTargetProviderFirst(p) table.insert(self.providers, 1, p) end
function ES:Solids() return solids end
local stats = {}
function ES:Damage(s, amount, source)
	if self.enemies[s.Model] ~= s or amount <= 0 then return false end
	s.Health -= amount
	if source and source.Kind == "Soldier" then
		stats.SoldierDamage += math.min(amount, s.Health + amount)
		s.HeldBy = s.HeldBy or clock
	end
	if s.Health <= 0 then
		self.enemies[s.Model] = nil
		stats.Killed += 1
		if source and source.Kind == "Soldier" then stats.SoldierKills += 1 end
		if s.HeldBy then stats.HeldSeconds += clock - s.HeldBy stats.Held += 1 end
		return true
	end
	-- hit stop (Data.HitReact): 0.2 s, then immune 0.4 s (bosses 1.2 s)
	if source and source.Player and clock >= (s.ImmuneUntil or 0) then
		s.StopUntil = clock + 0.2
		s.ImmuneUntil = s.StopUntil + (s.Data.IsBoss and 1.2 or 0.4)
		s.NextAttack = math.max(s.NextAttack, clock) + 0.2
	end
	return false
end
cache[SERVICES .. "EnemyService.lua"] = ES

---------------------------------------------------------------- stand-in PlacementService
local PS = { added = {}, removed = {}, all = {} }
function PS:OnAdded(fn) table.insert(self.added, fn) end
function PS:OnRemoved(fn) table.insert(self.removed, fn) end
function PS:GetAll() return self.all end
cache[SERVICES .. "PlacementService.lua"] = PS

local placedFolder = roblox.Instance.new("Folder")
placedFolder.Name = "Placed"
placedFolder.Parent = WS

local ItemCatalog = requireInst(RS.Shared.Util.ItemCatalog)
local ItemModels = requireInst(RS.Shared.Util.ItemModels)
local BarracksData = requireInst(RS.Shared.Data.Barracks)
local BarracksService = requireInst(services.BarracksService)

local nextId = 0
local function rebuildSolids()
	table.clear(solids)
	for _, obj in pairs(PS.all) do
		local cf = obj.CFrame
		local hx, hz = obj.Size.X / 2, obj.Size.Z / 2
		table.insert(solids, { CF = cf, X = cf.X, Z = cf.Z, HX = hx, HZ = hz, Reach = math.sqrt(hx * hx + hz * hz), Obj = obj, Room = false })
	end
end

local function place(itemId, cf, owner, mutation, trait, uid)
	local item = ItemCatalog.Get(itemId) or error("no item " .. itemId)
	nextId += 1
	local model = ItemModels.Build(item, mutation)
	model:PivotTo(cf)
	model:SetAttribute("Kind", item.Kind)
	model:SetAttribute("ItemId", item.Id)
	model.Parent = placedFolder
	local obj = {
		Id = nextId, Model = model, Item = item, Entry = { Uid = uid or ("u" .. nextId), Mutation = mutation, Trait = trait },
		Owner = owner, CFrame = cf, Size = item.Footprint, Kind = item.Kind, Category = item.Category, Kills = 0,
		Health = item.Stats.Health, MaxHealth = item.Stats.Health, Blocker = true, Taken = 0,
	}
	PS.all[obj.Id] = obj
	rebuildSolids()
	for _, fn in ipairs(PS.added) do fn(obj) end
	return obj
end

local function remove(obj)
	PS.all[obj.Id] = nil
	obj.Dead = true
	rebuildSolids()
	for _, fn in ipairs(PS.removed) do fn(obj) end
	obj.Model:Destroy()
end

-- the structures' provider: a barracks a monster touches (in its way)
local function boxDistance(obj, g)
	local lp = obj.CFrame:PointToObjectSpace(V3(g.X, obj.CFrame.Y, g.Z))
	local hx, hz = obj.Size.X / 2, obj.Size.Z / 2
	local c = V3(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz))
	local wp = obj.CFrame:PointToWorldSpace(c)
	return flat(wp - g).Magnitude, V3(wp.X, g.Y, wp.Z)
end
structureProvider = {
	SkipFlying = true,
	Find = function(s)
		local best, bd = nil, math.huge
		for _, obj in pairs(PS.all) do
			local d = boxDistance(obj, s.Ground)
			if d <= s.Radius + 0.75 and d < bd then best, bd = obj, d end
		end
		return best
	end,
	Distance = function(obj, g) return (boxDistance(obj, g)) end,
	ClosestPoint = function(obj, g) local _, p = boxDistance(obj, g) return p end,
	Damage = function(obj, amount, s) obj.Taken += (s and s.StructureDamage) or amount end,
	Alive = function(obj) return not obj.Dead end,
}

---------------------------------------------------------------- monsters
local enemyId = 0
local function spawnMonster(pos, spec)
	enemyId += 1
	local key = { Id = enemyId }
	local s = {
		Model = key, Ground = pos, Radius = spec.Radius or 1.6, Data = { Name = spec.Name or "Grunt", IsBoss = spec.Boss == true },
		Health = spec.Health, MaxHealth = spec.Health, StructureDamage = spec.StructureDamage, Damage = spec.StructureDamage,
		AttackRate = spec.AttackRate or 1, Speed = spec.Speed or 10, NextAttack = 0, NextScan = clock + math.random() * 0.25,
		Born = clock, Phase = false,
	}
	ES.enemies[key] = s
	stats.Spawned += 1
	return s
end

-- EnemyService pushOut for boxes: out of a footprint (grown by the radius) the shortest way; returns the blocker
local function pushOut(s)
	local g = s.Ground
	local gx, gz = g.X, g.Z
	local blocker
	for _, b in ipairs(solids) do
		local lp = b.CF:PointToObjectSpace(V3(gx, b.CF.Y, gz))
		local ex, ez = b.HX + s.Radius, b.HZ + s.Radius
		local ax, az = math.abs(lp.X), math.abs(lp.Z)
		if ax < ex and az < ez then
			local nl = (ex - ax < ez - az) and V3(lp.X >= 0 and ex or -ex, 0, lp.Z) or V3(lp.X, 0, lp.Z >= 0 and ez or -ez)
			local w = b.CF:PointToWorldSpace(nl)
			gx, gz, blocker = w.X, w.Z, b.Obj
		end
	end
	if blocker then
		s.Ground = V3(gx, 0, gz)
		s.BlockedUntil = clock + 0.5
		if s.TP ~= structureProvider or not s.Target then s.Target, s.TP = blocker, structureProvider end
	end
end

local findCost = 0 -- real seconds spent in the soldiers' provider (it runs inside EnemyService's step in the game)
local function stepMonsters(dt, goal)
	for key, s in pairs(ES.enemies) do
		if clock < (s.StopUntil or 0) then continue end
		local g = s.Ground
		if s.Target and not s.TP.Alive(s.Target, s) then s.Target = nil end
		if clock >= s.NextScan then
			s.NextScan = clock + 0.25
			for i, p in ipairs(ES.providers) do
				local c0 = i == 1 and realClock()
				local t = p.Find(s)
				if c0 then findCost += realClock() - c0 end
				if t then
					local held = s.BlockedUntil and clock < s.BlockedUntil and s.Target and s.TP == structureProvider
					if not (held and p ~= structureProvider) then s.Target, s.TP = t, p end
					break
				end
			end
		end
		if s.Target then
			local reach = s.Radius + 1.5
			if s.TP.Distance(s.Target, g) > reach then
				local d = flat(s.TP.ClosestPoint(s.Target, g) - g)
				if d.Magnitude > 0 then s.Ground = g + d.Unit * math.min(s.Speed * dt, d.Magnitude) end
			elseif clock >= s.NextAttack then
				s.NextAttack = clock + 1 / s.AttackRate
				s.TP.Damage(s.Target, s.Damage, s)
				if s.TP ~= structureProvider then stats.HitsOnSoldiers += 1 end
			end
		else
			local d = flat(goal - g)
			if d.Magnitude < 4 then
				ES.enemies[key] = nil
				stats.Leaked += 1
				continue
			end
			s.Ground = g + d.Unit * math.min(s.Speed * dt, d.Magnitude)
		end
		pushOut(s)
	end
	-- the crowd keeps its own space (EnemyService separate, simplified)
	local list = {}
	for _, s in pairs(ES.enemies) do table.insert(list, s) end
	for i = 1, #list do
		local a = list[i]
		for j = i + 1, #list do
			local b = list[j]
			local dx, dz = a.Ground.X - b.Ground.X, a.Ground.Z - b.Ground.Z
			local min = (a.Radius + b.Radius) * 0.9
			local d2 = dx * dx + dz * dz
			if d2 < min * min and d2 > 1e-6 then
				local d = math.sqrt(d2)
				local k = math.min((min - d) * 0.5, 8 * dt) / d
				if clock >= (a.StopUntil or 0) then a.Ground = a.Ground + V3(dx * k, 0, dz * k) end
				if clock >= (b.StopUntil or 0) then b.Ground = b.Ground - V3(dx * k, 0, dz * k) end
			end
		end
	end
end

---------------------------------------------------------------- running
local DT = 1 / 60
local function resetStats()
	stats = { Spawned = 0, Killed = 0, SoldierKills = 0, SoldierDamage = 0, Leaked = 0, Held = 0, HeldSeconds = 0, HitsOnSoldiers = 0 }
end

local function count(pattern)
	local n = 0
	for _, l in ipairs(lines) do if l:find(pattern) then n += 1 end end
	return n
end

local function run(seconds, spawner, goal)
	local cost, frames, worst = 0, 0, 0
	local t1 = clock + seconds
	while clock < t1 do
		clock += DT
		if spawner then spawner(clock) end
		stepMonsters(DT, goal)
		local c0 = realClock()
		heartbeat(DT)
		local c = realClock() - c0
		cost += c
		worst = math.max(worst, c)
		frames += 1
		runTasks()
	end
	return cost / frames * 1000, worst * 1000
end

local function clearAll()
	for _, obj in pairs(PS.all) do remove(obj) end
	table.clear(ES.enemies)
	runTasks()
	clock += 2
	runTasks()
	table.clear(lines)
end

local owner = { Name = "Tester", UserId = 1 }
fakePlayers = { owner }
BarracksService:Init()
assert(heartbeat, "BarracksService didn't connect a Heartbeat step")
assert(ES.providers[1] and ES.providers[1].SkipFlying, "the soldiers' provider should be first")
table.insert(ES.providers, structureProvider)

-- a lane: monsters from z = 150 walk to the map centre past a barracks at z = 40 whose gate faces them
local function gateCF(item)
	return CF(0, item.Footprint.Y / 2, 40) * roblox.CFrame.Angles(0, math.pi, 0)
end

local function stream(spec, every, untilT)
	local nextAt = clock
	return function(now)
		if now < untilT and now >= nextAt then
			nextAt = now + every
			spawnMonster(V3((math.random() - 0.5) * 16, 0, 150), spec)
		end
	end
end

local function holdScenario(itemId, spec, label)
	clearAll()
	resetStats()
	local item = ItemCatalog.Get(itemId)
	local obj = place(itemId, gateCF(item), owner, nil, nil)
	-- let the squad muster (no monsters)
	run(BarracksData.MusterSeconds * (item.Barracks.Soldiers + 1) + 3, nil, V3())
	local squads = BarracksService:GetSquads()
	local sq = squads[obj]
	local out = 0
	for _, s in ipairs(sq.Soldiers) do if not s.Dead then out += 1 end end
	local t0 = clock
	local avg, worst = run(75, stream(spec, spec.Every or 1.2, clock + 60), V3())
	local alive = 0
	for _, s in ipairs(sq.Soldiers) do if not s.Dead then alive += 1 end end
	print(("\n== %s: %s (%s, %d soldiers, %s squad DPS, %s HP each) vs %s (%s HP, hits %s), one every %.1f s for 60 s"):format(
		label, item.Name, item.Rarity, sq.Stats.Count, string.format("%.4g", sq.Stats.SquadDps), string.format("%.4g", sq.Stats.Health),
		spec.Name, string.format("%.4g", spec.Health), string.format("%.4g", spec.StructureDamage), spec.Every or 1.2))
	print(("   mustered %d/%d before the fight; monsters %d: %d killed (%d by soldiers), %d leaked past, %d still alive"):format(
		out, sq.Stats.Count, stats.Spawned, stats.Killed, stats.SoldierKills, stats.Leaked, stats.Spawned - stats.Killed - stats.Leaked))
	print(("   soldiers lost %d, trained again %d, alive at the end %d/%d; monster hits on soldiers %d; barracks took %s damage"):format(
		sq.Lost, math.max(0, sq.Trained - sq.Stats.Count), alive, sq.Stats.Count, stats.HitsOnSoldiers, string.format("%.4g", obj.Taken)))
	print(("   held monsters died after %.1f s on average; soldier damage %s; log lines: %d deaths, %d retrains, %d 10-s totals"):format(
		stats.Held > 0 and stats.HeldSeconds / stats.Held or 0, string.format("%.4g", stats.SoldierDamage), count("lost a"),
		count("trained a new"), count("in the last 10 s")))
	print(("   step cost here: %.3f ms a frame on average, worst %.3f ms (Lune VM; %d enemies at most)"):format(avg, worst, stats.Spawned))
	assert(out == sq.Stats.Count, "the squad should muster in full before the fight")
	if stats.SoldierKills == 0 then print("   (no kills: this squad is outclassed by these monsters)") end
	assert(stats.SoldierDamage > 0, "soldiers should fight")
	return sq
end

-- the average ground monster (no flyers, no bosses) of a world's roster at a wave, from the game's data: health and
-- hit on structures through WaveMath (so the scenarios follow every balance change), attack rate, speed, size
local Worlds = requireInst(RS.Shared.Data.Worlds)
local Enemies = requireInst(RS.Shared.Data.Enemies)
local WaveMath = requireInst(RS.Shared.Util.WaveMath)
local function gameMonster(worldId, wave, every)
	local world = Worlds.ById[worldId] or error("no world " .. worldId)
	local byId = {}
	for _, e in ipairs(Enemies.List) do byId[e.Id] = e end
	local w, h, sd, ar, sp, size = 0, 0, 0, 0, 0, 0
	for _, x in ipairs(WaveMath.ActiveRoster(world, wave)) do -- the act in play (FirstWave .. LastWave)
		local e = byId[x.Enemy.Id]
		if e and not e.Flying and not e.IsBoss then
			w += x.Weight
			h += x.Weight * WaveMath.Health(world, e, wave, 1, 1)
			sd += x.Weight * WaveMath.StructureDamage(world, e, wave)
			ar += x.Weight * e.AttackRate
			sp += x.Weight * e.Speed
			size += x.Weight * (e.Size or 1)
		end
	end
	return { Name = ("%s w%d monster"):format(worldId, wave), Health = h / w, StructureDamage = sd / w, AttackRate = ar / w,
		Speed = sp / w * (world.Waves.EnemySpeedMult or 1), Radius = 1.6 * size / w, Every = every }
end

local function scenarios()
	if MODE == "hold" or MODE == "all" then
		-- early, outclassed, horde and mid-game match-ups (monsters from the game's data, gameMonster)
		holdScenario("MilitiaCamp", gameMonster("Grasslands", 5, 1.5), "Common, early")
		holdScenario("MilitiaCamp", gameMonster("Grasslands", 25, 1.0), "Common, outclassed")
		holdScenario("FootmanHall", gameMonster("Grasslands", 25, 0.8), "Rare")
		holdScenario("FootmanHall", gameMonster("Grasslands", 45, 0.25), "Rare in a horde")
		holdScenario("KnightsHold", gameMonster("Grasslands", 99, 0.6), "Legendary, Grasslands")
		holdScenario("ShieldbearerGarrison", gameMonster("Desert", 10, 1.0), "Epic, early Desert")
		-- at the walls of the balance model's reference player (docs/design-review/balance/REPORT.md), a barracks
		-- about as rare as their best structure there: everything is outclassed at a wall, by design
		holdScenario("KnightsHold", gameMonster("Desert", 39, 1.0), "Legendary, at the 0-rebirth wall")
		holdScenario("LionheartBarracks", gameMonster("Desert", 87, 1.0), "Mythic, at the 1-rebirth wall")
		holdScenario("GildedPaladinHall", gameMonster("Snow", 89, 1.0), "Divine, at the 2-rebirth wall")
		holdScenario("StarwardenGarrison", gameMonster("OceanIslands", 89, 0.8), "Celestial, at the 3-rebirth wall")
	end
	if MODE == "stress" or MODE == "all" then
		clearAll()
		resetStats()
		BarracksService:SetStress(3)
		local item = ItemCatalog.Get("EternalLegionCitadel")
		local objs = {}
		for i, x in ipairs({ -50, 0, 50 }) do
			objs[i] = place(item.Id, CF(x, item.Footprint.Y / 2, 40) * roblox.CFrame.Angles(0, math.pi, 0), owner, nil, nil)
		end
		run(BarracksData.MusterSeconds * 16 + 2, nil, V3())
		print(("\n== stress: 3 x %s at 3 times their squads: %d soldiers alive (server cap %d)"):format(item.Name,
			BarracksService:AliveCount(), BarracksData.MaxPerServer))
		-- 300 tough monsters spread over the front, walking in
		for i = 1, 300 do
			spawnMonster(V3((math.random() - 0.5) * 160, 0, 120 + math.random() * 120), { Name = "Crowd", Health = 1e14, StructureDamage = 1, Speed = 9 })
		end
		findCost = 0
		local avg, worst = run(20, nil, V3())
		local engaged, fighting = 0, 0
		for _, sq in pairs(BarracksService:GetSquads()) do
			for _, s in ipairs(sq.Soldiers) do
				if not s.Dead and s.State == "Fight" then fighting += 1 end
			end
		end
		for _, s in pairs(ES.enemies) do if s.TP == ES.providers[1] and s.Target then engaged += 1 end end
		print(("   %d soldiers, %d fighting, %d monsters fighting soldiers, %d monsters in all"):format(BarracksService:AliveCount(), fighting, engaged, stats.Spawned))
		print(("   step cost here: %.3f ms a frame on average, worst %.3f ms (Lune VM); the monsters asking the soldiers' provider: %.3f ms a frame"):format(
			avg, worst, findCost / (20 * 60) * 1000))
		assert(BarracksService:AliveCount() <= BarracksData.MaxPerServer, "server cap")
		assert(engaged <= BarracksService:AliveCount() * BarracksData.Fight.MaxEngaged, "at most MaxEngaged monsters on a soldier")
		BarracksService:SetStress(1)
	end
	if MODE == "move" or MODE == "all" then
		clearAll()
		resetStats()
		local item = ItemCatalog.Get("FootmanHall")
		local obj = place(item.Id, gateCF(item), owner, "Golden", "Sharp", "moveme")
		run(6, nil, V3())
		local sq = BarracksService:GetSquads()[obj]
		local before = #sq.Soldiers
		-- PlacementService:Move removes it and adds it again with the same bag entry
		remove(obj)
		local obj2 = place(item.Id, CF(60, item.Footprint.Y / 2, 0), owner, "Golden", "Sharp", "moveme")
		runTasks()
		local sq2 = BarracksService:GetSquads()[obj2]
		assert(sq2 == sq, "a moved barracks keeps its squad")
		run(12, nil, V3())
		local far = 0
		for _, s in ipairs(sq2.Soldiers) do
			if not s.Dead and flat(s.Pos - sq2.Rally).Magnitude > 8 then far += 1 end
		end
		print(("\n== move: %d soldiers followed the barracks %d studs away; %d not back at the line after 12 s"):format(before,
			60, far))
		assert(far == 0, "the squad should walk back to the moved barracks' line")
		remove(obj2)
		runTasks()
		assert(BarracksService:AliveCount() == 0, "selling a barracks removes its soldiers")
		print("   sold: 0 soldiers left")
	end
end

local ok, err = pcall(scenarios)
if not ok then
	print("FAILED: " .. tostring(err))
	process.exit(1)
end
print("\nall scenarios ran")
