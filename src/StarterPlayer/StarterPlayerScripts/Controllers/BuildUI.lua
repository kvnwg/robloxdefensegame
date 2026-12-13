-- BuildUI: the build-mode bar (helper for BuildController, no Start). Bottom-center panel with the
-- item name, a status line (why a spot is invalid) and big ROTATE / PLACE / CANCEL buttons that work
-- on touch. The roll bar (RollUI) is hidden while building.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)

local BuildUI = {}

function BuildUI.Create(callbacks)
	local gui = UIKit.gui("BuildUI")
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

	local bar = UIKit.new("Frame", {
		Name = "BuildBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.46, 0, 0, 150), BackgroundTransparency = 1, Visible = false,
	}, gui)
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 150), MaxSize = Vector2.new(460, 150) }, bar)

	local hint = UIKit.label(bar, {
		Name = "Hint", Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 20), Max = 15,
		TextColor3 = Color3.fromRGB(230, 225, 245),
	})
	local info = UIKit.panel(bar, { Name = "Info", Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 54) })
	local nameLabel = UIKit.label(info, {
		Name = "ItemName", Position = UDim2.new(0, 8, 0, 3), Size = UDim2.new(1, -16, 0, 24), Max = 22,
	})
	local status = UIKit.label(info, {
		Name = "Status", Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 22), Max = 17,
	})

	local row = UIKit.new("Frame", {
		Name = "Buttons", Position = UDim2.new(0, 0, 0, 82), Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1,
	}, bar)
	local rotate = UIKit.button(row, {
		Name = "Rotate", Text = "⟳ ROTATE", Size = UDim2.new(0.27, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(95, 140, 235), Max = 20,
	})
	local place = UIKit.button(row, {
		Name = "Place", Text = "PLACE", Size = UDim2.new(0.42, 0, 1, 0), Position = UDim2.new(0.29, 0, 0, 0), Max = 32,
	})
	local cancel = UIKit.button(row, {
		Name = "Cancel", Text = "✖ CANCEL", Size = UDim2.new(0.27, 0, 1, 0), Position = UDim2.new(0.73, 0, 0, 0),
		BackgroundColor3 = UIKit.Red, Max = 20,
	})

	rotate.Activated:Connect(callbacks.OnRotate)
	cancel.Activated:Connect(callbacks.OnCancel)
	place.Activated:Connect(function()
		task.spawn(callbacks.OnPlace)
	end)

	local valid, busy, flashUntil = false, false, 0
	local rollWasEnabled = true

	local function refreshHint()
		if UIS.PreferredInput == Enum.PreferredInput.Touch then
			hint.Text = "Drag on the ground to move · tap PLACE"
		elseif UIS.PreferredInput == Enum.PreferredInput.Gamepad then
			hint.Text = "R2 place · Y rotate · B cancel"
		else
			hint.Text = "Click to place · R rotate · Q cancel"
		end
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHint)

	local function refreshPlace()
		place.Text = busy and "..." or "PLACE"
		place.BackgroundColor3 = (valid and not busy) and UIKit.Green or UIKit.Grey
	end

	local api = {}

	function api.Show(item, mutation)
		local mutText = UIKit.mutationInfo(mutation)
		nameLabel.Text = (mutText and (mutText .. " ") or "") .. tostring(item.Name)
		nameLabel.TextColor3 = UIKit.tierColor(item.Rarity)
		valid, busy, flashUntil = false, false, 0
		status.Text = ""
		refreshHint()
		refreshPlace()
		for _, name in ipairs({ "InventoryUI", "OddsUI" }) do
			local g = pg:FindFirstChild(name)
			if g then
				g.Enabled = false
			end
		end
		local roll = pg:FindFirstChild("RollUI")
		if roll and not bar.Visible then
			rollWasEnabled = roll.Enabled
			roll.Enabled = false
		end
		bar.Visible = true
	end

	function api.Hide()
		bar.Visible = false
		local roll = pg:FindFirstChild("RollUI")
		if roll then
			roll.Enabled = rollWasEnabled
		end
	end

	function api.SetStatus(isValid: boolean, text: string)
		valid = isValid
		refreshPlace()
		if os.clock() < flashUntil then
			return
		end
		status.Text = text
		status.TextColor3 = isValid and UIKit.Green or UIKit.Red
	end

	-- Shows a message (e.g. the server's refusal) for 2 seconds over the live status.
	function api.Flash(text: string)
		flashUntil = os.clock() + 2
		status.Text = text
		status.TextColor3 = UIKit.Yellow
	end

	function api.SetBusy(isBusy: boolean)
		busy = isBusy
		refreshPlace()
	end

	return api
end

return BuildUI
