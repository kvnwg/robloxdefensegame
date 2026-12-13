-- MonetizationController (Phase 18): free AUTO ON/OFF toggle next to the roll bar (pauses / resumes Auto Roll) and
-- "You were defeated!" revive offer overlay (D7: every player is down) (countdown + REVIVE button).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local UIKit = require(script.Parent.UIKit)
local ShopPanel = require(script.Parent.ShopPanel)

local MonetizationController = {}

function MonetizationController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local request = remotes:WaitForChild("MonetizationRequest")
	local announce = remotes:WaitForChild("Announce")
	local gui = UIKit.gui("ShopUI")

	-- Auto Roll toggle
	local autoBtn = UIKit.button(gui, {
		AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(124, 44), Text = "AUTO: OFF",
		BackgroundColor3 = UIKit.Grey, Visible = false, Max = 18, Icon = "Auto",
		Tooltip = "Auto Roll (free): rolls for you whenever you have enough Coins. Tap to pause or resume.",
	})
	autoBtn.Activated:Connect(function()
		task.spawn(function()
			remotes:WaitForChild("SettingsRequest"):FireServer("AutoRollOn", player:GetAttribute("AutoRollOn") ~= true)
		end)
	end)

	-- Revive overlay
	local overlay = UIKit.panel(gui, {
		Name = "ReviveOffer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(340, 200), Visible = false,
	})
	UIKit.shadow(overlay, 7, 16)
	UIKit.autoPop(overlay)
	UIKit.icon(overlay, "Revive", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(64, 64),
	})
	UIKit.label(overlay, { Position = UDim2.fromScale(0.05, 0.12), Size = UDim2.fromScale(0.9, 0.2), Text = "You were defeated!", TextColor3 = UIKit.Red, Max = 30 })
	local countdown = UIKit.label(overlay, { Position = UDim2.fromScale(0.05, 0.34), Size = UDim2.fromScale(0.9, 0.17), Text = "", Max = 20 })
	local reviveBtn = UIKit.button(overlay, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.8, 0.32), Max = 24,
		Icon = "Revive", Tooltip = "Get everyone back up and keep going",
	})
	local revive = Monetization.Products.Revive

	reviveBtn.Activated:Connect(function()
		local _, _, enabled = ShopPanel.ButtonState("Product", "Revive", revive)
		if not enabled then return end
		task.spawn(function() ShopPanel.Buy("Product", "Revive", revive) end)
	end)

	local function tick()
		local state = runState:GetAttribute("State")
		local active = state == "Intermission" or state == "Wave"
		local rollBar = player.PlayerGui:FindFirstChild("RollUI") and player.PlayerGui.RollUI:FindFirstChild("Bar")
		-- hidden while the bag is open (ShopUI draws above InventoryUI)
		local inv = player.PlayerGui:FindFirstChild("InventoryUI")
		local invPanel = inv and inv:FindFirstChild("Panel")
		local bagOpen = inv ~= nil and inv.Enabled and invPanel ~= nil and invPanel.Visible
		local show = active and rollBar ~= nil and rollBar.Visible and not bagOpen
		autoBtn.Visible = show
		if show then
			local on = player:GetAttribute("AutoRollOn") == true
			autoBtn.Text = on and "ON" or "OFF"
			autoBtn.BackgroundColor3 = UIKit.T.Color.Panel
			autoBtn.TextColor3 = on and UIKit.T.Color.Green or UIKit.T.Color.TextFaint
			-- AUTO sits in the roll bar's LeftSlot (RollController, Reference pass)
			local slot = rollBar:FindFirstChild("LeftSlot", true)
			if slot then
				autoBtn.AnchorPoint = Vector2.new(0.5, 0.5)
				autoBtn.Position = UDim2.fromOffset(slot.AbsolutePosition.X + slot.AbsoluteSize.X / 2, slot.AbsolutePosition.Y + slot.AbsoluteSize.Y / 2)
				autoBtn.Size = UDim2.fromOffset(math.max(slot.AbsoluteSize.X, 44), math.max(slot.AbsoluteSize.Y, 30))
			else
				autoBtn.Position = UDim2.fromOffset(rollBar.AbsolutePosition.X - 6, rollBar.AbsolutePosition.Y + rollBar.AbsoluteSize.Y)
			end
		end

		local untilT = tonumber(runState:GetAttribute("ReviveOfferUntil")) or 0
		local left = untilT - workspace:GetServerTimeNow()
		overlay.Visible = left > 0
		if left > 0 then
			countdown.Text = "Revive in time: " .. math.ceil(left) .. "s"
			local text, color = ShopPanel.ButtonState("Product", "Revive", revive)
			reviveBtn.Text = text == "TEST" and "REVIVE (TEST)" or ("REVIVE " .. (revive.PriceLabel or ""))
			if text == "Coming soon" then reviveBtn.Text = "Coming soon" end
			reviveBtn.BackgroundColor3 = color == UIKit.Grey and UIKit.Grey or UIKit.Green
		end
	end

	announce.OnClientEvent:Connect(function(kind)
		if kind == "Revived" then overlay.Visible = false end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then acc = 0; tick() end
	end)
end

return MonetizationController
