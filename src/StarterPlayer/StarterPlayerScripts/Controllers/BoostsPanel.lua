-- BoostsPanel (feel pass 2026-12-14): the Boosts menu, opened by the Boosts tile in the left rail. One row per
-- potion in GameConfig.Potions (Luck, Super Luck, Coin, Speed, Mutation): a big glossy potion icon, its name and
-- effect, how many you own and a USE button; a running boost shows a timer bar in its colour instead of the
-- duration. Potions come from daily rewards, quests, the Lucky Spin and the shop. Boost timers only run during
-- a solo run (GameConfig.BoostTimersOnlyInSoloRuns, player attribute BoostsTicking), so drinking one in the
-- lobby wastes nothing. Server: MetaRequest("UsePotion", id). Attributes: Potion_<id>, Boost_<id>.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local BoostsPanel = {}

local function mmss(s)
	s = math.max(0, math.ceil(s))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

local function stroked(label, t, color)
	local st = label:FindFirstChild("TextStroke")
	if st then
		st.Color = color or Color3.new(0, 0, 0)
		st.Thickness = t or 2
		st.Transparency = 0
	end
	return label
end

function BoostsPanel.Build(gui, opts)
	local player = Players.LocalPlayer
	local meta = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MetaRequest")
	local frame, header, body = PanelKit.make(gui, "BOOSTS", "Boosts", opts) -- opts.Page: the Boosts tab of the Spin window
	local baseHeader = "Drink a boost before a run. Timers only run while you play solo."
	header.Text = baseHeader
	PanelKit.list(body)

	local ids = {}
	for id in pairs(GameConfig.Potions) do table.insert(ids, id) end
	table.sort(ids, function(a, b) return (GameConfig.Potions[a].Order or 99) < (GameConfig.Potions[b].Order or 99) end)

	local rows = {}
	local busy = false
	for i, id in ipairs(ids) do
		local def = GameConfig.Potions[id]
		local accent = def.Color or UIKit.Green
		local row = PanelKit.row(body, 74, i)
		row.Name = "Row_" .. id
		local rowStroke = row:FindFirstChildOfClass("UIStroke")
		UIKit.glossIcon(row, def.Icon or "Potion", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(62, 62), ZIndex = 3,
		})
		stroked(UIKit.label(row, {
			Name = "Name", Text = def.Name, Position = UDim2.fromOffset(80, 10), Size = UDim2.new(1, -230, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left, Max = 22, ZIndex = 3,
		}), 2)
		local effect = stroked(UIKit.label(row, {
			Name = "Effect", Text = (def.Short or "") .. "  \u{2022}  " .. mmss(def.Seconds or 0), Position = UDim2.fromOffset(80, 38),
			Size = UDim2.new(1, -230, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, Max = 16, ZIndex = 3, TextColor3 = accent,
		}), 1.6)
		-- timer bar (shown while the boost runs)
		local barBg = UIKit.new("Frame", {
			Name = "TimerBar", BackgroundColor3 = Color3.fromRGB(20, 20, 24), BorderSizePixel = 0, Position = UDim2.fromOffset(80, 60),
			Size = UDim2.new(1, -230, 0, 8), Visible = false, ZIndex = 3,
		}, row)
		UIKit.corner(barBg, 4)
		local fill = UIKit.new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, barBg)
		UIKit.corner(fill, 4)
		local count = stroked(UIKit.label(row, {
			Name = "Count", Text = "x0", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -136, 0.5, 0),
			Size = UDim2.fromOffset(60, 30), Max = 24, ZIndex = 3, TextXAlignment = Enum.TextXAlignment.Right,
		}), 2)
		local use = UIKit.button(row, {
			Name = "Use", Text = "USE", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(112, 48), BackgroundColor3 = UIKit.T.Color.Green, Max = 22,
			Tooltip = "Drink a " .. def.Name .. ": " .. (def.Short or "") .. " for " .. mmss(def.Seconds or 0),
		})
		use.Activated:Connect(function()
			if busy then return end
			if (tonumber(player:GetAttribute("Potion_" .. id)) or 0) <= 0 then
				PanelKit.flash(header, "You have no " .. def.Name .. "s yet: get them from Daily Rewards and the Lucky Spin", false, function()
					header.Text = baseHeader
				end)
				return
			end
			busy = true
			task.spawn(function()
				local s, ok, msg = pcall(function() return meta:InvokeServer("UsePotion", id) end)
				busy = false
				PanelKit.flash(header, s and msg or "Could not use it", s and ok, function() header.Text = baseHeader end)
				if s and ok then
					UIKit.punch(row, 1.04, 0.25)
					local okA, Audio = pcall(require, script.Parent.AudioController)
					if okA and Audio.Play then Audio.Play("PowerUp") end
				end
			end)
		end)
		rows[id] = { Row = row, Stroke = rowStroke, Def = def, Effect = effect, Bar = barBg, Fill = fill, Count = count, Use = use, Accent = accent }
	end

	local function refresh()
		local ticking = player:GetAttribute("BoostsTicking") == true
		for id, r in pairs(rows) do
			local n = tonumber(player:GetAttribute("Potion_" .. id)) or 0
			local left = tonumber(player:GetAttribute("Boost_" .. id)) or 0
			r.Count.Text = "x" .. n
			r.Count.TextColor3 = n > 0 and Color3.new(1, 1, 1) or Color3.fromRGB(130, 134, 145)
			r.Use.BackgroundColor3 = n > 0 and UIKit.T.Color.Green or UIKit.T.Color.Neutral
			r.Use.TextColor3 = n > 0 and Color3.new(1, 1, 1) or Color3.fromRGB(150, 154, 165)
			local active = left > 0
			r.Bar.Visible = active
			r.Fill.Size = UDim2.fromScale(math.clamp(left / math.max(1, r.Def.Seconds or 1), 0, 1), 1)
			if r.Stroke then
				r.Stroke.Color = active and r.Accent or UIKit.T.Color.Line
				r.Stroke.Thickness = active and 2 or 1
			end
			if active then
				r.Effect.Text = (r.Def.Short or "") .. "  \u{2022}  " .. mmss(left) .. (ticking and " left" or " (paused)")
			else
				r.Effect.Text = (r.Def.Short or "") .. "  \u{2022}  " .. mmss(r.Def.Seconds or 0)
			end
		end
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not frame.Visible then return end
		acc += dt
		if acc >= 0.5 then
			acc = 0
			refresh()
		end
	end)
	refresh()
	return { Frame = frame, Refresh = refresh }
end

return BoostsPanel
