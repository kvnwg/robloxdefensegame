-- Powers.Movement: monsters that get to you another way (Services.MonsterPowers runs them; numbers in
-- Data.MonsterPowers).
-- Charge: stops and paws (attributes ChargeAt, ChargeWindup, ChargeDash, ChargeDir), then dashes in a straight line;
-- the first player or structure it runs into takes HitMult of its hit and it stands dazed. A boss ploughs on through
-- regular structures (hitting each once) and stops only at a room.
-- Leap: jumps over the structure that blocks its way to the player it hunts, or at a player in range, in an arc
-- (EnemyService's knock arc; attributes LeapAt, LeapSeconds); it never lands inside a footprint. A boss lands with a
-- small slam (LandRadius, Slam numbers).
-- Burrow: dives when its target is From studs away or more and travels under the ground (EnemyService:SetBurrowed:
-- nothing can target or hurt it), coming up Until studs from its target or after MaxSeconds. Bosses dive when their
-- health first falls under each of AtHealth and erupt with a slam (EruptRadius).
-- After any of these the monster hunts the nearest player from where it is (D7).

local Movement = {}
Movement.Powers = {}
local K

function Movement.Setup(kit)
	K = kit
end

local function ground(p: Vector3): Vector3
	return Vector3.new(p.X, K.Enemy:GroundY(p.X, p.Z), p.Z)
end

-- no footprint (grown by r) covers p
local function clearSpot(p: Vector3, r: number): boolean
	for _, b in ipairs(K.Solids()) do
		if K.BoxDist(b, p) < r then return false end
	end
	return true
end

---------------------------------------------------------------- Charge
local CHARGE_ATTRS = { "ChargeAt", "ChargeWindup", "ChargeDash", "ChargeDir" }

-- where it charges: a player in range on its level, else a structure it is after or one in front of it
local function chargeAt(s, c)
	local root = K.Enemy:NearestPlayer(s.Ground, c.MaxRange)
	if root then
		local d = K.Flat(root.Position - s.Ground)
		if d.Magnitude >= c.MinRange and math.abs(root.Position.Y - s.Ground.Y) < K.Reach then return d end
	end
	local kind, _, point = K.Target(s)
	if kind == "Structure" then
		local d = K.Flat(point - s.Ground)
		if d.Magnitude >= c.MinRange and d.Magnitude <= c.MaxRange then return d end
	end
	local facing = s.Facing
	if not facing then return nil end
	local cosCone = math.cos(math.rad(c.Cone))
	local best, bestD = nil, c.MaxRange
	for _, b in ipairs(K.Solids()) do
		local dist = K.BoxDist(b, s.Ground)
		if dist >= c.MinRange and dist <= bestD then
			local d = K.Flat(Vector3.new(b.X, 0, b.Z) - s.Ground)
			if d.Magnitude > 0.1 and d.Unit:Dot(facing) >= cosCone then best, bestD = d, dist end
		end
	end
	return best
end

local function endCharge(s, st, now, hit)
	st.Phase = nil
	K.NoStop(s, "Charge", false)
	s.RoomsOnly = nil
	for _, a in ipairs(CHARGE_ATTRS) do K.SetAttr(s, a, nil) end
	K.EndDrive(s, "Charge")
	st.Next = now + st.Cfg.Cooldown
	if hit then s.HoldUntil = math.max(s.HoldUntil or 0, now + (st.Cfg.Daze or 0)) end
	K.Hunt(s)
end

local function impact(s, st, now, at)
	K.Fx({ K = "Impact", P = at, Z = s.Data.Size or 1 })
	K.Count("ChargeHit")
	endCharge(s, st, now, true)
end

local function chargeDrive(s, now, dt)
	local st = s.Pw.Charge
	local c = st.Cfg
	s.Facing = st.Dir
	if st.Phase == "Windup" then
		if now < st.T0 + c.Windup then return true end
		st.Phase, st.DashT0 = "Dash", now
		K.NoStop(s, "Charge", true)
		if c.Plough then s.RoomsOnly = true end -- EnemyService pushOut lets it through everything but rooms
	end
	if now >= st.DashT0 + c.Dash then
		endCharge(s, st, now, false)
		return true
	end
	local speed = s.Speed * c.SpeedMult * (now < (s.SlowUntil or 0) and (s.SlowFactor or 1) or 1)
	local g = ground(s.Ground + st.Dir * speed * dt)
	s.Ground = g
	-- the first player it runs into
	local hitPlayer = K.Combat:PlayersNear(g, (s.Radius or 2) + c.HitReach)[1]
	if hitPlayer then
		K.Combat:HitPlayer(hitPlayer.Player, s.Damage * c.HitMult, s, true)
		impact(s, st, now, g)
		return true
	end
	-- the first structure: a boss ploughs through regular ones (each hit once) and stops at a room
	for _, b in ipairs(K.Solids()) do
		local o = b.Obj
		if not (st.Hit and st.Hit[o]) and not o.Dead and K.BoxDist(b, g) <= (s.Radius or 2) then
			K.HitStructure(o, s.StructureDamage * c.HitMult, s, g)
			if c.Plough and not b.Room and not b.Castle then
				st.Hit = st.Hit or {}
				st.Hit[o] = true
				K.Fx({ K = "Impact", P = g, Z = s.Data.Size or 1 })
				K.Count("ChargeHit")
			else
				impact(s, st, now, g)
				return true
			end
		end
	end
	return true
end

Movement.Powers.Charge = {
	Think = function(s, st, now)
		if st.Phase or s.Drive or now < (st.Next or 0) or s.Data.Flying then return end
		local d = chargeAt(s, st.Cfg)
		if not d then return end
		st.Dir, st.Phase, st.T0, st.Hit = d.Unit, "Windup", now, nil
		s.Facing = st.Dir
		K.SetAttr(s, "ChargeAt", K.ServerNow())
		K.SetAttr(s, "ChargeWindup", st.Cfg.Windup)
		K.SetAttr(s, "ChargeDash", st.Cfg.Dash)
		K.SetAttr(s, "ChargeDir", st.Dir)
		K.SetDrive(s, "Charge", chargeDrive)
		K.Count("Charge")
	end,
	Interrupt = function(s, st)
		if st.Phase then endCharge(s, st, os.clock(), false) end
	end,
}

---------------------------------------------------------------- Leap
-- how far along dir (from o) the ray leaves footprint b, or nil when it doesn't cross it
local function exitAlong(b, o: Vector3, dir: Vector3): number?
	if b.Round then
		local cx, cz = o.X - b.X, o.Z - b.Z
		local bq = cx * dir.X + cz * dir.Z
		local cq = cx * cx + cz * cz - b.Reach * b.Reach
		local disc = bq * bq - cq
		if disc < 0 then return nil end
		local t = -bq + math.sqrt(disc)
		return t > 0 and t or nil
	end
	local lo = b.CF:PointToObjectSpace(Vector3.new(o.X, b.CF.Y, o.Z))
	local ld = b.CF:VectorToObjectSpace(dir)
	local tIn, tOut = -math.huge, math.huge
	for _, ax in ipairs({ { lo.X, ld.X, b.HX }, { lo.Z, ld.Z, b.HZ } }) do
		local p, v, h = ax[1], ax[2], ax[3]
		if math.abs(v) < 1e-6 then
			if math.abs(p) > h then return nil end
		else
			local t1, t2 = (-h - p) / v, (h - p) / v
			tIn = math.max(tIn, math.min(t1, t2))
			tOut = math.min(tOut, math.max(t1, t2))
		end
	end
	if tIn > tOut or tOut <= 0 then return nil end
	return tOut
end

-- over the structure it is up against, towards the player it hunts
local function overBlocker(s, c)
	local kind, obj = K.Target(s)
	if kind ~= "Structure" then return nil end
	local tp = K.Enemy:StructureProvider()
	if not tp or tp.Distance(obj, s.Ground) > (s.Radius or 2) + K.AttackRange then return nil end -- only what it touches
	local root = s.HuntRoot or K.Enemy:NearestPlayer(s.Ground)
	if not root then return nil end
	local to = K.Flat(root.Position - s.Ground)
	if to.Magnitude < 1 then return nil end
	local dir = to.Unit
	local far = 0
	for _, b in ipairs(K.Solids()) do
		if b.Obj == obj then
			local e = exitAlong(b, s.Ground, dir)
			if e and e > far then far = e end
		end
	end
	if far <= 0 then return nil end
	local dist = far + (s.Radius or 2) + c.Past
	if dist > c.MaxRange then return nil end
	local p = ground(s.Ground + dir * dist)
	return clearSpot(p, s.Radius or 2) and p or nil
end

-- next to a player in range on its level
local function atPlayer(s, c)
	local root = K.Enemy:NearestPlayer(s.Ground, c.MaxRange)
	if not root then return nil end
	local d = K.Flat(root.Position - s.Ground)
	if d.Magnitude < c.MinRange or math.abs(root.Position.Y - s.Ground.Y) >= K.Reach then return nil end
	local p = ground(root.Position - d.Unit * ((s.Radius or 2) + 1))
	return clearSpot(p, s.Radius or 2) and p or nil
end

local function onLand(s)
	local st = s.Pw and s.Pw.Leap
	K.NoStop(s, "Leap", false)
	K.SetAttr(s, "LeapAt", nil)
	K.SetAttr(s, "LeapSeconds", nil)
	local land = { K = "Land", P = s.Ground, Z = s.Data.Size or 1 }
	local c = st and st.Cfg
	if c and c.LandRadius then
		local sl = K.Data.Slam or {}
		K.Blast(s.Ground, c.LandRadius, s, sl.StructureMult, sl.PlayerMult)
		K.Fx({ land, { K = "Slam", P = land.P, R = c.LandRadius } }, true) -- one batch, one spot: the Slam draws ring and shake
	else
		K.Fx(land)
	end
	K.Hunt(s)
end

Movement.Powers.Leap = {
	Think = function(s, st, now)
		if s.Drive or s.Knock or now < (st.Next or 0) or s.Data.Flying then return end
		local c = st.Cfg
		local to = overBlocker(s, c) or atPlayer(s, c)
		if not to then return end
		local dur = c.Seconds
		local d = K.Flat(to - s.Ground)
		if d.Magnitude > 0.1 then s.Facing = d.Unit end
		s.Knock = { From = s.Ground, To = to, T0 = now, Dur = dur, Arc = c.Height, OnLand = onLand }
		s.HoldUntil = math.max(s.HoldUntil or 0, now + dur)
		K.NoStop(s, "Leap", true)
		K.SetAttr(s, "LeapAt", K.ServerNow())
		K.SetAttr(s, "LeapSeconds", dur)
		st.Next = now + c.Cooldown
		K.Count("Leap")
	end,
}

---------------------------------------------------------------- Burrow
local function surface(s, st)
	st.Under = nil
	K.Enemy:SetBurrowed(s, false)
	K.NoStop(s, "Burrow", false)
	K.EndDrive(s, "Burrow")
	local up = { K = "Surface", P = s.Ground, Z = s.Data.Size or 1 }
	local c = st.Cfg
	if c.EruptRadius then
		local sl = K.Data.Slam or {}
		K.Blast(s.Ground, c.EruptRadius, s, sl.StructureMult, sl.PlayerMult)
		K.Fx({ up, { K = "Slam", P = up.P, R = c.EruptRadius } }, true) -- one batch, one spot: the Slam draws ring and shake
	else
		K.Fx(up, true)
	end
	K.Hunt(s)
end

local function burrowDrive(s, now, dt)
	local st = s.Pw.Burrow
	local c = st.Cfg
	local root = s.HuntRoot
	if not K.RootAlive(root) then
		root = K.Enemy:NearestPlayer(s.Ground)
		s.HuntRoot = root
	end
	if now - st.T0 >= c.MaxSeconds then
		surface(s, st)
		return true
	end
	if root then
		local d = K.Flat(root.Position - s.Ground)
		if d.Magnitude <= c.Until then
			surface(s, st)
			return true
		end
		local move = math.min(s.Speed * (c.SpeedMult or 1) * dt, d.Magnitude)
		s.Ground = ground(s.Ground + d.Unit * move)
		s.Facing = d.Unit
	end
	return true
end

local function dive(s, st, now)
	st.Under, st.T0, st.Dived = true, now, true
	local tall = s.Model and s.Model:GetExtentsSize().Y or 0
	K.Enemy:SetBurrowed(s, true, (s.Height or 0) + tall + 1) -- the whole model under the ground
	K.NoStop(s, "Burrow", true)
	K.SetDrive(s, "Burrow", burrowDrive)
	K.Fx({ K = "Dive", P = s.Ground, Z = s.Data.Size or 1 })
	K.Count("Burrow")
end

Movement.Powers.Burrow = {
	Think = function(s, st, now)
		if st.Under or s.Drive or s.Knock or s.Data.Flying then return end
		local c = st.Cfg
		if c.AtHealth then
			-- bosses: when their health first falls under each mark (several at once: one dive)
			local frac = s.Health / s.MaxHealth
			st.Used = st.Used or {}
			local go = false
			for i, h in ipairs(c.AtHealth) do
				if not st.Used[i] and frac < h then
					st.Used[i] = true
					go = true
				end
			end
			if go then dive(s, st, now) end
			return
		end
		if c.Once and st.Dived then return end
		local root = s.HuntRoot or K.Enemy:NearestPlayer(s.Ground)
		if root and K.Flat(root.Position - s.Ground).Magnitude >= c.From then dive(s, st, now) end
	end,
}

return Movement
