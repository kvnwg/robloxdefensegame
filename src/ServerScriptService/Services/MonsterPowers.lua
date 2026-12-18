-- MonsterPowers: what monster powers and elites do, on the server (user request 2026-12-18, "also i need more monster
-- variance, playing against the same monsters for 100 rounds is so boring"; plan and contract in
-- docs/design-review/monster-variety/). Data.MonsterPowers says what each power does, Data.Elites the elites.
-- The powers live in the modules of the Services.Powers folder, one table of handlers per power name:
--   Movement: Charge, Leap, Burrow          Support: Heal, Ward, Shielded, Summon, the Armored and Regenerating elites
--   Attacks: Explode, Ranged, Slam, Enrage, the Explosive elite          Body: Tank, Split
-- A handler can have Spawn(s, st), Think(s, st, now, dt), Removed(s, st, killed, source) and Interrupt(s, st); st is
-- the monster's own state for that power (st.Cfg = WaveMath.Power: the data with the monster's own and boss overrides).
-- EnemyService calls the hooks (EnemyService:SetPowers): OnSpawn, OnRemove, Absorb (shields), Interrupt (a launch pad
-- or a shatter cuts a charge, a fuse or a slam short), Refused (a Tank shrugs off a pad or a bell), Clear.
-- Cost (up to 300 monsters): a powered monster thinks TickHz times a second, the monsters taking turns over the frames;
-- searches for monsters near a point use a grid rebuilt at most TickHz times a second; timers (a slam landing, a shot
-- arriving, a fuse) are one list checked once a frame; what a power moves for a while (a dash, a burrow, a shooter
-- standing to shoot) runs in EnemyService's own loop as state.Drive. Spawns a power makes (splits, summons) wait for the
-- end of the frame, and EnemyService:Reserve keeps the wave from ending meanwhile; at most Horde.MaxAlive +
-- MaxExtraAlive monsters are alive. Clients draw everything from model attributes and Remotes.MonsterFx: at most one
-- batch a frame, under about 800 bytes, only events near a player.
-- Power log: every power going off is counted (Log prints "[MonsterPowers] Charge 12, Leap 4, ..."; admin TOOLS).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Powers = require(Data:WaitForChild("MonsterPowers"))
local Elites = require(Data:WaitForChild("Elites"))
local Enemies = require(Data:WaitForChild("Enemies"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local WaveMath = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("WaveMath"))

local EnemyService = require(script.Parent.EnemyService)
local CombatService = require(script.Parent.CombatService)

local RunState = RS:WaitForChild("RunState")

local MonsterPowers = {}

local FX_BYTES = 800 -- Remotes.MonsterFx: one batch a frame, kept under about this many bytes (contract)
local REACH = GameConfig.Combat.ReachHeight -- a monster reaches players and roofs up to this far above its feet

local handlers = {} -- [power or elite name] = { Spawn, Think, Removed, Interrupt }
local absorbFn -- Powers.Support.Absorb (shields)
local frameFns = {} -- per-frame work of the modules (the Ward attribute)
local counts = {} -- the power log: [name] = times it went off this run
local statsFn -- RunManager: stats for a monster spawned now (WaveMath at the current wave)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

---------------------------------------------------------------- the kit the power modules share
local K = {
	Enemy = EnemyService, Combat = CombatService, Data = Powers, Elites = Elites, Enemies = Enemies,
	WaveMath = WaveMath, Rng = Random.new(), Reach = REACH, Flat = flat,
	AttackRange = GameConfig.Placement.EnemyAttackRange, -- a monster touching a structure is this close to it
}

local placement -- PlacementService, required when first needed
function K.Placement()
	placement = placement or require(script.Parent.PlacementService)
	return placement
end

function K.ServerNow(): number
	return workspace:GetServerTimeNow()
end

function K.Wave(): number
	return math.max(1, tonumber(RunState:GetAttribute("Wave")) or 1)
end

function K.Count(name: string, n: number?)
	counts[name] = (counts[name] or 0) + (n or 1)
end

-- an attribute on a live monster's model (clients draw from them; nil clears)
function K.SetAttr(s, key: string, value)
	if EnemyService:IsAlive(s) and s.Model then s.Model:SetAttribute(key, value) end
end

-- NoStop (contract): it can't be hit-stopped while any reason holds (a Tank, a dash, a leap, a burrow)
function K.NoStop(s, reason: string, on: boolean)
	local by = s.NoStopBy
	if on then
		if not by then
			by = {}
			s.NoStopBy = by
		end
		by[reason] = true
	elseif by then
		by[reason] = nil
	end
	local any = by ~= nil and next(by) ~= nil
	if (s.NoStop == true) ~= any then
		s.NoStop = any or nil
		K.SetAttr(s, "NoStop", any or nil)
	end
end

-- state.Drive: a power moves the monster itself for a while (EnemyService step); one at a time
function K.SetDrive(s, owner: string, fn)
	s.Drive, s.DriveBy = fn, owner
end
function K.EndDrive(s, owner: string?)
	if owner == nil or s.DriveBy == owner then
		s.Drive, s.DriveBy = nil, nil
	end
end
function K.Stand(_s) -- a Drive that only stands (a lit fuse, a slam's wind-up)
	return true
end

-- after a power moved a monster (a dash, a leap, a burrow) it hunts the nearest player from where it is (D7)
function K.Hunt(s)
	s.Hunting = true
	s.Chase = nil
	s.NextRepath = 0
	s.HuntRoot = EnemyService:NearestPlayer(s.Ground) or s.HuntRoot
end

function K.RootAlive(root): boolean
	local ch = root and root.Parent
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and root:IsDescendantOf(workspace)
end

-- what a monster is after: "Structure", obj, point; or "Player", player, root part; or nil
function K.Target(s)
	local tp = EnemyService:StructureProvider()
	if s.Target and tp and s.TP == tp and not s.Target.Dead then
		return "Structure", s.Target, tp.ClosestPoint(s.Target, s.Ground)
	end
	if typeof(s.Target) == "Instance" and s.Target:IsA("Player") then
		local ch = s.Target.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then return "Player", s.Target, root end
	end
	local root = s.HuntRoot
	if root and root.Parent then
		local pl = Players:GetPlayerFromCharacter(root.Parent)
		if pl then return "Player", pl, root end
	end
	return nil
end

---------------------------------------------------------------- timers
local timers = {} -- { At = os.clock(), Fn }
function K.After(delay: number, fn)
	table.insert(timers, { At = os.clock() + math.max(0, delay), Fn = fn })
end

local function runTimers(now)
	if #timers == 0 then return end
	local due
	for i = #timers, 1, -1 do
		local t = timers[i]
		if now >= t.At then
			timers[i] = timers[#timers]
			timers[#timers] = nil
			due = due or {}
			table.insert(due, t)
		end
	end
	if not due then return end
	table.sort(due, function(a, b) return a.At < b.At end)
	for _, t in ipairs(due) do
		local ok, err = pcall(t.Fn)
		if not ok then warn("[MonsterPowers] timer: " .. tostring(err)) end
	end
end

---------------------------------------------------------------- monsters near a point (grid)
local CELL = 16
local grid, gridAt = {}, -math.huge
local function cellKey(cx, cz)
	return (cx + 4096) * 8192 + (cz + 4096)
end

local function rebuildGrid(now)
	grid = {}
	for _, s in pairs(EnemyService:GetEnemies()) do
		local g = s.Ground
		local key = cellKey(math.floor(g.X / CELL), math.floor(g.Z / CELL))
		local b = grid[key]
		if not b then
			b = {}
			grid[key] = b
		end
		b[#b + 1] = s
	end
	gridAt = now
end

-- live monsters (not burrowed) whose feet are within radius (flat) of pos; the grid is at most 1 / TickHz old
function K.Near(pos: Vector3, radius: number)
	local now = os.clock()
	if now - gridAt >= 1 / Powers.TickHz then rebuildGrid(now) end
	local out = {}
	local r2 = radius * radius
	for cx = math.floor((pos.X - radius) / CELL), math.floor((pos.X + radius) / CELL) do
		for cz = math.floor((pos.Z - radius) / CELL), math.floor((pos.Z + radius) / CELL) do
			local b = grid[cellKey(cx, cz)]
			if b then
				for _, s in ipairs(b) do
					local g = s.Ground
					local dx, dz = g.X - pos.X, g.Z - pos.Z
					if dx * dx + dz * dz <= r2 and not s.Burrowed and EnemyService:IsAlive(s) then
						out[#out + 1] = s
					end
				end
			end
		end
	end
	return out
end

---------------------------------------------------------------- structures and players
-- the footprints monsters can't enter (PlacementService solids: { CF, X, Z, HX, HZ, Reach, Obj, Room, Round })
function K.Solids()
	return EnemyService:Solids() or {}
end

-- flat distance from pos to a footprint's edge (0 inside it)
function K.BoxDist(b, pos: Vector3): number
	if b.Round then
		local dx, dz = pos.X - b.X, pos.Z - b.Z
		return math.max(0, math.sqrt(dx * dx + dz * dz) - b.Reach)
	end
	local lp = b.CF:PointToObjectSpace(Vector3.new(pos.X, b.CF.Y, pos.Z))
	local ox, oz = math.max(0, math.abs(lp.X) - b.HX), math.max(0, math.abs(lp.Z) - b.HZ)
	return math.sqrt(ox * ox + oz * oz)
end

-- the placed things with a footprint within radius of pos, each once
function K.StructuresNear(pos: Vector3, radius: number)
	local out, seen = {}, {}
	for _, b in ipairs(K.Solids()) do
		local o = b.Obj
		if not seen[o] and not o.Dead then
			local dx, dz = pos.X - b.X, pos.Z - b.Z
			local reach = radius + b.Reach
			if dx * dx + dz * dz <= reach * reach and K.BoxDist(b, pos) <= radius then
				seen[o] = true
				out[#out + 1] = o
			end
		end
	end
	return out
end

-- a power's hit on a placed thing; `at` = where it lands (a fortress loses the room nearest to it)
function K.HitStructure(obj, amount: number, s, at: Vector3?)
	if not obj or obj.Dead or not (amount > 0) then return end
	K.Placement():Damage(obj, amount, { Ground = at or s.Ground, StructureDamage = s.StructureDamage, Data = s.Data })
end

-- a power's hit on every player within radius of pos (height: within REACH of pos, or any with ignoreHeight);
-- noSlot = it isn't a swing and takes no attack slot (CombatService)
function K.HitPlayers(pos: Vector3, radius: number, amount: number, s, ignoreHeight: boolean?, noSlot: boolean?)
	local n = 0
	if not (amount > 0) then return 0 end
	for _, x in ipairs(CombatService:PlayersNear(pos, radius, ignoreHeight)) do
		CombatService:HitPlayer(x.Player, amount, s, noSlot ~= false)
		n += 1
	end
	return n
end

-- a blast at pos: structures x structMult of the monster's structure hit, players x playerMult of its hit
function K.Blast(pos: Vector3, radius: number, s, structMult: number?, playerMult: number?)
	if (structMult or 0) > 0 then
		for _, obj in ipairs(K.StructuresNear(pos, radius)) do
			K.HitStructure(obj, s.StructureDamage * structMult, s, pos)
		end
	end
	if (playerMult or 0) > 0 then K.HitPlayers(pos, radius, s.Damage * playerMult, s) end
end

---------------------------------------------------------------- spawns made by powers (splits, summons)
local queue = {} -- { Enemy, Stats, Then }
local flushing = false

local function flush()
	flushing = false
	local list = queue
	queue = {}
	if #list == 0 then return end
	EnemyService:Reserve(-#list)
	for _, q in ipairs(list) do
		local ok, res = pcall(EnemyService.Spawn, EnemyService, q.Enemy, nil, q.Stats)
		if not ok then
			warn("[MonsterPowers] spawn " .. tostring(q.Enemy and q.Enemy.Id) .. ": " .. tostring(res))
			res = nil
		end
		if q.Then then pcall(q.Then, res) end
	end
end

-- spawns `enemy` at the end of this frame (stats.At = where); andThen(state) once it is there
function K.Queue(enemy, stats, andThen)
	table.insert(queue, { Enemy = enemy, Stats = stats, Then = andThen })
	EnemyService:Reserve(1)
	if not flushing then
		flushing = true
		task.defer(flush)
	end
end

-- how many more monsters powers may spawn now (Horde.MaxAlive + MaxExtraAlive alive at most)
function K.ExtraRoom(): number
	local H = GameConfig.Horde or {}
	return math.max(0, (H.MaxAlive or math.huge) + (Powers.MaxExtraAlive or 0) - EnemyService:Count())
end

-- stats for `enemy` spawned now (RunManager: WaveMath at the current wave, the night, the players)
function K.StatsFor(enemy)
	if not statsFn then return nil end
	local ok, st = pcall(statsFn, enemy)
	return ok and st or nil
end

-- a bigger (or smaller) copy of a monster: its own model size, cached by TemplateKey (EnemyModels); Id stays the real id.
-- regular: a copy of a boss is a regular monster (a boss that splits into itself; the balance model counts its copies
-- as regular monsters), its key ends in "r"
local copies = {}
function MonsterPowers.Bigger(enemy, mult: number?, regular: boolean?)
	local unboss = regular == true and enemy.IsBoss == true
	if (not mult or math.abs(mult - 1) < 1e-3) and not unboss then return enemy end
	local size = math.floor((enemy.Size or 1) * (mult or 1) * 100 + 0.5) / 100
	local key = enemy.Id .. "@" .. size .. (unboss and "r" or "")
	local copy = copies[key]
	if not copy then
		copy = table.clone(enemy)
		copy.Size = size
		copy.TemplateKey = key
		if unboss then copy.IsBoss = nil end
		copies[key] = copy
	end
	return copy
end
K.Bigger = MonsterPowers.Bigger

---------------------------------------------------------------- Remotes.MonsterFx
local fxRemote
local fxQueue = {} -- { Evs (events that go out in one batch), Size, T, Keep }
local spots = {} -- living players' positions this frame (events far from all of them aren't sent)

local function sizeOf(v): number
	local t = typeof(v)
	if t == "Vector3" then return 13 end
	if t == "number" then return 9 end
	if t == "string" then return #v + 2 end
	if t == "boolean" then return 2 end
	if t == "table" then
		local n = 3
		for k, x in pairs(v) do
			n += (type(k) == "string" and #k + 2 or 1) + sizeOf(x)
		end
		return n
	end
	return 4
end

local function nearAPlayer(p): boolean
	if typeof(p) ~= "Vector3" then return false end
	local r = Powers.Send.Radius
	for _, q in ipairs(spots) do
		local dx, dz = p.X - q.X, p.Z - q.Z
		if dx * dx + dz * dz <= r * r then return true end
	end
	return false
end

-- queues an event for clients (contract: K = its kind), or a list of events that must arrive in one batch (a boss's
-- landing and its slam). keep: never dropped for being late (slams, blasts)
function K.Fx(ev, keep: boolean?)
	local evs = ev.K and { ev } or ev
	local near, size = false, 0
	for _, e in ipairs(evs) do
		near = near or nearAPlayer(e.P) or nearAPlayer(e.F) or nearAPlayer(e.T)
		size += sizeOf(e)
	end
	if not near then return end
	table.insert(fxQueue, { Evs = evs, Size = size, T = os.clock(), Keep = keep })
end

local function sendFx(now)
	if #fxQueue == 0 then return end
	local stale = Powers.Send.Stale
	local batch, bytes, rest = {}, 4, {}
	for _, q in ipairs(fxQueue) do
		if not q.Keep and now - q.T > stale then
			continue -- too late to matter (a pulse, a pop): dropped
		end
		if #batch == 0 or bytes + q.Size <= FX_BYTES then
			for _, e in ipairs(q.Evs) do batch[#batch + 1] = e end
			bytes += q.Size
		else
			rest[#rest + 1] = q -- next frame
		end
	end
	fxQueue = rest
	if #batch > 0 and fxRemote then fxRemote:FireAllClients(batch) end
end

---------------------------------------------------------------- thinking
local active = {} -- powered monsters with a Think, in turn
local cursor, acc = 1, 0

local function think(s, now)
	local dt = now - (s.PwThought or now)
	s.PwThought = now
	if s.Burrowed and s.DriveBy == "Burrow" then return end -- under the ground its burrow drives it
	if s.Knock or now < (s.HoldUntil or 0) then return end -- in the air, frozen or dazed
	for name, st in pairs(s.Pw) do
		local h = handlers[name]
		if h and h.Think then
			local ok, err = pcall(h.Think, s, st, now, dt)
			if not ok then warn(("[MonsterPowers] %s: %s"):format(name, tostring(err))) end
		end
	end
end

local function step(dt)
	local now = os.clock()
	table.clear(spots)
	for _, p in ipairs(Players:GetPlayers()) do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then spots[#spots + 1] = root.Position end
	end
	runTimers(now)
	-- each powered monster thinks TickHz times a second, a few of them each frame
	acc += #active * Powers.TickHz * dt
	local n = math.min(math.floor(acc), #active)
	acc -= n
	for _ = 1, n do
		if cursor > #active then cursor = 1 end
		local s = active[cursor]
		if not EnemyService:IsAlive(s) then
			active[cursor] = active[#active]
			active[#active] = nil
		else
			cursor += 1
			think(s, now)
		end
	end
	if acc > #active then acc = 0 end
	for _, fn in ipairs(frameFns) do
		local ok, err = pcall(fn, now)
		if not ok then warn("[MonsterPowers] frame: " .. tostring(err)) end
	end
	sendFx(now)
end

---------------------------------------------------------------- EnemyService hooks
local function onSpawn(s)
	local wave = K.Wave()
	local thinks = false
	for name in pairs(WaveMath.Abilities(s.Data)) do
		local h = handlers[name]
		local cfg = h and WaveMath.Power(s.Data, name, wave)
		if cfg then
			s.Pw = s.Pw or {}
			local st = { Cfg = cfg }
			s.Pw[name] = st
			if h.Spawn then
				local ok, err = pcall(h.Spawn, s, st)
				if not ok then warn(("[MonsterPowers] %s: %s"):format(name, tostring(err))) end
			end
			if h.Think then thinks = true end
		end
	end
	local e = s.Elite and Elites.ById[s.Elite]
	local h = e and handlers[e.Id]
	if h then
		s.Pw = s.Pw or {}
		local st = { Cfg = e }
		s.Pw[e.Id] = st
		if h.Spawn then
			local ok, err = pcall(h.Spawn, s, st)
			if not ok then warn(("[MonsterPowers] %s: %s"):format(e.Id, tostring(err))) end
		end
		if h.Think then thinks = true end
	end
	if thinks then table.insert(active, s) end
end

local function onRemove(s, killed, source)
	if not s.Pw then return end
	for name, st in pairs(s.Pw) do
		local h = handlers[name]
		if h and h.Removed then
			local ok, err = pcall(h.Removed, s, st, killed, source)
			if not ok then warn(("[MonsterPowers] %s: %s"):format(name, tostring(err))) end
		end
	end
end

local function absorb(s, amount, source)
	if absorbFn then return absorbFn(s, amount, source) end
	return amount, amount, 0
end

local function interrupt(s)
	local by = s.DriveBy
	local h = by and handlers[by]
	if h and h.Interrupt and s.Pw and s.Pw[by] then
		local ok, err = pcall(h.Interrupt, s, s.Pw[by])
		if not ok then warn(("[MonsterPowers] %s: %s"):format(by, tostring(err))) end
	end
	K.EndDrive(s)
end

local function refused(_s, _kind)
	K.Count("Tank") -- a Tank stood firm: a launch pad couldn't throw it, a bell couldn't lure it
end

local function clear()
	table.clear(timers)
	queue = {}
	fxQueue = {}
	table.clear(active)
	cursor, acc = 1, 0
	grid, gridAt = {}, -math.huge
end

---------------------------------------------------------------- RunManager and the admin tools
-- fn(enemy) -> { Health, Damage, HitMult, StructureDamage, Speed } for a monster spawned now
function MonsterPowers:SetStats(fn)
	statsFn = fn
end

-- an elite kind (Data.Elites) by Weight
function MonsterPowers:PickElite(rng: Random?): string?
	rng = rng or K.Rng
	local total = 0
	for _, e in ipairs(Elites.List) do total += e.Weight or 1 end
	local roll = rng:NextNumber() * total
	for _, e in ipairs(Elites.List) do
		roll -= e.Weight or 1
		if roll <= 0 then return e.Id end
	end
	return Elites.List[#Elites.List] and Elites.List[#Elites.List].Id
end

-- makes a regular monster's spawn an elite of `kind`: a bigger copy (SizeMult), HealthMult the health, DamageMult its
-- hits, CoinMult the Coins, the kind's own numbers (Swift: SpeedMult); its power is run by its handler (OnSpawn).
-- Returns the enemy to spawn (stats are changed in place).
function MonsterPowers:MakeElite(enemy, stats, kind: string)
	local e = Elites.ById[kind]
	if not e then return enemy end
	stats.Health = math.max(1, math.floor(stats.Health * (Elites.HealthMult or 1)))
	stats.Damage *= Elites.DamageMult or 1
	stats.StructureDamage *= Elites.DamageMult or 1
	stats.Speed *= e.SpeedMult or 1
	stats.CoinMult = (stats.CoinMult or 1) * (Elites.CoinMult or 1)
	stats.Elite = e.Id
	K.Count("Elite")
	return MonsterPowers.Bigger(enemy, Elites.SizeMult)
end

function MonsterPowers:Count(name: string, n: number?)
	K.Count(name, n)
end

-- this run's power log (a copy)
function MonsterPowers:Counts()
	return table.clone(counts)
end

-- the power log in one Output line: "[MonsterPowers] Charge 12, Leap 4, ..."
function MonsterPowers:Log()
	local names = {}
	for name in pairs(counts) do table.insert(names, name) end
	table.sort(names)
	local parts = {}
	for _, name in ipairs(names) do table.insert(parts, name .. " " .. counts[name]) end
	print("[MonsterPowers] " .. (#parts > 0 and table.concat(parts, ", ") or "nothing went off yet this run"))
end

-- a new run: the power log starts from zero
function MonsterPowers:Reset()
	table.clear(counts)
	clear()
end

function MonsterPowers:Init()
	local Remotes = RS:WaitForChild("Remotes")
	fxRemote = Remotes:FindFirstChild("MonsterFx")
	if not fxRemote then
		fxRemote = Instance.new("UnreliableRemoteEvent")
		fxRemote.Name = "MonsterFx"
		fxRemote.Parent = Remotes
	end
	local folder = script.Parent:WaitForChild("Powers")
	for _, name in ipairs({ "Movement", "Support", "Attacks", "Body" }) do
		local mod = require(folder:WaitForChild(name))
		mod.Setup(K)
		for power, h in pairs(mod.Powers) do
			handlers[power] = h
		end
		if mod.Absorb then absorbFn = mod.Absorb end
		if mod.Frame then table.insert(frameFns, mod.Frame) end
	end
	EnemyService:SetPowers({
		OnSpawn = onSpawn, OnRemove = onRemove, Absorb = absorb, Interrupt = interrupt, Refused = refused, Clear = clear,
	})
	RunService.Heartbeat:Connect(step)
end

return MonsterPowers
