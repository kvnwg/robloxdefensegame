-- TurretService: aims and fires every placed turret (traps/mines were removed 2026-12-14).
-- Damage is instant on the server; clients draw the shot from Remotes.TurretFx.
-- Targeting: First (furthest along its route), Closest (a boss in range first, Balance.ClosestBossFirst), Strongest
-- (most health).
-- Extras from the turret's role (Data.TurretRoles via ItemCatalog): Splash (radius; Slow applies to everything splashed), Slow {Factor, Duration}, Chains (lightning jumps).
-- Hit (Data.TurretRoles header): "Single" spills a kill's leftover damage on to nearby enemies (item.Spill of them),
-- "Pierce" cuts a line through the target to the end of the range (+ a blast at the target with Splash), "Aura" hits
-- everything in range. Targeting "Pack" aims at the biggest crowd.
-- A turret a player mans (ManningService, Data.Manning) fires only while they hold the trigger, at what they aim at,
-- faster and harder; its shot may then have no monster (a blast on the ground, a line in the aimed direction, a miss).
-- Sight (D38, Util.TurretSight): a turret only hits monsters it can see. Structures between them block (not the one it
-- stands on, nor what holds that one up); a pierce line stops at the first wall, a manned shot at a wall lands there.
-- Blasts still spread where they land and lightning still jumps. Lobbing turrets (item.Lob, the Mortar) fire over walls.
-- The new turrets (item.Act, Data under Shared.Turrets) are run by Services.TurretActs: this script only knows where they
-- are (RangeOf, Aim, the neighbour augment, Powered) and lends its sight, range, bonuses and damage (TurretService.Kit).

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local AugmentService = require(script.Parent.AugmentService)
local LuckService = require(script.Parent.LuckService) -- upgrade tree Damage branch (solo)

local Remotes = RS:WaitForChild("Remotes")
local RunState = RS:WaitForChild("RunState")
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local TurretSight = require(RS.Shared:WaitForChild("Util"):WaitForChild("TurretSight"))
local SPILL = TurretRoles.Balance.Spill or {}
local PACK = TurretRoles.Balance.Pack or {}
local CLOSEST_BOSS_FIRST = TurretRoles.Balance.ClosestBossFirst
local MAX_FX_HITS = 12 -- hit points sent to clients per shot (the remote is unreliable: keep packets small)
local P = GameConfig.Placement
local SIGHT = P.Sight or {}
local EYE_UP = SIGHT.EyeUp or 1 -- a turret's eye (and where its range is measured from): its hitbox centre + this
local HEAD, FLYER_HEAD = SIGHT.Head or 0.8, SIGHT.FlyerHead or 0.8
local MAX_TESTS = SIGHT.MaxTests or 4000
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local TICK = 1 / 30 -- turret checks; shots are scheduled on an exact clock (see tickTurrets)

local TurretService = {}
local turrets = {} -- [obj] = { NextFire, Pos }

-- Manned turrets (ManningService, TurretService:SetManned): [obj] = { Firing, FireRateMult, DamageMult,
-- Pick(obj, pos, range, list) -> target?, aimAt?, OnShot(obj, tally) }. A manned turret fires only while Firing, at
-- what its gunner aims at, FireRateMult as often and DamageMult as hard. turrets[obj].Range: its range at its last
-- check (TurretService:RangeOf).
local manned = {}
local tally = nil -- the hits and kills of the manned shot being dealt (the gunner's hitmarker)
local shotWatch = nil -- DEBUG: fn(obj, damagePerShot, isManned, now) after every shot (ManningService log)

-- Do turrets see through every wall right now? Only in a castle, while the wave clock's red alert is on (Sight.Alert).
local function sightOpen(): boolean
	return SIGHT.Alert == true and GameConfig.Castle.On == true and RunState:GetAttribute("WaveClockAlert") == true
end

-- A turret's view (Util.TurretSight.View: the sight boxes around it in angle buckets), built again when a structure
-- changes (PlacementService:SightVersion) or its range grows past what the view covers. nil: it sees everything (a
-- lobbing turret). lob: does it fire over walls (nil: as its item; a Copycat as what it copies).
local function viewOf(obj, t, range, lob)
	local ver = PlacementService:SightVersion()
	if t.PosVer ~= ver then -- (Swamp mud carries a structure's turrets down with it; PlacementService:Sink bumps the version)
		t.PosVer = ver
		t.Pos = obj.CFrame.Position + Vector3.new(0, EYE_UP, 0)
	end
	if lob == nil then lob = obj.Item.Lob end
	if lob or SIGHT.Enabled == false then return nil end
	if sightOpen() then
		t.View = nil
		return nil
	end
	local v = t.View
	if not v or t.ViewVer ~= ver or range > v.Reach then
		local reach = range * (SIGHT.Margin or 1.25) + 8
		v = TurretSight.View(t.Pos.X, t.Pos.Y, t.Pos.Z, PlacementService:SightPieces(), PlacementService:SightSkip(obj), reach)
		t.View, t.ViewVer = v, ver
	end
	return v
end

-- The monsters of list the turret can see: the line from its eye to their centre or to their head is clear. Past
-- MaxTests box tests in one look the rest count as hidden (a safety cap; a look normally takes a few hundred).
local capWarned = false
local function visible(v, list)
	if not v or v.Count == 0 or #list == 0 then return list end
	local out = {}
	local start = TurretSight.Tests
	for _, s in ipairs(list) do
		if TurretSight.Tests - start > MAX_TESTS then
			if IS_STUDIO and not capWarned then
				capWarned = true
				warn("[TurretService] sight: a look reached Sight.MaxTests box tests; the monsters left count as hidden")
			end
			break
		end
		local p = s.Position
		local head = p.Y + (s.Data.Flying and (s.Radius or 2) * FLYER_HEAD or (s.Height or 2) * HEAD)
		if TurretSight.Sees(v, p.X, p.Y, p.Z, head) then table.insert(out, s) end
	end
	return out
end

local function inRange(pos, range)
	local list = {}
	for _, s in pairs(EnemyService:GetEnemies()) do
		local d = s.Position - pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= range and math.abs(d.Y) <= range then
			table.insert(list, s)
		end
	end
	return list
end

local function progress(s)
	-- a monster hunting a player (D7) is further along the nearer it is to that player, and ahead of every monster still
	-- on its gate route (strong-turrets rerun 2026-12-16: hunters kept the route index they had when the hunt began, so
	-- "First" turrets shot stragglers at the edge of their range instead of the crowd at the base, a few kills a shot)
	local hr = s.Hunting and s.HuntRoot
	if hr and hr.Parent then
		local dx, dz = hr.Position.X - s.Ground.X, hr.Position.Z - s.Ground.Z
		return 1e8 - math.sqrt(dx * dx + dz * dz)
	end
	local nextPt = s.Points[s.Index]
	local toNext = nextPt and (Vector3.new(nextPt.X, 0, nextPt.Z) - Vector3.new(s.Ground.X, 0, s.Ground.Z)).Magnitude or 0
	return s.Index * 1000 - toNext + (s.Attacking and 1e6 or 0)
end

-- "Pack": the enemy with the most others within radius of it (flat), sampling up to PACK.Candidates of the list;
-- bosses count PACK.BossWeight extra, so a boss in range is shot
local function packPick(list, radius)
	local n = #list
	local step = math.max(1, math.floor(n / (PACK.Candidates or 40)))
	local r2 = radius * radius
	local best, bestScore = nil, -math.huge
	local function consider(c)
		local score = c.Data.IsBoss and (PACK.BossWeight or 25) or 0
		local cx, cz = c.Position.X, c.Position.Z
		for _, o in ipairs(list) do
			local dx, dz = o.Position.X - cx, o.Position.Z - cz
			if dx * dx + dz * dz <= r2 then score += 1 end
		end
		if score > bestScore then best, bestScore = c, score end
	end
	for i = 1, n, step do consider(list[i]) end
	for _, c in ipairs(list) do -- the sample may skip a boss
		if c.Data.IsBoss then consider(c) end
	end
	return best
end

-- "Pierce" turrets aim down the line that cuts through the most enemies (bosses count PACK.BossWeight extra)
local function linePick(list, pos, width)
	local n = #list
	local step = math.max(1, math.floor(n / (PACK.Candidates or 40)))
	local ox, oz = pos.X, pos.Z
	local best, bestScore = nil, -math.huge
	local function consider(c)
		local dx, dz = c.Position.X - ox, c.Position.Z - oz
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 0.1 then return end
		dx, dz = dx / len, dz / len
		local score = c.Data.IsBoss and (PACK.BossWeight or 25) or 0
		for _, o in ipairs(list) do
			local rx, rz = o.Position.X - ox, o.Position.Z - oz
			local along = rx * dx + rz * dz
			if along >= 0 then
				local sx, sz = rx - dx * along, rz - dz * along
				local w = width + (o.Radius or 2)
				if sx * sx + sz * sz <= w * w then score += 1 end
			end
		end
		if score > bestScore then best, bestScore = c, score end
	end
	for i = 1, n, step do consider(list[i]) end
	for _, c in ipairs(list) do
		if c.Data.IsBoss then consider(c) end
	end
	return best
end

local function pick(list, mode, pos, item)
	if item and item.Hit == "Pierce" then
		return linePick(list, pos, item.PierceWidth or 2)
	end
	if mode == "Pack" then
		return packPick(list, math.max(item and item.Splash or 0, PACK.Radius or 10))
	end
	local best, bestScore = nil, -math.huge
	for _, s in ipairs(list) do
		local score
		if mode == "Strongest" then score = s.Health
		elseif mode == "Closest" then
			score = -(s.Position - pos).Magnitude
			if CLOSEST_BOSS_FIRST and s.Data.IsBoss then score += 1e6 end -- its splash or chains still hit the crowd round it
		else score = progress(s) end
		if score > bestScore then best, bestScore = s, score end
	end
	return best
end

-- Aim: the server never moves turret heads (clients animate them in TurretAimController). It
-- replicates the aim point (model attributes AimAt, AimTime = server time, both throttled) and
-- returns the muzzle position the head would have when turned toward aimAt (rest-pose Muzzle
-- attachment on Head.YawPivot rotated by the yaw angle).
local AIM_RESEND_DIST = 1.5
local AIM_TIME_STEP = 0.5
local function aimTurret(obj, aimAt)
	local model = obj.Model
	local last = model:GetAttribute("AimAt")
	if typeof(last) ~= "Vector3" or (last - aimAt).Magnitude > AIM_RESEND_DIST then
		model:SetAttribute("AimAt", aimAt)
	end
	local now = workspace:GetServerTimeNow()
	if now - (model:GetAttribute("AimTime") or 0) > AIM_TIME_STEP then
		model:SetAttribute("AimTime", now)
	end
	local head = model:FindFirstChild("Head")
	local yawPart = head and head.PrimaryPart
	local muzzle = yawPart and yawPart:FindFirstChild("Muzzle")
	if not muzzle then return nil end
	local rest = yawPart.CFrame
	local lp = rest:PointToObjectSpace(aimAt)
	local yaw = math.atan2(-lp.X, -lp.Z)
	return (rest * CFrame.Angles(0, yaw, 0) * muzzle.CFrame).Position
end

-- Damages an enemy for a placed turret and counts the kill on it (obj.Kills + model attribute Kills).
-- obj.RunStat is the turret's record for the Run Stats panel (RunStatsService): it gets the damage that landed (never
-- more than the health the enemy had left, so no overkill) and the kill.
-- Returns killed and, on a kill, what the hit had left past the monster's health and shields (EnemyService:Damage)
local function hit(obj, s, amount, source)
	local hp = s.Health
	local killed, over = EnemyService:Damage(s, amount, source)
	local rec = obj.RunStat
	if rec then
		local landed = hp - s.Health
		if landed > hp then landed = hp end
		if landed > 0 then rec.Damage += landed end
		if killed then rec.Kills += 1 end
	end
	if killed then
		obj.Kills = (obj.Kills or 0) + 1
		if obj.Model and obj.Model.Parent then obj.Model:SetAttribute("Kills", obj.Kills) end
	end
	return killed, over
end

-- While a manned shot is dealt (tally set), its hits and kills are counted for the gunner's hitmarker (ManningService).
local hitOnly = hit
hit = function(obj, s, amount, source)
	if not tally then return hitOnly(obj, s, amount, source) end
	local live = amount > 0 and EnemyService:GetEnemies()[s.Model] == s
	local killed, over = hitOnly(obj, s, amount, source)
	if live then
		tally.Hits += 1
		if s.Health <= 0 then tally.Kills += 1 end
	end
	return killed, over
end

local function alive(s) return EnemyService:GetEnemies()[s.Model] == s end

-- overkill: an enemy a shot killed passes the leftover damage to the nearest live enemy near it (not in skip), which
-- may die and pass it on, up to hops times. Returns the positions it reached (for the ricochet FX).
local function spillOn(obj, from, budget, hops, list, skip, bossMult, source)
	local out = {}
	local hop2 = (SPILL.HopRange or 22) ^ 2
	local cp = from.Position
	for _ = 1, hops do
		if budget <= 0 then break end
		local nextS, nd = nil, hop2
		for _, s in ipairs(list) do
			if not skip[s] and alive(s) then
				local d = s.Position - cp
				local d2 = d.X * d.X + d.Z * d.Z
				if d2 < nd then nextS, nd = s, d2 end
			end
		end
		if not nextS then break end
		skip[nextS] = true
		local mult = nextS.Data.IsBoss and bossMult or 1
		if #out < MAX_FX_HITS then table.insert(out, nextS.Position) end
		local _, over = hit(obj, nextS, budget * mult, source)
		if alive(nextS) then break end
		budget = (over or 0) / mult -- a shield (monster powers) keeps what it took
		cp = nextS.Position
	end
	return out
end

-- What a turret's damage is multiplied by: augments, the upgrade tree and the Rebirth Stats (solo); and against bosses too.
local function bonusOf(obj)
	local owner = obj.Owner
	return AugmentService:Mult(owner, "TurretDamage") * (1 + LuckService:UpgradeValue(owner, "TurretDamage"))
		* (1 + (owner and LuckService:RebirthStat(owner, "Damage") or 0)), AugmentService:Mult(owner, "BossDamage")
end

-- Its range right now: weather, augments.
local function rangeNow(obj, t)
	local range = (obj.Stats.Range or 30) * require(script.Parent.WeatherService):TurretRangeMult(t.Pos) * AugmentService:Mult(obj.Owner, "TurretRange")
	local syn = AugmentService:Has(obj.Owner, "TurretRangePerNeighbor")
	if syn then
		local n = 0
		for other, ot in pairs(turrets) do
			if other ~= obj and (ot.Pos - t.Pos).Magnitude <= syn.Params.Radius then n += 1 end
		end
		range *= 1 + math.min(syn.Params.MaxPct, n * syn.Params.RangePctPerTurret)
	end
	t.Range = range
	return range
end

-- aim (manned turrets): where the gunner aims; target may then be nil (a shot at the ground or into the air). man: the
-- manned state (DamageMult). Returns the damage per shot (for the DEBUG shot log).
local function fire(obj, t, target, list, range, aim, man)
	local item, stats = obj.Item, obj.Stats
	local source = { Player = obj.Owner, CoinBonus = stats.CoinBonus, Kind = "Turret", From = t.Pos }
	-- the direct shot of a single-target turret: a front shield (monster power Shielded) blocks part of it
	local single = { Player = obj.Owner, CoinBonus = stats.CoinBonus, Kind = "Turret", From = t.Pos, Single = true }
	local view = not item.Lob and t.View or nil -- (viewOf, just before this shot)
	if aim and not target and view then
		-- a manned shot with no monster on the aim: it lands on the first wall in the way
		local f = TurretSight.FirstHit(view, aim.X, aim.Y, aim.Z)
		if f then aim = t.Pos:Lerp(aim, math.max(f - 0.01, 0)) end
	end
	local hits = { aim or target.Position }
	local mode, width = nil, nil
	local bonus, bossMult = bonusOf(obj)
	local dmg = (stats.Damage or 0) * bonus
	if man then dmg *= man.DamageMult end -- manned: Data.Manning.DamageMult as hard
	local primary = item.PrimaryMult or 1 -- the aimed-at enemy takes the full single-target hit
	local function shotOn(s) return dmg * (s.Data.IsBoss and bossMult or 1) * (s == target and primary or 1) end
	local splash = stats.Splash or 0
	local aimAt = aim or target.Position
	local from = aimTurret(obj, aimAt) or t.Pos

	local spillHits = nil -- ricochets of a splash or chain shot's overkill (own FX event)
	local hitMode = item.Hit or "Single"
	if hitMode == "Aura" then
		-- melts everything in range: every enemy in the list takes the full shot
		mode = "Aura"
		hits = {}
		table.sort(list, function(a, b) return (a.Position - t.Pos).Magnitude < (b.Position - t.Pos).Magnitude end)
		for _, s in ipairs(list) do
			if alive(s) then
				if #hits < MAX_FX_HITS then table.insert(hits, s.Position) end
				hit(obj, s, shotOn(s), source)
			end
		end
		if #hits == 0 then hits = { aimAt } end
		splash = range
	elseif hitMode == "Pierce" then
		-- a line from the turret through the target to the end of the range; everything near it takes the full shot
		mode = "Pierce"
		width = item.PierceWidth or 2
		local o = Vector3.new(t.Pos.X, 0, t.Pos.Z)
		local dir = Vector3.new(aimAt.X, 0, aimAt.Z) - o
		if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
		dir = dir.Unit
		local endPos = Vector3.new(o.X, aimAt.Y, o.Z) + dir * range
		local reach = range
		if view then -- the line stops at the first wall (its target is always hit: the turret saw it)
			local f = TurretSight.FirstHit(view, endPos.X, endPos.Y, endPos.Z)
			if f then
				reach = range * f
				endPos = t.Pos:Lerp(endPos, f)
				local ta = target and Vector3.new(aimAt.X - o.X, 0, aimAt.Z - o.Z):Dot(dir) or 0
				if ta > reach then -- (its head showed over the wall: the line ends at the target)
					reach, endPos = ta, aimAt
				end
			end
		end
		hits = { aimAt, endPos }
		local blasted = {}
		if splash > 0 then
			for _, s in pairs(EnemyService:GetEnemies()) do
				if (s.Position - aimAt).Magnitude <= splash then blasted[s] = true end
			end
		end
		for _, s in ipairs(list) do
			if alive(s) then
				local rel = Vector3.new(s.Position.X, 0, s.Position.Z) - o
				local along = rel:Dot(dir)
				local side = (rel - dir * along).Magnitude
				if (along >= 0 and along <= reach and side <= width + (s.Radius or 2)) or blasted[s] or s == target then
					blasted[s] = nil
					if #hits < MAX_FX_HITS and s ~= target then table.insert(hits, s.Position) end
					hit(obj, s, shotOn(s), source)
				end
			end
		end
		for s in pairs(blasted) do -- the blast also reaches enemies just outside the range
			if alive(s) then hit(obj, s, shotOn(s), source) end
		end
	elseif splash > 0 then
		local over0, hitSet = nil, {}
		for _, s in pairs(EnemyService:GetEnemies()) do
			if (s.Position - aimAt).Magnitude <= splash then
				hitSet[s] = true
				local _, over = hit(obj, s, shotOn(s), source)
				if s == target then over0 = over end
				if item.Slow and s ~= target then EnemyService:Slow(s, item.Slow.Factor, item.Slow.Duration) end
			end
		end
		-- the blast's overkill on its main target carries on (strong turrets); a shield keeps what it took
		local left = target and (over0 or 0) / (target.Data.IsBoss and bossMult or 1) or 0
		if (item.Spill or 0) > 0 and left > 0 and not alive(target) then
			spillHits = spillOn(obj, target, left, item.Spill, list, hitSet, bossMult, source)
		end
	elseif not target then
		-- a manned turret's shot with no monster on the aim: only the tracer to where it was aimed
	elseif (item.Spill or 0) > 0 and not item.Chains then
		-- overkill: a kill passes the leftover damage on to the nearest enemy near it, which may die and pass it on
		-- (chain roles go on to the branch below: lightning first, then their overkill. Until 2026-12-16 every Tesla from
		-- Uncommon up took this branch, so it never chained and its target missed the full hit, PrimaryMult)
		mode = "Spill"
		local budget, cur = dmg, target
		local hitSet = {}
		local hop2 = (SPILL.HopRange or 22) ^ 2
		for k = 0, item.Spill do
			hitSet[cur] = true
			local mult = cur.Data.IsBoss and bossMult or 1
			if k > 0 and #hits < MAX_FX_HITS then table.insert(hits, cur.Position) end
			local _, over = hit(obj, cur, budget * mult, k == 0 and single or source)
			if alive(cur) or k == item.Spill then break end
			budget = (over or 0) / mult -- what is left past its health; a shield (monster powers) keeps what it took
			if budget <= 0 then break end
			local nextS, nd = nil, hop2
			local cp = cur.Position
			for _, s in ipairs(list) do
				if not hitSet[s] and alive(s) then
					local d = s.Position - cp
					local d2 = d.X * d.X + d.Z * d.Z
					if d2 < nd then nextS, nd = s, d2 end
				end
			end
			if not nextS then break end
			cur = nextS
		end
	else
		local _, over0 = hit(obj, target, shotOn(target), (item.Chains or 0) == 0 and single or source) -- lightning isn't a single shot
		local hitSet = { [target] = true }
		local last = target
		for k = 1, (item.Chains or 0) do
			local nextS, nd = nil, P.ChainRange
			for _, s in pairs(EnemyService:GetEnemies()) do
				if not hitSet[s] then
					local d = (s.Position - last.Position).Magnitude
					if d < nd then nextS, nd = s, d end
				end
			end
			if not nextS then break end
			hitSet[nextS] = true
			table.insert(hits, nextS.Position)
			hit(obj, nextS, dmg * P.ChainFalloff ^ k, source)
			last = nextS
		end
		local left = (over0 or 0) / (target.Data.IsBoss and bossMult or 1) -- a shield keeps what it took
		if (item.Spill or 0) > 0 and left > 0 and not alive(target) then
			spillHits = spillOn(obj, target, left, item.Spill, list, hitSet, bossMult, source)
		end
	end
	if item.Slow and target then
		EnemyService:Slow(target, item.Slow.Factor, item.Slow.Duration)
	end
	if item.Lob and mode == nil then mode = "Lob" end -- (clients draw the shell in a high arc, Fx.Lob)
	Remotes.TurretFx:FireAllClients(from, hits, item.Projectile or "Bullet", item.Color, splash, mode, width)
	if spillHits and #spillHits > 0 then
		Remotes.TurretFx:FireAllClients(target.Position, spillHits, item.Projectile or "Bullet", item.Color, 0, "Spill")
	end
	return dmg
end

local function tickTurrets(now)
	tally = nil
	for obj, t in pairs(turrets) do
		if obj.Item.Act then continue end -- (Services.TurretActs)
		local man = manned[obj]
		if man and not man.Firing then
			continue -- manned: it only fires while its gunner holds the trigger
		end
		if now >= t.NextFire and (man ~= nil or now >= (t.NextScan or 0)) then
			local range = rangeNow(obj, t)
			local list = visible(viewOf(obj, t, range), inRange(t.Pos, range)) -- (only what it can see, D38)
			local enemy, aimAt -- manned: the monster on the gunner's aim (or none) and the point aimed at (ManningService)
			if man then
				enemy, aimAt = man.Pick(obj, t.Pos, range, list)
			else
				enemy = #list > 0 and pick(list, obj.Item.Targeting, t.Pos, obj.Item) or nil
			end
			local target = enemy or aimAt -- a manned turret fires at its aim even with no monster on it
			if target then
				local period = 1 / math.max(0.05, (obj.Stats.FireRate or 1) * AugmentService:Mult(obj.Owner, "TurretFireRate"))
				-- exact rate: the next shot is one period after the last one was due, not after this tick, so
				-- fast turrets aren't rounded down to the tick length; after an idle spell the clock restarts now
				if man then period /= man.FireRateMult end -- manned: Data.Manning.FireRateMult as often
				if now - t.NextFire > period then t.NextFire = now end
				t.NextFire += period
				if man then tally = { Hits = 0, Kills = 0 } end
				local dmg = fire(obj, t, enemy, list, range, aimAt, man)
				if man then
					local shot = tally
					tally = nil
					if man.OnShot then man.OnShot(obj, shot) end
				end
				if shotWatch then shotWatch(obj, dmg, man ~= nil, now) end
			else
				t.NextScan = now + 0.1 -- nothing in range: look again in 0.1 s, not every tick
			end
		end
	end
end

-- Visual only: model attributes Powered (bool) and PoweredBy (the augment effect); clients draw a pulsing glow in that
-- colour (TurretAimController).
local POWER_EFFECTS = { "TurretDamage", "TurretFireRate", "TurretRange", "TurretRangePerNeighbor", "BossDamage" }
local function syncPowered()
	for obj in pairs(turrets) do
		local model = obj.Model
		if model and model.Parent then
			local by = nil
			if obj.Owner then
				for _, effect in ipairs(POWER_EFFECTS) do
					if AugmentService:Has(obj.Owner, effect) then
						by = effect
						break
					end
				end
			end
			if model:GetAttribute("Powered") ~= (by ~= nil) then
				model:SetAttribute("Powered", by ~= nil)
			end
			if model:GetAttribute("PoweredBy") ~= by then
				model:SetAttribute("PoweredBy", by)
			end
		end
	end
end

-- Manning (ManningService): state = { Firing, FireRateMult, DamageMult, Pick, OnShot } while a player mans obj, nil after.
function TurretService:SetManned(obj, state)
	manned[obj] = state
end

-- Turns the turret toward a point for every client (AimAt / AimTime attributes); returns its muzzle position.
function TurretService:Aim(obj, point)
	if obj.Model and obj.Model.Parent then return aimTurret(obj, point) end
	return nil
end

-- The turret's range right now (weather, augments), from its last check.
function TurretService:RangeOf(obj)
	local t = turrets[obj]
	return (t and t.Range) or (obj.Stats and obj.Stats.Range) or 30
end

-- What Services.TurretActs shares with the old turrets, so sight, range, bonuses and damage are the same code for both.
TurretService.Kit = {
	Of = function(obj) return turrets[obj] end,          -- its record { Pos (the eye), Range, ... }
	Manned = function(obj) return manned[obj] end,       -- the gunner's state, or nil
	Open = sightOpen,                                    -- () -> does every turret see through walls right now?
	Range = rangeNow, View = viewOf, Visible = visible, InRange = inRange,
	Bonus = bonusOf,
	Pick = function(list, how, pos, radius) return pick(list, how, pos, { Splash = radius }) end, -- First, Closest, Strongest, Pack
	Hit = hitOnly,                                       -- (obj, s, amount, source) -> killed, over; counts Run Stats and Kills
}

-- DEBUG: fn(obj, damagePerShot, isManned, now) after every turret shot; nil stops it.
function TurretService:WatchShots(fn)
	shotWatch = fn
end

function TurretService:Init()
	PlacementService:OnAdded(function(obj)
		if obj.Category == "Turret" then
			turrets[obj] = { NextFire = 0, Pos = obj.CFrame.Position + Vector3.new(0, EYE_UP, 0) }
		end
	end)
	PlacementService:OnRemoved(function(obj)
		turrets[obj] = nil
		manned[obj] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(syncPowered)
			if not ok then warn("[TurretService] syncPowered: " .. tostring(err)) end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local now = os.clock()
			local ok, err = pcall(tickTurrets, now)
			if not ok then warn("[TurretService] " .. tostring(err)) end
		end
	end)
end

return TurretService
