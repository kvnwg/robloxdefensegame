-- TurretFx Lens: the whole picture looks different for a moment (s:Lens): only an Infinite turret may do that (s:Screen: your own, and
-- not on Settings > Performance). Colour drained, tinted, darker, two black bars like in the cinema. It always fades in and out,
-- never flashes; one at a time, and after one there is none for Data.TurretShow Lens.Gap seconds, however many such turrets stand.
-- The camera itself is left alone: the hit-stop, the wave sweep and the cutscenes own its zoom.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow).Lens

local Lens = {}
local now_ = nil -- { T0, D, Look }
local free = 0   -- server time from which the next one may start
local cc, gui, bars
local HOLES, PITCH = 18, 1.2 / 18 -- of a strip of film: how many on a bar, and how far apart (shares of the screen's width)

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
-- Strip = { Back, Speed }: the bars are a strip of film, holes and all, which runs backwards for Back seconds and then on, Speed holes a second }
-- Returns false when it may not (another one a moment ago).
function Lens.Start(at: number, seconds: number, look): boolean
	if at < free then return false end
	free = at + seconds + Cfg.Gap
	now_ = { T0 = at, D = seconds, Look = look }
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

-- how far the strip of film has run, in holes (it is wound back faster than it plays)
function Lens.Run(t: number, strip): number
	return t < strip.Back and -t * strip.Speed * 2.5 or -strip.Back * strip.Speed * 2.5 + (t - strip.Back) * strip.Speed
end

function Lens.Step(now: number)
	if not now_ then return end
	local k, look = Lens.Now(now)
	if not look then now_ = nil end
	if not cc or not cc.Parent then build() end
	cc.Enabled = look ~= nil
	if gui then gui.Enabled = look ~= nil and look.Bars ~= nil end
	if not look then return end
	cc.Saturation, cc.Contrast, cc.Brightness = -(look.Grey or 0) * k, (look.Contrast or 0) * k, -(look.Dark or 0) * k
	cc.TintColor = look.Tint and WHITE:Lerp(look.Tint, k) or WHITE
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
