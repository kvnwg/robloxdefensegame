--!nocheck
-- client.luau: the castle's build screen outside Studio: the real CastleBuildController, CastleBuildUI, CastleGhost, CastleMirror and UIKit in
-- the pretend client of tools/turrets/world.luau, asking the real CastleService of fake_server.luau over a line with Lag. From the repo root.
--   local C = require("./client")
--   C.Open({ Size = Vector2, Touch = true, Above = true, Combos = true, Drawn = true })     once, first (Above: the screen opens with its camera, as in the
--       game; else C.Look is the camera; Combos: the switch GameConfig.Combos, so special rooms; Drawn: Castle.Plain off, so there are looks)
--   C.Step(seconds?)            time goes on, 60 times a second
--   C.Look(from, at, fov?)      the camera (Vector3)          C.Point(v3) / C.PointAt(x, y)     the mouse (or the finger's tap) goes there
--   C.Down(), C.Up(), C.Click()      the left button           C.Right()     a short right click          C.Key("R"), C.Hold(name, down)
--   C.Told = { { At, Text } }     what went to the server through Remotes.CastleHand
--   C.Press(guiObject)          a button on the screen        C.Find(name, under?)     one by its name, visible
--   C.Give(kind, tier, o) -> Uid     something rolled in the bag (o: Mutation, Trait, Roll = true: it counts for the toughness, Id = that very one)     C.Bag() sends it
--   C.Walk = Vector3            what the keys that walk say (as the camera looks: 0, 0, -1 = on)     C.Body = where one stands     C.Moved = what the character was told last
--   C.Touch(name, x, y) ...     see below                     C.Shot() -> what screen.js draws: { gui, boxes, frames, cam, ... }
--   C.Rifts({ Vector3 })     the sides the monsters come from; the pins on them are the real SideMarkerController's
--   C.Stub(name, table)      another controller, pretend
--   C.Panels(name, ...)      the TURRETS / STRUCTURES panels (InventoryController) and the controllers named, real (after C.Open)
--   C.Screen = CastleBuildController, C.Mirror, C.Ghost, C.S = fake_server, C.W = the pretend client, C.Me = the player on the server
-- Pretend: rays against boxes, Highlights and adornments (kept, drawn by screen.js), TextService (a guess of Montserrat's widths).
local roblox = require("@lune/roblox")
local S = require("./fake_server")
local W = require("../turrets/world")
local Cockpit = require("../turrets/cockpit")
local Vector2, Vector3, CFrame, UDim2, Enum = roblox.Vector2, roblox.Vector3, roblox.CFrame, roblox.UDim2, roblox.Enum

local C = { S = S, W = W, Lag = 0.12, Asked = {}, Refused = {}, Told = {} }
local I = W.Inside
local M, raw, env, SERVICES, D = I.M, I.raw, I.env, I.SERVICES, I.DEFAULT

---------------------------------------------------------------- Montserrat Black, roughly (share of the text's size a letter is wide)
local WIDE = { [" "] = 0.29, I = 0.35, i = 0.33, l = 0.33, j = 0.34, f = 0.42, t = 0.45, r = 0.47, ["."] = 0.29, [","] = 0.29, [":"] = 0.3, ["'"] = 0.27, ["1"] = 0.45, M = 0.97, W = 1.13,
	m = 1.0, w = 0.93, s = 0.55, c = 0.6, e = 0.63, a = 0.63, k = 0.66, y = 0.62, v = 0.62, x = 0.62, z = 0.55 }
local function wide(text, size)
	local n = 0
	for c in text:gmatch(".") do n += WIDE[c] or c:match("%u") and 0.77 or c:match("%d") and 0.67 or 0.66 end
	return n * size
end

---------------------------------------------------------------- rays and boxes
local AXIS = { X = Vector3.new(1, 0, 0), Y = Vector3.new(0, 1, 0), Z = Vector3.new(0, 0, 1) }
local function boxHit(from, dir, cf, size) -- how far along dir (0..1) it goes in, and through which side
	local o, d = cf:PointToObjectSpace(from), cf:VectorToObjectSpace(dir)
	local h = size / 2
	local a, z, side = 0, 1, nil
	for _, k in ipairs({ "X", "Y", "Z" }) do
		if math.abs(d[k]) < 1e-9 then
			if math.abs(o[k]) > h[k] then return nil end
		else
			local p, q = (-h[k] - o[k]) / d[k], (h[k] - o[k]) / d[k]
			if math.min(p, q) > a then a, side = math.min(p, q), AXIS[k] * (d[k] > 0 and -1 or 1) end
			z = math.min(z, math.max(p, q))
		end
	end
	if a <= 0 or a > z then return nil end
	return a, cf:VectorToWorldSpace(side)
end
local function boxesMeet(cfA, sA, cfB, sB) -- (turned about Y only)
	if math.abs(cfA.Y - cfB.Y) >= (sA.Y + sB.Y) / 2 then return false end
	local d = cfB.Position - cfA.Position
	for _, axis in ipairs({ cfA.RightVector, cfA.LookVector, cfB.RightVector, cfB.LookVector }) do
		local ra = sA.X / 2 * math.abs(cfA.RightVector:Dot(axis)) + sA.Z / 2 * math.abs(cfA.LookVector:Dot(axis))
		local rb = sB.X / 2 * math.abs(cfB.RightVector:Dot(axis)) + sB.Z / 2 * math.abs(cfB.LookVector:Dot(axis))
		if math.abs(d.X * axis.X + d.Z * axis.Z) >= ra + rb then return false end
	end
	return true
end
local function asked(params) -- the parts a query may find
	local list = {}
	for _, i in ipairs(params.FilterDescendantsInstances) do
		if i:IsA("BasePart") then table.insert(list, i) end
		for _, p in ipairs(i:GetDescendants()) do if p:IsA("BasePart") and p.CanQuery ~= false then table.insert(list, p) end end
	end
	return list
end

function C.Open(o)
	o = o or {}
	Cockpit.Open(W, { Size = o.Size, Touch = o.Touch })
	C.Touching = o.Touch == true
	for class, base in pairs({ TextButton = { "GuiObject", "GuiButton" }, ImageButton = { "GuiObject", "GuiButton" }, ViewportFrame = { "GuiObject" } }) do I.ISA[class] = base end
	D.ViewportFrame, D.ImageButton = setmetatable({ ImageTransparency = 0 }, { __index = D.Frame }), D.ImageLabel
	D.Highlight = { Enabled = true, FillTransparency = 0.5, OutlineTransparency = 0 }
	D.BoxHandleAdornment = { Size = Vector3.one, CFrame = CFrame.new(), Transparency = 0, Visible = true }
	local config = W.Shared("Data", "GameConfig")
	config.Castle.On = true
	config.Combos, S.Config.Combos, W.Switched = o.Combos == true, o.Combos == true, true
	if o.Drawn then config.Castle.Plain, C.Drawn = false, true end
	local uis = W.UIS
	uis.At = o.Size and o.Size / 2 or Vector2.new(640, 360)
	function uis:GetMouseLocation() return self.At end
	uis.TouchTapInWorld, uis.TouchEnabled = W.Signal(), o.Touch == true
	uis.TouchStarted, uis.TouchMoved, uis.TouchEnded = W.Signal(), W.Signal(), W.Signal()
	local font = setmetatable({}, { __index = function(_, k) return k end })
	env.Enum = setmetatable({ Font = font }, { __index = Enum })
	env.OverlapParams = env.RaycastParams
	local typeOf = env.typeof
	env.typeof = function(v) return type(v) == "table" and raw[v] and "Instance" or typeOf(v) end
	SERVICES.TextService = { GetTextSize = function(_, text, size) return Vector2.new(wide(text, size), size * 1.2) end }
	C.Binds = {}
	SERVICES.ContextActionService = {
		BindActionAtPriority = function(_, name, fn, _, prio, ...) C.Binds[name] = { Fn = fn, Keys = { ... }, P = prio } end,
		UnbindAction = function(_, name) C.Binds[name] = nil end,
	}
	function M:GetGuiObjectsAtPosition() return {} end
	SERVICES.TweenService.GetValue = function(_, a) return a end
	SERVICES.CollectionService = { GetTagged = function() return {} end, HasTag = function() return false end }
	local players = SERVICES.Players
	players.GetPlayerByUserId = function(_, id) for _, p in ipairs(S.Players) do if p.UserId == id then return p end end return nil end
	players.GetPlayers = function() return S.Players end
	W.Player.CharacterRemoving = W.Signal()
	local char = W.New("Model")
	char.Name, char.Parent = "Me", W.Workspace
	local hum, body = W.New("Humanoid"), W.New("Part")
	hum.Name, hum.Parent, body.Name, body.Parent = "Humanoid", char, "HumanoidRootPart", char
	C.Jumps = true
	for k, v in pairs({ Health = 100, GetStateEnabled = function() return C.Jumps end, SetStateEnabled = function(_, _, on) C.Jumps = on end }) do hum[k] = v end
	body.Size, body.CFrame, char.PrimaryPart = Vector3.new(2, 2, 1), CFrame.new(o.At or Vector3.new(0, 3, 24)), body
	W.Player.Character, C.Hum, C.Body, C.Walk = char, hum, body, Vector3.zero
	raw[W.Player].Props.Move = function(_, v) C.Moved = v end
	local scripts, module = W.New("Folder"), W.New("ModuleScript")
	scripts.Name, scripts.Parent, module.Name, module.Parent = "PlayerScripts", W.Player, "PlayerModule", scripts
	raw[module].Stub = { GetControls = function() return { GetMoveVector = function() return C.Walk end } end }
	uis.GetGamepadState = function() return C.Pad or {} end

	local mock = getmetatable(W.Workspace)
	local set = mock.__newindex
	local BOOL = { Visible = true, Enabled = true, AlwaysOnTop = true, Anchored = true }
	mock.__newindex = function(self, k, v) -- (Roblox takes no nil for these)
		if BOOL[k] and type(v) ~= "boolean" then error(k .. " must be true or false: " .. tostring(self.Name), 2) end
		return set(self, k, v)
	end
	------------------------------------------------------------ the camera
	function M:ViewportPointToRay(x, y)
		local vp, t = self.ViewportSize, math.tan(math.rad(self.FieldOfView / 2))
		local d = Vector3.new((x / vp.X * 2 - 1) * t * vp.X / vp.Y, (1 - y / vp.Y * 2) * t, -1)
		return { Origin = self.CFrame.Position, Direction = self.CFrame:VectorToWorldSpace(d).Unit }
	end
	function M:ScreenPointToRay(x, y) return self:ViewportPointToRay(x, y) end
	function M:WorldToViewportPoint(v)
		local vp, t = self.ViewportSize, math.tan(math.rad(self.FieldOfView / 2))
		local l = self.CFrame:PointToObjectSpace(v)
		local z = -l.Z
		local k = math.max(z, 1e-3) * t
		local x, y = (l.X / (k * vp.X / vp.Y) + 1) / 2 * vp.X, (1 - l.Y / k) / 2 * vp.Y
		return Vector3.new(x, y, z), z > 0 and x >= 0 and y >= 0 and x <= vp.X and y <= vp.Y
	end
	function M:Raycast(from, dir, params)
		local first, on, normal = nil, nil, AXIS.Y
		if from.Y > 0 and from.Y + dir.Y < 0 then first, on = from.Y / -dir.Y, W.Workspace.Terrain end
		for _, p in ipairs(asked(params)) do
			local t, side = boxHit(from, dir, p.CFrame, p.Size)
			if t and (not first or t < first) then first, on, normal = t, p, side end
		end
		return first and { Position = from + dir * first, Instance = on, Normal = normal, Distance = dir.Magnitude * first } or nil
	end
	function M:GetPartBoundsInBox(cf, size, params)
		local out = {}
		for _, p in ipairs(asked(params)) do if boxesMeet(cf, size, p.CFrame, p.Size) then table.insert(out, p) end end
		return out
	end
	function M:FindFirstAncestorOfClass(class) local p = self.Parent while p and p.ClassName ~= class do p = p.Parent end return p end
	function M:ClearAllChildren() for _, c in ipairs(self:GetChildren()) do c:Destroy() end end

	------------------------------------------------------------ waiting, and the line to the server
	env.task.wait = function(s)
		if not coroutine.isyieldable() then return 0 end
		local me = coroutine.running()
		table.insert(W.Later, { At = W.Now + math.max(s or 0, 1e-3), Fn = function() assert(coroutine.resume(me)) end, Args = { n = 0 } })
		coroutine.yield()
		return s
	end
	env.task.spawn = function(f, ...)
		local co = coroutine.create(f)
		local ok, why = coroutine.resume(co, ...)
		if not ok then error(why, 0) end
		return co
	end
	C.Me = S.Player(W.Player.UserId)
	local rs = W.New("Folder")
	rs.Name, rs.Parent = "RunState", I.RS
	C.RunState = rs
	rs:SetAttribute("Mode", "Run")
	local remote = W.New("RemoteFunction")
	remote.Name, remote.Parent = "CastleRequest", I.Remotes
	raw[remote].Props.InvokeServer = function(_, action, data)
		table.insert(C.Asked, { At = W.Now, Action = action, Data = data })
		env.task.wait(C.Lag / 2)
		local ok, message, ids = C.Serve(action, data)
		S.flush()
		env.task.wait(C.Lag / 2)
		if not ok then table.insert(C.Refused, { Action = action, Why = message }) end
		return ok, message, ids
	end
	function C.Serve(action, d)
		if C.No then return false, C.No end
		local CS, me = S.CS, C.Me
		if action == "Row" then return CS:Row(me, d.List)
		elseif action == "Group" then return CS:Group(me, d.List)
		elseif action == "Take" then return CS:Take(me, d.Id)
		elseif action == "Way" then return CS:Way(me, d.Key, d.Shut)
		elseif action == "Look" then return CS:Look(me, d.Id, d)
		elseif action == "Room" then return CS:Room(me, d.Id, d.Uid)
		elseif action == "Undo" then return CS:Undo(me, true)
		elseif action == "Redo" then return CS:Undo(me, false)
		elseif action == "Save" then return CS:SaveDesign(me, d.Slot)
		elseif action == "Put" then return CS:PutUp(me, d.Slot, d.Turn, d.Clear)
		elseif action == "Designs" then return CS:Designs(me) end
		error("no " .. action)
	end
	------------------------------------------------------------ rolled things: BuildController places them (its own bar is pretend)
	for _, name in ipairs({ "UIKit", "CastleMirror", "CastleGhost", "CastleFade", "CastleCamera", "SideMarkerController", "CastleGlyphs", "CastlePicture", "CastleHands", "CastleLinks", "CastleToughUI", "CastleLookUI", "CastleBuildUI", "CastleBuildController", "ItemPicture", "RarityText",
		"BuildController", "BuildGhost", "SightShade" }) do W.Real(name) end
	local function stub(name, t)
		local m = W.New("ModuleScript")
		m.Name, m.Parent = name, W.Controllers
		raw[m].Stub = t
	end
	C.Stub = stub
	stub("NotifyController", { Toast = function() end })
	stub("InventoryController", { Toggle = function(kind) C.Panel = kind end })
	stub("EnemyHitReactController", { Release = function() end })
	stub("ProfileController", { Get = function() return S.saves[C.Me.UserId] or {} end })
	stub("BuildUI", { Create = function()
		return setmetatable({ TrayVisible = function() return false end }, { __index = function(_, k) return function() C.BarUsed = C.BarUsed or k ~= "HideTray" and k or nil end end })
	end })
	local models, real = W.Shared("Util", "ItemModels"), S.require(S.shared.Util.ItemModels)
	models.Build = function(item, mutation) return W.Copy(real.Build(item, mutation)) end -- (built with Lune's Instances, shown with pretend ones)
	local inputs = W.New("Folder")
	inputs.Name, inputs.Parent = "Inputs", I.RS
	for context, list in pairs({ BuildContext = { "Rotate", "Cancel", "Confirm", "ToggleGrid" }, PlayContext = { "ToggleBuild" } }) do
		local f = W.New("Folder")
		f.Name, f.Parent = context, inputs
		for _, name in ipairs(list) do
			local a = W.New("Folder")
			a.Name, a.Parent, a.Pressed = name, f, W.Signal()
		end
	end
	for _, name in ipairs({ "InventoryUpdate", "PickupRequest", "PlaceRequest", "CastleHand" }) do
		local r = W.New("RemoteEvent")
		r.Name, r.Parent = name, I.Remotes
	end
	raw[I.Remotes.PlaceRequest].Props.InvokeServer = function(_, uid, spec)
		table.insert(C.Asked, { At = W.Now, Action = "Place", Data = spec })
		env.task.wait(C.Lag / 2)
		local ok, message
		if spec.MoveId then ok, message = S.PS:Move(C.Me, spec.MoveId, spec) else ok, message = S.PS:Place(C.Me, uid, spec) end
		S.flush()
		C.Bag()
		env.task.wait(C.Lag / 2)
		if not ok then table.insert(C.Refused, { Action = "Place", Why = message }) end
		return ok, message
	end
	W.OnServer = function(name, id)
		if name == "CastleHand" then
			table.insert(C.Told, { At = W.Now, Text = id })
			return S.OnHand(C.Me, id)
		end
		if name ~= "PickupRequest" then return end
		table.insert(C.Asked, { At = W.Now, Action = "Pickup", Data = id })
		S.PS:Pickup(C.Me, id)
		C.Bag()
	end
	S.fakes.LuckService.PlaceLimits = function() return 3, 3 end
	C.Me:SetAttribute("InventoryMax", 30)
	function C.Bag()
		local list = {}
		for i, e in ipairs(S.bags[C.Me].Inventory) do list[i] = table.clone(e) end
		I.Remotes.InventoryUpdate.OnClientEvent:Fire(list)
	end
	local Catalog = S.require(S.shared.Util.ItemCatalog)
	function C.Give(kind, tier, o)
		o = o or {}
		for _, it in ipairs(Catalog.All) do
			if o.Id and it.Id == o.Id or not o.Id and it.Kind == kind and it.Rarity == tier and it.Category == "Structure" then
				local e = S.fakes.RunPlayerService:AddItem(C.Me, { ItemId = it.Id, SellValue = 1, Mutation = o.Mutation, Trait = o.Trait })
				if o.Roll then S.CS:Rolled(it, e) end
				C.Bag()
				return e.Uid, it
			end
		end
		error("no " .. (o.Id or tier .. " " .. kind))
	end
	function C.Rifts(list)
		local f = W.Workspace:FindFirstChild("SpawnRifts")
		if not f then
			f = W.New("Folder")
			f.Name, f.Parent = "SpawnRifts", W.Workspace
			W.Player:SetAttribute("LoadingDone", true)
			W.Require("SideMarkerController"):Start()
		end
		for i, at in ipairs(list) do
			local m = W.New("Model")
			m.Name, m.Parent = "Rift" .. i, f
			for _, b in ipairs({ { "Hole", 12, 14, 2, "2a1038", 0 }, { "Rim", 14, 1, 14, "8f3bd0", 0 }, { "Column1", 5, 150, 5, "a64df0", 0.55 } }) do
				local p = W.New("Part")
				p.Name, p.Anchored, p.CanCollide, p.Transparency = b[1], true, false, b[6]
				p.Size, p.CFrame, p.Color = Vector3.new(b[2], b[3], b[4]), CFrame.lookAt(at + Vector3.new(0, b[3] / 2, 0), Vector3.new(0, b[3] / 2, 0)), roblox.Color3.fromHex(b[5])
				p.Parent = m
				if b[1] == "Hole" then p.CFrame = CFrame.new(at) end
			end
			C.RunState:SetAttribute("Side" .. i .. "At", at)
		end
		C.RunState:SetAttribute("SidesOpen", #list)
	end
	C.Shakes = {}
	for _, m in ipairs(W.Controllers:GetChildren()) do
		if m.Name == "CameraShakeController" then raw[m].Stub = { Shake = function(i, s) table.insert(C.Shakes, { At = W.Now, I = i, S = s }) end } end
	end
	S.State:SetAttribute("State", "Lobby")
	S.State:SetAttribute("State", "Intermission") -- (a run begins)
	C.Sync()
	C.Screen, C.Mirror, C.Ghost = W.Require("CastleBuildController"), W.Require("CastleMirror"), W.Require("CastleGhost")
	W.Require("BuildController"):Start()
	C.Screen.Start(C.Screen)
	if not o.Above then C.Screen.View(false) end
	W.Kit = W.Require("MonsterFx.Kit")
	W.Start({ NoMonsters = true })
	return C
end

---------------------------------------------------------------- what the server has, on the client
local twins = {} -- [model of the server] = { Mock, Sig }
local function sigOf(m)
	local p = m.PrimaryPart
	local list = { tostring(#m:GetChildren()), tostring(p.CFrame) }
	for k, v in pairs(m:GetAttributes()) do table.insert(list, k .. "=" .. tostring(v)) end
	table.sort(list)
	return table.concat(list, ";")
end
local PLAIN = S.Config and S.require(S.shared.Data.CastleParts).Build.Plain
function C.Sync()
	local seen = {}
	local ws = W.Workspace
	for _, o in pairs(S.PS:GetAll()) do if o.Host and o.Model then o.Model:SetAttribute("ManHost", o.Host.Id) end end -- (ManningService does that)
	for _, name in ipairs({ "Placed", "CastleRuins" }) do
		local from = name == "Placed" and S.placed or C.Ruins()
		local to = ws:FindFirstChild(name)
		if not to then
			to = W.New("Folder")
			to.Name, to.Parent = name, ws
		end
		for _, m in ipairs(from and from:GetChildren() or {}) do
			seen[m] = true
			local t, sig = twins[m], sigOf(m)
			if not t or t.Sig ~= sig then
				local mock = t and t.Mock or W.Copy(m)
				if t then
					for _, d in ipairs(mock:GetChildren()) do d:Destroy() end
					local new = W.Copy(m)
					for _, d in ipairs(new:GetChildren()) do d.Parent = mock end
					mock.PrimaryPart = mock:FindFirstChild(m.PrimaryPart.Name)
					for k, v in pairs(m:GetAttributes()) do mock:SetAttribute(k, v) end
				end
				for _, p in ipairs(mock:GetDescendants()) do
					if p:IsA("BasePart") then p.CanQuery = p == mock.PrimaryPart end
				end
				if mock.Parent ~= to then mock.Parent = to end
				twins[m] = { Mock = mock, Sig = sig }
			elseif t.Mock.Parent ~= to then
				t.Mock.Parent = to
			end
		end
	end
	for m, t in pairs(twins) do
		if not seen[m] then
			t.Mock:Destroy()
			twins[m] = nil
		end
	end
	for _, k in ipairs({ "State", "WaveLive", "CastleUsed", "CastleSize", "CastleShut", "CastleOpen", "CastleToughFrom", "CastleNext", "CastleNextFrom", "CastleTough" }) do C.RunState:SetAttribute(k, S.State:GetAttribute(k)) end
	for _, k in ipairs({ "CastleUndo", "CastleRedo", "CastleComing", "CastleDesign", "StructuresPlaced", "StructureLimit", "InventoryMax" }) do W.Player:SetAttribute(k, C.Me:GetAttribute(k)) end
end
function C.Ruins()
	for id, rec in pairs(S.CS:State() and S.CS:State().Plan.Parts or {}) do
		local r = S.CS:Rec(id)
		if r and not r.Obj then return r.Model.Parent end
	end
	return nil
end

---------------------------------------------------------------- the panels
-- the TURRETS / STRUCTURES panels (the real InventoryController) and what else is named: what they need of Roblox's gui
function C.Panels(...)
	local EVENTS = { Destroying = true, SelectionGained = true, SelectionLost = true, InputBegan = true, InputEnded = true, InputChanged = true, TouchLongPress = true }
	local gui = W.Inside.DEFAULT.Frame
	for k in pairs(EVENTS) do gui[k] = W.Signal() end
	W.Inside.DEFAULT.TextLabel.TextBounds, W.Inside.DEFAULT.TextLabel.TextFits = Vector2.new(60, 16), true
	W.Inside.ISA.ScrollingFrame = { "GuiObject" }
	W.Inside.DEFAULT.ScrollingFrame = W.Inside.DEFAULT.Frame
	function W.Inside.M:GetBoundingBox() -- (along the world's axes: these models stand at the origin)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in ipairs(self:GetDescendants()) do
			if p:IsA("BasePart") then
				local cf, h = p.CFrame, p.Size / 2
				local e = Vector3.new(0, 0, 0)
				for _, a in ipairs({ cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z }) do e += Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
				lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
			end
		end
		return CFrame.new((lo + hi) / 2), hi - lo
	end
	do -- (a window is no bigger than its UISizeConstraint says; a card in a grid as big as its cell)
		local mt = getmetatable(W.Workspace)
		local plain = mt.__index
		mt.__index = function(self, k)
			local v = plain(self, k)
			if k == "AbsoluteSize" then
				local up = plain(self, "Parent")
				for _, c in ipairs(up and W.Inside.raw[up] and W.Inside.raw[up].Kids or {}) do
					if c.ClassName == "UIGridLayout" and c.CellSize then return Vector2.new(c.CellSize.X.Offset, c.CellSize.Y.Offset) end
				end
				for _, c in ipairs(W.Inside.raw[self].Kids) do
					if c.ClassName == "UISizeConstraint" and c.MaxSize then v = Vector2.new(math.min(v.X, c.MaxSize.X), math.min(v.Y, c.MaxSize.Y)) end
				end
			end
			return v
		end
	end
	for _, name in ipairs({ "PanelKit", "ItemPicture", "ComboSigns", "InventoryController", ... }) do W.Real(name) end
	for _, name in ipairs({ "SellPlacedRequest", "RunStats", "SellRequest", "InventoryUpdate" }) do
		local r = W.New("RemoteEvent")
		r.Name, r.Parent = name, W.Inside.Remotes
	end
	for _, name in ipairs({ "BuildUI", "InventoryUI", "ProgressUI" }) do
		local g = W.New("ScreenGui")
		g.Name, g.Enabled, g.Parent = name, name ~= "InventoryUI", W.PlayerGui
	end
end

---------------------------------------------------------------- time and hands
function C.Step(s)
	for _ = 1, math.max(math.floor((s or 1 / 60) * 60 + 0.5), 1) do
		S.time = W.Now
		if C.Me:GetAttribute("CastleComing") and W.Now >= (C.Ticked or 0) then -- (a design goes up in the service's own loop)
			C.Ticked = W.Now + 0.1
			S.tick()
		end
		S.flush()
		C.Sync()
		W.Step(1 / 60)
	end
end
function C.Look(from, at, fov)
	W.Camera.CFrame, W.Camera.FieldOfView = CFrame.lookAt(from, at), fov or 70
end
function C.PointAt(x, y)
	W.UIS.At = Vector2.new(x, y)
	if C.Touching then W.UIS.TouchTapInWorld:Fire(W.UIS.At, false) end
	W.UIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = Vector3.new(x, y, 0) }, false)
end
function C.Point(v)
	local p, on = W.Camera:WorldToViewportPoint(v)
	assert(on, "off the screen: " .. tostring(v))
	C.PointAt(p.X, p.Y)
end
local left = { UserInputType = Enum.UserInputType.MouseButton1 }
function C.Down() W.UIS.InputBegan:Fire(left, false) end
function C.Up() W.UIS.InputEnded:Fire(left, false) end
function C.Click() C.Down() C.Step() C.Up() C.Step() end
function C.Right(s)
	local i = { UserInputType = Enum.UserInputType.MouseButton2 }
	W.UIS.InputBegan:Fire(i, false)
	C.Step(s or 0.05)
	W.UIS.InputEnded:Fire(i, false)
	C.Step()
end
function C.Hold(name, down)
	for id, b in pairs(C.Binds) do
		for _, k in ipairs(b.Keys) do
			if k.Name == name then b.Fn(id, down and Enum.UserInputState.Begin or Enum.UserInputState.End) return true end
		end
	end
	return false
end
function C.Key(name)
	local was = C.Hold(name, true)
	C.Step()
	C.Hold(name, false)
	return was
end
local function shown(o) while o do if o.ClassName == "ScreenGui" then return o.Enabled end if o.Visible == false then return false end o = o.Parent end return false end
C.Shown = shown
function C.Find(name, under)
	for _, o in ipairs((under or W.PlayerGui):GetDescendants()) do if o.Name == name and o.IsA(o, "GuiObject") and shown(o) then return o end end
	return nil
end
function C.Press(o)
	if type(o) == "string" then o = assert(C.Find(o), "no " .. o) end
	assert(shown(o), "hidden: " .. o.Name)
	o.MouseButton1Down:Fire()
	o.Activated:Fire()
	C.Step()
end
-- a finger on a grip
function C.Finger(o, x, y)
	local f = { UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(x, y, 0) }
	o.InputBegan:Fire(f)
	return {
		To = function(a, b) f.Position = Vector3.new(a, b, 0) W.UIS.InputChanged:Fire(f, false) C.Step() end,
		Up = function() W.UIS.InputEnded:Fire(f, false) C.Step() end,
	}
end
-- the line at the part as one text
function C.Words()
	local line = C.Find("Words")
	if not line then return nil end
	local list = {}
	for _, l in ipairs(line:GetChildren()) do if l.Name == "Word" then table.insert(list, l.Text) end end
	return table.concat(list, " ")
end

---------------------------------------------------------------- the picture
local function cf(c) return { c.X, c.Y, c.Z, c.RightVector.X, c.RightVector.Y, c.RightVector.Z, c.UpVector.X, c.UpVector.Y, c.UpVector.Z, -c.LookVector.X, -c.LookVector.Y, -c.LookVector.Z } end
local ROUND = { Cylinder = "c", Ball = "s" }
local function boxOf(p, group, see)
	return { g = group, k = p.ClassName == "WedgePart" and "w" or p.Shape and ROUND[p.Shape.Name] or "b", m = cf(p.CFrame), s = { p.Size.X, p.Size.Y, p.Size.Z }, c = "#" .. p.Color:ToHex(), t = see }
end
function C.Shot()
	local ws = W.Workspace
	local out = { boxes = {}, frames = {}, lights = {}, views = {}, cam = { m = cf(W.Camera.CFrame), fov = W.Camera.FieldOfView, w = W.Camera.ViewportSize.X, h = W.Camera.ViewportSize.Y } }
	local light = {} -- [instance] = { outline, fill }
	local build = ws:FindFirstChild("ClientBuild")
	for _, h in ipairs(build and build:GetDescendants() or {}) do
		if h.ClassName == "Highlight" and h.Enabled and h.Adornee then
			table.insert(out.lights, { c = "#" .. h.OutlineColor:ToHex(), f = "#" .. h.FillColor:ToHex(), t = h.FillTransparency })
			light[h.Adornee] = #out.lights
		elseif h.ClassName == "BoxHandleAdornment" then
			table.insert(out.frames, { m = cf(h.CFrame), s = { h.Size.X, h.Size.Y, h.Size.Z }, c = "#" .. h.Color3:ToHex(), t = h.Transparency, z = h.ZIndex or 0 })
		end
	end
	-- (Drawn: as the ghosts are, in its style and with what a special room has at its walls; else the boxes one bumps into)
	local function drawn(m)
		local id, body = m:GetAttribute("CastleId"), W.Shared("Util", "CastleBody")
		local part = C.Mirror.State().Plan.Parts[id]
		if not part then return end
		local at, cuts = body.Cells(part), table.clone(S.CS:Ways().Cuts[id])
		if cuts.Pointed and not string.match(m:GetAttribute("Seams") or "", "P$") then cuts.Pointed = nil end -- (it makes way for the turret in the hand)
		cuts.Room = m:GetAttribute("Room") ~= nil or nil
		local list = table.clone(W.Shared("Util", "CastleSketch").Of(part.Shape, m:GetAttribute("Look") or m:GetAttribute("Style"), cuts, nil, m:GetAttribute("Trim")))
		local kind = W.Shared("Util", "RoomRules").KindOf({ Room = m:GetAttribute("Room") })
		if kind then
			local spots = {}
			for side, u in string.gmatch(m:GetAttribute("RoomSpots") or "", "(%d+):([%d%.%-]+)") do table.insert(spots, { Side = tonumber(side), U = tonumber(u) }) end
			for _, b in ipairs(W.Shared("Util", "RoomModels").Boxes(kind, { Dye = W.Shared("Util", "RoomModels").Dye(m:GetAttribute("Look") or m:GetAttribute("Style"), m:GetAttribute("Trim")), Spots = spots, Corner = m:GetAttribute("RoomTop") or 0, Serves = #spots, Snacks = {} })) do table.insert(list, b) end
		end
		local see = m.PrimaryPart.LocalTransparencyModifier
		for _, b in ipairs(see < 0.99 and list or {}) do
			table.insert(out.boxes, { g = light[m] or 0, k = b.Kind == "Wedge" and "w" or "b", m = cf(at * b.CFrame), s = { b.Size.X, b.Size.Y, b.Size.Z }, c = "#" .. b.Color:ToHex(), t = 1 - (1 - see) * (1 - (b.Clear or 0)) })
		end
		return true
	end
	for _, f in ipairs(ws:FindFirstChild("CastleLinks") and ws.CastleLinks:GetChildren() or {}) do table.insert(out.boxes, boxOf(f, 0, f.Transparency)) end
	for _, m in ipairs(ws.Placed:GetChildren()) do
		local shape = m:GetAttribute("Shape")
		for _, p in ipairs(shape and C.Drawn and drawn(m) and {} or m:GetDescendants()) do
			if p:IsA("BasePart") then
				local see = shape and (p.Name == "Hitbox" or p.Name == "Frame") and 1 or shape and 0 or p.Transparency
				see = 1 - (1 - see) * (1 - p.LocalTransparencyModifier)
				if see < 0.99 then
					local b = boxOf(p, light[m] or 0, see)
					if shape then
						local c = PLAIN[shape]
						b.c = ("#%02x%02x%02x"):format(c[1], c[2], c[3])
						if p.Name == "Ladder" then b.c = "#8a6238" end
					end
					table.insert(out.boxes, b)
				end
			end
		end
	end
	for _, f in ipairs(build and build:GetDescendants() or {}) do
		if f:IsA("BasePart") and f.Transparency < 0.99 then
			local m = f.Parent
			while m and m ~= ws and not light[m] do m = m.Parent end
			table.insert(out.boxes, boxOf(f, light[m] or 0, f.Transparency))
		end
	end
	for _, f in ipairs(ws:FindFirstChild("SpawnRifts") and ws.SpawnRifts:GetDescendants() or {}) do
		if f:IsA("BasePart") then table.insert(out.boxes, boxOf(f, 0, f.Transparency)) end
	end
	-- the player
	local me, skin, shirt = C.Body.CFrame, "#f2c79a", "#3a76c4"
	for _, b in ipairs({ { 0, 1.5, 0, 1.2, 1.2, 1.2, skin }, { 0, 0, 0, 2, 2, 1, shirt }, { -1.5, 0, 0, 1, 2, 1, skin }, { 1.5, 0, 0, 1, 2, 1, skin }, { -0.5, -2, 0, 1, 2, 1, "#33363f" }, { 0.5, -2, 0, 1, 2, 1, "#33363f" } }) do
		table.insert(out.boxes, { g = 0, k = "b", m = cf(me * CFrame.new(b[1], b[2], b[3])), s = { b[4], b[5], b[6] }, c = b[7], t = 0 })
	end
	out.gui = Cockpit.Gui(W, function(o)
		if o.ClassName ~= "ViewportFrame" then return nil end
		local v = { boxes = {}, m = cf(o.CurrentCamera.CFrame), fov = o.CurrentCamera.FieldOfView, w = o.AbsoluteSize.X, h = o.AbsoluteSize.Y }
		for _, p in ipairs(o:GetDescendants()) do if p:IsA("BasePart") and p.Transparency < 0.95 then table.insert(v.boxes, boxOf(p, 0, p.Transparency)) end end
		table.insert(out.views, v)
		return #out.views
	end)
	return out
end
return C
