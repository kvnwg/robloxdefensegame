-- WaveGambleController: the GAMBLE chip (user request 2026-12-19, "allow them to gamble levels foward. they can jump
-- forward 5 levels, but if they lose they go back ten levels. and there's a 5 minute cooldown on the gamble";
-- docs/design-review/wave-gamble/PLAN.md). A slim sub-card under the wave card (HUD.TopStack), shown in a solo run's
-- break when the server would take a flip (Util.WaveGambleRules: the same rules Services.WaveGamble checks):
--   Ready     [coin] GAMBLE ............ [ +5  50/50  -10 ]   the stakes (clamped near the last wave)
--   Armed     the first tap: gold, "TAP AGAIN TO FLIP" over "50/50: +5 waves or -10 waves", a bar runs out over
--             GameConfig.WaveGamble.ConfirmSeconds; a second tap in that time flips (like SELL UNUSED)
--   Flipping  the coin is tossed and spins (a green +5 face, a red -10 face, a tick each half turn); the two outcome
--             lines light up in turn with it; it slows down and lands on the server's answer
--   Result    green "+5 WAVES" or red "-10 WAVES"; the wave card's number then counts to the new wave
--   Cooldown  grey, m:ss until the gamble is ready again (player attribute GambleReadyAt, server time); a tap shakes no
-- Hidden in the lobby, in co-op, during a wave, the augment pick and the First Round Buff hold, before FromWave, when
-- no wave is left to win, in the last LateSeconds of an AUTO WAVE countdown, and on touch while a menu is open.
-- While the coin is in the air the HUD keeps showing the old wave (player attribute WaveShown, read by HUDController
-- for WAVE N and START WAVE N), so the card doesn't give the result away before the coin lands.
-- No toasts or banners (D34): refusals shake the chip with the error sound. Server: Services.WaveGamble
-- (Remotes.WaveGamble). Tuning: Data.UI.WaveGamble; the rules: GameConfig.WaveGamble.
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
local F, M, X, W = CFG.Flip, CFG.Motion, CFG.Texts, CFG.Well
local C = UIKit.T.Color
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local MINUS = X.Minus or "-"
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

-- "1 wave", "5 waves" ("5 WAVES")
local function waves(n, upper)
	local s = n == 1 and "1 wave" or (n .. " waves")
	return upper and string.upper(s) or s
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

	---------------------------------------------------------------- the chip
	-- it waits in its own gui until the HUD's top-left stack exists (as WeatherController's hazard pill)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WaveGambleUI"
	gui.ResetOnSpawn = false
	gui.Parent = pg
	local holder = UIKit.new("Frame", {
		Name = "WaveGamble", LayoutOrder = CFG.LayoutOrder or 3, Size = UDim2.fromOffset(CFG.Width, CFG.Height),
		BackgroundTransparency = 1, Visible = false,
	}, gui)
	local inStack = false
	local pop = UIKit.new("UIScale", { Name = "Pop" }, holder) -- a cell of the stack's list: it grows from its centre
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

	-- charcoal like the wave card (nil), or a saturated bevelled colour (Armed gold, Result green / red)
	local function paint(color)
		if color then
			local lip = CFG.Lip or 0.16
			local top, dark = color:Lerp(WHITE, 0.22), color:Lerp(BLACK, 0.32)
			bevel.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.45, color),
				ColorSequenceKeypoint.new(1 - lip - 0.001, color), ColorSequenceKeypoint.new(1 - lip, dark),
				ColorSequenceKeypoint.new(1, dark),
			})
			bevel.Enabled = true
			body.BackgroundColor3 = WHITE
			body.BackgroundTransparency = 0
		else
			bevel.Enabled = false
			body.BackgroundColor3 = C.Panel
			body.BackgroundTransparency = CFG.Transparency
		end
	end

	-- the coin (built from frames: the icon set has no coin to flip). At rest a gold coin with a twinkling star; in the
	-- air a green +5 face and a red -10 face; grey while the gamble waits.
	local coinSlot = UIKit.new("Frame", {
		Name = "CoinSlot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, CFG.CoinX + CFG.Coin / 2, 0.5, 0), Size = UDim2.fromOffset(CFG.Coin, CFG.Coin), ZIndex = 6,
	}, body)
	local coin = UIKit.new("Frame", {
		Name = "Coin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CFG.Coin, CFG.Coin), BackgroundColor3 = C.Gold, BorderSizePixel = 0, ZIndex = 6,
	}, coinSlot)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, coin)
	UIKit.stroke(coin, 2, C.Ink)
	UIKit.new("UIGradient", { Name = "Shine", Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(196, 196, 196)) }, coin)
	local ring = UIKit.new("Frame", {
		Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.66, 0.66), BackgroundTransparency = 1, ZIndex = 7,
	}, coin)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	local ringStroke = UIKit.new("UIStroke", { Thickness = 1.5, Color = C.GoldDeep, Transparency = 0.3 }, ring)
	local star = UIKit.sparkle(coin, {
		Position = UDim2.fromScale(0.5, 0.5), Size = math.floor(CFG.Coin * 0.6), Color = WHITE, ZIndex = 8,
	})
	local face = UIKit.label(coin, {
		Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.56), Max = 22, Text = "", Visible = false, ZIndex = 8,
	})

	-- one line (Ready, Cooldown): the title, and the well at the right end
	local title = UIKit.label(body, {
		Name = "Title", Position = UDim2.fromOffset(CFG.TextX, 0),
		Size = UDim2.new(1, -(CFG.TextX + W.Width + W.Inset + 6), 1, 0), Max = CFG.TitleSize, Text = X.Title,
		TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = TEXT_Z,
	})
	local well = UIKit.new("Frame", {
		Name = "Well", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -W.Inset, 0.5, 0),
		Size = UDim2.new(0, W.Width, 1, -2 * W.Inset), BackgroundColor3 = C.Well, BorderSizePixel = 0, ZIndex = 3,
	}, body)
	UIKit.corner(well, UIKit.T.Radius.S)
	local stakes = UIKit.new("Frame", { Name = "Stakes", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, well)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, W.Gap), SortOrder = Enum.SortOrder.LayoutOrder,
	}, stakes)
	local function stakeLabel(name, order, size, color, small)
		return UIKit.label(stakes, {
			Name = name, LayoutOrder = order, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			TextScaled = false, TextSize = size, Max = size, TextColor3 = color, Body = small, ZIndex = TEXT_Z,
		})
	end
	local upText = stakeLabel("Up", 1, W.StakeSize, C.Green, false)
	local oddsText = stakeLabel("Odds", 2, W.OddsSize, C.TextFaint, true)
	local downText = stakeLabel("Down", 3, W.StakeSize, C.Red, false)
	local clock = UIKit.label(well, {
		Name = "Clock", Size = UDim2.fromScale(1, 1), TextScaled = false, TextSize = W.StakeSize, Max = W.StakeSize,
		TextColor3 = C.TextDim, Visible = false, ZIndex = TEXT_Z,
	})

	-- two lines (Armed: the ask and the stakes in words; Flipping: the two outcomes) and the result
	local function lineLabel(name, anchorY, y)
		return UIKit.label(body, {
			Name = name, AnchorPoint = Vector2.new(0, anchorY), Position = UDim2.new(0, CFG.TextX, 0.5, y),
			Size = UDim2.new(1, -(CFG.TextX + 8), 0, CFG.LineSize + 3), Max = CFG.LineSize, Text = "",
			TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = TEXT_Z,
		})
	end
	local line1 = lineLabel("Line1", 1, 0)
	local line2 = lineLabel("Line2", 0, 2)
	local big = UIKit.label(body, {
		Name = "Big", Position = UDim2.fromOffset(CFG.TextX, 0), Size = UDim2.new(1, -(CFG.TextX + 8), 1, -4),
		Max = CFG.BigSize, Text = "", TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = TEXT_Z,
	})
	local bigStroke = big:FindFirstChild("TextStroke")
	local function styleLine(l, size, font, color, stroke)
		l.FontFace = font
		l.TextColor3 = color
		l.TextTransparency = 0
		l.Size = UDim2.new(1, -(CFG.TextX + 8), 0, size + 3)
		local c = l:FindFirstChildOfClass("UITextSizeConstraint")
		if c then c.MaxTextSize = size end
		local st = l:FindFirstChild("TextStroke")
		if st then
			st.Enabled = stroke ~= nil
			if stroke then st.Color = stroke end
		end
	end

	-- the bar that runs out while the chip waits for the second tap
	local drain = UIKit.new("Frame", {
		Name = "Drain", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, CFG.Radius, 1, -3),
		Size = UDim2.new(1, -2 * CFG.Radius, 0, CFG.Drain), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.45,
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
	local state = "Hidden" -- Hidden | Ready | Armed | Flipping | Result | Cooldown
	local shown = false
	local popToken, flipToken, tickToken = 0, 0, 0
	local armedUntil = 0
	local spinConn = nil
	local shaking = false

	local function readyAt()
		return tonumber(player:GetAttribute("GambleReadyAt")) or 0
	end
	local function stakesNow()
		return Rules.Stakes(tonumber(runState:GetAttribute("Wave")) or 0)
	end
	local function tall(s)
		return s == "Armed" or s == "Flipping" or s == "Result"
	end
	local function setHeight(instant)
		for _, p in ipairs(pads) do p.Visible = onTouch() end
		local touch = onTouch()
		local h = tall(state) and (touch and CFG.TouchTallHeight or CFG.TallHeight) or (touch and CFG.TouchHeight or CFG.Height)
		local size = UDim2.fromOffset(CFG.Width, h)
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
	local function coinRest(grey)
		coin.Size = UDim2.fromOffset(CFG.Coin, CFG.Coin)
		coin.Position = UDim2.fromScale(0.5, 0.5)
		coin.BackgroundColor3 = grey and C.Neutral or C.Gold
		ringStroke.Color = grey and C.NeutralDeep or C.GoldDeep
		star.Visible = not grey
		face.Visible = false
	end
	local function stopSpin()
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
	end

	-- The HUD's wave number: held at the old wave while the coin is in the air (WaveShown), then counted to the new one.
	local function waveLabel()
		local hud = pg:FindFirstChild("HUD")
		local stack = hud and hud:FindFirstChild("TopStack")
		local card = stack and stack:FindFirstChild("TopPanel")
		local row = card and card:FindFirstChild("WaveRow")
		return row and row:FindFirstChild("WaveLabel")
	end
	local function releaseWave()
		tickToken += 1
		if player:GetAttribute("WaveShown") ~= nil then player:SetAttribute("WaveShown", nil) end
	end
	local function tickWave(from, to)
		tickToken += 1
		local token = tickToken
		local n = math.abs(to - from)
		local step = to > from and 1 or -1
		task.spawn(function()
			task.wait(M.TickDelay)
			for i = 1, n - 1 do
				if token ~= tickToken then return end
				-- START WAVE pressed while the coin was in the air: the wave is on, its real number shows at once
				if runState:GetAttribute("State") ~= "Intermission" then break end
				player:SetAttribute("WaveShown", from + step * i)
				task.wait(M.Tick / math.max(1, n))
			end
			if token ~= tickToken then return end
			player:SetAttribute("WaveShown", nil) -- the HUD shows RunState Wave: the new wave
			local l = waveLabel()
			if l then UIKit.punch(l, M.Punch, 0.3) end
		end)
	end

	local function armedText()
		local i = UserInputService.PreferredInput
		if i == Enum.PreferredInput.Touch then return X.Armed.Touch end
		if i == Enum.PreferredInput.Gamepad then return X.Armed.Gamepad end
		return X.Armed.Mouse
	end
	local function texts()
		local up, down = stakesNow()
		upText.Text = "+" .. up
		oddsText.Text = Rules.Odds()
		downText.Text = MINUS .. down
		if state == "Armed" then
			line1.Text = armedText()
			line2.Text = X.Line:format(Rules.Odds(), waves(up), MINUS, waves(down))
		elseif state == "Cooldown" then
			clock.Text = Rules.Clock(readyAt() - serverNow())
		end
	end

	-- the look of a state (Result: landed() fills it in)
	local function apply(s)
		state = s
		setHeight()
		local isTall = tall(s)
		title.Visible = not isTall
		well.Visible = not isTall
		line1.Visible = s == "Armed" or s == "Flipping"
		line2.Visible = s == "Armed" or s == "Flipping"
		big.Visible = s == "Result"
		drain.Visible = s == "Armed"
		if s ~= "Armed" and drainTween then
			drainTween:Cancel()
			drainTween = nil
		end
		if s == "Ready" or s == "Hidden" then
			paint(nil)
			coinRest(false)
			title.TextColor3 = C.Gold
			stakes.Visible, clock.Visible = true, false
		elseif s == "Cooldown" then
			paint(nil)
			coinRest(true)
			title.TextColor3 = C.TextFaint
			stakes.Visible, clock.Visible = false, true
		elseif s == "Armed" then
			paint(C.Gold)
			coinRest(false)
			styleLine(line1, CFG.LineSize, UIKit.Fonts.Display, WHITE, ink(C.Gold))
			styleLine(line2, CFG.SubSize, UIKit.Fonts.Body, C.Ink, nil)
		elseif s == "Flipping" then
			paint(nil)
			styleLine(line1, CFG.LineSize, UIKit.Fonts.Display, C.Green, C.Ink)
			styleLine(line2, CFG.LineSize, UIKit.Fonts.Display, C.Red, C.Ink)
		end
	end

	local evaluate -- (below)

	-- a flip the server refused, or no answer: the coin drops back, the chip shakes no
	local function refused()
		stopSpin()
		flipToken += 1
		releaseWave()
		apply("Ready")
		shake(M.Shake)
		sfx(CFG.Sounds.Deny)
		evaluate()
	end

	-- the run is gone mid-flip (lobby, game over): everything back at once
	local function abort()
		flipToken += 1
		stopSpin()
		releaseWave()
		apply("Hidden")
		setShown(false)
	end

	-- the coin at h half turns (even = the +5 face up), lifted by `lift` (0..1); returns whether +5 shows
	local function drawCoin(h, lift, up, down)
		local w = math.abs(math.cos(math.pi * h))
		local front = math.floor(h + 0.5) % 2 == 0
		local size = CFG.Coin * (1 + (F.Peak - 1) * lift)
		coin.Size = UDim2.fromOffset(math.max(2, size * w), size)
		coin.Position = UDim2.new(0.5, 0, 0.5, -F.Rise * lift)
		local col, deep = front and C.Green or C.Red, front and C.GreenDeep or C.RedDeep
		coin.BackgroundColor3 = col:Lerp(deep, (1 - w) * 0.6) -- darker as it turns edge-on
		ringStroke.Color = deep
		face.Text = front and ("+" .. up) or (MINUS .. down)
		face.Visible = w > F.FaceFrom
		line1.TextTransparency = front and 0 or F.Dim
		line2.TextTransparency = front and F.Dim or 0
		return front
	end

	local function resultText(res, up, down)
		local won = res.Won == true
		local shift = math.abs(math.floor(tonumber(res.Shift) or (won and up or -down)))
		return won and X.Win:format(waves(shift, true)) or X.Lose:format(MINUS, waves(shift, true)), shift
	end

	local function landed(res, from, up, down)
		stopSpin()
		local won = res.Won == true
		local text, shift = resultText(res, up, down)
		state = "Result"
		setHeight()
		title.Visible, well.Visible, line1.Visible, line2.Visible, drain.Visible = false, false, false, false, false
		-- the coin lands with a squash and shows the face it landed on
		local base = CFG.Coin
		coin.Position = UDim2.fromScale(0.5, 0.5)
		coin.Size = UDim2.fromOffset(base * F.Squash[1], base * F.Squash[2])
		TweenService:Create(coin, TweenInfo.new(F.SquashSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(base, base) }):Play()
		coin.BackgroundColor3 = won and C.Green or C.Red
		ringStroke.Color = won and C.GreenDeep or C.RedDeep
		face.Text = won and ("+" .. shift) or (MINUS .. shift)
		face.Visible = true
		-- the chip takes the result's colour, with the result in words
		local color = won and C.Green or C.Red
		paint(color)
		big.Text = text
		big.TextColor3 = WHITE
		if bigStroke then bigStroke.Color = ink(color) end
		big.Visible = true
		bump(1.08)
		if won then
			sfx(CFG.Sounds.Win)
		else
			sfx(CFG.Sounds.Lose)
			buzz(CFG.Haptics.Lose)
			shake(M.LossShake)
		end
		-- then the card's number counts to the new wave (the server's numbers)
		local to = tonumber(res.To) or (from + (won and shift or -shift))
		tickWave(tonumber(res.From) or from, to)
		local token = flipToken
		task.delay(M.Result, function()
			if token ~= flipToken or state ~= "Result" then return end
			apply("Ready")
			evaluate() -- the countdown (or hidden, if the wave has started)
		end)
	end

	local function flip()
		local remote = remotes:FindFirstChild("WaveGamble")
		if not remote or Rules.Why(Rules.Context(runState, #Players:GetPlayers(), serverNow())) then
			refused()
			return
		end
		flipToken += 1
		local token = flipToken
		local from = tonumber(runState:GetAttribute("Wave")) or 0
		local up, down = stakesNow()
		apply("Flipping")
		line1.Text = X.Win:format(waves(up, true))
		line2.Text = X.Lose:format(MINUS, waves(down, true))
		star.Visible = false
		player:SetAttribute("WaveShown", from) -- the card and START WAVE keep the old wave until the coin lands
		sfx(CFG.Sounds.Toss)
		buzz(CFG.Haptics.Toss)
		local answer = nil
		task.spawn(function()
			local ok, res = pcall(remote.InvokeServer, remote, "Flip")
			if token ~= flipToken then return end
			answer = (ok and type(res) == "table") and res or { Ok = false, Reason = "Error" }
		end)
		local t0 = os.clock()
		local land = nil -- { T, H, To, D }: the slow-down to the answer's face
		local lastFront = true
		stopSpin()
		spinConn = RunService.RenderStepped:Connect(function()
			if token ~= flipToken then
				stopSpin()
				return
			end
			local t = os.clock() - t0
			local h = F.Speed * t
			if not land then
				if answer and t >= F.MinSpin then
					if not answer.Ok then
						refused()
						return
					end
					-- slow down from full speed (quadratic ease-out, so the speed carries on smoothly) and stop on a
					-- whole half turn of the right face: even = +5 up (won), odd = -10 up
					local want = answer.Won and 0 or 1
					local stop = math.floor(h + F.Speed * F.Decel / 2)
					if stop % 2 ~= want then stop += 1 end
					if stop < h + 1 then stop += 2 end
					land = { T = t, H = h, To = stop, D = 2 * (stop - h) / F.Speed }
					-- the result's words go in now, while the label is hidden: a label shown in the same frame its
					-- text changes drew the old text for one frame (a loss showed the last win's "+5 WAVES" in red)
					big.Text = (resultText(answer, up, down))
				elseif t > F.MaxWait then
					refused()
					return
				end
			end
			local lift = t < F.Up and 1 - (1 - t / F.Up) ^ 2 or 1
			if land then
				local u = math.clamp((t - land.T) / land.D, 0, 1)
				h = land.H + (land.To - land.H) * (1 - (1 - u) ^ 2)
				local left = land.T + land.D - t
				if left < F.Drop then lift = math.min(lift, (math.max(0, left) / F.Drop) ^ 2) end
			end
			local front = drawCoin(h, lift, up, down)
			if front ~= lastFront then
				lastFront = front
				sfx(CFG.Sounds.Tick)
			end
			if land and t >= land.T + land.D then
				landed(answer, from, up, down)
			end
		end)
	end

	local function arm()
		apply("Armed")
		local seconds = tonumber(Rules.Config().ConfirmSeconds) or 4
		armedUntil = os.clock() + seconds
		texts()
		drain.Size = UDim2.new(1, -2 * CFG.Radius, 0, CFG.Drain)
		drainTween = TweenService:Create(drain, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, CFG.Drain) })
		drainTween:Play()
		bump(1.05)
	end

	evaluate = function()
		if state == "Flipping" or state == "Result" then
			-- a flip on its way plays out; it stops at once only when the run is gone
			local st = runState:GetAttribute("State")
			if runState:GetAttribute("Mode") ~= "Run" or (st ~= "Intermission" and st ~= "Wave") then abort() end
			return
		end
		local why = Rules.Why(Rules.Context(runState, #Players:GetPlayers(), serverNow()))
		if why or not inStack or (onTouch() and player:GetAttribute("MenuOpen") == true) then
			if state ~= "Hidden" then apply("Hidden") end
			setShown(false)
			return
		end
		local want
		if readyAt() > serverNow() then
			want = "Cooldown"
		elseif state == "Armed" and os.clock() <= armedUntil then
			want = "Armed"
		else
			want = "Ready"
		end
		if want ~= state then apply(want) end
		texts()
		setShown(true)
	end

	local function tap()
		UIKit.hideTooltip(body) -- (the hover tip would cover the armed chip's stakes line and the coin)
		if state == "Ready" then
			arm()
		elseif state == "Armed" then
			if os.clock() <= armedUntil then flip() else arm() end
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
			return X.TipCooldown:format(Rules.Clock(readyAt() - serverNow()))
		end
		local up, down = stakesNow()
		return X.Tip:format(Rules.Odds(), waves(up), waves(down), Rules.Clock(tonumber(Rules.Config().CooldownSeconds) or 300))
	end)

	---------------------------------------------------------------- wiring
	task.spawn(function()
		local stack = pg:WaitForChild("HUD"):WaitForChild("TopStack")
		holder.Parent = stack
		inStack = true
		evaluate()
	end)
	for _, name in ipairs({ "Mode", "State", "Wave", "IsCoop", "AugmentPick", "BuffHold", "NextWaveAt" }) do
		runState:GetAttributeChangedSignal(name):Connect(evaluate)
	end
	-- a wave that starts (or a run that ends) shows its real number at once, even mid-flip
	runState:GetAttributeChangedSignal("State"):Connect(function()
		if runState:GetAttribute("State") ~= "Intermission" then releaseWave() end
	end)
	for _, name in ipairs({ "GambleReadyAt", "MenuOpen" }) do
		player:GetAttributeChangedSignal(name):Connect(evaluate)
	end
	Players.PlayerAdded:Connect(evaluate)
	Players.PlayerRemoving:Connect(function() task.defer(evaluate) end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		setHeight(true)
		evaluate()
	end)
	-- the countdown, the end of the second-tap window and the AUTO WAVE countdown's last seconds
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
