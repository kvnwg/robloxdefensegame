-- CoinFlyController: kill feedback (Luxury pass 3, coin part). Coins pop out of a kill on screen and fly
-- into the Coin counter in the roll bar; the counter ticks up as they land and one soft "Coin" sound plays
-- on the first landing. Tunables: Shared.Data.UI.CoinFly.
--   CoinFly.SetTarget(guiObject)     the Coin chip (RollController)
--   CoinFly.Fly(worldPos, amount, opts?) called by PolishFxController when your Coins go up right after a nearby
--                                    kill, and by CoinDropController for gold you pick up (opts.Silent: no Coin
--                                    sound on landing, the pickup clinked already). Returns true if coins fly
--                                    (target visible, the spot on screen).
--   CoinFly.FlyFrom(guiObject, amount) the same from the centre of a gui object (an auto-sold roll in the roll
--                                    slot, RevealController).
--   CoinFly.TakeClaim()              -> { Delay, Seconds } once per fly started in the last moment, so the
--                                    counter (RollController) waits for the coins to land.
--   AudioController's own "Coin on Coins up" sound is skipped while a fly is pending (SetCoinSoundFilter).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local UIData = require(RS.Shared.Data.UI)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)

local CoinFly = {}

local C = UIData.CoinFly
local player = Players.LocalPlayer
local gui -- ScreenGui (IgnoreGuiInset, above the roll bar)
local target -- coin chip
local pool, live = {}, 0
local flights = {} -- { Img, T0, Start, Burst, Spin, Landed }
local claim -- { At, Delay, Seconds, Taken }
local driver

local function ensureGui()
	if gui and gui.Parent then return gui end
	gui = Instance.new("ScreenGui")
	gui.Name = "CoinFlyUI"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 26 -- above RollUI (5, 21 while glowing) and RevealUI (20)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

local function targetPoint()
	if not target or not target.Parent or not target.Visible then return nil end
	local sg = target:FindFirstAncestorOfClass("ScreenGui")
	if not sg or not sg.Enabled then return nil end
	-- every ancestor must be visible
	local p = target.Parent
	while p and p ~= sg do
		if p:IsA("GuiObject") and not p.Visible then return nil end
		p = p.Parent
	end
	local icon = target:FindFirstChild("ChipIcon") or target
	local pos = icon.AbsolutePosition + icon.AbsoluteSize / 2
	if not sg.IgnoreGuiInset then
		pos += GuiService:GetGuiInset()
	end
	return pos
end

local function getCoin()
	local img = table.remove(pool)
	if not img then
		img = Instance.new("ImageLabel")
		img.Name = "FlyCoin"
		img.BackgroundTransparency = 1
		img.Image = UIKit.iconImage("Coin")
		img.ScaleType = Enum.ScaleType.Fit
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.ZIndex = 5
	end
	img.Size = UDim2.fromOffset(C.Size, C.Size)
	img.ImageTransparency = 0
	img.Visible = true
	img.Parent = ensureGui()
	return img
end

local function release(img)
	img.Visible = false
	table.insert(pool, img)
	live -= 1
end

local function bezier(a, b, c, t)
	local u = 1 - t
	return a * (u * u) + b * (2 * u * t) + c * (t * t)
end

local function step()
	local now = os.clock()
	local goal = targetPoint()
	for i = #flights, 1, -1 do
		local f = flights[i]
		local el = now - f.T0
		if el < 0 then
			f.Img.Visible = false
		elseif el < C.PopSeconds then
			f.Img.Visible = true
			local a = el / C.PopSeconds
			local e = 1 - (1 - a) ^ 2
			local p = f.Start:Lerp(f.Burst, e)
			f.Img.Position = UDim2.fromOffset(p.X, p.Y)
			local s = C.Size * (0.4 + 0.7 * e)
			f.Img.Size = UDim2.fromOffset(s, s)
			f.Img.Rotation = el * f.Spin
		else
			local a = math.clamp((el - C.PopSeconds) / C.FlySeconds, 0, 1)
			local dest = goal or f.LastGoal or f.Burst
			f.LastGoal = dest
			local mid = (f.Burst + dest) / 2
			local d = dest - f.Burst
			local ctrl = mid + Vector2.new(-d.Y, d.X) * (C.Arc * f.Side) + Vector2.new(0, -math.abs(d.Y) * 0.15)
			local e = a * a -- accelerate into the counter
			local p = bezier(f.Burst, ctrl, dest, e)
			f.Img.Position = UDim2.fromOffset(p.X, p.Y)
			local s = C.Size * (1.1 - (1.1 - C.EndScale) * e)
			f.Img.Size = UDim2.fromOffset(s, s)
			f.Img.Rotation = el * f.Spin
			if a >= 1 then
				if f.First then
					AudioController.Play("Coin")
				end
				if target and target.Parent then
					UIKit.punch(target, C.ChipPunch, 0.15)
				end
				release(f.Img)
				table.remove(flights, i)
			end
		end
	end
	if #flights == 0 and driver then
		driver:Disconnect()
		driver = nil
	end
end

function CoinFly.SetTarget(obj)
	target = obj
end

-- Coins from a world position into the counter. Returns true if it started.
local launch -- below

function CoinFly.Fly(worldPos, amount, opts)
	local cam = workspace.CurrentCamera
	local goal = targetPoint()
	if not cam or not goal or typeof(worldPos) ~= "Vector3" then
		return false
	end
	local sp, onScreen = cam:WorldToViewportPoint(worldPos + Vector3.new(0, 1.5, 0))
	if not onScreen or sp.Z <= 0 then
		return false
	end
	return launch(Vector2.new(sp.X, sp.Y), amount, opts)
end

function CoinFly.FlyFrom(obj, amount)
	if typeof(obj) ~= "Instance" or not obj:IsA("GuiObject") or not targetPoint() then
		return false
	end
	-- AbsolutePosition is measured from below the top bar, also in IgnoreGuiInset guis; this gui's origin is the
	-- screen's top-left
	local pos = obj.AbsolutePosition + obj.AbsoluteSize / 2 + GuiService:GetGuiInset()
	return launch(pos, amount)
end

function launch(start, amount, opts)
	local silent = type(opts) == "table" and opts.Silent == true
	local n = math.clamp(math.floor(C.Min + math.log10(math.max(tonumber(amount) or 1, 1)) * 1.5), C.Min, C.Max)
	local now = os.clock()
	local started = 0
	for i = 1, n do
		if live >= C.Pool then break end
		live += 1
		started += 1
		local ang = (i / n) * math.pi * 2 + math.random() * 0.8
		local r = C.BurstRadius[1] + math.random() * (C.BurstRadius[2] - C.BurstRadius[1])
		local img = getCoin()
		img.Position = UDim2.fromOffset(start.X, start.Y)
		img.Visible = false
		table.insert(flights, {
			Img = img, T0 = now + (i - 1) * C.Stagger, Start = start,
			Burst = start + Vector2.new(math.cos(ang), math.sin(ang) * 0.8 - 0.4) * r,
			Spin = C.Spin * (math.random() < 0.5 and -1 or 1) * (0.7 + math.random() * 0.6),
			Side = math.random() < 0.5 and -1 or 1, First = i == 1 and not silent,
		})
	end
	if started == 0 then
		return false
	end
	claim = {
		At = now, Delay = C.PopSeconds + C.FlySeconds,
		Seconds = math.max(0.15, (started - 1) * C.Stagger + 0.15), Taken = false,
	}
	if not driver then
		driver = RunService.RenderStepped:Connect(step)
	end
	return true
end

-- The fly started this moment (for the counter). Returns { Delay, Seconds } once, or nil.
function CoinFly.TakeClaim()
	if claim and not claim.Taken and os.clock() - claim.At < 0.25 then
		claim.Taken = true
		return claim
	end
	return nil
end

-- True right after a fly started (AudioController skips its immediate Coin sound).
function CoinFly.IsPending()
	return claim ~= nil and os.clock() - claim.At < 0.25
end

function CoinFly:Start()
	if AudioController.SetCoinSoundFilter then
		AudioController.SetCoinSoundFilter(CoinFly.IsPending)
	end
end

return CoinFly
