--!nocheck
-- view_shots.luau: the build screen with its own camera, for screen.js (docs/design-review/castle/build-screen/): the first time with nothing
-- built, a castle of more than 40 parts from above, floor by floor, the same one by night, something rolled that doesn't fit.
--   lune run tools/castle/view_shots.luau <out.json> [touch]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S = C.S
local touch = process.args[2] == "touch"
local size = touch and V2(812, 375) or V2(1280, 720)
C.Open({ Size = size, Touch = touch, Above = true, At = V3(6, 3, 46) })
local shots = {}
local function shot(name, o)
	local s = C.Shot()
	s.touch, s.night = touch, o and o.Night or nil
	if not (o and o.NoHand) then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
C.Rifts({ V3(0, 0, -240) })

---------------------------------------------------------------- nothing stands yet
S.State:SetAttribute("Wave", 1)
C.Look(V3(9, 12, 60), V3(6, 5, 46))
C.W.UIS.At = V2(size.X * 0.61, size.Y - 24) -- (the STRUCTURES button, just pressed)
C.Step(0.3)
C.Screen.Open()
C.Step(1.6)
shot("first")
if touch then C.Press("Tick") else C.PointAt(size.X / 2, size.Y * 0.52) C.Step(0.3) C.Click() end
C.Step(1.2)
if not touch then C.Point(V3(11, 0, 0)) end
C.Step(0.8)
shot("second")
C.Screen.Close()
C.Step(0.6)
local built = {}
for id in pairs(S.CS:State().Plan.Parts) do table.insert(built, id) end
for _, id in ipairs(built) do assert(S.CS:Take(C.Me, id)) S.flush() end
C.Step(0.5)

---------------------------------------------------------------- a big one
S.fakes.LuckService.WavesCleared = function() return 70 end
S.State:SetAttribute("Wave", 71)
local n, no = 0, {}
local function part(p)
	local ok, why = S.CS:Build(C.Me, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 })
	S.flush()
	if ok then n += 1 else table.insert(no, p[1] .. " " .. p[2] .. " " .. p[3] .. " " .. (p[4] or 0) .. ": " .. tostring(why)) end
end
for _, p in ipairs(C.W.Shared("Data", "CastleParts").Samples.Ring) do part(p) end
for _, p in ipairs({
	{ "TowerRound", -20, 12, 1 }, { "TowerRound", 12, 12, 1 }, { "TowerRound", -20, -20, 2 }, { "TowerRound", 12, -20, 2 },
	{ "TowerSquare", -3, 0, 3 }, { "Room", 4, -1 }, { "Room", 4, -1, 1 },
	{ "Bridge", 1, -8, 0, 1 },
	{ "TowerSquare", -7, -26 }, { "TowerSquare", 5, -26 }, { "Gate", -1, -24 }, { "TowerSquare", -7, -26, 1 }, { "TowerSquare", 5, -26, 1 },
	{ "SlantWall", 20, -20, 0, 1 }, { "Wall", -28, -17 }, { "TowerSquare", -34, -18 }, { "TowerSquare", 20, 13 }, { "Wall", 20, -4 },
	{ "Stairs", 9, -10 }, { "Room", -12, -8 }, { "Wall", -12, 15, 1 }, { "Wall", 4, 15, 1 }, { "Room", -4, 12, 1 },
}) do part(p) end
print(n .. " parts")
for _, w in ipairs(no) do print("  not: " .. w) end
for _, e in ipairs({ { "Spikes", "Rare" }, { "Spikes", "Epic" }, { "Bell", "Epic" }, { "AxeArch", "Uncommon" }, { "Barracks", "Mythic", "Golden" } }) do C.Give(e[1], e[2], { Mutation = e[3] }) end
C.Step(1)
C.Screen.Open("Room")
C.Step(1)
C.Point(V3(24, 0, 12))
C.Step(0.6)
shot("big")
shot("night", { Night = true })
C.Screen.Hold("TowerRound")
C.Point(V3(-36, 36, -38))
C.Step(0.6)
shot("top")
C.Screen.Hold("Room")
C.Press("Up")
C.Step(0.4)
C.Point(V3(-21, 0, 20))
C.Step(0.5)
shot("floor")
C.Press("Up")
C.Step(0.2)
C.Press("View")
C.Step(1)
shot("foot")
C.Press("View")
C.Step(1)
C.Press("Down")
C.Press("Flip")
C.Step(0.4)
local list = {}
for _, b in ipairs(C.Find("Shelf"):GetChildren()) do if b.Name == "Item" and b.Visible then table.insert(list, b) end end
table.sort(list, function(a, b) return a.Position.X.Offset < b.Position.X.Offset end)
C.Press(list[2])
C.Point(V3(36, 0, -20))
C.Step(0.8)
shot("ring-no")

fs.writeFile(process.args[1], serde.encode("json", shots))
