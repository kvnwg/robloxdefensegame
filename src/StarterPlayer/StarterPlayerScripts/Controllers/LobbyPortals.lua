-- LobbyPortals: the eight world portals of the lobby.
--   * draws each world's doorway as a glowing window into it (SurfaceGui: sky to horizon glow, biome motif as
--     layered silhouettes, path of light, vignette; colours in Data.Lobby.Portals) with a slowly turning swirl ring
--   * per player: worlds above HighestUnlockedWorld stay sealed (chains, lock, dark veil, no sparkles)
--   * walk up: card with the world, difficulty, mechanic, your status, checkpoint, best wave; unlocked
--     worlds get PLAY (opens the PLAY menu with that world picked).
--   * a world unlocked since the last visit (above the player attribute SeenUnlockedWorld) stays sealed
--     until its unlock animation plays: the seal trembles, shatters and bursts in light (Data.Ceremony.
--     PortalUnlock); then ProgressRequest("SeenWorld", order) so it only plays once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Lobby = require(Data.Lobby)
local Worlds = require(Data.Worlds)
local UIKit = require(script.Parent.UIKit)
local LobbyCard = require(script.Parent.LobbyCard)
local ProfileController = require(script.Parent.ProfileController)
local Ceremony = require(Data.Ceremony)
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local LobbyPortals = {}
local W, H = 320, 480 -- canvas of the 20 x 30 stud screen at 16 px/stud

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function box(parent, color, x, y, w, h, z, props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z or 2
	for k, v in pairs(props or {}) do f[k] = v end
	f.Parent = parent
	return f
end

local function round(f, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
	return f
end

local function circle(parent, color, cx, cy, d, z)
	return round(box(parent, color, cx - d / 2, cy - d / 2, d, d, z))
end

local function diamond(parent, color, cx, cy, s, z)
	return box(parent, color, cx - s / 2, cy - s / 2, s, s, z, { Rotation = 45 })
end

local function CK(t, c) return ColorSequenceKeypoint.new(t, c) end
local function NK(t, v) return NumberSequenceKeypoint.new(t, v) end
local function gradient(f, rot, colors, transp)
	local g = Instance.new("UIGradient")
	g.Rotation = rot or 0
	if colors then g.Color = colors end
	if transp then g.Transparency = transp end
	g.Parent = f
	return g
end
local WHITE = Color3.new(1, 1, 1)

-- Doorway for one world (lobby-luxury): a glowing window into the world instead of a flat poster. Deep sky fading
-- into a bright horizon glow, the biome motif as layered silhouettes (far ridge lightest, near ground darkest),
-- a path of light leading in, soft vignette edges. Colours: Data.Lobby.Portals.<id> Top / Horizon / Sil.
-- Returns the swirl ring and its gradient (animated while unlocked).
local function drawArt(canvas, world, look)
	local top = look.Top or rgb(40, 60, 120)
	local hor = look.Horizon or rgb(255, 230, 170)
	local sil = look.Sil or rgb(30, 40, 60)
	local far, mid, near = sil:Lerp(hor, 0.42), sil:Lerp(hor, 0.2), sil
	local glow = hor:Lerp(WHITE, 0.45)
	local motif = look.Motif or "Trees"
	local HY = 300 -- horizon line
	-- everything is drawn inside a clipping frame: shapes may run past the canvas edge, and a SurfaceGui would
	-- otherwise draw them onto the stone around the doorway
	canvas = box(canvas, WHITE, 0, 0, W, H, 1, { Name = "Art", BackgroundTransparency = 1, ClipsDescendants = true })

	local sky = box(canvas, WHITE, 0, 0, W, H, 1)
	gradient(sky, 90, ColorSequence.new({ CK(0, top), CK(0.4, top:Lerp(hor, 0.4)), CK(HY / H, hor), CK(1, hor) }))
	for i, d in ipairs({ 330, 240, 160, 90 }) do -- horizon glow
		round(box(canvas, glow, W / 2 - d / 2, HY - d * 0.34, d, d * 0.68, 2, { BackgroundTransparency = 0.86 - i * 0.13 }))
	end
	if top.R + top.G + top.B < 1.2 then -- stars in dark skies
		for i = 1, 18 do
			circle(canvas, WHITE, (i * 71) % W, 14 + (i * 43) % 150, (i % 3 == 0) and 4 or 2.5, 2).BackgroundTransparency = 0.25 + (i % 4) * 0.15
		end
	end
	if look.Sun then
		circle(canvas, glow, W / 2 + 64, HY - 74, 120, 3).BackgroundTransparency = 0.78
		circle(canvas, hor:Lerp(WHITE, 0.75), W / 2 + 64, HY - 74, 58, 3)
	end
	if look.Moon then
		circle(canvas, rgb(236, 230, 255), 236, 92, 58, 3)
		circle(canvas, top:Lerp(hor, 0.15), 252, 80, 50, 3)
	end

	local z = 4
	if motif == "Trees" then
		for _, h in ipairs({ { 40, 330, 260 }, { 210, 340, 300 } }) do circle(canvas, far, h[1], h[2], h[3], z) end
		for _, t in ipairs({ { 52, 0.9 }, { 118, 0.7 }, { 206, 0.8 }, { 274, 1 } }) do
			local x, s = t[1], t[2]
			box(canvas, mid, x - 5 * s, HY - 40 * s, 10 * s, 60 * s, z + 2)
			circle(canvas, mid, x, HY - 58 * s, 70 * s, z + 2)
			circle(canvas, mid, x - 22 * s, HY - 40 * s, 44 * s, z + 2)
			circle(canvas, mid, x + 22 * s, HY - 42 * s, 48 * s, z + 2)
		end
	elseif motif == "Cactus" then
		round(box(canvas, far, 18, HY - 62, 96, 80, z), UDim.new(0, 8))
		round(box(canvas, far, 210, HY - 44, 120, 60, z), UDim.new(0, 8))
		for _, x in ipairs({ 74, 246 }) do
			round(box(canvas, mid, x - 11, HY - 96, 22, 126, z + 2), UDim.new(0, 10))
			round(box(canvas, mid, x - 34, HY - 76, 13, 42, z + 2), UDim.new(0, 6))
			box(canvas, mid, x - 34, HY - 42, 26, 11, z + 2)
			round(box(canvas, mid, x + 21, HY - 86, 13, 36, z + 2), UDim.new(0, 6))
			box(canvas, mid, x + 9, HY - 58, 25, 11, z + 2)
		end
	elseif motif == "Pines" then
		for _, m in ipairs({ { 70, 210 }, { 220, 250 }, { 150, 170 } }) do
			diamond(canvas, far, m[1], HY + 10, m[2] * 0.72, z)
			diamond(canvas, hor:Lerp(WHITE, 0.55), m[1], HY + 10 - m[2] * 0.36, m[2] * 0.2, z + 1)
		end
		for _, x in ipairs({ 40, 104, 196, 282 }) do
			diamond(canvas, mid, x, HY - 6, 58, z + 2)
			diamond(canvas, mid, x, HY - 38, 44, z + 2)
			diamond(canvas, mid, x, HY - 64, 28, z + 2)
		end
	elseif motif == "Mushrooms" then
		for i = 0, 7 do circle(canvas, far, 20 + i * 42, HY - 10 + (i % 2) * 14, 80, z) end
		for _, m in ipairs({ { 66, 1.15 }, { 168, 0.8 }, { 258, 1 } }) do
			local x, s = m[1], m[2]
			box(canvas, mid, x - 7 * s, HY - 44 * s, 14 * s, 64 * s, z + 2)
			round(box(canvas, mid, x - 40 * s, HY - 68 * s, 80 * s, 38 * s, z + 2), UDim.new(0.5, 0))
			circle(canvas, glow, x - 14 * s, HY - 56 * s, 9 * s, z + 3)
			circle(canvas, glow, x + 14 * s, HY - 52 * s, 7 * s, z + 3)
		end
		for i = 1, 10 do circle(canvas, glow, 18 + i * 29, 150 + (i * 37) % 120, 5, z + 3).BackgroundTransparency = 0.2 end
	elseif motif == "Volcano" then
		diamond(canvas, far, W / 2, HY + 70, 290, z)
		circle(canvas, glow, W / 2, HY - 132, 64, z + 1).BackgroundTransparency = 0.15
		circle(canvas, hor, W / 2, HY - 132, 120, z).BackgroundTransparency = 0.7
		box(canvas, hor, W / 2 - 5, HY - 120, 10, 110, z + 1, { Rotation = 8 })
		box(canvas, hor, W / 2 + 26, HY - 84, 8, 84, z + 1, { Rotation = -14 })
		for _, r in ipairs({ { 50, 64 }, { 270, 54 } }) do round(box(canvas, mid, r[1] - r[2] / 2, HY - r[2] * 0.6, r[2], r[2], z + 2), UDim.new(0.3, 0)) end
		for i = 1, 9 do circle(canvas, glow, 24 + i * 32, 70 + (i * 53) % 150, 5, z + 3) end
	elseif motif == "Islands" then
		box(canvas, top:Lerp(hor, 0.55), 0, HY - 6, W, H - HY + 6, z)
		for i = 1, 7 do box(canvas, glow, 20 + (i * 47) % 260, HY + 12 + i * 22, 30 + (i % 3) * 14, 3, z + 1).BackgroundTransparency = 0.25 end
		for _, m in ipairs({ { 80, 1 }, { 236, 0.8 } }) do
			local x, s = m[1], m[2]
			round(box(canvas, mid, x - 62 * s, HY - 22 * s, 124 * s, 36 * s, z + 2), UDim.new(0.5, 0))
			box(canvas, mid, x - 4 * s, HY - 104 * s, 8 * s, 90 * s, z + 2, { Rotation = 8 })
			for _, a in ipairs({ -38, 0, 38 }) do box(canvas, mid, x - 26 * s, HY - 108 * s, 56 * s, 12 * s, z + 2, { Rotation = a }) end
		end
	elseif motif == "DeadTrees" then
		for i = 0, 9 do diamond(canvas, far, 16 + i * 34, HY + 4, 46 + (i % 3) * 12, z) end
		for _, x in ipairs({ 56, 262 }) do
			box(canvas, mid, x - 6, HY - 128, 12, 150, z + 2)
			box(canvas, mid, x - 30, HY - 116, 6, 62, z + 2, { Rotation = -40 })
			box(canvas, mid, x + 18, HY - 100, 6, 54, z + 2, { Rotation = 38 })
		end
		for _, x in ipairs({ 128, 162, 196 }) do round(box(canvas, mid, x - 11, HY - 30, 22, 38, z + 2), UDim.new(0, 9)) end
		for i = 1, 7 do circle(canvas, glow, 30 + i * 38, 150 + (i % 3) * 40, 8, z + 3).BackgroundTransparency = 0.1 end
	elseif motif == "Clouds" then
		local lit = hor:Lerp(WHITE, 0.6)
		round(box(canvas, mid, 100, HY - 70, 120, 22, z + 2), UDim.new(0.5, 0))
		for _, x in ipairs({ 112, 140, 168, 196 }) do box(canvas, mid, x, HY - 128, 9, 60, z + 2) end
		box(canvas, mid, 102, HY - 140, 116, 14, z + 2)
		diamond(canvas, mid, W / 2, HY - 140, 60, z + 1)
		for _, c in ipairs({ { 50, HY + 40, 1.3 }, { 260, HY + 30, 1.1 }, { 160, HY + 110, 1.6 }, { 60, 150, 0.6 }, { 262, 190, 0.7 } }) do
			local x, y, s = c[1], c[2], c[3]
			circle(canvas, lit, x, y, 70 * s, z + 3)
			circle(canvas, lit, x - 34 * s, y + 10 * s, 50 * s, z + 3)
			circle(canvas, lit, x + 36 * s, y + 8 * s, 54 * s, z + 3)
		end
	end
	if look.Snow then
		for i = 1, 16 do circle(canvas, WHITE, (i * 53) % W, 30 + (i * 37) % 300, 5, 12).BackgroundTransparency = 0.2 end
	end

	-- near ground and a path of light leading into the world (clouds and sea have their own floor)
	if motif ~= "Clouds" and motif ~= "Islands" then
		local g = box(canvas, near, 0, HY + 14, W, H - HY - 14, 8)
		gradient(g, 90, nil, NumberSequence.new({ NK(0, 0.15), NK(0.25, 0), NK(1, 0) }))
		circle(canvas, near, 30, HY + 40, 170, 8)
		circle(canvas, near, 290, HY + 46, 180, 8)
		local n = 12
		for i = 0, n - 1 do
			local t = i / n
			local y = HY + 18 + (H - HY - 18) * t
			local w = 8 + 170 * t * t
			box(canvas, hor, W / 2 - w / 2, y, w, (H - HY) / n + 1, 9, { BackgroundTransparency = 0.05 + 0.55 * t })
		end
	end

	-- vignette: darker edges make the door read as a deep opening
	local vig = top:Lerp(Color3.new(0, 0, 0), 0.5)
	local l = box(canvas, vig, 0, 0, 70, H, 20)
	gradient(l, 0, nil, NumberSequence.new({ NK(0, 0.1), NK(1, 1) }))
	local r = box(canvas, vig, W - 70, 0, 70, H, 20)
	gradient(r, 180, nil, NumberSequence.new({ NK(0, 0.1), NK(1, 1) }))
	local tp = box(canvas, vig, 0, 0, W, 110, 20)
	gradient(tp, 90, nil, NumberSequence.new({ NK(0, 0.15), NK(1, 1) }))

	-- swirl ring
	local ring = round(box(canvas, WHITE, W / 2 - 140, H / 2 - 180, 280, 360, 30, { BackgroundTransparency = 1 }), UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = glow
	stroke.Transparency = 0.5
	stroke.Parent = ring
	local sg = gradient(stroke, 0, nil, NumberSequence.new({ NK(0, 0), NK(0.5, 0.95), NK(1, 0) }))
	return ring, sg
end

local function statusOf(world)
	local p = ProfileController.Get()
	local lp = Players.LocalPlayer
	local highest = tonumber(p.HighestUnlockedWorld) or (lp and tonumber(lp:GetAttribute("HighestUnlockedWorld"))) or 1
	local cleared = tonumber(p.HighestClearedWorld) or 0
	-- COMING SOON worlds (Data.Lobby.ComingSoon, user 2026-12-16) stay sealed whatever is unlocked
	local soon = Lobby.ComingSoon ~= nil and Lobby.ComingSoon[world.Id] == true
	return world.Order <= highest and not soon, world.Order <= cleared, p, soon
end

local function cardFn(world, accent)
	return function()
		local unlocked, cleared, p, soon = statusOf(world)
		local status
		if soon then
			status = ('<font color="#%s">COMING SOON</font>: a new world on the way'):format(UIKit.Yellow:ToHex())
		elseif cleared then
			status = ('<font color="#%s">CLEARED</font>'):format(UIKit.Green:ToHex())
		elseif unlocked then
			status = ('<font color="#%s">Unlocked</font>'):format(UIKit.Yellow:ToHex())
		else
			status = ('<font color="#%s">LOCKED</font>: clear world %d to open'):format(UIKit.Red:ToHex(), world.Order - 1)
		end
		local cp = p.Checkpoints and p.Checkpoints[tostring(world.Order)]
		local extra = {}
		if cp and cp.Wave then table.insert(extra, "Checkpoint: wave " .. tostring(cp.Wave)) end
		local best = p.Stats and tonumber(p.Stats.HighestWave) or 0
		if best > 0 then table.insert(extra, "Best wave: " .. tostring(best)) end
		local body = ('%s  ·  %s difficulty\n%s\n%s'):format(status, tostring(world.Difficulty or "?"), world.Mechanic or "", table.concat(extra, "   "))
		local button
		if unlocked then
			button = {
				Text = "PLAY", Color = UIKit.Green, Icon = "Play",
				Callback = function()
					require(script.Parent.PlayMenuController).Open(world.Id)
				end,
			}
		elseif soon then
			button = { Text = "COMING SOON", Color = UIKit.Grey, Icon = "Lock" }
		else
			button = { Text = "LOCKED", Color = UIKit.Grey, Icon = "Lock" }
		end
		return {
			Title = ("WORLD %d: %s"):format(world.Order, string.upper(world.Name)), TitleColor = accent,
			Body = body, Buttons = { button },
		}
	end
end

-- the museum's world paintings use the same art (LobbyMuseum)
LobbyPortals.DrawArt = drawArt
LobbyPortals.ArtSize = Vector2.new(W, H)
LobbyPortals.ArtHorizon = 300 -- y of the horizon line in drawArt (the PLAY menu crops its world cards around it)

function LobbyPortals.Setup(ctx)
	local folder = ctx.Lobby:WaitForChild("Portals", 30)
	if not folder then return end
	local portals = {}
	for _, w in ipairs(Worlds.List) do
		local pm = folder:WaitForChild("Portal_" .. w.Id, 10)
		local screen = pm and pm:WaitForChild("Screen", 10)
		if screen then
			local look = Lobby.Portals[w.Id] or {}
			local accent = ((w.Palette and w.Palette.Ground) or rgb(120, 200, 90)):Lerp(Color3.new(1, 1, 1), 0.35)
			local gui = Instance.new("SurfaceGui")
			gui.Name = "PortalArt"
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(W, H)
			gui.LightInfluence = 0
			gui.Brightness = 1.6 -- the horizon glow catches a little bloom
			gui.MaxDistance = 400
			local ring, ringGrad = drawArt(gui, w, look)
			-- locked: a quiet dark pill under the padlock instead of big red text
			local locked = round(box(gui, rgb(14, 12, 28), W / 2 - 124, 300, 248, 74, 40, {
				Name = "LockedText", BackgroundTransparency = 0.22, Visible = false,
			}), UDim.new(0.5, 0))
			local lockedSmall = UIKit.label(locked, {
				Name = "Small", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 9), Max = 20, Body = true,
				Text = "LOCKED", TextColor3 = rgb(190, 184, 220), ZIndex = 41, NoStroke = true,
			})
			local lockedLabel = UIKit.label(locked, {
				Name = "Req", Size = UDim2.new(1, -24, 0, 32), Position = UDim2.fromOffset(12, 32), Max = 30,
				Text = "", ZIndex = 41, NoStroke = true,
			})
			gui.Parent = screen
			local seal = pm:FindFirstChild("Seal")
			local sealParts = {}
			if seal then
				for _, d in ipairs(seal:GetDescendants()) do
					if d:IsA("BasePart") then table.insert(sealParts, d) end
				end
			end
			table.insert(portals, {
				World = w, Ring = ring, RingGrad = ringGrad, Locked = locked, LockedLabel = lockedLabel, LockedSmall = lockedSmall, Seal = sealParts, Screen = screen,
				Sparkles = screen:FindFirstChild("Sparkles"), State = nil,
			})
			ctx.Register({
				Key = "Portal_" .. w.Id, Position = screen.Position + screen.CFrame.LookVector * 8 - Vector3.new(0, 13, 0),
				Range = Lobby.Interact.PortalRange, Card = cardFn(w, accent),
			})
		end
	end

	-- portal unlock animation (first time a newly unlocked world is seen)
	local localPlayer = Players.LocalPlayer
	local function seenWorld()
		return localPlayer and tonumber(localPlayer:GetAttribute("SeenUnlockedWorld")) or nil
	end
	local function pendingUnlock(p, unlocked)
		local seen = seenWorld()
		return unlocked and seen ~= nil and p.World.Order > seen and p.World.Order > 1 and not p.Played
	end

	local function apply()
		for _, p in ipairs(portals) do
			local unlocked = statusOf(p.World)
			if pendingUnlock(p, unlocked) then unlocked = false end -- keep the seal until the animation
			if p.State ~= unlocked then
				p.State = unlocked
				for _, part in ipairs(p.Seal) do
					part.Transparency = unlocked and 1 or (part:GetAttribute("BaseTransparency") or 0)
				end
				if p.Sparkles then p.Sparkles.Enabled = unlocked end
				local _, _, _, soon = statusOf(p.World)
				p.LockedSmall.Text = soon and "NEW WORLD" or "LOCKED"
				p.LockedLabel.Text = soon and "COMING SOON" or ("Clear World " .. tostring(p.World.Order - 1))
				p.LockedLabel.TextColor3 = soon and UIKit.Yellow or Color3.new(1, 1, 1)
				p.Locked.Visible = not unlocked
				p.Ring.Visible = unlocked
			end
		end
	end
	local UC = Ceremony.PortalUnlock
	local function unlockFx(p)
		local screen = p.Screen
		local base = {}
		for _, part in ipairs(p.Seal) do base[part] = part.CFrame end
		-- tremble
		local t0 = os.clock()
		local shake = RunService.RenderStepped:Connect(function()
			local k = math.clamp((os.clock() - t0) / (UC.ShakeSeconds or 1.2), 0, 1)
			for part, cf in pairs(base) do
				local m = 0.15 + 0.5 * k
				part.CFrame = cf * CFrame.new(math.random() * m - m / 2, math.random() * m - m / 2, math.random() * m - m / 2)
			end
		end)
		local okA, Audio = pcall(require, script.Parent.AudioController)
		if okA and Audio.PlayAt then pcall(Audio.PlayAt, "PowerUp", screen.Position) end
		task.wait(UC.ShakeSeconds or 1.2)
		shake:Disconnect()
		-- shatter: links fly outward and fade
		local out = screen.CFrame.LookVector
		for part, cf in pairs(base) do
			part.CFrame = cf
			local dir = (part.Position - screen.Position)
			dir = (dir.Magnitude > 0.1 and dir.Unit or Vector3.yAxis) * 8 + out * 10 + Vector3.new(0, 4, 0)
			local spin = CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
			TweenService:Create(part, TweenInfo.new(UC.BreakSeconds or 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = (cf + dir) * spin, Transparency = 1,
			}):Play()
		end
		if okA and Audio.PlayAt then pcall(Audio.PlayAt, "Break", screen.Position) end
		-- burst of light
		local att = Instance.new("Attachment")
		att.WorldPosition = screen.Position + out * 2
		att.Parent = workspace.Terrain
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(UC.BurstColor or Color3.fromRGB(255, 230, 120), Color3.new(1, 1, 1))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0, 1)
		pe.Lifetime = NumberRange.new(0.9, 1.6)
		pe.Speed = NumberRange.new(18, 36)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 2
		pe.Rate = 0
		pe.Parent = att
		pe:Emit(140)
		local light = Instance.new("PointLight")
		light.Color = UC.BurstColor or Color3.fromRGB(255, 230, 120)
		light.Range = 50
		light.Brightness = 8
		light.Parent = att
		TweenService:Create(light, TweenInfo.new(1.2), { Brightness = 0 }):Play()
		Debris:AddItem(att, 3)
		task.wait(UC.BreakSeconds or 0.8)
		for part, cf in pairs(base) do part.CFrame = cf end -- back in place (hidden by apply)
		apply()
		local okN, Notify = pcall(require, script.Parent.NotifyController)
		if okN then Notify.Toast(("World %d: %s unlocked!"):format(p.World.Order, p.World.Name), "gold") end
	end

	local playing = false
	local function checkUnlockFx()
		if playing or not ctx.Alive() then return end
		local rs = ReplicatedStorage:FindFirstChild("RunState")
		if rs and rs:GetAttribute("Mode") == "Run" then return end -- only while the player is in the lobby
		local queue = {}
		for _, p in ipairs(portals) do
			if pendingUnlock(p, statusOf(p.World)) then table.insert(queue, p) end
		end
		if #queue == 0 then return end
		playing = true
		task.spawn(function()
			task.wait(UC.Delay or 1.2)
			local maxOrder = 0
			for _, p in ipairs(queue) do
				if not ctx.Alive() then break end
				p.Played = true
				local ok, err = pcall(unlockFx, p)
				if not ok then warn("[LobbyPortals] unlock fx: " .. tostring(err)) apply() end
				maxOrder = math.max(maxOrder, p.World.Order)
				task.wait(UC.Stagger or 1.5)
			end
			if maxOrder > 0 then
				local okP, Progress = pcall(require, script.Parent.ProgressController)
				if okP then Progress.Request("SeenWorld", maxOrder) end
			end
			playing = false
		end)
	end

	local function update()
		apply()
		checkUnlockFx()
	end
	update()
	ProfileController.Changed:Connect(update)
	if Players.LocalPlayer then
		Players.LocalPlayer:GetAttributeChangedSignal("HighestUnlockedWorld"):Connect(update)
		Players.LocalPlayer:GetAttributeChangedSignal("SeenUnlockedWorld"):Connect(update)
	end
	local runState = ReplicatedStorage:FindFirstChild("RunState")
	if runState then runState:GetAttributeChangedSignal("Mode"):Connect(update) end

	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ctx.Alive() then conn:Disconnect() return end
		local r = (os.clock() * 40) % 360
		for _, p in ipairs(portals) do
			if p.State then p.RingGrad.Rotation = r end
		end
	end)
end

return LobbyPortals
