--!nocheck
-- hands_shots.luau: what two other players are about to build, on your build screen, for screen.js (docs/design-review/castle/build-screen/).
--   lune run tools/castle/hands_shots.luau <out.json> [touch]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S = C.S
local touch = process.args[2] == "touch"
local size = touch and V2(812, 375) or V2(1280, 720)
local shots = {}
local function shot(name)
	local s = C.Shot()
	s.touch = touch
	if not touch then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
C.Open({ Size = size, Touch = touch, Above = true, Drawn = true, At = V3(6, 3, 46) })
C.Rifts({ V3(0, 0, -240) })
local Hand = S.require(S.shared.Util.CastleHand)
local Samples = S.require(S.shared.Data.CastleParts).Samples
S.fakes.LuckService.WavesCleared = function() return 60 end
S.State:SetAttribute("Wave", 61)
C.Step(0.2)
for i, p in ipairs(Samples.Ring) do if i <= 16 then S.CS:Build(C.Me, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 }) end end
local a, b = S.Player(C.Me.UserId + 7, 20, 3, 30), S.Player(C.Me.UserId + 8, -20, 3, 30)
a.DisplayName, b.DisplayName = "Robin", "Kim"
C.Step(0.2)
C.Screen.Open()
C.Step(1)
S.CS:Hand(a, Hand.Write({ { Shape = "TowerRound", X = 12, Z = 12, Level = 1, Turn = 0, Style = "Marble", Roof = "Pointed", Trim = "Cone/Teal/Rose/Heart" } }))
local row = {}
for i = 0, 4 do row[i + 1] = { Shape = "Wall", X = -36, Z = -18 + i * 8, Level = 0, Turn = 1 } end
S.CS:Hand(b, Hand.Write(row))
C.Screen.Hold("Room")
C.Point(V3(0, 0, 0))
C.Step(0.6)
shot("friends")
-- one of them has a whole saved castle in their hand
S.CS:Hand(b, "")
local star = {}
for i, p in ipairs(Samples.Star) do star[i] = { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0, Style = "Timber", Roof = p[7], Trim = "/Green/Black/Skull" } end -- (with its player's look)
S.CS:Hand(a, Hand.Write(star))
C.Step(0.6)
shot("friend-castle")
fs.writeFile(process.args[1], serde.encode("json", shots))
