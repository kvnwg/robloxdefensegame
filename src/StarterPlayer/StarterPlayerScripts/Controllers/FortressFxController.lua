-- FortressFxController: a fortress room that falls crumbles here (user request 2026-12-15: "the monster need to get
-- through each room to actually topple it"). PlacementService:CollapseCell sets the model attribute CellFell =
-- "index|server time"; this client hides the room's parts locally and drops copies of them: each block tips away from
-- the room's centre, falls and sinks into the ground while it fades, dust bursts at its foot, a crash plays there, and
-- for your own fortress a thump and a small shake. The server puts the real parts away a moment later and leaves a
-- mound of rubble. Tuning: GameConfig.Placement.Fortress.Collapse.
-- Fortress stacking (2026-12-16): a room cut down to the deck under a stacked piece, or grown back once the piece is
-- gone, is built again by the server (folder attribute DeckAt = server time, DeckFrom = its old height). Here a copy of
-- the new room is pressed down from (or springs up to) the old height for a moment, with a puff of dust and a clunk.
-- The player who placed the piece saw the rooms cut down in the build preview already: no second press for them.
-- Tuning: GameConfig.Placement.Fortress.DeckFx.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS.Shared.Data.GameConfig)
local AudioController = require(script.Parent.AudioController)
local CameraShake = require(script.Parent.CameraShakeController)
local Haptic = require(script.Parent.HapticController)
local PlaceAssembly = require(script.Parent.PlaceAssemblyController)

local FortressFx = {}
local F = (GameConfig.Placement and GameConfig.Placement.Fortress) or {}
local C = F.Collapse or {}
local TIME = C.Time or 1.1
local GRAVITY = 70
local MAX_AGE = 2.5 -- an attribute older than this (a model streaming in) doesn't crumble again

local D = F.DeckFx or {}
local DECK_TIME = D.Time or 0.3

local active = {} -- { { Parts = { { Clone, Start, Vel, Axis, Spin, Delay, Floor } }, T0, Folder } }
local decking = {} -- { { Parts = { { Clone, Home, Axis } }, Real, Floor, K, T0 } }
local seen = setmetatable({}, { __mode = "k" }) -- [model] = last CellFell handled

local function dust(pos, size)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 170), Color3.fromRGB(150, 140, 128))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.25), NumberSequenceKeypoint.new(1, size * 0.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.1, 1.8)
	e.Speed = NumberRange.new(size * 0.35, size * 0.8)
	e.SpreadAngle = Vector2.new(80, 80)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Drag = 3
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(math.clamp(math.floor(size * 2.2), 14, 40))
	task.delay(2.2, function() a:Destroy() end)
end

local function crumble(model, idx)
	local folder = model:FindFirstChild("Cell_" .. idx)
	local hb = model.PrimaryPart
	if not folder or not hb then return end
	local parts = {}
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Transparency < 1 then table.insert(parts, d) end
			d.LocalTransparencyModifier = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			d.Enabled = false
		end
	end
	if #parts == 0 then return end
	table.sort(parts, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
	local floorY = hb.Position.Y - hb.Size.Y / 2
	-- the room's centre and size
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(parts) do
		lo, hi = lo:Min(p.Position), hi:Max(p.Position)
	end
	local center = (lo + hi) / 2
	local width = math.max(hi.X - lo.X, hi.Z - lo.Z, 6)
	local fx = Instance.new("Model")
	fx.Name = "FortressCrumble"
	local list = {}
	local rng = Random.new()
	for i = 1, math.min(#parts, C.MaxParts or 45) do
		local p = parts[i]
		local c = p:Clone()
		c:ClearAllChildren()
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
		c.LocalTransparencyModifier = 0
		c.Parent = fx
		local out = Vector3.new(p.Position.X - center.X, 0, p.Position.Z - center.Z)
		out = out.Magnitude > 0.1 and out.Unit or Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
		local h = (p.Position.Y - floorY) / math.max(hi.Y - floorY, 1) -- 0 at the floor, 1 at the top
		table.insert(list, {
			Clone = c, Start = p.CFrame, T = p.Transparency,
			Vel = out * rng:NextNumber(3, 9) * (0.5 + h) + Vector3.new(0, rng:NextNumber(2, 7) * h, 0),
			Axis = out:Cross(Vector3.yAxis).Magnitude > 0.1 and out:Cross(Vector3.yAxis).Unit or Vector3.xAxis,
			Spin = math.rad((C.Spin or 50) * rng:NextNumber(0.6, 1.6)) * (rng:NextNumber() < 0.5 and -1 or 1),
			Delay = (1 - h) * 0.12 + rng:NextNumber(0, 0.12), -- the top goes first
			Floor = floorY - p.Size.Magnitude * (C.Drop or 0.55) * 0.5,
		})
	end
	fx.Parent = workspace
	table.insert(active, { Parts = list, T0 = os.clock(), Model = fx })
	dust(Vector3.new(center.X, floorY + 1, center.Z), width)
	AudioController.PlayAt("Break", center, { Speed = 0.7, Volume = 1.6 })
	AudioController.PlayAt("Explosion", center, { Speed = 0.6, Volume = 0.5 })
	if model:GetAttribute("Owner") == Players.LocalPlayer.UserId then
		Haptic.Play("Hit")
		CameraShake.ShakeAt(center, C.Shake or 0.35, 0.35, 120)
	end
end

local function onFell(model)
	local v = model:GetAttribute("CellFell")
	if type(v) ~= "string" or seen[model] == v then return end
	seen[model] = v
	local idx, at = string.match(v, "^(%d+)|([%d%.]+)$")
	idx, at = tonumber(idx), tonumber(at)
	if not idx or not at or workspace:GetServerTimeNow() - at > MAX_AGE then return end
	crumble(model, idx)
end

local function easeOutBack(u, s)
	u -= 1
	return 1 + u * u * ((s + 1) * u + s)
end

-- the local axis of a part that points up (1 = X, 2 = Y, 3 = Z), or nil when it is tilted
local function upAxis(cf)
	local ax, ay, az = math.abs(cf.RightVector.Y), math.abs(cf.UpVector.Y), math.abs(cf.LookVector.Y)
	if ay >= 0.95 then return 2 elseif ax >= 0.95 then return 1 elseif az >= 0.95 then return 3 end
	return nil
end

-- a fortress room built again at a new height (see the header)
local function deckChange(model, folder)
	local at, from = folder:GetAttribute("DeckAt"), folder:GetAttribute("DeckFrom")
	if type(at) ~= "number" or type(from) ~= "number" or workspace:GetServerTimeNow() - at > (D.MaxAge or 1.5) then return end
	local hb, roof = model.PrimaryPart, folder:FindFirstChild("Roof")
	if not hb or not roof or folder.Parent ~= model or PlaceAssembly.Busy(model) then return end
	local floorY = hb.Position.Y - hb.Size.Y / 2
	local newH = roof.Position.Y + roof.Size.Y / 2 - floorY
	if newH < 1 or math.abs(from - newH) < 0.2 then return end
	local down = from > newH
	-- this player placed the piece and already saw these rooms cut down in the build preview (BuildController)
	local seen, seenAt = model:GetAttribute("DeckSeen"), model:GetAttribute("DeckSeenAt")
	if down and type(seen) == "string" and type(seenAt) == "number" and os.clock() - seenAt < 3
		and string.find("," .. seen .. ",", "," .. tostring(folder:GetAttribute("Cell")) .. ",", 1, true) then
		return
	end
	local list, real = {}, {}
	local fx = Instance.new("Model")
	fx.Name = "FortressDeck"
	local lo, hi = Vector3.new(math.huge, 0, math.huge), Vector3.new(-math.huge, 0, -math.huge)
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local c = d:Clone()
			c:ClearAllChildren()
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			c.LocalTransparencyModifier = 0
			c.Parent = fx
			table.insert(list, { Clone = c, Home = d.CFrame, Size = d.Size, Axis = upAxis(d.CFrame) })
			table.insert(real, d)
			d.LocalTransparencyModifier = 1
			lo = Vector3.new(math.min(lo.X, d.Position.X), 0, math.min(lo.Z, d.Position.Z))
			hi = Vector3.new(math.max(hi.X, d.Position.X), 0, math.max(hi.Z, d.Position.Z))
		end
	end
	if #list == 0 then fx:Destroy() return end
	fx.Parent = workspace
	local a = { Parts = list, Real = real, Floor = floorY, K = from / newH, T0 = os.clock(), Model = fx }
	table.insert(decking, a)
	local center = Vector3.new((lo.X + hi.X) / 2, floorY + newH, (lo.Z + hi.Z) / 2)
	dust(center, math.max(hi.X - lo.X, hi.Z - lo.Z, 6) * (D.Dust or 0.55))
	AudioController.PlayAt("AssembleLock", center, { Speed = down and 0.8 or 1.2, Volume = D.Volume or 0.7 })
	if down then AudioController.PlayAt("Break", center, { Speed = 1.1, Volume = (D.Volume or 0.7) * 0.6 }) end
	if model:GetAttribute("Owner") == Players.LocalPlayer.UserId then Haptic.Play("PlaceLockSmall") end
end

local function stepDecks()
	local now = os.clock()
	for i = #decking, 1, -1 do
		local a = decking[i]
		local u = math.clamp((now - a.T0) / DECK_TIME, 0, 1)
		local s = a.K + (1 - a.K) * easeOutBack(u, D.Overshoot or 1.4) -- old height -> new, a little past it, back
		for _, p in ipairs(a.Parts) do
			local h = p.Home
			local y = a.Floor + (h.Position.Y - a.Floor) * s
			p.Clone.CFrame = CFrame.new(h.Position.X, y, h.Position.Z) * h.Rotation
			if p.Axis then
				local sz = p.Size
				p.Clone.Size = p.Axis == 2 and Vector3.new(sz.X, sz.Y * s, sz.Z)
					or p.Axis == 1 and Vector3.new(sz.X * s, sz.Y, sz.Z) or Vector3.new(sz.X, sz.Y, sz.Z * s)
			end
		end
		if u >= 1 then
			for _, r in ipairs(a.Real) do
				if r.Parent then r.LocalTransparencyModifier = 0 end
			end
			a.Model:Destroy()
			table.remove(decking, i)
		end
	end
end

local function watch(model)
	if not model:IsA("Model") then return end
	model:GetAttributeChangedSignal("CellFell"):Connect(function() onFell(model) end)
	seen[model] = model:GetAttribute("CellFell") -- already fallen rooms stream in as rubble, no crumble
	if model:GetAttribute("Fortress") then
		model.ChildAdded:Connect(function(ch)
			if ch:IsA("Folder") and string.match(ch.Name, "^Cell_%d+$") and ch:GetAttribute("DeckAt") then
				task.defer(function()
					local ok, err = pcall(deckChange, model, ch)
					if not ok then warn("[FortressFx] " .. tostring(err)) end
				end)
			end
		end)
	end
end

local function step()
	local now = os.clock()
	for i = #active, 1, -1 do
		local a = active[i]
		local t = now - a.T0
		for _, p in ipairs(a.Parts) do
			local tt = math.max(0, t - p.Delay)
			local pos = p.Start.Position + p.Vel * tt + Vector3.new(0, -0.5 * GRAVITY * tt * tt, 0)
			if pos.Y < p.Floor then pos = Vector3.new(pos.X, p.Floor, pos.Z) end
			local rot = CFrame.fromAxisAngle(p.Axis, p.Spin * tt)
			p.Clone.CFrame = CFrame.new(pos) * rot * (p.Start - p.Start.Position)
			local fade = math.clamp((tt - TIME * 0.55) / (TIME * 0.45), 0, 1)
			p.Clone.Transparency = p.T + (1 - p.T) * fade
		end
		if t > TIME + 0.3 then
			a.Model:Destroy()
			table.remove(active, i)
		end
	end
end

function FortressFx:Start()
	local placed = workspace:WaitForChild("Placed")
	for _, m in ipairs(placed:GetChildren()) do watch(m) end
	placed.ChildAdded:Connect(watch)
	RunService.Heartbeat:Connect(function()
		if #active > 0 then step() end
		if #decking > 0 then
			local ok, err = pcall(stepDecks)
			if not ok then
				warn("[FortressFx] " .. tostring(err))
				for _, a in ipairs(decking) do
					for _, r in ipairs(a.Real) do
						if r.Parent then r.LocalTransparencyModifier = 0 end
					end
					a.Model:Destroy()
				end
				table.clear(decking)
			end
		end
	end)
end

return FortressFx
