-- MovementService: sets each character's walk speed from GameConfig.Player.
-- Sprinting is handled on the client (SprintController) and capped to SprintSpeed here.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))

local MovementService = {}

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.WalkSpeed = GameConfig.Player.WalkSpeed
	-- The client changes WalkSpeed to sprint; never allow more than SprintSpeed.
	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if humanoid.WalkSpeed > GameConfig.Player.SprintSpeed then
			humanoid.WalkSpeed = GameConfig.Player.WalkSpeed
		end
	end)
end

function MovementService:Init()
	local function onPlayer(player)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then task.spawn(onCharacter, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
end

return MovementService
