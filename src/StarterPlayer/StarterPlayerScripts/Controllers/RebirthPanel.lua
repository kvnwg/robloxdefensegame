-- Rebirth panel (Phase 19): shows rebirth count and bonuses; REBIRTH unlocks after clearing the last world.
-- Resets Cash, dice and the upgrade tree; keeps worlds and the Index. The server decides (ShopRequest "Rebirth").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)

local RebirthPanel = {}

function RebirthPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "REBIRTH")
	local cfg = GameConfig.Rebirth
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local info = PanelKit.text(body, 0.02, 0.0, 0.96, 0.3, "", UIKit.White, 22, Enum.TextXAlignment.Center)
	local nextLine = PanelKit.text(body, 0.02, 0.3, 0.96, 0.2, "", UIKit.Yellow, 20, Enum.TextXAlignment.Center)
	PanelKit.text(body, 0.02, 0.5, 0.96, 0.2,
		"Rebirth resets your Cash, dice and upgrades.\nYou keep unlocked worlds and your Item Index.",
		UIKit.White, 16, Enum.TextXAlignment.Center)
	local btn = UIKit.button(body, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.fromScale(0.6, 0.2),
		Max = 26,
		Icon = "Rebirth",
		Tooltip = "Each rebirth: +50% Luck and +50% Cash forever. Resets Cash, dice and upgrades.",
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, btn)
	local confirmArmed = false
	local refresh

	local function bonus(n) return 1 + cfg.LuckPerRebirth * n end

	refresh = function()
		local p = ProfileController.Get()
		local n = p.Rebirths or 0
		header.TextColor3 = UIKit.White
		header.Text = ("Rebirths: %d"):format(n)
		info.Text = ("Luck x%s   Cash x%s"):format(tostring(bonus(n)), tostring(1 + cfg.CashPerRebirth * n))
		nextLine.Text = ("Next rebirth: Luck x%s   Cash x%s"):format(tostring(bonus(n + 1)), tostring(1 + cfg.CashPerRebirth * (n + 1)))
		confirmArmed = false
		if p.RebirthReady then
			PanelKit.setButton(btn, "REBIRTH", Color3.fromRGB(200, 120, 255))
		else
			PanelKit.setButton(btn, ("Clear world %d again to rebirth"):format(cfg.RequiredWorldCleared), UIKit.Grey)
		end
	end

	btn.Activated:Connect(function()
		local p = ProfileController.Get()
		if not p.RebirthReady then return end
		if not confirmArmed then
			confirmArmed = true
			PanelKit.setButton(btn, "TAP AGAIN TO CONFIRM", UIKit.Red)
			return
		end
		confirmArmed = false
		local okCall, ok, msg = pcall(function() return shop:InvokeServer("Rebirth") end)
		if okCall and msg then PanelKit.flash(header, msg, ok == true, refresh) end
		refresh()
	end)

	ProfileController.Changed:Connect(function() if frame.Visible then refresh() end end)
	return { Frame = frame, Refresh = refresh }
end

return RebirthPanel
