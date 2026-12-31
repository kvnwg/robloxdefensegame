-- SideMarkerController: shows where the monsters will come from when a side of the map opens (user request 2026-12-31: "right
-- now the monsters just rush in from 4 different poihnts on the map, but i feel like it's just kind of brain dead with no
-- strategy"; Services.SpawnSides, Util.SideRules). In the break before the side's first wave its rift tears open (a ring over
-- the ground, its pillar of light flares, sparks, a low crack) and a red pin with a monster's eyes points at it for a few
-- seconds: from the screen's edge while the rift is out of view, over the rift while it is in view. No text, no toast (D34).
-- While the castle's build screen is open (player attribute CastleBuilding) a pin stays on every open side: what one builds against.
-- A run's first break shows the first side the same way, a CONTINUE all the open ones. The pin never takes a tap.
-- RunState: SidesOpen, Side1At .. Side4At. Tuning: Data.UI.SideMarker.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UIData = require(ReplicatedStorage.Shared.Data.UI)
local SideRules = require(ReplicatedStorage.Shared.Util.SideRules)
local UIKit = require(script.Parent.UIKit)

local SideMarkerController = {}

local player = Players.LocalPlayer
local CFG = UIData.SideMarker
local C = UIKit.T.Color

local runState
local root     -- the pins' layer (cutscenes switch ScreenGuis off and on by themselves, so this hides instead)
local pins = {}  -- [side] = pin
local shown = 0  -- the sides this client has shown
local stepping = nil
local startedAt = os.clock()

local function center(props)
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.BorderSizePixel = 0
	props.Active = false
	return props
end

------------------------------------------------------------------ the pin
-- A drop: a disc and a square of half its size in one quarter of it, turned to where it points, so its sides run on from the
-- disc without a corner. Two layers, dark under red: the outline goes round both.
local function buildPin(i)
	local holder = UIKit.new("Frame", center({ Name = "Side" .. i, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }), root)
	local pop = UIKit.new("UIScale", { Scale = 0 }, holder)
	local ring = UIKit.new("Frame", center({ Name = "Pulse", Size = UDim2.fromOffset(CFG.Size, CFG.Size), BackgroundTransparency = 1, ZIndex = 1 }), holder)
	UIKit.corner(ring, CFG.Size)
	local ringStroke = UIKit.stroke(ring, 3, C.Red)
	ringStroke.Transparency = 1
	local tips = {}
	for layer, look in ipairs({ { CFG.Outline * 2, C.Ink }, { 0, C.Red } }) do
		local size = CFG.Size + look[1]
		local tip = UIKit.new("Frame", center({ Name = "Tip" .. layer, Size = UDim2.fromOffset(size / 2, size / 2), BackgroundColor3 = look[2], ZIndex = layer * 2 }), holder)
		UIKit.corner(tip, CFG.TipRadius)
		table.insert(tips, { Frame = tip, Out = size / 4 * math.sqrt(2) })
		local head = UIKit.new("Frame", center({ Name = "Head" .. layer, Size = UDim2.fromOffset(size, size), BackgroundColor3 = look[2], ZIndex = layer * 2 }), holder)
		UIKit.corner(head, CFG.Size)
	end
	local inner = UIKit.new("Frame", center({ Name = "Inner", Size = UDim2.fromOffset(CFG.Inner, CFG.Inner), BackgroundColor3 = C.Well, ZIndex = 5 }), holder)
	UIKit.corner(inner, CFG.Inner)
	local E = CFG.Eye
	for _, side in ipairs({ -1, 1 }) do
		local eye = UIKit.new("Frame", center({ Name = "Eye", Size = UDim2.fromOffset(E.Size, E.Size), BackgroundColor3 = C.Gold, ZIndex = 6,
			Position = UDim2.new(0.5, side * E.X, 0.5, E.Y) }), inner)
		UIKit.corner(eye, E.Size)
		UIKit.new("Frame", center({ Name = "Lid", Size = UDim2.fromOffset(E.LidWidth, E.LidHeight), BackgroundColor3 = C.Well, ZIndex = 7,
			Position = UDim2.new(0.5, side * E.X, 0.5, E.Y + E.LidY), Rotation = -side * E.LidTurn }), inner)
	end
	TweenService:Create(pop, TweenInfo.new(CFG.In, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return { Holder = holder, Pop = pop, Ring = ring, RingStroke = ringStroke, Tips = tips, Seen = 0, Pulse = 0 }
end

local function dropPin(i)
	local pin = pins[i]
	if not pin then return end
	pins[i] = nil
	local out = TweenService:Create(pin.Pop, TweenInfo.new(CFG.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
	out.Completed:Connect(function() pin.Holder:Destroy() end)
	out:Play()
end

local function building() return player:GetAttribute("CastleBuilding") == true end

-- where the pin for a rift at `at` belongs and which way it points (a unit vector on the screen)
local function aim(cam, at): (Vector2, Vector2)
	local vp = cam.ViewportSize
	local m = vp.Y < CFG.SmallBelow and CFG.SmallMargin or CFG.Margin
	if building() then m = vp.Y < CFG.SmallBelow and CFG.BuildSmall or CFG.Build end
	local lo, hi = Vector2.new(m.Left, m.Top), Vector2.new(vp.X - m.Right, vp.Y - m.Bottom)
	local p = cam:WorldToViewportPoint(at + Vector3.new(0, CFG.Over, 0))
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
	local to = at - cam.CFrame.Position
	local bearing = math.atan2(to.Z * flat.X - to.X * flat.Z, to.X * flat.X + to.Z * flat.Z)
	local x, y, dx, dy = SideRules.Pin(lo, hi, p.X, p.Y, p.Z > 0, bearing)
	return Vector2.new(x, y), Vector2.new(dx, dy)
end

local function canSee()
	return not (player:GetAttribute("MenuOpen") == true or player:GetAttribute("CutsceneUp") == true
		or player:GetAttribute("HudHidden") == true and not building() or player:GetAttribute("BossCardUp") == true
		or (player:GetAttribute("LoadingDone") ~= true and os.clock() - startedAt < 60)) -- (behind the loading screen)
end

local function step(dt)
	local cam = workspace.CurrentCamera
	local see = canSee() and cam ~= nil
	root.Visible = see
	if not see then return end
	for i, pin in pairs(pins) do
		local at = SideRules.SpotOf(runState, i)
		pin.Seen += dt
		if not at or pin.Seen >= CFG.Seconds and not building() then
			dropPin(i)
			continue
		end
		local want, dir = aim(cam, at)
		local k = pin.At and 1 - math.exp(-CFG.Follow * dt) or 1
		pin.At = pin.At and pin.At:Lerp(want, k) or want
		local d = pin.Dir and pin.Dir:Lerp(dir, k) or dir
		pin.Dir = d.Magnitude > 1e-3 and d.Unit or dir
		pin.Holder.Position = UDim2.fromOffset(pin.At.X, pin.At.Y)
		for _, tip in ipairs(pin.Tips) do
			tip.Frame.Position = UDim2.fromOffset(pin.Dir.X * tip.Out, pin.Dir.Y * tip.Out)
			tip.Frame.Rotation = math.deg(math.atan2(pin.Dir.Y, pin.Dir.X)) + 45
		end
		local P = CFG.Pulse
		pin.Pulse = (pin.Pulse + dt) % P.Every
		local r = math.clamp(pin.Pulse / P.Seconds, 0, 1)
		local size = CFG.Size * (1 + (P.Grow - 1) * r)
		pin.Ring.Size = UDim2.fromOffset(size, size)
		pin.RingStroke.Transparency = 0.25 + 0.75 * r
	end
	if next(pins) == nil and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

------------------------------------------------------------------ the rift opens
local function openRift(at)
	local R = CFG.Rift
	-- the rift's model comes with its side (Services.SpawnRifts); its parts can take a moment to arrive
	local folder = workspace:FindFirstChild("SpawnRifts") or workspace:WaitForChild("SpawnRifts", R.Wait)
	local rift, until_ = nil, os.clock() + R.Wait
	while folder and not rift and os.clock() < until_ do
		for _, m in ipairs(folder:GetChildren()) do
			local hole = m:FindFirstChild("Hole")
			if hole and (hole.Position - at).Magnitude < 4 then rift = m end
		end
		if not rift then task.wait(0.1) end
	end
	local glow, halo = rift and rift:FindFirstChild("Core"), rift and rift:FindFirstChild("Halo")
	-- a ring runs out over the ground
	local ring = Instance.new("Part")
	ring.Name = "RiftRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = halo and halo.Color or C.Violet
	ring.Transparency = 0.35
	ring.Size = Vector3.new(0.4, 8, 8)
	ring.CFrame = CFrame.new(at + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace:FindFirstChild("ClientFx") or workspace
	local out = TweenService:Create(ring, TweenInfo.new(R.RingSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.4, R.Ring, R.Ring), Transparency = 1 })
	out.Completed:Connect(function() ring:Destroy() end)
	out:Play()
	if not rift then return end
	local burst = glow and glow:FindFirstChild("Burst")
	if burst then burst:Emit(R.Sparks) end
	local info = TweenInfo.new(R.FlareSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, name in ipairs({ "Column", "ColumnCore" }) do
		local beam = rift:FindFirstChild(name, true)
		if beam then
			local w0, w1 = beam.Width0, beam.Width1
			beam.Width0, beam.Width1 = w0 * R.Flare, w1 * R.Flare
			TweenService:Create(beam, info, { Width0 = w0, Width1 = w1 }):Play()
		end
	end
	local light = glow and glow:FindFirstChildOfClass("PointLight")
	if light then
		local base = light.Brightness
		light.Brightness = base * R.Light
		TweenService:Create(light, info, { Brightness = base }):Play()
	end
end

------------------------------------------------------------------ RunState
local function build() -- the build screen opened: a pin on every open side
	for i = 1, building() and shown or 0 do
		if not pins[i] and SideRules.SpotOf(runState, i) then
			pins[i] = buildPin(i)
			pins[i].Seen = CFG.Seconds
		end
	end
	if next(pins) then stepping = stepping or RunService.RenderStepped:Connect(step) end
end
local function refresh(quiet)
	local open = tonumber(runState:GetAttribute("SidesOpen")) or 0
	for i in pairs(pins) do
		if i > open then dropPin(i) end
	end
	local from = shown + 1
	shown = open
	if open < from then return end
	for i = from, open do
		local at = SideRules.SpotOf(runState, i)
		if at then
			dropPin(i)
			pins[i] = buildPin(i)
			if not quiet then task.spawn(openRift, at) end
		end
	end
	if not quiet then
		local ok, A = pcall(require, script.Parent.AudioController)
		if ok and type(A) == "table" and A.Play then A.Play(CFG.Sound) end
	end
	stepping = stepping or RunService.RenderStepped:Connect(step)
end

function SideMarkerController:Start()
	runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = UIKit.new("ScreenGui", { Name = "SideMarkerUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = CFG.DisplayOrder,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	root = UIKit.new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, Visible = false }, gui)
	runState:GetAttributeChangedSignal("SidesOpen"):Connect(function() refresh(false) end)
	player:GetAttributeChangedSignal("CastleBuilding"):Connect(build)
	refresh(true) -- joined a run that is going: where its monsters come from
end

return SideMarkerController
