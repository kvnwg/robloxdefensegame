-- WaveGambleController: the JUMP chip of the wave gamble (user requests 2026-12-19, "allow them to gamble levels foward.
-- they can jump forward 5 levels, but if they lose they go back ten levels. and there's a 5 minute cooldown on the
-- gamble", and 2026-12-31, "wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then
-- u go back 10."; docs/design-review/wave-gamble/PLAN.md). A slim sub-card under the wave card (HUD.TopStack), shown in
-- a solo run's break when the server would take a jump (Util.WaveGambleRules: the rules Services.WaveGamble checks):
--   Ready     [>>] JUMP TO WAVE 25 over "LOSE: BACK TO 10": the real numbers, also near the last wave
--   Armed     the first tap: gold, "TAP AGAIN TO JUMP" over the stakes, a bar runs out over GameConfig.WaveGamble.
--             ConfirmSeconds; a second tap in that time jumps (like SELL UNUSED)
--   On        the jump is on, in the break before the wave and in the wave: the chip folds into a small tag,
--             "LOSE: BACK TO 10". The wave card's number counts to the wave jumped to, START WAVE names it
--   Won       green "WAVE 25 BEATEN", the card washes green and its number punches
--   Lost      red "BACK TO WAVE 10", the mark turns round, the card washes red and its number counts back
--   Cooldown  one grey line with m:ss until the next jump (player attribute GambleReadyAt, server time); a tap shakes no
-- Hidden in the lobby, in co-op, in a wave that wasn't jumped to, during the augment pick and the First Round Buff hold,
-- before FromWave, too close to the last wave, in the last LateSeconds of an AUTO WAVE countdown, and on touch while a
-- menu is open.
-- The HUD's number is RunState's (WaveGambleRules.ShownWave); while this script counts it to another wave it holds the
-- player attribute WaveShown, which HUDController reads first.
-- No toasts or banners (D34): refusals shake the chip with the error sound. Server: Services.WaveGamble
-- (Remotes.WaveGamble; RunState Gamble*). Tuning: Data.UI.WaveGamble; the rules: GameConfig.WaveGamble.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Rules = require(ReplicatedStorage.Shared.Util.WaveGambleRules)
local UIKit = require(script.Parent.UIKit)

local WaveGambleController = {}

local player = Players.LocalPlayer
local CFG = UIData.WaveGamble
local M, X, K, TAG = CFG.Motion, CFG.Texts, CFG.Mark, CFG.Tag
local C = UIKit.T.Color
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local TEXT_Z = 4

local function sfx(name)
	if not name then return end
	local ok, A = pcall(require, script.Parent.AudioController)
	if ok and type(A) == "table" and A.Play then A.Play(name, {}) end
end

local function buzz(name)
	if not name then return end
	local ok, H = pcall(require, script.Parent.HapticController)
	if ok and type(H) == "table" and H.Play then H.Play(name) end
end

local function onTouch()
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function serverNow()
	return workspace:GetServerTimeNow()
end

-- a button's label stroke: its colour's dark shade (UIKit.button)
local function ink(color)
	return color:Lerp(BLACK, 0.62)
end

function WaveGambleController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local pg = player:WaitForChild("PlayerGui")
	player:SetAttribute("WaveShown", nil)

	local function num(name)
		return math.floor(tonumber(runState:GetAttribute(name)) or 0)
	end

	---------------------------------------------------------------- the chip
	-- it waits in its own gui until the HUD's top-left stack exists (as WeatherController's hazard pill)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WaveGambleUI"
	gui.ResetOnSpawn = false
	gui.Parent = pg
	local holder = UIKit.new("Frame", {
		Name = "WaveGamble", LayoutOrder = CFG.LayoutOrder or 4, Size = UDim2.fromOffset(CFG.Width, CFG.Height),
		BackgroundTransparency = 1, Visible = false,
	}, gui)
	local inStack = false
	local pop = UIKit.new("UIScale", { Name = "Pop" }, holder) -- a cell of the stack's list: it grows from its corner
	-- the shakes move this frame: the chip's button has press feedback, which re-anchors it (never move the button)
	local shaker = UIKit.new("Frame", { Name = "Shaker", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, holder)
	local body = UIKit.new("TextButton", {
		Name = "Body", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
		BackgroundColor3 = C.Panel, BackgroundTransparency = CFG.Transparency, ZIndex = 2,
	}, shaker)
	UIKit.corner(body, CFG.Radius)
	UIKit.stroke(body, CFG.Stroke, C.Ink)
	local bevel = UIKit.new("UIGradient", { Name = "Bevel", Rotation = 90, Enabled = false }, body)
	UIKit.checker(body, { Cell = 10, Color = WHITE, Transparency = CFG.Studs, Radius = CFG.Radius, ZIndex = 2 })
	UIKit.pressFx(body)

	-- a flat colour (nil), or bevelled with a darker lip
	local function bevelColor(color)
		local lip = CFG.Lip or 0.16
		local dark = color:Lerp(BLACK, 0.32)
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, color:Lerp(WHITE, 0.22)), ColorSequenceKeypoint.new(0.45, color),
			ColorSequenceKeypoint.new(1 - lip - 0.001, color), ColorSequenceKeypoint.new(1 - lip, dark),
			ColorSequenceKeypoint.new(1, dark),
		})
	end
	-- charcoal like the wave card (nil), or a saturated bevelled colour (Armed gold, won green, lost red)
	local function paint(color)
		bevel.Enabled = color ~= nil
		if color then bevel.Color = bevelColor(color) end
		body.BackgroundColor3 = color and WHITE or C.Panel
		body.BackgroundTransparency = color and 0 or CFG.Transparency
	end

	-- the skip mark (built from frames: the icon set has none): a small tile with two chevrons
	local mark = UIKit.new("Frame", {
		Name = "Mark", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, K.X, 0.5, 0),
		Size = UDim2.fromOffset(K.Size, K.Size), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5,
	}, body)
	UIKit.corner(mark, K.Radius)
	UIKit.stroke(mark, 2, C.Ink)
	local markBevel = UIKit.new("UIGradient", { Name = "Bevel", Rotation = 90 }, mark)
	local arrows = UIKit.new("Frame", {
		Name = "Arrows", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = 6,
	}, mark)
	local bars = {}
	for i = 0, 1 do
		local tip = 0.5 + K.Gap * (i - 0.5) + K.Bar * 0.3 -- each chevron's point, as a share of the tile
		local d = K.Bar * 0.3536 -- half a bar at 45 degrees, across and down
		for _, up in ipairs({ -1, 1 }) do
			local bar = UIKit.new("Frame", {
				Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(tip - d, 0.5 + up * d),
				Size = UDim2.fromScale(K.Bar + K.Thick * 0.5, K.Thick), Rotation = -45 * up, BorderSizePixel = 0, ZIndex = 6,
			}, arrows)
			UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
			table.insert(bars, bar)
		end
	end
	local function paintMark(color, arrowColor)
		markBevel.Color = bevelColor(color)
		for _, b in ipairs(bars) do b.BackgroundColor3 = arrowColor end
	end

	-- one or two lines beside the mark (place() lays them out for each state)
	local function text(name, size)
		return UIKit.label(body, {
			Name = name, AnchorPoint = Vector2.new(0, 0.5), Max = size, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = TEXT_Z,
		})
	end
	local line1 = text("Line1", CFG.TitleSize)
	local line2 = text("Line2", CFG.SubSize)
	line2.RichText = true
	local function place(l, size, x, y, right, color, stroke)
		l.Position = UDim2.new(0, x, 0.5, y)
		l.Size = UDim2.new(1, -(x + right), 0, size + 4)
		l.TextColor3 = color
		local c = l:FindFirstChildOfClass("UITextSizeConstraint")
		if c then c.MaxTextSize = size end
		local st = l:FindFirstChild("TextStroke")
		if st then st.Color = stroke or C.Ink end
	end
	local well = UIKit.new("Frame", {
		Name = "Well", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -CFG.Clock.Inset, 0.5, 0),
		Size = UDim2.new(0, CFG.Clock.Width, 1, -2 * CFG.Clock.Inset), BackgroundColor3 = C.Well, BorderSizePixel = 0, ZIndex = 3,
	}, body)
	UIKit.corner(well, UIKit.T.Radius.S)
	local clock = UIKit.label(well, {
		Name = "Clock", Size = UDim2.fromScale(1, 1), TextScaled = false, TextSize = CFG.Clock.TextSize, Max = CFG.Clock.TextSize,
		TextColor3 = C.TextDim, ZIndex = TEXT_Z,
	})

	-- the bar that runs out while the chip waits for the second tap
	local drain = UIKit.new("Frame", {
		Name = "Drain", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, CFG.Radius, 1, -2),
		Size = UDim2.new(1, -2 * CFG.Radius, 0, CFG.Drain), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.35,
		BorderSizePixel = 0, Visible = false, ZIndex = 5,
	}, body)
	UIKit.corner(drain, CFG.Drain)
	local drainTween = nil

	-- touch: the tap target reaches into the stack's gaps above and below (44 px at the smallest HUD scale)
	local function hitPad(name, anchorY, y)
		return UIKit.new("TextButton", {
			Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, anchorY),
			Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, CFG.HitPad), Visible = false, ZIndex = 2,
		}, shaker)
	end
	local pads = { hitPad("PadTop", 1, 0), hitPad("PadBottom", 0, 1) }

	---------------------------------------------------------------- states
	local state = "Hidden" -- Hidden | Ready | Armed | Asking | On | Won | Lost | Cooldown
	local shown = false
	local popToken, askToken, countToken = 0, 0, 0
	local armedUntil, momentUntil = 0, 0
	local jumpWave = 0 -- the wave jumped to, kept for the moment after it (RunState GambleWave is 0 by then)
	local shaking = false
	local TAGS = { On = true, Won = true, Lost = true }

	local function readyAt()
		return tonumber(player:GetAttribute("GambleReadyAt")) or 0
	end
	local function setSize(instant)
		local touch = onTouch()
		for _, p in ipairs(pads) do p.Visible = touch and (state == "Ready" or state == "Armed") end
		local w, h = CFG.Width, touch and CFG.TouchHeight or CFG.Height
		if TAGS[state] then
			w, h = TAG.Width, touch and TAG.TouchHeight or TAG.Height
		elseif state == "Cooldown" then
			h = touch and CFG.TouchWaitHeight or CFG.WaitHeight
		end
		local size = UDim2.fromOffset(w, h)
		if holder.Size == size then return end
		if instant or not shown then
			holder.Size = size
		else
			TweenService:Create(holder, TweenInfo.new(M.Grow, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size }):Play()
		end
	end
	local function setShown(on)
		if on == shown then return end
		shown = on
		popToken += 1
		local token = popToken
		if on then
			holder.Visible = true
			pop.Scale = 0.35
			TweenService:Create(pop, TweenInfo.new(M.In, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			TweenService:Create(pop, TweenInfo.new(M.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.4 }):Play()
			task.delay(M.Out, function()
				if token == popToken and not shown then holder.Visible = false end
			end)
		end
	end
	local function bump(scale)
		if not shown then return end
		pop.Scale = scale
		TweenService:Create(pop, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local function shake(list)
		if shaking then return end
		shaking = true
		task.spawn(function()
			for _, x in ipairs(list) do
				TweenService:Create(shaker, TweenInfo.new(0.045, Enum.EasingStyle.Sine), { Position = UDim2.fromOffset(x, 0) }):Play()
				task.wait(0.045)
			end
			shaker.Position = UDim2.new()
			shaking = false
		end)
	end

	---------------------------------------------------------------- the wave card
	local function waveCard()
		local hud = pg:FindFirstChild("HUD")
		local stack = hud and hud:FindFirstChild("TopStack")
		return stack and stack:FindFirstChild("TopPanel")
	end
	local function releaseWave()
		countToken += 1
		if player:GetAttribute("WaveShown") ~= nil then player:SetAttribute("WaveShown", nil) end
	end
	-- The card's number counts from one wave to another, then shows RunState's again and punches. A wave that starts
	-- meanwhile shows its real number at once (the State listener below).
	local function countWave(from, to)
		countToken += 1
		local token = countToken
		local n = math.abs(to - from)
		local step = to > from and 1 or -1
		player:SetAttribute("WaveShown", from)
		task.spawn(function()
			task.wait(M.CountDelay)
			for i = 1, n - 1 do
				if token ~= countToken then return end
				player:SetAttribute("WaveShown", from + step * i)
				task.wait(M.Count / math.max(1, n))
			end
			if token ~= countToken then return end
			player:SetAttribute("WaveShown", nil)
			local card = waveCard()
			local row = card and card:FindFirstChild("WaveRow")
			local l = row and row:FindFirstChild("WaveLabel")
			if l then UIKit.punch(l, M.Punch, 0.3) end
		end)
	end
	-- won or lost: the card itself takes the colour for a moment. Its background is tinted (nothing lies over the
	-- number and the health), and a line just inside its edge glows a little longer (the card clips what is outside it).
	local washTween = nil
	local function washCard(color)
		local card = waveCard()
		if not card then return end
		local old = card:FindFirstChild("JumpEdge")
		if old then old:Destroy() end
		if washTween then washTween:Cancel() end
		card.BackgroundColor3 = color:Lerp(C.Panel, CFG.Wash.Mix)
		washTween = TweenService:Create(card, TweenInfo.new(CFG.Wash.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ BackgroundColor3 = C.Panel })
		washTween:Play()
		local e = CFG.Wash.Edge
		local edge = UIKit.new("Frame", {
			Name = "JumpEdge", Position = UDim2.fromOffset(e, e), Size = UDim2.new(1, -2 * e, 1, -2 * e), BackgroundTransparency = 1,
			Active = false, ZIndex = 2,
		}, card)
		UIKit.corner(edge, UIData.Hud.WaveCard.Radius - e)
		local line = UIKit.stroke(edge, e, color)
		TweenService:Create(line, TweenInfo.new(CFG.Wash.EdgeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Transparency = 1 }):Play()
		task.delay(CFG.Wash.EdgeSeconds, function() edge:Destroy() end)
	end

	---------------------------------------------------------------- the look of a state
	local BACK_HEX = CFG.Back:ToHex()
	local function loseText(back)
		return ('%s<font color="#%s">%s</font>'):format(X.Lose, BACK_HEX, X.Back:format(back))
	end
	local function armedText()
		local i = UserInputService.PreferredInput
		if i == Enum.PreferredInput.Touch then return X.Armed.Touch end
		if i == Enum.PreferredInput.Gamepad then return X.Armed.Gamepad end
		return X.Armed.Mouse
	end
	local function texts()
		if state == "Ready" or state == "Armed" or state == "Asking" then
			local to, back = Rules.Stakes(num("Wave"))
			if state == "Ready" then
				line1.Text, line2.Text = X.Ready:format(to), loseText(back)
			else
				line1.Text, line2.Text = armedText(), X.ArmedLose:format(to, back)
			end
		elseif state == "On" then
			line2.Text = loseText(num("GambleBack"))
		elseif state == "Won" then
			line1.Text = X.Won:format(jumpWave)
		elseif state == "Lost" then
			line1.Text = X.Lost:format(num("GambleBack"))
		elseif state == "Cooldown" then
			line1.Text = X.Wait
			clock.Text = Rules.Clock(readyAt() - serverNow())
		end
	end

	-- A line that comes back waits a frame: Roblox draws a label whose text changes in the frame it is shown with its
	-- old text (seen in Studio 2026-12-31: a loss showed the last win's words for one frame).
	local function show(l, on)
		l:SetAttribute("Wanted", on)
		if not on then
			l.Visible = false
		elseif not l.Visible then
			task.spawn(function()
				RunService.Heartbeat:Wait()
				l.Visible = l:GetAttribute("Wanted") == true
			end)
		end
	end

	local function apply(s)
		state = s
		setSize()
		local tag = TAGS[s] == true
		local size = tag and TAG.Mark or K.Size
		if s == "Cooldown" then size = TAG.Mark end
		mark.Size = UDim2.fromOffset(size, size)
		mark.Position = UDim2.new(0, tag and TAG.MarkX or K.X, 0.5, 0)
		if s ~= "Lost" then arrows.Rotation = 0 end
		well.Visible = s == "Cooldown"
		show(line1, s ~= "On")
		show(line2, s == "On" or s == "Ready" or s == "Armed" or s == "Asking")
		drain.Visible = s == "Armed"
		if s ~= "Armed" and drainTween then
			drainTween:Cancel()
			drainTween = nil
		end
		if s == "Ready" or s == "Hidden" then
			paint(nil)
			paintMark(C.Gold, C.Ink)
			place(line1, CFG.TitleSize, CFG.TextX, -7, 8, C.Gold)
			place(line2, CFG.SubSize, CFG.TextX, 10, 8, C.TextDim)
		elseif s == "Armed" or s == "Asking" then
			paint(C.Gold)
			paintMark(C.Ink, C.Gold)
			place(line1, CFG.TitleSize, CFG.TextX, -8, 8, WHITE, ink(C.Gold))
			place(line2, CFG.SubSize, CFG.TextX, 8, 8, WHITE, ink(C.Gold))
		elseif s == "Cooldown" then
			paint(nil)
			paintMark(C.Neutral, C.Well)
			place(line1, CFG.WaitSize, CFG.TextX - 6, 0, CFG.Clock.Width + 12, C.TextFaint)
		elseif s == "On" then
			paint(nil)
			paintMark(C.Gold, C.Ink)
			place(line2, TAG.TextSize, TAG.TextX, 0, 8, WHITE)
		else -- Won, Lost
			local color = s == "Won" and C.Green or C.Red
			paint(color)
			paintMark(C.Ink, WHITE)
			place(line1, TAG.TextSize, TAG.TextX, -1, 8, WHITE, ink(color))
		end
		texts()
	end

	local evaluate -- (below)

	-- the server refused, or didn't answer: the chip shakes no
	local function refused()
		askToken += 1
		if state == "Asking" then apply("Ready") end
		shake(M.Shake)
		sfx(CFG.Sounds.Deny)
		evaluate()
	end

	local function ask()
		local remote = remotes:FindFirstChild("WaveGamble")
		apply("Asking")
		if not remote or Rules.Why(Rules.Context(runState, #Players:GetPlayers(), serverNow())) then
			refused()
			return
		end
		askToken += 1
		local token = askToken
		task.spawn(function()
			local ok, res = pcall(remote.InvokeServer, remote, "Jump")
			if token ~= askToken then return end
			if not (ok and type(res) == "table" and res.Ok) then refused() end
			-- (taken: RunState GambleStep "Jumped" does the rest)
		end)
		task.delay(CFG.MaxWait, function()
			if token == askToken and state == "Asking" then refused() end
		end)
	end

	local function arm()
		apply("Armed")
		local seconds = tonumber(Rules.Config().ConfirmSeconds) or 4
		armedUntil = os.clock() + seconds
		drain.Size = UDim2.new(1, -2 * CFG.Radius, 0, CFG.Drain)
		drainTween = TweenService:Create(drain, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, CFG.Drain) })
		drainTween:Play()
		bump(1.05)
	end

	evaluate = function()
		local st = runState:GetAttribute("State")
		local inRun = runState:GetAttribute("Mode") == "Run" and (st == "Intermission" or st == "Wave")
		local want
		if not inRun or not inStack or (onTouch() and player:GetAttribute("MenuOpen") == true) then
			want = "Hidden"
		elseif (state == "Won" or state == "Lost") and os.clock() < momentUntil then
			want = state
		elseif num("GambleWave") > 0 then
			want = "On"
		elseif Rules.Why(Rules.Context(runState, #Players:GetPlayers(), serverNow())) then
			want = "Hidden"
		elseif state == "Asking" then
			want = "Asking"
		elseif readyAt() > serverNow() then
			want = "Cooldown"
		elseif state == "Armed" and os.clock() <= armedUntil then
			want = "Armed"
		else
			want = "Ready"
		end
		if not inRun then releaseWave() end
		-- (hiding keeps the last look while the chip tucks away)
		if want == "Hidden" then
			state = "Hidden"
			setShown(false)
			return
		end
		if want ~= state then apply(want) else texts() end
		setShown(true)
	end

	-- what the server says happened (RunState GambleStep; GambleAt changes with every step)
	local function onStep()
		local step = runState:GetAttribute("GambleStep")
		askToken += 1 -- (an answer still on its way has nothing left to say)
		if step == "Jumped" then
			jumpWave = num("GambleWave")
			evaluate()
			countWave(num("Wave"), jumpWave)
			bump(1.08)
			sfx(CFG.Sounds.Jump)
			buzz(CFG.Haptics.Jump)
		elseif (step == "Beat" or step == "Lost") and jumpWave > 0 then
			local won = step == "Beat"
			local back = num("GambleBack")
			momentUntil = os.clock() + (won and M.Won or M.Lost)
			if inStack then apply(won and "Won" or "Lost") end
			evaluate()
			bump(1.1)
			washCard(won and C.Green or C.Red)
			if won then
				releaseWave()
				local card = waveCard()
				local row = card and card:FindFirstChild("WaveRow")
				local l = row and row:FindFirstChild("WaveLabel")
				if l then UIKit.punch(l, M.Punch, 0.3) end
				sfx(CFG.Sounds.Win)
			else
				countWave(jumpWave, back)
				TweenService:Create(arrows, TweenInfo.new(M.Turn, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 180 }):Play()
				shake(M.LossShake)
				sfx(CFG.Sounds.Lose)
				buzz(CFG.Haptics.Lose)
			end
			jumpWave = 0
		else
			jumpWave = 0
			evaluate()
		end
	end

	local function tap()
		UIKit.hideTooltip(body) -- (the hover tip would cover the armed chip's stakes line)
		if state == "Ready" then
			arm()
		elseif state == "Armed" then
			if os.clock() <= armedUntil then ask() else arm() end
		elseif state == "Cooldown" then
			shake(M.Shake)
			sfx(CFG.Sounds.Deny)
		end
	end
	body.Activated:Connect(tap)
	for _, p in ipairs(pads) do
		p.Activated:Connect(function()
			local sc = body:FindFirstChild("PressScale")
			if sc then
				sc.Scale = 0.94
				TweenService:Create(sc, UIKit.T.Motion.Release, { Scale = 1 }):Play()
			end
			tap()
		end)
	end
	UIKit.tooltip(body, function()
		if state == "Cooldown" then
			return X.TipWait:format(Rules.Clock(readyAt() - serverNow()))
		elseif state == "On" then
			return X.TipOn:format(num("GambleWave"), num("GambleBack"))
		end
		local to, back = Rules.Stakes(num("Wave"))
		return X.Tip:format(to, back, Rules.Clock(tonumber(Rules.Config().CooldownSeconds) or 300))
	end)

	---------------------------------------------------------------- wiring
	jumpWave = num("GambleWave")
	task.spawn(function()
		local stack = pg:WaitForChild("HUD"):WaitForChild("TopStack")
		holder.Parent = stack
		inStack = true
		evaluate()
	end)
	for _, name in ipairs({ "Mode", "State", "Wave", "IsCoop", "AugmentPick", "BuffHold", "NextWaveAt", "GambleWave", "GambleHold" }) do
		runState:GetAttributeChangedSignal(name):Connect(function()
			-- a jump that has just been won or lost: onStep (GambleAt, written last) shows how, not the bare break
			if state == "On" and num("GambleWave") == 0 and jumpWave > 0 then return end
			evaluate()
		end)
	end
	runState:GetAttributeChangedSignal("GambleAt"):Connect(onStep)
	-- a wave that starts (or a run that ends) shows its real number at once, also in the middle of a count
	runState:GetAttributeChangedSignal("State"):Connect(function()
		if runState:GetAttribute("State") ~= "Intermission" then releaseWave() end
	end)
	for _, name in ipairs({ "GambleReadyAt", "MenuOpen" }) do
		player:GetAttributeChangedSignal(name):Connect(evaluate)
	end
	Players.PlayerAdded:Connect(evaluate)
	Players.PlayerRemoving:Connect(function() task.defer(evaluate) end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		setSize(true)
		evaluate()
	end)
	-- the countdown, the end of the second-tap window and of the won / lost moment, the AUTO WAVE countdown's last seconds
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		evaluate()
	end)
	apply("Hidden")
	evaluate()
end

return WaveGambleController
