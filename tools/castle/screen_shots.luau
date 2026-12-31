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
local hall = build("Room", -4, -4)
build("Room", 4, -4)
build("Room", -4, -4, 1)
build("TowerSquare", 12, -3)
build("Wall", -12, -1)
build("Gate", -20, -2)
C.Look(V3(26, 44, -66), V3(0, 5, 2))
C.Step(0.5)

C.Screen.Open()
C.Step(0.3)
C.Point(V3(0, 0, 0))
C.Step(0.2)
-- a room at the side of a room
C.Screen.Hold("Room")
C.Point(V3(-4, 0, -17))
C.Step(0.5)
shot("room")
fs.writeFile(process.args[1], serde.encode("json", shots))
