-- BarracksService (user request 2026-12-16, "Add the Barracks"): every placed Barracks (Data.Barracks, a structure of
-- Kind "Barracks") keeps a squad of little soldiers (Services.SoldierModels). They are trained one at a time, march
-- out of the gate, line up at the rally point in front of it, fight the ground monsters that come within the squad's
-- engage radius and walk back when it is clear. A fallen soldier is trained again after the tier's Train seconds.
-- Monsters stop to fight soldiers near them (a target provider between the structures' and the players'), at most
-- Fight.MaxEngaged on one soldier (bosses always may), so a squad holds a line.
--
-- Server side only: the server moves each soldier's anchored Root with one BulkMoveTo a frame (no pathfinding:
-- straight steering, pushed out of placed things like the monsters are, apart from each other and out of the
-- monsters). Clients animate them (SoldierController). Caps keep the game smooth: Data.Barracks MaxPerPlayer /
-- MaxPerServer (shared fairly, MinPerPlayer each). The step's cost is published as workspace attribute SoldierStepMs
-- (average ms a frame over the last second), with SoldiersAlive.
--
-- Soldier damage: the squad's DPS (Util.BarracksMath: a share of a turret of the same Chance, with the placed item's
-- mutation and trait) split over the soldiers; kills count on the barracks (obj.Kills, model attribute Kills) and for
-- its owner (Stats Kills, Lucky / Prosperous Coins). Monsters hit soldiers for their StructureDamage, like structures.
-- World hazards (heat, frost, eruptions, meteors, tides) don't touch soldiers.
--
-- Barracks model attributes (TurretTagController, SoldierController): SoldiersAlive, SoldiersMax, SquadDps,
-- TrainStart / TrainEnd (server time of the soldier in training; 0 when none), SquadCapped (a cap stops training).
-- Soldier model attributes: Owner, Barracks (PlacedId), Health, MaxHealth, HitAt / HurtAt (server time of its last
-- swing / hit taken), Dead, plus SoldierModels' Look, Attack, RootHeight, Radius, Scale.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Barracks = require(Data:WaitForChild("Barracks"))
local BarracksMath = require(RS.Shared.Util:WaitForChild("BarracksMath"))
local NumberFormat = require(RS.Shared.Util:WaitForChild("NumberFormat"))

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local SoldierModels = require(script.Parent.SoldierModels)

local F = Barracks.Fight
local R = Barracks.Rally

local BarracksService = {}

local squads = {}      -- [obj] = squad
local pending = {}     -- [Entry.Uid] = squad whose barracks was just removed (a MOVE adds it back this frame)
local folder           -- workspace.Soldiers
local aliveCount = 0   -- soldiers alive on the server (cap and the provider's early out)

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function serverNow() return workspace:GetServerTimeNow() end
local function log(fmt, ...)
	if Barracks.Log then print("[Barracks] " .. fmt:format(...)) end
end
local function short(n) return NumberFormat.Short(n) end
local function ownerName(sq) return sq.Owner and sq.Owner.Name or "?" end

local function enemyAlive(st)
	return st ~= nil and EnemyService:GetEnemies()[st.Model] == st
end

------------------------------------------------------------------ geometry of a barracks
-- local offsets come from the model's Hitbox attachments (Util.BarracksModels) or, failing that, the item's numbers
local function frameOf(sq)
	local obj = sq.Obj
	local cf, size = obj.CFrame, obj.Size
	local b = sq.Item.Barracks
	local hb = obj.Model and obj.Model.PrimaryPart
	local door = hb and hb:FindFirstChild("Door")
	local floorY = cf.Y - size.Y / 2 + (b.Base or 0.6)
	sq.CF, sq.Size = cf, size
	sq.Forward = flat(cf.LookVector).Unit
	sq.Right = flat(cf.RightVector).Unit
	sq.Door = door and (cf * door.CFrame).Position or (cf * CFrame.new(0, -size.Y / 2 + (b.Base or 0.6), -size.Z / 2 + (b.Porch or 3) + 0.45)).Position
	sq.Door = Vector3.new(sq.Door.X, floorY, sq.Door.Z)
	sq.FloorY = floorY
	-- where a marching soldier steps off the porch: just outside the footprint, in front of the gate
	local out = cf * CFrame.new(0, 0, -size.Z / 2 - 1.2)
	sq.Exit = Vector3.new(out.X, EnemyService:GroundY(out.X, out.Z), out.Z)
	local rally = cf * CFrame.new(0, 0, -size.Z / 2 - R.Out)
	sq.Rally = Vector3.new(rally.X, EnemyService:GroundY(rally.X, rally.Z), rally.Z)
end

-- inside this barracks' footprint (grown by r)?
local function insideOwn(sq, pos: Vector3, r: number)
	local lp = sq.CF:PointToObjectSpace(Vector3.new(pos.X, sq.CF.Y, pos.Z))
	return math.abs(lp.X) < sq.Size.X / 2 + r and math.abs(lp.Z) < sq.Size.Z / 2 + r
end

local function groundAt(sq, x: number, z: number): number
	if insideOwn(sq, Vector3.new(x, 0, z), 0) then return sq.FloorY end
	return EnemyService:GroundY(x, z)
end

-- the formation spot of soldier slot i (rank of RankMax side by side at the rally, more ranks further out)
local function slotPos(sq, i: number): Vector3
	local n = sq.Stats.Count
	local perRank = math.max(1, R.RankMax)
	local rank = math.floor((i - 1) / perRank)
	local inRank = math.min(perRank, n - rank * perRank)
	local j = (i - 1) % perRank + 1
	local p = sq.Rally + sq.Right * ((j - (inRank + 1) / 2) * R.RankGap) + sq.Forward * (rank * R.RowGap)
	return Vector3.new(p.X, EnemyService:GroundY(p.X, p.Z), p.Z)
end

------------------------------------------------------------------ caps
local function ownersCount()
	local seen, n = {}, 0
	for _, sq in pairs(squads) do
		if sq.Owner and not seen[sq.Owner] then seen[sq.Owner] = true n += 1 end
	end
	return n
end

local function aliveOf(player)
	local n = 0
	for _, sq in pairs(squads) do
		if sq.Owner == player then
			for _, s in ipairs(sq.Soldiers) do if not s.Dead then n += 1 end end
		end
	end
	return n
end

local function playerCap()
	local owners = math.max(1, ownersCount())
	return math.min(Barracks.MaxPerPlayer, math.max(Barracks.MinPerPlayer, math.floor(Barracks.MaxPerServer / owners)))
end

------------------------------------------------------------------ soldiers
local function setAttrs(sq)
	local m = sq.Obj.Model
	if not (m and m.Parent) then return end
	local alive = 0
	for _, s in ipairs(sq.Soldiers) do if not s.Dead then alive += 1 end end
	m:SetAttribute("SoldiersAlive", alive)
	m:SetAttribute("SoldiersMax", sq.Stats.Count)
	m:SetAttribute("SquadDps", sq.Stats.SquadDps)
end

local function spawnSoldier(sq)
	local st = sq.Stats
	local model = SoldierModels.Create(sq.Item, sq.Obj.Entry and sq.Obj.Entry.Mutation)
	local rootH = model:GetAttribute("RootHeight") or 1.15
	local radius = model:GetAttribute("Radius") or F.Radius
	local s = {
		Squad = sq, Model = model, Root = model.PrimaryPart, Pos = sq.Door, Facing = sq.Forward,
		Health = st.Health, MaxHealth = st.Health, Radius = radius, RootH = rootH,
		State = "March", NextAttack = 0, NextPick = 0, LastHurt = -math.huge, Engaged = {},
		Born = os.clock(), Stuck = 0,
	}
	for k, v in pairs({
		Owner = sq.Owner and sq.Owner.UserId or 0, Barracks = sq.Obj.Id, Health = s.Health, MaxHealth = s.MaxHealth,
	}) do model:SetAttribute(k, v) end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:PivotTo(CFrame.lookAt(s.Pos + Vector3.new(0, rootH, 0), s.Pos + Vector3.new(0, rootH, 0) + s.Facing))
	model.Parent = folder
	table.insert(sq.Soldiers, s)
	aliveCount += 1
	sq.Trained += 1
	-- slots: the soldier takes the lowest free one
	local used = {}
	for _, o in ipairs(sq.Soldiers) do if o ~= s and not o.Dead and o.Slot then used[o.Slot] = true end end
	for i = 1, st.Count do
		if not used[i] then s.Slot = i break end
	end
	s.Slot = s.Slot or 1
	return s
end

local function die(s, by)
	if s.Dead then return end
	s.Dead = true
	s.DeadAt = os.clock()
	aliveCount -= 1
	local sq = s.Squad
	sq.Lost += 1
	table.clear(s.Engaged)
	if s.Model and s.Model.Parent then
		s.Model:SetAttribute("Health", 0)
		s.Model:SetAttribute("Dead", true)
	end
	local alive = 0
	for _, o in ipairs(sq.Soldiers) do if not o.Dead then alive += 1 end end
	log("%s's %s lost a %s to a %s (%d/%d left; squad so far: %d kills, %s damage, %d lost)", ownerName(sq), sq.Item.Name,
		s.Model and s.Model:GetAttribute("Look") or "soldier", by and by.Data and by.Data.Name or "monster", alive, sq.Stats.Count,
		sq.Kills, short(sq.Damage), sq.Lost)
	local model = s.Model
	task.delay(Barracks.DeathLinger, function()
		if model then model:Destroy() end
	end)
	setAttrs(sq)
end

-- a monster hits a soldier (EnemyService through the provider below)
function BarracksService:Hurt(s, amount: number, by)
	if s.Dead or not (amount and amount > 0) then return end
	s.Health -= amount
	s.LastHurt = os.clock()
	if s.Health <= 0 then
		die(s, by)
		return
	end
	if s.Model and s.Model.Parent then
		s.Model:SetAttribute("Health", s.Health)
		s.Model:SetAttribute("HurtAt", serverNow())
	end
end

------------------------------------------------------------------ squads
local function newSquad(obj)
	local item = obj.Item
	local e = obj.Entry or {}
	local sq = {
		Obj = obj, Owner = obj.Owner, Item = item, Uid = e.Uid,
		Stats = BarracksMath.Squad(item, e.Mutation, e.Trait),
		Soldiers = {}, Muster = 0, Kills = 0, Damage = 0, Lost = 0, Trained = 0,
		NextScan = 0, Near = {}, LogAt = os.clock() + 10, LogKills = 0, LogDamage = 0,
	}
	sq.Muster = sq.Stats.Count -- a new barracks sends out its whole squad MusterSeconds apart
	sq.ZoneR = sq.Stats.Engage + F.LeashExtra + 6 -- the ground the squad can reach (from the rally point)
	frameOf(sq)
	return sq
end

local function disposeSquad(sq)
	for _, s in ipairs(sq.Soldiers) do
		if not s.Dead then
			aliveCount -= 1
			s.Dead = true
		end
		if s.Model then s.Model:Destroy() end
	end
	table.clear(sq.Soldiers)
	if sq.Kills > 0 or sq.Lost > 0 then
		log("%s's %s is gone: %d kills, %s damage, %d soldiers trained, %d lost", ownerName(sq), sq.Item.Name, sq.Kills,
			short(sq.Damage), sq.Trained, sq.Lost)
	end
end

local function onAdded(obj)
	if obj.Kind ~= "Barracks" or obj.Host then return end
	local uid = obj.Entry and obj.Entry.Uid
	local sq = uid and pending[uid]
	if sq then
		-- moved (PlacementService:Move removes and re-adds with the same entry): the squad follows its barracks
		pending[uid] = nil
		sq.Obj, sq.Owner = obj, obj.Owner
		frameOf(sq)
		for _, s in ipairs(sq.Soldiers) do
			if not s.Dead then s.State = "Return" end
			if s.Model then s.Model:SetAttribute("Barracks", obj.Id) end
		end
	else
		sq = newSquad(obj)
	end
	squads[obj] = sq
	setAttrs(sq)
end

local function onRemoved(obj)
	local sq = squads[obj]
	if not sq then return end
	squads[obj] = nil
	local uid = sq.Uid
	if uid then
		pending[uid] = sq
		task.defer(function()
			if pending[uid] == sq then
				pending[uid] = nil
				disposeSquad(sq)
			end
		end)
	else
		disposeSquad(sq)
	end
end

------------------------------------------------------------------ the monsters' side
-- monsters (not flyers) near a soldier stop to fight it; first come first served, MaxEngaged a soldier
local function engagedCount(s)
	local n = 0
	for st in pairs(s.Engaged) do
		if enemyAlive(st) and st.Target == s then
			n += 1
		else
			s.Engaged[st] = nil
		end
	end
	return n
end

local provider = {
	SkipFlying = true, -- flyers pass over the soldiers' heads (and soldiers don't hit flyers)
	Find = function(state)
		if aliveCount <= 0 then return nil end
		local g = state.Ground
		local aggro = F.MonsterAggro + (state.Radius or 2)
		local best, bestD = nil, aggro
		for _, sq in pairs(squads) do
			if #sq.Soldiers > 0 and flat(g - sq.Rally).Magnitude <= sq.ZoneR + aggro then
				for _, s in ipairs(sq.Soldiers) do
					if not s.Dead then
						local d = flat(g - s.Pos).Magnitude - s.Radius
						if d < bestD and (s.Engaged[state] or state.Data.IsBoss or engagedCount(s) < F.MaxEngaged) then
							best, bestD = s, d
						end
					end
				end
			end
		end
		if best then best.Engaged[state] = true end
		return best
	end,
	Alive = function(s, state)
		if s.Dead then return false end
		if flat(state.Ground - s.Pos).Magnitude > F.DropRadius + s.Radius then
			s.Engaged[state] = nil
			return false
		end
		return true
	end,
	Distance = function(s, g) return math.max(0, flat(s.Pos - g).Magnitude - s.Radius) end,
	ClosestPoint = function(s, g)
		local d = flat(s.Pos - g)
		if d.Magnitude < 1e-3 then return s.Pos end
		return s.Pos - d.Unit * s.Radius
	end,
	-- monsters hit soldiers like structures (WaveMath.StructureDamage), so both live on the same scale
	Damage = function(s, amount, state) BarracksService:Hurt(s, (state and state.StructureDamage) or amount, state) end,
}

------------------------------------------------------------------ the soldiers' side
local taken = {}
local function pickTarget(s)
	local sq = s.Squad
	local engage = sq.Stats.Engage
	local best, bestScore = nil, math.huge
	table.clear(taken)
	for _, o in ipairs(sq.Soldiers) do
		if o ~= s and not o.Dead and o.Target then taken[o.Target] = (taken[o.Target] or 0) + 1 end
	end
	for _, st in ipairs(sq.Near) do
		if enemyAlive(st) then
			local fromRally = flat(st.Ground - sq.Rally).Magnitude
			local mine = st.Target == s
			if mine or fromRally <= engage + (st.Radius or 2) then
				-- the nearest, spread over the squad (a monster already taken costs Spread studs a mate), its own
				-- attackers first
				local score = flat(st.Ground - s.Pos).Magnitude + F.Spread * (taken[st] or 0) - (mine and 30 or 0)
				if score < bestScore then best, bestScore = st, score end
			end
		end
	end
	return best
end

-- step towards a point, stopping `stop` short of it; returns true when there
local function walk(s, to: Vector3, dt: number, stop: number): boolean
	local d = flat(to - s.Pos)
	local m = d.Magnitude
	if m <= stop + 0.05 then return true end
	local stepLen = math.min(s.Squad.Stats.Speed * dt, m - stop)
	s.Pos += d.Unit * stepLen
	s.Facing = d.Unit
	return false
end

local function strike(s, st, now)
	local sq = s.Squad
	s.NextAttack = now + 1 / math.max(0.05, sq.Stats.Rate)
	local dmg = sq.Stats.Damage
	local before = st.Health
	local killed = EnemyService:Damage(st, dmg, {
		Player = sq.Owner, CoinBonus = sq.Stats.CoinBonus, Kind = "Soldier", From = s.Pos + Vector3.new(0, s.RootH, 0), Obj = sq.Obj,
	})
	local dealt = math.min(dmg, math.max(0, before))
	sq.Damage += dealt
	sq.LogDamage += dealt
	if s.Model then s.Model:SetAttribute("HitAt", serverNow()) end
	if killed then
		sq.Kills += 1
		sq.LogKills += 1
		local obj = sq.Obj
		obj.Kills = (obj.Kills or 0) + 1
		if obj.Model and obj.Model.Parent then obj.Model:SetAttribute("Kills", obj.Kills) end
		if Barracks.Log == "Verbose" then
			log("%s's %s soldier killed a %s", ownerName(sq), sq.Item.Name, st.Data and st.Data.Name or "monster")
		end
		s.Target = nil
		s.NextPick = 0
	end
end

-- soldiers never stand inside placed things (like monsters: EnemyService pushOut), except their own barracks while
-- marching out of it. A soldier pushed back for a long time (a wall built across its way) walks through for a moment.
local function pushOut(s, solids, now)
	if not solids or (s.GhostUntil and now < s.GhostUntil) then return false end
	local sq = s.Squad
	local gx, gz = s.Pos.X, s.Pos.Z
	local r = s.Radius
	local moved = false
	for _ = 1, 2 do
		local any = false
		for _, b in ipairs(solids) do
			if not (b.Obj == sq.Obj and s.State == "March") then
				local dx, dz = gx - b.X, gz - b.Z
				local reach = b.Reach + r
				if dx * dx + dz * dz < reach * reach then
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
						any, moved = true, true
					end
				end
			end
		end
		if not any then break end
	end
	if moved then s.Pos = Vector3.new(gx, s.Pos.Y, gz) end
	return moved
end

-- soldiers keep out of the bodies of the monsters they fight (only the soldier gives way)
local function pushOne(s, st)
	local p, g = s.Pos, st.Ground
	local dx, dz = p.X - g.X, p.Z - g.Z
	local min = s.Radius + (st.Radius or 2) * 0.85
	local d2 = dx * dx + dz * dz
	if d2 < min * min then
		local d = math.sqrt(d2)
		if d < 1e-3 then dx, dz, d = 1, 0, 1 end
		local k = (min - d) / d
		s.Pos = Vector3.new(p.X + dx * k, p.Y, p.Z + dz * k)
	end
end
local function pushFromMonsters(s)
	if s.Target and enemyAlive(s.Target) then pushOne(s, s.Target) end
	for st in pairs(s.Engaged) do
		if st ~= s.Target and enemyAlive(st) then pushOne(s, st) end
	end
end

-- soldiers keep a little apart (all squads: neighbouring barracks share the ground)
local function separate(list, dt)
	local k = F.Separation
	for i = 1, #list do
		local a = list[i]
		for j = i + 1, #list do
			local b = list[j]
			local dx, dz = a.Pos.X - b.Pos.X, a.Pos.Z - b.Pos.Z
			local min = (a.Radius + b.Radius) * k
			local d2 = dx * dx + dz * dz
			if d2 < min * min then
				local d = math.sqrt(d2)
				if d < 1e-3 then dx, dz, d = 0.7, 0.7, 1 end
				local push = math.min((min - d) * 0.5, 6 * dt)
				local ux, uz = dx / d * push, dz / d * push
				a.Pos = Vector3.new(a.Pos.X + ux, a.Pos.Y, a.Pos.Z + uz)
				b.Pos = Vector3.new(b.Pos.X - ux, b.Pos.Y, b.Pos.Z - uz)
			end
		end
	end
end

local function thinkSoldier(s, dt, now)
	local sq = s.Squad
	local st = sq.Stats
	if s.State == "March" then
		-- out of the gate, straight across the porch and off it, then to the line
		if walk(s, sq.Exit, dt, 0.2) or not insideOwn(sq, s.Pos, s.Radius) and (os.clock() - s.Born) > 0.4 then
			s.State = "Return"
		end
		return
	end
	if s.Target and not enemyAlive(s.Target) then s.Target = nil end
	if now >= s.NextPick then
		s.NextPick = now + F.ScanSeconds * (0.85 + math.random() * 0.3)
		s.Target = pickTarget(s)
	end
	local leash = st.Engage + F.LeashExtra
	if s.Target and flat(s.Pos - sq.Rally).Magnitude > leash and s.Target.Target ~= s then
		-- too far from the line: let it go (unless it is fighting this soldier)
		s.Target = nil
		s.NextPick = now + 0.6
	end
	local t = s.Target
	if t then
		s.State = "Fight"
		local reach = s.Radius + (t.Radius or 2) + F.Reach
		local d = flat(t.Ground - s.Pos)
		if d.Magnitude > reach then
			walk(s, t.Ground, dt, reach - 0.2)
		else
			if d.Magnitude > 0.05 then s.Facing = d.Unit end
			if now >= s.NextAttack then strike(s, t, now) end
		end
		return
	end
	-- nothing to fight: back to the line, face out, heal after a while
	local spot = slotPos(sq, s.Slot or 1)
	if walk(s, spot, dt, 0.25) then
		s.State = "Idle"
		s.Facing = sq.Forward
	else
		s.State = "Return"
	end
	if now - s.LastHurt > F.RegenDelay and s.Health < s.MaxHealth then
		s.Health = math.min(s.MaxHealth, s.Health + s.MaxHealth * st.Regen * dt)
		if now >= (s.NextHpSync or 0) or s.Health >= s.MaxHealth then
			s.NextHpSync = now + 0.5
			s.RegenDirty = true
		end
	end
end

------------------------------------------------------------------ the step
local stepAcc, stepFrames, stepWindow = 0, 0, 0
local roots, cframes = {}, {}

local function trainStep(sq, now, capPlayer)
	local obj = sq.Obj
	local m = obj.Model
	local alive = 0
	for _, s in ipairs(sq.Soldiers) do if not s.Dead then alive += 1 end end
	local want = sq.Stats.Count
	if alive >= want then
		if sq.TrainEnd then
			sq.TrainEnd = nil
			if m then m:SetAttribute("TrainStart", 0) m:SetAttribute("TrainEnd", 0) end
		end
		if m and m:GetAttribute("SquadCapped") then m:SetAttribute("SquadCapped", nil) end
		return
	end
	if not sq.TrainEnd then
		local capped = aliveCount >= Barracks.MaxPerServer or aliveOf(sq.Owner) >= capPlayer
		if m and (m:GetAttribute("SquadCapped") == true) ~= capped then m:SetAttribute("SquadCapped", capped or nil) end
		if capped then return end
		local dur = sq.Muster > 0 and Barracks.MusterSeconds or sq.Stats.Train
		sq.TrainEnd = now + dur
		if m then
			local t0 = serverNow()
			m:SetAttribute("TrainStart", t0)
			m:SetAttribute("TrainEnd", t0 + dur)
		end
	elseif now >= sq.TrainEnd then
		sq.TrainEnd = nil
		if m then m:SetAttribute("TrainStart", 0) m:SetAttribute("TrainEnd", 0) end
		local fresh = sq.Muster > 0
		if fresh then sq.Muster -= 1 end
		local s = spawnSoldier(sq)
		setAttrs(sq)
		if not fresh then
			log("%s's %s trained a new %s (%d/%d)", ownerName(sq), sq.Item.Name, s.Model:GetAttribute("Look") or "soldier",
				alive + 1, want)
		end
	end
end

local function step(dt)
	local t0 = os.clock()
	local now = t0
	dt = math.min(dt, 0.1)
	if next(squads) == nil then
		if aliveCount ~= 0 then aliveCount = 0 end
	else
		local capPlayer = playerCap()
		local enemies = EnemyService:GetEnemies()
		local solids = EnemyService.Solids and EnemyService:Solids() or nil
		if solids and #solids == 0 then solids = nil end
		local all = {}
		table.clear(roots)
		table.clear(cframes)
		for obj, sq in pairs(squads) do
			if obj.Dead or not (obj.Model and obj.Model.Parent) then
				squads[obj] = nil
				disposeSquad(sq)
				continue
			end
			if obj.CFrame ~= sq.CF then frameOf(sq) end
			trainStep(sq, now, capPlayer)
			-- the monsters near the squad's ground, every ScanSeconds
			if now >= sq.NextScan then
				sq.NextScan = now + F.ScanSeconds
				sq.ZoneR = sq.Stats.Engage + F.LeashExtra + 6
				local r = sq.ZoneR + 10
				table.clear(sq.Near)
				for _, st in pairs(enemies) do
					if not st.Data.Flying then
						local d = st.Ground - sq.Rally
						if d.X * d.X + d.Z * d.Z <= r * r then table.insert(sq.Near, st) end
					end
				end
			end
			for i = #sq.Soldiers, 1, -1 do
				local s = sq.Soldiers[i]
				if s.Dead then
					if os.clock() - (s.DeadAt or 0) > Barracks.DeathLinger then table.remove(sq.Soldiers, i) end
				else
					table.insert(all, s)
				end
			end
		end
		for _, s in ipairs(all) do
			local before = s.Pos
			thinkSoldier(s, dt, now)
			if s.State ~= "March" then pushFromMonsters(s) end
			s.MovedFrom = before
		end
		if #all > 1 then separate(all, dt) end
		for _, s in ipairs(all) do
			local sq = s.Squad
			-- placed things: pushed out; a soldier pushed back for over 1.5 s walks through for 2 s
			if pushOut(s, solids, now) then
				s.Stuck += dt
				if s.Stuck > 1.5 then
					s.GhostUntil = now + 2
					s.Stuck = 0
				end
			else
				s.Stuck = math.max(0, s.Stuck - dt)
			end
			local p = s.Pos
			local y = groundAt(sq, p.X, p.Z)
			s.Pos = Vector3.new(p.X, y, p.Z)
			if s.Pos ~= s.LastSent or s.Facing ~= s.LastFacing then
				s.LastSent, s.LastFacing = s.Pos, s.Facing
				local rp = s.Pos + Vector3.new(0, s.RootH, 0)
				table.insert(roots, s.Root)
				table.insert(cframes, CFrame.lookAt(rp, rp + s.Facing))
			end
			if s.RegenDirty then
				s.RegenDirty = nil
				if s.Model then s.Model:SetAttribute("Health", s.Health) end
			end
		end
		if #roots > 0 then workspace:BulkMoveTo(roots, cframes, Enum.BulkMoveMode.FireCFrameChanged) end
		-- the log: kills and damage per barracks every 10 s while it fights
		for _, sq in pairs(squads) do
			if now >= sq.LogAt then
				sq.LogAt = now + 10
				if sq.LogKills > 0 or sq.LogDamage > 0 then
					log("%s's %s: %d kills, %s damage in the last 10 s (total %d kills, %s damage; %d trained, %d lost)", ownerName(sq),
						sq.Item.Name, sq.LogKills, short(sq.LogDamage), sq.Kills, short(sq.Damage), sq.Trained, sq.Lost)
					sq.LogKills, sq.LogDamage = 0, 0
				end
			end
		end
	end
	-- cost of this step, published once a second
	stepAcc += os.clock() - t0
	stepFrames += 1
	stepWindow += dt
	if stepWindow >= 1 then
		workspace:SetAttribute("SoldierStepMs", math.floor(stepAcc / math.max(1, stepFrames) * 1e5 + 0.5) / 100)
		workspace:SetAttribute("SoldiersAlive", aliveCount)
		stepAcc, stepFrames, stepWindow = 0, 0, 0
	end
end

------------------------------------------------------------------ API
-- every squad (debug, tests): [obj] = squad
function BarracksService:GetSquads() return squads end
function BarracksService:AliveCount() return aliveCount end

-- removes every soldier (barracks stay; their squads train again)
function BarracksService:ClearSoldiers()
	for _, sq in pairs(squads) do
		for _, s in ipairs(sq.Soldiers) do
			if not s.Dead then aliveCount -= 1 s.Dead = true end
			if s.Model then s.Model:Destroy() end
		end
		table.clear(sq.Soldiers)
		sq.TrainEnd = nil
		sq.Muster = sq.Stats.Count
		setAttrs(sq)
	end
end

function BarracksService:Init()
	folder = workspace:FindFirstChild("Soldiers") or Instance.new("Folder")
	folder.Name = "Soldiers"
	folder:ClearAllChildren()
	folder.Parent = workspace
	-- after PlacementService (structures first) and before CombatService (players last): Main's ORDER
	EnemyService:AddTargetProvider(provider)
	PlacementService:OnAdded(onAdded)
	PlacementService:OnRemoved(onRemoved)
	for _, obj in pairs(PlacementService:GetAll()) do onAdded(obj) end
	Players.PlayerRemoving:Connect(function(p)
		-- (PlacementService removes a leaving player's things; this is a safety net)
		for obj, sq in pairs(squads) do
			if sq.Owner == p then
				squads[obj] = nil
				disposeSquad(sq)
			end
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return BarracksService
