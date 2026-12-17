-- SprintController: hold the Sprint input action (Shift / gamepad L3 / RUN button) to run faster.
-- Speeds come from GameConfig.Player. The RUN button only shows for touch input, and not under a menu.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))

local SprintController = {}

function SprintController:Start()
	local player = Players.LocalPlayer
	local action = RS:WaitForChild("Inputs"):WaitForChild("PlayContext"):WaitForChild("Sprint")
	local button = player:WaitForChild("PlayerGui"):WaitForChild("Controls"):WaitForChild("SprintButton")
	local sprinting = false

	local function apply()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local bonus = tonumber(player:GetAttribute("WalkBonus")) or 0 -- upgrade tree Walkspeed
			humanoid.WalkSpeed = ((sprinting and GameConfig.Player.SprintSpeed or GameConfig.Player.WalkSpeed) + bonus) * (Players.LocalPlayer:GetAttribute("SpeedMult") or 1)
		end
	end

	action.Pressed:Connect(function() sprinting = true apply() end)
	player:GetAttributeChangedSignal("SpeedMult"):Connect(apply) -- world slows (Frost)
	player:GetAttributeChangedSignal("WalkBonus"):Connect(apply)
	action.Released:Connect(function() sprinting = false apply() end)
	player.CharacterAdded:Connect(function(character)
		sprinting = false
		character:WaitForChild("Humanoid")
		apply()
	end)

	-- hidden under a menu: it showed sharp through the menus' dim (Upgrades phone review 2026-12-17)
	local function updateButton()
		button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch and player:GetAttribute("MenuOpen") ~= true
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateButton)
	player:GetAttributeChangedSignal("MenuOpen"):Connect(updateButton)
	updateButton()
end

return SprintController
