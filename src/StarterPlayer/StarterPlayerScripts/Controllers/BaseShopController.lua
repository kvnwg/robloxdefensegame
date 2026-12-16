-- BaseShopController: the co-op roll station (the hut that used to be the base shop, D5). Co-op players roll only
-- near it (D3). A ROLL STATION billboard over its Terminal, a RUN STATS button above the roll bar when in range (opens
-- the Run Stats panel, RunStatsPanel) and a hint when away. Everyone can also open Run Stats from the left rail's
-- Stats tile or the Coin chip.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)

local BaseShopController = {}

function BaseShopController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = UIKit.gui("BaseShopUI")
	local range = (GameConfig.Coop and GameConfig.Coop.TerminalRange) or 18

	local function isCoop() return runState:GetAttribute("IsCoop") == true end

	-- The button opens the Run Stats panel (RunStatsPanel, through the left rail's menu system).
	local function toggleRunStats()
		local ok, PM = pcall(require, script.Parent.ProgressMenuController)
		if ok and PM.Toggle then PM.Toggle("RunStats") end
	end

	-- Slot above the roll bar (co-op): RUN STATS button near the roll station, else a hint label.
	local shopBtn = UIKit.button(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 42),
		Text = "RUN STATS", BackgroundColor3 = UIKit.Yellow, Visible = false, Max = 20, Icon = "Damage",
		Tooltip = "Run Stats: your Luck, Coins, kills and strongest turret this run",
	})
	local hint = UIKit.label(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 28),
		Text = "Roll at the ROLL STATION", TextColor3 = UIKit.Yellow, Visible = false, Max = 18,
	})
	shopBtn.Activated:Connect(toggleRunStats)

	-- Terminal lookup + billboard
	local terminal
	local billboard = UIKit.new("BillboardGui", {
		Name = "BaseShopMarker", Size = UDim2.fromOffset(200, 60), StudsOffset = Vector3.new(0, 7, 0),
		AlwaysOnTop = true, MaxDistance = 500, Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	UIKit.label(billboard, { Size = UDim2.new(1, 0, 0.55, 0), Text = "ROLL STATION", TextColor3 = UIKit.Yellow, Max = 26 })
	UIKit.label(billboard, { Size = UDim2.new(1, 0, 0.45, 0), Position = UDim2.fromScale(0, 0.55), Text = "▼", TextColor3 = UIKit.Yellow, Max = 26 })

	local function findTerminal()
		if terminal and terminal:IsDescendantOf(workspace) then return terminal end
		terminal = nil
		local map = workspace:FindFirstChild("Map")
		local shop = map and map:FindFirstChild("CoopShop")
		if shop then
			local t = shop:FindFirstChild("Terminal", true)
			if t and t:IsA("Attachment") then terminal = t end
		end
		return terminal
	end

	local function inRange()
		local t = findTerminal()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not (t and root) then return false end
		return (root.Position - t.WorldPosition).Magnitude <= range
	end

	local function tick()
		local state = runState:GetAttribute("State")
		local active = (state == "Intermission" or state == "Wave") and runState:GetAttribute("Mode") ~= "Lobby"
		local coop = isCoop()
		local near = coop and inRange()

		billboard.Enabled = active and coop and findTerminal() ~= nil
		if billboard.Enabled then billboard.Adornee = terminal end

		local rollBar = player.PlayerGui:FindFirstChild("RollUI") and player.PlayerGui.RollUI:FindFirstChild("Bar")
		local show = active and rollBar ~= nil and rollBar.Visible
		shopBtn.Visible = show and coop and near
		hint.Visible = show and coop and not near
		if hint.Visible then
			hint.Text = player:GetAttribute("AutoRollOn") == true and "Auto Roll paused: go to the ROLL STATION" or "Roll at the ROLL STATION"
		end
		if show then
			local pos = UDim2.fromOffset(rollBar.AbsolutePosition.X + rollBar.AbsoluteSize.X / 2, rollBar.AbsolutePosition.Y - 6)
			shopBtn.Position, hint.Position = pos, pos
		end
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.15 then acc = 0; tick() end
	end)
	tick()
end

return BaseShopController
