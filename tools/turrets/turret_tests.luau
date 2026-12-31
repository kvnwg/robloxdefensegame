--!nocheck
-- turret_tests.luau: what a player does with a real new turret, on the real engine (harness.luau): man it and aim, let go, sell it
-- in the middle of anything, move it, end the run under it. bench.luau measures its damage; act_tests.luau tests the rules.
--   lune run tools/turrets/turret_tests.luau [Id ...]      from the repo root; no ids: every new turret that is built
local process = require("@lune/process")
local fs = require("@lune/fs")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local STAY = { TheFisherman = 6, FlyingSaucer = 6 } -- (2.3 s from his cast till it falls; a trip of the saucer takes 2 to 3)
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end

local function world(seed)
	local W = H.World({ Wave = 25, Seed = seed, Player = V3(0, 3, 60), GameConfig = { NewTurrets = true } })
	W.StartTurrets()
	return W, W.Wall({ X = 0, Z = 0, W = 60, H = 12, D = 10 })
end
local function steps(W, seconds) for _ = 1, math.floor(seconds / DT + 0.5) do W.Step(DT) end end
local function group(W, x, z, health)
	local out = {}
	for i = 1, 9 do out[i] = W.Spawn({ Health = health, Speed = 0.001, At = V3(x + (i % 3 - 1) * 2.5, 0, z + (i // 4 - 1) * 2.5) }) end
	return out
end
local function lost(list)
	local n = 0
	for _, m in ipairs(list) do n += m.MaxHealth - math.max(m.Health, 0) end
	return n
end
local function clean(W, id, what)
	local p = W.Problems()
	ok(#p == 0, "%s, %s: %s", id, what, table.concat(p, " | "))
end
-- nobody is left stopped, hidden or in the air once it is gone
local function free(W, id, what)
	steps(W, 4)
	local gone = 0
	for _, m in pairs(W.Enemy:GetEnemies()) do if m.Gone then gone += 1 end end
	ok(gone == 0 and W.Enemy:HeldCount() == 0, "%s, %s: %d hidden and %d held monsters are left behind", id, what, gone, W.Enemy:HeldCount())
	clean(W, id, what)
end

local function check(id)
	local before = failed
	local W, wall = world(1)
	local item = W.Catalog.Get(id)
	local dps, on = item.Stats.Damage * item.Stats.FireRate, { Y = 12, Host = wall, Slot = 1 }
	local mounts = table.concat(item.Mounts, " ")
	ok(mounts:find("Ground") and mounts:find("Roof") and mounts:find("Wall"), "%s goes on the ground, roofs and wall sides (%s)", id, mounts)

	-- the gunner: it hurts what they point at, not the crowd beside it
	local far = -5 - math.min(item.Act.Range * 0.45, 20)
	-- (a fresh crowd every 2 s: some of them get scared off or thrown back; later for a turret that has one in its hands for longer)
	local stay, age = STAY[id] or 2, 0
	local groups, gone = {}, { 0, 0 }
	local function total(i) return gone[i] + lost(groups[i]) end
	local function fresh()
		for i = 1, 2 do
			gone[i] += groups[i] and lost(groups[i]) or 0
			for _, m in ipairs(groups[i] or {}) do W.Enemy:Despawn(m) end
			groups[i] = group(W, i == 1 and 15 or -15, far, dps * 1e6)
		end
	end
	local function both() return total(1) + total(2) end
	local function fight(seconds)
		for _ = 1, seconds, 2 do
			if age <= 0 then fresh() age = stay end
			steps(W, 2)
			age -= 2
		end
	end
	fresh()
	local obj = W.Turret1(id, on)
	W.Step(DT)
	local aim = V3(15, 1, far)
	local man = { Firing = true, FireRateMult = 1.5, DamageMult = 1.5, Pick = function() return nil, aim end, OnShot = function() end }
	W.Turret:SetManned(obj, man)
	for i = 1, 2 do
		aim = V3(i == 1 and 15 or -15, 1, far)
		fight(6) -- (what was on its way still lands where it was aimed before)
		local a, b = total(i), total(3 - i)
		fight(14)
		a, b = total(i) - a, total(3 - i) - b
		ok(a > dps * 14 * 1.1, "%s, manned, aim %d: only %.2f of its DPS where the gunner points", id, i, a / dps / 14)
		ok(a > b * 4, "%s, manned, aim %d: %.0f%% of it goes to the others", id, i, 100 * b / math.max(a + b, 1e-9))
	end
	man.Firing = false
	fight(6)
	local still = both()
	fight(6)
	ok(both() - still < dps * 0.2, "%s, the gunner lets go: it still does %.2f of its DPS", id, (both() - still) / dps / 6)
	W.Turret:SetManned(obj, nil)
	fight(8)
	ok(both() - still > dps * 2, "%s, nobody on it: it goes on by itself", id)
	-- moved to the ground with its entry: it carries on
	local entry = obj.Entry
	W.Remove(obj)
	still = both()
	fight(4)
	obj = W.Turret1(id, { X = 0, Z = -12, Entry = entry })
	fight(8)
	ok(both() - still > dps * 2, "%s, moved: it goes on", id)
	W.Remove(obj)
	free(W, id, "manned and moved")

	-- sold in the middle of anything, monsters walking all round it
	W, wall = world(2)
	on.Host = wall
	local next_ = 0
	local function walk(seconds)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			next_ += DT
			if next_ > 0.3 then
				next_ = 0
				if W.Enemy:Count() < 60 then W.Spawn({ Health = dps * 4, Offset = V3(math.random(-10, 10), 0, 0) }) end
			end
			W.Step(DT)
		end
	end
	walk(6)
	for i = 1, 24 do
		local o = W.Turret1(id, on)
		walk(0.4 + i * 0.23)
		W.Remove(o)
		walk(0.2)
	end
	free(W, id, "sold 24 times")
	-- the monsters go from under it (the run ends), and then it goes too
	for i = 1, 6 do
		local o = W.Turret1(id, on)
		walk(2 + i * 0.6)
		W.Enemy:ClearAll()
		steps(W, i * 0.4)
		W.Remove(o)
	end
	free(W, id, "the run ends")
	print(("%-16s %s"):format(id, failed == before and "ok" or "FAIL"))
end

local ids = process.args
if #ids == 0 then
	ids = {}
	for _, f in ipairs(fs.readDir("src/ReplicatedStorage/Shared/Turrets")) do table.insert(ids, (f:gsub("%.lua$", ""))) end
	table.sort(ids)
end
-- an act keeps its own things in t: a name the engine already uses for a function (t:Ride, t:Take, ...) would hide that function
local taken = {}
for name in fs.readFile("src/ServerScriptService/Services/TurretActs.lua"):gmatch("function %a+:(%u%a*)") do taken[name] = true end
for _, id in ipairs(ids) do
	for name in fs.readFile("src/ServerScriptService/Services/Acts/" .. id .. ".lua"):gmatch("%f[%w]t%.(%u%a*)%s*[,=][^=]") do
		ok(not taken[name], "%s: t.%s is a function of the engine, call it something else", id, name)
	end
end
for _, id in ipairs(ids) do check(id) end
print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed > 0 and 1 or 0)
