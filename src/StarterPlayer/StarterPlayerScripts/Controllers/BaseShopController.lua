-- BaseShopController: run upgrades UI.
-- Co-op: BASE SHOP billboard over the Terminal, a button when in range, panel with shared Coins,
--   ROLL and run upgrades. Solo: an UPGRADES button above the roll bar opens the upgrade list.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local RunUpgrades = require(ReplicatedStorage.Shared.Data.RunUpgrades)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local BaseShopController = {}

function BaseShopController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequest = remotes:WaitForChild("RollRequest")
	local upgradeRequest = remotes:WaitForChild("RunUpgradeRequest")
	local gui = UIKit.gui("BaseShopUI")
	local range = (GameConfig.Coop and GameConfig.Coop.TerminalRange) or 18

	local function isCoop() return runState:GetAttribute("IsCoop") == true end
	local function coins()
		if isCoop() then return tonumber(runState:GetAttribute("SharedCoins")) or 0 end
		return tonumber(player:GetAttribute("Coins")) or 0
	end

	-- Builds one panel; withRoll adds the big ROLL row. Returns frame and an update function.
	local function buildPanel(title, withRoll)
		local frame, header, body = PanelKit.make(gui, title)
		PanelKit.list(body)
		local order = 0
		local rollBtn, rollCost
		if withRoll then
			local r = PanelKit.row(body, 76, order)
			rollBtn = UIKit.button(r, {
				Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), Text = "",
				Tooltip = "Roll with the shared Coins pile",
			})
			UIKit.icon(rollBtn, "Roll", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0.8, 0, 0.8, 0),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
			})
			UIKit.label(rollBtn, { Name = "Title", Text = "ROLL", Position = UDim2.new(0, 6, 0, 2), Size = UDim2.new(1, -12, 0.6, 0), Max = 34 })
			rollCost = UIKit.label(rollBtn, { Position = UDim2.new(0, 6, 0.6, 0), Size = UDim2.new(1, -12, 0.36, 0), Max = 20 })
			rollBtn.Activated:Connect(function() rollRequest:FireServer() end)
		end
		local rows = {}
		for i, u in ipairs(RunUpgrades.List) do
			local r = PanelKit.row(body, 66, i)
			PanelKit.text(r, 0.03, 0.04, 0.55, 0.34, u.Name, UIKit.T.Color.Text, 18)
			local lv = PanelKit.text(r, 0.03, 0.4, 0.55, 0.26, "", UIKit.White, 16)
			PanelKit.text(r, 0.03, 0.68, 0.6, 0.26, u.Description, UIKit.Muted, 14)
			local buy = UIKit.button(r, {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.3, 0, 0.8, 0), Max = 20,
				Icon = "Coin", Tooltip = u.Name .. ": " .. tostring(u.Description or ""),
			})
			buy.Activated:Connect(function()
				task.spawn(function()
					local ok, success, msg = pcall(function() return upgradeRequest:InvokeServer(u.Id) end)
					if not ok then success, msg = false, "Error" end
					if msg and msg ~= "" then
						PanelKit.flash(header, msg, success, function() header.Text = "Coins: " .. NumberFormat.Short(coins()) end)
					end
				end)
			end)
			rows[i] = { u = u, lv = lv, buy = buy }
		end
		local function update()
			if not frame.Visible then return end
			local c = coins()
			if header.TextColor3 == UIKit.White then
				local prefix = isCoop() and "Shared Coins: " or "Coins: "
				UIKit.numberTo(header, c, function(v) return prefix .. NumberFormat.Short(v) end)
			end
			if rollBtn then
				local cost = tonumber(player:GetAttribute("RollCost")) or 0
				local free = (tonumber(player:GetAttribute("FreeRolls")) or 0) > 0 or cost <= 0
				rollCost.Text = free and "FREE" or (NumberFormat.Short(cost) .. " Coins")
				rollBtn.BackgroundColor3 = (free or c >= cost) and UIKit.Green or UIKit.Grey
			end
			for _, r in ipairs(rows) do
				local level = tonumber(runState:GetAttribute("RunUpgrade_" .. r.u.Id)) or 0
				r.lv.Text = "Lv " .. level .. "/" .. r.u.MaxLevel
				if level >= r.u.MaxLevel then
					UIKit.cancelNumber(r.buy)
					PanelKit.setButton(r.buy, "MAX", UIKit.Grey, false)
				else
					local cost = RunUpgrades.CostFor(r.u.Id, level + 1)
					PanelKit.setButton(r.buy, r.buy.Text, c >= cost and UIKit.Green or UIKit.Grey, "Coin")
					UIKit.numberTo(r.buy, cost, NumberFormat.Short)
				end
			end
		end
		return frame, update
	end

	local shopFrame, updateShop = buildPanel("BASE SHOP", false) -- no ROLL button: rolls are free and automatic
	local upgFrame, updateUpg = buildPanel("RUN UPGRADES", false)

	-- Slot above the roll bar: BASE SHOP button / UPGRADES button / hint label.
	local function slotButton(text, color, icon, tip)
		return UIKit.button(gui, {
			AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 42),
			Text = text, BackgroundColor3 = color, Visible = false, Max = 20, Icon = icon, Tooltip = tip,
		})
	end
	local shopBtn = slotButton("BASE SHOP", UIKit.Yellow, "Shop", "Shared rolls and run upgrades")
	local upgBtn = slotButton("UPGRADES", UIKit.T.Color.Panel, "Upgrades", "Run upgrades: Luck, health, turret damage and more (this run only)")
	local hint = UIKit.label(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(240, 28),
		Text = "Roll at the BASE SHOP", TextColor3 = UIKit.Yellow, Visible = false, Max = 18,
	})
	shopBtn.Activated:Connect(function() shopFrame.Visible = not shopFrame.Visible; upgFrame.Visible = false end)
	upgBtn.Activated:Connect(function() upgFrame.Visible = not upgFrame.Visible; shopFrame.Visible = false end)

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

		-- close panels that no longer apply
		if not active then shopFrame.Visible = false; upgFrame.Visible = false end
		if coop and not near then shopFrame.Visible = false end
		if coop then upgFrame.Visible = false else shopFrame.Visible = false end

		local rollBar = player.PlayerGui:FindFirstChild("RollUI") and player.PlayerGui.RollUI:FindFirstChild("Bar")
		local show = active and rollBar ~= nil and rollBar.Visible
		shopBtn.Visible = show and coop and near
		upgBtn.Visible = false -- removed from the roll bar (user request 2026-12-13); upgrades live on the left rail
		hint.Visible = show and coop and not near
		if hint.Visible then
			hint.Text = player:GetAttribute("AutoRollOn") == true and "Auto Roll paused: go to the BASE SHOP" or "Roll at the BASE SHOP"
		end
		if show then
			local pos = UDim2.fromOffset(rollBar.AbsolutePosition.X + rollBar.AbsoluteSize.X / 2, rollBar.AbsolutePosition.Y - 6)
			shopBtn.Position, hint.Position = pos, pos
			-- solo UPGRADES sits in the roll bar's RightSlot (RollController, Reference pass)
			local slot = rollBar:FindFirstChild("RightSlot", true)
			if slot then
				upgBtn.AnchorPoint = Vector2.new(0.5, 0.5)
				upgBtn.Position = UDim2.fromOffset(slot.AbsolutePosition.X + slot.AbsoluteSize.X / 2, slot.AbsolutePosition.Y + slot.AbsoluteSize.Y / 2)
				upgBtn.Size = UDim2.fromOffset(math.max(slot.AbsoluteSize.X, 44), math.max(slot.AbsoluteSize.Y, 30))
			else
				upgBtn.Position = pos
			end
		end
		updateShop()
		updateUpg()
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.15 then acc = 0; tick() end
	end)
	tick()
end

return BaseShopController
