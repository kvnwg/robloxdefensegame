--!nocheck
-- castle_bench.luau: is there one best castle? (docs/design-review/castle/COMBOS.md part 7.) Three castles with an idea of their own, and one
-- that wants everything at once, fight the same horde with six turrets each, all of the same odds (the same DPS), with GameConfig.Combos on and off.
--   lune run tools/turrets/castle_bench.luau [-s<seeds>] [-f<from which>] [-big] [<name> ...]      from the repo root
--       names: Crag, Gate, Yard, All; without one: all four.  -big: late in the game, seven or eight rooms instead of three
-- Said for each: how much of its turrets' DPS comes down with combos and without, the two against each other, what the combos paid, who got
-- through. Aims: at least 1.1 times as much as without, never over 1.6, and no castle's combos are worth over 10% more than another's.
-- Pretend: boxes for the castle's parts; whom a room serves is written down here (three each: Epic rooms).
local process = require("@lune/process")
local H = require("./harness")
local DT, SECONDS, DPS = 1 / 30, 60, 1e5
-- Walls = { x, z, wide, high, deep }; Turrets = { id, on which wall, x and z from its middle, what its player chose }; Rooms = { kind, on
-- which wall, whom it serves } (a coat room: its front)
local CASTLES = {
	{ Name = "Crag", Title = "The High Crag", -- narrow and very tall
		Walls = { { -12, 0, 9, 36, 9 }, { 0, 0, 9, 48, 9 }, { 12, 0, 9, 36, 9 } },
		Turrets = { { "RockGoat", 1, -2, -2 }, { "LogRoller", 1, 2, 2 }, { "TheFisherman", 2, -2, -2 }, { "GiantCat", 2, 2, 2 }, { "MoonWinch", 3, -2, 2 }, { "FrogKing", 3, 2, -2 } },
		Rooms = { { "Kitchen", 2, { 1, 3, 4 } }, { "IceHouse", 2 }, { "IceHouse", 1 } },
		Big = { { "Kitchen", 2, { 1, 3, 4 } }, { "Kitchen", 3, { 6 } }, { "Forge", 1, { 1, 2 } }, { "Observatory", 3, { 5 } }, { "IceHouse", 1 }, { "IceHouse", 2 }, { "IceHouse", 3 } } },
	{ Name = "Gate", Title = "The Hot Gate", -- one long low wall
		Walls = { { 0, 0, 60, 12, 9 } },
		Turrets = { { "GiantToaster", 1, -24, 0 }, { "PopcornPot", 1, -15, 0 }, { "PartyCake", 1, -6, 0 }, { "DragonEgg", 1, 6, 0 }, { "TubeMan", 1, 15, 0 }, { "BabyVolcano", 1, 24, 0 } },
		Rooms = { { "TarKettle", 1 }, { "Forge", 1, { 2, 4 } }, { "Windmill", 1, { 2, 5 } } },
		Big = { { "TarKettle", 1, nil, 0 }, { "TarKettle", 1, nil, -20 }, { "TarKettle", 1, nil, 20 }, { "Forge", 1, { 2, 4 } }, { "Windmill", 1, { 2, 5 } }, { "Kitchen", 1, { 3, 4 } }, { "StormSpire", 1, { 1 } } } },
	{ Name = "Yard", Title = "The Storm Yard", -- low towers round an open yard
		Walls = { { -14, 0, 9, 12, 9 }, { 0, 0, 9, 12, 9 }, { 14, 0, 9, 12, 9 }, { -14, 18, 9, 12, 9 }, { 0, 14, 9, 24, 9 }, { 14, 18, 9, 12, 9 } },
		Turrets = { { "GiantToaster", 1, 0, 0 }, { "GiantBathtub", 2, 0, 0 }, { "PinballCannon", 3, 0, 0 }, { "GhostTrain", 4, 0, 0 }, { "WeatherJar", 5, 0, 0, "Thunder" }, { "FlyingSaucer", 6, 0, 0 } },
		Rooms = { { "StormSpire", 5, { 1, 3, 6 } }, { "WaterSpout", 1 }, { "WaterSpout", 3 } },
		Big = { { "StormSpire", 5, { 1, 3, 6 } }, { "StormSpire", 4, { 2, 4 } }, { "WaterSpout", 1 }, { "WaterSpout", 2 }, { "WaterSpout", 3 }, { "Forge", 3, { 3, 4 } }, { "Observatory", 6, { 5, 6 } }, { "Windmill", 5, { 5 } } } },
	{ Name = "All", Title = "Everything at once", -- one of each of the eight, and turrets that go with most of them
		Walls = { { 0, 0, 60, 24, 9 } },
		Turrets = { { "RockGoat", 1, -24, 0 }, { "PopcornPot", 1, -15, 0 }, { "GhostTrain", 1, -6, 0 }, { "DragonEgg", 1, 6, 0 }, { "GenieLamp", 1, 15, 0 }, { "StarBear", 1, 24, 0 } },
		Rooms = { { "Kitchen", 1, { 1, 4, 6 } }, { "Forge", 1, { 1, 2, 3 } }, { "Windmill", 1, { 2 } }, { "StormSpire", 1, { 3, 5 } }, { "Observatory", 1, { 5, 6 } },
			{ "WaterSpout", 1, nil, -20 }, { "IceHouse", 1, nil, 0 }, { "TarKettle", 1, nil, 20 } } },
}
local ITEM = { Kitchen = "TimberShack", Forge = "ClayBrickWall", Windmill = "LogHut", StormSpire = "WatchtowerPost", Observatory = "AuroraDeck", WaterSpout = "StoneKeep", IceHouse = "IceBlockFort", TarKettle = "IronGateBarricade" }
local seeds, first, only, big = 1, 1, {}, false
for _, a in ipairs(process.args) do
	if a:sub(1, 2) == "-s" then seeds = tonumber(a:sub(3)) elseif a:sub(1, 2) == "-f" then first = tonumber(a:sub(3)) elseif a == "-big" then big = true else only[a] = true end
end

local function run(C, seed, on)
	local W = H.World({ Wave = 60, Seed = seed, Player = H.rbx.Vector3.new(0, 3, 60), GameConfig = { Combos = on } })
	local V3, CF = W.V3, H.rbx.CFrame
	W.StartTurrets()
	local walls, turrets, list = {}, {}, {}
	for i, w in ipairs(C.Walls) do walls[i] = W.Wall({ X = w[1], Z = w[2], W = w[3], H = w[4], D = w[5] }) end
	for i, t in ipairs(C.Turrets) do
		local w = C.Walls[t[2]]
		local obj = W.Turret1(t[1], { X = w[1] + t[3], Z = w[2] + t[4], Y = w[4], Host = walls[t[2]], Slot = i, Dps = DPS })
		if t[5] then assert(W.Acts:Ask(obj.Owner, obj.Id, t[5])) end
		turrets[i] = obj
	end
	local D, B = W.req("ReplicatedStorage/Shared/Data/CastleRooms"), W.req("ReplicatedStorage/Shared/Data/CastleParts")
	for i, r in ipairs(big and C.Big or C.Rooms) do
		local R, w, serves = D.Rooms[r[1]], C.Walls[r[2]], {}
		for k, n in ipairs(r[3] or {}) do
			assert(table.find(W.req("ReplicatedStorage/Shared/Data/Combos").Turrets[C.Turrets[n][1]].Goes, R.Goes), C.Turrets[n][1] .. " has nothing of a " .. r[1])
			serves[k] = turrets[n]
		end
		local wide = B.Build.Shapes[R.Shape].Cells[1] * B.Cube
		list[i] = { Id = i, Kind = r[1], R = R, Item = ITEM[r[1]], Serves = serves, Next = 0,
			Wets = R.Coat and { { Side = 1, CFrame = CF.new(w[1] + (r[4] or 0), 0, w[2] - w[5] / 2 - R.Out / 2), Size = V3(wide + R.Spread * 2, R.High * 2, R.Out) } } or nil }
	end
	local Castle = on and W.req("ServerScriptService/Services/CastleRooms")
	if Castle then Castle:Use(list) end
	W.Step(DT)
	local R = { Real = 0, Due = 0, Through = 0, Extra = 0, Own = 0, Each = {}, By = {} }
	local acts, index = {}, {}
	for i, obj in ipairs(turrets) do acts[i], index[obj], R.Each[i] = W.Acts:Get(obj), i, 0 end
	local damage = W.Enemy.Damage
	function W.Enemy:Damage(m, amount, source)
		local before = m.Health
		local a, b = damage(self, m, amount, source)
		local i = source and index[source.Taker]
		if i then
			local real = before - math.max(m.Health, 0)
			R.Real += real
			R.Each[i] += real
		end
		return a, b
	end
	-- more than six turrets can kill, so that none runs out of monsters: small ones, a big one now and then, a boss
	local plan = {}
	for i = 1, SECONDS / 0.18 do table.insert(plan, { At = (i - 1) * 0.18, Health = DPS * 5 }) end
	for i = 1, SECONDS / 4 do table.insert(plan, { At = i * 4, Health = DPS * 40, Size = 2 }) end
	table.insert(plan, { At = 20, Health = DPS * 150, Size = 4, Boss = true, Speed = 9 })
	table.sort(plan, function(a, b) return a.At < b.At end)
	local start, at, known, stood, fighting = W.Clock(), 1, {}, {}, nil
	while true do
		local now = W.Clock() - start
		while plan[at] and plan[at].At <= now do
			local p = plan[at]
			at += 1
			known[W.Spawn({ Health = p.Health, Size = p.Size, Boss = p.Boss, Speed = p.Speed, Offset = V3((at * 37 % 41) - 20, 0, 0) })] = true
		end
		if Castle then Castle:Step(W.Clock()) end
		W.Step(DT)
		for m in pairs(known) do
			if not W.Enemy:IsAlive(m) then
				known[m] = nil
			elseif not m.Gone and m.Ground.Z > -14 then
				stood[m] = (stood[m] or 0) + DT
				if stood[m] > (m.Data.IsBoss and 20 or 7) then
					R.Through += 1
					known[m] = nil
					W.Enemy:Despawn(m)
				end
			end
		end
		for _, t in ipairs(acts) do if #t._list > 0 then fighting = fighting or now end end
		if fighting then
			if now - fighting > SECONDS - 10 then break end
			R.Due += DPS * #acts * DT
		end
	end
	local purse = W.req("ReplicatedStorage/Shared/Data/Combos").Purse
	for _, t in ipairs(acts) do
		local c = t._combo
		if c then
			assert(c.Extra <= purse.Start + purse.Rate * purse.Most * c.Own + 1e-6, "more than the purse can ever hold")
			R.Extra += c.Extra
			R.Own += c.Own
			for k, v in pairs(c.By) do R.By[k] = (R.By[k] or 0) + v end
		end
	end
	for _, p in ipairs(W.Problems()) do error(p) end
	return R
end

local worth, whole, plain, bad = {}, {}, {}, 0 -- (of the three: with against without; what comes down with; without)
for i = first, #CASTLES do
	local C = CASTLES[i]
	if next(only) and not only[C.Name] then continue end
	local on, off, through, gone, extra, own, by = 0, 0, 0, 0, 0, 0, {}
	local each, without = table.create(#C.Turrets, 0), table.create(#C.Turrets, 0)
	for s = 1, seeds do
		local a, b = run(C, s, true), run(C, s, false)
		on += a.Real / a.Due / seeds
		off += b.Real / b.Due / seeds
		through += a.Through / seeds
		gone += b.Through / seeds
		extra += a.Extra
		own += a.Own
		for k, v in pairs(a.By) do by[k] = (by[k] or 0) + v end
		for k in ipairs(each) do
			each[k] += a.Each[k]
			without[k] += b.Each[k]
		end
	end
	local x = on / off
	if x < 1.1 or x > 1.62 then bad += 1 end
	if C.Name ~= "All" then
		table.insert(worth, x)
		table.insert(whole, on)
		table.insert(plain, off)
	end
	local what, whom = {}, {}
	for k, v in pairs(by) do table.insert(what, { k, v }) end
	table.sort(what, function(a, b) return a[2] > b[2] end)
	for k, w in ipairs(what) do what[k] = ("%s %.0f%%"):format(w[1], 100 * w[2] / extra) end
	for k, t in ipairs(C.Turrets) do whom[k] = ("%s %.2f"):format(t[1], each[k] / math.max(without[k], 1e-9)) end
	print(("%-20s x%.2f   %.2f of its DPS with, %.2f without; the purse paid %.2f of their own; through %.0f (%.0f)"):format(C.Title, x, on, off, extra / math.max(own, 1e-9), through, gone))
	print("    " .. table.concat(what, ", "))
	print("    " .. table.concat(whom, ", "))
end
if #worth == 3 then
	local lo, hi = math.min(table.unpack(worth)), math.max(table.unpack(worth))
	print(("the three: the best is worth %.0f%% more than the least%s"):format(100 * (hi / lo - 1), hi / lo > 1.1 and "  LOOK" or ""))
	if hi / lo > 1.1 then bad += 1 end
	local function apart(l) return 100 * (math.max(table.unpack(l)) / math.min(table.unpack(l)) - 1) end
	print(("    of their turrets' DPS the best brings down %.0f%% more than the least with combos, %.0f%% more without"):format(apart(whole), apart(plain)))
end
print(bad == 0 and "all within the aims" or bad .. " to look at")
