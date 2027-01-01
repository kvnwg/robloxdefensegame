--!nocheck
-- first_run_tests.luau: a new player's first run with both switches on (GameConfig.Castle.On and Combos), through the game's own
-- server (tools/castle/whole_run.luau): the free rolls, the first room, the first combo, a part that breaks, the wave's end, a
-- checkpoint and CONTINUE, back to the lobby, a second run, two players, and checkpoints from before there were castles.
-- From the repo root: lune run tools/castle/first_run_tests.luau
local S = require("./whole_run")
local V3 = require("../turrets/rbx").Vector3.new
local passed, failed = 0, 0
local function check(name, ok, got)
	if ok then passed += 1 else
		failed += 1
		print("FAILED  " .. name .. (got ~= nil and "  (" .. tostring(got) .. ")" or ""))
	end
end
local function near(a, b) return math.abs((a or 1e9) - b) < 1e-3 * math.max(1, math.abs(b)) end
local function quiet(W, where)
	local p = W.Problems()
	check(where .. ": no errors", #p == 0, table.concat(p, "\n"))
end
local function has(W, i, attr) return W.P[i]:GetAttribute(attr) end
local TOP = { Face = "Top", U = 0, V = 0 }
local function on(W, id, mount) return { HostId = W.Castle:Rec(id).Obj.Id, Mount = mount or TOP } end
local function turretOn(W, id)
	for _, o in pairs(W.Place:GetAll()) do if o.Category == "Turret" and not o.Dead and o.Host and o.Host.Castle == id then return o end end
	return nil
end
local function bagHas(W, i, itemId)
	local n = 0
	for _, e in ipairs(W.Bag(i)) do if e.ItemId == itemId then n += 1 end end
	return n
end

---------------------------------------------------------------- 1. the lobby, and a run starts
local W = S.Open({ Seed = 3 })
local Start = W.req("ReplicatedStorage/Shared/Data/Dice").Start
check("1 a new player has the first die", W.Saves[1].EquippedDie == "Wooden", W.Saves[1].EquippedDie)
check("1 and 300 Coins", W.Saves[1].Coins == 300, W.Saves[1].Coins)
check("1 nothing of a castle in the lobby", W.A("CastleSize") == nil and W.A("CastleTough") == nil)
check("1 nobody builds there", not W.Ask(1, "Build", { Shape = "Wall", X = 0, Z = 0, Level = 0, Turn = 0 }))
check("1 solo starts", W.Solo())
check("1 an empty bag", #W.Bag(1) == 0, #W.Bag(1))
W.Wait(0.5)
check("1 twelve parts", W.A("CastleSize") == 12, W.A("CastleSize"))
local START = W.GC.Castle.Tough.Start
check("1 as tough as at first", W.A("CastleTough") == START, W.A("CastleTough"))
check("1 one side", W.A("SidesOpen") == 1, W.A("SidesOpen"))

-- one may build before anything was rolled
local ok, why, first = W.Ask(1, "Build", { Shape = "Wall", X = 0, Z = -20, Level = 0, Turn = 0 })
check("1 a wall before the first roll", ok, why)
check("1 it takes what a castle takes at first", near(W.Castle:Rec(first).Obj.MaxHealth, START))
check("1 taken down again", W.Ask(1, "Take", { Id = first }))
W.Free()
check("1 the free rolls are in the bag", #W.Bag(1) >= 15, #W.Bag(1))
quiet(W, "1")

---------------------------------------------------------------- 3. the first Kitchen, the first combo
local shack, goat, log, ring = W.Roll(1, "TimberShack"), W.Roll(1, "RockGoat"), W.Roll(1, "GiantToaster"), W.Roll(1, "ThornRing")
W.Wait(0.3)
local _, _, kitchen = W.Ask(1, "Build", { Shape = "Room", X = 0, Z = -4, Level = 0, Turn = 0, Uid = shack.Uid })
check("3 the Kitchen stands", kitchen ~= nil)
W.Wait(0.3)
check("3 it takes a structure slot", has(W, 1, "StructuresPlaced") == 1, has(W, 1, "StructuresPlaced"))
check("3 and one part", W.A("CastleUsed") == 1, W.A("CastleUsed"))
local Trait = nil
ok, why = W.Put(1, goat.Uid, on(W, kitchen))
check("3 a goat on it", ok, why)
ok, why = W.Ask(1, "Row", { List = { { Shape = "Wall", X = 8, Z = -6, Level = 0, Turn = 0 }, { Shape = "Wall", X = 16, Z = -6, Level = 0, Turn = 0 } } })
check("3 two walls joined to it", ok, why)
W.Wait(1)
local g = turretOn(W, kitchen)
check("3 the Kitchen serves the goat", g and g.Model:GetAttribute("Rooms") == "Kitchen", g and g.Model:GetAttribute("Rooms"))
check("3 one can see whom", W.Castle:Rec(kitchen).Model:GetAttribute("Serves") == tostring(g.Id))
local lines = W.Told("Notify", 1)
quiet(W, "3")

do -- on the ground: right up against the Kitchen he is fed too, a few steps off he isn't
	local o = W.Castle:Rec(kitchen).Obj
	local goat = W.Roll(1, "RockGoat")
	local x = o.CFrame.X + o.Size.X / 2 + 4
	ok, why = W.Put(1, goat.Uid, { X = x, Z = o.CFrame.Z, Rotation = 0 })
	W.Wait(1.2)
	local onGround
	for _, t in pairs(W.Place:GetAll()) do if t.Category == "Turret" and not t.Host then onGround = t end end
	check("3 a goat on the ground beside the Kitchen is fed", ok and onGround and onGround.Model:GetAttribute("Rooms") == "Kitchen", why or onGround and onGround.Model:GetAttribute("Rooms"))
	W.Fire(1, "PickupRequest", onGround.Id)
	W.Wait(0.5)
	for _, e in ipairs(W.Bag(1)) do if e.ItemId == "RockGoat" then goat = e end end
	ok, why = W.Put(1, goat.Uid, { X = x + 14, Z = o.CFrame.Z, Rotation = 0 })
	W.Wait(1.2)
	onGround = nil
	for _, t in pairs(W.Place:GetAll()) do if t.Category == "Turret" and not t.Host then onGround = t end end
	check("3 farther off he isn't", ok and onGround and onGround.Model:GetAttribute("Rooms") == nil, why or onGround and onGround.Model:GetAttribute("Rooms"))
	W.Fire(1, "PickupRequest", onGround.Id)
	W.Wait(0.5)
end

---------------------------------------------------------------- 4. a wave: the snack comes, a part breaks, the wave ends
W.Walk(1, 0, 40)
check("4 the wave starts", W.StartWave())
local cooked = false
W.Until(function() cooked = cooked or W.Castle:Rec(kitchen).Model:GetAttribute("Cook") ~= nil return cooked or W.A("WaveLive") ~= true end, 60)
check("4 a snack flies to the goat", cooked)
if W.A("WaveLive") ~= true then W.StartWave() end
local rec = W.Castle:Rec(kitchen)
ok, why = W.Ask(1, "Take", { Id = kitchen })
check("4 nothing is taken down in a fight", not ok, why)
W.Castle.Hit(rec.Obj, rec.Obj.MaxHealth * 2)
W.Wait(0.5)
check("4 a broken part is no wall any more", W.Castle:State().Health[kitchen] == 0 or W.Castle:Rec(kitchen).Obj == nil)
local dropped
for _, o in pairs(W.Place:GetAll()) do if o.Item.Id == "RockGoat" then dropped = o end end
check("4 its turret fights on", dropped and not dropped.Dead and not dropped.Host)
check("4 no snacks without the Kitchen", dropped and dropped.Model:GetAttribute("Rooms") == nil)
check("4 the room keeps its slot", has(W, 1, "StructuresPlaced") == 1, has(W, 1, "StructuresPlaced"))
check("4 the wave ends", W.Beat())
W.Wait(1)
check("4 the Kitchen stands again", near(W.Castle:State().Health[kitchen], W.A("CastleTough")), W.Castle:State().Health[kitchen])
g = turretOn(W, kitchen)
check("4 the goat is on its roof again", g ~= nil)
check("4 and gets its snacks again", g and g.Model:GetAttribute("Rooms") == "Kitchen")
quiet(W, "4")

---------------------------------------------------------------- 5. recall all, and back
ok, why = W.Put(1, ring.Uid, { X = -40, Z = 30, Rotation = 0 })
check("5 a ring beside the castle", ok, why)
local bag = #W.Bag(1)
local r = W.Call(1, "RecallAllRequest", "Structure")
W.Wait(1)
check("5 RECALL ALL brings the ring and the Kitchen", r.Ok and r.Recalled == 2 and r.Total == 2, r.Msg)
check("5 both are in the bag", bagHas(W, 1, "TimberShack") >= 1 and #W.Bag(1) == bag + 2, #W.Bag(1) - bag)
check("5 no slot is taken", has(W, 1, "StructuresPlaced") == 0, has(W, 1, "StructuresPlaced"))
check("5 the castle stands", W.A("CastleUsed") == 3, W.A("CastleUsed"))
check("5 the goat stays up", turretOn(W, kitchen) ~= nil)
W.Wait(1)
ok, why = W.Ask(1, "Undo")
W.Wait(1)
check("5 taken back: the Kitchen is one again", ok and W.Castle:State().Plan.Parts[kitchen].Room ~= nil, why)
quiet(W, "5")

---------------------------------------------------------------- 6. a checkpoint, and CONTINUE
local yoyo = W.Roll(1, "GiantYoYo")
ok, why = W.Put(1, yoyo.Uid, { X = 30, Z = 30, Rotation = 90 })
check("6 a turret on the ground", ok, why)
ring = nil
for _, e in ipairs(W.Bag(1)) do if e.ItemId == "ThornRing" then ring = e end end
ok, why = W.Put(1, ring.Uid, { X = -40, Z = 30, Rotation = 0 })
check("6 the ring again", ok, why)
W.Fire(1, "DebugRequest", "SetWave", 25)
W.Until(function() return W.A("Wave") == 25 and W.A("WaveLive") == true end, 20)
check("6 wave 25", W.A("Wave") == 25, W.A("Wave"))
W.Beat()
W.Wait(2)
local cp = W.Saves[1].Checkpoints["1"]
check("6 a checkpoint", cp and cp.Wave == 25, cp and cp.Wave)
check("6 with the castle in it", cp and cp.Castle and #cp.Castle.Parts == 3, cp and cp.Castle and #cp.Castle.Parts)
local function picture(W)
	local t = {}
	for _, o in pairs(W.Place:GetAll()) do
		table.insert(t, ("%s %s %.1f %.1f %.1f"):format(o.Item.Id, o.Host and tostring(o.Host.Castle) or "ground", o.CFrame.X, o.CFrame.Y, o.CFrame.Z))
	end
	for id, p in pairs(W.Castle:State().Plan.Parts) do table.insert(t, ("part %d %s %d %d %d %d %s"):format(id, p.Shape, p.X, p.Z, p.Level, p.Turn, tostring(p.Room))) end
	table.sort(t)
	return table.concat(t, "\n")
end
local function bagList(W, i)
	local t = {}
	for _, e in ipairs(W.Bag(i or 1)) do table.insert(t, e.ItemId .. (e.Mutation or "")) end
	table.sort(t)
	return table.concat(t, ",")
end
local was, wasTough, wasSize, wasFrom = picture(W), W.A("CastleTough"), W.A("CastleSize"), W.A("CastleToughFrom")
local saved = S.Copy(W.Saves[1])
quiet(W, "6")

---------------------------------------------------------------- 6b. a jump (the wave gamble), lost
W.Wait(1.5)
W.Until(function() return W.A("State") == "Intermission" or W.A("WaveWaiting") == true end, 20)
ok = W.Call(1, "WaveGamble", "Jump")
check("6b the jump is on", ok.Ok and ok.Wave == 30 and ok.Back == 15, ok.Reason)
W.StartWave()
W.Wait(1)
check("6b wave 30", W.A("Wave") == 30 and W.A("WaveLive") == true, W.A("Wave"))
local part = W.Castle:Rec(kitchen).Obj
W.Place:Damage(part, part.Health * 2)
W.Wait(1)
check("6b the Kitchen is broken", W.Castle:Rec(kitchen).Obj == nil)
W.Fire(1, "DebugRequest", "HurtPlayers", 1)
W.Until(function() return W.A("Wave") ~= 30 and W.A("WaveLive") ~= true end, 30)
W.Wait(4)
check("6b lost: wave 15 is next", W.A("State") ~= "GameOver" and W.A("Wave") == 14, W.A("Wave"))
check("6b the Kitchen stands again", W.Castle:Rec(kitchen).Obj ~= nil)
check("6b the castle kept its size", W.A("CastleSize") == wasSize, tostring(W.A("CastleSize")) .. " of " .. tostring(wasSize))
check("6b and its toughness", W.A("CastleTough") == wasTough)
check("6b and it can be built on", W.Ask(1, "Build", { Shape = "Wall", X = 0, Z = 40, Level = 0, Turn = 0 }))
check("6b the checkpoint is the one a loss lands on", W.Saves[1].Checkpoints["1"].Wave == 14, W.Saves[1].Checkpoints["1"].Wave)
quiet(W, "6b")

---------------------------------------------------------------- 7. the run is lost, back to the lobby, and a second run
W.StartWave()
W.Wait(1)
W.Fire(1, "DebugRequest", "HurtPlayers", 1)
W.Until(function() return W.A("State") == "GameOver" end, 30)
check("7 the run is lost", W.A("State") == "GameOver", W.A("State"))
ok, why = W.Ask(1, "Build", { Shape = "Wall", X = 0, Z = 20, Level = 0, Turn = 0 })
check("7 nothing is built any more", not ok, why)
W.Wait(6)
W.Fire(1, "PartyRequest", "ReturnToLobby")
W.Fire(1, "RunRequest", "ReturnToLobby")
W.Wait(3)
check("7 back in the lobby", W.A("Mode") == "Lobby" and W.A("State") == "Idle", tostring(W.A("Mode")) .. " " .. tostring(W.A("State")))
check("7 nothing of the castle is left", W.Castle:State() == nil and W.A("CastleSize") == nil and W.A("CastleTough") == nil and W.A("CastleUsed") == nil)
check("7 nor anything placed", next(W.Place:GetAll()) == nil)
check("7 nor in the bag", #W.Bag(1) == 0, #W.Bag(1))
check("7 no slot is taken", (has(W, 1, "StructuresPlaced") or 0) == 0 and (has(W, 1, "TurretsPlaced") or 0) == 0, tostring(has(W, 1, "StructuresPlaced")) .. " " .. tostring(has(W, 1, "TurretsPlaced")))
check("7 nothing to take back", has(W, 1, "CastleUndo") == nil)
check("7 a second run", W.Solo())
W.Wait(0.3)
check("7 twelve parts again", W.A("CastleSize") == 12, W.A("CastleSize"))
check("7 as tough as at first", W.A("CastleTough") == START or W.A("CastleToughFrom") ~= nil, W.A("CastleTough"))
check("7 the old checkpoint is still there", W.Saves[1].Checkpoints["1"] ~= nil)
quiet(W, "7")

---------------------------------------------------------------- 8. CONTINUE on another day
W = S.Open({ Seed = 4, Save = { saved } })
check("8 CONTINUE", W.Solo({ Continue = true }))
W.Wait(0.5)
check("8 after wave 25", W.A("Wave") == 25, W.A("Wave"))
check("8 everything stands where it stood", picture(W) == was, "\n" .. was .. "\n--\n" .. picture(W))
check("8 as tough, as big", near(W.A("CastleTough"), wasTough) and W.A("CastleSize") == wasSize, W.A("CastleTough") .. " " .. W.A("CastleSize") .. " not " .. wasTough .. " " .. wasSize)
check("8 and it is known why", W.A("CastleToughFrom") == wasFrom)
W.Wait(1)
g = turretOn(W, kitchen)
check("8 the Kitchen feeds the goat", g and g.Model:GetAttribute("Rooms") == "Kitchen")
check("8 three sides or fewer", (W.A("SidesOpen") or 9) <= 2, W.A("SidesOpen"))
W.Free()
check("8 the next wave starts", W.StartWave() and W.A("Wave") == 26, W.A("Wave"))
check("8 and ends", W.Beat())
quiet(W, "8")

---------------------------------------------------------------- 9. a checkpoint from before there were castles
local old = S.Copy(saved)
old.Checkpoints["1"] = { Wave = 25, SavedAt = 0, Augments = {}, Inventory = { { ItemId = "RockGoat", SellValue = 3 }, { ItemId = "StoneKeep", SellValue = 9 } }, Placed = {
	{ ItemId = "TimberShack", SellValue = 4, HealthFrac = 1, X = 0, Z = 0, Rotation = 0, BaseY = 0 },
	{ ItemId = "GiantYoYo", SellValue = 4, HealthFrac = 1, X = 0, Z = 0, Rotation = 0, Host = 1, Slot = "RoofSlot1" },
	{ ItemId = "GraniteKeep", Mutation = "Golden", SellValue = 90, HealthFrac = 0.5, CellFracs = { 1, 0, 1, 1 }, X = 30, Z = 0, Rotation = 0, BaseY = 0 },
	{ ItemId = "ClayBrickWall", SellValue = 4, HealthFrac = 1, X = 60, Z = 0, Rotation = 0, BaseY = 0 },
	{ ItemId = "ThornRing", SellValue = 4, HealthFrac = 1, X = -40, Z = 30, Rotation = 0, BaseY = 0 },
	{ ItemId = "RockGoat", SellValue = 4, HealthFrac = 1, X = 0, Z = 40, Rotation = 0, BaseY = 0 },
	{ ItemId = "ThornRing", SellValue = 4, HealthFrac = 1, X = 0, Z = 0, Rotation = 0, BaseY = 9, Stacked = true },
	{ ItemId = "WeaponThatIsGone", SellValue = 4, HealthFrac = 1, X = -60, Z = 0, Rotation = 0, BaseY = 0 },
} }
W = S.Open({ Seed = 4, Save = { old } })
check("9 CONTINUE", W.Solo({ Continue = true }))
W.Wait(1)
check("9 the rooms are in the bag", bagHas(W, 1, "TimberShack") == 1 and bagHas(W, 1, "GraniteKeep") == 1 and bagHas(W, 1, "ClayBrickWall") == 1, bagList(W))
check("9 the turret off the roof too", bagHas(W, 1, "GiantYoYo") == 1, bagList(W))
local golden
for _, e in ipairs(W.Bag(1)) do if e.ItemId == "GraniteKeep" then golden = e end end
check("9 still golden", golden and golden.Mutation == "Golden")
local rings, goats, low = 0, 0, true
for _, o in pairs(W.Place:GetAll()) do
	if o.Item.Id == "ThornRing" then rings += 1 if o.CFrame.Y > 6 then low = false end end
	if o.Item.Id == "RockGoat" then goats += 1 end
end
check("9 the ring and the goat stand", rings == 2 and goats == 1, rings .. " " .. goats)
check("9 what stood on a room is on the ground", low)
check("9 the castle is as tough as the best of them", (W.A("CastleTough") or 0) > 1000, W.A("CastleTough"))
check("9 as big as after 25 waves", W.A("CastleSize") == 24, W.A("CastleSize"))
ok, why = W.Ask(1, "Build", { Shape = W.req("ReplicatedStorage/Shared/Util/RoomRules").ShapeOf(W.req("ReplicatedStorage/Shared/Util/RoomRules").Write(golden)), X = 20, Z = 0, Level = 0, Turn = 0, Uid = golden.Uid })
check("9 and it can be built into a castle", ok, why)
W.Free()
check("9 the next wave starts", W.StartWave())
check("9 and ends", W.Beat())
quiet(W, "9")

---------------------------------------------------------------- 10. two players
W = S.Open({ Seed = 6, Players = 2 })
W.Wait(0.5)
W.Fire(1, "PartyRequest", "Create", { World = "Grasslands", MaxSize = 2 })
W.Wait(0.5)
W.Fire(2, "PartyRequest", "Join", has(W, 1, "PartyId"))
W.Wait(0.5)
W.Fire(1, "PartyRequest", "Start")
W.Until(function() return W.A("Mode") == "Run" and W.A("State") == "Intermission" end, 30)
check("10 the two of them start", W.A("Mode") == "Run" and W.A("PlayersInRun") == 2, tostring(W.A("Mode")) .. " " .. tostring(W.A("PlayersInRun")))
W.Wait(1)
check("10 twelve parts for the two", W.A("CastleSize") == 12, W.A("CastleSize"))
W.Walk(1, -3, 36)
W.Walk(2, 3, 36)
W.Free()
W.Until(function() return (has(W, 2, "FirstRoundRolls") or 0) == 0 end, 60)
check("10 both rolled at the station", #W.Bag(1) > 10 and #W.Bag(2) > 10, #W.Bag(1) .. " " .. #W.Bag(2))
-- each has half of the size, and the first stone of one is the other's too: they join
local one, two = {}, {}
for i = 0, 7 do one[i + 1] = { Shape = "Wall", X = -32 + i * 8, Z = -20, Level = 0, Turn = 0 } end
ok, why = W.Ask(1, "Row", { List = one })
W.Wait(0.3)
check("10 one player builds half of it", W.A("CastleUsed") == 6, tostring(W.A("CastleUsed")) .. " " .. tostring(why))
ok, why = W.Ask(1, "Build", { Shape = "Wall", X = 40, Z = -20, Level = 0, Turn = 0 })
check("10 no more, and why", not ok and why == "The rest of the castle's size is for the others", why)
local hut2 = W.Roll(2, "TimberShack")
local _, _, k2 = W.Ask(2, "Build", { Shape = "Room", X = -32, Z = -14, Level = 0, Turn = 0, Uid = hut2.Uid })
check("10 the other builds on to it", k2 ~= nil)
W.Wait(0.5)
check("10 the slot is theirs", (has(W, 2, "StructuresPlaced") or 0) == 1 and (has(W, 1, "StructuresPlaced") or 0) == 0)
ok, why = W.Ask(1, "Take", { Id = k2 })
check("10 nobody takes down what the other built", not ok and why == "Someone else built that", why)
local goat1 = W.Roll(1, "RockGoat")
ok, why = W.Put(1, goat1.Uid, on(W, k2))
check("10 but may put a turret on it", ok, why)
W.Wait(0.5)
g = turretOn(W, k2)
check("10 and that Kitchen feeds it", g and g.Model:GetAttribute("Rooms") == "Kitchen")
ok, why = W.Ask(1, "Undo")
check("10 taking back is each one's own", W.Castle:State().Plan.Parts[k2] ~= nil)
W.Wait(0.5)
-- recall all is each one's own too
local r1 = W.Call(1, "RecallAllRequest", "Structure")
check("10 nothing of player 1's to recall", not r1.Ok and W.Castle:State().Plan.Parts[k2].Room ~= nil, r1.Msg)
W.StartWave()
check("10 a wave of the two", W.A("WaveLive") == true)
W.Castle.Hit(W.Castle:Rec(k2).Obj, 1e9)
W.Wait(0.3)
W.Beat()
W.Wait(1)
check("10 what broke stands again", W.Castle:State().Health[k2] == W.A("CastleTough"))
check("10 no checkpoint of two", W.Saves[1].Checkpoints["1"] == nil and W.Saves[2].Checkpoints["1"] == nil)
-- one goes
W.Leave(2)
W.Wait(1)
check("10 the run goes on", W.A("Mode") == "Run" and W.A("State") == "Intermission", W.A("State"))
check("10 what they built stands", W.Castle:State().Plan.Parts[k2] ~= nil)
ok, why = W.Ask(1, "Take", { Id = k2 })
check("10 and can be taken down now", ok, why)
quiet(W, "10")

---------------------------------------------------------------- 11. all eight rooms at work, each in its own outfit
-- (what a room does in a fight is written on its model, next to what it looks like: no name may mean both. In 2027-01 "Look" did:
-- an Observatory lost its outfit at the first thing it widened)
do
	local ROOMS = { -- { the room, the outfit it wears, X, Z, what it writes when it works }
		{ "TimberShack", "MarbleFortress", -18, 0, "Cook" }, { "ClayBrickWall", "CobaltBastion", 10, 0, "Beat" }, { "LogHut", "SkyCitadel", 18, 0, "Blow" },
		{ "AuroraDeck", "NebulaDais", 34, 0, "Gaze" }, { "WatchtowerPost", "PulsarBarricade", -10, -1, "Strike" }, { "SandstoneBulwark", "EternityCitadel", 4, -1, "Spit" },
		{ "ScaffoldDeck", "SnowIgloo", -26, 0, "Spit" }, { "IronGateBarricade", "ObsidianSpikeWall", -4, 0, "Spit" },
	}
	local X = S.Open({ Seed = 8 })
	X.Saves[1].Rebirths = 12 -- (slots for all of them)
	local R2 = X.req("ReplicatedStorage/Shared/Util/RoomRules")
	check("11 solo starts", X.Solo())
	X.Free()
	table.clear(X.RunPlayerService:Get(X.P[1]).Inventory)
	local LOOKS = { "Look", "Style", "Trim", "Room", "Theme" }
	local function up(name, d)
		local good, no, id = X.Ask(1, "Build", { Shape = d.Shape, X = d.X, Z = d.Z, Level = 0, Turn = 0, Uid = d.Uid, Style = d.Style })
		check("11 " .. name .. " stands", good, no)
		return id
	end
	for _, r in ipairs(ROOMS) do
		X.Roll(1, r[2]) -- (one wears what one has rolled)
		local _, shape = R2.Of(X.Catalog.ById[r[1]])
		r.Id = up(r[1], { Shape = shape.Shape, X = r[3], Z = r[4], Uid = X.Roll(1, r[1]).Uid, Style = r[2] })
	end
	local plain = up("a plain room between the Windmill and the Observatory", { Shape = "Room", X = 26, Z = 0 })
	for _, t in ipairs({ { "RockGoat", ROOMS[1].Id }, { "LogRoller", ROOMS[2].Id }, { "GiantToaster", ROOMS[5].Id }, { "TubeMan", plain, 5, 5 }, { "GenieLamp", plain, -2, -2 } }) do
		local uid, good, no = X.Roll(1, t[1]).Uid, nil, nil
		for _, at in ipairs({ { t[3] or 0, t[4] or 0 }, { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } }) do -- (not on a hatch or a chimney)
			good, no = X.Put(1, uid, on(X, t[2], { Face = "Top", U = at[1], V = at[2] }))
			if good then break end
		end
		check("11 " .. t[1] .. " up there", good, no)
	end
	X.Wait(1)
	local function model(r) return r.Id and X.Castle:Rec(r.Id).Model end
	for _, r in ipairs(ROOMS) do
		r.Was = {}
		for _, a in ipairs(LOOKS) do r.Was[a] = model(r) and model(r):GetAttribute(a) end
		check("11 " .. r[1] .. " wears what was asked", r.Was.Look == r[2] or r.Was.Style == r[2], tostring(r.Was.Look) .. " " .. tostring(r.Was.Style))
	end
	local brought = 0
	X.Enemy:SetAdminMults(1, 0.05)
	X.StartWave()
	X.Until(function()
		-- (they come to all of it at once)
		for _, m in pairs(X.Enemy:GetEnemies()) do
			if not m.Brought then
				brought += 1
				m.Brought, m.Health, m.MaxHealth = true, 1e12, 1e12 -- (they last)
				local r = model(ROOMS[brought % #ROOMS + 1]):GetPivot().Position
				m.Ground = V3(r.X + brought % 5 - 2, m.Ground.Y, r.Z - 18 - brought % 3 * 3)
			end
		end
		for _, r in ipairs(ROOMS) do r.Worked = r.Worked or model(r) and model(r):GetAttribute(r[5]) ~= nil end
		for _, r in ipairs(ROOMS) do if not r.Worked then return X.A("WaveLive") ~= true end end
		return true
	end, 60)
	for _, r in ipairs(ROOMS) do
		check("11 " .. r[1] .. " worked", r.Worked, r[5])
		for _, a in ipairs(LOOKS) do check("11 " .. r[1] .. " looks the same after it: " .. a, model(r):GetAttribute(a) == r.Was[a], tostring(r.Was[a]) .. " -> " .. tostring(model(r):GetAttribute(a))) end
	end
	quiet(X, "11")
end

---------------------------------------------------------------- 20. every structure there is does something
do
	local X = S.Open({ Seed = 1 })
	local R2 = X.req("ReplicatedStorage/Shared/Util/RoomRules")
	X.Solo() X.Free()
	local n = 0
	for _, it in ipairs(X.Catalog.All) do
		if it.Category == "Structure" then
			table.clear(X.RunPlayerService:Get(X.P[1]).Inventory)
			local e = X.Roll(1, it.Id)
			local kind, R = R2.Of(it)
			local good, no
			if kind then good, no = X.Ask(1, "Build", { Shape = R.Shape, X = 0, Z = 0, Level = 0, Turn = 0, Uid = e.Uid })
			else good, no = X.Put(1, e.Uid, { X = 0, Z = 0, Rotation = 0 }) end
			check("20 " .. it.Id .. " can be put up", good, no)
			n += 1
			X.Wait(0.1)
			X.Place:ClearAll()
			X.Wait(0.1)
		end
	end
	check("20 all of them", n > 90, n)
	quiet(X, "20")
end

print(("first run: %d passed, %d failed"):format(passed, failed))
if failed > 0 then require("@lune/process").exit(1) end
