--!nocheck
-- cockpit.luau: the pilot's own screen, outside Studio: the real Controllers.PilotKit, PilotHud, UIKit and TurretPilots.<Id> in the pretend client of
-- world.luau, with a mouse or a thumb that a robot moves. film.luau draws what it sees, pilot_tests.luau checks what it does.
--   local Cockpit = require("./cockpit")
--   Cockpit.Open(W, { Size = Vector2, Touch = true })      before W.Start (and before Replay): the scripts and what they need of Roblox
--   local P = Cockpit.On(W, R, "Average", { Seat, Seed })  gets on R's turret (replay.luau with Pilot = true); "Idle", "Average", "Perfect"
--   P.Step(dt) before every W.Step(dt);  P.K = PilotKit's k;  P.Off();  P.Words = the words that came up;  P.Drag(dx, dy), P.Button(down)
--   Cockpit.Gui(W, view?) -> the ScreenGuis as plain tables for hud.js
--   Cockpit.Open(W, { Manning = true }), then G = Cockpit.Man(W): the real Controllers.ManningController as well, with a body to sit there:
--   G.On(R) = the server says you are on R's turret, G.Off(), G.Key(name, down), G.Asked = what it asked the server for (cockpit_tests.luau)
-- Real: the scripts, the way's maths, the messages (over a line with Lag). Pretend: Roblox's own camera, layout, tweens, raycasts.
local roblox = require("@lune/roblox")
local Robot = require("./robot")
local rbx = require("./rbx")
local Vector2, UDim2, Enum, CFrame, Vector3 = roblox.Vector2, roblox.UDim2, roblox.Enum, roblox.CFrame, roblox.Vector3
local Cockpit = {}

local EASE = {
	Quad = function(t) return t * t end, Sine = function(t) return 1 - math.cos(t * math.pi / 2) end, Quint = function(t) return t ^ 5 end,
	Back = function(t) return t * t * (2.70158 * t - 1.70158) end, Linear = function(t) return t end,
}
local function eased(info, t)
	local f = EASE[info.Style] or EASE.Quad
	if info.Dir == "In" then return f(t) end
	if info.Dir == "Out" then return 1 - f(1 - t) end
	return t < 0.5 and f(t * 2) / 2 or 1 - f(2 - t * 2) / 2
end

function Cockpit.Open(W, o)
	o = o or {}
	local I = W.Inside
	local size = o.Size or Vector2.new(1280, 720)
	local env, S, M, raw, D = I.env, I.SERVICES, I.M, I.raw, I.DEFAULT
	W.Camera.ViewportSize = size
	W.Camera.CameraType = Enum.CameraType.Custom
	W.Camera.Focus = W.Camera.CFrame
	---------------------------------------------------------------- Roblox
	env.Enum = setmetatable({ Font = setmetatable({}, { __index = function() return Enum.Font.Unknown end }) }, { __index = Enum }) -- (Lune doesn't know every font)
	env.TweenInfo = { new = function(t, style, dir) return { Time = t or 1, Style = style and style.Name or "Quad", Dir = dir and dir.Name or "Out" } end }
	env.Random = { new = function(seed) return rbx.Random.new(seed or 5) end }
	local tweens = {}
	S.ContextActionService = { BindActionAtPriority = function() end, UnbindAction = function() end } -- (Cockpit.Man has a real one)
	S.TweenService = { Create = function(_, obj, info, goals)
		local tw = { Completed = W.Signal() }
		function tw.Completed:Once(fn) local c; c = self:Connect(function(...) c:Disconnect() fn(...) end) return c end
		function tw:Play()
			local from = {}
			for k in pairs(goals) do
				from[k] = obj[k]
				for _, e in ipairs(tweens) do if e.Obj == obj then e.Goals[k] = nil end end -- (a new tween takes the property over)
			end
			table.insert(tweens, { Obj = obj, Info = info, Goals = table.clone(goals), From = from, At = W.Now, Tween = tw })
		end
		function tw:Cancel() for i, e in ipairs(tweens) do if e.Tween == tw then table.remove(tweens, i) break end end end
		return tw
	end }
	local function lerp(a, b, k)
		if type(a) == "number" then return a + (b - a) * k end
		return a:Lerp(b, k)
	end
	local uis = { PreferredInput = o.Touch and Enum.PreferredInput.Touch or Enum.PreferredInput.KeyboardAndMouse, MouseBehavior = Enum.MouseBehavior.Default,
		MouseIconEnabled = true, InputBegan = W.Signal(), InputChanged = W.Signal(), InputEnded = W.Signal(), Mouse = Vector2.zero, Keys = {} }
	function uis:GetMouseDelta() local d = self.Mouse self.Mouse = Vector2.zero return d end
	function uis:IsKeyDown(k) return self.Keys[k.Name] == true end
	function uis:GetPropertyChangedSignal() return W.Signal() end
	function uis:GetImageForKeyCode(k) return "key:" .. k.Name end
	S.UserInputService, W.UIS = uis, uis
	S.GuiService = { TopbarInset = { Min = Vector2.zero }, GetGuiInset = function() return Vector2.new(0, 0) end }
	S.RunService.IsClient = function() return false end -- (UIKit's sheen over labels stays off)
	local bound = {}
	S.RunService.BindToRenderStep = function(_, name, prio, fn) bound[name] = { P = prio, Fn = fn } end
	S.RunService.UnbindFromRenderStep = function(_, name) bound[name] = nil end
	W.Bound = function(dt)
		for i = #tweens, 1, -1 do
			local e = tweens[i]
			local t = math.min((W.Now - e.At) / math.max(e.Info.Time, 1e-3), 1)
			for k, v in pairs(e.Goals) do e.Obj[k] = t >= 1 and v or lerp(e.From[k], v, eased(e.Info, t)) end
			if t >= 1 then
				table.remove(tweens, table.find(tweens, e))
				e.Tween.Completed:Fire()
			end
		end
		if W.OwnCamera then W.OwnCamera(dt) end -- (Roblox's own camera script)
		local list = {}
		for name, e in pairs(bound) do table.insert(list, { name, e }) end
		table.sort(list, function(a, b) return a[2].P < b[2].P or a[2].P == b[2].P and a[1] < b[1] end)
		for _, e in ipairs(list) do if bound[e[1]] == e[2] then e[2].Fn(dt) end end
	end
	-- Instances of a screen: what they are before anything is set, where they are (scales left out: nothing here asks through one)
	local gui = { Visible = true, BackgroundTransparency = 0, BackgroundColor3 = roblox.Color3.fromRGB(163, 162, 165), Position = UDim2.new(), Size = UDim2.new(), AnchorPoint = Vector2.zero,
		ZIndex = 1, LayoutOrder = 0, Rotation = 0, AutomaticSize = Enum.AutomaticSize.None, SizeConstraint = Enum.SizeConstraint.RelativeXY }
	local text = setmetatable({ TextTransparency = 0, TextColor3 = roblox.Color3.new(), TextSize = 8, Text = "", TextScaled = false,
		TextXAlignment = Enum.TextXAlignment.Center }, { __index = gui })
	D.Frame, D.TextLabel, D.TextButton, D.ImageLabel = gui, text, text, setmetatable({ ImageTransparency = 0, Image = "" }, { __index = gui })
	D.UIStroke, D.UIScale, D.ScreenGui = { Thickness = 1, Transparency = 0 }, { Scale = 1 }, { Enabled = true, DisplayOrder = 0 }
	local mock = getmetatable(W.Workspace)
	local plain = mock.__index
	mock.__index = function(self, k)
		if k == "AbsoluteSize" or k == "AbsolutePosition" then
			local d = raw[self]
			if d.Class == "ScreenGui" then return k == "AbsoluteSize" and W.Camera.ViewportSize or Vector2.zero end
			local p = d.Props.Parent
			local ps, s = p and p.AbsoluteSize or Vector2.zero, self.Size
			local mine = Vector2.new(ps.X * s.X.Scale + s.X.Offset, ps.Y * s.Y.Scale + s.Y.Offset)
			if k == "AbsoluteSize" then return mine end
			local at, pp, a = self.Position, p and p.AbsolutePosition or Vector2.zero, self.AnchorPoint
			return Vector2.new(pp.X + ps.X * at.X.Scale + at.X.Offset - a.X * mine.X, pp.Y + ps.Y * at.Y.Scale + at.Y.Offset - a.Y * mine.Y)
		end
		return plain(self, k)
	end
	function M:FindFirstAncestorWhichIsA(class) local p = self.Parent while p and not p:IsA(class) do p = p.Parent end return p end
	function M:GetPlayers() return { W.Player } end

	---------------------------------------------------------------- the scripts
	for _, name in ipairs({ "UIKit", "PilotKit", "PilotHud", "PilotAim", "ManningHud", "SightShade", "TurretAimController", "CameraShakeController", "AudioController",
		"HapticController" }) do W.Real(name) end
	for name, stub in pairs({
		AudioController = {
			PlayAt = function(n, pos, p) table.insert(W.Sounds, { At = W.Now, Name = n, Pos = pos, Volume = p and p.Volume or 1, Speed = p and p.Speed }) end,
			Play = function(n, p) table.insert(W.Sounds, { At = W.Now, Name = n, Volume = p and p.Volume or 1, Speed = p and p.Speed, Mine = true }) end,
		},
		HapticController = { Play = function(n) table.insert(W.Buzzes, { At = W.Now, Name = n }) end },
	}) do
		for _, m in ipairs(W.Controllers:GetChildren()) do if m.Name == name then raw[m].Stub = stub end end
	end
	W.Buzzes = {}
	for _, name in ipairs({ "ManPilot", "ManButton", "TurretFx" }) do
		local r = W.New("RemoteEvent")
		r.Name, r.Parent = name, I.Remotes
	end
	local pg = W.Player.PlayerGui
	pg.Name = "PlayerGui"
	W.PlayerGui = pg
	-- the roll bar at the foot of the screen: only where it is counts
	local roll, b = W.New("ScreenGui"), W.New("Frame")
	roll.Name, roll.IgnoreGuiInset, roll.Parent = "RollUI", true, pg
	b.Name, b.AnchorPoint, b.BackgroundTransparency = "Bar", Vector2.new(0.5, 1), 1
	b.Parent = roll
	Cockpit.Screen(W, size)
end

-- another screen (Vector2, pixels): the camera's picture and the roll bar on it
function Cockpit.Screen(W, size)
	W.Camera.ViewportSize = size
	local bar, b = W.Shared("Data", "RollPresentation").Bar, W.PlayerGui:FindFirstChild("RollUI"):FindFirstChild("Bar")
	local k = math.clamp(math.min(size.Y / 640, size.X / 1000), 0.72, 1)
	b.Position = UDim2.new(0.5, 0, 1, -bar.BottomOffset * k)
	b.Size = UDim2.fromOffset(bar.Width * k, (bar.BandHeight + bar.ChipHeight + 8) * k)
end

-- the player's body, and ManningController with what it needs of Roblox and of the other scripts
function Cockpit.Man(W)
	local I = W.Inside
	local env, S, p = I.env, I.SERVICES, W.Player
	local G = { Asked = {}, Buffs = {}, Binds = {}, Jumps = true, Building = false, Photo = false }
	env.task.wait = function(s)
		if not coroutine.isyieldable() then return end
		local me = coroutine.running()
		table.insert(W.Later, { At = W.Now + math.max(s or 0, 1e-3), Fn = function() assert(coroutine.resume(me)) end, Args = { n = 0 } })
		coroutine.yield()
	end
	S.RunService.RenderStepped.Wait = function() env.task.wait(0) end
	S.TweenService.GetValue = function(_, a, style, dir) return eased({ Style = style.Name, Dir = dir.Name }, a) end
	S.ContextActionService = {
		BindActionAtPriority = function(_, name, fn, _, prio, ...) G.Binds[name] = { Fn = fn, P = prio, Keys = { ... } } end,
		UnbindAction = function(_, name) G.Binds[name] = nil end,
	}
	S.ProximityPromptService = { PromptShown = W.Signal(), PromptHidden = W.Signal() }
	S.Players.GetPlayerByUserId = function(_, id) return id == p.UserId and p or nil end
	local function add(class, name, parent)
		local i = W.New(class)
		i.Name, i.Parent = name, parent
		return i
	end
	G.RunState = W.RunState
	G.RunState:SetAttribute("State", "Wave")
	for _, name in ipairs({ "ManRequest", "ManAim", "ManShot", "ManRide", "RunRequest" }) do add("RemoteEvent", name, I.Remotes) end
	I.DEFAULT.Attachment.WorldPosition = Vector3.zero -- (the prompts of turrets you don't stand at)
	function G.Listen() -- (after every Replay: it says where messages go)
		local send = W.OnServer
		W.OnServer = function(name, ...)
			if name == "ManRequest" or name == "RunRequest" then table.insert(G.Asked, (...)) elseif send then send(name, ...) end
		end
	end
	G.Listen()
	local char = add("Model", "Me", W.Workspace)
	local hum, root = add("Humanoid", "Humanoid", char), add("Part", "HumanoidRootPart", char)
	for k, v in pairs({ Health = 100, HipHeight = 2, AutomaticScalingEnabled = true, RigType = Enum.HumanoidRigType.R15, MoveDirection = Vector3.zero,
		Died = W.Signal(), GetStateEnabled = function() return G.Jumps end, SetStateEnabled = function(_, _, on) G.Jumps = on end }) do hum[k] = v end
	root.Size, root.CFrame, root.Anchored, char.PrimaryPart = Vector3.new(2, 2, 1), CFrame.new(0, 3, 30), false, root
	for k, v in pairs({ Character = char, CharacterRemoving = W.Signal(), CameraMode = Enum.CameraMode.Classic, CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 }) do p[k] = v end
	G.Hum, G.Root = hum, root
	for _, name in ipairs({ "ManningController", "HumanShotFx" }) do W.Real(name) end
	for name, stub in pairs({
		BuildController = { IsBuilding = function() return G.Building end }, PhotoModeController = { IsOpen = function() return G.Photo end },
		BuffTray = { Set = function(id, spec) G.Buffs[id] = spec end, Clear = function(id) G.Buffs[id] = nil end, Hold = function() end, Reveal = function() end },
	}) do
		local m = add("ModuleScript", name, W.Controllers)
		I.raw[m].Stub = stub
	end
	W.OwnCamera = function()
		local at = root.CFrame.Position + Vector3.new(0, 1.5, 0)
		W.Camera.CFrame, W.Camera.Focus = CFrame.lookAt(at + Vector3.new(0, 5, 12), at), CFrame.new(at)
	end
	G.Kit = W.Require("PilotKit")
	G.Man = W.Require("ManningController")
	G.Man.Start(G.Man)
	W.PilotMan = true -- (it has started the kit)
	-- what Services.ManningService does and says
	function G.Seat(R) -- (a turret that fires its pilot: in its barrel)
		local m, rider, k = R.Model, R.Item.Act.Rider, R.Item.ModelScale or 1
		if not rider then return end
		m:SetAttribute("ManPivot", Vector3.zero)
		m:SetAttribute("ManSeat", Vector3.new((rider.X or 0) * k, rider.Y * k - m.PrimaryPart.Size.Y / 2, rider.Z * k))
		m:SetAttribute("ManTilt", rider.Tilt)
	end
	function G.On(R)
		G.Seat(R)
		local m, seat = R.Model, R.Item.Act.Pilot and R.Item.Act.Pilot.Seat
		local hb = m.PrimaryPart
		m:SetAttribute("PlacedId", "T1")
		m:SetAttribute("Category", "Turret")
		m:SetAttribute("ManPivot", Vector3.zero)
		if not m:GetAttribute("ManSeat") then m:SetAttribute("ManSeat", seat and Vector3.new(seat.X, seat.Y, seat.Z) or Vector3.new(0, 1, 3)) end
		m:SetAttribute("MannedBy", p.UserId)
		m.Parent = nil
		m.Parent = W.Workspace.Placed -- (its id is there now)
		root.Anchored = true
		root.CFrame = hb.CFrame * CFrame.new(m:GetAttribute("ManSeat"))
		p:SetAttribute("Manning", "T1")
	end
	function G.Off(R)
		R.Model:SetAttribute("MannedBy", nil)
		R.Model:SetAttribute("ManTilt", nil)
		root.Anchored = false
		p:SetAttribute("Manning", nil)
	end
	function G.Key(name, down, input) -- (input: which key it was, for an action with several)
		local b = G.Binds[name]
		return b and b.Fn(name, down and Enum.UserInputState.Begin or Enum.UserInputState.End, input)
	end
	return G
end

-- A turret that fires its pilot (Act.Rider): a body in its barrel, for Cockpit.On without ManningController and for what others see; the real
-- HumanShotFx draws its flights from the server's messages. Call the result every frame, after the turret turned: -> where the body is.
function Cockpit.Body(W, model, item)
	local I, p = W.Inside, W.Player
	if not W.BodyRoot then
		local function add(class, name, parent)
			local i = W.New(class)
			i.Name, i.Parent = name, parent
			return i
		end
		if not I.Remotes:FindFirstChild("ManRide") then add("RemoteEvent", "ManRide", I.Remotes) end
		if not I.SERVICES.RunService.BindToRenderStep then
			local fns = {}
			I.SERVICES.RunService.BindToRenderStep = function(_, name, _, fn) fns[name] = fn end
			I.SERVICES.RunService.UnbindFromRenderStep = function(_, name) fns[name] = nil end
			W.Bound = function(dt) for _, fn in pairs(table.clone(fns)) do fn(dt) end end
		end
		if not W.PilotMan then W.Real("HumanShotFx") end -- (ManningController has it already)
		I.SERVICES.Players.GetPlayerByUserId = function(_, id) return id == p.UserId and p or nil end
		local char = p.Character or add("Model", "Me", W.Workspace)
		local hum, root = char:FindFirstChild("Humanoid") or add("Humanoid", "Humanoid", char), char:FindFirstChild("HumanoidRootPart") or add("Part", "HumanoidRootPart", char)
		for k, v in pairs({ Health = 100, HipHeight = 2, AutomaticScalingEnabled = true, RigType = Enum.HumanoidRigType.R15 }) do hum[k] = v end
		root.Size, root.Anchored, root.Transparency, p.Character = Vector3.new(2, 2, 1), true, 1, char
		W.BodyRoot, W.BodyFx = root, W.Require("HumanShotFx")
		if not W.PilotMan then W.BodyFx.Start() end
	end
	W.BodyRoot.Anchored = true
	local rider, k = item.Act.Rider, item.ModelScale or 1
	model:SetAttribute("MannedBy", p.UserId)
	model:SetAttribute("ManTilt", rider.Tilt)
	return function()
		local hb = model.PrimaryPart
		local head = model:FindFirstChild("Head")
		local look = head and head.PrimaryPart and head.PrimaryPart.CFrame.LookVector or hb.CFrame.LookVector
		local foot = hb.CFrame.Position - Vector3.new(0, hb.Size.Y / 2, 0)
		local seat = CFrame.lookAt(foot, foot + Vector3.new(look.X, 0, look.Z)) * CFrame.new((rider.X or 0) * k, rider.Y * k, rider.Z * k) * CFrame.Angles(-math.rad(rider.Tilt or 0), 0, 0)
		if W.BodyFx.Flying(p.UserId) then W.BodyFx.Seat(p.UserId, seat) else W.BodyRoot.CFrame = seat end
		return W.BodyRoot.CFrame
	end
end

-- gets on: what ManningController does before and after PilotKit.On
function Cockpit.On(W, R, how, o)
	o = o or {}
	local Kit = W.Require("PilotKit")
	local Aim = W.Require("TurretAimController")
	local UIS = W.UIS
	local P = { Words = {}, Seat = nil }
	if not W.PilotOpen then
		W.PilotOpen = true
		if not W.PilotMan then Kit.Start({ GetOff = function() P.WantsOff = true end, BreakWaiting = function() return W.BreakWaiting == true end }) end
		local Hud = W.Require("PilotHud")
		local word = Hud.Word
		Hud.Word = function(t, c, big, at) table.insert(P.Words, { At = W.Now, Text = t, Color = c, Big = big }) word(t, c, big, at) end
		W.PilotWords = P.Words
	end
	P.Words = W.PilotWords
	local model, item = R.Model, R.Item
	model:SetAttribute("Category", "Turret")
	model:SetAttribute("MannedBy", W.Player.UserId)
	Aim.Track(model)
	-- your own camera, before: behind you, on the turret's back
	local back = model.PrimaryPart.CFrame * CFrame.new(3, 4, 13)
	local own = CFrame.lookAt(back.Position, (model.PrimaryPart.CFrame * CFrame.new(0, 2, -10)).Position)
	W.OwnCamera = function()
		W.Camera.CFrame = P.K and P.K.Last and P.Flying and CFrame.lookAt(own.Position, own.Position + P.K.Last.LookVector) or own
	end
	W.OwnCamera()
	W.Camera.FieldOfView = 70
	if item.Act.Rider then
		P.Body = Cockpit.Body(W, model, item)
		P.Body()
	end
	local way = assert(Kit.WayOf(item), item.Id .. " has no way here")
	-- (P.K = the k that plays: the Copycat becomes somebody else on the way)
	W.Ways = W.Ways or {}
	W.PilotP = P
	local function mine(w)
		if w and not W.Ways[w] then
			W.Ways[w] = true
			local start = w.Start
			w.Start = function(k) W.PilotP.K = k if start then return start(k) end end
		end
		return w
	end
	mine(way)
	if not W.WayOf then
		W.WayOf = Kit.WayOf
		Kit.WayOf = function(it) return mine(W.WayOf(it)) end
	end
	local c = { Model = model, Hitbox = model.PrimaryPart, Hum = { MoveDirection = Vector3.zero }, Building = {}, Yaw = 0 }
	P.Buffs = {}
	assert(Kit.On(c, item, way, { Buff = function(mult) table.insert(P.Buffs, mult) end }), "PilotKit.On")
	P.Flying = true
	---------------------------------------------------------------- hands
	local think = Robot.Brain(R.S, R.Obj, how, o.Seed or 3)
	local cam = W.Shared("Data", "Piloting").Camera
	local PilotMath = W.Shared("Util", "PilotMath")
	local down, finger, whose = false, nil, nil
	local late = 0
	function P.Drag(dx, dy)
		if o.Touch then
			if not finger then
				finger = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.F15, Position = Vector3.new(500, 200, 0) }
				UIS.InputBegan:Fire(finger, false)
			end
			finger.Position += Vector3.new(dx, dy, 0)
			UIS.InputChanged:Fire(finger, false)
		else
			UIS.Mouse += Vector2.new(dx, dy)
		end
	end
	local sides = { false, false }
	function P.Button(on, side)
		if side then
			if on ~= sides[side] then
				sides[side] = on
				Kit.Button(on, side)
			end
		elseif on ~= down then
			down = on
			Kit.Button(on)
		end
	end
	function P.Step(dt)
		local k = P.K
		if P.Body then P.Body() end
		late += dt
		if late < (o.Wait or 0.5) then return end -- (a moment to look round)
		R.S.Nose = k.S.Snake and k.S.Snake.Own and not k.S.Snake.Ends and k.S.Snake or nil -- (Ghost Train: where the train is, is the client's word)
		if k ~= whose then -- (it has become somebody else: whoever held the button presses it again)
			P.Button(false)
			whose = k
		end
		local h = think(R.S.Clock(), dt, k) -- (k: what is on the screen, for brains that would guess it otherwise)
		if not h then return end
		local px = o.Touch and cam.Touch or cam.Mouse
		local most = (how == "Perfect" and 4200 or 2200) * dt * (o.Touch and 0.5 or 1)
		local ease = math.min((how == "Perfect" and 30 or 12) * dt, 1)
		local dx, dy = 0, 0
		if h.Round then -- (round and round: so many turns a second)
			P.Hand = (P.Hand or 0) + h.Round * dt * math.pi * 2
			local r = (o.Touch and 34 or 52) * math.pi * 2 * h.Round * dt
			dx, dy = -math.sin(P.Hand) * r, math.cos(P.Hand) * r
		elseif k.Glide then -- (a cursor on the ground)
			local gx, gz, look = h.X - k.Glide.X, h.Y - k.Glide.Z, PilotMath.Dir(k.Glide.Look)
			dx = (gx * -look.Z + gz * look.X) / k.P.Glide[1] / px * ease
			dy = -(gx * look.X + gz * look.Z) / k.P.Glide[2] / (px * cam.Pitch) * ease
		elseif k.P.Rein then -- (a hand that pulls, seen from above)
			local my = k.My
			if my.Aim and h.Go then
				local to, look = PilotMath.Dir(h.Go) * k.P.Rein, PilotMath.Dir(my.Look)
				local gx, gz = to.X - my.Aim.X, to.Z - my.Aim.Z
				dx = (gx * -look.Z + gz * look.X) / k.P.Glide[1] / px * ease
				dy = -(gx * look.X + gz * look.Z) / k.P.Glide[2] / (px * cam.Pitch) * ease
			else dx = 3 end
		elseif h.Yaw or k.P.Pointer == "Yaw" then -- (Yaw: that way, whatever the pointer says)
			dx = PilotMath.Wrap(k.Yaw - (h.Yaw or h.X)) / px * ease
		elseif k.P.Pointer == "Point" then
			-- turn to where the spot is, look down at how far it is
			local look = h.Look or { h.X, h.Y } -- (Look: the eyes are somewhere else than what the pointer says)
			local to = Vector3.new(k.Foot.X + look[1], k.Spot and k.Spot.Y or 0, k.Foot.Z + look[2]) - (k.Last and k.Last.Position or own.Position)
			local yaw = PilotMath.Yaw(to)
			local pitch = -math.atan2(-to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))
			dx = PilotMath.Wrap(k.Yaw - yaw) / px * ease
			dy = (k.Pitch - pitch) / (px * cam.Pitch) * ease
		else
			dx = (h.X - k.Lever) * (o.Touch and cam.LeverTouch or cam.LeverMouse) * math.min(ease * 2, 1)
		end
		dx, dy = math.clamp(dx, -most, most), math.clamp(dy, -most, most)
		if math.abs(dx) + math.abs(dy) > 0.2 then P.Drag(dx, dy) end
		if k.P.Keys.Button then P.Button(h.Down) end
		if k.P.Keys.Left then -- (two buttons)
			P.Button(h.Left == true, 1)
			P.Button(h.Right == true, 2)
		end
	end
	function P.Off()
		if P.K.P.Keys.Left then
			P.Button(false, 1)
			P.Button(false, 2)
		else P.Button(false) end
		P.Flying = false
		Kit.Off()
		Aim.SetManned(model, nil)
		model:SetAttribute("MannedBy", nil)
		if P.Body then W.BodyRoot.Anchored = false end
	end
	return P
end

---------------------------------------------------------------- the screen, for hud.js
local function u(v) return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
local function look(W, o, view)
	local raw = W.Inside.raw
	if not o.Visible then return nil end
	local e = { n = o.Name, k = o.ClassName, p = u(o.Position), s = u(o.Size), a = { o.AnchorPoint.X, o.AnchorPoint.Y }, b = o.BackgroundColor3:ToHex(), bt = o.BackgroundTransparency, z = o.ZIndex,
		o = o.LayoutOrder, r = o.Rotation, auto = o.AutomaticSize.Name, kids = {} }
	if o.ClassName == "TextLabel" or o.ClassName == "TextButton" then
		e.t, e.c, e.tt, e.ts, e.scaled, e.x = o.RichText and (o.Text:gsub("<[^>]->", "")) or o.Text, o.TextColor3:ToHex(), o.TextTransparency, o.TextSize, o.TextScaled, o.TextXAlignment.Name
		e.w = o.FontFace and o.FontFace.Weight.Name
	elseif o.ClassName == "ImageLabel" then
		e.img, e.it = o.Image, o.ImageTransparency
	end
	if o.ClipsDescendants or o.ClassName == "ScrollingFrame" then e.clip = true end
	if view then e.view = view(o) end -- (tools/castle/client.luau: its ViewportFrames)
	for _, c in ipairs(raw[o].Kids) do
		local k = c.ClassName
		if k == "UICorner" then e.round = { c.CornerRadius.Scale, c.CornerRadius.Offset }
		elseif k == "UIStroke" then
			local st = { c.Color:ToHex(), c.Thickness, c.Transparency }
			if c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then e.line = st else e.ink = st end
		elseif k == "UIScale" then e.scale = c.Scale
		elseif k == "UITextSizeConstraint" then e.max = c.MaxTextSize
		elseif k == "UIPadding" then
			local function pad(v) return v and { v.Scale, v.Offset } or { 0, 0 } end
			e.pad = { pad(c.PaddingLeft), pad(c.PaddingRight), pad(c.PaddingTop), pad(c.PaddingBottom) }
		elseif k == "UIListLayout" then
			e.list = c.Padding and c.Padding.Offset or 0
			e.down = c.FillDirection == nil or c.FillDirection.Name == "Vertical" or nil -- (Roblox's own way; the ways' screens say Horizontal)
			e.side = c.HorizontalAlignment and c.HorizontalAlignment.Name or nil
		elseif k == "UIGridLayout" then e.cells = { u(c.CellSize), u(c.CellPadding or UDim2.fromOffset(5, 5)) }
		elseif k == "UISizeConstraint" and c.MaxSize then e.most = { c.MaxSize.X, c.MaxSize.Y }
		elseif k == "UIGradient" and (c.Name == "Lip" or c.Name == "Bevel") then e.lip = 1 - c.Color.Keypoints[4].Time
		elseif k == "UIGradient" and c.Enabled ~= false then -- any other: { rotation, { time, colour }, { time, transparency } }
			local cs, ts = {}, {}
			for i, p in ipairs(c.Color and c.Color.Keypoints or {}) do cs[i] = { p.Time, p.Value:ToHex() } end
			for i, p in ipairs(c.Transparency and c.Transparency.Keypoints or {}) do ts[i] = { p.Time, p.Value } end
			e.grad = { c.Rotation or 0, cs, ts }
		elseif c:IsA("GuiObject") then
			local kid = look(W, c, view)
			if kid then table.insert(e.kids, kid) end
		end
	end
	return e
end
function Cockpit.Gui(W, view)
	local list = {}
	for _, g in ipairs(W.PlayerGui:GetChildren()) do
		if g.ClassName == "ScreenGui" and g.Enabled ~= false and g.Name ~= "RollUI" then
			for _, o in ipairs(g:GetChildren()) do
				local e = o:IsA("GuiObject") and look(W, o, view)
				if e then table.insert(list, e) end
			end
		end
	end
	return list
end

return Cockpit
