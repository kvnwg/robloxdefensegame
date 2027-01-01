--!nocheck
-- combo_bench.luau: what a combo is worth (Services.Combos; aims: docs/design-review/castle/COMBOS.md part 6). The same turret fights the same
-- hordes with GameConfig.Combos on and off, beside the one that brings the coat (that one hurts nobody, it only does its thing).
--   lune run tools/turrets/combo_bench.luau <giver> <taker> [-s<seeds>] [-v]     from the repo root
--   lune run tools/turrets/combo_bench.luau all [-s<seeds>] [-f<from which>]    the list below
--   giver: also a special room that serves the taker (Kitchen, Forge, Windmill: the real Services.CastleRooms), and several with + between
--   them (Forge+Windmill, Kitchen+Tar); rooms = every room with every turret it serves
--   lune run tools/turrets/combo_bench.luau boss [<giver> <taker>] [-s<seeds>]      one boss of wave 90 that doesn't die, 60 s in the turret's reach with its
--   crowd round it: how long it stands and how far it is moved, with the giver and without. A combo may not make that more
--   WeatherJar:Thunder = what its player chose (Act.Ask). giver: a turret, or Tar, Water, Ice: a room that puts its coat on whoever is before the wall (part 2 of the plan)
-- For wall heights 0, 8 and 24: bench.luau's horde. Limits: at least 1.1 times and at most 1.3 (two combos 1.6) on average; monsters are not
-- held, slowed or moved more than without (a tenth more is luck). A room by itself: 1.1 to 1.3 (one that serves a single turret must be worth it).
local process = require("@lune/process")
local H = require("./harness")
local DT = 1 / 30
local ROOMS = { Tar = { "Tarred", 9, 10 }, Water = { "Wet", 6, 16 }, Ice = { "Frosted", 7, 16 } } -- coat, every so many seconds, studs before the wall
-- giver, taker, how much more at most (nil: 1.3)
local LIST = {
	{ "SnowballRoller", "LogRoller" }, { "SnowballRoller", "RockGoat" }, { "SnowballRoller", "GiantYoYo" }, { "SnowballRoller", "Mousetrap" },
	{ "Ice", "LogRoller" }, { "Ice", "RockGoat" }, { "Ice", "FrogKing" }, { "SnowGlobe", "MoonWinch" },
	{ "Tar", "GiantToaster" }, { "Tar", "HotPotato" },
	{ "GiantToaster", "TubeMan" }, { "GiantToaster", "PopcornPot" }, { "GiantToaster", "ChickenCoop" }, { "GiantToaster", "HotPotato" }, { "GiantToaster", "SpringGlove" },
	{ "Water", "WeatherJar:Thunder" },
	-- rooms and a pair
	{ "Kitchen+Ice", "RockGoat", 1.6 }, { "Forge+Ice", "LogRoller", 1.6 }, { "Forge+Kitchen+Ice", "RockGoat", 1.6 }, { "Windmill+GiantToaster", "TubeMan", 1.6 },
	{ "Forge+Windmill+GiantToaster", "PopcornPot", 1.6 }, { "Kitchen+GiantToaster", "ChickenCoop", 1.6 }, { "Windmill+Water", "WeatherJar:Thunder", 1.6 },
}
local SPECIAL = { Kitchen = "TimberShack", Forge = "ClayBrickWall", Windmill = "LogHut" } -- (which item it is)
local seeds, verbose, who, first = 2, false, {}, 1
for _, a in ipairs(process.args) do
	if a:sub(1, 2) == "-s" then seeds = tonumber(a:sub(3)) elseif a:sub(1, 2) == "-f" then first = tonumber(a:sub(3)) elseif a == "-v" then verbose = true else table.insert(who, a) end
end

local function run(giver, taker, height, seed, on)
	local answer
	taker, answer = taker:match("^(%a+):?(%a*)$")
	local W = H.World({ Wave = 25, Seed = seed, Player = H.rbx.Vector3.new(0, 3, 60), GameConfig = { Combos = on } })
	local V3 = W.V3
	W.StartTurrets()
	local item = assert(W.Catalog.Get(taker), "no turret " .. taker)
	local dps = item.Stats.Damage * item.Stats.FireRate
	local wall = W.Wall({ X = 0, Z = height > 0 and 0 or 12, W = 60, H = math.max(height, 8), D = 10 })
	local host = height > 0 and wall or nil
	local obj = W.Turret1(taker, { X = 0, Z = 0, Y = height, Host = host, Slot = host and 1 or nil })
	if answer ~= "" then assert(W.Acts:Ask(obj.Owner, obj.Id, answer)) end
	local coats, special = {}, {}
	for name in giver:gmatch("[^+]+") do
		if ROOMS[name] then
			table.insert(coats, { Name = name, Due = 0, table.unpack(ROOMS[name]) })
		elseif SPECIAL[name] then
			table.insert(special, name)
		else
			W.Turret1(name, { X = 11, Z = 0, Y = height, Host = host, Slot = host and 2 or nil })
		end
	end
	W.Step(DT)
	local t = W.Acts:Get(obj)
	local Castle = on and #special > 0 and W.req("ServerScriptService/Services/CastleRooms")
	if Castle then
		local list = {}
		local D = W.req("ReplicatedStorage/Shared/Data/CastleRooms")
		for i, name in ipairs(special) do list[i] = { Id = i, Kind = name, R = D.Rooms[name], Item = SPECIAL[name], Serves = { obj }, Next = 0 } end
		Castle:Use(list)
	end
	local Combos = W.req("ServerScriptService/Services/Combos")
	local R = { Real = 0, Due = t._purse * dps, Held = 0, Alive = 0, Moved = 0, Through = 0, By = {} }
	local damage, move = W.Enemy.Damage, W.Enemy.Move
	function W.Enemy:Damage(m, amount, source)
		if not source or source.Taker ~= obj then return false, 0 end
		local before = m.Health
		local a, b = damage(self, m, amount, source)
		R.Real += before - math.max(m.Health, 0)
		return a, b
	end
	function W.Enemy:Move(...)
		local studs, secs = move(self, ...)
		R.Moved += studs or 0
		return studs, secs
	end
	local plan = {}
	for i = 1, 300 do table.insert(plan, { At = (i - 1) * 0.15, Health = dps * 1.5 }) end
	for i = 1, 10 do table.insert(plan, { At = i * 4, Health = dps * 12, Size = 2 }) end
	table.insert(plan, { At = 20, Health = dps * 40, Size = 4, Boss = true, Speed = 9 })
	table.sort(plan, function(a, b) return a.At < b.At end)
	local start, at, known, stood = W.Clock(), 1, {}, {}
	while W.Clock() - start < 75 do
		local now = W.Clock() - start
		while plan[at] and plan[at].At <= now do
			local p = plan[at]
			at += 1
			known[W.Spawn({ Health = p.Health, Size = p.Size, Boss = p.Boss, Speed = p.Speed, Offset = V3((at * 37 % 21) - 10, 0, 0) })] = true
		end
		for _, room in ipairs(on and coats or {}) do
			if now >= room.Due then
				room.Due = now + room[2]
				for m in pairs(known) do
					if m.Health > 0 and not m.Gone and m.Ground.Z > -5 - room[3] then
						if room[1] == "Wet" then t:Soak(m, 5) else Combos.Coat(t, m, room[1]) end
						m.CoatBy = room.Name
					end
				end
			end
		end
		if Castle then Castle:Step(W.Clock()) end
		W.Step(DT)
		for m in pairs(known) do
			if not W.Enemy:IsAlive(m) then
				known[m] = nil
			else
				R.Alive += DT
				if m.Held then R.Held += DT end
				if not m.Gone and m.Ground.Z > -14 then
					stood[m] = (stood[m] or 0) + DT
					if stood[m] > (m.Data.IsBoss and 20 or 7) then
						R.Through += 1
						known[m] = nil
						W.Enemy:Despawn(m)
					end
				end
			end
		end
		if #t._list > 0 then R.Due += t.Dps * DT end
		if at > #plan and next(known) == nil then break end
	end
	R.Share = R.Real / R.Due
	R.HeldShare = R.Held / math.max(R.Alive, 1e-6)
	local c = t._combo
	if c then
		R.Extra, R.Own = c.Extra, c.Own
		for k, v in pairs(c.By) do R.By[k] = v end
	end
	for _, p in ipairs(W.Problems()) do error(p) end
	return R
end

local bad = 0
local function pair(giver, taker, most)
	local sum = { On = 0, Off = 0, HOn = 0, HOff = 0, MOn = 0, MOff = 0, Extra = 0, Own = 0 }
	local rows, by = {}, {}
	for _, h in ipairs({ 0, 8, 24 }) do
		local a, b = 0, 0
		for s = 1, seeds do
			local on, off = run(giver, taker, h, s, true), run(giver, taker, h, s, false)
			a += on.Share
			b += off.Share
			sum.HOn += on.HeldShare
			sum.HOff += off.HeldShare
			sum.MOn += on.Moved
			sum.MOff += off.Moved
			sum.Extra += on.Extra or 0
			sum.Own += on.Own or 0
			for k, v in pairs(on.By) do by[k] = (by[k] or 0) + v end
		end
		sum.On += a
		sum.Off += b
		table.insert(rows, ("%.2f"):format(a / b))
		if verbose then print(("    wall %2d: %.2f of its DPS with, %.2f without"):format(h, a / seeds, b / seeds)) end
	end
	local n = seeds * 3
	local x = sum.On / sum.Off
	local ok = x >= 1.1 and x <= (most or 1.3) + 0.02
	local grit = sum.HOn <= sum.HOff * 1.1 + 0.005 * n and sum.MOn <= sum.MOff * 1.1 + 5 * n
	if not ok or not grit then bad += 1 end
	local what = {}
	for k, v in pairs(by) do table.insert(what, ("%s %.0f%%"):format(k, 100 * v / math.max(sum.Extra, 1e-9))) end
	print(("%s %-15s + %-15s x%.2f (wall 0, 8, 24: %s)  extra %.2f of its own  %s  held %.1f%% (%.1f%% without), moved %.0f (%.0f) studs%s"):format(ok and "ok  " or "LOOK", giver, taker, x,
		table.concat(rows, " "), sum.Extra / math.max(sum.Own, 1e-9), table.concat(what, ", "), 100 * sum.HOn / n, 100 * sum.HOff / n, sum.MOn / n, sum.MOff / n, grit and "" or "  GRIT?"))
end

---------------------------------------------------------------- a boss of wave 90
local BOSS = { { "Kitchen", "BossOnALeash" }, { "Kitchen", "BananaMonkey" }, { "Kitchen", "TwoDoors" }, { "Kitchen", "GiantCat" }, { "Kitchen", "FrogKing" }, { "Kitchen", "MonsterFlinger" },
	{ "Kitchen", "HungryChest" }, { "Forge", "SpringGlove" }, { "Forge", "LogRoller" }, { "Windmill", "TornadoJar" }, { "Windmill", "TubeMan" } }
local function bossRun(giver, taker, seed, on)
	local W = H.World({ Wave = 90, Seed = seed, Player = H.rbx.Vector3.new(0, 3, 60), GameConfig = { Combos = on } })
	local V3 = W.V3
	W.StartTurrets()
	local item = assert(W.Catalog.Get(taker), "no turret " .. taker)
	local dps = item.Stats.Damage * item.Stats.FireRate
	local host = W.Wall({ X = 0, Z = 0, W = 60, H = 12, D = 10 })
	local obj = W.Turret1(taker, { X = 0, Z = 0, Y = 12, Host = host, Slot = 1 })
	local coats, special = {}, {}
	for name in giver:gmatch("[^+]+") do
		if ROOMS[name] then table.insert(coats, { Name = name, Due = 0, table.unpack(ROOMS[name]) }) else table.insert(special, name) end
	end
	W.Step(DT)
	local t = W.Acts:Get(obj)
	local Castle = on and #special > 0 and W.req("ServerScriptService/Services/CastleRooms")
	if Castle then
		local list = {}
		local D = W.req("ReplicatedStorage/Shared/Data/CastleRooms")
		for i, name in ipairs(special) do list[i] = { Id = i, Kind = name, R = D.Rooms[name], Item = SPECIAL[name], Serves = { obj }, Next = 0 } end
		Castle:Use(list)
	end
	local Combos = W.req("ServerScriptService/Services/Combos")
	local R = { Stood = 0, Held = 0, Moved = 0, Lured = 0, Goes = 0 }
	local move = W.Enemy.Move
	local boss = W.Spawn({ Health = 1e30, Size = 4, Boss = true, Speed = 9, Offset = V3(0, 0, 0) })
	function W.Enemy:Move(m, ...)
		local studs, secs = move(self, m, ...)
		if m == boss then R.Moved += studs or 0 end
		return studs, secs
	end
	local act = t._act.Act
	t._act = setmetatable({ Act = function(...) R.Goes += 1 return act(...) end }, { __index = t._act })
	local known, next1, from = {}, 0, nil
	local start = W.Clock()
	while W.Clock() - start < 120 do
		local now = W.Clock()
		if now >= next1 then -- (its crowd)
			next1 = now + 0.4
			known[W.Spawn({ Health = dps * 2, Size = 1, Offset = V3((now * 37 % 21) - 10, 0, 0) })] = true
		end
		for _, room in ipairs(on and coats or {}) do
			if now >= room.Due then
				room.Due = now + room[2]
				for m in pairs(W.Enemy:GetEnemies()) do
					local e = W.Enemy:GetEnemies()[m]
					if e.Health > 0 and not e.Gone and e.Ground.Z > -5 - room[3] then
						if room[1] == "Wet" then t:Soak(e, 5) else Combos.Coat(t, e, room[1]) end
					end
				end
			end
		end
		if Castle then Castle:Step(now) end
		W.Step(DT)
		if not from and (boss.Position - t.Pos).Magnitude <= t.Range then from = W.Clock() end
		if from then
			if W.Clock() - from > 60 then break end
			if boss.Knock or now < (boss.HoldUntil or 0) then R.Held += DT end
			if boss.Knock or now < (boss.HoldUntil or 0) or now < (boss.StopUntil or 0) then R.Stood += DT end
			if now < (boss.LureUntil or 0) then R.Lured += DT end
		end
		for m in pairs(known) do
			if not W.Enemy:IsAlive(m) then known[m] = nil elseif m.Ground.Z > -14 then
				known[m] = nil
				W.Enemy:Despawn(m)
			end
		end
	end
	for _, p in ipairs(W.Problems()) do error(p) end
	return R
end
local function bossPair(giver, taker)
	local a, b = {}, {}
	for s = 1, seeds do
		for k, v in pairs(bossRun(giver, taker, s, true)) do a[k] = (a[k] or 0) + v / seeds end
		for k, v in pairs(bossRun(giver, taker, s, false)) do b[k] = (b[k] or 0) + v / seeds end
	end
	local ok = a.Stood <= b.Stood + 0.5 and a.Held <= b.Held + 0.35 and a.Moved <= b.Moved + 1 and a.Lured <= b.Lured + 0.5
	if not ok then bad += 1 end
	print(("%s boss: %-15s + %-15s stands %.1f s of 60 (%.1f without), held %.2f (%.2f), moved %.0f studs (%.0f), lured %.1f (%.1f); %.0f goes (%.0f)"):format(ok and "ok  " or "LOOK", giver, taker,
		a.Stood, b.Stood, a.Held, b.Held, a.Moved, b.Moved, a.Lured, b.Lured, a.Goes, b.Goes))
end
if who[1] == "boss" then
	if who[2] then bossPair(who[2], (assert(who[3], "and a taker"))) else for i = first, #BOSS do bossPair(BOSS[i][1], BOSS[i][2]) end end
elseif who[1] == "all" then
	for i = first, #LIST do pair(LIST[i][1], LIST[i][2], LIST[i][3]) end
elseif who[1] == "rooms" then
	local Data = H.World({}).req("ReplicatedStorage/Shared/Data/Combos")
	local GOES = { Kitchen = "Eats", Forge = "Solid", Windmill = "Light" }
	for _, name in ipairs({ "Kitchen", "Forge", "Windmill" }) do
		if not who[2] or who[2] == name then
			local list = {}
			for id, T in pairs(Data.Turrets) do if table.find(T.Goes, GOES[name]) then table.insert(list, id) end end
			table.sort(list)
			for i = first, #list do pair(name, list[i]) end
		end
	end
else
	pair(assert(who[1], "a giver"), (assert(who[2], "and a taker")), who[1]:find("+", 1, true) and 1.6 or nil)
end
print(bad == 0 and "all within the aims" or bad .. " to look at")
