-- TurretLossDebug: Studio DEBUG "TurretLossLog" (RunManager), for the balance model's turret losses
-- (docs/design-review/day-2026-12-17/BRIEF.md Part 6). Not a service: RunManager requires it when the command is used.
-- While on, it wraps PlacementService:Damage and keeps one row a wave for the player who turned it on:
--   world, wave        RunState WorldName / Wave
--   monsters           monsters spawned that wave (bosses included)
--   wave_s             seconds from the wave's start to its clear (RunState WaveLive false) or the game over
--   turrets, turret_hp, turret_tiers
--                      at the wave's start: your placed turrets, the sum of their MaxHealth, their tiers ("U,U,C")
--   dmg_monsters, dmg_other
--                      damage your turrets took (capped at the health they had) from monsters, and from anything else
--                      (falls, hazards)
--   hits, attackers    monster hits on your turrets, and the distinct monsters that landed one
--   lost, lost_tiers   your turrets destroyed this wave (picked up, sold or swapped ones don't count)
--   placed             your turrets placed this wave and the break after it (swaps included)
--   hit                WaveMath.StructureDamage of that wave's regular monsters (their roster's weighted mean)
--   dist               your mean distance to your nearest turret, sampled once a second while alive
--   hp_min             your lowest health that wave, as a fraction of max (0 = you died)
-- arg: nil or "on" turns it on (rows start empty), "off" turns it off (rows kept), "dump" prints the rows as CSV and
-- puts them in ServerStorage.TurretLossLog (a StringValue the MCP can read), "clear" empties the rows.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local PlacementService = require(script.Parent.PlacementService)
local WaveMath = require(RS.Shared.Util.WaveMath)
local Worlds = require(RS.Shared.Data.Worlds)
local Enemies = require(RS.Shared.Data.Enemies)
local RunState = RS:WaitForChild("RunState")

local HEADER = "world,wave,monsters,wave_s,turrets,turret_hp,turret_tiers,dmg_monsters,dmg_other,hits,attackers,lost,lost_tiers,placed,hit,dist,hp_min"
local TIER = { Common = "C", Uncommon = "U", Rare = "R", Epic = "E", Legendary = "L", Mythic = "M", Divine = "D",
	Celestial = "Ce", Cosmic = "Co", Infinite = "I" }

local TurretLossDebug = {}
local on = false
local owner: Player? = nil
local rows = {}
local row = nil -- the open row (a wave in progress or its break)
local original = nil
local conns = {}
local seen = setmetatable({}, { __mode = "k" }) -- turret objects already counted as placed

local function worldNow()
	local order = RunState:GetAttribute("WorldOrder")
	for _, w in ipairs(Worlds.List) do
		if w.Order == order then return w end
	end
	return Worlds.ById.Grasslands
end

local function myTurrets()
	local out = {}
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Owner == owner and obj.Category == "Turret" and not obj.Dead then table.insert(out, obj) end
	end
	return out
end

local function regularHit(world, wave)
	local total, sum = 0, 0
	for _, r in ipairs(world.Roster or {}) do
		local e = Enemies.ById[r.EnemyId]
		if e and r.FirstWave <= wave and not e.IsBoss then
			total += r.Weight
			sum += r.Weight * WaveMath.StructureDamage(world, e, wave)
		end
	end
	return total > 0 and sum / total or 0
end

local function tierOf(obj)
	return TIER[obj.Item and obj.Item.Rarity or ""] or "?"
end

local function openRow()
	local world = worldNow()
	local wave = RunState:GetAttribute("Wave") or 0
	local list = myTurrets()
	local hp, tiers = 0, {}
	for _, obj in ipairs(list) do
		hp += obj.MaxHealth or 0
		table.insert(tiers, tierOf(obj))
		seen[obj] = true
	end
	row = {
		world = world.Name, wave = wave, monsters = 0, t0 = os.clock(), wave_s = nil,
		turrets = #list, turret_hp = hp, turret_tiers = table.concat(tiers, ","),
		dmg_monsters = 0, dmg_other = 0, hits = 0, attackerSet = setmetatable({}, { __mode = "k" }), attackers = 0,
		lost = 0, lostTiers = {}, placed = 0, hit = regularHit(world, wave), distSum = 0, distN = 0, hp_min = 1,
	}
	table.insert(rows, row)
end

local function closeWave()
	if row and not row.wave_s then row.wave_s = os.clock() - row.t0 end
end

local function fmt(x)
	if type(x) ~= "number" then return tostring(x) end
	if x == math.floor(x) and math.abs(x) < 1e15 then return string.format("%d", x) end
	return string.format("%.4g", x)
end

local function csv()
	local lines = { HEADER }
	for _, r in ipairs(rows) do
		local dist = r.distN > 0 and r.distSum / r.distN or ""
		table.insert(lines, table.concat({
			r.world, fmt(r.wave), fmt(r.monsters), r.wave_s and string.format("%.1f", r.wave_s) or "",
			fmt(r.turrets), fmt(math.floor(r.turret_hp + 0.5)), '"' .. r.turret_tiers .. '"',
			fmt(math.floor(r.dmg_monsters + 0.5)), fmt(math.floor(r.dmg_other + 0.5)), fmt(r.hits), fmt(r.attackers),
			fmt(r.lost), '"' .. table.concat(r.lostTiers, ",") .. '"', fmt(r.placed), fmt(r.hit),
			dist == "" and "" or string.format("%.1f", dist), string.format("%.3f", r.hp_min),
		}, ","))
	end
	return table.concat(lines, "\n")
end

local function wrap()
	if original then return end
	original = PlacementService.Damage
	PlacementService.Damage = function(self, obj, amount, src)
		local mine = on and row and obj and obj.Owner == owner and obj.Category == "Turret" and not obj.Dead
		local before = mine and obj.Health or 0
		original(self, obj, amount, src)
		if not mine then return end
		local took = math.min(math.max(amount, 0), math.max(before, 0))
		local monster = type(src) == "table" and src.StructureDamage ~= nil
		if monster then
			row.dmg_monsters += took
			row.hits += 1
			if not row.attackerSet[src] then
				row.attackerSet[src] = true
				row.attackers += 1
			end
		else
			row.dmg_other += took
		end
		if obj.Dead then
			row.lost += 1
			table.insert(row.lostTiers, tierOf(obj))
		end
	end
end

local function sample()
	if not row then return end
	-- placed since the last look (swaps make a new object too)
	for _, obj in ipairs(myTurrets()) do
		if not seen[obj] then
			seen[obj] = true
			row.placed += 1
		end
	end
	if row.wave_s then return end -- the break: only placements count
	local char = owner and owner.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum then
		local frac = hum.MaxHealth > 0 and math.max(hum.Health, 0) / hum.MaxHealth or 0
		if frac < row.hp_min then row.hp_min = frac end
	end
	if hum and hum.Health > 0 and hrp then
		local best
		for _, obj in ipairs(myTurrets()) do
			local p = obj.CFrame and obj.CFrame.Position or obj.Model:GetPivot().Position
			local dx, dz = p.X - hrp.Position.X, p.Z - hrp.Position.Z
			local d = math.sqrt(dx * dx + dz * dz)
			if not best or d < best then best = d end
		end
		if best then
			row.distSum += best
			row.distN += 1
		end
	end
end

local function start(player)
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	owner = player
	on = true
	rows = {}
	row = nil
	wrap()
	table.insert(conns, RunState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		if RunState:GetAttribute("WaveLive") then
			openRow()
		else
			closeWave()
		end
	end))
	table.insert(conns, RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if st == "GameOver" or st == "Cleared" then closeWave() end
	end))
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(conns, enemies.ChildAdded:Connect(function()
			if row and not row.wave_s then row.monsters += 1 end
		end))
	end
	if RunState:GetAttribute("WaveLive") then openRow() end
	local acc, acc2 = 0, 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		acc += dt
		acc2 += dt
		-- health: 4 times a second, so a quick dip isn't missed; the rest once a second
		if acc2 >= 0.25 and row and not row.wave_s and owner then
			acc2 = 0
			local hum = owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.MaxHealth > 0 then
				row.hp_min = math.min(row.hp_min, math.max(hum.Health, 0) / hum.MaxHealth)
			end
		end
		if acc >= 1 then
			acc = 0
			sample()
		end
	end))
	print("[TurretLossLog] on for " .. player.Name)
end

function TurretLossDebug.Command(player: Player?, arg)
	if not RunService:IsStudio() then return end
	arg = type(arg) == "string" and string.lower(arg) or nil
	if arg == "dump" then
		local text = csv()
		local v = ServerStorage:FindFirstChild("TurretLossLog")
		if not v then
			v = Instance.new("StringValue")
			v.Name = "TurretLossLog"
			v.Parent = ServerStorage
		end
		v.Value = text
		print("[TurretLossLog] " .. #rows .. " rows\n" .. text)
	elseif arg == "clear" then
		rows = {}
		row = nil
		print("[TurretLossLog] cleared")
	elseif arg == "off" or (arg == nil and on) then
		on = false
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		print("[TurretLossLog] off (" .. #rows .. " rows kept)")
	elseif player then
		start(player)
	end
end

function TurretLossDebug.Rows() return rows end
function TurretLossDebug.Csv() return csv() end

return TurretLossDebug
