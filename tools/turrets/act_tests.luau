--!nocheck
-- act_tests.luau: the rules every new turret plays by (Services.TurretActs, Util.TurretRules, ItemCatalog, ActPath), tested with
-- made-up acts that try to break them: one that spends everything at once, one that eats monsters, one full of errors.
--   lune run tools/turrets/act_tests.luau      from the repo root
local process = require("@lune/process")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) * math.max(1, math.abs(b)) end
local function section(name) print(name) end

local function item(id, act, o)
	o = o or {}
	local A = { Every = 1, Range = 60, Full = 5, Lob = true, Tags = { { Key = "Test", Label = "TEST", Detail = "Test", Color = "Grey" } } }
	for k, v in pairs(act or {}) do A[k] = v end
	return { Id = id, Name = id, Category = "Turret", Chance = o.Chance or 1000, Description = "Test", Color = H.rbx.Color3.fromRGB(1, 2, 3),
		Mounts = { "Ground", "Roof", "Wall" }, Act = A }
end
-- a world with one made-up turret; act = its act module
local function world(it, act, o)
	o = o or {}
	local list = { it }
	for _, x in ipairs(o.More or {}) do table.insert(list, x[1]) end
	local W = H.World({ Wave = o.Wave or 25, Seed = o.Seed or 1, Turrets = list, GameConfig = o.GameConfig, Player = V3(0, 3, 60) })
	W.Module("ServerScriptService/Services/Acts", it.Id, act)
	for _, x in ipairs(o.More or {}) do W.Module("ServerScriptService/Services/Acts", x[1].Id, x[2]) end
	W.StartTurrets()
	W.Rules = W.req("ReplicatedStorage/Shared/Util/TurretRules")
	W.DpsOf = function(id) local s = W.Catalog.Get(id).Stats return s.Damage * s.FireRate end
	return W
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
-- monsters that stand still in reach
local function crowd(W, n, health, o)
	local out = {}
	for i = 1, n do
		local s = { Health = health, Speed = 0.001, At = V3(((i - 1) % 10) * 4 - 18, 0, -20 - math.floor((i - 1) / 10) * 4) }
		for k, v in pairs(o or {}) do s[k] = v end
		out[i] = W.Spawn(s)
	end
	return out
end
local function lost(list)
	local n = 0
	for _, m in ipairs(list) do n += m.MaxHealth - math.max(m.Health, 0) end
	return n
end

---------------------------------------------------------------- the data
section("numbers and the switch")
do
	local W = H.World({ GameConfig = { NewTurrets = false } })
	local C = W.Catalog
	local R = W.req("ReplicatedStorage/Shared/Util/TurretRules")
	local P = W.req("ReplicatedStorage/Shared/Util/TurretPower")
	local n, old = 0, 0
	for _, it in ipairs(C.Everything) do
		if it.Act then
			n += 1
			ok(near(it.Stats.Damage * it.Stats.FireRate, R.Dps(it.Chance, it.Rarity, R.Marks(it.Act)), 1e-12), "%s: Damage x FireRate is its DPS", it.Id)
			ok(near(it.Stats.FireRate, 1 / it.Act.Every), "%s: one act every Every seconds", it.Id)
			ok(P.Crowd(it) == 1 and near(P.Power(it), it.Stats.Damage * it.Stats.FireRate, 1e-9), "%s: ranked by its DPS alone", it.Id)
			local q = P.Quirks(it)
			ok(#q >= 1 and q[1].Label and q[1].Detail and q[1].Color and not q[1].Counted, "%s has a tag without a factor", it.Id)
			ok(it.Stats.Range > 0 and it.Stats.Health > 0 and it.ModelScale > 0 and it.RoleLabel and it.RoleBlurb, "%s has range, health, size, label", it.Id)
			ok(C.Get(it.Id) == it and table.find(C.All, it) == nil and table.find(C.PoolForWorld(1), it) == nil, "%s exists but can't be rolled", it.Id)
			ok(W.req("ServerScriptService/Services/Acts/" .. it.Id).Act ~= nil, "%s has its act", it.Id)
		elseif it.Category == "Turret" then
			old += 1
			ok(table.find(C.All, it) ~= nil, "%s still rolls", it.Id)
		end
	end
	ok(n >= 3 and old == 88, "%d new turrets, %d old ones", n, old)
	-- by hand: 11 x 2 x 1.5 = 33, x odds ^ 0.45, x 5 from Legendary, x the tier's number (the balance model fits it), x 0.9 moves / 0.75 holds
	local crowd = W.req("ReplicatedStorage/Shared/Data/TurretActRules").Dps.Crowd
	for id, dps in pairs({ RockGoat = 33 * 3 ^ 0.45 * crowd.Common, SnowballRoller = 33 * 150 ^ 0.45 * crowd.Rare * 0.9, DiscoBall = 33 * 2e6 ^ 0.45 * 5 * crowd.Legendary * 0.75 }) do
		local s = C.Get(id).Stats
		ok(near(s.Damage * s.FireRate, dps, 1e-6), "%s does %.4g (%.4g)", id, dps, s.Damage * s.FireRate)
	end
	local on = H.World({ GameConfig = { NewTurrets = true } }).Catalog
	for _, it in ipairs(on.All) do ok(it.Category ~= "Turret" or it.Act ~= nil, "switch on: %s is out", it.Id) end
	ok(on.Get("PebbleShooter") == nil and on.Old.PebbleShooter ~= nil, "switch on: the old turrets are out (switch_tests.luau)")
	for w = 1, 8 do
		local pool = on.PoolForWorld(w)
		for _, it in ipairs(on.Everything) do
			if it.Act then
				ok((table.find(pool, it) ~= nil) == (it.World == nil or it.World == w), "switch on: %s rolls in its own worlds only (world %d)", it.Id, w)
			end
		end
	end
	-- the crowd factor of a series adds up
	for _, full in ipairs({ 1, 3, 14 }) do
		local sum = 0
		for k = 1, 30 do
			sum += R.NextFactor(k, full)
			ok(near(sum, k * R.Factor(k, full), 1e-9), "NextFactor sums up (%d of %d)", k, full)
		end
	end
end

---------------------------------------------------------------- the purse and the hit limits
section("the purse: a greedy act gets no more than its DPS")
for _, case in ipairs({ { 1, 1 }, { 5, 5 }, { 40, 5 }, { 40, 40 } }) do
	local n, full = case[1], case[2]
	local W = world(item("Greedy", { Every = 0.1, Full = full, Bank = 20 }), { Act = function(t)
		t:Share(t:Seen(), 100)
		for _, m in ipairs(t:Seen()) do t:Hurt(m, 100) end
		t:Blast(V3(0, 0, -20), 60, 100)
		return 0.1
	end })
	local list = crowd(W, n, 1e12)
	local obj = W.Turret1("Greedy", {})
	steps(W, 40)
	local share = lost(list) / W.DpsOf("Greedy") / 41
	ok(share <= 1.25 + 1e-3 and share > 0.7, "greedy, %d monsters (Full %d): %.3f of its DPS", n, full, share)
	ok(near(obj.RunStat.Damage, lost(list), 1e-6), "Run Stats counts what landed (%s, %s)", obj.RunStat.Damage, lost(list))
	clean(W, "greedy")
end
do
	section("hit limits")
	for _, k in ipairs({ { "Normal", {}, 1.5 }, { "Elite", { Elite = "Armored" }, 3 }, { "Boss", { Boss = true }, 6 } }) do
		local W = world(item("Slow", { Every = 10, Bank = 20, Full = 1 }), { Act = function(t)
			local m = t:Pick("First")
			t.Was = t._purse
			t.Paid = t:Hurt(m, 20)
			return 10
		end })
		local m = crowd(W, 1, 1e12, k[2])[1]
		local obj = W.Turret1("Slow", {})
		steps(W, 9)
		m.Health = m.MaxHealth
		local most = 0
		local before = m.Health
		steps(W, 15, function()
			most = math.max(most, before - m.Health)
			before = m.Health
		end)
		ok(near(most / W.DpsOf("Slow"), k[3], 1e-6), "%s: one hit does %.3f s, limit %s", k[1], most / W.DpsOf("Slow"), k[3])
		local t = W.Acts:Get(obj)
		ok(near(t.Was - t.Paid, t.Was - k[3] / 1.25, 1e-6), "%s: what the limit cut off stays in the purse (paid %.2f)", k[1], t.Paid)
		clean(W, "limits")
	end
	-- a blast shares: the same for each, what one can't take goes to the others
	local W = world(item("Blaster", { Every = 5, Bank = 20, Full = 4 }), { Act = function(t)
		if t._purse < 6 then return nil end
		t.N = t:Blast(V3(0, 0, -20), 60, 6)
		return 60
	end })
	local list = crowd(W, 4, 1e12)
	list[5] = W.Spawn({ Health = 1e12, Speed = 0.001, Boss = true, At = V3(0, 0, -30) })
	local obj = W.Turret1("Blaster", {})
	steps(W, 12)
	local d = W.DpsOf("Blaster")
	ok(W.Acts:Get(obj).N == 5, "the blast hits all five")
	ok(near(lost(list) / d, 7.5, 1e-6), "6 s over 5 monsters with Full 4 lands 7.5 s (%.4f)", lost(list) / d)
	for i = 1, 4 do ok(near((1e12 - list[i].Health) / d, 1.5, 1e-6), "each its 1.5 s") end
	clean(W, "blast")
	-- a straight line ends at a wall, unless the turret lobs (D38)
	for _, lob in ipairs({ false, true }) do
		local L = world(item("Lance", { Every = 1, Lob = lob, Full = 1 }), { Act = function(t)
			t.Saw = #t:Seen()
			t:Line(t.Pos, V3(0, t.Pos.Y, -58), 4, 1)
			return 1
		end })
		local front = L.Spawn({ Health = 1e12, Speed = 0.001, At = V3(0, 0, -20) })
		local behind = L.Spawn({ Health = 1e12, Speed = 0.001, At = V3(0, 0, -45) })
		L.Wall({ X = 0, Z = -32, W = 30, H = 14, D = 4 })
		local o = L.Turret1("Lance", {})
		steps(L, 5)
		ok(front.Health < 1e12 and (behind.Health < 1e12) == lob, "a line %s", lob and "over the wall hits both" or "stops at the wall")
		ok(L.Acts:Get(o).Saw == (lob and 2 or 1), "it sees %d", L.Acts:Get(o).Saw)
		clean(L, "line")
	end
	-- overkill hops, and stays under the limits
	local W2 = world(item("Hopper", { Every = 1, Bank = 20, Full = 1 }, { Chance = 2e6 }), { Act = function(t)
		t:Hurt(t:Pick("First"), 1.2)
		return 1
	end })
	local dd = W2.DpsOf("Hopper")
	local weak = crowd(W2, 30, dd * 0.1)
	W2.Turret1("Hopper", {})
	steps(W2, 1.2)
	local dead = 0
	for _, m in ipairs(weak) do if m.Health <= 0 then dead += 1 end end
	ok(dead >= 5, "a Legendary's 1.2 s kills %d weak monsters by hopping on", dead)
	clean(W2, "hops")
end

---------------------------------------------------------------- taking monsters off the lane
section("eaten is a hit, not a kill")
local EATER = { Act = function(t, now)
	for _, m in ipairs(t:Seen()) do
		if not t.Mouth and m.Health > 0 then
			local s = t:Take(m, "Eaten", 5, function(x) t.Out = (t.Out or 0) + 1 t.Mouth = nil t.LastOut = x end)
			if s > 0 then
				t.Mouth, t.Longest = m, math.max(t.Longest or 0, s)
				t:Later(s * 0.5, function()
					if t.Mouth == m then t:Hurt(m, 3) if m.Health <= 0 then t.Mouth = nil end end
				end)
				break -- (the first one may be the boss: on to the next)
			end
		end
	end
	return 0.3
end }
do
	local W = world(item("Eater", { Every = 0.3, Full = 1, Bank = 5 }), EATER)
	local d = W.DpsOf("Eater")
	local list = crowd(W, 12, d * 10)
	local boss = W.Spawn({ Health = d * 100, Boss = true, Speed = 0.001, At = V3(0, 0, -12) })
	local obj = W.Turret1("Eater", {})
	local t
	local where = {}
	for _, m in ipairs(list) do where[m] = m.Ground end
	local goneLong, now0 = {}, W.Clock()
	steps(W, 30, function()
		t = W.Acts:Get(obj)
		for _, m in ipairs(list) do
			if m.Gone then
				goneLong[m] = (goneLong[m] or 0) + DT
				if goneLong[m] > 2.1 then ok(false, "gone for more than 2 s") goneLong[m] = 0 end
				local other = W.Enemy:Damage(m, 1, { Player = W.Player })
				ok(other == false, "nobody else can hurt it in there")
			else
				goneLong[m] = 0
			end
		end
	end)
	ok(boss.Gone == nil and boss.Health == boss.MaxHealth, "the boss is never eaten")
	ok((t.Out or 0) >= 5, "%d came back out", t.Out or 0)
	for i, m in ipairs(list) do
		ok(W.Enemy:IsAlive(m) or m.Health <= 0, "monster %d isn't gone with health left", i)
		if m.Health > 0 then ok((m.Ground - where[m]).Magnitude < 12, "it is back where it was (%.1f studs off)", (m.Ground - where[m]).Magnitude) end
		ok(m.MaxHealth - m.Health < d * 10 or m.Health <= 0, "alive or dead by its health")
	end
	-- the turret goes while it has one in its mouth
	local full
	for _ = 1, 600 do
		W.Step(DT)
		if t.Mouth and t.Mouth.Gone then full = t.Mouth break end
	end
	ok(full ~= nil, "it has one in its mouth")
	W.Remove(obj)
	ok(full and full.Gone == nil and W.Enemy:IsAlive(full) and W.Enemy:GetEnemies()[full.Model] == full, "sold with its mouth full: the monster is back at once")
	-- the run ends with one inside
	local obj2 = W.Turret1("Eater", {})
	for _ = 1, 600 do
		W.Step(DT)
		local t2 = W.Acts:Get(obj2)
		if t2.Mouth and t2.Mouth.Gone then break end
	end
	W.Enemy:ClearAll()
	steps(W, 4)
	ok(W.Enemy:Count() == 0 and W.Enemy:HeldCount() == 0, "the run ends with one inside: nothing is left behind")
	clean(W, "eater")
	-- far too tough for it: nothing dies
	local T = world(item("Eater", { Every = 0.3, Full = 1, Bank = 5 }), EATER, { Seed = 3 })
	local tough = {}
	for i = 1, 40 do tough[i] = T.Spawn({ Health = T.DpsOf("Eater") * 100, Speed = 12, Offset = V3(i % 9 - 4, 0, 0) }) end
	T.Turret1("Eater", {})
	steps(T, 60)
	for i, m in ipairs(tough) do ok(T.Enemy:IsAlive(m) and m.Health > 0, "tough monster %d is alive after a minute", i) end
	clean(T, "tough")
end

---------------------------------------------------------------- and putting them down somewhere else
section("taken here, put down there")
do
	-- takes the nearest one, half of them back early with t:Back
	local CRANE = { Act = function(t)
		local m = t:Pick("Closest")
		if not m then return nil end
		t.N = (t.N or 0) + 1
		local to = m.Ground + V3(0, 0, -14)
		local s, at = t:Take(m, "Lifted", 1.2, { To = to, Over = true, Arc = 6, OnBack = function(x) t.Out = (t.Out or 0) + 1 t.Landed = x.Ground end })
		if s > 0 then
			t.Told, t.From, t.Got = at, m.Ground, (t.Got or 0) + 1
			if t.N % 2 == 0 then
				t:Later(0.4, function()
					t.Early = (t.Early or 0) + (t:Back(m, m.Ground + V3(0, 0, -6)) and 1 or 0)
					ok(t:Back(m) == false, "it can't let go twice")
				end)
			end
		else
			ok(at == nil, "nothing taken, nowhere to come out")
		end
		return 2
	end }
	local W = world(item("Crane", { Every = 2, Full = 1 }), CRANE)
	local list = crowd(W, 6, 1e9)
	local obj = W.Turret1("Crane", {})
	local moved = 0
	steps(W, 20, function()
		local t = W.Acts:Get(obj)
		if t and t.Landed then
			if t.N % 2 == 1 then ok(t.Told and (t.Landed - t.Told).Magnitude < 0.6, "it comes out where the turret was told") end
			moved = math.max(moved, (t.Landed - t.From).Magnitude)
			t.Landed = nil
		end
	end)
	local t = W.Acts:Get(obj)
	ok((t.Got or 0) >= 6 and t.Out >= t.Got - 1, "%d taken, %d came out", t.Got or 0, t.Out or 0)
	ok(moved > 5, "they came out somewhere else (%.1f studs)", moved)
	ok((t.Early or 0) >= 2, "some earlier than it was taken for (%d)", t.Early or 0)
	for i, m in ipairs(list) do ok(W.Enemy:IsAlive(m), "monster %d lives", i) end
	local other = W.Turret1("Crane", { X = 40 })
	local o2 = W.Acts:Get(other)
	for _ = 1, 200 do W.Step(DT) if list[1].Gone or list[2].Gone then break end end
	for _, m in ipairs(list) do if m.Gone and m.Gone.By == obj then ok(o2:Back(m) == false, "another turret can't let it out") end end
	clean(W, "crane")
end

---------------------------------------------------------------- what flies
section("under a flyer, and under one lifted over a castle")
do
	local W = world(item("Still", { Every = 1, Full = 1 }), { Act = function() return nil end })
	W.Wall({ X = 0, Z = -40, W = 30, H = 9, D = 6 })
	local obj = W.Turret1("Still", {})
	steps(W, 0.2)
	local t = W.Acts:Get(obj)
	local fly = W.Spawn({ Flying = true, Size = 0.7, Speed = 0.001, Health = 1e9, At = V3(-20, 0, -20) })
	W.Step(DT)
	local foot = V3(fly.Position.X, 0, fly.Position.Z)
	ok(fly.Position.Y > 8, "it hovers (%.1f up)", fly.Position.Y)
	ok(table.find(t:Near(foot, 1), fly) ~= nil, "what rolls or lands under a flyer reaches it")
	ok(table.find(t:Near(foot + V3(0, fly.Position.Y + 6, 0), 1), fly) == nil, "what goes by well over it doesn't")
	ok(table.find(t:Near(foot + V3(8, 0, 0), 1), fly) == nil, "nor what is beside it")
	-- over a castle it rises (CastleHunt sets Over): EnemyService puts it that much higher, off what is on the ground
	local hovered = fly.Position.Y
	fly.Over = 12
	W.Step(DT)
	foot = V3(fly.Position.X, 0, fly.Position.Z)
	ok(fly.Position.Y > hovered + 10, "over a castle it flies higher (%.1f up)", fly.Position.Y)
	ok(table.find(t:Near(foot, 3), fly) == nil, "nothing on the ground reaches a flyer over a castle")
	ok(table.find(t:Near(foot + V3(0, 12, 0), 1), fly) ~= nil, "what goes by up there does")
	fly.Over = nil
	-- one on foot, thrown across the wall
	local s = W.Spawn({ Speed = 0.001, Health = 1e9, At = V3(0, 0, -30) })
	W.Step(DT)
	W.Enemy:Move(s, V3(0, 0, -52), 14, 1, nil, { Over = true })
	local top, reached = 0, false
	steps(W, 1.2, function()
		top = math.max(top, s.Lift or 0)
		if (s.Lift or 0) > 4 and table.find(t:Near(V3(s.Position.X, 0, s.Position.Z), 2), s) then reached = true end
	end)
	ok(top > 6 and not reached, "thrown over the wall (%.1f up), nothing on the ground reaches it", top)
	clean(W, "flyers")
end

---------------------------------------------------------------- helpers
section("helpers walk out, hit, fall and come home")
do
	local Barracks
	local COOP = { Always = true, Act = function(t, now)
		if not t:Room(t.A.Most) or t.Rest then return nil end
		local shot = t:Shot(t:Budget(1))
		local h = t:Send({ Say = "Run", Speed = 14, Life = t.A.Life or 6, Reach = 0.8, Hearts = t.A.Hearts, Most = t.A.Most, Delay = 0.3,
			OnReach = function(_, m) t:Hurt(m, shot.Total * 0.25, { Shot = shot }) t.Pecks = (t.Pecks or 0) + 1 return 0.4 end,
			OnFall = function(x) t.Fell = (t.Fell or 0) + 1 t:Done(shot) t.FellAt = x.At end,
			OnHome = function(x) t.Came = (t.Came or 0) + 1 t.HomeAt = x.At t:Done(shot) end })
		ok(h ~= nil, "Room said yes, so one goes out")
		t.Sent = (t.Sent or 0) + 1
		return 1
	end }
	local function coop(act, o) return world(item("Coop", act), COOP, o) end
	-- nothing touches them: they peck and come home
	local W = coop({ Most = 4, Life = 4 })
	local list = crowd(W, 6, 1e9)
	local obj = W.Turret1("Coop", { Y = 8, Host = W.Wall({ W = 20, H = 8, D = 6 }) })
	local most, fast, last = 0, 0, {}
	steps(W, 20, function()
		local t = W.Acts:Get(obj)
		most = math.max(most, #t:Helpers())
		for _, h in ipairs(t:Helpers()) do
			if last[h] then fast = math.max(fast, (h.At - last[h]).Magnitude / DT) end
			last[h] = h.At
			ok(h.At.Y == 0, "it walks on the ground")
		end
	end)
	local t = W.Acts:Get(obj)
	ok(most == 4, "at most as many as it wants (%d)", most)
	ok(fast < 14 * 2.1 and fast > 10, "they walk at their speed (%.1f)", fast)
	ok((t.Pecks or 0) > 20 and (t.Came or 0) >= 6 and not t.Fell, "%d pecks, %d came home", t.Pecks or 0, t.Came or 0)
	ok(t.HomeAt and (t.HomeAt - t:Edge(t.Front)).Magnitude < 1, "home is where they came down")
	ok(t._purse <= t._bank, "the purse holds")
	-- it goes: they go too, and nothing runs on
	W.Remove(obj)
	ok(#t:Helpers() == 0, "sold: they are gone")
	local pecks = t.Pecks
	steps(W, 2)
	ok(t.Pecks == pecks, "and don't hit any more")
	clean(W, "coop")
	-- monsters that touch them: they fall
	W = coop({ Most = 4, Hearts = 0.6, Life = 20 }, { Seed = 2 })
	crowd(W, 10, 1e9)
	obj = W.Turret1("Coop", {})
	steps(W, 12)
	t = W.Acts:Get(obj)
	ok((t.Fell or 0) >= 4 and (t.FellAt - V3(0, 0, -20)).Magnitude < 24, "%d fell among the monsters", t.Fell or 0)
	-- a wall between: they stay on their side
	W = coop({ Most = 4, Life = 6 }, { Seed = 3 })
	crowd(W, 10, 1e9)
	W.Wall({ Z = -12, W = 80, H = 8, D = 2 })
	obj = W.Turret1("Coop", { Y = 20 })
	local through = 0
	steps(W, 10, function() for _, h in ipairs(W.Acts:Get(obj):Helpers()) do if h.At.Z < -11 then through += 1 end end end)
	ok(through == 0, "none walks through a building")
	clean(W, "coop behind a wall")
	-- the soldiers' caps
	W = coop({ Most = 8, Life = 60 }, { Seed = 4 })
	Barracks = W.req("ReplicatedStorage/Shared/Data/Barracks")
	local Helpers = W.req("ServerScriptService/Services/TurretHelpers")
	local soldiers = 0
	Helpers.Soldiers = function() return soldiers, soldiers end
	crowd(W, 10, 1e9)
	local a = W.Turret1("Coop", {})
	steps(W, 12)
	ok(#W.Acts:Get(a):Helpers() == 8, "alone it gets all it wants (%d)", #W.Acts:Get(a):Helpers())
	ok(Helpers.Weight(W.Player) == 4, "8 count as 4 soldiers (%s)", tostring((Helpers.Weight(W.Player))))
	soldiers = Barracks.MaxPerPlayer
	local b = W.Turret1("Coop", { X = 12 })
	steps(W, 12)
	ok(#W.Acts:Get(b):Helpers() == 2, "with the soldiers' cap full: two, never fewer (%d)", #W.Acts:Get(b):Helpers())
	clean(W, "caps")
end

---------------------------------------------------------------- onlookers
section("is anybody looking")
do
	local W = world(item("Shy", {}), { Always = true, Act = function() return 1 end })
	local obj = W.Turret1("Shy", {})
	steps(W, 0.5)
	local t = W.Acts:Get(obj)
	local spot, V = V3(0, 0, -20), W.V3
	-- (the player stands at Z 60; harness: his character faces +Z, away from it)
	ok(not t:Watched(spot, 1), "his back is turned")
	ok(t:Watched(V(0, 0, 100), 1), "without a camera his face counts")
	W.Look(V(0, 20, 80), spot)
	ok(t:Watched(spot, 1), "his camera looks there")
	ok(not t:Watched(V(0, 0, 200), 1), "and not behind him")
	W.Look(V(0, 20, 80), V(0, 20, 200))
	ok(not t:Watched(spot, 1), "he looked away")
	W.Look(V(0, 20, 80), spot)
	steps(W, 2.3)
	ok(not t:Watched(spot, 1), "an old report doesn't count for ever: his face again")
	-- what a client may not say
	for _, bad in ipairs({ { "x", V(0, 0, -1), 50 }, { V(0, 20, 80), V(0, 0, -9), 50 }, { V(0, 20, 80), V(0, 0, -1), 0 / 0 }, { V(0 / 0, 0, 0), V(0, 0, -1), 50 }, { V(0, 20, 80), nil, 50 }, {} }) do
		W.LookRaw(table.unpack(bad, 1, 3))
	end
	ok(not t:Watched(spot, 1), "nonsense is ignored")
	W.Look(V(0, 300, -20), spot)
	ok(not t:Watched(spot, 1), "a camera far from its character doesn't count")
	W.Look(V(0, 20, 80), spot, 400)
	ok(not t:Watched(V(0, 0, 100), 1), "nobody sees all round himself")
	steps(W, 1.1)
	for _ = 1, 100 do W.Look(V(0, 20, 80), V(0, 20, 200)) end
	W.Look(V(0, 20, 80), spot)
	ok(not t:Watched(spot, 1), "a flood is cut off")
	steps(W, 14)
	clean(W, "onlookers")
end

---------------------------------------------------------------- fire and water
section("fire and water")
do
	local W = world(item("Fire", { Every = 60, Full = 1, Bank = 5 }), { Act = function(t)
		if t._purse < 4 then return nil end
		t.Lit = {}
		for i, m in ipairs(t:Seen()) do t.Lit[i] = t:Burn(m, 1, 3) end
		return 60
	end }, { GameConfig = { Combos = false } }) -- (with them the purse pays for it: combo_tests.luau)
	local list = crowd(W, 2, 1e12)
	W.Spawn({ Health = 1e9, Speed = 0.001, At = V3(0, 0, -55) })
	local obj = W.Turret1("Fire", {})
	steps(W, 5)
	local d = W.DpsOf("Fire")
	ok(list[1].Model:GetAttribute("BurnUntil") ~= nil, "clients see it burn")
	steps(W, 4)
	ok(near(lost({ list[1] }) / d, 1.25, 1e-6), "a fire of 1 s does its 1 s x1.25 (%.3f)", lost({ list[1] }) / d)
	local t = W.Acts:Get(obj)
	-- soaked: put out, the rest comes back, can't be lit again; lightning hits twice as hard
	t._purse = 5
	ok(t:Burn(list[2], 2, 4) == true and near(t._purse, 3, 1e-6), "2 s taken from the purse for it")
	local h = list[2].Health
	t:Soak(list[2], 3)
	ok(near(t._purse, 5, 1e-6), "put out before it hurt: all of it comes back (%.2f)", t._purse)
	ok(list[2].Model:GetAttribute("BurnUntil") == nil and list[2].Model:GetAttribute("SoakUntil") ~= nil, "wet, not burning")
	ok(t:Burn(list[2], 1, 2) == false, "a wet one doesn't burn")
	t:Hurt(list[2], 0.4, { Kind = "Lightning" })
	ok(near((h - list[2].Health) / d, 1, 1e-6), "0.4 s of lightning on a wet one: 0.4 x1.25 x2 = 1 s (%.3f)", (h - list[2].Health) / d)
	h = list[2].Health
	t:Hurt(list[2], 2, { Kind = "Lightning" })
	ok(near((h - list[2].Health) / d, 1.5, 1e-6), "and never over the hit limit")
	clean(W, "fire")
end

---------------------------------------------------------------- manning, traits, height
section("the gunner, traits, height")
do
	local function counter() return { Act = function(t)
		t.Acts = (t.Acts or 0) + 1
		local m, at = t:Pick("First")
		t.At = at
		if m then t:Hurt(m, 1) elseif at then t:Blast(at, 6, 1) end
		return 1
	end } end
	local W = world(item("Gun", { Every = 1, Full = 1, Bank = 3 }), counter())
	local list = crowd(W, 30, 1e12)
	local obj = W.Turret1("Gun", {})
	steps(W, 20)
	local t = W.Acts:Get(obj)
	local d = W.DpsOf("Gun")
	ok(t.Acts >= 19 and t.Acts <= 21, "acts once a second (%d in 20 s)", t.Acts)
	ok(near(lost(list) / d / 20, 1.25, 0.08), "alone %.2f of its DPS", lost(list) / d / 20)
	local shots, aim = 0, V3(8, 0, -28)
	local man = { Firing = false, FireRateMult = 1.5, DamageMult = 1.5, Pick = function() return nil, aim end, OnShot = function(_, s) shots += s.Hits end }
	W.Turret:SetManned(obj, man)
	t.Acts = 0
	steps(W, 5)
	ok(t.Acts == 0, "waits while the gunner doesn't fire (%d)", t.Acts)
	man.Firing = true
	steps(W, 1)
	t.Acts = 0
	local before = lost(list)
	steps(W, 20)
	ok(t.Acts >= 29 and t.Acts <= 31, "manned: 1.5x as often (%d in 20 s)", t.Acts)
	ok(near((lost(list) - before) / d / 20, 1.25 * 2.25, 0.08), "manned: 2.25x the damage (%.2f)", (lost(list) - before) / d / 20)
	ok(t.At == aim and shots > 30, "it goes where the gunner aims, and the hitmarker counts (%d)", shots)
	ok(t:Manned() == aim, "t:Manned() is the aim")
	W.Turret:SetManned(obj, nil)
	steps(W, 1)
	ok(t:Manned() == nil, "nobody on it")
	-- a trait and a mutation
	local sw = W.Turret1("Gun", { Trait = "Swift", Mutation = "Golden", X = 3 })
	steps(W, 1)
	local ts = W.Acts:Get(sw)
	ok(near(ts.Dps, sw.Stats.Damage * sw.Stats.FireRate, 1e-9) and ts.Dps > d * 2, "Golden and Swift count (x%.2f)", ts.Dps / d)
	ts.Acts = 0
	steps(W, 20)
	ok(near(ts.Acts, 20 * sw.Stats.FireRate, 0.06), "Swift acts %.1f times in 20 s (%d)", 20 * sw.Stats.FireRate, ts.Acts)
	-- Explosive (the new turrets have no Splash): +10% damage, blasts 30% wider
	local ex = W.Turret1("Gun", { Trait = "Explosive", X = 6 })
	steps(W, 1)
	local te = W.Acts:Get(ex)
	ok(near(te.Dps, d * 1.1, 1e-9), "Explosive: 1.1x the DPS")
	local mid = W.V3(0, 0, -60)
	local m1 = W.Spawn({ Health = 1e9, At = W.V3(12, 0, -60), Speed = 0 })
	W.Step(DT)
	local edge = (m1.Position - mid).Magnitude - (m1.Radius or 2)
	ok(t:Blast(mid, edge / 1.15, 0.1) == 0 and te:Blast(mid, edge / 1.15, 0.1) == 1, "Explosive: its blast reaches 1.3x as far")
	W.Enemy:Despawn(m1)
	clean(W, "gunner")

	-- where it stands
	local H2 = world(item("High", { Height = true }), { Act = function() return nil end })
	local function at(o)
		local x = H2.Turret1("High", o)
		H2.Step(DT)
		return H2.Acts:Get(x), x
	end
	local g = at({ X = 100 })
	ok(near(g.Height, 0) and near(g.Obj.Model:GetAttribute("DpsFactor"), 0.8), "on the ground: 0 studs, x0.8")
	local tall = H2.Wall({ X = 0, Z = 0, W = 30, H = 24, D = 10 })
	local roof = at({ X = 0, Y = 24, Host = tall, Slot = 1 })
	ok(near(roof.Height, 24) and near(roof.Obj.Model:GetAttribute("DpsFactor") or 0, 1.25), "on a 24 stud wall: %.1f studs, x1.25", roof.Height)
	ok(roof:Edge(V3(0, 0, -1)).Z < -5 and roof:Edge(V3(0, 0, -1)).Y == 0, "it drops things in front of the wall (%s)", roof:Edge(V3(0, 0, -1)).Z)
	ok(roof:Edge(V3(1, 0, 0)).X > 15, "or beside it")
	local side = at({ X = 0, Y = 12, Z = -7.5, Host = tall, Mount = { Face = "Front", U = 0, V = 12 } })
	ok(near(side.Height, 12) and near(side._height, 1.025), "on the side of the wall, 12 up: %.1f studs, x%.3f", side.Height, side._height)
	ok(side.Foot.Z == -7.5 and side.Foot.Y == 12, "its foot is on the wall's side")
	local low = H2.Wall({ X = 60, Z = 0, W = 20, H = 8, D = 20 })
	local up = H2.Wall({ X = 60, Z = 0, W = 8, H = 8, D = 8, BaseY = 8 })
	up.Host = nil
	local stack = at({ X = 60, Y = 16, Host = up, Slot = 1 })
	ok(near(stack.Height, 16) and stack:Edge(V3(0, 0, -1)).Z < -10, "on a stack: past the wide piece under it (%.1f studs, edge %.1f)", stack.Height, stack:Edge(V3(0, 0, -1)).Z)
	-- bounces: its own building doesn't count, another wall does
	local other = H2.Wall({ X = 0, Z = -40, W = 30, H = 10, D = 4 })
	H2.Step(DT) steps(H2, 0.5)
	local p, n = roof:Bounce(V3(0, 2, -8), V3(0, 0, -1), 100)
	ok(p and near(p.Z, -38, 1e-3) and near(n.Z, 1), "a flat throw meets the wall at -38 (%s)", p and p.Z)
	ok(roof:Bounce(V3(0, 12, -8), V3(0, 0, -1), 100) == nil, "over it, nothing")
	ok(roof:Bounce(V3(0, 2, 0), V3(0, 0, 1), 100) == nil, "its own building doesn't stop it")
	local way = roof:Path(V3(0, 0, -8), V3(0, 0, -1), 40, 1, 1)
	ok(#way == 3 and near(way[2].Z, -37, 0.01) and way[3].Z > way[2].Z, "a path bounces back off it (%d corners)", #way)
	local AP = H2.req("ReplicatedStorage/Shared/Util/ActPath")
	ok(near(AP.Length(way), 40, 0.01), "and stays 40 studs long (%.2f)", AP.Length(way))
	ok((AP.At(way, 29) - way[2]).Magnitude < 0.2 and (AP.At(way, 99) - way[3]).Magnitude < 1e-6, "At walks along it")
	other.Dead = false
	low.Dead = false
	H2.Remove(other)
	steps(H2, 0.5)
	ok(roof:Bounce(V3(0, 2, -8), V3(0, 0, -1), 100) == nil, "the wall is gone: nothing to bounce off")
	clean(H2, "height")
end

---------------------------------------------------------------- waves, saving, Coins
section("waves, saves, Coins")
do
	local log = {}
	local act = { Start = function(t) t.Fat = 0 end, Act = function() return 1 end,
		WaveStart = function(t, n) table.insert(log, "start" .. n) t.Fat += 1 t:Grow(t.Fat / 4) end, WaveEnd = function(_, n) table.insert(log, "end" .. n) end,
		Save = function(t) return { Fat = t.Fat } end, Load = function(t, s) t.Fat = s.Fat t:Grow(t.Fat / 4) end, Stop = function() table.insert(log, "stop") end }
	local W = world(item("Pig", { Grow = true }), act)
	W.RunState:SetAttribute("WaveLive", false)
	local obj = W.Turret1("Pig", {})
	local t = W.Acts:Get(obj)
	steps(W, 0.5)
	ok(near(obj.Model:GetAttribute("DpsFactor"), 0.8) and near(t.Dps, W.DpsOf("Pig") * 0.8), "a grower starts at x0.8")
	for i = 1, 4 do
		W.RunState:SetAttribute("Wave", 25 + i)
		W.RunState:SetAttribute("WaveLive", true)
		steps(W, 0.2)
		W.RunState:SetAttribute("WaveLive", false)
	end
	ok(table.concat(log, " ") == "start26 end26 start27 end27 start28 end28 start29 end29", "WaveStart and WaveEnd: %s", table.concat(log, " "))
	ok(t.Waves == 4 and (obj.Model:GetAttribute("DpsFactor") or 1) == 1.25, "full grown after 4 waves: x%s", obj.Model:GetAttribute("DpsFactor"))
	ok(obj.Entry.Act and obj.Entry.Act.W == 4 and obj.Entry.Act.S.Fat == 4, "kept in its entry")
	local entry = obj.Entry
	W.Remove(obj)
	ok(log[#log] == "stop", "Stop when it goes")
	-- moved, fallen or out of a checkpoint: a new model with the kept entry
	local again = W.Turret1("Pig", { Entry = entry })
	steps(W, 0.1)
	ok(W.Acts:Get(again).Waves == 4 and W.Acts:Get(again).Fat == 4 and again.Model:GetAttribute("DpsFactor") == 1.25, "moved: as grown as before")
	ok(near(W.Acts:Get(again)._purse, 1, 0.01), "but moving it doesn't fill its purse (%.2f)", W.Acts:Get(again)._purse)
	local fresh = W.Turret1("Pig", {})
	steps(W, 0.1)
	ok(W.Acts:Get(fresh).Waves == 0 and fresh.Model:GetAttribute("DpsFactor") == 0.8, "out of the bag: it starts again")
	-- placed in the middle of a wave: the wave counts
	W.RunState:SetAttribute("WaveLive", true)
	local mid = W.Turret1("Pig", {})
	steps(W, 0.1)
	ok(W.Acts:Get(mid).Fat == 1, "placed in the middle of a wave it gets its WaveStart")
	for _ = 1, 5 do
		steps(W, 0.1)
		local e = mid.Entry
		W.Remove(mid)
		mid = W.Turret1("Pig", { Entry = e })
	end
	steps(W, 0.1)
	ok(W.Acts:Get(mid).Fat == 1 and W.Acts:Get(mid).Waves == 1, "moving it five times in that wave doesn't make it grow (%d)", W.Acts:Get(mid).Fat)
	-- the admin tool: ten waves older, only the admin's own
	local n = W.Acts:Age(mid.Owner, 10)
	steps(W, 0.1)
	ok(n >= 1 and W.Acts:Get(mid).Waves == 11 and mid.Model:GetAttribute("DpsFactor") == 1.25 and mid.Entry.Act.W == 11, "ten waves older (%d)", W.Acts:Get(mid).Waves)
	ok(W.Acts:Age({ Name = "Somebody else" }, 10) == 0 and W.Acts:Get(mid).Waves == 11, "not somebody else's")
	clean(W, "waves")

	local W3 = world(item("Bank", {}), { Act = function() return 1 end }, { More = { { item("Bank2", {}), { Act = function() return 1 end } } } })
	local o3, o4, o5 = W3.Turret1("Bank", {}), W3.Turret1("Bank", { X = 5 }), W3.Turret1("Bank2", { X = 10 })
	local CBW = W3.req("ReplicatedStorage/Shared/Util/CoinsByWave")
	local Worlds = W3.req("ReplicatedStorage/Shared/Data/Worlds")
	local kills = CBW.Wave(Worlds.List[1], 25)
	local one = W3.Acts:Get(o3):Coins(1)
	ok(one >= 0 and one < kills * 0.1, "one monster's worth: %d Coins (the wave pays %d)", one, kills)
	W3.Acts:Get(o3):Coins(1e6)
	W3.Acts:Get(o4):Coins(1e6)
	local sum = 0
	for _, c in ipairs(W3.Coins) do sum += c.Amount end
	ok(near(sum, kills * 0.1, 0.02), "two of a kind together pay at most a tenth of the wave: %d of %d", sum, kills)
	ok(W3.Acts:Get(o5):Coins(1e6) > 0, "another kind has its own tenth")
	W3.RunState:SetAttribute("Wave", 26)
	ok(W3.Acts:Get(o3):Coins(1) > 0 and W3.Coins[1].FromKill == false, "and a new wave a new one")
	-- sold and placed again it isn't a new one; many small ones add up to no more than the tenth; a second player has their own
	local function tenth(n)
		table.clear(W3.Coins)
		W3.RunState:SetAttribute("WaveLive", false)
		W3.RunState:SetAttribute("Wave", n)
		W3.RunState:SetAttribute("WaveLive", true)
		return CBW.Wave(Worlds.List[1], n) * 0.1
	end
	local function paid(who)
		local s = 0
		for _, c in ipairs(W3.Coins) do if not who or c.Player == who then s += c.Amount end end
		return s
	end
	for _, n in ipairs({ 1, 10, 60, 99 }) do
		local most = tenth(n)
		for _ = 1, 6 do
			for _ = 1, 400 do W3.Acts:Get(o3):Coins(0.6) W3.Acts:Get(o4):Coins(2) end
			local entry = o3.Entry
			W3.Remove(o3)
			o3 = W3.Turret1(o4.Item.Id, { X = -8, Entry = entry })
		end
		ok(paid() <= most + 1 and paid() > most * 0.6, "wave %d: 4800 small finds and 6 sales pay %d of %.1f", n, paid(), most)
	end
	local most = tenth(60)
	W3.Acts:Get(o3):Coins(1e6)
	local had = paid()
	most = tenth(60)
	W3.Acts:Get(o3):Coins(1e6)
	ok(had > most * 0.9 and near(paid(), had, 1e-9), "the same wave number in another run has its own tenth (%d, %d)", had, paid())
	local other = H.rbx.Make("Player", "Friend")
	rawset(other, "UserId", 2)
	W3.Acts:Get(o4).Owner = other
	W3.Acts:Get(o4):Coins(1e6)
	ok(near(paid(other), had, 1e-9) and near(paid(W3.Player), had, 1e-9), "each player has their own tenth (%d)", paid(other))
	clean(W3, "coins")

	-- what a full bag deletes: oldest first, only the owner's, only so many
	local a = W3.Acts:Get(o3)
	a.Owner, W3.Acts:Get(o5).Owner = W3.Player, other
	ok(a:Junk() == nil, "nothing deleted: nothing to throw")
	for i = 1, 20 do W3.Acts:Junk(W3.Player, "item" .. i) end
	ok(W3.Acts:Get(o5):Junk() == nil, "a friend's junk isn't mine")
	ok(a:Junk() == "item9" and a:Junk() == "item10", "the last 12, oldest first")
	for _ = 1, 10 do a:Junk() end
	ok(a:Junk() == nil, "each only once")

	-- the junk cannon: what it is only changes its looks and bounces, never what it does
	local done = {}
	for _, bag in ipairs({ {}, { "RockGoat" }, { "StoneKeep" }, { "SnowballRoller" }, { "HotPotato" }, { "NoSuchItem" } }) do
		local W4 = H.World({ Wave = 25, Seed = 3, Player = V3(0, 3, 60), GameConfig = { NewTurrets = true } })
		local sorts = {}
		W4.rbx.OnSend = function(name, _, l)
			for _, msg in ipairs(name == "TurretShow" and l or {}) do if msg[2] == "Fire" then sorts[msg[3]] = true end end
		end
		W4.StartTurrets()
		W4.Turret1("JunkCannon", { X = 0, Z = 0 })
		local mobs = crowd(W4, 40, 1e12)
		steps(W4, 20, function() if #bag > 0 then W4.Acts:Junk(W4.Player, bag[1]) end end)
		local st = W4.Catalog.Get("JunkCannon").Stats
		local d = lost(mobs) / 20 / (st.Damage * st.FireRate)
		table.insert(done, d)
		local names = {}
		for k in pairs(sorts) do table.insert(names, k) end
		table.sort(names)
		table.insert(done, table.concat(names, " "))
		W4.rbx.OnSend = nil
		clean(W4, "junk cannon")
	end
	local want = { "Boot Clock Pan", "Pebble", "Block", "Cog", "Bomb", "Boot Clock Pan" }
	for i, name in ipairs(want) do
		ok(done[i * 2] == name, "junk %d is %s (%s)", i, name, tostring(done[i * 2]))
		ok(near(done[i * 2 - 1], done[1], 0.03), "%s does as much as the others (%.2f, %.2f)", name, done[i * 2 - 1], done[1])
	end
end

---------------------------------------------------------------- shows
section("show messages")
do
	local chatty = { Act = function(t)
		for _ = 1, 4 do t:Show("Spam", V3(1, 2, 3), t:Seen(), "hello", nil, 1.5) end
		return 0.1
	end }
	local W = world(item("Chatty", { Every = 0.1 }), chatty)
	crowd(W, 30, 1e12)
	local got, frames, per = 0, 0, {}
	H.rbx.OnSend = function(remote, stamp, list)
		if remote ~= "TurretShow" then return end
		frames += 1
		local size = 9
		for _, m in ipairs(list) do
			got += 1
			per[m[1]] = (per[m[1]] or 0) + 1
			ok(type(m[1]) == "number" and m[2] == "Spam", "id and name")
			ok(#m[4] <= 12 and m[4][1].Name ~= nil and m[4][1].Data == nil, "a list of at most 12 Models")
			ok(m[6] == false and m[7] == 1.5, "nil arrives as false")
			size += 11 + 4 + 5 + 13 + (3 + 10 * #m[4]) + 7 + 2 + 9
		end
		ok(size <= 800, "a batch of %d bytes", size)
		ok(type(stamp) == "number", "server time first")
	end
	for i = 1, 12 do W.Turret1("Chatty", { X = i * 4 - 24 }) end
	steps(W, 10)
	ok(got > 100, "%d messages in %d batches", got, frames)
	for id, n in pairs(per) do ok(n <= 15 * 11, "turret %d: %d messages in 10 s", id, n) end
	local sent = 0
	H.rbx.OnSend = function(remote) if remote == "TurretShow" then sent += 1 end end
	rawset(W.Root, "Position", V3(0, 3, 900))
	steps(W, 0.5)
	sent = 0
	steps(W, 2)
	ok(sent == 0, "nobody within 600 studs: nothing is sent (%d)", sent)
	H.rbx.OnSend = nil
	clean(W, "shows")
end

---------------------------------------------------------------- the example in TURRET-BUILD.md "Writing an act"
section("the example in the contract")
do
	local doc = require("@lune/fs").readFile("docs/design-review/castle/TURRET-BUILD.md")
	local code = doc:match("```lua\n(.-)```")
	local pop = require("@lune/luau").load(code, { debugName = "Popgun" })()
	local W = world(item("Popgun", { Every = 1.2, Blast = 7, Fly = 0.6 }), pop)
	local list = crowd(W, 20, 1e12)
	local obj = W.Turret1("Popgun", {})
	steps(W, 40)
	local share = lost(list) / W.DpsOf("Popgun") / 41
	ok(share >= 0.75 and share <= 1.25, "it runs and does %.2f of its DPS", share)
	ok(W.Acts:Get(obj) ~= nil, "and keeps running")
	clean(W, "example")
end

---------------------------------------------------------------- the real ones
-- What the bench doesn't try: a gunner on it, the side of a wall, bought faster and better, moved and sold in the middle of its act,
-- monsters that die at a touch, nobody there.
section("every real turret: manned, on a wall's side, moved, sold")
do
	local ids = {}
	for _, it in ipairs(H.World().Catalog.Everything) do if it.Act then table.insert(ids, it.Id) end end
	table.sort(ids)
	for n, id in ipairs(ids) do
		local function fresh(o)
			local W = H.World({ Wave = 25, Seed = n + (o and o.Seed or 0), Player = V3(0, 3, 60) })
			W.StartTurrets()
			local wall = W.Wall({ X = 0, Z = 3, W = 30, H = 12, D = 6 })
			return W, wall
		end
		local function all(W, list, what, sell)
			if sell then W.Remove(sell) end
			steps(W, 2.6) -- (whoever was away is back)
			for _, m in ipairs(list) do ok(not W.Enemy:IsAlive(m) or not m.Gone, "%s, %s: nobody stays away", id, what) end
			clean(W, id .. ", " .. what)
		end

		-- a gunner who aims at the ground beside the crowd, then into it
		local W, wall = fresh()
		local dps = W.Catalog.Get(id).Stats.Damage * W.Catalog.Get(id).Stats.FireRate
		local list = crowd(W, 30, dps * 1e4)
		local obj = W.Turret1(id, { Z = 3, Y = 12, Host = wall, Slot = 1 })
		steps(W, 0.2)
		local aim = V3(14, 0, -45)
		local man = { Firing = true, FireRateMult = 1.5, DamageMult = 1.5, Pick = function() return nil, aim end, OnShot = function() end }
		W.Turret:SetManned(obj, man)
		steps(W, 5)
		aim = V3(0, 1.5, -24)
		local was, home = lost(list), {}
		for _, m in ipairs(list) do home[m] = m.Ground end
		for _ = 1, 7 do -- (these can't walk: whoever was thrown aside goes back to where the gunner aims)
			steps(W, 2)
			for m, at in pairs(home) do if not m.Gone and not m.Knock then m.Ground = at end end
		end
		local share = (lost(list) - was) / dps / 14
		ok(share > 0.7 and share < 2.25 * 1.25 * 1.25 * 1.25, "%s manned does %.2f of its DPS", id, share)
		W.Turret:SetManned(obj, nil)
		all(W, list, "manned", obj)

		-- on the side of the wall, Golden and Swift, monsters that die at a touch and new ones
		W, wall = fresh({ Seed = 100 })
		list = crowd(W, 20, dps * 0.05)
		obj = W.Turret1(id, { Z = -2, Y = 5, Host = wall, Mount = { Face = "Front", U = 0, V = 5 }, Trait = "Swift", Mutation = "Golden" })
		steps(W, 8)
		for _, m in ipairs(crowd(W, 20, dps * 0.05)) do table.insert(list, m) end
		steps(W, 14)
		local dead = 0
		for _, m in ipairs(list) do if not W.Enemy:IsAlive(m) then dead += 1 end end
		ok(dead >= 12, "%s on a wall's side kills %d of 40 weak ones in 22 s", id, dead)
		all(W, list, "weak ones", obj)

		-- moved again and again, at any moment of its act, then sold
		W, wall = fresh({ Seed = 200 })
		list = crowd(W, 20, dps * 1e4)
		obj = W.Turret1(id, { Z = 3, Y = 12, Host = wall, Slot = 1 })
		for i = 1, 12 do
			steps(W, 0.4 + 0.27 * i)
			local entry = obj.Entry
			W.Remove(obj)
			obj = W.Turret1(id, { Z = 3, Y = 12, Host = wall, Slot = 1, Entry = entry })
		end
		steps(W, 1.7)
		W.Remove(obj)
		was = lost(list)
		all(W, list, "moved and sold")
		ok(lost(list) - was < dps * 3, "%s: sold, it stops", id)
	end
end

---------------------------------------------------------------- an act that breaks
section("errors stay where they are")
do
	local W = world(item("Broken", {}), { Start = function() error("start") end, Act = function() error("act") end, Step = function(t) return t.Nothing.Here end,
		WaveStart = function() error("wave") end, Stop = function() error("stop") end, Save = function() error("save") end },
		{ More = { { item("Fine", {}), { Act = function(t) t.Acts = (t.Acts or 0) + 1 return 1 end } }, { item("NoAct", {}), { Act = function() return "soon" end } } } })
	crowd(W, 3, 1e9)
	local bad, fine = W.Turret1("Broken", {}), W.Turret1("Fine", { X = 5 })
	W.Turret1("NoAct", { X = 9 })
	steps(W, 10)
	ok(W.Acts:Get(fine).Acts >= 9, "the others go on (%d)", W.Acts:Get(fine).Acts)
	W.Remove(bad)
	local n, most = 0, 0
	for _, c in pairs(W.Warnings) do n += 1 most = math.max(most, c) end
	ok(n >= 5 and most == 1, "each error is reported once (%d kinds, at most %d times)", n, most)
	ok(next(H.rbx.Errors) == nil, "and none gets out")
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
