--!nocheck
-- combo_bench.luau: what a combo is worth (Services.Combos; aims: docs/design-review/castle/COMBOS.md part 6). The same turret fights the same
-- hordes with GameConfig.Combos on and off, beside the one that brings the coat (that one hurts nobody, it only does its thing).
--   lune run tools/turrets/combo_bench.luau <giver> <taker> [-s<seeds>] [-w<wave>] [-v]     from the repo root
--   lune run tools/turrets/combo_bench.luau all [-s<seeds>] [-f<from which>]    the list below
--   giver: also a special room that serves the taker (Kitchen, Forge, Windmill: the real Services.CastleRooms), and several with + between
--   them (Forge+Windmill, Kitchen+Tar); rooms = every room with every turret it serves
--   WeatherJar:Thunder = what its player chose (Act.Ask). giver: a turret, or Tar, Water, Ice: a room that puts its coat on whoever is before the wall (part 2 of the plan)
-- For wall heights 0, 8 and 24: bench.luau's horde. Limits: at least 1.1 times and at most 1.3 (two combos 1.6) on average; monsters are not
-- held, slowed or moved more than without (a tenth more is luck); what one monster got of both at most, against what Data.Grit allows it in its
-- life, is the last number (-w: Grit is tighter from wave 50 on). A room by itself: 1.1 to 1.3 (one that serves a single turret must be worth it).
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
local seeds, verbose, who, first, wave = 2, false, {}, 1, 25
for _, a in ipairs(process.args) do
	if a:sub(1, 2) == "-s" then seeds = tonumber(a:sub(3)) elseif a:sub(1, 2) == "-f" then first = tonumber(a:sub(3)) elseif a:match("^%-w%d") then wave = tonumber(a:sub(3)) elseif a == "-v" then verbose = true else table.insert(who, a) end
end

local function run(giver, taker, height, seed, on)
	local answer
	taker, answer = taker:match("^(%a+):?(%a*)$")
	local W = H.World({ Wave = wave, Seed = seed, Player = H.rbx.Vector3.new(0, 3, 60), GameConfig = { Combos = on } })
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
	local G, studsOf, heldOf, lives = W.req("ReplicatedStorage/Shared/Data/Grit"), {}, {}, {}
	R.Most = 0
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
		local m = ...
		if type(m) == "table" then studsOf[m] = (studsOf[m] or 0) + (studs or 0) end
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
				lives[m] = (lives[m] or 0) + DT
				heldOf[m] = (heldOf[m] or 0) + (m.Held and DT or 0)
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
	local late = math.clamp((wave - G.Ramp.From) / (G.Ramp.To - G.Ramp.From), 0, 1)
	for m, life in pairs(lives) do
		local cost = m.Data.IsBoss and G.Cost.Boss or G.Cost.Normal
		for of, k in pairs({ [heldOf] = G.Hold, [studsOf] = G.Move }) do
			local may = (k.Full + (k.Refill.Early + (k.Refill.Late - k.Refill.Early) * late) * life) / cost
			R.Most = math.max(R.Most, (of[m] or 0) / may)
		end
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
	local sum = { On = 0, Off = 0, HOn = 0, HOff = 0, MOn = 0, MOff = 0, Extra = 0, Own = 0, TOn = 0, TOff = 0, MostOn = 0, MostOff = 0 }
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
			sum.TOn += on.Through
			sum.TOff += off.Through
			sum.MostOn, sum.MostOff = math.max(sum.MostOn, on.Most), math.max(sum.MostOff, off.Most)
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
	print(("%s %-15s + %-15s x%.2f (wall 0, 8, 24: %s)  extra %.2f of its own  %s  held %.1f%% (%.1f%% without), moved %.0f (%.0f) studs, %.0f (%.0f) got to the wall, %.0f%% (%.0f%%) of its Grit at most%s"):format(ok and "ok  " or "LOOK", giver, taker, x,
		table.concat(rows, " "), sum.Extra / math.max(sum.Own, 1e-9), table.concat(what, ", "), 100 * sum.HOn / n, 100 * sum.HOff / n, sum.MOn / n, sum.MOff / n, sum.TOn / n, sum.TOff / n, 100 * sum.MostOn, 100 * sum.MostOff, grit and "" or "  GRIT?"))
end
if who[1] == "all" then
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
