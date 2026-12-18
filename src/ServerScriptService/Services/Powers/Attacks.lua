-- Powers.Attacks: monsters that hit from afar or hit hard (Services.MonsterPowers runs them; numbers in
-- Data.MonsterPowers and Data.Elites).
-- Explode (bombers): runs at the nearest structure within TargetRadius (a player when there is none), lights its fuse
-- in reach (attributes FuseAt, FuseSeconds), stands, and blows up: structures and players in the blast are hit, and
-- the bomber is gone without paying Coins. Killed while lit, it only pops.
-- Ranged: stands at range and shoots the nearest player (on a roof too); the shot lands after its travel time
-- (Remotes.MonsterFx "Shot"). A placed thing in the line takes the shot instead; a hill in the way makes it walk on.
-- Bosses lob a volley of shots that land round the player as small blasts.
-- Slam (bosses): with a player or a structure close, it stands and telegraphs a circle (attributes SlamAt, SlamPos,
-- SlamRadius, SlamSeconds), then everything in the circle is hit.
-- Enrage (bosses): under Below of its health it gets faster and hits harder for good (attribute Enraged, the boss bar).
-- Explosive elites blow up where they die.

local Attacks = {}
Attacks.Powers = {}
local K

local BODY = 3 -- about half a player's height: distances to a player are to the middle of the body

function Attacks.Setup(kit)
	K = kit
end

---------------------------------------------------------------- Explode
local function nearestStructure(s, radius)
	local best, bestD = nil, radius
	local g = s.Ground
	for _, b in ipairs(K.Solids()) do
		local dx, dz = b.X - g.X, b.Z - g.Z
		local reach = bestD + b.Reach
		if dx * dx + dz * dz <= reach * reach and not b.Obj.Dead then
			local d = K.BoxDist(b, g)
			if d < bestD then best, bestD = b.Obj, d end
		end
	end
	return best
end

local function clearFuse(s, st)
	st.Lit, st.Fuse = nil, nil
	K.SetAttr(s, "FuseAt", nil)
	K.SetAttr(s, "FuseSeconds", nil)
	K.EndDrive(s, "Explode")
end

local function blow(s, st, token)
	if st.Fuse ~= token or not K.Enemy:IsAlive(s) then return end
	local c = st.Cfg
	st.Blown = true
	K.Blast(s.Ground, c.Radius, s, c.StructureMult, c.PlayerMult)
	K.Fx({ K = "Explode", P = s.Ground, R = c.Radius }, true)
	K.Count("Explode")
	K.Enemy:Despawn(s) -- its own blast pays nothing
end

local function light(s, st)
	local token = {}
	st.Lit, st.Fuse = true, token
	K.SetDrive(s, "Explode", K.Stand)
	K.SetAttr(s, "FuseAt", K.ServerNow())
	K.SetAttr(s, "FuseSeconds", st.Cfg.Fuse)
	K.After(st.Cfg.Fuse, function() blow(s, st, token) end)
end

-- runs straight at its structure (no pathfinding: what is in the way gets pushed against) and lights in reach
local function approach(s, now, dt)
	local st = s.Pw.Explode
	local obj = st.Goal
	local tp = K.Enemy:StructureProvider()
	if not (obj and tp) or obj.Dead then
		st.Goal = nil
		K.EndDrive(s, "Explode")
		return false
	end
	local g = s.Ground
	if tp.Distance(obj, g) <= (s.Radius or 2) + st.Cfg.Reach then
		light(s, st)
		return true
	end
	local cp = tp.ClosestPoint(obj, g)
	local d = K.Flat(cp - g)
	if d.Magnitude > 0.05 then
		local speed = s.Speed * (now < (s.SlowUntil or 0) and (s.SlowFactor or 1) or 1)
		local ng = g + d.Unit * math.min(speed * dt, d.Magnitude)
		s.Ground = Vector3.new(ng.X, K.Enemy:GroundY(ng.X, ng.Z), ng.Z)
		s.Facing = d.Unit
	end
	return true
end

Attacks.Powers.Explode = {
	Think = function(s, st)
		if st.Lit or (s.Drive and s.DriveBy ~= "Explode") then return end
		local c = st.Cfg
		local obj = nearestStructure(s, c.TargetRadius)
		if obj then
			if st.Goal ~= obj or not s.Drive then
				st.Goal = obj
				K.SetDrive(s, "Explode", approach)
			end
			return
		end
		if s.DriveBy == "Explode" then -- its structure is gone
			st.Goal = nil
			K.EndDrive(s, "Explode")
		end
		-- no structure: the player it attacks or hunts
		local kind, _, root = K.Target(s)
		if kind == "Player" and root then
			local d = K.Flat(root.Position - s.Ground).Magnitude
			if d <= (s.Radius or 2) + c.Reach + BODY * 0.5 and math.abs(root.Position.Y - s.Ground.Y) < K.Reach then light(s, st) end
		end
	end,
	Removed = function(s, st, killed)
		if killed and st.Lit and not st.Blown then
			K.Fx({ K = "Pop", P = s.Position })
			K.Count("Pop")
		end
	end,
	Interrupt = function(s, st)
		if st.Lit then clearFuse(s, st) end
		st.Goal = nil
	end,
}

---------------------------------------------------------------- Ranged
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- the placed thing a part belongs to (PlacementService: models carry PlacedId)
local function placedOf(inst)
	local m = inst and inst:FindFirstAncestorWhichIsA("Model")
	while m do
		local id = m:GetAttribute("PlacedId")
		if id then return K.Placement():GetAll()[id] end
		m = m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
	end
	return nil
end

local function stopStanding(s, st)
	st.Root = nil
	K.EndDrive(s, "Ranged")
end

-- a shot lands: a structure in the line takes it, else the players near where it lands (a boss's shot is a blast)
local function land(s, c, at: Vector3, obj)
	local mult = c.ShotMult
	if obj then
		K.HitStructure(obj, s.StructureDamage * mult, s, at)
		return
	end
	-- the players whose body it reaches (on a roof too), taking an attack slot as a swing does (bosses always hit);
	-- a boss's lobbed shot is a small blast that also hits the structures round where it lands
	local r = c.Splash or c.HitRadius
	if c.Splash then
		for _, o in ipairs(K.StructuresNear(at, r)) do K.HitStructure(o, s.StructureDamage * mult, s, at) end
	end
	for _, x in ipairs(K.Combat:PlayersNear(at, r, true)) do
		if math.abs(x.Root.Position.Y - at.Y) <= r + BODY then
			K.Combat:HitPlayer(x.Player, s.Damage * mult, s, false)
		end
	end
end

local function shoot(s, st, root, now)
	local c = st.Cfg
	local from = s.Position + Vector3.new(0, (s.Height or 2) * 0.5, 0) -- about its head
	local aim = root.Position
	-- lead it: where the player will be when the shot lands
	local v = root.AssemblyLinearVelocity
	aim += Vector3.new(v.X, 0, v.Z) * ((aim - from).Magnitude / c.ProjectileSpeed)
	local placed = workspace:FindFirstChild("Placed")
	rayParams.FilterDescendantsInstances = placed and { workspace.Terrain, placed } or { workspace.Terrain }
	local hit = workspace:Raycast(from, aim - from, rayParams)
	local obj = hit and placedOf(hit.Instance)
	if hit and not obj then
		-- a hill in the way: it walks on and looks again later
		stopStanding(s, st)
		st.Wait = now + c.Recheck
		return
	end
	K.SetAttr(s, "HitAt", K.ServerNow()) -- its attack clip
	local volley = (not obj and c.Volley) or 1
	for _ = 1, volley do
		local to = obj and hit.Position or aim
		if volley > 1 then -- lobbed round the player, at the player's height
			local a, r = K.Rng:NextNumber(0, 2 * math.pi), K.Rng:NextNumber(0, c.Spread or 0)
			to += Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
		local travel = (to - from).Magnitude / c.ProjectileSpeed
		K.Fx({ K = "Shot", F = from, T = to, J = c.Projectile, D = travel, S = c.Splash })
		K.After(travel, function() land(s, c, to, obj) end)
	end
	K.Count("Ranged")
end

local function shootDrive(s, now)
	local st = s.Pw.Ranged
	local root = st.Root
	if not K.RootAlive(root) then
		stopStanding(s, st)
		return false
	end
	local d = K.Flat(root.Position - s.Ground)
	if d.Magnitude > 0.05 then s.Facing = d.Unit end
	if now >= (s.NextAttack or 0) then
		s.NextAttack = now + 1 / math.max(0.05, s.AttackRate or 1)
		shoot(s, st, root, now)
	end
	return true
end

Attacks.Powers.Ranged = {
	Think = function(s, st, now)
		local c = st.Cfg
		if st.Root then
			-- standing: it keeps shooting while the player stays within Range x LeaveMult
			if not K.RootAlive(st.Root)
				or K.Flat(st.Root.Position - s.Ground).Magnitude > c.Range * c.LeaveMult then
				stopStanding(s, st)
			end
			return
		end
		if s.Drive or now < (st.Wait or 0) then return end
		local root = K.Enemy:NearestPlayer(s.Ground, c.Range)
		if root then
			st.Root = root
			K.SetDrive(s, "Ranged", shootDrive)
		end
	end,
	Interrupt = function(s, st)
		stopStanding(s, st)
	end,
}

---------------------------------------------------------------- Slam
local SLAM_ATTRS = { "SlamAt", "SlamPos", "SlamRadius", "SlamSeconds" }

local function endSlam(s, st)
	st.Token, st.Pos = nil, nil
	for _, a in ipairs(SLAM_ATTRS) do K.SetAttr(s, a, nil) end
	K.EndDrive(s, "Slam")
end

Attacks.Powers.Slam = {
	Think = function(s, st, now)
		local c = st.Cfg
		if st.Token or s.Drive or now < (st.Next or 0) then return end
		if not (K.Enemy:NearestPlayer(s.Ground, c.Trigger) or #K.StructuresNear(s.Ground, c.Trigger) > 0) then return end
		local r = c.RadiusPerSize * (s.Data.Size or 1)
		local token = {}
		st.Token, st.Pos = token, s.Ground
		K.SetDrive(s, "Slam", K.Stand) -- it stands while it winds up
		K.SetAttr(s, "SlamAt", K.ServerNow())
		K.SetAttr(s, "SlamPos", s.Ground)
		K.SetAttr(s, "SlamRadius", r)
		K.SetAttr(s, "SlamSeconds", c.Telegraph)
		K.After(c.Telegraph, function()
			if st.Token ~= token then return end
			local at = st.Pos
			endSlam(s, st)
			st.Next = os.clock() + c.Every
			if not K.Enemy:IsAlive(s) then return end
			K.Blast(at, r, s, c.StructureMult, c.PlayerMult)
			K.Fx({ K = "Slam", P = at, R = r }, true)
			K.Count("Slam")
		end)
	end,
	Interrupt = function(s, st)
		if st.Token then
			endSlam(s, st)
			st.Next = os.clock() + st.Cfg.Every
		end
	end,
}

---------------------------------------------------------------- Enrage
Attacks.Powers.Enrage = {
	Think = function(s, st)
		local c = st.Cfg
		if st.On or s.Health >= s.MaxHealth * c.Below then return end
		st.On = true
		s.Speed *= c.SpeedMult or 1
		s.AttackRate *= c.AttackMult or 1
		s.Damage *= c.HitMult or 1
		s.StructureDamage *= c.HitMult or 1
		s.Enraged = true
		K.SetAttr(s, "Enraged", true)
		K.Enemy:RefreshBossHud()
		K.Count("Enrage")
	end,
}

---------------------------------------------------------------- Explosive elites
Attacks.Powers.Explosive = {
	Removed = function(s, st, killed)
		if not killed or s.KillAll then return end
		local c = st.Cfg
		K.Blast(s.Ground, c.Radius, s, c.StructureMult, c.PlayerMult)
		K.Fx({ K = "Explode", P = s.Ground, R = c.Radius, E = c.Id }, true) -- E: the elite kind (clients tint it)
		K.Count("Explosive")
	end,
}

return Attacks
