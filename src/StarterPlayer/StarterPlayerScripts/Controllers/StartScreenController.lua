local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StartScreenController = {}

function StartScreenController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local runRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("StartScreen")
	local overlay = gui:WaitForChild("Overlay")
	local waiting = gui:WaitForChild("WaitingLabel")
	local button = overlay.Panel.StartButton

	local function refresh()
		local idle = runState:GetAttribute("State") == "Idle"
		local studio = runState:GetAttribute("IsStudio") == true
		overlay.Visible = idle and studio
		waiting.Visible = idle and not studio
	end

	local debounce = false
	button.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("StartSolo")
		task.delay(1, function() debounce = false end)
	end)

	runState:GetAttributeChangedSignal("State"):Connect(refresh)
	runState:GetAttributeChangedSignal("IsStudio"):Connect(refresh)
	refresh()
end

return StartScreenController
