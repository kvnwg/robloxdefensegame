local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)

local RevealController = {}

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(90, 255, 120)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 220, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 80)),
})

function RevealController:Start()
	local player = Players.LocalPlayer
	local rollResult = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RollResult")
	local gui = UIKit.gui("RevealUI")
	local cfg = GameConfig.Reveal or {}
	local glowAt = cfg.GlowAt or 1e3
	local cutsceneAt = cfg.CutsceneAt or 1e6

	-- Reveal sounds (ids in Shared.Data.Audio): pop / glow chime / cutscene stinger.
	local function sfx(name, speed)
		AudioController.Play(name, speed and { Speed = speed } or nil)
	end

	-- Feed of skipped pulls (right side).
	local feed = UIKit.new("Frame", {
		Name = "Feed", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0.42, 0),
		Size = UDim2.new(0, 250, 0.3, 0), BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, feed)
	local feedCount = 0

	local function feedToast(text, color)
		feedCount += 1
		local order = feedCount
		local t = UIKit.new("Frame", {
			Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = UIKit.Panel, LayoutOrder = order,
		}, feed)
		UIKit.corner(t, 10)
		local st = UIKit.stroke(t, 2, color)
		local l = UIKit.label(t, {
			Text = text, TextColor3 = color, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.new(0, 5, 0, 3), Max = 16,
		})
		for _, c in ipairs(feed:GetChildren()) do
			if c:IsA("Frame") and c.LayoutOrder < order - 4 then
				c:Destroy()
			end
		end
		task.delay(2.2, function()
			if not t.Parent then return end
			local info = TweenInfo.new(0.4)
			TweenService:Create(t, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(st, info, { Transparency = 1 }):Play()
			TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			t:Destroy()
		end)
	end

	-- Animated-per-frame callbacks for the active reveal.
	local anims = {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, fn in ipairs(anims) do
			fn(t)
		end
	end)

	local active = nil

	local function clear()
		if active then
			active.scene:Destroy()
			table.clear(anims)
			pcall(function()
				RunService:UnbindFromRenderStep("RevealShake")
			end)
			active = nil
		end
		gui:SetAttribute("RevealUntil", 0)
	end

	local function baseScale()
		local v = workspace.CurrentCamera.ViewportSize
		return math.clamp(math.min(v.X / 900, v.Y / 560), 0.55, 1.3)
	end

	local function shake(dur, mag)
		local cam = workspace.CurrentCamera
		local t0 = os.clock()
		RunService:BindToRenderStep("RevealShake", Enum.RenderPriority.Camera.Value + 1, function()
			local a = 1 - (os.clock() - t0) / dur
			if a <= 0 then
				RunService:UnbindFromRenderStep("RevealShake")
				return
			end
			cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * mag * a, (math.random() - 0.5) * mag * a, 0)
		end)
	end

	local function ring(scene, center, color, rainbow, size)
		local disc = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, size - 30, 0, size - 30),
			BackgroundColor3 = color, BackgroundTransparency = 0.78, BorderSizePixel = 0,
		}, scene)
		UIKit.corner(disc, size)
		local r = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, size, 0, size),
			BackgroundTransparency = 1,
		}, scene)
		UIKit.corner(r, size)
		local st = UIKit.new("UIStroke", { Thickness = 9, Color = Color3.new(1, 1, 1) }, r)
		local grad = UIKit.new("UIGradient", {}, st)
		if rainbow then
			grad.Color = RAINBOW
		else
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(0.5, color:Lerp(Color3.new(1, 1, 1), 0.7)),
				ColorSequenceKeypoint.new(1, color),
			})
		end
		table.insert(anims, function(t)
			grad.Rotation = (t * 160) % 360
		end)
		return disc, r
	end

	local function makeCard(scene, result, center)
		local item = result.ItemId
		local tierColor = UIKit.tierColor(result.Rarity)
		local rainbow = UIKit.isRainbow(result.Rarity)
		local card = UIKit.new("Frame", {
			Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 320, 0, 200),
			BackgroundColor3 = UIKit.Panel,
		}, scene)
		UIKit.corner(card, 16)
		local st = UIKit.stroke(card, 5, tierColor)
		local ui = UIKit.new("UIScale", { Scale = 0 }, card)

		UIKit.label(card, {
			Text = string.upper(tostring(result.Rarity or "")), TextColor3 = tierColor,
			Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 24), Max = 20,
		})
		local nameLabel = UIKit.label(card, {
			Text = tostring(result.Name or "?"), TextColor3 = tierColor,
			Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 0, 52), Max = 42,
		})
		UIKit.label(card, {
			Text = tostring(result.Category or ""), Position = UDim2.new(0, 10, 0, 86), Size = UDim2.new(1, -20, 0, 22), Max = 18,
			TextColor3 = Color3.fromRGB(215, 205, 240),
		})

		local mutText, mutColor, mutData = UIKit.mutationInfo(result.Mutation)
		local traitText = UIKit.traitName(result.Trait)
		local mutLabel
		if mutText then
			mutLabel = UIKit.label(card, {
				Text = mutText, TextColor3 = mutColor, Position = UDim2.new(0, 10, 0, 112), Size = UDim2.new(0.5, -14, 0, 30), Max = 22,
			})
		end
		if traitText then
			UIKit.label(card, {
				Text = traitText, TextColor3 = UIKit.Yellow,
				Position = mutText and UDim2.new(0.5, 4, 0, 112) or UDim2.new(0, 10, 0, 112),
				Size = mutText and UDim2.new(0.5, -14, 0, 30) or UDim2.new(1, -20, 0, 30), Max = 22,
			})
		end
		UIKit.label(card, {
			Text = NumberFormat.Odds(result.EffectiveOdds or result.Chance or 1), TextColor3 = UIKit.Yellow,
			Position = UDim2.new(0, 10, 0, 150), Size = UDim2.new(1, -20, 0, 40), Max = 32,
		})

		if rainbow then
			table.insert(anims, function(t)
				local c = UIKit.hue(t)
				nameLabel.TextColor3 = c
				st.Color = c
			end)
		end
		if mutLabel and mutData and mutData.Name == "Rainbow" then
			table.insert(anims, function(t)
				mutLabel.TextColor3 = UIKit.hue(t, 0.9)
			end)
		end
		return card, ui
	end

	local function makeSimpleCard(scene, center, color, title, sub, rainbow)
		local card = UIKit.new("Frame", {
			Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 300, 0, 130),
			BackgroundColor3 = UIKit.Panel,
		}, scene)
		UIKit.corner(card, 16)
		local st = UIKit.stroke(card, 5, color)
		local ui = UIKit.new("UIScale", { Scale = 0 }, card)
		local t1 = UIKit.label(card, {
			Text = title, TextColor3 = color, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 70), Max = 60,
		})
		UIKit.label(card, {
			Text = sub, TextColor3 = UIKit.White, Position = UDim2.new(0, 10, 0, 84), Size = UDim2.new(1, -20, 0, 36), Max = 28,
		})
		if rainbow then
			table.insert(anims, function(t)
				local c = UIKit.hue(t, 0.8)
				t1.TextColor3 = c
				st.Color = c
			end)
		end
		return card, ui
	end

	local function rays(scene, center, color)
		local holder = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 900, 0, 900), BackgroundTransparency = 1,
		}, scene)
		local sc = UIKit.new("UIScale", { Scale = 0.2 }, holder)
		for i = 0, 6 do
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 14, 0, 900),
				Rotation = i * 180 / 7, BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			}, holder)
		end
		TweenService:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.6 * baseScale() }):Play()
		TweenService:Create(holder, TweenInfo.new(2.5, Enum.EasingStyle.Linear), { Rotation = 80 }):Play()
	end

	local function popIn(ui, target, hold, token)
		TweenService:Create(ui, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
		task.delay(math.max(0.25, hold - 0.2), function()
			if active and active.token == token then
				TweenService:Create(ui, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
			end
		end)
	end

	local tokenCounter = 0

	local function begin(duration)
		clear()
		tokenCounter += 1
		local scene = UIKit.new("Frame", { Name = "Scene", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, gui)
		active = { scene = scene, token = tokenCounter }
		gui:SetAttribute("RevealUntil", os.clock() + duration)
		local my = tokenCounter
		task.delay(duration, function()
			if active and active.token == my then
				clear()
			end
		end)
		return scene, my
	end

	local function revealSeconds()
		return math.clamp(tonumber(player:GetAttribute("RevealSeconds")) or cfg.BaseSeconds or 1.2, 0.5, 2.5)
	end

	local function showItem(result)
		local odds = result.EffectiveOdds or result.Chance or 1
		local skipBelow = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local tierColor = UIKit.tierColor(result.Rarity)
		local mode = odds >= cutsceneAt and "cutscene" or (odds >= glowAt and "glow" or "pop")

		if odds < skipBelow or (result.Auto and mode == "pop") then
			local text = tostring(result.Name) .. "  (" .. NumberFormat.Odds(odds) .. ")"
			feedToast(text, tierColor)
			return
		end

		local rainbow = UIKit.isRainbow(result.Rarity)
		local s = baseScale()
		if mode == "pop" then
			local dur = revealSeconds()
			local scene, token = begin(dur)
			local _, ui = makeCard(scene, result, UDim2.new(0.5, 0, 0.4, 0))
			popIn(ui, s, dur, token)
			sfx("RevealPop")
		elseif mode == "glow" then
			local dur = math.clamp(revealSeconds() + 0.6, 1.4, 2.5)
			local scene, token = begin(dur)
			local center = UDim2.new(0.5, 0, 0.4, 0)
			local disc, r = ring(scene, center, tierColor, rainbow, 420)
			local _, ui = makeCard(scene, result, center)
			local rs = UIKit.new("UIScale", { Scale = 0 }, r)
			local ds = UIKit.new("UIScale", { Scale = 0 }, disc)
			for _, u in ipairs({ rs, ds }) do
				popIn(u, s * 1.1, dur, token)
			end
			popIn(ui, s * 1.2, dur, token)
			sfx("RareChime")
		else
			local dur = 2.5
			local scene, token = begin(dur)
			local center = UDim2.new(0.5, 0, 0.5, 0)
			local overlay = UIKit.new("TextButton", {
				Name = "Overlay", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
			}, scene)
			TweenService:Create(overlay, TweenInfo.new(0.25), { BackgroundTransparency = 0.3 }):Play()
			rays(scene, center, tierColor)
			local disc, r = ring(scene, center, tierColor, rainbow, 460)
			local _, ui = makeCard(scene, result, center)
			local title = UIKit.label(scene, {
				Text = odds >= (cfg.GlobalAnnounceAt or 1e9) and "GODLY PULL!" or "INCREDIBLE PULL!",
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.9, 0, 0, 70), Max = 64,
				TextColor3 = UIKit.Yellow, TextTransparency = 1, TextStrokeTransparency = 1,
			})
			local ts = UIKit.new("UIScale", {}, title)
			title.Position = UDim2.new(0.5, 0, 0.5, -170 * s)
			ts.Scale = s
			TweenService:Create(title, TweenInfo.new(0.3), { TextTransparency = 0, TextStrokeTransparency = 0.2 }):Play()
			if rainbow then
				table.insert(anims, function(t)
					title.TextColor3 = UIKit.hue(t, 0.9)
				end)
			end
			local rs = UIKit.new("UIScale", { Scale = 0 }, r)
			local ds = UIKit.new("UIScale", { Scale = 0 }, disc)
			for _, u in ipairs({ rs, ds }) do
				popIn(u, s * 1.5, dur, token)
			end
			popIn(ui, s * 1.6, dur, token)
			sfx("EpicStinger")
			shake(0.6, 1.2)
			overlay.Activated:Connect(function()
				if active and active.token == token then
					clear()
				end
			end)
		end
	end

	local function showMultiplier(result)
		local dur = math.clamp(revealSeconds(), 0.8, 1.6)
		local scene, token = begin(dur)
		local _, ui = makeSimpleCard(
			scene, UDim2.new(0.5, 0, 0.4, 0), UIKit.Yellow,
			"x" .. NumberFormat.Short(result.Multiplier or 1) .. " LUCK!",
			"Chain x" .. NumberFormat.Short(result.ChainAfter or result.Multiplier or 1), false
		)
		popIn(ui, baseScale() * 1.1, dur, token)
		sfx("RevealPop", 1.3)
	end

	local function showAuto(result)
		local dur = math.clamp(revealSeconds(), 0.9, 1.8)
		local scene, token = begin(dur)
		local _, ui = makeSimpleCard(
			scene, UDim2.new(0.5, 0, 0.4, 0), UIKit.White,
			"AUTO ROLL!", NumberFormat.Commas(result.Seconds or 0) .. "s", true
		)
		popIn(ui, baseScale() * 1.1, dur, token)
		sfx("PowerUp")
	end

	rollResult.OnClientEvent:Connect(function(result)
		if type(result) ~= "table" then
			return
		end
		local ok, err = pcall(function()
			if result.Kind == "Multiplier" then
				showMultiplier(result)
			elseif result.Kind == "AutoRoll" then
				showAuto(result)
			else
				showItem(result)
			end
		end)
		if not ok then
			warn("[RevealController] " .. tostring(err))
			clear()
		end
	end)
end

return RevealController
