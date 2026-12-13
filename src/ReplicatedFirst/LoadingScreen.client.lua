-- LoadingScreen (ReplicatedFirst, Luxury pass 4): replaces the default Roblox loading screen.
-- Stylized "ROLL A DEFENSE" logo with a spinning die, rotating tips (Shared.Data.UI.Tips), a progress bar
-- (ContentProvider:PreloadAsync on the UI icons from Shared.Data.Icons, then waiting for the profile and
-- the HUD), and a fade-out once Player.DataLoaded is set and the HUD / roll bar are built.
-- Never blocks longer than Data.UI.Loading.MaxSeconds (15 s). Self-contained until Shared replicates.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CFG = { MaxSeconds = 15, MinSeconds = 1.2, TipSeconds = 3.5, FadeSeconds = 0.6, Title = "ROLL A DEFENSE", Subtitle = "Roll. Build. Defend." }
local TIPS = {
	"Luck divides the odds: with x100 Luck, a 1 in 1K item is about 1 in 10.",
	"Luck multipliers chain! x2 then x3 means x6 Luck on your next roll.",
	"You can place only one turret of each type. Replace old ones with rarer rolls.",
	"Clear wave 100 to unlock the next world.",
}

local NAVY = Color3.fromRGB(22, 16, 48)
local PURPLE = Color3.fromRGB(70, 44, 140)
local STROKE = Color3.fromRGB(12, 8, 30)
local YELLOW = Color3.fromRGB(255, 214, 72)
local ORANGE = Color3.fromRGB(255, 140, 50)
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(196, 188, 228)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(p, r, scale)
	return new("UICorner", { CornerRadius = scale and UDim.new(r, 0) or UDim.new(0, r) }, p)
end

local function stroke(p, t, c)
	return new("UIStroke", { Thickness = t, Color = c or STROKE, LineJoinMode = Enum.LineJoinMode.Round }, p)
end

---------------------------------------------------------------- build
local gui = new("ScreenGui", {
	Name = "LoadingScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
local root = new("CanvasGroup", {
	Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0, Active = true,
}, gui)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(PURPLE, NAVY) }, root)
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- soft rotating rays behind the die
local rays = new("Frame", {
	Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(1.1, 1.1),
	BackgroundTransparency = 1, SizeConstraint = Enum.SizeConstraint.RelativeYY,
}, root)
for i = 0, 5 do
	local r = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.07, 0, 1, 0),
		Rotation = i * 30, BackgroundColor3 = YELLOW, BackgroundTransparency = 0.82, BorderSizePixel = 0,
	}, rays)
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.2), NumberSequenceKeypoint.new(0.58, 0.2), NumberSequenceKeypoint.new(1, 1),
		}),
	}, r)
end

-- the die: white rounded cube face with pips, spinning and bobbing; the face changes as it "rolls"
local dieHolder = new("Frame", {
	Name = "DieHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.2, 0.2),
	BackgroundTransparency = 1, SizeConstraint = Enum.SizeConstraint.RelativeYY,
}, root)
new("UISizeConstraint", { MinSize = Vector2.new(70, 70), MaxSize = Vector2.new(170, 170) }, dieHolder)
local shadow = new("Frame", {
	Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1.12), Size = UDim2.fromScale(0.8, 0.14),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0,
}, dieHolder)
corner(shadow, 0.5, true)
local die = new("Frame", {
	Name = "Die", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = WHITE, BorderSizePixel = 0,
}, dieHolder)
corner(die, 0.22, true)
stroke(die, 5)
new("UIGradient", { Rotation = 45, Color = ColorSequence.new(WHITE, Color3.fromRGB(205, 200, 230)) }, die)
local PIP_POS = {
	{ 0.25, 0.25 }, { 0.75, 0.25 }, { 0.25, 0.5 }, { 0.5, 0.5 }, { 0.75, 0.5 }, { 0.25, 0.75 }, { 0.75, 0.75 },
}
-- which of the 7 pip spots show for each face
local FACES = {
	{ 4 }, { 1, 7 }, { 1, 4, 7 }, { 1, 2, 6, 7 }, { 1, 2, 4, 6, 7 }, { 1, 2, 3, 5, 6, 7 },
}
local pips = {}
for i, p in ipairs(PIP_POS) do
	local pip = new("Frame", {
		Name = "Pip" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.18, 0.18),
		BackgroundColor3 = Color3.fromRGB(40, 30, 80), BorderSizePixel = 0,
	}, die)
	corner(pip, 0.5, true)
	pips[i] = pip
end
local function showFace(n)
	local on = {}
	for _, k in ipairs(FACES[n]) do on[k] = true end
	for i, pip in ipairs(pips) do
		pip.Visible = on[i] == true
		pip.BackgroundColor3 = n == 6 and Color3.fromRGB(220, 50, 80) or Color3.fromRGB(40, 30, 80)
	end
end
showFace(6)

-- logo
local title = new("TextLabel", {
	Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.13),
	BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), Text = CFG.Title, TextColor3 = WHITE, TextScaled = true,
}, root)
new("UITextSizeConstraint", { MaxTextSize = 96, MinTextSize = 20 }, title)
new("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 150)),
		ColorSequenceKeypoint.new(0.5, YELLOW),
		ColorSequenceKeypoint.new(1, ORANGE),
	}),
}, title)
stroke(title, 4)
local titleScale = new("UIScale", {}, title)
local subtitle = new("TextLabel", {
	Name = "Subtitle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.615), Size = UDim2.fromScale(0.7, 0.05),
	BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), Text = CFG.Subtitle, TextColor3 = MUTED, TextScaled = true,
}, root)
new("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 12 }, subtitle)
stroke(subtitle, 2)

-- progress bar
local barBack = new("Frame", {
	Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.73), Size = UDim2.new(0.5, 0, 0, 22),
	BackgroundColor3 = Color3.fromRGB(26, 20, 54), BorderSizePixel = 0,
}, root)
new("UISizeConstraint", { MinSize = Vector2.new(220, 0), MaxSize = Vector2.new(520, 9999) }, barBack)
corner(barBack, 11)
stroke(barBack, 3)
local barFill = new("Frame", {
	Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0,
}, barBack)
corner(barFill, 11)
local fillGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ORANGE), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 244, 150)), ColorSequenceKeypoint.new(1, ORANGE),
	}),
}, barFill)
local status = new("TextLabel", {
	Name = "Status", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.new(1, 0, 0, 20),
	BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), Text = "Loading...", TextColor3 = MUTED, TextScaled = true,
}, barBack)
new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 10 }, status)

-- tips
local tip = new("TextLabel", {
	Name = "Tip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.87), Size = UDim2.fromScale(0.8, 0.08),
	BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold), Text = "", TextColor3 = WHITE, TextScaled = true, TextWrapped = true,
}, root)
new("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 11 }, tip)
new("UISizeConstraint", { MaxSize = Vector2.new(760, 9999) }, tip)
stroke(tip, 1.5)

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
			title.Text = CFG.Title
			subtitle.Text = CFG.Subtitle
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
	-- give the data task a moment to collect the icon list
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

local function targetProgress()
	local p = 0.6 * (preloadFinished and 1 or math.clamp(preloadDone / math.max(preloadTotal, 1), 0, 1))
	if player:GetAttribute("DataLoaded") then p += 0.25 end
	if hudReady() then p += 0.15 end
	return p
end

local function statusText()
	if not preloadFinished then
		return "Loading assets..."
	elseif not player:GetAttribute("DataLoaded") then
		return "Loading your profile..."
	elseif not hudReady() then
		return "Building the HUD..."
	end
	return "Ready!"
end

-- tip rotation
local tipIndex = math.random(1, math.max(#TIPS, 1))
local function nextTip()
	tipIndex = tipIndex % #TIPS + 1
	tip.TextTransparency = 1
	tip.Text = "TIP: " .. tostring(TIPS[tipIndex])
	TweenService:Create(tip, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
end
nextTip()
local lastTip = os.clock()

-- animation
local shown = 0
local face, lastFace = 6, 0
local conn = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local el = now - t0
	rays.Rotation = (el * 20) % 360
	-- die: tumbling spin with a bounce, face changes every 0.18 s while it spins fast
	local cycle = el % 1.6
	local spinning = cycle < 1.0
	if spinning then
		die.Rotation = (1 - (1 - cycle) ^ 2) * 360
		local hop = math.sin(cycle / 1.0 * math.pi)
		die.Position = UDim2.new(0.5, 0, 0.5, -hop * 26)
		shadow.Size = UDim2.fromScale(0.8 - 0.3 * hop, 0.14)
		shadow.BackgroundTransparency = 0.6 + 0.25 * hop
		if now - lastFace > 0.18 then
			lastFace = now
			face = face % 6 + 1
			showFace(face)
		end
	else
		die.Rotation = 0
		die.Position = UDim2.fromScale(0.5, 0.5)
		if face ~= 6 then
			face = 6
			showFace(6)
		end
	end
	titleScale.Scale = 1 + 0.025 * math.sin(el * 2.4)
	fillGrad.Offset = Vector2.new(((el * 0.6) % 2) - 1, 0)
	-- progress
	shown += (targetProgress() - shown) * math.min(1, dt * 6)
	barFill.Size = UDim2.fromScale(math.clamp(shown, 0.03, 1), 1)
	status.Text = statusText() .. "  " .. math.floor(shown * 100 + 0.5) .. "%"
	if now - lastTip > (CFG.TipSeconds or 3.5) then
		lastTip = now
		nextTip()
	end
end)

---------------------------------------------------------------- finish
while true do
	local el = os.clock() - t0
	local ready = player:GetAttribute("DataLoaded") == true and hudReady()
	if (ready and el >= (CFG.MinSeconds or 1.2)) or el >= (CFG.MaxSeconds or 15) then
		break
	end
	task.wait(0.1)
end
shown = math.max(shown, 0.98)
task.wait(0.2)
local fade = TweenService:Create(root, TweenInfo.new(CFG.FadeSeconds or 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
	GroupTransparency = 1,
})
fade:Play()
-- don't depend on the tween finishing (it stalls when the client isn't rendering)
local done = false
fade.Completed:Once(function() done = true end)
local deadline = os.clock() + (CFG.FadeSeconds or 0.6) + 1
while not done and os.clock() < deadline do task.wait(0.05) end
conn:Disconnect()
gui:Destroy()
