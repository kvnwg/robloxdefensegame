--!nocheck
-- replay.luau: the server and a client at once, outside Studio: the real act (Services.Acts.<Id> in harness.luau) fights a
-- small horde, and everything it sends (messages, attributes, where the monsters are) is shown by the real client code
-- (world.luau). film.luau uses it for "Real:<Id>", show_tests.luau to check that the act and the show speak the same language.
--   local step, R = Replay(W, id, { Height = 9 (the wall it stands on, 0 = the ground), Mobs = 24, Health = seconds of its DPS each,
--     Gap = seconds between them, From = Z they come from, Boss = true (the first one is a boss), Mutation, Seed, Wave,
--     State = "Die=Ruby" (a state of the show the harness can't give: here it has no player's profile),
--     Run = 26 (the player runs about among the monsters so many studs in front of the wall, and is drawn),
--     Junk = { ids of items the player's full bag deleted }, Waves = how many waves it has stood already,
--     Tower = { x0, x1, height, z0, depth, battlements (studs, may be left out) } (what it stands on instead of the wall), At = { x, y, z, yaw } (where it stands: on a tower's side),
--     Back = { x0, x1, height, z0, depth } (one more structure, behind it: the pilot's camera has to get past it),
--     With = { { Id, x, y, z, yaw, owner }, ... } (more turrets, of the player or of another one's UserId), Alive = at most so many monsters at once, Speed = the monsters', Lane = how wide they come,
--     Over = 12 (so many more, flyers that hover over what it stands on),
--     Next = 4 (so often, in seconds, the next wave starts), Night = true (RunState IsNight),
--     Combos = true (GameConfig.Combos: what turrets do together), Coat = { "Tarred", z } (a coat on whoever comes past that Z, for one no turret brings),
--     Castle = a scene of tools/castle/rooms_scenes.luau: its first turret is `id`, the others stand on it too, and its special rooms work
--       (the real Services.CastleRooms and Controllers.CastleRoomsController); its Even = true: all as strong as the first. R.Health(part id, share): it has that share of its health, 0 = broken,
--     Pilot = true (the player is on it, Services.PilotService listens: cockpit.luau) or "Average" (a robot on the server's side pilots it: what
--       somebody else sees), Lag = 0.05 (seconds a message is on its way, here and there) })
--   step(dt) before every W.Step(dt).  R.Got[name] = messages of that name, R.Killed, R.Problems(),
--   R.Act = the act's own table (its t), R.Stop(), R.Look(cf) = the server hears that the player's camera is there
local Harness = require("./harness")
local Bosses = require("./bosses")
local Robot = require("./robot")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3.new, roblox.CFrame.new

-- (the harness's colours are plain tables, the client's side has real ones)
local function real(v)
	if type(v) ~= "table" then return v end
	if v.R and v.G and v.B then return roblox.Color3.new(v.R, v.G, v.B) end
	if v.X and v.Y then return v end
	local list = {}
	for k, x in pairs(v) do list[k] = real(x) end
	return list
end

return function(W, id, o)
	o = o or {}
	local C = o.Castle
	local high = C and C.Turrets[1].Y or o.Height or 9
	local S = Harness.World({ Wave = o.Wave or 25, Seed = o.Seed or 1, Player = Harness.rbx.Vector3.new(0, high + 3, 60), Gate = Harness.rbx.Vector3.new(0, 0, o.From or -60),
		GameConfig = { Combos = o.Combos == true or C ~= nil } })
	local s3 = S.V3
	if o.Night then S.RunState:SetAttribute("IsNight", true) end
	S.StartTurrets()
	local tower = o.Tower or { -18, 18, high, 0, 6 }
	local hosts = {} -- [part id of the castle] = placed structure
	for i, b in ipairs(C and C.Solid or {}) do
		hosts[i] = S.Wall(b)
		hosts[i].Castle = i
	end
	local wall = C and hosts[C.Turrets[1].On] or tower[3] > 0 and S.Wall({ X = (tower[1] + tower[2]) / 2, Z = tower[4] + tower[5] / 2, W = tower[2] - tower[1], H = tower[3], D = tower[5] }) or nil
	local stand = o.At or C and { C.Turrets[1].X, high, C.Turrets[1].Z, C.Turrets[1].Yaw } or { 0, high, 3, 0 }
	local obj = S.Turret1(id, { X = stand[1], Z = stand[3], Y = stand[2], Yaw = stand[4], Host = wall, Mutation = o.Mutation,
		Entry = o.Waves and { ItemId = id, Mutation = o.Mutation, Act = { W = o.Waves } } or nil })
	if o.Ask then assert(S.Acts:Ask(obj.Owner, obj.Id, o.Ask), id .. " doesn't take " .. o.Ask) end
	for _, junk in ipairs(o.Junk or {}) do S.Acts:Junk(S.Player, junk) end
	local item = obj.Item
	local dps = item.Stats.Damage * item.Stats.FireRate
	-- one clock for both sides (a second replay goes on from the first)
	local late = W.Now - S.rbx.Clock() - 1e6
	if late > 0 then S.rbx.Advance(late) end
	W.Now = S.rbx.Clock() + 1e6
	if not W.Show then
		W.Combos = o.Combos or C ~= nil
		if C then W.Castle() end
		W.Start()
	end
	local model = W.Place(id, CF(stand[1], stand[2], stand[3]) * roblox.CFrame.Angles(0, math.rad(stand[4]), 0), { Act = real(item.Act), ModelScale = item.ModelScale, Rarity = item.Rarity })
	model:SetAttribute("Mutation", o.Mutation)
	local others = {} -- { server's, client's }
	local with = table.clone(o.With or {})
	for i, t in ipairs(C and C.Turrets or {}) do if i > 1 then table.insert(with, { t.Id, t.X, t.Y, t.Z, t.Yaw, On = t.On }) end end
	for _, e in ipairs(with) do
		local b = S.Turret1(e[1], { X = e[2], Z = e[4], Y = e[3], Yaw = e[5] or 0, Host = e.On and hosts[e.On] or e[3] > 0 and wall or nil, Dps = C and C.Even and dps or nil })
		local it = b.Item
		table.insert(others, { b, (W.Place(e[1], CF(e[2], e[3], e[4]) * roblox.CFrame.Angles(0, math.rad(e[5] or 0), 0), { Act = real(it.Act), ModelScale = it.ModelScale, Rarity = it.Rarity, Owner = e[6] })) })
	end

	local R = { Obj = obj, Got = {}, Killed = 0, Model = model, Item = item, Problems = S.Problems, Act = S.Acts:Get(obj), S = S, Others = others }
	function R.Look(cf)
		local p, d = cf.Position, cf.LookVector
		S.LookRaw(s3(p.X, p.Y, p.Z), s3(d.X, d.Y, d.Z), 50)
	end
	local mine = {} -- server monster -> client model
	local conv
	function conv(v)
		if type(v) ~= "table" then return v end
		if v.LookVector then return roblox.CFrame.lookAt(conv(v.Position), conv(v.Position + v.LookVector), conv(v.UpVector)) end
		if v.X and v.Y and v.Z then return V3(v.X, v.Y, v.Z) end
		if v.IsA then return mine[v] or false end -- (a monster's model; false: this client hasn't got it)
		local list = {}
		for i, x in ipairs(v) do list[i] = conv(x) end
		return list
	end
	local lag, wire = o.Lag or 0, {}
	local stands -- (what it stands on, as this client has it: a plain wall. The pictures draw their own.)
	if wall and o.Pilot then
		local hb, list = W.New("Part"), W.Shared("Util", "ItemCatalog").Everything
		stands = W.New("Model")
		for _, it in ipairs(list) do if it.Kind == "Wall" and not it.Fortress then stands:SetAttribute("ItemId", it.Id) break end end
		for k, v in pairs({ Category = "Structure", Kind = "Wall", PlacedId = "Wall1" }) do stands:SetAttribute(k, v) end
		hb.Size, hb.Transparency, hb.Parent = V3(tower[2] - tower[1], tower[3], tower[5]), 1, stands
		hb.CFrame = CF((tower[1] + tower[2]) / 2, tower[3] / 2, tower[4] + tower[5] / 2)
		stands.PrimaryPart, stands.Parent = hb, W.Workspace.Placed
		model:SetAttribute("ManHost", "Wall1")
	end
	W.Boxes = wall and { { tower[1], tower[2], 0, tower[3], tower[4], tower[4] + tower[5] } } or {}
	local back = o.Back
	if back then table.insert(W.Boxes, { back[1], back[2], 0, back[3], back[4], back[4] + back[5] }) end
	-- the special rooms: whom they serve by the real rules, what they do by the real service, what one sees by the real controller
	local Castle, rooms = nil, {} -- { server's model, client's model, part }
	if C then
		W.Boxes = {} -- (what stands on the ground: it isn't the ground)
		local req = function(name) return S.req("ReplicatedStorage/Shared/" .. name) end
		req("Data/GameConfig").Castle.On = true
		local Rules, D, Graph = req("Util/RoomRules"), req("Data/CastleRooms"), req("Util/CastleGraph")
		Castle = S.req("ServerScriptService/Services/CastleRooms")
		local objs, turrets = {}, {}
		for i, t in ipairs(C.Turrets) do
			local ob = i == 1 and obj or others[#others - #C.Turrets + i][1]
			objs[ob.Id] = ob
			table.insert(turrets, { Id = ob.Id, Item = ob.Item.Id, On = t.On, At = ob.CFrame.Position })
			local own = i == 1 and model or others[#others - #C.Turrets + i][2]
			own:SetAttribute("PlacedId", ob.Id)
		end
		for i, b in ipairs(C.Solid) do -- (every part is drawn; a room has loose things)
			local p = b.Part
			local m, frame = W.New("Model"), W.New("Part")
			frame.Name, frame.Transparency, frame.Size, frame.Parent = "Frame", 1, V3(b.W, b.H, b.D), m
			if p.Turn % 2 == 1 then frame.Size = V3(b.D, b.H, b.W) end
			frame.CFrame = CF(b.X, b.BaseY + b.H / 2, b.Z) * roblox.CFrame.Angles(0, p.Turn * math.pi / 2, 0)
			m.PrimaryPart, m.Parent = frame, W.Workspace.Placed
			m:SetAttribute("Health", 100)
			m:SetAttribute("MaxHealth", 100)
			if p.Room then
				local spots, corner = C.Dress(p)
				m:SetAttribute("Style", p.Style)
				m:SetAttribute("Room", p.Room)
				m:SetAttribute("RoomSpots", spots)
				m:SetAttribute("RoomTop", corner)
			end
			W.Tag(m, "CastlePart")
			rooms[i] = { hosts[i].Model, m, p }
		end
		local up = {} -- [part id] = false: it has broken
		R.Shares = {} -- [part id] = its share, once it was told
		function R.Work()
			local ix, list = Graph.Index({}), {}
			for i, p in ipairs(C.Parts) do if up[i] ~= false then Graph.Put(ix, p) end end
			local of = Rules.Work(ix, turrets)
			for id, ids in pairs(of) do
				local p = C.Parts[id]
				local kind = Rules.KindOf(p)
				local r = { Id = id, Kind = kind, R = D.Rooms[kind], Item = (Rules.Read(p.Room)).Id, Model = hosts[id].Model, Obj = hosts[id], Serves = {}, Next = 0,
					Wets = D.Rooms[kind].Coat and Rules.Wets(ix, p) or nil }
				for i, tid in ipairs(ids) do r.Serves[i] = objs[tid] end
				table.insert(list, r)
			end
			table.sort(list, function(a, b) return a.Id < b.Id end)
			Castle:Use(list)
		end
		function R.Health(id, share)
			rooms[id][2]:SetAttribute("Health", 100 * share)
			R.Shares[tostring(id)] = share
			if (up[id] ~= false) ~= (share > 0) then
				up[id] = share > 0
				R.Work()
			end
		end
		R.Work()
		R.Castle, R.Rooms = Castle, rooms
	end
	if o.Pilot then
		R.Robot = Robot.On(S, obj, o.Pilot == true and "Idle" or o.Pilot, { Lag = lag, Seed = o.Seed })
		-- (Services.ManningService says it to him)
		W.Player:SetAttribute("ManningRange", S.Turret:RangeOf(obj))
		W.OnServer = function(name, ...) table.insert(wire, { W.Now + lag, name, table.pack(...) }) end
	end
	local batches, rides = {}, {}
	S.rbx.OnSend = function(remote, at, list, ...)
		if remote == "ManRide" then -- (a turret that fires its pilot: cockpit.luau Body)
			local m = table.pack(W.Player.UserId, list, ...)
			for i = 2, 6 do m[i] = conv(m[i]) end
			if m[7] then m[7] = { Flip = m[7].Flip, Flips = table.clone(m[7].Flips), Down = m[7].Down, Seat = m[7].Seat and conv(m[7].Seat) } end
			table.insert(rides, { m, W.Now + lag })
		end
		if remote ~= "TurretShow" then return end
		local out = {}
		for i, msg in ipairs(list) do
			out[i] = {}
			for k, v in ipairs(msg) do out[i][k] = conv(v) end
			R.Got[msg[2]] = (R.Got[msg[2]] or 0) + 1
			R.Last = msg
		end
		table.insert(batches, { at, out, W.Now + lag })
	end
	local function sync(from, to, names)
		for k, v in pairs(from:GetAttributes()) do
			if not names or names[k] or string.sub(k, 1, 4) == "Act_" or string.sub(k, 1, 4) == "Copy" then to:SetAttribute(k, conv(v)) end
		end
		for k in pairs(to:GetAttributes()) do
			if (names and names[k] or string.sub(k, 1, 4) == "Act_" or string.sub(k, 1, 4) == "Copy") and from:GetAttribute(k) == nil then to:SetAttribute(k, nil) end
		end
	end
	local ROOM = { Serves = true, Cook = true, Spit = true, Wets = true, Beat = true, Blow = true, Strike = true, Gaze = true, GazeAt = true }
	local TURRET = { Rooms = C ~= nil or nil, Charged = C ~= nil or nil, ShowId = true, AimAt = true, AimTime = true, DpsFactor = true, PilotSkill = true, Piloting = true, PilotAs = true, PilotFrom = true, ManSeat = true }
	local MONSTER = { HoldKind = true, HoldUntil = true, GoneKind = true, ShrugAt = true, BurnUntil = true, SoakUntil = true, Dead = true,
		TinyUntil = true, TinyTo = true, Coat = o.Combos or C ~= nil, Health = o.Combos or C ~= nil }
	local forced, value = (o.State or ""):match("^(%w+)=(%w+)$")
	-- (Boss on a Leash: the copies the server's BossPets makes are of the pretend server's empty monsters; these are the real ones)
	if forced == "Boss" then Bosses.Add(W, value) end
	local first = obj.Model:GetAttribute("Act_Boss")
	if first then Bosses.Add(W, first) end

	local stones = {}
	local mobs, made, over, start, dead, waves = {}, 0, 0, W.Now, {}, 1
	if tower[6] then -- battlements round the top of the tower, so many studs high
		local x0, x1, y, z0, z1 = tower[1], tower[2], tower[3], tower[4], tower[4] + tower[5]
		local function stone(x, z)
			local p = W.New("Part")
			p.Size, p.Color, p.Material = V3(2, tower[6], 2), roblox.Color3.fromHex("9a9a9a"), roblox.Enum.Material.SmoothPlastic
			p.CFrame, p.Parent = CF(x, y + tower[6] / 2, z), W.Workspace.Map
			table.insert(stones, p)
		end
		for x = x0 + 1, x1 - 1, 4 do stone(x, z0 + 1) stone(x, z1 - 1) end
		for z = z0 + 5, z1 - 5, 4 do stone(x0 + 1, z) stone(x1 - 1, z) end
	end
	local body = {} -- the running player: { part, where on them }
	if o.Run then
		for _, e in ipairs({ { 0, 1, 0, 1.9, 2, 1, "22304f" }, { 0, 3, 0, 2, 2, 1, "ff8a2b" }, { -1.5, 3, 0, 1, 2, 1, "f2c095" }, { 1.5, 3, 0, 1, 2, 1, "f2c095" },
			{ 0, 4.6, 0, 1.2, 1.2, 1.2, "f2c095" }, { 0, 5.3, 0, 1.3, 0.4, 1.3, "5a3018" } }) do
			local p = W.New("Part")
			p.Size, p.Color, p.Material, p.Parent = V3(e[4], e[5], e[6]), roblox.Color3.fromHex(e[7]), roblox.Enum.Material.SmoothPlastic, W.Workspace.Map
			table.insert(body, { p, CF(e[1], e[2], e[3]) })
		end
	end
	local function run(t)
		local function at(u) return V3(11 * math.sin(u * 1.3), 0, -o.Run + 8 * math.sin(u * 2.1)) end
		local p, q = at(t), at(t + 0.05)
		local cf = CF(p, V3(q.X, 0, q.Z)) * CF(0, 0.3 * math.abs(math.sin(t * 9)), 0)
		for _, e in ipairs(body) do e[1].CFrame = cf * e[2] end
		rawset(S.Root, "CFrame", S.rbx.CFrame.new(s3(p.X, 3, p.Z)))
		rawset(S.Root, "Position", s3(p.X, 3, p.Z))
	end
	function R.Stop()
		S.rbx.OnSend, W.OnServer = nil, nil
		if R.Robot then R.Robot.Off() end
		model:Destroy()
		if stands then stands:Destroy() end
		for _, e in ipairs(others) do e[2]:Destroy() end
		for _, e in ipairs(mobs) do e.M:Destroy() end
		for _, e in ipairs(dead) do e.M:Destroy() end
		for _, e in ipairs(body) do e[1]:Destroy() end
		for _, p in ipairs(stones) do p:Destroy() end
	end
	return function(dt)
		if o.Run then run(W.Now - start) end
		if o.Next and W.Now - start >= o.Next * waves then
			waves += 1
			S.RunState:SetAttribute("WaveLive", false)
			S.RunState:SetAttribute("Wave", (o.Wave or 25) + waves - 1)
			S.RunState:SetAttribute("WaveLive", true)
		end
		while over < (o.Over or 0) do
			over += 1
			local a, far = over * 2.4, (over / o.Over) ^ 0.5 * 0.42
			local st = S.Spawn({ Health = dps * (o.Health or 1.5), Size = 1, Flying = true, Speed = 0.001,
				At = s3((tower[1] + tower[2]) / 2 + math.cos(a) * far * (tower[2] - tower[1]), 0, tower[4] + tower[5] / 2 + math.sin(a) * far * tower[5]) })
			local m = W.Monster(V3(0, 0, 0), math.pi, { Size = 1 })
			mine[st.Model] = m
			table.insert(mobs, { S = st, M = m, High = 2.4 })
		end
		while made < (o.Mobs or 24) and W.Now - start >= made * (o.Gap or 0.25) and #mobs < (o.Alive or math.huge) do
			made += 1
			local big = made % 9 == 5
			local boss = o.Boss and made == 1
			local size = boss and 3 or big and 1.7 or 1
			local st = S.Spawn({ Health = dps * (o.Health or 1.5) * (boss and 40 or big and 4 or 1), Size = size, Boss = boss or nil, Speed = o.Speed or 9, Offset = s3((made * 37 % 19 - 9) * (o.Lane or 1), 0, 0) })
			local m = W.Monster(V3(0, 0, 0), math.pi, { Size = size })
			mine[st.Model] = m
			table.insert(mobs, { S = st, M = m, High = 2.4 * size })
		end
		while wire[1] and wire[1][1] <= W.Now do
			local e = table.remove(wire, 1)
			local remote = S.Remotes:FindFirstChild(e[2])
			if remote then remote.OnServerEvent:Fire(S.Player, table.unpack(e[3], 1, e[3].n)) end
		end
		if R.Robot then R.Robot.Step(dt) end
		if Castle then Castle:Step(S.rbx.Clock()) end
		S.Step(dt)
		for i = #mobs, 1, -1 do
			local e = mobs[i]
			local root = e.S.Model.PrimaryPart
			local p = root and root.CFrame -- (none any more: it died and its body is gone)
			if p then
				local look = p.LookVector
				W.Go(e.M, V3(p.X, p.Y - e.High, p.Z), math.atan2(-look.X, -look.Z))
				if o.Coat and not e.Coat and p.Z > o.Coat[2] and e.S.Health > 0 then
					e.Coat = true
					S.req("ServerScriptService/Services/Combos").Coat(R.Act, e.S, o.Coat[1])
				end
				sync(e.S.Model, e.M, MONSTER)
			end
			if not S.Enemy:IsAlive(e.S) then
				R.Killed += 1
				table.remove(mobs, i)
				table.insert(dead, { M = e.M, At = W.Now + 0.4 }) -- (the game's ragdoll isn't here: it just goes)
				e.M:SetAttribute("Dead", true)
			end
		end
		for i = #dead, 1, -1 do
			if W.Now >= dead[i].At then
				dead[i].M:Destroy()
				table.remove(dead, i)
			end
		end
		if forced then obj.Model:SetAttribute("Act_" .. forced, value) end
		sync(obj.Model, model, TURRET)
		for _, e in ipairs(others) do sync(e[1].Model, e[2], TURRET) end
		for _, e in ipairs(rooms) do sync(e[1], e[2], ROOM) end
		while rides[1] and rides[1][2] <= W.Now do
			local remote = W.Inside.Remotes:FindFirstChild("ManRide")
			local m = table.remove(rides, 1)[1]
			if remote then remote.OnClientEvent:Fire(table.unpack(m, 1, 7)) end
		end
		while batches[1] and batches[1][3] <= W.Now do
			local b = table.remove(batches, 1)
			W.Remote.OnClientEvent:Fire(b[1], b[2])
		end
	end, R
end
