-- LobbyCard: the walk-up info card of the lobby (dice pedestals, world portals, museum stands).
-- One card at a time, right side of the screen, sized for phones.
--   LobbyCard.Show(key, specFn)  specFn() -> { Title, TitleColor, Rarity (tier id: rarity frame), Body (rich text), Preview = fn(frame) -> stopFn?,
--                                   Buttons = { { Text, Color, Icon, Callback } } }
--   LobbyCard.Hide(key)          hides it if `key` is showing
--   LobbyCard.Refresh()          rebuilds the current card from its specFn (profile changed, etc.)
--   LobbyCard.Flash(msg, ok)     temporary message in the body
local Players = game:GetService("Players")

local UIKit = require(script.Parent.UIKit)

local LobbyCard = {}

local gui, panel, title, body, preview, buttonRow, closeBtn, fitScale
local currentKey, currentFn, stopPreview
local dismissed = {} -- [key] = true after the X: stays hidden until the player walks away
local flashToken = 0

local function ensure()
	if gui then return end
	gui = Instance.new("ScreenGui")
	gui.Name = "LobbyUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	panel = UIKit.panel(gui, {
		Name = "Card", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.44, 0),
		Size = UDim2.fromOffset(300, 250), Visible = false,
	})
	fitScale = UIKit.new("UIScale", { Name = "FitScale" }, panel)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		fitScale.Scale = math.clamp(math.min(vp.Y / 560, vp.X / 900), 0.62, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
	}, panel)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, panel)
	local titleRow = UIKit.new("Frame", { Name = "TitleRow", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, BackgroundTransparency = 1 }, panel)
	title = UIKit.label(titleRow, { Name = "Title", Size = UDim2.new(1, -38, 1, 0), Max = 30, TextXAlignment = Enum.TextXAlignment.Left })
	body = UIKit.label(panel, {
		Name = "Body", Size = UDim2.new(1, 0, 0, 74), Max = 18, LayoutOrder = 2, RichText = true, Body = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UIKit.Muted,
	})
	preview = UIKit.new("Frame", {
		Name = "Preview", Size = UDim2.new(1, 0, 0, 86), LayoutOrder = 3, BackgroundColor3 = UIKit.Dark,
		ClipsDescendants = true, Visible = false,
	}, panel)
	UIKit.corner(preview, 10)
	UIKit.stroke(preview, 2)
	buttonRow = UIKit.new("Frame", { Name = "Buttons", Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 4, BackgroundTransparency = 1 }, panel)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, buttonRow)
	closeBtn = UIKit.button(titleRow, {
		Name = "Close", Text = "X", BackgroundColor3 = UIKit.Red, Size = UDim2.fromOffset(32, 32), AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 2, 0.5, 0), Max = 18,
	})
	closeBtn.Activated:Connect(function()
		if currentKey then dismissed[currentKey] = true end
		LobbyCard.Hide(currentKey)
	end)
end

local function clearPreview()
	if stopPreview then
		pcall(stopPreview)
		stopPreview = nil
	end
	for _, c in ipairs(preview:GetChildren()) do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") then c:Destroy() end
	end
end

local function render(rebuildPreview)
	local ok, spec = pcall(currentFn)
	if not ok or type(spec) ~= "table" then
		if not ok then warn("[LobbyCard] " .. tostring(spec)) end
		return
	end
	title.Text = spec.Title or ""
	title.TextColor3 = spec.TitleColor or UIKit.White
	UIKit.rarityFrame(panel, spec.Rarity) -- nil = default outline
	body.Text = spec.Body or ""
	for _, c in ipairs(buttonRow:GetChildren()) do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	local list = spec.Buttons or {}
	for i, b in ipairs(list) do
		local btn = UIKit.button(buttonRow, {
			Text = b.Text or "", BackgroundColor3 = b.Color or UIKit.Green, LayoutOrder = i, Max = 22, Icon = b.Icon,
			Size = UDim2.new(1 / #list, -(8 * (#list - 1)) / #list, 1, 0), AutoButtonColor = b.Callback ~= nil,
		})
		if b.Callback then
			btn.Activated:Connect(function() b.Callback(btn) end)
		end
	end
	buttonRow.Visible = #list > 0
	if rebuildPreview then
		clearPreview()
		preview.Visible = spec.Preview ~= nil
		if spec.Preview then
			local okP, stop = pcall(spec.Preview, preview)
			if okP and type(stop) == "function" then stopPreview = stop end
		end
	end
	local h = 8 + 34 + 6 + 74 + 10 + (preview.Visible and (86 + 6) or 0) + (#list > 0 and (44 + 6) or 0)
	panel.Size = UDim2.fromOffset(300, h)
end

function LobbyCard.Show(key, specFn)
	ensure()
	if dismissed[key] then return end
	if currentKey == key then return end
	currentKey, currentFn = key, specFn
	flashToken += 1
	render(true)
	if not panel.Visible then
		panel.Visible = true
		UIKit.popIn(panel)
	end
end

function LobbyCard.Current()
	return currentKey
end

-- Called when the player is no longer near `key` (also clears the X dismissal).
function LobbyCard.Leave(key)
	dismissed[key] = nil
	LobbyCard.Hide(key)
end

function LobbyCard.Hide(key)
	if not panel or (key ~= nil and key ~= currentKey) then return end
	currentKey, currentFn = nil, nil
	clearPreview()
	panel.Visible = false
end

function LobbyCard.Refresh()
	if currentKey and currentFn then render(false) end
end

function LobbyCard.Flash(msg, ok)
	if not body then return end
	flashToken += 1
	local t = flashToken
	body.Text = ('<font color="#%s">%s</font>'):format((ok and UIKit.Green or UIKit.Red):ToHex(), tostring(msg))
	if not ok then
		local okA, Audio = pcall(require, script.Parent.AudioController)
		if okA and Audio.Play then Audio.Play("Error") end
	end
	task.delay(2, function()
		if flashToken == t then LobbyCard.Refresh() end
	end)
end

return LobbyCard
