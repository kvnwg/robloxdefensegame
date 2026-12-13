-- LeaderboardController: draws the lobby leaderboard screens (workspace.Lobby.Leaderboards.<Board>.Screen)
-- from ReplicatedStorage.Leaderboards attributes written by LeaderboardService (JSON top lists).
-- Your own row is highlighted. Rarest pull rows show the odds in the item's tier colour.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Lobby = require(ReplicatedStorage.Shared.Data.Lobby)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local UIKit = require(script.Parent.UIKit)

local LeaderboardController = {}
local CFG = Lobby.Leaderboards
local MEDALS = { Color3.fromRGB(255, 210, 70), Color3.fromRGB(210, 220, 235), Color3.fromRGB(225, 150, 90) }

local function buildScreen(screen, board)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(620, 330)
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.MaxDistance = 260
	local bg = UIKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.PanelBottom, BorderSizePixel = 0 }, gui)
	UIKit.gradient(bg, Color3.fromRGB(150, 145, 175))
	local header = UIKit.new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = board.Color, BorderSizePixel = 0, BackgroundTransparency = 0.55 }, bg)
	UIKit.icon(header, board.Icon, { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(14, 6) })
	UIKit.label(header, {
		Text = board.Title, Size = UDim2.new(1, -140, 1, -8), Position = UDim2.fromOffset(64, 4), Max = 40,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UIKit.White,
	})
	local footer = UIKit.label(header, {
		Text = "", Size = UDim2.new(0, 130, 1, -16), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Max = 16,
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UIKit.Muted, Body = true,
	})
	local list = UIKit.new("Frame", { Size = UDim2.new(1, -20, 1, -62), Position = UDim2.fromOffset(10, 58), BackgroundTransparency = 1 }, bg)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local rows = {}
	for i = 1, CFG.Top do
		local row = UIKit.new("Frame", {
			Size = UDim2.new(1, 0, 1 / CFG.Top, -1), BackgroundColor3 = UIKit.Dark, BackgroundTransparency = i % 2 == 0 and 0.6 or 0.8,
			BorderSizePixel = 0, LayoutOrder = i,
		}, list)
		UIKit.corner(row, 6)
		local rank = UIKit.label(row, { Text = "#" .. i, Size = UDim2.new(0.08, 0, 1, 0), Max = 22, TextColor3 = MEDALS[i] or UIKit.Muted })
		local name = UIKit.label(row, { Text = "", Size = UDim2.new(0.44, 0, 1, 0), Position = UDim2.fromScale(0.09, 0), Max = 22, TextXAlignment = Enum.TextXAlignment.Left })
		local sub = UIKit.label(row, { Text = "", Size = UDim2.new(0.27, 0, 1, 0), Position = UDim2.fromScale(0.5, 0), Max = 18, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UIKit.Muted, Body = true })
		local value = UIKit.label(row, { Text = "", Size = UDim2.new(0.21, 0, 1, 0), Position = UDim2.fromScale(0.785, 0), Max = 22, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = board.Color })
		rows[i] = { Frame = row, Rank = rank, Name = name, Sub = sub, Value = value }
	end
	local empty = UIKit.label(list, { Text = "No scores yet: play a run!", Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.35), Max = 26, TextColor3 = UIKit.Muted, Visible = false })
	gui.Parent = screen
	return { Rows = rows, Footer = footer, Empty = empty, Board = board }
end

local function render(view, json, live, updatedAt)
	local ok, list = pcall(HttpService.JSONDecode, HttpService, json or "[]")
	if not ok or type(list) ~= "table" then list = {} end
	local me = Players.LocalPlayer.UserId
	for i, r in ipairs(view.Rows) do
		local e = list[i]
		r.Frame.Visible = e ~= nil
		if e then
			local mine = e.UserId == me
			r.Name.Text = tostring(e.Name or "?")
			r.Name.TextColor3 = mine and UIKit.Yellow or UIKit.White
			r.Frame.BackgroundColor3 = mine and UIKit.Yellow or UIKit.Dark
			r.Frame.BackgroundTransparency = mine and 0.75 or (i % 2 == 0 and 0.6 or 0.8)
			r.Sub.Text = e.Sub and tostring(e.Sub) or ""
			r.Value.Text = tostring(e.Text or e.Value or "")
			local tier = e.Tier and Rarities.ById[e.Tier]
			r.Value.TextColor3 = tier and tier.Color or view.Board.Color
		end
	end
	view.Empty.Visible = #list == 0
	if live == false then
		view.Footer.Text = "this server"
	else
		view.Footer.Text = "global top " .. CFG.Top
	end
	_ = updatedAt
end

function LeaderboardController:Start()
	local lobby = workspace:WaitForChild("Lobby", 60)
	local model = lobby and lobby:WaitForChild("Leaderboards", 30)
	if not model then return end
	local data = ReplicatedStorage:WaitForChild("Leaderboards", 60)
	if not data then return end
	for _, board in ipairs(CFG.Boards) do
		local bm = model:WaitForChild(board.Id, 10)
		local screen = bm and bm:WaitForChild("Screen", 10)
		if screen then
			local view = buildScreen(screen, board)
			local function refresh()
				render(view, data:GetAttribute(board.Id), data:GetAttribute("Live"), data:GetAttribute("UpdatedAt"))
			end
			data:GetAttributeChangedSignal(board.Id):Connect(refresh)
			data:GetAttributeChangedSignal("Live"):Connect(refresh)
			refresh()
		end
	end
end

return LeaderboardController
