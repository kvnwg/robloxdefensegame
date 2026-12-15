-- StartScreenController: the StarterGui StartScreen.
-- 2026-12-14 revamp (docs/design-review/play-ui): the old pre-lobby "Start Solo Run" panel (world number buttons) is
-- retired for good; the lobby's PLAY menu starts every run, in Studio too (PartyRequest "Solo"). What is left is the
-- run server's wait for the party: a charcoal card with a tumbling die, "WAITING FOR YOUR PARTY" and the number of
-- players that have arrived (RunState Players / PlayersInRun).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(script.Parent.UIKit)

local StartScreenController = {}

function StartScreenController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("StartScreen")
	local overlay = gui:WaitForChild("Overlay")
	local waiting = gui:WaitForChild("WaitingLabel")
	overlay.Visible = false
	overlay:GetPropertyChangedSignal("Visible"):Connect(function()
		if overlay.Visible then overlay.Visible = false end
	end)

	-- the waiting card replaces the bare label
	waiting.Visible = false
	waiting.Text = ""
	local card = UIKit.new("Frame", {
		Name = "WaitingCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(440, 108),
		BackgroundColor3 = Color3.fromRGB(43, 43, 48), BorderSizePixel = 0, Visible = false,
	}, gui)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
	UIKit.new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(12, 12, 14) }, card)
	local cardScale = UIKit.new("UIScale", {}, card)
	local function rescale() cardScale.Scale = UIKit.hudScale() end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	local die = UIKit.glossIcon(card, "Dice", { Position = UDim2.new(0, 58, 0.5, 0), Size = UDim2.fromOffset(80, 80), ZIndex = 3 })
	UIKit.label(card, {
		Text = "WAITING FOR YOUR PARTY", Position = UDim2.fromOffset(110, 20), Size = UDim2.new(1, -126, 0, 34), Max = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local sub = UIKit.label(card, {
		Text = "The run starts when everyone is here", Position = UDim2.fromOffset(110, 60), Size = UDim2.new(1, -126, 0, 24), Max = 18,
		TextXAlignment = Enum.TextXAlignment.Left, Body = true, TextColor3 = Color3.fromRGB(189, 189, 198),
	})

	local function refresh()
		local idle = runState:GetAttribute("State") == "Idle"
		local studio = runState:GetAttribute("IsStudio") == true
		local lobby = runState:GetAttribute("Mode") == "Lobby"
		local show = idle and not studio and not lobby
		if show and not card.Visible then
			card.Visible = true
			UIKit.popIn(card)
		elseif not show then
			card.Visible = false
		end
		local here, need = tonumber(runState:GetAttribute("Players")) or 0, tonumber(runState:GetAttribute("PlayersInRun")) or 0
		sub.Text = need > 1 and ("%d of %d players are here"):format(math.min(here, need), need) or "The run starts when everyone is here"
	end
	-- the die tumbles while you wait
	RunService.RenderStepped:Connect(function()
		if card.Visible and die then
			local t = os.clock() % 1.6
			die.Rotation = t < 0.8 and (1 - (1 - t / 0.8) ^ 2) * 360 or 0
		end
	end)
	for _, k in ipairs({ "State", "IsStudio", "Mode", "Players", "PlayersInRun" }) do
		runState:GetAttributeChangedSignal(k):Connect(refresh)
	end
	refresh()
end

return StartScreenController
