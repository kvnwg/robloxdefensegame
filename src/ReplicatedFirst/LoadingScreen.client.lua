-- LoadingScreen (ReplicatedFirst): replaces the default Roblox loading screen.
-- Revamp 2026-12-14 (review docs/design-review/play-ui/): a painted Grasslands vista (sky, sun, clouds, three
-- layers of rolling hills that drift at different speeds, rising sparkles), the chunky gold "ROLL A / DEFENSE"
-- logo with a dark extrusion and a rolling die, a ribbon, and a 3D lineup of turrets (Data.UI.Loading.Showcase:
-- small Common, huge Infinite, a Legendary) standing on the near hill once Shared has replicated. Under them a
-- glossy gold progress bar with sliding stripes (ContentProvider:PreloadAsync on Data.Icons, then the profile and
-- the HUD) and a TIP pill (Data.UI.Tips). It leaves with a logo punch, a whoosh and a haptic tick.
-- Never blocks longer than Data.UI.Loading.MaxSeconds. Self-contained until Shared replicates.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CFG = {
	MaxSeconds = 15, MinSeconds = 1.2, TipSeconds = 4, FadeSeconds = 0.55,
	SettleSeconds = 2.5, SettleMaxSeconds = 5, SteadyFrames = 20, SteadyFrameMs = 40,
	TitleTop = "ROLL A", TitleMain = "DEFENSE", Ribbon = "ROLL  ·  BUILD  ·  DEFEND",
	Showcase = { "PebbleShooter", "TempestChoir", "AuroraIceSpire" },
}
local TIPS = {
	"Luck divides the odds: with x100 Luck, a 1 in 1K item is about 1 in 10.",
	"Luck multipliers chain! x2 then x3 means x6 Luck on your next roll.",
	"Clear wave 100 to unlock the next world.",
}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local SKY_TOP, SKY_MID, HORIZON = rgb(40, 100, 182), rgb(104, 172, 228), rgb(255, 222, 150)
local SUN = rgb(255, 248, 214)
local HILL_FAR, HILL_MID, HILL_NEAR, GROUND = rgb(136, 194, 168), rgb(78, 160, 100), rgb(44, 120, 74), rgb(24, 70, 48)
local INK, CHAR, WHITE = rgb(12, 12, 14), rgb(43, 43, 48), Color3.new(1, 1, 1)
local GOLD_TOP, GOLD, GOLD_DEEP, EXTRUDE = rgb(255, 242, 156), rgb(255, 202, 40), rgb(242, 128, 22), rgb(96, 44, 10)
local RED, RED_DEEP = rgb(227, 36, 43), rgb(120, 12, 18)
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local FONT_BODY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, p) end
local function stroke(p, t, c) return new("UIStroke", { Thickness = t, Color = c or INK, LineJoinMode = Enum.LineJoinMode.Round }, p) end
local function CK(t, c) return ColorSequenceKeypoint.new(t, c) end
local function NK(t, v) return NumberSequenceKeypoint.new(t, v) end

---------------------------------------------------------------- layers
local gui = new("ScreenGui", {
	Name = "LoadingScreen", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
-- back: the vista; middle: the 3D turrets; front: logo, bar, tip. Faded together at the end.
local back = new("CanvasGroup", { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = SKY_TOP, BorderSizePixel = 0, ZIndex = 1, Active = true }, gui)
local front = new("CanvasGroup", { Name = "Front", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, gui)
ReplicatedFirst:RemoveDefaultLoadingScreen()

---------------------------------------------------------------- vista
local sky = new("Frame", { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, back)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, SKY_TOP), CK(0.42, SKY_MID), CK(0.66, HORIZON), CK(1, HORIZON) }) }, sky)

-- sun with soft glow rings (sizes relative to the screen height)
local sunRings = {}
for i, s in ipairs({ { 0.8, 0.95 }, { 0.54, 0.9 }, { 0.34, 0.72 }, { 0.2, 0 } }) do
	local f = new("Frame", {
		Name = "Sun" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.73, 0.5), Size = UDim2.fromScale(s[1], s[1]),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = i == 4 and SUN or HORIZON:Lerp(WHITE, 0.5),
		BackgroundTransparency = s[2], BorderSizePixel = 0,
	}, back)
	corner(f)
	sunRings[i] = { Frame = f, Base = s[1] }
end

-- clouds: puffs of three capsules drifting to the right and wrapping around
local clouds = {}
local function cloud(x, y, s, speed)
	local c = new("Frame", { Name = "Cloud", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(0.3 * s, 0.1 * s),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1 }, back)
	for _, p in ipairs({ { 0.5, 0.62, 1, 0.62 }, { 0.32, 0.5, 0.42, 0.85 }, { 0.62, 0.42, 0.46, 1 } }) do
		local puff = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(p[3], p[4]),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0 }, c)
		corner(puff)
	end
	table.insert(clouds, { Frame = c, X = x, Y = y, Speed = speed })
end
cloud(0.12, 0.14, 1.2, 0.006)
cloud(0.42, 0.24, 0.8, 0.009)
cloud(0.9, 0.12, 1, 0.007)
cloud(0.66, 0.34, 0.6, 0.012)

-- hills: big circles whose top arcs make the skyline; each layer is one frame that sways (parallax drift)
local hillLayers = {}
local function hillLayer(name, color, z, amp, speed, circles)
	local layer = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, back)
	for _, c in ipairs(circles) do
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.fromScale(c[3], c[3]),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
		}, layer)
		corner(f)
	end
	table.insert(hillLayers, { Frame = layer, Amp = amp, Speed = speed })
	return layer
end
local far = hillLayer("HillsFar", HILL_FAR, 2, 0.006, 0.11, { { 0.08, 0.55, 0.62 }, { 0.42, 0.6, 0.7 }, { 0.78, 0.53, 0.6 }, { 1.08, 0.58, 0.6 } })
local mid = hillLayer("HillsMid", HILL_MID, 3, 0.012, 0.09, { { -0.02, 0.63, 0.55 }, { 0.3, 0.68, 0.6 }, { 0.66, 0.65, 0.5 }, { 1.02, 0.62, 0.55 } })
-- little trees along the mid ridge (round crowns on a short trunk)
for _, t in ipairs({ { 0.06, 0.62, 1 }, { 0.11, 0.625, 0.8 }, { 0.17, 0.645, 1.1 }, { 0.6, 0.655, 0.9 }, { 0.86, 0.615, 1.2 }, { 0.92, 0.62, 0.85 } }) do
	local s = 0.07 * t[3]
	local tree = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(t[1], t[2] + 0.02), Size = UDim2.fromScale(s, s * 1.35),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 3 }, mid)
	new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.16, 0.42),
		BackgroundColor3 = rgb(58, 92, 60), BorderSizePixel = 0, ZIndex = 3 }, tree)
	corner(new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 0.74),
		BackgroundColor3 = HILL_MID:Lerp(rgb(30, 90, 60), 0.35), BorderSizePixel = 0, ZIndex = 3 }, tree))
end
local near = hillLayer("HillsNear", HILL_NEAR, 4, 0.018, 0.07, { { 0.5, 0.71, 1.5 }, { -0.04, 0.76, 0.7 }, { 1.04, 0.75, 0.7 } })
local ground = new("Frame", { Name = "Ground", Position = UDim2.fromScale(0, 0.82), Size = UDim2.fromScale(1, 0.2), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, back)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(HILL_NEAR, GROUND), Transparency = NumberSequence.new({ NK(0, 1), NK(0.25, 0), NK(1, 0) }) }, ground)

-- sparkles drifting up out of the grass
local sparkles = {}
for i = 1, 16 do
	local d = 0.006 + (i % 3) * 0.003
	local s = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(d, d), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = i % 4 == 0 and GOLD_TOP or WHITE, BorderSizePixel = 0, ZIndex = 6 }, back)
	corner(s)
	sparkles[i] = { Frame = s, X = (i * 0.137) % 1, Speed = 0.03 + (i % 5) * 0.008, Phase = (i * 0.29) % 1 }
end

-- vignette: darker top and bottom keep the logo and the bar readable
local topShade = new("Frame", { Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = rgb(10, 24, 50), BorderSizePixel = 0, ZIndex = 7 }, back)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NK(0, 0.45), NK(1, 1) }) }, topShade)
local botShade = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.26), BackgroundColor3 = rgb(6, 20, 14), BorderSizePixel = 0, ZIndex = 7 }, back)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NK(0, 1), NK(1, 0.3) }) }, botShade)

---------------------------------------------------------------- logo
local logo = new("Frame", {
	Name = "Logo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromScale(0.62, 0.34),
	BackgroundTransparency = 1, Rotation = -3,
}, front)
new("UIAspectRatioConstraint", { AspectRatio = 2.45 }, logo)
local logoScale = new("UIScale", {}, logo)
local logoStrokes, logoShadows = {}, {}
local function logoText(name, text, pos, size)
	-- dark extrusion under the face for depth
	local shadow = new("TextLabel", {
		Name = name .. "Extrude", AnchorPoint = Vector2.new(0.5, 0), Position = pos, Size = size, BackgroundTransparency = 1,
		FontFace = FONT, Text = text, TextColor3 = EXTRUDE, TextScaled = true, ZIndex = 1,
	}, logo)
	table.insert(logoStrokes, stroke(shadow, 5, EXTRUDE))
	table.insert(logoShadows, { Label = shadow, Pos = pos })
	local face = new("TextLabel", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = pos, Size = size, BackgroundTransparency = 1,
		FontFace = FONT, Text = text, TextColor3 = WHITE, TextScaled = true, ZIndex = 2,
	}, logo)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, GOLD_TOP), CK(0.45, GOLD), CK(1, GOLD_DEEP) }) }, face)
	table.insert(logoStrokes, stroke(face, 5, INK))
	return face
end
local topText = logoText("Top", CFG.TitleTop, UDim2.fromScale(0.44, 0), UDim2.fromScale(0.6, 0.36))
local mainText = logoText("Main", CFG.TitleMain, UDim2.fromScale(0.5, 0.3), UDim2.fromScale(1, 0.6))

-- the die: rolls on the "ROLL A" line, tumbling and changing faces, then rests on a six
local dieHolder = new("Frame", {
	Name = "DieHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.83, 0.15), Size = UDim2.fromScale(0.27, 0.27),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 3,
}, logo)
new("UIAspectRatioConstraint", {}, dieHolder)
local die = new("Frame", { Name = "Die", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, dieHolder)
corner(die, UDim.new(0.22, 0))
local dieStroke = stroke(die, 4)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, WHITE), CK(0.7, rgb(236, 234, 244)), CK(1, rgb(196, 192, 214)) }) }, die)
local PIP_POS = { { 0.26, 0.26 }, { 0.74, 0.26 }, { 0.26, 0.5 }, { 0.5, 0.5 }, { 0.74, 0.5 }, { 0.26, 0.74 }, { 0.74, 0.74 } }
local FACES = { { 4 }, { 1, 7 }, { 1, 4, 7 }, { 1, 2, 6, 7 }, { 1, 2, 4, 6, 7 }, { 1, 2, 3, 5, 6, 7 } }
local pips = {}
for i, p in ipairs(PIP_POS) do
	local pip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.19, 0.19),
		BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 4 }, die)
	corner(pip)
	pips[i] = pip
end
local function showFace(n)
	local on = {}
	for _, k in ipairs(FACES[n]) do on[k] = true end
	for i, pip in ipairs(pips) do pip.Visible = on[i] == true end
end
showFace(6)

-- ribbon under the logo
local ribbon = new("Frame", {
	Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.485), Size = UDim2.fromScale(0.36, 0.068),
	BackgroundTransparency = 1, Rotation = -3,
}, front)
new("UISizeConstraint", { MinSize = Vector2.new(220, 26), MaxSize = Vector2.new(520, 52) }, ribbon)
for _, side in ipairs({ -1, 1 }) do -- folded tails behind the band
	local tail = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5 + side * 0.5, side * -2, 0.62, 0), Size = UDim2.fromScale(0.13, 0.86),
		BackgroundColor3 = RED_DEEP, BorderSizePixel = 0, ZIndex = 1 }, ribbon)
	corner(tail, UDim.new(0, 5))
	stroke(tail, 3)
end
local band = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, ribbon)
corner(band, UDim.new(0, 7))
stroke(band, 3)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, rgb(255, 92, 96)), CK(0.55, RED), CK(1, rgb(176, 20, 28)) }) }, band)
local ribbonText = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 0.72, 0),
	BackgroundTransparency = 1, FontFace = FONT, Text = CFG.Ribbon, TextColor3 = WHITE, TextScaled = true, ZIndex = 3 }, band)
stroke(ribbonText, 2, RED_DEEP)

---------------------------------------------------------------- progress bar + tip
local bar = new("Frame", {
	Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.855), Size = UDim2.new(0.46, 0, 0, 24),
	BackgroundColor3 = CHAR, BorderSizePixel = 0,
}, front)
new("UISizeConstraint", { MinSize = Vector2.new(240, 0), MaxSize = Vector2.new(560, 9999) }, bar)
corner(bar)
local barStroke = stroke(bar, 3)
local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0.03, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, bar)
corner(fill)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, GOLD_TOP), CK(0.5, GOLD), CK(0.72, GOLD), CK(1, GOLD_DEEP) }) }, fill)
-- sliding stripes, kept clear of the rounded ends
local stripeClip = new("Frame", { Name = "Stripes", Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), BackgroundTransparency = 1,
	ClipsDescendants = true, ZIndex = 3 }, fill)
local stripes = {}
for i = 0, 40 do
	stripes[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 8, 2, 0), Rotation = 30, BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 3 }, stripeClip)
end
local percent = new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 60, 0.78, 0),
	BackgroundTransparency = 1, FontFace = FONT, Text = "0%", TextColor3 = WHITE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }, bar)
stroke(percent, 2)
local status = new("TextLabel", { Name = "Status", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 7), Size = UDim2.new(1, 0, 0, 18),
	BackgroundTransparency = 1, FontFace = FONT, Text = "Loading...", TextColor3 = rgb(226, 236, 228), TextScaled = true, ZIndex = 5 }, bar)
stroke(status, 2)

local tipPill = new("Frame", {
	Name = "Tip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.new(0.62, 0, 0, 34),
	BackgroundColor3 = CHAR, BackgroundTransparency = 0.08, BorderSizePixel = 0,
}, front)
new("UISizeConstraint", { MaxSize = Vector2.new(780, 9999) }, tipPill)
corner(tipPill)
stroke(tipPill, 3)
local tipTag = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.new(0, 52, 1, -10),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, tipPill)
corner(tipTag)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ CK(0, GOLD_TOP), CK(0.6, GOLD), CK(1, GOLD_DEEP) }) }, tipTag)
new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.72), BackgroundTransparency = 1,
	FontFace = FONT, Text = "TIP", TextColor3 = rgb(70, 36, 6), TextScaled = true, ZIndex = 3 }, tipTag)
local tip = new("TextLabel", { Position = UDim2.new(0, 66, 0, 4), Size = UDim2.new(1, -80, 1, -8), BackgroundTransparency = 1, FontFace = FONT_BODY,
	Text = "", TextColor3 = WHITE, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, tipPill)
local tipMax = new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 9 }, tip)

---------------------------------------------------------------- 3D turrets on the hill (once Shared is here)
local showcase -- { Frame = ViewportFrame, Models = { {Model, Base, Center, Speed, Phase} } }
-- bounds of the parts you can see (the invisible hitbox is smaller than the art, and models with a PrimaryPart
-- ignore WorldPivot, so they are placed by these bounds instead)
local function visibleBounds(model)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local h = p.Size / 2
			for _, c in ipairs({ Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1),
				Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1) }) do
				local w = p.CFrame:PointToWorldSpace(h * c)
				lo, hi = lo:Min(w), hi:Max(w)
			end
		end
	end
	if lo.X == math.huge then
		local cf, size = model:GetBoundingBox()
		return cf.Position - size / 2, cf.Position + size / 2
	end
	return lo, hi
end
local function buildShowcase(Data, Util)
	local okC, Catalog = pcall(require, Util:WaitForChild("ItemCatalog", 5))
	local okM, Models = pcall(require, Util:WaitForChild("ItemModels", 5))
	if not (okC and okM and Catalog and Models) then return end
	local vf = new("ViewportFrame", {
		Name = "Showcase", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.805), Size = UDim2.fromScale(0.9, 0.29),
		BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 2, Ambient = rgb(168, 172, 186), LightColor = rgb(255, 242, 214),
		LightDirection = Vector3.new(-0.8, -1, -0.5),
	}, gui)
	local list, x, maxH = {}, 0, 0
	for _, id in ipairs(CFG.Showcase) do
		local item = Catalog.ById and Catalog.ById[id]
		local ok, model = pcall(function() return item and Models.Build(item) end)
		if ok and model then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BaseScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail")
					or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
					d:Destroy()
				end
			end
			model:PivotTo(CFrame.new())
			local lo, hi = visibleBounds(model)
			local size = hi - lo
			local w = math.max(size.X, size.Z)
			-- offset that puts the visible base centre on the origin
			table.insert(list, { Model = model, W = w, H = size.Y, Offset = Vector3.new(-(lo.X + hi.X) / 2, -lo.Y, -(lo.Z + hi.Z) / 2) })
			maxH = math.max(maxH, size.Y)
		end
	end
	if #list == 0 then vf:Destroy() return end
	-- biggest in the middle: order small, big, medium
	table.sort(list, function(a, b) return a.H < b.H end)
	local order = #list == 3 and { list[1], list[3], list[2] } or list
	local gap = maxH * 0.22
	local total = 0
	for i, e in ipairs(order) do total += e.W + (i > 1 and gap or 0) end
	x = -total / 2
	local entries = {}
	for i, e in ipairs(order) do
		x += e.W / 2
		local base = CFrame.new(x, 0, 0) * CFrame.new(e.Offset) -- model pivot with its visible base centred at (x, 0, 0)
		e.Model:PivotTo(base)
		e.Model.Parent = vf
		-- a soft round shadow on the grass under each turret
		local shadow = Instance.new("Part")
		shadow.Shape = Enum.PartType.Cylinder
		shadow.Size = Vector3.new(0.05, e.W * 0.86, e.W * 0.86)
		shadow.CFrame = CFrame.new(x, 0.03, 0) * CFrame.Angles(0, 0, math.rad(90))
		-- opaque: translucent parts in a ViewportFrame draw over the model
		shadow.Color = HILL_NEAR:Lerp(GROUND, 0.55)
		shadow.Material = Enum.Material.SmoothPlastic
		shadow.Parent = vf
		table.insert(entries, { Model = e.Model, Base = base, Center = CFrame.new(x, 0, 0), Speed = 0.35 + 0.1 * i, Phase = i * 1.7 })
		x += e.W / 2 + gap
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.Parent = vf
	vf.CurrentCamera = cam
	-- fit the row (width) and the tallest turret (height) in the frame's aspect
	local abs = vf.AbsoluteSize
	local aspect = (abs.X > 0 and abs.Y > 0) and abs.X / abs.Y or 3
	local vfov = math.rad(cam.FieldOfView)
	local hfov = 2 * math.atan(math.tan(vfov / 2) * aspect)
	local dist = math.max((total * 0.5 * 1.1) / math.tan(hfov / 2), (maxH * 0.5 * 1.22) / math.tan(vfov / 2))
	local look = Vector3.new(0, maxH * 0.47, 0)
	cam.CFrame = CFrame.lookAt(look + Vector3.new(0, dist * 0.16, dist), look)
	showcase = { Frame = vf, Models = entries }
	TweenService:Create(vf, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
end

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
				CFG[k] = v
			end
			if type(UI.Tips) == "table" and #UI.Tips > 0 then
				TIPS = UI.Tips
			end
			topText.Text, mainText.Text, ribbonText.Text = CFG.TitleTop, CFG.TitleMain, CFG.Ribbon
			for _, s in ipairs(logoShadows) do
				s.Label.Text = s.Label.Name == "TopExtrude" and CFG.TitleTop or CFG.TitleMain
			end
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
	local util = shared:WaitForChild("Util", 5)
	if util then buildShowcase(data, util) end
end)

---------------------------------------------------------------- sizes that follow the screen
local function layout()
	local H = gui.AbsoluteSize.Y
	if H <= 0 then return end
	local s = math.clamp(H / 772, 0.45, 1.6)
	for _, st in ipairs(logoStrokes) do st.Thickness = math.max(2.5, 5.5 * s) end
	dieStroke.Thickness = math.max(2.5, 4 * s)
	for _, e in ipairs(logoShadows) do
		e.Label.Position = e.Pos + UDim2.fromOffset(0, math.floor(math.max(3, 9 * s)))
	end
	local bh = math.floor(math.clamp(H * 0.036, 18, 30))
	bar.Size = UDim2.new(0.46, 0, 0, bh)
	barStroke.Thickness = math.max(2, 3 * s)
	status.Size = UDim2.new(1, 0, 0, math.floor(math.clamp(H * 0.024, 11, 18)))
	percent.Size = UDim2.new(0, bh * 2.6, 0.74, 0)
	for i, st in pairs(stripes) do
		st.Size = UDim2.new(0, math.max(5, math.floor(bh * 0.35)), 2, 0)
	end
	local th = math.floor(math.clamp(H * 0.05, 24, 38))
	tipPill.Size = UDim2.new(0.62, 0, 0, th)
	tipTag.Size = UDim2.new(0, math.floor(th * 1.5), 1, -10)
	tip.Position = UDim2.new(0, math.floor(th * 1.5) + 14, 0, 3)
	tip.Size = UDim2.new(1, -(math.floor(th * 1.5) + 26), 1, -6)
	tipMax.MaxTextSize = math.floor(math.clamp(H * 0.022, 10, 18))
	-- stack from the bottom in pixels, so the status line never runs under the tip on short (phone) screens
	local sh = status.Size.Y.Offset
	local tipTop = H * 0.95 - th / 2
	local barTop = math.min(H * 0.855 - bh / 2, tipTop - 8 - sh - 7 - bh)
	bar.Position = UDim2.new(0.5, 0, 0, math.floor(barTop + bh / 2))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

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
RunService.RenderStepped:Connect(function(dt)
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
local function targetProgress()
	local p = 0.55 * (preloadFinished and 1 or math.clamp(preloadDone / math.max(preloadTotal, 1), 0, 1))
	if player:GetAttribute("DataLoaded") then p += 0.2 end
	if hudReady() then p += 0.1 end
	if worldReady() then p += 0.05 end
	return p + 0.1 * settleFrac()
end
local function statusText()
	if not preloadFinished then
		return "Loading assets..."
	elseif not player:GetAttribute("DataLoaded") then
		return "Loading your profile..."
	elseif not hudReady() then
		return "Building the HUD..."
	elseif not worldReady() then
		return "Stepping into the world..."
	elseif not settled() then
		return "Lighting up the world..."
	end
	return "Ready!"
end

local tipIndex = math.random(1, math.max(#TIPS, 1))
local function nextTip()
	tipIndex = tipIndex % #TIPS + 1
	tip.TextTransparency = 1
	tip.Text = tostring(TIPS[tipIndex])
	TweenService:Create(tip, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
end
nextTip()
local lastTip = os.clock()

---------------------------------------------------------------- animation
local shown = 0
local face, lastFace = 6, 0
local conn = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local el = now - t0
	-- vista
	for _, L in ipairs(hillLayers) do
		L.Frame.Position = UDim2.fromScale(L.Amp * math.sin(el * L.Speed * math.pi * 2 * 0.25), 0)
	end
	for _, c in ipairs(clouds) do
		local x = (c.X + el * c.Speed) % 1.4 - 0.2
		c.Frame.Position = UDim2.fromScale(x, c.Y)
	end
	for i, r in ipairs(sunRings) do
		if i < 4 then
			local k = r.Base * (1 + 0.04 * math.sin(el * 1.3 + i))
			r.Frame.Size = UDim2.fromScale(k, k)
		end
	end
	for _, sp in ipairs(sparkles) do
		local t = (sp.Phase + el * sp.Speed) % 1
		sp.Frame.Position = UDim2.fromScale(sp.X + 0.015 * math.sin(el * 1.5 + sp.Phase * 6), 0.95 - t * 0.6)
		sp.Frame.BackgroundTransparency = 0.15 + 0.85 * math.abs(t * 2 - 1) ^ 2
	end
	-- the die tumbles along, changing faces, then lands on a six
	local cycle = el % 1.8
	if cycle < 1.0 then
		die.Rotation = (1 - (1 - cycle) ^ 2) * 360
		die.Position = UDim2.new(0.5, 0, 0.5 - 0.5 * math.sin(cycle * math.pi), 0)
		if now - lastFace > 0.16 then
			lastFace = now
			face = face % 6 + 1
			showFace(face)
		end
	else
		local settle = math.clamp((cycle - 1.0) / 0.25, 0, 1)
		die.Rotation = 0
		die.Position = UDim2.fromScale(0.5, 0.5 + 0.06 * math.sin(settle * math.pi))
		if face ~= 6 then
			face = 6
			showFace(6)
		end
	end
	logoScale.Scale = 1 + 0.015 * math.sin(el * 2.2)
	-- turrets turn slowly
	if showcase then
		for _, m in ipairs(showcase.Models) do
			local a = math.rad(200) + math.sin(el * m.Speed + m.Phase) * 0.9
			m.Model:PivotTo(m.Center * CFrame.Angles(0, a, 0) * m.Center:Inverse() * m.Base)
		end
	end
	-- progress
	shown += (targetProgress() - shown) * math.min(1, dt * 6)
	fill.Size = UDim2.fromScale(math.clamp(shown, 0.04, 1), 1)
	local w = stripeClip.AbsoluteSize.X
	local step = math.max(14, bar.AbsoluteSize.Y * 1.1)
	local off = (el * step * 1.4) % step
	for i, st in pairs(stripes) do
		local px = i * step - off
		st.Visible = px <= w + step
		st.Position = UDim2.new(0, px, 0.5, 0)
	end
	percent.Text = math.floor(shown * 100 + 0.5) .. "%"
	status.Text = statusText()
	if now - lastTip > (CFG.TipSeconds or 4) then
		lastTip = now
		nextTip()
	end
end)

---------------------------------------------------------------- finish
while true do
	local el = os.clock() - t0
	local ready = player:GetAttribute("DataLoaded") == true and hudReady() and worldReady()
	if ready and not settleAt then settleAt = os.clock() end
	if (ready and settled() and el >= (CFG.MinSeconds or 1.2)) or el >= (CFG.MaxSeconds or 15) then
		break
	end
	task.wait(0.1)
end
shown = math.max(shown, 0.98)
task.wait(0.25)

-- a whoosh and a light tick as it opens (the controllers are running by now)
local function controller(name)
	local ps = player:FindFirstChild("PlayerScripts")
	local folder = ps and ps:FindFirstChild("Controllers")
	local mod = folder and folder:FindFirstChild(name)
	if not mod then return nil end
	local ok, m = pcall(require, mod)
	return ok and m or nil
end
task.spawn(function()
	local audio = controller("AudioController")
	if audio and audio.Play then pcall(audio.Play, "BuildOpen") end
	local haptic = controller("HapticController")
	if haptic and haptic.Play then pcall(haptic.Play, "UIClick") end
end)

local punch = TweenService:Create(logoScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 })
punch:Play()
task.wait(0.14)
local info = TweenInfo.new(CFG.FadeSeconds or 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
TweenService:Create(front, info, { GroupTransparency = 1 }):Play()
local fade = TweenService:Create(back, info, { GroupTransparency = 1 })
fade:Play()
if showcase then
	TweenService:Create(showcase.Frame, info, { ImageTransparency = 1 }):Play()
end
-- don't depend on the tween finishing (it stalls when the client isn't rendering)
local done = false
fade.Completed:Once(function() done = true end)
local deadline = os.clock() + (CFG.FadeSeconds or 0.55) + 1
while not done and os.clock() < deadline do task.wait(0.05) end
conn:Disconnect()
gui:Destroy()
