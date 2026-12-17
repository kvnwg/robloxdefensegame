-- RarityText: tier names drawn in their tier's own colour ramp and, from Epic up, brought to life
-- (user request 2026-12-14: "different rarities should have different colours, at a certain point the rarity text
-- should have some sort of glowing animation or a smoky animation ... to really add umph"). Styles: Data.UI.RarityText.
--   RarityText.Apply(label, tierId)                  colour ramp + its animation (Shine / Drift / Rainbow): list rows
--   RarityText.Apply(label, tierId, { Full = true }) also a breathing halo, stars, embers, smoke and glitch: headers,
--                                                    the roll reel, the lobby. Calling Apply again re-styles the label;
--                                                    Apply(label, nil) takes it all off again.
-- The label keeps its own text, size, position and transparency; the halo and particles live in two frames beside it
-- (one behind, one in front) that copy its geometry and fade with its TextTransparency. One RenderStepped drives every
-- label and skips the ones that aren't on screen.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.Data.UI)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)

local RarityText = {}
local CFG = UI.RarityText
local WHITE = Color3.new(1, 1, 1)
local entries = {} -- label -> entry
local conn

local function hex(h) return Color3.fromHex(h) end
local function colorsOf(style, tierId)
	if style.Colors then
		local out = {}
		for i, h in ipairs(style.Colors) do out[i] = hex(h) end
		return out
	end
	local r = Rarities.ById[tierId]
	return { r and r.Color or WHITE }
end
local function seq(colors)
	local keys, n = {}, #colors
	if n == 1 then return ColorSequence.new(colors[1]) end
	for i = 1, n do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), colors[i])
	end
	return ColorSequence.new(keys)
end
-- a looping ramp slid along by phase (rebuilt each frame: an offset gradient would run out of colour at its ends)
local function cyclic(colors, u)
	local n = #colors
	local x = (u % 1) * n
	local i = math.floor(x)
	return colors[i % n + 1]:Lerp(colors[(i + 1) % n + 1], x - i)
end
local function movingSeq(colors, phase, rainbowMode)
	local keys, K = {}, 14
	for k = 0, K do
		local u = (k / K + phase) % 1
		keys[k + 1] = ColorSequenceKeypoint.new(k / K, rainbowMode and Color3.fromHSV(u, 0.6, 1) or cyclic(colors, u))
	end
	return ColorSequence.new(keys)
end
local function midColor(colors) return colors[math.ceil(#colors / 2)] end

-- product of the UIScales above a gui object: AbsoluteSize includes them, TextBounds and child offsets don't
local function scaleAbove(obj)
	local k, o = 1, obj.Parent
	while o and not o:IsA("LayerCollector") do
		local sc = o:FindFirstChildOfClass("UIScale")
		if sc then k *= sc.Scale end
		o = o.Parent
	end
	return math.max(k, 0.01)
end

-- labels on a SurfaceGui / BillboardGui (the museum plaques) only animate within this many studs of the camera
local WORLD_GUI_RANGE = 140

local function onScreen(obj)
	local o = obj
	while o do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") then
			if not o.Enabled then return false end
			if o:IsA("SurfaceGui") or o:IsA("BillboardGui") then
				local part = o.Adornee or o.Parent
				local cam = workspace.CurrentCamera
				if part and part:IsA("BasePart") and cam
					and (part.Position - cam.CFrame.Position).Magnitude > WORLD_GUI_RANGE then
					return false
				end
			end
			return true
		end
		o = o.Parent
	end
	return false
end

local function copyText(from, to)
	to.Text, to.FontFace, to.TextScaled, to.TextSize = from.Text, from.FontFace, from.TextScaled, from.TextSize
	to.TextXAlignment, to.TextYAlignment, to.TextWrapped, to.RichText = from.TextXAlignment, from.TextYAlignment, from.TextWrapped, from.RichText
	local c = from:FindFirstChildOfClass("UITextSizeConstraint")
	local mine = to:FindFirstChildOfClass("UITextSizeConstraint")
	if c and not mine then c:Clone().Parent = to end
end

function RarityText.Clear(label)
	local e = entries[label]
	if not e then return end
	entries[label] = nil
	for _, c in ipairs(e.Conns) do c:Disconnect() end
	for _, o in ipairs(e.Owned) do o:Destroy() end
	for _, g in ipairs(e.Disabled) do
		if g.Parent then g.Enabled = true end
	end
end

local function textLayer(parent, label, name, z)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AnchorPoint, l.Position, l.Size = Vector2.zero, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1)
	l.ZIndex = z
	copyText(label, l)
	l.Parent = parent
	return l
end

-- particles inside the effects group (positions in pixels from its centre)
local function newSprite(fx, image, z)
	local p
	if image then
		p = Instance.new("ImageLabel")
		p.Image = image
		p.BackgroundTransparency = 1
	else
		p = Instance.new("Frame")
		p.BorderSizePixel = 0
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = p
	end
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.ZIndex = z
	p.Parent = fx
	return p
end

function RarityText.Apply(label, tierId, opts)
	RarityText.Clear(label)
	local style = tierId and CFG.Tiers[tierId]
	if not label or not style then return end
	opts = opts or {}
	local colors = colorsOf(style, tierId)
	local e = { Label = label, Style = style, Colors = colors, Conns = {}, Owned = {}, Disabled = {}, Phase = math.random() * 10, On = true, Check = 0 }
	entries[label] = e

	-- the colour ramp on the text itself: top light, bottom deep (drifting and rainbow ramps run sideways)
	label.TextColor3 = WHITE
	local old = label:FindFirstChild("RarityGrad")
	if old then old:Destroy() end
	for _, g in ipairs(label:GetChildren()) do
		if g:IsA("UIGradient") and g.Enabled then -- an older gradient would fight the ramp (given back by Clear)
			g.Enabled = false
			table.insert(e.Disabled, g)
		end
	end
	local grad = Instance.new("UIGradient")
	grad.Name = "RarityGrad"
	if style.Animate == "Rainbow" or style.Animate == "Drift" then
		grad.Color, grad.Rotation = movingSeq(colors, 0, style.Animate == "Rainbow"), 0
	else
		grad.Color, grad.Rotation = seq(colors), 90
	end
	grad.Parent = label
	e.Grad = grad
	table.insert(e.Owned, grad)
	if not label:FindFirstChildOfClass("UIStroke") then
		local st = Instance.new("UIStroke")
		st.Name = "RarityStroke"
		st.Color, st.Thickness = CFG.Stroke, 1.5
		st.Parent = label
		table.insert(e.Owned, st)
	end

	-- the shine: the same text in white on top, seen only through a narrow band that sweeps across
	if style.Animate == "Shine" then
		local shine = textLayer(label, label, "RarityShine", label.ZIndex + 1)
		shine.TextColor3 = WHITE
		local sg = Instance.new("UIGradient")
		sg.Rotation = 18
		sg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
		})
		sg.Parent = shine
		e.Shine, e.ShineGrad = shine, sg
		table.insert(e.Owned, shine)
	end

	-- full effects: a layer behind the label (halo, glow, smoke) and one in front (stars, embers, glitch), both
	-- copying the label's geometry; they don't clip, so smoke and stars spill past the letters
	local parent = label.Parent
	local inLayout = parent and parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
	if opts.Full and parent and not inLayout then
		local function layer(name)
			local f = Instance.new("Frame")
			f.Name = name
			f.BackgroundTransparency = 1
			f.Parent = parent
			table.insert(e.Owned, f)
			return f
		end
		local back, front = layer("RarityFxBack"), layer("RarityFxFront")
		e.Fx, e.Front = back, front
		local function mirror()
			for i, f in ipairs({ back, front }) do
				f.AnchorPoint, f.Rotation, f.Visible = label.AnchorPoint, label.Rotation, label.Visible
				f.Position, f.Size = label.Position, label.Size
				f.ZIndex = label.ZIndex + (i == 1 and -1 or 1)
			end
			e.Z = label.ZIndex
			for _, d in ipairs(back:GetChildren()) do
				if d:IsA("GuiObject") then d.ZIndex = math.max(1, label.ZIndex - 1) end
			end
			for _, d in ipairs(front:GetChildren()) do
				if d:IsA("GuiObject") then d.ZIndex = label.ZIndex + 1 end
			end
		end
		for _, prop in ipairs({ "Position", "Size", "AnchorPoint", "Rotation", "Visible", "ZIndex" }) do
			table.insert(e.Conns, label:GetPropertyChangedSignal(prop):Connect(mirror))
		end
		local mid = midColor(colors)
		e.Colors = colors
		if (style.Glow or 0) > 0 then
			-- a soft field of light behind the word: faint ellipses stacked from small to wide, each fading toward its
			-- ends, so the light is dense at the word and falls off smoothly (no image, no hard edge)
			local halo = Instance.new("Frame")
			halo.Name = "Halo"
			halo.AnchorPoint = Vector2.new(0.5, 0.5)
			halo.BackgroundTransparency = 1
			halo.ZIndex = 1
			halo.Parent = back
			local rings, n = {}, CFG.HaloRings
			for k = 1, n do
				local f = k / n
				local ell = Instance.new("Frame")
				ell.AnchorPoint, ell.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				ell.Size = UDim2.fromScale(0.3 + 0.7 * f, 0.25 + 0.75 * f)
				ell.BorderSizePixel = 0
				ell.BackgroundColor3 = mid
				ell.BackgroundTransparency = 1
				ell.ZIndex = 1
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.5, 0)
				c.Parent = ell
				local gr = Instance.new("UIGradient")
				gr.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.85),
				})
				gr.Parent = ell
				ell.Parent = halo
				rings[k] = ell
			end
			e.Halo, e.HaloRings = halo, rings
			-- and a halo hugging the letters: the same text with wide, faint strokes
			e.Glow = {}
			for i, k in ipairs(CFG.GlowLayers) do
				local g = textLayer(back, label, "Glow" .. i, 1)
				g.TextTransparency = 1
				local st = Instance.new("UIStroke")
				st.Color = mid:Lerp(WHITE, 0.3)
				st.LineJoinMode = Enum.LineJoinMode.Round
				st.Parent = g
				table.insert(e.Glow, { Stroke = st, Width = k, Base = 1 - style.Glow * CFG.GlowLayerAlpha })
			end
		end
		e.Particles = {}
		local function add(kind, count, image, into)
			for i = 1, count or 0 do
				local p = newSprite(into, image, 1)
				p.Visible = false
				table.insert(e.Particles, { Kind = kind, Obj = p, Born = os.clock() - math.random() * 3 - i * 0.37, Life = 1 })
			end
		end
		add("Smoke", style.Smoke, CFG.SmokeTexture, back)
		add("Ember", style.Embers, CFG.SparkTexture, front)
		add("Spark", style.Sparkles, CFG.SparkTexture, front)
		if style.Glitch and not opts.NoGlitch then
			e.Splits = {}
			for i, c in ipairs({ Color3.fromRGB(255, 40, 70), Color3.fromRGB(40, 230, 255) }) do
				local sp = textLayer(front, label, "Split" .. i, 1)
				sp.TextColor3 = c
				sp.TextTransparency = 1
				e.Splits[i] = sp
			end
			e.NextGlitch = os.clock() + 1 + math.random() * 2
		end
		mirror()
	end
	-- keep the copies' text in step
	table.insert(e.Conns, label:GetPropertyChangedSignal("Text"):Connect(function()
		for _, o in ipairs(e.Owned) do
			if o:IsA("TextLabel") then o.Text = label.Text end
		end
		for _, f in ipairs({ e.Fx, e.Front }) do
			for _, o in ipairs(f and f:GetChildren() or {}) do
				if o:IsA("TextLabel") then o.Text = label.Text end
			end
		end
	end))
	if e.Shine then
		table.insert(e.Conns, label:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			e.Shine.TextTransparency = label.TextTransparency
		end))
	end
	table.insert(e.Conns, label.AncestryChanged:Connect(function(_, p)
		if not p then RarityText.Clear(label) end
	end))
	RarityText.Start()
	return e
end

-- where the letters are, in the label's own units (centre x, centre y, half width, half height)
local function textBox(e)
	local l = e.Label
	local abs, tb = l.AbsoluteSize / (e.Scale or 1), l.TextBounds
	local hw, hh = math.min(tb.X, abs.X) / 2, math.min(tb.Y, abs.Y) / 2
	local cx = abs.X / 2
	if l.TextXAlignment == Enum.TextXAlignment.Left then cx = hw
	elseif l.TextXAlignment == Enum.TextXAlignment.Right then cx = abs.X - hw end
	return cx, abs.Y / 2, hw, hh
end

local function fadeOf(base, fade) -- a transparency seen through the label's own fade
	return 1 - (1 - base) * (1 - fade)
end

local function respawn(e, p, now, cx, cy, hw, hh)
	local st = e.Style
	p.Born = now
	p.Seed = math.random()
	p.X = cx + (math.random() * 2 - 1) * hw
	if p.Kind == "Smoke" then
		p.Life = 1.8 + math.random() * 1.2
		p.Obj.ImageColor3 = st.Animate == "Rainbow" and Color3.fromHSV(math.random(), 0.45, 1) or e.Colors[math.random(1, #e.Colors)]
	elseif p.Kind == "Ember" then
		p.Life = 0.9 + math.random() * 0.8
		p.Obj.ImageColor3 = e.Colors[2] or e.Colors[1]
	else
		p.Life = 0.7 + math.random() * 0.6
		p.X = cx + (math.random() * 2 - 1) * (hw + hh * 0.5)
		p.Y = cy + (math.random() * 2 - 1) * hh * 1.25
		p.Obj.ImageColor3 = st.Animate == "Rainbow" and Color3.fromHSV(math.random(), 0.3, 1) or e.Colors[1]:Lerp(WHITE, 0.5)
	end
	p.Obj.Visible = true
end

local function stepFx(e, now, t)
	local st, label = e.Style, e.Label
	local fade = label.TextTransparency
	local cx, cy, hw, hh = textBox(e)
	local th = hh -- the letters' own half height (rim strokes follow it)
	hh = math.max(hh, CFG.MinFxHalfHeight) -- small labels still get an aura you can see
	local breathe = (st.Pulse or 0) > 0 and (math.sin(t * math.pi * 2 / st.Pulse) * 0.5 + 0.5) or 0.5
	local rainbowColor = st.Animate == "Rainbow" and Color3.fromHSV((t / CFG.RainbowSeconds) % 1, 0.6, 1)
	if e.Halo then
		local h = e.Halo
		h.Size = UDim2.fromOffset(hw * 2 + hh * 4, hh * (3.2 + breathe * 0.6))
		h.Position = UDim2.fromOffset(cx, cy)
		local each = fadeOf(1 - st.Glow * CFG.HaloAlpha / #e.HaloRings * (0.65 + breathe * 0.35), fade)
		for _, ell in ipairs(e.HaloRings) do
			ell.BackgroundTransparency = each
			if rainbowColor then ell.BackgroundColor3 = rainbowColor end
		end
	end
	if e.Glow then
		for _, g in ipairs(e.Glow) do
			g.Stroke.Thickness = math.max(1, g.Width * th * (1 + breathe * 0.25))
			g.Stroke.Transparency = fadeOf(math.clamp(g.Base + 0.1 - breathe * 0.2, 0, 1), fade)
			if rainbowColor then g.Stroke.Color = rainbowColor end
		end
	end
	for _, p in ipairs(e.Particles) do
		local age = now - p.Born
		if age >= p.Life or not p.X then
			respawn(e, p, now, cx, cy, hw, hh)
			age = 0
		end
		local f, o = age / p.Life, p.Obj
		if p.Kind == "Smoke" then
			local size = hh * (1.5 + f * 2.2)
			o.Size = UDim2.fromOffset(size * 1.35, size)
			o.Position = UDim2.fromOffset(p.X + math.sin(f * 4 + p.Seed * 6) * hh * 0.6, cy + hh * 0.5 - f * hh * 1.9)
			o.Rotation = p.Seed * 360 + f * 70
			o.ImageTransparency = fadeOf(1 - CFG.SmokeAlpha * (1 - math.abs(f * 2 - 1) ^ 1.6), fade)
		elseif p.Kind == "Ember" then
			local size = math.max(4, hh * 0.55 * (1 - f * 0.5))
			o.Size = UDim2.fromOffset(size, size)
			o.Position = UDim2.fromOffset(p.X + math.sin(f * 6 + p.Seed * 8) * hh * 0.35, cy + hh * 0.3 - f * hh * 2.6)
			o.Rotation = p.Seed * 180 + f * 120
			o.ImageTransparency = fadeOf(f ^ 1.3, fade)
		else
			local size = hh * (0.45 + 0.85 * math.sin(f * math.pi))
			o.Size = UDim2.fromOffset(size, size)
			o.Position = UDim2.fromOffset(p.X, p.Y)
			o.Rotation = f * 90
			o.ImageTransparency = fadeOf(1 - math.sin(f * math.pi) * 0.95, fade)
		end
	end
	if e.Splits then
		if now >= e.NextGlitch then
			e.GlitchUntil = now + 0.09 + math.random() * 0.06
			local r = CFG.GlitchEvery
			e.NextGlitch = now + r[1] + math.random() * (r[2] - r[1])
		end
		local on = e.GlitchUntil ~= nil and now < e.GlitchUntil
		for i, sp in ipairs(e.Splits) do
			sp.TextTransparency = on and fadeOf(0.25, fade) or 1
			sp.Position = UDim2.fromOffset((i == 1 and -1 or 1) * (on and math.random(2, 5) or 0), on and math.random(-1, 1) or 0)
		end
	end
end

local function step(now)
	for label, e in pairs(entries) do
		if not label.Parent then
			RarityText.Clear(label)
		else
			if now >= e.Check then
				e.On = onScreen(label)
				-- the scale walk (a child search at every parent) only for labels that show (perf 2026-12-17: most
				-- entries sit in closed menus); the next check is spread so entries made together don't share a frame
				if e.On or not e.Scale then
					e.Scale = scaleAbove(label)
				end
				e.Check = now + 0.25 + math.random() * 0.1
			end
			if e.On then
				local st, t = e.Style, now + e.Phase
				if st.Animate == "Rainbow" then
					e.Grad.Color = movingSeq(e.Colors, t / CFG.RainbowSeconds, true)
				elseif st.Animate == "Drift" then
					e.Grad.Color = movingSeq(e.Colors, t / CFG.DriftSeconds, false)
				end
				if e.ShineGrad then
					local cycle = CFG.ShineSeconds * 1.7
					local k = math.clamp((t % cycle) / CFG.ShineSeconds, 0, 1)
					e.ShineGrad.Offset = Vector2.new(-1 + 2 * k, 0)
				end
				if e.Fx then
					stepFx(e, now, t)
				end
			end
		end
	end
end

function RarityText.Start()
	if conn then return end
	conn = RunService.RenderStepped:Connect(function()
		step(os.clock())
	end)
end

return RarityText
