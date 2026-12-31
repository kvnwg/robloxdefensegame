--!nocheck
-- screen_shots.luau: the build screen in the moments worth looking at, for screen.js (docs/design-review/castle/build-screen/).
--   lune run tools/castle/screen_shots.luau <out.json> [touch]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local touch = process.args[2] == "touch"
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch })
local shots = {}
local function shot(name, pointer)
	local s = C.Shot()
	s.touch = touch
	if pointer ~= false then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
local me = C.Me
local function build(shape, x, z, level, turn) -- it stands already
	local ok, why, id = C.S.CS:Build(me, { Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0 })
	assert(ok, tostring(why) .. " " .. shape)
	C.S.flush()
	return id
end
C.S.State:SetAttribute("Wave", 40)
C.S.fakes.LuckService.WavesCleared = function() return 30 end
C.S.State:SetAttribute("Wave", 41)
-- a castle that stands: two halls, one with an upper floor, a tower, a gatehouse, walls round a yard
local hall = build("Room", -4, -4)
build("Room", 4, -4)
local upper = build("Room", -4, -4, 1)
build("TowerSquare", 12, -3)
build("Wall", -12, -1)
build("Gate", -20, -2)
local keep = build("TowerRound", -28, -4)
build("TowerRound", -28, -4, 1)
local far = V3(-10, 48, -84)
local function home() C.Look(far, V3(-14, 4, 0), 55) end
home()
C.Step(0.5)

C.Screen.Open()
C.Step(0.4)
-- a room at the side of a room: the doorways that come
C.Screen.Hold("Room")
C.Point(V3(-3, 0, -17))
C.Step(0.5)
shot("room")
-- a wall pulled into a row
C.Screen.Hold("Wall")
C.Point(V3(40, 0, -30))
C.Step(0.3)
if touch then
	local pull = C.Find("Pull")
	local f = C.Finger(pull, pull.Position.X.Offset, pull.Position.Y.Offset)
	local to = C.W.Camera:WorldToViewportPoint(V3(-40, 0, -30))
	f.To(300, 250)
	f.To(to.X, to.Y + 31)
	C.Step(0.4)
	C.W.UIS.At = V2(to.X, to.Y + 31)
	shot("row")
	f.Up()
else
	C.Down()
	C.Point(V3(-40, 0, -30))
	C.Step(0.4)
	shot("row")
	C.Screen.Hold("Wall")
	C.W.UIS.InputEnded:Fire({ UserInputType = roblox.Enum.UserInputType.MouseButton1 }, false)
end
-- too far out
C.Screen.Hold("Gate")
C.Point(V3(-14, 0, 114))
C.Step(0.5)
shot("no")
-- a bridge that gets no door at the corner
C.Screen.Hold("Bridge")
C.Point(V3(-24, 0, -18))
C.Step(0.5)
shot("bridge")
-- on the roof
C.Screen.Hold("TowerSquare")
C.Point(V3(18, 12, 0))
C.Step(0.5)
shot("up")
-- it drops in, its ways shine
C.Screen.Hold("Room")
C.Point(V3(-3, 0, -17))
C.Step(0.5)
if touch then C.Press("Tick") else C.Down() end
C.Step(0.1)
shot("drop")
if not touch then C.Up() end
C.Step(0.25)
if not touch then C.PointAt(640, 660) end
C.Step(0.05)
shot("ways")
C.Step(1)
C.Key("Z")
C.Step(0.4)
-- a part that stands
C.Screen.Hold(nil)
C.Point(V3(0, 5, -9))
C.Step(0.1)
C.Click()
C.Step(0.4)
shot("part")
C.Press("Doors")
C.Step(0.4)
shot("doors")
C.Press("Doors")
C.Press("Take")
C.Step(0.3)
shot("take")
-- it is carried away with all it holds
C.Press("Move")
C.Point(V3(-14, 0, -26))
C.Step(0.4)
shot("move")
C.Screen.Hold(nil)
fs.writeFile(process.args[1], serde.encode("json", shots))
