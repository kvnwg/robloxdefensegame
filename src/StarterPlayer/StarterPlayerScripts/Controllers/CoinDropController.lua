-- CoinDropController: your gold on the ground (CoinDropService; user 2026-12-16: "money shouldn't go directly into
-- ur pocket. u should have to go collect the gold on the ground."). Each pile is a small stack of flat coins (more
-- coins for a bigger pile) under an upright coin with the game's coin face that spins and bobs, with a few
-- sparkles rising; far piles get a coin marker so you can find them; in its last seconds a pile blinks.
-- Collecting: the coins hop and fly into you, clinking as each pile's gold arrives (Audio.Sfx.GoldPickup, a quick run
-- climbs a little; user 2026-12-18, "like a coins clinking sound"), a "+N" pops over you and the Coin chip counts up
-- (CoinFlyController, silently: the clink is the pickup's sound, and the Coins chime is held meanwhile).
-- A Collect All (D31) streams every pile in from all over the map, nearest first, with a whoosh.
-- CoinDrop.GroundTotal() = your Coins on the ground now; CoinDrop.Changed (BindableEvent) fires when your piles change
-- (the COLLECT ALL icon, CollectAllController, follows both).
-- Parts are local to this client, anchored, with no collision, touch or queries. Tuning: Data.CoinDrops.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CFG = require(RS.Shared.Data.CoinDrops)
local Icons = require(RS.Shared.Data.Icons)
local Fx = require(RS.Shared.Data.Fx)
local NumberFormat = require(RS.Shared.Util.NumberFormat)

local CoinDrop = {}
CoinDrop.Changed = Instance.new("BindableEvent")

local player = Players.LocalPlayer
local folder
local piles = {} -- id -> pile
local flying = {} -- { Parts, From = {cf}, Start, Pile }
local avg -- running average of a drop (stack size is relative to it)
local TAU = math.pi * 2

local Audio = require(RS.Shared.Data.Audio)
local audioCtl
local function audio()
	if audioCtl == nil then
		local ok, m = pcall(require, script.Parent.AudioController)
		audioCtl = ok and m or false
	end
	return audioCtl or nil
end

-- one coins clink as a pile's gold reaches you (Data.CoinDrops.Sound); piles arriving together queue up (at most
-- Sound.Queue), so a cluster plays as a quick run of clinks instead of one
local runCount, lastClink = 0, -math.huge
local clinkQueue = {}
local function clink(amount, queued)
	local S = CFG.Sound
	local A = audio()
	if not S or not A then return end
	local now = os.clock()
	if now - lastClink < (S.Gap or 0.07) then
		if not queued and #clinkQueue < (S.Queue or 6) then table.insert(clinkQueue, amount) end
		return false
	end
	if now - lastClink > (S.Reset or 0.6) then runCount = 0 end
	lastClink = now
	local up = math.min((S.StepUp or 0) * runCount, S.MaxUp or 0)
	runCount += 1
	local base = math.max(avg or amount or 1, 1e-6)
	local doublings = math.log(math.max((tonumber(amount) or base) / base, 1 / 8), 2)
	local vol = math.clamp((S.Volume or 0.85) + (S.PerDouble or 0) * doublings, S.MinVolume or 0.6, S.MaxVolume or 1.2)
	local info = Audio.Sfx.GoldPickup
	A.Play("GoldPickup", { Volume = vol, Speed = ((info and info.Speed) or 1) * (1 + up) })
	return true
end

local function coinPart(diameter, thick, color)
	local p = Instance.new("Part")
	p.Name = "Coin"
	p.Shape = Enum.PartType.Cylinder -- the axis is X
	p.Size = Vector3.new(thick, diameter, diameter)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0.15
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a coin lying flat

local function stackCount(amount)
	local base = avg or amount
	return math.clamp(1 + math.floor(math.log(math.max(amount / base, 1), 2)), 1, CFG.StackMax)
end

-- add coins to the stack until it has n (a small scattered mound)
local function growStack(pile, n)
	local C = CFG.Coin
	local rng = Random.new(pile.Id * 7919)
	for i = #pile.Stack + 1, n do
		local shade = (i % 2 == 0) and C.Color:Lerp(C.Rim, 0.35) or C.Color
		local c = coinPart(C.Diameter, C.Thickness, shade)
		local a = i * 2.4
		local r = i == 1 and 0 or (0.35 + 0.25 * rng:NextNumber())
		local y = C.Thickness * 0.5 + (i - 1) * C.Thickness * 0.55
		local tilt = CFrame.Angles(math.rad(rng:NextNumber(-9, 9)), rng:NextNumber(0, TAU), math.rad(rng:NextNumber(-9, 9)))
		c.CFrame = CFrame.new(pile.Pos + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)) * tilt * FLAT
		c.Parent = pile.Model
		table.insert(pile.Stack, c)
	end
	pile.Height = CFG.Coin.Thickness * (0.5 + 0.55 * #pile.Stack)
end

local function newPile(id, pos, amount)
	local model = Instance.new("Model")
	model.Name = "Gold_" .. id
	local pile = {
		Id = id, Pos = pos, Amount = amount, Model = model, Stack = {}, Born = os.clock(), Phase = math.random() * TAU,
	}
	growStack(pile, stackCount(amount))
	-- the upright coin with the game's coin face on both sides
	local T = CFG.TopCoin
	local top = coinPart(T.Diameter, CFG.Coin.Thickness * 1.2, CFG.Coin.Color)
	top.Name = "Top"
	top.Reflectance = 0.25
	for _, face in ipairs({ Enum.NormalId.Right, Enum.NormalId.Left }) do
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = Icons.Coin or ""
		d.Parent = top
	end
	top.CFrame = CFrame.new(pos + Vector3.new(0, T.Hover, 0))
	top.Parent = model
	pile.Top = top
	-- sparkles rising from the pile
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0.4, 0)
	att.Parent = pile.Stack[1]
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = (Fx.Textures and Fx.Textures.Sparkle) or "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(CFG.Sparkle.Color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.6, 1)
	pe.Speed = NumberRange.new(1.5, 3)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = CFG.Sparkle.Rate
	pe.Parent = att
	pile.Emitter = pe
	-- a coin marker over far piles
	local bb = Instance.new("BillboardGui")
	bb.Name = "Marker"
	bb.Size = UDim2.fromOffset(CFG.Marker.Size, CFG.Marker.Size)
	bb.StudsOffsetWorldSpace = Vector3.new(0, T.Hover + 2.2, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Enabled = false
	bb.Adornee = pile.Stack[1]
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.Image = Icons.Coin or ""
	icon.Parent = bb
	bb.Parent = model
	pile.Marker = bb
	model.Parent = folder
	-- landing: the pile pops up from nothing
	pile.Pop = os.clock()
	piles[id] = pile
	return pile
end

local function removePile(id, fade)
	local pile = piles[id]
	if not pile then return end
	piles[id] = nil
	if not fade then
		pile.Model:Destroy()
		return
	end
	pile.Emitter.Enabled = false
	pile.Marker.Enabled = false
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, c in ipairs(pile.Stack) do
		TweenService:Create(c, info, { Transparency = 1, Size = c.Size * 0.4 }):Play()
	end
	TweenService:Create(pile.Top, info, { Transparency = 1 }):Play()
	task.delay(0.4, function() pile.Model:Destroy() end)
end

-- "+N" over you
local function plusPop(pos, amount)
	local p = Instance.new("Part")
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 34)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	l.TextScaled = true
	l.TextColor3 = CFG.Coin.Color
	l.Text = "+" .. NumberFormat.Short(amount)
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromRGB(40, 26, 8)
	st.Parent = l
	l.Parent = bb
	local sc = Instance.new("UIScale")
	sc.Scale = 0.4
	sc.Parent = l
	p.Parent = folder
	TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(p, TweenInfo.new(CFG.Pop.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = p.CFrame + Vector3.new(0, CFG.Pop.Rise, 0),
	}):Play()
	local fade = TweenInfo.new(CFG.Pop.Seconds * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, CFG.Pop.Seconds * 0.45)
	TweenService:Create(l, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(st, fade, { Transparency = 1 }):Play()
	task.delay(CFG.Pop.Seconds + 0.05, function() p:Destroy() end)
end

local function rootPos()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position
end

-- how long gold from d studs away flies, and how high it arcs (far piles: longer and higher, Data.CoinDrops.Fly;
-- all: a Collect All, Fly.All)
local function flyFor(d, all)
	local F = (all and CFG.Fly.All) or CFG.Fly
	local seconds = math.clamp(F.Seconds + d * (F.PerStud or 0), F.Seconds, math.max(F.Seconds, F.MaxSeconds or F.Seconds))
	local hop = math.min(math.max(F.Hop, F.MaxHop or F.Hop), F.Hop + d * (F.HopPerStud or 0))
	return seconds, hop
end

local function onTake(ids, total, how)
	local at = rootPos()
	local any = false
	local all = how == "All" and CFG.Fly.All ~= nil
	local longest = CFG.Fly.Seconds
	for _, id in ipairs(ids) do
		local pile = piles[id]
		if pile then
			piles[id] = nil
			any = true
			pile.Emitter.Enabled = false
			pile.Marker.Enabled = false
			local parts = table.clone(pile.Stack)
			table.insert(parts, pile.Top)
			local from = {}
			for i, c in ipairs(parts) do from[i] = c.CFrame end
			local d = at and (pile.Pos - at).Magnitude or 0
			local seconds, hop = flyFor(d, all)
			-- a Collect All: nearest piles first, so the gold streams in (Fly.All.Stagger)
			local wait = all and math.min(CFG.Fly.All.Stagger or 0, d * (CFG.Fly.All.StaggerPerStud or 0)) or 0
			longest = math.max(longest, seconds + wait)
			table.insert(flying, { Parts = parts, From = from, Start = os.clock() + wait, Model = pile.Model, Seconds = seconds, Hop = hop, Amount = pile.Amount })
		end
	end
	if any and audio() and audio().HoldCoinChime then
		audio().HoldCoinChime((CFG.Sound and CFG.Sound.HoldSeconds or 1) + longest)
	end
	if not any or not at then return end
	CoinDrop.LastPickup = os.clock()
	if all and audio() then
		audio().Play("CollectAll")
	end
	task.delay(longest, function()
		local pos = rootPos() or at
		plusPop(pos, total or 0)
		pcall(function()
			require(script.Parent.CoinFlyController).Fly(pos, total or 0, { Silent = true })
		end)
		pcall(function()
			require(script.Parent.HapticController).Play("Light")
		end)
	end)
end

CoinDrop.LastPickup = 0

-- your Coins lying on the ground right now (the COLLECT ALL icon shows them)
function CoinDrop.GroundTotal(): number
	local n = 0
	for _, pile in pairs(piles) do n += pile.Amount end
	return n
end

function CoinDrop:Start()
	folder = Instance.new("Folder")
	folder.Name = "MyGold"
	folder.Parent = workspace
	local remote = RS:WaitForChild("Remotes"):WaitForChild("CoinDrops", 60)
	if not remote then return end
	remote.OnClientEvent:Connect(function(kind, a, b, c)
		if kind == "Add" then
			for _, d in ipairs(a) do
				local id, amount = d[1], d[5]
				avg = avg and (avg * 0.9 + amount * 0.1) or amount
				if not piles[id] then newPile(id, Vector3.new(d[2], d[3], d[4]), amount) end
			end
		elseif kind == "Grow" then
			for _, d in ipairs(a) do
				local pile = piles[d[1]]
				if pile then
					pile.Amount = d[2]
					pile.Born = os.clock()
					growStack(pile, math.max(#pile.Stack, stackCount(pile.Amount)))
					pile.Pop = os.clock() -- a little bounce when it grows
				end
			end
		elseif kind == "Take" then
			onTake(a, b, c)
		elseif kind == "Expire" then
			for _, id in ipairs(a) do removePile(id, true) end
		elseif kind == "Clear" then
			for id in pairs(piles) do removePile(id, true) end
		end
		CoinDrop.Changed:Fire(kind)
	end)

	local tops, cfs = {}, {}
	local markerAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		local T = CFG.TopCoin
		table.clear(tops)
		table.clear(cfs)
		local life, blink = CFG.LifeSeconds, CFG.BlinkSeconds
		for _, pile in pairs(piles) do
			local bob = T.Bob * math.sin(TAU * (now / T.BobSeconds) + pile.Phase)
			-- a fresh or grown pile pops: the top coin springs up from the stack
			local pop = math.clamp((now - pile.Pop) / 0.35, 0, 1)
			local spring = 1 - (1 - pop) ^ 3
			local y = (pile.Height or 0) + (T.Hover - (pile.Height or 0)) * spring + bob
			table.insert(tops, pile.Top)
			table.insert(cfs, CFrame.new(pile.Pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, now * T.SpinSpeed + pile.Phase, 0))
			-- the last seconds: blink
			local age = now - pile.Born
			local hidden = age > life - blink and math.floor(now * 6) % 2 == 0
			if hidden ~= pile.Hidden then
				pile.Hidden = hidden
				local tr = hidden and 0.75 or 0
				pile.Top.Transparency = tr
				for _, c in ipairs(pile.Stack) do c.Transparency = tr end
			end
		end
		if #tops > 0 then
			workspace:BulkMoveTo(tops, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- collected coins hop and fly into you, shrinking (and clink as they arrive; queued clinks play one a Gap)
		if #clinkQueue > 0 and now - lastClink >= ((CFG.Sound and CFG.Sound.Gap) or 0.07) then
			clink(table.remove(clinkQueue, 1), true)
		end
		local at = rootPos()
		for i = #flying, 1, -1 do
			local f = flying[i]
			local p = math.clamp((now - f.Start) / (f.Seconds or CFG.Fly.Seconds), 0, 1)
			if p >= 1 or not at then
				if p >= 1 and at then clink(f.Amount) end -- the pile's gold reaches you
				f.Model:Destroy()
				table.remove(flying, i)
			else
				local e = p * p
				for k, c in ipairs(f.Parts) do
					local from = f.From[k]
					local pos = from.Position:Lerp(at, e) + Vector3.new(0, (f.Hop or CFG.Fly.Hop) * math.sin(p * math.pi), 0)
					c.CFrame = CFrame.new(pos) * from.Rotation
					c.Transparency = math.max(0, (p - 0.7) / 0.3)
				end
			end
		end
		-- markers over far piles (a few times a second)
		markerAcc += dt
		if markerAcc >= 0.25 and at then
			markerAcc = 0
			for _, pile in pairs(piles) do
				local d = pile.Pos - at
				pile.Marker.Enabled = (d.X * d.X + d.Z * d.Z) > CFG.Marker.Beyond * CFG.Marker.Beyond
			end
		end
	end)
end

return CoinDrop
