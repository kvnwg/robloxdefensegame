--!nocheck
-- Tests of a castle's special rooms (docs/design-review/castle/COMBOS.md part 11): the data of the 55, whom they serve (Util.RoomRules),
-- where their loose things go (Util.RoomModels), and what the real CastleService and PlacementService do with them: out of the bag
-- and back, the structure slots, undo, saved castles, checkpoints of every kind, and nothing at all with the switches off.
-- Run from the repo root: lune run tools/castle/room_tests.luau
local process = require("@lune/process")
local W = require("./fake_server")
local PS, CS, State, flush = W.PS, W.CS, W.State, W.flush
local shared = W.shared
local V3 = W.roblox.Vector3.new
local Data = W.require(shared.Data.CastleRooms)
local Combos = W.require(shared.Data.Combos)
local Parts = W.require(shared.Data.CastleParts)
local Rules = W.require(shared.Util.RoomRules)
local Style = W.require(shared.Util.CastleStyle)
local Models = W.require(shared.Util.RoomModels)
local Graph = W.require(shared.Util.CastleGraph)
local Plan = W.require(shared.Util.CastlePlan)
local Body = W.require(shared.Util.CastleBody)
local Catalog = W.require(shared.Util.ItemCatalog)

local checks, failed = 0, 0
local function check(name, ok, detail)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
	return ok
end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

---------------------------------------------------------------- the 55
do
	local n, per = 0, {}
	for _, it in ipairs(Catalog.All) do
		if it.Category == "Structure" and W.Config.Castle.Replaces[it.Kind] then
			n += 1
			local e = Data.Items[it.Id]
			if check("a room for " .. it.Id, e and Data.Rooms[e[1]]) then
				per[e[1]] = (per[e[1]] or 0) + 1
				check(it.Id .. " looks like one of the four", Style.Free(e[2]), e[2])
			end
		end
	end
	check("55 of them", n == 55 and count(Data.Items) == 55, n .. " / " .. count(Data.Items))
	check("eight rooms, each with some", count(per) == 8 and #Data.Order == 8 and count(Data.Rooms) == 8)
	local themes = W.require(shared.Data.CastleFurniture).Themes
	for kind, R in pairs(Data.Rooms) do
		check(kind .. " is a castle part", Parts.Build.Shapes[R.Shape] ~= nil)
		check(kind .. " serves turrets or wets monsters", (R.Goes ~= nil) ~= (R.Coat ~= nil))
		check(kind .. " has furniture", themes[R.Theme] ~= nil, R.Theme)
		check(kind .. " has a role", type(R.Role) == "string" and #R.Role <= 34)
		if R.Goes then
			local fit = 0
			for id in pairs(Combos.Turrets) do if Rules.Fits(kind, id) then fit += 1 end end
			check(kind .. " has turrets to serve", fit >= 3, fit)
		end
	end
	local low = Rules.Serves(Catalog.Get("TimberShack"))
	check("a Common serves 2, an Epic 3, a Divine 4", low == 2 and Rules.Serves(Catalog.Get("CrystalBastion")) >= 3 and Rules.Serves(Catalog.Get("EternityCitadel")) == 4)
end

---------------------------------------------------------------- off: they are what they were
W.Config.Combos = false
check("without Combos no structure is a room", Rules.Of("TimberShack") == nil and Rules.Kind("TimberShack") == "Kitchen")
W.Config.Combos = true
check("with both switches it is", Rules.Of("TimberShack") == "Kitchen")
for _, kind in ipairs(Data.Order) do check(kind .. " is built", Data.Rooms[kind].Built == true) end
Data.Rooms.StormSpire.Built = nil
check("one that isn't built wouldn't be", Rules.Of("IronColossusWall") == nil and Rules.Label("IronColossusWall") == nil)
Data.Rooms.StormSpire.Built = true
check("a turret isn't", Rules.Of("RockGoat") == nil)

---------------------------------------------------------------- the text
do
	local e = { ItemId = "MarbleFortress", Mutation = "Golden", Trait = nil, SellValue = 1234.9 }
	local text = Rules.Write(e)
	local item, mutation, trait, worth = Rules.Read(text)
	check("there and back", item and item.Id == "MarbleFortress" and mutation == "Golden" and trait == nil and worth == 1234)
	check("as a bag entry", Rules.Entry(text).ItemId == "MarbleFortress" and Rules.Entry(text).Mutation == "Golden")
	for _, bad in ipairs({ "", "X|||1", "RockGoat|||1", "MarbleFortress", "MarbleFortress|||-1", "MarbleFortress|||1|2", ("a"):rep(200), 5, {}, false }) do
		check("no room: " .. tostring(bad), Rules.Read(bad) == nil and Rules.ShapeOf(bad) == nil)
	end
	check("the shape of a kitchen", Rules.ShapeOf(text) == "Room")
end

---------------------------------------------------------------- whom it serves
local function K(id) return Rules.Write({ ItemId = id, SellValue = 1 }) end
local function ixOf(list)
	local ix = Graph.Index({})
	for i, p in ipairs(list) do
		Graph.Put(ix, { Id = i, Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0, Room = p[6] })
	end
	return ix
end
do
	-- a kitchen (18 studs, 8 steps) with a wall on its right, a room on it and one far off
	local ix = ixOf({ { "Room", 0, 0, 0, 0, K("TimberShack") }, { "Room", 8, 0 }, { "Room", 0, 0, 1 }, { "Room", 24, 0 }, { "Room", 0, 8, 0, 0, K("MarbleFortress") } })
	local at = V3(9, 14, 9)
	local reach = Rules.Reach(ix, ix.Parts[1])
	check("it reaches what touches it and what stands on it", reach[1] and reach[2] and reach[3] and reach[5] and not reach[4])
	local function t(id, item, on, x) return { Id = id, Item = item, On = on, At = at + V3(x or 0, 0, 0) } end
	local of, by = Rules.Work(ix, { t("a", "RockGoat", 1, 9), t("b", "RockGoat", 2, 10), t("c", "RockGoat", 3, 1), t("d", "RockGoat", 4, 1), t("e", "SnowballRoller", 1), { Id = "f", Item = "RockGoat", At = at } })
	check("the nearest two of a Common", #of[1] == 2 and of[1][1] == "c", table.concat(of[1], ","))
	check("one of a kind is enough: the second kitchen takes who is left", by.a.Kitchen == 1 and by.c.Kitchen == 1 and (not by.b or by.b.Kitchen ~= 1))
	check("nobody beside it, nobody far off, nobody who doesn't eat", not by.d and not by.e and not by.f)
	check("copycat eats too, as itself", Rules.Fits("Kitchen", "Copycat") == (table.find(Combos.Turrets.Copycat.Goes, "Eats") ~= nil))
	-- on the ground, right up against it (the kitchen is 18 studs wide, its middle at 9, 9)
	local function g(x, z, half) return { Id = "g", Item = "RockGoat", At = V3(x, 2, z), Half = half } end
	check("on the ground, 3 studs from its wall: fed", #Rules.Work(ix, { g(-5.9, 9, 3) })[1] == 1)
	check("4 studs from it: not", #Rules.Work(ix, { g(-7.1, 9, 3) })[1] == 0)
	check("round the corner: as the crow flies", #Rules.Work(ix, { g(-5, -5, 3) })[1] == 0 and #Rules.Work(ix, { g(-3, -3, 3) })[1] == 1)
	local up = ixOf({ { "Room", 0, 0, 0 }, { "Room", 0, 0, 1, 0, K("TimberShack") } })
	check("under a kitchen upstairs: not", #Rules.Work(up, { g(-5, 9, 3) })[2] == 0)
	-- who would be fed if he stood there
	local function w(list, parts, mine) return Rules.Wants(ix, list, parts or {}, mine or {}, Rules.Links(ix, list, parts or {}, mine or {})) end
	local two = { t("a", "RockGoat", 1, 9), t("c", "RockGoat", 1, 1) }
	local far = { Id = "h", Item = "RockGoat", At = at + V3(-60, 0, 0) }
	local wants = w({ far }, nil, { h = true })
	check("a goat in the hand, far off: both kitchens want it, the nearest first", #wants == 2 and wants[1].Part == 1 and wants[2].Part == 5, #wants)
	check("one that is full doesn't", #w({ two[1], two[2], far }, nil, { h = true }) == 1)
	check("a log roller in the hand: none", #w({ { Id = "h", Item = "SnowballRoller", At = far.At } }, nil, { h = true }) == 0)
	wants = w({ far, { Id = "i", Item = "ChickenCoop", At = at + V3(-30, 0, 0) }, { Id = "j", Item = "SnowballRoller", At = at } }, { [1] = true })
	check("a kitchen in the hand: who is hungry, the nearest first", #wants == 2 and wants[1].Turret.Id == "i" and wants[2].Turret.Id == "h", #wants)
	check("who hangs on it has a line instead", #w({ two[1] }, { [1] = true }) == 0)
	-- free sides of a spout
	local ix2 = ixOf({ { "TowerSquare", 0, 0, 0, 0, K("StoneKeep") }, { "Wall", 6, 2 } })
	local sides = Rules.Outer(ix2, ix2.Parts[1])
	check("a side with something against it isn't free", #sides == 3 and not table.find(sides, 2), table.concat(sides, ","))
	local wets = Rules.Wets(ix2, ix2.Parts[1])
	check("a Common spout uses two, the front first", #wets == 2 and wets[1].Side == 1)
	local w = wets[1]
	check("16 studs out, on the ground", math.abs(w.Size.Z - 16) < 0.01 and math.abs(w.CFrame.Position.Y) < 0.01 and w.CFrame.LookVector.Z < -0.99, w.CFrame)
	for turn = 0, 3 do -- turned: its front looks where the part looks
		local ix3 = ixOf({ { "TowerSquare", 0, 0, 1, turn, K("StoneKeep") } })
		local b = Rules.Wets(ix3, ix3.Parts[1])[1]
		local want = Body.Cells(ix3.Parts[1]).LookVector
		check("turned " .. turn, (b.CFrame.LookVector - want).Magnitude < 0.01 and math.abs(b.CFrame.Position.Y) < 0.01)
	end
	check("pairs: tar and a toaster", #Rules.Pairs("TarKettle", "GiantToaster") == 1 and Rules.Pairs("TarKettle", "GiantToaster")[1].Coat == "Tarred")
	check("pairs: a goat behind snowballs", (Rules.Pairs("RockGoat", "SnowballRoller")[1] or {}).From == 2)
	check("no pair: two goats", #Rules.Pairs("RockGoat", "RockGoat") == 0)
end

---------------------------------------------------------------- where its things go
do
	for kind, P in pairs(Models.Place) do
		local ctx = Models.Picture(kind, 4)
		check(kind .. " has its things", #Models.Boxes(kind, ctx) >= 10 and #Models.Boxes(kind, ctx) <= 120, -- (four lions, four doors)
			 #Models.Boxes(kind, ctx))
		check(kind .. " finds a place on its front", ctx.Spots[1] and ctx.Spots[1].Side == 1 and ctx.Spots[1].U == 0)
		local long = Parts.Build.Shapes[Data.Rooms[kind].Shape].Cells[1]
		local door = (long - Parts.Build.Door.Width) / 2
		local spots = Models.Spots(kind, { 1, 2, 4, 3 }, { { 1, door } }, {}, 1)
		if P.Wall[2] < Parts.Build.Door.Top and not P.High then
			check(kind .. " keeps off a doorway", spots[1] and (spots[1].Side ~= 1 or math.abs(spots[1].U) >= ((P.Small and math.abs(spots[1].U) >= P.Small[2] and P.Small[1] or P.Wall[1]) + Parts.Build.Door.Width) / 2))
		end
		-- every side: the door on the same spot of the world is avoided
		for side = 1, 4 do
			local a = Models.Spots(kind, { side }, { { side, 1 } }, {}, 1)[1]
			if a and P.Wall[2] < Parts.Build.Door.Top then
				local mid = 1 + Parts.Build.Door.Width / 2 - long / 2
				if side >= 3 then mid = -mid end
				check(kind .. " keeps off a door in the corner of side " .. side, math.abs(a.U - mid) >= (P.Wall[1] + Parts.Build.Door.Width) / 2, a.U .. " / " .. mid)
			end
		end
		if P.Top then
			check(kind .. " takes the back right corner", Models.Corner(kind, {}, {}) == 3)
			check(kind .. " keeps off a ladder", Models.Corner(kind, { { long - 7, long - 7, long - 1, long - 1 } }, {}) ~= 3)
			check(kind .. " gives way to what stands on it", Models.Corner(kind, { { 0, 0, long, long } }, {}) == 0)
		end
	end
	-- a round tower has no wall beside a doorway: the ice house gets a low one over it
	local door = { { 1, (24 - Parts.Build.Door.Width) / 2 } }
	local over = Models.Spots("IceHouse", { 1, 2 }, door, {}, 2)
	check("the ice house over a doorway", #over == 2 and over[1].Side == 1 and over[1].U ~= 0 and math.abs(over[1].U) < 1 and over[2].U == 0, #over)
	local lowest = math.huge
	for _, b in ipairs(Models.Boxes("IceHouse", { Spots = { over[1] }, Corner = 0 })) do lowest = math.min(lowest, (b.CFrame.Position.Y - b.Size.Y / 2) / Parts.Cube + Parts.Build.Rows / 2) end
	check("and nothing of it hangs into that", lowest >= Parts.Build.Door.Top - 1, lowest)
	check("a turret in front of it: on another side", Models.Spots("TarKettle", { 1, 3 }, {}, { { -3, 2, -9, 3, 6, -4 } }, 1)[1].Side == 3)
	for _, kind in ipairs({ "Kitchen", "Forge", "Windmill", "StormSpire", "Observatory" }) do
		check(kind .. " puts something beside a turret", #Models.Token(kind) >= 1 and Models.Beside(kind, V3(4, 4, 4)) ~= nil)
	end
	local seen = {}
	for _, kind in ipairs(Data.Order) do
		local at = Models.Beside(kind, V3(5, 4, 5))
		if at then
			local key = ("%.1f %.1f"):format(at.Position.X, at.Position.Z)
			check(kind .. " has its own place beside it", not seen[key])
			seen[key] = true
		end
	end
	for _, name in ipairs({ "Bun", "Cheese", "Fish", "Nothing" }) do check("a snack: " .. name, #Models.Snack(name) >= 2) end
end

---------------------------------------------------------------- the server
local me = W.Player(1)
local slots = 3
W.fakes.LuckService.PlaceLimits = function() return 99, slots end
W.saves[1] = { Index = { Items = { MarbleFortress = 1, TimberShack = 3 } } }
local function bag() return W.bags[me].Inventory end
local function have(id) local n = 0 for _, e in ipairs(bag()) do if e.ItemId == id then n += 1 end end return n end
local function give(id, more)
	local e = { ItemId = id, SellValue = 10 }
	for k, v in pairs(more or {}) do e[k] = v end
	return W.fakes.RunPlayerService:AddItem(me, e).Uid
end
local function build(shape, x, z, level, more)
	local d = { Shape = shape, X = x, Z = z, Level = level or 0, Turn = 0 }
	for k, v in pairs(more or {}) do d[k] = v end
	local ok, why, id = CS:Build(me, d)
	flush()
	return ok and id, why
end
local function model(id) return CS:Rec(id).Model end
local function wave(live) State:SetAttribute("State", live and "Wave" or "Intermission") State:SetAttribute("WaveLive", live) flush() end
wave(false)

local k = give("MarbleFortress", { Mutation = "Golden" })
local id, why = build("Wall", 0, 0, 0, { Uid = k })
check("a kitchen isn't a wall", not id and have("MarbleFortress") == 1, why)
id, why = build("Room", 0, 0, 0, { Uid = k, Style = "MarbleFortress" })
check("a kitchen goes up", id, why)
check("out of the bag", have("MarbleFortress") == 0)
check("its slot is taken", select(2, PS:CountKinds(me)) == 1 and me:GetAttribute("StructuresPlaced") == 1)
check("it says what it is", Rules.KindOf({ Room = model(id):GetAttribute("Room") }) == "Kitchen" and model(id):GetAttribute("Theme") == "Kitchen")
check("in marble, and it knows whose look it wears", model(id):GetAttribute("Style") == "Marble" and model(id):GetAttribute("Look") == "MarbleFortress")
check("its hatch and its chimney have a place", model(id):GetAttribute("RoomSpots") ~= "" and model(id):GetAttribute("RoomTop") > 0, model(id):GetAttribute("RoomSpots"))
check("no turret on the chimney's corner", string.find(model(id):GetAttribute("Keep"), "%d") ~= nil)
check("used once only", not build("Room", 12, 0, 0, { Uid = k }))

local ok = CS:Undo(me, true) flush()
check("taken back: in the bag again, golden", ok and have("MarbleFortress") == 1 and bag()[1].Mutation == "Golden" and select(2, PS:CountKinds(me)) == 0)
ok, why = CS:Undo(me, false) flush()
check("done again: out of it", ok and have("MarbleFortress") == 0, why)
ok = CS:Undo(me, true) flush()
table.clear(bag())
ok, why = CS:Undo(me, false) flush()
check("not when it was sold meanwhile", not ok and why == "That room isn't in your bag any more", why)
ok = CS:Undo(me, false) flush()
check("and the second time that step is dropped", me:GetAttribute("CastleRedo") == 0)

-- a plain room that stands becomes one
local plain = build("Room", 0, 0, 0, { Style = "Timber" })
local shack = give("TimberShack")
ok, why = CS:Room(me, plain, shack) flush()
check("a room that stands becomes a kitchen", ok and model(plain):GetAttribute("Room") ~= nil and have("TimberShack") == 0, why)
local better = give("MarbleFortress")
ok = CS:Room(me, plain, better) flush()
check("a better one takes its place, the old one is in the bag", ok and have("TimberShack") == 1 and have("MarbleFortress") == 0 and select(2, PS:CountKinds(me)) == 1)
CS:Undo(me, true) flush()
CS:Undo(me, true) flush()
check("taken back twice: a plain room", model(plain):GetAttribute("Room") == nil and model(plain):GetAttribute("RoomSpots") == nil and have("TimberShack") == 1 and have("MarbleFortress") == 1)
CS:Undo(me, false) flush()
check("and forth", model(plain):GetAttribute("Room") ~= nil and have("TimberShack") == 0)
ok = CS:Move(me, plain, { X = 2, Z = 0, Level = 0, Turn = 1 }) flush()
check("moved it stays one", ok and CS:State().Plan.Parts[plain].Room ~= nil and have("TimberShack") == 0)
local other = give("ClayBrickWall")
check("a wall that stands doesn't", not CS:Room(me, build("Wall", 20, 20), other))
ok, why = CS:Take(me, plain) flush()
check("taken down: in the bag", ok and have("TimberShack") == 1, why)

-- the slots
table.clear(bag())
local ids = {}
for i = 1, 3 do ids[i] = build("Room", (i - 1) * 8, 0, 0, { Uid = give("TimberShack") }) end
check("three fit", ids[1] and ids[2] and ids[3])
id, why = build("Room", 0, 8, 0, { Uid = give("ClayBrickWall") })
check("a fourth doesn't", not id and why == "Every structure slot is taken", why)
check("and is in the bag still", have("ClayBrickWall") == 1)
ok = CS:Room(me, ids[1], bag()[1].Uid) flush()
check("but it may take the place of one", ok and have("ClayBrickWall") == 0 and have("TimberShack") == 1)

-- a fight: broken, and back after the wave
wave(true)
CS:Rec(ids[1]).Obj:Hit(1e9)
flush()
check("broken in a fight", CS:Rec(ids[1]).Obj == nil and select(2, PS:CountKinds(me)) == 3)
wave(false)
check("it stands again, still a forge", CS:Rec(ids[1]).Obj ~= nil and Rules.KindOf({ Room = model(ids[1]):GetAttribute("Room") }) == "Forge")

-- saved castle: with what the bag has, else plain
check("saved", CS:SaveDesign(me, 1))
check("the save is only plain values", (function()
	local function plainOnly(t) for a, b in pairs(t) do if type(b) == "table" then if not plainOnly(b) then return false end elseif type(b) ~= "string" and type(b) ~= "number" then return false end end return true end
	return plainOnly(W.saves[1].CastleDesigns)
end)())
local cp = CS:Serialize()
CS:Clear() PS:ClearAll() flush()
table.clear(bag())
give("MarbleFortress")
give("BarnFortress")
check("put up again", CS:PutUp(me, 1, 0, true))
do local t = os.clock() while me:GetAttribute("CastleComing") and os.clock() - t < 3 do W.tick(1) end end -- (parts one after the other)
do
	local kinds = {}
	for _, p in pairs(CS:State().Plan.Parts) do local kind = Rules.KindOf(p) or "plain" kinds[kind] = (kinds[kind] or 0) + 1 end
	check("two kitchens out of the bag, the forge is a plain room (and the wall)", kinds.Kitchen == 2 and kinds.plain == 2 and #bag() == 0, tostring(kinds.Kitchen) .. " " .. tostring(kinds.plain))
end
CS:Undo(me, true) flush()
check("the whole of it taken back: both in the bag", #bag() == 2, #bag())

-- checkpoints
CS:Clear() PS:ClearAll() flush()
table.clear(bag())
CS:Restore(me, cp) flush()
do
	local n = 0
	for id2, p in pairs(CS:State().Plan.Parts) do if p.Room and model(id2):GetAttribute("Room") then n += 1 end end
	check("a checkpoint brings them back", n == 3 and #bag() == 0, n)
end
CS:Clear() PS:ClearAll() flush()
W.Config.Combos = false
CS:Restore(me, cp) flush()
do
	local n = 0
	for _, p in pairs(CS:State().Plan.Parts) do if p.Room then n += 1 end end
	check("with Combos off: plain rooms, and all three in the bag", n == 0 and #bag() == 3 and count(CS:State().Plan.Parts) == 4, #bag())
end
CS:Clear() PS:ClearAll() flush()
table.clear(bag())
-- one placed the old way
local old = { { ItemId = "TimberShack", X = 0, Z = 40, Rotation = 0, SellValue = 7, Trait = "Sturdy" }, { ItemId = "IronColossusWall", X = 40, Z = 0, Rotation = 0 } }
PS:Restore(me, old, 1) flush()
check("placed the old way, Castle on without Combos: gone, as before", count(PS:GetAll()) == 0 and #bag() == 0)
W.Config.Combos = true
PS:Restore(me, old, 1) flush()
check("with both: the shack is a kitchen in the bag, the wall a storm spire", count(PS:GetAll()) == 0 and #bag() == 2 and bag()[1].ItemId == "TimberShack" and bag()[1].Trait == "Sturdy" and have("IronColossusWall") == 1, #bag())
table.clear(bag())
W.Config.Castle.On = false
PS:Restore(me, old, 1) flush()
check("with the castle off it stands as it always did", count(PS:GetAll()) == 2 and #bag() == 0)
PS:ClearAll() flush()
W.Config.Castle.On = true

---------------------------------------------------------------- at work: the real CastleRooms on this castle
do
	CS:Clear() PS:ClearAll() flush()
	table.clear(bag())
	slots = 9
	local acts, fed, wet, horde, hungry = {}, {}, {}, {}, true
	W.fakes.TurretActs = { Get = function(_, o) acts[o] = acts[o] or { Obj = o } return acts[o] end, Coat = function(_, list, kind, seconds)
		for _, m in ipairs(list) do wet[m] = { kind, seconds } end
	end }
	local charged = {}
	W.fakes.Combos = { Hungry = function() return hungry end, Charge = function(t) charged[t.Obj] = (charged[t.Obj] or 0) + 1 end, Feed = function(t) fed[t.Obj] = (fed[t.Obj] or 0) + 1 end }
	W.fakes.EnemyService.GetEnemies = function() return horde end
	W.fakes.EnemyService.IsAlive = function() return true end
	local run = W.L.env.game:GetService("RunService")
	local beat
	run.Heartbeat = { Connect = function(_, f) beat = f end }
	W.Config.Combos = false
	W.service("CastleRooms"):Init()
	check("switches off: it doesn't even start", beat == nil)
	W.Config.Combos = true
	local CR = W.service("CastleRooms")
	CR:Init()
	check("both on: it runs", beat ~= nil)
	W.time = 1000
	local function pass(seconds)
		for _ = 1, math.ceil(seconds / 0.1) do
			W.time += 0.101
			W.now += 0.101
			beat()
			flush()
		end
	end
	local function turret(item, on, u, v)
		local ok2, why2 = PS:Place(me, W.give(me, Catalog.Get(item)), { HostId = "Castle" .. on, Mount = { Face = "Top", U = u or 0, V = v or 0 } })
		flush()
		if not ok2 then return nil, why2 end
		local best
		for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and (not best or tonumber((string.gsub(tostring(o.Id), "%D", ""))) > tonumber((string.gsub(tostring(best.Id), "%D", "")))) then best = o end end
		return best
	end
	local kitchen = build("Room", 0, 0, 0, { Uid = give("TimberShack") })
	local wall1 = build("Wall", 8, 0)
	local far = build("Wall", 30, 0)
	local goat, whyG = turret("RockGoat", wall1)
	local hens = turret("ChickenCoop", kitchen, -4, -4)
	local toaster = turret("GiantToaster", kitchen, 4, -4)
	local lone = turret("RockGoat", far)
	check("four turrets stand", goat and hens and toaster and lone, whyG)
	pass(0.3)
	check("the kitchen serves the two hungry ones it touches", goat.Rooms and goat.Rooms.Kitchen and hens.Rooms and hens.Rooms.Kitchen and not toaster.Rooms and not lone.Rooms)
	check("a client can tell", goat.Model:GetAttribute("Rooms") == "Kitchen" and #string.split(model(kitchen):GetAttribute("Serves") or "", ",") == 2 and toaster.Model:GetAttribute("Rooms") == nil)
	pass(17)
	check("each gets a snack in its turn", (fed[goat] or 0) >= 2 and (fed[hens] or 0) >= 2 and math.abs(fed[goat] - fed[hens]) <= 1 and not fed[toaster] and not fed[lone], (fed[goat] or 0) .. " / " .. (fed[hens] or 0))
	check("the cook shows whom he throws what", string.find(model(kitchen):GetAttribute("Cook") or "", "|") ~= nil)
	hungry = false
	table.clear(fed)
	pass(17)
	check("nobody to shoot at: nobody is fed", next(fed) == nil)
	hungry = true
	-- the third hungry one: a Common kitchen has two plates
	local third = turret("RockGoat", wall1, 5)
	pass(0.3)
	local n = 0
	for _, o in ipairs({ goat, hens, third }) do if o and o.Rooms then n += 1 end end
	check("two plates in a Common kitchen", third and n == 2, n)
	-- it breaks in the fight and is there again after it
	wave(true)
	PS:Damage(CS:Rec(kitchen).Obj, 1e9) flush()
	pass(0.3)
	check("broken: it serves nobody", #CR:List() == 0 and not goat.Rooms and goat.Model:GetAttribute("Rooms") == nil)
	table.clear(fed)
	pass(10)
	check("and no snack comes", next(fed) == nil)
	wave(false)
	pass(1.5)
	check("the wave is over: it stands and serves again", #CR:List() == 1 and goat.Rooms and goat.Rooms.Kitchen ~= nil)
	-- a second kitchen on the same wall counts once
	local two = build("Room", 16, 0, 0, { Uid = give("BarnFortress") })
	pass(0.3)
	check("two kitchens: fed by one of them", two and #CR:List() == 2 and goat.Rooms and goat.Rooms.Kitchen and (function()
		local times = 0
		for _, r in ipairs(CR:List()) do for _, o in ipairs(r.Serves) do if o == goat then times += 1 end end end
		return times == 1
	end)())
	-- a goat that is sold
	PS:Remove(goat, false) flush()
	pass(0.3)
	check("who is gone isn't served", (function()
		for _, r in ipairs(CR:List()) do for _, o in ipairs(r.Serves) do if o == goat then return false end end end
		return true
	end)())
	-- the lions
	CS:Clear() PS:ClearAll() flush()
	table.clear(bag())
	local tower = build("TowerSquare", 0, 0, 0, { Uid = give("StoneKeep") })
	pass(0.3)
	check("the spout has walls to spit from", tower and #CR:List() == 1 and #CR:List()[1].Wets == 2, tower and CR:List()[1] and #CR:List()[1].Wets)
	pass(7)
	check("nobody there: it doesn't spit", model(tower):GetAttribute("Spit") == nil and next(wet) == nil)
	local near2, away = { Position = V3(0, 3, -14) }, { Position = V3(0, 3, -60) }
	horde = { near2, away }
	pass(2)
	check("who stands before it is soaked", wet[near2] and wet[near2][1] == "Wet" and wet[near2][2] == Data.Rooms.WaterSpout.Seconds and not wet[away])
	table.clear(wet)
	pass(1)
	check("not again at once", next(wet) == nil)
	pass(6)
	check("but soon", wet[near2] ~= nil)
	-- the ice house and the kettle, the same way
	for _, e in ipairs({ { "TowerRound", "IceBlockFort", "IceHouse", "Frosted" }, { "Gate", "IronGateBarricade", "TarKettle", "Tarred" } }) do
		CS:Clear() PS:ClearAll() flush()
		table.clear(bag())
		table.clear(wet)
		local R = Data.Rooms[e[3]]
		local part, whyP = build(e[1], 0, 0, 0, { Uid = give(e[2]) })
		check(e[3] .. " goes up", part, whyP)
		local box = part and Parts.Build.Shapes[e[1]].Cells
		local front = { Position = V3((box and box[1] or 0) / 2 * Parts.Cube, 3, -R.Out * 0.6) }
		horde = { front, away }
		pass(R.Every + 2)
		check(e[3] .. " puts its coat on who stands before it", wet[front] and wet[front][1] == e[4] and wet[front][2] == R.Seconds and not wet[away], part and wet[front] and wet[front][1])
		check(e[3] .. " shows it", model(part):GetAttribute("Spit") ~= nil and (model(part):GetAttribute("Wets") or "") ~= "")
	end
	-- the spire: who is of metal, each in its turn
	CS:Clear() PS:ClearAll() flush()
	table.clear(bag())
	horde = {}
	local spire = build("TowerSquare", 0, 0, 0, { Uid = give("WatchtowerPost") })
	local side = build("Wall", 6, 1)
	local t1, t2 = turret("GiantToaster", side, -5), turret("JunkCannon", side, 4)
	local t3, why3 = turret("RockGoat", spire, -1, -2)
	pass(0.3)
	check("they stand", spire and side and t1 and t2 and t3, why3)
	check("the spire is wired to the two of metal", spire and t1 and t2 and t3 and t1.Rooms and t1.Rooms.StormSpire and t2.Rooms and t2.Rooms.StormSpire and not t3.Rooms)
	pass(Data.Rooms.StormSpire.Every * 3)
	check("each is charged in its turn", (charged[t1] or 0) >= 2 and (charged[t2] or 0) >= 2 and math.abs(charged[t1] - charged[t2]) <= 1 and not charged[t3], (charged[t1] or 0) .. " / " .. (charged[t2] or 0))
	check("a client sees where it goes", string.find(model(spire):GetAttribute("Strike") or "", "|") ~= nil)
	-- many at once let each other go first
	CS:Clear() PS:ClearAll() flush()
	table.clear(bag())
	local many = {}
	for i = 1, 4 do many[i] = build("TowerSquare", (i - 1) * 6, 0, 0, { Uid = give("StoneKeep") }) end
	horde = {}
	for i = 1, 4 do horde[i] = { Position = V3((i - 1) * 13.5, 3, -14) } end
	pass(3)
	local times = {}
	for i = 1, 4 do times[i] = model(many[i]):GetAttribute("Spit") or 0 end
	table.sort(times)
	local gap = math.huge
	for i = 2, 4 do gap = math.min(gap, times[i] - times[i - 1]) end
	check("four spouts: one after the other", times[1] > 0 and gap >= Data.Turns.Gap - 0.01 and times[4] - times[1] <= 4 * Data.Turns.Most, gap)
	CS:Clear() PS:ClearAll() flush()
	table.clear(bag())
	pass(0.3)
	check("an empty castle has none", #CR:List() == 0)
	slots, W.time = 3, nil
end

---------------------------------------------------------------- looks
do
	check("four for everybody", #Style.Owned(nil) == 4 and #Style.Owned({}) == 4)
	local mine = Style.Owned({ MarbleFortress = 2, TimberShack = 1, RockGoat = 4, EternityCitadel = 0 })
	check("and those one has rolled, the rarest first", #mine == 6 and mine[5] == "MarbleFortress" and mine[6] == "TimberShack", table.concat(mine, ","))
	check("each is drawn as the nearest", Style.Drawn("MarbleFortress") == "Marble" and Style.Drawn("Nothing") == "Stone" and Style.Drawn(nil) == "Stone")
	local wall = build("Wall", 0, 0, 0, { Style = "MarbleFortress" })
	check("a wall may wear it", CS:State().Plan.Parts[wall].Style == "MarbleFortress" and model(wall):GetAttribute("Style") == "Marble")
	local health = model(wall):GetAttribute("MaxHealth")
	CS:Look(me, wall, { Style = "EternityCitadel" }) flush()
	check("not one that was never rolled", CS:State().Plan.Parts[wall].Style == "MarbleFortress")
	CS:Look(me, wall, { Style = "TimberShack" }) flush()
	check("another one", model(wall):GetAttribute("Look") == "TimberShack" and model(wall):GetAttribute("Style") == "Timber")
	check("a look is never stronger", model(wall):GetAttribute("MaxHealth") == health)
	local plan = Plan.Clean(Plan.Pack(CS:State()))
	check("saved with it", plan.Parts[1].Y == "TimberShack")
	plan.Parts[1].Y, plan.Parts[1].M = "Rubbish", "TimberShack|||1"
	plan = Plan.Clean(plan)
	check("a spoilt save: the first look, no room in a wall", plan.Parts[1].Y == "Stone" and plan.Parts[1].M == nil)
end

---------------------------------------------------------------- what the build screen and the cards ask
do
	local function plan(list)
		local ix = Graph.Index({})
		for i, p in ipairs(list) do
			local part = { Id = i, Shape = p[1], X = p[2], Z = p[3], Level = 0, Turn = 0, Style = "Stone", Room = p[4] and p[4] .. "|||1" or nil }
			Graph.Put(ix, part)
		end
		return ix
	end
	local STEP = Parts.Build.Step * Parts.Cube
	local function t(id, item, on, x, z, range) return { Id = id, Item = item, On = on, At = V3(x * STEP, 12, z * STEP), Range = range or 40 } end
	local ix = plan({ { "Room", -4, 0, "TimberShack" }, { "Wall", 4, 0 } })
	local goat, coop, log = t("a", "RockGoat", 2, 6, 0), t("b", "ChickenCoop", 1, 1, 0), t("c", "LogRoller", 2, 5, 0)
	local links = Rules.Links(ix, { goat, coop, log }, { [1] = true }, {})
	check("a Kitchen in the hand: a line to each it feeds", #links == 2, #links)
	check("the nearest first", links[1] and links[1].To.Turret == coop and links[2].To.Turret == goat)
	check("from the giver, in its colour", links[1] and links[1].From.Part == 1 and links[1].Color == Data.Rooms.Kitchen.Color)
	links = Rules.Links(ix, { goat, coop, log }, {}, { a = true })
	check("a goat in the hand: one line, from the Kitchen", #links == 1 and links[1].From.Part == 1 and links[1].To.Turret == goat, #links)
	check("nothing in the hand: none", #Rules.Links(ix, { goat, coop, log }, {}, {}) == 0)
	links = Rules.Links(plan({ { "Room", -4, 0, "TimberShack" }, { "Wall", 20, 0 } }), { t("a", "RockGoat", 2, 20, 0) }, { [1] = true }, {})
	check("out of touch: no line", #links == 0)
	-- two turrets by themselves
	links = Rules.Links(nil, { t("s", "SnowballRoller", nil, 0, 0), t("l", "LogRoller", nil, 6, 0) }, {}, { s = true })
	check("a snowball and a log: from who brings the coat", #links == 1 and links[1].From.Turret.Id == "s" and links[1].To.Turret.Id == "l", #links)
	check("too far apart: none", #Rules.Links(nil, { t("s", "SnowballRoller", nil, 0, 0, 20), t("l", "LogRoller", nil, 60, 0, 20) }, {}, { s = true }) == 0)
	links = Rules.Links(nil, { t("s", "SnowballRoller", nil, 0, 0), t("l", "LogRoller", nil, 6, 0) }, {}, { s = true, l = true })
	check("both in the hand: still one", #links == 1, #links)

	local name, role = Rules.Label("MarbleFortress")
	check("a fortress reads Kitchen", name == "Kitchen" and role == Data.Rooms.Kitchen.Role)
	check("a wall reads Storm Spire, a turret as ever", Rules.Label("IronColossusWall") == "Storm Spire" and Rules.Label("RockGoat") == nil)
	local n, unit = Rules.Stat(Catalog.Get("MarbleFortress"))
	check("and says how many it feeds", n == Rules.Serves(Catalog.Get("MarbleFortress")) and type(unit) == "string", tostring(n) .. " " .. tostring(unit))

	-- its things: never over a door, a hatch, a covered step or a turret
	for kind, R in pairs(Data.Rooms) do
		if R.Built then
			local ctx = Models.Picture(kind, 2)
			check(kind .. " has a picture", #Models.Boxes(kind, ctx) >= 8, #Models.Boxes(kind, ctx))
			local cells = Parts.Build.Shapes[R.Shape].Cells
			local covered = {}
			for x = 0, cells[1], Parts.Build.Step do for z = 0, cells[3], Parts.Build.Step do covered[W.require(shared.Util.CastleGrid).Key(x / Parts.Build.Step, z / Parts.Build.Step)] = true end end
			local spots, corner = Models.Dress(kind, {}, 2, { Covered = covered }, {}, {}, nil)
			check(kind .. ": all shut in, nothing hangs in the way", #spots == 0 and corner == 0, #spots .. " " .. corner)
			spots, corner = Models.Dress(kind, { 1, 2, 3, 4 }, 2, { Covered = {} }, {}, {}, nil)
			check(kind .. ": in the open, all of it", #spots >= 1 and (Models.Place[kind].Top == nil or corner > 0), #spots .. " " .. corner)
		end
	end

	-- its model: the castle part with the switches on, the old one with them off
	local ItemModels = W.require(shared.Util.ItemModels)
	local function blocks(id) return #ItemModels.Build(Catalog.Get(id)):GetDescendants() end
	local on = blocks("MarbleFortress")
	W.Config.Combos = false
	local off = blocks("MarbleFortress")
	check("no name either with the switch off", Rules.Label("MarbleFortress") == nil and Rules.Stat(Catalog.Get("MarbleFortress")) == nil)
	W.Config.Combos = true
	check("a card shows the Kitchen, not the old fortress", on > 20 and on ~= off and blocks("MarbleFortress") == on, on .. " / " .. off)
end

print(("rooms: %d checks, %d failed"):format(checks, failed))
if failed > 0 then process.exit(1) end
