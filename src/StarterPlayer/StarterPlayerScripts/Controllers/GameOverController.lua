local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileController = require(script.Parent.ProfileController)
local UIKit = require(script.Parent.UIKit)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)

local GameOverController = {}

function GameOverController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local runRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("GameOverScreen")
	local overlay = gui:WaitForChild("Overlay")
	local title = overlay:WaitForChild("Title")
	local sub = overlay:WaitForChild("SubTitle")
	local button = overlay:WaitForChild("PlayAgainButton")

	-- UI theme pass (2026-12-14): a themed card instead of the old loose title and buttons. The StarterGui
	-- title/subtitle/button stay hidden; the card has a header (red DEFEATED / gold WORLD CLEARED), the wave
	-- reached, and glossy PLAY AGAIN / CONTINUE / LOBBY buttons.
	local PanelKit = require(script.Parent.PanelKit)
	local TH = require(ReplicatedStorage.Shared.Data.UI).Theme
	title.Visible, sub.Visible, button.Visible = false, false, false
	button.Active = false
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	local CW, CH, HH = 420, 268, 60
	local card = UIKit.panel(overlay, {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CW, CH),
		BackgroundColor3 = TH.Window.Color, ZIndex = 5,
	})
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(CW, CH) }, card)
	local shadow = UIKit.new("Frame", {
		Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, TH.Window.ShadowOffset),
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = TH.Window.ShadowTransparency, ZIndex = 4,
	}, card)
	UIKit.corner(shadow, TH.Window.Radius)
	local headerHolder = UIKit.new("Frame", { Name = "HeaderHolder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HH), ZIndex = 6 }, card)
	local currentHeader
	local function setHeader(text, iconKey, color)
		if currentHeader then currentHeader:Destroy() end
		currentHeader = PanelKit.header(headerHolder, { Title = text, Icon = iconKey, Color = color, Height = HH, ZIndex = 6, OnClose = false, TitleMax = 30 })
	end
	local waveLabel = UIKit.label(card, {
		Name = "WaveLine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, HH + 16), Size = UDim2.new(1, -40, 0, 34),
		Max = 30, ZIndex = 7, Text = "",
	})
	local subLabel = UIKit.label(card, {
		Name = "SubLine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, HH + 52), Size = UDim2.new(1, -40, 0, 20),
		Max = 16, ZIndex = 7, Body = true, TextColor3 = UIKit.T.Color.TextDim, Text = "",
	})
	local function themedButton(name, text, color, iconKey)
		local b = UIKit.button(card, {
			Name = name, Text = text, BackgroundColor3 = color, Max = 20, Icon = iconKey, ZIndex = 7,
			AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 52),
		})
		return b
	end
	button = themedButton("PlayAgainButton", "PLAY AGAIN", UIKit.T.Color.Green, "Play")
	local continueButton = themedButton("ContinueButton", "CONTINUE", UIKit.T.Color.Gold, "Trophy")
	continueButton.Visible = false
	local lobbyButton = themedButton("LobbyButton", "LOBBY", UIKit.T.Color.Blue, "Lobby")
	lobbyButton.Activated:Connect(function()
		runRequest:FireServer("ReturnToLobby")
	end)
	local function layoutButtons()
		if continueButton.Visible then
			button.Position = UDim2.new(0.5, -96, 1, -84)
			continueButton.Position = UDim2.new(0.5, 96, 1, -84)
			lobbyButton.Position = UDim2.new(0.5, 0, 1, -18)
			card.Size = UDim2.fromOffset(CW, CH + 10)
		else
			button.Position = UDim2.new(0.5, -96, 1, -24)
			lobbyButton.Position = UDim2.new(0.5, 96, 1, -24)
			card.Size = UDim2.fromOffset(CW, CH - 50)
		end
	end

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
			continueButton.Text = "WAVE " .. cp.Wave
		else
			continueButton.Visible = false
		end
		layoutButtons()
	end

	-- A run lost to the wave clock (user request 2026-12-19, "timelimit of 2 minutes to beat each round"; RunState
	-- EndReason "TimeUp", set by RunManager before State turns GameOver) says so: TIME'S UP and the wave's time.
	-- The time is the server's rule (Services.WaveClock:SecondsFor): the last wave of a world gets LastWaveSeconds.
	local function clockLimit(wave)
		local c = GameConfig.Run.WaveClock or {}
		local s = (wave >= (GameConfig.Run.WavesToClear or 100)) and (c.LastWaveSeconds or c.Seconds) or c.Seconds
		s = math.floor(tonumber(s) or 120)
		return string.format("%d:%02d", s // 60, s % 60)
	end
	local timeUpShown = false
	local function paintDefeat()
		local wave = tonumber(runState:GetAttribute("Wave")) or 0
		timeUpShown = runState:GetAttribute("EndReason") == "TimeUp"
		if timeUpShown then
			setHeader("TIME'S UP", "Warning", "Revive")
			waveLabel.Text = "Wave " .. wave .. " wasn't cleared in " .. clockLimit(wave)
			subLabel.Text = "Place stronger turrets to clear waves in time!"
		else
			setHeader("DEFEATED", "Heart", "Revive")
			waveLabel.Text = "You reached wave " .. wave
			subLabel.Text = "Place turrets early and keep moving!"
		end
	end

	local function refresh()
		local state = runState:GetAttribute("State")
		local wave = tostring(runState:GetAttribute("Wave") or 0)
		if state == "GameOver" then
			if not overlay.Visible then
				paintDefeat()
				overlay.Visible = true
				UIKit.popIn(card)
			end
		elseif state == "Cleared" and Players.LocalPlayer:GetAttribute("CeremonyActive") then
			overlay.Visible = false -- the world clear ceremony (ClearCeremonyController) plays first
		elseif state == "Cleared" then
			if not overlay.Visible then
				setHeader("WORLD CLEARED!", "Trophy", "Play")
				waveLabel.Text = "You survived all " .. wave .. " waves"
				subLabel.Text = "The next world is open in the lobby"
				overlay.Visible = true
				UIKit.popIn(card)
			end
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
	-- the reason can land a moment after the state: it only ever turns an open DEFEATED card into TIME'S UP (a new run
	-- clears the reason while the card is still up, and that must not turn it back)
	runState:GetAttributeChangedSignal("EndReason"):Connect(function()
		if overlay.Visible and not timeUpShown and runState:GetAttribute("State") == "GameOver"
			and runState:GetAttribute("EndReason") == "TimeUp" then
			paintDefeat()
		end
	end)
	refresh()
end

return GameOverController
