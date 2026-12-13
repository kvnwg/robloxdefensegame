local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)

local StartScreenController = {}

function StartScreenController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local runRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("StartScreen")
	local overlay = gui:WaitForChild("Overlay")
	local waiting = gui:WaitForChild("WaitingLabel")
	local panel = overlay.Panel
	local button = panel.StartButton
	local subtitle = panel.Subtitle

	-- World picker row + Continue button (built at runtime)
	local selected = 1
	local row = UIKit.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromScale(0.9, 0.14),
	}, panel)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local continueButton = button:Clone()
	continueButton.Name = "ContinueButton"
	continueButton.Visible = false
	continueButton.BackgroundColor3 = UIKit.Yellow
	continueButton.Parent = panel
	-- theme: icons + press/hover feedback (static objects are pre-styled in StarterGui)
	UIKit.setIcon(button, "Play")
	UIKit.pressFx(button)
	UIKit.setIcon(continueButton, "Trophy")
	UIKit.pressFx(continueButton)
	UIKit.autoPop(panel)
	UIKit.popIn(panel)
	local worldButtons = {}

	local function unlocked(w)
		local hi = tonumber(ProfileController.Get().HighestUnlockedWorld) or 1
		return w.Enabled == true and w.Order <= hi
	end

	local function refreshPicker()
		local w = Worlds.List[selected]
		for i, wb in ipairs(worldButtons) do
			local world = Worlds.List[i]
			wb.BackgroundColor3 = (i == selected) and UIKit.Yellow or (unlocked(world) and UIKit.Green or UIKit.Grey)
		end
		subtitle.Text = "World " .. w.Order .. ": " .. w.Name
		local cp = ProfileController.Checkpoint(w.Order)
		if cp and cp.Wave then
			continueButton.Visible = true
			continueButton.Text = "CONTINUE (wave " .. cp.Wave .. ")"
			button.Position = UDim2.fromScale(0.27, 0.84)
			button.Size = UDim2.fromScale(0.44, 0.2)
			continueButton.Position = UDim2.fromScale(0.74, 0.84)
			continueButton.Size = UDim2.fromScale(0.44, 0.2)
		else
			continueButton.Visible = false
			button.Position = UDim2.fromScale(0.5, 0.84)
			button.Size = UDim2.fromScale(0.7, 0.2)
		end
	end

	for i, w in ipairs(Worlds.List) do
		local wb = UIKit.button(row, {
			Size = UDim2.new(0.1, 0, 1, 0),
			Text = tostring(w.Order),
			LayoutOrder = i,
			Max = 22,
			Tooltip = "World " .. w.Order .. ": " .. tostring(w.Name),
		})
		wb.Activated:Connect(function()
			if unlocked(w) then
				selected = i
			end
			refreshPicker()
		end)
		worldButtons[i] = wb
	end
	ProfileController.Changed:Connect(refreshPicker)
	refreshPicker()

	local function refresh()
		local idle = runState:GetAttribute("State") == "Idle"
		local studio = runState:GetAttribute("IsStudio") == true
		local lobby = runState:GetAttribute("Mode") == "Lobby"
		overlay.Visible = idle and studio and not lobby
		waiting.Visible = idle and not studio and not lobby
	end

	local debounce = false
	button.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("StartSolo", { World = Worlds.List[selected].Id, Continue = false })
		task.delay(1, function() debounce = false end)
	end)
	continueButton.Activated:Connect(function()
		if debounce then return end
		debounce = true
		runRequest:FireServer("StartSolo", { World = Worlds.List[selected].Id, Continue = true })
		task.delay(1, function() debounce = false end)
	end)

	runState:GetAttributeChangedSignal("State"):Connect(refresh)
	runState:GetAttributeChangedSignal("IsStudio"):Connect(refresh)
	runState:GetAttributeChangedSignal("Mode"):Connect(refresh)
	refresh()
end

return StartScreenController
