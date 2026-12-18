-- LobbyDiceShop: the walk-in Dice Shop of the lobby.
--   * spins and bobs every lobby die model with the Spin attribute (pedestal dice, fountain die, roof die),
--     only near the camera, with BulkMoveTo; rainbow edges for dice with the Rainbow attribute
--   * walk up to a pedestal: card with name, tier, Luck, price, owned/equipped state, a looping preview of
--     the tier's roll effect (RevealController.PlayTierFx) and BUY / EQUIP (Remotes.ShopRequest).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Lobby = require(Data.Lobby)
local Dice = require(Data.Dice)
local Rarities = require(Data.Rarities)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local LobbyCard = require(script.Parent.LobbyCard)
local ProfileController = require(script.Parent.ProfileController)

local LobbyDiceShop = {}
local CFG = Lobby.Dice
local START_OWNED = Dice.StartOwned() -- a new profile's dice (Data.Dice.Start and below), until the snapshot comes

-- (perf 2026-12-17) whether something `radius` studs round `pos` can be on screen: within the camera's view cone
-- (plus 10 degrees) or round the camera; and how often to move it: every frame near, every 3rd or 4th far away
local viewFrame, viewPos, viewLook, viewCos = -1, Vector3.zero, Vector3.zAxis, 0
local function inView(cam, pos, radius)
	local f = workspace.DistributedGameTime -- the camera's cone is worked out once a frame, not once a thing
	if f ~= viewFrame then
		viewFrame = f
		local cf = cam.CFrame
		viewPos, viewLook = cf.Position, cf.LookVector
		local vp = cam.ViewportSize
		local half = math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * math.sqrt(1 + (vp.X / math.max(vp.Y, 1)) ^ 2))
		viewCos = math.cos(math.min(half + 0.17, 1.55))
	end
	local d = pos - viewPos
	local dist = d.Magnitude
	if dist <= radius then return true, dist end
	return d:Dot(viewLook) > dist * viewCos - radius, dist
end
local function moveEvery(dist)
	return dist < 50 and 1 or (dist < 100 and 3 or 4)
end

local function optional(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end

local function hex(c) return c:ToHex() end

------------------------------------------------------------------ spinning dice
local function startSpinners(ctx)
	local spinners = {}
	for _, m in ipairs(ctx.Lobby:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("Spin") and m.PrimaryPart then
			local core = m.PrimaryPart
			local s = {
				Pos = core.Position, Rot = core.CFrame - core.Position, Parts = {}, Offsets = {}, Edges = {},
				Phase = math.random() * 6.28, Speed = CFG.SpinSpeed * (m.Name == "RoofDie" and 0.4 or 1) * (0.85 + math.random() * 0.3),
				Rainbow = m:GetAttribute("Rainbow") == true,
			}
			-- weld the die to its core here on the client: each frame moves the core, the welds carry the rest
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					if p ~= core then
						p.Anchored = false
						local w = Instance.new("WeldConstraint")
						w.Part0, w.Part1 = core, p
						w.Parent = p
					end
					if p.Name == "Edge" then table.insert(s.Edges, p) end
				end
			end
			core.Anchored = true
			s.Parts[1], s.Offsets[1] = core, CFrame.identity
			table.insert(spinners, s)
		end
	end
	local parts, cframes = {}, {}
	local frame = 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ctx.Alive() then conn:Disconnect() return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position
		local t = os.clock()
		frame += 1
		table.clear(parts)
		table.clear(cframes)
		for _, s in ipairs(spinners) do
			local seen, dist = inView(cam, s.Pos, 8)
			if dist < CFG.SpinRange and seen and frame % moveEvery(dist) == 0 then
				local cf = CFrame.new(s.Pos + Vector3.new(0, math.sin(t * 1.7 + s.Phase) * CFG.BobHeight, 0))
					* CFrame.Angles(0, t * s.Speed + s.Phase, 0) * s.Rot
				for i, p in ipairs(s.Parts) do
					parts[#parts + 1] = p
					cframes[#cframes + 1] = cf * s.Offsets[i]
				end
				if s.Rainbow then
					local c = Color3.fromHSV((t * 0.25) % 1, 0.7, 1)
					for _, e in ipairs(s.Edges) do e.Color = c end
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

------------------------------------------------------------------ card
local busy = false

local function act(die, owned)
	if busy then return end
	local need = die.Rebirths or 0
	if not owned and (ProfileController.Get().Rebirths or 0) < need then -- each rebirth unlocks the next dice (D20)
		LobbyCard.Flash(("Unlocks at %d rebirth%s"):format(need, need == 1 and "" or "s"), false)
		local audio = optional("AudioController")
		if audio then pcall(audio.Play, "Error") end
		return
	end
	if not owned and ProfileController.Coins() < die.Price then
		LobbyCard.Flash("Not enough Coins", false)
		local audio = optional("AudioController")
		if audio then pcall(audio.Play, "Error") end
		return
	end
	busy = true
	task.spawn(function()
		local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
		local okCall, ok, msg = pcall(function()
			return shop:InvokeServer(owned and "EquipDie" or "BuyDie", die.Id)
		end)
		busy = false
		if not okCall then
			LobbyCard.Flash("Something went wrong", false)
		else
			LobbyCard.Flash(msg or (ok and (owned and "Equipped!" or "Bought and equipped!") or "Can't do that"), ok == true)
		end
	end)
end

local function previewFn(die, tier)
	return function(frame)
		local reveal = optional("RevealController")
		local audio = optional("AudioController")
		local running, anims, first = true, {}, true
		local conn = RunService.RenderStepped:Connect(function()
			local t = os.clock()
			for _, f in ipairs(anims) do pcall(f, t) end
		end)
		local name = UIKit.label(frame, {
			Name = "TierName", Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.3), Max = 26,
			Text = string.upper(tier and tier.Name or die.Rarity) .. " ROLL", TextColor3 = tier and tier.Color or UIKit.White, ZIndex = 5,
		})
		local function burst()
			for _, c in ipairs(frame:GetChildren()) do
				if c.Name == "Fx" then c:Destroy() end
			end
			table.clear(anims)
			local holder = UIKit.new("Frame", { Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, frame)
			local order = tier and tier.Order or 1
			if reveal and reveal.PlayTierFx then
				pcall(reveal.PlayTierFx, die.Rarity, holder, UDim2.fromScale(0.5, 0.5), {
					Scale = 0.3, Mode = order >= 6 and "cutscene" or (order >= 3 and "glow" or "pop"), ZIndex = 1,
					AddAnim = function(fn) table.insert(anims, fn) end,
				})
			end
			name.Size = UDim2.fromScale(0.6, 0.25)
			name.Position = UDim2.fromScale(0.2, 0.375)
			name:TweenSizeAndPosition(UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.3), Enum.EasingDirection.Out, Enum.EasingStyle.Back, 0.35, true)
			if first and audio and audio.PlayTier then
				first = false
				pcall(audio.PlayTier, die.Rarity, { Volume = CFG.PreviewSoundVolume })
			end
		end
		task.spawn(function()
			while running do
				burst()
				task.wait(CFG.PreviewEvery)
			end
		end)
		return function()
			running = false
			conn:Disconnect()
		end
	end
end

local function cardFn(die)
	local tier = Rarities.ById[die.Rarity]
	local preview = previewFn(die, tier)
	return function()
		local p = ProfileController.Get()
		local owned = (p.OwnedDice or START_OWNED)[die.Id] or die.Price == 0
		local equipped = (p.EquippedDie or Dice.Start) == die.Id
		local cash = ProfileController.Coins()
		local need = die.Rebirths or 0
		local locked = not owned and (p.Rebirths or 0) < need
		local tierCol = tier and tier.Color or UIKit.White
		local status
		if equipped then
			status = ('<font color="#%s">EQUIPPED</font>'):format(hex(UIKit.Yellow))
		elseif owned then
			status = ('<font color="#%s">Owned</font>'):format(hex(UIKit.Green))
		elseif locked then
			status = ('<font color="#%s">Unlocks at Rebirth %d</font>  (price then: %s Coins)'):format(hex(UIKit.Yellow), need, NumberFormat.Short(die.Price))
		else
			status = ('Price: <font color="#%s">%s Coins</font>  (you have %s)'):format(hex(UIKit.Yellow), NumberFormat.Short(die.Price), NumberFormat.Short(cash))
		end
		local body = ('<font color="#%s">%s die</font>   <font color="#%s">x%s Luck</font>\n%s\n%s'):format(
			hex(tierCol), tier and tier.Name or die.Rarity, hex(UIKit.Green), NumberFormat.Short(die.Luck), die.Description or "", status)
		local button
		if equipped then
			button = { Text = "EQUIPPED", Color = UIKit.Grey }
		elseif owned then
			button = { Text = "EQUIP", Color = UIKit.Yellow, Icon = "Equip", Callback = function() act(die, true) end }
		elseif locked then
			button = { Text = "REBIRTH " .. need, Color = UIKit.Grey, Icon = "Lock", Callback = function() act(die, false) end }
		else
			button = { Text = "BUY " .. NumberFormat.Short(die.Price), Color = cash >= die.Price and UIKit.Green or UIKit.Grey, Icon = "Coin", Callback = function() act(die, false) end }
		end
		return {
			Title = string.upper(die.Name) .. " DIE", TitleColor = tierCol, Body = body, Preview = preview, Buttons = { button },
		}
	end
end

function LobbyDiceShop.Setup(ctx)
	local shop = ctx.Lobby:WaitForChild("DiceShop", 30)
	if not shop then return end
	local pedestals = shop:WaitForChild("Pedestals", 30)
	startSpinners(ctx)
	if not pedestals then return end
	for _, pm in ipairs(pedestals:GetChildren()) do
		local die = Dice.ById[pm:GetAttribute("DieId") or ""]
		local base = pm:FindFirstChild("Base")
		if die and base then
			ctx.Register({
				Key = "Die_" .. die.Id, Position = base.Position + Vector3.new(0, 2, 0), Range = Lobby.Interact.DiceRange,
				Card = cardFn(die),
			})
		end
	end
end

return LobbyDiceShop
