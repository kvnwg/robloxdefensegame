-- LoadingScreen (ReplicatedFirst): replaces the default Roblox loading screen.
-- Redesign 2026-12-15 (user: "low quality and obviously ai generated"; references, plan and review in
-- docs/design-review/loading-screen/). Like the loading screens of big stylized games, the art is the game itself and
-- the interface stays small:
--   * Boot: the lobby's own night sky (gradient, a soft horizon glow, fine twinkling stars, a few rising motes) behind
--     one logo lockup: the Dice Shop's pair of rounded dice, real 3D in a ViewportFrame, that roll and land on a six,
--     over the ROLL A / DEFENSE wordmark. At the bottom a thin gold progress line with the status and percent, and
--     one tip line.
--   * Reveal: once the profile, the HUD and your character are ready and frames run steady (the settle step, see
--     Data.UI.Loading), the sky lifts off the real world. The camera starts on an establishing shot (the lobby's,
--     or a crane shot over your character in a run) and glides down into your own camera while the logo rises away.
--     The other guis come back as it lands. Any tap, click or key cuts the glide short.
-- Never blocks longer than Data.UI.Loading.MaxSeconds. Self-contained until Shared replicates.
-- Studio only (for screenshots): this script's attribute LoadingHold = true keeps the boot screen up (set it false on
-- the client to let it go); a number in its LoadingRevealT (0-1) stops the glide at that point.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local STUDIO = RunService:IsStudio()

local CFG = {
	MaxSeconds = 15, MinSeconds = 1.2, TipSeconds = 5,
	SettleSeconds = 2.5, SettleMaxSeconds = 5, SteadyFrames = 20, SteadyFrameMs = 40,
	TitleTop = "ROLL A", TitleMain = "DEFENSE", Tagline = "ROLL  ·  BUILD  ·  DEFEND",
	RollEvery = 2.8, RollSeconds = 0.8,
	Reveal = {
		Seconds = 2.4, HoldSeconds = 0.3, SkyFade = 0.6, LogoFade = 0.75, Fov = 50, Lift = 4, SkipSeconds = 0.4, GuisAt = 0.9,
		Lobby = { From = Vector3.new(0, 128, 1838), Look = Vector3.new(0, 74, 1675), Near = 320 },
		Behind = 60, Up = 44, Side = 12, Ahead = 30,
	},
}
local TIPS = {
	"Luck divides the odds: with x100 Luck, a 1 in 1K item is about 1 in 10.",
	"Luck multipliers chain! x2 then x3 means x6 Luck on your next roll.",
	"Clear wave 100 to unlock the next world.",
}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
-- the lobby's night (Data.Lobby.Lighting): deep navy overhead, a lavender glow on the horizon
local SKY_TOP, SKY_MID, SKY_LOW, HORIZON = rgb(4, 6, 16), rgb(11, 16, 42), rgb(28, 32, 82), rgb(78, 72, 150)
local WARM, MIST, INK = rgb(255, 200, 120), rgb(200, 206, 240), rgb(14, 10, 20)
local GOLD_TOP, GOLD, GOLD_DEEP, EXTRUDE = rgb(255, 246, 178), rgb(255, 200, 50), rgb(234, 122, 18), rgb(66, 28, 8)
local FONT_DISPLAY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- UIKit Display (type study in docs/design-review/loading-screen/)
local FONT_UI = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
local FONT_UI_HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, p) end
local function CK(t, c) return ColorSequenceKeypoint.new(t, c) end
local function NK(t, v) return NumberSequenceKeypoint.new(t, v) end
-- a soft round glow with no edge and no image: a CanvasGroup with a horizontal bell-curve fade holds a frame with a
-- vertical one. Two bell curves multiplied make a round one, so no ring or rim shows. peak = opacity at the centre.
local function bellSeq(peak)
	local kps = {}
	for i = 0, 16 do
		local x = (i / 16 - 0.5) * 2
		kps[#kps + 1] = NK(i / 16, 1 - math.exp(-(x * 2.15) ^ 2) * peak)
	end
	return NumberSequence.new(kps)
end
local function softGlow(parent, name, color, peak, z)
	local g = new("CanvasGroup", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z or 1 }, parent)
	new("UIGradient", { Transparency = bellSeq(1) }, g)
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1 }, g)
	new("UIGradient", { Rotation = 90, Transparency = bellSeq(peak) }, f)
	return g
end

-- fades: every faded object remembers its own transparency (0 = as built, 1 = gone)
local fades = { Logo = {}, Bottom = {} }
local function track(group, obj, ...)
	for _, prop in ipairs({ ... }) do
		table.insert(fades[group], { obj, prop, obj[prop] })
	end
	return obj
end
local function setFade(group, a)
	for _, e in ipairs(fades[group]) do
		e[1][e[2]] = e[3] + (1 - e[3]) * a
	end
end

---------------------------------------------------------------- layers
local gui = new("ScreenGui", {
	Name = "LoadingScreen", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
ReplicatedFirst:RemoveDefaultLoadingScreen()

---------------------------------------------------------------- the night sky (one CanvasGroup, lifted off at the reveal)
local sky = new("CanvasGroup", { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 0, Active = true }, gui)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, SKY_TOP), CK(0.5, SKY_MID), CK(0.8, SKY_LOW), CK(1, HORIZON) }) }, sky)
-- a soft lavender glow rising from the horizon
local horizonGlow = softGlow(sky, "Horizon", HORIZON:Lerp(MIST, 0.2), 0.5)
horizonGlow.Position, horizonGlow.Size = UDim2.fromScale(0.5, 1.04), UDim2.fromScale(1.7, 0.95)
-- fine stars, denser and brighter overhead, and the motes: in a plain frame over the sky, because a CanvasGroup
-- smooths 2 px dots away. They fade with the sky (starFade).
local starLayer = new("Frame", { Name = "Stars", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, gui)
local starFade = 0
local stars = {}
local rng = Random.new(20261215)
for i = 1, 70 do
	local y = rng:NextNumber() ^ 1.6 * 0.78
	local big = rng:NextNumber() < 0.12
	local s = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(rng:NextNumber(), y), Size = UDim2.fromOffset(big and 3 or 2, big and 3 or 2),
		BackgroundColor3 = rng:NextNumber() < 0.2 and rgb(255, 236, 200) or Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1,
	}, starLayer)
	corner(s)
	stars[i] = { Frame = s, Base = 0.08 + 0.55 * y + (big and -0.1 or 0), Speed = rng:NextNumber(0.6, 1.8), Phase = rng:NextNumber(0, 6.28), Big = big }
end
-- a few slow motes rising like the lobby's fireflies
local motes = {}
for i = 1, 12 do
	local m = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = i % 3 == 0 and WARM or MIST, BorderSizePixel = 0, ZIndex = 1 }, starLayer)
	corner(m)
	motes[i] = { Frame = m, X = rng:NextNumber(0.04, 0.96), Speed = rng:NextNumber(0.018, 0.04), Phase = rng:NextNumber(), Sway = rng:NextNumber(0.6, 1.4) }
end
-- a darker band at the bottom keeps the progress line readable
local floorShade = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = SKY_TOP, BorderSizePixel = 0 }, sky)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NK(0, 1), NK(1, 0.35) }) }, floorShade)

---------------------------------------------------------------- logo lockup: the dice over the wordmark
local logo = new("Frame", { Name = "Logo", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 }, gui)
local logoScale = new("UIScale", {}, logo)
-- a cool halo lifts the lockup off the sky, and a warm light falls on the dice
local glows = {
	{ Frame = track("Logo", softGlow(logo, "Halo", HORIZON:Lerp(MIST, 0.15), 0.3, 2), "GroupTransparency"), X = 0, Y = -0.06, W = 1.6, H = 1.0, Speed = 0.7 },
	{ Frame = track("Logo", softGlow(logo, "Glow", WARM, 0.26, 2), "GroupTransparency"), X = 0, Y = -0.25, W = 0.95, H = 0.55, Speed = 1.1 },
}

-- the wordmark: a face over a dark extrusion, both in a thick ink outline
local words = {}
local function wordmark(name, text, gradient, strokeColor)
	local extrude = new("TextLabel", { Name = name .. "Extrude", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, FontFace = FONT_DISPLAY,
		Text = text, TextColor3 = EXTRUDE, TextScaled = true, ZIndex = 4 }, logo)
	local exStroke = new("UIStroke", { Color = EXTRUDE, LineJoinMode = Enum.LineJoinMode.Round }, extrude)
	local face = new("TextLabel", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, FontFace = FONT_DISPLAY,
		Text = text, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, ZIndex = 5 }, logo)
	if gradient then new("UIGradient", { Rotation = 90, Color = gradient }, face) end
	local faceStroke = new("UIStroke", { Color = strokeColor, LineJoinMode = Enum.LineJoinMode.Round }, face)
	track("Logo", extrude, "TextTransparency")
	track("Logo", exStroke, "Transparency")
	track("Logo", face, "TextTransparency")
	track("Logo", faceStroke, "Transparency")
	local w = { Face = face, Extrude = extrude, FaceStroke = faceStroke, ExStroke = exStroke }
	words[name] = w
	return w
end
local GOLD_SEQ = ColorSequence.new({ CK(0, GOLD_TOP), CK(0.42, GOLD), CK(0.78, rgb(250, 160, 30)), CK(1, GOLD_DEEP) })
local WHITE_SEQ = ColorSequence.new({ CK(0, Color3.new(1, 1, 1)), CK(0.6, rgb(236, 236, 250)), CK(1, rgb(196, 198, 232)) })
local top = wordmark("Top", CFG.TitleTop, WHITE_SEQ, INK)
local main = wordmark("Main", CFG.TitleMain, GOLD_SEQ, INK)
local tagline = new("TextLabel", { Name = "Tagline", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, FontFace = FONT_UI_HEAVY,
	Text = CFG.Tagline, TextColor3 = MIST, TextTransparency = 0.25, TextScaled = true, ZIndex = 5 }, logo)
track("Logo", tagline, "TextTransparency")

-- the dice: real 3D, the Dice Shop's ivory and red pair
local diceView = new("ViewportFrame", { Name = "Dice", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3,
	Ambient = rgb(146, 136, 150), LightColor = rgb(255, 238, 214), LightDirection = Vector3.new(-0.55, -1, -0.75) }, logo)
track("Logo", diceView, "ImageTransparency")
local viewCam = new("Camera", { FieldOfView = 28 }, diceView)
diceView.CurrentCamera = viewCam
viewCam.CFrame = CFrame.lookAt(Vector3.new(0, 1.6, 12), Vector3.new(0, -0.1, 0))

local IVORY, DIE_RED, PIP_DARK, PIP_LIGHT = rgb(243, 238, 226), rgb(200, 48, 59), rgb(43, 24, 56), rgb(255, 248, 236)
local PIPS = {
	{ { 0, 0 } }, { { -1, -1 }, { 1, 1 } }, { { -1, -1 }, { 0, 0 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } },
}
-- a rounded toy die (core slabs, edge cylinders, corner balls) with pips on every face; +Z (toward the camera) is the six
local function buildDie(d, color, pipColor)
	local m = Instance.new("Model")
	local function part(props)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CastShadow = true, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props) do p[k] = v end
		p.Parent = m
		return p
	end
	local r = d * 0.14
	local core, h = d - 2 * r, d / 2 - r
	local root = part({ Name = "Root", Size = Vector3.new(d, core, core), Color = color })
	m.PrimaryPart = root
	part({ Size = Vector3.new(core, d, core), Color = color })
	part({ Size = Vector3.new(core, core, d), Color = color })
	for _, a in ipairs({ -1, 1 }) do
		for _, b in ipairs({ -1, 1 }) do
			for _, e in ipairs({ CFrame.new(0, a * h, b * h), CFrame.new(a * h, 0, b * h) * CFrame.Angles(0, 0, math.rad(90)), CFrame.new(a * h, b * h, 0) * CFrame.Angles(0, math.rad(90), 0) }) do
				part({ CFrame = e, Size = Vector3.new(core, 2 * r, 2 * r), Shape = Enum.PartType.Cylinder, Color = color })
			end
			for _, k in ipairs({ -1, 1 }) do
				part({ CFrame = CFrame.new(a * h, b * h, k * h), Size = Vector3.one * 2 * r, Shape = Enum.PartType.Ball, Color = color })
			end
		end
	end
	local sp, z = d * 0.25, d / 2 - 0.03
	-- each face: its outward axis frame (cylinders lie along X), and the count (opposite faces add up to 7)
	local faces = {
		{ CFrame.new(0, 0, z) * CFrame.Angles(0, math.rad(-90), 0), 6 }, { CFrame.new(0, 0, -z) * CFrame.Angles(0, math.rad(90), 0), 1 },
		{ CFrame.new(0, z, 0) * CFrame.Angles(0, 0, math.rad(90)), 3 }, { CFrame.new(0, -z, 0) * CFrame.Angles(0, 0, math.rad(-90)), 4 },
		{ CFrame.new(z, 0, 0), 2 }, { CFrame.new(-z, 0, 0) * CFrame.Angles(0, math.rad(180), 0), 5 },
	}
	for _, f in ipairs(faces) do
		local count = f[2]
		local dia = count == 1 and d * 0.26 or d * 0.165
		for _, pp in ipairs(PIPS[count]) do
			part({ CFrame = f[1] * CFrame.new(0, pp[2] * sp, pp[1] * sp), Size = Vector3.new(0.1, dia, dia), Shape = Enum.PartType.Cylinder, Color = pipColor })
		end
	end
	m.Parent = diceView
	return m
end
-- where each die rests: three faces showing, the six toward you
local dice = {
	{ Model = buildDie(2.5, IVORY, PIP_DARK), Rest = CFrame.new(-1.05, 0.05, 0) * CFrame.Angles(math.rad(-20), math.rad(24), math.rad(-6)), Delay = 0 },
	{ Model = buildDie(1.95, DIE_RED, PIP_LIGHT), Rest = CFrame.new(1.35, -0.3, 0.55) * CFrame.Angles(math.rad(-16), math.rad(-30), math.rad(8)), Delay = 0.09 },
}
for _, d in ipairs(dice) do
	d.Axis = Vector3.new(1, 0.4, 0.2).Unit
	d.Turns = 2
	d.Model:PivotTo(d.Rest)
end

---------------------------------------------------------------- bottom: progress line, status, percent, tip
local bottom = new("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, ZIndex = 6 }, gui)
local status = track("Bottom", new("TextLabel", { Name = "Status", BackgroundTransparency = 1, FontFace = FONT_UI, Text = "LOADING",
	TextColor3 = MIST, TextTransparency = 0.1, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, bottom), "TextTransparency")
local percent = track("Bottom", new("TextLabel", { Name = "Percent", BackgroundTransparency = 1, FontFace = FONT_UI_HEAVY, Text = "0%",
	TextColor3 = GOLD, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, bottom), "TextTransparency")
local line = track("Bottom", new("Frame", { Name = "Track", BackgroundColor3 = MIST, BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 6 }, bottom), "BackgroundTransparency")
corner(line)
local fill = track("Bottom", new("Frame", { Name = "Fill", Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 7 }, line), "BackgroundTransparency")
corner(fill)
new("UIGradient", { Color = ColorSequence.new({ CK(0, GOLD_DEEP), CK(0.7, GOLD), CK(1, GOLD_TOP) }) }, fill)
-- the head: a white-hot point on a soft gold glow
local headGlow = track("Bottom", softGlow(fill, "HeadGlow", GOLD, 0.9, 8), "GroupTransparency")
headGlow.Position = UDim2.fromScale(1, 0.5)
local head = track("Bottom", new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ZIndex = 9 }, fill), "BackgroundTransparency")
corner(head)
local tip = track("Bottom", new("TextLabel", { Name = "Tip", BackgroundTransparency = 1, FontFace = FONT_UI, Text = "", RichText = true,
	TextColor3 = MIST, TextTransparency = 0.12, TextScaled = true, TextWrapped = true, ZIndex = 6 }, bottom), "TextTransparency")
local tipMax = new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9 }, tip)

---------------------------------------------------------------- sizes that follow the screen
local function lockupY(H) return H * (H < 480 and 0.42 or 0.45) end
local function layout()
	local W, H = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
	if W <= 0 or H <= 0 then return end
	local L = math.min(H * 0.8, W * 0.55) -- the lockup's size unit
	logo.Position = UDim2.fromOffset(W / 2, lockupY(H))
	logo.Size = UDim2.fromOffset(L, L)
	local function at(f, x, y, w, h)
		f.Position = UDim2.fromOffset(L / 2 + x * L, L / 2 + y * L)
		f.Size = UDim2.fromOffset(w * L, h * L)
	end
	at(diceView, 0, -0.27, 0.48, 0.31)
	for _, g in ipairs(glows) do at(g.Frame, g.X, g.Y, g.W, g.H) end
	at(top.Face, 0, -0.055, 0.42, 0.105)
	at(main.Face, 0, 0.085, 0.86, 0.2)
	at(tagline, 0, 0.198, 0.56, 0.034)
	-- on phones the tagline would shrink past reading size: at least 14 px tall, nudged down to keep clear of DEFENSE
	local tagH = math.max(0.034 * L, 14)
	if tagH > 0.034 * L then
		local k = tagH / (0.034 * L)
		tagline.Size = UDim2.fromOffset(0.56 * L * k, tagH)
		tagline.Position += UDim2.fromOffset(0, (tagH - 0.034 * L) / 2)
	end
	for _, w in pairs(words) do
		local h = w.Face.Size.Y.Offset
		w.Extrude.Size = w.Face.Size
		w.Extrude.Position = w.Face.Position + UDim2.fromOffset(0, math.max(2, math.floor(h * 0.07)))
		w.FaceStroke.Thickness = math.max(2, h * 0.055)
		w.ExStroke.Thickness = w.FaceStroke.Thickness
	end
	-- bottom block: status and percent over a thin line, the tip under it
	local bw = math.clamp(W * 0.42, 260, 540)
	local s = math.clamp(H / 772, 0.62, 1.4)
	local lineH = math.max(4, math.floor(6 * s))
	local labelH = math.floor(math.clamp(15 * s, 12, 19))
	local tipW = math.min(W - 48, bw * 1.55)
	local tipH = math.floor(math.clamp(36 * s, 26, 44))
	local gap = math.floor(10 * s)
	local total = labelH + gap * 0.6 + lineH + gap + tipH
	bottom.Size = UDim2.fromOffset(tipW, total)
	bottom.Position = UDim2.fromOffset(W / 2, H - math.max(14, H * (H < 480 and 0.035 or 0.05)))
	local x0 = (tipW - bw) / 2
	status.Position = UDim2.fromOffset(x0, 0)
	status.Size = UDim2.fromOffset(bw * 0.75, labelH)
	percent.Position = UDim2.fromOffset(x0 + bw * 0.6, 0)
	percent.Size = UDim2.fromOffset(bw * 0.4, labelH)
	line.Position = UDim2.fromOffset(x0, labelH + gap * 0.6)
	line.Size = UDim2.fromOffset(bw, lineH)
	head.Size = UDim2.fromOffset(math.floor(lineH * 1.5), math.floor(lineH * 1.5))
	headGlow.Size = UDim2.fromOffset(lineH * 10, lineH * 6)
	tip.Position = UDim2.fromOffset(0, labelH + gap * 0.6 + lineH + gap)
	tip.Size = UDim2.fromOffset(tipW, tipH)
	tipMax.MaxTextSize = math.floor(math.clamp(15 * s, 11, 18))
	for _, st in ipairs(stars) do
		local px = st.Big and math.max(3, math.floor(3.5 * s + 0.5)) or math.max(2, math.floor(2 * s + 0.5))
		st.Frame.Size = UDim2.fromOffset(px, px)
	end
	for _, m in ipairs(motes) do
		local px = math.max(2, math.floor(4 * s))
		m.Frame.Size = UDim2.fromOffset(px, px)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

---------------------------------------------------------------- data (once Shared replicates)
local assets = {}
task.spawn(function()
	local shared = ReplicatedStorage:WaitForChild("Shared", 10)
	local data = shared and shared:WaitForChild("Data", 5)
	if not data then return end
	local uiMod = data:WaitForChild("UI", 5)
	if uiMod then
		local ok, UI = pcall(require, uiMod)
		if ok and type(UI) == "table" then
			for k, v in pairs(UI.Loading or {}) do
				if type(v) == "table" and type(CFG[k]) == "table" then
					for k2, v2 in pairs(v) do CFG[k][k2] = v2 end
				else
					CFG[k] = v
				end
			end
			if type(UI.Tips) == "table" and #UI.Tips > 0 then
				TIPS = UI.Tips
				local cfgMod = data:WaitForChild("GameConfig", 5)
				local has, GameConfig = pcall(require, cfgMod)
				if has and GameConfig.Castle.On then -- (some tips are about what the castle takes the place of)
					TIPS = table.clone(TIPS)
					for i, tip in pairs(UI.CastleTips) do TIPS[i] = tip end
					if GameConfig.Combos then table.insert(TIPS, UI.ComboTip) end
				end
			end
			top.Face.Text, top.Extrude.Text = CFG.TitleTop, CFG.TitleTop
			main.Face.Text, main.Extrude.Text = CFG.TitleMain, CFG.TitleMain
			tagline.Text = CFG.Tagline
		end
	end
	local iconsMod = data:WaitForChild("Icons", 5)
	if iconsMod then
		local ok, Icons = pcall(require, iconsMod)
		if ok and type(Icons) == "table" then
			local seen = {}
			for _, v in pairs(Icons) do
				if type(v) == "string" and v:find("^rbxassetid://") and not seen[v] then
					seen[v] = true
					table.insert(assets, v)
				end
			end
		end
	end
end)

---------------------------------------------------------------- progress
local t0 = os.clock()
local preloadTotal, preloadDone, preloadFinished = 1, 0, false
task.spawn(function()
	local waitUntil = os.clock() + 3
	while #assets == 0 and os.clock() < waitUntil do
		task.wait(0.1)
	end
	if #assets > 0 then
		preloadTotal = #assets
		pcall(function()
			ContentProvider:PreloadAsync(assets, function()
				preloadDone += 1
			end)
		end)
	end
	preloadFinished = true
end)

local function hudReady()
	local roll = playerGui:FindFirstChild("RollUI")
	local hud = playerGui:FindFirstChild("HUD")
	return roll ~= nil and roll:FindFirstChild("Bar") ~= nil and hud ~= nil and hud:FindFirstChild("TopStack", true) ~= nil
end
-- your character stands in the world (the lobby, or the run's map)
local function worldReady()
	local ch = player.Character
	return ch ~= nil and ch:FindFirstChild("HumanoidRootPart") ~= nil
end
-- the settle step: the world renders behind the screen until frames run steady (see Data.UI.Loading)
local settleAt -- when profile, HUD and character were all ready
local steady = 0
local frameConn = RunService.RenderStepped:Connect(function(dt)
	if dt * 1000 <= (CFG.SteadyFrameMs or 40) then steady += 1 else steady = 0 end
end)
local function settleFrac()
	if not settleAt then return 0 end
	return math.clamp((os.clock() - settleAt) / (CFG.SettleSeconds or 2.5), 0, 1)
end
local function settled()
	if not settleAt then return false end
	local t = os.clock() - settleAt
	return (t >= (CFG.SettleSeconds or 2.5) and steady >= (CFG.SteadyFrames or 20)) or t >= (CFG.SettleMaxSeconds or 5)
end
-- Light kick (measured in Studio 2026-12-15, docs/design-review/lobby-lights/NOTE.md): the lights that are already in
-- the world when you join only start to light it about 18 s later. Nothing about them changes when they do (an engine
-- delay), and a light switched on after joining lights the world at once. So every light is switched off for one
-- frame and on again behind this screen: once your character stands in the world, and again just before the reveal.
local function kickLights()
	local off = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Light") and d.Enabled then
			d.Enabled = false
			table.insert(off, d)
		end
	end
	if #off == 0 then return end
	task.wait()
	for _, l in ipairs(off) do
		if l.Parent and not l.Enabled then l.Enabled = true end
	end
end
local function targetProgress()
	local p = 0.55 * (preloadFinished and 1 or math.clamp(preloadDone / math.max(preloadTotal, 1), 0, 1))
	if player:GetAttribute("DataLoaded") then p += 0.2 end
	if hudReady() then p += 0.1 end
	if worldReady() then p += 0.05 end
	return p + 0.1 * settleFrac()
end
local function statusText()
	if not preloadFinished then
		return "LOADING ASSETS"
	elseif not player:GetAttribute("DataLoaded") then
		return "LOADING YOUR PROFILE"
	elseif not hudReady() then
		return "BUILDING THE HUD"
	elseif not worldReady() then
		return "STEPPING INTO THE WORLD"
	elseif not settled() then
		return "LIGHTING UP THE WORLD"
	end
	return "READY"
end

local tipIndex = math.random(1, math.max(#TIPS, 1))
local function nextTip()
	tipIndex = tipIndex % math.max(#TIPS, 1) + 1
	tip.TextTransparency = 1
	tip.Text = '<font color="#FFC832"><b>TIP</b></font>   ' .. tostring(TIPS[tipIndex] or "")
	TweenService:Create(tip, TweenInfo.new(0.4), { TextTransparency = 0.12 }):Play()
end
nextTip()
local lastTip = os.clock()

---------------------------------------------------------------- animation
local shown = 0
local nextRoll = t0 + 0.9 -- the first roll lands soon after the screen appears
local rollStart
local function easeOut(t) return 1 - (1 - t) ^ 3 end
local conn = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local el = now - t0
	-- sky
	for _, st in ipairs(stars) do
		local a = math.clamp(st.Base + 0.22 * math.sin(el * st.Speed + st.Phase), 0, 1)
		st.Frame.BackgroundTransparency = 1 - (1 - a) * (1 - starFade)
	end
	for _, m in ipairs(motes) do
		local t = (m.Phase + el * m.Speed) % 1
		m.Frame.Position = UDim2.fromScale(m.X + 0.012 * math.sin(el * m.Sway + m.Phase * 6), 1.02 - t * 0.7)
		m.Frame.BackgroundTransparency = 1 - (0.65 - 0.65 * math.abs(t * 2 - 1) ^ 1.5) * (1 - starFade)
	end
	-- the glows breathe
	local L = logo.Size.X.Offset
	for i, g in ipairs(glows) do
		local kk = 1 + 0.04 * math.sin(el * g.Speed + i)
		g.Frame.Size = UDim2.fromOffset(g.W * kk * L, g.H * kk * L)
	end
	-- dice: a slow sway, and every RollEvery seconds a roll that lands on the six
	if now >= nextRoll and not rollStart then
		rollStart = now
		for _, d in ipairs(dice) do
			d.Axis = Vector3.new(math.random() - 0.5, math.random() * 0.6 + 0.4, math.random() - 0.5).Unit
			d.Turns = 2 + math.random(0, 1)
		end
	end
	local rs = CFG.RollSeconds or 0.8
	for _, d in ipairs(dice) do
		local sway = CFrame.new(0, 0.05 * math.sin(el * 1.6 + d.Delay * 20), 0) * CFrame.Angles(0, math.rad(5) * math.sin(el * 0.7 + d.Delay * 9), 0)
		local cf = d.Rest * sway
		if rollStart then
			local t = math.clamp((now - rollStart - d.Delay) / rs, 0, 1)
			local e = easeOut(t)
			local hop = math.sin(math.min(t * 1.25, 1) * math.pi) * 0.9 * (1 - t)
			cf = CFrame.new(0, hop, 0) * d.Rest * CFrame.fromAxisAngle(d.Axis, (1 - e) * math.pi * 2 * d.Turns) * sway
		end
		d.Model:PivotTo(cf)
	end
	if rollStart and now - rollStart > rs + 0.2 then
		rollStart = nil
		nextRoll = now + (CFG.RollEvery or 2.8) - rs
	end
	-- progress
	shown += (targetProgress() - shown) * math.min(1, dt * 6)
	fill.Size = UDim2.fromScale(math.clamp(shown, 0.02, 1), 1)
	local lh = line.AbsoluteSize.Y
	local pulse = 1 + 0.18 * math.sin(el * 4)
	headGlow.Size = UDim2.fromOffset(lh * 10 * pulse, lh * 6 * pulse)
	percent.Text = math.floor(shown * 100 + 0.5) .. "%"
	status.Text = statusText()
	if now - lastTip > (CFG.TipSeconds or 5) then
		lastTip = now
		nextTip()
	end
end)

-- the whoosh and a light tick (the controllers are running by now)
local function controller(name)
	local ps = player:FindFirstChild("PlayerScripts")
	local folder = ps and ps:FindFirstChild("Controllers")
	local mod = folder and folder:FindFirstChild(name)
	if not mod then return nil end
	local ok, m = pcall(require, mod)
	return ok and m or nil
end
local function whoosh()
	task.spawn(function()
		local audio = controller("AudioController")
		if audio and audio.Play then pcall(audio.Play, "BuildOpen") end
		local haptic = controller("HapticController")
		if haptic and haptic.Play then pcall(haptic.Play, "UIClick") end
	end)
end

---------------------------------------------------------------- finish
local ready = false
while true do
	local el = os.clock() - t0
	ready = player:GetAttribute("DataLoaded") == true and hudReady() and worldReady()
	if ready and not settleAt then
		settleAt = os.clock()
		task.spawn(kickLights)
	end
	local held = STUDIO and script:GetAttribute("LoadingHold") == true
	if not held and ((ready and settled() and el >= (CFG.MinSeconds or 1.2)) or el >= (CFG.MaxSeconds or 15)) then
		break
	end
	task.wait(0.1)
end
shown = math.max(shown, 0.98)
kickLights() -- again, for lights that streamed in during the settle step
task.wait(0.2)

-- the establishing shot: the lobby's own, or a crane shot over your character
local function revealShot()
	local R = CFG.Reveal
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local runState = ReplicatedStorage:FindFirstChild("RunState")
	local inRun = runState ~= nil and runState:GetAttribute("Mode") == "Run"
	local lob = R.Lobby
	if not inRun and lob and lob.From and (root.Position - lob.From).Magnitude < (lob.Near or 320) then
		return lob.From, lob.Look
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local right = look:Cross(Vector3.yAxis)
	return root.Position - look * (R.Behind or 60) + Vector3.new(0, R.Up or 44, 0) + right * (R.Side or 12), root.Position + look * (R.Ahead or 30)
end

local cam = workspace.CurrentCamera
local from, lookAt
if ready then
	from, lookAt = revealShot()
end

local function finish()
	conn:Disconnect()
	frameConn:Disconnect()
	player:SetAttribute("LoadingDone", true)
	gui:Destroy()
end

if not from or not cam then
	-- no world to show (it timed out): a plain fade
	whoosh()
	TweenService:Create(sky, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 }):Play()
	local t = 0
	while t < 0.6 do
		t += task.wait()
		starFade = math.clamp(t / 0.55, 0, 1)
		setFade("Logo", math.clamp(t / 0.5, 0, 1))
		setFade("Bottom", math.clamp(t / 0.3, 0, 1))
	end
	finish()
	return
end

local R = CFG.Reveal
-- the other guis wait until the camera lands
local hidden = {}
for _, g in ipairs(playerGui:GetChildren()) do
	if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
		g.Enabled = false
		table.insert(hidden, g)
	end
end
local function restoreGuis()
	for _, g in ipairs(hidden) do
		if g.Parent and not g.Enabled then g.Enabled = true end
	end
	table.clear(hidden)
end

local homeFov = cam.FieldOfView
local fromFov = R.Fov or homeFov
local k = 0
RunService:BindToRenderStep("LoadingReveal", Enum.RenderPriority.Camera.Value + 1, function()
	-- the camera module has just put the camera where it wants it (home): blend from the establishing shot into it
	local home = cam.CFrame
	local focus = cam.Focus.Position
	local e = k < 0.5 and 4 * k ^ 3 or 1 - (-2 * k + 2) ^ 3 / 2
	local pos = from:Lerp(home.Position, e) + Vector3.new(0, (R.Lift or 0) * math.sin(math.pi * e), 0)
	local cf = CFrame.lookAt(pos, lookAt:Lerp(focus, e))
	local land = math.clamp((e - 0.8) / 0.2, 0, 1)
	cam.CFrame = cf:Lerp(home, land * land * (3 - 2 * land))
	cam.FieldOfView = fromFov + (homeFov - fromFov) * e
end)
whoosh()
-- hold on the establishing shot behind the sky for a moment, so the world is drawn from there before it shows
task.wait(R.HoldSeconds or 0.3)

local skipped = false
local skipConn = UserInputService.InputBegan:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t.Name:find("Gamepad") then
		skipped = true
	end
end)
local startAt = os.clock()
local dur = R.Seconds or 2.4
local elapsed = 0
local last = os.clock()
while true do
	local now = os.clock()
	local step = now - last
	last = now
	local freeze = STUDIO and script:GetAttribute("LoadingRevealT")
	if skipped and elapsed < dur - (R.SkipSeconds or 0.4) then
		elapsed = dur - (R.SkipSeconds or 0.4)
	end
	if type(freeze) == "number" then
		elapsed = math.clamp(freeze, 0, 1) * dur
	else
		elapsed += step
	end
	local t = now - startAt
	sky.GroupTransparency = math.clamp(t / (R.SkyFade or 0.6), 0, 1)
	starFade = sky.GroupTransparency
	local lf = math.clamp(t / (R.LogoFade or 0.75), 0, 1)
	setFade("Logo", lf)
	logoScale.Scale = 1 - 0.1 * lf
	logo.Position = UDim2.fromOffset(gui.AbsoluteSize.X / 2, lockupY(gui.AbsoluteSize.Y) - 40 * lf * lf)
	setFade("Bottom", math.clamp(t / 0.3, 0, 1))
	k = math.clamp(elapsed / dur, 0, 1)
	if k >= (R.GuisAt or 0.9) then restoreGuis() end
	if k >= 1 then break end
	task.wait()
end
skipConn:Disconnect()
RunService:UnbindFromRenderStep("LoadingReveal")
cam.FieldOfView = homeFov
restoreGuis()
finish()
