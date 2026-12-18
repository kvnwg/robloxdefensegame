-- NotifyController: toasts (Luxury pass 4). Stacked top-right under the Roblox top bar, slide in from the
-- right, auto-dismiss, icon + color by kind, tap to dismiss, at most Data.UI.Toasts.Max on screen.
--   NotifyController.Toast(text, kind?, opts?)   local toast. kind = a key of Data.UI.Toasts.Kinds
--     (info, success, error, cash, coins, index, checkpoint, trophy, rebirth, gold).
--     opts = { Seconds, Sound = true (error buzz for local errors; server Notify errors are already
--     voiced by AudioController) }
-- Server Notify texts are mapped to kinds by Data.UI.Toasts.Patterns ("+N Coins" -> coins, ...).
-- No toasts for collection progress (new Index entries, quests, achievements, titles, skins; user request 2026-12-17).
-- No toasts at all since 2026-12-18 (user: "no more notifications taht pop up. we'll do all that stuff when we make thje
-- tutorial so they understand"): Data.UI.Toasts.Enabled = false drops every toast unless opts.Force (Studio prints
-- each one held back), and other players' big pulls are a line in the chat (Data.UI.Toasts.ChatPulls).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local UIKit = require(script.Parent.UIKit)

local NotifyController = {}

local T = UIData.Toasts
local holder, holderScale
local toasts = {} -- newest first: { Frame, Slot, H, Dying, Text, Kind, Opts, Reply }
local pending = {} -- toasts asked for before Start built the holder
local held = {} -- toasts waiting for the open menu under the stack to close: { text, kind, opts, at }, oldest first
local lastTap = -math.huge -- the player's last click or tap (a toast right after it answers it)

-- An open menu lies under the toast stack (on phones the windows fill the screen; on desktop they sit in the
-- middle, clear of the stack). Then toasts wait until it closes, so none covers its buttons (day BRIEF Part 8:
-- roll toasts sat over the Nonstop price button for seconds), except one that answers your own tap.
local function menuUnder()
	if not holder or not holder.Parent then return false end
	local hx0 = holder.AbsolutePosition.X
	local hx1 = hx0 + holder.AbsoluteSize.X
	local hy0 = holder.AbsolutePosition.Y
	local hy1 = hy0 + (T.Height or 44) * 3 * (holderScale and holderScale.Scale or 1)
	for _, f in ipairs(UIKit.shownMenus()) do
		local p, z = f.AbsolutePosition, f.AbsoluteSize
		if p.X < hx1 and p.X + z.X > hx0 and p.Y < hy1 and p.Y + z.Y > hy0 then
			return true
		end
	end
	return false
end
local function isReply()
	return os.clock() - lastTap <= (T.MenuReplySeconds or 1.5)
end
local function hold(text, kind, opts)
	table.insert(held, { text, kind, opts, os.clock() })
	while #held > (T.HeldMax or 3) do
		table.remove(held, 1)
	end
end

local function maxToasts()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1000, 800)
	return vp.Y < (T.SmallScreenHeight or 500) and (T.MaxSmallScreen or 3) or (T.Max or 4)
end

-- Re-stack: newest at the top, older ones slide down.
local function layout()
	local y = 0
	for _, e in ipairs(toasts) do
		if not e.Dying then
			TweenService:Create(e.Slot, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(0, y),
			}):Play()
			y += e.H + (T.Gap or 6)
		end
	end
end

local function dismiss(e)
	if e.Dying then return end
	e.Dying = true
	local tw = TweenService:Create(e.Frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(1, 40, 0, 0),
	})
	tw.Completed:Once(function()
		e.Slot:Destroy()
	end)
	tw:Play()
	for i, x in ipairs(toasts) do
		if x == e then
			table.remove(toasts, i)
			break
		end
	end
	layout()
end

-- Studio: say which toasts and banners were held back (no pop-ups, Data.UI.Toasts.Enabled), once per LogEvery s each
local heldLog = {}
function NotifyController.LogHeld(what, text)
	if not RunService:IsStudio() then return end
	text = tostring(text)
	local now = os.clock()
	if now - (heldLog[text] or -math.huge) < (T.LogEvery or 5) then return end
	heldLog[text] = now
	print(("[Toasts] held back (no pop-ups) %s: %s"):format(what, text))
end

-- A system line in the chat (TextChatService only). Returns true if it was shown.
local function chatLine(text, color)
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then return false end
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if not general then return false end
	local safe = tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	local hex = typeof(color) == "Color3" and color:ToHex() or "FFCC40"
	return (pcall(function()
		general:DisplaySystemMessage(('<font color="#%s"><b>%s</b></font>'):format(hex, safe))
	end))
end

function NotifyController.Toast(text, kind, opts)
	opts = opts or {}
	if T.Enabled == false and not opts.Force then
		NotifyController.LogHeld("toast", text)
		return
	end
	if not holder then
		table.insert(pending, { text, kind, opts })
		return
	end
	local reply = isReply()
	if not reply and menuUnder() then
		hold(text, kind, opts)
		return
	end
	local look = T.Kinds[kind] or T.Kinds.info
	local gold = look.Gold == true
	local color = look.Color
	local h = gold and (T.GoldHeight or 52) or (T.Height or 44)

	-- slot (stack position) holds the sliding card
	local slot = UIKit.new("Frame", {
		Name = "ToastSlot", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, 0),
	}, holder)
	local card = UIKit.new("TextButton", {
		Name = "Toast", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(1, 40, 0, 0), BackgroundColor3 = UIKit.T.Color.Panel, BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
	}, slot)
	UIKit.corner(card, UIKit.T.Radius.M)
	UIKit.stroke(card, UIKit.T.Stroke.Outline, gold and UIKit.T.Color.Gold or UIKit.T.Color.Ink)
	-- thin colour strip on the left edge + icon on a raised well
	local strip = UIKit.new("Frame", {
		Name = "Strip", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 6), Size = UDim2.new(0, 3, 1, -12),
	}, card)
	UIKit.corner(strip, 2)
	local accent = UIKit.new("Frame", {
		Name = "Accent", BackgroundColor3 = UIKit.T.Color.Raised, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(h - 14, h - 14),
	}, card)
	UIKit.corner(accent, UIKit.T.Radius.S)
	UIKit.icon(accent, look.Icon or "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8),
	})
	UIKit.label(card, {
		Name = "Text", Text = tostring(text), TextColor3 = gold and UIKit.T.Color.Gold or UIKit.T.Color.Text,
		Position = UDim2.new(0, h + 4, 0, 6), Size = UDim2.new(1, -h - 14, 1, -12), Max = gold and 16 or 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Body = true, NoStroke = true,
	})
	-- countdown line along the bottom
	local life = opts.Seconds or (gold and T.GoldSeconds) or (kind == "error" and T.ErrorSeconds) or T.Seconds or 3
	local timer = UIKit.new("Frame", {
		Name = "Timer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, h + 4, 1, -4), Size = UDim2.new(1, -h - 14, 0, 2),
		BackgroundColor3 = color, BackgroundTransparency = 0.45, BorderSizePixel = 0,
	}, card)
	UIKit.corner(timer, 2)

	local e = { Frame = card, Slot = slot, H = h, Text = text, Kind = kind, Opts = opts, Reply = reply }
	table.insert(toasts, 1, e)
	-- too many: drop the oldest
	local limit = maxToasts()
	local alive = {}
	for _, x in ipairs(toasts) do
		if not x.Dying then table.insert(alive, x) end
	end
	for i = #alive, limit + 1, -1 do
		dismiss(alive[i])
	end
	layout()
	TweenService:Create(card, TweenInfo.new(T.SlideSeconds or 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0, 0),
	}):Play()
	TweenService:Create(timer, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
	if gold then
		UIKit.punch(card, 1.08, 0.3)
	end
	card.Activated:Connect(function()
		dismiss(e)
	end)
	if opts.Sound and kind == "error" then
		local ok, Audio = pcall(require, script.Parent.AudioController)
		if ok and Audio.Play then Audio.Play("Error") end
	end
	task.delay(life, function()
		dismiss(e)
	end)
end

local function kindFor(text, kind)
	for _, p in ipairs(T.Patterns or {}) do
		if string.find(text, p[1]) then
			return p[2]
		end
	end
	if kind == "bad" or kind == "warn" then return "error" end
	return (T.Kinds[kind] and kind) or "info"
end

function NotifyController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = UIKit.gui("NotifyUI")
	local player = Players.LocalPlayer

	holder = UIKit.new("Frame", {
		Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(T.RightClear or 10), 0, 8),
		Size = UDim2.fromOffset(T.Width or 300, 260), BackgroundTransparency = 1,
	}, gui)
	holderScale = UIKit.new("UIScale", { Name = "FitScale" }, holder)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		holderScale.Scale = UIKit.hudScale(vp)
		-- never wider than ~45% of a narrow phone screen
		holder.Size = UDim2.fromOffset(math.min(T.Width or 300, vp.X * 0.45 / holderScale.Scale), 260)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	-- the boss name card (BannerController) is a 3 s moment: the stack hides while it is up
	local function bossCard()
		holder.Visible = not player:GetAttribute("BossCardUp")
	end
	player:GetAttributeChangedSignal("BossCardUp"):Connect(bossCard)
	bossCard()

	-- Keep the stack clear of the roll result slot: on phones the slot is pushed right of the wave card and
	-- shares the top right with the toasts, so the stack drops just below the slot's name and tier lines.
	-- The slot's last home is remembered for SlotMemory seconds (it hides between results); while it is
	-- zoomed to the middle for a rare pull the stack stays where it is.
	local baseY, curY, lastSlotSeen = 8, 8, -math.huge
	-- Menu close buttons (every themed window's X is a button named Close): while a menu is open the stack drops
	-- below any X it would cover. On phones it sat on the windows' X, and a tap there dismissed a toast instead.
	local closers = {}
	local function track(d)
		if d.Name == "Close" and d:IsA("GuiButton") then closers[d] = true end
	end
	for _, d in ipairs(player.PlayerGui:GetDescendants()) do track(d) end
	player.PlayerGui.DescendantAdded:Connect(track)
	local function shown(g)
		local x = g
		while x and x:IsA("GuiObject") do
			if not x.Visible then return false end
			x = x.Parent
		end
		return x ~= nil and x:IsA("LayerCollector") and x.Enabled
	end
	task.spawn(function()
		while holder.Parent do
			task.wait(0.25)
			local rg = player.PlayerGui:FindFirstChild("RevealUI")
			local a = rg and rg:FindFirstChild("RollSlot")
			local vp = workspace.CurrentCamera.ViewportSize
			local want = baseY
			local hold = false
			if a then
				local w = a.AbsoluteSize.X
				if a.Visible and a.AbsolutePosition.Y + w / 2 > vp.Y * 0.35 then
					hold = true -- zoomed to the middle (rare pull)
				elseif a.Visible then
					lastSlotSeen = os.clock()
				end
				if not hold and os.clock() - lastSlotSeen < (T.SlotMemory or 4) then
					local cx = a.AbsolutePosition.X + w / 2
					local half = w * (T.SlotHalfWidth or 1.1)
					local bottom = a.AbsolutePosition.Y + w
					local tl = a:FindFirstChild("TierLine", true)
					if tl and tl:IsA("GuiObject") then
						bottom = math.max(bottom, tl.AbsolutePosition.Y + tl.AbsoluteSize.Y)
					end
					local hx0 = holder.AbsolutePosition.X
					local hit = cx - half < hx0 + holder.AbsoluteSize.X and cx + half > hx0
					-- Double Roll's second item beside the slot (RevealController twinCard) counts as part of it
					local twin = a:FindFirstChild("Twin", true)
					if twin and twin:IsA("GuiObject") and twin.Visible then
						local tx0, tx1 = twin.AbsolutePosition.X, twin.AbsolutePosition.X + twin.AbsoluteSize.X
						local tb = twin.AbsolutePosition.Y + twin.AbsoluteSize.Y
						for _, n in ipairs({ "ItemName", "TierLine" }) do
							local l = twin:FindFirstChild(n)
							if l and l:IsA("GuiObject") then
								tx0, tx1 = math.min(tx0, l.AbsolutePosition.X), math.max(tx1, l.AbsolutePosition.X + l.AbsoluteSize.X)
								tb = math.max(tb, l.AbsolutePosition.Y + l.AbsoluteSize.Y)
							end
						end
						if tx0 < hx0 + holder.AbsoluteSize.X and tx1 > hx0 then
							hit = true
							bottom = math.max(bottom, tb)
						end
					end
					if hit then
						local origin = holder.AbsolutePosition.Y - holder.Position.Y.Offset
						want = math.max(baseY, bottom + (T.SlotGap or 8) - origin)
					end
				end
			end
			-- HUD pieces tagged "ToastAvoid" (the First Round Buff counter, RollGateController): the stack drops below the
			-- ones it would cover
			for _, g in ipairs(CollectionService:GetTagged("ToastAvoid")) do
				if g:IsA("GuiObject") and g:IsDescendantOf(player.PlayerGui) and shown(g) then
					local hx0, hx1 = holder.AbsolutePosition.X, holder.AbsolutePosition.X + holder.AbsoluteSize.X
					if g.AbsolutePosition.X + g.AbsoluteSize.X > hx0 and g.AbsolutePosition.X < hx1 then
						local origin = holder.AbsolutePosition.Y - holder.Position.Y.Offset
						want = math.max(want, g.AbsolutePosition.Y + g.AbsoluteSize.Y + (T.SlotGap or 8) - origin)
					end
				end
			end
			if player:GetAttribute("MenuOpen") then
				local hx0, hx1 = holder.AbsolutePosition.X, holder.AbsolutePosition.X + holder.AbsoluteSize.X
				local origin = holder.AbsolutePosition.Y - holder.Position.Y.Offset
				for b in pairs(closers) do
					if not b.Parent then
						closers[b] = nil
					elseif b:FindFirstAncestorOfClass("ScreenGui") ~= gui and shown(b) then
						local bx0, bx1 = b.AbsolutePosition.X, b.AbsolutePosition.X + b.AbsoluteSize.X
						if bx1 > hx0 and bx0 < hx1 then
							want = math.max(want, b.AbsolutePosition.Y + b.AbsoluteSize.Y + (T.SlotGap or 8) - origin)
						end
					end
				end
			end
			if not hold and math.abs(want - curY) > 2 then
				curY = want
				TweenService:Create(holder, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(1, -(T.RightClear or 10), 0, want),
				}):Play()
			end
		end
	end)

	for _, p in ipairs(pending) do
		NotifyController.Toast(p[1], p[2], p[3])
	end
	table.clear(pending)

	-- Toasts and open menus (see menuUnder): clicks and taps mark replies; when a menu comes up under the stack the
	-- toasts on screen (not replies) wait with the new ones; when it goes they come back, oldest first
	UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
			lastTap = os.clock()
		end
	end)
	local under = false
	task.spawn(function()
		while holder.Parent do
			task.wait(0.2)
			local now = menuUnder()
			if now and not under then
				for i = #toasts, 1, -1 do
					local e = toasts[i]
					if not e.Dying and not e.Reply then
						hold(e.Text, e.Kind, e.Opts)
						dismiss(e)
					end
				end
			elseif not now and under and #held > 0 then
				local out = held
				held = {}
				for _, h in ipairs(out) do
					if os.clock() - h[4] <= (T.HeldMaxAge or 30) then
						NotifyController.Toast(h[1], h[2], h[3])
						task.wait(0.12)
					end
				end
			end
			under = now
		end
	end)

	remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text, kind)
		text = tostring(text)
		NotifyController.Toast(text, kindFor(text, kind))
	end)

	-- No "+1 Index entry!" toast any more (user request 2026-12-17, "no random popups for index entries or anything of
	-- that nature"): new entries just appear in the Index.

	remotes:WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "BigPull" or type(payload) ~= "table" then
			return
		end
		local text = tostring(payload.PlayerName) .. " rolled " .. tostring(payload.ItemName)
		if payload.Mutation then
			text = tostring(payload.PlayerName) .. " rolled " .. tostring(payload.Mutation) .. " " .. tostring(payload.ItemName)
		end
		-- the item's own odds at no Luck (user request 2026-12-16); older servers only send EffectiveOdds
		text ..= " (" .. NumberFormat.Odds(tonumber(payload.Chance) or tonumber(payload.EffectiveOdds) or 1) .. ")!"
		if payload.Scope == "global" then
			text = "[GLOBAL] " .. text
		end
		-- a line in the chat, not a pop-up (user 2026-12-18); the toast only if the chat can't show it and toasts are on
		if T.ChatPulls ~= false and chatLine(text, T.ChatPullColor) then
			return
		end
		NotifyController.Toast(text, "gold")
	end)
end

return NotifyController
