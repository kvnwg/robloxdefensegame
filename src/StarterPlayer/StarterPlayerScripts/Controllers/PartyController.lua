-- PartyController: party panel shown while the local player stands on a lobby party pad.
-- Reads pad attributes (Leader, Members, MaxSize, World, AllowedMaxWorld, StartAt) and sends
-- Remotes.PartyRequest (SetSize / SetWorld / Start / Cancel). The server validates everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(script.Parent.UIKit)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)

local PartyController = {}

function PartyController:Start()
	local player = Players.LocalPlayer
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PartyRequest")
	local gui = UIKit.gui("PartyUI")

	local panel = UIKit.panel(gui, {
		Name = "PartyPanel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.92, 0, 0, 300),
		Visible = false,
	})
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(440, 300) }, panel)
	-- phones: shrink the whole panel so it fits above the bottom edge
	local fitScale = UIKit.new("UIScale", { Name = "FitScale" }, panel)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		fitScale.Scale = math.clamp((vp.Y - 70) / 320, 0.7, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
	}, panel)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

	local function rowFrame(h, order)
		return UIKit.new("Frame", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = order,
		}, panel)
	end

	local titleRow = rowFrame(30, 1)
	UIKit.icon(titleRow, "Crown", { Size = UDim2.fromOffset(30, 30) })
	local title = UIKit.label(titleRow, {
		Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -36, 1, 0), TextColor3 = UIKit.T.Color.Text, Max = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local members = UIKit.label(rowFrame(70, 2), {
		Size = UDim2.fromScale(1, 1), Max = 18, RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	})

	-- leader controls: size row, world row
	local sizeRow = rowFrame(36, 3)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, sizeRow)
	UIKit.label(sizeRow, { Size = UDim2.new(0.28, 0, 1, 0), Text = "Max size", Max = 18, LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Left })
	local sizeButtons = {}
	for n = 1, 4 do
		local b = UIKit.button(sizeRow, {
			Size = UDim2.new(0.16, 0, 1, 0), Text = tostring(n), LayoutOrder = n, Max = 22,
			Tooltip = "Party size: up to " .. n .. " player" .. (n > 1 and "s" or ""),
		})
		b.Activated:Connect(function() request:FireServer("SetSize", n) end)
		sizeButtons[n] = b
	end

	local worldRow = rowFrame(36, 4)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
	}, worldRow)
	local worldButtons = {}
	for i, w in ipairs(Worlds.List) do
		local b = UIKit.button(worldRow, {
			Size = UDim2.new(1 / #Worlds.List, -3, 1, 0), Text = tostring(w.Order), LayoutOrder = i, Max = 20,
			Tooltip = "World " .. w.Order .. ": " .. tostring(w.Name),
		})
		b.Activated:Connect(function() request:FireServer("SetWorld", w.Id) end)
		worldButtons[i] = b
	end

	local worldRowLbl = rowFrame(26, 5)
	local worldLabel = UIKit.label(worldRowLbl, { Size = UDim2.fromScale(1, 1), Max = 18, TextColor3 = UIKit.T.Color.Text })
	-- solo parties can continue from their last checkpoint (pad attribute Continue)
	local continueBtn = UIKit.button(worldRowLbl, {
		Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.fromScale(0.6, 0), Text = "Fresh start", Max = 16,
		Tooltip = "Solo only: start fresh or continue from your last checkpoint",
	})
	continueBtn.Activated:Connect(function()
		local p = player:GetAttribute("PartyPad") and workspace.Lobby.Pads:FindFirstChild(player:GetAttribute("PartyPad"))
		if p then request:FireServer("SetContinue", not p:GetAttribute("Continue")) end
	end)

	local actionRow = rowFrame(48, 6)
	local startBtn = UIKit.button(actionRow, { Size = UDim2.fromScale(1, 1), Text = "START", Max = 28, Icon = "Play" })
	local waitLabel = UIKit.label(actionRow, { Size = UDim2.fromScale(1, 1), Text = "Waiting for the leader...", Max = 18, TextColor3 = UIKit.T.Color.TextDim })

	local function pad()
		local name = player:GetAttribute("PartyPad")
		local lobby = workspace:FindFirstChild("Lobby")
		local pads = lobby and lobby:FindFirstChild("Pads")
		return name and pads and pads:FindFirstChild(name) or nil, name
	end

	local function refresh()
		local p, name = pad()
		panel.Visible = p ~= nil
		if not p then return end

		local ids = {}
		for s in string.gmatch(tostring(p:GetAttribute("Members") or ""), "%d+") do
			table.insert(ids, tonumber(s))
		end
		local leader = tonumber(p:GetAttribute("Leader")) or 0
		local maxSize = tonumber(p:GetAttribute("MaxSize")) or 1
		local allowed = tonumber(p:GetAttribute("AllowedMaxWorld")) or 1
		local worldId = p:GetAttribute("World")
		local startAt = tonumber(p:GetAttribute("StartAt")) or 0
		local isLeader = leader == player.UserId
		local starting = startAt > 0

		title.Text = string.upper(tostring(name)) .. "   " .. #ids .. "/" .. maxSize
		local lines = {}
		for _, uid in ipairs(ids) do
			local pl = Players:GetPlayerByUserId(uid)
			local nm = pl and pl.DisplayName or "Player"
			table.insert(lines, (uid == leader and '<font color="#FFCC40">★</font> ' or "• ") .. nm)
		end
		members.Text = table.concat(lines, "\n")

		local currentWorld
		for i, w in ipairs(Worlds.List) do
			local ok = w.Enabled == true and w.Order <= allowed
			if w.Id == worldId then currentWorld = w end
			-- design reset: gold = picked, Raised = can pick, Well + lock icon = locked
			local wb = worldButtons[i]
			local picked = w.Id == worldId
			wb.BackgroundColor3 = picked and UIKit.T.Color.Gold or (ok and UIKit.T.Color.Raised or UIKit.T.Color.Well)
			wb.TextColor3 = picked and UIKit.T.Color.Ink or UIKit.T.Color.Text
			wb.Text = ok and tostring(w.Order) or ""
			local lock = wb:FindFirstChild("LockIcon")
			if not ok and not lock then
				lock = UIKit.icon(wb, "Lock", {
					Name = "LockIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = wb.ZIndex + 1,
				})
				lock.ImageTransparency = 0.55
			end
			if lock then lock.Visible = not ok end
		end
		for n, b in ipairs(sizeButtons) do
			b.BackgroundColor3 = (n == maxSize) and UIKit.T.Color.Gold or UIKit.T.Color.Raised
			b.TextColor3 = (n == maxSize) and UIKit.T.Color.Ink or UIKit.T.Color.Text
		end
		worldLabel.Text = currentWorld and ("World " .. currentWorld.Order .. ": " .. currentWorld.Name) or "Pick a world"

		sizeRow.Visible = isLeader and not starting
		worldRow.Visible = isLeader and not starting
		startBtn.Visible = isLeader
		local canContinue = isLeader and maxSize == 1 and not starting
		continueBtn.Visible = canContinue
		worldLabel.Size = canContinue and UDim2.new(0.58, 0, 1, 0) or UDim2.fromScale(1, 1)
		local cont = p:GetAttribute("Continue") == true
		continueBtn.Text = cont and "Continue checkpoint" or "Fresh start"
		continueBtn.BackgroundColor3 = UIKit.T.Color.Raised
		continueBtn.TextColor3 = cont and UIKit.T.Color.Gold or UIKit.T.Color.TextDim
		waitLabel.Visible = not isLeader
		if starting then
			local left = math.max(0, math.ceil(startAt - workspace:GetServerTimeNow()))
			startBtn.Text = "CANCEL (" .. left .. ")"
			startBtn.BackgroundColor3 = UIKit.T.Color.Red
			startBtn.TextColor3 = UIKit.T.Color.Text
			waitLabel.Text = "Starting in " .. left .. "..."
		else
			startBtn.Text = "START"
			startBtn.BackgroundColor3 = UIKit.T.Color.Gold
			startBtn.TextColor3 = UIKit.T.Color.Ink
			waitLabel.Text = "Waiting for the leader..."
		end
	end

	local debounce = false
	startBtn.Activated:Connect(function()
		if debounce then return end
		debounce = true
		local p = pad()
		local starting = p and (tonumber(p:GetAttribute("StartAt")) or 0) > 0
		request:FireServer(starting and "Cancel" or "Start")
		task.delay(0.5, function() debounce = false end)
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.15 then
			acc = 0
			refresh()
		end
	end)
	player:GetAttributeChangedSignal("PartyPad"):Connect(refresh)
	refresh()
end

return PartyController
