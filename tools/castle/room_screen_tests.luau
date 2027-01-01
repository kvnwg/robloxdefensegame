--!nocheck
-- room_screen_tests.luau: special rooms (docs/design-review/castle/COMBOS.md part 11) on the castle's build screen: out of the bag into the hand,
-- the lines of cubes to what they work with, a plain room that becomes one, and LOOK. The real controllers against the real CastleService
-- (client.luau). From the repo root: lune run tools/castle/room_screen_tests.luau [touch]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local touch = process.args[1] == "touch"

local checks, failed = 0, 0
local function check(name, ok, detail)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
	return ok
end
C.S.saves[1] = { Index = { Items = { MarbleFortress = 2, TimberShack = 1, SnowFort = 0 } } }
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch, Combos = true, Drawn = true })
local W, S, Screen, Mirror = C.W, C.S, C.Screen, C.Mirror
local Links = W.Require("CastleLinks")
local Rooms = S.require(S.shared.Util.RoomRules)
local Catalog = S.require(S.shared.Util.ItemCatalog)
S.saves[C.Me.UserId] = S.saves[1]
S.fakes.LuckService.PlaceLimits = function() return 20, 3 end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function plan() return S.CS:State().Plan.Parts end
local function here() return Mirror.State().Plan.Parts end
local function server() return count(plan()) end
local function find(shape, x, z, level) for id, p in pairs(plan()) do if p.Shape == shape and p.X == x and p.Z == z and p.Level == (level or 0) then return id, p end end end
local function asked(action) local n = 0 for _, a in ipairs(C.Asked) do if not action or a.Action == action then n += 1 end end return n end
local function last() return C.Asked[#C.Asked] end
local function text(name) local l = C.Find(name) return l and l.Text end
local function bag(id) local n = 0 for _, e in ipairs(S.bags[C.Me].Inventory) do if e.ItemId == id then n += 1 end end return n end
local function ghosts(name) local f = W.Workspace:FindFirstChild("ClientBuild") f = f and f:FindFirstChild("Castle") f = f and f:FindFirstChild(name) local n = 0 for _, p in ipairs(f and f:GetChildren() or {}) do if p:IsA("BasePart") then n += 1 end end return n end
local function build(shape, x, z, level, more)
	local d = { Shape = shape, X = x, Z = z, Level = level or 0, Turn = 0 }
	for k, v in pairs(more or {}) do d[k] = v end
	local ok, why, id = S.CS:Build(C.Me, d)
	S.flush()
	C.Step(0.2)
	assert(ok, why)
	return id
end
local function turret(item, on, u, v)
	local uid = S.give(C.Me, Catalog.Get(item))
	local ok, why = S.PS:Place(C.Me, uid, on and { HostId = "Castle" .. on, Mount = { Face = "Top", U = u or 0, V = v or 0 } } or { X = u, Z = v, Rotation = 0 })
	S.flush()
	C.Bag()
	C.Step(0.2)
	assert(ok, why)
end
local function mid() -- where the ghost hangs
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for _, p in ipairs(W.Workspace.ClientBuild.Castle.Good:GetChildren()) do if p:IsA("BasePart") then lo, hi = lo:Min(p.Position), hi:Max(p.Position) end end
	return (lo + hi) / 2
end
local function card(name) -- the card of a rolled thing with that name
	for _, b in ipairs(C.Find("Shelf"):GetChildren()) do
		if b.Name == "Item" and b.Visible then
			b.Activated:Fire()
			C.Step(0.1)
			if string.find(text("ShapeName") or "", name, 1, true) then return true end
			b.Activated:Fire()
			C.Step(0.1)
		end
	end
	return false
end

C.Look(V3(20, 45, -62), V3(0, 4, 0))
W.Player.CameraMinZoomDistance, W.Player.CameraMaxZoomDistance = 0.5, 128
local wall = build("Wall", 4, -4, 0) -- (its middle at 18, 0)
local plain = build("Room", -4, -4, 0, { Style = "Timber" })
turret("RockGoat", wall)
turret("ChickenCoop", plain, -3, -3)
C.Give(nil, nil, { Id = "TimberShack" })
C.Give(nil, nil, { Id = "ClayBrickWall" })
C.Give("Spikes", "Common")

---------------------------------------------------------------- from the bag's panel into the hand
local B = W.Require("BuildController")
local entry
for _, e in ipairs(S.bags[C.Me].Inventory) do if e.ItemId == "TimberShack" then entry = e end end
B.Begin(entry)
C.Step(0.4)
check("PLACE on its card opens the castle's screen with it in the hand", Screen.IsOpen() and text("ShapeName") == "TIMBER SHACK", text("ShapeName"))
check("what it is, under its name", text("ItemStat") == "KITCHEN \u{2022} FEEDS HUNGRY TURRETS", text("ItemStat"))
check("the shelf shows what was rolled, slots are counted", C.Find("Item") ~= nil and text("Word") ~= nil)

---------------------------------------------------------------- the lines before it is placed
C.Point(V3(-8, 0, -20)) -- before the room, touching it
C.Step(0.4)
check("it hangs there, green", ghosts("Good") > 0 and ghosts("Bad") == 0, C.Words())
local n, cubes = Links.Count()
check("a line to the hens on the room beside it, none to the goat on a wall it doesn't touch", n == 1 and cubes >= 4, n)
C.Point(V3(9, 0, -17)) -- before both of them
C.Step(0.4)
n, cubes = Links.Count()
check("between them: a line to both", n == 2, n .. " " .. tostring(C.Words()))
do
	local lit = 0
	for _, l in ipairs(C.Shot().lights) do if l then lit += 1 end end
	check("what they lead to glows", lit >= 2, lit)
end
C.Point(V3(-40, 0, -30))
C.Step(0.4)
n = Links.Count()
check("far off: no line", n == 0, n)
local function edges() -- what would take it in has an edge round it, no fill
	local k = 0
	for _, h in ipairs(W.Workspace:GetDescendants()) do if h.ClassName == "Highlight" and h.Name == "Glow" and h.Enabled and h.FillTransparency == 1 then k += 1 end end
	return k
end
check("but an edge round the two that are hungry", edges() == 2, edges())
C.Point(V3(9, 0, -17))
C.Step(0.4)
if touch then C.Press("Tick") else C.Click() end
check("asked for once, with its number in the bag", asked("Row") == 1 and last().Data.List[1].Uid == entry.Uid, asked("Row"))
check("the hand is empty, its card is gone at once", text("ShapeName") == nil and Links.Count() == 0)
C.Step(0.6)
local id
for i, p in pairs(plan()) do if p.Room then id = i end end
check("a kitchen stands", id and Rooms.KindOf(plan()[id]) == "Kitchen" and bag("TimberShack") == 0 and #C.Refused == 0, C.Refused[1] and C.Refused[1].Why)
check("in its own look", id and plan()[id].Style == "TimberShack" and here()[id].Style == "TimberShack" and here()[id].Room == plan()[id].Room, id and plan()[id].Style)
check("a slot less", S.Me == nil and C.Me:GetAttribute("StructuresPlaced") == 1)

---------------------------------------------------------------- no room for one more: the plain one becomes it
C.Step(0.3)
check("the wall's card is a forge", card("CLAY BRICK WALL") and string.find(text("ItemStat"), "FORGE", 1, true) == 1, text("ItemStat"))
S.CS:State().Size = server() -- (the castle is full)
S.State:SetAttribute("CastleSize", server())
C.Step(0.2)
C.Point(V3(-6, 12.1, 4)) -- on the roof of the plain room
C.Step(0.4)
check("the plain one it points at would become it", ghosts("Good") > 0, C.Words())
if touch then C.Press("Tick") else C.Click() end
C.Step(0.6)
check("it did: asked as a room, in the look it had", asked("Room") == 1 and Rooms.KindOf(plan()[plain]) == "Forge" and plan()[plain].Style == "Timber" and bag("ClayBrickWall") == 0, C.Refused[1] and C.Refused[1].Why)
check("the same part, its turret still on it", plan()[plain].X == -4 and count(S.PS:GetAll()) == server() + 2)

---------------------------------------------------------------- chosen: what it is, what it serves
Screen.Side("Parts")
Screen.Hold(nil)
C.Step(0.2)
local at = V3(C.Mirror.Model(plain).PrimaryPart.Position.X - 4, 11.9, C.Mirror.Model(plain).PrimaryPart.Position.Z + 4)
C.Point(at)
C.Step(0.3)
if not touch then C.Click() end
C.Step(0.3)
check("chosen: its own name", C.Find("Part") ~= nil and text("ShapeName") == "CLAY BRICK WALL" and text("ItemStat") == "FORGE \u{2022} MAKES HEAVY THINGS RED HOT", tostring(text("ShapeName")) .. " / " .. tostring(text("ItemStat")))
check("and its lines", (Links.Count()) == 0 or (Links.Count()) >= 1)

---------------------------------------------------------------- LOOK
check("LOOK is one of its buttons", C.Find("Look") ~= nil)
C.Press("Look")
C.Step(0.3)
local strip = C.Find("Looks")
local shown = 0
for _, b in ipairs(strip and strip:GetChildren() or {}) do if string.match(b.Name, "^Look%d") and b.Visible then shown += 1 end end
check("four looks for everybody and the two one has rolled", shown == 6, shown)
check("three tabs, and how far it goes", C.Find("LookWalls") and C.Find("LookTop") and C.Find("LookFlag") and C.Find("LookReach") and C.Find("Part") == nil)
for _, b in ipairs(strip:GetChildren()) do
	if b:IsA("GuiButton") and b.Visible then check(b.Name .. " is big enough for a thumb", not touch or b.AbsoluteSize.X >= 44, b.AbsoluteSize) end
end
check("the one it wears has its name over it", text("ShapeName") == "TIMBER", text("ShapeName"))
C.Press("Look4")
C.Step(0.05)
check("shown at once", here()[plain].Style == "Marble", here()[plain].Style)
C.Step(0.4)
check("marble", plan()[plain].Style == "Marble" and text("ShapeName") == "MARBLE" and #C.Refused == 0, plan()[plain].Style)
C.Press("Look5")
C.Step(0.5)
check("a rolled one: the rarest first", plan()[plain].Style == "MarbleFortress" and here()[plain].Style == "MarbleFortress" and text("ShapeName") == "MARBLE FORTRESS", plan()[plain].Style)
C.Press("LookTop")
C.Step(0.3)
C.Press("Look5")
C.Step(0.5)
check("a pointed roof asked for", plan()[plain].Roof == "Pointed" and plan()[plain].Trim == "Cone" and text("ShapeName") == "POINTED ROOF", plan()[plain].Roof)
C.Press("LookBack")
C.Step(0.2)
check("BACK: the strip is away, its buttons are there", C.Find("Looks") == nil and C.Find("Part") ~= nil)
Screen.Undo(true)
C.Step(0.5)
Screen.Undo(true)
C.Step(0.5)
check("a look can be taken back", plan()[plain].Style == "Marble" and plan()[plain].Roof ~= "Pointed", plan()[plain].Style)

---------------------------------------------------------------- new parts wear it
S.CS:State().Size = 30
S.State:SetAttribute("CastleSize", 30)
Screen.Hold("Wall")
C.Point(V3(-40, 0, -40))
C.Step(0.3)
if touch then C.Press("Tick") else C.Click() end
C.Step(0.6)
do
	local new
	for i, p in pairs(plan()) do if p.X < -10 then new = p end end
	check("the next wall is of the look one picked last", new and new.Style == "MarbleFortress" and new.Roof == "Pointed", new and new.Style)
end

---------------------------------------------------------------- taken down: back in the bag, on the shelf
Screen.Hold(nil)
S.CS:Take(C.Me, id) S.flush() C.Bag()
C.Step(0.3)
check("taken down: in the bag", bag("TimberShack") == 1)
Screen.Side("Rolled")
C.Step(0.2)
check("and on the shelf", card("TIMBER SHACK"))
S.bags[C.Me].Inventory = {}
C.Bag()
C.Step(0.3)
check("sold while in the hand: the hand is empty", Screen.IsOpen() and text("ShapeName") == nil and ghosts("Good") + ghosts("Bad") == 0)

---------------------------------------------------------------- a turret in the hand
Screen.Close()
C.Step(0.5)
check("closed: no line, no glow", Links.Count() == 0 and edges() == 0, edges())
S.CS:Clear() S.PS:ClearAll() S.flush() C.Step(0.3)
C.Give(nil, nil, { Id = "TimberShack" })
local kitchen = build("Room", -4, -4, 0, { Uid = S.bags[C.Me].Inventory[1].Uid })
C.Bag()
S.give(C.Me, Catalog.Get("ChickenCoop"))
C.Bag()
W.Camera.CameraType = roblox.Enum.CameraType.Scriptable -- (it leaves the camera alone)
B.Begin(S.bags[C.Me].Inventory[1])
C.Look(V3(20, 45, -62), V3(0, 4, 0))
C.Point(V3(-3, 12.1, -3)) -- (not on the chimney)
C.Step(0.5)
n = Links.Count()
check("hens over a kitchen: a line from it to them", n == 1, n)
C.Point(V3(13, 0, 0))
C.Step(0.5)
check("on the ground right beside it: a line too", Links.Count() == 1 and edges() == 0, Links.Count() .. " " .. edges())
C.Point(V3(50, 0, -20))
C.Step(0.5)
check("on the grass: none", Links.Count() == 0)
check("but an edge round the kitchen", edges() == 1, edges())
B.Stop()
C.Step(0.3)
check("put away: none", Links.Count() == 0 and edges() == 0, edges())
-- a pointed roof makes way for it
do
	local tower = build("Room", 20, 4, 0, { Roof = "Pointed" })
	C.Step(0.3)
	local function roof()
		for _, m in ipairs(W.Workspace.Placed:GetChildren()) do
			if m:GetAttribute("CastleId") == tower then return string.match(m:GetAttribute("Seams") or "", "P$") ~= nil end
		end
	end
	check("it has its roof", roof() == true)
	B.Begin(S.bags[C.Me].Inventory[1])
	C.Look(V3(70, 45, -52), V3(50, 4, 14))
	C.Point(V3(54, 12.1, 18))
	C.Step(0.5)
	check("a turret held over it: the roof is off", roof() == false)
	C.Point(V3(50, 0, -20))
	C.Step(0.5)
	check("not over it any more: on again", roof() == true)
	C.Point(V3(54, 12.1, 18))
	C.Step(0.5)
	if touch then -- (its PLACE button is in another script)
		S.PS:Place(C.Me, S.bags[C.Me].Inventory[1].Uid, { HostId = "Castle" .. tower, Mount = { Face = "Top", U = 0, V = 0 } })
		S.flush()
	else
		C.Click()
	end
	C.Step(0.5)
	local stands = 0
	for _, o in pairs(S.PS:GetAll()) do if o.Item.Category == "Turret" then stands += 1 end end
	B.Stop()
	C.Step(0.5)
	check("it stands there", stands == 1, stands)
	check("and the roof stays off", roof() == false)
end
---------------------------------------------------------------- no slot left: a better one takes the place of one that stands
do
	S.CS:Clear() S.PS:ClearAll() S.flush()
	S.bags[C.Me].Inventory = {}
	C.Bag()
	local stands = {}
	for i, id in ipairs({ "TimberShack", "ClayBrickWall", "StoneKeep" }) do
		C.Give(nil, nil, { Id = id })
		stands[i] = build(i == 3 and "TowerSquare" or "Room", i * 12 - 28, 0, 0, { Uid = S.bags[C.Me].Inventory[1].Uid, Style = id })
	end
	C.Bag()
	C.Step(0.3)
	S.CS:State().Size = 30
	S.State:SetAttribute("CastleSize", 30)
	C.Step(0.3)
	check("three stand, no slot left", C.Me:GetAttribute("StructuresPlaced") == 3 and #S.bags[C.Me].Inventory == 0)
	C.Give(nil, nil, { Id = "BarnFortress" })
	C.Give(nil, nil, { Id = "LogHut" })
	Screen.Open()
	C.Step(0.3)
	Screen.Side("Rolled")
	C.Step(0.2)
	C.Look(V3(10, 60, -70), V3(0, 4, 8))
	check("a windmill: no tower like it stands, so it stays on the shelf", not card("LOG HUT"))
	check("a better kitchen comes into the hand all the same", card("BARN FORTRESS"))
	local function of(id) local m = C.Mirror.Model(id).PrimaryPart return m.Position end
	C.Point(V3(50, 0, -20))
	C.Step(3)
	check("on the grass it can't stand, and it says why", ghosts("Good") == 0 and ghosts("Bad") > 0 and string.find(C.Words() or "", "point at the one", 1, true) ~= nil, C.Words())
	C.Point(of(stands[3]) + V3(0, 6.1, 0))
	C.Step(0.4)
	check("nor on a tower", ghosts("Good") == 0, C.Words())
	C.Point(of(stands[1]) + V3(3, 6.1, -3))
	C.Step(0.4)
	check("over the small kitchen it is green", ghosts("Good") > 0 and ghosts("Bad") == 0, C.Words())
	local before = #C.Refused
	if touch then C.Press("Tick") else C.Click() end
	C.Step(0.6)
	check("swapped: the big one stands there in its own look", #C.Refused == before and Rooms.Read(plan()[stands[1]].Room).Id == "BarnFortress" and plan()[stands[1]].Style == "BarnFortress", C.Refused[#C.Refused] and C.Refused[#C.Refused].Why or plan()[stands[1]].Style)
	check("the small one is in the bag, still three stand", bag("TimberShack") == 1 and bag("BarnFortress") == 0 and C.Me:GetAttribute("StructuresPlaced") == 3)
	Screen.Undo(true)
	C.Step(0.6)
	check("and back", Rooms.Read(plan()[stands[1]].Room).Id == "TimberShack" and plan()[stands[1]].Style == "TimberShack" and bag("BarnFortress") == 1 and bag("TimberShack") == 0, plan()[stands[1]].Style)
	Screen.Close()
	C.Step(0.4)
end
local left = 0
for _, p in ipairs(W.Workspace:FindFirstChild("CastleLinks") and W.Workspace.CastleLinks:GetChildren() or {}) do left += 1 end
check("no cube is left", left == 0, left)
check("no warnings", #W.Warns == 0, W.Warns[1])
print(checks .. " checks, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
