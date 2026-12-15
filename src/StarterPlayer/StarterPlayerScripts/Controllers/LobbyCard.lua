-- LobbyCard: the walk-up info card of the lobby (dice pedestals, world portals, museum stands).
-- One card at a time, right side of the screen, sized for phones.
--   LobbyCard.Show(key, specFn)  specFn() -> { Title, TitleColor, Rarity (tier id: rarity frame), Body (rich text), Preview = fn(frame) -> stopFn?,
--                                   Buttons = { { Text, Color, Icon, Callback } } }
--   LobbyCard.Hide(key)          hides it if `key` is showing
--   LobbyCard.Refresh()          rebuilds the current card from its specFn (profile changed, etc.)
--   LobbyCard.Flash(msg, ok)     temporary message in the body
-- Look (UI theme, F4): a charcoal window with a header bar in the card's TitleColor (the die's tier, the world's
-- accent), a breakout icon (spec.Icon, else Dice / Play by key) and the red square X.
local Players = game:GetService("Players")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local LobbyCard = {}

local HEAD = 46
local gui, holder, panel, content, body, preview, buttonRow, fitScale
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

	-- the holder carries the fit scale, the card inside it the open pop (one UIScale per object)
	holder = UIKit.new("Frame", {
		Name = "CardHolder", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.44, 0),
		Size = UDim2.fromOffset(300, 250), BackgroundTransparency = 1,
	}, gui)
	panel = UIKit.panel(holder, { Name = "Card", Size = UDim2.fromScale(1, 1), Visible = false })
	fitScale = UIKit.new("UIScale", { Name = "FitScale" }, holder)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		fitScale.Scale = math.clamp(math.min(vp.Y / 560, vp.X / 900), 0.62, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	content = UIKit.new("Frame", {
		Name = "Content", Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 1, -HEAD), BackgroundTransparency = 1,
	}, panel)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
	}, content)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, content)
	body = UIKit.label(content, {
		Name = "Body", Size = UDim2.new(1, 0, 0, 74), Max = 18, LayoutOrder = 2, RichText = true, Body = true, NoStroke = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UIKit.T.Color.TextDim,
	})
	preview = UIKit.new("Frame", {
		Name = "Preview", Size = UDim2.new(1, 0, 0, 86), LayoutOrder = 3, BackgroundColor3 = UIKit.T.Color.Well,
		ClipsDescendants = true, Visible = false,
	}, content)
	UIKit.corner(preview, 10)
	UIKit.new("UIStroke", { Thickness = 2, Color = UIKit.T.Color.Ink }, preview)
	buttonRow = UIKit.new("Frame", { Name = "Buttons", Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 4, BackgroundTransparency = 1 }, content)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, buttonRow)
end

local function iconFor(key)
	key = tostring(key or "")
	if key:match("^Die_") then return "Dice" end
	if key:match("^Portal_") then return "Play" end
	return "Index"
end

-- (Re)build the header bar: its colour follows the card (a die's tier, a world's accent).
local headerKey
local function header(spec)
	local color = spec.TitleColor or UIKit.T.Color.Neutral
	local sig = tostring(spec.Title) .. "|" .. tostring(color) .. "|" .. tostring(spec.Icon or currentKey)
	if headerKey == sig and panel:FindFirstChild("ThemeHeader") then return end
	headerKey = sig
	local old = panel:FindFirstChild("ThemeHeader")
	if old then old:Destroy() end
	local bar, title = PanelKit.header(panel, {
		Title = spec.Title or "", Icon = spec.Icon or iconFor(currentKey), Color = color, Height = HEAD, TitleMax = 22,
		OnClose = function()
			if currentKey then dismissed[currentKey] = true end
			LobbyCard.Hide(currentKey)
		end,
	})
	title.TextScaled = true
	bar.Name = "ThemeHeader"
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
	header(spec)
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
	local h = HEAD + 10 + 74 + 10 + (preview.Visible and (86 + 8) or 0) + (#list > 0 and (44 + 8) or 0)
	holder.Size = UDim2.fromOffset(310, h)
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
	headerKey = nil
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
