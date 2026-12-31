--!nocheck
-- act_wave.luau: plays one wave of the game against turrets that stand at the base, to check the balance model's load (MODEL.md
-- "New turrets"): the game's own RunManager sends the wave (count, cast, packs, Rush, the open sides, its boss), the game's own
-- EnemyService walks it in and the game's own turrets fight it. Not in it: elites and monster powers, structures but the 8 stud
-- building the turrets stand on, hits on the turrets, mutations, traits and upgrades (Mult stands for them). From the repo root:
--   lune run tools/balance/act_wave.luau <world> <wave> <Id,Id,...> [mult=1] [night=0] [seed=1] [stood=10] [limit=150] [at=0,11,0]   (LEFT=1 before it: also who is left)
-- at: where the player stands (default: in the middle of the roof, 8 studs behind the first turret; 0,3,18 = on the ground behind the building). Flyers hover there.
-- mult: every turret does so many times its damage. night=1: monsters as at night (DayNight). One JSON line: Seconds the wave took
-- (null: it wasn't cleared in `limit` seconds), Twist, Came / Left monsters, Health = of all that came, Boss = seconds until the boss was dead.
local process = require("@lune/process")
local R = require("../waves/run_world")
local V3 = R.rbx.Vector3.new
local pos, A = {}, { mult = 1, night = 0, seed = 1, stood = 10, limit = 150, at = "0,11,0" }
for _, a in ipairs(process.args) do
	local k, v = a:match("^(%a+)=(.+)$")
	if k then A[k] = tonumber(v) or v else table.insert(pos, a) end
end
local world, wave, ids = pos[1], tonumber(pos[2]), string.split(pos[3], ",")
R.DT = 1 / 30

local spawns = {}
local W = R.Run({ World = world, Wave = wave - 1, Count = false, Seed = A.seed, Player = V3(table.unpack(string.split(A.at, ","))), Spawns = { Spawn1 = V3(0, 0, -480) },
	Before = function(W)
		-- (the bench has no monster powers; what a twist wave picks its monsters by must still be there)
		local sets = {}
		W.WaveMath.Abilities = function(enemy)
			local set = sets[enemy]
			if not set then
				set = {}
				for _, a in ipairs(enemy.Abilities or {}) do set[a] = true end
				sets[enemy] = set
			end
			return set
		end
		local data, gates = W.req("ReplicatedStorage/Shared/Data/Worlds").ById[world], W.Gates
		for _, c in ipairs(gates:GetChildren()) do c.Parent = nil end
		for i, deg in ipairs(data.Map.SpawnAngles) do
			local a = math.rad(deg)
			local at = V3(math.sin(a) * 480, 0, -math.cos(a) * 480)
			local p = R.rbx.Make("Part", "Spawn" .. i, gates)
			rawset(p, "Position", at)
			rawset(p, "CFrame", R.rbx.CFrame.new(at))
			table.insert(spawns, p)
		end
		if A.night == 1 then
			local dn = data.Mechanics.DayNight
			W.Stub("DayNightService", { HealthMult = function() return dn.NightEnemyHealthMult end, SpeedMult = function() return dn.NightEnemySpeedMult end,
				Start = function() end, Stop = function() end, Toggle = function() end })
		end
	end })
W.Hurt = function() end
W.Combat.HurtAll = function() end
local at = V3(table.unpack(string.split(A.at, ",")))
rawset(W.Root, "Position", at)
W.Root.CFrame = R.rbx.CFrame.new(at)
W.StartTurrets()
local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
local spots = { { 0, -8, 0 }, { 8, 0, -90 }, { -8, 0, 90 }, { 0, 8, 180 }, { 8, -8, 0 }, { -8, -8, 0 }, { 8, 8, 180 }, { -8, 8, 180 } }
for i, id in ipairs(ids) do
	local s = spots[i]
	local obj = W.Turret1(id, { X = s[1], Z = s[2], Y = 8, Host = hall, Slot = i, Yaw = s[3], Entry = { ItemId = id, Act = { W = A.stood } } })
	if A.mult ~= 1 then
		obj.Stats = table.clone(obj.Stats)
		obj.Stats.Damage *= A.mult
	end
end
W.StartWave()
local twist, health = W.A("Twist"), 0
local t0, came, seen, bossAt, boss = W.Clock(), 0, {}, nil, nil
while W.A("WaveLive") == true and W.Clock() - t0 < A.limit do
	W.Step(R.DT)
	local bossHere = false
	for _, s in pairs(W.Enemy:AllEnemies()) do
		if not seen[s] then
			seen[s] = true
			came += 1
			health += s.MaxHealth
		end
		if s.Data.IsBoss then boss, bossHere = true, true end
	end
	if boss and not bossHere and not bossAt then bossAt = W.Clock() - t0 end
end
if process.env.LEFT then -- (who is still there)
	for _, m in pairs(W.Enemy:AllEnemies()) do
		print(("%s%s  health %.2f  at %d %d, %d up"):format(m.Data.Name, m.Data.Flying and " (flies)" or "", m.Health / m.MaxHealth, m.Ground.X, m.Ground.Z, m.Position.Y))
	end
end
local cleared = W.A("WaveLive") ~= true and W.A("State") ~= "GameOver"
local problems = W.Problems()
local function n(x) return x and tonumber(("%.1f"):format(x)) or "null" end
print(('{"World":"%s","Wave":%d,"Ids":"%s","Mult":%s,"Night":%d,"Twist":"%s","Seconds":%s,"Came":%d,"Health":%.4g,"Left":%d,"Boss":%s%s}'):format(world, wave, table.concat(ids, ","), A.mult,
	A.night, twist or "", cleared and n(W.Clock() - t0) or "null", came, health, W.Enemy:Count(), n(bossAt), #problems > 0 and (',"Bad":"' .. string.sub(problems[1], 1, 200):gsub('"', "'"):gsub("\n", " ") .. '"') or ""))
