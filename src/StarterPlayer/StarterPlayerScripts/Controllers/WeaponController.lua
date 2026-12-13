-- WeaponController: attacks with equipped weapon Tools and shows the respawn countdown.
--  * Tool.Activated -> aim point -> AttackRequest(uid, aim); client cooldown from the item's AttackRate.
--  * Mouse/keyboard: aim at the mouse world point (snaps to an enemy near it).
--    Touch/gamepad: auto-aim at the best enemy in range inside the auto-aim cone (else nearest, else ahead).
--  * Local swing/recoil animation via Tool.Grip. Does nothing while building.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local BuildController = require(script.Parent.BuildController)

local WeaponController = {}

local player = Players.LocalPlayer
local attackRemote
local lastAttack = {} -- uid -> os.clock()

local function usesMouse(): boolean
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.KeyboardAndMouse
	end
	return UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

local function enemyPos(model)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if root and (tonumber(model:GetAttribute("Health")) or 1) > 0 then
		return root.Position
	end
	return nil
end

local function mouseHit(char)
	local cam = workspace.CurrentCamera
	local loc = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(loc.X, loc.Y)
	local ignore = { char, workspace:FindFirstChild("ClientFx"), workspace:FindFirstChild("ClientBuild") }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return res and res.Position or (ray.Origin + ray.Direction * 100)
end

local function computeAim(char, range: number): Vector3
	local root = char:FindFirstChild("HumanoidRootPart")
	local origin = root.Position
	local enemies = workspace:FindFirstChild("Enemies")
	local list = enemies and enemies:GetChildren() or {}
	if usesMouse() then
		local hit = mouseHit(char)
		local best, bestD = nil, 12
		for _, m in ipairs(list) do
			local p = enemyPos(m)
			if p then
				local d = (p - hit).Magnitude
				if d < bestD then
					best, bestD = p, d
				end
			end
		end
		return best or hit
	end
	-- touch / gamepad auto-aim
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
	local cone = math.rad(GameConfig.Weapons.AutoAimDegrees or 35)
	local inCone, inConeD, nearest, nearestD = nil, math.huge, nil, math.huge
	for _, m in ipairs(list) do
		local p = enemyPos(m)
		if p then
			local off = Vector3.new(p.X - origin.X, 0, p.Z - origin.Z)
			local d = off.Magnitude
			if d <= range then
				local ang = d > 0.01 and math.acos(math.clamp(off.Unit:Dot(flatLook), -1, 1)) or 0
				if ang <= cone and d < inConeD then
					inCone, inConeD = p, d
				end
				if d < nearestD then
					nearest, nearestD = p, d
				end
			end
		end
	end
	return inCone or nearest or (origin + flatLook * math.min(range, 10))
end

local function animate(tool: Tool, kind: string)
	local g = tool.Grip
	local rot = kind == "Melee" and CFrame.Angles(math.rad(-70), 0, 0) or CFrame.new(0, 0, 0.35)
	local out = TweenService:Create(tool, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Grip = g * rot })
	out.Completed:Connect(function()
		if tool.Parent then
			TweenService:Create(tool, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Grip = g }):Play()
		end
	end)
	out:Play()
end

local function onActivated(tool: Tool)
	local uid = tool:GetAttribute("Uid")
	local char = player.Character
	if not uid or not char or not char:FindFirstChild("HumanoidRootPart") or BuildController.IsBuilding() then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local item = ItemCatalog.ById[tool:GetAttribute("ItemId")]
	local stats = item and item.Stats or {}
	local rate = tonumber(stats.AttackRate) or 1
	local now = os.clock()
	if lastAttack[uid] and now - lastAttack[uid] < 1 / rate then
		return
	end
	lastAttack[uid] = now
	local aim = computeAim(char, tonumber(stats.Range) or 10)
	attackRemote:FireServer(uid, aim)
	pcall(animate, tool, tool:GetAttribute("Kind") or (item and item.Kind) or "Melee")
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool:GetAttribute("Uid") and not tool:GetAttribute("_WCHooked") then
		tool:SetAttribute("_WCHooked", true)
		tool.Activated:Connect(function()
			onActivated(tool)
		end)
	end
end

local function watch(holder)
	for _, c in ipairs(holder:GetChildren()) do
		hookTool(c)
	end
	holder.ChildAdded:Connect(hookTool)
end

local function buildRespawnLabel()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "RespawnUI", false, true, 20
	gui.Parent = player:WaitForChild("PlayerGui")
	local label = UIKit.label(gui, {
		Name = "Respawn", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 0),
		Size = UDim2.new(0.6, 0, 0, 60), Max = 40, TextColor3 = UIKit.Red, Visible = false,
	})
	return label
end

function WeaponController:Start()
	attackRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AttackRequest")
	local label = buildRespawnLabel()
	local token = 0

	local function onChar(char)
		token += 1
		label.Visible = false
		watch(char)
		task.spawn(function()
			watch(player:WaitForChild("Backpack"))
		end)
		local hum = char:WaitForChild("Humanoid")
		hum.Died:Connect(function()
			token += 1
			local mine = token
			local secs = (GameConfig.Combat and GameConfig.Combat.RespawnSeconds) or 5
			label.Visible = true
			task.spawn(function()
				for n = secs, 1, -1 do
					if token ~= mine then
						return
					end
					label.Text = "Respawning in " .. n .. "..."
					task.wait(1)
				end
				if token == mine then
					label.Text = "Respawning..."
				end
			end)
		end)
	end

	if player.Character then
		task.spawn(onChar, player.Character)
	end
	player.CharacterAdded:Connect(onChar)
end

return WeaponController
