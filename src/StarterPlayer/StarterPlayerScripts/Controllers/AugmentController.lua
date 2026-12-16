-- Augment picker (after every boss wave) and the strip of owned augments under the wave card.
-- The server decides everything; this only shows AugmentOffer and fires AugmentPick.
-- Look (UI theme, feel pass F4): a charcoal window with the Augments header and a countdown, one card per offer with
-- a band in its group's colour (Data.Augments.Groups), a glossy icon breaking out of the band, the name, the effect
-- and a PICK button. Picking outlines the card in gold with a check and dims the others; the window then closes.
-- Tunables in Data.UI.Augments.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Augments = require(ReplicatedStorage.Shared.Data.Augments)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Audio = require(ReplicatedStorage.Shared.Data.Audio)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local AugmentController = {}

local CFG = UIData.Augments
local T = UIKit.T
local C = T.Color
local INK = C.Ink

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

local FALLBACK_GROUP = { Name = "", Color = Color3.fromRGB(150, 70, 230) }
local function groupOf(def)
	return (def and Augments.Groups and Augments.Groups[def.Group or ""]) or FALLBACK_GROUP
end
local function deep(c, f) return c:Lerp(Color3.new(0, 0, 0), f or 0.58) end
local function light(c, f) return c:Lerp(Color3.new(1, 1, 1), f or 0.3) end

local function audio()
	return require(script.Parent.AudioController)
end

-- Gold disc with a white check (two rounded bars), like the PLAY menu's picked world.
local function checkBadge(parent, size, z)
	local badge = UIKit.new("Frame", {
		Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.Gold,
		BorderSizePixel = 0, ZIndex = z, Visible = false,
	}, parent)
	UIKit.corner(badge, size)
	UIKit.new("UIStroke", { Thickness = 2.5, Color = INK }, badge)
	UIKit.lip(badge, 0.22)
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

-- Small dark pill with white text (group name, "OWNED x2").
local function tagPill(parent, text, props)
	local f = UIKit.new("Frame", {
		Name = props.Name or "Tag", AnchorPoint = props.AnchorPoint, Position = props.Position,
		Size = UDim2.fromOffset(0, props.Height or 20), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = INK, BackgroundTransparency = props.Transparency or 0.25, BorderSizePixel = 0, ZIndex = props.ZIndex,
	}, parent)
	UIKit.corner(f, 99)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, f)
	UIKit.new("TextLabel", {
		Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		FontFace = UIKit.Fonts.Bold, Text = text, TextSize = props.TextSize or 12, TextColor3 = props.Color or Color3.new(1, 1, 1),
		ZIndex = props.ZIndex,
	}, f)
	return f
end

function AugmentController:Start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local offerRemote = remotes:WaitForChild("AugmentOffer")
	local pickRemote = remotes:WaitForChild("AugmentPick")
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = UIKit.gui("AugmentUI")
	-- full-bleed dim over the top bar and the notch; above the roll slot (RevealUI 20) like the other menus
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 24

	local function owned()
		local counts = {}
		for _, e in ipairs(parse(player:GetAttribute("Augments"))) do
			counts[e.Id] = (counts[e.Id] or 0) + e.Count
		end
		return counts
	end

	---------------------------------------------------------------- picker window
	local overlay = UIKit.new("Frame", {
		Name = "Overlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = CFG.DimTransparency, Visible = false, Active = true,
	}, gui)
	-- the safe area inside the full-bleed dim (keeps the window clear of the notch)
	local safe = UIKit.new("Frame", { Name = "Safe", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, overlay)
	local box = UIKit.panel(safe, {
		Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2, Active = true,
	})
	local shadow = UIKit.shadow(box, UIData.Theme.Window.ShadowOffset, UIData.Theme.Window.Radius + 2)
	shadow.BackgroundTransparency = UIData.Theme.Window.ShadowTransparency
	local headerBar, headerTitle = PanelKit.header(box, {
		Title = "CHOOSE AN AUGMENT", Icon = "Augment", Color = "Augments", OnClose = false,
	})
	-- countdown pill at the right end of the header
	local timerPill = UIKit.new("Frame", {
		Name = "Timer", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, -1), Size = UDim2.fromOffset(74, 34),
		BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = headerBar.ZIndex + 4,
	}, headerBar)
	UIKit.corner(timerPill, 99)
	local timerText = UIKit.label(timerPill, {
		Name = "Text", Text = "30s", Size = UDim2.fromScale(1, 1), Max = 22, ZIndex = timerPill.ZIndex + 1,
	})
	local timerScale = UIKit.new("UIScale", {}, timerPill)
	UIKit.growFx(timerPill, timerScale)
	headerTitle.Size = UDim2.new(headerTitle.Size.X.Scale, headerTitle.Size.X.Offset - 90, headerTitle.Size.Y.Scale, headerTitle.Size.Y.Offset)

	local sub = UIKit.label(box, {
		Name = "Subtitle", Text = "Boss defeated! Pick one bonus for the rest of the run.", TextColor3 = C.TextDim,
		Max = 17, Body = true, NoStroke = true, ZIndex = 3,
	})
	local barBack = UIKit.new("Frame", {
		Name = "TimeBar", BackgroundColor3 = C.Well, BorderSizePixel = 0, ZIndex = 3,
	}, box)
	UIKit.corner(barBack, 99)
	UIKit.new("UIStroke", { Thickness = 2, Color = INK }, barBack)
	local barFill = UIKit.new("Frame", {
		Name = "Fill", BackgroundColor3 = C.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4,
	}, barBack)
	UIKit.corner(barFill, 99)
	UIKit.lip(barFill, 0.3)

	local cards = UIKit.new("Frame", { Name = "Cards", BackgroundTransparency = 1, ZIndex = 3 }, box)
	local cardLayout = UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, CFG.CardGap), FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	}, cards)

	local compact = false
	local headerH = 56
	local cardSizers = {} -- functions that resize one card's contents
	local function layout()
		local vp = gui.AbsoluteSize
		if vp.X < 2 then return end
		compact = vp.Y < CFG.CompactBelow
		local pad = compact and 8 or 16
		local w = math.min(vp.X - (compact and 24 or 48), CFG.Width)
		local h = math.min(vp.Y - (compact and 16 or 40), CFG.Height)
		box.Size = UDim2.fromOffset(w, h)
		-- header height follows the window (PanelKit.header was built at 56)
		headerH = compact and 46 or 56
		headerBar.Size = UDim2.new(1, 0, 0, headerH)
		sub.Visible = not compact
		local y = headerH + (compact and 6 or 10)
		if not compact then
			sub.Position = UDim2.fromOffset(pad, y)
			sub.Size = UDim2.new(1, -pad * 2, 0, 20)
			y += 26
		end
		barBack.Position = UDim2.fromOffset(pad, y)
		barBack.Size = UDim2.new(1, -pad * 2, 0, compact and 8 or 10)
		y += (compact and 8 or 10) + (compact and 10 or 14)
		-- cards: the icons break out of the bands' tops, so leave room above them
		local n = 0
		for _, c in ipairs(cards:GetChildren()) do
			if c:IsA("GuiButton") then n += 1 end
		end
		n = math.max(n, 1)
		local cardsH = h - y - pad
		local iconRoom = math.floor(cardsH * CFG.BandShare * CFG.IconShare * 0.28)
		cards.Position = UDim2.fromOffset(pad, y + iconRoom)
		cards.Size = UDim2.new(1, -pad * 2, 0, cardsH - iconRoom)
		local cw = math.floor((w - pad * 2 - CFG.CardGap * (n - 1)) / n)
		local ch = cardsH - iconRoom
		for _, c in ipairs(cards:GetChildren()) do
			if c:IsA("GuiButton") then
				c.Size = UDim2.fromOffset(cw, ch)
			end
		end
		for _, fn in pairs(cardSizers) do fn(compact, cw, ch) end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local picked, deadline, total = nil, 0, 1
	local closeToken = 0
	local lastTick = -1

	local function clearCards()
		table.clear(cardSizers)
		for _, c in ipairs(cards:GetChildren()) do
			if c:IsA("GuiButton") then c:Destroy() end
		end
	end

	local function hide()
		closeToken += 1
		local token = closeToken
		if not overlay.Visible then
			clearCards()
			picked = nil
			return
		end
		UIKit.popOut(box, function()
			if token ~= closeToken then return end
			overlay.Visible = false
			clearCards()
			picked = nil
		end)
	end

	local function buildCard(id, i, have)
		local def = Augments.ById[id] or { Name = tostring(id), Description = "" }
		local grp = groupOf(def)
		local gc = grp.Color
		local card = UIKit.new("TextButton", {
			Name = "Card_" .. tostring(id), Text = "", AutoButtonColor = false, LayoutOrder = i,
			BackgroundColor3 = UIData.Theme.Row.Color, BorderSizePixel = 0, ZIndex = 3,
		}, cards)
		UIKit.new("UIScale", { Name = "PressScale" }, card) -- first UIScale, so pressFx keeps working next to the entrance one
		UIKit.corner(card, 12)
		local stroke = UIKit.new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		UIKit.checker(card, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = UIData.Theme.Row.Checker, Radius = 12, ZIndex = 3 })

		-- colour band with checker and a dark lip
		local band = UIKit.new("Frame", {
			Name = "Band", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, CFG.BandShare, 0), ZIndex = 4,
		}, card)
		UIKit.corner(band, 12)
		UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, light(gc, 0.3)), ColorSequenceKeypoint.new(0.6, gc), ColorSequenceKeypoint.new(1, gc),
		}) }, band)
		UIKit.new("Frame", {
			Name = "Square", BackgroundColor3 = gc, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), ZIndex = 4,
		}, band)
		UIKit.checker(band, { Cell = 11, Color = Color3.new(1, 1, 1), Transparency = 0.86, Radius = 12, ZIndex = 5 })
		UIKit.new("Frame", {
			Name = "Lip", BackgroundColor3 = deep(gc), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 4), ZIndex = 6,
		}, band)
		-- soft glow behind the icon: stacked faint discs (like the roll slot's bloom), kept inside the band
		local glowClip = UIKit.new("Frame", {
			Name = "GlowClip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -4), ClipsDescendants = true, ZIndex = 6,
		}, band)
		local glow = UIKit.new("Frame", {
			Name = "Glow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.5, 1.5), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 6,
		}, glowClip)
		for r = 1, 5 do
			local k = r / 5
			local d = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k),
				BackgroundColor3 = light(gc, 0.7), BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 6,
			}, glow)
			UIKit.corner(d, 999)
		end
		local icon = UIKit.glossIcon(band, def.Icon or "Augment", {
			Name = "AugIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34),
			Size = UDim2.fromScale(CFG.IconShare, CFG.IconShare), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 7,
			GhostTransparency = 0.55,
		})
		local groupTag = grp.Name ~= "" and tagPill(band, grp.Name, {
			Name = "Group", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -10), ZIndex = 8, TextSize = 11,
		}) or nil
		local n = have[id] or 0
		if n > 0 then
			tagPill(band, "OWNED x" .. n, {
				Name = "Owned", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -10), ZIndex = 8, TextSize = 11,
				Color = C.Gold,
			})
		end

		local nameL = UIKit.label(card, {
			Name = "AugName", Text = string.upper(def.Name), Max = 24, ZIndex = 5,
		})
		local ns = nameL:FindFirstChild("TextStroke")
		if ns then ns.Color = INK; ns.Thickness = 2.5; ns.Transparency = 0 end
		local descL = UIKit.label(card, {
			Name = "Desc", Text = def.Description or "", TextWrapped = true, TextColor3 = C.TextDim, Max = 19,
			Body = true, NoStroke = true, ZIndex = 5,
		})
		local pickBtn = UIKit.button(card, {
			Name = "Pick", Text = "PICK", BackgroundColor3 = gc, Max = 22, ZIndex = 5,
			AnchorPoint = Vector2.new(0.5, 1),
		})
		local check, checkScale = checkBadge(card, 40, 12)
		check.Position = UDim2.new(1, -6, 0, 6)
		local dimmer = UIKit.new("Frame", {
			Name = "Dim", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = 11, Active = false,
		}, card)
		UIKit.corner(dimmer, 12)

		cardSizers[card] = function(isCompact, cw, h)
			if not h or h < 2 then return end
			local p = isCompact and 8 or 12
			local bandH = math.floor(h * CFG.BandShare)
			local btnH = isCompact and 36 or 44
			local nameH = isCompact and 22 or 28
			-- one text size for every card (scaled text would shrink each long line on its own)
			nameL.TextScaled = false
			nameL.TextSize = isCompact and CFG.NameSize[2] or CFG.NameSize[1]
			descL.TextScaled = false
			descL.TextSize = isCompact and CFG.DescSize[2] or CFG.DescSize[1]
			local nameY = bandH + (isCompact and 6 or 10)
			nameL.Position = UDim2.fromOffset(p, nameY)
			nameL.Size = UDim2.new(1, -p * 2, 0, nameH)
			descL.Position = UDim2.fromOffset(p + 2, nameY + nameH + 4)
			descL.Size = UDim2.new(1, -p * 2 - 4, 0, math.max(16, h - (nameY + nameH + 4) - btnH - p - 6))
			pickBtn.Position = UDim2.new(0.5, 0, 1, -p)
			pickBtn.Size = UDim2.new(1, -p * 2, 0, btnH)
			if groupTag then groupTag.Visible = cw >= 150 end
		end

		local function choose()
			if picked or not overlay.Visible then return end
			picked = id
			pickRemote:FireServer(id)
			audio().Play("AugmentPick")
			local others = (runState:GetAttribute("PlayersInRun") or 1) > 1
			sub.Text = others and "Waiting for the other players..." or "Picked!"
			sub.TextColor3 = others and C.TextDim or C.Gold
			for _, c in ipairs(cards:GetChildren()) do
				if c:IsA("GuiButton") then
					local mine = c == card
					local st = c:FindFirstChildOfClass("UIStroke")
					local d = c:FindFirstChild("Dim")
					local ps = c:FindFirstChild("PressScale")
					if mine then
						if st then st.Color = C.Gold; st.Thickness = 4 end
					else
						if d then TweenService:Create(d, TweenInfo.new(0.18), { BackgroundTransparency = 0.45 }):Play() end
						if ps then TweenService:Create(ps, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Scale = 0.94 }):Play() end
					end
					local b = c:FindFirstChild("Pick")
					if b then b.Active = false; b.AutoButtonColor = false end
				end
			end
			pickBtn.Text = "PICKED"
			pickBtn.BackgroundColor3 = C.Gold
			check.Visible = true
			checkScale.Scale = 0.2
			TweenService:Create(checkScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			UIKit.punch(card, 1.07, 0.3)
		end
		card.Activated:Connect(choose)
		pickBtn.Activated:Connect(choose)
		UIKit.pressFx(card)
		card.MouseEnter:Connect(function()
			if not picked then stroke.Color = light(gc, 0.15) end
		end)
		card.MouseLeave:Connect(function()
			if not picked then stroke.Color = INK end
		end)
		-- entrance: rise and scale in one after the other
		local enter = UIKit.new("UIScale", { Name = "EnterScale", Scale = 0.6 }, card)
		card.Visible = false
		task.delay((i - 1) * CFG.Stagger, function()
			if not card.Parent then return end
			card.Visible = true
			TweenService:Create(enter, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			icon.Rotation = -14
			TweenService:Create(icon, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		end)
		-- the icon bobs gently while the window is open
		local phase = i * 1.3
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if not card.Parent then conn:Disconnect() return end
			local t = os.clock() + phase
			icon.Position = UDim2.new(0.5, 0, 0.34, math.sin(t * 2.2) * 3)
		end)
		return card
	end

	local function openOverlay(ids, dl)
		closeToken += 1
		clearCards()
		picked = nil
		lastTick = -1
		sub.Text = "Boss defeated! Pick one bonus for the rest of the run."
		sub.TextColor3 = C.TextDim
		local now = workspace:GetServerTimeNow()
		deadline = tonumber(dl) or now
		total = math.max(deadline - now, 1)
		local have = owned()
		for i, id in ipairs(ids) do
			buildCard(id, i, have)
		end
		overlay.Visible = true
		layout()
		task.defer(layout) -- card sizes are known after one frame
		UIKit.popIn(box)
	end

	offerRemote.OnClientEvent:Connect(function(ids, dl)
		if type(ids) == "table" and #ids > 0 then
			openOverlay(ids, dl)
		elseif picked and overlay.Visible then
			-- let the pick land before the window goes
			local token = closeToken
			task.delay(CFG.HoldSeconds, function()
				if token == closeToken then hide() end
			end)
		else
			hide()
		end
	end)
	UIKit.trackMenu(overlay, gui)

	---------------------------------------------------------------- countdown
	RunService.Heartbeat:Connect(function()
		if not overlay.Visible then return end
		local left = deadline - workspace:GetServerTimeNow()
		barFill.Size = UDim2.fromScale(math.clamp(left / total, 0, 1), 1)
		local warn = left < CFG.WarnBelow
		barFill.BackgroundColor3 = warn and C.Red or C.Gold
		local secs = math.max(0, math.ceil(left))
		timerText.Text = secs .. "s"
		timerText.TextColor3 = warn and Color3.fromRGB(255, 120, 120) or Color3.new(1, 1, 1)
		if warn and not picked and secs ~= lastTick and secs > 0 then
			lastTick = secs
			audio().CountdownTick(secs, Audio.Countdown and Audio.Countdown.AugmentLast or 5)
			timerScale.Scale = 1.18
			TweenService:Create(timerScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		-- Safety: the server ended the pause but the close event was missed.
		if runState:GetAttribute("AugmentPick") == false and left < -2 then
			hide()
		end
	end)

	---------------------------------------------------------------- owned augments strip (under the wave card)
	local S = CFG.Strip
	local strip = UIKit.new("TextButton", {
		Name = "AugmentStrip", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(0, S.Height),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = UIData.Theme.Window.Color, BorderSizePixel = 0,
		Visible = false, LayoutOrder = 4,
	}, gui)
	UIKit.new("UIScale", { Name = "PressScale" }, strip)
	UIKit.corner(strip, 10)
	UIKit.new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, strip)
	UIKit.checker(strip, { Cell = 9, Color = Color3.new(1, 1, 1), Transparency = 0.95, Radius = 10 })
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }, strip)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4),
	}, strip)
	local stripTitle = UIKit.label(strip, {
		Name = "Title", Text = "AUGMENTS", Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = 13, LayoutOrder = 0, TextColor3 = Color3.fromRGB(205, 160, 255),
	})
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 4) }, stripTitle)
	UIKit.pressFx(strip)
	UIKit.tooltip(strip, "Augments you picked this run (tap for details)")

	local list = UIKit.panel(gui, { -- moves into the strip's ScreenGui with it
		Name = "AugmentList", Size = UDim2.fromOffset(S.ListWidth, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 5,
	})
	UIKit.autoPop(list)
	UIKit.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, list)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
	}, list)

	-- the strip lives in the HUD's top-left stack, under the wave card and START WAVE (falls back to this gui)
	local stackScale
	task.spawn(function()
		local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD", 30)
		local stack = hud and hud:WaitForChild("TopStack", 30)
		if stack then
			strip.Parent = stack
			list.Parent = hud
			stackScale = stack:FindFirstChild("HudScale")
		else
			strip.Position = UDim2.fromOffset(180, 140)
		end
	end)
	-- the list drops down under the strip (same ScreenGui, so absolute positions line up)
	local function placeList()
		local p, s = strip.AbsolutePosition, strip.AbsoluteSize
		local pa = list.Parent and list.Parent:IsA("GuiBase2d") and list.Parent.AbsolutePosition or Vector2.zero
		list.Position = UDim2.fromOffset(p.X - pa.X, p.Y - pa.Y + s.Y + 6)
		list.Size = UDim2.fromOffset(math.floor(S.ListWidth * (stackScale and stackScale.Scale or 1)), 0)
	end

	local function refreshStrip()
		local entries = parse(player:GetAttribute("Augments"))
		strip.Visible = #entries > 0
		if #entries == 0 then list.Visible = false end
		for _, c in ipairs(strip:GetChildren()) do
			if c:IsA("GuiObject") and c ~= stripTitle then c:Destroy() end
		end
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		for i, e in ipairs(entries) do
			local def = Augments.ById[e.Id]
			local gc = groupOf(def).Color
			if i <= S.MaxIcons then
				local slot = UIKit.new("Frame", {
					Name = "Aug_" .. e.Id, Size = UDim2.fromOffset(S.Icon, S.Icon), BackgroundColor3 = gc, BorderSizePixel = 0, LayoutOrder = i,
				}, strip)
				UIKit.corner(slot, 7)
				UIKit.new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, slot)
				UIKit.lip(slot, 0.2)
				UIKit.icon(slot, def and def.Icon or "Augment", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12), ZIndex = slot.ZIndex + 2,
				})
				if e.Count > 1 then
					local cnt = UIKit.label(slot, {
						Name = "Count", Text = "x" .. e.Count, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 5, 1, 4),
						Size = UDim2.fromOffset(22, 13), Max = 13, ZIndex = slot.ZIndex + 3,
					})
					local cs = cnt:FindFirstChild("TextStroke")
					if cs then cs.Color = INK; cs.Thickness = 2; cs.Transparency = 0 end
				end
			elseif i == S.MaxIcons + 1 then
				UIKit.label(strip, {
					Name = "More", Text = "+" .. (#entries - S.MaxIcons), Size = UDim2.fromOffset(26, 18), Max = 14, LayoutOrder = 99,
				})
			end
			-- list row
			local row = PanelKit.row(list, 48, i)
			row.Size = UDim2.new(1, 0, 0, 48)
			local ic = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = gc, BorderSizePixel = 0, ZIndex = 3,
			}, row)
			UIKit.corner(ic, 8)
			UIKit.new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ic)
			UIKit.lip(ic, 0.2)
			UIKit.icon(ic, def and def.Icon or "Augment", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), ZIndex = 5,
			})
			UIKit.label(row, {
				Text = (def and def.Name or e.Id) .. (e.Count > 1 and ("  x" .. e.Count) or ""), TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(48, 5), Size = UDim2.new(1, -54, 0, 18), Max = 16, ZIndex = 3,
			})
			UIKit.label(row, {
				Text = def and def.Description or "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.TextDim,
				Position = UDim2.fromOffset(48, 24), Size = UDim2.new(1, -54, 0, 18), Max = 12, Body = true, NoStroke = true, ZIndex = 3,
			})
		end
	end
	strip.Activated:Connect(function()
		placeList()
		list.Visible = not list.Visible
	end)
	strip:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if list.Visible then placeList() end
	end)
	player:GetAttributeChangedSignal("Augments"):Connect(function()
		local before = #strip:GetChildren()
		refreshStrip()
		if strip.Visible and #strip:GetChildren() ~= before then UIKit.punch(strip, 1.12, 0.3) end
	end)
	refreshStrip()
end

return AugmentController
