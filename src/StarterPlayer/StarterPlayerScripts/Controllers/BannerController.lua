local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- BannerController: on-screen announcements from Remotes.Announce.
--  * WaveStart: first the wave camera sweep to the enemy gates (WaveCameraController, if it plays),
--    then the big animated "WAVE 12" panel that slams in and fades (boss waves red). A twist wave (monster variety
--    2026-12-18) gets the twist's name stamped under it in the twist's colour, only the name (no explaining text).
--  * BossSpawn: screen darkens and the boss name card slides in: silhouette portrait of the boss
--    model, "BOSS - WAVE N" tag, name, epithet (Fx.BossCard.Titles) and a health bar that fills up. A pair of bosses
--    gets one card: both names ("ORC WARLORD" / "& GOBLIN CHIEF"), the pair's title (Fx.BossCard.PairTitles, else
--    the first boss's) and both silhouettes side by side (Data.MonsterFx.Hud.Banner).
--  * Weather / Night / revive messages: the text label in StarterGui.Banner. Off since 2026-12-18 (no pop-up
--    notifications until the tutorial; Data.UI.Toasts.Banners = false): Studio prints each one held back.
-- Tunables in Shared.Data.Fx (WaveBanner, Boss, BossCard, WaveCamera).
local Fx = require(ReplicatedStorage.Shared.Data.Fx)
local Enemies = require(ReplicatedStorage.Shared.Data.Enemies)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local CameraShake = require(script.Parent.CameraShakeController)
local WaveCamera = require(script.Parent.WaveCameraController)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Notify = require(script.Parent.NotifyController)
local WaveTwists = require(ReplicatedStorage.Shared.Data.WaveTwists)
local WaveMath = require(ReplicatedStorage.Shared.Util.WaveMath)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)
local MonsterFx = require(ReplicatedStorage.Shared.Data.MonsterFx)
local HB = MonsterFx.Hud.Banner

-- a 2D sound from Data.Audio (AudioController, looked up when needed)
local function sfx(name)
	local ok, audio = pcall(require, script.Parent.AudioController)
	if ok and type(audio) == "table" and audio.Play then
		pcall(audio.Play, name)
	end
end

-- the explaining text banners (no pop-up notifications, user 2026-12-18)
local TEXT_BANNERS = { Weather = true, SecondWind = true, Revived = true, Night = true }

local BannerController = {}

local YELLOW = Color3.fromRGB(255, 214, 90)
local RED = Color3.fromRGB(255, 80, 80)
local FONT_FACE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function text(parent, props)
	local l = make("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONT_FACE, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.1, TextStrokeColor3 = Color3.fromRGB(12, 12, 14),
	}, parent)
	for k, v in pairs(props) do
		l[k] = v
	end
	return l
end

-- Own ScreenGui for the animated banners (deep navy panels, UICorner + UIStroke, bright accents).
local fxGui
local function getFxGui()
	if fxGui and fxGui.Parent then
		return fxGui
	end
	fxGui = make("ScreenGui", {
		Name = "FxBanner", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	return fxGui
end

local function viewScale()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(v.X / 1000, v.Y / 600), 0.6, 1.4)
end

local waveToken = 0
local function waveBanner(wave, isBoss, twistId)
	local c = Fx.WaveBanner
	-- the wave's twist (never on a boss wave): a second line under WAVE N
	local twist = not isBoss and type(twistId) == "string" and twistId ~= "" and WaveTwists.ById[twistId] or nil
	local extra = twist and HB.TwistHeight or 0
	waveToken += 1
	local my = waveToken
	local gui = getFxGui()
	local old = gui:FindFirstChild("WaveBanner")
	if old then
		old:Destroy()
	end
	-- UI theme (2026-12-14, reference style): no box. A big "WAVE N" in a gold (boss: red) ramp with a thick
	-- near-black outline, and a glossy ribbon tag above it. Sits at c.Y, below the roll result slot.
	local accent = isBoss and c.BossColor or c.Color
	local y = c.Y or 0.4
	local group = make("CanvasGroup", {
		Name = "WaveBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, y, 0),
		Size = UDim2.fromOffset(560, 150 + extra), BackgroundTransparency = 1, GroupTransparency = 1,
	}, gui)
	local ink = c.Ink or Color3.fromRGB(12, 12, 14)
	-- ribbon tag
	local tagCol = isBoss and c.BossColor or (c.TagColor or Color3.fromRGB(59, 140, 255))
	local tag = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(210, 36),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Rotation = -3,
	}, group)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, tag)
	make("UIStroke", { Thickness = 3, Color = ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tag)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, tagCol:Lerp(Color3.new(1, 1, 1), 0.25)), ColorSequenceKeypoint.new(0.5, tagCol),
		ColorSequenceKeypoint.new(0.8, tagCol), ColorSequenceKeypoint.new(0.801, tagCol:Lerp(Color3.new(0, 0, 0), 0.35)),
		ColorSequenceKeypoint.new(1, tagCol:Lerp(Color3.new(0, 0, 0), 0.35)),
	}) }, tag)
	local tagText = text(tag, {
		Text = isBoss and "BOSS WAVE" or "GET READY", Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 1, -10),
		TextStrokeTransparency = 1,
	})
	make("UIStroke", { Thickness = 2.5, Color = tagCol:Lerp(Color3.new(0, 0, 0), 0.6), LineJoinMode = Enum.LineJoinMode.Round }, tagText)
	-- big number
	local big = text(group, {
		Text = "WAVE " .. tostring(wave), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6 - extra),
		Size = UDim2.new(1, -20, 0, 100), TextStrokeTransparency = 1,
	})
	make("UIStroke", { Thickness = 6, Color = ink, LineJoinMode = Enum.LineJoinMode.Round }, big)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, accent:Lerp(Color3.new(1, 1, 1), 0.55)), ColorSequenceKeypoint.new(0.5, accent),
		ColorSequenceKeypoint.new(1, accent:Lerp(Color3.new(0, 0, 0), 0.25)),
	}) }, big)
	-- the twist's name, stamped under WAVE N a beat after it lands (its colour, the same thick outline, a slight tilt);
	-- it grows from its foot, so it never leaves the banner (a CanvasGroup clips what is outside it)
	local stamp, stampScale
	if twist then
		local col = typeof(twist.Color) == "Color3" and twist.Color or c.Color
		stamp = text(group, {
			Name = "Twist", Text = string.upper(tostring(twist.Name or twistId)), AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -60, 0, HB.TwistHeight), TextStrokeTransparency = 1,
			Rotation = HB.TwistTilt, Visible = false,
		})
		make("UITextSizeConstraint", { MaxTextSize = HB.TwistText }, stamp)
		make("UIStroke", { Thickness = HB.TwistStroke, Color = ink, LineJoinMode = Enum.LineJoinMode.Round }, stamp)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, col:Lerp(Color3.new(1, 1, 1), 0.5)), ColorSequenceKeypoint.new(0.5, col),
			ColorSequenceKeypoint.new(1, col:Lerp(Color3.new(0, 0, 0), 0.2)),
		}) }, stamp)
		stampScale = make("UIScale", { Scale = HB.TwistFrom }, stamp)
		task.delay(c.SlamTime + HB.TwistDelay, function()
			if my ~= waveToken or not stamp.Parent then return end
			stamp.Visible = true
			local land = TweenService:Create(stampScale, TweenInfo.new(HB.TwistSlam, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 })
			land:Play()
			land.Completed:Wait()
			if my ~= waveToken or not stamp.Parent then return end
			sfx(HB.Sound)
			stampScale.Scale = 0.88
			TweenService:Create(stampScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end)
	end
	local sc = make("UIScale", { Scale = c.SlamFrom * viewScale() }, group)
	local base = viewScale()
	TweenService:Create(sc, TweenInfo.new(c.SlamTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base }):Play()
	TweenService:Create(group, TweenInfo.new(c.SlamTime * 0.8), { GroupTransparency = 0 }):Play()
	task.spawn(function()
		task.wait(c.SlamTime)
		if my ~= waveToken then return end
		if isBoss then
			CameraShake.Shake(0.3, 0.25)
		end
		-- impact wobble
		sc.Scale = base * 0.92
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
		for _ = 1, 6 do
			if my ~= waveToken or not group.Parent then return end
			group.Position = UDim2.new(0.5, math.random(-6, 6), y, math.random(-4, 4))
			task.wait(0.03)
		end
		group.Position = UDim2.new(0.5, 0, y, 0)
		task.wait(c.Hold)
		if my ~= waveToken or not group.Parent then return end
		TweenService:Create(sc, TweenInfo.new(c.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base * 1.15 }):Play()
		local t = TweenService:Create(group, TweenInfo.new(c.FadeTime), { GroupTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		group:Destroy()
	end)
end

-- Boss data by display name (BossSpawn only sends the name).
local function bossByName(name)
	for _, e in pairs(Enemies.ById) do
		if e.IsBoss and e.Name == name then
			return e
		end
	end
	return nil
end

local function findBossModel(timeout)
	local folder = workspace:FindFirstChild("Enemies")
	local t0 = os.clock()
	repeat
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("IsBoss") then
					return m
				end
			end
		else
			folder = workspace:FindFirstChild("Enemies")
		end
		task.wait(0.1)
	until os.clock() - t0 > timeout
	return nil
end

-- The bosses of the boss wave now on, as Data.Enemies entries in the announced order: the world's Bosses list
-- (WaveMath.BossesFor) when its names match what the server announced ("A & B"), else each announced name looked up.
local function waveBosses(joined)
	joined = tostring(joined or "")
	local runState = ReplicatedStorage:FindFirstChild("RunState")
	local order = runState and tonumber(runState:GetAttribute("WorldOrder"))
	local wave = runState and tonumber(runState:GetAttribute("Wave"))
	local world
	for _, w in ipairs(Worlds.List) do
		if w.Order == order then
			world = w
			break
		end
	end
	if world and wave then
		local ok, picks = pcall(WaveMath.BossesFor, world, wave)
		local list, names = {}, {}
		for _, b in ipairs(ok and type(picks) == "table" and picks or {}) do
			local e = Enemies.ById[b.EnemyId]
			if e then
				table.insert(list, e)
				table.insert(names, e.Name)
			end
		end
		if #list > 0 and table.concat(names, " & ") == joined then
			return list
		end
	end
	local list = {}
	for _, n in ipairs(string.split(joined, " & ")) do
		local e = bossByName(n)
		if e then
			table.insert(list, e)
		end
	end
	return list
end

-- The boss models of the wave in the order of ids (a pair of the same boss takes two models), waiting up to timeout
-- seconds for them to stream in; a slot with no model of its id takes any other boss model left, and slots still
-- empty then are left out (the list has no holes).
local function findBossModels(ids, timeout)
	local t0 = os.clock()
	local function packed(found)
		local out = {}
		for i = 1, #ids do
			if found[i] then
				table.insert(out, found[i])
			end
		end
		return out
	end
	repeat
		local found = {}
		local folder = workspace:FindFirstChild("Enemies")
		local bosses, taken = {}, {}
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			if m:IsA("Model") and m:GetAttribute("IsBoss") and not m:GetAttribute("Dead") then
				table.insert(bosses, m)
			end
		end
		for i, id in ipairs(ids) do
			for _, m in ipairs(bosses) do
				if not taken[m] and m:GetAttribute("EnemyId") == id then
					taken[m], found[i] = true, m
					break
				end
			end
		end
		local missing = false
		for i = 1, #ids do
			if not found[i] then
				missing = true
			end
		end
		if not missing then
			return packed(found)
		end
		if os.clock() - t0 > timeout then
			for i = 1, #ids do
				for _, m in ipairs(bosses) do
					if not found[i] and not taken[m] then
						taken[m], found[i] = true, m
					end
				end
			end
			return packed(found)
		end
		task.wait(0.1)
	until false
end

-- Portrait helpers: a copy of a model with no effects or scripts, and a camera that fits what is visible of the
-- copies (kit monsters carry invisible bones and hitboxes, and long ones overflowed a frame fitted to the bounding
-- box). aspect = the frame's width / height.
local STRIP = { "ParticleEmitter", "Sound", "BillboardGui", "SurfaceGui", "Highlight", "PointLight", "SpotLight",
	"SurfaceLight", "Trail", "Beam", "Script", "LocalScript", "ModuleScript" }
local CORNERS = { Vector3.new(-1, -1, -1), Vector3.new(1, -1, -1), Vector3.new(-1, 1, -1), Vector3.new(1, 1, -1),
	Vector3.new(-1, -1, 1), Vector3.new(1, -1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, 1, 1) }

local function stripClone(model)
	local ok, clone = pcall(function()
		local was = model.Archivable
		model.Archivable = true
		local c = model:Clone()
		model.Archivable = was
		return c
	end)
	if not ok or not clone then
		return nil
	end
	for _, d in ipairs(clone:GetDescendants()) do
		for _, cls in ipairs(STRIP) do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	return clone
end

-- the visible parts' extents along right / up / fwd (the bounding box when nothing is visible)
local function outline(clones, right, up, fwd)
	local x0, x1, y0, y1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for _, clone in ipairs(clones) do
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local h = d.Size / 2
				for _, c in ipairs(CORNERS) do
					local w = d.CFrame:PointToWorldSpace(h * c)
					local x, y, z = w:Dot(right), w:Dot(up), w:Dot(fwd)
					x0, x1, y0, y1, z0, z1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y), math.min(z0, z), math.max(z1, z)
				end
			end
		end
	end
	if x0 == math.huge and clones[1] then
		local cf, size = clones[1]:GetBoundingBox()
		x0, x1 = cf.Position:Dot(right) - size.Magnitude / 2, cf.Position:Dot(right) + size.Magnitude / 2
		y0, y1 = cf.Position:Dot(up) - size.Magnitude / 2, cf.Position:Dot(up) + size.Magnitude / 2
		z0, z1 = cf.Position:Dot(fwd) - size.Magnitude / 2, cf.Position:Dot(fwd) + size.Magnitude / 2
	end
	return x0, x1, y0, y1, z0, z1
end

local function fitView(vp, clones, view, aspect)
	local right, up, fwd = view.RightVector, view.UpVector, view.LookVector
	local x0, x1, y0, y1, z0, z1 = outline(clones, right, up, fwd)
	if x0 == math.huge then
		return false
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	local half = math.max((x1 - x0) / (aspect or 1), y1 - y0) / 2 * 1.08
	local dist = half / math.tan(math.rad(20)) + (z1 - z0) / 2
	local centre = right * ((x0 + x1) / 2) + up * ((y0 + y1) / 2) + fwd * ((z0 + z1) / 2)
	cam.CFrame = CFrame.fromMatrix(centre - fwd * dist, right, up)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return true
end

-- Fills the portrait ViewportFrame with a dark silhouette of the boss model (3/4 front view).
local function fillPortrait(vp, model)
	local clone = stripClone(model)
	if not clone then
		return false
	end
	local pivot = model:GetPivot()
	clone.Parent = vp
	local look = (CFrame.Angles(0, math.rad(30), 0) * pivot.Rotation).LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = flatLook.Magnitude > 1e-3 and flatLook.Unit or Vector3.new(0, 0, -1)
	local view = CFrame.lookAt(Vector3.zero, -flatLook + Vector3.new(0, -0.22, 0)) -- 3/4 front, slightly from above
	return fitView(vp, { clone }, view, 1)
end

-- A pair of bosses in one portrait: side by side on one floor, the first on the left, each turned a little towards
-- the other (a duo poster), seen from the front and slightly above (Data.MonsterFx.Hud.Banner Pair*).
local function fillPair(vp, models, aspect)
	local clones = {}
	for _, m in ipairs(models) do
		local c = stripClone(m)
		if c then
			table.insert(clones, c)
		end
	end
	local n = #clones
	if n == 0 then
		return false
	end
	local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
	local heights = {}
	for i, c in ipairs(clones) do
		local side = n == 1 and 0 or ((i - 1) / (n - 1)) * 2 - 1 -- -1 left .. 1 right
		c:PivotTo(CFrame.Angles(0, math.pi - side * math.rad(HB.PairTurn), 0)) -- faces +Z (the camera), turned inwards
		local _, _, y0, y1 = outline({ c }, X, Y, Z)
		heights[i] = math.max(0.1, y1 - y0)
	end
	local tallest = math.max(table.unpack(heights))
	local cursor = 0
	for i, c in ipairs(clones) do
		if heights[i] < tallest * HB.PairMinHeight then
			pcall(function()
				c:ScaleTo(c:GetScale() * tallest * HB.PairMinHeight / heights[i])
			end)
		end
		local x0, x1, y0 = outline({ c }, X, Y, Z)
		c:PivotTo(c:GetPivot() + Vector3.new(cursor - x0, -y0, 0))
		cursor += (x1 - x0) + tallest * HB.PairGap
		c.Parent = vp
	end
	return fitView(vp, clones, CFrame.lookAt(Vector3.zero, Vector3.new(0, -0.22, -1)), aspect)
end

-- RichText for a pair's names: one a line, the later ones after a gold "&"
local function richNames(parts)
	local function escape(t)
		return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end
	local amp = '<font color="#' .. MonsterFx.Hud.BossBar.And:ToHex() .. '">&amp;</font> '
	local lines = {}
	for i, part in ipairs(parts) do
		lines[i] = (i > 1 and amp or "") .. escape(string.upper(part))
	end
	return table.concat(lines, "\n")
end

-- Frames until a new ViewportFrame has drawn: Roblox draws about one shown ViewportFrame a frame, in turn (CLAUDE.md
-- Notes), so a new view shows after a round of them; the roll slot counts the same way (RevealController roundFrames).
local function viewRound()
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return 12 end
	local n = 0
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("ViewportFrame") and d.Visible then
			local shown, a = true, d.Parent
			while a and a ~= pg do
				if a:IsA("GuiObject") and not a.Visible then shown = false break end
				if a:IsA("LayerCollector") then
					if a:IsA("ScreenGui") and not a.Enabled then shown = false end
					break
				end
				a = a.Parent
			end
			if shown then n += 1 end
		end
	end
	return math.max(12, math.ceil(n * 1.1) + 6)
end

local bossToken = 0
local function bossEntrance(name)
	local c = Fx.Boss
	local wb = Fx.WaveBanner
	local card = Fx.BossCard
	bossToken += 1
	local my = bossToken
	-- NotifyController hides its toasts while this is set: they sit above the card and covered it on phones
	Players.LocalPlayer:SetAttribute("BossCardUp", true)
	local gui = getFxGui()
	for _, n in ipairs({ "BossDarken", "BossBanner" }) do
		local old = gui:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	-- one boss, or a pair announced as "A & B" (monster variety): the pair shares the card, the first boss's colour
	local parts = string.split(tostring(name or "BOSS"), " & ")
	local pair = #parts >= 2
	local bosses = waveBosses(name)
	local boss = bosses[1]
	local ids = {}
	for i, b in ipairs(bosses) do
		ids[i] = b.Id
	end
	local runState = ReplicatedStorage:FindFirstChild("RunState")
	local bossColor = (boss and typeof(boss.Color) == "Color3") and boss.Color or wb.BossColor
	local epithet = pair and #ids >= 2 and card.PairTitles and card.PairTitles[table.concat(ids, "+")] or nil
	epithet = epithet or (boss and card.Titles[boss.Id])
	if not epithet then
		local world = runState and runState:GetAttribute("WorldName")
		epithet = "Terror of the " .. tostring(world and world ~= "" and world or "Realm")
	end
	local wave = runState and runState:GetAttribute("Wave") or "?"
	local posY = 0.52
	-- a pair's card is wider (a wider portrait) and taller (two name lines)
	local wide, tall = pair and HB.PairWide or 0, pair and HB.PairTall or 0
	local col = 160 + wide

	local dark = make("Frame", {
		Name = "BossDarken", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = 0,
	}, gui)
	local holder = make("Frame", {
		Name = "BossBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.6, 0, posY, 0),
		Size = UDim2.fromOffset(600 + wide, 156 + tall), BackgroundColor3 = wb.Panel, BorderSizePixel = 0, ZIndex = 2,
		ClipsDescendants = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 22) }, holder)
	make("UIStroke", { Thickness = 5, Color = wb.BossColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, holder)
	make("UIGradient", { Color = ColorSequence.new(wb.Panel:Lerp(wb.BossColor, 0.5), wb.Panel), Rotation = 0 }, holder)
	local scale = make("UIScale", { Scale = viewScale() }, holder)

	-- portrait: boss-coloured backdrop + silhouette of the boss model (skull until it streams in). The backdrop keeps
	-- the boss's hue but never goes dark: a black-and-gold scorpion's silhouette vanished on a black backdrop.
	local hue, sat, val = bossColor:ToHSV()
	local backColor = Color3.fromHSV(hue, math.min(sat, 0.75), math.max(val, 0.8))
	local portrait = make("Frame", {
		Name = "Portrait", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(132 + wide, 132 + tall),
		BackgroundColor3 = backColor:Lerp(Color3.new(1, 1, 1), 0.35), BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = true,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, portrait)
	make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 214, 90), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, portrait)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(backColor:Lerp(Color3.new(1, 1, 1), 0.55), backColor:Lerp(Color3.new(0, 0, 0), 0.3)),
	}, portrait)
	local vp = make("ViewportFrame", {
		Name = "Silhouette", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4,
		ImageColor3 = card.PortraitTint, Ambient = Color3.new(1, 1, 1), LightColor = Color3.new(1, 1, 1),
	}, portrait)
	local skull = text(portrait, {
		Text = "☠", TextColor3 = card.PortraitTint, Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 1, -32), ZIndex = 5,
		TextStrokeTransparency = 1,
	})
	local portraitScale = make("UIScale", { Scale = 0.6 }, portrait)

	-- text column
	local tag = make("Frame", {
		Position = UDim2.fromOffset(col, 12), Size = UDim2.fromOffset(pair and HB.PairTagWidth or 170, 26),
		BackgroundColor3 = wb.BossColor, BorderSizePixel = 0, ZIndex = 3,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, tag)
	text(tag, {
		Text = (pair and HB.PairTag or "BOSS") .. "  ·  WAVE " .. tostring(wave), Size = UDim2.new(1, -16, 1, -6),
		Position = UDim2.fromOffset(8, 3), ZIndex = 4, TextStrokeTransparency = 0.6,
	})
	-- the name; a pair: one name a line, the second after a gold "&"
	text(holder, {
		Text = pair and richNames(parts) or string.upper(tostring(name or "BOSS")), RichText = pair,
		Position = UDim2.fromOffset(col, 40), Size = UDim2.new(1, -(col + 16), 0, 50 + tall),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	})
	text(holder, {
		Text = epithet, TextColor3 = bossColor:Lerp(Color3.new(1, 1, 1), 0.55), Position = UDim2.fromOffset(col, 90 + tall),
		Size = UDim2.new(1, -(col + 16), 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		FontFace = FONT_FACE, TextStrokeTransparency = 0.4,
	})
	-- health preview: bar fills up, number counts up
	local barBack = make("Frame", {
		Position = UDim2.fromOffset(col, 120 + tall), Size = UDim2.new(1, -(col + 16), 0, 20),
		BackgroundColor3 = Color3.fromRGB(20, 20, 23), BorderSizePixel = 0, ZIndex = 3,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, barBack)
	make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(10, 6, 20) }, barBack)
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = wb.BossColor, BorderSizePixel = 0, ZIndex = 4,
	}, barBack)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 140, 140), Color3.fromRGB(200, 30, 50)) }, fill)
	local hpText = text(barBack, {
		Text = "♥ ???", Size = UDim2.new(1, -12, 1, -4), Position = UDim2.fromOffset(6, 2), ZIndex = 5,
		TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.2,
	})
	-- shine sweep across the card
	local shine = make("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55,
		BorderSizePixel = 0, ZIndex = 6, Active = false,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(0, 22) }, shine)
	local shineGrad = make("UIGradient", {
		Rotation = 20, Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	TweenService:Create(dark, TweenInfo.new(c.DarkenTime), { BackgroundTransparency = 1 - c.Darken }):Play()
	TweenService:Create(holder, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, posY, 0) }):Play()
	CameraShake.Shake(c.EntranceShake, c.EntranceShakeTime)

	-- portrait + health fill after the slide-in
	task.spawn(function()
		task.wait(0.3)
		if my ~= bossToken then return end
		TweenService:Create(portraitScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(shineGrad, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Offset = Vector2.new(1.2, 0) }):Play()
		local max = 0
		local t0 = os.clock()
		while max <= 0 and os.clock() - t0 < 0.8 do
			max = runState and tonumber(runState:GetAttribute("BossMaxHealth")) or 0
			if max <= 0 then task.wait(0.05) end
		end
		if my ~= bossToken or not fill.Parent then return end
		local dur = 0.9
		TweenService:Create(fill, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
		local s0 = os.clock()
		while os.clock() - s0 < dur do
			if my ~= bossToken or not hpText.Parent then return end
			local a = 1 - (1 - (os.clock() - s0) / dur) ^ 4
			hpText.Text = max > 0 and ("♥ " .. NumberFormat.Short(math.floor(max * a)) .. " HP") or "♥ ???"
			task.wait()
		end
		hpText.Text = max > 0 and ("♥ " .. NumberFormat.Short(max) .. " HP") or "♥ ???"
	end)
	task.spawn(function()
		local models = #ids > 0 and findBossModels(ids, 1.2) or { findBossModel(1.2) }
		local model = models[1]
		if my ~= bossToken or not model or not vp.Parent then return end
		-- the silhouette draws while see-through and shows once its turn has come; the skull holds the frame meanwhile
		-- (until 2026-12-17 the skull went at once and the card showed an empty backdrop until the view drew)
		vp.ImageTransparency = 1
		local filled
		if pair and #models >= 2 then
			filled = fillPair(vp, models, (132 + wide) / (132 + tall))
		else
			filled = fillPortrait(vp, model)
		end
		if filled then
			for _ = 1, viewRound() do
				RunService.RenderStepped:Wait()
				if my ~= bossToken or not vp.Parent then return end
			end
			-- a crossfade: hiding the skull at once left one frame with neither on the card
			local fade = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(vp, fade, { ImageTransparency = 0 }):Play()
			TweenService:Create(skull, fade, { TextTransparency = 1 }):Play()
		end
	end)

	task.spawn(function()
		local t0 = os.clock()
		local hold = card.Hold or c.Hold
		while os.clock() - t0 < hold do
			if my ~= bossToken then return end
			if not holder.Parent then
				Players.LocalPlayer:SetAttribute("BossCardUp", false)
				return
			end
			local t = os.clock() - t0
			skull.Rotation = math.sin(t * 12) * 8
			if t > 0.65 then
				portraitScale.Scale = 1 + math.sin(t * 5) * 0.025
			end
			task.wait()
		end
		if my ~= bossToken then return end
		Players.LocalPlayer:SetAttribute("BossCardUp", false)
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = viewScale() * 0.9 }):Play()
		TweenService:Create(holder, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1.6, 0, posY, 0) }):Play()
		local t = TweenService:Create(dark, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		if my == bossToken then
			holder:Destroy()
			dark:Destroy()
		end
	end)
end

function BannerController:Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Banner")
	local label = gui:WaitForChild("Text")
	local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce")
	local basePos = label.Position
	local token = 0

	local function show(text, color, shake)
		token += 1
		local my = token
		label.Text = text
		label.TextColor3 = color
		label.Visible = true
		label.TextTransparency = 1
		label.Position = basePos + UDim2.new(0, 0, 0, -30)
		TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextTransparency = 0,
			Position = basePos,
		}):Play()
		task.spawn(function()
			if shake then
				task.wait(0.35)
				for _ = 1, 8 do
					if my ~= token then return end
					label.Position = basePos + UDim2.new(0, math.random(-8, 8), 0, math.random(-6, 6))
					task.wait(0.04)
				end
				label.Position = basePos
				task.wait(1.6)
			else
				task.wait(1.95)
			end
			if my ~= token then return end
			local t = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, Position = basePos + UDim2.new(0, 0, 0, -20) })
			t:Play()
			t.Completed:Wait()
			if my == token then
				label.Visible = false
				label.Position = basePos
			end
		end)
	end

	announce.OnClientEvent:Connect(function(kind, payload)
		payload = payload or {}
		if TEXT_BANNERS[kind] and UIData.Toasts.Banners == false then
			Notify.LogHeld("banner", kind .. (payload.Name and (" " .. tostring(payload.Name)) or "")
				.. (kind == "Night" and (payload.IsNight and " (night)" or " (day)") or ""))
			return
		end
		if kind == "WaveStart" then
			-- camera sweep to the gates first (if it plays), then the banner
			local okSweep, sweepTime = pcall(WaveCamera.Begin, payload)
			if not okSweep then
				warn("[BannerController] wave camera: " .. tostring(sweepTime))
				sweepTime = 0
			end
			task.spawn(function()
				if (tonumber(sweepTime) or 0) > 0 then
					local t0 = os.clock()
					repeat
						task.wait(0.05)
					until not WaveCamera.IsActive() or os.clock() - t0 > sweepTime + 1.5
				end
				local ok, err = pcall(waveBanner, payload.Wave, payload.IsBoss == true, payload.Twist)
				if not ok then
					warn("[BannerController] " .. tostring(err))
					show("Wave " .. tostring(payload.Wave), payload.IsBoss and RED or YELLOW, payload.IsBoss == true)
				end
			end)
		elseif kind == "BossSpawn" then
			local ok, err = pcall(bossEntrance, payload.BossName)
			if not ok then
				warn("[BannerController] " .. tostring(err))
			end
		elseif kind == "Weather" then
			local WEATHER_TEXT = {
				Sandstorm = { "SANDSTORM! Turret range reduced", Color3.fromRGB(240, 200, 120) },
				Blizzard = { "BLIZZARD! Get inside a room to stay warm", Color3.fromRGB(200, 230, 255) },
				PoisonFog = { "POISON FOG! Take shelter", Color3.fromRGB(160, 230, 110) },
				Eruption = { "ERUPTION! Lava rocks incoming", Color3.fromRGB(255, 120, 60) },
				Tide = { "HIGH TIDE! Low ground floods", Color3.fromRGB(110, 190, 255) },
				Wind = { "WIND GUST!", Color3.fromRGB(220, 235, 255) },
				Meteors = { "METEOR SHOWER!", Color3.fromRGB(255, 160, 90) },
			}
			local w = WEATHER_TEXT[payload.Name]
			if w then show(payload.Text or w[1], w[2], true) end
		elseif kind == "SecondWind" then
			show("SECOND WIND! Everyone is back up", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Revived" then
			show("REVIVED by " .. tostring(payload.By or "a player") .. "!", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Night" then
			if payload.IsNight then
				show("Night falls... enemies grow stronger", Color3.fromRGB(150, 170, 255), false)
			else
				show("Day breaks", Color3.fromRGB(255, 240, 150), false)
			end
		end
	end)
end

return BannerController
