--!nocheck
-- first_run_real.luau: a new player's first Grasslands run on the game's own server code (tools/castle/whole_run.luau): the free
-- rolls, their best turrets placed, wave after wave until the run is lost. It is the check on first_run.py, which only reckons the
-- same run with the model (first_run_check.py puts both side by side). From the repo root, about 10 s a run:
--   lune run tools/balance/first_run_real.luau [seeds=1] [from=1] [waves=12] [castle=0] [player=kites] [turrets=best] [buys=0] [dt=0.05]
-- castle: 0 = the switch off; ring, keep (4 rooms wide, tall), hall (12 rooms wide, low) = on, with that castle built out of plain parts
--   before wave 1 and grown in every break; none = on, nothing built (monsters, dice and toughness are those of Data.CastleNumbers and
--   Castle.Tough). Turrets go on the tops nearest to the gate (ring) or to the open side, and on the grass where there are none.
-- player: stands = in the middle behind the turrets, never moves; kites = on the ground round the turrets, away from whoever is near (24
--   studs a second, no sprint); beside = the same round a spot 30 studs to the side of them, so that the horde passes the turrets by;
--   knows = looks round every `look` seconds and goes where the fewest monsters get at them, near their turrets (castle_player.luau);
--   up = on the highest part that stands (on the ground they kite).
-- turrets: best = after every wave the best of the bag stand (as EQUIP BEST); first = the best after the free rolls, never replaced.
-- buys: 1 = spends the 300 Coins on Roll Speed and Coins first (as the model's player). die: starts with that one equipped.
-- hp, hit: every monster has so many times its health, hits so many times as hard. try: other numbers than the data's, as in
--   try=MonsterPowers.Charge.HitMult:1,WaveTwists.From:5,GameConfig.Placement.Sight.Alert:true
-- grass=1: the turrets stand on the grass although there is a castle (in the yard of a ring, where walls are all they see).
-- log=1: 100 seconds into a wave, who is still there, where, at what, and which turrets have them in reach and in sight.
-- Always day. One JSON line a wave: Turrets = { id, mutation, trait }, Seconds, Held, Why it was lost, Left = monsters alive then, Hurt =
--   the player's health lost, Done = damage of the turrets, Lost = turrets destroyed in it, Tough, Broke = parts that broke.
local process = require("@lune/process")
local S = require("../castle/whole_run")
local Player = require("./castle_player")
local V3 = S.rbx.Vector3.new
local A = { seeds = 1, from = 1, waves = 12, castle = "0", player = "kites", turrets = "best", buys = 0, hp = 1, hit = 1, look = 2, dt = 1 / 20, limit = 200 }
for _, a in ipairs(process.args) do
	local k, v = a:match("^(%a+)=(.+)$")
	if k then A[k] = tonumber(v) or v end
end
S.DT = A.dt
local castle = tostring(A.castle) ~= "0"
local FREE = { { 0, -6 }, { -9, -2 }, { 9, -2 }, { -6, 7 }, { 6, 7 }, { 0, 15 } } -- where the turrets stand on the grass

-- n parts of a castle: { shape, x, z, turn, level } (as castle_wave.luau builds them)
local function ring(n)
	local list, half, front = {}, 12, {}
	for i = 0, 2 do
		local at = -half + i * 8
		table.insert(front, { i == 1 and "Gate" or "Wall", at, i == 1 and -half - 3 or -half - 2, 0, 0 })
		table.insert(list, { "Wall", at, half, 0, 0 })
		table.insert(list, { "Wall", -half - 2, at, 1, 0 })
		table.insert(list, { "Wall", half, at, 1, 0 })
	end
	for i, p in ipairs(front) do table.insert(list, i, p) end
	for i = 1, #list do
		if #list >= n then break end
		local p = list[i]
		table.insert(list, { "Wall", p[2], p[1] == "Gate" and p[3] + 1 or p[3], p[4], p[5] + 1 })
	end
	return list
end
local function keep(n)
	local list = {}
	for i = 0, n - 1 do table.insert(list, { "Room", i % 2 * 8 - 8, i // 2 % 2 * 8 - 8, 0, i // 4 }) end
	return list
end
local function hall(n) -- low and wide: rooms side by side, a second storey only when 12 stand
	local list = {}
	for i = 0, n - 1 do table.insert(list, { "Room", i % 4 * 8 - 16, i // 4 % 3 * 8 - 12, 0, i // 12 }) end
	return list
end
local LAYOUT = { ring = ring, keep = keep, hall = hall, none = function() return {} end }

local function run(seed)
	local W = S.Open({ Seed = seed, Castle = castle, Combos = castle })
	local me = W.P[1]
	W.Enemy:SetAdminMults(A.hp, A.hit)
	if A.try then -- Module.key.key=value,...
		for _, t in ipairs(string.split(A.try, ",")) do
			local path, v = t:match("^(.-):(.+)$")
			local keys = string.split(path, ".")
			local at = W.req("ReplicatedStorage/Shared/Data/" .. keys[1])
			for i = 2, #keys - 1 do at = at[keys[i]] end
			if v == "true" or v == "false" then v = v == "true" end
			at[keys[#keys]] = tonumber(v) or v
		end
	end
	if A.die then W.Saves[1].EquippedDie = A.die end
	assert(W.Solo(), "no run")
	W.Wait(0.5)
	if A.buys == 1 then
		W.Call(1, "ShopRequest", "BuyUpgrade", "RollSpeed")
		W.Call(1, "ShopRequest", "BuyUpgrade", "Money")
	end
	W.Free()
	local Power = W.req("ReplicatedStorage/Shared/Util/TurretPower")
	local Sight = W.req("ReplicatedStorage/Shared/Util/TurretSight")
	local parts, built = {}, 0
	local function build()
		local list = castle and LAYOUT[A.castle](W.A("CastleSize")) or {}
		for i = built + 1, #list do
			local p = list[i]
			local ok, why, id = W.Ask(1, "Build", { Shape = p[1], X = p[2], Z = p[3], Turn = p[4], Level = p[5] })
			if ok then table.insert(parts, { Id = id, P = p }) elseif seed == A.from then print("-- " .. p[1] .. " doesn't stand: " .. tostring(why)) end
			built = i
		end
	end
	local function power(e) return Power.Dps(W.Catalog.Get(e.ItemId), e.Mutation, e.Trait) end
	local function placed()
		local out = {}
		for _, o in pairs(W.Place:GetAll()) do if o.Category == "Turret" and not o.Dead then table.insert(out, o) end end
		return out
	end
	local function roofs() -- tops free of a storey above: those nearest to the gate first (that is where monsters go), no gate: to the open side
		local top, out = {}, {}
		for _, r in ipairs(parts) do
			local k = r.P[2] .. " " .. r.P[3]
			if not top[k] or top[k].P[5] < r.P[5] then top[k] = r end
		end
		for _, r in pairs(top) do table.insert(out, r) end
		local far = {}
		for _, r in ipairs(out) do
			local o = W.Castle:Rec(r.Id).Obj
			far[r] = 1e9
			if o and A.castle == "ring" then far[r] = (V3(0, 0, -29) - o.CFrame.Position).Magnitude end
			for _, side in ipairs(o and A.castle ~= "ring" and W.req("ServerScriptService/Services/SpawnSides"):Open() or {}) do far[r] = math.min(far[r], (side.Position - o.CFrame.Position).Magnitude) end
		end
		table.sort(out, function(a, b) if math.abs(far[a] - far[b]) > 0.5 then return far[a] < far[b] end return a.Id < b.Id end)
		return out
	end
	local function equip()
		local cap = me:GetAttribute("TurretLimit") or 3
		local all = {}
		for _, o in ipairs(placed()) do table.insert(all, { Obj = o, Power = power(o.Entry) }) end
		for _, e in ipairs(W.Bag(1)) do if W.Catalog.Get(e.ItemId).Category == "Turret" then table.insert(all, { Entry = e, Power = power(e) }) end end
		table.sort(all, function(a, b) return a.Power > b.Power end)
		for i, t in ipairs(all) do if t.Obj and i > cap then W.Fire(1, "PickupRequest", t.Obj.Id) W.Wait(0.3) end end
		for i = 1, math.min(cap, #all) do
			local t = all[i]
			if t.Entry then
				local done = false
				if #parts > 0 and A.grass ~= 1 then
					for _, r in ipairs(roofs()) do
						if W.Castle:Rec(r.Id).Obj then done = W.Put(1, t.Entry.Uid, { HostId = W.Castle:Rec(r.Id).Obj.Id, Mount = { Face = "Top", U = 0, V = 0 } }) end
						if done then break end
					end
				end
				for _, at in ipairs(FREE) do
					if done then break end
					done = W.Put(1, t.Entry.Uid, { X = at[1], Z = at[2], Rotation = 0 })
				end
			end
		end
	end

	-- the player
	local cx = A.player == "beside" and 34 or 0 -- (one side is open; which one is random, so "beside" is beside two of the four)
	local here = V3(cx, 3, 4)
	if A.castle == "keep" then here = V3(-4, 3, -4) end
	local function up() -- the highest top near them that still stands, or nil
		local best, score
		for _, r in ipairs(parts) do
			local o = W.Castle:Rec(r.Id).Obj
			if o and not o.Dead then
				local top = o.CFrame.Y + o.Size.Y / 2
				local v = top - 0.2 * math.sqrt((o.CFrame.X - here.X) ^ 2 + (o.CFrame.Z - here.Z) ^ 2)
				if not score or v > score then best, score = V3(o.CFrame.X + 2, top + 3, o.CFrame.Z + 2), v end
			end
		end
		return best
	end
	local Shape = W.req("ReplicatedStorage/Shared/Util/CastleGrid").Shape
	local P = A.player == "knows" and Player({
		Parts = function()
			local out = {}
			for _, r in ipairs(parts) do out[r.Id] = { Obj = W.Castle:Rec(r.Id).Obj } end
			return out
		end,
		Shape = function(o) return o.Castle and Shape(W.Castle:State().Plan.Parts[o.Castle].Shape) end,
		Wide = function() return #parts > 0 and 24 or 30 end,
		At = function() return here end,
		Home = function()
			local n, x, z = 0, 0, 0
			for _, o in ipairs(placed()) do n, x, z = n + 1, x + o.CFrame.X, z + o.CFrame.Z end
			return n > 0 and V3(x / n, 0, z / n) or nil
		end,
		Put = function(x, y, z) here = V3(x, y + 3, z) end,
	})
	local lookAt, stands = 0, -1
	local function knows(dt)
		local n = 0
		for _, r in ipairs(parts) do if W.Castle:Rec(r.Id).Obj then n += 1 end end
		if n ~= stands then
			stands = n
			P.Look()
			lookAt = 0
		end
		lookAt -= dt
		if lookAt <= 0 then
			lookAt = A.look
			local mobs = {}
			for _, e in pairs(W.Enemy:AllEnemies()) do
				local g, shot = e.Ground, e.Pw and e.Pw.Ranged
				if (g.X - here.X) ^ 2 + (g.Z - here.Z) ^ 2 < 75 * 75 then
					table.insert(mobs, { g.X, g.Y, g.Z, Big = e.Data.IsBoss, Fly = e.Data.Flying, Range = shot and shot.Cfg and shot.Cfg.Range })
				end
			end
			P.Wits(mobs)
		end
		P.Walk(dt)
		if me.Character then W.Walk(1, here.X, here.Z, here.Y) end
	end
	local function walk(dt)
		if P then return knows(dt) end
		local top = A.player == "up" and up()
		if top then
			here = top
			if me.Character then W.Walk(1, here.X, here.Z, here.Y) end
			return
		end
		if here.Y > 3 then here = V3(here.X, 3, here.Z) end
		if A.player ~= "stands" then
			local near = {}
			for _, e in pairs(W.Enemy:AllEnemies()) do
				local g = e.Ground
				if g and (g.X - here.X) ^ 2 + (g.Z - here.Z) ^ 2 < 60 ^ 2 then table.insert(near, g) end
			end
			local best, score = here, -math.huge
			for i = 0, 12 do
				local a = i / 12 * 2 * math.pi
				local to = i == 0 and here or V3(here.X + math.cos(a) * 24 * dt, 3, here.Z + math.sin(a) * 24 * dt)
				local out = math.sqrt((to.X - cx) ^ 2 + to.Z ^ 2)
				local s = -(math.max(0, out - (cx ~= 0 and 18 or 28)) / 4) ^ 2 - out * 0.01
				for _, g in ipairs(near) do
					local d = math.sqrt((g.X - to.X) ^ 2 + (g.Z - to.Z) ^ 2)
					s -= 30 / math.max(d - 2, 0.5) ^ 1.5
				end
				if s > score then best, score = to, s end
			end
			here = best
		end
		if me.Character then W.Walk(1, here.X, here.Z) end
	end

	build()
	equip()
	for wave = 1, A.waves do
		if wave > 1 then
			build()
			if A.turrets == "best" then equip() end
		end
		local row = { Seed = seed, Wave = wave, Turrets = {}, Lost = 0, Tough = W.A("CastleTough") }
		local was, stood = 0, placed()
		for _, o in ipairs(stood) do
			table.insert(row.Turrets, { o.Item.Id, o.Entry.Mutation or "", type(o.Entry.Trait) == "table" and o.Entry.Trait.Id or o.Entry.Trait or "" })
			was += o.RunStat and o.RunStat.Damage or 0
		end
		if me.Character then walk(0.01) end
		assert(W.StartWave(), "no wave " .. wave)
		local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		local health, hurt, t, left, came = hum and hum.Health or 0, 0, 0, 0, 0
		local broke, told = {}, false
		while W.A("WaveLive") == true and W.A("State") ~= "GameOver" and t < A.limit do
			walk(S.DT)
			W.Step(S.DT)
			t += S.DT
			local h = hum and hum.Health or 0
			if h < health then hurt += health - h end
			health = h
			left = W.Enemy:Count()
			for _, r in ipairs(parts) do if not W.Castle:Rec(r.Id).Obj then broke[r.Id] = true end end
			if h <= 0 then break end
			if A.log == 1 and not told and t > 100 then -- who is still there, where, at what
				told = true
				for _, e in pairs(W.Enemy:AllEnemies()) do
					local o = e.Target
					local seen = {}
					for _, tu in ipairs(placed()) do -- "35" = in reach and seen, "35!" = a structure between, "far"
						local eye = tu.CFrame.Position + V3(0, 1, 0)
						local p = V3(e.Ground.X, e.Ground.Y + 2.5, e.Ground.Z)
						local d = (p - eye).Magnitude
						local view = Sight.View(eye.X, eye.Y, eye.Z, W.Place:SightPieces(), W.Place:SightSkip(tu), tu.Stats.Range)
						table.insert(seen, d > tu.Stats.Range and "far" or ("%.0f%s"):format(d, Sight.Sees(view, p.X, p.Y, p.Z, p.Y + 2) and "" or "!"))
					end
					print(("-- %d/%d %s at %.0f %.0f %.0f health %.0f%% speed %.0f turrets %s target %s"):format(seed, wave, e.Data.Id, e.Ground.X, e.Ground.Y, e.Ground.Z, 100 * e.Health / e.MaxHealth, e.Speed or 0, table.concat(seen, " "),
						type(o) == "table" and (o.Castle and "part " .. o.Castle or o.Item and o.Item.Id) or o and tostring(o.Name) or "nobody"))
				end
				for _, o in ipairs(placed()) do print(("-- turret %s at %.0f %.0f %.0f range %.0f"):format(o.Item.Id, o.CFrame.X, o.CFrame.Y, o.CFrame.Z, o.Stats.Range)) end
				print(("-- player at %.0f %.0f %.0f"):format(here.X, here.Y, here.Z))
			end
		end
		row.Seconds, row.Left, row.Hurt, row.Broke = math.floor(t * 10) / 10, left, math.floor(hurt), 0
		for _ in pairs(broke) do row.Broke += 1 end
		local done = 0
		for _, o in ipairs(placed()) do done += o.RunStat and o.RunStat.Damage or 0 end
		for _, o in ipairs(stood) do if o.Dead then row.Lost += 1 done += o.RunStat and o.RunStat.Damage or 0 end end
		row.Done = math.floor(done - was)
		W.Until(function() return W.A("WaveLive") ~= true or W.A("State") == "GameOver" end, 40)
		row.Held = W.A("State") ~= "GameOver" and health > 0
		if not row.Held then row.Why = W.A("EndReason") ~= "" and W.A("EndReason") or "Down" end
		print(S.rbx.Http and S.rbx.Http:JSONEncode(row) or require("@lune/serde").encode("json", row))
		if not row.Held then break end
		for _ = 1, 20 do -- (walks over the gold)
			W.Wait(0.05)
		end
		for _ = 1, 40 do
			if W.Break(0.5) then break end
			local offer = W.Told("AugmentOffer", 1)
			local ids = #offer > 0 and offer[#offer][1]
			if ids then W.Fire(1, "AugmentPick", ids[1]) end -- (the first of the three)
		end
	end
	local p = W.Problems()
	if #p > 0 then print("-- " .. p[1]) end
end
for seed = A.from, A.from + A.seeds - 1 do run(seed) end
