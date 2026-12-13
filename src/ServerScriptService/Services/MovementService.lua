-- MovementService: sets each character's walk speed from GameConfig.Player.
-- Sprinting is handled on the client (SprintController) and capped to SprintSpeed here.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))

local MovementService = {}

-- WalkBonus (player attribute, upgrade tree Walkspeed branch, set by RunPlayerService:Sync) adds to both speeds.
local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	local player = Players:GetPlayerFromCharacter(character)
	local function bonus() return player and tonumber(player:GetAttribute("WalkBonus")) or 0 end
	humanoid.WalkSpeed = GameConfig.Player.WalkSpeed + bonus()
	-- The client changes WalkSpeed to sprint; never allow more than SprintSpeed (+ bonus).
	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if humanoid.WalkSpeed > GameConfig.Player.SprintSpeed + bonus() + 0.01 then
			humanoid.WalkSpeed = GameConfig.Player.WalkSpeed + bonus()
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
