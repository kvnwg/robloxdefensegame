--!nocheck
-- view_tests.luau: the building camera (Util.CastleView, Controllers.CastleCamera), the floors that turn see-through (CastleFade), and where the
-- monsters come from (arrows, pins), in the real build screen. From the repo root: lune run tools/castle/view_tests.luau [touch]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2, CF, Enum = roblox.Vector3.new, roblox.Vector2.new, roblox.CFrame, roblox.Enum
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
local size = touch and V2(812, 375) or V2(1280, 720)
C.Open({ Size = size, Touch = touch, Above = true })
local W, S, Screen = C.W, C.S, C.Screen
local UIS, cam = W.UIS, W.Camera
local View, Grid = W.Shared("Util", "CastleView"), W.Shared("Util", "CastleGrid")
local Camera = W.Require("CastleCamera")

---------------------------------------------------------------- the maths
local r = roblox.Vector3
for deg = 0, 350, 10 do
	local a = math.rad(deg)
	local x, z = math.sin(a) * 240, -math.cos(a) * 240
	local v = View.Open({}, { V3(x, 0, z) }, { Fov = 70, Aspect = 16 / 9 })
	local look = View.At(v).LookVector
	check("it looks at the open side " .. deg, look.X * x + look.Z * z > 0.99 * 240 * math.sqrt(look.X ^ 2 + look.Z ^ 2))
	local front = CF.Angles(0, View.Quarter(v.Yaw) * math.pi / 2, 0).LookVector
	check("the first wall stands across it " .. deg, front.X * x + front.Z * z > 0.7 * 240, front)
	local on = View.At(v):PointToObjectSpace(V3(x, 20, z))
	check("its rift is on the screen " .. deg, on.Z < 0 and math.abs(on.Y / on.Z) < math.tan(math.rad(35)) and math.abs(on.X / on.Z) < math.tan(math.rad(35)))
end
do
	local v = View.Open({}, { V3(240, 0, 0), V3(0, 0, -240) }, { Fov = 70, Aspect = 1.7 })
	local l = View.At(v).LookVector
	check("two sides: between them", l.X > 0 and l.Z < 0 and math.abs(l.X + l.Z) < 1e-3)
	v = View.Open({}, { V3(240, 0, 0), V3(0, 0, -240), V3(-240, 0, 0), V3(0, 0, 240) }, { Fov = 70, Aspect = 1.7 })
	check("four: the first one's", View.At(v).LookVector.X > 0.5)
	local some = { X = 0, Z = -1, Yaw = 0, Pitch = 0, Zoom = 1 }
	v = View.Open({}, {}, { Fov = 70, Aspect = 1.7 })
	for _ = 1, 600 do View.Move(v, some, 1 / 60) end
	check("it goes no farther than this", math.sqrt(v.X ^ 2 + v.Z ^ 2) < 115.01 and v.Z < -114, v.Z)
	for _ = 1, 60 do View.Move(v, { X = 0, Z = 0, Yaw = 0, Pitch = 1, Zoom = 1.2 }, 1 / 60) end
	check("never over the top, never too far", v.Pitch > -math.pi / 2 and v.Zoom <= 150.01, v.Zoom)
	local a, b = View.Open({}, {}, { Fov = 70, Aspect = 1.7 }), View.Open({}, {}, { Fov = 70, Aspect = 1.7 })
	for _ = 1, 120 do View.Move(a, { X = 1, Z = -1, Yaw = 0.01, Pitch = 0, Zoom = 1 }, 1 / 60) end
	for _ = 1, 40 do View.Move(b, { X = 1, Z = -1, Yaw = 0.03, Pitch = 0, Zoom = 1 }, 1 / 20) end
	check("the same at 60 and at 20 frames a second", (V3(a.X, 0, a.Z) - V3(b.X, 0, b.Z)).Magnitude < 4, (V3(a.X, 0, a.Z) - V3(b.X, 0, b.Z)).Magnitude)
end

---------------------------------------------------------------- the first time: nothing stands
C.Rifts({ V3(0, 0, 240) })
local function spot(name) -- where the ghost's middle is
	local f = W.Workspace:FindFirstChild("ClientBuild")
	local m = f and f:FindFirstChild("Castle") and f.Castle:FindFirstChild(name)
	local lo, hi
	for _, p in ipairs(m and m:GetChildren() or {}) do
		if p:IsA("BasePart") then
			lo = lo and lo:Min(p.CFrame.Position) or p.CFrame.Position
			hi = hi and hi:Max(p.CFrame.Position) or p.CFrame.Position
		end
	end
	return lo and (lo + hi) / 2
end
local function arrows()
	local n = 0
	for _, p in ipairs(W.Workspace.ClientBuild.Castle:GetChildren()) do if p.Name == "Side" then n += 1 end end
	return n
end
local function part(shape, x, z, level, turn)
	local ok, why = S.CS:Row(C.Me, { { Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0 } })
	S.flush()
	C.Step(0.05)
	assert(ok, why)
end
local function near(a, b, by) return (a - b).Magnitude < (by or 0.05) end

C.Look(V3(4, 12, 44), V3(0, 4, 20))
UIS.At = V2(size.X * 0.6, size.Y - 20) -- (on the STRUCTURES button, where one has just pressed)
cam.CameraType = Enum.CameraType.Custom
C.Step(0.1)
local home = cam.CFrame
Screen.Open()
C.Step()
check("the camera sets out from where it is", near(cam.CFrame.Position, home.Position, 1.5) and cam.CameraType == Enum.CameraType.Scriptable, cam.CFrame.Position)
C.Step(0.1)
local at = spot("Good")
check("the first part hangs in the middle at once, green", at and math.abs(at.X) < 5 and math.abs(at.Z) < 5, at)
C.Step(0.6)
local p, on = cam:WorldToViewportPoint(V3(0, 5, 0))
check("the middle is in the middle", on and math.abs(p.X - size.X / 2) < 20 and math.abs(p.Y - size.Y / 2) < size.Y * 0.12, p)
p, on = cam:WorldToViewportPoint(V3(0, 10, 240))
check("the open rift is on the screen, over it", on and p.Y < size.Y * 0.35 and math.abs(p.X - size.X / 2) < 20, p)
check("red arrows run in from there", arrows() > 8)
local best, dim = 0, 1
for _, a in ipairs(W.Workspace.ClientBuild.Castle:GetChildren()) do if a.Name == "Side" then check("before that side", a.Position.Z > 60 and a.Position.Z < 106 and math.abs(a.Position.X) < 10 and a.Position.Y < 1) end end
check("a pin stays on it", C.Find("Side1") ~= nil)
C.Step(8)
check("as long as one builds", C.Find("Side1") ~= nil)
check("the character waits", C.Moved == V3() and C.Jumps == false)
at = spot("Good")
check("the wall is still there", at and math.abs(at.X) < 5)
if touch then C.Press("Tick") else C.PointAt(size.X / 2, size.Y * 0.5) C.Step(0.2) C.Click() end
C.Step(0.5)
check("one press and it stands", S.CS:State() and next(S.CS:State().Plan.Parts) ~= nil)
if touch then
	at = spot("Good")
	check("the next one hangs on at its right end", at and math.abs(math.abs(at.X) - 18) < 3 and math.abs(at.Z) < 1, at)
	C.Press("Tick")
	C.Step(0.6)
	at = spot("Good")
	check("the tick alone builds a row", at and math.abs(math.abs(at.X) - 36) < 5 and math.abs(at.Z) < 1, at)
	S.CS:Undo(C.Me)
	S.flush()
	C.Step(0.5)
end

---------------------------------------------------------------- it flies, turns, zooms
local function mid() return (cam.CFrame.Position + cam.CFrame.LookVector * 1).Unit end
local was = cam.CFrame
C.Walk = V3(0, 0, -1)
C.Step(0.5)
C.Walk = V3()
C.Step(0.6)
local moved = cam.CFrame.Position - was.Position
check("on: towards the monsters", moved.Z > 12 and math.abs(moved.X) < 0.5 and math.abs(moved.Y) < 0.5, moved)
was = cam.CFrame
C.Step(0.3)
check("it stands still again", near(cam.CFrame.Position, was.Position, 0.05))
local far = View.Open({}, {}, { Fov = 70, Aspect = 1.7 }).Zoom
if touch then
	local f = { Position = V3(500, 150, 0) }
	UIS.TouchStarted:Fire(f, false)
	f.Position = V3(560, 150, 0)
	UIS.TouchMoved:Fire(f, false)
	C.Step(0.1)
	check("a finger turns it", cam.CFrame.LookVector.X ~= was.LookVector.X and near(V3(0, cam.CFrame.Y, 0), V3(0, was.Y, 0), 0.05))
	local g = { Position = V3(600, 150, 0) }
	UIS.TouchStarted:Fire(g, false)
	local y = cam.CFrame.Y
	g.Position = V3(760, 150, 0)
	UIS.TouchMoved:Fire(g, false)
	C.Step(0.5)
	check("two apart: nearer", cam.CFrame.Y < y - 5, cam.CFrame.Y)
	UIS.TouchEnded:Fire(f, false)
	UIS.TouchEnded:Fire(g, false)
	local s = { Position = V3(100, 300, 0) }
	UIS.TouchStarted:Fire(s, true)
	was = cam.CFrame
	s.Position = V3(140, 260, 0)
	UIS.TouchMoved:Fire(s, false)
	C.Step(0.1)
	check("the one on the thumb stick doesn't", near(cam.CFrame.LookVector, was.LookVector, 0.001))
else
	local b = { UserInputType = Enum.UserInputType.MouseButton2 }
	UIS.InputBegan:Fire(b, false)
	check("the mouse is held while it turns", UIS.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition)
	UIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = V3(), Delta = V3(120, 0, 0) }, false)
	C.Step(0.05)
	UIS.InputEnded:Fire(b, false)
	C.Step(0.05)
	check("the right button turns it", cam.CFrame.LookVector.X ~= was.LookVector.X and near(V3(0, cam.CFrame.Y, 0), V3(0, was.Y, 0), 0.05) and UIS.MouseBehavior == Enum.MouseBehavior.Default)
	check("and what one holds stays in the hand", C.Find("ShapeName") ~= nil)
	local y = cam.CFrame.Y
	UIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseWheel, Position = V3(0, 0, 1) }, false)
	C.Step(0.5)
	check("the wheel: nearer", cam.CFrame.Y < y - 3, cam.CFrame.Y)
	C.Right()
	check("a short right click puts it away", C.Find("ShapeName") == nil)
	Screen.Hold("Wall")
	W.UIS.PreferredInput = Enum.PreferredInput.Gamepad
	C.Pad = { { KeyCode = Enum.KeyCode.Thumbstick2, Position = V3(1, 0, 0) } }
	was = cam.CFrame
	C.Step(0.2)
	C.Pad = nil
	check("the right stick turns it", (cam.CFrame.LookVector - was.LookVector).Magnitude > 0.2)
	y = cam.CFrame.Y
	UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonR3, UserInputType = Enum.UserInputType.Gamepad1 }, false)
	C.Step(0.5)
	check("pressed: farther, then near again", cam.CFrame.Y > y + 5)
	W.UIS.PreferredInput = Enum.PreferredInput.KeyboardAndMouse
end

---------------------------------------------------------------- on foot and back; closed; opened again
local up = cam.CFrame
if touch then C.Press("View") else C.Key("V") end
C.Step(0.1)
check("on its way down", cam.CameraType == Enum.CameraType.Scriptable and not near(cam.CFrame.Position, up.Position))
C.Step(0.4)
check("the camera is back where it was, and Roblox's again", cam.CameraType == Enum.CameraType.Custom and near(cam.CFrame.Position, home.Position) and near(cam.CFrame.LookVector, home.LookVector, 0.01), cam.CFrame.Position)
check("one can jump again, not on a phone (the tick is there)", C.Jumps == not touch)
C.Press("View")
C.Step(0.6)
check("and up to the same spot", near(cam.CFrame.Position, up.Position, 0.1), cam.CFrame.Position)
C.Body.CFrame = C.Body.CFrame + V3(5, 0, 0)
Screen.Close()
C.Step(0.6)
check("closed: back over the character, where it is now", cam.CameraType == Enum.CameraType.Custom and near(cam.CFrame.Position, home.Position + V3(5, 0, 0)), cam.CFrame.Position)
check("no arrows, no pin", arrows() == 0 and C.Find("Side1") == nil and C.Jumps)
Screen.Open()
C.Step(0.6)
check("opened again: where one was", near(cam.CFrame.Position, up.Position, 0.1))
Screen.Close()
C.Step(0.1)
Screen.Open()
C.Step(0.7)
Screen.Close()
C.Step(0.6)
check("in a hurry: still where it began", near(cam.CFrame.Position, home.Position + V3(5, 0, 0)), cam.CFrame.Position)

---------------------------------------------------------------- a cutscene; dying; the run over
Screen.Open()
C.Step(0.6)
W.Player:SetAttribute("CutsceneUp", true)
local film = CF.new(1, 2, 3)
cam.CFrame = film
C.Step(0.3)
check("a cutscene has the camera", near(cam.CFrame.Position, film.Position))
Screen.Close()
C.Step(0.3)
check("closed meanwhile: it isn't taken away from it", near(cam.CFrame.Position, film.Position))
W.Player:SetAttribute("CutsceneUp", false)
C.Step(0.3)
check("after it: Roblox's camera", cam.CameraType == Enum.CameraType.Custom)
cam.CFrame = home
Screen.Open()
C.Step(0.6)
S.State:SetAttribute("State", "GameOver")
C.Step(0.05)
check("the run is over: the camera is free at once", not Screen.IsOpen() and cam.CameraType == Enum.CameraType.Custom)
S.State:SetAttribute("State", "Intermission")
C.Step(0.1)

---------------------------------------------------------------- in a fight
local function wave(live)
	S.State:SetAttribute("State", live and "Wave" or "Intermission")
	S.State:SetAttribute("WaveLive", live)
	C.Step(0.1)
end
wave(true)
Screen.Open()
C.Step(0.3)
check("in a fight it opens on foot", cam.CameraType == Enum.CameraType.Custom)
C.Press("View")
C.Step(0.6)
check("one can go up", Camera.On())
C.Hum.Health = 80
C.Step(0.6)
check("bitten: back to yourself", not Camera.On() and cam.CameraType == Enum.CameraType.Custom and Screen.IsOpen())
wave(false)
Screen.Close()
C.Step(0.6)
Screen.Open()
C.Step(0.6)
check("between waves from above again", Camera.On())

---------------------------------------------------------------- floors
part("Room", 0, 20)
part("Room", 0, 20, 1)
part("TowerSquare", 12, 20)
C.Step(0.3)
local function faded()
	local list = {}
	for _, m in ipairs(W.Workspace.Placed:GetChildren()) do if m:GetAttribute("Fade") then table.insert(list, m) end end
	return list
end
Screen.Hold(nil)
check("all floors: everything is whole", #faded() == 0)
C.Press("Up")
C.Step(0.3)
local list = faded()
check("the ground floor: what is over it is see-through", #list == 1 and list[1]:GetAttribute("PartLevel") == 1 and math.abs(list[1].PrimaryPart.LocalTransparencyModifier - 0.88) < 1e-6, #list)
local top
for id, q in pairs(S.CS:State().Plan.Parts) do if q.Level == 1 then top = id end end
local x, y, z = Grid.Centre(S.CS:State().Plan.Parts[top])
Screen.Hold("Wall")
local ray = (V3(x, y, z) - cam.CFrame.Position)
C.Step(0.2)
C.Press("Up")
C.Step(0.3)
check("one up: whole again", #faded() == 0)
C.Press("Down")
C.Step(0.1)
Screen.Close()
C.Step(0.4)
check("closed: whole again", #faded() == 0)
-- flown right into the tower
Screen.Open()
C.Step(0.6)
do
	local tx, ty, tz = Grid.Centre({ Shape = "TowerSquare", X = 12, Z = 20, Level = 0, Turn = 0 })
	local to = V3(tx, ty, tz)
	local v = { X = 0, Y = 4, Z = 0, Yaw = 0, Pitch = 0, Zoom = 14, Want = 14, VX = 0, VZ = 0 }
	v.X, v.Y, v.Z = tx, ty, tz - 14
	Screen.View(false)
	C.Step(0.6)
	Camera.Enter(v)
	C.Step(1)
	check("the camera is in it", near(cam.CFrame.Position, to, 3), cam.CFrame.Position)
	list = faded()
	check("what the camera has flown into is see-through", #list == 1 and list[1]:GetAttribute("Shape") == "TowerSquare", #list)
	Screen.Close()
	C.Step(0.6)
	check("and whole again after", #faded() == 0)
end
for _, m in ipairs(W.Workspace.Placed:GetChildren()) do for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then check("no part stays see-through", false, m.Name) end end end
C.Step(0.5)
check("no warnings", #W.Warns == 0, W.Warns[1])
print(checks .. " checks, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
