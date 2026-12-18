-- Powers.Body: what a monster's body does by itself (Services.MonsterPowers runs them; numbers in Data.MonsterPowers).
-- Tank: unstoppable (no hit stop, attribute NoStop), launch pads can't throw it and bells can't lure it
-- (EnemyService:Fling / Lure ask state.NoFling / NoLure), and it hits structures StructureMult as hard.
-- Split: killed, it splits into Count copies where it fell: its Minion (an Enemies id, or a list: one is picked per
-- copy) or, with none, itself at SizeMult (a smaller copy that never splits again; a boss's is a regular monster).
-- Each copy's max health is HealthFrac of the parent's max health; its other numbers are its own entry's at this wave.
-- Copies pay CoinFrac of their Coins, hunt at once (D7), and the wave waits for them but doesn't count them in its total.

local Body = {}
Body.Powers = {}
local K

function Body.Setup(kit)
	K = kit
end

Body.Powers.Tank = {
	Spawn = function(s, st)
		local c = st.Cfg
		if c.NoStop then K.NoStop(s, "Tank", true) end
		s.NoFling = c.NoFling or nil
		s.NoLure = c.NoLure or nil
		s.StructureDamage *= c.StructureMult or 1
	end,
}

local function pick(ids)
	if type(ids) == "table" then return ids[K.Rng:NextInteger(1, math.max(1, #ids))] end
	return ids
end

Body.Powers.Split = {
	Removed = function(s, st, killed)
		if not killed or s.NoSplit or s.KillAll then return end
		local c = st.Cfg
		local n = math.min(c.Count, K.ExtraRoom())
		if n <= 0 then return end
		local made = 0
		for i = 1, n do
			local id = pick(c.Minion)
			local e, itself
			if id == nil or id == s.Data.Id then
				e, itself = K.Bigger(s.Data, c.SizeMult, true), true -- a boss's copies are regular monsters
			else
				e = K.Enemies.ById[id]
			end
			local stats = e and K.StatsFor(e)
			if stats then
				stats.Health = math.max(1, math.floor(s.MaxHealth * c.HealthFrac))
				local a = (i / n) * 2 * math.pi + K.Rng:NextNumber(0, 1)
				local r = c.Spread * K.Rng:NextNumber(0.5, 1)
				stats.At = s.Ground + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				stats.CoinMult = c.CoinFrac
				stats.Extra = "Split"
				stats.Born, stats.BornFrom = true, "Split"
				stats.NoSplit = itself or nil
				K.Queue(e, stats)
				made += 1
			end
		end
		if made == 0 then return end
		K.Fx({ K = "Split", P = s.Position, Z = s.Data.Size or 1 })
		K.Count("Split")
		K.Count("Minion", made)
	end,
}

return Body
