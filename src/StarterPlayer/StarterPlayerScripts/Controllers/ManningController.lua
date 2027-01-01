-- ManningController: manning your own turrets (user request 2026-12-16: "u should be able to press e on a turret to
-- man that turret. and press e to dismount. when manning -ur automatically and only in first person, u shoot 1.5x
-- faster and do 1.5x more damage. make sure taht's written as a buffer somewhere on the screen that makes sense").
-- Tuning: Data.Manning. Server: Services.ManningService decides everything; this only asks and shows.
--
-- Getting on: right beside one of your own placed turrets (a turret on a structure also from right under it, beside
--   that structure; Data.Manning Reach / Roof) a small MAN TURRET card shows: E on a keyboard, X on a gamepad, tap it
--   on a phone. It is a ProximityPrompt drawn in the game's own style
--   (Style Custom), enabled only when the server would agree (ManningAim.CanReach, a run on, no menu open, not
--   building, not in photo mode, nobody on that turret).
-- On the gun: the camera eases into the gunner's eye and locks in first person (CameraMode LockFirstPerson: no
--   zooming out). Hold left click (gamepad R2, the FIRE button on a phone) and the turret fires where the crosshair
--   is. Every frame the gun turns straight to your aim (TurretAimController.SetManned / PoseNow, after the camera)
--   and your body turns around the gun's axis with it, so you always stand behind the barrel. The gun itself is
--   hidden on your own screen (fadeGun), so only the crosshair marks the middle. The aim goes to the server ~15 times a second (ManAim); after each
--   manned shot the server answers (ManShot: hits, kills) for the crosshair kick and the hitmarker. The crosshair
--   turns gold while a monster is on your aim (the server's aim assist, ManningAim.Pick) and dims with OUT OF RANGE
--   when your aim is past the turret's range.
--   The buff shows twice: the caption under the crosshair ("MANNING", "1.5x FIRE RATE · 1.5x DAMAGE", the keys),
--   where your eyes are in first person, and a slot in the HUD's buff tray (Controllers.BuffTray, next to the
--   potions; it is skipped if that module isn't there). Phones: FIRE bottom left (drag on it to aim as well),
--   GET OFF where the jump button is (jumping is off while you man a turret, which hides the jump button).
--   The crosshair, caption, phone buttons and the prompt's card are drawn by Controllers.ManningHud.
-- Menus while manning (e.g. the augment pick after a boss): you stay on the gun; the mouse is freed (a Modal button)
--   and it doesn't fire until the menu closes.
-- Breaks between waves: the mouse is locked in first person, so the HUD's START WAVE can't be clicked; Space (gamepad
--   Y) starts the wave instead (jumping is off while manning), and the keys under the caption say so while it waits
--   for you. Phones tap the HUD's button as usual.
-- Getting off: E (gamepad X, GET OFF on a phone), or by itself when you open build mode or photo mode, die, the
--   turret goes or the run ends (the server). The camera eases back out to your own zoom.
-- Other players on their guns: their bodies turn around the gun with it; on big guns, where the eye is high, every
--   gunner stands on a step (a plate on a post, client-side parts in workspace.ClientFx).
-- The human cannonball (its item's Act has Rider): you lie in the barrel, a ring on the ground shows where you come down, and
--   FIRE shoots you there: you see yourself fly from your own camera (Controllers.HumanShotFx, Services.HumanShot).
-- A turret with a way of its own (its item's Act has Pilot, docs/design-review/piloting/PLAN.md): getting on and off, the building that turns
--   see-through, START WAVE and what gets you off are the same; the camera, the aim, the button and the screen are Controllers.PilotKit's.
--   Its show may take you along (s.Rider = where your feet are: on top of an egg, on a dragon's back). Only on the screens: to the server you stand
--   beside the turret as always, and that is where you get off.
-- PUBLIC: ManningController.IsManning()

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local PPS = game:GetService("ProximityPromptService")

local M = require(RS.Shared.Data.Manning)
local SIGHT = require(RS.Shared.Data.GameConfig).Placement.Sight -- (D38: which buildings shots pass through)
local ManningAim = require(RS.Shared.Util.ManningAim)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local UIKit = require(script.Parent.UIKit)
local TurretAimController = require(script.Parent.TurretAimController)
local ManningHud = require(script.Parent.ManningHud)
local HumanShotFx = require(script.Parent.HumanShotFx)
local PilotKit = require(script.Parent.PilotKit)
local TurretShowController = require(script.Parent.TurretShowController)
local PilotMath = require(RS.Shared.Util.PilotMath)

local ManningController = {}

local player = Players.LocalPlayer
local C = UIKit.T.Color
local A, CAM = M.Aim, M.Camera
local RATE, DMG = ManningAim.Mult(M.FireRateMult), ManningAim.Mult(M.DamageMult)
local BEGIN, END_, CANCEL = Enum.UserInputState.Begin, Enum.UserInputState.End, Enum.UserInputState.Cancel
local SINK, PASS = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass

---------------------------------------------------------------- other controllers (loaded when first needed)
local function lazy(name)
	local tried, mod = false, nil
	return function()
		if not tried then
			tried = true
			local ok, m = pcall(function() return require(script.Parent:FindFirstChild(name)) end)
			mod = ok and m or nil
		end
		return mod
	end
end
local audioMod = lazy("AudioController")
local hapticMod = lazy("HapticController")
local buildMod = lazy("BuildController")
local photoMod = lazy("PhotoModeController")
local buffTray = nil -- Controllers.BuffTray, loaded in Start (it may not be there)

local function play(name, volume)
	local a = audioMod()
	if a and a.Play then pcall(a.Play, name, volume and { Volume = volume } or nil) end
end
local function buzz(name)
	local h = hapticMod()
	if h and h.Play then pcall(h.Play, name) end
end
local function buff(fn, ...)
	if buffTray and type(buffTray[fn]) == "function" then pcall(buffTray[fn], ...) end
end

---------------------------------------------------------------- state
local runState
local remotes = {} -- ManRequest, ManAim, ManShot (made by the server's ManningService)
local placedFolder
local byId = {} -- PlacedId -> model
local prompts = {} -- own turret model -> ProximityPrompt
local cur = nil -- the turret you man (see enter)
local entering = 0 -- bumps to cancel an enter that is still waiting
local pendingAt = -10 -- when we last asked to get on (the prompts stay off for a moment)
local wantFire = false -- the trigger is held (mouse, R2, FIRE)
local touchFire = nil -- { Input, Last } the touch holding FIRE
local riders = {} -- manned turret model -> its gunner (for the body turn and the step)
local enemySet = {} -- monster models in workspace.Enemies
local enemyInfo = setmetatable({}, { __mode = "k" }) -- monster model -> { R, Position }
local enemyList = {}
local enter, leave -- below

local function runActive()
	local st = runState and runState:GetAttribute("State")
	return st == "Wave" or st == "Intermission"
end
local function menuOpen() return player:GetAttribute("MenuOpen") == true end
local function cutsceneUp() return player:GetAttribute("CutsceneUp") == true end
-- the break between waves is waiting for your START WAVE (RunManager: RunRequest "NextWave")
local function breakWaiting()
	return runState ~= nil and runState:GetAttribute("State") == "Intermission" and runState:GetAttribute("AugmentPick") ~= true
		and player:GetAttribute("WaveReady") ~= true
end
local function building()
	local inputs = RS:FindFirstChild("Inputs")
	local ctx = inputs and inputs:FindFirstChild("BuildContext")
	if ctx and ctx.Enabled then return true end -- placing, or the build tray is open
	local b = buildMod()
	return b ~= nil and type(b.IsBuilding) == "function" and b.IsBuilding() == true
end
local function photoOpen()
	local p = photoMod()
	return p ~= nil and type(p.IsOpen) == "function" and p.IsOpen() == true
end
local function charParts()
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return ch, hum, root end
	return nil
end
local function fxFolder()
	local f = workspace:FindFirstChild("ClientFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFx"
		f.Parent = workspace
	end
	return f
end

function ManningController.IsManning(): boolean
	return cur ~= nil
end

---------------------------------------------------------------- raycasts
local groundParams = RaycastParams.new() -- the ground the aim meets (as the server)
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.RespectCanCollide = true
local collideParams = RaycastParams.new() -- a wall behind the gunner brings the eye in
collideParams.FilterType = Enum.RaycastFilterType.Exclude
collideParams.RespectCanCollide = true
local stepParams = RaycastParams.new() -- what a gunner's step stands on
stepParams.FilterType = Enum.RaycastFilterType.Exclude
stepParams.RespectCanCollide = true

local function peopleAndFx()
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ex, pl.Character) end
	end
	for _, n in ipairs({ "Enemies", "DyingEnemies", "ClientFx" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	return ex
end

---------------------------------------------------------------- camera (the zoom ease follows BuildController's)
local zoomBase = nil -- { Min, Max, Dist }: the player's own zoom while we hold it
local camToken = 0

local function camDistance(cam)
	return (cam.CFrame.Position - cam.Focus.Position).Magnitude
end
local function holdZoom(dist)
	if not zoomBase then
		zoomBase = { Min = player.CameraMinZoomDistance, Max = player.CameraMaxZoomDistance, Dist = dist }
	end
	return zoomBase
end
local function forceZoom(d)
	if d >= player.CameraMinZoomDistance then
		player.CameraMaxZoomDistance = d
		player.CameraMinZoomDistance = d
	else
		player.CameraMinZoomDistance = d
		player.CameraMaxZoomDistance = d
	end
end
local function releaseZoom()
	local b = zoomBase
	zoomBase = nil
	if b then
		player.CameraMaxZoomDistance = math.max(b.Max, player.CameraMaxZoomDistance)
		player.CameraMinZoomDistance = b.Min
		player.CameraMaxZoomDistance = b.Max
	end
end

-- Eases the normal camera's zoom (and its look, when given) over `seconds`, then calls done. Ends early (done) when
-- another script takes the camera.
local function easeCamera(fromDist, toDist, fromLook, toLook, seconds, done)
	camToken += 1
	local my = camToken
	local cam = workspace.CurrentCamera
	local t0 = os.clock()
	RunService:UnbindFromRenderStep("ManCamera")
	local function finish()
		RunService:UnbindFromRenderStep("ManCamera")
		if done then done() end
	end
	RunService:BindToRenderStep("ManCamera", Enum.RenderPriority.Camera.Value + 2, function()
		if my ~= camToken then return end
		if cam.CameraType ~= Enum.CameraType.Custom then
			finish()
			return
		end
		local a = math.clamp((os.clock() - t0) / math.max(seconds, 0.05), 0, 1)
		local e = TweenService:GetValue(a, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local d = math.max(fromDist + (toDist - fromDist) * e, 0.5)
		forceZoom(d)
		if fromLook and toLook then
			local look = fromLook:Lerp(toLook, e)
			if look.Magnitude > 1e-3 then
				local focus = cam.Focus.Position
				cam.CFrame = CFrame.lookAt(focus - look.Unit * d, focus)
			end
		end
		if a >= 1 then finish() end
	end)
end

---------------------------------------------------------------- monsters near the turret (for the gold crosshair)
local function enemyRadius(e) return e.R end

local function gatherEnemies(axis, range)
	table.clear(enemyList)
	local r = range + 12
	local r2 = r * r
	for m in pairs(enemySet) do
		local pp = m.PrimaryPart
		if pp then
			local p = pp.Position
			local dx, dz = p.X - axis.X, p.Z - axis.Z
			if dx * dx + dz * dz <= r2 then
				local e = enemyInfo[m]
				if not e then
					local ok, ext = pcall(m.GetExtentsSize, m)
					local h = ok and ext.Y or 4
					e = { R = math.max(tonumber(m:GetAttribute("Radius")) or 2, h * 0.4) * (A.HitboxScale or 1) }
					enemyInfo[m] = e
				end
				e.Position = p
				table.insert(enemyList, e)
			end
		end
	end
	return enemyList
end

---------------------------------------------------------------- the gun hidden on your own screen
-- (user request 2026-12-17: "manning the turret makes the turret block ur vision. it should just be a marker thing in
-- the middle when ur manning it"; until then only the parts right in front of the eye turned see-through.)
-- The turret you man fades out as the camera moves into the gunner's eye and back in as you get off: its parts and
-- decals (LocalTransparencyModifier, so only you see it gone), its effects (sparkles, glows, beams: off while hidden)
-- and your gunner's step (ridersStep). Its tag hides too (TurretTagController skips the turret you man). The
-- crosshair is all that marks the middle. Other players still see the turret and you on it.
local gunFade = {} -- turret model -> token of the fade running on it

local function setGunHidden(c, a)
	c.GunAlpha = a
	for _, p in ipairs(c.Parts) do
		if p.Parent then p.LocalTransparencyModifier = a end
	end
	local off = a >= 1
	if off ~= c.FxOff then
		c.FxOff = off
		for fx, was in pairs(c.Fx) do
			if fx.Parent then
				fx.Enabled = was and not off
				if off and fx:IsA("ParticleEmitter") then fx:Clear() end
			end
		end
	end
end

-- fade the gun of c to a (0 shown, 1 hidden) over seconds
local function fadeGun(c, a, seconds)
	local model = c.Model
	local token = (gunFade[model] or 0) + 1
	gunFade[model] = token
	local from, t0 = c.GunAlpha or 0, os.clock()
	task.spawn(function()
		while gunFade[model] == token do
			local k = seconds > 0 and math.min(1, (os.clock() - t0) / seconds) or 1
			setGunHidden(c, from + (a - from) * (k * k * (3 - 2 * k)))
			if k >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end)
end

---------------------------------------------------------------- the building under you, see-through on your screen
-- (user request 2026-12-17: "when manning a turret, the turret goes double in height so ur able to see past the
-- structure ur on ... i cant see my enemies because of the floor of the building on on".) The server lifts the seat
-- (Data.Manning Seat.Lift); here the structure the turret is mounted on and what that stands on (since D38 the
-- structures joined to them only with GameConfig.Placement.Sight.Joined on: shots don't pass through those) fade
-- see-through on your own screen with the gun (LocalTransparencyModifier) and back as you get off. Parts that appear
-- in them meanwhile (rubble, rebuilt doorways) take the same look.
local seeThrough = {} -- structure model -> { Parts, Alpha, Token, Added, Removing }

local function seeEntry(model)
	local e = seeThrough[model]
	if e then return e end
	e = { Parts = {}, Alpha = 0, Token = 0 }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then table.insert(e.Parts, d) end
	end
	e.Added = model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(e.Parts, d)
			d.LocalTransparencyModifier = e.Alpha
		end
	end)
	e.Removing = model.DescendantRemoving:Connect(function(d)
		local i = (d:IsA("BasePart") or d:IsA("Decal")) and table.find(e.Parts, d)
		if i then
			table.remove(e.Parts, i)
			d.LocalTransparencyModifier = 0
		end
	end)
	seeThrough[model] = e
	return e
end

-- fade a structure to a (0: solid again, then forgotten) over seconds
local function fadeSee(model, a, seconds)
	local e = a > 0 and seeEntry(model) or seeThrough[model]
	if not e then return end
	e.Token += 1
	local token, from, t0 = e.Token, e.Alpha, os.clock()
	task.spawn(function()
		while e.Token == token do
			local k = seconds > 0 and math.min(1, (os.clock() - t0) / seconds) or 1
			local v = from + (a - from) * (k * k * (3 - 2 * k))
			e.Alpha = v
			for _, p in ipairs(e.Parts) do
				if p.Parent then p.LocalTransparencyModifier = v end
			end
			if k >= 1 then
				if a <= 0 and seeThrough[model] == e then
					e.Added:Disconnect()
					e.Removing:Disconnect()
					seeThrough[model] = nil
				end
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- a part's box in world axes: lowest and highest corner
local function worldBox(p)
	local cf, sz = p.CFrame, p.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local half = Vector3.new(
		math.abs(r.X) * sz.X + math.abs(u.X) * sz.Y + math.abs(l.X) * sz.Z,
		math.abs(r.Y) * sz.X + math.abs(u.Y) * sz.Y + math.abs(l.Y) * sz.Z,
		math.abs(r.Z) * sz.X + math.abs(u.Z) * sz.Y + math.abs(l.Z) * sz.Z
	) / 2
	return cf.Position - half, cf.Position + half
end

-- the structures you look down on from turret model m: the one it is mounted on (host), the ones under the turret, and
-- (only with GameConfig.Placement.Sight.Joined on, D38) every structure joined to those (boxes within SeeThrough.Join
-- studs) whose top is under the eye (eyeY)
local function buildingUnder(m, host, eyeY)
	local S = M.SeeThrough
	local hb = m.PrimaryPart
	local c = hb.Position
	local floor = c.Y - hb.Size.Y / 2
	local boxes, list, inSet = {}, {}, {}
	for _, s in ipairs(placedFolder:GetChildren()) do
		local p = s ~= m and s:IsA("Model") and s:GetAttribute("Category") ~= "Turret" and s.PrimaryPart
		if p then
			local lo, hi = worldBox(p)
			local dx = math.max(lo.X - c.X, 0, c.X - hi.X)
			local dz = math.max(lo.Z - c.Z, 0, c.Z - hi.Z)
			if dx * dx + dz * dz <= S.Radius * S.Radius then
				boxes[s] = { lo, hi }
				if s == host or (dx == 0 and dz == 0 and hi.Y <= floor + 1.5) then
					inSet[s] = true
					table.insert(list, s)
				end
			end
		end
	end
	-- Turrets need a clear line (D38): shots pass through the structure the turret stands on and what holds it up, not
	-- through the structures joined to them (GameConfig.Placement.Sight.Joined off), so only those fade: what you see
	-- through, you can shoot through. With Sight.Joined on, or sight off, the joined ones fade too, as before.
	if SIGHT and SIGHT.Enabled ~= false and not SIGHT.Joined then return list end
	local J = S.Join or 1
	local i = 1
	while i <= #list do
		local a = boxes[list[i]]
		if a then
			for s, b in pairs(boxes) do
				if not inSet[s] and b[2].Y <= eyeY
					and b[1].X <= a[2].X + J and b[2].X >= a[1].X - J
					and b[1].Y <= a[2].Y + J and b[2].Y >= a[1].Y - J
					and b[1].Z <= a[2].Z + J and b[2].Z >= a[1].Z - J then
					inSet[s] = true
					table.insert(list, s)
				end
			end
		end
		i += 1
	end
	return list
end

---------------------------------------------------------------- input
local function onFireAction(_, state)
	if not cur then return PASS end
	if state == BEGIN then
		if menuOpen() or not cur.Ready then return PASS end
		if cur.Way then PilotKit.Button(true) end
		wantFire = true
		return SINK
	end
	if state == END_ or state == CANCEL then
		if cur.Way then PilotKit.Button(false) end
		wantFire = touchFire ~= nil
	end
	return SINK
end

local function onGetOffAction(_, state)
	if not cur then return PASS end
	if state == BEGIN and os.clock() - cur.Started >= M.Dismount.Settle and not PilotKit.Back() then
		leave(true)
	end
	return SINK
end

-- Space (gamepad Y) during a break: START WAVE (the HUD button can't be clicked with the mouse locked in first person)
local function onStartWave(_, state)
	if not cur or state ~= BEGIN or not cur.Ready or menuOpen() or not breakWaiting() then return PASS end
	local rr = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("RunRequest")
	if not rr then return PASS end
	rr:FireServer("NextWave")
	play("UIClick")
	return SINK
end

local function bindInput()
	CAS:BindActionAtPriority("ManFire", onFireAction, false, Enum.ContextActionPriority.High.Value,
		Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	CAS:BindActionAtPriority("ManGetOff", onGetOffAction, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	CAS:BindActionAtPriority("ManStartWave", onStartWave, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Space, Enum.KeyCode.ButtonY)
end

local function unbindInput()
	CAS:UnbindAction("ManFire")
	CAS:UnbindAction("ManGetOff")
	CAS:UnbindAction("ManStartWave")
end

---------------------------------------------------------------- every frame while manning
-- before the camera: phone drags on FIRE turn the view; your body turns around the gun's axis with your look
local function orbitStep()
	local c = cur
	if not c then return end
	local cam = workspace.CurrentCamera
	local normal = cam.CameraType == Enum.CameraType.Custom and not cutsceneUp()
	if (c.DragX ~= 0 or c.DragY ~= 0) and normal and c.Ready then
		local lv = cam.CFrame.LookVector
		local yaw = math.atan2(-lv.X, -lv.Z) - math.rad(c.DragX * M.Touch.DragYaw)
		local pitch = math.clamp(math.asin(math.clamp(lv.Y, -1, 1)) - math.rad(c.DragY * M.Touch.DragPitch), math.rad(-80), math.rad(80))
		cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromOrientation(pitch, yaw, 0)
	end
	c.DragX, c.DragY = 0, 0
	local root, hb = c.Root, c.Hitbox
	if c.Released or not (root.Parent and root.Anchored and hb.Parent) then return end
	if c.LastWrite and (root.Position - c.LastWrite.Position).Magnitude > 0.05 then
		c.Released = true -- the server moved us (pushed out by a falling stack...): leave it be, it gets us off
		return
	end
	local rest = hb.CFrame * CFrame.new(c.Pivot)
	if c.Ready and normal then
		local lv = rest:VectorToObjectSpace(cam.CFrame.LookVector)
		if math.abs(lv.X) + math.abs(lv.Z) > 1e-3 then c.Yaw = math.atan2(-lv.X, -lv.Z) end
	end
	local turn = rest * CFrame.Angles(0, c.Yaw, 0)
	local back = c.Seat.Z
	if not c.Rider then -- (in a barrel there is no wall behind you)
		local eyeAxis = turn * Vector3.new(0, c.Seat.Y + c.HeadUp, 0)
		local hit = workspace:Raycast(eyeAxis, turn.ZVector * (back + CAM.CollideMargin), collideParams)
		if hit then back = math.max(c.MinBack, hit.Distance - CAM.CollideMargin) end
	end
	local cf = turn * CFrame.new(0, c.Seat.Y, back) * CFrame.Angles(-c.Tilt, 0, 0)
	root.CFrame = cf
	c.LastWrite = cf
end

-- after the camera: the gun points at your aim, the trigger and aim go to the server, the crosshair updates
local function aimStep(dt)
	local c = cur
	if not c then return end
	local cam = workspace.CurrentCamera
	local usable = c.Ready and cam.CameraType == Enum.CameraType.Custom and not cutsceneUp() and c.Hitbox.Parent ~= nil
	if usable then
		local camCF = cam.CFrame
		local origin, dir = camCF.Position, camCF.LookVector
		local axis = (c.Hitbox.CFrame * CFrame.new(c.Pivot)).Position
		local g = workspace:Raycast(origin, dir * A.MaxStuds, groundParams)
		local groundT = g and g.Distance or nil
		local range = tonumber(player:GetAttribute("ManningRange")) or 30
		local target = ManningAim.Pick(gatherEnemies(axis, range), origin, dir, groundT, A.AssistDegrees, A.AssistMinStuds, enemyRadius)
		local point = target and target.Position or ManningAim.Ahead(ManningAim.Point(origin, dir, groundT, 250), axis, dir, 3)
		c.Locked = target ~= nil
		c.OutOfRange = not target and ManningAim.FlatDistance(ManningAim.Point(origin, dir, groundT, A.MaxStuds), axis) > range
		c.Origin, c.Dir = origin, dir
		if c.Rider then -- the ring where you come down (as the server picks it: Services.ManningService pickFor)
			local at = target and target.Position or ManningAim.ClampFlat(ManningAim.Point(origin, dir, groundT, A.MaxStuds), axis, range)
			local down = workspace:Raycast(Vector3.new(at.X, math.max(at.Y, axis.Y) + 60, at.Z), Vector3.new(0, -260, 0), groundParams)
			HumanShotFx.Mark(down and down.Position or at, c.Rider.Ring)
		end
		TurretAimController.SetManned(c.Model, point)
		TurretAimController.PoseNow(c.Model, dt)
	else
		c.Locked, c.OutOfRange = false, false
		if c.Rider then HumanShotFx.Mark(nil) end
	end
	-- the trigger: the server fires; we only say where and whether
	local firing = wantFire and usable and not menuOpen()
	local now = os.clock()
	if c.Origin and remotes.ManAim and (firing ~= c.SentFiring or now - c.SentAt >= 1 / A.SendHz) then
		remotes.ManAim:FireServer(c.Origin, c.Dir, firing)
		c.SentFiring, c.SentAt = firing, now
	end
	if c.Ready then ManningHud.Crosshair(c.Locked, c.OutOfRange, dt) end
end

-- a manned shot was dealt (server): kick the crosshair, show a hitmarker for hits
local function onShot(hits, kills)
	if not cur then return end
	ManningHud.Shot(hits, kills)
	hits, kills = tonumber(hits) or 0, tonumber(kills) or 0
	if hits > 0 then
		if kills > 0 then
			play("AssembleTick", 1.3)
		else
			play("TeaseTick", 0.55)
		end
	end
end

---------------------------------------------------------------- getting on and off
enter = function(id)
	entering += 1
	local token = entering
	local model, pivot, seat
	local t0 = os.clock()
	while true do -- the model's seat attributes can arrive a moment after ours
		model = byId[id]
		pivot = model and model:GetAttribute("ManPivot")
		seat = model and model:GetAttribute("ManSeat")
		if model and model.PrimaryPart and typeof(pivot) == "Vector3" and typeof(seat) == "Vector3" then break end
		if os.clock() - t0 > 2 then break end
		task.wait()
	end
	if token ~= entering or cur or player:GetAttribute("Manning") ~= id then return end
	local ch, hum, root = charParts()
	if not (ch and model and model.PrimaryPart and typeof(pivot) == "Vector3" and typeof(seat) == "Vector3")
		or building() or photoOpen() then
		if remotes.ManRequest then remotes.ManRequest:FireServer("Dismount") end
		return
	end
	local hb = model.PrimaryPart
	local cam = workspace.CurrentCamera
	local custom = cam.CameraType == Enum.CameraType.Custom
	local base = holdZoom(custom and camDistance(cam) or 12)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId") or "")
	local c = {
		Rider = item and item.Act and item.Act.Rider or nil, Tilt = math.rad(tonumber(model:GetAttribute("ManTilt")) or 0),
		Id = id, Model = model, Hitbox = hb, Pivot = pivot, Seat = seat,
		Char = ch, Hum = hum, Root = root, HeadUp = ManningAim.HeadOffset(hum, root),
		MinBack = hb.Size.Z / 2 * M.Seat.MinBack, Started = os.clock(), Ready = false,
		Yaw = TurretAimController.YawOf(model) or 0, DragX = 0, DragY = 0,
		SentAt = 0, SentFiring = false, Parts = {}, Fx = {},
		Dist = base.Dist or 12, Mode = player.CameraMode, Jump = hum:GetStateEnabled(Enum.HumanoidStateType.Jumping),
	}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			if d ~= hb then table.insert(c.Parts, d) end
		elseif d:IsA("Decal") then -- Textures too
			table.insert(c.Parts, d)
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Highlight") or d:IsA("Fire")
			or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
			c.Fx[d] = d.Enabled
		end
	end
	c.GunAlpha = c.Parts[1] and c.Parts[1].LocalTransparencyModifier or 0 -- a fade back in may still be running
	c.Way = PilotKit.WayOf(item) -- (played its own way: you see all of it)
	fadeGun(c, c.Way and 0 or 1, CAM.EnterSeconds) -- the gun fades out as the camera moves into the gunner's eye
	-- the building under the turret turns see-through with it (Data.Manning SeeThrough)
	c.Building = {}
	local SEE = M.SeeThrough
	if SEE and (SEE.Alpha or 0) > 0 and placedFolder then
		local host = byId[model:GetAttribute("ManHost") or ""]
		local eyeY = (hb.CFrame * CFrame.new(pivot)).Position.Y + seat.Y + c.HeadUp
		local ok, list = pcall(buildingUnder, model, host, eyeY)
		if ok then
			c.Building = list
			for _, st in ipairs(list) do fadeSee(st, SEE.Alpha, CAM.EnterSeconds) end
		else
			warn("[Manning] see-through: " .. tostring(list))
		end
	end
	c.JumpRect = ManningHud.JumpRect() -- read before jumping goes off (that hides the button)
	cur = c
	wantFire, touchFire = false, nil
	-- no jumping off the gun; on phones GET OFF takes the jump button's place
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end)
	c.DiedConn = hum.Died:Connect(function()
		if cur == c then leave(false) end
	end)
	local ex = peopleAndFx()
	table.insert(ex, model)
	collideParams.FilterDescendantsInstances = ex
	for _, p in pairs(prompts) do p.Enabled = false end
	buff("Hold", "Manning", 3) -- its slot waits hidden and pops in with a punch when the camera locks in (lockIn)
	buff("Set", "Manning", {
		Icon = M.Buff.Icon, Color = C[M.Buff.Color] or C.Gold, Order = 3, Text = RATE .. "x", -- after the potions (1-2)
		Title = ("Manning: %sx fire rate, %sx damage"):format(RATE, DMG),
	})
	play("AssembleWhir")
	if c.Way then
		local function gives(mult)
			local text = PilotMath.Text(mult)
			buff("Set", "Manning", { Icon = M.Buff.Icon, Color = C[M.Buff.Color] or C.Gold, Order = 3, Text = text, Title = ("Piloting: %s damage a second"):format(text) })
		end
		camToken += 1 -- (still on its way out of another gun: enough of that)
		RunService:UnbindFromRenderStep("ManCamera")
		releaseZoom()
		if PilotKit.On(c, item, c.Way, { Jump = c.JumpRect, Buff = gives }) then
			c.Ready = true
			gives(PilotMath.Buff(0))
			bindInput()
			play("AssembleLock")
			buzz("PlaceLock")
			buff("Reveal", "Manning", true)
			return
		end
		c.Way = nil
		fadeGun(c, 1, CAM.EnterSeconds)
		holdZoom(c.Dist)
	end
	RunService:BindToRenderStep("ManOrbit", Enum.RenderPriority.Camera.Value - 1, orbitStep)
	RunService:BindToRenderStep("ManAim", Enum.RenderPriority.Camera.Value + 3, aimStep)

	-- the camera eases into the gunner's eye, looking along the gun, then locks in first person
	local function lockIn()
		if cur ~= c then return end
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		releaseZoom()
		c.Ready = true
		c.Started = os.clock()
		bindInput()
		ManningHud.Show(c.JumpRect, c.Rider and c.Rider.Title)
		play("AssembleLock")
		buzz("PlaceLock")
		buff("Reveal", "Manning", true)
	end
	if custom then
		local rest = hb.CFrame * CFrame.new(pivot)
		local toLook = (rest * CFrame.Angles(0, c.Yaw, 0) * CFrame.Angles(math.rad(CAM.StartPitch), 0, 0)).LookVector
		easeCamera(camDistance(cam), 0.5, cam.CFrame.LookVector, toLook, CAM.EnterSeconds, lockIn)
	else
		lockIn()
	end
end

-- ask: tell the server (false when it is the server that got us off)
leave = function(ask)
	local c = cur
	if not c then return end
	cur = nil
	entering += 1
	wantFire, touchFire = false, nil
	if ask and remotes.ManRequest then remotes.ManRequest:FireServer("Dismount") end
	RunService:UnbindFromRenderStep("ManOrbit")
	RunService:UnbindFromRenderStep("ManAim")
	unbindInput()
	if c.DiedConn then c.DiedConn:Disconnect() end
	if c.Way then PilotKit.Off() end
	pcall(TurretAimController.SetManned, c.Model, nil)
	if c.Rider then HumanShotFx.Mark(nil) end
	fadeGun(c, 0, CAM.LeaveSeconds) -- the gun comes back as the camera eases out
	for _, st in ipairs(c.Building or {}) do fadeSee(st, 0, CAM.LeaveSeconds) end -- and the building turns solid
	if c.Hum and c.Hum.Parent then
		pcall(function() c.Hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, c.Jump ~= false) end)
	end
	buff("Clear", "Manning")
	ManningHud.Hide()
	play("BuildClose")
	pendingAt = os.clock() -- the prompt comes back a moment later, not under the key you just pressed
	if c.Way then return end -- (PilotKit gives the camera back)

	-- the camera: your own mode back, first person held until the server has put you down, then eased out
	camToken += 1
	local my = camToken
	RunService:UnbindFromRenderStep("ManCamera")
	player.CameraMode = c.Mode
	local base = holdZoom(c.Dist)
	if (base.Dist or 0) < 2 then
		releaseZoom() -- you played in first person before: stay there
		return
	end
	forceZoom(0.5)
	task.spawn(function()
		local t0 = os.clock()
		while my == camToken and os.clock() - t0 < 0.8 and c.Root.Parent and c.Root.Anchored
			and not HumanShotFx.Flying(player.UserId) do task.wait() end -- (shot out of the barrel: watch yourself fly)
		local cam = workspace.CurrentCamera
		local t1 = os.clock()
		while my == camToken and cam.CameraType ~= Enum.CameraType.Custom and os.clock() - t1 < 120 do task.wait(0.1) end
		if my ~= camToken then return end
		if cam.CameraType ~= Enum.CameraType.Custom then
			releaseZoom()
			return
		end
		easeCamera(0.5, base.Dist, nil, nil, CAM.LeaveSeconds, releaseZoom)
	end)
end

local function onManningChanged()
	local id = player:GetAttribute("Manning")
	if id == nil then
		entering += 1
		if cur then leave(false) end
		return
	end
	if cur and cur.Id == id then return end
	if cur then leave(false) end
	task.spawn(enter, id)
end

---------------------------------------------------------------- the MAN TURRET prompt
local function requestMount(model)
	if cur or os.clock() - pendingAt < 0.6 or not remotes.ManRequest then return end
	local id = model:GetAttribute("PlacedId")
	if type(id) ~= "string" then return end
	pendingAt = os.clock()
	for _, p in pairs(prompts) do p.Enabled = false end
	play("UIClick")
	remotes.ManRequest:FireServer("Mount", id)
end

local function addPrompt(m)
	if prompts[m] or not m:IsA("Model") or not m.Parent then return end
	if m:GetAttribute("Category") ~= "Turret" or m:GetAttribute("Owner") ~= player.UserId then return end
	local hb = m.PrimaryPart
	if not hb then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "ManPrompt"
	local item = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
	p.ActionText = item and item.Act and item.Act.Rider and item.Act.Rider.Prompt or "Man turret"
	p.ObjectText = ""
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX -- the usual prompt button on gamepads (see Data.Manning)
	p.HoldDuration = 0
	p.RequiresLineOfSight = false
	p.MaxActivationDistance = 60 -- the real reach is checked in refreshPrompts, as the server checks it
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	p.Enabled = false
	-- the prompt hangs on an attachment that refreshPrompts moves: Roblox only shows a prompt whose spot is on screen,
	-- and a roof turret is reached from inside its room, where the roof hides the gun from the camera (the card never
	-- showed and E did nothing). For a roof turret it sits under the gun at your head height, so it shows by you.
	local at = Instance.new("Attachment")
	at.Name = "ManPromptAt"
	at.Parent = hb
	p.Parent = at
	p.Triggered:Connect(function() requestMount(m) end)
	prompts[m] = p
end

-- 5 times a second: each prompt is on only where the server would let you get on
local PROMPT_HEAD = M.Roof.PromptHead or 1.5
local function refreshPrompts()
	local ch, hum, root = charParts()
	local can = ch ~= nil and cur == nil and os.clock() - pendingAt > 0.6 and runActive() and not menuOpen()
		and not cutsceneUp() and not building() and not photoOpen()
	local feet = can and (root.Position.Y - ManningAim.RootAbove(hum, root)) or 0
	for m, p in pairs(prompts) do
		if not m.Parent or not p.Parent then
			prompts[m] = nil
			ManningHud.HidePrompt(p, true)
		else
			local on = false
			local hb = m.PrimaryPart
			if can and hb and m:GetAttribute("MannedBy") == nil then
				local host = byId[m:GetAttribute("ManHost") or ""]
				local hhb = host and host.Parent and host.PrimaryPart
				on = ManningAim.CanReach(root.Position, feet, hb.CFrame, hb.Size, hhb and hhb.CFrame, hhb and hhb.Size, M, 0)
				local at = p.Parent
				if on and at:IsA("Attachment") then
					local want = hhb and Vector3.new(hb.Position.X, root.Position.Y + PROMPT_HEAD, hb.Position.Z) or hb.Position
					if (at.WorldPosition - want).Magnitude > 0.25 then at.WorldPosition = want end
				end
			end
			if p.Enabled ~= on then p.Enabled = on end
		end
	end
end

---------------------------------------------------------------- other gunners (and you): body turn and step
local function dropStep(r)
	if r.Step then
		r.Step.Folder:Destroy()
		r.Step, r.StepAt, r.StepHide = nil, nil, nil
	end
end

local function cylinder(name, color, folder)
	return UIKit.new("Part", {
		Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.SmoothPlastic, Color = color, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth, Size = Vector3.new(1, 1, 1),
	}, folder)
end

-- hide: your own step's LocalTransparencyModifier (it hides with the gun you man, 0 for other gunners)
local function updateStep(r, hb, rootCF, hide)
	local ST = M.Step
	local feetAbove = r.Pivot.Y + r.Seat.Y - r.RootUp + hb.Size.Y / 2 -- the gunner's feet above the turret's floor
	if not rootCF or feetAbove <= M.Seat.StepFrom or r.Tilt ~= 0 then -- (in a barrel there is no step)
		dropStep(r)
		return
	end
	if not r.Step then
		local folder = UIKit.new("Folder", { Name = "GunnerStep" }, fxFolder())
		r.Step = {
			Folder = folder, Post = cylinder("Post", ST.Color, folder), Plate = cylinder("Plate", ST.Color, folder),
			Rim = cylinder("Rim", r.Color or C.Gold, folder),
		}
		r.Step.Plate.Size = Vector3.new(ST.Thick, ST.Plate, ST.Plate)
		r.Step.Rim.Size = Vector3.new(ST.Thick * 0.6, ST.Plate + ST.Rim * 2, ST.Plate + ST.Rim * 2)
	end
	hide = hide or 0
	if r.StepHide ~= hide then
		r.StepHide = hide
		r.Step.Post.LocalTransparencyModifier = hide
		r.Step.Plate.LocalTransparencyModifier = hide
		r.Step.Rim.LocalTransparencyModifier = hide
	end
	local feet = rootCF.Position - Vector3.new(0, r.RootUp, 0)
	if r.StepAt and (feet - r.StepAt).Magnitude < 0.02 then return end
	r.StepAt = feet
	local up = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's length runs along X: stand it up
	local plateC = feet - Vector3.new(0, ST.Thick / 2, 0)
	local under = plateC - Vector3.new(0, ST.Thick / 2, 0)
	local hit = workspace:Raycast(under, Vector3.new(0, -ST.MaxPost, 0), stepParams)
	local len = math.max(0.1, hit and hit.Distance or math.min(feetAbove, ST.MaxPost))
	r.Step.Post.Size = Vector3.new(len, ST.Post, ST.Post)
	workspace:BulkMoveTo(
		{ r.Step.Plate, r.Step.Rim, r.Step.Post },
		{ CFrame.new(plateC) * up, CFrame.new(plateC) * up, CFrame.new(under - Vector3.new(0, len / 2, 0)) * up },
		Enum.BulkMoveMode.FireCFrameChanged
	)
end

-- where the one on r's turret is, turned with the gun
local function seatOf(m, r, hb): CFrame
	return hb.CFrame * CFrame.new(r.Pivot) * CFrame.Angles(0, TurretAimController.YawOf(m) or 0, 0) * CFrame.new(r.Seat) * CFrame.Angles(-r.Tilt, 0, 0)
end

-- the one on r's turret goes along with its show: where they are then, nil: they stand where they always do
local function ridesOn(m, r): CFrame?
	if not r.RootUp or not m:GetAttribute("Act") then return nil end
	local s = TurretShowController.StageOf(m)
	return s and s.Rider and s.Rider * CFrame.new(0, r.RootUp, 0) or nil
end

-- after the camera: other gunners turn around their gun's axis with it (as you see the gun); steps follow everyone
local function ridersStep()
	for m, r in pairs(riders) do
		local hb = m.PrimaryPart
		if hb and hb.Parent and typeof(r.Pivot) == "Vector3" and typeof(r.Seat) == "Vector3" then
			local root = r.Root
			local cf, along = nil, ridesOn(m, r)
			if r.Mine and not PilotKit.Is(m) then
				local c = cur
				cf = c and c.Model == m and c.LastWrite or nil
			elseif HumanShotFx.Flying(r.UserId) then -- (out of the barrel and back into it: HumanShotFx moves them)
				r.LastWrite, r.Released = nil, false
				HumanShotFx.Seat(r.UserId, seatOf(m, r, hb))
			elseif root and root.Parent and root.Anchored and not r.Released then
				if r.LastWrite and (root.Position - r.LastWrite.Position).Magnitude > 0.05 then
					r.Released = true -- the server moved them: stop turning them
				else
					cf = along or seatOf(m, r, hb)
					root.CFrame = cf
					r.LastWrite = cf
				end
			end
			if r.RootUp then
				local c = cur
				updateStep(r, hb, not along and (cf or root and root.Parent and root.Anchored and root.CFrame) or nil,
					r.Mine and c and c.Model == m and c.GunAlpha or 0)
			end
		end
	end
end

local function scanRiders()
	if not placedFolder then return end
	local seen = {}
	for _, m in ipairs(placedFolder:GetChildren()) do
		local uid = m:GetAttribute("MannedBy")
		if type(uid) == "number" then
			seen[m] = true
			local r = riders[m]
			if not r or r.UserId ~= uid then
				if r then dropStep(r) end
				r = { UserId = uid, Mine = uid == player.UserId }
				riders[m] = r
			end
			r.Pivot, r.Seat, r.Tilt = m:GetAttribute("ManPivot"), m:GetAttribute("ManSeat"), math.rad(tonumber(m:GetAttribute("ManTilt")) or 0)
			local pl = Players:GetPlayerByUserId(uid)
			local ch = pl and pl.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root ~= r.Root then
				r.Root, r.LastWrite, r.Released = root, nil, false
			end
			r.RootUp = (hum and root) and ManningAim.RootAbove(hum, root) or nil
			if not r.Color then
				local item = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
				r.Color = item and item.Color or C.Gold
			end
		end
	end
	for m, r in pairs(riders) do
		if not seen[m] then
			dropStep(r)
			riders[m] = nil
		end
	end
	if next(riders) then stepParams.FilterDescendantsInstances = peopleAndFx() end
end

---------------------------------------------------------------- start
function ManningController:Start()
	runState = RS:WaitForChild("RunState")
	task.spawn(function()
		local ok, mod = pcall(function() return require(script.Parent:WaitForChild("BuffTray", 5)) end)
		if ok and type(mod) == "table" then buffTray = mod end
	end)

	local function refreshGround()
		local list = { workspace.Terrain }
		local map = workspace:FindFirstChild("Map")
		if map then table.insert(list, map) end
		groundParams.FilterDescendantsInstances = list
	end
	refreshGround()
	workspace.ChildAdded:Connect(function(ch)
		if ch.Name == "Map" then refreshGround() end
	end)

	-- the on-screen parts; FIRE on phones: hold to fire, dragging on it aims too (the left thumb can do both)
	ManningHud.Build({
		FireBegan = function(input)
			if cur and cur.Ready and not touchFire then
				touchFire = { Input = input, Last = input.Position }
				wantFire = true
			end
		end,
		GetOff = function()
			if cur and os.clock() - cur.Started >= M.Dismount.Settle then leave(true) end
		end,
		BreakWaiting = breakWaiting,
	})
	UIS.InputChanged:Connect(function(input)
		local t = touchFire
		if t and input == t.Input and cur then
			local delta = input.Position - t.Last
			t.Last = input.Position
			cur.DragX += delta.X
			cur.DragY += delta.Y
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local t = touchFire
		if t and input == t.Input then
			touchFire = nil
			wantFire = false
		end
	end)

	PilotKit.Start({
		GetOff = function()
			if cur and os.clock() - cur.Started >= M.Dismount.Settle and not PilotKit.Back() then leave(true) end
		end,
		BreakWaiting = breakWaiting,
	})

	-- remotes (made by the server's ManningService)
	task.spawn(function()
		local r = RS:WaitForChild("Remotes")
		remotes.ManRequest = r:WaitForChild("ManRequest", math.huge)
		remotes.ManAim = r:WaitForChild("ManAim", math.huge)
		local shot = r:WaitForChild("ManShot", math.huge)
		remotes.ManShot = shot
		shot.OnClientEvent:Connect(onShot)
	end)

	-- placed things: ids, and a prompt on each of your turrets
	task.spawn(function()
		placedFolder = workspace:WaitForChild("Placed", math.huge)
		local function added(m)
			local id = m:GetAttribute("PlacedId")
			if type(id) == "string" then byId[id] = m end
			task.defer(addPrompt, m)
		end
		placedFolder.ChildAdded:Connect(added)
		placedFolder.ChildRemoved:Connect(function(m)
			local id = m:GetAttribute("PlacedId")
			if id and byId[id] == m then byId[id] = nil end
			local p = prompts[m]
			if p then
				prompts[m] = nil
				ManningHud.HidePrompt(p, true)
				p:Destroy()
			end
			local r = riders[m]
			if r then
				dropStep(r)
				riders[m] = nil
			end
		end)
		for _, m in ipairs(placedFolder:GetChildren()) do added(m) end
		while true do -- streaming can bring a turret's parts in late: try the ones without a prompt again
			task.wait(2)
			for _, m in ipairs(placedFolder:GetChildren()) do
				if not prompts[m] then addPrompt(m) end
			end
		end
	end)

	-- monsters
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", math.huge)
		for _, m in ipairs(folder:GetChildren()) do enemySet[m] = true end
		folder.ChildAdded:Connect(function(m) enemySet[m] = true end)
		folder.ChildRemoved:Connect(function(m) enemySet[m] = nil end)
	end)

	-- the prompt's look
	PPS.PromptShown:Connect(function(prompt, inputType)
		if prompt.Name == "ManPrompt" then ManningHud.ShowPrompt(prompt, inputType) end
	end)
	PPS.PromptHidden:Connect(function(prompt)
		if prompt.Name == "ManPrompt" then ManningHud.HidePrompt(prompt, false) end
	end)

	-- shot out of the barrel: off the gun at once, whichever word comes first
	HumanShotFx.Start(function()
		if cur then leave(false) end
	end)

	-- on and off the gun
	player:GetAttributeChangedSignal("Manning"):Connect(onManningChanged)
	onManningChanged()
	player.CharacterRemoving:Connect(function()
		if cur then leave(false) end
	end)
	for _, name in ipairs({ "MenuOpen", "CutsceneUp" }) do
		player:GetAttributeChangedSignal(name):Connect(function()
			if menuOpen() or cutsceneUp() then
				wantFire, touchFire = false, nil -- no firing behind a menu; let go of the trigger
			end
		end)
	end
	-- the keys under the caption follow the break (SPACE START WAVE while it waits for you)
	local function breakChanged()
		local c = cur
		if c and c.Way then PilotKit.Hints() elseif c and c.Ready then ManningHud.Hints() end
	end
	runState:GetAttributeChangedSignal("State"):Connect(breakChanged)
	runState:GetAttributeChangedSignal("AugmentPick"):Connect(breakChanged)
	player:GetAttributeChangedSignal("WaveReady"):Connect(breakChanged)
	RunService:BindToRenderStep("ManRiders", Enum.RenderPriority.Camera.Value + 4, ridersStep)

	-- the watchdog: building or photo mode gets you off; prompts and other gunners are refreshed
	task.spawn(function()
		local n = 0
		while true do
			task.wait(0.1)
			n += 1
			local c = cur
			if c then
				if building() or photoOpen() then
					leave(true)
				elseif not c.Model.Parent or player:GetAttribute("Manning") ~= c.Id then
					leave(false)
				elseif c.Way then
					if n % 4 == 0 then PilotKit.Place() end
				elseif c.Ready and n % 4 == 0 then
					ManningHud.PlaceCaption() -- the roll bar can move
				end
			end
			if n % 2 == 0 then refreshPrompts() end
			if n % 3 == 0 then scanRiders() end
		end
	end)
end

return ManningController
