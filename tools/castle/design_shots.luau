--!nocheck
-- design_shots.luau: the saved castles of the build screen and another player's ghosts, for screen.js (docs/design-review/castle/build-screen/).
--   lune run tools/castle/design_shots.luau <out.json> [touch]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S = C.S
local touch = process.args[2] == "touch"
local size = touch and V2(812, 375) or V2(1280, 720)
if process.args[3] then size = V2(tonumber(process.args[3]), tonumber(process.args[4])) end
local shots = {}
local function shot(name, o)
	local s = C.Shot()
	s.touch, s.night = touch, o and o.Night or nil
	if o and o.Hand and not touch then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
---------------------------------------------------------------- three castles, saved in earlier runs
local Plan = S.require(S.shared.Util.CastlePlan)
local State = S.require(S.shared.Util.CastleState)
local Samples = S.require(S.shared.Data.CastleParts).Samples
local function plan(list, front, style, trim) -- (each in its own look)
	local st = State.New(200)
	st.Size = 60
	for _, p in ipairs(list) do State.Add(st, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0, Style = style, Trim = trim,
		Roof = (p[4] or 0) > 0 and (p[1] == "TowerRound" or p[1] == "TowerSquare" and p[2] % 8 ~= 0 or p[1] == "Room") and "Pointed" or nil }, {}) end
	local out = Plan.Pack(st)
	out.Front = front
	return out
end
C.Open({ Size = size, Touch = touch, Above = true, Drawn = true, At = V3(6, 3, 46) })
S.saves[C.Me.UserId].CastleDesigns = { ["1"] = plan(Samples.Ring, 0, "Marble", "/Teal/Rose/Heart"), ["2"] = plan(Samples.Star, 0, "Timber", "/Green/Black/Skull") }
C.Rifts({ V3(0, 0, -240) })

---------------------------------------------------------------- a new run: nothing stands, the last one is in the hand
S.State:SetAttribute("Wave", 1)
C.RunState:SetAttribute("State", "Lobby")
C.Look(V3(9, 12, 60), V3(6, 5, 46))
C.W.UIS.At = V2(size.X * 0.61, size.Y - 24)
C.Step(0.5)
C.Screen.Open()
C.Step(2.2)
shot("new")
C.Screen.Turn()
C.Step(0.12)
shot("turning")
C.Step(0.5)
C.Screen.Turn(-1)
C.Step(0.5)
C.Press(touch and "Tick" or "BuildIt")
C.Step(0.75)
shot("going")
C.Step(2.5)
shot("waits")

---------------------------------------------------------------- the castle is bigger now; another design where this one stands
S.fakes.LuckService.WavesCleared = function() return 70 end
S.State:SetAttribute("Wave", 71)
S.CS:State().Size = 47
C.Step(4)
C.Screen.Slot(2)
C.Step(1.8)
shot("over")
C.Press(touch and "Tick" or "BuildIt")
C.Step(0.3)
shot("sure")
C.Step(3)
C.Press("Save")
C.Step(0.3)
shot("save")
C.Screen.Side("Parts")
C.Step(1)
shot("parts")
fs.writeFile(process.args[1], serde.encode("json", shots))
