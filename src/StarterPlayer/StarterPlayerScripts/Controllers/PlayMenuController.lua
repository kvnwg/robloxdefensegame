-- PlayMenuController: the lobby PLAY button (bottom centre) and the PLAY menu it opens.
--   SOLO tab:        pick a world, fresh start or continue the checkpoint, PLAY SOLO.
--   WITH OTHERS tab: open parties in this server (JOIN), or create one (size 2-4, picked world).
--   In a party:      member slots, the leader picks world / size and STARTs (2+ players), INVITE, LEAVE.
-- Server: Remotes.PartyRequest ("Solo", "Create", "Join", "Leave", "SetSize", "SetWorld", "Start",
-- "Cancel"); parties are read from ReplicatedStorage.Parties.<id> attributes, player attribute PartyId.
-- PlayMenuController.Open(worldId?) opens the menu (lobby portals use it). Tunables: Data.UI.Hud.PlayMenu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local T = UIKit.T
local C = T.Color
local CFG = UIData.Hud.PlayMenu

local PlayMenuController = {}
local openFn

function PlayMenuController.Open(worldId)
	if openFn then openFn(worldId) end
end

local function worldColor(w)
	return CFG.WorldColors[w.Id] or C.Gold
end

function PlayMenuController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PartyRequest")
	local partiesFolder = ReplicatedStorage:WaitForChild("Parties", 30)
	local gui = UIKit.gui("PartyUI")
	gui.ResetOnSpawn = false

	local selectedWorld -- world id
	local tab = "Solo"
	local continueRun = false
	local createSize = 2

	local function highest()
		local p = ProfileController.Get()
		return tonumber(p.HighestUnlockedWorld) or tonumber(player:GetAttribute("HighestUnlockedWorld")) or 1
	end
	local function cleared()
		return tonumber(ProfileController.Get().HighestClearedWorld) or 0
	end
	local function defaultWorld()
		local best = Worlds.List[1]
		for _, w in ipairs(Worlds.List) do
			if w.Enabled and w.Order <= highest() and w.Order > best.Order then best = w end
		end
		return best.Id
	end
	local function myParty()
		local id = player:GetAttribute("PartyId")
		return id and partiesFolder and partiesFolder:FindFirstChild(id) or nil
	end
	local function membersOf(p)
		local ids = {}
		for s in string.gmatch(tostring(p:GetAttribute("Members") or ""), "%d+") do table.insert(ids, tonumber(s)) end
		return ids
	end

	---------------------------------------------------------------- PLAY button (bottom centre)
	local B = CFG.Button
	local holder = UIKit.new("Frame", {
		Name = "PlayButtonHolder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -B.Bottom),
		Size = UDim2.fromOffset(B.Width, B.Height), BackgroundTransparency = 1, Visible = false,
	}, gui)
	local hScale = UIKit.new("UIScale", {}, holder)
	local playBtn = UIKit.button(holder, {
		Name = "PlayButton", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Gold, Text = "",
	})
	playBtn:FindFirstChildOfClass("UIStroke").Thickness = 3
	local playText = UIKit.label(playBtn, {
		Text = "PLAY", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3),
		Size = UDim2.new(1, -24, 0, B.Height * 0.5), Max = 40, TextColor3 = C.Ink, NoStroke = true, ZIndex = 3,
	})
	-- shine sweep
	local shine = UIKit.new("Frame", {
		Name = "Shine", Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.fromScale(-0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7, BorderSizePixel = 0, Rotation = 0, ZIndex = 2,
	}, playBtn)
	UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)
	playBtn.ClipsDescendants = true
	task.spawn(function()
		while gui.Parent do
			task.wait(B.ShineEvery)
			if holder.Visible then
				shine.Position = UDim2.fromScale(-0.4, 0)
				TweenService:Create(shine, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(1.1, 0) }):Play()
			end
		end
	end)

	---------------------------------------------------------------- PLAY menu panel
	local frame, header, body = PanelKit.make(gui, "PLAY", "Lobby")
	frame.Name = "PlayMenu"
	frame:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(640, 500)
	header.Text = "Pick a world, then play alone or team up with others"
	PanelKit.list(body)

	-- tabs
	local tabRow = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, T.Touch), LayoutOrder = 1 }, body)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, T.Space.S), SortOrder = Enum.SortOrder.LayoutOrder }, tabRow)
	local tabSolo = UIKit.button(tabRow, { Size = UDim2.new(0.5, -4, 1, 0), Text = "SOLO", Max = 20, LayoutOrder = 1 })
	local tabCoop = UIKit.button(tabRow, { Size = UDim2.new(0.5, -4, 1, 0), Text = "WITH OTHERS", Max = 20, LayoutOrder = 2 })

	-- party title row (in a party)
	local partyTitle = UIKit.label(body, {
		Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, Text = "YOUR PARTY", Max = 24, NoStroke = true, TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Visible = false,
	})

	-- member slots (in a party)
	local slotRow = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 80), LayoutOrder = 2, Visible = false }, body)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, T.Space.S), SortOrder = Enum.SortOrder.LayoutOrder }, slotRow)
	local slots = {}
	for i = 1, 4 do
		local s = UIKit.new("Frame", {
			BackgroundColor3 = C.Raised, BorderSizePixel = 0, Size = UDim2.new(0.25, -6, 1, 0), LayoutOrder = i,
		}, slotRow)
		UIKit.corner(s, T.Radius.M)
		local st = UIKit.stroke(s, T.Stroke.Row, C.Line)
		local face = UIKit.new("ImageLabel", {
			BackgroundColor3 = C.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(42, 42), Image = "",
		}, s)
		UIKit.corner(face, 21)
		local crown = UIKit.icon(s, "Crown", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 20, 0, 12), Size = UDim2.fromOffset(22, 22), ZIndex = 3,
		})
		local name = UIKit.label(s, {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -10, 0, 20), Max = 15,
			NoStroke = true, TextColor3 = C.Text,
		})
		slots[i] = { Frame = s, Stroke = st, Face = face, Crown = crown, Name = name }
	end

	-- world grid
	local gridHolder = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 2 * CFG.TileHeight + T.Space.S), LayoutOrder = 3 }, body)
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.new(0.25, -6, 0, CFG.TileHeight), CellPadding = UDim2.fromOffset(T.Space.S, T.Space.S),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, gridHolder)
	local tiles = {}
	for i, w in ipairs(Worlds.List) do
		local b = UIKit.new("TextButton", {
			Name = w.Id, BackgroundColor3 = C.Raised, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i,
		}, gridHolder)
		UIKit.corner(b, T.Radius.M)
		local st = UIKit.stroke(b, T.Stroke.Row, C.Line)
		local strip = UIKit.new("Frame", {
			BackgroundColor3 = worldColor(w), BorderSizePixel = 0, Size = UDim2.new(0, 6, 1, -12), Position = UDim2.fromOffset(6, 6),
		}, b)
		UIKit.corner(strip, 3)
		local num = UIKit.label(b, {
			Text = tostring(w.Order), Position = UDim2.fromOffset(18, 6), Size = UDim2.new(0, 30, 1, -12), Max = 34,
			TextColor3 = worldColor(w), NoStroke = true,
		})
		local nm = UIKit.label(b, {
			Text = string.upper(w.Name), Position = UDim2.fromOffset(52, 9), Size = UDim2.new(1, -58, 0, 20), Max = 15,
			TextXAlignment = Enum.TextXAlignment.Left, NoStroke = true, TextColor3 = C.Text,
		})
		local sub = UIKit.label(b, {
			Text = "", Position = UDim2.new(0, 52, 1, -27), Size = UDim2.new(1, -58, 0, 16), Max = 13, Body = true,
			TextXAlignment = Enum.TextXAlignment.Left, NoStroke = true, TextColor3 = C.TextDim,
		})
		local lock = UIKit.icon(b, "Lock", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 33, 0.5, 0), Size = UDim2.fromOffset(26, 26), ZIndex = 3,
		})
		UIKit.pressFx(b)
		tiles[i] = { Button = b, Stroke = st, Num = num, Name = nm, Sub = sub, Lock = lock, World = w, Strip = strip }
	end

	-- SOLO section
	local soloSec = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 140), LayoutOrder = 4 }, body)
	local soloInfo = UIKit.label(soloSec, {
		Size = UDim2.new(1, 0, 0, 26), Max = 20, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Text, RichText = true,
	})
	local freshBtn = UIKit.button(soloSec, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(0.5, -4, 0, T.Touch), Text = "FRESH START", Max = 16 })
	local contBtn = UIKit.button(soloSec, { Position = UDim2.new(0.5, 4, 0, 34), Size = UDim2.new(0.5, -4, 0, T.Touch), Text = "CONTINUE", Max = 16 })
	local soloPlay = UIKit.button(soloSec, {
		Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 54), Text = "PLAY SOLO", Max = 26, BackgroundColor3 = C.Gold,
	})

	-- WITH OTHERS section
	local coopSec = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), LayoutOrder = 4, Visible = false }, body)
	UIKit.label(coopSec, {
		Text = "OPEN PARTIES", Size = UDim2.new(0.58, -8, 0, 20), Max = 15, NoStroke = true, TextColor3 = C.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local list = UIKit.new("ScrollingFrame", {
		BackgroundColor3 = C.Well, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(0.58, -8, 1, -26),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.Line,
	}, coopSec)
	UIKit.corner(list, T.Radius.M)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6) }, list)
	local emptyLbl = UIKit.label(list, {
		Text = "No open parties yet.\nCreate one and others can join!", Size = UDim2.new(1, 0, 0, 60), Max = 14, Body = true,
		NoStroke = true, TextColor3 = C.TextFaint, LayoutOrder = 999,
	})
	local right = UIKit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.58, 8, 0, 0), Size = UDim2.new(0.42, -8, 1, 0) }, coopSec)
	UIKit.label(right, {
		Text = "CREATE A PARTY", Size = UDim2.new(1, 0, 0, 20), Max = 15, NoStroke = true, TextColor3 = C.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local function sizeRow(parent, y, onPick)
		local row = UIKit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, T.Touch) }, parent)
		UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local btns = {}
		for n = 2, 4 do
			local b = UIKit.button(row, { Size = UDim2.new(1 / 3, -4, 1, 0), Text = n .. " PLAYERS", Max = 14, LayoutOrder = n })
			b.Activated:Connect(function() onPick(n) end)
			btns[n] = b
		end
		return row, btns
	end
	local _, createSizeBtns = sizeRow(right, 26, function(n) createSize = n; PlayMenuController._refresh() end)
	local createBtn = UIKit.button(right, {
		Position = UDim2.new(0, 0, 1, -54), Size = UDim2.new(1, 0, 0, 54), Text = "CREATE PARTY", Max = 22, BackgroundColor3 = C.Teal, Icon = "Crown",
	})
	local createNote = UIKit.label(right, {
		Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 30), Max = 13, Body = true, NoStroke = true, TextColor3 = C.TextFaint,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})

	-- PARTY section (in a party)
	local partySec = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 112), LayoutOrder = 4, Visible = false }, body)
	local partySizeRow, partySizeBtns = sizeRow(partySec, 0, function(n) request:FireServer("SetSize", n) end)
	partySizeRow.Size = UDim2.new(0.5, -4, 0, T.Touch)
	local inviteBtn = UIKit.button(partySec, { Position = UDim2.new(0.5, 4, 0, 0), Size = UDim2.new(0.25, -6, 0, T.Touch), Text = "INVITE", Max = 16, BackgroundColor3 = C.Blue })
	local leaveBtn = UIKit.button(partySec, { Position = UDim2.new(0.75, 2, 0, 0), Size = UDim2.new(0.25, -2, 0, T.Touch), Text = "LEAVE", Max = 16, BackgroundColor3 = C.Red })
	local startBtn = UIKit.button(partySec, {
		Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 54), Text = "START", Max = 26, BackgroundColor3 = C.Gold,
	})
	local waitLbl = UIKit.label(partySec, {
		Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 54), Text = "Waiting for the leader to start...", Max = 18,
		NoStroke = true, TextColor3 = C.TextDim, Visible = false,
	})

	---------------------------------------------------------------- party list rows
	local rows = {}
	local function rowFor(p)
		local r = rows[p]
		if r then return r end
		local f = UIKit.new("Frame", { BackgroundColor3 = C.Raised, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 48) }, list)
		UIKit.corner(f, T.Radius.S)
		local strip = UIKit.new("Frame", { BorderSizePixel = 0, Size = UDim2.new(0, 5, 1, -12), Position = UDim2.fromOffset(6, 6) }, f)
		UIKit.corner(strip, 3)
		local who = UIKit.label(f, { Position = UDim2.fromOffset(18, 5), Size = UDim2.new(1, -110, 0, 20), Max = 15, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Text })
		local what = UIKit.label(f, { Position = UDim2.fromOffset(18, 26), Size = UDim2.new(1, -110, 0, 16), Max = 13, Body = true, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.TextDim })
		local join = UIKit.button(f, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(84, 38), Text = "JOIN", Max = 16 })
		join.Activated:Connect(function() request:FireServer("Join", p.Name) end)
		r = { Frame = f, Strip = strip, Who = who, What = what, Join = join }
		rows[p] = r
		return r
	end

	---------------------------------------------------------------- thumbnails
	local faces = {}
	local function faceOf(uid)
		if faces[uid] ~= nil then return faces[uid] end
		faces[uid] = ""
		task.spawn(function()
			local ok, img = pcall(Players.GetUserThumbnailAsync, Players, uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if ok then faces[uid] = img end
		end)
		return ""
	end

	---------------------------------------------------------------- refresh
	local function refresh()
		local state = runState:GetAttribute("State") or "Idle"
		local lobby = runState:GetAttribute("Mode") == "Lobby" and state == "Idle"
		if not lobby and frame.Visible then frame.Visible = false end
		holder.Visible = lobby and not frame.Visible and player:GetAttribute("HudHidden") ~= true and player:GetAttribute("MenuOpen") ~= true
		hScale.Scale = UIKit.hudScale()

		local party = myParty()
		local hi = highest()
		if not selectedWorld then selectedWorld = defaultWorld() end

		-- PLAY button text
		if party then
			local ids = membersOf(party)
			playText.Text = ("PARTY %d/%d"):format(#ids, tonumber(party:GetAttribute("MaxSize")) or 2)
			playBtn.BackgroundColor3 = C.Teal
		else
			playText.Text = "PLAY"
			playBtn.BackgroundColor3 = C.Gold
		end
		if not frame.Visible then return end

		local isLeader, worldShown, allowed = true, selectedWorld, hi
		local ids = {}
		if party then
			ids = membersOf(party)
			isLeader = tonumber(party:GetAttribute("Leader")) == player.UserId
			worldShown = party:GetAttribute("World") or selectedWorld
			allowed = tonumber(party:GetAttribute("AllowedMaxWorld")) or hi
		end

		-- sections
		tabRow.Visible = party == nil
		partyTitle.Visible = party ~= nil
		slotRow.Visible = party ~= nil
		soloSec.Visible = party == nil and tab == "Solo"
		coopSec.Visible = party == nil and tab == "Coop"
		partySec.Visible = party ~= nil
		PanelKit.tabStyle(tabSolo, tab == "Solo")
		PanelKit.tabStyle(tabCoop, tab == "Coop")
		header.Text = party and "Everyone in the party plays the same world together"
			or (tab == "Solo" and "Pick a world and play on your own" or "Join an open party, or create one for others to join")

		-- world tiles
		local cl = cleared()
		for _, t in ipairs(tiles) do
			local w = t.World
			local ok = w.Enabled == true and w.Order <= allowed
			local picked = w.Id == worldShown
			t.Button.BackgroundColor3 = picked and C.Line or (ok and C.Raised or C.Well)
			t.Stroke.Color = picked and C.Gold or C.Line
			t.Stroke.Thickness = picked and 3 or 1
			t.Lock.Visible = not ok
			t.Num.Visible = ok
			t.Strip.BackgroundTransparency = ok and 0 or 0.6
			t.Name.TextColor3 = ok and C.Text or C.TextFaint
			local cp = ProfileController.Checkpoint(w.Order)
			if not ok then
				t.Sub.Text = w.Enabled and ("Clear world " .. (w.Order - 1)) or "Coming soon"
			elseif cp and cp.Wave and not party then
				t.Sub.Text = "Saved at wave " .. tostring(cp.Wave)
			elseif w.Order <= cl then
				t.Sub.Text = "Cleared"
			else
				t.Sub.Text = tostring(w.Difficulty or "")
			end
			t.Button.Active = ok and isLeader
		end

		if party then
			local maxSize = tonumber(party:GetAttribute("MaxSize")) or 2
			local startAt = tonumber(party:GetAttribute("StartAt")) or 0
			local leader = tonumber(party:GetAttribute("Leader")) or 0
			partyTitle.Text = ("YOUR PARTY   %d/%d"):format(#ids, maxSize)
			for i, s in ipairs(slots) do
				s.Frame.Visible = i <= maxSize
				local uid = ids[i]
				if uid then
					local pl = Players:GetPlayerByUserId(uid)
					s.Name.Text = pl and pl.DisplayName or "Player"
					s.Name.TextColor3 = C.Text
					s.Face.Image = faceOf(uid)
					s.Face.Visible = true
					s.Crown.Visible = uid == leader
					s.Stroke.Color = uid == leader and C.Gold or C.Line
				else
					s.Name.Text = "Waiting..."
					s.Name.TextColor3 = C.TextFaint
					s.Face.Visible = false
					s.Crown.Visible = false
					s.Stroke.Color = C.Line
				end
			end
			partySizeRow.Visible = isLeader and startAt == 0
			for n, b in pairs(partySizeBtns) do
				b.BackgroundColor3 = n == maxSize and C.Gold or C.Raised
				b.AutoButtonColor = false
			end
			inviteBtn.Position = isLeader and UDim2.new(0.5, 4, 0, 0) or UDim2.fromOffset(0, 0)
			inviteBtn.Size = isLeader and UDim2.new(0.25, -6, 0, T.Touch) or UDim2.new(0.5, -4, 0, T.Touch)
			leaveBtn.Position = isLeader and UDim2.new(0.75, 2, 0, 0) or UDim2.new(0.5, 4, 0, 0)
			leaveBtn.Size = isLeader and UDim2.new(0.25, -2, 0, T.Touch) or UDim2.new(0.5, -4, 0, T.Touch)
			startBtn.Visible = isLeader
			waitLbl.Visible = not isLeader
			if startAt > 0 then
				local left = math.max(0, math.ceil(startAt - workspace:GetServerTimeNow()))
				startBtn.Text = ("CANCEL (%d)"):format(left)
				startBtn.BackgroundColor3 = C.Red
				waitLbl.Text = ("Starting in %d..."):format(left)
			else
				startBtn.Text = #ids >= 2 and "START" or "WAITING FOR PLAYERS"
				startBtn.BackgroundColor3 = #ids >= 2 and C.Gold or C.Raised
				waitLbl.Text = "Waiting for the leader to start..."
			end
			return
		end

		-- solo section
		local w = Worlds.ById[selectedWorld]
		local cp = w and ProfileController.Checkpoint(w.Order)
		local hasCp = cp and cp.Wave ~= nil
		if not hasCp then continueRun = false end
		soloInfo.Text = w and ('<font color="#%s">WORLD %d</font>  %s'):format(worldColor(w):ToHex(), w.Order, string.upper(w.Name)) or ""
		freshBtn.BackgroundColor3 = not continueRun and C.Gold or C.Raised
		contBtn.BackgroundColor3 = continueRun and C.Gold or C.Raised
		contBtn.Text = hasCp and ("CONTINUE · WAVE " .. tostring(cp.Wave)) or "NO CHECKPOINT"
		contBtn.Active = hasCp
		contBtn.TextTransparency = hasCp and 0 or 0.5

		-- coop section
		for n, b in pairs(createSizeBtns) do b.BackgroundColor3 = n == createSize and C.Gold or C.Raised end
		createNote.Text = w and ("World %d: %s. Shared Coins, same start for everyone."):format(w.Order, w.Name) or ""
		local seen, open = {}, 0
		if partiesFolder then
			for _, p in ipairs(partiesFolder:GetChildren()) do
				local pids = membersOf(p)
				local maxSize = tonumber(p:GetAttribute("MaxSize")) or 2
				local startAt = tonumber(p:GetAttribute("StartAt")) or 0
				if #pids > 0 then
					seen[p] = true
					local r = rowFor(p)
					local leaderPl = Players:GetPlayerByUserId(tonumber(p:GetAttribute("Leader")) or 0)
					local pw = Worlds.ById[p:GetAttribute("World")]
					local full = #pids >= maxSize or startAt > 0
					r.Who.Text = (leaderPl and leaderPl.DisplayName or "Someone") .. "'s party"
					r.What.Text = ("%s  ·  %d/%d players"):format(pw and ("World " .. pw.Order .. " " .. pw.Name) or "?", #pids, maxSize)
					r.Strip.BackgroundColor3 = pw and worldColor(pw) or C.Gold
					local locked = pw and pw.Order > hi
					r.Join.Text = startAt > 0 and "STARTING" or (full and "FULL" or (locked and "LOCKED" or "JOIN"))
					r.Join.BackgroundColor3 = (full or locked) and C.Raised or C.Green
					r.Join.Active = not full and not locked
					r.Frame.LayoutOrder = full and 2 or 1
					open += 1
				end
			end
		end
		for p, r in pairs(rows) do
			if not seen[p] then r.Frame:Destroy(); rows[p] = nil end
		end
		emptyLbl.Visible = open == 0
	end
	PlayMenuController._refresh = refresh

	---------------------------------------------------------------- input
	local function open(worldId)
		if worldId and Worlds.ById[worldId] then selectedWorld = worldId end
		if not frame.Visible then
			frame.Visible = true
		end
		refresh()
	end
	openFn = open

	playBtn.Activated:Connect(function() open() end)
	tabSolo.Activated:Connect(function() tab = "Solo"; refresh() end)
	tabCoop.Activated:Connect(function() tab = "Coop"; refresh() end)
	for _, t in ipairs(tiles) do
		t.Button.Activated:Connect(function()
			if not t.Button.Active then return end
			local party = myParty()
			if party then
				request:FireServer("SetWorld", t.World.Id)
			else
				selectedWorld = t.World.Id
				continueRun = false
			end
			refresh()
		end)
	end
	freshBtn.Activated:Connect(function() continueRun = false; refresh() end)
	contBtn.Activated:Connect(function() if contBtn.Active then continueRun = true; refresh() end end)
	local debounce = false
	local function once(fn)
		if debounce then return end
		debounce = true
		fn()
		task.delay(0.6, function() debounce = false end)
	end
	soloPlay.Activated:Connect(function()
		once(function()
			request:FireServer("Solo", { World = selectedWorld, Continue = continueRun })
			PanelKit.close(frame)
		end)
	end)
	createBtn.Activated:Connect(function()
		once(function() request:FireServer("Create", { World = selectedWorld, MaxSize = createSize }) end)
	end)
	leaveBtn.Activated:Connect(function() once(function() request:FireServer("Leave") end) end)
	inviteBtn.Activated:Connect(function()
		pcall(function()
			local opts = Instance.new("ExperienceInviteOptions")
			opts.PromptMessage = "Join my party in Roll a Defense!"
			SocialService:PromptGameInvite(player, opts)
		end)
	end)
	startBtn.Activated:Connect(function()
		once(function()
			local party = myParty()
			local starting = party and (tonumber(party:GetAttribute("StartAt")) or 0) > 0
			request:FireServer(starting and "Cancel" or "Start")
		end)
	end)

	-- members see the countdown: open the menu when the party starts counting down
	local lastStart = 0
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		acc = 0
		local party = myParty()
		local s = party and (tonumber(party:GetAttribute("StartAt")) or 0) or 0
		if s > 0 and lastStart == 0 and not frame.Visible then open() end
		lastStart = s
		refresh()
	end)
	player:GetAttributeChangedSignal("PartyId"):Connect(refresh)
	player:GetAttributeChangedSignal("MenuOpen"):Connect(refresh)
	ProfileController.Changed:Connect(function() refresh() end)
	frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	refresh()
end

return PlayMenuController
