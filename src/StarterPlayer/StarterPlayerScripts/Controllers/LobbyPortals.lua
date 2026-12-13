-- LobbyPortals: the eight world portals of the lobby.
--   * draws each world's biome inside its gate (SurfaceGui art in the world's palette, Data.Lobby.Portals motif)
--     with a slowly turning swirl ring
--   * per player: worlds above HighestUnlockedWorld stay sealed (chains, lock, dark veil, no sparkles)
--   * walk up: card with the world, difficulty, mechanic, your status, checkpoint, best wave; unlocked
--     worlds get GO TO PAD (Remotes.LobbyRequest "GoToPad": the server puts you on a free party pad).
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

-- Biome picture for one world. Returns the swirl ring stroke (animated) .
local function drawArt(canvas, world, look)
	local pal = world.Palette or {}
	local sky = pal.Sky or rgb(140, 200, 255)
	local ground = pal.Ground or rgb(110, 190, 80)
	local path = pal.Path or rgb(190, 160, 110)
	local motif = look.Motif or "Trees"
	local top, bottom = sky:Lerp(Color3.new(1, 1, 1), 0.3), sky
	if look.Moon then top, bottom = rgb(30, 22, 60), rgb(90, 70, 130) end
	if motif == "Volcano" then top, bottom = rgb(60, 22, 22), rgb(210, 90, 40) end
	if motif == "Mushrooms" then top, bottom = rgb(70, 92, 70), rgb(150, 176, 128) end
	local bg = box(canvas, Color3.new(1, 1, 1), 0, 0, W, H, 1)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = bg

	if look.Sun then circle(canvas, rgb(255, 232, 130), 236, 96, 74, 2) end
	if look.Moon then circle(canvas, rgb(232, 232, 255), 236, 96, 70, 2) circle(canvas, top, 254, 84, 58, 3) end

	local groundY = 340
	if motif ~= "Clouds" then
		circle(canvas, ground:Lerp(Color3.new(0, 0, 0), 0.12), 70, groundY + 70, 280, 3)
		circle(canvas, ground:Lerp(Color3.new(1, 1, 1), 0.08), 270, groundY + 90, 300, 3)
		box(canvas, ground, 0, groundY + 20, W, H - groundY, 4)
		box(canvas, path, W / 2 - 26, groundY + 40, 52, H - groundY, 5)
	end

	local z = 6
	if motif == "Trees" then
		for _, x in ipairs({ 46, 112, 214, 280 }) do
			box(canvas, rgb(115, 80, 50), x - 7, groundY - 30, 14, 60, z)
			circle(canvas, ground:Lerp(Color3.new(0, 0, 0), 0.25), x, groundY - 48, 64, z + 1)
			circle(canvas, ground:Lerp(Color3.new(1, 1, 1), 0.1), x - 8, groundY - 58, 30, z + 2)
		end
	elseif motif == "Cactus" then
		for _, x in ipairs({ 60, 250 }) do
			local c = rgb(70, 150, 80)
			round(box(canvas, c, x - 12, groundY - 90, 24, 120, z), UDim.new(0, 10))
			round(box(canvas, c, x - 36, groundY - 70, 14, 40, z), UDim.new(0, 7))
			box(canvas, c, x - 36, groundY - 36, 26, 12, z)
			round(box(canvas, c, x + 22, groundY - 80, 14, 34, z), UDim.new(0, 7))
			box(canvas, c, x + 10, groundY - 52, 26, 12, z)
		end
		box(canvas, rgb(200, 150, 90), 130, groundY - 40, 70, 60, z, { Rotation = 0 })
		box(canvas, rgb(220, 170, 110), 140, groundY - 60, 50, 20, z)
	elseif motif == "Pines" then
		for _, x in ipairs({ 50, 120, 210, 278 }) do
			local c = rgb(40, 100, 72)
			diamond(canvas, c, x, groundY - 10, 70, z)
			diamond(canvas, c, x, groundY - 46, 54, z + 1)
			diamond(canvas, rgb(240, 248, 255), x, groundY - 78, 30, z + 2)
		end
	elseif motif == "Mushrooms" then
		for _, m in ipairs({ { 70, 1.2, rgb(200, 70, 90) }, { 170, 0.8, rgb(160, 90, 220) }, { 260, 1.0, rgb(230, 120, 60) } }) do
			local x, s, c = m[1], m[2], m[3]
			box(canvas, rgb(240, 228, 200), x - 8 * s, groundY - 40 * s, 16 * s, 60 * s, z)
			round(box(canvas, c, x - 40 * s, groundY - 66 * s, 80 * s, 40 * s, z + 1), UDim.new(0.5, 0))
			circle(canvas, rgb(255, 255, 255), x - 14 * s, groundY - 54 * s, 10 * s, z + 2)
			circle(canvas, rgb(255, 255, 255), x + 12 * s, groundY - 50 * s, 8 * s, z + 2)
		end
		for i = 1, 8 do circle(canvas, rgb(170, 255, 120), 20 + i * 36, 200 + (i % 3) * 40, 8, z) end
	elseif motif == "Volcano" then
		diamond(canvas, rgb(70, 32, 26), W / 2, groundY + 60, 300, 3)
		circle(canvas, look.Glow or rgb(255, 110, 40), W / 2, groundY - 140, 70, 4)
		box(canvas, rgb(255, 130, 40), W / 2 - 6, groundY - 120, 12, 120, 5, { Rotation = 8 })
		box(canvas, rgb(255, 170, 60), W / 2 + 30, groundY - 80, 10, 90, 5, { Rotation = -14 })
		for i = 1, 6 do circle(canvas, rgb(255, 200, 90), 40 + i * 44, 160 - (i % 2) * 50, 7, z) end
	elseif motif == "Islands" then
		box(canvas, rgb(40, 150, 205), 0, groundY - 10, W, H - groundY + 10, z)
		for _, m in ipairs({ { 80, 1 }, { 240, 0.8 } }) do
			local x, s = m[1], m[2]
			round(box(canvas, rgb(240, 222, 160), x - 60 * s, groundY - 24 * s, 120 * s, 40 * s, z + 1), UDim.new(0.5, 0))
			box(canvas, rgb(130, 90, 50), x - 5 * s, groundY - 100 * s, 10 * s, 84 * s, z + 2, { Rotation = 8 })
			for _, a in ipairs({ -35, 0, 35 }) do
				box(canvas, rgb(60, 170, 80), x - 34 * s + 6, groundY - 106 * s, 56 * s, 14 * s, z + 3, { Rotation = a })
			end
		end
		for i = 1, 5 do box(canvas, rgb(200, 240, 255), 20 + i * 52, groundY + 40 + (i % 2) * 30, 30, 4, z + 1) end
	elseif motif == "DeadTrees" then
		for _, x in ipairs({ 60, 250 }) do
			local c = rgb(40, 30, 50)
			box(canvas, c, x - 6, groundY - 120, 12, 150, z)
			box(canvas, c, x - 30, groundY - 110, 6, 60, z, { Rotation = -40 })
			box(canvas, c, x + 20, groundY - 96, 6, 54, z, { Rotation = 38 })
		end
		for _, x in ipairs({ 120, 160, 200 }) do
			round(box(canvas, rgb(130, 126, 140), x - 12, groundY - 30, 24, 40, z), UDim.new(0, 10))
		end
		for i = 1, 6 do circle(canvas, rgb(170, 140, 255), 30 + i * 46, 180 + (i % 3) * 36, 9, z + 1) end
	elseif motif == "Clouds" then
		for _, c in ipairs({ { 60, 380, 1.2 }, { 250, 420, 1 }, { 160, 470, 1.4 }, { 70, 180, 0.6 }, { 250, 240, 0.7 } }) do
			local x, y, s = c[1], c[2], c[3]
			circle(canvas, Color3.new(1, 1, 1), x, y, 70 * s, z)
			circle(canvas, Color3.new(1, 1, 1), x - 34 * s, y + 10 * s, 50 * s, z)
			circle(canvas, Color3.new(1, 1, 1), x + 36 * s, y + 8 * s, 54 * s, z)
		end
		round(box(canvas, rgb(230, 236, 250), 90, 300, 140, 26, z + 1), UDim.new(0.5, 0))
		for _, x in ipairs({ 110, 140, 170, 200 }) do box(canvas, rgb(250, 250, 255), x, 240, 10, 60, z + 2) end
		box(canvas, rgb(250, 250, 255), 100, 228, 120, 14, z + 2)
	end
	if look.Snow then
		for i = 1, 14 do circle(canvas, Color3.new(1, 1, 1), (i * 53) % W, 30 + (i * 37) % 300, 6, 20) end
	end

	-- portal swirl ring
	local ring = round(box(canvas, Color3.new(1, 1, 1), W / 2 - 140, H / 2 - 180, 280, 360, 30, { BackgroundTransparency = 1 }), UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 10
	stroke.Color = ground:Lerp(Color3.new(1, 1, 1), 0.5)
	stroke.Parent = ring
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0),
	})
	sg.Parent = stroke
	return ring, sg
end

local function statusOf(world)
	local p = ProfileController.Get()
	local lp = Players.LocalPlayer
	local highest = tonumber(p.HighestUnlockedWorld) or (lp and tonumber(lp:GetAttribute("HighestUnlockedWorld"))) or 1
	local cleared = tonumber(p.HighestClearedWorld) or 0
	return world.Order <= highest, world.Order <= cleared, p
end

local function cardFn(world, accent)
	local busy = false
	return function()
		local unlocked, cleared, p = statusOf(world)
		local status
		if cleared then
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
				Text = "GO TO PAD", Color = UIKit.Green, Icon = "Play",
				Callback = function()
					if busy then return end
					busy = true
					task.spawn(function()
						local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LobbyRequest")
						local okCall, ok, msg = pcall(function() return remote:InvokeServer("GoToPad", world.Id) end)
						busy = false
						if not okCall then
							LobbyCard.Flash("Something went wrong", false)
						elseif not ok then
							LobbyCard.Flash(msg or "Can't do that", false)
						end
					end)
				end,
			}
		else
			button = { Text = "LOCKED", Color = UIKit.Grey, Icon = "Lock" }
		end
		return {
			Title = ("WORLD %d: %s"):format(world.Order, string.upper(world.Name)), TitleColor = accent,
			Body = body, Buttons = { button },
		}
	end
end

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
			gui.Brightness = 1.3
			gui.MaxDistance = 400
			local ring, ringGrad = drawArt(gui, w, look)
			local locked = UIKit.label(gui, {
				Name = "LockedText", Size = UDim2.fromOffset(W, 70), Position = UDim2.fromOffset(0, 360), Max = 60,
				Text = "LOCKED", TextColor3 = UIKit.Red, ZIndex = 40, Visible = false,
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
				World = w, Ring = ring, RingGrad = ringGrad, Locked = locked, Seal = sealParts, Screen = screen,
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
				p.Locked.Text = "LOCKED\nclear world " .. tostring(p.World.Order - 1)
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
