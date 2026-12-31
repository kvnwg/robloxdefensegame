--!nocheck
-- arrival.luau: how a wave arrives from 1, 2, 3 or 4 sides, on the test bench: the game's own RunManager spawns the wave
-- (its count, cast, packs, intervals and rush) and the game's own EnemyService walks it in on flat ground (separation at 30 a
-- second, hunting, the rush speed-up). What the bench can't show: hills and bends (a real route is a little longer), hit
-- stops, elites' speeds and the powers. From the repo root:
--   lune run tools/waves/arrival.luau [world,world...] [wave,wave...] [sides,sides...] [strong|held]
-- strong: a defence that kills everything within 42 studs of the plaza at once (a Beam). held: one that only just holds: it
-- kills the nearest monsters within 60 studs at the pace that needs 70 s for the whole wave.
-- One line a run: seconds until half / 95% / all of the wave has come within 60 studs, the wave's length, most monsters alive,
-- most within 25 studs of one rift, stuck % (monsters out on the lane that got less than a quarter of their way in a second),
-- lane width (studs that hold 90% of the monsters 120 to 200 out), and how many others stand within 7 and 11 studs of a
-- monster on the lane (what a blast catches).
local process = require("@lune/process")
local R = require("./run_world")
local V3 = R.rbx.Vector3.new
local function list(s, default)
	if not s or s == "" or s == "-" then return default end
	return string.split(s, ",")
end
local worlds = list(process.args[1], { "Grasslands", "Desert", "Snow", "Swamp", "Volcano" })
local waves = list(process.args[2], { "5", "20", "25", "26", "60", "99" })
local sideCounts = list(process.args[3], { "1", "4" })
local modes = list(process.args[4], { "strong", "held" })
R.DT = 1 / 30

local function pct(t, p)
	if #t == 0 then return 0 end
	table.sort(t)
	return t[math.clamp(math.ceil(#t * p), 1, #t)]
end

local function run(worldId, wave, sides, mode, tweak)
	local spawns = {}
	local order = { 1, 2, 3, 4 }
	local W
	W = R.Run({ World = worldId, Wave = wave - 1, Count = false, Seed = 7 + wave, Player = V3(0, 3, 0), Spawns = { Spawn1 = V3(0, 0, -480) },
		Before = function(W2)
			local world, spawnFolder = W2.req("ReplicatedStorage/Shared/Data/Worlds").ById[worldId], W2.Gates
			for _, c in ipairs(spawnFolder:GetChildren()) do c.Parent = nil end
			for i = 1, sides do
				local a = math.rad(world.Map.SpawnAngles[order[i]])
				local pos = V3(math.sin(a) * 480, 0, -math.cos(a) * 480)
				local p = R.rbx.Make("Part", "Spawn" .. order[i], spawnFolder)
				rawset(p, "Position", pos)
				rawset(p, "CFrame", R.rbx.CFrame.new(pos))
				table.insert(spawns, pos.Unit * 240)
			end
			W2.GC.Sides.OpenAt = { 1, 1, 1, 1 } -- every side this run was given is open
			if tweak then tweak(W2) end
		end })
	W.Hurt = function() end
	W.Combat.HurtAll = function() end
	W.Root.CFrame = R.rbx.CFrame.new(V3(0, 3, 0))
	rawset(W.Root, "Position", V3(0, 3, 0))
	local total = W.WaveMath.WaveCount(W.req("ReplicatedStorage/Shared/Data/Worlds").ById[worldId], wave)
	W.StartWave()
	local t0 = W.Clock()
	local seen, near, arrivals = {}, {}, {}
	local maxAlive, maxRift, stuck, moving, n7, n11, nn = 0, 0, 0, 0, 0, 0, 0
	local widths, last, nextSample = {}, {}, 0
	local budget = 0
	local capacity = total / 70
	while W.A("WaveLive") == true and W.Clock() - t0 < 130 do
		W.Step(R.DT)
		local t = W.Clock() - t0
		local states = {}
		for model, s in pairs(W.Enemy:AllEnemies()) do
			local d = math.sqrt(s.Ground.X ^ 2 + s.Ground.Z ^ 2)
			table.insert(states, { s, d, model })
			if d <= 60 and not near[s] then
				near[s] = true
				table.insert(arrivals, t)
			end
		end
		maxAlive = math.max(maxAlive, #states)
		if mode == "strong" then
			for _, e in ipairs(states) do
				if e[2] <= 42 then W.Enemy:Damage(e[1], math.huge) end
			end
		else
			budget = math.min(budget + capacity * R.DT, 3)
			table.sort(states, function(a, b) return a[2] < b[2] end)
			for _, e in ipairs(states) do
				if budget < 1 or e[2] > 60 then break end
				budget -= 1
				W.Enemy:Damage(e[1], math.huge)
			end
		end
		if t >= nextSample then
			nextSample = t + 1
			local now = {}
			for _, r in ipairs(spawns) do
				local n = 0
				for _, e in ipairs(states) do
					local dx, dz = e[1].Ground.X - r.X, e[1].Ground.Z - r.Z
					if dx * dx + dz * dz < 625 then n += 1 end
				end
				maxRift = math.max(maxRift, n)
			end
			local lane = {}
			for _, e in ipairs(states) do
				local s, d = e[1], e[2]
				if d > 70 then
					now[s] = d
					if last[s] then
						moving += 1
						if last[s] - d < 0.25 * s.Speed then stuck += 1 end
					end
					table.insert(lane, s)
				end
				if d > 120 and d < 200 and not s.Data.Flying then
					local best = math.huge
					for _, r in ipairs(spawns) do
						local u = r.Unit
						if s.Ground.X * u.X + s.Ground.Z * u.Z > 0 then
							best = math.min(best, math.abs(s.Ground.X * u.Z - s.Ground.Z * u.X))
						end
					end
					table.insert(widths, best)
				end
			end
			for i = 1, #lane, math.max(1, #lane // 40) do
				local a = lane[i]
				nn += 1
				for _, b in ipairs(lane) do
					if b ~= a then
						local dx, dz = a.Ground.X - b.Ground.X, a.Ground.Z - b.Ground.Z
						local d2 = dx * dx + dz * dz
						if d2 < 49 then n7 += 1 end
						if d2 < 121 then n11 += 1 end
					end
				end
			end
			last = now
		end
	end
	local length = W.Clock() - t0
	local ok = W.A("State") ~= "GameOver" and W.A("WaveLive") ~= true
	return { World = worldId, Wave = wave, Sides = sides, Mode = mode, Total = total, Came = #arrivals, T50 = pct(arrivals, 0.5), T95 = pct(arrivals, 0.95),
		TAll = pct(arrivals, 1), Length = length, Ok = ok, Alive = maxAlive, Rift = maxRift, Stuck = moving > 0 and stuck / moving * 100 or 0,
		Width = 2 * pct(widths, 0.9), N7 = nn > 0 and n7 / nn or 0, N11 = nn > 0 and n11 / nn or 0, Problems = W.Problems() }
end

print("world      wave sides mode    total  came  half   95%   all  length alive rift stuck%  lane  in7  in11")
for _, worldId in ipairs(worlds) do
	for _, wave in ipairs(waves) do
		for _, sides in ipairs(sideCounts) do
			for _, mode in ipairs(modes) do
				local r = run(worldId, tonumber(wave), tonumber(sides), mode)
				print(("%-10s %4d %5d %-6s %6d %5d %5.1f %5.1f %5.1f  %5.1f%s %5d %4d %6.1f %5.1f %5.2f %5.2f"):format(r.World, r.Wave, r.Sides, r.Mode,
					r.Total, r.Came, r.T50, r.T95, r.TAll, r.Length, r.Ok and " " or "!", r.Alive, r.Rift, r.Stuck, r.Width, r.N7, r.N11))
				for _, p in ipairs(r.Problems) do print("   ! " .. string.sub(p, 1, 300)) end
			end
		end
	end
end
