-- BuildUI: build-mode UI (helper for BuildController, no Start). Both panels sit in the roll bar's
-- footprint (bottom-center, 0.46 wide, 280-460 px, 150 px tall) and hide the roll bar while shown:
--  * Tray: placeable bag items (3D icon, name in its rarity color, count, PLACED tag for turrets
--    already down). Tap one to place it. Opened by B / gamepad DPad up (the roll bar has TURRETS / STRUCTURES since 2026-12-14).
--  * Build bar: item name, status line (why a spot is invalid), GRID toggle, and big
--    ROTATE / PLACE ✓ / CANCEL ✕ buttons that work on touch.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local RarityText = require(script.Parent.RarityText)
local ItemModels = require(RS.Shared.Util.ItemModels)
local TurretPower = require(RS.Shared.Util.TurretPower)

local KIND_ICON = {
	Turret = "🎯", Wall = "🧱", Room = "🏠", Platform = "🪵", Spikes = "🔱", Barricade = "🚧",
}

local BuildUI = {}

-- 3D icon of the item in a ViewportFrame (falls back to an emoji if the model can't be built).
local function itemIcon(parent, item, mutation)
	local vf = UIKit.new("ViewportFrame", {
		Name = "Icon", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -48), Position = UDim2.new(0, 4, 0, 4),
		Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.fromRGB(255, 250, 235),
		LightDirection = Vector3.new(-1, -2, -1),
	}, parent)
	local ok, model = pcall(ItemModels.Build, item, mutation)
	if not ok or not model then
		vf:Destroy()
		UIKit.label(parent, {
			Name = "Icon", Text = KIND_ICON[item.Kind or item.Category] or "📦", Size = UDim2.new(1, -8, 1, -34),
			Position = UDim2.new(0, 4, 0, 4), Max = 40,
		})
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vf
	local cf, size = model:GetBoundingBox()
	local r = math.max(size.X, size.Y, size.Z)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(1, 0.8, 1).Unit * r * 1.75, cf.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
end

function BuildUI.Create(callbacks)
	local gui = UIKit.gui("BuildUI")
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Roll bar and bag are hidden while the tray or the build bar is open.
	local rollTaken, rollWasEnabled = false, true
	local function takeRoll()
		for _, name in ipairs({ "InventoryUI" }) do
			local g = pg:FindFirstChild(name)
			if g then
				g.Enabled = false
			end
		end
		local roll = pg:FindFirstChild("RollUI")
		if roll and not rollTaken then
			rollWasEnabled = roll.Enabled
			roll.Enabled = false
		end
		rollTaken = true
	end
	local function giveRoll()
		if not rollTaken then
			return
		end
		rollTaken = false
		local roll = pg:FindFirstChild("RollUI")
		if roll then
			roll.Enabled = rollWasEnabled
		end
	end

	local function popIn(frame)
		UIKit.popIn(frame)
	end

	---------------------------------------------------------------- tray
	-- quick build tray (UI theme, F4): the BUILD header bar in the STRUCTURES blue with the hint beside the title
	local TRAY_H, TRAY_HEAD = 160, 42
	local tray = UIKit.panel(gui, {
		Name = "BuildTray", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.46, 0, 0, TRAY_H), Visible = false,
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(300, TRAY_H), MaxSize = Vector2.new(480, TRAY_H) }, tray)
	local trayHead, trayTitle, trayClose = PanelKit.header(tray, {
		Title = "BUILD", Icon = "Build", Color = "Build", Height = TRAY_HEAD, TitleMax = 22,
		OnClose = function() callbacks.OnTrayClose() end,
	})
	trayTitle.Size = UDim2.new(0, 70, trayTitle.Size.Y.Scale, trayTitle.Size.Y.Offset)
	UIKit.tooltip(trayClose, "Close the build tray (B)")
	local trayHint = UIKit.label(trayHead, {
		Name = "Hint", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, trayTitle.Position.X.Offset + 76, 0.5, -1),
		Size = UDim2.new(1, -(trayTitle.Position.X.Offset + 76) - TRAY_HEAD - 6, 0, 18), Max = 14, Body = true,
		TextColor3 = Color3.fromRGB(232, 240, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = trayTitle.ZIndex,
	})
	local hs = trayHint:FindFirstChild("TextStroke")
	if hs then hs.Color = Color3.fromRGB(58, 130, 220):Lerp(Color3.new(0, 0, 0), 0.58); hs.Thickness = 1.5; hs.Transparency = 0 end
	local list = UIKit.new("ScrollingFrame", {
		Name = "Items", Position = UDim2.new(0, 8, 0, TRAY_HEAD + 6), Size = UDim2.new(1, -16, 1, -(TRAY_HEAD + 14)),
		BackgroundColor3 = UIKit.T.Color.Well, BackgroundTransparency = 0.2, BorderSizePixel = 0,
		ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X,
		ElasticBehavior = Enum.ElasticBehavior.Always,
	}, tray)
	UIKit.corner(list, 10)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5),
	}, list)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	local emptyLabel = UIKit.label(list, {
		Name = "Empty", Text = "No turrets or structures in your bag. Roll for some!", Size = UDim2.new(0, 260, 1, 0),
		Max = 16, TextColor3 = UIKit.T.Color.TextDim, Visible = false, TextWrapped = true, Body = true,
	})

	---------------------------------------------------------------- build bar
	local bar = UIKit.new("Frame", {
		Name = "BuildBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.46, 0, 0, 150), BackgroundTransparency = 1, Visible = false,
	}, gui)
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 150), MaxSize = Vector2.new(460, 150) }, bar)

	local hint = UIKit.label(bar, {
		Name = "Hint", Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 20), Max = 15,
		TextColor3 = Color3.fromRGB(230, 225, 245),
	})
	local info = UIKit.panel(bar, { Name = "Info", Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, -72, 0, 54) })
	local nameLabel = UIKit.label(info, {
		Name = "ItemName", Position = UDim2.new(0, 8, 0, 3), Size = UDim2.new(1, -16, 0, 24), Max = 22,
	})
	local status = UIKit.label(info, {
		Name = "Status", Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 22), Max = 17,
	})
	local grid = UIKit.button(bar, {
		Name = "Grid", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 22),
		Size = UDim2.new(0, 66, 0, 54), BackgroundColor3 = UIKit.Grey,
		Tooltip = "Snap to grid on/off (G)",
	})
	UIKit.label(grid, { Text = "#", Position = UDim2.new(0, 2, 0, 3), Size = UDim2.new(1, -4, 0.5, -2), Max = 22 })
	local gridText = UIKit.label(grid, { Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.new(1, -4, 0.45, -2), Max = 14 })
	grid.Activated:Connect(callbacks.OnGrid)

	local row = UIKit.new("Frame", {
		Name = "Buttons", Position = UDim2.new(0, 0, 0, 82), Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1,
	}, bar)
	local rotate = UIKit.button(row, {
		Name = "Rotate", Text = "ROTATE", Size = UDim2.new(0.27, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = UIKit.Blue, Max = 20, Icon = "Rotate", Tooltip = "Rotate 90° (R)",
	})
	local place = UIKit.button(row, {
		Name = "Place", Text = "PLACE", Size = UDim2.new(0.42, 0, 1, 0), Position = UDim2.new(0.29, 0, 0, 0), Max = 32,
		Icon = "Place", Tooltip = "Place here (click)",
	})
	local cancel = UIKit.button(row, {
		Name = "Cancel", Text = "CANCEL", Size = UDim2.new(0.27, 0, 1, 0), Position = UDim2.new(0.73, 0, 0, 0), -- (no ✕: the display font has no such glyph)
		BackgroundColor3 = UIKit.Red, Max = 20, Tooltip = "Leave build mode (Q)",
	})

	rotate.Activated:Connect(callbacks.OnRotate)
	cancel.Activated:Connect(callbacks.OnCancel)
	place.Activated:Connect(function()
		task.spawn(callbacks.OnPlace)
	end)

	local valid, busy, flashUntil = false, false, 0
	local countText = ""

	local function refreshHint()
		if UIS.PreferredInput == Enum.PreferredInput.Touch then
			hint.Text = "Drag on the ground to move · tap ✓ PLACE"
			trayHint.Text = "Tap an item to place it"
		elseif UIS.PreferredInput == Enum.PreferredInput.Gamepad then
			hint.Text = "R2 place · Y rotate · X grid · B cancel"
			trayHint.Text = "Pick an item · DPad ↑ close"
		else
			hint.Text = "Click to place · R rotate · G grid · Q cancel"
			trayHint.Text = "Pick an item · B to close"
		end
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHint)
	refreshHint()

	local function refreshPlace()
		place.Text = busy and "..." or ("PLACE" .. countText)
		place.BackgroundColor3 = (valid and not busy) and UIKit.Green or UIKit.Grey
	end

	local api = {}

	-- groups = { { Item, Entry, Count, Placed } } (already sorted). onPick(group) is called on tap.
	function api.ShowTray(groups, onPick)
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiButton") then
				local tl = c:FindFirstChild("Tier")
				if tl then RarityText.Clear(tl) end
				c:Destroy()
			end
		end
		emptyLabel.Visible = #groups == 0
		local first
		for i, g in ipairs(groups) do
			local it = g.Item
			local color = UIKit.tierColor(it.Rarity)
			local card = UIKit.new("TextButton", {
				Name = "Card_" .. it.Id, Text = "", AutoButtonColor = true, LayoutOrder = i,
				Size = UDim2.new(0, 92, 1, 0), BackgroundColor3 = UIKit.Dark:Lerp(color, 0.28), Selectable = true,
			}, list)
			UIKit.corner(card, 10)
			local rst = UIKit.new("UIStroke", { Thickness = 2, Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
			UIKit.rarityFrame(card, it.Rarity, { Stroke = rst })
			UIKit.gradient(card, Color3.fromRGB(175, 170, 200))
			UIKit.pressFx(card)
			local mutTip = UIKit.mutationInfo(g.Entry.Mutation)
			-- a turret's quirks (user request 2026-12-19, "turrets should say their quriks"; the card is too small for
			-- the tag the hotbar and bag cards show)
			local quirkTip = ""
			if it.Category == "Turret" then
				local _, st = TurretPower.Dps(it, g.Entry.Mutation, g.Entry.Trait)
				local tag = TurretPower.Tag(it, st)
				local q = TurretPower.Quirks(it, st)[1]
				if q then quirkTip = "\n" .. tag .. ": " .. q.Detail end
			end
			UIKit.tooltip(card, it.Name .. " (" .. tostring(it.Rarity) .. ")" .. (mutTip and ("\n" .. mutTip) or "")
				.. quirkTip .. (g.Count > 1 and ("\nx" .. g.Count .. " in your bag") or "")
				.. "\nTap to place")
			itemIcon(card, it, g.Entry.Mutation)
			UIKit.label(card, {
				Name = "ItemName", Text = it.Name, TextColor3 = color, AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 4, 1, -3), Size = UDim2.new(1, -8, 0, 26), Max = 13, TextWrapped = true,
			})
			-- the item's rarity is always shown (user request 2026-12-14)
			local tierInfo = UIKit.rarity(it.Rarity)
			local tierL = UIKit.label(card, {
				Name = "Tier", Text = string.upper((tierInfo and tierInfo.Name) or tostring(it.Rarity)),
				TextColor3 = color, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -30), Size = UDim2.new(1, -8, 0, 13), Max = 12,
			})
			RarityText.Apply(tierL, it.Rarity)
			if g.Count > 1 then
				local badge = UIKit.label(card, {
					Name = "Count", Text = "x" .. g.Count, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3),
					Size = UDim2.new(0, 30, 0, 18), Max = 14, BackgroundTransparency = 0.1, BackgroundColor3 = UIKit.Dark,
					TextColor3 = UIKit.Yellow,
				})
				UIKit.corner(badge, 6)
			end
			local mutText, mutColor = UIKit.mutationInfo(g.Entry.Mutation)
			if mutText then
				UIKit.label(card, {
					Name = "Mutation", Text = mutText, Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(1, -36, 0, 14),
					Max = 11, TextColor3 = mutColor, TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
			card.Activated:Connect(function()
				onPick(g)
			end)
			first = first or card
		end
		list.CanvasPosition = Vector2.zero
		if not tray.Visible then
			popIn(tray)
		end
		takeRoll()
		tray.Visible = true
		if UIS.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = first or trayClose
		end
	end

	function api.HideTray(keepRollHidden: boolean?)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(tray) then
			GuiService.SelectedObject = nil
		end
		tray.Visible = false
		if not keepRollHidden and not bar.Visible then
			giveRoll()
		end
	end

	function api.TrayVisible(): boolean
		return tray.Visible
	end

	-- piece: the name of a turret's second piece (the blue one of the Two Doors) instead of the item's
	function api.Show(item, mutation, piece: string?)
		local mutText = UIKit.mutationInfo(mutation)
		local tierInfo = UIKit.rarity(item.Rarity)
		nameLabel.Text = (mutText and (mutText .. " ") or "") .. (piece or tostring(item.Name)) .. "  ·  "
			.. string.upper((tierInfo and tierInfo.Name) or tostring(item.Rarity))
		nameLabel.TextColor3 = UIKit.tierColor(item.Rarity)
		RarityText.Apply(nameLabel, item.Rarity)
		valid, busy, flashUntil = false, false, 0
		status.Text = ""
		refreshHint()
		refreshPlace()
		api.HideTray(true)
		takeRoll()
		if not bar.Visible then
			popIn(bar)
		end
		bar.Visible = true
	end

	function api.Hide()
		bar.Visible = false
		if not tray.Visible then
			giveRoll()
		end
	end

	-- Shows "(xN)" on the PLACE button when more of the same item are in the bag.
	function api.SetCount(n: number)
		countText = (n and n > 1) and (" (x" .. n .. ")") or ""
		refreshPlace()
	end

	function api.SetGrid(on: boolean, gridSize: number)
		gridText.Text = on and ("GRID " .. tostring(gridSize)) or "FREE"
		grid.BackgroundColor3 = on and UIKit.Blue or UIKit.Grey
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
