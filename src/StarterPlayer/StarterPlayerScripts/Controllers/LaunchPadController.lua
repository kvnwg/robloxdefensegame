-- LaunchPadController: launch pads throw you onto rooftops (Data.Gadgets.LaunchPad; the creative structures the user
-- asked for on 2026-12-16, "i just need u to come up with more creative ideas thatn just blocks of buildings u know?").
--   * Step onto a pad (anyone's) and you fly in a high arc onto the nearest free roof or deck in the cone its arrows
--     point along, within its Range: rooms' roofs, fortress rooms' roofs, platform decks. With none in reach you land
--     GroundFrac x Range ahead on open ground. Util.LaunchPadMath picks the spot and the arc (the same function the
--     previews and the tests use). This client flies your character along it (your character is yours to move): a
--     LinearVelocity carries it to where the arc is at the end of each physics frame, and the last frame sets it down
--     on the spot. It lets go early when something knocks you more than OffPlan off the arc.
--   * The server hears about it (Remotes.LaunchPad: the pad, Roof or Ground, distance, rise): it checks you stood by
--     the pad, ignores reports faster than any flight (spam), prints the launch in Studio and makes every other client
--     see the pad spring.
--   * A dotted arc shows where a pad would throw you while you stand within Preview.Near of it, and while you place or
--     move one (BuildController.Preview); a ring marks the landing spot (gold: a roof, white: the ground).
--   * No launch while placing, sitting, manning a turret (player attribute Manning), dead or anchored. No cooldown
--     (user request 2026-12-17, "anyone who steps on it getse launched, no cool down"; it was 0.9 s after you land):
--     land on a pad, or walk back onto one, and it throws you at once. Only a flight knocked off its arc waits
--     BlockedRetry before the pad under you throws you again, so a blocked arc can't bounce you every frame.
-- What counts as in the way: terrain and every placed thing's hitbox (the only parts of a placed model that raycasts
-- see), as a character-sized box swept along the arc; for a fortress, its rooms as boxes (its own hitbox is one big box).
-- A landing spot needs room to stand: no placed thing (a mounted turret, a stacked piece) in a character-sized box on it.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Gadgets = require(RS.Shared.Data.Gadgets)
local LaunchPadMath = require(RS.Shared.Util.LaunchPadMath)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)
local Haptic = require(script.Parent.HapticController)
local CameraShake = require(script.Parent.CameraShakeController)
local StructureFx = require(script.Parent.StructureFxController)
local BuildController = require(script.Parent.BuildController)

local PAD = Gadgets.LaunchPad
local PV = PAD.Preview
local V3 = Vector3.new
local player = Players.LocalPlayer

local LaunchPadController = {}

local BODY = V3(1.8, 4, 1.8) -- the box swept along the arc: a character from FEET_CLEAR studs above its feet up
local FEET_CLEAR = 0.8
-- the box's centre below the root, for the avatar being planned for (plan sets it from its root height). It was a
-- fixed 0.2, right for a root 3 studs up; a smaller avatar (root 2.2 up) put the box's bottom below its feet, so the
-- surface it lands on blocked every arc and no pad threw it (Studio check 2026-12-17)
local bodyDrop = 3 - (FEET_CLEAR + BODY.Y / 2)
local STAND = V3(2.6, 5.4, 2.6) -- room to stand on a landing spot
local PARAPET = 1.6 -- a fortress room's battlements, parapets and crowns stand this far over its roof
local ON_PAD_MARGIN = 0.4 -- the root must be this far inside the pad's edge
local NOWHERE_RETRY = 1 -- seconds before a pad with nowhere to throw you tries again

local pads = {} -- [model] = true: the placed launch pads
local flight = nil -- the launch in progress
local readyAt = 0 -- os.clock() from which you can be launched again
local remote = nil

---------------------------------------------------------------- where you can land

local function placedFolder()
	return workspace:FindFirstChild("Placed")
end

-- the pad as LaunchPadMath wants it: its top centre (LookVector = its arrows) and its item's numbers
local function padSpec(item, hbCF: CFrame, size: Vector3)
	local P = item.Pad
	return {
		CF = hbCF * CFrame.new(0, size.Y / 2, 0),
		Range = P.Range, MaxRise = P.MaxRise, Gravity = P.Gravity,
		MinRange = PAD.MinRange, MaxDrop = PAD.MaxDrop, ConeDeg = PAD.ConeDeg, EdgeMargin = PAD.EdgeMargin,
		Lift = PAD.Lift, Samples = PAD.Samples, GroundFrac = PAD.GroundFrac, MaxTargets = PAD.MaxTargets,
	}
end

local function addTop(out, p, model, fort)
	if not (p and p:IsA("BasePart") and p.CanCollide and p.Transparency < 1) then return end
	local cf = p.CFrame
	if cf.UpVector.Y < 0.99 then return end -- (rooms and decks stand upright, turned about Y)
	table.insert(out, { CF = cf * CFrame.new(0, p.Size.Y / 2, 0), HX = p.Size.X / 2, HZ = p.Size.Z / 2, Model = model, Part = p, Fort = fort })
end

-- the walkable tops near center: rooms' roofs, fortress rooms' roofs (standing ones), platform decks
local function surfacesNear(center: Vector3, reach: number)
	local out = {}
	local placed = placedFolder()
	if not placed then return out end
	for _, m in ipairs(placed:GetChildren()) do
		local hb = m:IsA("Model") and m.PrimaryPart
		if hb and m:GetAttribute("Category") == "Structure"
			and V3(hb.Position.X - center.X, 0, hb.Position.Z - center.Z).Magnitude <= reach + hb.Size.Magnitude / 2 then
			if m:GetAttribute("Fortress") then
				local fort = { Model = m, Cells = {}, Bottom = hb.Position.Y - hb.Size.Y / 2 }
				for _, c in ipairs(m:GetChildren()) do
					if c:IsA("Folder") and string.sub(c.Name, 1, 5) == "Cell_" then
						local roof = c:FindFirstChild("Roof")
						if roof and roof:IsA("BasePart") and roof.CanCollide and roof.Transparency < 1 then
							table.insert(fort.Cells, roof)
							addTop(out, roof, m, fort)
						end
					end
				end
			else
				local kind = m:GetAttribute("Kind")
				if kind == "Room" then
					addTop(out, m:FindFirstChild("Roof"), m, nil)
				elseif kind == "Platform" then
					addTop(out, m:FindFirstChild("Deck"), m, nil)
				end
			end
		end
	end
	return out
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include

-- room to stand at point (on the surface of model): no other placed thing's hitbox in a character-sized box on it
local function roomToStand(point: Vector3, model): boolean
	local placed = placedFolder()
	if not placed then return true end
	overlap.FilterDescendantsInstances = { placed }
	local box = CFrame.new(point + V3(0, STAND.Y / 2 + 0.3, 0))
	for _, p in ipairs(workspace:GetPartBoundsInBox(box, STAND, overlap)) do
		if not (model and p:IsDescendantOf(model)) then return false end
	end
	return true
end

local downParams = RaycastParams.new()
downParams.FilterType = Enum.RaycastFilterType.Include

-- open ground at (x, z): the terrain's height, or nil (a placed thing or water there, or no room to stand)
local function groundAt(x: number, z: number, fromY: number): number?
	local placed = placedFolder()
	downParams.FilterDescendantsInstances = placed and { workspace.Terrain, placed } or { workspace.Terrain }
	local hit = workspace:Raycast(V3(x, fromY + 60, z), V3(0, -200, 0), downParams)
	if not hit or hit.Instance ~= workspace.Terrain or hit.Material == Enum.Material.Water then return nil end
	if not roomToStand(hit.Position, nil) then return nil end
	return hit.Position.Y
end

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include
local NONE = {}
local castSkip = NONE -- the fortress the cast list leaves out (NONE: build the list again)

-- is a root at p (the body box around it) inside this fortress room, from the fortress's bottom up to its roof + extra?
local function inRoom(roof, bottom: number, extra: number, p: Vector3): boolean
	local lp = roof.CFrame:PointToObjectSpace(p)
	if math.abs(lp.X) > roof.Size.X / 2 + 0.3 + BODY.X / 2 or math.abs(lp.Z) > roof.Size.Z / 2 + 0.3 + BODY.Z / 2 then return false end
	local top = roof.Position.Y + roof.Size.Y / 2 + extra
	return p.Y > bottom - (BODY.Y / 2 - bodyDrop) and p.Y < top + BODY.Y / 2 + bodyDrop
end

-- a piece of the root's path from a to b hits something (surface = the roof it lands on, nil for the ground)
local function blocked(a: Vector3, b: Vector3, surface): boolean
	local fort = surface and surface.Fort
	local skip = fort and fort.Model or nil
	if castSkip ~= skip then
		local list = { workspace.Terrain }
		local placed = placedFolder()
		if placed then
			for _, m in ipairs(placed:GetChildren()) do
				if m ~= skip then table.insert(list, m) end
			end
		end
		castParams.FilterDescendantsInstances = list
		castSkip = skip
	end
	local d = b - a
	if d.Magnitude < 1e-3 then return false end
	if workspace:Blockcast(CFrame.new(a - V3(0, bodyDrop, 0)), BODY, d, castParams) then return true end
	if fort then -- its hitbox is one big box: test its rooms instead (towers and the keep stand taller)
		local steps = math.max(1, math.ceil(d.Magnitude))
		for k = 1, steps do
			local p = a + d * (k / steps)
			for _, roof in ipairs(fort.Cells) do
				if inRoom(roof, fort.Bottom, roof == surface.Part and 0 or PARAPET, p) then return true end
			end
		end
	end
	return false
end

-- the flight from a pad (item, its hitbox CFrame and size) for a root at start, rootH above the feet; nil: nowhere
local function plan(item, hbCF: CFrame, size: Vector3, start: Vector3, rootH: number)
	if not (item and item.Pad) then return nil end
	castSkip = NONE
	bodyDrop = rootH - (FEET_CLEAR + BODY.Y / 2)
	local spec = padSpec(item, hbCF, size)
	local topY = spec.CF.Y
	return LaunchPadMath.Plan(spec, surfacesNear(spec.CF.Position, spec.Range), {
		Start = start, RootHeight = rootH, Blocked = blocked,
		SpotOk = function(p, s) return roomToStand(p, s.Model) end,
		Ground = function(x, z) return groundAt(x, z, topY) end,
	})
end
LaunchPadController.Plan = plan

---------------------------------------------------------------- the flight

local function rootHeightOf(hum: Humanoid, hrp: BasePart): number
	if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
	return hum.HipHeight + hrp.Size.Y / 2
end

local function endFlight(arrived: boolean)
	local f = flight
	if not f then return end
	flight = nil
	f.Lv:Destroy()
	f.Att:Destroy()
	readyAt = os.clock() + (arrived and (PAD.Cooldown or 0) or (PAD.BlockedRetry or 0.5))
	if arrived and f.Hrp.Parent then
		f.Hrp.AssemblyLinearVelocity = V3(0, -4, 0) -- set down: no slide off the roof
		AudioController.Play("PadLand")
		Haptic.Play("PlaceLockSmall")
		CameraShake.Shake(0.18, 0.15)
	end
end

-- each physics frame: be where the arc is at the end of it (the last frame: exactly on the spot)
local function stepFlight(dt: number)
	local f = flight
	if not f then return end
	if not f.Hrp.Parent or f.Hum.Health <= 0 or f.Hrp.Anchored then
		endFlight(false)
		return
	end
	local arc = f.Arc
	local t = f.T -- (the arc's clock runs on physics time)
	local pos = f.Hrp.Position
	if (LaunchPadMath.At(arc, math.min(t, arc.T)) - pos).Magnitude > (PAD.OffPlan or 7) then
		endFlight(false) -- knocked off it: fall from here
		return
	end
	if f.Final then
		endFlight(true)
		return
	end
	dt = math.max(dt, 1 / 240)
	local tn = t + dt
	f.T = tn
	local v
	if tn >= arc.T then
		v = (arc.P1 - pos) / dt
		f.Final = true
	else
		v = (LaunchPadMath.At(arc, tn) - pos) / dt
	end
	-- never faster than the arc itself (and a margin): pressed against something that wasn't there when it was planned
	-- (a character, a big monster), it pushes no harder than a jump until it is OffPlan off the arc and lets go
	local cap = LaunchPadMath.VelocityAt(arc, math.min(tn, arc.T)).Magnitude * 1.25 + 10
	if v.Magnitude > cap then v = v.Unit * cap end
	f.Lv.VectorVelocity = v
end

local function launch(model, hb: BasePart, hum: Humanoid, hrp: BasePart)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId"))
	local arc = plan(item, hb.CFrame, hb.Size, hrp.Position, rootHeightOf(hum, hrp))
	if not arc then
		readyAt = os.clock() + NOWHERE_RETRY
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "LaunchPad"
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Name = "LaunchPad"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge
	lv.VectorVelocity = arc.V0
	lv.Parent = hrp
	flight = { Arc = arc, T = 0, Lv = lv, Att = att, Hrp = hrp, Hum = hum, Pad = model }
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	StructureFx.PadPop(model)
	AudioController.Play("PadLaunch")
	AudioController.PlayAt("PadSpring", hb.Position)
	Haptic.Play("PlaceLock")
	CameraShake.Shake(0.25, 0.2)
	if remote then
		local d = arc.P1 - arc.P0
		remote:FireServer(model:GetAttribute("PlacedId"), arc.Kind, V3(d.X, 0, d.Z).Magnitude, d.Y)
	end
end

-- the pad under the local character's root, if it stands on one
local function padUnder(hrp: BasePart, rootH: number)
	local pos = hrp.Position
	for m in pairs(pads) do
		local hb = m.Parent and m.PrimaryPart
		if hb then
			local lp = hb.CFrame:PointToObjectSpace(pos)
			local half = hb.Size / 2
			local above = lp.Y - half.Y
			if math.abs(lp.X) <= half.X - ON_PAD_MARGIN and math.abs(lp.Z) <= half.Z - ON_PAD_MARGIN
				and above >= rootH - 1.2 and above <= rootH + 1.5 then
				return m, hb
			end
		end
	end
	return nil
end

local function canLaunch(hum: Humanoid?, hrp: BasePart?): boolean
	return hum ~= nil and hrp ~= nil and hum.Health > 0 and not hum.Sit and not hrp.Anchored
		and player:GetAttribute("Manning") == nil and not BuildController.IsBuilding()
end

---------------------------------------------------------------- the dotted arc

local preview = { Dots = {}, Arc = nil, RootH = 3, Kind = nil, Key = nil, NextAt = 0 }
local GOLD = UIKit.T.Color.Gold
local PALE = Color3.fromRGB(226, 240, 255)

local function previewParts()
	if preview.Folder and preview.Folder.Parent then return end
	local f = Instance.new("Folder")
	f.Name = "LaunchPadPreview"
	f.Parent = workspace
	preview.Folder = f
	table.clear(preview.Dots)
	for _ = 1, PV.Dots do
		local p = Instance.new("Part")
		p.Name = "ArcDot"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * PV.DotSize
		p.Material = Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Parent = f
		table.insert(preview.Dots, p)
	end
	local marker = Instance.new("Part") -- the landing ring hangs off this invisible part
	marker.Name = "LandingSpot"
	marker.Size = Vector3.one * 0.2
	marker.Transparency = 1
	marker.Anchored, marker.CanCollide, marker.CanQuery, marker.CanTouch, marker.CastShadow = true, false, false, false, false
	marker.Parent = f
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Name = "LandingRing"
	ring.Adornee = marker
	ring.CFrame = CFrame.Angles(math.pi / 2, 0, 0)
	ring.Height = 0.12
	ring.AlwaysOnTop = false
	ring.Visible = false
	ring.Parent = marker
	preview.Marker, preview.Ring = marker, ring
end

local function hidePreview()
	if not preview.Shown then return end
	preview.Shown = false
	for _, d in ipairs(preview.Dots) do d.Transparency = 1 end
	if preview.Ring then preview.Ring.Visible = false end
end

local function drawPreview(now: number)
	local arc = preview.Arc
	if not arc then
		hidePreview()
		return
	end
	previewParts()
	preview.Shown = true
	local color = arc.Kind == "Roof" and GOLD or PALE
	local feet = V3(0, preview.RootH - 0.35, 0) -- draw where the feet go
	local n = #preview.Dots
	local phase = (now * 0.9) % 1
	local cfs = table.create(n)
	for i, d in ipairs(preview.Dots) do
		local u = (i - 1 + phase) / n
		cfs[i] = CFrame.new(LaunchPadMath.At(arc, arc.T * u) - feet)
		d.Color = color
		d.Transparency = 0.15 + 0.75 * (1 - math.sin(math.pi * u)) ^ 3
	end
	workspace:BulkMoveTo(preview.Dots, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	preview.Marker.CFrame = CFrame.new(arc.P1 - V3(0, preview.RootH - 0.08, 0))
	local r = 1.7 + 0.15 * math.sin(now * 5)
	preview.Ring.Radius = r
	preview.Ring.InnerRadius = r - 0.4
	preview.Ring.Color3 = color
	preview.Ring.Transparency = 0.15
	preview.Ring.Visible = true
end

-- which pad to preview (the ghost while placing one, else the nearest pad within Preview.Near) and its arc
local function updatePreview(now: number, hrp: BasePart?, rootH: number)
	local item, target = nil, nil
	local okB, bItem, bTarget = pcall(BuildController.Preview)
	if okB and bItem and bItem.Kind == "LaunchPad" and bTarget then
		item, target = bItem, bTarget
		local key = string.format("%.1f,%.1f,%.1f,%.2f", target.X, target.Y, target.Z, target.LookVector.X + 3 * target.LookVector.Z)
		if key ~= preview.Key or now >= preview.NextAt then
			local size = item.Footprint or Vector3.new(8, 1, 8)
			preview.Arc = plan(item, target, size, target.Position + V3(0, size.Y / 2 + PAD.RootHeight, 0), PAD.RootHeight)
			preview.RootH, preview.Key, preview.NextAt = PAD.RootHeight, key, now + PV.Refresh
		end
		return
	end
	if flight or not hrp then
		preview.Arc, preview.Key = nil, nil
		return
	end
	if now < preview.NextAt and preview.Key ~= nil then return end
	preview.NextAt = now + PV.Refresh
	local best, bd = nil, PV.Near
	for m in pairs(pads) do
		local hb = m.Parent and m.PrimaryPart
		if hb then
			local d = V3(hb.Position.X - hrp.Position.X, 0, hb.Position.Z - hrp.Position.Z).Magnitude
			if d < bd and math.abs(hrp.Position.Y - hb.Position.Y) < 14 then best, bd = m, d end
		end
	end
	if not best then
		preview.Arc, preview.Key = nil, nil
		return
	end
	local hb = best.PrimaryPart
	item = ItemCatalog.Get(best:GetAttribute("ItemId"))
	preview.Arc = plan(item, hb.CFrame, hb.Size, hb.Position + V3(0, hb.Size.Y / 2 + rootH, 0), rootH)
	preview.RootH, preview.Key = rootH, best
end

---------------------------------------------------------------- start

local function track(m)
	if m:IsA("Model") and m:GetAttribute("Kind") == "LaunchPad" then pads[m] = true end
end

function LaunchPadController:Start()
	task.spawn(function()
		local remotes = RS:WaitForChild("Remotes", 30)
		remote = remotes and remotes:WaitForChild("LaunchPad", 30) or nil
	end)
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed")
		for _, m in ipairs(placed:GetChildren()) do track(m) end
		placed.ChildAdded:Connect(track)
		placed.ChildRemoved:Connect(function(m) pads[m] = nil end)
	end)
	RunService.PreSimulation:Connect(function(dt)
		local ok, err = pcall(stepFlight, dt)
		if not ok then
			warn("[LaunchPadController] " .. tostring(err))
			endFlight(false)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local rootH = (hum and hrp) and rootHeightOf(hum, hrp) or PAD.RootHeight
		local ok, err = pcall(function()
			if not flight and now >= readyAt and next(pads) ~= nil and canLaunch(hum, hrp) then
				local m, hb = padUnder(hrp, rootH)
				if m then launch(m, hb, hum, hrp) end
			end
			updatePreview(now, hrp, rootH)
			drawPreview(now)
		end)
		if not ok then warn("[LaunchPadController] " .. tostring(err)) end
	end)
	player.CharacterRemoving:Connect(function() endFlight(false) end)
	-- stepping off a turret you manned while standing on a pad doesn't throw you at once
	player:GetAttributeChangedSignal("Manning"):Connect(function()
		readyAt = math.max(readyAt, os.clock() + 0.6)
	end)
end

return LaunchPadController
