-- SprintController: run faster.
--   * PC: hold Shift. Gamepad: click the left stick. (The Sprint input action, RS.Inputs.PlayContext.Sprint.)
--   * Phones (user request 2026-12-17, "remove run button for phones, if they stretch the joycon to the edge it
--     should just auto run"): there is no RUN button any more. Push the movement stick to its edge and you run;
--     ease it back and you walk again. A light tick (Data.Haptics "Run") says you started running.
--     How far the stick is pushed (GameConfig.Player.TouchRun), only while the character is moving:
--       - Roblox's dynamic stick: the knob's (ThumbstickEnd) distance from where the touch began (ThumbstickStart, a
--         0-size marker) in EdgeThumbs knob widths, so 1 = 72 px out on a phone (the stick has no visible edge and
--         its move vector is already 1 about 20 px out);
--       - the classic fixed stick: the knob's distance from its ring's centre in ring radii.
--     Run from RunAt, back to walking under WalkAt (the gap keeps it from flickering at the edge).
-- Speeds come from GameConfig.Player (+ the upgrade tree's WalkBonus, x SpeedMult for world slows).
-- MovementService on the server never lets WalkSpeed above SprintSpeed (+ bonus).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))

local SprintController = {}

local TR = GameConfig.Player.TouchRun or {}

function SprintController:Start()
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local action = RS:WaitForChild("Inputs"):WaitForChild("PlayContext"):WaitForChild("Sprint")
	local held = false -- Shift / L3
	local stickRun = false -- phones: the stick pushed to its edge
	local running = false

	local function apply()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local bonus = tonumber(player:GetAttribute("WalkBonus")) or 0 -- upgrade tree Walkspeed
			local base = running and GameConfig.Player.SprintSpeed or GameConfig.Player.WalkSpeed
			humanoid.WalkSpeed = (base + bonus) * (player:GetAttribute("SpeedMult") or 1)
		end
	end
	local function update()
		local now = held or stickRun
		if now == running then return end
		running = now
		apply()
	end

	action.Pressed:Connect(function() held = true update() end)
	action.Released:Connect(function() held = false update() end)
	player:GetAttributeChangedSignal("SpeedMult"):Connect(apply) -- world slows (Frost)
	player:GetAttributeChangedSignal("WalkBonus"):Connect(apply)
	player.CharacterAdded:Connect(function(character)
		held, stickRun, running = false, false, false
		character:WaitForChild("Humanoid")
		apply()
	end)

	-- The old on-screen RUN button: gone (it may still be in StarterGui.Controls in an older place file).
	task.spawn(function()
		local controls = pg:WaitForChild("Controls", 10)
		local old = controls and controls:FindFirstChild("SprintButton")
		if old then old.Visible = false end
	end)

	---------------------------------------------------------------- phones: run with the stick at its edge
	local function centre(g)
		return g.AbsolutePosition + g.AbsoluteSize / 2
	end
	-- how far the movement stick is pushed: 0 = not at all, 1 = at its edge (can go past 1 on the dynamic stick)
	local function stretch()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.MoveDirection.Magnitude < (TR.MinMove or 0.05) then return 0 end
		local touchGui = pg:FindFirstChild("TouchGui")
		local frame = touchGui and touchGui.Enabled and touchGui:FindFirstChild("TouchControlFrame")
		if not frame then return 0 end
		local dyn = frame:FindFirstChild(TR.DynamicFrame or "DynamicThumbstickFrame")
		if dyn and dyn.Visible then
			local start = dyn:FindFirstChild(TR.Ring or "ThumbstickStart")
			local thumb = dyn:FindFirstChild(TR.Thumb or "ThumbstickEnd")
			if start and thumb and start:IsA("GuiObject") and thumb:IsA("GuiObject") and thumb.AbsoluteSize.X > 4 then
				return (centre(thumb) - centre(start)).Magnitude / (thumb.AbsoluteSize.X * (TR.EdgeThumbs or 1.6))
			end
		end
		local classic = frame:FindFirstChild(TR.ClassicFrame or "ThumbstickFrame")
		local outer = classic and classic.Visible and classic:FindFirstChild(TR.Outer or "OuterImage")
		local stick = outer and outer:FindFirstChild(TR.Stick or "StickImage")
		if outer and stick and outer:IsA("GuiObject") and stick:IsA("GuiObject") and outer.AbsoluteSize.X > 4 then
			return (centre(stick) - centre(outer)).Magnitude / (outer.AbsoluteSize.X / 2)
		end
		return 0
	end

	local function isTouch()
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end

	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		if not isTouch() then
			if stickRun then stickRun = false update() end
			return
		end
		acc += dt
		if acc < (TR.CheckSeconds or 0.05) then return end
		acc = 0
		local s = stretch()
		local want = stickRun
		if not stickRun and s >= (TR.RunAt or 0.95) then
			want = true
		elseif stickRun and s < (TR.WalkAt or 0.75) then
			want = false
		end
		if want ~= stickRun then
			stickRun = want
			update()
			if want and not held then
				local ok, Haptic = pcall(require, script.Parent.HapticController)
				if ok and Haptic.Play then pcall(Haptic.Play, "Run") end
			end
		end
	end)
end

return SprintController
