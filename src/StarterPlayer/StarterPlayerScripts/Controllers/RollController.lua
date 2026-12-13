local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)
local CoinFly = require(script.Parent.CoinFlyController)

local RollController = {}

function RollController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequest = remotes:WaitForChild("RollRequest")
	local gui = UIKit.gui("RollUI")

	local function num(name, default)
		return tonumber(player:GetAttribute(name)) or default or 0
	end

	-- Bar: bottom-center, between the corner zones.
	local bar = UIKit.new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.46, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(260, 0), MaxSize = Vector2.new(440, 9999) }, bar)
	UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, bar)

	-- Row 1: coins + luck chips
	local stats = UIKit.new("Frame", { Name = "Stats", Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1, BackgroundTransparency = 1 }, bar)
	local coinChip, coinsLabel = UIKit.chip(stats, "Coin", {
		Name = "Coins", Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = UIKit.Panel, BackgroundTransparency = 0,
	}, UIKit.Yellow)
	local luckChip, luckLabel = UIKit.chip(stats, "Luck", {
		Name = "Luck", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -3, 1, 0),
		BackgroundColor3 = UIKit.Panel, BackgroundTransparency = 0,
	}, UIKit.Green)
	UIKit.tooltip(coinChip, "Coins: earned from kills and waves this run. Spend them on rolls. Reset every run.")
	CoinFly.SetTarget(coinChip)
	local function fmtLuck(v)
		return "x" .. NumberFormat.Short(v)
	end
	-- Coins counter: eases to the new value; after a kill it waits for the flying coins to land.
	-- Deferred so PolishFxController's kill hook (same Coins change) has started the fly first.
	local function updateCoins()
		local claim = CoinFly.TakeClaim()
		if claim then
			UIKit.numberTo(coinsLabel, num("Coins"), NumberFormat.Short, { Delay = claim.Delay, Seconds = claim.Seconds })
		else
			UIKit.numberTo(coinsLabel, num("Coins"), NumberFormat.Short, { Punch = coinChip })
		end
	end
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		task.defer(updateCoins)
	end)
	updateCoins()
	UIKit.tooltip(luckChip, function()
		local chain = num("LuckChain", 1)
		return "Total Luck: dice x upgrades x rebirths x Index x potions."
			.. (chain > 1 and (" Chain x" .. NumberFormat.Short(chain) .. " applies to your next roll.") or "")
	end)

	-- Row 2: chain badge
	local badge = UIKit.new("Frame", {
		Name = "ChainBadge", Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 2,
		BackgroundColor3 = Color3.fromRGB(120, 64, 12), Visible = false,
	}, bar)
	UIKit.corner(badge, 10)
	local badgeStroke = UIKit.stroke(badge, 3, UIKit.Yellow)
	UIKit.gradient(badge, Color3.fromRGB(170, 140, 120))
	local chainIcon = UIKit.icon(badge, "Chain", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(28, 28),
	})
	local badgeText = UIKit.label(badge, {
		Size = UDim2.new(1, -44, 1, -4), Position = UDim2.new(0, 36, 0, 2),
		TextColor3 = UIKit.Yellow, Max = 20,
	})
	UIKit.tooltip(badge, "Luck chain: multipliers stack and apply to your next roll. Landing an item resets it.")

	-- Row 3: auto roll indicator
	local auto = UIKit.new("Frame", {
		Name = "AutoBar", Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3,
		BackgroundColor3 = Color3.fromRGB(34, 120, 88), Visible = false,
	}, bar)
	UIKit.corner(auto, 10)
	UIKit.stroke(auto, 3)
	UIKit.gradient(auto, Color3.fromRGB(170, 175, 185))
	UIKit.icon(auto, "Auto", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(26, 26),
	})
	local autoText = UIKit.label(auto, {
		Size = UDim2.new(1, -44, 1, -4), Position = UDim2.new(0, 34, 0, 2), Max = 18,
	})

	-- Row 4: roll / bag / build / odds
	local main = UIKit.new("Frame", {
		Name = "Main", Size = UDim2.new(1, 0, 0, 68), LayoutOrder = 4, BackgroundTransparency = 1,
	}, bar)
	local rollBtn = UIKit.button(main, {
		Name = "RollButton", Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		Tooltip = "Roll for a random turret, structure or weapon (or a Luck multiplier)",
	})
	UIKit.icon(rollBtn, "Roll", {
		Name = "RollIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.new(0.72, 0, 0.72, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	UIKit.label(rollBtn, {
		Name = "Title", Text = "ROLL", Position = UDim2.new(0.3, 0, 0, 3), Size = UDim2.new(0.7, -6, 0.58, 0), Max = 34,
	})
	local costLabel = UIKit.label(rollBtn, {
		Name = "Cost", Position = UDim2.new(0.3, 0, 0.6, 0), Size = UDim2.new(0.7, -6, 0.34, 0), Max = 20,
	})

	local bagBtn, bagCount = UIKit.tile(main, {
		Name = "BagButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.42, 0, 0, 0),
		BackgroundColor3 = UIKit.Blue, Icon = "Bag", Label = "0/0",
		Tooltip = "Bag: your rolled items. Sell, place or equip them.",
	})

	local oddsBtn = UIKit.tile(main, {
		Name = "OddsButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.82, 0, 0, 0),
		BackgroundColor3 = UIKit.Purple, Icon = "Odds", Label = "ODDS",
		Tooltip = "Odds: every item's chance at your current Luck",
	})

	-- BUILD: opens the build tray (BuildController; hotkey B)
	local buildBtn = UIKit.tile(main, {
		Name = "BuildButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.62, 0, 0, 0),
		BackgroundColor3 = UIKit.Orange, Icon = "Build", Label = "BUILD",
		Tooltip = "Build: place turrets and structures from your bag (B)",
	})
	buildBtn.Activated:Connect(function()
		require(script.Parent.BuildController).ToggleTray()
	end)

	-- Build-up glow behind the roll row. RevealController drives it through RollUI attributes:
	--   BuildupColor (Color3), BuildupRainbow (bool), BuildupStart / BuildupUntil (os.clock), BuildupBeat (os.clock)
	-- While it glows the roll bar is drawn above RevealUI's dim overlay (DisplayOrder raised).
	local baseDisplayOrder = gui.DisplayOrder
	local glow = UIKit.new("Frame", {
		Name = "BuildupGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 28, 1, 28), BackgroundColor3 = UIKit.White, BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 0, Visible = false,
	}, main)
	UIKit.corner(glow, 20)
	local glowStroke = UIKit.new("UIStroke", { Thickness = 6, Transparency = 1, Color = UIKit.White }, glow)
	UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.55),
		}),
	}, glow)
	local glowScale = UIKit.new("UIScale", {}, glow)
	local glowRays = UIKit.new("Frame", {
		Name = "BuildupRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.2, 0, 0.5, 0),
		Size = UDim2.fromOffset(280, 280), BackgroundTransparency = 1, ZIndex = 0, Visible = false,
	}, main)
	local rayFrames = {}
	for i = 0, 5 do
		local r = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, i % 2 == 0 and 14 or 8, 1, 0),
			Rotation = i * 30, BackgroundColor3 = UIKit.White, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
		}, glowRays)
		UIKit.new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.3),
				NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1),
			}),
		}, r)
		table.insert(rayFrames, r)
	end

	local function updateGlow(now)
		local untilT = tonumber(gui:GetAttribute("BuildupUntil")) or 0
		local start = tonumber(gui:GetAttribute("BuildupStart")) or 0
		local fade = RP.Buildup.RollBarFadeOut or 0.5
		if untilT <= 0 or now >= untilT + fade then
			if glow.Visible then
				glow.Visible = false
				glowRays.Visible = false
			end
			if gui.DisplayOrder ~= baseDisplayOrder then
				gui.DisplayOrder = baseDisplayOrder
			end
			return
		end
		local color = gui:GetAttribute("BuildupColor")
		if typeof(color) ~= "Color3" then
			color = UIKit.White
		end
		if gui:GetAttribute("BuildupRainbow") then
			color = UIKit.hue(now, 0.9)
		end
		local a
		if now < untilT then
			a = 0.35 + 0.65 * math.clamp((now - start) / math.max(untilT - start, 0.05), 0, 1)
		else
			a = math.clamp(1 - (now - untilT) / fade, 0, 1)
		end
		local beat = tonumber(gui:GetAttribute("BuildupBeat")) or 0
		local punch = math.max(0, 1 - (now - beat) / 0.25)
		glow.Visible = true
		glowRays.Visible = true
		glow.BackgroundColor3 = color
		glow.BackgroundTransparency = 1 - 0.55 * a
		glowStroke.Color = color
		glowStroke.Transparency = 1 - a
		glowStroke.Thickness = 4 + 6 * a + 6 * punch
		glowScale.Scale = 1 + 0.04 * math.sin(now * 10) * a + 0.08 * punch
		glowRays.Rotation = (now * (40 + 90 * a)) % 360
		for _, r in ipairs(rayFrames) do
			r.BackgroundColor3 = color
			r.BackgroundTransparency = 1 - 0.6 * a
		end
		gui.DisplayOrder = 21
	end

	-- Big chain multiplier above the roll bar: grows and pulses with each chain step, shatters when an item lands.
	local CC = RP.Chain
	local chainHolder = UIKit.new("Frame", {
		Name = "ChainDisplay", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -8),
		Size = UDim2.fromOffset(220, 64), BackgroundTransparency = 1, Visible = false,
	}, stats)
	local chainScale = UIKit.new("UIScale", {}, chainHolder)
	local chainGlow = UIKit.new("Frame", {
		Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 1.5, 0),
		BackgroundColor3 = UIKit.Yellow, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
	}, chainHolder)
	UIKit.corner(chainGlow, 200)
	UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1),
		}),
	}, chainGlow)
	local chainLabel = UIKit.label(chainHolder, {
		Name = "Value", Text = "x1", Size = UDim2.fromScale(1, 1), TextColor3 = UIKit.Yellow, Max = CC.TextSize or 40, ZIndex = 2,
	})
	local chainLabelStroke = UIKit.new("UIStroke", { Thickness = 3, Color = UIKit.Stroke }, chainLabel)
	UIKit.tooltip(chainHolder, "Luck chain: multipliers stack and apply to your next roll. Landing an item resets it.")

	local lastChain = num("LuckChain", 1)
	local chainSteps = 0
	local chainPunchAt = 0
	local shards = {}

	local function chainColor(c)
		local pick = CC.Colors[1]
		for _, e in ipairs(CC.Colors) do
			if c >= e.At then
				pick = e
			end
		end
		return pick
	end

	local function shatter()
		chainLabel.TextTransparency = 1
		chainLabelStroke.Transparency = 1
		chainGlow.BackgroundTransparency = 1
		local color = chainLabel.TextColor3
		local now = os.clock()
		for i = 1, CC.Shards or 14 do
			local size = math.random(6, 16)
			local f = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size * 0.6),
				Rotation = math.random(0, 360), BackgroundColor3 = i % 3 == 0 and UIKit.White or color, BorderSizePixel = 0, ZIndex = 3,
			}, chainHolder)
			local ang = math.random() * math.pi * 2
			local sp = (CC.ShardSpeed or 240) * (0.5 + math.random() * 0.7)
			table.insert(shards, {
				f = f, t0 = now, vx = math.cos(ang) * sp, vy = math.sin(ang) * sp - 90, spin = math.random(-540, 540), rot = f.Rotation,
			})
		end
		chainScale.Scale = math.max(chainScale.Scale, 1)
	end

	local function updateShards(now)
		local life = CC.ShardTime or 0.7
		for i = #shards, 1, -1 do
			local s = shards[i]
			local t = now - s.t0
			if t >= life or not s.f.Parent then
				s.f:Destroy()
				table.remove(shards, i)
			else
				local g = CC.ShardGravity or 500
				s.f.Position = UDim2.new(0.5, s.vx * t, 0.5, s.vy * t + 0.5 * g * t * t)
				s.f.Rotation = s.rot + s.spin * t
				s.f.BackgroundTransparency = t / life
			end
		end
		if #shards == 0 and lastChain <= 1 and chainHolder.Visible then
			chainHolder.Visible = false
		end
	end

	local function onChain()
		local c = num("LuckChain", 1)
		if c > lastChain and c > 1 then
			chainSteps += 1
			chainPunchAt = os.clock()
			chainHolder.Visible = true
			chainLabel.TextTransparency = 0
			chainLabelStroke.Transparency = 0
			AudioController.Play("ChainStep", { Speed = math.min(1 + (CC.StepSoundSpeed or 0.08) * (chainSteps - 1), 1.8) })
			AudioController.SetMusicPitch(math.min(1 + (CC.PitchPerStep or 0.035) * chainSteps, CC.MaxPitch or 1.25), CC.PitchUpSeconds or 0.4)
		elseif c <= 1 and lastChain > 1 then
			chainSteps = 0
			-- shatter when the item lands: after RevealController's build-up if one is running
			task.delay(0.05, function()
				local wait = (tonumber(gui:GetAttribute("BuildupUntil")) or 0) - os.clock()
				task.delay(math.clamp(wait, 0, 3), function()
					if lastChain <= 1 and chainLabel.TextTransparency < 1 then
						shatter()
						AudioController.Play("ChainShatter")
						AudioController.SetMusicPitch(1, CC.PitchBackSeconds or 1.2)
					end
				end)
			end)
		end
		lastChain = c
		if c > 1 then
			chainLabel.Text = "x" .. NumberFormat.Short(c)
		end
	end
	player:GetAttributeChangedSignal("LuckChain"):Connect(onChain)
	if lastChain > 1 then
		chainHolder.Visible = true
		chainLabel.Text = "x" .. NumberFormat.Short(lastChain)
	end

	local function updateChain(now)
		if not chainHolder.Visible or lastChain <= 1 then
			return
		end
		local lg = math.log10(math.max(lastChain, 1))
		local base = math.min(1 + (CC.ScalePerLog or 0.16) * lg, CC.MaxScale or 1.9)
		local since = now - chainPunchAt
		local pt = CC.PunchTime or 0.28
		local punch = since < pt and ((CC.PunchScale or 1.5) - 1) * (1 - since / pt) ^ 2 or 0
		local pulse = (CC.PulseAmount or 0.05) * math.sin(now * ((CC.PulseSpeed or 3) + (CC.PulseSpeedPerLog or 1.1) * lg))
		chainScale.Scale = base * (1 + punch + pulse)
		local pick = chainColor(lastChain)
		local color = pick.Rainbow and UIKit.hue(now, 0.8) or pick.Color
		chainLabel.TextColor3 = color
		chainGlow.BackgroundColor3 = color
		chainGlow.BackgroundTransparency = math.clamp((CC.GlowMin or 0.75) - (CC.GlowPerLog or 0.06) * lg - 0.25 * punch - 0.05 * (1 + math.sin(now * 5)), 0.05, 1)
	end

	local function revealing()
		return os.clock() < (gui:GetAttribute("RevealUntil") or 0)
	end

	local function canRoll()
		return (num("FreeRolls") > 0 or num("Coins") >= num("RollCost", 1)) and not revealing()
	end

	local function refresh()
		local state = runState:GetAttribute("State")
		-- gui.Enabled is false while build mode / the build tray is open (BuildUI); the buttons other
		-- controllers pin to the bar (UPGRADES, AUTO) follow bar.Visible.
		bar.Visible = (state == "Intermission" or state == "Wave") and runState:GetAttribute("Mode") ~= "Lobby" and gui.Enabled

		UIKit.numberTo(luckLabel, num("Luck", 1), fmtLuck)
		if num("FreeRolls") > 0 then
			costLabel.Text = "FREE (" .. NumberFormat.Commas(num("FreeRolls")) .. ")"
		else
			costLabel.Text = NumberFormat.Short(num("RollCost", 1)) .. " Coins"
		end
		bagCount.Text = NumberFormat.Commas(num("InventoryCount")) .. "/" .. NumberFormat.Commas(num("InventoryMax"))

		local chain = num("LuckChain", 1)
		badge.Visible = chain > 1
		badgeText.Text = "CHAIN x" .. NumberFormat.Short(chain) .. "  next roll"
		chainIcon.Image = UIKit.iconImage(chain >= 100 and "ChainHot" or "Chain")

		local ok = canRoll()
		rollBtn.BackgroundColor3 = ok and UIKit.Green or UIKit.Grey
	end

	local function tick()
		refresh()
		local left = num("AutoRollUntil") - workspace:GetServerTimeNow()
		auto.Visible = left > 0
		if left > 0 then
			autoText.Text = "AUTO ROLL " .. math.ceil(left) .. "s"
		end
	end

	for _, name in ipairs({ "Coins", "Luck", "LuckChain", "RollCost", "InventoryCount", "InventoryMax", "AutoRollUntil", "FreeRolls" }) do
		player:GetAttributeChangedSignal(name):Connect(tick)
	end
	runState:GetAttributeChangedSignal("State"):Connect(tick)
	gui:GetAttributeChangedSignal("RevealUntil"):Connect(tick)
	gui:GetPropertyChangedSignal("Enabled"):Connect(tick)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		local now = os.clock()
		updateGlow(now)
		updateChain(now)
		if #shards > 0 then
			updateShards(now)
		end
		if badge.Visible then
			local p = 0.5 + 0.5 * math.sin(os.clock() * 6)
			badgeStroke.Transparency = 0.15 + 0.35 * p
			chainIcon.Rotation = 8 * math.sin(os.clock() * 9)
		end
		if acc >= 0.2 then
			acc = 0
			tick()
		end
	end)

	rollBtn.Activated:Connect(function()
		if canRoll() then
			rollRequest:FireServer()
			require(script.Parent.AudioController).Play("RollWhoosh")
		end
	end)

	local function toggle(name, other)
		local pg = player:WaitForChild("PlayerGui")
		local target, otherGui = pg:WaitForChild(name), pg:WaitForChild(other)
		target.Enabled = not target.Enabled
		if target.Enabled then
			otherGui.Enabled = false
		end
	end
	bagBtn.Activated:Connect(function()
		toggle("InventoryUI", "OddsUI")
	end)
	oddsBtn.Activated:Connect(function()
		toggle("OddsUI", "InventoryUI")
	end)

	tick()
end

return RollController
