-- TileIconMotion: every icon in the left menu moves in its own way (user 2026-12-16: "the spin icon for the menu
-- should have the sparkles popping out. the quests should have a shine on the gold. the upgrades section should
-- have the up pointer moving up and down").
-- Loops (bob, float, sway, sparkles, bubbles) run all the time and stay small. Accents (wiggle, twirl, hop, slosh)
-- take turns, one tile every AccentEvery seconds, so something always moves but never everything at once (the
-- shop reference study). The Quests trophy gets a shine on its own timer.
-- Icons only move with 2D Position / Rotation / UIScale. Tuning: Data.UI.Hud.Tiles.IconMotion.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(script.Parent.UIKit)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local TileIconMotion = {}

local CFG = UIData.Hud.Tiles.IconMotion
local TAU = math.pi * 2
local entries = {}
local accentTurn = 0
local nextAccent = 0

local function rnd(r)
	return r[1] + math.random() * (r[2] - r[1])
end

local function backOut(p)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (p - 1) ^ 3 + c1 * (p - 1) ^ 2
end

-- a sparkle that pops out of the icon's edge, flies a little way out and shrinks away (parented to the tile, so it
-- can leave the icon's box)
local function popSparkle(e, c, angle)
	local a = angle or (c.Angle and math.rad(c.Angle)) or math.random() * TAU
	local hs = e.Holder.Size
	local dx, dy = math.cos(a), math.sin(a)
	local r0 = c.From or 0.7
	local start = e.Base + UDim2.new(dx * hs.X.Scale * 0.5 * r0, 0, dy * hs.Y.Scale * 0.5 * r0, 0)
	local dist = rnd(c.Dist)
	local colors = c.Colors
	local sp = UIKit.sparkle(e.Button, {
		Position = start, Size = math.floor(rnd(c.Size)), ZIndex = c.ZIndex or 7, Static = true,
		Color = colors[math.random(#colors)], Rotation = math.random(0, 45),
	})
	if c.Glow then -- a soft round glow behind the star, so it reads at tile size
		local g = UIKit.new("Frame", {
			Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(c.Glow, c.Glow),
			BackgroundColor3 = sp:FindFirstChildWhichIsA("Frame").BackgroundColor3, BackgroundTransparency = 0.35, BorderSizePixel = 0,
			ZIndex = sp.ZIndex - 1,
		}, sp)
		UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, g)
		UIKit.new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.6),
		}) }, g)
	end
	local sc = UIKit.new("UIScale", { Scale = 0 }, sp)
	local dur = c.Seconds
	TweenService:Create(sp, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = start + UDim2.fromOffset(dx * dist, dy * dist), Rotation = sp.Rotation + 90,
	}):Play()
	local grow = TweenService:Create(sc, TweenInfo.new(dur * 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	grow.Completed:Once(function()
		if sc.Parent then
			TweenService:Create(sc, TweenInfo.new(dur * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		end
	end)
	grow:Play()
	task.delay(dur + 0.05, function() sp:Destroy() end)
end

-- a bubble that rises out of the bottle's neck, wobbles and pops
local function popBubble(e, c)
	local hs = e.Holder.Size
	local start = e.Base + UDim2.new(hs.X.Scale * (c.X + (math.random() - 0.5) * c.Jitter), 0, hs.Y.Scale * c.Y, 0)
	local px = math.floor(rnd(c.Size))
	local b = UIKit.new("Frame", {
		Name = "Bubble", AnchorPoint = Vector2.new(0.5, 0.5), Position = start, Size = UDim2.fromOffset(px, px),
		BackgroundColor3 = c.Color, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = c.ZIndex or 7,
	}, e.Button)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local st = UIKit.stroke(b, 1.5, c.Stroke)
	local dur = c.Seconds
	TweenService:Create(b, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = start + UDim2.fromOffset((math.random() - 0.5) * 8, -rnd(c.Rise)),
	}):Play()
	task.delay(dur * 0.8, function()
		if not b.Parent then return end
		local pop = TweenInfo.new(dur * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(b, pop, { Size = UDim2.fromOffset(px * 1.8, px * 1.8), BackgroundTransparency = 1 }):Play()
		TweenService:Create(st, pop, { Transparency = 1 }):Play()
	end)
	task.delay(dur + 0.05, function() b:Destroy() end)
end

-- a white band clipped to the shiny part of the picture (Region: centre and size as fractions of the icon's square
-- picture, rounded by Radius). Roblox can't lighten a picture, so the band sits over the gold, not the whole icon.
local function buildShine(holder, c)
	local square = UIKit.new("Frame", {
		Name = "ShineSquare", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), ZIndex = holder.ZIndex + 3,
	}, holder)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1 }, square)
	local R = c.Region
	local clip = UIKit.new("CanvasGroup", {
		Name = "ShineClip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(R.X, R.Y),
		Size = UDim2.fromScale(R.W, R.H), GroupTransparency = c.Alpha or 0, ZIndex = holder.ZIndex + 3,
	}, square)
	UIKit.new("UICorner", { CornerRadius = UDim.new(R.Radius or 0.4, 0) }, clip)
	local band = UIKit.new("Frame", {
		Name = "Band", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.5), Size = UDim2.fromScale(c.Width, 2),
		Rotation = c.Angle or 20, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = holder.ZIndex + 3,
	}, clip)
	local soft = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.5), NumberSequenceKeypoint.new(0.5, 0.05),
		NumberSequenceKeypoint.new(0.75, 0.5), NumberSequenceKeypoint.new(1, 1),
	})
	UIKit.new("UIGradient", { Transparency = soft }, band)
	if c.Trail then -- a thin second band following the first: the classic double shine
		local trail = band:Clone()
		trail.Name = "Trail"
		trail.Size = UDim2.fromScale(c.Trail.Width, 2)
		trail.Parent = clip
		band:SetAttribute("TrailGap", c.Trail.Gap)
		return band, trail
	end
	return band
end

local function sweep(e)
	local c = e.Cfg.Shine
	local info = TweenInfo.new(c.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	e.ShineBand.Position = UDim2.fromScale(-0.6, 0.5)
	TweenService:Create(e.ShineBand, info, { Position = UDim2.fromScale(1.6, 0.5) }):Play()
	if e.ShineTrail then
		local gap = c.Trail.Gap
		e.ShineTrail.Position = UDim2.fromScale(-0.6 - gap, 0.5)
		TweenService:Create(e.ShineTrail, info, { Position = UDim2.fromScale(1.6 + gap, 0.5) }):Play()
	end
	e.Shining = { Start = os.clock(), Dur = c.Seconds }
	if c.Glint then
		task.delay(c.Seconds * 0.65, function()
			if e.Button.Parent then popSparkle(e, c.Glint) end
		end)
	end
end

-- button: the tile; name: its menu (Data.UI.Hud.Tiles.IconMotion.Tiles key); holder: the glossIcon holder
function TileIconMotion.Attach(button, name, holder)
	local cfg = CFG and CFG.Tiles[name]
	if not cfg or not holder then return end
	-- turn and scale around the icon's middle (UIScale grows from the AnchorPoint)
	local ap, sz = holder.AnchorPoint, holder.Size
	holder.Position += UDim2.new(sz.X.Scale * (0.5 - ap.X), sz.X.Offset * (0.5 - ap.X), sz.Y.Scale * (0.5 - ap.Y), sz.Y.Offset * (0.5 - ap.Y))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local ghost = holder:FindFirstChild("Ghost")
	if ghost and not ghost:IsA("ImageLabel") then ghost = nil end
	local e = {
		Button = button, Holder = holder, Cfg = cfg, Phase = math.random() * TAU,
		Base = holder.Position, Ghost = ghost, GhostBase = ghost and ghost.Position, GhostT = ghost and ghost.ImageTransparency,
		Scale = UIKit.new("UIScale", { Name = "Motion" }, holder),
		NextSpawn = os.clock() + (cfg.Spawn and rnd(cfg.Spawn.Every) or 0),
		NextShine = os.clock() + (cfg.Shine and rnd(cfg.Shine.Every) or 0),
	}
	if cfg.Shine then e.ShineBand, e.ShineTrail = buildShine(holder, cfg.Shine) end
	-- sparkles fly past the tile's edge: draw this tile over its neighbours (the rail's gui orders siblings by ZIndex)
	if cfg.Spawn and cfg.Spawn.Kind == "Sparkle" then button.ZIndex += 1 end
	table.insert(entries, e)
end

-- every frame from ProgressMenuController; visible = the rail is on screen
function TileIconMotion.Step(now, visible)
	if not visible or not CFG then return end
	if now >= nextAccent then
		nextAccent = now + CFG.AccentEvery
		local list = {}
		for _, e in ipairs(entries) do
			if e.Cfg.Accent and e.Button.Visible then table.insert(list, e) end
		end
		if #list > 0 then
			accentTurn = accentTurn % #list + 1
			local e = list[accentTurn]
			e.Accent = { Start = now, Dur = e.Cfg.AccentSeconds }
		end
	end
	for _, e in ipairs(entries) do
		if e.Button.Visible then
			local c = e.Cfg
			local t = now + e.Phase
			local y, rot, sc = 0, 0, 1
			if c.Loop == "Bob" then
				y = -c.Px * (0.5 - 0.5 * math.cos(TAU * now / c.Seconds)) -- rests on the tile, rises Px and comes back
			elseif c.Loop == "Float" then
				y = c.Px * math.sin(TAU * t / c.Seconds)
				rot = (c.Tilt or 0) * math.sin(TAU * t / (c.Seconds * 1.37))
			elseif c.Loop == "Sway" then
				rot = c.Deg * math.sin(TAU * t / c.Seconds)
			end
			if c.Spawn and now >= e.NextSpawn then
				e.NextSpawn = now + rnd(c.Spawn.Every)
				if c.Spawn.Kind == "Sparkle" then
					-- a burst: the stars spread around the orb, evenly with some jitter
					local n = c.Spawn.Burst and math.random(c.Spawn.Burst[1], c.Spawn.Burst[2]) or 1
					local a0 = math.random() * TAU
					for k = 1, n do
						popSparkle(e, c.Spawn, a0 + (k - 1) * TAU / n + (math.random() - 0.5) * 0.9)
					end
				else
					popBubble(e, c.Spawn)
				end
			end
			if c.Shine and now >= e.NextShine then
				e.NextShine = now + rnd(c.Shine.Every)
				sweep(e)
			end
			if e.Shining then
				local p = (now - e.Shining.Start) / e.Shining.Dur
				if p >= 1 then
					e.Shining = nil
				else
					sc = 1 + ((c.Shine.Pop or 1) - 1) * math.sin(p * math.pi)
				end
			end
			local a = e.Accent
			if a then
				local p = (now - a.Start) / a.Dur
				if p >= 1 then
					e.Accent = nil
				elseif c.Accent == "Wiggle" then -- a shaken present: tilts back and forth, with a little hop
					rot += c.Deg * math.sin(p * math.pi * 4) * (1 - p)
					y -= c.Hop * math.sin(p * math.pi)
				elseif c.Accent == "Twirl" then -- one full turn that overshoots, and a pop
					rot += 360 * backOut(p)
					sc *= 1 + (c.Pop - 1) * math.sin(p * math.pi)
				elseif c.Accent == "Hop" then -- two hops, the second smaller
					y -= c.Px * math.abs(math.sin(p * math.pi * 2)) * (1 - p * 0.5)
				elseif c.Accent == "Slosh" then -- liquid sloshing: a quick wobble that settles
					rot += c.Deg * math.sin(p * math.pi * 5) * (1 - p)
				end
			end
			e.Holder.Position = e.Base + UDim2.fromOffset(0, y)
			e.Holder.Rotation = rot
			e.Scale.Scale = sc
			if e.Ghost then -- the shadow stays on the tile while the icon rises, and fades a little
				e.Ghost.Position = e.GhostBase + UDim2.fromOffset(0, -y)
				e.Ghost.ImageTransparency = e.GhostT + math.clamp(-y / 14, 0, 0.3)
			end
		end
	end
end

return TileIconMotion
