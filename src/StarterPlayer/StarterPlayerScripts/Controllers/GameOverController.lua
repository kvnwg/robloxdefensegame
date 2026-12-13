local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameOverController = {}

function GameOverController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local runRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("GameOverScreen")
	local overlay = gui:WaitForChild("Overlay")
	local title = overlay:WaitForChild("Title")
	local sub = overlay:WaitForChild("SubTitle")
	local button = overlay:WaitForChild("PlayAgainButton")

	local function refresh()
		local state = runState:GetAttribute("State")
		local wave = tostring(runState:GetAttribute("Wave") or 0)
		if state == "GameOver" then
			title.Text = "CORE DESTROYED"
			title.TextColor3 = Color3.fromRGB(255, 90, 90)
			sub.Text = "You reached wave " .. wave
			overlay.Visible = true
		elseif state == "Cleared" then
			title.Text = "WORLD CLEARED!"
			title.TextColor3 = Color3.fromRGB(255, 214, 90)
			sub.Text = "You survived all " .. wave .. " waves"
			overlay.Visible = true
		else
			overlay.Visible = false
		end
	end

	local debounce = false
	button.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("Restart")
		task.delay(1, function() debounce = false end)
	end)

	runState:GetAttributeChangedSignal("State"):Connect(refresh)
	runState:GetAttributeChangedSignal("Wave"):Connect(refresh)
	refresh()
end

return GameOverController
