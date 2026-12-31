-- TurretFx Lens: the whole picture looks different for a moment (s:Lens): only an Infinite turret may do that (s:Screen: your own, and
-- not on Settings > Performance). Colour drained, tinted, darker, two black bars like in the cinema. It always fades in and out,
-- never flashes; one at a time, and after one there is none for Data.TurretShow Lens.Gap seconds, however many such turrets stand.
-- A name on a bone may drop in from the top of the screen on a chain (Tag).
-- The camera itself is left alone: the hit-stop, the wave sweep and the cutscenes own its zoom.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow).Lens

local Lens = {}
local now_ = nil -- { T0, D, Look }
local free = 0   -- server time from which the next one may start
local cc, gui, bars, tag
local HOLES, PITCH = 18, 1.2 / 18 -- of a strip of film: how many on a bar, and how far apart (shares of the screen's width)

local TAG = Cfg.Tag
local function shape(parent, x: number, y: number, w: number, h: number, colour, round: number, z: number)
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.AnchorPoint, f.ZIndex = 0, colour, Vector2.new(0.5, 0.5), z
	f.Position, f.Size = UDim2.new(0.5, x, 0.5, y), UDim2.fromOffset(w, h)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(round, 0), f
	f.Parent = parent
	return f
end
local function words(parent, name: string, y: number, w: number, h: number, colour)
	local l = Instance.new("TextLabel")
	l.Name, l.BackgroundTransparency, l.TextScaled, l.TextColor3, l.ZIndex = name, 1, true, colour, 5
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- (as the boss's own name card, BannerController)
	l.AnchorPoint, l.Position, l.Size, l.Parent = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, y), UDim2.fromOffset(w, h), parent
	return l
end
-- the bone on its chain; it hangs from the middle of its holder, so turning the holder swings it from the top edge
local function buildTag()
	local W, H = TAG.Wide, TAG.High
	local holder = Instance.new("Frame")
	holder.Name, holder.BackgroundTransparency, holder.AnchorPoint, holder.Size = "Tag", 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(W, W)
	local size = Instance.new("UIScale")
	size.Parent = holder
	local y = TAG.Links * 34
	for i = -3, TAG.Links do -- (some above the pivot too: up to the edge of any screen)
		local l = shape(holder, 0, (i - 0.5) * 34 - H * 0.35, i % 2 == 1 and 22 or 8, 40, TAG.Chain, 0.5, 1)
		local line = Instance.new("UIStroke")
		line.Color, line.Thickness, line.Parent = i % 2 == 1 and TAG.Chain or TAG.Edge, i % 2 == 1 and 7 or 3, l
		if i % 2 == 1 then l.BackgroundTransparency = 1 end
	end
	for pass = 1, 2 do -- (the dark edge, and the bone on it)
		local c, e, z = pass == 1 and TAG.Edge or TAG.Bone, pass == 1 and 12 or 0, pass + 1
		shape(holder, 0, y, W * 0.8, H * 0.62 + e, c, 0.12, z)
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do shape(holder, sx * W * 0.41, y + sy * H * 0.24, H * 0.52 + e, H * 0.52 + e, c, 0.5, z) end
		end
	end
	words(holder, "Name", y - H * 0.09, W * 0.82, H * 0.36, TAG.Ink)
	words(holder, "Sub", y + H * 0.18, W * 0.7, H * 0.2, TAG.Sub)
	holder.Visible, holder.Parent = false, gui
	return holder
end

local function build()
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name, cc.Enabled, cc.Parent = "TurretLens", false, workspace.CurrentCamera
	local home = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not home then return end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "TurretLens", true, false, Cfg.Order, false
	bars = {}
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.AnchorPoint, f.Position = 0, Cfg.BarColour, Vector2.new(0, i), UDim2.fromScale(0, i)
		-- its holes, on one frame that slides along
		local strip = Instance.new("Frame")
		strip.Name, strip.BackgroundTransparency, strip.Size, strip.Visible, strip.Parent = "Strip", 1, UDim2.fromScale(1.2, 1), false, f
		for n = 1, HOLES do
			local h = Instance.new("Frame")
			h.BorderSizePixel, h.BackgroundColor3, h.AnchorPoint = 0, Cfg.HoleColour, Vector2.new(0.5, 0.5)
			h.Position, h.Size, h.Parent = UDim2.fromScale((n - 0.5) / HOLES, 0.5), UDim2.fromScale(0.45 / HOLES, 0.42), strip
			local round = Instance.new("UICorner")
			round.CornerRadius, round.Parent = UDim.new(0.25, 0), h
		end
		f.Parent = gui
		bars[i + 1] = f
	end
	gui.Parent = home
end

-- look = { Grey (0 to 1: colour drained), Tint (Color3), Dark (0 to 1), Contrast (0 to 1), Bars (share of the screen's height each),
-- Strip = { Back, Speed }: the bars are a strip of film, holes and all, which runs backwards for Back seconds and then on, Speed holes a second,
-- Tag = { Name, Sub, Of }: that on a bone which drops in on a chain, swings, and is pulled up again (on the side of the screen where Of,
-- a place in the world, isn't) }
-- Returns false when it may not (another one a moment ago).
function Lens.Start(at: number, seconds: number, look): boolean
	if at < free then return false end
	free = at + seconds + Cfg.Gap
	now_ = { T0 = at, D = seconds, Look = look, X = TAG.X }
	local cam = workspace.CurrentCamera
	if look.Tag and look.Tag.Of and cam and cam.CFrame:PointToObjectSpace(look.Tag.Of).X < 0 then now_.X = 1 - TAG.X end
	return true
end

local WHITE = Color3.new(1, 1, 1)
-- How strong it is now, 0 to 1, and its look (nil: nothing on); also for the pictures outside Studio.
function Lens.Now(now: number): (number, any)
	local o = now_
	if not o then return 0, nil end
	local t = now - o.T0
	if t >= o.D then return 0, nil end
	local k = math.clamp(math.min(t / Cfg.In, (o.D - t) / Cfg.Out), 0, 1)
	return k * k * (3 - 2 * k), o.Look
end

-- server time the one that is on began (for the pictures outside Studio)
function Lens.Since(): number return now_ and now_.T0 or 0 end
function Lens.Long(): number return now_ and now_.D or 0 end
function Lens.TagX(): number return now_ and now_.X or 0 end

-- how far the strip of film has run, in holes (it is wound back faster than it plays)
function Lens.Run(t: number, strip): number
	return t < strip.Back and -t * strip.Speed * 2.5 or -strip.Back * strip.Speed * 2.5 + (t - strip.Back) * strip.Speed
end

-- how far down the bone hangs (0 to 1, a little more when it falls) and how it swings (degrees), t seconds after the start of D
function Lens.Hang(t: number, D: number): (number, number)
	local k = math.clamp(t / TAG.In, 0, 1) - 1
	local down = 1 + 2.7 * k * k * k + 1.7 * k * k
	local up = math.clamp((t - D + TAG.Out) / TAG.Out, 0, 1)
	return down * (1 - up * up), TAG.Swing * math.exp(-TAG.Calm * t) * math.cos(2 * math.pi * TAG.Hz * t)
end

function Lens.Step(now: number)
	if not now_ then return end
	local k, look = Lens.Now(now)
	if not look then now_ = nil end
	if not cc or not cc.Parent then build() end
	cc.Enabled = look ~= nil
	if gui then gui.Enabled = look ~= nil and (look.Bars or look.Tag) ~= nil end
	if not look then return end
	cc.Saturation, cc.Contrast, cc.Brightness = -(look.Grey or 0) * k, (look.Contrast or 0) * k, -(look.Dark or 0) * k
	cc.TintColor = look.Tint and WHITE:Lerp(look.Tint, k) or WHITE
	if gui and (look.Tag or tag) then
		if not tag or not tag.Parent then tag = buildTag() end
		if tag.Visible ~= (look.Tag ~= nil) then tag.Visible = look.Tag ~= nil end
		if look.Tag then
			local down, turn = Lens.Hang(now - now_.T0, now_.D)
			local view = workspace.CurrentCamera.ViewportSize
			local f = math.clamp(math.min(view.Y / 720, view.X / 1100), 0.5, 1.4)
			local name, sub = tag:FindFirstChild("Name"), tag:FindFirstChild("Sub")
			if name.Text ~= look.Tag.Name then name.Text = look.Tag.Name end
			if sub.Text ~= look.Tag.Sub then sub.Text = look.Tag.Sub end
			tag:FindFirstChildOfClass("UIScale").Scale = f
			-- (its bone hangs TAG.Links links under the middle of the holder)
			tag.Position = UDim2.new(now_.X, 0, TAG.Y * down, -TAG.Links * 34 * f - (1 - down) * TAG.High * f)
			tag.Rotation = turn
		end
	end
	for _, f in ipairs(bars or {}) do
		if f.Visible ~= (look.Bars ~= nil) then f.Visible = look.Bars ~= nil end
	end
	if gui and look.Bars then
		local run = look.Strip and Lens.Run(now - now_.T0, look.Strip) % 1 or 0
		for _, f in ipairs(bars) do
			f.Size = UDim2.fromScale(1, look.Bars * k)
			local strip = f:FindFirstChild("Strip")
			if strip.Visible ~= (look.Strip ~= nil) then strip.Visible = look.Strip ~= nil end
			if look.Strip then strip.Position = UDim2.fromScale((run - 1) * PITCH, 0) end
		end
	end
end

return Lens
