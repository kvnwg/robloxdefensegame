--!nocheck
-- stone_shots.luau: LOOK with the rolled structures that have stonework of their own, and every kind of top, for screen.js
-- (docs/design-review/castle/stonework/).
--   lune run tools/castle/stone_shots.luau <out.json> [desk|touch] [wide high]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S = C.S
local touch = process.args[2] == "touch"
local size = touch and V2(812, 375) or V2(1280, 720)
if process.args[3] then size = V2(tonumber(process.args[3]), tonumber(process.args[4])) end
local shots = {}
local most, small, cut = 0, 1e9, 0 -- what can be tapped on the strip: how small, and is all of it on the screen?
local function look()
	local n = 0
	for _, b in ipairs(C.Find("Looks"):GetDescendants()) do
		if b:IsA("GuiButton") and b.Visible then
			n += 1
			small = math.min(small, b.AbsoluteSize.X, b.AbsoluteSize.Y)
			local a, z = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
			if a.X < 0 or a.Y < 0 or z.X > size.X or z.Y > size.Y then
				cut += 1
				print("cut off", b.Name, a, z)
			end
		end
	end
	most = math.max(most, n)
end
local function shot(name)
	look()
	local s = C.Shot()
	s.touch = touch
	if not touch then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
C.Open({ Size = size, Touch = touch, Drawn = true, At = V3(-34, 3, -30) })
local Data = S.require(S.shared.Data.CastleParts)
local Trims = S.require(S.shared.Data.CastleTrims)
local own, items = {}, {}
for id, style in pairs(Data.Styles) do if style.Like then table.insert(own, id) end end
table.sort(own)
for id in pairs(Trims.Outfits) do items[id] = 1 end -- (every kind of top)
S.saves[C.Me.UserId] = { Index = { Items = items } }
S.State:SetAttribute("CastleSize", 30)
S.CS:State().Size = 30
local function build(shape, x, z, style, roof)
	local ok, why, id = S.CS:Build(C.Me, { Shape = shape, X = x, Z = z, Level = 0, Turn = 0, Style = style, Roof = roof })
	S.flush()
	assert(ok, why)
	return id
end
build("TowerRound", -20, -4, own[1], "Pointed")
build("Wall", -12, -4, own[1])
build("Wall", -4, -4, own[2])
build("TowerRound", 4, -4, own[2])
build("Wall", 12, -4, own[3])
build("TowerRound", 20, -4, own[3])
C.Step(0.2)
C.Look(V3(22, 34, -66), V3(9, 2, 0))
C.Screen.Open()
C.Step(1)
C.Screen.Side("Parts")
C.Screen.Hold(nil)
local function choose(at)
	C.Point(at)
	C.Step(0.2)
	if not touch then C.Click() end
	C.Step(0.8)
end
choose(V3(0, 11.9, -6.7))
C.Press("Look")
C.Step(0.8)
shot("walls")
C.Press("LookTop")
C.Step(0.6)
shot("tops")
local more = C.Find("LookPage")
for i = 2, 3 do
	if more and more.Visible then
		C.Press("LookPage")
		C.Step(0.5)
		shot("tops" .. i)
	end
end
-- a tower can have a roof as well
C.Press("LookBack")
C.Step(0.4)
choose(V3(18, 11.9, 0))
C.Press("Look")
C.Step(0.4)
C.Press("LookTop")
C.Step(0.6)
shot("tower")
C.Press("Look" .. 9) -- (a roof: with the brush there is one card more)
C.Step(1)
shot("roof")
print(("%d cards at most, the smallest %d px, %d cut off"):format(most, small, cut), #C.Refused, C.Refused[1] and C.Refused[1].Why)
fs.writeFile(process.args[1], serde.encode("json", shots))
