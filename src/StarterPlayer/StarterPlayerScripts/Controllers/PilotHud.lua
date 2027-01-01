-- PilotHud: what you see while you pilot a turret its own way (docs/design-review/piloting/PLAN.md "On screen"). Controllers.PilotKit runs it;
-- sizes in Data.Piloting.Hud, every part from the UIKit tokens. The middle of the screen stays free: that is where the crowd is.
--   * Bottom middle, over the roll bar: a slim pill with the multiplier (1.5x to 2.25x) and a bar of how good you are; under it the keys
--     in a word each ("MOUSE STEER", "CLICK BURST", "E GET OFF"), which dim after a moment and come back bright when you do nothing.
--     In a break SPACE START WAVE is one of them (the mouse is locked).
--   * Beside the turret a short word when something went well or wrong ("GOLDEN!", "BURNT").
--   * Phones: a gold round button bottom left with the way's word, GET OFF where the jump button is, "DRAG STEER" as the only key.
--   * Two buttons (Act.Pilot.Keys.Left, Right): one round button for each thumb, GET OFF over the right one; anywhere on that half works.
--   * Ways with something to keep in balance: a slim upright meter beside what you aim at (Meter), gold where it should be.
--   * While a menu is open a Modal button frees the mouse.
-- PUBLIC: Build(handlers), Show(P, jump), Hide(), Step(skill, playing, dt), Word(text, color, big), Label(text, tap), Press(down), Hints(), Place(), Visibility()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Cfg = require(RS.Shared.Data.Piloting)
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.UIKit)
local ManningHud = require(script.Parent.ManningHud)

local PilotHud = {}

local player = Players.LocalPlayer
local H = Cfg.Hud
local C = UIKit.T.Color
local ui = nil       -- the parts (Build)
local handlers = {}  -- Down(input), GetOff(), BreakWaiting() -> bool
local shown = nil    -- { P = Act.Pilot, Jump } while you pilot
local hintToken, wordToken = 0, 0

local function isTouch() return UIS.PreferredInput == Enum.PreferredInput.Touch end
local function isPad() return UIS.PreferredInput == Enum.PreferredInput.Gamepad end
local function menuOpen() return player:GetAttribute("MenuOpen") == true end

---------------------------------------------------------------- where things are
-- over the roll bar (it can move, and slides away behind a menu)
function PilotHud.Place()
	if not ui then return end
	local vp = ui.Gui.AbsoluteSize
	local s = UIKit.hudScale(vp)
	ui.Scale.Scale = s
	ui.WordScale.Scale = s
	ui.MeterScale.Scale = s
	local bottom = math.min(ManningHud.BarTop(), vp.Y) - (isTouch() and H.GapPhone or H.Gap) * s
	if ui.WordAt then return end -- (a word that hangs over something in the world: Follow has it)
	if ui.Bottom ~= bottom then
		ui.Bottom = bottom
		ui.Dock.Position = UDim2.new(0.5, 0, 0, bottom)
		-- its words: where this way has room for them
		local at = shown and shown.P.Word or H.WordAt
		ui.WordHolder.Position = UDim2.fromScale(at.X, at.Y)
	end
end

-- where the gauge begins, pixels from the top (PilotKit keeps the turret over it)
function PilotHud.Top(): number?
	return ui and ui.Bottom and ui.Bottom - (H.Height + H.KeysGap + H.Key) * ui.Scale.Scale
end

local function layoutTouch()
	local vp = ui.Gui.AbsoluteSize
	local s = UIKit.hudScale(vp)
	local jc, js = ManningHud.JumpSpot(vp, shown and shown.Jump)
	local off = math.max(H.GetOff * s, math.min(js.X, js.Y), UIKit.T.Touch)
	ui.OffHolder.Size = UDim2.fromOffset(off, off)
	ui.OffHolder.Position = UDim2.fromOffset(jc.X, jc.Y)
	-- the way's button: the mirror of it on the left, kept on screen
	local size, margin = H.Button * s, H.Margin * s
	ui.ActHolder.Size = UDim2.fromOffset(size, size)
	ui.ActHolder.Position = UDim2.fromOffset(math.max(vp.X - jc.X, margin + size / 2), math.min(jc.Y, vp.Y - margin - size / 2))
	if shown and shown.P.Keys.Left then -- (the other one is where jump is, GET OFF over it, out of a hasty thumb's way)
		local x, y = vp.X - ui.ActHolder.Position.X.Offset, ui.ActHolder.Position.Y.Offset
		ui.TwoHolder.Size, ui.TwoHolder.Position = ui.ActHolder.Size, UDim2.fromOffset(x, y)
		ui.OffHolder.Position = UDim2.fromOffset(x, y - size / 2 - H.OffGap * s - off / 2)
	end
end

---------------------------------------------------------------- the keys
local function hintAlpha(a: number, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, o in ipairs(ui.HintItems) do
		if o:IsA("TextLabel") then
			TweenService:Create(o, info, o.BackgroundTransparency < 1 and { TextTransparency = a, BackgroundTransparency = a } or { TextTransparency = a }):Play()
			-- the dark outline fades half as much, so the words stay readable over snow and sand
			for _, st in ipairs(o:GetChildren()) do
				if st:IsA("UIStroke") then TweenService:Create(st, info, { Transparency = a * 0.5 }):Play() end
			end
		elseif o:IsA("ImageLabel") then
			TweenService:Create(o, info, { ImageTransparency = a }):Play()
		end
	end
end

function PilotHud.Hints()
	if not ui or not shown then return end
	for _, o in ipairs(ui.HintItems) do o:Destroy() end
	table.clear(ui.HintItems)
	hintToken += 1
	local n = 0
	local function add(class, props)
		n += 1
		props.Name, props.LayoutOrder = "Key" .. n, n
		local o = UIKit.new(class, props, ui.Hints)
		table.insert(ui.HintItems, o)
		return o
	end
	-- gold: what you play with; dark: the way out and the next wave
	local function key(text, gold)
		local k = add("TextLabel", {
			BackgroundColor3 = gold and C.Gold or C.Raised, BorderSizePixel = 0, Size = UDim2.fromOffset(H.Key, H.Key), AutomaticSize = Enum.AutomaticSize.X,
			FontFace = UIKit.Fonts.Display, TextSize = math.floor(H.Key * 0.5), TextColor3 = gold and C.Ink or C.Text, Text = text,
		})
		UIKit.corner(k, UIKit.T.Radius.S)
		UIKit.stroke(k, 2, C.Ink)
		UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, k)
	end
	local function image(keyCode)
		add("ImageLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(H.Key, H.Key), Image = UIS:GetImageForKeyCode(keyCode), ScaleType = Enum.ScaleType.Fit,
		})
	end
	local function word(text)
		local l = add("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(0, H.Key), AutomaticSize = Enum.AutomaticSize.X, FontFace = UIKit.Fonts.Bold,
			TextSize = H.Text, TextColor3 = C.Text, Text = text,
		})
		UIKit.new("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = C.Ink, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round,
		}, l)
		add("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(H.KeyGap - 6, 1) })
	end
	local K = shown.P.Keys
	local waiting = handlers.BreakWaiting and handlers.BreakWaiting()
	if K.Left then
		if isTouch() then
			key("TAP", true)
			word(K.Two)
			return
		end
		if isPad() then
			image(Enum.KeyCode.ButtonL2)
			image(Enum.KeyCode.ButtonR2)
			word(K.Two)
			if waiting then
				image(Enum.KeyCode.ButtonY)
				word("START WAVE")
			end
			image(Enum.KeyCode.ButtonX)
		else
			key("LEFT CLICK", true)
			key("RIGHT CLICK", true)
			word(K.Two)
			if waiting then
				key("SPACE")
				word("START WAVE")
			end
			key("E")
		end
		word(shown.Off)
		return
	end
	if isTouch() then
		key("DRAG", true)
		word(K.Move)
		return
	end
	if isPad() then
		image(Enum.KeyCode.Thumbstick1)
		word(K.Move)
		if K.Button then
			image(Enum.KeyCode.ButtonR2)
			word(shown.Tap == "Up" and "LET GO: " .. shown.Label or K.Hold and not shown.Tap and "HOLD: " .. shown.Label or shown.Label)
		end
		if waiting then
			image(Enum.KeyCode.ButtonY)
			word("START WAVE")
		end
		image(Enum.KeyCode.ButtonX)
		word(shown.Off)
		return
	end
	key("MOUSE", true)
	word(K.Move)
	if K.Button then
		key(shown.Tap == "Up" and "LET GO" or K.Hold and not shown.Tap and "HOLD CLICK" or "CLICK", true)
		word(shown.Label)
	end
	if waiting then
		key("SPACE")
		word("START WAVE")
	end
	key("E")
	word(shown.Off)
end

---------------------------------------------------------------- the gauge, the word, the button
-- what stands at a point of the world (a word, the meter): PilotKit calls this once the camera is where it goes this frame
function PilotHud.Follow()
	if not ui then return end
	local cam = workspace.CurrentCamera
	local vp = cam.ViewportSize
	if ui.WordAt then
		local p, seen = cam:WorldToViewportPoint(ui.WordAt)
		if seen then ui.WordHolder.Position = UDim2.fromScale(math.clamp(p.X / vp.X, 0.1, 0.9), math.clamp(p.Y / vp.Y, 0.16, 0.8)) end
	end
	if ui.MeterAt then
		local p, seen = cam:WorldToViewportPoint(ui.MeterAt)
		ui.Meter.Visible = seen
		if seen then
			ui.Meter.Position = UDim2.new(math.clamp(p.X / vp.X, 0.1, 0.85), H.Meter.Off * ui.MeterScale.Scale, math.clamp(p.Y / vp.Y, 0.2, 0.7), 0)
		end
	end
end

-- a gauge beside a point of the world: value 0 to 1, gold from `from` to `to`; nil: put it away
function PilotHud.Meter(value: number?, from: number?, to: number?, at: Vector3?)
	if not ui then return end
	ui.MeterAt = value and at or nil
	if not value then
		ui.Meter.Visible = false
		return
	end
	local colour = value < from and C.Blue or value > to and C.Red or C.Gold
	ui.MeterZone.Position, ui.MeterZone.Size = UDim2.fromScale(0, 1 - to), UDim2.fromScale(1, to - from)
	ui.MeterFill.Size, ui.MeterFill.BackgroundColor3 = UDim2.fromScale(1, value), colour
	ui.MeterNeedle.Position = UDim2.fromScale(0.5, 1 - value)
	ui.MeterZone.BackgroundTransparency = colour == C.Gold and 0 or 0.35
end

-- every frame: skill 0 to 1 as it is shown, playing = you did something in the last 3 seconds
function PilotHud.Step(skill: number, playing: boolean, dt: number)
	if not ui or not shown then return end
	local mult = PilotMath.Buff(skill)
	local text = PilotMath.Text(math.floor(mult * 100 + 0.5) / 100)
	if text ~= ui.Text then
		ui.Text = text
		ui.Number.Text = text
	end
	-- it jumps when it went up a good step
	if skill > ui.High + 0.06 then
		ui.High = skill
		ui.Bump = 1
	elseif skill < ui.High then
		ui.High = skill
	end
	ui.Bump *= math.exp(-9 * dt)
	ui.NumberScale.Scale = 1 + (H.Bump - 1) * ui.Bump
	ui.Fill.Size = UDim2.fromScale(math.clamp((mult - H.From) / (H.To - H.From), 0, 1), 1)
	ui.Fill.Visible = skill > 0.01
	-- as good as it gets: the bar breathes
	ui.Fill.BackgroundColor3 = skill > 0.93 and C.Gold:Lerp(C.Text, 0.3 + 0.3 * math.sin(os.clock() * 9)) or C.Gold
	if playing ~= ui.Playing then
		ui.Playing = playing
		hintToken += 1
		if playing then
			local token = hintToken
			task.delay(H.Settle, function()
				if hintToken == token and shown then hintAlpha(H.Settled, 0.3) end
			end)
		else
			hintAlpha(0, 0.2)
		end
	end
end

-- at: over this point of the world (nil: where this way has its words)
function PilotHud.Word(text: string, color, big: boolean?, at: Vector3?)
	if not ui or not shown then return end
	if ui.WordAt and not at then ui.Bottom = nil end
	ui.WordAt = at
	if not at then PilotHud.Place() end
	wordToken += 1
	local token = wordToken
	local l, sc = ui.Word, ui.WordPop
	l.Text, l.TextColor3, l.TextTransparency, l.Visible = text, color, 0, true
	l.Rotation = (wordToken % 2 == 0 and 1 or -1) * (big and 4 or 2.5)
	sc.Scale = 0.55
	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = big and H.WordBig or 1 }):Play()
	task.delay(H.WordSeconds, function()
		if wordToken ~= token then return end
		local tw = TweenService:Create(l, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
		tw.Completed:Once(function()
			if wordToken == token then l.Visible = false end
		end)
		tw:Play()
	end)
end

-- the round button goes down with the finger and springs back
function PilotHud.Press(down: boolean, side: number?)
	if not ui or not isTouch() then return end
	local M = UIKit.T.Motion
	if side ~= 2 then ui.Down = down end
	TweenService:Create(side == 2 and ui.TwoScale or ui.ActScale, down and M.Press or M.Release, { Scale = down and 0.88 or 1 }):Play()
end

-- what the button does right now (nil: what Act.Pilot.Keys says); tap: only a tap now, also when Keys.Hold says it is held; tap = "Up": it is
-- held, and this is what letting go does (a phone's round button just says LET GO)
function PilotHud.Label(text: string?, tap: (boolean | string)?)
	if not ui or not shown then return end
	text = text or shown.P.Keys.Button or shown.P.Keys.Left or ""
	tap = tap or false
	if text == shown.Label and tap == (shown.Tap or false) then return end
	shown.Label, shown.Tap = text, tap
	ui.Act.Text = tap == "Up" and "LET GO" or text
	PilotHud.Hints()
	ui.Playing = nil -- (they are bright again, and settle again)
	if ui.Touch.Visible then
		-- it swells and settles: never smaller, a thumb may be on its way
		ui.ActScale.Scale = 1.18
		TweenService:Create(ui.ActScale, UIKit.T.Motion.Release, { Scale = ui.Down and 0.88 or 1 }):Play()
	end
end

---------------------------------------------------------------- what shows now
function PilotHud.Visibility()
	if not ui then return end
	local on, menu = shown ~= nil, menuOpen()
	ui.Root.Visible = on and player:GetAttribute("CutsceneUp") ~= true
	ui.Dock.Visible = on and not menu and player:GetAttribute("HudHidden") ~= true
	ui.WordHolder.Visible = ui.Dock.Visible
	ui.Touch.Visible = on and isTouch() and not menu
	ui.ActHolder.Visible = shown ~= nil and (shown.P.Keys.Button or shown.P.Keys.Left) ~= nil
	ui.TwoHolder.Visible = shown ~= nil and shown.P.Keys.Left ~= nil
	for _, o in ipairs(ui.Halves) do o.Visible = ui.TwoHolder.Visible end
	ui.FreeMouse.Visible = on and menu and not isTouch()
	if on and not isTouch() then UIS.MouseIconEnabled = menu end
end

function PilotHud.Build(h)
	handlers = h or {}
	local gui = UIKit.new("ScreenGui", {
		Name = "PilotUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = H.DisplayOrder, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	local root = UIKit.new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Active = false }, gui)
	local dock = UIKit.new("Frame", {
		Name = "Dock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.8),
		Size = UDim2.fromOffset(H.Width, H.Height + H.KeysGap + H.Key), Active = false,
	}, root)
	local scale = UIKit.new("UIScale", { Name = "HudScale" }, dock)
	local pill = UIKit.new("Frame", {
		Name = "Pill", Size = UDim2.new(1, 0, 0, H.Height), BackgroundColor3 = C.Ink, BackgroundTransparency = H.Glass, BorderSizePixel = 0, Active = false,
	}, dock)
	UIKit.corner(pill, UIKit.T.Radius.M)
	local holder = UIKit.new("Frame", {
		Name = "NumberHolder", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, H.NumberWidth, 1, 0), Active = false,
	}, pill)
	local number = UIKit.label(holder, {
		Name = "Number", Text = "1.5x", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, H.Number + 4),
		Max = H.Number, TextColor3 = C.Gold,
	})
	local numberScale = UIKit.new("UIScale", { Name = "Bump" }, number)
	local _, fill, barText = UIKit.bar(pill, {
		Name = "Gauge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, H.NumberWidth + 8, 0.5, 0),
		Size = UDim2.new(1, -(H.NumberWidth + 8 + 12), 0, H.Bar),
	}, C.Gold)
	barText.Visible = false
	fill.Size = UDim2.fromScale(0, 1)
	local hints = UIKit.new("Frame", {
		Name = "Hints", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 260, 0, H.Key),
		Active = false,
	}, dock)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, hints)

	-- the word (its pop is on a holder of its own: one UIScale each)
	local wordHolder = UIKit.new("Frame", {
		Name = "WordHolder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(H.WordWide, H.Word + 10), Active = false,
	}, root)
	local wordScale = UIKit.new("UIScale", { Name = "HudScale" }, wordHolder)
	local word = UIKit.label(wordHolder, {
		Name = "Word", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Max = H.Word, Visible = false,
	})
	local wordPop = UIKit.new("UIScale", { Name = "Pop" }, word)

	-- the meter
	local M = H.Meter
	local meter = UIKit.new("Frame", {
		Name = "Meter", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(M.Wide, M.High), BackgroundColor3 = C.Ink, BackgroundTransparency = H.Glass,
		BorderSizePixel = 0, Visible = false, Active = false,
	}, root)
	UIKit.corner(meter, UIKit.T.Radius.S)
	UIKit.stroke(meter, 2, C.Ink)
	local meterScale = UIKit.new("UIScale", { Name = "HudScale" }, meter)
	local track = UIKit.new("Frame", {
		Name = "Track", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -10), Active = false,
	}, meter)
	local meterFill = UIKit.new("Frame", {
		Name = "Fill", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0, Active = false,
	}, track)
	local zone = UIKit.new("Frame", { Name = "Zone", BackgroundColor3 = C.Gold, BorderSizePixel = 0, Active = false }, track)
	local needle = UIKit.new("Frame", {
		Name = "Needle", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 8 + M.Over * 2, 0, M.Needle), BackgroundColor3 = C.Text, BorderSizePixel = 0, Active = false,
	}, track)
	UIKit.stroke(needle, 2, C.Ink)

	-- phones
	local touch = UIKit.new("Frame", { Name = "Touch", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Active = false }, root)
	-- (two buttons: a thumb needn't look for them; under the round ones, over the walking stick)
	local halves = {}
	for side = 1, 2 do
		halves[side] = UIKit.new("TextButton", {
			Name = "Half" .. side, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(side - 1, 1),
			Position = UDim2.fromScale(side - 1, 1), Size = UDim2.fromScale(H.Halves.Wide, 1 - H.Halves.Top), Visible = false,
		}, touch)
	end
	local actHolder, act = ManningHud.RoundButton(touch, "Act", "", C.Gold, H.ButtonText)
	local actScale = UIKit.new("UIScale", { Name = "PilotPress" }, act)
	local twoHolder, two = ManningHud.RoundButton(touch, "Two", "", C.Gold, H.ButtonText)
	local twoScale = UIKit.new("UIScale", { Name = "PilotPress" }, two)
	local offHolder, getOff = ManningHud.RoundButton(touch, "GetOff", "GET OFF", C.Neutral, 16)
	local freeMouse = UIKit.new("TextButton", {
		Name = "FreeMouse", Modal = true, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(1, 1), Visible = false,
	}, gui)

	ui = {
		Gui = gui, Root = root, Dock = dock, Scale = scale, Pill = pill, Number = number, NumberScale = numberScale, Fill = fill, Hints = hints,
		WordHolder = wordHolder, WordScale = wordScale, Word = word, WordPop = wordPop, Touch = touch, ActHolder = actHolder, Act = act, ActScale = actScale,
		Halves = halves, TwoHolder = twoHolder, Two = two, TwoScale = twoScale, OffHolder = offHolder, GetOff = getOff, FreeMouse = freeMouse, HintItems = {}, High = 0, Bump = 0,
		Meter = meter, MeterScale = meterScale, MeterFill = meterFill, MeterZone = zone, MeterNeedle = needle,
	}
	act.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and handlers.Down then handlers.Down(input, 1) end
	end)
	for side, o in ipairs({ halves[1], halves[2], two }) do
		o.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch and handlers.Down then handlers.Down(input, math.min(side, 2)) end
		end)
	end
	getOff.Activated:Connect(function()
		if handlers.GetOff then handlers.GetOff() end
	end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if not shown then return end
		PilotHud.Hints()
		PilotHud.Place()
		layoutTouch()
		PilotHud.Visibility()
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not shown then return end
		PilotHud.Place()
		layoutTouch()
	end)
	for _, name in ipairs({ "MenuOpen", "CutsceneUp", "HudHidden" }) do player:GetAttributeChangedSignal(name):Connect(PilotHud.Visibility) end
end

-- P = the turret's Act.Pilot; jump = ManningHud.JumpRect() from before jumping went off; off = what GET OFF is called when it does something else first
function PilotHud.Show(P, jump, off: string?)
	if not ui then return end
	shown = { P = P, Jump = jump, Off = off or "GET OFF", Label = P.Keys.Button or P.Keys.Left or "" }
	ui.High, ui.Bump, ui.Text, ui.Playing, ui.Bottom = 0, 0, nil, nil, nil
	ui.Word.Visible, ui.WordAt = false, nil
	PilotHud.Meter(nil)
	ui.Act.Text, ui.Two.Text, ui.GetOff.Text = shown.Label, P.Keys.Right or "", shown.Off
	ui.ActScale.Scale, ui.TwoScale.Scale, ui.Down = 1, 1, false
	PilotHud.Hints()
	PilotHud.Place()
	layoutTouch()
	PilotHud.Step(0, false, 0)
	PilotHud.Visibility()
	UIKit.popIn(ui.Pill)
	if ui.Touch.Visible then
		UIKit.popIn(ui.ActHolder)
		if P.Keys.Left then UIKit.popIn(ui.TwoHolder) end
		UIKit.popIn(ui.OffHolder)
	end
end

function PilotHud.Hide()
	if not ui or not shown then return end
	shown = nil
	hintToken += 1
	wordToken += 1
	ui.Word.Visible, ui.Touch.Visible, ui.FreeMouse.Visible = false, false, false
	PilotHud.Meter(nil)
	local token = hintToken
	UIKit.popOut(ui.Pill, function() end)
	task.delay(0.12, function()
		if hintToken == token then ui.Root.Visible = false end
	end)
end

return PilotHud
