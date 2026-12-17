-- Test-only autoplayer for the balance runs (BRIEF 3d, 3g). Client DM. Places the best turrets from the bag (as EQUIP
-- BEST ranks them) on a ring round the plaza, swaps a weaker placed one for a better one, sells the rest every 20 s,
-- walks to gold piles that no monster stands near, and logs each wave's time and Coins. _G.AP holds the state.
-- Modes (_G.AP_MODE, day 2026-12-17 BRIEF Part 6): "among" (3d: turrets on rings of 14 and 27 studs round the plaza,
-- the bot stands among them), "apart" (turrets in a tight group 31-39 studs out on the side away from the rifts, the
-- bot at the centre), "walls" (as among, plus its 3 best walls or rooms on an arc 12-16 studs outside the turrets on
-- the nearest rift's side, re-placed when they fall).
local RS = game:GetService("ReplicatedStorage")
local P = game:GetService("Players").LocalPlayer
local Remotes = RS:WaitForChild("Remotes")
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemStats = require(RS.Shared.Util.ItemStats)
local RunState = RS:WaitForChild("RunState")
if _G.AP then
	_G.AP.stop = true
	for _, c in ipairs(_G.AP.conns or {}) do c:Disconnect() end
end
local AP = { log = {}, waves = {}, dropped = 0, taken = 0, piles = {}, stop = false, conns = {}, bag = {}, t0 = os.clock(),
	placedN = 0, swaps = 0, soldN = 0, deaths = 0, best = "" }
_G.AP = AP
AP.useShelter = _G.AP_SHELTER == true
AP.mode = _G.AP_MODE or "among"
AP.wallsPlaced = 0
local function log(s)
	table.insert(AP.log, ("%5.0f %s"):format(os.clock() - AP.t0, s))
	if #AP.log > 120 then table.remove(AP.log, 1) end
end
table.insert(AP.conns, Remotes.InventoryUpdate.OnClientEvent:Connect(function(s) AP.bag = s end))
table.insert(AP.conns, Remotes.CoinDrops.OnClientEvent:Connect(function(kind, a, b)
	if kind == "Add" then
		for _, t in ipairs(a) do AP.piles[t[1]] = { Vector3.new(t[2], t[3], t[4]), t[5] }; AP.dropped += t[5] end
	elseif kind == "Grow" then
		for _, t in ipairs(a) do
			local pl = AP.piles[t[1]]
			if pl then AP.dropped += t[2] - pl[2]; pl[2] = t[2] end
		end
	elseif kind == "Take" then
		for _, id in ipairs(a) do AP.piles[id] = nil end
		AP.taken += tonumber(b) or 0
	elseif kind == "Expire" then
		for _, id in ipairs(a) do AP.piles[id] = nil end
	elseif kind == "Clear" then
		AP.piles = {}
	end
end))
-- augments: take the first offer at once (otherwise the server waits 30 s and picks at random)
table.insert(AP.conns, Remotes.AugmentOffer.OnClientEvent:Connect(function(ids)
	if type(ids) == "table" and ids[1] then
		task.delay(1, function() Remotes.AugmentPick:FireServer(ids[1]) end)
		log("augment " .. tostring(ids[1]))
	end
end))
table.insert(AP.conns, RunState:GetAttributeChangedSignal("Wave"):Connect(function()
	table.insert(AP.waves, { RunState:GetAttribute("Wave"), math.floor(os.clock() - AP.t0), P:GetAttribute("Coins"), P:GetAttribute("Luck") })
end))

-- rifts (enemy spawns near the plaza, D11): their directions from the centre
local function riftAngles()
	local out = {}
	local f = workspace:FindFirstChild("SpawnRifts")
	if f then
		for _, r in ipairs(f:GetChildren()) do
			local ok, cf = pcall(function() return r:GetPivot() end)
			if ok then table.insert(out, math.atan2(cf.Position.Z, cf.Position.X)) end
		end
	end
	return out
end
local function angDiff(a, b)
	return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
end
local function nearestRiftAngle()
	local f = workspace:FindFirstChild("SpawnRifts")
	local best, bestD
	if f then
		for _, r in ipairs(f:GetChildren()) do
			local ok, cf = pcall(function() return r:GetPivot() end)
			if ok then
				local d = (cf.Position * Vector3.new(1, 0, 1)).Magnitude
				if not bestD or d < bestD then best, bestD = math.atan2(cf.Position.Z, cf.Position.X), d end
			end
		end
	end
	return best or 0
end
-- the angle farthest from every rift (in 5 degree steps)
local function awayAngle()
	local rifts = riftAngles()
	if #rifts == 0 then return 0 end
	local best, bestGap = 0, -1
	for deg = 0, 355, 5 do
		local a = math.rad(deg)
		local gap = math.huge
		for _, r in ipairs(rifts) do gap = math.min(gap, angDiff(a, r)) end
		if gap > bestGap then best, bestGap = a, gap end
	end
	return best
end
local SPOTS = {}
local function buildSpots()
	table.clear(SPOTS)
	if AP.mode == "apart" then
		-- a tight group: two rows (31 and 39 studs out), 8 studs apart, centred on the side away from the rifts
		local a = awayAngle()
		AP.groupAngle = math.deg(a)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-math.sin(a), 0, math.cos(a))
		for _, r in ipairs({ 31, 39 }) do
			for _, t in ipairs({ -4, 4, -12, 12 }) do table.insert(SPOTS, out * r + side * t) end
		end
	else
		for i = 0, 5 do
			local a = math.rad(i * 60 + 30)
			table.insert(SPOTS, Vector3.new(math.cos(a) * 14, 0, math.sin(a) * 14))
		end
		for i = 0, 7 do
			local a = math.rad(i * 45)
			table.insert(SPOTS, Vector3.new(math.cos(a) * 27, 0, math.sin(a) * 27))
		end
	end
end
buildSpots()
AP.buildSpots = buildSpots

local function dpsOf(it, mut, trait)
	local st = ItemStats.Compute(it, mut, trait)
	return (st.Damage or 0) * (st.FireRate or 0) * (1 + 0.15 * (st.Splash or 0))
end
local function myPlaced()
	local out = {}
	local f = workspace:FindFirstChild("Placed")
	if not f then return out end
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("Owner") == P.UserId and m:GetAttribute("Category") == "Turret" then
			local it = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
			if it then
				table.insert(out, { id = m:GetAttribute("PlacedId"), item = it.Id, s = dpsOf(it, m:GetAttribute("Mutation"), m:GetAttribute("Trait")),
					pos = m:GetPivot().Position })
			end
		end
	end
	return out
end
local function bagTurrets()
	local c = {}
	for _, e in ipairs(AP.bag) do
		local it = ItemCatalog.Get(e.ItemId)
		if it and it.Category == "Turret" then table.insert(c, { e = e, s = dpsOf(it, e.Mutation, e.Trait) }) end
	end
	table.sort(c, function(a, b) return a.s > b.s end)
	return c
end
local function manageTurrets()
	local placed = myPlaced()
	local limit = P:GetAttribute("TurretLimit") or 3
	local c = bagTurrets()[1]
	if not c then return end
	if #placed < limit then
		for _, sp in ipairs(SPOTS) do
			local free = true
			for _, pl in ipairs(placed) do
				if ((pl.pos - sp) * Vector3.new(1, 0, 1)).Magnitude < 8 then free = false break end
			end
			if free then
				local ok, msg = Remotes.PlaceRequest:InvokeServer(c.e.Uid, { X = sp.X, Z = sp.Z, Rotation = 0 })
				if ok then
					AP.placedN += 1
					log("placed " .. c.e.ItemId)
					return
				end
			end
		end
		log("no spot for " .. c.e.ItemId)
	else
		table.sort(placed, function(a, b) return a.s < b.s end)
		if placed[1] and c.s > placed[1].s * 1.05 then
			local ok, msg = Remotes.PlaceRequest:InvokeServer(c.e.Uid, { SwapId = placed[1].id })
			if ok then
				AP.swaps += 1
				log("swap " .. placed[1].item .. " -> " .. c.e.ItemId)
			else
				log("swap fail " .. tostring(msg))
			end
		end
	end
end
-- shelter (Desert heat, 3g): a player in the sun loses 1.5% health a second, so like a real player the bot keeps its
-- best room or fortress, places it north of the plaza and stands inside; it goes out for gold only while healthy.
local SHELTER_AT = Vector3.new(0, 0, -58)
local function isShelter(it) return it and it.Category == "Structure" and (it.Kind == "Room" or it.Fortress ~= nil) end
local function myShelter()
	local f = workspace:FindFirstChild("Placed")
	if not f then return nil end
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("Owner") == P.UserId and (m:GetAttribute("Kind") == "Room" or m:GetAttribute("Fortress")) and m.PrimaryPart then
			return m
		end
	end
	return nil
end
local function bestShelterEntry()
	local best, bc
	for _, e in ipairs(AP.bag) do
		local it = ItemCatalog.Get(e.ItemId)
		if isShelter(it) and (not bc or it.Chance > bc) then best, bc = e, it.Chance end
	end
	return best
end
local function manageShelter()
	if not AP.useShelter or myShelter() then return end
	local e = bestShelterEntry()
	if not e then return end
	for _, off in ipairs({ Vector3.zero, Vector3.new(30, 0, 0), Vector3.new(-30, 0, 0), Vector3.new(0, 0, -30) }) do
		local at = SHELTER_AT + off
		local ok = Remotes.PlaceRequest:InvokeServer(e.Uid, { X = at.X, Z = at.Z, Rotation = 0 })
		if ok then AP.shelters = (AP.shelters or 0) + 1; log("shelter " .. e.ItemId) return end
	end
	log("no spot for shelter " .. e.ItemId)
end
AP.manageShelter = manageShelter
AP.myShelter = myShelter

-- walls mode: the 3 best walls or rooms (rarest first, then health) on an arc 12-16 studs outside the turrets, on the
-- nearest rift's side, re-placed when they fall
local WALL_KINDS = { Wall = true, Barricade = true, Room = true }
local function isWall(it) return it and it.Category == "Structure" and WALL_KINDS[it.Kind] == true end
local function wallRank(e)
	local it = ItemCatalog.Get(e.ItemId)
	return (it and it.Chance or 0) * 1e6 + (it and it.Stats and it.Stats.Health or 0)
end
local function bagWalls()
	local c = {}
	for _, e in ipairs(AP.bag) do
		if isWall(ItemCatalog.Get(e.ItemId)) then table.insert(c, e) end
	end
	table.sort(c, function(a, b) return wallRank(a) > wallRank(b) end)
	return c
end
local function myWalls()
	local out = {}
	local f = workspace:FindFirstChild("Placed")
	if not f then return out end
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("Owner") == P.UserId and m:GetAttribute("Category") == "Structure" then
			local it = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
			if isWall(it) then table.insert(out, m) end
		end
	end
	return out
end
local function wallSpots()
	-- the turrets' ring is 14 studs (27 for the 4th and later); the walls stand 12-16 studs outside the 14 ring
	local a = nearestRiftAngle()
	local out = {}
	for _, r in ipairs({ 28, 30 }) do
		for _, d in ipairs({ 0, -32, 32, -64, 64 }) do
			local b = a + math.rad(d)
			table.insert(out, { pos = Vector3.new(math.cos(b) * r, 0, math.sin(b) * r), rot = -(math.deg(b) + 90) })
		end
	end
	return out
end
local function manageWalls()
	if AP.mode ~= "walls" then return end
	local have = myWalls()
	local cap = math.min(3, P:GetAttribute("StructureLimit") or 3)
	if #have >= cap then return end
	local e = bagWalls()[1]
	if not e then return end
	for _, sp in ipairs(wallSpots()) do
		local free = true
		for _, m in ipairs(have) do
			if ((m:GetPivot().Position - sp.pos) * Vector3.new(1, 0, 1)).Magnitude < 9 then free = false break end
		end
		if free then
			for _, rot in ipairs({ sp.rot, 0, 90 }) do
				local ok = Remotes.PlaceRequest:InvokeServer(e.Uid, { X = sp.pos.X, Z = sp.pos.Z, Rotation = rot })
				if ok then
					AP.wallsPlaced += 1
					log("wall " .. e.ItemId)
					return
				end
			end
		end
	end
	log("no spot for wall " .. e.ItemId)
end
AP.manageWalls = manageWalls
local function sellRest()
	local limit = P:GetAttribute("TurretLimit") or 3
	local keep = {}
	for i, c in ipairs(bagTurrets()) do
		if i <= limit then keep[c.e.Uid] = true end
	end
	local sh = AP.useShelter and bestShelterEntry()
	if sh then keep[sh.Uid] = true end
	if AP.mode == "walls" then
		for i, e in ipairs(bagWalls()) do
			if i <= 3 then keep[e.Uid] = true end
		end
	end
	local sell = {}
	for _, e in ipairs(AP.bag) do
		if not keep[e.Uid] then table.insert(sell, e.Uid) end
	end
	if #sell > 0 then
		Remotes.SellRequest:FireServer(sell)
		AP.soldN += #sell
	end
end

local function nearestEnemy(pos)
	local f = workspace:FindFirstChild("Enemies")
	local best = math.huge
	if f then
		for _, m in ipairs(f:GetChildren()) do
			local ok, cf = pcall(m.GetPivot, m)
			if ok then
				local d = ((cf.Position - pos) * Vector3.new(1, 0, 1)).Magnitude
				if d < best then best = d end
			end
		end
	end
	return best
end

task.spawn(function()
	local lastTurret, lastSell, wasAlive = 0, 0, true
	while not AP.stop do
		task.wait(0.4)
		local state = RunState:GetAttribute("State")
		if state == "GameOver" or state == "Cleared" then
			AP.ended = AP.ended or { state = state, wave = RunState:GetAttribute("Wave"), t = math.floor(os.clock() - AP.t0) }
		end
		local char = P.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local alive = hum and hum.Health > 0
		if wasAlive and not alive then AP.deaths += 1; log("died at wave " .. tostring(RunState:GetAttribute("Wave"))) end
		wasAlive = alive
		if (state == "Wave" or state == "Intermission") and alive and hrp then
			local now = os.clock()
			if now - lastTurret > 1.5 then
				lastTurret = now
				if AP.mode == "apart" and #SPOTS > 0 and not AP.spotsFor then
					AP.spotsFor = true
					buildSpots() -- the rifts exist once the run is on
				end
				pcall(manageTurrets)
				pcall(manageWalls)
			end
			if now - lastSell > 20 then
				lastSell = now
				pcall(sellRest)
			end
			local here = hrp.Position
			local shelter = AP.useShelter and myShelter()
			if AP.useShelter and not shelter and now - (AP.lastShelterTry or 0) > 1.5 then
				AP.lastShelterTry = now
				pcall(manageShelter)
			end
			if shelter then
				-- in the shelter (walk in by its door: a teleport stands for it) until healthy, then out for gold
				local hb = shelter.PrimaryPart
				local inside = P:GetAttribute("HeatExposed") ~= true
				local side = hb.Position + Vector3.new(0, 0, hb.Size.Z / 2 + 4)
				if AP.outside and hum.Health < hum.MaxHealth * 0.55 then AP.outside = false end
				if not AP.outside and hum.Health >= hum.MaxHealth * 0.95 and next(AP.piles) then
					AP.outside = true
					hrp.CFrame = CFrame.new(side.X, hb.Position.Y + 3, side.Z)
				end
				if not AP.outside then
					if not inside then hrp.CFrame = CFrame.new(hb.Position.X, hb.Position.Y + 2, hb.Position.Z) end
					continue
				end
			end
			-- gold: the nearest pile no monster stands near, within 110 studs of the plaza; else back to the plaza
			local target, bestD
			if hum.Health > hum.MaxHealth * 0.4 then
				for _, pl in pairs(AP.piles) do
					local pos = pl[1]
					local fromCentre = (pos * Vector3.new(1, 0, 1)).Magnitude
					local d = ((pos - here) * Vector3.new(1, 0, 1)).Magnitude
					if fromCentre < 110 and (not bestD or d < bestD) and nearestEnemy(pos) > 24 then
						target, bestD = pos, d
					end
				end
			end
			if target and bestD > 5 then
				hum:MoveTo(target)
			elseif not target and shelter then
				AP.outside = false -- nothing to pick up: back into the shelter
			elseif not target and (here * Vector3.new(1, 0, 1)).Magnitude > 6 then
				hum:MoveTo(Vector3.new(0, here.Y, 0))
			end
		end
	end
end)
return "autoplayer on"
