-- BaseShopController: the co-op base shop. A BASE SHOP billboard over the Terminal, a BASE SHOP button above the
-- roll bar when in range (opens the RUN SHOP menu, RunShopPanel, paid from the buyer's Coins) and a hint when away.
-- Solo players open the same RUN SHOP from the left rail's Run Shop tile or the Coin chip (D12).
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

	-- The shop itself is the RUN SHOP menu (RunShopPanel, opened through the left rail's menu system).
	local function toggleRunShop()
		local ok, PM = pcall(require, script.Parent.ProgressMenuController)
		if ok and PM.Toggle then PM.Toggle("RunShop") end
	end

	-- Slot above the roll bar (co-op): BASE SHOP button near the terminal, else a hint label.
	local shopBtn = UIKit.button(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 42),
		Text = "BASE SHOP", BackgroundColor3 = UIKit.Yellow, Visible = false, Max = 20, Icon = "Coin",
		Tooltip = "Run Shop: spend Coins on power for the whole team this run",
	})
	local hint = UIKit.label(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(240, 28),
		Text = "Roll at the BASE SHOP", TextColor3 = UIKit.Yellow, Visible = false, Max = 18,
	})
	shopBtn.Activated:Connect(toggleRunShop)

	-- Terminal lookup + billboard
	local terminal
	local billboard = UIKit.new("BillboardGui", {
		Name = "BaseShopMarker", Size = UDim2.fromOffset(160, 60), StudsOffset = Vector3.new(0, 7, 0),
		AlwaysOnTop = true, MaxDistance = 500, Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	UIKit.label(billboard, { Size = UDim2.new(1, 0, 0.55, 0), Text = "BASE SHOP", TextColor3 = UIKit.Yellow, Max = 26 })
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
			hint.Text = player:GetAttribute("AutoRollOn") == true and "Auto Roll paused: go to the BASE SHOP" or "Roll at the BASE SHOP"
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
