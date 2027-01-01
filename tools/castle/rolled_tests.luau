--!nocheck
-- rolled_tests.luau: what is rolled, in the castle's build screen: the second side of the shelf (rings, bells, arches, fences, barracks: placed,
-- moved, taken back through the real BuildController and PlacementService) and how tough the castle is (CastleToughUI).
-- From the repo root: lune run tools/castle/rolled_tests.luau [touch]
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
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch })
local W, S, Screen = C.W, C.S, C.Screen
local Build = W.Require("BuildController")
local me = C.Me
local function placed() -- on the server: not the castle's
	local list = {}
	for _, m in ipairs(S.placed:GetChildren()) do if not m:GetAttribute("CastleId") then table.insert(list, m) end end
	return list
end
local function text(name) local l = C.Find(name) return l and l.Text end
local function cards() -- the pictures of rolled things that show, from the left
	local list = {}
	local shelf = C.Find("Shelf")
	for _, b in ipairs(shelf and shelf:GetChildren() or {}) do if b.Name == "Item" and b.Visible then table.insert(list, b) end end
	table.sort(list, function(a, b) return a.Position.X.Offset < b.Position.X.Offset end)
	return list
end
local function badge(b) local f = b:FindFirstChild("Badge") return f and f.Visible and f.Count.Text or nil end
local function ghost() local f = W.Workspace:FindFirstChild("ClientBuild") return f and f:FindFirstChild("Ghost") end
local function asked(action) local n = 0 for _, a in ipairs(C.Asked) do if a.Action == action then n += 1 end end return n end
local function wave(live)
	S.State:SetAttribute("State", live and "Wave" or "Intermission")
	S.State:SetAttribute("WaveLive", live)
	C.Step(0.1)
end
local function over(m) return m.PrimaryPart.CFrame.Position end
local function go(v) -- the pointer, and what places: a click, or a tap and the green tick
	C.Point(v)
	C.Step(0.25)
end
local function place()
	if touch then C.Press("Tick") else C.Click() end
	C.Step(0.3)
end
local function hexOf(o) return o.BackgroundColor3:ToHex() end

C.Look(V3(20, 60, -78), V3(0, 4, -14))
Screen.Open()
C.Step(0.4)

---------------------------------------------------------------- how tough it is, before anything was rolled
local start = W.Shared("Data", "GameConfig").Castle.Tough.Start
check("no roll yet: what one starts with and how one gets more", text("From") == "ROLL STRUCTURES FOR MORE" and C.Find("Tough").Number.Text == tostring(start), tostring(text("From")) .. " " .. tostring(C.Find("Tough") and C.Find("Tough").Number.Text))
check("the last card says what lies on the other side, nothing there yet", C.Find("Flip").Label.Text == "ROLLED" and C.Find("Flip").Badge.Visible == false and C.Find("Flip"):FindFirstChild("Glyph") ~= nil)

---------------------------------------------------------------- the other side, empty
C.Press("Flip")
check("it turns over: empty, and what one could roll", C.Find("Empty") ~= nil and #cards() == 0 and C.Find("Wall") == nil and C.Find("Undo") == nil)
check("slots, not parts", text("Left") == "3" and C.Find("Size").Word.Text == "SLOTS LEFT", text("Left"))
check("no ghost of a wall any more", #C.Shot().frames == 0)
C.Press("Flip")
C.Step(0.2)
check("and back: the wall is in the hand again", C.Find("Empty") == nil and text("ShapeName") == "WALL" and C.Find("Undo") ~= nil)

---------------------------------------------------------------- rolled: walls count, rings are placed
local _, room = C.Give("Room", "Rare", { Roll = true })
C.Step(0.3)
check("a rolled room isn't on the shelf, it makes the castle tougher", C.Find("Flip").Badge.Visible == false)
local tough = C.RunState:GetAttribute("CastleTough")
C.Step(2)
check("between waves it counts at once: the number climbs to it", tough > start and C.Find("Tough").Number.Text ~= tostring(start), C.Find("Tough").Number.Text)
check("and says what it is", text("From") == "BEST ROLL: " .. string.upper(room.Name) and C.Find("Tier").Text == "RARE" and C.Find("Tile"):FindFirstChild("Stage") ~= nil, text("From"))
check("with ticks", #W.Sounds > 5)
wave(true)
local shown = C.Find("Tough").Number.Text
C.Give("Wall", "Epic", { Roll = true, Mutation = "Golden" })
C.Step(0.3)
check("in a fight it waits, and says so", C.Find("Tough").Number.Text == shown and string.find(text("Later") or "", "AFTER THIS WAVE") ~= nil, text("Later"))
Screen.Close()
wave(false)
C.Step(2)
check("closed: nothing climbs", C.Find("Tough") == nil)
Screen.Open()
C.Step(0.1)
check("one looks: still the old number", C.Find("Tough").Number.Text == shown, C.Find("Tough").Number.Text)
C.Step(2)
check("then it climbs", C.Find("Tough").Number.Text ~= shown and string.find(text("From"), "GOLDEN") ~= nil and C.Find("Tier").Text == "EPIC", text("From"))
check("nothing waits any more", text("Later") == "")

C.Give("Spikes", "Uncommon")
C.Give("Spikes", "Uncommon")
C.Give("Bell", "Uncommon")
C.Step(0.2)
check("three on the other side", C.Find("Flip").Badge.Count.Text == "3" and C.Find("Flip"):FindFirstChild("Stage") ~= nil)
if touch then C.Press("Flip") else C.Key("Eight") end
C.Step(0.2)
local list = cards()
check("two pictures, two rings on one", #list == 2 and (badge(list[1]) or badge(list[2])) == "2", #list)
check("nothing in the hand yet", ghost() == nil and C.Find("ShapeName") == nil)
local ring = badge(list[1]) and list[1] or list[2]
local bell = ring == list[1] and list[2] or list[1]
if touch then for _, b in ipairs({ ring, C.Find("Flip"), C.Find("Sell"), C.Find("Done") }) do check(b.Name .. " is big enough for a thumb", b.AbsoluteSize.X >= 44 and b.AbsoluteSize.Y >= 44, b.AbsoluteSize) end end

---------------------------------------------------------------- one is placed
C.Press(ring)
go(V3(0, 0, -20))
check("the ring is in the hand: gold card, its name, what it does", ghost() ~= nil and hexOf(ring) == W.Require("UIKit").T.Color.Gold:ToHex() and text("ShapeName") ~= nil and string.find(text("ItemStat"), "SPIKE DPS") ~= nil, text("ItemStat"))
check("its slot would be the third last", text("Left") == "2", text("Left"))
check("the castle's screen shows it, not the build bar", not C.BarUsed)
place()
check("it stands", #placed() == 1 and asked("Place") == 1, #placed())
check("the next one is in the hand", ghost() ~= nil and badge(ring) == nil and C.Find("ShapeName") ~= nil)
check("no red word where the pointer still is", C.Words() == nil, C.Words())
go(V3(4, 0, -20))
C.Step(0.6)
check("there it can't go: why", C.Words() ~= nil and text("Left") == "2", C.Words())
local n = asked("Place")
place()
check("and nothing is asked", asked("Place") == n and #placed() == 1)
local turned = Build.Held()
if touch then C.Press("Turn") else C.Key("R") end
C.Step(0.1)
go(V3(40, 0, -20))
place()
check("the second", #placed() == 2 and turned ~= nil, #placed())
check("the last one: the hand is empty", ghost() == nil and C.Find("ShapeName") == nil and #cards() == 1, #cards())

---------------------------------------------------------------- the bell, then no slot is left
bell = cards()[1]
C.Press(bell)
go(V3(-30, 0, -20))
place()
check("the bell stands", #placed() == 3 and text("Left") == "0", #placed())
C.Give("AxeArch", "Uncommon")
C.Step(0.1)
C.Press(cards()[1])
C.Step(0.1)
check("no slot left: it says so", ghost() == nil and C.Words() == "No slot left: take one back first", C.Words())

---------------------------------------------------------------- one that stands
C.Step(3)
local standing = placed()[3]
C.Point(over(standing))
if not touch then
	C.Step(0.1)
	check("pointed at: a line round it", #C.Shot().lights == 1, #C.Shot().lights)
	C.Click()
end
C.Step(0.1)
check("chosen: MOVE and TO BAG", C.Find("ThingMove") ~= nil and C.Find("ThingBag") ~= nil and C.Find("Shelf") == nil)
C.Press("ThingBag")
C.Step(0.3)
check("back in the bag", #placed() == 2 and text("Left") == "1" and #cards() == 2 and C.Find("Thing") == nil, #placed())
standing = placed()[1]
local was = over(standing)
C.Point(was)
if touch then
	C.Step(0.1)
	C.Press("ThingMove")
	go(V3(0, 0, -50))
	place()
else
	C.Step(0.1)
	C.Down()
	C.Step(0.1)
	C.Point(V3(0, 0, -36))
	C.Step(0.2)
	C.Point(V3(0, 0, -50))
	C.Step(0.3)
	C.Up()
	C.Step(0.4)
end
check("moved", #placed() == 2 and (over(placed()[1]) - was).Magnitude > 20 or (over(placed()[2]) - was).Magnitude > 20, over(placed()[1]))
check("nothing in the hand", ghost() == nil and Build.Held() == nil)
if not touch then
	C.Point(over(placed()[1]))
	C.Step(0.1)
	n = #placed()
	C.Key("X")
	C.Step(0.3)
	check("X: back in the bag at once", #placed() == n - 1)
end
S.bags[me].Inventory = {}
for i = 1, 30 do table.insert(S.bags[me].Inventory, { Uid = "f" .. i, ItemId = room.Id, SellValue = 1 }) end
C.Bag()
C.Step(0.1)
C.Point(over(placed()[1]))
C.Step(0.1)
n = #placed()
if touch then C.Press("ThingBag") else C.Key("X") end
C.Step(0.2)
check("a full bag: it stays, and says why", #placed() == n and C.Words() == "Your bag is full", C.Words())
Screen.Hold(nil)

---------------------------------------------------------------- more than fit
S.bags[me].Inventory = {}
for _, e in ipairs({ { "Spikes", "Common" }, { "Spikes", "Uncommon" }, { "Spikes", "Rare" }, { "Bell", "Uncommon" }, { "Bell", "Rare" }, { "AxeArch", "Uncommon" }, { "ShockFence", "Uncommon" }, { "Barracks", "Common" }, { "Barracks", "Uncommon" } }) do C.Give(e[1], e[2]) end
C.Step(0.2)
check("six and a card that turns the page", #cards() == 6 and C.Find("Page") ~= nil and C.Find("Page").Label.Text == "1/2", #cards())
C.Press("Page")
check("the other three", #cards() == 3 and C.Find("Page").Label.Text == "2/2", #cards())
local views = 0
for _, o in ipairs(C.Find("Shelf"):GetDescendants()) do if o.ClassName == "ViewportFrame" and C.Shown(o) then views += 1 end end
check("only what one sees is drawn (viewports take turns)", views == 4, views)
C.Press(cards()[1])
C.Step(0.2)
check("held on the second page", text("ShapeName") ~= nil and #cards() == 3)
if not touch then
	C.Right()
	check("a right click puts it away", Build.Held() == nil and #cards() == 3)
	C.Key("One")
	C.Step(0.1)
	check("1: the first card", Build.Held() ~= nil)
	C.Key("Seven")
	check("7: the page", C.Find("Page").Label.Text == "1/2")
	------------------------------------------------------------ a gamepad walks through all of it
	Screen.Hold(nil)
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.Gamepad
	C.Step(0.1)
	C.Key("DPadRight")
	C.Step(0.1)
	local first = Build.Held()
	C.Key("DPadRight")
	C.Step(0.1)
	check("the d-pad: one after the other", first ~= nil and Build.Held() ~= nil and Build.Held() ~= first)
	C.Key("DPadLeft")
	C.Key("DPadLeft")
	C.Step(0.1)
	check("before the first: the castle's parts", Build.Held() == nil and text("ShapeName") == "STAIRS", text("ShapeName"))
	C.Key("DPadRight")
	C.Step(0.1)
	check("and over again", Build.Held() ~= nil and #cards() == 6)
	C.Key("ButtonB")
	check("B: put away", Screen.IsOpen() and Build.Held() == nil)
	C.Key("ButtonB")
	C.Step(0.2)
	check("B again: closed", not Screen.IsOpen())
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.KeyboardAndMouse
	Screen.Open()
	C.Key("Eight")
end

---------------------------------------------------------------- in a fight; away
wave(true)
Screen.Hold(nil)
C.Press(cards()[1])
go(V3(60, 0, -30))
n = #placed()
place()
check("they are placed in a fight as well", #placed() == n + 1, #placed())
Build.Stop()
C.Step(0.3)
check("someone else's Stop closes all of it", not Screen.IsOpen() and ghost() == nil and Build.Held() == nil and not Build.IsBuilding())
Screen.Open()
C.Step(0.2)
check("opened again: the parts", C.Find("Wall") ~= nil and #cards() == 0)
C.Press("Flip")
C.Press(cards()[1])
C.Step(0.1)
wave(false)
S.State:SetAttribute("State", "GameOver")
C.Step(0.3)
check("the run is over: away", not Screen.IsOpen() and ghost() == nil and next(C.Binds) == nil)

---------------------------------------------------------------- what isn't placed any more
S.State:SetAttribute("State", "Intermission")
C.Step(0.2)
Screen.Open()
C.Press("Flip")
C.Press("Sell")
C.Step(0.2)
check("SELL: the bag's own window", not Screen.IsOpen() and C.Panel == "Structure")
local uid = C.Give("Wall", "Uncommon")
Build.Begin({ Uid = uid, ItemId = (function() for _, e in ipairs(S.bags[me].Inventory) do if e.Uid == uid then return e.ItemId end end end)() })
check("a rolled wall can't be taken in the hand", not Build.IsBuilding())

---------------------------------------------------------------- the tag on STRUCTURES
local button = W.New("TextButton")
button.Name, button.Parent = "StructuresButton", W.PlayerGui.RollUI
button.Visible = true
local tag = W.Require("CastleToughUI").Tag(button)
C.Step(0.2)
check("how tough, on the STRUCTURES button", tag.Visible and tag.Number.Text == W.Shared("Util", "NumberFormat").Short(math.floor(C.RunState:GetAttribute("CastleTough") + 0.5)), tag.Number.Text)
check("no warnings", #W.Warns == 0, W.Warns[1])
print(checks .. " checks, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
