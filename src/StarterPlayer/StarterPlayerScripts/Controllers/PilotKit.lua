-- PilotKit: you on a turret that is played its own way (user request 2026-12-31: "each turret has a different way the player pilots it";
-- contract: docs/design-review/piloting/PLAN.md, numbers: Data.Piloting and the turret's Act.Pilot). ManningController gets you on and
-- off (D27) and hands over to this when the turret has a way: Controllers.TurretPilots.<Id>. This has the camera, the pointer (mouse, thumb,
-- sticks, A / D), the button, the sending (Services.PilotService) and the screen (PilotHud); the way says what they mean.
--
-- A way: { Start(k), Step(k, dt) -> camera CFrame, field of view, the point that must stay in sight; Press(k), Release(k, held), Stop(k),
--   Since(k) -> seconds (when a press is about a moment: how long ago what you see began; the server's Press gets it),
--   On = { <Show message> = fn(k, args...) } }   On gets the server's messages for this turret first; true = "I have shown that already"
-- What it works with, k (a way keeps its own things in it too, but not under the kit's names: see k = setmetatable below):
--   k.S, k.Show        the turret's stage (TurretFx.Stage) and its show module; k.A, k.P = Item.Act and Act.Pilot; k.Foot, k.Scale
--   k.Yaw, k.Pitch     where you look (radians; Pitch 0 = level); k.Lever = -1 to 1; k.X, k.Y = the pointer the server gets:
--                      Yaw and Lever set it by themselves, for Pointer = "Point" the way says k:Point(x, z) (studs from its foot)
--   k.Held, k.HeldAt   the button; k:Let() = it goes up by itself; k.Playing = you did something in the last 3 seconds
--   k.Sides            a way with two buttons (Act.Pilot.Keys.Left and Right): { left down?, right down? }; Press(k, side), Release(k, held, side),
--                      Since(k, side) get the side: 1 = left, 2 = right; k:Let(side)
--   k.Skill            how good you are (0 to 1, the server's); k.Now = server time of this frame; k.Range = the turret's, in studs
--   k:Do(name, ...)    plays the show's own handler here and now, before the server knows
--   k:Kick(pitch, roll, back)  a blow to the camera (degrees, degrees, studs); k:Punch(degrees) the lens, wider; both die down
--   k:Cut(seconds)     the camera goes over from where it is to what Step says from now on in so many seconds
--   k:Aim(point)       the gun turns there with your hand, not a moment later when the server says so
--   k:Label(text, tap) the button does something else now ("JUMP" instead of "SNAP"; tap = a tap, though Keys.Hold; "Up": what letting go does); nil: Act.Pilot.Keys.Button again
--   k:Word(text, colour, big, at)  at = a point of the world it hangs over (nil: where the way has room for its words); k:Sound(name, { Volume, Speed }), k:Buzz(name)
--   k:Meter(value, from, to, at)  something to keep in balance: an upright gauge beside at, gold from from to to (0 to 1); nil: away
--   k:Monsters()       those there are now: { { Position, R }, ... } (10 times a second); k:Wall(x, y, z, dx, dz, max, r) -> studs, normal
--   k:Count(at, r)     how many of them are within r studs of a point of the ground
--   k:Over(CAM)        the usual view: from behind and over the turret (Camera Back, Up, Side), looking where Yaw and Pitch say -> its CFrame,
--                      and the place on the ground in the middle of it, never past the turret's range (also k.Spot)
--   k:Lane(CAM, back)  another one, for what goes straight out: along Yaw, looking down at the lane CAM.Ahead studs out, however high it stands
--   k.Far              these views (and PilotAim's) are tilted and zoomed to fill the picture from the turret, just over the gauge, to the crowd round this
--                      point (Data.Piloting.Camera.Fill; fov = the widest); a way that has a camera of its own sets it, or nil after one of them: as it says
--   k.Round            (a way sets it) so many studs round k.Spot have to be in the picture (a big ring you play with), over the gauge
--   k.Turning          the server has made it somebody else (below): this way hears nothing any more, it only draws until that one is there
--   k.Also             (a way sets it) a second place that mustn't slip under the gauge or out of these views, however near its wall it lies
-- A turret that becomes another one (the Copycat; Services.PilotService Become, attributes PilotAs and PilotFrom): once TurretFx.Copies has put the picture
-- up, a new k with that one's way, stage and keys takes over, and GET OFF takes you back to choosing (PilotKit.Back) before it gets you off.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")

local Cfg = require(RS.Shared.Data.Piloting)
local PilotMath = require(RS.Shared.Util.PilotMath)
local ActPath = require(RS.Shared.Util.ActPath)
local UIKit = require(script.Parent.UIKit)
local PilotHud = require(script.Parent.PilotHud)
local SightShade = require(script.Parent.SightShade)
local TurretAimController = require(script.Parent.TurretAimController)
local TurretShowController = require(script.Parent.TurretShowController)
local Copies = require(script.Parent.TurretFx.Copies)
local CameraShakeController = require(script.Parent.CameraShakeController)
local AudioController = require(script.Parent.AudioController)
local HapticController = require(script.Parent.HapticController)

local PilotKit = {}
local Kit = {}
Kit.__index = Kit

local player = Players.LocalPlayer
local CAM, SEND = Cfg.Camera, Cfg.Send
local C = UIKit.T.Color
local cur = nil      -- the k of the turret you are on
local out = 0        -- bumps when the camera on its way back has to stop
local remotes = {}

local function menuOpen() return player:GetAttribute("MenuOpen") == true end
local function cutsceneUp() return player:GetAttribute("CutsceneUp") == true end

-- a call into a way: an error is written once and stops nothing
local told = {}
local function safe(k, what: string, fn, ...)
	if not fn then return nil end
	local r = table.pack(pcall(fn, ...))
	if r[1] then return table.unpack(r, 2, r.n) end
	local key = k.Item.Id .. " " .. what
	if not told[key] then
		told[key] = true
		warn("[PilotKit] " .. key .. ": " .. tostring(r[2]))
	end
	return nil
end

---------------------------------------------------------------- hands
local drags = {}  -- [touch] = where it was last
local moved = { X = 0, Y = 0 } -- pixels thumbs were dragged since the last frame
local sticks = { [Enum.KeyCode.Thumbstick1] = Vector3.zero, [Enum.KeyCode.Thumbstick2] = Vector3.zero }

local function letGo()
	table.clear(drags)
	moved.X, moved.Y = 0, 0
end

-- a finger that points: anywhere but on a button or the walking stick, or on the round button itself
function PilotKit.Drag(input)
	if cur then drags[input] = input.Position end
end

local function push(v: number): number
	local a = math.abs(v)
	if a < CAM.DeadZone then return 0 end
	return math.sign(v) * ((a - CAM.DeadZone) / (1 - CAM.DeadZone)) ^ 1.4
end

-- how far something that turns was turned this frame: radians to the right and up; and the lever
function Kit:_hands(dt: number)
	local free = not menuOpen() and not cutsceneUp()
	if UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		UIS.MouseBehavior = free and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	end
	local mouse = UIS:GetMouseDelta()
	local dx, dy = moved.X, moved.Y
	moved.X, moved.Y = 0, 0
	if not free then return end
	-- A / D and the arrow keys, either stick, the thumb stick on a phone (that one only the character knows of)
	local side = 0
	if not self.Two then -- (with two buttons those are the buttons)
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then side -= 1 end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then side += 1 end
	end
	local s1, s2 = sticks[Enum.KeyCode.Thumbstick1], sticks[Enum.KeyCode.Thumbstick2]
	local stick = push(math.abs(s1.X) > math.abs(s2.X) and s1.X or s2.X)
	if side == 0 and stick == 0 and UIS.PreferredInput == Enum.PreferredInput.Touch and self.Hum.MoveDirection.Magnitude > 0.05 then
		stick = push(workspace.CurrentCamera.CFrame.RightVector:Dot(self.Hum.MoveDirection))
	end
	local right = mouse.X * CAM.Mouse + dx * CAM.Touch + (side * CAM.Keys + stick * CAM.Stick) * dt
	local up = -(mouse.Y * CAM.Mouse + dy * CAM.Touch) * CAM.Pitch + push(s2.Y) * CAM.Stick * 0.6 * dt
	self.Yaw = PilotMath.Wrap(self.Yaw - right)
	self.Pitch = math.clamp(self.Pitch + up, math.rad(self.P.Camera.Low or -80), math.rad(self.P.Camera.High or 60))
	if side ~= 0 then
		self.Lever = side
	elseif stick ~= 0 then
		self.Lever = stick
	else
		self.Lever = math.clamp(self.Lever + mouse.X / CAM.LeverMouse + dx / CAM.LeverTouch, -1, 1)
	end
end

---------------------------------------------------------------- what the server hears
function Kit:_number(): number
	self.N += 1
	return self.N
end

local function apart(kind: string, x: number, y: number, x2: number, y2: number): number
	if kind == "Yaw" then return math.abs(PilotMath.Wrap(x - x2)) end
	return math.sqrt((x - x2) ^ 2 + (y - y2) ^ 2)
end

-- the pointer goes out when it moved, 20 times a second at most; a lever that went over at once. It is said twice more after that: a
-- message of this kind can get lost.
function Kit:_send(now: number)
	if self.Turning then return end
	local kind = self.P.Pointer
	if not self.SentX then self.SentX, self.SentY = self.X, self.Y end -- (a place on the ground: where it was before you did anything)
	local far = apart(kind, self.X, self.Y, self.SentX, self.SentY)
	local over = self.P.Over
	local crossed = over and (self.X > over) ~= (self.SentX > over) or over and (self.X < -over) ~= (self.SentX < -over)
	if far >= SEND.Moved[kind] then
		if not crossed and now - self.SentAt < 1 / SEND.Hz then return end
		self.Again, self.MovedAt = 2, now
	elseif self.Again <= 0 or now - self.SentAt < 2 / SEND.Hz then
		return
	else
		self.Again -= 1
	end
	self.SentX, self.SentY, self.SentAt = self.X, self.Y, now
	if remotes.ManPilot then remotes.ManPilot:FireServer(self:_number(), self.X, self.Y) end
end

function Kit:_button(down: boolean, held: number?, side: number?)
	if self.Turning then return end
	self.MovedAt = os.clock()
	self.SentX, self.SentY = self.X, self.Y
	if remotes.ManButton then remotes.ManButton:FireServer(down, self:_number(), self.X, self.Y, held, side) end
end

-- the button goes up (you let go, a menu opened, or the way says so); with two: that one, or both
function Kit:Let(side: number?)
	if self.Two then
		for i = 1, 2 do
			if self.Sides[i] and (side == nil or side == i) then
				self.Sides[i] = false
				self.Held = self.Sides[1] or self.Sides[2]
				local held = os.clock() - self.DownAt[i]
				self:_button(false, held, i)
				PilotHud.Press(false, i)
				safe(self, "Release", self.Way.Release, self, held, i)
			end
		end
		return
	end
	if not self.Held then return end
	self.Held = false
	local held = os.clock() - self.HeldAt
	self:_button(false, held)
	PilotHud.Press(false)
	safe(self, "Release", self.Way.Release, self, held)
end

-- ManningController: click, R2 or the round button. Answers in this very frame. side: a way with two buttons (nil: the left one)
function PilotKit.Button(down: boolean, side: number?)
	local k = cur
	if not k or k.Turning then return end
	if k.Two then side = side or 1 else side = nil end
	if not k.Two and not k.P.Keys.Button then return end
	if not down then
		k:Let(side)
	elseif not (k.Two and k.Sides[side] or not k.Two and k.Held) and not menuOpen() and not cutsceneUp() then
		k.Held, k.HeldAt = true, os.clock()
		if side then k.Sides[side], k.DownAt[side] = true, k.HeldAt end
		k:_button(true, safe(k, "Since", k.Way.Since, k, side), side)
		PilotHud.Press(true, side)
		safe(k, "Press", k.Way.Press, k, side)
	end
end

-- two buttons: these keys go before ManningController's own (a click is the left one, not both)
local SIDES = {
	[Enum.UserInputType.MouseButton1] = 1, [Enum.KeyCode.A] = 1, [Enum.KeyCode.Left] = 1, [Enum.KeyCode.ButtonL2] = 1, [Enum.KeyCode.ButtonL1] = 1,
	[Enum.UserInputType.MouseButton2] = 2, [Enum.KeyCode.D] = 2, [Enum.KeyCode.Right] = 2, [Enum.KeyCode.ButtonR2] = 2, [Enum.KeyCode.ButtonR1] = 2,
}
local function onTwo(_, state, input)
	local side = input and (SIDES[input.KeyCode] or SIDES[input.UserInputType])
	if not cur or not side then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then
		if menuOpen() then return Enum.ContextActionResult.Pass end
		PilotKit.Button(true, side)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		PilotKit.Button(false, side)
	end
	return Enum.ContextActionResult.Sink
end
local function bindTwo(on: boolean)
	if not on then
		CAS:UnbindAction("PilotTwo")
		return
	end
	local keys = {}
	for key in pairs(SIDES) do table.insert(keys, key) end
	CAS:BindActionAtPriority("PilotTwo", onTwo, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(keys))
end
-- a thumb on a phone: the half of the screen it comes down on
local thumbs = {} -- [touch] = side
local function thumbDown(input, side: number?)
	thumbs[input] = side or (input.Position.X < workspace.CurrentCamera.ViewportSize.X / 2 and 1 or 2)
	PilotKit.Button(true, thumbs[input])
end

---------------------------------------------------------------- what a way calls
function Kit:Point(x: number, z: number)
	self.X, self.Y = x, z
end

function Kit:Do(name: string, ...)
	local s = self.S
	s.At = workspace:GetServerTimeNow()
	safe(self, "Do " .. name, s.Show.On[name], s, ...)
end

function Kit:Kick(pitch: number?, roll: number?, back: number?)
	if player:GetAttribute("CameraShakeOn") == false then return end
	self.KickP += pitch or 0
	self.KickR += roll or 0
	self.KickZ += back or 0
end

function Kit:Punch(degrees: number)
	self.Wide += degrees
end

function Kit:Cut(seconds: number)
	self.LookAt, self.RaiseNow, self.FillNow = 0, true, true
	self.From, self.FromFov, self.FromAt, self.FromFor = self.Last, self.LastFov, os.clock(), seconds
end

function Kit:Aim(point: Vector3)
	TurretAimController.SetManned(self.Model, point)
	TurretAimController.PoseNow(self.Model, self.Dt)
end

-- a gauge beside a point of the world: value 0 to 1, gold from `from` to `to`; nil: away
function Kit:Meter(value: number?, from: number?, to: number?, at: Vector3?)
	PilotHud.Meter(value, from, to, at)
end

function Kit:Word(text: string, colour, big: boolean?, at: Vector3?)
	PilotHud.Word(text, colour or C.Gold, big, at)
end

function Kit:Label(text: string?, tap: (boolean | string)?)
	PilotHud.Label(text, tap)
end

function Kit:Sound(name: string, o)
	AudioController.Play(name, o)
end

function Kit:Buzz(name: string)
	HapticController.Play(name)
end

function Kit:Monsters()
	local now = os.clock()
	if now - self.ListAt < 0.1 then return self.List end
	self.ListAt = now
	table.clear(self.List)
	local folder = workspace:FindFirstChild("Enemies")
	for _, m in ipairs(folder and folder:GetChildren() or self.List) do
		local root = m:IsA("Model") and m.PrimaryPart
		if root and (tonumber(m:GetAttribute("Health")) or 1) > 0 then
			table.insert(self.List, { Position = root.Position, R = tonumber(m:GetAttribute("Radius")) or 2, Model = m })
		end
	end
	return self.List
end

function Kit:Count(at: Vector3, r: number): number
	local n = 0
	for _, m in ipairs(self:Monsters()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		if dx * dx + dz * dz <= (r + m.R) ^ 2 then n += 1 end
	end
	return n
end

function Kit:Over(view): (CFrame, Vector3)
	local foot, k = self.Foot, self.Scale
	local dir = PilotMath.Dir(self.Yaw)
	local eye = foot - dir * (view.Back * k) + Vector3.new(-dir.Z, 0, dir.X) * ((view.Side or 0) * k) + Vector3.new(0, view.Up * k, 0)
	local cf = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(self.Pitch, 0, 0)).Rotation + eye
	local look = cf.LookVector
	local x, z = look.X * 1e3, look.Z * 1e3
	if look.Y < -0.01 then
		local far = (eye.Y - (self.Spot and self.Spot.Y or self.S:Ground(foot.X, foot.Z).Y)) / -look.Y
		x, z = eye.X + look.X * far - foot.X, eye.Z + look.Z * far - foot.Z
	end
	local far = math.sqrt(x * x + z * z)
	if far > self.Range then x, z = x * self.Range / far, z * self.Range / far end
	self.Spot = self.S:Ground(foot.X + x, foot.Z + z)
	self.Far = self.Spot
	return cf, self.Spot
end

function Kit:Lane(view, back: number?): CFrame
	local foot, k, dir = self.Foot, self.Scale, PilotMath.Dir(self.Yaw)
	local side = Vector3.new(-dir.Z, 0, dir.X) * ((view.Side or 0) * k)
	local far = foot + dir * view.Ahead + side * 0.3
	local eye = foot - dir * ((view.Back + (back or 0)) * k) + side + Vector3.new(0, view.Up * k, 0)
	self.Far = self.S:Ground(far.X, far.Z)
	return CFrame.lookAt(eye, self.S:Ground(far.X, far.Z)) * CFrame.Angles((self.Pitch - math.rad(-24)) * 0.5, 0, 0)
end

function Kit:Wall(x: number, y: number, z: number, dx: number, dz: number, max: number, r: number): (number?, number?, number?)
	local best, bx, bz = nil, nil, nil
	for _, piece in ipairs((SightShade.Pieces())) do
		local d, nx, nz = ActPath.Ray(piece.Boxes, x, y, z, dx, dz, best or max, r)
		if d then best, bx, bz = d, nx, nz end
	end
	return best, bx, bz
end

---------------------------------------------------------------- the camera
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

function Kit:_through()
	local list = { self.Model, self.Home.C.Model }
	for _, m in ipairs(self.Building) do table.insert(list, m) end -- (the building under you is see-through, as when manning)
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list, p.Character) end end
	for _, name in ipairs({ "Enemies", "DyingEnemies", "ClientFx", "MonsterFx" }) do
		local f = workspace:FindFirstChild(name)
		if f then table.insert(list, f) end
	end
	rayParams.FilterDescendantsInstances = list
end

-- something between the camera and what it looks at: it goes up over it (and only when that doesn't help, nearer)
-- (looked from a little over it: what lies on the grass is not hidden by the grass it lies on)
local LIFT = Vector3.new(0, 2, 0)
function Kit:_clear(cf: CFrame, focus: Vector3, now: number, dt: number): CFrame
	local off = cf.Position - focus
	local far = off.Magnitude
	if far < 1 then return cf end
	local flat = Vector3.new(off.X, 0, off.Z)
	local axis = flat.Magnitude > 0.1 and Vector3.yAxis:Cross(flat.Unit) or Vector3.xAxis
	local function up(k: number): Vector3
		local steep = math.asin(math.clamp(off.Y / far, -1, 1))
		local a = math.min(math.rad(CAM.RaiseDeg) * k, math.rad(84) - steep)
		return CFrame.fromAxisAngle(axis, -math.max(a, 0)) * off
	end
	if now >= self.LookAt then
		self.LookAt = now + 0.08
		self:_through()
		self.RaiseTo, self.Shut = CAM.RaiseSteps, true
		for i = 0, CAM.RaiseSteps do
			if not workspace:Raycast(focus + LIFT, up(i) - LIFT, rayParams) then
				self.RaiseTo, self.Shut = i, false
				break
			end
		end
	end
	self.Raise += (self.RaiseTo - self.Raise) * (self.RaiseNow and 1 or math.min(dt * CAM.RaiseSpeed, 1))
	if self.Raise < 0.01 and self.RaiseTo == 0 then
		self.RaiseNow, self.Nearer = false, 1
		return cf
	end
	local way = up(self.Raise)
	local hit = workspace:Raycast(focus + LIFT, way - LIFT, rayParams)
	-- (nearer: softly, and not while it is still on its way up over it: it would drop onto what you play with and climb out again)
	local want = hit and self.Shut and math.clamp((hit.Distance - CAM.Wall) / way.Magnitude, 1.5 / way.Magnitude, 1) or 1
	local was = self.Nearer or 1
	self.Nearer = self.RaiseNow and want or was + (want - was) * math.min(dt * CAM.RaiseSpeed, 1)
	self.RaiseNow = false
	way *= self.Nearer
	-- (from higher up it looks nearer, so what it is about stays in the middle)
	local at = cf.Position + cf.LookVector * far * 1.3
	return CFrame.lookAt(focus + way, at:Lerp(focus, 0.7 * self.Raise / CAM.RaiseSteps))
end

-- One of the usual views (they say where they look in k.Far): tilted and zoomed so that the turret stands just over the gauge and the crowd reaches up
-- to the top of the picture. An angle up from the middle of the picture goes down by as much as the camera is tilted up, so there is one tilt and one
-- zoom that put both where they belong.
function Kit:_fill(cf: CFrame, fov: number, far: Vector3, size: Vector2, dt: number): (number, number)
	local F, foot = CAM.Fill, self.Foot
	local out = Vector3.new(far.X - foot.X, 0, far.Z - foot.Z)
	local dir = out.Magnitude > 1 and out.Unit or PilotMath.Dir(self.Yaw)
	local function up(p: Vector3): number
		local at = cf:PointToObjectSpace(p)
		return math.atan2(at.Y, math.max(-at.Z, 0.1))
	end
	local low = up(foot - dir * F.Front * self.Scale)
	local near = self.Also and math.min(up(self.Also - dir * F.Front), up((self.Spot or far) - dir * F.Front)) -- (at the foot of its wall: lower than itself)
	local round = self.Round and self.Spot and up(self.Spot - dir * self.Round)
	if round then near = math.min(near or round, round) end
	if near then low = math.min(low, near) end
	local high = math.max(up(far + dir * F.Beyond + Vector3.new(0, F.Head, 0)), up(foot + Vector3.new(0, self.Hitbox.Size.Y * 1.25, 0)))
	local small = size.Y < CAM.SmallScreen
	local a = 2 * ((PilotHud.Top() or size.Y * 0.7) - (small and F.GapSmall or F.Gap)) / size.Y - 1
	local b = 1 - 2 * (small and F.TopSmall or F.Top)
	local least, most = math.tan(math.rad(F.FovMin) / 2), math.tan(math.rad(fov + (small and F.WiderSmall or F.Wider)) / 2)
	for _ = 1, 12 do
		local t = (least + most) / 2
		if high - low > math.atan(a * t) + math.atan(b * t) then least = t else most = t end
	end
	local t = most
	local tilt = (low + math.atan(a * t) + high - math.atan(b * t)) / 2
	if near then -- (no room for all of it: the far end goes; if there still isn't, k.Also stays and not the pointer)
		tilt = math.min(tilt, near + math.atan(a * t))
		if self.Also then tilt = math.max(tilt, up(self.Also + dir * F.Front) - math.atan(b * t)) end
	end
	local k = (self.FillNow or not self.Tilted) and 1 or 1 - math.exp(-F.Follow * dt)
	self.Tilted, self.Zoomed = (self.Tilted or 0) + (tilt - (self.Tilted or 0)) * k, (self.Zoomed or 0) + (t - (self.Zoomed or 0)) * k
	return self.Tilted, math.deg(math.atan(self.Zoomed)) * 2
end

local function ease(k: number): number return k * k * (3 - 2 * k) end
local turned -- (below)

-- after the game's own camera (which goes on underneath: it takes over again from where you look when you get off)
local function step(dt: number)
	local cam = workspace.CurrentCamera
	local k = cur and turned(cur)
	if not k then return end
	if not k.Hitbox.Parent then -- (what it had become is gone, the server says in a moment what now)
		if k.Host and cam.CameraType == Enum.CameraType.Custom then cam.CFrame, cam.FieldOfView = k.Last, k.LastFov end
		return
	end
	dt = math.min(dt, 0.1)
	local now, skill = os.clock(), tonumber(k.Home.C.Model:GetAttribute("PilotSkill")) or 0
	k.Now, k.Dt = workspace:GetServerTimeNow(), dt
	k:_hands(dt)
	if k.P.Pointer == "Yaw" then k.X = k.Yaw elseif k.P.Pointer == "Lever" then k.X = k.Lever end
	k.Range = (tonumber(player:GetAttribute("ManningRange")) or k.Home.Item.Act.Range) * k.Reach
	if k.SentX and apart(k.P.Pointer, k.X, k.Y, k.SentX, k.SentY) >= SEND.Moved[k.P.Pointer] then k.MovedAt = now end
	k.Playing = now - k.MovedAt < Cfg.Idle
	k.Far = nil
	local cf, fov, focus = safe(k, "Step", k.Way.Step, k, dt)
	k:_send(now)
	local fall = math.exp(-CAM.KickBack * dt)
	k.KickP *= fall
	k.KickR *= fall
	k.KickZ *= fall
	k.Wide *= math.exp(-CAM.KickDamp * dt)
	k.Shown += (skill - k.Shown) * math.min(dt * 9, 1)
	k.Skill = skill
	PilotHud.Step(k.Shown, k.Playing, dt)
	if k.OnBuff and math.abs(k.Shown - k.Told) > 0.03 then
		k.Told = k.Shown
		k.OnBuff(PilotMath.Buff(k.Skill))
	end
	if not cf or cam.CameraType ~= Enum.CameraType.Custom or cutsceneUp() then return end
	if focus then cf = k:_clear(cf, focus, now, dt) end
	fov = fov or CAM.Fov
	local cut, share = k.FillNow, k.Far and 1 or 0 -- (from one of these views to a camera of its own and back: it goes over softly)
	k.Filled = cut and share or k.Filled + (share - k.Filled) * (1 - math.exp(-CAM.Fill.Over * dt))
	if k.Far then k.TiltTo, k.FovTo = k:_fill(cf, fov, k.Far, cam.ViewportSize, dt) end
	k.FillNow = false
	local plain = math.rad(-(cam.ViewportSize.Y < CAM.SmallScreen and CAM.TiltSmall or CAM.Tilt)) -- (up, out from under the gauge)
	cf *= CFrame.Angles(plain + ((k.TiltTo or plain) - plain) * k.Filled, 0, 0)
	fov += ((k.FovTo or fov) - fov) * k.Filled
	if k.From then
		local a = (now - k.FromAt) / k.FromFor
		if a >= 1 then k.From = nil else
			local far = (cf.Position - k.From.Position).Magnitude
			cf = k.From:Lerp(cf, ease(a)) + Vector3.new(0, math.min(far * CAM.Hop, CAM.HopMax) * math.sin(math.pi * a), 0)
			fov = k.FromFov + (fov - k.FromFov) * ease(a)
		end
	end
	k.Last, k.LastFov = cf, fov
	cam.CFrame = cf * CFrame.new(0, 0, k.KickZ) * CFrame.Angles(math.rad(k.KickP), 0, math.rad(k.KickR)) * CameraShakeController.Offset
	cam.FieldOfView = math.clamp(fov + k.Wide, 40, 105)
	PilotHud.Follow()
end

-- a turret that stands in front of what it plays with (Act.Pilot.Ghost) is see-through for its pilot, as the building under it is
local function ghost(model, a: number)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = a end
	end
end

---------------------------------------------------------------- on and off (ManningController)
-- its way, nil when it is aimed in first person like the old ones
function PilotKit.WayOf(item)
	if not (item and item.Act and item.Act.Pilot) then return nil end
	local module = script.Parent.TurretPilots:FindFirstChild(item.Id)
	if not module then return nil end
	local ok, way = pcall(require, module)
	if ok and type(way) == "table" then return way end
	warn("[PilotKit] " .. item.Id .. ": " .. tostring(way))
	return nil
end

function PilotKit.Is(model): boolean return cur ~= nil and (cur.Model == model or cur.Home.C.Model == model) end
PilotKit.Hints, PilotKit.Place = PilotHud.Hints, PilotHud.Place -- (the break began or ended; the roll bar moved)

-- a way begins. home = { C = ManningController's record of the gun, Item, Way, O } of the turret itself; was = the k before, when it has become somebody else
local function begin(home, s, item, way, was)
	local c, o, cam = home.C, home.O, workspace.CurrentCamera
	local copy = s.Model ~= c.Model
	local hb = copy and s.Hitbox or c.Hitbox
	local look = hb.CFrame.LookVector
	local turn = was and TurretAimController.YawOf(s.Model) or c.Yaw or 0
	local from = c.Model:GetAttribute("PilotFrom")
	local k = setmetatable({
		Home = home, Host = copy and c.Model or nil, Heard = from, Reach = copy and item.Stats.Range / home.Item.Stats.Range or 1,
		Model = s.Model, Hitbox = hb, Item = item, A = item.Act, P = item.Act.Pilot, Way = way, S = s, Show = s.Show, Scale = item.ModelScale or 1,
		Foot = hb.Position - Vector3.new(0, hb.Size.Y / 2, 0), Hum = c.Hum, Building = c.Building or {}, OnBuff = o.Buff,
		Yaw = PilotMath.Wrap(PilotMath.Yaw(look) + turn), Pitch = math.rad(-24), Lever = 0, X = 0, Y = 0, Held = false, HeldAt = 0,
		Two = item.Act.Pilot.Keys.Left ~= nil, Sides = { false, false }, DownAt = { 0, 0 },
		N = from or 0, MovedAt = -math.huge, SentAt = 0, Again = 0, Playing = false, Skill = was and was.Skill or 0, Shown = was and was.Shown or 0, Told = -1,
		KickP = 0, KickR = 0, KickZ = 0, Wide = 0, FillNow = true, Filled = 0, Raise = 0, RaiseTo = 0, LookAt = 0, List = {}, ListAt = 0, Now = workspace:GetServerTimeNow(),
		Last = was and was.Last or cam.CFrame, LastFov = was and was.LastFov or cam.FieldOfView, Fov = was and was.Fov or cam.FieldOfView,
		Icon = UIS.MouseIconEnabled,
	}, Kit)
	if was then k.Icon = was.Icon end
	if k.P.Pointer ~= "Point" then
		k.X = k.P.Pointer == "Yaw" and k.Yaw or 0
		k.SentX, k.SentY = k.X, 0
	end
	cur = k
	if was then moved.X, moved.Y = 0, 0 else letGo() end -- (a thumb that lies on the screen while it becomes somebody else goes on pointing)
	table.clear(thumbs)
	bindTwo(k.Two)
	k:Cut(CAM.In)
	s.Pilot = function(name, ...)
		local fn = way.On and way.On[name]
		return fn ~= nil and safe(k, "On " .. name, fn, k, ...) == true
	end
	if k.P.Ghost then ghost(k.Model, k.P.Ghost) end
	safe(k, "Start", way.Start, k)
	PilotHud.Show(k.P, o.Jump, copy and home.Item.Act.Pilot.Keys.Back or nil)
	if copy then PilotHud.Word(string.upper(item.Name), C.Gold, true) end
	return k
end

local function finish(k)
	if k.Two then bindTwo(false) end
	safe(k, "Stop", k.Way.Stop, k)
	if k.S then k.S.Pilot = nil end
	if k.P.Ghost then ghost(k.Model, 0) end
	if k.Host and k.Model.Parent then TurretAimController.SetManned(k.Model, nil) end
end

-- every frame: has the server made it somebody else? Then that one's k, as soon as its picture is up
turned = function(k)
	local home = k.Home
	local host = home.C.Model
	local from = host:GetAttribute("PilotFrom")
	if from == nil or from == k.Heard then return k end
	if k.Turning ~= from then
		k.Turning = from
		k.Held, k.Sides = false, { false, false } -- (the server has let go as well)
		PilotHud.Press(false)
	end
	local s, item, way = TurretShowController.StageOf(host), home.Item, home.Way
	local id = host:GetAttribute("PilotAs")
	if id then
		local copy = s and Copies.Of(s)
		s = copy and copy:GetAttribute("ShowId") == id and TurretShowController.StageOf(copy) or nil
		item = s and s.Item
		way = item and PilotKit.WayOf(item)
	end
	if not s or not way then return k end
	finish(k)
	return begin(home, s, item, way, k)
end

-- GET OFF on what it has become: the turret itself again, to choose another one. false: there is nothing to go back to, get off
function PilotKit.Back(): boolean
	local k = cur
	local host = k and k.Home.C.Model
	if not k or k.Leaves or not host:GetAttribute("PilotAs") or not remotes.ManButton then return false end
	k.Leaves = true -- (and the next time off, whatever the server says)
	k.N = math.max(k.N, host:GetAttribute("PilotFrom") or 0)
	remotes.ManButton:FireServer(true, k:_number(), 0, 0, nil, 0)
	return true
end

-- c = ManningController's record of the gun; o = { Jump = the phone's jump button (ManningHud.JumpRect), Buff = fn(multiplier) as it changes }
function PilotKit.On(c, item, way, o)
	local s = TurretShowController.StageOf(c.Model)
	if not s then return false end
	out += 1
	RunService:UnbindFromRenderStep("PilotOut")
	begin({ C = c, Item = item, Way = way, O = o }, s, item, way, nil)
	RunService:BindToRenderStep("Pilot", Enum.RenderPriority.Camera.Value + 2, step)
	return true
end

-- off it: your own camera comes back from where this one was
function PilotKit.Off()
	local k = cur
	if not k then return end
	cur = nil
	RunService:UnbindFromRenderStep("Pilot")
	letGo()
	finish(k)
	PilotHud.Hide()
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = k.Icon ~= false
	out += 1
	local my, t0, cam = out, os.clock(), workspace.CurrentCamera
	RunService:BindToRenderStep("PilotOut", Enum.RenderPriority.Camera.Value + 2, function()
		local a = (os.clock() - t0) / CAM.Out
		if my ~= out or a >= 1 or cam.CameraType ~= Enum.CameraType.Custom then
			RunService:UnbindFromRenderStep("PilotOut")
			if my == out then cam.FieldOfView = k.Fov end
			return
		end
		cam.CFrame = k.Last:Lerp(cam.CFrame, ease(a))
		cam.FieldOfView = k.LastFov + (k.Fov - k.LastFov) * ease(a)
	end)
end

function PilotKit.Start(handlers)
	PilotHud.Build({
		Down = function(input, side) -- (dragging on the round button points as well)
			PilotKit.Drag(input)
			if cur and cur.Two then return thumbDown(input, side) end
			PilotKit.Button(true)
			if cur then cur.Finger = input end
		end,
		GetOff = handlers.GetOff, BreakWaiting = handlers.BreakWaiting,
	})
	UIS.InputBegan:Connect(function(input, taken)
		if cur and not taken and input.UserInputType == Enum.UserInputType.Touch and not menuOpen() then
			PilotKit.Drag(input)
			if cur.Two then thumbDown(input) end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not cur then return end
		local was = drags[input]
		if was then
			local d = input.Position - was
			drags[input] = input.Position
			moved.X += d.X
			moved.Y += d.Y
		elseif sticks[input.KeyCode] then
			sticks[input.KeyCode] = input.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		drags[input] = nil
		if sticks[input.KeyCode] then sticks[input.KeyCode] = Vector3.zero end
		if thumbs[input] then
			local side = thumbs[input]
			thumbs[input] = nil
			local still = false -- (another thumb on the same side)
			for _, other in pairs(thumbs) do still = still or other == side end
			if not still then PilotKit.Button(false, side) end
		end
		if cur and cur.Finger == input then
			cur.Finger = nil
			PilotKit.Button(false)
		end
	end)
	for _, name in ipairs({ "MenuOpen", "CutsceneUp" }) do
		player:GetAttributeChangedSignal(name):Connect(function()
			if cur and (menuOpen() or cutsceneUp()) then
				letGo()
				cur:Let()
			end
		end)
	end
	task.spawn(function()
		local r = RS:WaitForChild("Remotes")
		remotes.ManPilot = r:WaitForChild("ManPilot", math.huge)
		remotes.ManButton = r:WaitForChild("ManButton", math.huge)
	end)
end

return PilotKit
