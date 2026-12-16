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
local LobbyData = require(ReplicatedStorage.Shared.Data.Lobby)
local LobbyPortals = require(script.Parent.LobbyPortals)

local T = UIKit.T
local C = T.Color
local CFG = UIData.Hud.PlayMenu
local LM = UIData.LabelMotion or {}

local PlayMenuController = {}
local openFn

function PlayMenuController.Open(worldId)
	if openFn then openFn(worldId) end
end

-- sounds (required lazily: optional). Sounds listed in Data.Haptics.BySound also vibrate, and every button press
-- clicks and vibrates already (AudioController), so this menu only adds the sounds that are its own.
local function sfx(name, opts)
	local ok, A = pcall(require, script.Parent.AudioController)
	if ok and type(A) == "table" and A.Play then A.Play(name, opts) end
end
local function countdownTick(left, last)
	local ok, A = pcall(require, script.Parent.AudioController)
	if ok and type(A) == "table" and A.CountdownTick then A.CountdownTick(left, last) end
end
local PARTY_TICKS = (require(ReplicatedStorage.Shared.Data.Audio).Countdown or {}).PartyLast or 5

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
	gui.DisplayOrder = math.max(gui.DisplayOrder, CFG.DisplayOrder or 24) -- above the left rail, like the other menus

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
	-- COMING SOON worlds (Data.Lobby.ComingSoon, user 2026-12-16): shown, but can't be picked or started
	local function soon(w)
		return LobbyData.ComingSoon ~= nil and LobbyData.ComingSoon[w.Id] == true
	end
	local function defaultWorld()
		local best = Worlds.List[1]
		for _, w in ipairs(Worlds.List) do
			if w.Enabled and not soon(w) and w.Order <= highest() and w.Order > best.Order then best = w end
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
	-- revamp 2026-12-14 (docs/design-review/play-ui): a glossy green block that breathes, a cartoon sword icon breaking
	-- out of its left end, a white label stroked in the button's dark shade and a shine sweep; teal "PARTY n/m" in a party.
	local B = CFG.Button
	local holder = UIKit.new("Frame", {
		Name = "PlayButtonHolder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -B.Bottom),
		Size = UDim2.fromOffset(B.Width, B.Height), BackgroundTransparency = 1, Visible = false,
	}, gui)
	local hScale = UIKit.new("UIScale", {}, holder)
	local breathe = UIKit.new("Frame", { Name = "Breathe", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, holder)
	local breatheScale = UIKit.new("UIScale", { Name = "BreatheScale" }, breathe)
	UIKit.growFx(breathe, breatheScale)
	local playBtn = UIKit.button(breathe, {
		Name = "PlayButton", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Green, Text = "",
	})
	playBtn:FindFirstChildOfClass("UIStroke").Thickness = 3
	UIKit.studs(playBtn) -- the reference's big button: studs under the label (HUD restyle round 2)
	local playIcon = UIKit.glossIcon(breathe, "Play", {
		Name = "PlayIcon", Position = UDim2.new(0, B.Height * 0.4, 0.5, -B.Height * 0.14),
		Size = UDim2.fromOffset(B.Height * 1.08, B.Height * 1.08), ZIndex = 6,
	})
	local playText = UIKit.label(playBtn, {
		Text = "PLAY", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, B.Height * 0.36, 0.5, -3),
		Size = UDim2.new(1, -B.Height * 1.2, 0, B.Height * 0.56), Max = 46, ZIndex = 3,
	})
	local playInk = playText:FindFirstChild("TextStroke")
	local function inkPlay()
		if playInk then
			playInk.Thickness = 3
			playInk.Color = playBtn.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.62)
		end
	end
	playBtn:GetPropertyChangedSignal("BackgroundColor3"):Connect(inkPlay)
	inkPlay()
	-- shine sweep
	local shine = UIKit.new("Frame", {
		Name = "Shine", Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.fromScale(-0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6, BorderSizePixel = 0, Rotation = 0, ZIndex = 2,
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
	-- it breathes and the sword rocks while it waits
	RunService.RenderStepped:Connect(function()
		if not holder.Visible then return end
		local t = os.clock()
		breatheScale.Scale = 1 + (B.Breathe or 0.025) * math.sin(t * 2.4)
		playIcon.Rotation = (B.Rock or 8) * math.sin(t * 1.7)
	end)

	---------------------------------------------------------------- PLAY menu panel
	local frame, header, body = PanelKit.make(gui, "PLAY", "Play")
	frame.Name = "PlayMenu"
	frame.Size = UDim2.fromScale(0.94, 0.92)
	frame:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(CFG.MaxWidth or 720, CFG.MaxHeight or 540)
	header.Text = "Pick a world, then play alone or team up with others"
	PanelKit.list(body)

	-- tabs
	local tabRow = UIKit.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, T.Touch), LayoutOrder = 1 }, body)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, T.Space.S), SortOrder = Enum.SortOrder.LayoutOrder }, tabRow)
	local tabSolo = UIKit.button(tabRow, { Name = "TabSolo", Size = UDim2.new(0.5, -4, 1, 0), Text = "SOLO", Max = 20, LayoutOrder = 1 })
	local tabCoop = UIKit.button(tabRow, { Name = "TabCoop", Size = UDim2.new(0.5, -4, 1, 0), Text = "WITH OTHERS", Max = 20, LayoutOrder = 2 })

	-- party title row (in a party)
	local partyTitle = UIKit.label(body, {
		Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, Text = "YOUR PARTY", Max = 24, TextColor3 = C.Text,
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
		local st = UIKit.new("UIStroke", { Thickness = 2, Color = C.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, s)
		UIKit.checker(s, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = 0.94, Radius = T.Radius.M })
		local face = UIKit.new("ImageLabel", {
			BackgroundColor3 = C.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(42, 42), Image = "", ZIndex = 2,
		}, s)
		UIKit.corner(face, 21)
		UIKit.new("UIStroke", { Thickness = 2, Color = C.Ink }, face)
		local crown = UIKit.icon(s, "Crown", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 22, 0, 10), Size = UDim2.fromOffset(26, 26), ZIndex = 3, Rotation = 18,
		})
		local name = UIKit.label(s, {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -10, 0, 20), Max = 15,
			TextColor3 = C.Text, ZIndex = 2,
		})
		slots[i] = { Frame = s, Stroke = st, Face = face, Crown = crown, Name = name }
	end

	-- world cards: each shows its lobby portal's art (LobbyPortals.DrawArt) cropped to a band around the horizon,
	-- a number badge in the world's colour, the name and a status line; locked worlds are greyed with a lock chest
	local CARD = CFG.Card or {}
	local ART, HY = LobbyPortals.ArtSize or Vector2.new(320, 480), LobbyPortals.ArtHorizon or 300
	-- a 4 x 2 grid; on short (phone) screens one row you swipe sideways (compact mode, see fitGrid)
	local GPAD = 4 -- room for the picked card's gold outline and the hover lift
	local gridHolder = UIKit.new("ScrollingFrame", {
		Name = "Worlds", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2 * CFG.TileHeight + T.Space.S + GPAD * 2),
		LayoutOrder = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0, ScrollBarImageColor3 = C.Line, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	}, body)
	UIKit.new("UIPadding", {
		PaddingLeft = UDim.new(0, GPAD), PaddingRight = UDim.new(0, GPAD), PaddingTop = UDim.new(0, GPAD), PaddingBottom = UDim.new(0, GPAD),
	}, gridHolder)
	local gridLayout = UIKit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(150, CFG.TileHeight), CellPadding = UDim2.fromOffset(T.Space.S, T.Space.S),
		SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 4,
	}, gridHolder)
	local NK = NumberSequenceKeypoint.new
	local function checkBadge(parent, size, z)
		local badge = UIKit.new("Frame", {
			Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.Gold,
			BorderSizePixel = 0, ZIndex = z, Visible = false,
		}, parent)
		UIKit.corner(badge, size)
		UIKit.new("UIStroke", { Thickness = 2.5, Color = C.Ink }, badge)
		UIKit.lip(badge, 0.22)
		-- a check from two rounded bars meeting at the vertex (badge coordinates 0..1, the badge is square)
		local thick = math.max(3, math.floor(size * 0.17))
		local function arm(ax, ay, bx, by)
			local dx, dy = (bx - ax) * size, (by - ay) * size
			local f = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((ax + bx) / 2, (ay + by) / 2),
				Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + thick, thick), Rotation = math.deg(math.atan2(dy, dx)),
				BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 1,
			}, badge)
			UIKit.corner(f, thick)
		end
		arm(0.27, 0.52, 0.43, 0.68)
		arm(0.43, 0.68, 0.74, 0.34)
		local sc = UIKit.new("UIScale", {}, badge)
		UIKit.growFx(badge, sc)
		return badge, sc
	end
	local tiles = {}
	local typeIn -- defined below (menu open)
	for i, w in ipairs(Worlds.List) do
		local wc = worldColor(w)
		local b = UIKit.new("TextButton", {
			Name = w.Id, BackgroundColor3 = C.Ink, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = i, ZIndex = 2,
		}, gridHolder)
		UIKit.new("UIScale", { Name = "PressScale" }, b) -- first UIScale, so pressFx keeps working next to listIn's
		UIKit.corner(b, T.Radius.M)
		local st = UIKit.new("UIStroke", {
			Thickness = 3, Color = C.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
		}, b)
		local pic = UIKit.new("CanvasGroup", {
			Name = "Picture", BackgroundColor3 = C.Ink, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2,
		}, b)
		UIKit.corner(pic, T.Radius.M)
		local canvas = UIKit.new("Frame", { Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromOffset(ART.X, ART.Y), ZIndex = 1 }, pic)
		local canvasScale = UIKit.new("UIScale", {}, canvas)
		local okArt, ring = pcall(LobbyPortals.DrawArt, canvas, w, LobbyData.Portals[w.Id] or {})
		if okArt and typeof(ring) == "Instance" then ring.Visible = false end
		local shade = UIKit.new("Frame", {
			Name = "Shade", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 3,
		}, pic)
		UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NK(0, 0.86), NK(0.25, 1), NK(0.55, 0.9), NK(1, 0.15) }) }, shade)
		local function fitArt()
			local sz = b.AbsoluteSize
			if sz.X < 2 then return end
			local s = sz.X / ART.X
			canvasScale.Scale = s
			canvas.Position = UDim2.fromOffset(0, math.floor(sz.Y * (CARD.HorizonAt or 0.6) - HY * s))
		end
		b:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitArt)
		fitArt()
		-- number badge in the world's colour
		local badge = UIKit.new("Frame", {
			Name = "Number", Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = wc, BorderSizePixel = 0, ZIndex = 5,
		}, b)
		UIKit.corner(badge, 15)
		UIKit.new("UIStroke", { Thickness = 2.5, Color = C.Ink }, badge)
		UIKit.lip(badge, 0.2)
		local num = UIKit.label(badge, {
			Text = tostring(w.Order), Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1), Max = 20, ZIndex = 6,
		})
		local nm = UIKit.label(b, {
			Text = string.upper(w.Name), Position = UDim2.new(0, 10, 1, -44), Size = UDim2.new(1, -20, 0, 22), Max = 19,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Text, ZIndex = 5,
		})
		local sub = UIKit.label(b, {
			Text = "", Position = UDim2.new(0, 10, 1, -22), Size = UDim2.new(1, -20, 0, 16), Max = 14, Body = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.TextDim, ZIndex = 5,
		})
		local lock = UIKit.glossIcon(b, "Lock", {
			Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(34, 34),
			ZIndex = 6, Sparkles = false,
		})
		lock.Rotation = 10
		local check, checkScale = checkBadge(b, 28, 7)
		check.Position = UDim2.new(1, -18, 0, 18)
		-- the words move (user 2026-12-16: "when u click play to select the worlds, the words should be animated"):
		-- a sheen in the world's colour sweeps across the names in turn, they type in when the menu opens, and the
		-- picked one bounces
		UIKit.labelFx(nm, { Group = "Worlds", Tint = wc:Lerp(Color3.new(1, 1, 1), 0.3) })
		-- COMING SOON tag (worlds whose art pass is paused)
		local soonTag = UIKit.new("Frame", {
			Name = "ComingSoon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.new(0.84, 0, 0, 30),
			BackgroundColor3 = C.Gold, BorderSizePixel = 0, ZIndex = 7, Rotation = -6, Visible = false,
		}, b)
		UIKit.corner(soonTag, 15)
		UIKit.new("UIStroke", { Thickness = 2.5, Color = C.Ink }, soonTag)
		UIKit.lip(soonTag, 0.22)
		local soonText = UIKit.label(soonTag, {
			Name = "Text", Text = "COMING SOON", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1),
			Size = UDim2.new(1, -14, 1, -6), Max = 17, ZIndex = 8, TextColor3 = Color3.new(1, 1, 1),
		})
		local sts = soonText:FindFirstChild("TextStroke")
		if sts then sts.Color = C.Ink; sts.Thickness = 2; sts.Transparency = 0 end
		UIKit.labelFx(soonText, { Group = "Worlds", Tint = Color3.fromRGB(255, 246, 200) })
		UIKit.pressFx(b)
		tiles[i] = {
			Button = b, Stroke = st, Pic = pic, Badge = badge, Num = num, Name = nm, Sub = sub, Lock = lock, World = w,
			Check = check, CheckScale = checkScale, Picked = false, Ok = false, Soon = soonTag, Phase = i * 0.9,
		}
	end
	-- card height follows the space left by the rows that are showing (tabs, party slots, the section under the
	-- cards): big on desktops, shorter on phones and in the party views, so the buttons below stay on screen
	-- compact mode (short screens, phones in landscape): no subtitle, slimmer tabs and buttons, and the cards as one
	-- row you swipe sideways, so the cards stay big and PLAY SOLO stays on screen
	local bodyPos, bodySize = body.Position, body.Size
	local compact
	local soloSec -- built below
	local function setCompact(on)
		if compact == on then return end
		compact = on
		local lift = header.Size.Y.Offset + T.Space.S
		header.Visible = not on
		body.Position = on and (bodyPos - UDim2.fromOffset(0, lift)) or bodyPos
		body.Size = on and (bodySize + UDim2.fromOffset(0, lift)) or bodySize
		frame.Size = on and UDim2.fromScale(0.97, 0.98) or UDim2.fromScale(0.94, 0.92)
		tabRow.Size = UDim2.new(1, 0, 0, on and (CFG.CompactTabHeight or 36) or T.Touch)
		soloSec.Size = UDim2.new(1, 0, 0, on and (CFG.CompactSoloRowHeight or 50) or (CFG.SoloRowHeight or 56))
		-- one row: fill top to bottom one card per column (a horizontal fill would wrap at the visible width)
		gridLayout.FillDirection = on and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
		gridLayout.FillDirectionMaxCells = on and 1 or 4
		gridHolder.ScrollBarThickness = on and 4 or 0
	end
	local lastFit
	local function fitGrid()
		setCompact(frame.AbsoluteSize.Y > 0 and frame.AbsoluteSize.Y < (CFG.CompactBelow or 420) or workspace.CurrentCamera.ViewportSize.Y < (CFG.CompactViewport or 460))
		local h = body.AbsoluteSize.Y
		if h < 10 then return end
		local used, n = 0, 0
		for _, ch in ipairs(body:GetChildren()) do
			if ch:IsA("GuiObject") and ch.Visible and ch ~= gridHolder then
				used += ch.Size.Y.Offset
				n += 1
			end
		end
		local free = h - used - n * T.Space.S - 8 - GPAD * 2
		local w = gridHolder.AbsoluteSize.X - GPAD * 2
		local cardW, cardH, gridH
		if compact then
			free -= 6 -- scroll bar
			cardH = math.floor(math.clamp(free, CARD.MinHeight or 64, CARD.CompactMaxHeight or 130))
			cardW = math.floor(cardH * (CARD.CompactAspect or 1.25))
			gridH = cardH + GPAD * 2 + 6
		else
			cardW = math.floor((w - 3 * T.Space.S) / 4)
			cardH = math.floor(math.clamp(math.min(free / 2 - T.Space.S / 2, cardW / (CARD.MinAspect or 1.45)), CARD.MinHeight or 64, CARD.MaxHeight or 112))
			gridH = 2 * cardH + T.Space.S + GPAD * 2
		end
		local key = cardW .. "x" .. cardH .. "x" .. gridH
		if key == lastFit then return end
		lastFit = key
		gridLayout.CellSize = UDim2.fromOffset(cardW, cardH)
		gridHolder.Size = UDim2.new(1, 0, 0, gridH)
	end

	-- SOLO section: a NEW RUN / CONTINUE switch and a big green PLAY SOLO naming the picked world
	soloSec = UIKit.new("Frame", { Name = "Solo", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, CFG.SoloRowHeight or 56), LayoutOrder = 4 }, body)
	local switch = UIKit.new("Frame", {
		Name = "RunSwitch", BackgroundColor3 = C.Well, BorderSizePixel = 0, Size = UDim2.new(0.44, -4, 1, 0),
	}, soloSec)
	UIKit.corner(switch, T.Radius.M + 2)
	UIKit.new("UIStroke", { Thickness = 2.5, Color = C.Ink }, switch)
	local freshBtn = UIKit.button(switch, { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(0.5, -7, 1, -10), Text = "NEW RUN", Max = 17 })
	local contBtn = UIKit.button(switch, { Position = UDim2.new(0.5, 2, 0, 5), Size = UDim2.new(0.5, -7, 1, -10), Text = "CONTINUE", Max = 17 })
	local soloPlay = UIKit.button(soloSec, {
		Name = "PlaySolo", Position = UDim2.new(0.44, 4, 0, 0), Size = UDim2.new(0.56, -4, 1, 0), Text = "", BackgroundColor3 = C.Green,
	})
	soloPlay:FindFirstChildOfClass("UIStroke").Thickness = 3
	UIKit.studs(soloPlay)
	UIKit.glossIcon(soloSec, "Play", {
		Name = "PlaySoloIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.44, 34, 0.5, -6), Size = UDim2.fromOffset(66, 66), ZIndex = 6,
	})
	local soloMain = UIKit.label(soloPlay, {
		Text = "PLAY SOLO", Position = UDim2.new(0, 70, 0, 4), Size = UDim2.new(1, -82, 0.58, -4), Max = 30, ZIndex = 3,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local soloWorld = UIKit.label(soloPlay, {
		Text = "", Position = UDim2.new(0, 70, 0.58, -2), Size = UDim2.new(1, -82, 0.36, 0), Max = 15, Body = true, ZIndex = 3,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(226, 255, 226),
	})
	for _, l in ipairs({ soloMain, soloWorld }) do
		local s = l:FindFirstChild("TextStroke")
		if s then s.Color = C.Green:Lerp(Color3.new(0, 0, 0), 0.62); s.Thickness = l == soloMain and 2.5 or 1.5 end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
	gridHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitGrid)

	-- WITH OTHERS section
	local coopSec = UIKit.new("Frame", { Name = "Coop", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 130), LayoutOrder = 4, Visible = false }, body)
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
		Name = "CreateParty", Position = UDim2.new(0, 0, 1, -52), Size = UDim2.new(1, 0, 0, 52), Text = "CREATE PARTY", Max = 22, BackgroundColor3 = C.Teal, Icon = "Crown",
	})
	-- what a party means now sits in the window's subtitle (it no longer fits under the size buttons)
	local createNote = UIKit.label(right, { Visible = false })

	-- PARTY section (in a party)
	local partySec = UIKit.new("Frame", { Name = "Party", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 112), LayoutOrder = 4, Visible = false }, body)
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
	local lastPartyLeft -- the party countdown's last shown second (one tick per second)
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
			playBtn.BackgroundColor3 = C.Green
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
		fitGrid()
		header.Text = party and "Everyone in the party plays the same world together"
			or (tab == "Solo" and "Pick a world and play on your own" or "Join a party or create one: the same start for everyone, Coins for each")

		-- world cards
		local cl = cleared()
		for _, t in ipairs(tiles) do
			local w = t.World
			local isSoon = soon(w)
			local ok = w.Enabled == true and not isSoon and w.Order <= allowed
			local picked = w.Id == worldShown
			t.Ok, t.Leader = ok, isLeader
			t.Stroke.Color = picked and C.Gold or C.Ink
			t.Stroke.Thickness = picked and 4 or 3
			t.Pic.GroupColor3 = ok and Color3.new(1, 1, 1) or (CFG.Card and CFG.Card.LockedTint or Color3.fromRGB(105, 105, 118))
			t.Lock.Visible = not ok and not isSoon
			t.Soon.Visible = isSoon
			t.Badge.BackgroundColor3 = ok and worldColor(w) or C.Line
			t.Name.TextColor3 = ok and C.Text or C.TextDim
			if picked and not t.Picked then
				if frame.Visible then UIKit.punch(t.Name, 1.14, 0.35) end
				t.Check.Visible = true
				t.CheckScale.Scale = 0.2
				TweenService:Create(t.CheckScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			elseif not picked then
				t.Check.Visible = false
			end
			t.Picked = picked
			local cp = ProfileController.Checkpoint(w.Order)
			if isSoon then
				t.Sub.Text = "New world on the way"
				t.Sub.TextColor3 = C.Gold
			elseif not ok then
				t.Sub.Text = w.Enabled and ("Clear world " .. (w.Order - 1)) or "Coming soon"
				t.Sub.TextColor3 = Color3.fromRGB(255, 160, 150)
			elseif cp and cp.Wave and not party then
				t.Sub.Text = "Saved at wave " .. tostring(cp.Wave)
				t.Sub.TextColor3 = C.Gold
			elseif w.Order <= cl then
				t.Sub.Text = "Cleared"
				t.Sub.TextColor3 = C.Green:Lerp(Color3.new(1, 1, 1), 0.35)
			else
				t.Sub.Text = tostring(w.Difficulty or "")
				t.Sub.TextColor3 = C.TextDim
			end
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
				if left ~= lastPartyLeft and left >= 1 and left <= PARTY_TICKS then
					countdownTick(left, PARTY_TICKS)
				end
				lastPartyLeft = left
				startBtn.Text = ("CANCEL (%d)"):format(left)
				startBtn.BackgroundColor3 = C.Red
				waitLbl.Text = ("Starting in %d..."):format(left)
			else
				lastPartyLeft = nil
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
		soloWorld.Text = w and (("World %d · %s"):format(w.Order, w.Name) .. (continueRun and hasCp and (" · wave " .. tostring(cp.Wave)) or "")) or ""
		PanelKit.tabStyle(freshBtn, not continueRun)
		PanelKit.tabStyle(contBtn, continueRun)
		contBtn.Text = hasCp and ("CONTINUE · " .. tostring(cp.Wave)) or "NO SAVE"
		contBtn.Active = hasCp
		contBtn.TextTransparency = hasCp and 0 or 0.45

		-- coop section
		for n, b in pairs(createSizeBtns) do b.BackgroundColor3 = n == createSize and C.Gold or C.Raised end
		createNote.Text = w and ("World %d: %s. Same start for everyone."):format(w.Order, w.Name) or ""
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

	-- a world name types in letter by letter, then its line under it fades in (menu open)
	local typing = {}
	typeIn = function(t, delay)
		local lbl, sub = t.Name, t.Sub
		local n = utf8.len(lbl.Text) or #lbl.Text
		local token = (typing[t] or 0) + 1
		typing[t] = token
		lbl.MaxVisibleGraphemes = 0
		sub.TextTransparency = 1
		task.delay(delay, function()
			for k = 1, n do
				if typing[t] ~= token or not frame.Visible then break end
				lbl.MaxVisibleGraphemes = k
				task.wait(LM.TypeSeconds or 0.028)
			end
			if typing[t] ~= token then return end
			lbl.MaxVisibleGraphemes = -1
			TweenService:Create(sub, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end)
	end
	-- the COMING SOON tags sway a little, out of step with each other
	RunService.Heartbeat:Connect(function()
		if not frame.Visible then return end
		local now = os.clock()
		for _, t in ipairs(tiles) do
			if t.Soon.Visible then
				t.Soon.Rotation = -6 + 2.2 * math.sin(now * 1.7 + t.Phase)
			end
		end
	end)

	---------------------------------------------------------------- input
	local function open(worldId)
		if worldId and Worlds.ById[worldId] and not soon(Worlds.ById[worldId]) then selectedWorld = worldId end
		if not frame.Visible then
			frame.Visible = true -- the menu-open sweep plays for every menu (AudioController, MenuOpen)
			for i, t in ipairs(tiles) do
				UIKit.listIn(t.Button, i + 2)
				typeIn(t, 0.1 + i * (LM.TypeStagger or 0.05))
			end
		end
		fitGrid()
		refresh()
	end
	openFn = open

	playBtn.Activated:Connect(function() open() end)
	tabSolo.Activated:Connect(function() tab = "Solo"; refresh() end)
	tabCoop.Activated:Connect(function() tab = "Coop"; refresh() end)
	-- a refused card wiggles with the error buzz
	local function wiggle(obj)
		task.spawn(function()
			for _, r in ipairs({ -5, 5, -3, 3, 0 }) do
				TweenService:Create(obj, TweenInfo.new(0.05, Enum.EasingStyle.Sine), { Rotation = r }):Play()
				task.wait(0.05)
			end
		end)
	end
	for _, t in ipairs(tiles) do
		t.Button.Activated:Connect(function()
			local party = myParty()
			if not t.Ok or (party and not t.Leader) then
				sfx("Error")
				wiggle(t.Button)
				return
			end
			if party then
				request:FireServer("SetWorld", t.World.Id)
			else
				if selectedWorld ~= t.World.Id then
					sfx("Tier_Common", { Speed = 0.9 + 0.05 * t.World.Order })
				end
				selectedWorld = t.World.Id
				continueRun = false
			end
			refresh()
		end)
	end
	freshBtn.Activated:Connect(function() continueRun = false; refresh() end)
	contBtn.Activated:Connect(function()
		if contBtn.Active then
			continueRun = true
			refresh()
		else
			sfx("Error")
		end
	end)
	local debounce = false
	local function once(fn)
		if debounce then return end
		debounce = true
		fn()
		task.delay(0.6, function() debounce = false end)
	end
	soloPlay.Activated:Connect(function()
		once(function()
			sfx("BuildOpen")
			sfx("PowerUp") -- + the Reward vibration (Data.Haptics.BySound)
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
