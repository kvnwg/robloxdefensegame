--!nocheck
-- act_share.luau: what a turret really gets done in a wave as the game sends it, for the balance model (MODEL.md "New turrets").
-- It runs the game's own EnemyService, TurretService, TurretActs and acts (tools/turrets/harness.luau): groups of 4 every
-- SpawnInterval from one to four sides (neighbours, as GameConfig.Sides opens them), the Rush (Horde.Rush), never more than `alive` at once, monsters of mixed health and size, one in ten flying,
-- and the turret (or several) on an 8 stud building in the middle. Run from the repo root:
--   lune run tools/balance/act_share.luau <new|old|Id,Id,...> [sides=4] [health=0.02,0.07,0.25,1,4] [n=1] [alive=300] [boss] [seconds=36] [with=Id,Id] [flood]
-- alive: how many stand there at once, the pile. A wave that is only just held is there within half a minute and then stands at the base
-- (tools/waves/arrival.luau "held"), half of it on average, at most MaxAlive; what a turret hits hangs on that far more than on the sides.
-- Health is in seconds of the odds' DPS (Util.TurretRules.Dps without Soft), the same for an old and a new turret of the same odds. One
-- JSON line a turret and health: Share = health it took a second / that DPS, Kills = kills a second, Alive = the most alive at once, Near = how many
-- were in its reach on average, Soft = the cut of a turret that holds or moves monsters (in its Share already), Crowd = how many others stand within 7 studs of a monster on foot in its reach, Fliers = how many of the monsters left at the end fly. boss: one lone boss instead (Boss = the share).
-- with: these stand there too (a turret that copies or replays the others); only what the measured one does counts, Others = what the
-- rest do, in the same DPS.
-- flood: new monsters come at the edge of its reach the moment there is room, so nothing but the turret limits how many it kills (for the
-- weak monsters a strong turret kills as they walk in).
-- It counts from 8 s after the first ones are in reach. A turret that grows with the waves has stood 10.
local process = require("@lune/process")
local H = require("../turrets/harness")
local DT, WARM, STOOD = 1 / 30, 8, 10

local A = { sides = 4, n = 1, alive = 300, seconds = 36, health = "0.02,0.07,0.25,1,4", seed = 1 }
local which, bossOnly, flood = {}, false, false
for _, a in ipairs(process.args) do
	local k, v = a:match("^(%a+)=(.+)$")
	if k then A[k] = tonumber(v) or v elseif a == "boss" then bossOnly = true elseif a == "flood" then flood = true else for id in a:gmatch("[^,]+") do table.insert(which, id) end end
end
local healths = {}
for x in tostring(A.health):gmatch("[^,]+") do table.insert(healths, tonumber(x)) end

-- which side of the switch each turret is on
local function lists()
	local out = {}
	for _, new in ipairs({ true, false }) do
		local W = H.World({ GameConfig = { NewTurrets = new } })
		for _, item in ipairs(W.Catalog.All) do
			if item.Category == "Turret" then table.insert(out, { Id = item.Id, New = new, Chance = item.Chance, Tier = item.Rarity }) end
		end
	end
	return out
end

local function measure(e, h, boss)
	local W = H.World({ Wave = 25, Seed = A.seed, Player = H.rbx.Vector3.new(0, 11, 0), GameConfig = { NewTurrets = e.New } })
	local V3, rng = W.V3, H.rbx.Random.new(A.seed)
	W.StartTurrets()
	local GC = W.req("ReplicatedStorage/Shared/Data/GameConfig")
	local Rules = W.req("ReplicatedStorage/Shared/Util/TurretRules")
	local item = W.Catalog.Get(e.Id)
	local unit = Rules.Dps(item.Chance, item.Rarity, false, false)
	local soft = item.Act and Rules.Dps(item.Chance, item.Rarity, Rules.Marks(item.Act)) / unit or 1
	local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
	local spots = { { 0, -8 }, { 8, 0 }, { -8, 0 }, { 0, 8 }, { 8, -8 }, { -8, -8 }, { 8, 8 }, { -8, 8 } }
	local objs = {}
	for i = 1, A.n do
		objs[i] = W.Turret1(e.Id, { X = spots[i][1], Z = spots[i][2], Y = 8, Host = hall, Slot = i, Yaw = ({ 0, -90, 90, 180, 0, 0, 180, 180 })[i],
			Entry = e.New and { ItemId = e.Id, Act = { W = STOOD } } or nil })
	end
	local own = {}
	for _, o in ipairs(objs) do own[o] = true end
	for i, id in ipairs(A.with and string.split(A.with, ",") or {}) do
		local s = spots[A.n + i]
		W.Turret1(id, { X = s[1], Z = s[2], Y = 8, Host = hall, Slot = A.n + i, Yaw = ({ 0, -90, 90, 180, 0, 0, 180, 180 })[A.n + i], Entry = { ItemId = id, Act = { W = STOOD } } })
	end
	W.Step(DT)
	local took, kills, rest, from, start = 0, 0, 0, nil, W.Clock()
	local damage = W.Enemy.Damage
	function W.Enemy:Damage(m, amount, source)
		local before = m.Health
		local a, b = damage(self, m, amount, source)
		if m.Health < before and from and W.Clock() - start >= from then
			if A.with and not (source and own[source.Taker or source.Turret]) then rest += before - math.max(m.Health, 0) return a, b end
			took += before - math.max(m.Health, 0)
			if m.Health <= 0 then kills += 1 end
		end
		return a, b
	end
	local dirs = { V3(0, 0, -1), V3(1, 0, 0), V3(0, 0, 1), V3(-1, 0, 0) }
	local all = {}
	local function spawnOne(side, k)
		local d = dirs[side]
		local at = d * 240 + V3(rng:NextNumber(-7, 7), 0, rng:NextNumber(-7, 7))
		if flood then
			local a, far = math.rad(rng:NextNumber(0, 90)), math.min(item.Stats.Range, 70) * rng:NextNumber(0.7, 0.95)
			at = (d * math.cos(a) + dirs[side % 4 + 1] * math.sin(a)) * far
		end
		local o = { At = at, Speed = 16, Health = unit * h * 0.8 }
		if boss then o = { At = d * 240, Speed = 13, Health = unit * 1e6, Size = 4, Boss = true }
		elseif k % 20 == 7 then o.Health, o.Size = unit * h * 4, 1.6
		elseif k % 10 == 3 then o.Flying, o.Size = true, 0.7
		elseif k % 5 == 0 then o.Health = unit * h end
		table.insert(all, W.Spawn(o))
	end
	local HORDE, interval = GC.Horde, 1.2
	local nextAt, count, alive, near, frames = 0, 0, 0, 0, 0
	local by7, stood = 0, 0
	if boss then spawnOne(1, 1) end
	local range = item.Stats.Range
	while true do
		local now = W.Clock() - start
		if from and now - from >= A.seconds then break end
		if not from and now > 60 then break end
		if not boss and now >= nextAt then
			local room = math.min(A.alive, HORDE.MaxAlive) - W.Enemy:Count()
			if room > 0 then
				local side = rng:NextInteger(1, A.sides)
				for _ = 1, flood and room or HORDE.GroupSize do
					if flood then side = rng:NextInteger(1, A.sides) end
					count += 1
					spawnOne(side, count)
				end
			end
			local R = HORDE.Rush
			nextAt = now + interval * HORDE.GroupSize / HORDE.CountMult * (W.Enemy:CountWithin(R.Radius) < R.Below and R.IntervalMult or 1)
			if flood then nextAt = now + 0.1 end
		end
		W.Step(DT)
		if not from then
			for _, m in ipairs(all) do
				if m.Ground.Magnitude <= math.min(range, 90) then from = now + WARM break end
			end
		elseif now >= from then
			alive = math.max(alive, W.Enemy:Count())
			if frames % 15 == 0 then
				for _, m in pairs(W.Enemy:GetEnemies()) do if m.Ground.Magnitude <= range then near += 1 end end
			end
			if frames % 45 == 0 and not boss then
				local here = {}
				for _, m in pairs(W.Enemy:GetEnemies()) do
					if not m.Data.Flying and m.Ground.Magnitude <= math.max(range, 60) then table.insert(here, m.Ground) end
				end
				for i, a in ipairs(here) do
					stood += 1
					for j, b in ipairs(here) do if i ~= j and (a - b).Magnitude <= 7 then by7 += 1 end end
				end
			end
			frames += 1
		end
	end
	local fliers = 0
	for _, m in pairs(W.Enemy:GetEnemies()) do if m.Data.Flying then fliers += 1 end end
	local t = A.seconds
	local problems = W.Problems()
	return { Soft = math.round(soft * 1000) / 1000, Share = took / t / unit / A.n, Others = A.with and rest / t / unit or nil, Kills = kills / t, Alive = alive, Near = near / math.max(1, math.ceil(frames / 15)), Left = W.Enemy:Count(), Crowd = by7 / math.max(stood, 1), Fliers = fliers,
		Bad = #problems > 0 and problems[1] or nil }
end

local by, todo = {}, {}
for _, e in ipairs(lists()) do by[e.Id] = e end
for _, w in ipairs(which) do
	if w == "new" or w == "old" then
		local some = {}
		for _, e in pairs(by) do if e.New == (w == "new") then table.insert(some, e) end end
		table.sort(some, function(a, b) return a.Chance < b.Chance end)
		for _, e in ipairs(some) do table.insert(todo, e) end
	else table.insert(todo, by[w] or error("no turret " .. w)) end
end
local function n3(x) return tonumber(("%.3g"):format(x)) end
for _, e in ipairs(todo) do
	if bossOnly then
		local R = measure(e, 1, true)
		print(('{"Id":"%s","Tier":"%s","New":%s,"Soft":%s,"Boss":%s%s}'):format(e.Id, e.Tier, tostring(e.New), R.Soft, n3(R.Share), R.Bad and (',"Bad":"' .. R.Bad .. '"') or ""))
	else
		for _, h in ipairs(healths) do
			local R = measure(e, h)
			print(('{"Id":"%s","Tier":"%s","New":%s,"Soft":%s,"Sides":%d,"Pile":%d,"Flood":%s,"N":%d,"H":%s,"Share":%s,"Kills":%s,"Alive":%d,"Near":%s,"Left":%d,"Crowd":%s,"Fliers":%d%s%s}'):format(
				e.Id, e.Tier, tostring(e.New), R.Soft, A.sides, A.alive, tostring(flood), A.n, h, n3(R.Share), n3(R.Kills), R.Alive, n3(R.Near), R.Left, n3(R.Crowd), R.Fliers, R.Others and (',"With":"' .. A.with .. '","Others":' .. n3(R.Others)) or "", R.Bad and (',"Bad":"' .. R.Bad .. '"') or ""))
		end
	end
end
