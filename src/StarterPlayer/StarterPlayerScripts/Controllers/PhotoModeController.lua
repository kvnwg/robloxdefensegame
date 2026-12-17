-- PhotoModeController: optional photo mode (Luxury pass 6).
--  * A "PHOTO" button shows for UI.PhotoMode.ButtonSeconds after the reveal of a Legendary or rarer pull
--    (Remotes.RollResult; waits for the reveal build-up via RollUI's BuildupUntil attribute). Also opened
--    from the Settings panel (PhotoModeController.Open()).
--  * Photo mode: hides every ScreenGui (remembered, restored on exit; guis that try to turn on meanwhile
--    are held off) and the core UI, stops character control (PlayerModule controls; the character keeps
--    standing), and gives a free orbit camera around a movable focus point:
--      PC:      WASD move, Q/E down/up, Shift faster, hold mouse button + drag to look, wheel to zoom
--      Touch:   one-finger drag to look, pinch to zoom, two-finger drag to move
--      Gamepad: left stick move, right stick look, L2/R2 zoom, X filter, Y hide bar, B exit
--    FILTER cycles ColorCorrection presets (UI.PhotoMode.Filters), HIDE hides the bar (tap / click / H /
--    Y shows it again), EXIT (or Esc / B) restores everything.
-- PUBLIC: PhotoModeController.Open(), .Close(), .IsOpen()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")

local UIData = require(RS.Shared.Data.UI)
local Rarities = require(RS.Shared.Data.Rarities)
local UIKit = require(script.Parent.UIKit)

local PM = UIData.PhotoMode or {}
local PhotoModeController = {}

local player = Players.LocalPlayer
local isOpen = false
local saved = nil
local gui, photoBtn, btnTimer, bar, hint, filterBtn, hideBtn
local cc
local filterIndex = 1
local focus, yaw, pitch, dist = Vector3.zero, 0, -15, 14
local touches = {} -- InputObject -> last Vector2
local touchMoved = 0
local mouseDrag = nil
local mouseMoved = 0
local barHidden = false
local conns = {}

local CORE_TYPES = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu }

local function getControls()
	local ok, controls = pcall(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		return pm and require(pm):GetControls()
	end)
	return ok and controls or nil
end

local function audio()
	local ok, a = pcall(require, script.Parent.AudioController)
	return ok and a or nil
end

local function rootPart()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

---------------------------------------------------------------- filters
local function applyFilter()
	local list = PM.Filters or { { Name = "Natural" } }
	local f = list[filterIndex] or list[1]
	if cc then
		cc.Saturation = f.Saturation or 0
		cc.Contrast = f.Contrast or 0
		cc.Brightness = f.Brightness or 0
		cc.TintColor = f.TintColor or Color3.new(1, 1, 1)
	end
	if filterBtn then
		filterBtn.Text = "\u{1F3A8} " .. string.upper(f.Name or "Filter")
	end
end

local function nextFilter()
	local list = PM.Filters or {}
	filterIndex = filterIndex % math.max(#list, 1) + 1
	applyFilter()
end

---------------------------------------------------------------- bar
local function setBarHidden(h)
	barHidden = h
	if bar then
		bar.Visible = isOpen and not h
	end
	if hint then
		hint.Visible = isOpen and not h
	end
end

local function hintText()
	local pref = UIS.PreferredInput
	if pref == Enum.PreferredInput.Touch then
		return "Drag to look \u{2022} Pinch to zoom \u{2022} Two fingers to move"
	elseif pref == Enum.PreferredInput.Gamepad then
		return "Left stick move \u{2022} Right stick look \u{2022} L2/R2 zoom \u{2022} X filter \u{2022} Y hide \u{2022} B exit"
	end
	return "WASD move \u{2022} Q/E down/up \u{2022} Hold mouse + drag to look \u{2022} Wheel zoom \u{2022} F filter \u{2022} H hide \u{2022} Esc exit"
end

local function buildGui()
	if gui then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "PhotoUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60 -- above RevealUI (20) and CoinFly (26)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- PHOTO button after a big pull
	photoBtn = UIKit.button(gui, {
		Name = "PhotoButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.62, 0),
		Size = UDim2.fromOffset(148, 48), Text = "PHOTO", BackgroundColor3 = UIKit.T.Color.Panel, Max = 18, Icon = "Range",
		Visible = false, Tooltip = "Photo mode: hide the UI and fly the camera",
	})
	btnTimer = UIKit.new("Frame", {
		Name = "Timer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -5), Size = UDim2.new(1, -16, 0, 4),
		BackgroundColor3 = UIKit.T.Color.Gold, BorderSizePixel = 0, ZIndex = 5,
	}, photoBtn)
	photoBtn.TextColor3 = UIKit.T.Color.Text
	photoBtn.Activated:Connect(function()
		PhotoModeController.Open()
	end)

	-- photo mode bar
	bar = UIKit.new("Frame", {
		Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(470, 60), BackgroundTransparency = 1, Visible = false,
	}, gui)
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(470, 60) }, bar)
	bar.Size = UDim2.new(0.94, 0, 0, 60)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)
	filterBtn = UIKit.button(bar, { Size = UDim2.new(0.42, 0, 0, 52), BackgroundColor3 = UIKit.T.Color.Neutral, Max = 18, LayoutOrder = 1, Tooltip = "Change the color filter" })
	filterBtn.Activated:Connect(nextFilter)
	hideBtn = UIKit.button(bar, { Size = UDim2.new(0.24, 0, 0, 52), Text = "HIDE", BackgroundColor3 = UIKit.T.Color.Neutral, Max = 18, LayoutOrder = 2, Tooltip = "Hide these buttons (tap to show)" })
	hideBtn.Activated:Connect(function()
		setBarHidden(true)
	end)
	local exitBtn = UIKit.button(bar, { Size = UDim2.new(0.24, 0, 0, 52), Text = "EXIT", BackgroundColor3 = UIKit.T.Color.Neutral, Max = 18, LayoutOrder = 3, Tooltip = "Leave photo mode" })
	exitBtn.Activated:Connect(function()
		PhotoModeController.Close()
	end)
	hint = UIKit.label(gui, {
		Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.new(0.9, 0, 0, 26), Max = 16, Visible = false, Text = "",
	})
	applyFilter()
end

---------------------------------------------------------------- PHOTO button after big pulls
local btnToken = 0
local function showPhotoButton()
	buildGui()
	btnToken += 1
	local my = btnToken
	local seconds = PM.ButtonSeconds or 8
	photoBtn.Visible = true
	UIKit.popIn(photoBtn)
	btnTimer.Size = UDim2.new(1, -16, 0, 4)
	local t0 = os.clock()
	task.spawn(function()
		while my == btnToken and photoBtn.Visible do
			local left = 1 - (os.clock() - t0) / seconds
			if left <= 0 or isOpen then
				break
			end
			btnTimer.Size = UDim2.new(left, -16 * left, 0, 4)
			task.wait(0.1)
		end
		if my == btnToken then
			photoBtn.Visible = false
		end
	end)
end

local function onRollResult(result)
	if type(result) ~= "table" or result.Kind == "Multiplier" then
		return
	end
	local r = Rarities.ById and Rarities.ById[tostring(result.Rarity)]
	if not r or (r.Order or 0) < (PM.MinTierOrder or 5) then
		return
	end
	btnToken += 1
	local my = btnToken
	task.spawn(function()
		task.wait(0.2)
		-- wait for the reveal build-up (RevealController marks RollUI.BuildupUntil)
		local pg = player:FindFirstChild("PlayerGui")
		local rollGui = pg and pg:FindFirstChild("RollUI")
		local untilT = rollGui and tonumber(rollGui:GetAttribute("BuildupUntil")) or 0
		local waited = 0
		while os.clock() < untilT and waited < 15 and my == btnToken do
			waited += task.wait(0.1)
		end
		task.wait(PM.ButtonDelay or 0.6)
		if my == btnToken and not isOpen then
			showPhotoButton()
		end
	end)
end

---------------------------------------------------------------- camera
local function clampFocus()
	local root = rootPart()
	local center = root and root.Position or (saved and saved.Center) or focus
	local off = focus - center
	local max = PM.MaxRange or 220
	if off.Magnitude > max then
		focus = center + off.Unit * max
	end
end

local function cameraStep(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local move = Vector3.zero
	local fast = 1
	if not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) then move += Vector3.new(0, 0, -1) end
		if UIS:IsKeyDown(Enum.KeyCode.S) then move += Vector3.new(0, 0, 1) end
		if UIS:IsKeyDown(Enum.KeyCode.A) then move += Vector3.new(-1, 0, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.D) then move += Vector3.new(1, 0, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then move += Vector3.new(0, -1, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then fast = PM.FastMultiplier or 2.5 end
	end
	-- gamepad sticks / triggers
	local okPad, state = pcall(UIS.GetGamepadState, UIS, Enum.UserInputType.Gamepad1)
	if okPad and state then
		for _, io in ipairs(state) do
			local p = io.Position
			if io.KeyCode == Enum.KeyCode.Thumbstick1 and p.Magnitude > 0.15 then
				move += Vector3.new(p.X, 0, -p.Y)
			elseif io.KeyCode == Enum.KeyCode.Thumbstick2 and p.Magnitude > 0.15 then
				yaw -= p.X * (PM.GamepadLook or 140) * dt
				pitch += p.Y * (PM.GamepadLook or 140) * dt
			elseif io.KeyCode == Enum.KeyCode.ButtonR2 and p.Z > 0.1 then
				dist -= p.Z * 30 * dt
			elseif io.KeyCode == Enum.KeyCode.ButtonL2 and p.Z > 0.1 then
				dist += p.Z * 30 * dt
			end
		end
	end
	local yawCF = CFrame.Angles(0, math.rad(yaw), 0)
	local flat = Vector3.new(move.X, 0, move.Z)
	if flat.Magnitude > 1 then
		flat = flat.Unit
	end
	focus += yawCF:VectorToWorldSpace(flat) * (PM.MoveSpeed or 28) * fast * dt
	focus += Vector3.new(0, math.clamp(move.Y, -1, 1) * (PM.VerticalSpeed or 18) * fast * dt, 0)
	clampFocus()
	pitch = math.clamp(pitch, PM.MinPitch or -85, PM.MaxPitch or 60)
	dist = math.clamp(dist, PM.MinDistance or 3, PM.MaxDistance or 70)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.new(focus) * yawCF * CFrame.Angles(math.rad(pitch), 0, 0) * CFrame.new(0, 0, dist)
	cam.Focus = CFrame.new(focus)
end

---------------------------------------------------------------- input
local function connectInput()
	table.insert(conns, UIS.InputBegan:Connect(function(input, processed)
		local kc, t = input.KeyCode, input.UserInputType
		if kc == Enum.KeyCode.Escape or kc == Enum.KeyCode.ButtonB then
			PhotoModeController.Close()
			return
		end
		if processed then
			return
		end
		if kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonX then
			nextFilter()
		elseif kc == Enum.KeyCode.H or kc == Enum.KeyCode.ButtonY then
			setBarHidden(not barHidden)
		elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 then
			mouseDrag = input
			mouseMoved = 0
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
	end))
	table.insert(conns, UIS.InputChanged:Connect(function(input, processed)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement and mouseDrag then
			local d = input.Delta
			mouseMoved += d.Magnitude
			yaw -= d.X * (PM.LookSensitivity or 0.3)
			pitch -= d.Y * (PM.LookSensitivity or 0.3)
		elseif t == Enum.UserInputType.MouseWheel and not processed then
			dist -= input.Position.Z * (PM.WheelStep or 3)
		end
	end))
	table.insert(conns, UIS.InputEnded:Connect(function(input)
		if mouseDrag and input.UserInputType == mouseDrag.UserInputType then
			mouseDrag = nil
			UIS.MouseBehavior = Enum.MouseBehavior.Default
			if mouseMoved < 6 and barHidden then
				setBarHidden(false)
			end
		end
	end))
	-- touch: 1 finger look, 2 fingers pinch zoom + pan
	table.insert(conns, UIS.TouchStarted:Connect(function(input, processed)
		if processed then
			return
		end
		touches[input] = Vector2.new(input.Position.X, input.Position.Y)
		touchMoved = 0
	end))
	table.insert(conns, UIS.TouchMoved:Connect(function(input)
		local last = touches[input]
		if not last then
			return
		end
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		local list = {}
		for io in pairs(touches) do
			table.insert(list, io)
		end
		if #list == 1 then
			local d = pos - last
			touchMoved += d.Magnitude
			yaw -= d.X * (PM.LookSensitivity or 0.3)
			pitch -= d.Y * (PM.LookSensitivity or 0.3)
		elseif #list >= 2 then
			local other = list[1] == input and list[2] or list[1]
			local op = touches[other]
			local before = (last - op).Magnitude
			local after = (pos - op).Magnitude
			dist -= (after - before) / 300 * (PM.PinchSpeed or 30)
			-- half the finger's movement pans the focus (both fingers moving = full pan)
			local d = (pos - last) * 0.5
			touchMoved += d.Magnitude
			local yawCF = CFrame.Angles(0, math.rad(yaw), 0)
			local panScale = dist / 300
			focus += yawCF:VectorToWorldSpace(Vector3.new(-d.X, 0, -d.Y)) * panScale
		end
		touches[input] = pos
	end))
	table.insert(conns, UIS.TouchEnded:Connect(function(input)
		if touches[input] then
			touches[input] = nil
			if next(touches) == nil and touchMoved < 8 and barHidden then
				setBarHidden(false)
			end
		end
	end))
end

---------------------------------------------------------------- open / close
local function holdGuiOff(g)
	if not g:IsA("ScreenGui") or g == gui or saved.Guis[g] ~= nil then
		return
	end
	saved.Guis[g] = g.Enabled
	g.Enabled = false
	table.insert(conns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if isOpen and g.Enabled then
			saved.Guis[g] = true -- it wants to be on: remember, keep it off for now
			g.Enabled = false
		end
	end))
end

function PhotoModeController.IsOpen()
	return isOpen
end

function PhotoModeController.Open()
	if isOpen then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return -- another camera effect (wave sweep) is running
	end
	buildGui()
	btnToken += 1
	photoBtn.Visible = false
	-- leave build mode first (its camera ease and ghost)
	pcall(function()
		local BuildController = require(script.Parent.BuildController)
		if BuildController.IsBuilding() then
			BuildController.Stop()
		end
	end)
	isOpen = true
	local root = rootPart()
	saved = {
		CameraType = cam.CameraType, CFrame = cam.CFrame, FieldOfView = cam.FieldOfView,
		Guis = {}, Core = {}, Center = root and root.Position or cam.Focus.Position,
	}
	-- hide UI
	local pg = player:WaitForChild("PlayerGui")
	for _, g in ipairs(pg:GetChildren()) do
		holdGuiOff(g)
	end
	table.insert(conns, pg.ChildAdded:Connect(function(g)
		if isOpen then
			holdGuiOff(g)
		end
	end))
	for _, t in ipairs(CORE_TYPES) do
		local ok, on = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, t)
		saved.Core[t] = ok and on or false
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	-- freeze the character (keeps standing)
	local controls = getControls()
	if controls then
		controls:Disable()
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:Move(Vector3.zero)
	end
	local inputs = RS:FindFirstChild("Inputs")
	local play = inputs and inputs:FindFirstChild("PlayContext")
	if play then
		saved.PlayContext = play
		saved.PlayEnabled = play.Enabled
		play.Enabled = false
	end
	-- camera starts where the player was looking
	local look = cam.CFrame.LookVector
	focus = cam.Focus.Position
	dist = math.clamp((cam.CFrame.Position - focus).Magnitude, PM.MinDistance or 3, PM.StartDistance or 14)
	yaw = math.deg(math.atan2(-look.X, -look.Z))
	pitch = math.deg(math.asin(math.clamp(look.Y, -1, 1)))
	-- filter
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "PhotoModeFilter"
	cc.Parent = Lighting
	applyFilter()
	hint.Text = hintText()
	setBarHidden(false)
	connectInput()
	RunService:BindToRenderStep("PhotoMode", Enum.RenderPriority.Camera.Value + 5, cameraStep)
	local a = audio()
	if a and a.Play then
		a.Play("PhotoShutter")
	end
end

function PhotoModeController.Close()
	if not isOpen then
		return
	end
	isOpen = false
	RunService:UnbindFromRenderStep("PhotoMode")
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	conns = {}
	touches = {}
	mouseDrag = nil
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	if cc then
		cc:Destroy()
		cc = nil
	end
	local cam = workspace.CurrentCamera
	local s = saved or { Guis = {}, Core = {} }
	saved = nil
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
		if s.CFrame then
			cam.CFrame = s.CFrame
		end
		if s.FieldOfView then
			cam.FieldOfView = s.FieldOfView
		end
	end
	for g, enabled in pairs(s.Guis) do
		if g.Parent then
			g.Enabled = enabled
		end
	end
	for t, on in pairs(s.Core) do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, on)
	end
	local controls = getControls()
	if controls then
		controls:Enable()
	end
	if s.PlayContext then
		s.PlayContext.Enabled = s.PlayEnabled ~= false
	end
	setBarHidden(false)
end

function PhotoModeController:Start()
	buildGui()
	local remotes = RS:WaitForChild("Remotes")
	remotes:WaitForChild("RollResult").OnClientEvent:Connect(onRollResult)
	-- a rare-pull cutscene keeps PhotoUI on (for photo mode), so an earlier pull's PHOTO button would sit on top of it:
	-- put the button away when one starts (this pull offers its own after its build-up)
	player:GetAttributeChangedSignal("CutsceneUp"):Connect(function()
		if player:GetAttribute("CutsceneUp") and photoBtn and photoBtn.Visible then
			btnToken += 1
			photoBtn.Visible = false
		end
	end)
end

return PhotoModeController
