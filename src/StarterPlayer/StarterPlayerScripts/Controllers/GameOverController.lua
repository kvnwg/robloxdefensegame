local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileController = require(script.Parent.ProfileController)
local UIKit = require(script.Parent.UIKit)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)

local GameOverController = {}

function GameOverController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local runRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("GameOverScreen")
	local overlay = gui:WaitForChild("Overlay")
	local title = overlay:WaitForChild("Title")
	local sub = overlay:WaitForChild("SubTitle")
	local button = overlay:WaitForChild("PlayAgainButton")

	local continueButton = button:Clone()
	continueButton.Name = "ContinueButton"
	continueButton.Visible = false
	continueButton.BackgroundColor3 = Color3.fromRGB(255, 214, 90)
	continueButton.Parent = overlay

	local lobbyButton = button:Clone()
	lobbyButton.Name = "LobbyButton"
	lobbyButton.Text = "LOBBY"
	lobbyButton.BackgroundColor3 = Color3.fromRGB(95, 140, 235)
	lobbyButton.Position = UDim2.fromScale(0.5, 0.8)
	lobbyButton.Size = UDim2.fromScale(0.4, 0.1)
	lobbyButton.Parent = overlay
	lobbyButton.Activated:Connect(function()
		runRequest:FireServer("ReturnToLobby")
	end)
	-- theme: icons + press/hover feedback, big icon over the title
	UIKit.setIcon(button, "Play")
	UIKit.setIcon(continueButton, "Trophy")
	UIKit.setIcon(lobbyButton, "Lobby")
	for _, b in ipairs({ button, continueButton, lobbyButton }) do
		UIKit.pressFx(b)
	end
	local bigIcon = UIKit.icon(overlay, "Core", {
		Name = "BigIcon", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.3, -title.AbsoluteSize.Y * 0.5),
		Size = UDim2.fromScale(0.12, 0.12), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	local function placeIcon()
		bigIcon.Position = UDim2.new(0.5, 0, title.Position.Y.Scale, -title.AbsoluteSize.Y * title.AnchorPoint.Y - 4)
	end
	title:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeIcon)
	placeIcon()

	local function currentWorld()
		local order = tonumber(runState:GetAttribute("WorldOrder")) or 1
		for _, w in ipairs(Worlds.List) do
			if w.Order == order then return w end
		end
		return Worlds.List[1]
	end

	local function refreshContinue()
		local cp = ProfileController.Checkpoint(currentWorld().Order)
		if cp and cp.Wave and overlay.Visible then
			continueButton.Visible = true
			continueButton.Text = "CONTINUE FROM WAVE " .. cp.Wave
			button.Position = UDim2.fromScale(0.27, 0.65)
			continueButton.Position = UDim2.fromScale(0.73, 0.65)
			button.Size = UDim2.fromScale(0.4, 0.12)
			continueButton.Size = UDim2.fromScale(0.4, 0.12)
		else
			continueButton.Visible = false
			button.Position = UDim2.fromScale(0.5, 0.65)
		end
	end

	local function refresh()
		local state = runState:GetAttribute("State")
		local wave = tostring(runState:GetAttribute("Wave") or 0)
		if state == "GameOver" then
			bigIcon.Image = UIKit.iconImage("Core")
			title.Text = "CORE DESTROYED"
			title.TextColor3 = Color3.fromRGB(255, 90, 90)
			sub.Text = "You reached wave " .. wave
			overlay.Visible = true
		elseif state == "Cleared" and Players.LocalPlayer:GetAttribute("CeremonyActive") then
			overlay.Visible = false -- the world clear ceremony (ClearCeremonyController) plays first
		elseif state == "Cleared" then
			bigIcon.Image = UIKit.iconImage("Trophy")
			title.Text = "WORLD CLEARED!"
			title.TextColor3 = Color3.fromRGB(255, 214, 90)
			sub.Text = "You survived all " .. wave .. " waves"
			overlay.Visible = true
		else
			overlay.Visible = false
		end
		refreshContinue()
	end

	local debounce = false
	button.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("Restart", { World = currentWorld().Id, Continue = false })
		task.delay(1, function() debounce = false end)
	end)
	continueButton.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("Restart", { World = currentWorld().Id, Continue = true })
		task.delay(1, function() debounce = false end)
	end)
	ProfileController.Changed:Connect(refreshContinue)

	-- Cleared: wait a frame so the ceremony can claim the screen first (it sets CeremonyActive)
	runState:GetAttributeChangedSignal("State"):Connect(function()
		if runState:GetAttribute("State") == "Cleared" then task.defer(refresh) else refresh() end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("CeremonyActive"):Connect(refresh)
	runState:GetAttributeChangedSignal("Wave"):Connect(refresh)
	refresh()
end

return GameOverController
