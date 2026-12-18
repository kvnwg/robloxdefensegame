-- Powers.Support: monsters that help the others or shield themselves (Services.MonsterPowers runs them; numbers in
-- Data.MonsterPowers and Data.Elites).
-- Heal: pulses heal the hurt monsters round it (not itself). Ward: pulses shield the monsters round it (and itself,
-- unless a boss); a shield takes damage before health and doesn't stack, a pulse only refills it. Shielded: a front
-- shield blocks part of a single shot from the front. Summon: bosses call minions round them.
-- Elites: Armored (its own shield, refilled a while after it breaks), Regenerating (heals itself once it hasn't been
-- hit for a while).
-- Shields show as the model attribute Ward (share left, 0..1): written at most 10 times a second, rounded to 0.05; 0
-- when it breaks, then nil (contract).

local Support = {}
Support.Powers = {}
local K

local WARD_HZ, WARD_STEP = 10, 0.05 -- the Ward attribute (contract)

function Support.Setup(kit)
	K = kit
end

---------------------------------------------------------------- shields
local dirty = {} -- monsters whose Ward attribute waits for its next write

local function showWard(s, force)
	local max = s.WardMax or 0
	local hp = s.WardHp or 0
	local v = 0
	if max > 0 and hp > 0 then
		v = math.max(WARD_STEP, math.floor(hp / max / WARD_STEP + 0.5) * WARD_STEP) -- 0 only when broken
	end
	if v == s.WardShown then
		dirty[s] = nil
		return
	end
	local now = os.clock()
	if force or now - (s.WardAttrAt or -1) >= 1 / WARD_HZ then
		s.WardShown, s.WardAttrAt = v, now
		dirty[s] = nil
		K.SetAttr(s, "Ward", v)
	else
		dirty[s] = true
	end
end

local function breakWard(s)
	s.WardHp = 0
	s.WardBrokeAt = os.clock()
	showWard(s, true) -- 0: clients shatter it
	local after = K.Data.Ward.ClearAfter or 0
	K.After(after, function()
		if K.Enemy:IsAlive(s) and (s.WardHp or 0) <= 0 and s.WardShown == 0 then
			s.WardShown = nil
			K.SetAttr(s, "Ward", nil)
		end
	end)
end

-- gives s a shield of `size` health: a pulse refills it to the bigger of its size and the one it has (no stacking)
function Support.Shield(s, size: number)
	if not (size > 0) then return end
	s.WardMax = math.max(s.WardMax or 0, size)
	s.WardHp = s.WardMax
	s.Absorb = true
	showWard(s, true)
end

-- EnemyService:Damage asks first (state.Absorb): a front shield blocks Block of a single shot from the front (flag
-- 32), then a Ward / Armored shield takes the rest first (flag 64). Returns health damage, the number shown, flags.
function Support.Absorb(s, amount: number, source)
	local shown, flags = amount, 0
	local fs = s.Pw and s.Pw.Shielded
	if fs and source and source.Single and typeof(source.From) == "Vector3" and s.Facing then
		local d = Vector3.new(source.From.X - s.Ground.X, 0, source.From.Z - s.Ground.Z)
		if d.Magnitude > 0.1 and d.Unit:Dot(s.Facing) >= (fs.CosArc or 1) then
			amount *= 1 - (fs.Cfg.Block or 0)
			shown = amount
			flags = 32
			K.Count("Shielded")
		end
	end
	local hp = s.WardHp
	if hp and hp > 0 and amount > 0 then
		local took = math.min(hp, amount)
		s.WardHp = hp - took
		amount -= took
		flags += 64
		if s.WardHp <= 0 then
			breakWard(s)
		else
			showWard(s)
		end
	end
	return amount, shown, flags
end

-- every frame: the Ward attributes that waited for their turn
function Support.Frame(now)
	for s in pairs(dirty) do
		if not K.Enemy:IsAlive(s) then
			dirty[s] = nil
		elseif now - (s.WardAttrAt or -1) >= 1 / WARD_HZ then
			showWard(s)
		end
	end
end

---------------------------------------------------------------- Heal
Support.Powers.Heal = {
	Think = function(s, st, now)
		local c = st.Cfg
		if now < (st.Next or 0) then return end
		local list = K.Near(s.Ground, c.Radius)
		local pts, healed = {}, 0
		for _, t in ipairs(list) do
			if t ~= s and t.Health < t.MaxHealth then
				K.Enemy:Heal(t, t.MaxHealth * (t.Data.IsBoss and (c.BossTargetFrac or c.Frac) or c.Frac))
				healed += 1
				if #pts < c.ShowTargets then pts[#pts + 1] = t.Position end
				if healed >= c.MaxTargets then break end
			end
		end
		if healed == 0 then return end -- nobody hurt: it waits (and looks again next think)
		st.Next = now + c.Every
		K.Fx({ K = "Heal", P = s.Position, R = c.Radius, T = pts })
		K.Count("Heal")
	end,
}

---------------------------------------------------------------- Ward
Support.Powers.Ward = {
	Think = function(s, st, now)
		local c = st.Cfg
		if now < (st.Next or 0) then return end
		local list = K.Near(s.Ground, c.Radius)
		local g = s.Ground
		table.sort(list, function(a, b)
			return (a.Ground - g).Magnitude < (b.Ground - g).Magnitude
		end)
		local given, needs = 0, false
		local picked = {}
		for _, t in ipairs(list) do
			if t ~= s or c.Self then
				local size = t.MaxHealth * (t.Data.IsBoss and (c.BossTargetFrac or c.Frac) or c.Frac)
				if (t.WardHp or 0) < math.max(t.WardMax or 0, size) - 1e-6 then needs = true end
				picked[#picked + 1] = { T = t, Size = size }
				given += 1
				if given >= c.MaxTargets then break end
			end
		end
		if c.Self and given < c.MaxTargets and not table.find(list, s) then
			local size = s.MaxHealth * c.Frac -- itself, when the grid hasn't caught up with it yet (just spawned)
			if (s.WardHp or 0) < math.max(s.WardMax or 0, size) - 1e-6 then needs = true end
			picked[#picked + 1] = { T = s, Size = size }
		end
		if not needs then return end -- every shield round it is full: it waits
		for _, x in ipairs(picked) do Support.Shield(x.T, x.Size) end
		st.Next = now + c.Every
		K.Fx({ K = "Ward", P = s.Position, R = c.Radius })
		K.Count("Ward")
	end,
}

---------------------------------------------------------------- Shielded
Support.Powers.Shielded = {
	Spawn = function(s, st)
		st.CosArc = math.cos(math.rad(st.Cfg.Arc))
		s.Absorb = true
	end,
}

---------------------------------------------------------------- Summon
local function minionId(ids)
	if type(ids) == "table" then return ids[K.Rng:NextInteger(1, math.max(1, #ids))] end
	return ids
end

Support.Powers.Summon = {
	Spawn = function(_s, st)
		st.Next = os.clock() + st.Cfg.Every
		st.Minions = setmetatable({}, { __mode = "k" })
	end,
	Think = function(s, st, now)
		local c = st.Cfg
		if now < st.Next then return end
		st.Next = now + c.Every
		local alive = 0
		for m in pairs(st.Minions) do
			if K.Enemy:IsAlive(m) then alive += 1 else st.Minions[m] = nil end
		end
		local n = math.min(c.Count, c.Max - alive - (st.Coming or 0), K.ExtraRoom())
		if n <= 0 or c.Minion == nil then return end
		local made = 0
		for i = 1, n do
			local e = K.Enemies.ById[minionId(c.Minion)]
			local stats = e and K.StatsFor(e)
			if stats then
				local a = (i / n) * 2 * math.pi + K.Rng:NextNumber(0, 0.6)
				local r = c.Radius * K.Rng:NextNumber(0.6, 1)
				stats.At = s.Ground + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				stats.CoinMult = c.CoinFrac
				stats.Extra = "Summon"
				stats.Born, stats.BornFrom = true, "Summon"
				st.Coming = (st.Coming or 0) + 1
				K.Queue(e, stats, function(m)
					st.Coming = math.max(0, (st.Coming or 1) - 1)
					if type(m) == "table" then st.Minions[m] = true end
				end)
				made += 1
			end
		end
		if made == 0 then return end
		K.Fx({ K = "Summon", P = s.Ground, R = c.Radius }, true)
		K.Count("Summon")
		K.Count("Minion", made)
	end,
}

---------------------------------------------------------------- elites
Support.Powers.Armored = {
	Spawn = function(s, st)
		Support.Shield(s, s.MaxHealth * (st.Cfg.WardFrac or 0))
	end,
	Think = function(s, st, now)
		if (s.WardHp or 0) > 0 or not s.WardBrokeAt then return end
		if now - s.WardBrokeAt >= (st.Cfg.Refill or math.huge) then
			s.WardBrokeAt = nil
			Support.Shield(s, s.MaxHealth * (st.Cfg.WardFrac or 0))
			K.Fx({ K = "Ward", P = s.Position, R = (s.Radius or 2) + 2 })
			K.Count("Armored")
		end
	end,
}

Support.Powers.Regenerating = {
	Think = function(s, st, now, dt)
		local c = st.Cfg
		if s.Health >= s.MaxHealth or now - (s.LastHitAt or -math.huge) < (c.After or 0) then
			st.On = nil
			return
		end
		if not st.On then
			st.On = true
			K.Count("Regenerating")
		end
		K.Enemy:Heal(s, s.MaxHealth * (c.Frac or 0) * math.min(dt, 1))
	end,
}

return Support
