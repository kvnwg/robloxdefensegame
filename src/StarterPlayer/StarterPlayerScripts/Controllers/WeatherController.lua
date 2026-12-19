-- WeatherController: draws world weather on the client from RunState Weather / WeatherFog
-- (fog + blowing particles around the camera) and warns the player when the environment hurts them
-- (player attributes HeatExposed, Frost (0-1), Poisoned).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local UIKit = require(script.Parent.UIKit)

local WeatherController = {}

local LOOK = {
	-- Atm: the Atmosphere during the storm (Lighting.Fog* is ignored while an Atmosphere exists, and
	-- LightingService always keeps one), restored to the world's own values when it ends.
	-- Cover: a cloud deck in the dust colour, and under it the world's skybox is swapped on this client for
	-- Cover.Sky, one dusty texture on all six faces (free Creator Store "Sandstorm Skybox", model 3427391600):
	-- Atmosphere haze takes its colour from the skybox, so the blue cartoon sky turned the dust teal, and a bare
	-- sky left a light-blue band where the far ground fades into the horizon.
	-- (Art direction pass, docs/design-review/desert-arena/ and snow-arena/; other worlds keep the old fog-only look
	-- for now.) The blizzard keeps the world's cartoon sky: its blue tints the haze ice-blue, which suits snow.
	-- Size: particle size (default 0.6). Glow: particle LightEmission. Life: lifetime range in seconds (default 1.5-2.5); the
	-- particles start 25 studs above the camera, so slow ones need a long life to drift down to eye level.
	-- Poison fog (swamp-arena pass): a dense lime murk under a sickly cloud deck, the world's sky kept (its blue
	-- turns the haze a toxic teal-green), and slow glowing spores.
	Sandstorm = { Fog = Color3.fromRGB(225, 185, 120), Particle = Color3.fromRGB(230, 195, 130), Rate = 120, Speed = 60,
		Atm = { Density = 0.62, Offset = 0.6, Haze = 2.6, Glare = 0, Color = Color3.fromRGB(226, 172, 112), Decay = Color3.fromRGB(190, 124, 74) },
		Cover = { Cover = 0.95, Density = 0.9, Color = Color3.fromRGB(226, 176, 116), Sky = "rbxassetid://2938205444" } },
	Blizzard  = { Fog = Color3.fromRGB(225, 235, 245), Particle = Color3.fromRGB(255, 255, 255), Rate = 420, Speed = 46, Size = 0.9,
		Atm = { Density = 0.58, Offset = 0.45, Haze = 2.4, Glare = 0, Color = Color3.fromRGB(222, 232, 248), Decay = Color3.fromRGB(176, 196, 232) },
		Cover = { Cover = 0.88, Density = 0.75, Color = Color3.fromRGB(228, 236, 248) } },
	PoisonFog = { Fog = Color3.fromRGB(120, 160, 80), Particle = Color3.fromRGB(196, 240, 112), Rate = 70, Speed = 8, Size = 0.45, Life = { 3, 4.5 }, Glow = 0.6,
		Atm = { Density = 0.54, Offset = 0.5, Haze = 2.6, Glare = 0, Color = Color3.fromRGB(156, 176, 88), Decay = Color3.fromRGB(80, 104, 52) },
		Cover = { Cover = 0.82, Density = 0.7, Color = Color3.fromRGB(156, 178, 112) } },
	-- Eruption (volcano-arena pass): a short grey-brown ash haze and glowing embers drifting down (a red haze turned the
	-- whole scene one orange); the world's
	-- smoky sky stays (no cloud deck: it would hide the far volcanoes that are erupting)
	Eruption = { Fog = Color3.fromRGB(150, 70, 46), Particle = Color3.fromRGB(255, 140, 60), Rate = 60, Speed = 12, Size = 0.32, Life = { 2, 3.2 }, Glow = 0.85,
		Atm = { Density = 0.4, Offset = 0.1, Haze = 1.4, Glare = 0.1, Color = Color3.fromRGB(124, 92, 86), Decay = Color3.fromRGB(66, 46, 52) } },
}

function WeatherController:Start()
	local player = Players.LocalPlayer
	local RunState = RS:WaitForChild("RunState")
	local baseFogEnd, baseFogColor = Lighting.FogEnd, Lighting.FogColor

	-- particles follow the camera
	local holder = Instance.new("Part")
	holder.Name = "WeatherFx"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(80, 1, 80)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Lifetime = NumberRange.new(1.5, 2.5)
	emitter.Size = NumberSequence.new(0.6)
	emitter.Transparency = NumberSequence.new(0.3)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Parent = holder
	holder.Parent = workspace.CurrentCamera

	local baseAtm, stormAtm -- the world's Atmosphere values, and the storm's, while a storm is showing
	local hiddenSky, deck, gen = nil, nil, 0 -- the skybox taken away during a storm, the storm's cloud deck
	local stormSkies = {} -- [texture] = a Sky with that texture on every face, built and preloaded up front
	local shownStormSky -- the storm sky in Lighting right now
	for _, l in pairs(LOOK) do
		local tex = l.Cover and l.Cover.Sky
		if tex and not stormSkies[tex] then
			local s = Instance.new("Sky")
			s.Name = "StormSky"
			for _, f in ipairs({ "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }) do s[f] = tex end
			s.CelestialBodiesShown = false
			s.StarCount = 0
			stormSkies[tex] = s
		end
	end
	-- fetch each storm sky up front, so it shows at once (the first storm of a session still shows a pale blue
	-- haze on the far rim for a few seconds while Roblox lights the scene from the new sky; later ones are clean)
	task.spawn(function()
		for _, s in pairs(stormSkies) do
			pcall(function() game:GetService("ContentProvider"):PreloadAsync({ s }) end)
		end
	end)
	local function coverSky(look, myGen)
		local terrain = workspace.Terrain
		if not deck then
			deck = terrain:FindFirstChildOfClass("Clouds")
			if deck then
				deck = nil -- the world has its own clouds: leave them alone
				return
			end
			deck = Instance.new("Clouds")
			deck.Cover = 0
			deck.Density = look.Cover.Density
			deck.Color = look.Cover.Color
			deck.Parent = terrain
		end
		TweenService:Create(deck, TweenInfo.new(2), { Cover = look.Cover.Cover }):Play()
		-- the sky goes once the dust is thick enough to hide the swap
		task.delay(1.6, function()
			if gen ~= myGen or not look.Cover.Sky then return end -- a look without a storm sky keeps the world's
			local sky = Lighting:FindFirstChildOfClass("Sky")
			if sky and sky ~= shownStormSky then
				hiddenSky = sky
				sky.Parent = nil
			end
			local storm = look.Cover.Sky and stormSkies[look.Cover.Sky]
			if storm then
				shownStormSky = storm
				storm.Parent = Lighting
			end
		end)
	end
	local function uncoverSky()
		local d = deck
		deck = nil
		if shownStormSky then
			shownStormSky.Parent = nil
			shownStormSky = nil
		end
		if hiddenSky then
			if not Lighting:FindFirstChildOfClass("Sky") then hiddenSky.Parent = Lighting end
			hiddenSky = nil
		end
		if d then
			TweenService:Create(d, TweenInfo.new(2), { Cover = 0 }):Play()
			task.delay(2.1, function() d:Destroy() end)
		end
	end
	local function apply()
		gen += 1
		local w = RunState:GetAttribute("Weather")
		local look = w and LOOK[w]
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if look then
			baseFogEnd = Lighting.FogEnd > 5000 and Lighting.FogEnd or baseFogEnd
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = RunState:GetAttribute("WeatherFog") or 150, FogColor = look.Fog }):Play()
			if atm and look.Atm then
				if not baseAtm then
					baseAtm = {}
					for k in pairs(look.Atm) do baseAtm[k] = atm[k] end
				end
				stormAtm = look.Atm
				TweenService:Create(atm, TweenInfo.new(3), look.Atm):Play()
			end
			if look.Cover then coverSky(look, gen) end
			emitter.Color = ColorSequence.new(look.Particle)
			emitter.Rate = look.Rate
			emitter.Size = NumberSequence.new(look.Size or 0.6)
			emitter.Lifetime = NumberRange.new(table.unpack(look.Life or { 1.5, 2.5 }))
			emitter.LightEmission = look.Glow or 0
			emitter.Speed = NumberRange.new(look.Speed * 0.7, look.Speed)
			emitter.Enabled = true
		else
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = baseFogEnd, FogColor = baseFogColor }):Play()
			-- restore only while the storm look is still showing (the server may already have applied another
			-- world or the lobby); tween mid-run, snap when the run is ending so nothing overwrites the next look
			if atm and baseAtm and stormAtm and math.abs(atm.Density - stormAtm.Density) < 0.03 then
				local state = RunState:GetAttribute("State")
				if state == "Wave" or state == "Intermission" then
					TweenService:Create(atm, TweenInfo.new(3), baseAtm):Play()
				else
					for k, v in pairs(baseAtm) do atm[k] = v end
				end
			end
			baseAtm, stormAtm = nil, nil
			uncoverSky()
			emitter.Enabled = false
		end
	end
	RunState:GetAttributeChangedSignal("Weather"):Connect(apply)
	-- Sky Realm wind gusts push the local character
	RS:WaitForChild("Remotes"):WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "Weather" or type(payload) ~= "table" or payload.Name ~= "Wind" then return end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or typeof(payload.Dir) ~= "Vector3" then return end
		local att = Instance.new("Attachment")
		att.Parent = root
		local force = Instance.new("VectorForce")
		force.Attachment0 = att
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = payload.Dir * (payload.Force or 60) * root.AssemblyMass * 10
		force.Parent = root
		task.delay(payload.Duration or 3, function() force:Destroy() att:Destroy() end)
	end)
	apply()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		holder.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 25, 0))
	end)

	-- hazard pill (user 2026-12-19, "idk what the hazard status pills are, whatever u recc"): in the HUD's top-left
	-- stack under the wave card (never top centre: that is the roll slot, D15), shaped like the twist tag. While a world
	-- hazard hurts you it says only what it is: HEAT, FROST n% (the pill fills as the frost builds), POISON; what to
	-- do about it goes in the tutorial (D34). The HUD may be built after this controller starts, so the pill waits in
	-- its own gui until HUD.TopStack exists. Tunables: Data.UI.Hud.Hazard.
	local HZ = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("UI")).Hud.Hazard
	local BLACK = Color3.new(0, 0, 0)
	local pg = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "WeatherUI"
	gui.ResetOnSpawn = false
	gui.Parent = pg
	local holder = UIKit.new("Frame", {
		Name = "HazardPill", LayoutOrder = 5, Size = UDim2.fromOffset(0, HZ.Height), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, Visible = false,
	}, gui)
	task.spawn(function()
		local stack = pg:WaitForChild("HUD"):WaitForChild("TopStack")
		holder.Parent = stack
	end)
	local pill = UIKit.new("Frame", {
		Name = "Pill", Size = UDim2.fromOffset(0, HZ.Height), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0,
	}, holder)
	-- Frost: a fill in the light ice colour over the dark pill, cut at the frost share (a sharp step in its gradient).
	-- Scale-sized, so it never widens the pill; the row with the icon and the word draws over it.
	local fill = UIKit.new("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false, ZIndex = 1,
	}, pill)
	UIKit.corner(fill, HZ.Radius)
	local fillGrad = UIKit.new("UIGradient", { Name = "Cut" }, fill)
	local row = UIKit.new("Frame", {
		Name = "Row", Size = UDim2.fromOffset(0, HZ.Height), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, ZIndex = 2,
	}, pill)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, HZ.DiscPad), PaddingRight = UDim.new(0, HZ.Pad) }, row)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, HZ.Gap), SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	-- the icon sits on a dark disc, so it stands out on every pill colour (the sun was yellow on orange, the snowflake
	-- light blue on the ice fill)
	local disc = UIKit.new("Frame", {
		Name = "IconDisc", LayoutOrder = 1, Size = UDim2.fromOffset(HZ.Disc, HZ.Disc), BorderSizePixel = 0,
		BackgroundColor3 = BLACK, BackgroundTransparency = HZ.DiscAlpha, ZIndex = 2,
	}, row)
	UIKit.corner(disc, HZ.Disc)
	local icon = UIKit.icon(disc, "Heat", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(HZ.Icon, HZ.Icon), ZIndex = 3,
	})
	local text = UIKit.label(row, {
		Name = "Label", LayoutOrder = 2, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false, TextSize = HZ.TextSize, Max = HZ.TextSize, Text = "", ZIndex = 2,
	})
	local st = text:FindFirstChild("TextStroke")
	if st then st.Color = BLACK; st.Thickness = 1.5 end
	local pop = UIKit.new("UIScale", { Name = "Pop" }, holder)
	local shown, pulse = nil, nil
	local function look(kind, frost)
		local L = HZ.Looks[kind]
		if kind == "Frost" then
			UIKit.bevelFill(pill, L.Empty, { Lip = HZ.Lip, Thickness = HZ.Stroke, Outline = BLACK, Radius = HZ.Radius })
			local f = math.clamp(frost, 0, 1)
			fill.BackgroundColor3 = Color3.new(1, 1, 1)
			fillGrad.Rotation = 0
			fillGrad.Color = ColorSequence.new(L.Color:Lerp(Color3.new(1, 1, 1), L.Sweep or 0.25), L.Color)
			if f >= 0.995 then
				fillGrad.Transparency = NumberSequence.new(0)
			else
				local a = math.max(0.002, f)
				fillGrad.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(a - 0.001, 0),
					NumberSequenceKeypoint.new(a, 1), NumberSequenceKeypoint.new(1, 1),
				})
			end
			fill.Visible = true
			text.Text = (L.Text):format(math.floor(f * 100 + 0.5))
		else
			UIKit.bevelFill(pill, L.Color, { Lip = HZ.Lip, Thickness = HZ.Stroke, Outline = BLACK, Radius = HZ.Radius })
			fill.Visible = false
			text.Text = L.Text
		end
		icon.Image = UIKit.iconImage(kind)
	end
	local function refresh()
		local frost = player:GetAttribute("Frost") or 0
		local kind
		if player:GetAttribute("HeatExposed") then
			kind = "Heat"
		elseif frost > (HZ.FrostFrom or 0.05) then
			kind = "Frost"
		elseif player:GetAttribute("Poisoned") then
			kind = "Poison"
		end
		if kind then
			look(kind, frost)
		end
		if kind == shown then
			return
		end
		local was = shown
		shown = kind
		if pulse then pulse:Cancel(); pulse = nil end
		if kind then
			holder.Visible = true
			if not was then
				pop.Scale = 0.35
				holder.Rotation = -HZ.Swing
				TweenService:Create(pop, TweenInfo.new(HZ.In, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(holder, TweenInfo.new(HZ.In * 2, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
			else
				pop.Scale = 1
			end
			if kind ~= "Frost" and HZ.Pulse then
				-- Heat and Poison breathe while they hurt (frost shows its build-up in the fill)
				task.delay(was and 0 or HZ.In, function()
					if shown == kind and not pulse then
						pulse = TweenService:Create(pop, TweenInfo.new(HZ.Pulse.Seconds / 2, Enum.EasingStyle.Sine,
							Enum.EasingDirection.InOut, -1, true), { Scale = HZ.Pulse.Scale })
						pulse:Play()
					end
				end)
			end
		else
			TweenService:Create(pop, TweenInfo.new(HZ.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.4 }):Play()
			task.delay(HZ.Out, function()
				if shown == nil then
					holder.Visible = false
				end
			end)
		end
	end
	for _, a in ipairs({ "HeatExposed", "Frost", "Poisoned" }) do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
end

return WeatherController
