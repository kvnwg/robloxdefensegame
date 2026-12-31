-- PlaceAssemblyController: a newly placed turret or structure builds itself (user request 2026-12-14: "when turrets
-- are placed down, there should be an animation for it being placed, for example an assembling animation ...
-- haptics and small screenshakes alongside satisfying sound effects").
--   The real model stays where the server put it but is hidden for this client (LocalTransparencyModifier, its
--   emitters and lights off) while a local clone of it assembles:
--     1. its pieces fly in from an exploded view, bottom first, and snap home (ease-out-back),
--     2. a turret's Head drops on from above, spinning down,
--     3. lock-in: clunk, haptic thump, small camera shake (dust and the tier flash come from PolishFx / TierVfx),
--     4. the clone dips and springs back, then the real model shows again.
--   Your own placements: ratchet, a tick per piece with rising pitch, servo whir, clunk (2D), haptics, shake.
--   Other players' placements: the same animation with quieter 3D sounds only.
--   PlaceAssemblyController.LockDelay(model) = seconds until the lock-in (0 when not assembling);
--   PlaceAssemblyController.Busy(model) = true until the real model shows again.
-- Tunables: Data.Fx.Assemble; sounds Data.Audio Assemble*; haptics Data.Haptics PlaceTick / PlaceLock*.
-- Falling stacks (2026-12-15): a piece the server rebuilt lower down after what held it up was lost carries FallDrop
-- (studs) and FallAt (server time). Instead of assembling, a copy drops from where it was under gravity
-- (GameConfig.Placement.Fall), lands with a thud, a dip and (yours) a haptic thump and a small shake; LockDelay is
-- the landing, so the dust and the tier flash happen on impact.
-- Fortress stacking (2026-12-16): a turret on a fortress room that was cut down to the deck or grew back is mounted
-- again at the new height: it slides down (FallDrop > 0, the same drop) or up (FallDrop < 0: eases up, no thud).
-- Parts added to a model while its copy animates (a fortress room built again) stay hidden until it shows again.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(RS.Shared.Data.Fx)
local GameConfig = require(RS.Shared.Data.GameConfig)
local Rarities = require(RS.Shared.Data.Rarities)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local AudioController = require(script.Parent.AudioController)
local CameraShake = require(script.Parent.CameraShakeController)
local Haptic = require(script.Parent.HapticController)

local CFG = Fx.Assemble
local FALL = (GameConfig.Placement and GameConfig.Placement.Fall) or {}
local player = Players.LocalPlayer
local rng = Random.new()
local V3, CF = Vector3.new, CFrame.new

local PlaceAssemblyController = {}

local lockAt = {} -- [real model] = os.clock() of the lock-in
local doneAt = {} -- [real model] = os.clock() when the real model shows again
local running = {} -- list of assemblies
local fxRoot

-- (WeldConstraint: the copy's parts are all anchored and fly in one by one; an axe arch's blade is welded to its root)
local STRIP = { "ParticleEmitter", "Light", "Fire", "Smoke", "Sparkles", "Beam", "Trail", "BillboardGui", "SurfaceGui",
	"Highlight", "Sound", "LuaSourceContainer", "ProximityPrompt", "ClickDetector", "WeldConstraint" }
local TOGGLE = { "ParticleEmitter", "Light", "Fire", "Smoke", "Sparkles", "Beam", "Trail" }

local function isAny(inst, list)
	for _, c in ipairs(list) do
		if inst:IsA(c) then return true end
	end
	return false
end

local function root()
	if fxRoot and fxRoot.Parent then return fxRoot end
	fxRoot = Instance.new("Folder")
	fxRoot.Name = "AssemblyFx"
	fxRoot.Parent = workspace
	return fxRoot
end

function PlaceAssemblyController.LockDelay(model)
	local t = lockAt[model]
	return t and math.max(0, t - os.clock()) or 0
end

function PlaceAssemblyController.Busy(model)
	local t = doneAt[model]
	return t ~= nil and os.clock() < t + 0.5
end

local function easeOutBack(u, s)
	u -= 1
	return 1 + u * u * ((s + 1) * u + s)
end
local function easeOutCubic(u) return 1 - (1 - u) ^ 3 end
local function lerp(a, b, t) return a + (b - a) * t end

local function tierOrder(model)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId") or "")
	local r = item and Rarities.ById[item.Rarity]
	return (r and r.Order) or 1
end

-- the timeline only depends on category and tier, so the lock time is known before any geometry is read
local function timeline(isTurret, order)
	local C = isTurret and CFG.Turret or CFG.Structure
	local spread = C.Spread + C.SpreadPerTier * (order - 1)
	local baseEnd = spread + C.Jitter + C.Flight
	if isTurret then
		local headStart = math.max(0.05, baseEnd - C.HeadTime * 0.5 - C.HeadLead)
		local lock = headStart + C.HeadTime
		return { C = C, Spread = spread, BaseEnd = baseEnd, HeadStart = headStart, Lock = lock, Done = lock + C.Settle }
	end
	return { C = C, Spread = spread, BaseEnd = baseEnd, Lock = baseEnd, Done = baseEnd + C.Settle }
end

local function setHidden(model, hidden, saved)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		elseif isAny(d, TOGGLE) then
			if hidden then
				saved[d] = d.Enabled
				d.Enabled = false
			elseif saved[d] ~= nil then
				d.Enabled = saved[d]
			end
		end
	end
end

-- parts added to the real model while its copy animates stay hidden too (finish shows everything again)
local function hideAdded(a)
	a.Added = a.Model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
		elseif isAny(d, TOGGLE) then
			a.Saved[d] = d.Enabled
			d.Enabled = false
		end
	end)
end

local function makeClone(model)
	local ok, c = pcall(model.Clone, model)
	if not ok or not c then return nil end
	for _, d in ipairs(c:GetDescendants()) do
		if isAny(d, STRIP) then
			d:Destroy()
		else
			for _, tag in ipairs(d:GetTags()) do d:RemoveTag(tag) end
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
	end
	for _, tag in ipairs(c:GetTags()) do c:RemoveTag(tag) end
	for k in pairs(c:GetAttributes()) do c:SetAttribute(k, nil) end
	c.Name = "Assembling"
	return c
end

local function soundAt(a, name, opts)
	if a.Own then
		AudioController.Play(name, opts)
	else
		opts = table.clone(opts or {})
		opts.Volume = (opts.Volume or 1) * CFG.OthersVolume
		AudioController.PlayAt(name, a.Center, opts)
	end
end

local function finish(a)
	a.Finished = true
	if a.Added then a.Added:Disconnect() end
	if a.Clone then a.Clone:Destroy() end
	if a.Model.Parent then setHidden(a.Model, false, a.Saved) end
	lockAt[a.Model] = nil
	task.delay(0.6, function()
		if doneAt[a.Model] and os.clock() >= doneAt[a.Model] then doneAt[a.Model] = nil end
	end)
end

-- the tier layers of Fx.Assemble StartLayers / LockLayers (rarer = more extreme)
local function playLayers(a, layers)
	local Audio = require(RS.Shared.Data.Audio)
	for _, L in ipairs(layers or {}) do
		if a.Order >= L.At and (a.IsTurret or L.Structures) then
			local f2 = math.clamp((a.Order - L.At) / math.max(1, 10 - L.At), 0, 1)
			local function val(v) return type(v) == "table" and lerp(v[1], v[2], f2) or v end
			local opts = { Volume = val(L.Volume or 1), Speed = L.Speed and val(L.Speed) or nil }
			local function go()
				if a.Model.Parent == nil then return end
				if L.Tier then
					local r = Rarities.List[a.Order]
					local name = r and (Audio.Tiers or {})[r.Id]
					if a.Own and r then
						AudioController.PlayTier(r.Id, { Volume = opts.Volume, NoDuck = a.Order < 7 })
					elseif name then
						soundAt(a, name, opts)
					end
				else
					soundAt(a, L.Sound, opts)
				end
			end
			if L.Delay then task.delay(L.Delay, go) else go() end
		end
	end
end

local function onLock(a)
	a.Locked = true
	playLayers(a, CFG.LockLayers)
	local f = (a.Order - 1) / 9
	if a.Own then
		AudioController.Play("AssembleLock", { Speed = a.IsTurret and lerp(1.05, 0.78, f) or 1.12 })
		Haptic.Play((a.IsTurret and a.Order >= 4) and "PlaceLock" or "PlaceLockSmall")
		CameraShake.Shake(lerp(a.TL.C.Shake[1], a.TL.C.Shake[2], f), a.TL.C.ShakeTime)
	else
		soundAt(a, "AssembleLock", { Speed = a.IsTurret and lerp(1.05, 0.78, f) or 1.12 })
	end
end

local function start(model, own)
	local isTurret = model:GetAttribute("Category") == "Turret"
	local order = tierOrder(model)
	local TL = timeline(isTurret, order)
	local C = TL.C
	local hb = model.PrimaryPart
	if not hb then return false end
	local clone = makeClone(model)
	if not clone then return false end

	local cf0, size = model:GetBoundingBox()
	local bottom = cf0.Position.Y - size.Y / 2
	local S = math.clamp(math.max(hb.Size.X, hb.Size.Z) / 4, 0.6, 3)
	local center = hb.Position

	local headModel = isTurret and clone:FindFirstChild("Head")
	local headPivot = headModel and headModel.PrimaryPart and headModel.PrimaryPart.CFrame
	if not headPivot then headModel = nil end

	local a = {
		Model = model, Clone = clone, Own = own, IsTurret = isTurret, Order = order, TL = TL, S = S,
		Center = center, Start = os.clock(), Saved = {},
		Base = {}, Head = {}, Parts = {}, Homes = {}, Ticks = 0, TickTotal = 0,
	}
	local minTick = CFG.MinTickVolume * S * S * S
	for _, p in ipairs(clone:GetDescendants()) do
		if p:IsA("BasePart") then
			local home = p.CFrame
			local orig = p.Transparency
			local inHead = headModel and p:IsDescendantOf(headModel)
			table.insert(a.Parts, p)
			table.insert(a.Homes, home)
			if orig >= 0.99 then
				-- invisible helpers (hitbox, pivots) just stay home
				a.Parts[#a.Parts] = nil
				a.Homes[#a.Homes] = nil
			elseif inHead then
				table.insert(a.Head, { Part = p, Rel = headPivot:ToObjectSpace(home), Orig = orig, Index = #a.Parts })
				p.Transparency = 1
			else
				local pos = home.Position
				local h = math.clamp((pos.Y - bottom) / math.max(size.Y, 0.1), 0, 1)
				local out = V3(pos.X - center.X, 0, pos.Z - center.Z)
				if out.Magnitude < 0.25 then
					local ang = rng:NextNumber() * math.pi * 2
					out = V3(math.cos(ang), 0, math.sin(ang))
				end
				out = out.Unit
				local startPos = pos + out * lerp(C.Explode[1], C.Explode[2], rng:NextNumber()) * S
					+ V3(0, lerp(C.Lift[1], C.Lift[2], h * 0.6 + rng:NextNumber() * 0.4) * S, 0)
				local rot = home - home.Position
				local spin = CFrame.Angles(rng:NextNumber(-C.Spin, C.Spin), rng:NextNumber(-C.Spin, C.Spin) * 1.3, rng:NextNumber(-C.Spin, C.Spin))
				local v = p.Size.X * p.Size.Y * p.Size.Z
				local tick = v >= minTick
				if tick then a.TickTotal += 1 end
				table.insert(a.Base, {
					Part = p, Index = #a.Parts, HomePos = pos, HomeRot = rot, StartPos = startPos, StartRot = rot * spin,
					T0 = h * TL.Spread + rng:NextNumber() * C.Jitter, Orig = orig, Tick = tick, Landed = false,
				})
				p.Transparency = 1
				p.CFrame = CF(startPos) * rot * spin
			end
		end
	end
	a.HeadPivot = headPivot

	setHidden(model, true, a.Saved)
	hideAdded(a)
	clone.Parent = root()
	lockAt[model] = a.Start + TL.Lock
	doneAt[model] = a.Start + TL.Done
	table.insert(running, a)
	if own then
		AudioController.Play("AssembleStart")
	end
	playLayers(a, CFG.StartLayers)
	return true
end

local function step(a, now)
	if not a.Model.Parent then
		finish(a)
		return
	end
	local t = now - a.Start
	local TL, C, S = a.TL, a.TL.C, a.S
	local cfs = table.create(#a.Parts)
	for i, home in ipairs(a.Homes) do cfs[i] = home end

	-- settle dip after the lock (applies to everything)
	local dip = 0
	if t >= TL.Lock then
		local v = math.clamp((t - TL.Lock) / C.Settle, 0, 1)
		dip = -C.SettleDip * S * math.sin(v * math.pi * 1.5) * (1 - v) ^ 1.5
	end
	local dipCF = CF(0, dip, 0)

	for _, b in ipairs(a.Base) do
		local u = math.clamp((t - b.T0) / C.Flight, 0, 1)
		if u >= 1 then
			cfs[b.Index] = dipCF * CF(b.HomePos) * b.HomeRot
			if not b.Landed then
				b.Landed = true
				b.Part.Transparency = b.Orig
				if b.Tick and a.Own then
					a.Ticks += 1
					local prog = a.TickTotal > 0 and a.Ticks / a.TickTotal or 1
					AudioController.Play("AssembleTick", { Speed = lerp(CFG.TickSpeed[1], CFG.TickSpeed[2], prog) })
					Haptic.Play("PlaceTick")
				end
			end
		else
			local e = easeOutBack(u, C.Overshoot)
			local pos = b.StartPos:Lerp(b.HomePos, e)
			local rot = b.StartRot:Lerp(b.HomeRot, easeOutCubic(u))
			cfs[b.Index] = CF(pos) * rot
			if u > 0 then
				b.Part.Transparency = b.Orig + (1 - b.Orig) * (1 - math.min(1, u / CFG.FadeIn))
			end
		end
	end

	if a.HeadPivot and #a.Head > 0 then
		local u = math.clamp((t - TL.HeadStart) / C.HeadTime, 0, 1)
		if u > 0 and not a.HeadStarted then
			a.HeadStarted = true
			soundAt(a, "AssembleWhir")
		end
		local fall = 1 - u * u
		local spin = math.rad(C.HeadSpin) * (1 - u) ^ 2
		local pivotNow = dipCF * CF(0, C.HeadDrop * S * fall, 0) * a.HeadPivot * CFrame.Angles(0, spin, 0)
		local fade = 1 - math.min(1, u / 0.3)
		for _, h in ipairs(a.Head) do
			cfs[h.Index] = pivotNow * h.Rel
			if u > 0 and not h.Shown then
				h.Part.Transparency = h.Orig + (1 - h.Orig) * fade
				if fade <= 0 then h.Shown = true end
			end
		end
	end

	workspace:BulkMoveTo(a.Parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)

	if not a.Locked and t >= TL.Lock then
		onLock(a)
	end
	if t >= TL.Done then
		finish(a)
	end
end

local function fallback(model, own)
	if own then
		AudioController.Play("Place")
		Haptic.Play("PlaceLockSmall")
	end
end

---------------------------------------------------------------- falling stacks
local RISE_SECONDS = 0.32 -- a turret carried up by a fortress room growing back

local function startFall(model, own, drop, at)
	if not model.PrimaryPart then return false end
	local clone = makeClone(model)
	if not clone then return false end
	local g = FALL.Gravity or 110
	local rise = drop < 0
	local tFall = rise and RISE_SECONDS or math.sqrt(2 * drop / g)
	-- catch up a little with the server (the copy appears a moment after the server moved it)
	local late = math.clamp(workspace:GetServerTimeNow() - (at or 0), 0, tFall * 0.5)
	local a = {
		Kind = "Fall", Model = model, Clone = clone, Own = own, Center = model.PrimaryPart.Position, Saved = {},
		Start = os.clock() - late, Drop = drop, G = g, TFall = tFall, Settle = rise and 0 or (FALL.SettleSeconds or 0.3),
		Pivot = clone:GetPivot(), Order = tierOrder(model), IsTurret = model:GetAttribute("Category") == "Turret",
		Foundation = {}, Rise = rise,
	}
	for _, p in ipairs(clone:GetDescendants()) do
		if p:IsA("BasePart") and p.Name == "Foundation" then -- the foundation is poured where it lands
			a.Foundation[p] = p.Transparency
			p.Transparency = 1
		end
	end
	clone:PivotTo(a.Pivot + V3(0, drop, 0))
	setHidden(model, true, a.Saved)
	hideAdded(a)
	clone.Parent = root()
	lockAt[model] = a.Start + tFall
	doneAt[model] = a.Start + tFall + a.Settle
	table.insert(running, a)
	return true
end

local function onFallLand(a)
	a.Locked = true
	for p, tr in pairs(a.Foundation) do p.Transparency = tr end
	local heavy = math.clamp(a.Drop / 12, 0, 1)
	local speed = lerp(1.1, 0.72, heavy)
	if a.Own then
		AudioController.Play("AssembleLock", { Speed = speed })
		AudioController.Play("Place")
		Haptic.Play(heavy > 0.4 and "PlaceLock" or "PlaceLockSmall")
		local C = CFG.Structure
		CameraShake.Shake(lerp(C.Shake[1], C.Shake[2], heavy), C.ShakeTime)
	else
		soundAt(a, "AssembleLock", { Speed = speed })
		soundAt(a, "Place")
	end
end

local function stepFall(a, now)
	if not a.Model.Parent then
		finish(a)
		return
	end
	local t = now - a.Start
	local y
	if a.Rise then
		-- carried up: eases from below to its spot, a soft clunk at the top
		local u = math.clamp(t / a.TFall, 0, 1)
		y = a.Drop * (1 - easeOutBack(u, 1.2))
		if u >= 1 and not a.Locked then
			a.Locked = true
			soundAt(a, "AssembleLock", { Speed = 1.25, Volume = 0.6 })
		end
	elseif t < a.TFall then
		y = a.Drop - 0.5 * a.G * t * t
	else
		if not a.Locked then onFallLand(a) end
		local v = math.clamp((t - a.TFall) / a.Settle, 0, 1)
		local dip = math.min(0.6, a.Drop * (FALL.Squash or 0.12))
		y = -dip * math.sin(v * math.pi) * (1 - v)
	end
	a.Clone:PivotTo(a.Pivot + V3(0, y, 0))
	if t >= a.TFall + a.Settle then finish(a) end
end

function PlaceAssemblyController:Start()
	if not CFG or CFG.Enabled == false then
		-- keep the plain place sound
		task.spawn(function()
			local placed = workspace:WaitForChild("Placed", math.huge)
			local seen = {}
			for _, m in ipairs(placed:GetChildren()) do seen[m:GetAttribute("PlacedId") or m] = true end
			placed.ChildAdded:Connect(function(m)
				if m:GetAttribute("CastleId") then return end -- (a part of the castle: CastleGhost.Land)
				local id = m:GetAttribute("PlacedId") or m
				if seen[id] then return end
				seen[id] = true
				fallback(m, m:GetAttribute("Owner") == player.UserId)
			end)
		end)
		return
	end
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed", math.huge)
		local seen = {}
		for _, m in ipairs(placed:GetChildren()) do
			seen[m:GetAttribute("PlacedId") or m] = true
		end
		local readyAt = os.clock() + CFG.ReadyDelay
		placed.ChildAdded:Connect(function(m)
			if m:GetAttribute("CastleId") then return end -- (a part of the castle: CastleGhost.Land)
			local id = m:GetAttribute("PlacedId") or m
			if seen[id] then return end -- streamed back in
			seen[id] = true
			if not m:IsA("Model") then return end
			local own = m:GetAttribute("Owner") == player.UserId
			if os.clock() < readyAt then return end
			local cam = workspace.CurrentCamera
			local pv = m.PrimaryPart and m.PrimaryPart.Position
			local near = cam and pv and (pv - cam.CFrame.Position).Magnitude <= CFG.Radius
			local drop = m:GetAttribute("FallDrop")
			if drop then
				-- a stacked piece that lost its support, rebuilt where it lands: drop it instead of assembling it
				if near and workspace:GetServerTimeNow() - (m:GetAttribute("FallAt") or 0) < 1.5 then
					local ok, started = pcall(startFall, m, own, drop, m:GetAttribute("FallAt"))
					if not ok or not started then
						lockAt[m], doneAt[m] = nil, nil
						if m.Parent then pcall(setHidden, m, false, {}) end
						if not ok then warn("[PlaceAssembly] " .. tostring(started)) end
					end
				end
				return
			end
			if not near or #running >= CFG.MaxConcurrent then
				fallback(m, own)
				return
			end
			local ok, started = pcall(start, m, own)
			if not ok or not started then
				lockAt[m], doneAt[m] = nil, nil
				if m.Parent then pcall(setHidden, m, false, {}) end
				if not ok then warn("[PlaceAssembly] " .. tostring(started)) end
				fallback(m, own)
			end
		end)
		placed.ChildRemoved:Connect(function(m)
			lockAt[m], doneAt[m] = nil, nil
		end)
	end)

	RunService.RenderStepped:Connect(function()
		if #running == 0 then return end
		local now = os.clock()
		local i = 1
		while i <= #running do
			local a = running[i]
			local ok, err = pcall(a.Kind == "Fall" and stepFall or step, a, now)
			if not ok then
				warn("[PlaceAssembly] " .. tostring(err))
				pcall(finish, a)
			end
			if a.Finished then
				table.remove(running, i)
			else
				i += 1
			end
		end
	end)
end

return PlaceAssemblyController
