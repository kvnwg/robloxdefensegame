--!nocheck
-- combo_tests.luau: what the turrets do together (Services.Combos, Data.Combos; docs/design-review/castle/COMBOS.md): every coat, what sets
-- it off, the combo purse and its hard top, and that nothing of it runs while GameConfig.Combos is false.
--   lune run tools/turrets/combo_tests.luau [quick]      from the repo root (quick: without the fights of all 54)
local process = require("@lune/process")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local quick = process.args[1] == "quick"
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) * math.max(1, math.abs(b)) end
local function section(name) print(name) end

-- a world with made-up turrets that do nothing by themselves: the tests hit through them. force = Data.Combos Hits
local function world(o)
	o = o or {}
	local items, made = {}, {}
	for _, id in ipairs(o.Ids or { "Tester" }) do
		table.insert(items, { Id = id, Name = id, Category = "Turret", Chance = 1000, Description = "Test", Color = H.rbx.Color3.fromRGB(1, 2, 3),
			Mounts = { "Ground", "Roof", "Wall" }, Act = { Every = 1, Range = 90, Full = 5, Lob = true, Bank = o.Bank,
				Tags = { { Key = "Test", Label = "TEST", Detail = "Test", Color = "Grey" } } } })
	end
	local W = H.World({ Wave = 25, Seed = o.Seed or 1, Turrets = items, GameConfig = { Combos = o.On ~= false }, Player = V3(0, 3, 60) })
	W.Data = W.req("ReplicatedStorage/Shared/Data/Combos")
	W.Combos = W.req("ServerScriptService/Services/Combos")
	for i, id in ipairs(o.Ids or { "Tester" }) do
		W.Data.Turrets[id] = { Goes = {}, Hits = (o.Hits or {})[i] or nil, Break = "Row", Throws = o.Throws }
		W.Module("ServerScriptService/Services/Acts", id, { Act = function() return nil end })
	end
	W.StartTurrets()
	for i, id in ipairs(o.Ids or { "Tester" }) do
		made[i] = W.Acts:Get(W.Turret1(id, { X = (i - 1) * 8, Z = 0 }))
	end
	W.T = made
	W.Hit = {} -- [monster] = seconds of DPS a combo did to it, W.Own = without
	W.Own, W.Extra = {}, 0
	W.Acts.Watch = function(t, m, real, _, opts)
		if opts and opts.Extra then
			W.Hit[m] = (W.Hit[m] or 0) + real
			W.Extra += real
		else
			W.Own[m] = (W.Own[m] or 0) + real
		end
	end
	W.Said = {}
	W.Acts.WatchShow = function(_, name) W.Said[name] = (W.Said[name] or 0) + 1 end
	return W, made[1], made[2]
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		W.Step(DT)
		if fn then fn() end
	end
end
local function clean(W, what)
	local p = W.Problems()
	ok(#p == 0, "%s: %s", what, table.concat(p, " | "))
end
local function stand(W, x, z, o)
	local s = { Health = 1e12, Speed = 0.0001, At = V3(x, 0, z) }
	for k, v in pairs(o or {}) do s[k] = v end
	return W.Spawn(s)
end
local function full(W, t)
	t._purse = t._bank
	local c = W.Combos.Of(t)
	c.Left = c.Hold
	return c
end
-- puts a coat on by the way it comes in the game
local function wear(W, t, m, coat)
	if coat == "Burning" then t:Burn(m, 0.1, 5)
	elseif coat == "Wet" then t:Soak(m, 5)
	elseif coat == "Frosted" then t:Hurt(m, 0.01, { Kind = "Snow" })
	elseif coat == "Iced" then t:Soak(m, 5) t:Hurt(m, 0.01, { Kind = "Snow" })
	elseif coat == "Tarred" then W.Combos.Coat(t, m, "Tarred") end
end

section("the data")
do
	local W = H.World({})
	local D = W.req("ReplicatedStorage/Shared/Data/Combos")
	local n, heavy, wind, food = 0, 0, 0, 0
	local words = { Eats = true, Solid = true, Light = true, Metal = true, Sky = true }
	local breaks = { Row = true, Ring = true, Chip = true, Split = true }
	for _, item in ipairs(W.Catalog.Everything) do
		if item.Act then
			n += 1
			local T = D.Turrets[item.Id]
			ok(T ~= nil and type(T.Goes) == "table", "%s has no line in Data.Combos", item.Id)
			for _, g in ipairs(T and T.Goes or {}) do ok(words[g], "%s goes %s?", item.Id, tostring(g)) end
			local hits = T and T.Hits
			local h = type(hits) == "table" and select(2, next(hits)) or hits
			ok(h == nil or h == "Heavy" or h == "Wind", "%s hits %s?", item.Id, tostring(h))
			if h == "Heavy" then heavy += 1 ok(breaks[T.Break], "%s breaks ice, but how?", item.Id) end
			if h == "Wind" then wind += 1 end
			if T and T.Food then food += 1 end
		end
	end
	ok(n == 54, "%d turrets", n)
	for id in pairs(D.Turrets) do ok(W.Catalog.Get(id) and W.Catalog.Get(id).Act, "%s is no new turret", id) end
	ok(heavy == 26 and wind == 2 and food == 3, "%d heavy, %d wind, %d food", heavy, wind, food)
	ok(D.HitOf("LogRoller") == "Heavy" and D.HitOf("FrogKing", "Bite") == nil and D.HitOf("FrogKing", "Flop") == "Heavy" and D.HitOf("DiscoBall") == nil, "HitOf")
	ok(W.req("ReplicatedStorage/Shared/Data/GameConfig").Combos == false, "the switch is on")
end

section("one coat at a time: what each becomes")
do
	-- what it wears (rows) and what comes next (columns)
	local after = {
		[false] = { Fire = "Burning", Burn = "Burning", Snow = "Frosted", Ice = "Frosted", Water = "Wet", Soak = "Wet", Lightning = false, Wind = false, Tar = "Tarred" },
		Burning = { Fire = "Burning", Burn = "Burning", Snow = "Frosted", Ice = "Frosted", Water = "Wet", Soak = "Wet", Lightning = "Burning", Wind = "Burning", Tar = "Tarred" },
		Wet = { Fire = false, Burn = false, Snow = "Iced", Ice = "Iced", Water = "Wet", Soak = "Wet", Lightning = "Wet", Wind = "Wet", Tar = "Tarred" },
		Frosted = { Fire = "Wet", Burn = "Wet", Snow = "Frosted", Ice = "Frosted", Water = "Wet", Soak = "Wet", Lightning = "Frosted", Wind = "Frosted", Tar = "Tarred" },
		Iced = { Fire = "Wet", Burn = "Wet", Snow = "Iced", Ice = "Iced", Water = "Wet", Soak = "Wet", Lightning = "Iced", Wind = "Iced", Tar = "Tarred" },
		Tarred = { Fire = "Burning", Burn = "Burning", Snow = "Frosted", Ice = "Frosted", Water = "Wet", Soak = "Wet", Lightning = "Tarred", Wind = "Tarred", Tar = "Tarred" },
	}
	for was, row in pairs(after) do
		for what, want in pairs(row) do
			local W, t = world()
			local m = stand(W, 0, -20)
			steps(W, 0.3)
			full(W, t)
			if was then wear(W, t, m, was) end
			ok((W.Combos.CoatOf(m) or false) == was, "%s: it wears %s", tostring(was), tostring(W.Combos.CoatOf(m)))
			if what == "Burn" then t:Burn(m, 0.2, 3) elseif what == "Soak" then t:Soak(m, 4) elseif what == "Tar" then W.Combos.Coat(t, m, "Tarred")
			else t:Hurt(m, 0.2, { Kind = what }) end
			local is = W.Combos.CoatOf(m) or false
			ok(is == want, "%s, then %s: %s, not %s", tostring(was), what, tostring(is), tostring(want))
			-- what clients see
			local a = m.Model
			local coat = a:GetAttribute("Coat")
			ok((coat ~= nil) == (is == "Frosted" or is == "Iced" or is == "Tarred"), "%s, then %s: Coat = %s", tostring(was), what, tostring(coat))
			if coat then
				local kind, at = string.match(coat, "^(%a+) (%d+%.%d)$")
				ok(kind == is and near(tonumber(at) - 1e6 - W.Clock(), 6, 0.02), "Coat = %s", coat)
			end
			ok((a:GetAttribute("BurnUntil") ~= nil) == (is == "Burning"), "%s, then %s: BurnUntil", tostring(was), what)
			ok((a:GetAttribute("SoakUntil") ~= nil) == (is == "Wet"), "%s, then %s: SoakUntil", tostring(was), what)
			steps(W, 7)
			ok(W.Combos.CoatOf(m) == nil, "%s, then %s: it still wears %s", tostring(was), what, tostring(W.Combos.CoatOf(m)))
			clean(W, "coats")
		end
	end
	-- a fire that dried it doesn't light it a moment later, a new one does
	local W, t = world()
	local m = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	t:Soak(m, 5)
	ok(t:Burn(m, 0.2, 3) == false and t:Burn(m, 0.2, 3) == false and W.Combos.CoatOf(m) == nil, "it dries and burns at once")
	steps(W, 0.6)
	ok(t:Burn(m, 0.2, 3) and W.Combos.CoatOf(m) == "Burning", "dry again, it doesn't burn")
	ok(W.Said.Combo and W.Said.Combo >= 1, "no steam")
end

section("heavy on ice")
do
	local function field(iced, hits)
		local W, t = world({ Hits = { hits or "Heavy" } })
		local a = stand(W, 0, -20)
		local list = { A = a, N5 = stand(W, 5, -20), N10 = stand(W, -10, -20), N14 = stand(W, 14, -20) }
		steps(W, 0.3)
		local c = full(W, t)
		wear(W, t, a, iced and "Iced" or "Frosted")
		c.Left = c.Hold
		return W, t, list, c
	end
	local W, t, l = field(false)
	t:Hurt(l.A, 0.8)
	local got = t.Item and W.Own[l.A]
	ok(W.Combos.CoatOf(l.A) == nil, "the ice holds")
	ok(near(W.Hit[l.N5] or 0, (got - 0.01 * 0.8) * 0.5, 0.05), "shards do %.3f of %.3f", W.Hit[l.N5] or 0, got)
	ok(not W.Hit[l.N10] and not W.Hit[l.N14] and not W.Hit[l.A], "shards fly too far")
	W, t, l = field(true)
	t:Hurt(l.A, 0.8)
	ok(W.Hit[l.N5] and W.Hit[l.N10] and not W.Hit[l.N14], "frozen through: shards reach 11 studs")
	W, t, l = field(false, "Wind")
	t:Hurt(l.A, 0.8)
	ok(W.Combos.CoatOf(l.A) == "Frosted" and W.Extra == 0, "wind breaks ice")
	-- alone: into itself
	W, t = world({ Hits = { "Heavy" } })
	local m = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	wear(W, t, m, "Frosted")
	t:Hurt(m, 0.8)
	ok((W.Hit[m] or 0) > 0.2, "alone it gets nothing")
	-- it dies of the hit: the ice still bursts
	W, t = world({ Hits = { "Heavy" } })
	local a, b = stand(W, 0, -20, { Health = 1 }), stand(W, 4, -20)
	steps(W, 0.3)
	full(W, t)
	W.Combos.Coat(t, a, "Frosted")
	t:Hurt(a, 0.8)
	ok(a.Health <= 0, "it lives")
	-- (the hit hopped on or was given back, the shards come from what it was hit with)
	ok((W.Hit[b] or 0) > 0.2, "a dead one doesn't burst (%.2f)", W.Hit[b] or 0)
	-- a whole row in one go: each breaks, nobody more than the purse has
	W, t = world({ Hits = { "Heavy" } })
	local row = {}
	for i = 1, 12 do row[i] = stand(W, i * 3 - 20, -20) end
	steps(W, 0.3)
	local c = full(W, t)
	for _, x in ipairs(row) do W.Combos.Coat(t, x, "Frosted") end
	local had = c.Left
	for _, x in ipairs(row) do t:Hurt(x, 0.2) end
	local broke = 0
	for _, x in ipairs(row) do if not W.Combos.CoatOf(x) then broke += 1 end end
	ok(broke == 12, "%d of 12 break", broke)
	ok(W.Extra <= had + 12 * 0.2 * 0.6 and c.Left >= 0, "it cost %.2f of %.2f", W.Extra, had)
	-- shards break no ice
	W, t = world({ Hits = { "Heavy" } })
	a, b = stand(W, 0, -20), stand(W, 4, -20)
	steps(W, 0.3)
	full(W, t)
	W.Combos.Coat(t, a, "Frosted")
	W.Combos.Coat(t, b, "Frosted")
	t:Hurt(a, 0.5)
	ok(W.Hit[b] and W.Combos.CoatOf(b) == "Frosted", "shards break the next one")
	-- an empty purse: a plain hit, the ice stays for the next
	W, t = world({ Hits = { "Heavy" } })
	a = stand(W, 0, -20)
	steps(W, 0.3)
	W.Combos.Coat(t, a, "Frosted")
	W.Combos.Of(t).Left = 0
	t:Hurt(a, 0.05)
	ok(W.Combos.CoatOf(a) == "Frosted" and W.Extra == 0, "it breaks for nothing")
	clean(W, "ice")
end

section("fire on tar")
do
	local W, t = world()
	local a, b, far = stand(W, 0, -20), stand(W, 5, -20), stand(W, 13, -20)
	steps(W, 0.3)
	local c = full(W, t)
	W.Combos.Coat(t, a, "Tarred")
	t:Hurt(a, 0.8, { Kind = "Fire" })
	ok(W.Combos.CoatOf(a) == "Burning" and W.Combos.CoatOf(b) == "Burning" and W.Combos.CoatOf(far) == nil, "it doesn't flare up")
	steps(W, 5)
	ok((W.Hit[a] or 0) > 0.05 and near(W.Hit[a], W.Hit[b] or 0, 0.02), "the flare: %.2f and %.2f", W.Hit[a] or 0, W.Hit[b] or 0)
	local F = W.Data.SetOff.Flare
	ok(math.max(W.Hit[a], W.Hit[b]) <= 0.8 * F.Part + 1e-3 and W.Extra <= F.Spend * c.Hold + 1e-3, "the flare is worth %.2f of a hit of 0.8", W.Hit[a] + W.Hit[b])
	-- a chain of tarred ones: ten at most, each once
	W, t = world()
	local row = {}
	for i = 1, 16 do row[i] = stand(W, i * 5 - 40, -20) end
	steps(W, 0.3)
	c = full(W, t)
	for _, x in ipairs(row) do W.Combos.Coat(t, x, "Tarred") end
	t:Burn(row[1], 0.5, 3)
	local lit, tar = 0, 0
	for _, x in ipairs(row) do
		local k = W.Combos.CoatOf(x)
		if k == "Burning" then lit += 1 elseif k == "Tarred" then tar += 1 end
	end
	ok(lit == 11 and tar == 5, "%d burn, %d are still tarred", lit, tar)
	steps(W, 6)
	ok(W.Extra <= F.Spend * c.Hold + 1e-3, "the chain cost %.2f", W.Extra)
	clean(W, "tar")
end

section("wind on fire")
do
	local W, t, u = world({ Ids = { "Fire", "Fan" }, Hits = { false, "Wind" } })
	local a = stand(W, 4, -20)
	local behind, b2, b3, before = stand(W, 4, -26), stand(W, 7, -27), stand(W, 4, -30), stand(W, 4, -14)
	steps(W, 0.3)
	full(W, t) full(W, u)
	t:Burn(a, 0.5, 5)
	u:Hurt(a, 0.5)
	ok(W.Combos.CoatOf(behind) == "Burning" and W.Combos.CoatOf(b2) == "Burning" and not W.Combos.CoatOf(b3), "it blows on to the next two")
	ok(not W.Combos.CoatOf(before), "it blows back")
	ok(behind.CoatBy == "Fan" and W.Combos.Of(u).By.Gust > 0 and not W.Combos.Of(t).By.Gust and W.Combos.Of(u).With.Fire > 0, "who did it")
	-- water keeps it off
	W, t, u = world({ Ids = { "Fire", "Fan" }, Hits = { false, "Wind" } })
	a, b2 = stand(W, 4, -20), stand(W, 4, -26)
	steps(W, 0.3)
	full(W, t) full(W, u)
	t:Soak(b2, 5)
	t:Burn(a, 0.5, 5)
	u:Hurt(a, 0.5)
	ok(W.Combos.CoatOf(b2) == "Wet", "a wet one burns")
	clean(W, "wind")
end

section("lightning on wet")
do
	local W, t = world()
	local a = stand(W, 0, -20)
	steps(W, 0.3)
	local c = full(W, t)
	t:Hurt(a, 0.5, { Kind = "Lightning" })
	local dry = W.Own[a]
	t:Soak(a, 5)
	full(W, t)
	t:Hurt(a, 0.5, { Kind = "Lightning" })
	ok(near(W.Own[a] - dry, dry * 2, 0.001), "on a wet one %.2f times", (W.Own[a] - dry) / dry)
	ok(near(c.By.Bolt, dry, 0.001), "it costs %.2f", c.By.Bolt)
	c.Left = 0
	local was = W.Own[a]
	t._purse = t._bank
	t:Hurt(a, 0.5, { Kind = "Lightning" })
	ok(near(W.Own[a] - was, dry, 0.01), "without a combo purse: %.2f times", (W.Own[a] - was) / dry)
	-- under the hit limit
	full(W, t)
	was = W.Own[a]
	t:Hurt(a, 1.4 / 0.8, { Kind = "Lightning" })
	ok(W.Own[a] - was <= 1.5 + 1e-6, "past the hit limit: %.2f", W.Own[a] - was)
	-- switched off it is as it always was
	W, t = world({ On = false })
	a = stand(W, 0, -20)
	steps(W, 0.3)
	t._purse = t._bank
	t:Hurt(a, 0.5, { Kind = "Lightning" })
	dry = W.Own[a]
	t:Soak(a, 5)
	t._purse = t._bank
	t:Hurt(a, 0.5, { Kind = "Lightning" })
	ok(near(W.Own[a] - dry, dry * 2) and t._combo == nil, "off: twice, for nothing")
	clean(W, "lightning")
end

section("thrown ones take it along")
do
	for _, coat in ipairs({ "Burning", "Wet", "Frosted", "Iced", "Tarred" }) do
		for _, how in ipairs({ "Move", "Take", "TakeFn" }) do
			local W, t = world({ Throws = true })
			local a = stand(W, 0, -20)
			local b, far = stand(W, 3, -40), stand(W, 16, -40)
			steps(W, 0.3)
			full(W, t)
			wear(W, t, a, coat)
			local back = 0
			if how == "Move" then t:Move(a, V3(0, 0, -40), 6, 0.6, { Flip = true, OnLand = function() back += 1 end })
			elseif how == "Take" then t:Take(a, "Thrown", 1, { To = V3(0, 0, -40), Over = true, Arc = 10, OnBack = function() back += 1 end })
			else t:Take(a, "Thrown", 1, function() back += 1 end) end
			steps(W, 1.6)
			ok(back == 1, "%s: its own OnLand / OnBack ran %d times", how, back)
			ok(W.Combos.CoatOf(a) == coat, "%s %s: it lost it (%s)", how, coat, tostring(W.Combos.CoatOf(a)))
			local close = (a.Position - b.Position).Magnitude <= 5
			ok(W.Combos.CoatOf(b) == (close and coat or nil), "%s %s: the one next to it wears %s (%.1f studs)", how, coat, tostring(W.Combos.CoatOf(b)), (a.Position - b.Position).Magnitude)
			ok(W.Combos.CoatOf(far) == nil, "%s %s: too far", how, coat)
			clean(W, "thrown " .. coat)
		end
	end
	local W, t = world()
	local a, b = stand(W, 0, -20), stand(W, 0, -30)
	steps(W, 0.3)
	full(W, t)
	wear(W, t, a, "Tarred")
	t:Move(a, V3(0, 0, -30), 6, 0.6)
	steps(W, 1.2)
	ok(W.Combos.CoatOf(b) == nil, "a turret that throws nobody passes it on")
end

section("the purse")
do
	-- however it is played: never more than its start and 0.6 of what the turret did itself, and one combo 0.3
	for seed = 1, quick and 6 or 24 do
		local rng = H.rbx.Random.new(seed)
		local one = seed % 3 == 0
		local W, t = world({ Hits = { "Heavy" }, Seed = seed, Bank = seed % 2 == 0 and 12 or nil })
		local list = {}
		for i = 1, 14 do list[i] = stand(W, rng:NextNumber(-12, 12), rng:NextNumber(-30, -14)) end
		local pilot = seed % 4 == 1 and 2.25 or 1
		steps(W, 40, function()
			if pilot > 1 then t.Dps, t._boost = t.Item.Stats.Damage * t.Item.Stats.FireRate * pilot, pilot end
			if rng:NextNumber() < 0.3 then
				local m = list[rng:NextInteger(1, #list)]
				local k = one and 2 or rng:NextInteger(1, 6)
				if k == 1 then t:Hurt(m, 0.5, { Kind = "Fire" }) elseif k == 2 then W.Combos.Coat(t, m, "Frosted")
				elseif k == 3 then t:Blast(m.Position, 8, 1, { Kind = "Lightning" }) elseif k == 4 then t:Soak(m, 4)
				elseif k == 5 then W.Combos.Coat(t, m, "Tarred") else t:Blast(m.Position, 5, 0.8, { Kind = "Snow" }) end
				t:Blast(m.Position, 9, t:Budget(0.7))
			end
		end)
		steps(W, 6)
		local c = W.Combos.Of(t)
		local top = W.Data.Purse.Start + (one and 0.3 or 0.6) * c.Own
		ok(c.Own > 20 and c.Extra > 0.05 * c.Own, "seed %d: %.1f own, %.1f extra", seed, c.Own, c.Extra)
		ok(c.Extra <= top + 1e-6, "seed %d: %.2f extra, %.2f at most", seed, c.Extra, top)
		ok(c.Left >= 0 and c.Left <= c.Hold and near(c.Hold, seed % 2 == 0 and 3.6 or 3), "the purse: %.2f of %.2f", c.Left, c.Hold)
		local by, with = 0, 0
		for _, s in pairs(c.By) do by += s end
		for _, s in pairs(c.With) do with += s end
		ok(by >= c.Extra - 1e-3 and with >= c.Extra - 1e-3, "who gets the credit: %.2f and %.2f of %.2f", by, with, c.Extra)
		local stat, done = t.Obj.RunStat, 0
		for id, d in pairs(stat.With or {}) do done += d end
		local says = c.Extra / (c.Own * pilot + c.Extra) -- (what comes on top isn't made stronger by a pilot)
		local share = done / stat.Damage / says
		ok(done < stat.Damage and share > 0.9 and share < 1.1, "Run Stats: %.1f%% of it done together, the purse says %.1f%%", done / stat.Damage * 100, says * 100)
		clean(W, "purse")
	end
	-- with a pilot the extra is as strong as without
	local got = {}
	for i, pilot in ipairs({ 1, 2.25 }) do
		local W, t = world({ Hits = { "Heavy" } })
		local a, b = stand(W, 0, -20), stand(W, 4, -20)
		steps(W, 0.3)
		full(W, t)
		t.Dps *= pilot
		t._boost = pilot
		W.Combos.Coat(t, a, "Frosted")
		local before = b.Health
		t:Hurt(a, 0.8)
		got[i] = before - b.Health
	end
	ok(got[1] > 0 and near(got[1], got[2]), "with a pilot the shards do %.0f, without %.0f", got[2], got[1])
	-- food
	local W, t, u = world({ Ids = { "Fire", "Pop" } })
	local a = stand(W, 4, -20)
	steps(W, 0.3)
	full(W, t) full(W, u)
	ok(u:FireAt(V3(4, 0, -24), 6) == nil, "it burns already")
	t:Burn(a, 0.3, 5)
	ok(u:FireAt(V3(4, 0, -24), 6) == a and u:FireAt(V3(20, 0, -20), 6) == nil, "food finds no fire")
	u:Cooked(a, V3(4, 0, -22), 6, 1)
	ok(W.Hit[a] and near(W.Hit[a], 0.5 / u._rate, 0.01) and W.Combos.Of(u).With.Fire, "food: %.2f", W.Hit[a] or 0)
	W, t = world({ On = false })
	a = stand(W, 4, -20)
	steps(W, 0.3)
	t._purse = t._bank
	t:Burn(a, 0.3, 5)
	ok(t:FireAt(V3(4, 0, -20), 6) == nil, "off: food finds a fire")
end

section("popcorn, eggs and a potato beside a fire")
do
	-- one real turret and a crowd that stands there; fire: who lit the monsters with an even number (nil: nobody)
	local function play(id, fire, on, each)
		local W = H.World({ Wave = 25, Seed = 3, GameConfig = { Combos = on }, Player = V3(0, 3, 60) })
		W.StartTurrets()
		local C = W.req("ServerScriptService/Services/Combos")
		local t = W.Acts:Get(W.Turret1(id, { X = 0, Z = 0 }))
		local list, said, extra = {}, {}, 0
		for i = 1, 12 do list[i] = stand(W, (i % 4) * 2.4 - 3.6, -20 - math.floor(i / 4) * 2.4) end
		local show = t.Show
		t.Show = function(self, name, ...)
			table.insert(said, { At = W.Clock(), Name = name, ... })
			return show(self, name, ...)
		end
		W.Acts.Watch = function(_, _, real, _, opts) if opts and opts.Extra then extra += real end end
		steps(W, 14, function()
			if fire then
				for i, m in ipairs(list) do
					if i % 2 == 0 then m.BurnUntil, m.CoatBy = W.Clock() + 9, fire end
				end
			end
			if each then each(W, t, list) end
		end)
		clean(W, id)
		return said, extra, t, C
	end
	local function of(said, name)
		local n, last = {}, nil
		for _, e in ipairs(said) do if e.Name == name then table.insert(n, e) last = e end end
		return n, last
	end
	-- seconds from a handful's first pop to its last
	local function rattle(said)
		local first, last, n, sum = {}, {}, 0, 0
		for _, e in ipairs(of(said, "Pop")) do
			first[e[1]] = first[e[1]] or e.At
			last[e[1]] = e.At
		end
		for no, at in pairs(first) do n += 1 sum += last[no] - at end
		return sum / math.max(n, 1), n
	end
	local calm, x0 = play("PopcornPot", nil, true)
	local mad, x1 = play("PopcornPot", "GiantToaster", true)
	local off, x2 = play("PopcornPot", "GiantToaster", false)
	ok(rattle(mad) < 0.4 and rattle(calm) > 0.42 and near(rattle(off), rattle(calm), 0.15), "a handful pops in %.2f s beside a fire, else in %.2f, off %.2f", rattle(mad), rattle(calm), rattle(off))
	ok(#of(mad, "Pop") >= #of(calm, "Pop") - 6, "%d kernels, else %d", #of(mad, "Pop"), #of(calm, "Pop"))
	ok(x1 > 0.5 and x0 == 0 and x2 == 0, "popcorn: extra %.2f, without a fire %.2f, off %.2f", x1, x0, x2)

	local _, e0 = play("ChickenCoop", nil, true)
	local eggs, e1 = play("ChickenCoop", "GiantToaster", true)
	local cold, e2 = play("ChickenCoop", "GiantToaster", false)
	local _, hot = of(eggs, "Egg")
	local _, plain = of(cold, "Egg")
	ok(hot and hot[3] < 0.2 and plain and plain[3] == 0.8, "an egg beside a fire goes off after %s s, else %s", hot and hot[3], plain and plain[3])
	ok(e1 > 0.5 and e0 == 0 and e2 == 0, "eggs: extra %.2f, without a fire %.2f, off %.2f", e1, e0, e2)

	-- a potato: in burning hands it goes off, as wide as with all its throws; its own fire doesn't count
	local own, p0 = play("HotPotato", nil, true)
	local others, p1 = play("HotPotato", "GiantToaster", true)
	local none, p2 = play("HotPotato", "GiantToaster", false)
	local a, b, c = #of(own, "Pass") / #of(own, "Bang"), #of(others, "Pass") / #of(others, "Bang"), #of(none, "Pass") / #of(none, "Bang")
	ok(a > 4 and c > 4 and b < 3, "throws until it goes off: %.1f by itself, %.1f among burning ones, %.1f off", a, b, c)
	for _, e in ipairs(of(others, "Bang")) do ok(e[4] == 5, "a bang of %d throws", e[4]) end
	ok(p1 > 0.5 and p0 == 0 and p2 == 0, "potato: extra %.2f, its own fire %.2f, off %.2f", p1, p0, p2)
end

section("messages")
do
	local W, t = world({ Hits = { "Heavy" } })
	local list = {}
	for i = 1, 30 do list[i] = stand(W, (i % 10) * 3 - 14, -20 - math.floor(i / 10) * 3) end
	local sizes, times, longest = {}, {}, 0
	W.Acts.WatchShow = function(o, name, size)
		if name ~= "Combo" then return end
		ok(o.ShowId == t.ShowId, "in whose name?")
		table.insert(times, W.Clock())
		longest = math.max(longest, size)
	end
	steps(W, 0.3)
	steps(W, 5, function()
		full(W, t)
		local m = list[math.random(#list)]
		for _, x in ipairs(t:Near(m.Position, 8)) do W.Combos.Coat(t, x, "Frosted") end
		t:Blast(m.Position, 8, 1)
	end)
	ok(#times > 20 and #times <= 55, "%d messages in 5 s", #times)
	ok(longest <= 260, "%d bytes", longest)
	ok(t._shows == 0 and (t._lost or 0) == 0, "they use the turret's own messages up")
	clean(W, "messages")
end

section("the special rooms")
do
	local function room(W, kind, item)
		local m = W.Wall({ X = 40, Z = 30, W = 6, H = 6, D = 6 }).Model
		return { Item = item or kind, Model = m }, m
	end
	local function serve(W, t, kind)
		local r, m = room(W, kind)
		t.Obj.Rooms = t.Obj.Rooms or {}
		t.Obj.Rooms[kind] = r
		return r, m
	end
	-- Storm Spire: nothing until it is charged, then the next hit jumps on, once
	local W, t = world()
	local S = W.Data.SetOff.StormSpire
	local list = {}
	for i = 1, 9 do list[i] = stand(W, (i - 1) * 6, -20) end
	local lone = stand(W, 0, -70)
	steps(W, 0.3)
	local r, m = serve(W, t, "StormSpire")
	full(W, t)
	t:Hurt(list[1], 0.5)
	steps(W, 0.2)
	ok(W.Extra == 0, "a wire without lightning does nothing: %.2f", W.Extra)
	ok(W.Combos.Hungry(t, "StormSpire"), "with monsters about it can use some")
	W.Combos.Charge(t, r)
	ok(t.Obj.Model:GetAttribute("Charged") ~= nil, "a client sees that it is charged")
	local c = full(W, t)
	t:Hurt(list[1], 0.5)
	steps(W, 0.2)
	local n = 0
	for i = 2, 9 do if W.Hit[list[i]] then n += 1 end end
	ok(n == S.Jumps and W.Hit[list[2]] and W.Hit[list[S.Jumps + 1]] and not W.Hit[list[1]] and not W.Hit[lone], "from one to the next, %d of them: %d", S.Jumps, n)
	ok(near(W.Extra, c.Hold * S.Spend, 0.02), "a charge is worth %.2f s, not %.2f", c.Hold * S.Spend, W.Extra)
	ok(t.Obj.Charge == nil and t.Obj.Model:GetAttribute("Charged") == nil and W.Said.Combo == 1, "and then it is gone")
	local was = W.Extra
	full(W, t)
	t:Hurt(list[1], 0.5)
	steps(W, 0.2)
	ok(W.Extra == was, "the hit after it is a plain one")
	W.Combos.Charge(t, r)
	steps(W, S.Holds + 0.2)
	full(W, t)
	t:Hurt(list[1], 0.5)
	steps(W, 0.2)
	ok(W.Extra == was, "a charge doesn't keep for ever")
	W.Combos.Charge(t, r)
	full(W, t)
	t:Hurt(lone, 0.5)
	steps(W, 0.2)
	ok(W.Hit[lone] and t.Obj.Charge == nil, "nobody near: it strikes the same one again")
	c.Left = 0
	ok(not W.Combos.Hungry(t, "StormSpire"), "with an empty purse it isn't its turn")
	-- on a wet one: that hits twice as hard, out of the same purse
	W, t = world()
	local a, b = stand(W, 0, -20), stand(W, 5, -20)
	steps(W, 0.3)
	r = serve(W, t, "StormSpire")
	t:Soak(b, 5)
	W.Combos.Charge(t, r)
	c = full(W, t)
	c.Left = 1
	t:Hurt(a, 0.5)
	steps(W, 0.2)
	ok(W.Hit[b] and W.Hit[b] > S.Spend and c.Extra <= 1 + 0.6 * c.Own + 1e-6, "wet: %.2f out of a purse of 1, %.2f spent", W.Hit[b] or 0, c.Extra)
	ok((c.By.StormSpire or 0) > 0 and (c.By.Bolt or 0) > 0, "and each of the two gets what is its own")
	ok(near((t.Obj.RunStat.With or {}).StormSpire, (W.Hit[a] or 0) * t.Dps + W.Hit[b] * t.Dps, 1), "Run Stats: all of it was done with the spire")
	clean(W, "storm spire")

	-- Kitchen: what it gave is done with it, whatever hit that goes into, and no more than that
	W, t = world()
	a = stand(W, 0, -20)
	steps(W, 0.3)
	serve(W, t, "Kitchen")
	c = full(W, t)
	W.Combos.Feed(t, "BarnFortress")
	local got = t._snack
	t._purse = 0
	for _ = 1, 6 do t:Hurt(a, 0.7) end
	local with = t.Obj.RunStat.With or {}
	ok(got > 0.5 and near(with.BarnFortress, got * t._rate * t.Dps, got * t.Dps * 0.02) and with.BarnFortress <= t.Obj.RunStat.Damage + 1e-6, "Run Stats: a snack of %.2f s is %.2f s of damage with the kitchen", got, (with.BarnFortress or 0) / t.Dps)
	clean(W, "kitchen")

	-- Observatory: the rim of a blast
	W, t = world()
	local O = W.Data.SetOff.Observatory
	local mid, edge, out = stand(W, 0, -20), stand(W, 7.6, -20), stand(W, 14, -20)
	steps(W, 0.3)
	r, m = serve(W, t, "Observatory")
	c = full(W, t)
	t:Blast(mid.Position, 6, 0.5)
	steps(W, 0.2)
	ok(W.Own[mid] and not W.Own[edge] and W.Hit[edge] and not W.Hit[out] and not W.Hit[mid], "only who stands on the rim gets it on top: %s %s %s %s", tostring(W.Own[mid]), tostring(W.Own[edge]), tostring(W.Hit[edge]), tostring(W.Hit[out]))
	ok(near(W.Hit[edge] or 0, W.Own[mid] * O.Part, 0.01), "%.2f of a hit of %.2f: %.2f", O.Part, W.Own[mid], W.Hit[edge] or 0)
	ok(m:GetAttribute("Gaze") ~= nil and m:GetAttribute("GazeAt") ~= nil, "the dome turns to it")
	full(W, t)
	was = W.Hit[mid] or 0
	t:Blast(out.Position, 2, 0.5)
	steps(W, 0.2)
	ok((W.Hit[out] or 0) > 0 and near(W.Hit[out], 0.5 * O.Core, 0.05), "nobody there: the light gathers in the middle (%.2f)", W.Hit[out] or 0)
	c.Left = 0
	local x = W.Extra
	t._purse = t._bank
	t:Blast(mid.Position, 6, 0.5)
	steps(W, 0.1)
	ok(W.Extra - x <= 0.5 * 0.6 + 1e-6, "an empty purse: only what this hit itself puts in (%.3f)", W.Extra - x)
	clean(W, "observatory")

	-- Tar Kettle and Ice House: their coats, from above
	W, t = world()
	a, b = stand(W, 0, -20), stand(W, 4, -20)
	steps(W, 0.3)
	W.Acts:Coat({ a }, "Frosted", 6, "IceBlockFort")
	ok(W.Combos.CoatOf(a) == "Frosted" and W.Combos.CoatOf(b) == nil and W.Extra == 0, "the Ice House frosts and does no damage")
	W.Acts:Coat({ a, b }, "Tarred", 6, "IronGateBarricade")
	ok(W.Combos.CoatOf(a) == "Tarred" and W.Combos.CoatOf(b) == "Tarred" and W.Extra == 0, "the kettle tars and does no damage")
	steps(W, 6.3)
	ok(W.Combos.CoatOf(a) == nil and W.Combos.CoatOf(b) == nil, "it wears off")
	full(W, t)
	t:Burn(a, 0.1, 5)
	W.Acts:Coat({ a, b }, "Tarred", 6, "IronGateBarricade")
	steps(W, 0.3)
	ok((W.Hit[a] or 0) > 0 and (W.Hit[b] or 0) > 0, "on one that burns already it flares up at once, over who is beside it too: %.2f %.2f", W.Hit[a] or 0, W.Hit[b] or 0)
	W.Acts:Coat({ a }, "Wet", 5, "StoneKeep")
	ok(W.Combos.CoatOf(a) == "Wet" and not a.BurnUntil, "and water puts it out")
	clean(W, "tar and ice")
end

section("what a hot thing leaves behind")
do
	local F = { Kind = "Forge" }
	local function forge(brk, leaves, o)
		local W, t = world(o)
		local T = W.Data.Turrets.Tester
		T.Break, T.Leaves, T.Throws = brk, leaves, leaves == "Fist" or nil
		local S, m = W.Data.SetOff.Forge, W.Wall({ X = 40, Z = 30, W = 6, H = 6, D = 6 }).Model
		t.Obj.Rooms = { Forge = { Item = "ClayBrickWall", Model = m } }
		local said = {}
		W.Acts.WatchShow = function(_, name) said[name] = (said[name] or 0) + 1 end
		return W, t, S, said, function() return t._combo and t._combo.Embers or {} end
	end
	local function burns(m, W) return W.Clock() < (m.BurnUntil or 0) end

	-- a boulder: a spot; who comes over it later catches fire, once
	local W, t, S, said, lying = forge("Chip")
	local a, far = stand(W, 0, -20), stand(W, 30, -20)
	steps(W, 0.3)
	full(W, t)
	t:Blast(a.Position, 3, 0.5)
	steps(W, 0.2)
	local e = lying()[1]
	ok(#lying() == 1 and e.Kind == "Chip" and said.Combo == 1, "one spot, one message: %d, %s", #lying(), tostring(said.Combo))
	ok(burns(a, W) and not burns(far, W), "who it hit burns")
	steps(W, S.Over + 0.5)
	local own = W.Own[a] -- (what a hit of this is)
	ok(near(W.Hit[a] or 0, own * S.Hit, 0.02), "who it hit burns for %.3f, not %.3f, and not once more where it stands", own * S.Hit, W.Hit[a] or 0)
	ok(#lying() == 0, "and it goes out")
	full(W, t)
	t:Blast(V3(0, 1, -20), 3, 0.5)
	steps(W, 0.1)
	local late, high, under = stand(W, 1.5, -20), stand(W, -1, -20, { Flying = true }), stand(W, 0, -19)
	high.Position += V3(0, 20, 0)
	under.Burrowed = true
	full(W, t)
	local left = t._combo.Left
	steps(W, 0.4)
	ok(burns(late, W) and late.CoatBy == "ClayBrickWall" and W.Combos.CoatOf(late) == "Burning", "who walks into it catches fire, from the forge")
	ok(not burns(high, W) and not burns(under, W), "who flies over it or is under the ground doesn't")
	steps(W, S.Over + 0.5)
	ok(near(W.Hit[late] or 0, own * S.Step, 0.03) and t._combo.Left < left, "for %.3f, once: %.3f", own * S.Step, W.Hit[late] or 0)
	-- an empty purse
	local late2 = stand(W, 0.5, -20)
	t:Blast(V3(0, 1, -20), 3, 0.5)
	t._combo.Left = 0
	local x = W.Extra
	local late3 = stand(W, 0.5, -21)
	steps(W, 0.5)
	ok(W.Extra - x <= 0.5 * 4 * 0.6 + 1e-6, "no more than there is in the purse (%.3f)", W.Extra - x)
	clean(W, "spots")

	-- wet: only dry; tarred: it flares up
	W, t, S, said, lying = forge("Chip")
	a = stand(W, 4, -20)
	local a2 = stand(W, 4, -60)
	steps(W, 0.3)
	full(W, t)
	t:Blast(V3(0, 1, -20), 4, 0.5)
	t:Blast(V3(0, 1, -60), 4, 0.5)
	ok(#lying() == 2, "%d spots", #lying())
	local wet, tar = stand(W, 0, -20), stand(W, 0, -60)
	t:Soak(wet, 6)
	W.Acts:Coat({ tar }, "Tarred", 6, "IronGateBarricade")
	full(W, t)
	steps(W, 0.5)
	ok(W.Combos.CoatOf(wet) ~= "Wet" and not burns(wet, W), "a wet one is only dry after it")
	ok((t._combo.By.Flare or 0) > 0, "tar goes up in flames on it")
	clean(W, "wet and tar")

	-- a log: one furrow all along its way, a new piece where it bends, a spot where it bursts
	W, t, S, said, lying = forge("Row")
	local list = {}
	for i = 1, 8 do list[i] = stand(W, 0, -15 - i * 4) end
	steps(W, 0.3)
	local shot = t:Shot(2)
	for i = 1, 8 do
		full(W, t)
		t:Hurt(list[i], 0.1, { Shot = shot, From = list[i].Position + V3(0, 0, 1.5) })
		steps(W, 0.12)
	end
	local rows, studs, longest = 0, 0, 0
	for _, x in ipairs(lying()) do
		if x.Kind == "Row" then
			rows += 1
			studs += (x.B - x.A).Magnitude
			longest = math.max(longest, (x.B - x.A).Magnitude)
		end
	end
	local way = (list[1].Position - list[8].Position).Magnitude
	ok(near(studs, way, 0.02) and longest <= S.Leaves.Row.Long + 1e-6 and rows <= 5, "%.1f studs in pieces of %d at most: %d, %.1f", way, S.Leaves.Row.Long, rows, studs)
	ok(said.Combo >= 2 and said.Combo <= 9, "%d messages", said.Combo or 0)
	local onto, beside = stand(W, 1, -25), stand(W, 9, -25)
	steps(W, 0.4)
	ok(burns(onto, W) and not burns(beside, W), "anywhere on it, not beside it")
	local n = #lying()
	full(W, t)
	t:Hurt(list[3], 0.1, { Shot = shot, From = list[3].Position })
	local now = 0
	for _, x in ipairs(lying()) do now += (x.B - x.A).Magnitude end
	ok(#lying() == n and near(now, way, 0.02), "over it once more: it stays as it is (%d, %d)", n, #lying())
	t:Blast(V3(0, 1, -52), 4, 0.5, { Shot = shot })
	local other = t:Shot(1)
	local b2 = stand(W, 40, -20)
	t:Hurt(b2, 0.25, { Shot = other, From = b2.Position })
	steps(W, 0.1)
	local was = said.Combo
	steps(W, 0.35)
	ok(said.Combo > was, "only one in its way: one sees that it burns there")
	local chips, at40 = 0, false
	for _, x in ipairs(lying()) do
		if x.Kind == "Chip" then chips += 1 end
		if x.Kind == "Row" and (x.A.X > 30) then at40 = (x.B - x.A).Magnitude < 0.1 end
	end
	ok(at40, "another log begins its own")
	clean(W, "furrow")

	-- a fist as big as a house: a ring: in its middle and far outside nothing burns
	W, t, S, said, lying = forge("Ring")
	a = stand(W, 0, -30)
	steps(W, 0.3)
	full(W, t)
	t:Blast(a.Position, 9, 0.5)
	steps(W, 0.1)
	local mid, rim, out = stand(W, 1, -30), stand(W, 9, -30), stand(W, 18, -30)
	full(W, t)
	steps(W, 0.4)
	ok(burns(rim, W) and not burns(mid, W) and not burns(out, W), "only on the ring")
	clean(W, "ring")

	-- a gravestone: a crack along the way it came
	W, t, S, said, lying = forge("Split")
	a = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	t:Hurt(a, 0.5, { From = V3(0, 3, 0) })
	t:Hurt(a, 0.5, { From = V3(0, 3, 0) })
	steps(W, 0.1)
	e = lying()[1]
	ok(#lying() == 1 and near((e.B - e.A).Magnitude, S.Leaves.Split.Long, 0.01) and math.abs(e.A.X - e.B.X) < 0.1 and e.B.Z < e.A.Z, "one crack, away from the turret")
	local along, side = stand(W, 0, -27), stand(W, 7, -20)
	full(W, t)
	steps(W, 0.4)
	ok(burns(along, W) and not burns(side, W), "on it, not beside it")
	clean(W, "crack")

	-- a glove: its print comes where the one it threw comes down
	W, t, S, said, lying = forge(nil, "Fist")
	a = stand(W, 0, -20)
	local b = stand(W, 0, -33.5)
	steps(W, 0.3)
	full(W, t)
	t:Hurt(a, 0.5)
	ok(#lying() == 0, "nothing yet")
	local moved = t:Move(a, V3(0, 0, -31), 2.6, 0.4)
	steps(W, 0.1)
	ok(#lying() == 0, "it is in the air")
	full(W, t)
	steps(W, 0.8)
	ok(moved > 5 and #lying() == 1 and (lying()[1].A - a.Ground).Magnitude < 1 and burns(b, W), "where it lands it glows: %.1f studs, %d", moved, #lying())
	clean(W, "glove")

	-- never more than so many, and nothing at all without a forge or from a warm thing
	W, t, S, said, lying = forge("Chip")
	list = {}
	for i = 1, 14 do list[i] = stand(W, i * 8 - 56, -25) end
	steps(W, 0.3)
	for i = 1, 14 do
		full(W, t)
		t:Blast(list[i].Position, 2, 0.3)
	end
	ok(#lying() == S.Most, "%d at most, not %d", S.Most, #lying())
	clean(W, "many")
	-- a dragon is fire already: kept warm there, its fire stays on the ground. Other fire and lightning leave nothing
	W, t, S, said, lying = forge(nil, "Row")
	a = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	t:Blast(a.Position, 3, 0.5, { Kind = "Fire" })
	ok(#lying() == 1 and lying()[1].Kind == "Chip", "a dragon's spark stays there")
	W.Data.Turrets.Tester.Leaves = nil
	W.Data.Turrets.Tester.Break = "Row"
	t:Blast(a.Position, 3, 0.5, { Kind = "Fire" })
	t:Blast(a.Position, 3, 0.5, { Kind = "Lightning" })
	ok(#lying() == 1, "other fire doesn't")
	clean(W, "dragon")
	-- some get it hotter; nobody the Forge doesn't serve, and never more than the purse has
	W, t, S, said, lying = forge("Chip")
	W.Data.Turrets.Tester.Hotter = 1.5
	a = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	t:Blast(a.Position, 3, 0.5)
	steps(W, S.Over + 0.7)
	ok(near(W.Hit[a] or 0, W.Own[a] * S.Hit * 1.5, 0.02), "half as much again: %.3f, not %.3f", W.Own[a] * S.Hit * 1.5, W.Hit[a] or 0)
	clean(W, "hotter")
	for id, T in pairs(W.Data.Turrets) do
		if T.Hotter and id ~= "Tester" then ok(T.Hotter > 1 and T.Hotter <= 1.7 and (T.Leaves or T.Break) and table.find(T.Goes, "Solid"), "%s hotter without a Forge", id) end
	end
	W, t, S, said, lying = forge("Chip")
	t.Obj.Rooms = {}
	a = stand(W, 0, -20)
	steps(W, 0.3)
	full(W, t)
	t:Blast(a.Position, 3, 0.5)
	steps(W, 0.3)
	ok(#lying() == 0 and W.Extra == 0, "no forge, no embers")
end

section("Run Stats")
do
	local W = H.World({ Wave = 25, GameConfig = { Combos = true }, Player = V3(0, 3, 60) })
	local never = { Connect = function() return { Disconnect = function() end } end }
	rawset(W.Player, "CharacterAdded", never)
	rawset(W.Player, "Character", nil)
	rawset(W.RunState.Parent.Parent.Players, "PlayerAdded", never)
	W.Stub("RunPlayerService", { Get = function() return nil end })
	W.Stub("Stats", { On = function() end })
	local Place = W.req("ServerScriptService/Services/PlacementService")
	Place.OnAdded, Place.OnRemoved = Place.OnAdded or function() end, Place.OnRemoved or function() end
	W.req("ServerScriptService/Services/LuckService").GetLuck = function() return 5 end
	W.req("ServerScriptService/Services/LuckService").BoostMult = function() return 1 end
	W.StartTurrets()
	local RS = W.req("ServerScriptService/Services/RunStatsService")
	local a, b = W.Turret1("TornadoJar", { X = 0, Z = 0 }), W.Turret1("GiantToaster", { X = 8, Z = 0 })
	local owner = a.Owner
	a.Entry, b.Entry = { Uid = "a" }, { Uid = "b" }
	RS:Reset()
	local snap = RS:Get(owner)
	ok(snap ~= nil and snap.Pair == nil and a.Model:GetAttribute("DealtWith") == nil, "nothing together yet")
	a.RunStat.Damage, a.RunStat.With = 1000, { GiantToaster = 260, MarbleFortress = 90 }
	b.RunStat.Damage, b.RunStat.With = 400, { TornadoJar = 30.4, Gone = 9999 }
	W.Step(1)
	RS.Sync()
	ok(a.Model:GetAttribute("DealtWith") == "GiantToaster|260", "the one it did the most with: %s", tostring(a.Model:GetAttribute("DealtWith")))
	ok(b.Model:GetAttribute("DealtWith") == "TornadoJar|30", "whole numbers, and nobody the game doesn't know: %s", tostring(b.Model:GetAttribute("DealtWith")))
	local pair = RS:Get(owner).Pair
	ok(pair and pair.ItemId == "TornadoJar" and pair.With == "GiantToaster" and pair.Damage == 260, "the best pair")
	RS:Reset()
	ok(RS:Get(owner).Pair == nil and a.Model:GetAttribute("DealtWith") == nil, "a new run starts from nothing")
end

section("the little pictures on the cards")
do
	local W = H.World({ GameConfig = { Combos = true } })
	local G, D = W.req("ReplicatedStorage/Shared/Data/GameConfig"), W.req("ReplicatedStorage/Shared/Data/Combos")
	local Rooms, Glyphs = W.req("ReplicatedStorage/Shared/Data/CastleRooms"), W.req("ReplicatedStorage/Shared/Data/CastleBuild").Glyphs
	local Rules = W.req("ReplicatedStorage/Shared/Util/RoomRules")
	G.Castle.On = true
	for _, sign in ipairs(D.Signs.Order) do
		local g, w = Glyphs[sign], D.Signs[sign]
		ok(g ~= nil and #g <= 8 and w ~= nil and w.Gives ~= nil and w.Takes ~= nil, "%s has a picture and words", sign)
		for _, row in ipairs(g or {}) do ok(#row == 8, "%s: every row is 8 wide", sign) end
		ok((Rooms.Rooms[sign] and Rooms.Rooms[sign].Color or D.CoatColours[sign]) ~= nil, "%s has a colour", sign)
	end
	local function of(id)
		local gives, takes, n = {}, {}, 0
		for _, s in ipairs(Rules.Signs(id)) do
			n += 1
			if s.Gives then gives[s.Sign] = true else takes[s.Sign] = true end
		end
		return gives, takes, n
	end
	local has, most, none = 0, 0, {}
	for id, it in pairs(W.Catalog.ById) do
		if D.Turrets[id] then
			local gives, takes, n = of(id)
			has += 1
			most = math.max(most, n)
			if n == 0 then table.insert(none, id) end
			ok((D.Brings[id] == nil) or gives[D.Brings[id]] == true, "%s shows what it brings", id)
			for kind, R in pairs(Rooms.Rooms) do
				if R.Goes then ok((takes[kind] == true) == (Rules.Fits(kind, id) == true), "%s and a %s", id, kind) end
			end
		elseif Rooms.Items[id] then
			local gives, takes, n = of(id)
			local kind = Rules.Of(id)
			ok(n == 1 and next(takes) == nil and gives[Rooms.Rooms[kind].Coat or kind] == true, "%s shows what it is", id)
		end
	end
	ok(has >= 50 and most <= 5, "at most five on a card: %d", most)
	ok(#none <= 1, "only the one that copies others has none: %s", table.concat(none, " "))
	for _, p in ipairs({ { "GiantToaster", "TubeMan", "Burning" }, { "SnowballRoller", "LogRoller", "Frosted" }, { "GiantBathtub", "WeatherJar", "Wet" } }) do
		local gives, _, _ = of(p[1])
		local _, takes = of(p[2])
		ok(gives[p[3]] and takes[p[3]], "%s and %s show the same one", p[1], p[2])
	end
	G.Castle.On = false
	local _, takes = of("RockGoat")
	ok(not takes.Kitchen and takes.Frosted, "no castle: no rooms on the cards")
	G.Combos = false
	ok(#Rules.Signs("RockGoat") == 0 and #Rules.Signs("GiantToaster") == 0, "switched off: none")
end

if not quick then
	section("all 54 with everything on, and with everything off")
	local W0 = H.World({})
	local ids = {}
	for _, item in ipairs(W0.Catalog.Everything) do if item.Act then table.insert(ids, item.Id) end end
	table.sort(ids)
	for n, id in ipairs(ids) do
		for _, on in ipairs({ true, false }) do
			local W = H.World({ Wave = 25, Seed = n, GameConfig = { Combos = on }, Player = V3(0, 3, 60), Gate = V3(0, 0, -90) })
			W.StartTurrets()
			local C = W.req("ServerScriptService/Services/Combos")
			if not on then -- nothing of it may be called
				for k, fn in pairs(C) do if k ~= "On" and type(fn) == "function" then C[k] = function() error("Combos." .. k .. " with the switch off") end end end
			end
			local moved, held = 0, 0
			local item = W.Catalog.Get(id)
			local dps = item.Stats.Damage * item.Stats.FireRate
			local wall = W.Wall({ X = 0, Z = 0, W = 60, H = 8, D = 10 })
			local t = W.Acts:Get(W.Turret1(id, { X = 0, Z = 0, Y = 8, Host = wall, Slot = 1 }))
			if on then -- and all five rooms that serve turrets, a bolt every two seconds and a snack whenever it eats
				local rooms = {}
				for _, k in ipairs({ "Kitchen", "Forge", "Windmill", "StormSpire", "Observatory" }) do rooms[k] = { Item = k, Model = wall.Model } end
				t.Obj.Rooms = rooms
			end
			local own, extra = 0, 0
			W.Acts.Watch = function(o, _, real, _, opts) if o == t or o == t._copy then if opts and opts.Extra then extra += real else own += real end end end
			local list, coats = {}, { "Frosted", "Tarred", "Burning", "Wet" }
			for i = 1, 15 * 30 do
				if i % 6 == 0 then
					local m = W.Spawn({ Health = dps * 4, Offset = V3(i * 7 % 21 - 10, 0, 0), Boss = i == 120 or nil })
					table.insert(list, m)
				end
				if on and i % 8 == 0 and #list > 0 then -- something else brings coats all the time
					local m = list[(i * 13) % #list + 1]
					if m.Health > 0 and not m.Gone then
						local coat = coats[i // 8 % 4 + 1]
						if coat == "Burning" then t:Burn(m, 0.05, 4) elseif coat == "Wet" then t:Soak(m, 5) else C.Coat(t, m, coat) end
					end
				end
				if on and i % 60 == 30 then
					local o = t._copy or t
					if C.Hungry(o, "StormSpire") then C.Charge(o, t.Obj.Rooms.StormSpire) end
					if C.Hungry(o, "Kitchen") then C.Feed(o, "Kitchen") end
				end
				W.Step(DT)
			end
			clean(W, id .. (on and " on" or " off"))
			local c = t._copy and t._copy._combo or t._combo
			if on and c then
				ok(c.Extra <= 0.5 + 0.6 * c.Own + 1e-6, "%s: %.2f extra on %.2f", id, c.Extra, c.Own)
				local stat, done = t.Obj.RunStat, 0
				for _, d in pairs(stat.With or {}) do done += d end
				ok(done > 0 and done <= stat.Damage * 0.62, "%s: %.0f%% of its damage together with others", id, done / stat.Damage * 100)
			elseif not on then
				ok(extra == 0 and not c, "%s: extra with the switch off", id)
				ok(t.Obj.RunStat.With == nil, "%s: done together with the switch off", id)
				for _, m in ipairs(list) do ok(m.Coat == nil and m.CoatBy == nil and m.Model:GetAttribute("Coat") == nil, "%s: a coat with the switch off", id) end
			end
		end
	end
end

print(("combo_tests: %d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
