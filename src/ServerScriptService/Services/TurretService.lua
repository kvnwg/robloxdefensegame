-- TurretService: aims and fires every placed turret (traps/mines were removed 2026-12-14).
-- Damage is instant on the server; clients draw the shot from Remotes.TurretFx.
-- Targeting: First (furthest along its route), Closest, Strongest (most health).
-- Extras from the turret's role (Data.TurretRoles via ItemCatalog): Splash (radius; Slow applies to everything splashed), Slow {Factor, Duration}, Chains (lightning jumps).
-- Hit (Data.TurretRoles header): "Single" spills a kill's leftover damage on to nearby enemies (item.Spill of them),
-- "Pierce" cuts a line through the target to the end of the range (+ a blast at the target with Splash), "Aura" hits
-- everything in range. Targeting "Pack" aims at the biggest crowd.

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local AugmentService = require(script.Parent.AugmentService)
local LuckService = require(script.Parent.LuckService) -- upgrade tree Damage branch (solo)

local Remotes = RS:WaitForChild("Remotes")
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local SPILL = TurretRoles.Balance.Spill or {}
local PACK = TurretRoles.Balance.Pack or {}
local MAX_FX_HITS = 12 -- hit points sent to clients per shot (the remote is unreliable: keep packets small)
local P = GameConfig.Placement
local TICK = 1 / 30 -- turret checks; shots are scheduled on an exact clock (see tickTurrets)

local TurretService = {}
local turrets = {} -- [obj] = { NextFire, Pos, Lantern = boost from the best lantern lighting it }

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
		elseif mode == "Closest" then score = -(s.Position - pos).Magnitude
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
local function hit(obj, s, amount, source)
	local hp = s.Health
	local killed = EnemyService:Damage(s, amount, source)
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
		local hp = nextS.Health
		if #out < MAX_FX_HITS then table.insert(out, nextS.Position) end
		hit(obj, nextS, budget * mult, source)
		if alive(nextS) then break end
		budget -= hp / mult
		cp = nextS.Position
	end
	return out
end

local function fire(obj, t, target, list, range)
	local item, stats = obj.Item, obj.Stats
	local source = { Player = obj.Owner, CoinBonus = stats.CoinBonus, Kind = "Turret", From = t.Pos }
	local hits = { target.Position }
	local mode, width = nil, nil
	local dmg = (stats.Damage or 0) * AugmentService:Mult(obj.Owner, "TurretDamage")
		* (1 + LuckService:UpgradeValue(obj.Owner, "TurretDamage"))
		* (1 + (obj.Owner and require(script.Parent.LuckService):RebirthStat(obj.Owner, "Damage") or 0)) -- Rebirth Stats (solo)
	local bossMult = AugmentService:Mult(obj.Owner, "BossDamage")
	local primary = item.PrimaryMult or 1 -- the aimed-at enemy takes the full single-target hit
	local function shotOn(s) return dmg * (s.Data.IsBoss and bossMult or 1) * (s == target and primary or 1) end
	local splash = stats.Splash or 0
	local aimAt = target.Position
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
		if #hits == 0 then hits = { target.Position } end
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
				if (along >= 0 and along <= range and side <= width + (s.Radius or 2)) or blasted[s] then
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
		local hp0, hitSet = target.Health, {}
		for _, s in pairs(EnemyService:GetEnemies()) do
			if (s.Position - aimAt).Magnitude <= splash then
				hitSet[s] = true
				hit(obj, s, shotOn(s), source)
				if item.Slow and s ~= target then EnemyService:Slow(s, item.Slow.Factor, item.Slow.Duration) end
			end
		end
		-- the blast's overkill on its main target carries on (strong turrets)
		local left = (shotOn(target) - hp0) / (target.Data.IsBoss and bossMult or 1)
		if (item.Spill or 0) > 0 and left > 0 and not alive(target) then
			spillHits = spillOn(obj, target, left, item.Spill, list, hitSet, bossMult, source)
		end
	elseif (item.Spill or 0) > 0 then
		-- overkill: a kill passes the leftover damage on to the nearest enemy near it, which may die and pass it on
		mode = "Spill"
		local budget, cur = dmg, target
		local hitSet = {}
		local hop2 = (SPILL.HopRange or 22) ^ 2
		for k = 0, item.Spill do
			hitSet[cur] = true
			local mult = cur.Data.IsBoss and bossMult or 1
			local hp = cur.Health
			if k > 0 and #hits < MAX_FX_HITS then table.insert(hits, cur.Position) end
			hit(obj, cur, budget * mult, source)
			if alive(cur) or k == item.Spill then break end
			budget -= hp / mult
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
		local hp0 = target.Health
		hit(obj, target, shotOn(target), source)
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
		local left = (shotOn(target) - hp0) / (target.Data.IsBoss and bossMult or 1)
		if (item.Spill or 0) > 0 and left > 0 and not alive(target) then
			spillHits = spillOn(obj, target, left, item.Spill, list, hitSet, bossMult, source)
		end
	end
	if item.Slow then
		EnemyService:Slow(target, item.Slow.Factor, item.Slow.Duration)
	end
	Remotes.TurretFx:FireAllClients(from, hits, item.Projectile or "Bullet", item.Color, splash, mode, width)
	if spillHits and #spillHits > 0 then
		Remotes.TurretFx:FireAllClients(target.Position, spillHits, item.Projectile or "Bullet", item.Color, 0, "Spill")
	end
end

local function tickTurrets(now)
	for obj, t in pairs(turrets) do
		if now >= t.NextFire and now >= (t.NextScan or 0) then
			local range = (obj.Stats.Range or 30) * require(script.Parent.WeatherService):TurretRangeMult(t.Pos) * AugmentService:Mult(obj.Owner, "TurretRange")
			range *= 1 + (t.Lantern or 0) -- in a lantern's light (GameConfig.Lantern)
			local syn = AugmentService:Has(obj.Owner, "TurretRangePerNeighbor")
			if syn then
				local n = 0
				for other, ot in pairs(turrets) do
					if other ~= obj and (ot.Pos - t.Pos).Magnitude <= syn.Params.Radius then n += 1 end
				end
				range *= 1 + math.min(syn.Params.MaxPct, n * syn.Params.RangePctPerTurret)
			end
			local list = inRange(t.Pos, range)
			local target = #list > 0 and pick(list, obj.Item.Targeting, t.Pos, obj.Item)
			if target then
				local period = 1 / math.max(0.05, (obj.Stats.FireRate or 1) * AugmentService:Mult(obj.Owner, "TurretFireRate")
					* (1 + (t.Lantern or 0))) -- lantern light
				-- exact rate: the next shot is one period after the last one was due, not after this tick, so
				-- fast turrets aren't rounded down to the tick length; after an idle spell the clock restarts now
				if now - t.NextFire > period then t.NextFire = now end
				t.NextFire += period
				fire(obj, t, target, list, range)
			else
				t.NextScan = now + 0.1 -- nothing in range: look again in 0.1 s, not every tick
			end
		end
	end
end

-- Lanterns: each turret takes the boost of the best lantern whose LightRadius reaches it (flat distance, so
-- lanterns on roofs count). Model attribute LanternBoost (fraction) for the turret card.
local function syncLanterns()
	local lanterns = {}
	for _, o in pairs(PlacementService:GetAll()) do
		if o.Kind == "Lantern" and o.Item then table.insert(lanterns, o) end
	end
	for obj, t in pairs(turrets) do
		local best = 0
		for _, l in ipairs(lanterns) do
			local d = l.CFrame.Position - t.Pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (l.Item.LightRadius or 35) then
				best = math.max(best, l.Item.LanternBoost or 0)
			end
		end
		t.Lantern = best
		local model = obj.Model
		if model and model.Parent then
			local v = best > 0 and best or nil
			if model:GetAttribute("LanternBoost") ~= v then model:SetAttribute("LanternBoost", v) end
		end
	end
end

-- Visual only: model attributes Powered (bool) and PoweredBy (augment effect, or "Lantern" when only a
-- lantern lights it); clients draw a pulsing glow in that colour (TurretAimController).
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
			if not by and (turrets[obj].Lantern or 0) > 0 then by = "Lantern" end
			if model:GetAttribute("Powered") ~= (by ~= nil) then
				model:SetAttribute("Powered", by ~= nil)
			end
			if model:GetAttribute("PoweredBy") ~= by then
				model:SetAttribute("PoweredBy", by)
			end
		end
	end
end

function TurretService:Init()
	PlacementService:OnAdded(function(obj)
		if obj.Category == "Turret" then
			turrets[obj] = { NextFire = 0, Pos = obj.CFrame.Position + Vector3.new(0, 1, 0) }
		end
	end)
	PlacementService:OnRemoved(function(obj)
		turrets[obj] = nil
	end)
	task.spawn(function()
		while true do
			task.wait((GameConfig.Lantern and GameConfig.Lantern.RefreshSeconds) or 0.5)
			local okL, errL = pcall(syncLanterns)
			if not okL then warn("[TurretService] syncLanterns: " .. tostring(errL)) end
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
