-- RunShopPanel (D12 Coins vs Cash, user request 2026-12-14): the RUN SHOP, where Coins are spent.
-- Opened by the gold Run Shop tile in the left rail (shown only during a run), by tapping the Coin chip on the
-- roll bar, and in co-op by the BASE SHOP button at the terminal. One section per Data.RunUpgrades group
-- (Turrets, Defense, Build, Fortune); each row: glossy icon, name, level bar, "now -> next" effect and a BUY
-- button with its Coin price. Everything here lasts for this run only; Cash is never spent here.
-- Server: RunUpgradeRequest(id) -> ok, msg. Levels: RunState RunUpgrade_<Id>. Co-op: shared pile, terminal only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local RunUpgrades = require(ReplicatedStorage.Shared.Data.RunUpgrades)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local RunShopPanel = {}

local GREEN_TEXT = Color3.fromRGB(120, 235, 110)
local DIM = Color3.fromRGB(150, 154, 165)

local function stroked(label, t, color)
	local st = label:FindFirstChild("TextStroke")
	if st then
		st.Color = color or Color3.new(0, 0, 0)
		st.Thickness = t or 2
		st.Transparency = 0
	end
	return label
end

function RunShopPanel.Build(gui)
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunUpgradeRequest")
	local T = UIKit.T

	local frame, header, body = PanelKit.make(gui, "RUN SHOP", "Coin")
	local function isCoop() return runState:GetAttribute("IsCoop") == true end
	local function baseText()
		return isCoop() and "Shared Coins for this run only. Buy at the BASE SHOP. Cash is kept for Dice and Upgrades."
			or "Spend Coins on power for this run. They're gone when it ends; Cash is kept for Dice and Upgrades."
	end
	header.Text = baseText()
	PanelKit.list(body)

	local function coins()
		if isCoop() then return tonumber(runState:GetAttribute("SharedCoins")) or 0 end
		return tonumber(player:GetAttribute("Coins")) or 0
	end

	-- Coins balance pill in the header bar, left of the X
	local pill = UIKit.new("Frame", {
		Name = "Balance", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -64, 0, 28), Size = UDim2.new(0.24, 0, 0, 36),
		BackgroundColor3 = Color3.fromRGB(20, 18, 14), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 8,
	}, frame)
	-- narrow phone windows: the pill shrinks so the title keeps its room
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(92, 36), MaxSize = Vector2.new(150, 36) }, pill)
	UIKit.corner(pill, 18)
	UIKit.new("UIStroke", { Thickness = 2.5, Color = T.Color.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	UIKit.icon(pill, "Coin", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0.5, 0), Size = UDim2.fromOffset(42, 42), ZIndex = 9,
	})
	local balance = stroked(UIKit.label(pill, {
		Name = "Value", Text = "0", Position = UDim2.fromOffset(38, 2), Size = UDim2.new(1, -48, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 210, 60), Max = 24, ZIndex = 9,
	}), 2)

	local rows = {}
	local busy = false
	local order = 0
	local function buy(r)
		if busy then return end
		busy = true
		task.spawn(function()
			local s, ok, msg = pcall(function() return request:InvokeServer(r.U.Id) end)
			busy = false
			if not s then ok, msg = false, "Could not buy it" end
			PanelKit.flash(header, msg or "", ok, function() header.Text = baseText() end)
			if ok then
				UIKit.punch(r.Row, 1.04, 0.25)
				local okA, Audio = pcall(require, script.Parent.AudioController)
				if okA and Audio.Play then Audio.Play("PowerUp") end
			end
		end)
	end

	for _, g in ipairs(RunUpgrades.Groups) do
		order += 1
		local sec = UIKit.new("Frame", {
			Name = "Section_" .. g.Id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order, ZIndex = 2,
		}, body)
		local bar = UIKit.new("Frame", {
			BackgroundColor3 = g.Color, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 7), Size = UDim2.fromOffset(6, 14), ZIndex = 3,
		}, sec)
		UIKit.corner(bar, 3)
		stroked(UIKit.label(sec, {
			Text = string.upper(g.Name), Position = UDim2.fromOffset(16, 2), Size = UDim2.new(1, -16, 1, -2),
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = g.Color, Max = 17, ZIndex = 3,
		}), 1.8)
		for _, u in ipairs(RunUpgrades.List) do
			if u.Group == g.Id then
				order += 1
				local row = PanelKit.row(body, 72, order)
				row.Name = "Row_" .. u.Id
				local rowStroke = row:FindFirstChildOfClass("UIStroke")
				UIKit.glossIcon(row, u.Icon or "Star", {
					AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(58, 58), ZIndex = 3,
				})
				stroked(UIKit.label(row, {
					Name = "Name", Text = u.Name, Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -222, 0, 24),
					TextXAlignment = Enum.TextXAlignment.Left, Max = 21, ZIndex = 3,
				}), 2)
				local lv = stroked(UIKit.label(row, {
					Name = "Level", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -146, 0, 9),
					Size = UDim2.fromOffset(70, 18), TextXAlignment = Enum.TextXAlignment.Right, Max = 14, ZIndex = 3, TextColor3 = DIM,
				}), 1.5)
				local effect = stroked(UIKit.label(row, {
					Name = "Effect", Text = "", RichText = true, Position = UDim2.fromOffset(76, 31), Size = UDim2.new(1, -222, 0, 20),
					TextXAlignment = Enum.TextXAlignment.Left, Max = 15, ZIndex = 3,
				}), 1.6)
				-- level bar (levelled upgrades only)
				local barBg = UIKit.new("Frame", {
					Name = "LevelBar", BackgroundColor3 = Color3.fromRGB(16, 16, 20), BorderSizePixel = 0,
					Position = UDim2.fromOffset(76, 56), Size = UDim2.new(1, -222, 0, 7), ZIndex = 3, Visible = not u.Instant,
				}, row)
				UIKit.corner(barBg, 4)
				local fill = UIKit.new("Frame", { BackgroundColor3 = g.Color, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 4 }, barBg)
				UIKit.corner(fill, 4)
				local btn = UIKit.button(row, {
					Name = "Buy", Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(128, 50), BackgroundColor3 = T.Color.Green, Max = 22, Icon = "Coin",
					Tooltip = u.Name .. ": " .. (u.Instant and u.Description or RunUpgrades.EffectText(u.Id, 1) .. " per level") .. ". This run only.",
				})
				btn.Activated:Connect(function() buy(rows[u.Id]) end)
				rows[u.Id] = { U = u, Row = row, Stroke = rowStroke, Level = lv, Effect = effect, Fill = fill, Buy = btn, Color = g.Color }
			end
		end
	end

	local lastCost = {}
	local function refresh()
		local c = coins()
		UIKit.numberTo(balance, c, NumberFormat.Short)
		if header.TextColor3 == T.Color.TextDim then header.Text = baseText() end
		local wave = tonumber(runState:GetAttribute("Wave")) or 1
		for id, r in pairs(rows) do
			local u = r.U
			local level = u.Instant and 0 or (tonumber(runState:GetAttribute("RunUpgrade_" .. id)) or 0)
			local maxed = not u.Instant and level >= u.MaxLevel
			local cost = RunUpgrades.CostFor(id, level + 1, wave)
			if u.Instant then
				r.Level.Text = ""
				r.Effect.Text = u.Description
				r.Effect.TextColor3 = Color3.new(1, 1, 1)
			else
				r.Level.Text = ("Lv %d/%d"):format(level, u.MaxLevel)
				r.Fill.Size = UDim2.fromScale(math.clamp(level / u.MaxLevel, 0, 1), 1)
				r.Effect.TextColor3 = Color3.new(1, 1, 1)
				if maxed then
					r.Effect.Text = RunUpgrades.EffectText(id, level) .. "  (max)"
				elseif level == 0 then
					r.Effect.Text = ('<font color="#78EB6E">%s</font>'):format(RunUpgrades.EffectText(id, 1))
				else
					local nxt = RunUpgrades.EffectText(id, level + 1):match("^(%S+)") or ""
					r.Effect.Text = ('%s   <font color="#78EB6E">next %s</font>'):format(RunUpgrades.EffectText(id, level), nxt)
				end
			end
			if maxed then
				UIKit.cancelNumber(r.Buy)
				PanelKit.setButton(r.Buy, "MAX", T.Color.Neutral, false)
				r.Buy.TextColor3 = DIM
			else
				local can = c >= cost
				PanelKit.setButton(r.Buy, r.Buy.Text, can and T.Color.Green or T.Color.Neutral, "Coin")
				r.Buy.TextColor3 = can and Color3.new(1, 1, 1) or DIM
				if lastCost[id] ~= cost then
					lastCost[id] = cost
					UIKit.numberTo(r.Buy, cost, NumberFormat.Short)
				end
			end
			if r.Stroke then
				r.Stroke.Color = (level > 0) and r.Color or T.Color.Line
			end
		end
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not frame.Visible then return end
		acc += dt
		if acc >= 0.25 then
			acc = 0
			refresh()
		end
	end)
	refresh()
	return { Frame = frame, Refresh = refresh }
end

-- True when at least one Run Shop upgrade is affordable (rail tile badge).
function RunShopPanel.Affordable()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:FindFirstChild("RunState")
	if not runState then return false end
	local coop = runState:GetAttribute("IsCoop") == true
	local c = coop and (tonumber(runState:GetAttribute("SharedCoins")) or 0) or (tonumber(player:GetAttribute("Coins")) or 0)
	local wave = tonumber(runState:GetAttribute("Wave")) or 1
	for _, u in ipairs(RunUpgrades.List) do
		if not u.Instant then
			local level = tonumber(runState:GetAttribute("RunUpgrade_" .. u.Id)) or 0
			if level < u.MaxLevel and c >= RunUpgrades.CostFor(u.Id, level + 1, wave) then return true end
		end
	end
	return false
end

return RunShopPanel
