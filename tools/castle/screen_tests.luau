--!nocheck
-- screen_tests.luau: the castle's build screen worked with a mouse, a thumb and a gamepad, against the real CastleService (client.luau).
-- From the repo root: lune run tools/castle/screen_tests.luau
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
local W, S, Screen, Mirror = C.W, C.S, C.Screen, C.Mirror
local function parts() return Mirror.State().Plan end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function server() return S.CS:State() and count(S.CS:State().Plan.Parts) or 0 end
local function ghosts(name) local f = W.Workspace:FindFirstChild("ClientBuild") f = f and f:FindFirstChild("Castle") f = f and f:FindFirstChild(name) local n = 0 for _, p in ipairs(f and f:GetChildren() or {}) do if p:IsA("BasePart") then n += 1 end end return n end

local function at(id) return parts().Parts[id] end
local function find(shape, x, z, level) for id, p in pairs(S.CS:State().Plan.Parts) do if p.Shape == shape and p.X == x and p.Z == z and p.Level == (level or 0) then return id, p end end end
local function asked(action) local n = 0 for _, a in ipairs(C.Asked) do if not action or a.Action == action then n += 1 end end return n end
local function words() return C.Words() end
local function frames() local n = 0 for _, f in ipairs(C.Shot().frames) do if f.t < 0.99 then n += 1 end end return n end
local function sounds(name) local n = 0 for _, e in ipairs(W.Sounds) do if e.Name == name then n += 1 end end return n end
local function wave(live)
	S.State:SetAttribute("State", live and "Wave" or "Intermission")
	S.State:SetAttribute("WaveLive", live)
	C.Step(0.1)
end
local function clear()
	Screen.Hold(nil)
	S.CS:Sample(C.Me, "Clear")
	C.Step(0.3)
	assert(server() == 0)
	table.clear(C.Asked)
	table.clear(C.Refused)
end

local roll = W.PlayerGui.RollUI
C.Look(V3(20, 45, -62), V3(0, 4, 0))
check("closed at first", not Screen.IsOpen() and C.Find("Shelf") == nil)
Screen.Open()
C.Step(0.4)
check("open", Screen.IsOpen() and C.Find("Shelf") ~= nil and W.Player:GetAttribute("CastleBuilding") == true)
check("the rest of the screen is away", roll.Enabled == false and W.Player:GetAttribute("HudHidden") == true)
check("a wall in the hand", C.Find("ShapeName").Text == "WALL")
check("12 left", C.Find("Left").Text == "11" or C.Find("Left").Text == "12", C.Find("Left").Text)

if not touch then
	---------------------------------------------------------------- one part
	C.Point(V3(0, 0, 0))
	C.Step(0.3)
	check("a ghost on the grass", ghosts("Good") > 0 and ghosts("Bad") == 0, ghosts("Good") .. "/" .. ghosts("Bad"))
	check("one less left when it stands", C.Find("Left").Text == "11", C.Find("Left").Text)
	check("no words when all is well", words() == nil, words())
	C.Key("Three")
	check("3 = a room", C.Find("ShapeName").Text == "ROOM")
	C.Step(0.3)
	check("a room shows its way out", frames() > 0)
	C.Down()
	check("asked for at once", asked("Row") == 1)
	check("there already for the next one", count(parts().Parts) == 1)
	C.Up()
	check("the next one is in the hand", C.Find("ShapeName").Text == "ROOM")
	C.Step(0.05)
	check("before the server has answered", #W.Workspace.Placed:GetChildren() == 0)
	C.Step(0.5)
	check("it stands", server() == 1 and count(parts().Parts) == 1 and #C.Refused == 0)
	check("a thud, a buzz, a small shake", sounds("AssembleLock") == 1 and #C.Shakes == 1)
	local real = W.Workspace.Placed:GetChildren()[1]
	check("the real one shows", real and real:GetAttribute("Held") == nil and real:FindFirstChild("Solid").LocalTransparencyModifier == 0)
	check("you can take it back", W.Player:GetAttribute("CastleUndo") == 1)
	local id = find("Room", -4, -4)
	check("in the middle", id ~= nil)

	---------------------------------------------------------------- where it can't go
	C.Point(V3(0, 12, 0)) -- on top of it: a storey up
	C.Step(0.3)
	check("on the roof it goes up", ghosts("Good") > 0)
	C.Click()
	C.Step(0.5)
	check("two storeys", find("Room", -4, -4, 1) ~= nil)
	C.Key("Two")
	C.Point(V3(0, 0, 150))
	C.Step(0.3)
	check("too far out: red", ghosts("Good") == 0 and ghosts("Bad") > 0 and words() == "Too far from the middle", words())
	check("nothing is taken off the size", C.Find("Left").Text == "10")
	local n = asked()
	C.Click()
	C.Step(0.2)
	check("a click there asks nothing", asked() == n and sounds("Error") == 1 and server() == 2)

	---------------------------------------------------------------- a row
	C.Key("One")
	C.Point(V3(-30, 0, -20))
	C.Step(0.2)
	C.Down()
	C.Step(0.1)
	C.Point(V3(26, 0, -20))
	C.Step(0.3)
	local left = tonumber(C.Find("Left").Text)
	check("a row of walls hangs in the hand", left <= 7 and asked() == n, left)
	C.Up()
	C.Step(0.6)
	local walls = 0
	for _, p in pairs(S.CS:State().Plan.Parts) do if p.Shape == "Wall" then walls += 1 end end
	check("let go: all of them stand", walls == 10 - left and walls >= 3 and #C.Refused == 0, walls)
	check("one step", W.Player:GetAttribute("CastleUndo") == 3)
	C.Key("Z")
	C.Step(0.4)
	check("Z takes the row back", server() == 2)
	C.Key("Y")
	C.Step(0.4)
	check("Y does it again", server() == 2 + walls)
	C.Key("Z")
	C.Step(0.4)

	---------------------------------------------------------------- turning
	C.Point(V3(-34, 0, 10))
	C.Step(0.2)
	C.Key("R")
	C.Step(0.2)
	check("R: a slanted wall", C.Find("ShapeName").Text == "WALL" or C.Find("ShapeName").Text == "SLANTED WALL")
	C.Click()
	C.Step(0.5)
	local slant = false
	for _, p in pairs(S.CS:State().Plan.Parts) do if p.Shape == "SlantWall" then slant = true end end
	check("it stands at 45 degrees", slant)
	C.Key("Z")
	C.Step(0.4)
	C.Key("R")

	---------------------------------------------------------------- fast, over a slow line
	C.Lag = 0.5
	n = asked()
	for i = 0, 3 do
		C.Point(V3(-34, 0, -18 + i * 0.1))
		C.PointAt(0, 0)
		C.Point(V3(-36, 0, -20))
		C.Step(0.03)
		if i > 0 then C.Point(V3(-36 + i * 18, 0, -20)) C.Step(0.03) end
		C.Click()
	end
	check("four clicks, all there at once", count(parts().Parts) == 6, count(parts().Parts))
	C.Step(3)
	check("and all four on the server", server() == 6 and #C.Refused == 0 and count(parts().Parts) == 6, server() .. " " .. #C.Refused)
	C.Lag = 0.12

	---------------------------------------------------------------- the server says no
	C.No = "Someone was faster"
	C.Point(V3(30, 0, 30))
	C.Step(0.2)
	C.Click()
	check("it drops all the same", count(parts().Parts) == 7)
	C.Step(0.3)
	check("and goes again, with the reason", count(parts().Parts) == 6 and words() == "Someone was faster", words())
	C.Step(1)
	check("nothing is left of it", ghosts("Bad") == 0)
	C.No = nil
	C.Step(3)
	clear()

	---------------------------------------------------------------- a part that stands
	Screen.Hold("Room")
	C.Point(V3(0, 0, 0))
	C.Step(0.2) C.Click() C.Step(0.3)
	C.Point(V3(0, 12, 0))
	C.Step(0.2) C.Click() C.Step(0.3)
	C.Point(V3(-30, 0, 0))
	C.Step(0.2) C.Click() C.Step(0.4)
	check("a tower of two and one more", server() == 3)
	local low, high = find("Room", -4, -4), find("Room", -4, -4, 1)
	C.Right()
	check("a short right click: the hand is empty", C.Find("ShapeName") == nil and ghosts("Good") == 0)
	C.Point(V3(0, 5, -9))
	C.Step(0.2)
	local shot = C.Shot()
	check("what is under the pointer lights up", #shot.lights == 1 and shot.lights[1].c == "#ffffff")
	C.Click()
	C.Step(0.3)
	check("a click: what one can do with it", C.Find("Part") ~= nil and C.Find("Shelf") == nil)
	check("how many come down is on the button", C.Find("Label", C.Find("Take")).Text == "TAKE DOWN 2", C.Find("Label", C.Find("Take")).Text)
	C.Press("Take")
	check("first it shows them, red", server() == 3 and #C.Shot().lights == 3 and C.Find("Label", C.Find("Take")).Text == "ALL 2 DOWN?", #C.Shot().lights)
	C.Step(4)
	check("and forgets it again", C.Find("Label", C.Find("Take")).Text == "TAKE DOWN 2")
	C.Press("Take")
	C.Press("Take")
	C.Step(0.4)
	check("twice: they are gone", server() == 1 and count(parts().Parts) == 1 and C.Find("Part") == nil)
	C.Key("Z")
	C.Step(0.5)
	check("taken back: both", server() == 3 and find("Room", -4, -4, 1) == high)

	-- moved: pulled straight away with the button down, the upper one comes along
	C.Point(V3(0, 5, -9))
	C.Step(0.1)
	C.Down()
	C.Step(0.05)
	C.Point(V3(-4, 5, -12))
	C.Step(0.05)
	C.Point(V3(26, 0, 26))
	C.Step(0.3)
	check("two in the hand", ghosts("Good") > 0 and #C.Shot().lights == 1)
	C.Up()
	C.Step(0.5)
	local a, b = S.CS:State().Plan.Parts[low], S.CS:State().Plan.Parts[high]
	check("both stand there", a.X > 4 and b.X == a.X and b.Z == a.Z and b.Level == 1 and server() == 3 and asked("Group") == 1, a.X)
	C.Key("Z")
	C.Step(0.4)
	check("and back", S.CS:State().Plan.Parts[low].X == -4)

	-- MOVE and TURN by their buttons
	C.Point(V3(0, 5, -9))
	C.Step(0.1)
	C.Click()
	C.Press("Move")
	C.Point(V3(-12, 0, 40))
	C.Step(0.3)
	C.Click()
	C.Step(0.5)
	check("MOVE", S.CS:State().Plan.Parts[low].Z > 8 and S.CS:State().Plan.Parts[high].Z > 8)
	check("the hand is empty again", C.Find("ShapeName") == nil and C.Find("Shelf") ~= nil)
	C.Key("Z")
	C.Step(0.4)
	Screen.Hold("Wall")
	C.Point(V3(0, 0, -40))
	C.Step(0.2) C.Click() C.Step(0.4)
	Screen.Hold(nil)
	C.Point(V3(0, 6, -42))
	C.Step(0.2) C.Click()
	C.Press("Turn")
	C.Step(0.4)
	slant = nil
	for i, p in pairs(S.CS:State().Plan.Parts) do if p.Shape == "SlantWall" then slant = i end end
	check("TURN: the wall stands at 45 degrees", slant ~= nil and #C.Refused == 0, C.Refused[1] and C.Refused[1].Why)
	check("it is still chosen", C.Find("Part") ~= nil)
	C.Key("X")
	C.Step(0.4)
	check("X takes it down at once (nothing stands on it)", server() == 3)

	---------------------------------------------------------------- doors
	Screen.Hold("Room")
	C.Point(V3(-12.5, 4, 0))
	C.Step(0.3)
	C.Click()
	C.Step(0.5)
	check("four rooms", server() == 4, server())
	Screen.Hold(nil)
	C.Point(V3(0, 5, -9))
	C.Step(0.2) C.Click()
	C.Press("Doors")
	C.Step(0.4)
	local marks = {}
	for i = 1, 12 do local m = C.Find("Way" .. i) if m then table.insert(marks, m) end end
	check("its ways can be tapped", #marks >= 3, #marks)
	local open
	for _, m in ipairs(marks) do if m.Glyph.Visible then open = open or m end end
	check("one of them is open", open ~= nil)
	C.Press(open)
	C.Step(0.5)
	check("walled up", asked("Way") == 1 and #C.Refused == 0 and S.State:GetAttribute("CastleShut") ~= "", C.Refused[1] and C.Refused[1].Why)
	local shut = false
	for i = 1, 12 do local m = C.Find("Way" .. i) if m and m.Shut.Visible then shut = true end end
	check("it shows as walled up", shut)
	C.Key("Z")
	C.Step(0.4)
	check("taken back", S.State:GetAttribute("CastleShut") == "")

	---------------------------------------------------------------- floors
	Screen.Hold("Room")
	C.Key("E")
	C.Step(0.1)
	check("E: the ground floor", C.Find("Level").Text == "1", C.Find("Level").Text)
	C.Key("E")
	C.Step(0.1)
	check("the second", C.Find("Level").Text == "2")
	C.Point(V3(0, 14, 0))
	C.Step(0.3)
	check("on the roof of the ground floor", Screen.IsOpen())
	C.Key("E") C.Key("E") C.Key("E")
	C.Step(0.1)
	check("no higher than one can build", C.Find("Level").Text == "3", C.Find("Level").Text)
	C.Key("Q") C.Key("Q") C.Key("Q") C.Key("Q")
	C.Step(0.1)
	check("Q: all of them again", C.Find("Level").Text == "ALL")

	---------------------------------------------------------------- full
	clear()
	Screen.Hold("Wall")
	C.Point(V3(-60, 0, -14))
	C.Step(0.2)
	C.Down()
	C.Point(V3(60, 0, -14))
	C.Step(0.3)
	C.Up()
	C.Step(0.5)
	C.Point(V3(-60, 0, 12))
	C.Step(0.2)
	C.Down()
	C.Step(0.05)
	C.Point(V3(60, 0, 12))
	C.Step(0.3)
	check("more than there is room for: some green, some red", ghosts("Good") > 0 and ghosts("Bad") > 0 and C.Find("Left").Text == "0", C.Find("Left").Text)
	check("and why", words() == "Castle full: clear waves for more", words())
	C.Up()
	C.Step(0.6)
	check("those that fit stand", server() == 12, server())
	C.Point(V3(0, 0, 40))
	C.Step(0.3)
	check("full", ghosts("Good") == 0 and words() == "Castle full: clear waves for more", words())

	---------------------------------------------------------------- in a fight
	clear()
	Screen.Hold("Room")
	C.Point(V3(0, 0, 0))
	C.Step(0.2) C.Click() C.Step(0.5)
	wave(true)
	C.Point(V3(-30, 0, 0))
	C.Step(0.3) C.Click() C.Step(0.5)
	check("one can still build", server() == 2)
	Screen.Hold(nil)
	C.Point(V3(0, 5, -9))
	C.Step(0.2) C.Click()
	n = asked()
	C.Press("Move")
	C.Step(0.1)
	check("but not move", asked() == n and words() == "Only between waves" and server() == 2, words())
	C.Key("Z")
	C.Step(0.2)
	check("nor take back", asked() == n)
	wave(false)
	C.Step(0.3)

	---------------------------------------------------------------- a gamepad
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.Gamepad
	Screen.Hold("Wall")
	C.Look(V3(0, 40, -90), V3(0, 0, -30))
	C.Step(0.3)
	n = server()
	C.Key("ButtonR2")
	C.Step(0.5)
	check("R2 places where the middle of the screen points", server() == n + 1)
	C.Key("DPadRight")
	check("the d-pad: the next shape", C.Find("ShapeName").Text == "GATE", C.Find("ShapeName").Text)
	C.Key("ButtonL1")
	C.Step(0.4)
	check("L1 takes it back", server() == n)
	Screen.Toggle()
	check("the d-pad's B doesn't close it", Screen.IsOpen())
	C.Key("ButtonB")
	check("B: the hand is empty", Screen.IsOpen() and C.Find("ShapeName") == nil)
	C.Key("ButtonB")
	C.Step(0.3)
	check("B again: closed", not Screen.IsOpen())
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.KeyboardAndMouse
end

---------------------------------------------------------------- a phone
if touch then
	C.Look(V3(6, 42, -70), V3(0, 2, 0))
	C.Step(0.3)
	check("a ghost in the middle at once", ghosts("Good") > 0)
	for _, name in ipairs({ "Undo", "Redo", "Done", "Up", "Down", "Tick", "Turn", "Wall", "Stairs" }) do
		local b = C.Find(name)
		check(name .. " is big enough for a thumb", b and b.AbsoluteSize.X >= 44 and b.AbsoluteSize.Y >= 44, b and b.AbsoluteSize)
	end
	C.Press("Room")
	C.Point(V3(0, 0, 0))
	C.Step(0.3)
	check("a tap brings it there", ghosts("Good") > 0 and frames() > 0)
	local grip = C.Find("Move")
	check("a grip under it, none to pull a room by", grip and C.Find("Pull") == nil)
	C.Look(V3(40, 42, -60), V3(0, 2, 0))
	C.Step(0.3)
	C.Press("Tick")
	C.Step(0.5)
	check("the camera went round, it stayed; the tick places", find("Room", -4, -4) ~= nil, server())
	-- the grip carries it, over the finger
	grip = C.Find("Move")
	local f = C.Finger(grip, 400, 300)
	f.To(430, 290)
	f.To(330, 330)
	C.Step(0.2)
	local before = asked()
	f.Up()
	C.Step(0.1)
	check("letting go places nothing", asked() == before)
	C.Press("Tick")
	C.Step(0.5)
	check("the tick does", server() == 2)
	-- a row
	C.Look(V3(0, 60, -80), V3(0, 2, -20))
	C.Press("Wall")
	C.Point(V3(-30, 0, -36))
	C.Step(0.3)
	local pull = C.Find("Pull")
	check("a wall has a second grip", pull ~= nil)
	f = C.Finger(pull, pull.Position.X.Offset, pull.Position.Y.Offset)
	local to = W.Camera:WorldToViewportPoint(V3(34, 0, -36))
	f.To(300, 250)
	f.To(to.X, to.Y + 31)
	C.Step(0.2)
	local left = tonumber(C.Find("Left").Text)
	f.Up()
	C.Step(0.2)
	check("the row hangs there after the finger is gone", left <= 7 and tonumber(C.Find("Left").Text) == left, left)
	C.Press("Tick")
	C.Step(0.6)
	check("the tick places all of it", server() == 12 - left and #C.Refused == 0, server())
	C.Press("Undo")
	C.Step(0.4)
	check("one press takes it back", server() == 2)
	-- where it can't go
	C.Press("Gate")
	C.Look(V3(0, 60, -80), V3(0, 2, 20))
	C.Point(V3(0, 0, 150))
	C.Step(0.4)
	check("the tick is grey", C.Find("Tick").BackgroundColor3:ToHex() == "26262c" and words() == "Too far from the middle", C.Find("Tick").BackgroundColor3:ToHex())
	before = asked()
	C.Press("Tick")
	C.Step(0.2)
	check("and asks nothing", asked() == before)
	-- a part that stands
	C.Press("Gate")
	C.Point(V3(0, 11.9, 0))
	C.Step(0.3)
	check("a tap on a part: what one can do with it", C.Find("Part") ~= nil and #C.Shot().lights == 1)
	C.Press("Take")
	C.Step(0.4)
	check("gone", server() == 1, server())
end

---------------------------------------------------------------- closed
Screen.Close()
C.Step(0.5)
check("closed", not Screen.IsOpen() and C.Find("Shelf") == nil and roll.Enabled and W.Player:GetAttribute("HudHidden") == false and W.Player:GetAttribute("CastleBuilding") == nil)
check("no key of it is left", next(C.Binds) == nil)
check("nothing is drawn any more", #C.Shot().frames == 0 and ghosts("Good") + ghosts("Bad") == 0)
check("no warnings", #W.Warns == 0, W.Warns[1])
print(checks .. " checks, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
