-- FootstepController: footstep sounds by surface (Luxury pass 6).
--  * Local character: 2D steps (AudioController.Play("Step_<Surface>")); nearby players: 3D steps at their
--    feet (AudioController.PlayAt), within Audio.Footsteps.OthersRadius of the camera.
--  * Surface from Humanoid.FloorMaterial (terrain and part materials) via Audio.Footsteps.Materials.
--  * A step plays every StepStuds of horizontal travel (longer stride when sprinting), never faster than
--    MinInterval; nothing while airborne, swimming or slower than MinSpeed.
--  * Mutes the default Roblox "Running" sound (RbxCharacterSounds) so steps don't double.
-- All tunables in Shared.Data.Audio.Footsteps. Respects the SFX volume / toggle (AudioController).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(RS.Shared.Data.Audio)
local AudioController = require(script.Parent.AudioController)

local FootstepController = {}

local F = Audio.Footsteps or {}
local localPlayer = Players.LocalPlayer
local tracked = {} -- character -> { Humanoid, Root, Dist, Last, IsLocal }

local function surfaceOf(material)
	if material == Enum.Material.Air then
		return nil
	end
	local s = (F.Materials or {})[material.Name] or F.Default or "Stone"
	if Audio.Sfx["Step_" .. s] then
		return s
	end
	return nil
end

local function muteRunning(root)
	if not F.MuteDefaultRunning then
		return
	end
	local function mute(snd)
		if snd:IsA("Sound") and snd.Name == "Running" then
			snd.Volume = 0
			snd:GetPropertyChangedSignal("Volume"):Connect(function()
				if snd.Volume ~= 0 then
					snd.Volume = 0
				end
			end)
		end
	end
	for _, c in ipairs(root:GetChildren()) do
		mute(c)
	end
	root.ChildAdded:Connect(mute)
end

local function track(player, character)
	local isLocal = player == localPlayer
	if not isLocal and not F.Others then
		return
	end
	local hum = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root or not character.Parent then
		return
	end
	muteRunning(root)
	tracked[character] = { Humanoid = hum, Root = root, Dist = 0, Last = 0, IsLocal = isLocal }
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			tracked[character] = nil
		end
	end)
	hum.Died:Connect(function()
		tracked[character] = nil
	end)
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(function(c)
		task.spawn(track, player, c)
	end)
	if player.Character then
		task.spawn(track, player, player.Character)
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

-- Floor material under another player's character (remote humanoids don't update FloorMaterial).
local function remoteFloor(character, hum, root)
	rayParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -(hum.HipHeight + root.Size.Y * 0.5 + 1.2), 0), rayParams)
	return hit and hit.Material or Enum.Material.Air
end

local function step(dt)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	local now = os.clock()
	for character, t in pairs(tracked) do
		local hum, root = t.Humanoid, t.Root
		local v = root.AssemblyLinearVelocity
		local speed = Vector2.new(v.X, v.Z).Magnitude
		local floor
		local grounded
		if t.IsLocal then
			floor = hum.FloorMaterial
			local state = hum:GetState()
			grounded = floor ~= Enum.Material.Air
				and state ~= Enum.HumanoidStateType.Swimming and state ~= Enum.HumanoidStateType.Freefall
				and state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Seated
		elseif camPos and (root.Position - camPos).Magnitude <= (F.OthersRadius or 45) and math.abs(v.Y) < 6 then
			floor = remoteFloor(character, hum, root)
			grounded = floor ~= Enum.Material.Air
		else
			grounded = false
		end
		if not grounded or speed < (F.MinSpeed or 3) then
			-- next step comes soon after landing / starting to walk
			t.Dist = math.max(t.Dist, (F.StepStuds or 5.2) * 0.6)
		else
			t.Dist += speed * dt
			local sprint = speed > (F.SprintAbove or 20)
			local stride = (F.StepStuds or 5.2) * (sprint and (F.SprintStride or 1.25) or 1)
			if t.Dist >= stride and now - t.Last >= (F.MinInterval or 0.2) then
				t.Dist = 0
				t.Last = now
				local surface = surfaceOf(floor)
				if surface then
					local vol = sprint and (F.SprintVolume or 1.2) or 1
					if t.IsLocal then
						AudioController.Play("Step_" .. surface, { Volume = vol })
					elseif camPos and (root.Position - camPos).Magnitude <= (F.OthersRadius or 45) then
						local feet = root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y * 0.5, 0)
						AudioController.PlayAt("Step_" .. surface, feet, { Volume = vol * (F.OthersVolume or 0.7) * 2 })
					end
				end
			end
		end
	end
end

function FootstepController:Start()
	if F.Enabled == false then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	RunService.Heartbeat:Connect(step)
end

return FootstepController
