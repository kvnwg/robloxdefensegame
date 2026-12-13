-- Phase 7: augment picker (full-screen dim, 3 cards, countdown bar) and a compact
-- "Augments" pill listing the augments the player already has. Server decides everything;
-- this only shows AugmentOffer and fires AugmentPick.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Augments = require(ReplicatedStorage.Shared.Data.Augments)
local UIKit = require(script.Parent.UIKit)

local AugmentController = {}

-- "LuckBoost,Overclockx2" -> { {Id=, Count=}, ... }
local function parse(str)
	local list = {}
	for token in string.gmatch(tostring(str or ""), "[^,]+") do
		if Augments.ById[token] then
			table.insert(list, { Id = token, Count = 1 })
		else
			local id, n = string.match(token, "^(.-)x(%d+)$")
			if id then
				table.insert(list, { Id = id, Count = tonumber(n) or 1 })
			else
				table.insert(list, { Id = token, Count = 1 })
			end
		end
	end
	return list
end

function AugmentController:Start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local offerRemote = remotes:WaitForChild("AugmentOffer")
	local pickRemote = remotes:WaitForChild("AugmentPick")
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = UIKit.gui("AugmentUI")

	local function owned()
		local counts = {}
		for _, e in ipairs(parse(player:GetAttribute("Augments"))) do
			counts[e.Id] = (counts[e.Id] or 0) + e.Count
		end
		return counts
	end

	---------------------------------------------------------------- picker overlay
	local overlay = UIKit.new("Frame", {
		Name = "Overlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35, Visible = false, Active = true,
	}, gui)
	local box = UIKit.new("Frame", {
		Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
	}, overlay)
	UIKit.label(box, {
		Name = "Title", Text = "CHOOSE AN AUGMENT", TextColor3 = UIKit.Yellow,
		Size = UDim2.new(1, 0, 0, 32), Max = 30,
	})
	local barBg, barFill, barText = UIKit.bar(box, {
		Name = "BarBg", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 16),
	}, UIKit.Green)
	barText.Name = "Text"
	local cards = UIKit.new("Frame", { Name = "Cards", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 58) }, box)
	local cardLayout = UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	}, cards)
	local waitLabel = UIKit.label(box, {
		Name = "Waiting", Text = "Waiting for other players...", TextColor3 = UIKit.Yellow,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 24),
		Visible = false, Max = 20,
	})

	local narrow = false
	local function layout()
		local vp = gui.AbsoluteSize
		narrow = vp.X < 720
		local w = narrow and math.min(vp.X - 24, 480) or math.min(vp.X - 48, 900)
		local h = narrow and math.min(vp.Y - 16, 520) or math.min(vp.Y * 0.7, 340)
		box.Size = UDim2.fromOffset(w, h)
		cards.Size = UDim2.new(1, 0, 1, -58 - 28)
		cardLayout.FillDirection = narrow and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
		for _, c in ipairs(cards:GetChildren()) do
			if c:IsA("GuiButton") then
				c.Size = narrow and UDim2.new(1, 0, 1 / 3, -6) or UDim2.new(1 / 3, -6, 1, 0)
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local picked, deadline, total = nil, 0, 1

	local function closeOverlay()
		overlay.Visible = false
		picked = nil
		for _, c in ipairs(cards:GetChildren()) do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
	end

	local function openOverlay(ids, dl)
		closeOverlay()
		picked = nil
		waitLabel.Visible = false
		local now = workspace:GetServerTimeNow()
		deadline = tonumber(dl) or now
		total = math.max(deadline - now, 1)
		local have = owned()
		for i, id in ipairs(ids) do
			local def = Augments.ById[id] or { Name = tostring(id), Description = "" }
			local card = UIKit.new("TextButton", {
				Name = "Card_" .. tostring(id), Text = "", AutoButtonColor = false, LayoutOrder = i,
				BackgroundColor3 = UIKit.Panel,
			}, cards)
			UIKit.corner(card, 14)
			UIKit.stroke(card, 4, UIKit.Yellow)
			UIKit.gradient(card, Color3.fromRGB(150, 145, 175))
			UIKit.pressFx(card)
			UIKit.listIn(card, i * 3)
			UIKit.icon(card, "Augment", {
				AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(0.26, 0, 0.26, 0),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
			})
			local nameL = UIKit.label(card, {
				Text = def.Name, TextColor3 = UIKit.Yellow, Position = UDim2.new(0, 8, 0, 4),
				Size = UDim2.new(1, -16, 0.28, 0), Max = 26,
			})
			local npad = UIKit.new("UIPadding", {}, nameL)
			card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				npad.PaddingLeft = UDim.new(0, card.AbsoluteSize.Y * 0.26)
			end)
			UIKit.label(card, {
				Text = def.Description or "", TextWrapped = true, Position = UDim2.new(0.0, 8, 0.31, 0),
				Size = UDim2.new(1, -16, 0.4, 0), Max = 18, TextColor3 = Color3.fromRGB(230, 224, 245), Body = true,
			})
			local tag = {}
			if def.Stackable then
				table.insert(tag, "STACKABLE")
			end
			if (have[id] or 0) > 0 then
				table.insert(tag, "You have x" .. have[id])
			end
			UIKit.label(card, {
				Text = table.concat(tag, "  |  "), TextColor3 = UIKit.Green, Position = UDim2.new(0, 8, 0.74, 0),
				Size = UDim2.new(1, -16, 0.2, 0), Max = 15,
			})
			card.Activated:Connect(function()
				if picked or not overlay.Visible then
					return
				end
				picked = id
				pickRemote:FireServer(id)
				require(script.Parent.AudioController).Play("AugmentPick")
				waitLabel.Visible = true
				for _, c in ipairs(cards:GetChildren()) do
					if c:IsA("GuiButton") then
						local mine = c == card
						c.BackgroundTransparency = mine and 0 or 0.6
						c.AutoButtonColor = false
						local st = c:FindFirstChildOfClass("UIStroke")
						st.Color = mine and UIKit.White or UIKit.Grey
					end
				end
			end)
		end
		layout()
		overlay.Visible = true
	end

	offerRemote.OnClientEvent:Connect(function(ids, dl)
		if type(ids) == "table" and #ids > 0 then
			openOverlay(ids, dl)
		else
			closeOverlay()
		end
	end)

	---------------------------------------------------------------- HUD pill
	local pill = UIKit.button(gui, {
		Name = "AugmentPill", Position = UDim2.fromOffset(136, 6), Size = UDim2.fromOffset(160, 40),
		BackgroundColor3 = UIKit.Purple, Max = 18, Visible = false, Icon = "Augment",
		Tooltip = "Augments you picked this run (tap to list them)",
	})
	local list = UIKit.panel(gui, {
		Name = "AugmentList", Position = UDim2.fromOffset(136, 50), Size = UDim2.fromOffset(230, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Visible = false,
	})
	UIKit.autoPop(list)
	UIKit.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, list)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
	}, list)

	local function refreshPill()
		local entries = parse(player:GetAttribute("Augments"))
		pill.Visible = #entries > 0
		if #entries == 0 then
			list.Visible = false
		end
		pill.Text = "Augments (" .. #entries .. ")"
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		for i, e in ipairs(entries) do
			local def = Augments.ById[e.Id]
			UIKit.label(list, {
				Text = (def and def.Name or e.Id) .. (e.Count > 1 and (" x" .. e.Count) or ""),
				TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = i, Max = 17,
			})
		end
	end
	pill.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	player:GetAttributeChangedSignal("Augments"):Connect(refreshPill)
	refreshPill()

	---------------------------------------------------------------- countdown
	RunService.Heartbeat:Connect(function()
		if not overlay.Visible then
			return
		end
		local left = deadline - workspace:GetServerTimeNow()
		barFill.Size = UDim2.fromScale(math.clamp(left / total, 0, 1), 1)
		barFill.BackgroundColor3 = left < 5 and UIKit.Red or UIKit.Green
		barText.Text = math.max(0, math.ceil(left)) .. "s"
		-- Safety: server ended the pause but the close event was missed.
		if runState:GetAttribute("AugmentPick") == false and left < -2 then
			closeOverlay()
		end
	end)
end

return AugmentController
