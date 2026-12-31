--!nocheck
-- design_tests.luau: the saved castles in the build screen (docs/design-review/castle/BUILD.md part G): saving, choosing, turning, putting up,
-- stopping, saving over, a castle that is too small, one that stands in the way, in a fight, co-op, saves of other versions; mouse, touch, gamepad.
-- The real controller and the real CastleService (client.luau). From the repo root: lune run tools/castle/design_tests.luau [touch]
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
local Plan = S.require(S.shared.Util.CastlePlan)
local State = S.require(S.shared.Util.CastleState)
local Samples = S.require(S.shared.Data.CastleParts).Samples
local save = S.saves[me.UserId]
local function plan(list, front)
	local st = State.New(200)
	st.Size = 60
	for _, p in ipairs(list) do State.Add(st, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 }, {}) end
	local out = Plan.Pack(st)
	out.Front = front
	return out
end
local function count() local n = 0 for _ in pairs(S.CS:State().Plan.Parts) do n += 1 end return n end
local function slot(i) return C.Find("Slot" .. i) end
local function label(i) return slot(i).Label.Text end
local function picture(i) local s = slot(i) return s and s.Stage:FindFirstChild("Picture") end
local Theme = W.Require("UIKit").T.Color
local function held() for i = 1, 3 do local b = slot(i) if b and b.BackgroundColor3 == Theme.Gold then return i end end return nil end
local GO, SURE, STOP = "Go", "Sure", "Stop"
local waves = 0
local function size(n) -- the castle may be of n parts (12 and one more every two waves)
	waves = (n - 12) * 2
	S.fakes.LuckService.WavesCleared = function() return waves end
	S.State:SetAttribute("Wave", waves + 1)
	S.flush()
	C.Step(0.1)
	assert(S.CS:State().Size == n, S.CS:State().Size)
end
local function button() -- what the button that builds says; a phone: the colour of the tick
	if touch then
		if not C.Find("Tick") then return nil end
		local c = C.Find("Tick").BackgroundColor3
		return c == Theme.Green and GO or c == Theme.Gold and SURE or c == Theme.Red and STOP or "No"
	end
	local t = C.Find("BuildIt").Text
	return ({ ["BUILD IT"] = C.Find("BuildIt").BackgroundColor3 == Theme.Green and GO or "No", ["SURE?"] = SURE, STOP = STOP, BUILT = "No" })[t]
end
local function press() -- (nothing in the hand: a phone has no tick)
	if touch and not C.Find("Tick") then return end
	C.Press(touch and "Tick" or "BuildIt")
	C.Step(0.1)
end
local function bodies(folder) -- so many parts of the design show there: Good, Bad or Later
	local b = W.Workspace:FindFirstChild("ClientBuild")
	local g = b and b:FindFirstChild("Castle") and b.Castle:FindFirstChild(folder)
	local n = 0
	for _, m in ipairs(g and g:GetDescendants() or {}) do if m:IsA("BasePart") then n += 1 end end
	return n
end
local function asked(action) local n = 0 for _, a in ipairs(C.Asked) do if a.Action == action then n += 1 end end return n end
local function wave(live)
	S.State:SetAttribute("State", live and "Wave" or "Intermission")
	S.State:SetAttribute("WaveLive", live)
	C.Step(0.1)
end
local function flip(name) C.Press(name) C.Step(0.3) end
local function clear() -- everything down, everything forgotten
	for _, id in ipairs((function() local l = {} for i in pairs(S.CS:State().Plan.Parts) do table.insert(l, i) end return l end)()) do
		if S.CS:State().Plan.Parts[id] then S.CS:Take(me, id) end
	end
	C.Step(0.2)
end
local function rift(v) -- the monsters come from there, on both sides
	C.Rifts({ v })
	S.State:SetAttribute("Side1At", v)
	S.State:SetAttribute("SidesOpen", 1)
end
rift(V3(240, 0, 0)) -- (from the east)
size(60)

---------------------------------------------------------------- nothing saved, nothing stands
Screen.Open()
C.Step(0.6)
check("nothing saved: it opens with a wall in the hand", C.Find("Wall") ~= nil and slot(1) == nil and C.Find("ShapeName").Text == "WALL")
check("the two cards at the end say what lies on the other sides", C.Find("Flip").Label.Text == "ROLLED" and C.Find("FlipSaved").Label.Text == "SAVED")
flip("FlipSaved")
check("three empty cards, nothing to save", slot(3) ~= nil and label(1) == "EMPTY" and label(3) == "EMPTY" and C.Find("Wall") == nil and C.Find("FlipSaved").Label.Text == "PARTS")
check("nothing in the hand", held() == nil and bodies("Good") == 0)
C.Press("Save")
C.Step(0.3)
check("SAVE with nothing standing says so, the server isn't asked", C.Words() == "Build something first" and asked("Save") == 0, C.Words())
press()
check("and nothing goes up", asked("Put") == 0 and count() == 0)
C.Press("Slot2")
C.Step(0.1)
check("nor does an empty card save it", asked("Save") == 0)
C.Step(3)

---------------------------------------------------------------- the first castle is saved
for _, p in ipairs(Samples.Ring) do S.CS:Build(me, { Shape = p[1], X = p[2], Z = p[3], Level = p[4] or 0, Turn = p[5] or 0 }) end
C.Step(0.3)
local full = count()
check("(a castle stands)", full == #Samples.Ring, full)
check("the empty cards offer to save it", label(1) == "SAVE" and label(2) == "SAVE")
C.Press("Slot2")
C.Step(0.5)
check("one press on an empty card saves it there", asked("Save") == 1 and save.CastleDesigns["2"] ~= nil and #save.CastleDesigns["2"].Parts == full)
check("the card has its picture and how many parts it is", picture(2) ~= nil and label(2) == full .. " PARTS", label(2))
check("it is in the hand, all of it stands", held() == 2 and button() == "No" and bodies("Good") + bodies("Later") + bodies("Bad") == 0, button())
check("its front is where the monsters come from", save.CastleDesigns["2"].Front == 3 or save.CastleDesigns["2"].Front == 1, save.CastleDesigns["2"].Front)
check("nothing to say", (C.Words() or "") == "", C.Words())
local boxes = #picture(2):GetDescendants()
check("a picture of few parts", boxes < 700, boxes)

-- the same slot again: asked twice, on the button
C.Press("Save")
C.Step(0.1)
check("SAVE over a full one asks first", C.Find("Save").Label.Text == "SAVE OVER?" and asked("Save") == 1)
C.Step(3.2)
check("and forgets it", C.Find("Save").Label.Text == "SAVE")
local some
for id, p in pairs(S.CS:State().Plan.Parts) do if p.Level == 1 and not some then some = id end end
S.CS:Take(me, some)
C.Step(0.3)
check("one part is gone: it could go up again", button() == GO and bodies("Good") > 0, button())
local left = count()
C.Press("Save")
C.Step(0.1)
C.Press("Save")
C.Step(0.4)
check("the second press saves over it", asked("Save") == 2 and #save.CastleDesigns["2"].Parts == left and label(2) == left .. " PARTS", label(2))
check("and all of it stands", button() == "No" and bodies("Good") == 0)
C.Press("Slot2")
C.Step(0.2)
check("pressed again: out of the hand", held() == nil)
C.Press("Save")
C.Step(0.3)
check("SAVE with none in the hand takes the first empty one", save.CastleDesigns["1"] ~= nil and held() == 1)
C.Press("Slot3")
C.Step(0.3)
check("all three full", save.CastleDesigns["3"] ~= nil)
C.Press("Slot3")
C.Step(0.2)
C.Press("Save")
C.Step(0.3)
check("all full, none in the hand: which one?", C.Words() == "Pick the one to save over" and asked("Save") == 4, C.Words())

---------------------------------------------------------------- it goes up, part by part, where the monsters come from now
clear()
Screen.Close()
C.Step(0.3)
rift(V3(0, 0, 240)) -- (another run: from the south)
Screen.Open()
C.Step(1)
check("a new run opens with the last one in the hand", slot(1) ~= nil and held() == 3, held())
check("its picture is still there", picture(1) ~= nil and picture(2) ~= nil and picture(3) ~= nil)
check("green, all of it", button() == GO and bodies("Good") > 0 and bodies("Later") == 0 and bodies("Bad") == 0)
check("PARTS LEFT says what will be left", C.Find("Left").Text == tostring(60 - left), C.Find("Left").Text)
press()
check("the server has it, turned to where they come from", asked("Put") == 1 and me:GetAttribute("CastleDesign") ~= nil and me:GetAttribute("CastleDesign") ~= "3:0", me:GetAttribute("CastleDesign"))
local design = me:GetAttribute("CastleDesign") or ""
C.Step(0.6)
check("the button stops it, the card counts", button() == STOP and label(3):find(" OF " .. left) ~= nil and slot(3).Bar.Visible, label(3))
local n1 = count()
check("part by part", n1 > 0 and n1 < left, n1)
press()
C.Step(0.3)
local n2 = count()
C.Step(1.5)
check("STOP: no more come", count() == n2 and me:GetAttribute("CastleComing") == nil and button() == GO, count())
check("the rest still shows where it goes", bodies("Good") > 0)
press()
C.Step(6)
check("once more: the rest comes, all of it stands", count() == left and button() == "No" and label(3) == left .. " PARTS", count())
local gates = {}
for _, p in pairs(S.CS:State().Plan.Parts) do if p.Shape == "Gate" then table.insert(gates, p) end end
local q = tonumber(string.match(design, ":(%d)"))
check("its front looks at the monsters", #gates == 1 and (save.CastleDesigns["3"].Front + q) % 4 == 2, tostring(save.CastleDesigns["3"].Front) .. " + " .. tostring(q))

---------------------------------------------------------------- turned: what stands is in the way
if touch then C.Press("Turn") else C.Key("R") end
C.Step(0.6)
check("turned by a quarter: what stands is in the way, one can build it", button() == GO and (C.Words() or ""):find("in the way come down") ~= nil, C.Words())
press()
check("asked twice, what comes down is red", button() == SURE and count() == left and asked("Put") == 3)
C.Step(3.3)
check("and forgotten", button() == GO)
press()
press()
C.Step(0.5)
check("the second press: it comes down, the new one goes up", button() == STOP and asked("Put") == 4)
C.Step(6)
check("it stands, turned", count() == left and button() == "No", count())
if not touch then
	C.Key("Z")
	C.Step(0.5)
	check("undo: the old one stands again", count() == left and button() == GO, count())
end

---------------------------------------------------------------- the castle is too small for all of it
clear()
size(12)
C.Step(0.4)
check("12 of them go up now, the rest is white", bodies("Later") > 0 and C.Words() == (left - 12) .. " more as the castle grows", C.Words())
press()
C.Step(5)
check("twelve stand, the rest waits", count() == 12 and button() == STOP and label(3) == "12 OF " .. left, count() .. " " .. label(3))
size(16)
C.Step(3)
check("the castle grows: four more by themselves", count() == 16 and label(3) == "16 OF " .. left, count())

---------------------------------------------------------------- a fight
wave(true)
C.Step(0.5)
local n3 = count()
check("(a fight)", true)
if button() == STOP then press() C.Step(0.3) end
press()
C.Step(0.3)
check("in a fight none goes up", (C.Words() or ""):lower():find("between waves") ~= nil or C.Words():lower():find("wave") ~= nil, C.Words())
C.Press("Save")
C.Step(0.1)
C.Press("Save")
C.Step(0.4)
check("but one can save", #save.CastleDesigns["3"].Parts == count(), #save.CastleDesigns["3"].Parts)
wave(false)

---------------------------------------------------------------- the way back
flip("FlipSaved")
check("PARTS: back to the wall", C.Find("Wall") ~= nil and slot(1) == nil and C.Find("ShapeName") ~= nil and bodies("Later") == 0)
flip("Flip")
check("ROLLED", C.Find("Empty") ~= nil and slot(1) == nil)
flip("FlipSaved")
check("straight from ROLLED to SAVED", slot(1) ~= nil and C.Find("Empty") == nil and C.Find("Sell") == nil)
flip("Flip")
check("and back to ROLLED", C.Find("Empty") ~= nil and slot(1) == nil)
flip("Flip")
check("and to PARTS", C.Find("Wall") ~= nil)

---------------------------------------------------------------- saves of another version, or spoilt: never an error
Screen.Close()
C.Step(0.2)
clear()
local odd = plan(Samples.Star, 0)
odd.Parts[1].S, odd.Parts[1][1] = "Pyramid", "Pyramid"
save.CastleDesigns = { ["1"] = { Parts = "?" }, ["2"] = odd, ["3"] = plan(Samples.Ring, 7) }
odd.Sizes = odd.Sizes or {}
for k in pairs(odd.Sizes) do if k == "TowerRound" then odd.Sizes[k] = "9x9" end end
local ok, list = S.CS:Designs(me)
check("the server tells what is left of them", ok and list[1] == false and list[2] ~= nil and list[3] and #list[3].Parts == #Samples.Ring)
S.State:SetAttribute("State", "Lobby")
C.RunState:SetAttribute("State", "Lobby")
C.Step(0.3)

---------------------------------------------------------------- keys and the gamepad
if not touch then
	S.State:SetAttribute("State", "Intermission")
	C.Step(0.3)
	size(60)
	Screen.Open()
	C.Step(0.5)
	if slot(1) == nil then C.Key("Nine") C.Step(0.2) end
	check("9: saved", slot(1) ~= nil)
	C.Key("Three")
	C.Step(0.3)
	local h = held()
	C.Key("Three")
	C.Step(0.2)
	check("3: in and out of the hand", (h == 3) ~= (held() == 3), tostring(h) .. " " .. tostring(held()))
	C.Key("Nine")
	C.Step(0.2)
	check("9 again: the parts", C.Find("Wall") ~= nil)
	C.Key("Eight")
	C.Step(0.2)
	check("8: rolled", C.Find("Empty") ~= nil)
	C.Key("Nine")
	C.Step(0.2)
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.Gamepad
	W.UIS:GetPropertyChangedSignal("PreferredInput"):Fire()
	C.Step(0.3)
	local seen = {}
	for _ = 1, 14 do
		Screen.Step(1)
		C.Step(0.1)
		local at = held() and "Saved" .. held() or slot(1) and "Saved" or C.Find("Empty") and "Rolled" or C.Find("ShapeName") and C.Find("ShapeName").Text or "?"
		if not table.find(seen, at) then table.insert(seen, at) end
	end
	check("the d-pad goes over all sides and comes round", #seen >= 9 and table.find(seen, "Rolled") ~= nil and table.find(seen, "Saved3") ~= nil and table.find(seen, "WALL") ~= nil, table.concat(seen, ","))
	local back = {}
	for _ = 1, 14 do
		Screen.Step(-1)
		C.Step(0.1)
		local at = held() and "Saved" .. held() or slot(1) and "Saved" or C.Find("Empty") and "Rolled" or C.Find("ShapeName") and C.Find("ShapeName").Text or "?"
		if not table.find(back, at) then table.insert(back, at) end
	end
	check("and the other way", #back == #seen, table.concat(back, ","))
	for _ = 1, 14 do if held() ~= 3 then Screen.Step(1) C.Step(0.1) end end
	C.Step(0.3)
	C.Key("ButtonR2")
	C.Step(0.6)
	check("R2 builds it", me:GetAttribute("CastleComing") ~= nil and button() == STOP, button())
	C.Step(0.5)
	C.Key("ButtonR2")
	C.Step(0.4)
	check("R2 stops it", me:GetAttribute("CastleComing") == nil)
	C.Key("ButtonB")
	C.Step(0.2)
	check("B: out of the hand", held() == nil and slot(1) ~= nil)
	Screen.Close()
	W.UIS.PreferredInput = roblox.Enum.PreferredInput.KeyboardAndMouse
end

---------------------------------------------------------------- nothing is too small to touch, nothing overlaps
S.State:SetAttribute("State", "Intermission")
C.Step(0.3)
Screen.Open()
C.Step(0.3)
Screen.Side("Saved")
C.Step(0.2)
if not held() then C.Press("Slot3") C.Step(0.2) end
check("(one in the hand)", held() == 3)
Screen.Close()
C.Step(0.3)
S.CS:Build(me, { Shape = "Wall", X = 24, Z = 24, Level = 0, Turn = 0 })
C.Step(0.2)
Screen.Open()
Screen.Side("Saved")
C.Step(0.3)
check("closed with one in the hand and opened again: none is, none looks it", held() == nil and bodies("Good") == 0, held())
Screen.Close()
C.Step(0.2)
local function rect(o) local p, s = o.AbsolutePosition, o.AbsoluteSize return p.X, p.Y, p.X + s.X, p.Y + s.Y end
local function apart(a, b)
	local ax, ay, bx, by = rect(a)
	local cx, cy, dx, dy = rect(b)
	return bx <= cx + 1 or dx <= ax + 1 or by <= cy + 1 or dy <= ay + 1
end
S.State:SetAttribute("State", "Intermission")
C.Step(0.3)
for _, size in ipairs(touch and { V2(812, 375), V2(667, 375), V2(844, 390), V2(640, 360), V2(1024, 768) } or { V2(1280, 720), V2(1920, 1080), V2(1024, 600) }) do
	W.Camera.ViewportSize = size
	if C.Resize then C.Resize(size) end
	C.Step(0.1)
	Screen.Open()
	C.Step(0.3)
	for _, side in ipairs({ "Parts", "Rolled", "Saved" }) do
		Screen.Side(side)
		C.Step(0.3)
		if side == "Saved" and not held() then C.Press("Slot3") end
		C.Step(0.3)
		local names = side == "Saved" and { "Slot1", "Slot2", "Slot3", "Save", "Flip", "FlipSaved", "Turn", "Done", touch and "Tick" or "BuildIt" }
			or side == "Parts" and { "Wall", "Gate", "Room", "Stairs", "Flip", "FlipSaved", "Undo", "Redo", "Done" } or { "Flip", "FlipSaved", "Done" }
		local all = {}
		for _, n in ipairs(names) do
			local o = C.Find(n)
			if check(("%s %s: %s is there"):format(tostring(size), side, n), o ~= nil) then
				table.insert(all, o)
				local x0, y0, x1, y1 = rect(o)
				check(("%s %s: %s is on the screen"):format(tostring(size), side, n), x0 >= 0 and y0 >= 0 and x1 <= size.X and y1 <= size.Y, ("%d %d %d %d"):format(x0, y0, x1, y1))
				local least = touch and (size.X < 700 and 38 or 44) or 24
				check(("%s %s: %s is big enough"):format(tostring(size), side, n), math.min(x1 - x0, y1 - y0) >= least - 0.5, ("%d x %d"):format(x1 - x0, y1 - y0))
			end
		end
		for i, a in ipairs(all) do for j = i + 1, #all do check(("%s %s: %s and %s"):format(tostring(size), side, a.Name, all[j].Name), apart(a, all[j])) end end
		local num, shelf = C.Find("Size"), C.Find("Shelf")
		check(("%s %s: the number beside the shelf"):format(tostring(size), side), num ~= nil and apart(num, shelf) and num.AbsolutePosition.X >= 0, num and tostring(num.AbsolutePosition))
	end
	Screen.Close()
	C.Step(0.2)
end

print(("design_tests%s: %d checks, %d failed"):format(touch and " touch" or "", checks, failed))
if failed > 0 then process.exit(1) end
