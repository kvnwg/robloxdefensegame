--!nocheck
-- What monsters cost with a castle: the real EnemyService and CastleHunt with 300 monsters round a castle of 60 parts, in the
-- turrets' harness (its vectors are plain tables, so everything is slower than in Roblox: compare the lines with each other).
-- Run from the repo root: lune run tools/castle/hunt_bench.luau
local H = require("../turrets/harness")
local R = require("./rules")
local Build = require("./random_castle")(R)
local V

local function world(seed, castle, many)
	local W = H.World({ Seed = seed, Wave = 60, Player = nil })
	V = W.V3
	local game = W.RunState.Parent.Parent
	local st, recs = nil, {}
	local solids = {}
	local CFrame = W.CFrame
	if castle then
		local _, parts = Build(seed, 60, { High = 0.25, Shapes = { "Wall", "Wall", "Wall", "Wall", "Room", "TowerSquare", "TowerRound", "Gate", "SlantWall" } })
		st = R.State.New(60)
		for _, p in ipairs(parts) do R.State.Add(st, p, {}) end
		st.Fight = true
		for id, p in pairs(st.Now.Parts) do
			local cf, size = R.Body.Hitbox(p)
			local _, yaw = cf:ToEulerAnglesYXZ()
			local mine = CFrame.new(cf.X, cf.Y, cf.Z) * CFrame.Angles(0, yaw, 0)
			local item = R.Body.Item(p.Shape)
			local obj = { Id = "Castle" .. id, Castle = id, CFrame = mine, Size = V(size.X, size.Y, size.Z), Item = item, Health = 1e12, Blocker = p.Level == 0 and item.Kind ~= "Platform" }
			recs[id] = { Id = id, Obj = obj }
			if obj.Blocker then
				if item.Round then
					local r = size.X / 2
					table.insert(solids, { CF = mine, X = mine.X, Z = mine.Z, HX = r, HZ = r, Reach = r, Round = true, Obj = obj, Castle = id })
				else
					local hx, hz = item.Solids and item.Solids[1].W / 2 or size.X / 2, item.Solids and item.Solids[1].D / 2 or size.Z / 2
					table.insert(solids, { CF = mine, X = mine.X, Z = mine.Z, HX = hx, HZ = hz, Reach = math.sqrt(hx * hx + hz * hz), Obj = obj, Castle = id })
				end
			end
		end
		solids.Castle = 1
	end
	local hits = 0
	local function closest(p, g)
		local lp = p.CFrame:PointToObjectSpace(V(g.X, p.CFrame.Y, g.Z))
		if p.Item.Round then
			local r, d = p.Size.X / 2, math.sqrt(lp.X * lp.X + lp.Z * lp.Z)
			local q = p.CFrame:PointToWorldSpace(d > r and V(lp.X / d * r, 0, lp.Z / d * r) or V(lp.X, 0, lp.Z))
			return V(q.X, g.Y, q.Z)
		end
		local hx, hz = p.Size.X / 2, p.Size.Z / 2
		if p.Item.Solids then hx, hz = p.Item.Solids[1].W / 2, p.Item.Solids[1].D / 2 end
		local q = p.CFrame:PointToWorldSpace(V(math.clamp(lp.X, -hx, hx), 0, math.clamp(lp.Z, -hz, hz)))
		return V(q.X, g.Y, q.Z)
	end
	local TP = {
		SkipFlying = true, Find = function() return nil end, ClosestPoint = closest,
		Distance = function(p, g) local q = closest(p, g) return math.sqrt((q.X - g.X) ^ 2 + (q.Z - g.Z) ^ 2) end,
		Damage = function() hits += 1 end, Alive = function(p) return not p.Dead end,
	}
	W.Enemy:SetSolidProvider({ TP = TP, Solids = function() return solids end })
	local version, beat = 1, nil
	local CH
	if castle then
		W.Stub("CastleService", { Version = function() return version end, State = function() return st end, Rec = function(_, id) return recs[id] end })
		W.req("ReplicatedStorage/Shared/Data/GameConfig").Castle.On = true
		local rs = game:GetService("RunService")
		local real = rs.Heartbeat
		rs.Heartbeat = { Connect = function(_, f) beat = f end }
		CH = W.req("ServerScriptService/Services/CastleHunt")
		CH:Init()
		rs.Heartbeat = real
	end
	-- the player on a part in the middle
	local at = V(4, 3, 4)
	if castle then
		local best, d = nil, 1e9
		for _, p in pairs(st.Now.Parts) do
			local x, y, z = R.Grid.Centre(p)
			if x * x + z * z < d then best, d = V(x, y + 9, z), x * x + z * z end
		end
		at = best
	end
	rawset(W.Root, "Position", at)
	for i = 1, many do
		local a, r = i * 2.39996, 112 + (i % 40)
		W.Spawn({ At = V(math.cos(a) * r, 0, math.sin(a) * r), Speed = 14, Health = 1e9, Size = i % 25 == 0 and 2.4 or 1 })
	end
	local out = {}
	local function measure(name, frames)
		local t, nav, worst = 0, 0, 0
		for _ = 1, frames do
			local t0 = os.clock()
			W.Step(1 / 60)
			local t1 = os.clock()
			if beat then beat(1 / 60) end
			local t2 = os.clock()
			t += t1 - t0
			nav += t2 - t1
			worst = math.max(worst, t2 - t1)
		end
		table.insert(out, ("%s: monsters %.2f ms a frame, ways %.2f ms (worst %.2f)"):format(name, t / frames * 1000, nav / frames * 1000, worst * 1000))
	end
	measure("walking in", 240)
	measure("at the walls", 240)
	if castle then
		version += 1
		measure("a part has just gone", 60)
		local i = 0
		for _ = 1, 4 do -- the player runs through the open
			i += 1
			rawset(W.Root, "Position", V(60 + i * 8, 3, 60 - i * 10))
			measure("the player runs", 60)
		end
	end
	for _, l in ipairs(out) do print("  " .. l) end
	if CH then print(("  %d maps, %d fields, %d steps of work, %d hits"):format(CH:Stats().Maps, CH:Stats().Fields, CH:Stats().Work, hits)) end
	for e, n in pairs(H.rbx.Errors) do print("ERROR", n, e) end
end
print("300 monsters, no castle")
world(5, false, 300)
print("300 monsters, a castle of 60 parts")
world(5, true, 300)
print("the same, another castle")
world(9, true, 300)
