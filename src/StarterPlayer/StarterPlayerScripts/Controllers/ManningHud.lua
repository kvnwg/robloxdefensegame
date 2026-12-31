-- ManningHud: what you see while you man a turret, and the look of the MAN TURRET prompt. Controllers.ManningController
-- runs it; tuning in Data.Manning.UI. Every part uses the UIKit tokens.
--   * The crosshair in the middle: white ticks round a dot with a dark outline (readable on sky and grass). It turns
--     gold while a monster is on your aim (the server's aim assist), dims with OUT OF RANGE when your aim is past the
--     turret's range, kicks open on every shot and shows a hitmarker on hits (gold and bigger on kills).
--   * The MANNING caption under it: "1.5x FIRE RATE · 1.5x DAMAGE" (user request 2026-12-16, "make sure taht's written
--     as a buffer somewhere on the screen that makes sense": in first person your eyes are on the crosshair), then the
--     keys for the input in use. It moves above the crosshair when the roll bar would be in the way; after a moment it
--     settles smaller and the keys dim. The same buff also has a slot in the HUD's buff tray (ManningController).
--   * Phones: FIRE bottom left (hold to fire, drag on it to aim too), GET OFF where the jump button is.
--   * While a menu is open: the crosshair hides and a Modal button frees the mouse (first person locks it).
--   * The MAN TURRET prompt card (a ProximityPrompt with Style Custom): a gold key cap (E, the gamepad button, or a
--     turret icon on phones, where the card itself is the button) on a dark pill with what manning gives.
--   * In the human cannonball the caption's title and the card's word are its own (Act.Rider: Title, Prompt).
-- PUBLIC: Build(handlers), Show(jump, title), Hide(), Hints(), Visibility(), Shot(hits, kills), Crosshair(locked, outOfRange, dt),
--         PlaceCaption(), JumpRect(), ShowPrompt(prompt, inputType), HidePrompt(prompt, now)
--         for PilotHud (a turret with its own way): BarTop(), RoundButton(parent, name, text, color, maxText), JumpSpot(vp, jump)

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local M = require(RS.Shared.Data.Manning)
local UIData = require(RS.Shared.Data.UI)
local ManningAim = require(RS.Shared.Util.ManningAim)
local UIKit = require(script.Parent.UIKit)

local ManningHud = {}

local player = Players.LocalPlayer
local C = UIKit.T.Color
local UIM = M.UI
local GOLD_HEX = C.Gold:ToHex()
local RATE, DMG = ManningAim.Mult(M.FireRateMult), ManningAim.Mult(M.DamageMult)
local DIRS = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }

local ui = nil -- the parts (Build)
local handlers = {} -- FireBegan(input), GetOff(), BreakWaiting() -> bool (ManningController)
local shown = nil -- { Jump = { Pos, Size }?, Icon = the mouse icon setting before } while shown
local showToken = 0
local fx = { Kick = 0, Lock = 0, HitAt = -10, HitKill = false } -- crosshair motion
local promptUIs = {} -- ProximityPrompt -> BillboardGui

local function isTouch() return UIS.PreferredInput == Enum.PreferredInput.Touch end
local function isPad() return UIS.PreferredInput == Enum.PreferredInput.Gamepad end
local function menuOpen() return player:GetAttribute("MenuOpen") == true end

-- "1.5x FIRE RATE · 1.5x DAMAGE", the numbers in gold
local function subText()
	return ('<font color="#%s">%sx</font> FIRE RATE  ·  <font color="#%s">%sx</font> DAMAGE'):format(GOLD_HEX, RATE, GOLD_HEX, DMG)
end

---------------------------------------------------------------- where things are on screen
-- the top of the roll bar / turret hotbar, note: and of the "Rolling resumes next wave" pill over it (math.huge when it isn't shown)
local function barTop(note: boolean?)
	local pg = player:FindFirstChild("PlayerGui")
	local roll = pg and pg:FindFirstChild("RollUI")
	local bar = roll and roll:IsA("ScreenGui") and roll.Enabled and roll:FindFirstChild("Bar")
	if not (bar and bar:IsA("GuiObject") and bar.Visible) then return math.huge end
	local top = bar.AbsolutePosition.Y
	local hot = bar:FindFirstChild("TurretHotbar")
	if hot and hot:IsA("GuiObject") and hot.Visible and hot.AbsoluteSize.Y > 4 then
		top = math.min(top, hot.AbsolutePosition.Y)
	end
	local pill = note and bar:FindFirstChild("RollGateNote")
	if pill and pill.Visible and pill.AbsoluteSize.Y > 4 then top = math.min(top, pill.AbsolutePosition.Y) end
	if not roll.IgnoreGuiInset and roll.ScreenInsets ~= Enum.ScreenInsets.None then
		top += GuiService:GetGuiInset().Y
	end
	return top
end

function ManningHud.BarTop() return barTop(true) end

-- The phone jump button's top-left corner and size on screen (our gui ignores the inset), nil if it isn't shown.
-- Read it before jumping is turned off: that hides the button.
function ManningHud.JumpRect()
	local pg = player:FindFirstChild("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	if not (tg and tg.Enabled and jb and jb.Visible and jb.AbsoluteSize.X > 4) then return nil end
	local p, sz = jb.AbsolutePosition, jb.AbsoluteSize
	if not tg.IgnoreGuiInset and tg.ScreenInsets ~= Enum.ScreenInsets.None then
		p += GuiService:GetGuiInset()
	end
	return { Pos = p, Size = sz }
end

---------------------------------------------------------------- the parts
-- a holder that pops (OpenScale) around a round button that presses (PressScale)
local function roundButton(parent, name, text, color, maxText)
	local holder = UIKit.new("Frame", {
		Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(80, 80),
		Active = false,
	}, parent)
	local b = UIKit.button(holder, {
		Name = "Button", Text = text, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Max = maxText, TextWrapped = true,
	})
	local corner = b:FindFirstChildOfClass("UICorner")
	if corner then corner.CornerRadius = UDim.new(0.5, 0) end
	UIKit.new("UIPadding", {
		PaddingLeft = UDim.new(0.16, 0), PaddingRight = UDim.new(0.16, 0), PaddingTop = UDim.new(0.2, 0),
		PaddingBottom = UDim.new(0.2, 0),
	}, b)
	return holder, b
end

ManningHud.RoundButton = roundButton

-- the middle and the size of the jump button on a screen of vp pixels (jump: JumpRect, nil: where it usually is)
function ManningHud.JumpSpot(vp, jump)
	local jp, js
	if jump then
		jp, js = jump.Pos, jump.Size
	else
		local JF = (UIData.Hud and UIData.Hud.JumpFallback)
			or { Small = { Size = 70, Right = 95, Bottom = 90 }, Large = { Size = 120, Right = 170, Bottom = 210 } }
		local fb = math.min(vp.X, vp.Y) <= 500 and JF.Small or JF.Large
		jp = Vector2.new(vp.X - fb.Right, vp.Y - fb.Bottom)
		js = Vector2.new(fb.Size, fb.Size)
	end
	return jp + js / 2, js
end

local function layoutTouch()
	local vp = ui.Gui.AbsoluteSize
	if vp.X < 10 then vp = workspace.CurrentCamera.ViewportSize end
	local s = UIKit.hudScale(vp)
	local jc, js = ManningHud.JumpSpot(vp, shown and shown.Jump)
	-- GET OFF: on the jump button's spot, at least its size
	local off = math.max(UIM.GetOff.Size * s, math.min(js.X, js.Y))
	ui.OffHolder.Size = UDim2.fromOffset(off, off)
	ui.OffHolder.Position = UDim2.fromOffset(jc.X, jc.Y)
	-- FIRE: the mirror of the jump button on the left, kept on screen
	local fs = UIM.Fire.Size * s
	local margin = UIM.Fire.Margin * s
	local fx_ = math.max(vp.X - jc.X, margin + fs / 2)
	local fy = math.min(jc.Y, vp.Y - margin - fs / 2)
	ui.FireHolder.Size = UDim2.fromOffset(fs, fs)
	ui.FireHolder.Position = UDim2.fromOffset(fx_, fy)
	local tsc = ui.Fire:FindFirstChildOfClass("UITextSizeConstraint")
	if tsc then tsc.MaxTextSize = math.max(10, math.floor(24 * s)) end
	tsc = ui.GetOff:FindFirstChildOfClass("UITextSizeConstraint")
	if tsc then tsc.MaxTextSize = math.max(9, math.floor(16 * s)) end
end

local function setHintAlpha(a)
	for _, o in ipairs(ui.HintItems) do
		if o:IsA("TextLabel") then
			o.TextTransparency = a
			if o.BackgroundTransparency < 1 then o.BackgroundTransparency = a end
			-- the dark outline fades half as much, so the words stay readable over a bright gun
			for _, s in ipairs(o:GetChildren()) do
				if s:IsA("UIStroke") then s.Transparency = a * 0.5 end
			end
		elseif o:IsA("ImageLabel") then
			o.ImageTransparency = a
		end
	end
end

-- The keys under the caption, for the input in use (none on phones: the buttons say it). During a break that waits
-- for you, SPACE START WAVE replaces HOLD TO FIRE (the mouse is locked, so the HUD button can't be clicked). Bright
-- when they change, dimmed (still readable) after a moment.
function ManningHud.Hints()
	if not ui then return end
	local K = UIM.Caption
	for _, o in ipairs(ui.HintItems) do o:Destroy() end
	table.clear(ui.HintItems)
	ui.HintToken += 1
	local token = ui.HintToken
	task.delay(K.SettleAfter, function()
		if ui.HintToken == token and shown then setHintAlpha(K.HintSettled) end
	end)
	local function add(o)
		table.insert(ui.HintItems, o)
		return o
	end
	local function textKey(order, text)
		local k = add(UIKit.new("TextLabel", {
			Name = "Key" .. order, LayoutOrder = order, BackgroundColor3 = C.Raised, BorderSizePixel = 0,
			Size = UDim2.fromOffset(K.HintKey, K.HintKey), AutomaticSize = Enum.AutomaticSize.X,
			FontFace = UIKit.Fonts.Display, TextSize = math.floor(K.HintKey * 0.5), TextColor3 = C.Text, Text = text,
		}, ui.Hints))
		UIKit.corner(k, UIKit.T.Radius.S)
		UIKit.stroke(k, 2, C.Ink)
		UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, k)
	end
	local function imageKey(order, keyCode)
		add(UIKit.new("ImageLabel", {
			Name = "Key" .. order, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.fromOffset(K.HintKey, K.HintKey),
			Image = UIS:GetImageForKeyCode(keyCode), ScaleType = Enum.ScaleType.Fit,
		}, ui.Hints))
	end
	local function word(order, text)
		local l = add(UIKit.new("TextLabel", {
			Name = "Word" .. order, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, K.HintKey),
			AutomaticSize = Enum.AutomaticSize.X, FontFace = UIKit.Fonts.Bold, TextSize = K.Hint, TextColor3 = C.TextDim,
			Text = text,
		}, ui.Hints))
		UIKit.new("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = C.Ink, Thickness = 2,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, l)
	end
	local function gap(order)
		add(UIKit.new("Frame", {
			Name = "Gap" .. order, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 1),
		}, ui.Hints))
	end
	if isTouch() then return end
	if isPad() then
		if handlers.BreakWaiting and handlers.BreakWaiting() then
			imageKey(1, Enum.KeyCode.ButtonY)
			word(2, "START WAVE")
		else
			imageKey(1, Enum.KeyCode.ButtonR2)
			word(2, "HOLD TO FIRE")
		end
		gap(3)
		imageKey(4, Enum.KeyCode.ButtonX)
		word(5, "GET OFF")
		return
	end
	if handlers.BreakWaiting and handlers.BreakWaiting() then
		textKey(1, "SPACE")
		word(2, "START WAVE")
	else
		textKey(1, "CLICK")
		word(2, "HOLD TO FIRE")
	end
	gap(3)
	textKey(4, "E")
	word(5, "GET OFF")
end

-- Under the crosshair; above it when the roll bar / turret hotbar would be in the way.
function ManningHud.PlaceCaption()
	if not ui then return end
	local X, K = UIM.Crosshair, UIM.Caption
	local s = ui.Scale.Scale
	local vp = ui.Gui.AbsoluteSize
	local bottom = vp.Y / 2 + (K.Gap + K.Height + K.HintGap + K.HintKey) * s
	local above = bottom > barTop() - 8
	if above == ui.CaptionAbove then return end
	ui.CaptionAbove = above
	if above then
		ui.Caption.AnchorPoint = Vector2.new(0.5, 1)
		ui.Caption.Position = UDim2.new(0.5, 0, 0.5, -(X.Size / 2 + 22))
		ui.Range.AnchorPoint = Vector2.new(0.5, 0)
		ui.Range.Position = UDim2.new(0.5, 0, 0.5, X.Size / 2 + 6)
	else
		ui.Caption.AnchorPoint = Vector2.new(0.5, 0)
		ui.Caption.Position = UDim2.new(0.5, 0, 0.5, K.Gap)
		ui.Range.AnchorPoint = Vector2.new(0.5, 1)
		ui.Range.Position = UDim2.new(0.5, 0, 0.5, -(X.Size / 2 + 6))
	end
end

-- What shows right now: nothing behind a cutscene; behind a menu only the caption (the mouse is freed then).
function ManningHud.Visibility()
	if not ui then return end
	local on = shown ~= nil
	local menu = menuOpen()
	ui.Root.Visible = on and player:GetAttribute("CutsceneUp") ~= true
	ui.Center.Visible = on and not menu
	ui.Caption.Visible = on and player:GetAttribute("HudHidden") ~= true
	ui.Touch.Visible = on and isTouch() and not menu
	ui.FreeMouse.Visible = on and menu and not isTouch()
	if on and not isTouch() then
		UIS.MouseIconEnabled = menu -- the crosshair stands in for the mouse; menus get it back
	end
end

function ManningHud.Build(h)
	handlers = h or {}
	local X, H, K = UIM.Crosshair, UIM.Hitmarker, UIM.Caption
	local gui = UIKit.new("ScreenGui", {
		Name = "ManningUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = UIM.DisplayOrder,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	-- (cutscenes turn ScreenGuis off and back on; this one stays enabled and shows or hides its Root)
	local root = UIKit.new("Frame", {
		Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Active = false,
	}, gui)
	-- the middle of the screen (crosshair, hitmarker, caption); a UIScale shrinks it on phones around the centre
	local center = UIKit.new("Frame", {
		Name = "Center", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), Active = false,
	}, root)
	local scale = UIKit.new("UIScale", { Name = "HudScale" }, center)

	-- crosshair: four ticks around a dot
	local cross = UIKit.new("Frame", {
		Name = "Crosshair", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(X.Size, X.Size), Active = false,
	}, center)
	local crossPop = UIKit.new("UIScale", { Name = "Pop" }, cross)
	local ticks = {}
	for i, d in ipairs(DIRS) do
		local vertical = d.X == 0
		local t = UIKit.new("Frame", {
			Name = "Tick" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = C.Text,
			Size = vertical and UDim2.fromOffset(X.Thick, X.Tick) or UDim2.fromOffset(X.Tick, X.Thick),
			Position = UDim2.new(0.5, d.X * (X.Gap + X.Tick / 2), 0.5, d.Y * (X.Gap + X.Tick / 2)),
		}, cross)
		UIKit.corner(t, 1)
		UIKit.stroke(t, 1.5, C.Ink)
		ticks[i] = t
	end
	local dot = UIKit.new("Frame", {
		Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(X.Dot, X.Dot), BackgroundColor3 = C.Text, BorderSizePixel = 0,
	}, cross)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	UIKit.stroke(dot, 1.5, C.Ink)

	-- hitmarker: an X with a hole in the middle
	local hit = UIKit.new("Frame", {
		Name = "Hitmarker", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(H.Size, H.Size), Visible = false, Active = false,
	}, center)
	local hitScale = UIKit.new("UIScale", { Name = "Kill" }, hit)
	local bars = {}
	for i, d in ipairs({ Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) }) do
		local b = UIKit.new("Frame", {
			Name = "Bar" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = C.Text,
			Size = UDim2.fromOffset(H.Bar, H.Thick), Rotation = (d.X * d.Y > 0) and 45 or -45,
			Position = UDim2.new(0.5, d.X * H.Size * 0.31, 0.5, d.Y * H.Size * 0.31),
		}, hit)
		bars[i] = { Bar = b, Stroke = UIKit.stroke(b, 1.5, C.Ink) }
	end

	local outOfRange = UIKit.label(center, {
		Name = "OutOfRange", Text = "OUT OF RANGE", AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, -(X.Size / 2 + 6)), Size = UDim2.fromOffset(170, 16), TextColor3 = C.Red,
		Max = 14, Visible = false,
	})

	-- the caption: what you are doing and what it gives, then the keys
	local cap = UIKit.new("Frame", {
		Name = "Caption", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, K.Gap), Size = UDim2.fromOffset(K.Width, K.Height + K.HintGap + K.HintKey),
		Active = false,
	}, center)
	local settle = UIKit.new("UIScale", { Name = "Settle" }, cap)
	local pill = UIKit.new("Frame", {
		Name = "Pill", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(K.Width, K.Height), BackgroundColor3 = C.Ink, BackgroundTransparency = K.BackTransparency,
		BorderSizePixel = 0, Active = false,
	}, cap)
	UIKit.corner(pill, UIKit.T.Radius.M)
	UIKit.stroke(pill, 2, C.Gold)
	local title = UIKit.label(pill, {
		Name = "Title", Text = "MANNING", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5),
		Size = UDim2.new(1, -16, 0, K.Title + 2), Max = K.Title,
	})
	UIKit.label(pill, {
		Name = "Sub", Text = subText(), RichText = true, Body = true, TextColor3 = C.TextDim, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -16, 0, K.Sub + 2), Max = K.Sub,
	})
	local hints = UIKit.new("Frame", {
		Name = "Hints", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 80, 0, K.HintKey), Active = false,
	}, cap)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, hints)

	-- phones: FIRE bottom left, GET OFF where the jump button is
	local touch = UIKit.new("Frame", {
		Name = "Touch", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Active = false,
	}, root)
	local fireHolder, fire = roundButton(touch, "Fire", "FIRE", C.Gold, 24)
	-- a reticle ring on FIRE: the same mark as the crosshair
	local ring = UIKit.new("Frame", {
		Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8), ZIndex = fire.ZIndex + 2, Active = false,
	}, fireHolder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	UIKit.new("UIStroke", { Color = C.GoldDeep, Thickness = 2, Transparency = 0.25 }, ring)
	for _, d in ipairs(DIRS) do
		local vertical = d.X == 0
		UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = C.GoldDeep, BackgroundTransparency = 0.25,
			Size = vertical and UDim2.new(0, 3, 0.16, 0) or UDim2.new(0.16, 0, 0, 3),
			Position = UDim2.fromScale(0.5 + d.X * 0.5, 0.5 + d.Y * 0.5), Active = false,
		}, ring)
	end
	local offHolder, getOff = roundButton(touch, "GetOff", "GET OFF", C.Neutral, 16)

	-- while a menu is open: a Modal button frees the mouse from first person
	local freeMouse = UIKit.new("TextButton", {
		Name = "FreeMouse", Modal = true, BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromOffset(1, 1), Visible = false,
	}, gui)

	ui = {
		Gui = gui, Root = root, Center = center, Scale = scale, CrossPop = crossPop, Ticks = ticks, Dot = dot, Hit = hit,
		HitScale = hitScale, HitBars = bars, Range = outOfRange, Caption = cap, Settle = settle, Pill = pill, Title = title,
		Hints = hints, Touch = touch, FireHolder = fireHolder, Fire = fire, OffHolder = offHolder, GetOff = getOff,
		FreeMouse = freeMouse, CaptionAbove = false, HintItems = {}, HintToken = 0,
	}

	fire.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and handlers.FireBegan then handlers.FireBegan(input) end
	end)
	getOff.Activated:Connect(function()
		if handlers.GetOff then handlers.GetOff() end
	end)

	-- phone or gamepad picked up, the window resized, a menu or cutscene: follow along
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if not shown then return end
		ManningHud.Hints()
		layoutTouch()
		ManningHud.Visibility()
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not shown then return end
		ui.Scale.Scale = UIKit.hudScale()
		layoutTouch()
		ManningHud.PlaceCaption()
	end)
	for _, name in ipairs({ "MenuOpen", "CutsceneUp", "HudHidden" }) do
		player:GetAttributeChangedSignal(name):Connect(ManningHud.Visibility)
	end
end

-- On the gun (after the camera locked in). jump: ManningHud.JumpRect() read before jumping was turned off. title: what the
-- caption says you are doing (nil: MANNING).
function ManningHud.Show(jump, title)
	if not ui then return end
	ui.Title.Text = title or "MANNING"
	shown = { Jump = jump, Icon = UIS.MouseIconEnabled }
	showToken += 1
	local token = showToken
	fx.Kick, fx.Lock, fx.HitAt, fx.HitKill = 0, 0, -10, false
	ui.Scale.Scale = UIKit.hudScale()
	ManningHud.Hints()
	layoutTouch()
	ui.CaptionAbove = nil
	ManningHud.PlaceCaption()
	ui.Settle.Scale = 1
	ManningHud.Visibility()
	-- the crosshair grows from the centre, the caption springs in, the buttons pop
	ui.CrossPop.Scale = 0.35
	TweenService:Create(ui.CrossPop, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	UIKit.popIn(ui.Pill)
	if ui.Touch.Visible then
		UIKit.popIn(ui.FireHolder)
		UIKit.popIn(ui.OffHolder)
	end
	-- after a moment the caption settles smaller (the keys dim by themselves, Hints)
	local K = UIM.Caption
	task.delay(K.SettleAfter, function()
		if showToken ~= token or not shown then return end
		TweenService:Create(ui.Settle, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = K.SettleScale }):Play()
	end)
end

-- Off the gun: everything shrinks away; the mouse icon is as it was.
function ManningHud.Hide()
	if not ui or not shown then return end
	local was = shown
	shown = nil
	showToken += 1
	local token = showToken
	UIS.MouseIconEnabled = was.Icon ~= false
	ui.FreeMouse.Visible = false
	ui.Touch.Visible = false
	ui.Range.Visible = false
	ui.Hit.Visible = false
	TweenService:Create(ui.CrossPop, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.3 }):Play()
	UIKit.popOut(ui.Pill, function() end)
	task.delay(0.13, function()
		if showToken == token then ui.Root.Visible = false end
	end)
end

-- A manned shot was dealt: the crosshair kicks open; hits show the hitmarker (gold on a kill).
function ManningHud.Shot(hits, kills)
	fx.Kick = 1
	if (tonumber(hits) or 0) > 0 then
		fx.HitAt, fx.HitKill = os.clock(), (tonumber(kills) or 0) > 0
	end
end

-- Every frame on the gun: locked = a monster is on the aim, outOfRange = the aim is past the turret's range.
function ManningHud.Crosshair(locked, outOfRange, dt)
	if not ui or not shown then return end
	local X, H = UIM.Crosshair, UIM.Hitmarker
	fx.Kick *= math.exp(-dt * 3 / math.max(X.KickSeconds, 0.01))
	fx.Lock += ((locked and 1 or 0) - fx.Lock) * math.min(1, dt * 18)
	local gap = X.Gap + X.Kick * fx.Kick + (X.LockGap or 0) * fx.Lock
	local col = C.Text:Lerp(C.Gold, fx.Lock)
	local dim = outOfRange and 0.45 or 0
	for i, t in ipairs(ui.Ticks) do
		local d = DIRS[i]
		t.Position = UDim2.new(0.5, d.X * (gap + X.Tick / 2), 0.5, d.Y * (gap + X.Tick / 2))
		t.BackgroundColor3 = col
		t.BackgroundTransparency = dim
	end
	ui.Dot.BackgroundColor3 = col
	ui.Dot.BackgroundTransparency = dim
	ui.Range.Visible = outOfRange == true
	local age = os.clock() - fx.HitAt
	if age < H.Seconds then
		local a = age / H.Seconds
		ui.Hit.Visible = true
		ui.HitScale.Scale = (fx.HitKill and 1.3 or 1) * (1 + 0.15 * (1 - a))
		local color = fx.HitKill and C.Gold or C.Text
		for _, b in ipairs(ui.HitBars) do
			b.Bar.BackgroundColor3 = color
			b.Bar.BackgroundTransparency = a
			b.Stroke.Transparency = a
		end
	elseif ui.Hit.Visible then
		ui.Hit.Visible = false
	end
end

---------------------------------------------------------------- the MAN TURRET prompt card
function ManningHud.HidePrompt(prompt, now)
	local bb = promptUIs[prompt]
	if not bb then return end
	promptUIs[prompt] = nil
	local card = bb:FindFirstChild("Card")
	if card and not now then
		UIKit.popOut(card, function() bb:Destroy() end)
	else
		bb:Destroy()
	end
end

function ManningHud.ShowPrompt(prompt, inputType)
	ManningHud.HidePrompt(prompt, true)
	local hb = prompt.Parent -- the turret's hitbox, or the attachment ManningController moves (a roof turret's prompt)
	if not (hb and (hb:IsA("BasePart") or hb:IsA("Attachment"))) then return end
	local P = UIM.Prompt
	-- small and see-through (user request 2026-12-17, "should be much smaller and opaque"); on phones the card is the
	-- button, so it keeps a tappable size and is not scaled down
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local s = touch and 1 or UIKit.hudScale()
	local w = math.floor((touch and P.TouchWidth or P.Width) * s)
	local h = math.floor((touch and P.TouchHeight or P.Height) * s)
	local bb = UIKit.new("BillboardGui", {
		Name = "ManPromptUI", Adornee = hb, AlwaysOnTop = true, Active = true, LightInfluence = 0, ResetOnSpawn = false,
		Size = UDim2.fromOffset(w, h), ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ClipsDescendants = false,
	}, player:WaitForChild("PlayerGui"))
	local card = UIKit.new("TextButton", {
		Name = "Card", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	}, bb)
	-- the label: one line on see-through dark glass; the key cap overlaps its left end
	local key = h
	local inset = math.floor(key * P.Overlap)
	local pill = UIKit.new("Frame", {
		Name = "Pill", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, inset, 0.5, 0),
		Size = UDim2.new(1, -inset, 0, math.floor(h * 0.8)), BackgroundColor3 = C.Ink, BackgroundTransparency = P.Glass,
		BorderSizePixel = 0,
	}, card)
	UIKit.corner(pill, UIKit.T.Radius.S)
	UIKit.stroke(pill, 1.5, C.Ink).Transparency = P.GlassStroke
	local textX = key - inset + math.floor(6 * s)
	UIKit.label(pill, {
		Name = "Title", Text = prompt.ActionText:upper(), Position = UDim2.fromOffset(textX, 0),
		Size = UDim2.new(1, -textX - math.floor(8 * s), 1, 0), TextXAlignment = Enum.TextXAlignment.Left,
		Max = math.floor((touch and P.TouchText or P.Text) * s),
	})
	-- the key cap: a small gold key, solid so the key reads at a glance
	local cap = UIKit.new("Frame", {
		Name = "Key", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(key, key),
		BackgroundColor3 = C.Gold, BorderSizePixel = 0, ZIndex = 3,
	}, card)
	UIKit.corner(cap, UIKit.T.Radius.S)
	UIKit.stroke(cap, 2, C.Ink)
	UIKit.lip(cap)
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		UIKit.new("ImageLabel", {
			Name = "Button", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
			Size = UDim2.fromScale(0.72, 0.72), ZIndex = 4, Image = UIS:GetImageForKeyCode(prompt.GamepadKeyCode),
			ScaleType = Enum.ScaleType.Fit,
		}, cap)
	elseif touch then
		UIKit.icon(cap, M.Buff.Icon, {
			Name = "Tap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
			Size = UDim2.fromScale(0.7, 0.7), ZIndex = 4,
		})
	else
		local l = UIKit.label(cap, {
			Name = "Letter", Text = "E", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromScale(0.72, 0.68), Max = math.floor(P.Key * s), ZIndex = 4,
		})
		local st = l:FindFirstChild("TextStroke")
		if st then
			st.Color = C.GoldDeep:Lerp(Color3.new(0, 0, 0), 0.35)
			st.Thickness = 1.5
		end
	end
	-- a tap or click on the card is the prompt's key (phones have no key)
	card.Activated:Connect(function()
		if prompt.Parent and prompt.Enabled then
			prompt:InputHoldBegin()
			task.defer(function()
				if prompt.Parent then prompt:InputHoldEnd() end
			end)
		end
	end)
	promptUIs[prompt] = bb
	UIKit.popIn(card)
end

return ManningHud
