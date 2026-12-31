-- CastleCamera: the camera over the castle while one builds (helper, no Start; castle step 2, docs/design-review/castle/BUILD.md part G).
-- The keys that walk fly it over the castle, the right mouse button (a finger, the right stick) turns it, the wheel (two fingers;
-- the triggers' place is taken: the right stick pressed goes near, middle, far) zooms. The character stands where it is meanwhile. It is the
-- game's own camera only while it is on (Scriptable), and it hands it back where it took it. A cutscene comes first. The maths:
-- Util.CastleView, numbers: Data.CastleBuild.View.
--
--   Enter(view)      up, from where the camera is now; view = CastleView.Open(...) or the last one (Leave returns it)
--   Go(view)         while it is up: over to another view        Now() -> the view it has, nil: it isn't up
--   Leave(now?) -> view    back to where the camera was, over the character; now = at once
--   On()             is it up there?     Rise(y)  the height one builds at
--   Dragged()        pixels it was turned since the button went down (a short click is something else)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local V = require(Shared:WaitForChild("Data"):WaitForChild("CastleBuild")).View
local View = require(Shared:WaitForChild("Util"):WaitForChild("CastleView"))

local CastleCamera = {}
local player = Players.LocalPlayer
local NAME, FEET = "CastleCamera", "CastleCameraFeet"

local view = nil -- what it looks at while it is on
local move = nil -- on its way: { From = CFrame, Age, Back? }
local home = nil -- where the camera was, seen from the character
local conns, touches = {}, {}
local turning, dragged = nil, 0
local yaw, pitch, zoom, rise = 0, 0, 1, nil

local function root()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local controls
local function walking() -- what the keys, the thumb stick or the left stick say
	controls = controls or select(2, pcall(function() return require(player.PlayerScripts.PlayerModule):GetControls() end))
	local ok, v = pcall(function() return controls:GetMoveVector() end)
	return ok and typeof(v) == "Vector3" and v or Vector3.zero
end
local function away() return player:GetAttribute("CutsceneUp") == true end -- (it has the camera)

local function mouse(turn)
	UIS.MouseBehavior = turn and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default
end

local clear = RaycastParams.new()
clear.FilterType = Enum.RaycastFilterType.Include
clear.RespectCanCollide = true
local function free(v) -- how far it can go back before a hill or a tree
	local list = { workspace.Terrain }
	local map = workspace:FindFirstChild("Map")
	if map then table.insert(list, map) end
	clear.FilterDescendantsInstances = list
	local from = Vector3.new(v.X, v.Y, v.Z)
	local dir = View.At(v).Position - from
	local hit = workspace:Raycast(from, dir, clear)
	return hit and math.max((hit.Position - from).Magnitude - V.Clear, V.Zoom.Min) or nil
end

local function stop()
	RunService:UnbindFromRenderStep(NAME)
	RunService:UnbindFromRenderStep(FEET)
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	table.clear(touches)
	if turning then
		turning = nil
		mouse(false)
	end
	view, move = nil, nil
end

local function handBack() -- the game's camera again, from where it was
	local cam, r = workspace.CurrentCamera, root()
	stop()
	if home and r and not away() then cam.CFrame = home + r.Position end
	home = nil
	if not away() then
		if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
		return
	end
	task.spawn(function() -- (a cutscene gives back what it found: this one's)
		while away() do task.wait(0.1) end
		if not view and cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
	end)
end

local function smooth(t) return t * t * (3 - 2 * t) end
local function step(dt)
	if away() then return end
	local cam = workspace.CurrentCamera
	if move and move.Back then
		move.Age += dt
		local r = root()
		if not r or not home or move.Age >= V.Out then return handBack() end
		cam.CFrame = move.From:Lerp(home + r.Position, smooth(move.Age / V.Out))
		return
	end
	local w = walking()
	local ok, pad = pcall(UIS.GetGamepadState, UIS, Enum.UserInputType.Gamepad1)
	for _, io in ipairs(ok and type(pad) == "table" and pad or {}) do
		if io.KeyCode == Enum.KeyCode.Thumbstick2 and io.Position.Magnitude > 0.15 then
			yaw += io.Position.X * math.rad(V.Pad) * dt
			pitch -= io.Position.Y * math.rad(V.Pad) * dt
		end
	end
	View.Move(view, { X = w.X, Z = w.Z, Fast = UIS:IsKeyDown(Enum.KeyCode.LeftShift), Yaw = yaw, Pitch = pitch, Zoom = zoom, Y = rise }, dt)
	yaw, pitch, zoom = 0, 0, 1
	local cf = View.At(view, free(view))
	if move then
		move.Age += dt
		if move.Age >= V.In then move = nil else cf = move.From:Lerp(cf, smooth(move.Age / V.In)) end
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = cf
	cam.Focus = CFrame.new(view.X, view.Y, view.Z)
end

local function listen()
	local function on(signal, fn) table.insert(conns, signal:Connect(fn)) end
	on(UIS.InputBegan, function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and not processed then
			turning, dragged = input.UserInputType, 0
			mouse(true)
		elseif input.KeyCode == Enum.KeyCode.ButtonR3 then
			local to = V.Steps[1]
			for i = #V.Steps, 1, -1 do if V.Steps[i] > view.Want + 1 then to = V.Steps[i] end end
			view.Want = to
		end
	end)
	on(UIS.InputChanged, function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseMovement and turning then
			dragged += input.Delta.Magnitude
			yaw += input.Delta.X * math.rad(V.Mouse)
			pitch += input.Delta.Y * math.rad(V.Mouse)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			zoom *= V.Wheel ^ -input.Position.Z
		end
	end)
	on(UIS.InputEnded, function(input)
		if turning and input.UserInputType == turning then
			turning = nil
			mouse(false)
		end
	end)
	-- fingers: one turns, two zoom and carry it along (those on the thumb stick or a button are not among them)
	on(UIS.TouchStarted, function(input, processed)
		if not processed then touches[input] = Vector2.new(input.Position.X, input.Position.Y) end
	end)
	on(UIS.TouchMoved, function(input)
		local last = touches[input]
		if not last then return end
		local now = Vector2.new(input.Position.X, input.Position.Y)
		touches[input] = now
		local other
		for io, at in pairs(touches) do if io ~= input then other = at end end
		local d = now - last
		if not other then
			yaw += d.X * math.rad(V.Touch)
			pitch += d.Y * math.rad(V.Touch)
			return
		end
		zoom *= math.max((last - other).Magnitude, 20) / math.max((now - other).Magnitude, 20)
		local s, c, k = math.sin(view.Yaw), math.cos(view.Yaw), view.Zoom / workspace.CurrentCamera.ViewportSize.Y * 0.7
		view.X -= (d.X * c + d.Y * s) * k
		view.Z -= (d.Y * c - d.X * s) * k
	end)
	on(UIS.TouchEnded, function(input) touches[input] = nil end)
end

function CastleCamera.On() return view ~= nil and not (move and move.Back) end
function CastleCamera.Rise(y) rise = y end
function CastleCamera.Dragged() return dragged end

function CastleCamera.Enter(to)
	local cam = workspace.CurrentCamera
	if CastleCamera.On() or not cam then return end
	local r = root()
	if not view then
		if not r then return end
		home = cam.CFrame - r.Position
	end
	stop()
	view, move = to, { From = cam.CFrame, Age = 0 }
	yaw, pitch, zoom, dragged = 0, 0, 1, 0
	mouse(false)
	listen()
	cam.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep(NAME, Enum.RenderPriority.Camera.Value, step) -- (a shake comes on top of it, then the ghosts look through it)
	RunService:BindToRenderStep(FEET, Enum.RenderPriority.Input.Value + 1, function() player:Move(Vector3.zero, false) end) -- (the character stays)
end

function CastleCamera.Now() return CastleCamera.On() and view or nil end
function CastleCamera.Go(to)
	if not CastleCamera.On() then return end
	view, move = to, { From = workspace.CurrentCamera.CFrame, Age = 0 }
end

function CastleCamera.Leave(now)
	if not view then return nil end
	local was = view
	if now or away() then
		handBack()
	elseif not (move and move.Back) then
		move = { From = workspace.CurrentCamera.CFrame, Age = 0, Back = true }
		RunService:UnbindFromRenderStep(FEET)
	end
	return was
end

return CastleCamera
