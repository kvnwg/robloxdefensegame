--!nocheck
-- hands_tests.luau: two who build at once see what the other is about to build (docs/design-review/castle/BUILD.md part G): the text it goes in
-- (Util.CastleHand), the server (CastleService:Hand), the real build screen of one of two or four players.
-- From the repo root: lune run tools/castle/hands_tests.luau [touch]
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
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch, Above = true, At = V3(6, 3, 46) })
local W, S, Screen, me = C.W, C.S, C.Screen, C.Me
local Hand = S.require(S.shared.Util.CastleHand)
local B = S.require(S.shared.Data.CastleParts).Build
local Samples = S.require(S.shared.Data.CastleParts).Samples

---------------------------------------------------------------- the text
local rng = 12345
local function random(lo, hi) rng = (rng * 1103515245 + 12345) % 2147483648 return lo + rng // 65536 % (hi - lo + 1) end
local names = {}
for id in pairs(B.Shapes) do table.insert(names, id) end
table.sort(names)
for _ = 1, 300 do
	local list = {}
	for i = 1, random(0, 60) do list[i] = { Shape = names[random(1, #names)], X = random(-200, 200), Z = random(-200, 200), Level = random(0, B.Levels - 1), Turn = random(0, 3),
		Style = B.Styles[random(1, 4)], Roof = B.Roofs[random(1, 2)], Trim = ({ nil, "Stakes", "Dome/Red" })[random(1, 3)] } end
	local text = Hand.Write(list)
	local back = Hand.Read(text)
	local same = back ~= nil and #back == #list
	for i, p in ipairs(list) do for k, v in pairs(p) do same = same and back[i][k] == v end end
	if not check("there and back", same and (#list == 0 and text == "" or text:find("|", 1, true) == #list * 7 + 1) and text:find("[^%w%p]") == nil, text) then break end
end
check("nothing is nothing", Hand.Write(nil) == "" and #Hand.Read("") == 0)
check("what lies too far out is left out", Hand.Write({ { Shape = "Wall", X = 5000, Z = 0, Level = 0, Turn = 0 }, { Shape = "Wall", X = 0, Z = 0, Level = 0, Turn = 0 } }) == Hand.Write({ { Shape = "Wall", X = 0, Z = 0, Level = 0, Turn = 0 } }))
local many = {}
for i = 1, 90 do many[i] = { Shape = "Wall", X = i, Z = 0, Level = 0, Turn = 0 } end
check("never more than a castle", #Hand.Write(many) == 60 * 7 + #"|Stone-")
check("its look goes along, an unknown one is the first", Hand.Read("(((((((|Rubbish+//Nothing")[1].Style == "Stone" and Hand.Read("(((((((|MarbleFortress+Dome")[1].Trim == "Dome")
for _, bad in ipairs({ 5, true, {}, "x", "abc", string.rep("(", 427), "\0\0\0\0\0\0", "(((((((", "(((((()|Stone-", "~~~~~~", string.char(255, 255, 255, 255, 255, 255) }) do
	local ok, list = pcall(Hand.Read, bad)
	check("spoilt: no error, nothing", ok and list == nil, tostring(bad))
end
for _ = 1, 400 do
	local bytes = {}
	for i = 1, random(0, 40) * (random(0, 1) == 0 and 1 or 6) do bytes[i] = string.char(random(0, 255)) end
	local ok, list = pcall(Hand.Read, table.concat(bytes))
	if not check("noise: never an error, never an unknown shape", ok and (list == nil or (function() for _, p in ipairs(list) do if not B.Shapes[p.Shape] then return false end end return true end)())) then break end
end

---------------------------------------------------------------- the server
local wall = { Shape = "Wall", X = 0, Z = 0, Level = 0, Turn = 0 }
C.Step(0.2)
check("the server keeps it on the player", S.CS:Hand(me, Hand.Write({ wall })) and me:GetAttribute("CastleHand") == Hand.Write({ wall }))
check("not what isn't one", not S.CS:Hand(me, "hello!") and me:GetAttribute("CastleHand") == Hand.Write({ wall }))
check("nor anything but a text", not S.CS:Hand(me, { 1 }) and not S.CS:Hand(me, nil))
check("nothing: gone", S.CS:Hand(me, "") and me:GetAttribute("CastleHand") == nil)
local took = 0
C.Step(1.1)
for _ = 1, 60 do if S.CS:Hand(me, Hand.Write({ wall })) then took += 1 end end
check("at most 20 a second", took <= 20 and took > 5, took)
C.Step(1.1)
S.State:SetAttribute("State", "Lobby")
check("in the lobby nobody builds", not S.CS:Hand(me, Hand.Write({ wall })) and me:GetAttribute("CastleHand") == nil)
S.State:SetAttribute("State", "Intermission")
C.Step(0.2)

---------------------------------------------------------------- alone: nothing is sent
C.Told = {}
Screen.Open()
C.Step(1)
check("alone nothing goes over the line", #C.Told == 0)
Screen.Close()
C.Step(0.3)

---------------------------------------------------------------- a friend
local friend = S.Player(me.UserId + 7, 20, 3, 30)
friend.DisplayName = "Robin"
C.Step(0.1)
local function group(id) -- the friend's ghost: its parts, the light round it
	local b = W.Workspace:FindFirstChild("ClientBuild")
	local g = b and b:FindFirstChild("Castle") and b.Castle:FindFirstChild(tostring(id or friend.UserId))
	local list = {}
	for _, p in ipairs(g and g:GetDescendants() or {}) do if p:IsA("BasePart") then table.insert(list, p) end end
	return list, g and g:FindFirstChild("Highlight")
end
local function mid(list) local at = V3(0, 0, 0) for _, p in ipairs(list) do at += p.CFrame.Position / #list end return at end
local function labels() local list = {} for _, o in ipairs(W.PlayerGui:GetDescendants()) do if o.Name == "Friend" and C.Shown(o) then table.insert(list, o) end end return list end
S.CS:Hand(friend, Hand.Write({ wall }))
C.Step(0.5)
check("while your screen is closed: nothing", #group() == 0 and #labels() == 0)
Screen.Open()
C.Step(1)
local parts, light = group()
check("your screen open: what the friend holds shows", #parts > 0 and light and light.Enabled)
check("their name over it", #labels() == 1 and labels()[1].Text == "Robin", #labels())
check("not in green, red, gold or white", light and light.FillColor ~= W.Require("UIKit").T.Color.Green and light.FillColor ~= W.Require("UIKit").T.Color.Red)
check("fainter than your own", parts[1].Transparency > 0.5)
check("nothing to stand on or to hit", (function() for _, p in ipairs(parts) do if p.CanCollide or p.CanQuery then return false end end return true end)())
local a = mid(parts)
S.CS:Hand(friend, Hand.Write({ { Shape = "Wall", X = 10, Z = 0, Level = 0, Turn = 0 } }))
C.Step(0.07)
local b = mid(group())
C.Step(1)
local c = mid(group())
check("it slides there", b.X > a.X + 0.5 and b.X < c.X - 0.5 and math.abs(c.X - a.X - 22.5) < 0.01, ("%.2f %.2f %.2f"):format(a.X, b.X, c.X))
local function bulk() local n = 0 for _, p in ipairs(group()) do n += p.Size.X * p.Size.Y * p.Size.Z end return n end -- (not how many boxes: the sketches of two shapes can have as many)
local still, big = #group(), bulk()
S.CS:Hand(friend, Hand.Write({ { Shape = "TowerRound", X = 10, Z = 0, Level = 0, Turn = 0 } }))
C.Step(0.3)
check("another shape", #group() > 0 and math.abs(bulk() - big) > 1)
local row = {}
for i = 0, 7 do row[i + 1] = { Shape = "Wall", X = i * 8 - 28, Z = 0, Level = 0, Turn = 0 } end
S.CS:Hand(friend, Hand.Write(row))
C.Step(0.4)
check("a whole row", #group() == still * 8, #group())
check("one name for all of it", #labels() == 1)
local star = {}
for i, p in ipairs(Samples.Star) do star[i] = { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 } end
S.CS:Hand(friend, Hand.Write(star))
C.Step(0.4)
check("a whole castle, of few parts", #group() > 28 and #group() < 400, #group())
friend:SetAttribute("CastleHand", "rubbish from another version")
C.Step(0.3)
check("what can't be read shows nothing and breaks nothing", #group() == 0 and Screen.IsOpen())
S.CS:Hand(friend, "")
C.Step(0.2)
check("their hand is empty: gone, the name too", #group() == 0 and #labels() == 0)

---------------------------------------------------------------- what the friend sees of yours
C.Told = {}
Screen.Hold(nil)
C.Step(0.3)
check("nothing in the hand: nothing to see", me:GetAttribute("CastleHand") == nil)
Screen.Hold("Room")
if touch then C.PointAt(400, 150) else C.PointAt(640, 300) end
C.Step(0.6)
local seen = Hand.Read(me:GetAttribute("CastleHand"))
check("a room in your hand: the friend gets it", seen and #seen == 1 and seen[1].Shape == "Room", me:GetAttribute("CastleHand"))
C.Told = {}
for i = 1, 60 do
	if touch then C.PointAt(300 + i * 4, 150) else C.PointAt(400 + i * 8, 300) end
	C.Step(1 / 60)
end
check("at most 8 times a second", #C.Told >= 3 and #C.Told <= 9, #C.Told)
C.Step(0.3)
local at = Hand.Read(me:GetAttribute("CastleHand"))
local n = #C.Told
C.Step(1)
check("nothing moves: nothing is sent", #C.Told == n)
check("and the last place is the one that counts", at and #at == 1)
S.CS:Build(me, { Shape = "Room", X = -20, Z = -30, Level = 0, Turn = 0 })
C.Step(0.2)
S.CS:SaveDesign(me, 1)
Screen.Close()
C.Step(0.3)
check("your screen closed: gone from theirs", me:GetAttribute("CastleHand") == nil)

---------------------------------------------------------------- four players: a colour each, the same for all
local more = { S.Player(me.UserId + 8, 0, 3, 30), S.Player(me.UserId + 9, 0, 3, 30) }
more[1].DisplayName, more[2].DisplayName = "Kim", "Alex"
Screen.Open()
S.CS:Hand(friend, Hand.Write({ wall }))
S.CS:Hand(more[1], Hand.Write({ { Shape = "Gate", X = 16, Z = -6, Level = 0, Turn = 1 } }))
S.CS:Hand(more[2], Hand.Write({ { Shape = "Room", X = -16, Z = -4, Level = 0, Turn = 0 } }))
C.Step(0.6)
local colors = {}
for _, p in ipairs({ friend, more[1], more[2] }) do
	local list, l = group(p.UserId)
	check(p.DisplayName .. " shows", #list > 0 and l ~= nil)
	colors[l and l.FillColor:ToHex() or "none"] = true
end
local count = 0
for _ in pairs(colors) do count += 1 end
check("three colours", count == 3 and #labels() == 3, count .. " " .. #labels())
table.remove(S.Players, table.find(S.Players, more[1]))
C.Step(0.3)
check("one leaves: their ghost goes", #group(more[1].UserId) == 0 and #labels() == 2)
for _, p in ipairs({ friend, more[2] }) do
	local _, l = group(p.UserId)
	check("the colours move up: ghost and name still go together", l and l.FillColor == W.Require("CastleHands").Color(p), p.DisplayName)
end

---------------------------------------------------------------- a saved castle where a friend's part stands: theirs stays, the rest goes up
S.CS:Hand(friend, "")
S.CS:Hand(more[2], "")
Screen.Close()
for id, p in pairs(table.clone(S.CS:State().Plan.Parts)) do S.CS:Take(me, id) end
S.fakes.LuckService.WavesCleared = function() return 96 end
S.State:SetAttribute("Wave", 97)
C.Step(0.3)
for _, p in ipairs(Samples.Ring) do S.CS:Build(me, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 }) end
C.Step(0.2)
Screen.Open()
Screen.Side("Saved")
C.Step(0.3)
C.Press("Slot2")
C.Step(0.4)
check("(a castle to save)", S.saves[me.UserId].CastleDesigns["2"] ~= nil)
Screen.Close()
for id, p in pairs(table.clone(S.CS:State().Plan.Parts)) do if S.CS:State().Plan.Parts[id] then S.CS:Take(me, id) end end
check("(a friend's tower in its yard)", S.CS:Build(friend, { Shape = "TowerSquare", X = -3, Z = 0, Level = 0, Turn = 0 }))
C.Step(0.3)
Screen.Open()
C.Step(0.3)
Screen.Side("Saved")
C.Step(0.3)
if C.Find("Slot2").BackgroundColor3 ~= W.Require("UIKit").T.Color.Gold then C.Press("Slot2") end
C.Step(0.8)
local function own(name) local n = 0 for _, p in ipairs(W.Workspace.ClientBuild.Castle[name]:GetDescendants()) do if p:IsA("BasePart") then n += 1 end end return n end
check("what a friend stands on is red, the rest green", own("Bad") > 0 and own("Good") > 0, own("Bad") .. " " .. own("Good"))
check("and it says so", (C.Words() or ""):find("find no room here") ~= nil, C.Words())
C.Press(touch and "Tick" or "BuildIt")
C.Step(8)
local mine, theirs = 0, 0
for _, p in pairs(S.CS:State().Plan.Parts) do if p.Owner == me.UserId then mine += 1 elseif p.Shape == "TowerSquare" then theirs += 1 end end
check("what has room stands, the friend's tower too", mine > 12 and mine < #Samples.Ring and theirs == 1, mine .. " " .. theirs)

---------------------------------------------------------------- the end of the run
S.State:SetAttribute("State", "Lobby")
C.Step(0.5)
check("the run is over: all of it goes", #group() == 0 and #labels() == 0 and not Screen.IsOpen())
S.CS:Clear()
check("and off the players", friend:GetAttribute("CastleHand") == nil)

print(("hands_tests%s: %d checks, %d failed"):format(touch and " touch" or "", checks, failed))
if failed > 0 then process.exit(1) end
