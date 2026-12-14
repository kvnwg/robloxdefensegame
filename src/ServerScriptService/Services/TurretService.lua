-- TurretService: aims and fires every placed turret and triggers mines.
-- Damage is instant on the server; clients draw the shot from Remotes.TurretFx.
-- Targeting: First (furthest along its route), Closest, Strongest (most health).
-- Extras from the turret's role (Data.TurretRoles via ItemCatalog): Splash (radius; Slow applies to everything splashed), Slow {Factor, Duration}, Chains (lightning jumps).

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local AugmentService = require(script.Parent.AugmentService)
local LuckService = require(script.Parent.LuckService) -- upgrade tree Damage branch (solo)

local Remotes = RS:WaitForChild("Remotes")
local P = GameConfig.Placement
local TICK = 0.1

local TurretService = {}
local turrets = {} -- [obj] = { NextFire, Pos }
local mines = {}   -- [obj] = true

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

local function pick(list, mode, pos)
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

-- Damages an enemy for a placed turret/mine and counts the kill on it (obj.Kills + model attribute Kills).
local function hit(obj, s, amount, source)
	if EnemyService:Damage(s, amount, source) then
		obj.Kills = (obj.Kills or 0) + 1
		if obj.Model and obj.Model.Parent then obj.Model:SetAttribute("Kills", obj.Kills) end
	end
end

local function fire(obj, t, target)
	local item, stats = obj.Item, obj.Stats
	local source = { Player = obj.Owner, CoinBonus = stats.CoinBonus, Kind = "Turret" }
	local hits = { target.Position }
	local dmg = (stats.Damage or 0) * AugmentService:Mult(obj.Owner, "TurretDamage") * (1 + require(script.Parent.RunUpgradeService):Value("TurretDamage"))
		* (1 + LuckService:UpgradeValue(obj.Owner, "TurretDamage"))
		* (1 + (obj.Owner and require(script.Parent.LuckService):RebirthStat(obj.Owner, "Damage") or 0)) -- Rebirth Stats (solo)
	local bossMult = AugmentService:Mult(obj.Owner, "BossDamage")
	local splash = stats.Splash or 0
	local aimAt = target.Position
	local from = aimTurret(obj, aimAt) or t.Pos

	if splash > 0 then
		for _, s in pairs(EnemyService:GetEnemies()) do
			if (s.Position - aimAt).Magnitude <= splash then
				hit(obj, s, dmg * (s.Data.IsBoss and bossMult or 1), source)
				if item.Slow and s ~= target then EnemyService:Slow(s, item.Slow.Factor, item.Slow.Duration) end
			end
		end
	else
		hit(obj, target, dmg * (target.Data.IsBoss and bossMult or 1), source)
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
	end
	if item.Slow then
		EnemyService:Slow(target, item.Slow.Factor, item.Slow.Duration)
	end
	Remotes.TurretFx:FireAllClients(from, hits, item.Projectile or "Bullet", item.Color, splash)
end

local function tickTurrets(now)
	for obj, t in pairs(turrets) do
		if now >= t.NextFire then
			local range = (obj.Stats.Range or 30) * require(script.Parent.WeatherService):TurretRangeMult(t.Pos) * AugmentService:Mult(obj.Owner, "TurretRange")
				* (1 + require(script.Parent.RunUpgradeService):Value("TurretRange")) -- Run Shop Long Barrels
			local syn = AugmentService:Has(obj.Owner, "TurretRangePerNeighbor")
			if syn then
				local n = 0
				for other, ot in pairs(turrets) do
					if other ~= obj and (ot.Pos - t.Pos).Magnitude <= syn.Params.Radius then n += 1 end
				end
				range *= 1 + math.min(syn.Params.MaxPct, n * syn.Params.RangePctPerTurret)
			end
			local list = inRange(t.Pos, range)
			local target = #list > 0 and pick(list, obj.Item.Targeting, t.Pos)
			if target then
				t.NextFire = now + 1 / math.max(0.05, (obj.Stats.FireRate or 1) * AugmentService:Mult(obj.Owner, "TurretFireRate")
					* (1 + require(script.Parent.RunUpgradeService):Value("TurretFireRate"))) -- Run Shop Rapid Fire
				fire(obj, t, target)
			end
		end
	end
end

local function explodeMine(obj, mult)
	if not mines[obj] then return end
	mines[obj] = nil
	local stats = obj.Stats
	local blast = stats.BlastRadius or 6
	local pos = obj.CFrame.Position
	local source = { Player = obj.Owner, CoinBonus = stats.CoinBonus, Kind = "Mine" }
	for _, s in pairs(EnemyService:GetEnemies()) do
		if not s.Data.Flying and (s.Ground - pos).Magnitude <= blast then
			hit(obj, s, (stats.Damage or 0) * mult * (1 + LuckService:UpgradeValue(obj.Owner, "TurretDamage")), source)
		end
	end
	Remotes.TurretFx:FireAllClients(pos, { pos }, "Mine", obj.Item.Color, blast)
	PlacementService:Remove(obj, false)
	-- Chain Reaction augment: set off the owner's... and anyone's mines nearby
	local chain = AugmentService:Has(obj.Owner, "MinesChainExplode")
	if chain then
		for other in pairs(mines) do
			if (other.CFrame.Position - pos).Magnitude <= chain.Params.ChainRadius then
				task.delay(0.15, explodeMine, other, mult * chain.Params.ChainDamageMult)
			end
		end
	end
end

local function tickMines()
	for obj in pairs(mines) do
		local blast = obj.Stats.BlastRadius or 6
		local pos = obj.CFrame.Position
		for _, s in pairs(EnemyService:GetEnemies()) do
			if not s.Data.Flying and (Vector3.new(s.Ground.X - pos.X, 0, s.Ground.Z - pos.Z)).Magnitude <= blast * P.MineTriggerFraction then
				explodeMine(obj, 1)
				break
			end
		end
	end
end

-- Visual only: model attributes Powered (bool) and PoweredBy (augment effect) when the owner has an
-- augment that boosts turrets; clients draw a pulsing glow (TurretAimController).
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

function TurretService:Init()
	PlacementService:OnAdded(function(obj)
		if obj.Category == "Turret" then
			turrets[obj] = { NextFire = 0, Pos = obj.CFrame.Position + Vector3.new(0, 1, 0) }
		elseif obj.Kind == "Mine" then
			mines[obj] = true
		end
	end)
	PlacementService:OnRemoved(function(obj)
		turrets[obj] = nil
		mines[obj] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(syncPowered)
			if not ok then warn("[TurretService] syncPowered: " .. tostring(err)) end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local now = os.clock()
			local ok, err = pcall(function()
				tickTurrets(now)
				tickMines()
			end)
			if not ok then warn("[TurretService] " .. tostring(err)) end
		end
	end)
end

return TurretService
