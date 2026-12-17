-- CollectAllController: the COLLECT ALL icon (user request 2026-12-17, "add a collect all button that the palyer should
-- be able to purchase. show it after every round on the top right as one those animated icons. it should be 299 robux.
-- that unlocks it permanetnly."; D31). HUDController builds it at the top of the right column, under the Claim pill,
-- made like the featured offer (an art square with turning rays and a rocking coin bag); this module runs it:
--   * shown after every wave (in a run, wave 1 or later, no wave live) while gold of yours lies on the ground
--     (CoinDropController.GroundTotal); hidden when the next wave starts or the ground is empty. It springs in, breathes,
--     and coins hop out of the bag; the gold waiting is on a tilted tag over the art's corner.
--   * with the Collect All pass (player attribute Pass_CollectAll) a tap asks the server to pay every pile of yours
--     (MonetizationRequest "CollectAll" -> CoinDropService:CollectFor): the gold streams in from all over the map.
--   * without it the line under the title shows the price (TEST in Studio while the pass id is 0) and a tap prompts the
--     pass (ShopPanel.Buy). If it is bought within AutoAfterBuy seconds of that tap, the gold is collected at once.
-- Tuning: Data.UI.Hud.CollectAll. The pass: Data.Monetization.GamePasses.CollectAll.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local UIData = require(ReplicatedStorage.Shared.Data.UI)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local CollectAll = {}

local player = Players.LocalPlayer
local CFG = UIData.Hud.CollectAll
local KEY = "CollectAll"
local INK = Color3.fromRGB(12, 12, 14)

local ui -- { Button, Icon, Pop, Title, Sub, Art, Tag }
local busy = false
local buyTapAt = -math.huge
local shownAt = 0
local coins = {} -- coins hopping out of the bag: { Label, Start, Vx, Vy, Spin }
local nextCoins = 0

local function rnd(r)
	return r[1] + math.random() * (r[2] - r[1])
end

local function owns()
	return player:GetAttribute("Pass_" .. KEY) == true
end

local function runState()
	return ReplicatedStorage:FindFirstChild("RunState")
end

local function groundTotal()
	local ok, drops = pcall(require, script.Parent.CoinDropController)
	if ok and type(drops) == "table" and type(drops.GroundTotal) == "function" then
		return drops.GroundTotal()
	end
	return 0
end

-- in a run, after a wave: no wave live and wave 1 or later (the same rule as CoinDropService:CollectFor)
local function afterWave(rs)
	if not rs then return false end
	local st = rs:GetAttribute("State")
	if st ~= "Intermission" and st ~= "Wave" then return false end
	if rs:GetAttribute("Mode") == "Lobby" or rs:GetAttribute("WaveLive") == true then return false end
	return (tonumber(rs:GetAttribute("Wave")) or 0) >= 1
end

local function toast(msg, kind)
	local ok, N = pcall(require, script.Parent.NotifyController)
	if ok and type(N) == "table" and N.Toast then N.Toast(tostring(msg), kind) end
end

-- the line under the title for players without the pass: the price, TEST in Studio while the id is 0 (as the offer)
local function priceText()
	local e = Monetization.GamePasses[KEY]
	if e.Id and e.Id ~= 0 then return e.PriceLabel end
	local rs = runState()
	if rs and rs:GetAttribute("IsStudio") == true then return "TEST" end
	return e.PriceLabel
end

local function refresh()
	if not ui then return end
	local total = groundTotal()
	local want = afterWave(runState()) and total > 0
	local b = ui.Button
	if want and not b.Visible then
		b.Visible = true
		shownAt = os.clock()
		nextCoins = shownAt + CFG.PopIn
		ui.Pop.Scale = 0.5
		TweenService:Create(ui.Pop, TweenInfo.new(CFG.PopIn, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		ui.Tag.Rotation = CFG.TagRotation + 24
		TweenService:Create(ui.Tag, TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
			Rotation = CFG.TagRotation,
		}):Play()
	elseif not want and b.Visible then
		b.Visible = false
		for _, c in ipairs(coins) do c.Label:Destroy() end
		table.clear(coins)
	end
	if not want then return end
	local text = "+" .. NumberFormat.Short(total)
	if ui.Tag.Text ~= text then ui.Tag.Text = text end
	if owns() then
		ui.Sub.Visible = false
	else
		ui.Sub.Visible = true
		ui.Sub.Text = priceText()
	end
end

local function collect()
	if busy then return end
	busy = true
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MonetizationRequest")
		-- the server takes one MonetizationRequest per 0.3 s: right after a buy from this icon (the Studio TEST grant
		-- answers within that time) the collect was refused with "Slow down" and the gold stayed on the ground
		local ok, success, msg
		for _ = 1, 4 do
			ok, success, msg = pcall(function() return remote:InvokeServer("CollectAll") end)
			if not (ok and not success and msg == "Slow down") then break end
			task.wait(0.35)
		end
		busy = false
		if not ok then
			toast("Collect All failed, try again", "error")
		elseif not success then
			toast(msg or "Nothing to collect", "error")
		end
		-- on success the server sends the piles flying in (CoinDrops "Take"); the icon hides once the ground is empty
	end)
end

local function onTap()
	if owns() then
		collect()
		return
	end
	buyTapAt = os.clock()
	local okS, ShopPanel = pcall(require, script.Parent.ShopPanel)
	if not okS or type(ShopPanel) ~= "table" or type(ShopPanel.Buy) ~= "function" then return end
	task.spawn(function()
		local ok, msg = ShopPanel.Buy("Pass", KEY, Monetization.GamePasses[KEY])
		if msg then toast(msg, ok and "success" or "error") end
	end)
end

-- a burst of coins hopping out of the bag's mouth, mostly upward, falling back past it
local function popCoins()
	local C = CFG.Coins
	local n = math.random(C.Burst[1], C.Burst[2])
	for _ = 1, n do
		local size = math.floor(rnd(C.Size))
		local label = UIKit.new("ImageLabel", {
			Name = "HopCoin", BackgroundTransparency = 1, Image = UIKit.iconImage("Coin"), ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(size, size),
			ZIndex = 2, Active = false,
		}, ui.Art)
		local a = math.rad((math.random() * 2 - 1) * C.Spread)
		local speed = rnd(C.Speed)
		table.insert(coins, {
			Label = label, Start = os.clock(), Vx = math.sin(a) * speed, Vy = -math.cos(a) * speed,
			Spin = (math.random() * 2 - 1) * 360,
		})
	end
end

local function step()
	if not ui or not ui.Button.Visible then return end
	local now = os.clock()
	-- a soft breath once it has sprung in
	local since = now - shownAt
	if since > CFG.PopIn then
		local B = CFG.Breathe
		ui.Pop.Scale = 1 + B.Scale * (0.5 - 0.5 * math.cos(2 * math.pi * (since - CFG.PopIn) / B.Seconds))
	end
	-- coins hopping out of the bag
	if now >= nextCoins then
		nextCoins = now + rnd(CFG.Coins.Every)
		popCoins()
	end
	local C = CFG.Coins
	for i = #coins, 1, -1 do
		local c = coins[i]
		local t = now - c.Start
		if t >= C.Seconds then
			c.Label:Destroy()
			table.remove(coins, i)
		else
			local x = c.Vx * t
			local y = c.Vy * t + 0.5 * C.Gravity * t * t
			c.Label.Position = UDim2.new(0.5, x, 0.3, y)
			c.Label.Rotation = c.Spin * t
			c.Label.ImageTransparency = math.clamp((t / C.Seconds - 0.65) / 0.35, 0, 1)
		end
	end
end

-- parts: the button HUDController built ({ Button, Icon, Pop, Title, Sub, Art })
function CollectAll.Attach(parts)
	if not CFG then return end
	ui = parts
	-- the gold waiting, on a tilted tag over the art's top-right corner (like the offer's "OP!")
	local tag = UIKit.label(parts.Art, {
		Name = "Amount", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.86, 0, 0.1, 0),
		Size = UDim2.fromOffset(60, 24), TextColor3 = CFG.TagColor, Max = 22, ZIndex = 5, Rotation = CFG.TagRotation,
	})
	local st = tag:FindFirstChild("TextStroke")
	if st then st.Color = INK; st.Thickness = 1.5 end
	ui.Tag = tag
	parts.Button.Activated:Connect(onTap)
	UIKit.tooltip(parts.Button, function()
		if owns() then return "Collect All: pull every pile of your gold into you" end
		local e = Monetization.GamePasses[KEY]
		return e.Name .. " (" .. e.PriceLabel .. "): " .. e.Description
	end)
	-- toasts drop below it while it shows (NotifyController)
	CollectionService:AddTag(parts.Button, "ToastAvoid")

	task.spawn(function() -- (HUDController builds the HUD while it calls this: never hold it up)
		local rs = ReplicatedStorage:WaitForChild("RunState", 60)
		if rs then
			for _, name in ipairs({ "State", "WaveLive", "Wave", "Mode" }) do
				rs:GetAttributeChangedSignal(name):Connect(refresh)
			end
			refresh()
		end
	end)
	local okD, drops = pcall(require, script.Parent.CoinDropController)
	if okD and type(drops) == "table" and drops.Changed then
		drops.Changed.Event:Connect(refresh)
	end
	player:GetAttributeChangedSignal("Pass_" .. KEY):Connect(function()
		refresh()
		-- bought from this icon a moment ago: collect at once
		if owns() and os.clock() - buyTapAt <= CFG.AutoAfterBuy and ui.Button.Visible then
			collect()
		end
	end)
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		acc += dt
		if acc >= CFG.Check then
			acc = 0
			refresh()
		end
		step()
	end)
	refresh()
end

return CollectAll
