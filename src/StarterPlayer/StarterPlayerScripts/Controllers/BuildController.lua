-- BuildController: build mode for placing turrets and structures from the inventory.
--  * BUILD button (RollController) / B key / gamepad DPad up -> ToggleTray(): a tray of placeable bag
--    items; picking one calls Begin(entry). The bag's PLACE button calls Begin(entry) directly.
--  * The ghost follows the mouse on PC, the screen center on gamepad, and the last touch on the world
--    on mobile (drag or tap moves it; touch never places, the PLACE button does).
--  * Ground spots snap to GameConfig.Placement.GridSize (G / gamepad X / GRID button toggles it).
--    Rooms snap edge to edge (glowing edges on placed rooms, the active one turns green). Turrets snap
--    to free compatible room/platform slots within Placement.SlotSnap studs (glowing pads).
--  * Free mounts (user request 2026-12-31, "let turrets stick to sides of walls"): pointing a turret at a wall or a room
--    hangs it right there, at that height, on a bracket; pointing at a top stands it there (PlacementRules.MountAt /
--    MountPlacement, spec { HostId, Mount }). A slot still pulls it in within Mounts.SlotMagnet studs. Where it can't
--    go (a door, a neighbour, another turret) the ghost turns red and the status line says why.
--  * What a turret would work with where it hangs now (turrets that set each other off, the castle's special rooms): lines of cubes (CastleLinks).
--  * Range ring under the ghost: turret Range, wall / barricade / spiked ring AttractRadius, war bell LureRadius,
--    a brazier's reach (ItemStats.Compute with the entry's mutation and trait). Preview() tells LaunchPadController
--    where a launch pad ghost stands, so it can draw the pad's arc.
--  * Keys come from ReplicatedStorage.Inputs.BuildContext (R / gamepad Y rotate, Q / Backspace /
--    gamepad B cancel, gamepad R2 place, G / gamepad X grid) and PlayContext.ToggleBuild (B / DPad up).
--    Left click places on PC. ROTATE / PLACE / CANCEL buttons always show (touch).
--  * After placing a structure, build mode continues with the next copy of the same item in the bag
--    (walls in a row); after a turret it ends. Place sound and dust come from AudioController /
--    PolishFxController when the model appears in workspace.Placed.
--  * Camera (Luxury pass 6): opening build mode eases the Custom camera up and back to a higher 3/4 view
--    (Data.Fx.BuildCamera); closing eases it back. Zoom is forced only during the short ease, so the
--    player keeps full camera control (mouse, touch, gamepad) while building.
--  * Drag mode (TurretHotbarController, user request 2026-12-14): BeginDrag(entry) starts a session without the
--    build bar or camera ease; the hotbar feeds the pointer with SetDragPoint(viewport point) and calls Drop() on
--    release (places when valid, else cancels) or Stop() when dropped back on the bar. DragStatus() -> valid, text.
--  * Swapping: pointing a turret at one of your own placed turrets swaps them (spec { SwapId }): the new one goes
--    on the same spot and the old one returns to your bag (PlacementService:Swap).
--  * Stacking on a fortress (user request 2026-12-16): the ghost sits on the fortress's deck (PlacementRules.Snap), and
--    the fortress's rooms under it are shown cut down to the deck, as the server will build them once it is placed
--    (deckPreview: local copies from ItemModels.FortressCell; the real rooms are hidden for this client meanwhile).
--  * A turret with a second piece (Act.Ask Kind "Spot": the Two Doors, 2026-12-31): once the turret stands, build mode
--    goes on with that piece (Ask.Place), and its card's button (SelectController) starts it again: BeginSpot(model). It only
--    goes on open ground near its turret. CANCEL leaves it where it is (its act stands it somewhere by itself), so it can't be lost.
--  * In the castle's build screen (CastleBuildController, GameConfig.Castle.On): Begin(entry, { Screen = s }) and
--    BeginMove(model, s) place and move a ring, a bell, a barracks ... under that screen's own pointer and keys, without the
--    build bar, its keys and its camera. s has what this file asks of BuildUI (Show, Hide, SetStatus(valid, text),
--    SetCount(n), SetBusy(on), SetGrid(on, size), Flash(text, good)) and Ray() -> where it points, nil: the ghost stays.
--    Stop(true) puts only that away; Stop() closes the castle's screen too.
-- The server decides: PlaceRequest:InvokeServer(uid, spec) -> ok, message; TurretAsk:InvokeServer(placedId, { X, Z }) for a piece.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemModels = require(RS.Shared.Util.ItemModels)
local ItemStats = require(RS.Shared.Util.ItemStats)
local PlacementRules = require(RS.Shared.Util.PlacementRules)
local FortressDeck = require(RS.Shared.Util.FortressDeck)
local RoomRules = require(RS.Shared.Util.RoomRules)
local GameConfig = require(RS.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local BuildGhost = require(script.Parent.BuildGhost)
local BuildUI = require(script.Parent.BuildUI)

local P = GameConfig.Placement
local SLOT_SNAP = P.SlotSnap or 4
local SLOT_MAGNET = P.Mounts.SlotMagnet -- the same while pointing at a wall or a top a turret can go anywhere on
local GRID = P.GridSize or 2
local CHECK_INTERVAL = 0.05
local FORCE_INTERVAL = 0.5
local MOVE_EPS = 0.25
local REST_SECONDS = 0.2 -- the pointer stood this long on a spot: the build bar's buttons use that spot
local MAX_MARKERS = 80

local SLOT_COLOR = Color3.fromRGB(255, 214, 90)
local EDGE_COLOR = Color3.fromRGB(90, 220, 255)
local ACTIVE_COLOR = Color3.fromRGB(90, 235, 110)
local RING_COLOR = {
	Range = Color3.fromRGB(90, 200, 255),
	Attract = Color3.fromRGB(255, 170, 70),
	Blast = Color3.fromRGB(255, 90, 70),
}

local BuildController = {}
local current = nil -- active build session (nil when not building)
local bar -- BuildUI
local ui -- what shows this session: the bar, or the castle's build screen (opts.Screen)
local context, placeRequest
local inventory = {}
local gridOn = P.GridSnapDefault ~= false
local player = Players.LocalPlayer

local function preferred()
	return UIS.PreferredInput
end

local function placedFolder()
	return workspace:FindFirstChild("Placed")
end

local function canBuild()
	local rs = RS:FindFirstChild("RunState")
	if not rs or rs:GetAttribute("Mode") == "Lobby" then
		return false
	end
	local st = rs:GetAttribute("State")
	return st == "Intermission" or st == "Wave"
end

---------------------------------------------------------------- build camera (Luxury 6)
local BCAM = require(RS.Shared.Data.Fx).BuildCamera or {}
local camActive = false
local camSaved = nil -- { Dist, Pitch } from before build mode
local camToken = 0
local camBase = nil -- { Min, Max } player zoom limits saved while an ease runs

local function camDistance(cam)
	return (cam.CFrame.Position - cam.Focus.Position).Magnitude
end

local function camPitch(cam)
	return math.deg(math.asin(math.clamp(cam.CFrame.LookVector.Y, -1, 1)))
end

local function forceZoom(d)
	if d >= player.CameraMinZoomDistance then
		player.CameraMaxZoomDistance = d
		player.CameraMinZoomDistance = d
	else
		player.CameraMinZoomDistance = d
		player.CameraMaxZoomDistance = d
	end
end

local function restoreZoomLimits()
	if camBase then
		local b = camBase
		camBase = nil
		player.CameraMaxZoomDistance = math.max(b.Max, player.CameraMaxZoomDistance)
		player.CameraMinZoomDistance = b.Min
		player.CameraMaxZoomDistance = b.Max
	end
end

-- Eases the Custom camera's zoom and pitch to (toDist, toPitch) over seconds. Stops early (restoring the zoom
-- limits) if another script takes the camera (wave sweep, photo mode) or a newer ease starts.
local function easeCamera(toDist, toPitch, seconds)
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	camToken += 1
	local my = camToken
	if not camBase then
		camBase = { Min = player.CameraMinZoomDistance, Max = player.CameraMaxZoomDistance }
	end
	local fromDist, fromPitch = camDistance(cam), camPitch(cam)
	toDist = math.clamp(toDist, camBase.Min, camBase.Max)
	local t0 = os.clock()
	seconds = math.max(seconds or 0.5, 0.05)
	RunService:UnbindFromRenderStep("BuildCamera")
	RunService:BindToRenderStep("BuildCamera", Enum.RenderPriority.Camera.Value + 2, function()
		if my ~= camToken then
			return
		end
		if cam.CameraType ~= Enum.CameraType.Custom then
			RunService:UnbindFromRenderStep("BuildCamera")
			restoreZoomLimits()
			return
		end
		local a = math.clamp((os.clock() - t0) / seconds, 0, 1)
		local e = TweenService:GetValue(a, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		forceZoom(math.max(fromDist + (toDist - fromDist) * e, 0.5))
		if toPitch and math.abs(toPitch - fromPitch) > 0.5 then
			local p = fromPitch + (toPitch - fromPitch) * e
			local lv = cam.CFrame.LookVector
			local yaw = math.atan2(-lv.X, -lv.Z)
			local focus = cam.Focus.Position
			cam.CFrame = CFrame.new(focus) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(p), 0, 0)
				* CFrame.new(0, 0, camDistance(cam))
		end
		if a >= 1 then
			RunService:UnbindFromRenderStep("BuildCamera")
			restoreZoomLimits()
		end
	end)
end

local function updateBuildCamera(active)
	if BCAM.Enabled == false or active == camActive then
		return
	end
	camActive = active
	local cam = workspace.CurrentCamera
	if active then
		camSaved = nil
		if not cam or cam.CameraType ~= Enum.CameraType.Custom then
			return
		end
		local dist = camDistance(cam)
		if dist < 2 then
			return -- first person: leave it alone
		end
		local pitch = camPitch(cam)
		camSaved = { Dist = dist, Pitch = pitch }
		local zoom = preferred() == Enum.PreferredInput.Touch and (BCAM.TouchZoom or 48) or (BCAM.Zoom or 42)
		easeCamera(math.max(dist, zoom), math.min(pitch, BCAM.Pitch or -48), BCAM.Seconds or 0.55)
	else
		local saved = camSaved
		camSaved = nil
		if saved and BCAM.Restore ~= false then
			easeCamera(saved.Dist, saved.Pitch, BCAM.ReturnSeconds or 0.45)
		end
	end
end

local function setContext()
	local active = current ~= nil and not current.Screen or (bar ~= nil and bar.TrayVisible())
	if context then
		context.Enabled = active
	end
	updateBuildCamera(active and not (current and current.Drag)) -- a drag keeps the camera still
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- Spiked rings are looked through: their middle is open ground where turrets go (2026-12-17, "i should be able to
-- place turrets withjin spike rings") and nothing stands on them, so the cursor finds the ground inside or behind one
-- (their hitbox is the square round the ring, as tall as the spikes: hitting its top put the ghost short of the cursor).
local function ringPart(inst: Instance, placed: Instance?): boolean
	if not placed or not inst:IsDescendantOf(placed) then return false end
	local m = inst
	while m.Parent and m.Parent ~= placed do
		m = m.Parent
	end
	return m:GetAttribute("Kind") == "Spikes"
end

local function castRay(ray: Ray, ignore)
	local list = { workspace.Terrain }
	local placed = placedFolder()
	if placed then
		table.insert(list, placed)
	end
	rayParams.FilterDescendantsInstances = list
	local origin, dir = ray.Origin, ray.Direction.Unit * 1000
	for _ = 1, 6 do
		local hit = workspace:Raycast(origin, dir, rayParams)
		-- MOVE: look through the thing being moved (and what's mounted on it); and through spiked rings
		if not (hit and ((ignore and PlacementRules.Ignored(hit.Instance, ignore)) or ringPart(hit.Instance, placed))) then
			return hit
		end
		origin = hit.Position + dir.Unit * 0.05
	end
	return nil
end

local targetRay -- defined below (where the pointer, finger or screen centre looks)

-- the placed model a hit is on (nil: the ground, the map)
local function hitModel(hit)
	local pf = placedFolder()
	if not (pf and hit.Instance:IsDescendantOf(pf)) then return nil end
	local m = hit.Instance
	while m.Parent ~= pf do
		m = m.Parent
	end
	return m
end

-- What the pointer is on: point, surface normal, placed model (nil: the ground). For a turret a fortress is looked at
-- room by room: its hitbox is as high as its highest tower, so without this the pointer stops in the air over its low
-- rooms, its fallen ones and whatever stands on its deck.
local function lookAt(s, ray)
	local from = ray.Origin
	local hit = castRay(ray, s.Ignore)
	local m = hit and hitModel(hit)
	if s.Item.Category ~= "Turret" then
		if not hit then return nil end
		return hit.Position, hit.Normal, m
	end
	local point, normal, model, dist -- the nearest fortress room met so far
	local function tryRooms(fort)
		local p, n = PlacementRules.MountHit(fort, from, ray.Direction)
		local d = p and (p - from).Magnitude
		if p and (not dist or d < dist) then point, normal, model, dist = p, n, fort, d end
	end
	-- on a fortress's low roof in first person the eye is inside its hitbox, and a ray doesn't meet a box it starts in
	local pf = placedFolder()
	for _, f in ipairs(pf and pf:GetChildren() or {}) do
		local hb = f:GetAttribute("Fortress") and f.PrimaryPart
		if hb and not (s.Ignore and PlacementRules.Ignored(hb, s.Ignore)) then
			local l, h = hb.CFrame:PointToObjectSpace(from), hb.Size / 2
			if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then tryRooms(f) end
		end
	end
	local first, firstModel = hit, m
	local skip = s.Ignore and table.clone(s.Ignore) or {}
	for _ = 1, 4 do -- through a few fortresses in a row at most
		if not hit or (dist and dist <= (hit.Position - from).Magnitude) then break end
		if not (m and m:GetAttribute("Fortress")) then return hit.Position, hit.Normal, m end
		tryRooms(m)
		table.insert(skip, m)
		hit = castRay(ray, skip)
		m = hit and hitModel(hit)
	end
	if point then return point, normal, model end
	if not first then return nil end
	return first.Position, first.Normal, firstModel
end

local function ringFor(item, entry)
	local st = ItemStats.Compute(item, entry.Mutation, entry.Trait)
	if item.Category == "Turret" then
		return (st.Range or 0) > 0 and { Radius = st.Range, Color = RING_COLOR.Range } or nil
	end
	if (st.AttractRadius or 0) > 0 then
		return { Radius = st.AttractRadius, Color = RING_COLOR.Attract }
	end
	if (st.LureRadius or 0) > 0 then -- a war bell's reach (Data.Gadgets)
		return { Radius = st.LureRadius, Color = RING_COLOR.Attract }
	end
	if (st.BlastRadius or 0) > 0 then
		return { Radius = st.BlastRadius, Color = RING_COLOR.Blast }
	end
	if item.Brazier then -- how far a flame brazier's ring of fire runs (Util.TrapRules)
		return { Radius = item.Brazier.Radius, Color = RING_COLOR.Blast }
	end
	return nil
end

-- Other bag entries of the same item (not yet used this session), same mutation first.
local function sameItemEntries(s)
	local same, other = {}, {}
	for _, e in ipairs(inventory) do
		if e.ItemId == s.Item.Id and not s.Used[e.Uid] then
			if e.Uid == s.Entry.Uid or (e.Mutation or "") == (s.Entry.Mutation or "") then
				table.insert(same, e)
			else
				table.insert(other, e)
			end
		end
	end
	for _, e in ipairs(other) do
		table.insert(same, e)
	end
	return same
end

---------------------------------------------------------------- markers

local function markerPart(name, size, cf, color, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = size
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = cf
	p.Parent = BuildGhost.Folder()
	return p
end

local function clearMarkers(s)
	for _, m in ipairs(s.Markers) do
		for _, part in ipairs(m.Parts) do
			part:Destroy()
		end
	end
	s.Markers = {}
	s.MarkerKey = nil
	s.ActiveMarker = nil
end

-- Free slots on placed rooms/platforms that this turret can mount on: { {Host, Name, Pos, CF} }
local function freeSlots(item, ignore)
	local list = {}
	local placed = placedFolder()
	if not placed or item.Category ~= "Turret" then
		return list
	end
	for _, host in ipairs(placed:GetChildren()) do
		local hb = host:IsA("Model") and host.PrimaryPart
		if hb then
			for _, a in ipairs(hb:GetChildren()) do
				local slotType = a:IsA("Attachment") and string.match(a.Name, "^Slot_(%a+)_")
				if slotType and table.find(item.Mounts or {}, slotType) and not host:GetAttribute("Used_" .. a.Name) and not a:GetAttribute("Down")
					and not (ignore and PlacementRules.Ignored(hb, ignore))
					and PlacementRules.SlotPlacement(item, host, a.Name, ignore) then -- skips slots a connected neighbour blocks
					table.insert(list, { Host = host, Name = a.Name, Pos = a.WorldPosition, CF = a.WorldCFrame })
				end
			end
		end
	end
	return list
end

local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function refreshMarkers(s)
	local wanted, keyParts = {}, {}
	if s.Spot then
		s.Slots = {}
	elseif s.Item.Category == "Turret" then
		s.Slots = freeSlots(s.Item, s.Ignore)
		for i, slot in ipairs(s.Slots) do
			if i > MAX_MARKERS then
				break
			end
			table.insert(wanted, { Kind = "Slot", Slot = slot })
			table.insert(keyParts, tostring(slot.Host:GetAttribute("PlacedId")) .. slot.Name)
		end
	elseif PlacementRules.Connects(s.Item) then
		-- every connectable structure nearby shows its sides (universal connections)
		s.Slots = {}
		local placed = placedFolder()
		local kinds, radius = P.Connect.Kinds, P.Connect.MarkerRadius
		local tgt = s.Target or Vector3.zero
		for _, m in ipairs(placed and placed:GetChildren() or {}) do
			local hb = m:IsA("Model") and m.PrimaryPart
			if hb and kinds[m:GetAttribute("Kind")] and #wanted < MAX_MARKERS * 2
				and not (s.Ignore and PlacementRules.Ignored(hb, s.Ignore))
				and Vector2.new(hb.Position.X - tgt.X, hb.Position.Z - tgt.Z).Magnitude <= radius then
				for si, side in ipairs(SIDES) do
					table.insert(wanted, { Kind = "Edge", Host = m, Side = side })
					table.insert(keyParts, tostring(m:GetAttribute("PlacedId")) .. si)
				end
			end
		end
	else
		s.Slots = {}
	end
	local key = table.concat(keyParts, ",")
	if key == s.MarkerKey then
		return
	end
	clearMarkers(s)
	s.MarkerKey = key
	local upright = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> up
	for _, w in ipairs(wanted) do
		if w.Kind == "Slot" then
			local cf = w.Slot.CF
			local pad = markerPart("SlotPad", Vector3.new(0.25, 2.8, 2.8), cf * CFrame.new(0, 0.13, 0) * upright, SLOT_COLOR, 0.2)
			local glow = markerPart("SlotGlow", Vector3.new(2.4, 1.3, 1.3), cf * CFrame.new(0, 1.3, 0) * upright, SLOT_COLOR, 0.75)
			table.insert(s.Markers, { Parts = { pad, glow }, Id = tostring(w.Slot.Host:GetAttribute("PlacedId")) .. w.Slot.Name })
		else
			local hb = w.Host.PrimaryPart
			local hs, hcf = hb.Size, hb.CFrame
			local sx, sz = w.Side[1], w.Side[2]
			local size = sx ~= 0 and Vector3.new(0.5, 0.5, hs.Z) or Vector3.new(hs.X, 0.5, 0.5)
			local bar = Instance.new("Part")
			bar.Name = "SnapEdge"
			bar.Size = size
			bar.Material = Enum.Material.Neon
			bar.Color = EDGE_COLOR
			bar.Transparency = 0.3
			bar.Anchored, bar.CanCollide, bar.CanQuery, bar.CanTouch, bar.CastShadow = true, false, false, false, false
			bar.CFrame = hcf * CFrame.new(sx * hs.X / 2, -hs.Y / 2 + 0.3, sz * hs.Z / 2)
			bar.Parent = BuildGhost.Folder()
			table.insert(s.Markers, {
				Parts = { bar }, Id = tostring(w.Host:GetAttribute("PlacedId")) .. sx .. "," .. sz, Edge = bar,
			})
		end
	end
end

-- Pulse the markers; the active one (slot the ghost uses / room edge it snapped to) glows green.
local function animateMarkers(s)
	local t = os.clock()
	local pulse = 0.5 + 0.5 * math.sin(t * 5)
	for _, m in ipairs(s.Markers) do
		local active = m.Id == s.ActiveMarker
		if m.Edge then
			m.Edge.Color = active and ACTIVE_COLOR or EDGE_COLOR
			m.Edge.Transparency = active and 0.05 or (0.25 + 0.3 * pulse)
		else
			local pad, glow = m.Parts[1], m.Parts[2]
			local color = active and ACTIVE_COLOR or SLOT_COLOR
			pad.Color, glow.Color = color, color
			pad.Transparency = active and 0.05 or (0.15 + 0.25 * pulse)
			glow.Transparency = active and 0.55 or (0.7 + 0.2 * pulse)
		end
	end
end

---------------------------------------------------------------- deck preview

local DECK_HANDOFF = 1.5 -- seconds a placed piece's preview rooms wait for the server's own cut-down rooms

local function releaseDeck(d)
	if d.Released then
		return
	end
	d.Released = true
	for part, v in pairs(d.Hidden) do
		if part.Parent then part.LocalTransparencyModifier = v end
	end
	for e, v in pairs(d.Toggled) do
		if e.Parent then e.Enabled = v end
	end
	for _, f in ipairs(d.Folders) do
		f:Destroy()
	end
end

local function clearDeckPreview(s)
	local d = s.DeckPreview
	if not d then
		return
	end
	s.DeckPreview = nil
	releaseDeck(d)
end

-- the piece was placed: the preview's cut-down rooms stay until the server's arrive (the fortress's Decked attribute
-- changes), so the towers don't pop up in between. DeckSeen / DeckSeenAt (set here only, on this client) tell
-- FortressFxController not to press those rooms down a second time for this player.
local function handOffDeckPreview(s)
	local d = s.DeckPreview
	if not d then
		return
	end
	s.DeckPreview = nil
	local host, conn = d.Host, nil
	local function release()
		if conn then conn:Disconnect() end
		releaseDeck(d)
	end
	if host and host.Parent then
		host:SetAttribute("DeckSeen", d.Cells)
		host:SetAttribute("DeckSeenAt", os.clock())
		-- (the server's rooms may be here already)
		local have = "," .. tostring(host:GetAttribute("Decked") or "") .. ","
		local all = true
		for v in string.gmatch(d.Cells, "%d+") do
			if not string.find(have, "," .. v .. ",", 1, true) then
				all = false
			end
		end
		if all then
			releaseDeck(d)
			return
		end
		conn = host:GetAttributeChangedSignal("Decked"):Connect(release)
	end
	task.delay(DECK_HANDOFF, release)
end

-- host = the fortress model the ghost stacks on (nil: none), cf / size = the ghost's box
local function deckPreview(s, host, cf, size)
	local deck = host and cf and host.Parent and FortressDeck.Of(host)
	local key, cells
	if deck then
		local done = {}
		for v in string.gmatch(tostring(host:GetAttribute("Decked") or ""), "%d+") do
			done[tonumber(v)] = true
		end
		cells = {}
		local keys = {}
		for _, c in ipairs(FortressDeck.Covered(deck, cf, size)) do
			if not done[c.Index] then
				table.insert(cells, c)
				table.insert(keys, c.Index)
			end
		end
		if #cells > 0 then
			key = tostring(host:GetAttribute("PlacedId")) .. ":" .. table.concat(keys, ",")
		end
	end
	if key == (s.DeckPreview and s.DeckPreview.Key) then
		return
	end
	clearDeckPreview(s)
	if not key then
		return
	end
	local keys = {}
	for _, c in ipairs(cells) do
		table.insert(keys, c.Index)
	end
	local d = { Key = key, Host = host, Cells = table.concat(keys, ","), Hidden = {}, Toggled = {}, Folders = {} }
	s.DeckPreview = d
	local hb = host.PrimaryPart
	for _, c in ipairs(cells) do
		local real = host:FindFirstChild("Cell_" .. c.Index)
		local f = ItemModels.FortressCell(deck.Item, host:GetAttribute("Mutation"), c.Index, true, hb.CFrame)
		if real and f then
			for _, p in ipairs(real:GetDescendants()) do
				if p:IsA("BasePart") then
					d.Hidden[p] = p.LocalTransparencyModifier
					p.LocalTransparencyModifier = 1
				elseif p:IsA("ParticleEmitter") or p:IsA("Light") then
					d.Toggled[p] = p.Enabled
					p.Enabled = false
				end
			end
			for _, p in ipairs(f:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				end
			end
			f.Parent = BuildGhost.Folder()
			table.insert(d.Folders, f)
		elseif f then
			f:Destroy()
		end
	end
end

---------------------------------------------------------------- evaluation

-- the structure a placed turret is mounted on (its ManHost attribute), or nil
local function hostOf(turret)
	local id = turret:GetAttribute("ManHost")
	for _, m in ipairs(id and placedFolder() and placedFolder():GetChildren() or {}) do
		if m:GetAttribute("PlacedId") == id then return m end
	end
	return nil
end

local function snapGrid(v: number): number
	return math.round(v / GRID) * GRID
end

-- the second piece of a turret (s.Spot): open ground, near enough
local function evaluateSpot(s)
	local ask, foot, at = s.Spot.Ask, s.Spot.Foot, s.Target
	local far = Vector3.new(at.X - foot.X, 0, at.Z - foot.Z)
	local why = nil
	if far.Magnitude > ask.Reach then why = ask.Far
	elseif s.HitModel then why = ask.In end
	s.Valid, s.Reason = why == nil, why
	s.Spec = s.Valid and { X = at.X, Z = at.Z } or nil
	local pos = at + Vector3.new(0, ask.Size.Y / 2, 0)
	s.Ghost:Show(far.Magnitude > 0.1 and CFrame.lookAt(pos, pos + far) or CFrame.new(pos), nil, s.Valid)
	ui.SetStatus(s.Valid, s.Valid and "Good spot!" or why)
end

local function castle()
	return GameConfig.Castle.On and require(script.Parent.CastleBuildController) or nil
end

-- A pointed roof would hide the turret in your hand, and makes way for it once it stands there: it is off already while you hold one over it
-- (on this screen only: what its cubes are drawn by, Util.CastleSeams, without the roof)
local roofed = nil -- { Model, Was, Now, Carry }
local function open(host)
	local r = roofed
	if r and r.Model == host and host:GetAttribute("Seams") == r.Now then return end
	if r then
		roofed = nil
		-- (something stands on it by now: the server has taken the roof off for good)
		if r.Model:GetAttribute("Seams") == r.Now and r.Model:GetAttribute("Carry") == r.Carry then r.Model:SetAttribute("Seams", r.Was) end
	end
	local was = host and host:GetAttribute("Seams")
	local now = type(was) == "string" and string.match(was, "^(.-);?P$")
	if not now then return end
	roofed = { Model = host, Was = was, Now = now, Carry = host:GetAttribute("Carry") }
	host:SetAttribute("Seams", now)
end

-- the turret in your hand hangs at cf now (on = the castle part it hangs on): what it would work with there. nil: nowhere
local function linked(s, cf, on, swapped)
	if not GameConfig.Combos or s.Item.Category ~= "Turret" then return end
	local Links = require(script.Parent.CastleLinks)
	if not cf then return Links.Hide("Turret") end
	local Mirror = GameConfig.Castle.On and require(script.Parent.CastleMirror)
	local ix = Mirror and Mirror.State().Plan or nil
	local gone, list = { [tostring(swapped)] = true }, {}
	for _, m in ipairs(s.Ignore or {}) do gone[tostring(m:GetAttribute("PlacedId"))] = true end
	for _, t in ipairs(Links.Turrets()) do if not gone[t.Id] then table.insert(list, t) end end
	local size = ItemModels.Size(s.Item)
	table.insert(list, { Id = "hand", Item = s.Item.Id, On = on, At = cf.Position, High = size.Y / 2, Half = not on and math.max(size.X, size.Z) / 2 or nil, Model = s.Ghost.Model,
		Range = ItemStats.Compute(s.Item, s.Entry.Mutation, s.Entry.Trait).Range })
	local links = RoomRules.Links(ix, list, {}, { hand = true })
	Links.Show("Turret", { Links = links, Parts = ix, Wants = RoomRules.Wants(ix, list, {}, { hand = true }, links) })
end

-- Decide where the item would go for the current target point. Sets s.Spec / s.Valid / s.Reason.
local function evaluate(s)
	if s.Spot then evaluateSpot(s) return end
	local item, target = s.Item, s.Target
	local size = ItemModels.Size(item)
	local result, reason, spec, cf
	local deckHost -- a fortress the ghost stacks on
	s.ActiveMarker = nil

	-- pointing at one of your own placed turrets: swap them
	local hm = s.HitModel
	if item.Category == "Turret" and not s.Move and hm and hm.Parent and hm:GetAttribute("Owner") == player.UserId
		and hm:GetAttribute("Category") == "Turret" and hm.PrimaryPart then
		local hb = hm.PrimaryPart
		local gh = s.Ghost.Model.PrimaryPart
		local h = gh and gh.Size.Y or size.Y
		cf = CFrame.new(hb.Position.X, hb.Position.Y - hb.Size.Y / 2 + h / 2, hb.Position.Z) * hb.CFrame.Rotation
		-- one on a free mount: where the new one will hang (a bigger one sits further out), with its bracket
		local hold
		local face = hm:GetAttribute("MountFace")
		local host = face and hostOf(hm)
		if host then
			local floor, mount, out = PlacementRules.MountFloor(item, host, { Face = face, U = hm:GetAttribute("MountU"), V = hm:GetAttribute("MountV") })
			if floor then
				cf = floor * CFrame.new(0, size.Y / 2, 0)
				hold = { Item = item, Host = host, Result = { CFrame = cf, Size = size, Mount = mount, Out = out } }
			end
		end
		local old = ItemCatalog.ById[hm:GetAttribute("ItemId")]
		s.Valid, s.Spec = true, { SwapId = hm:GetAttribute("PlacedId") }
		s.Reason = "Swap with " .. tostring(old and old.Name or "this turret")
		if not s.SwapHL then
			s.SwapHL = Instance.new("Highlight")
			s.SwapHL.FillColor = SLOT_COLOR
			s.SwapHL.OutlineColor = SLOT_COLOR
			s.SwapHL.FillTransparency = 0.7
			s.SwapHL.DepthMode = Enum.HighlightDepthMode.Occluded
			s.SwapHL.Parent = BuildGhost.Folder()
		end
		s.SwapHL.Adornee = hm
		s.SwapHL.Enabled = true
		clearDeckPreview(s)
		s.Ghost:Show(cf, nil, true, hm, hold) -- (its ring's blind spots: from where that turret stands)
		linked(s, cf, tonumber(string.match(hm:GetAttribute("ManHost") or "", "^Castle(%d+)$")), hm:GetAttribute("PlacedId"))
		ui.SetStatus(true, s.Reason)
		return
	end
	if s.SwapHL then
		s.SwapHL.Enabled = false
	end

	-- a turret pointed at a side or a top it can hang on or stand on (free mounts)
	local mount, mountWhy
	local normal = s.HitNormal
	if item.Category == "Turret" and hm and hm.Parent and normal then
		mount, mountWhy = PlacementRules.MountAt(item, hm, target, normal)
	end

	local best, bestD = nil, mount and SLOT_MAGNET or SLOT_SNAP
	for _, slot in ipairs(s.Slots) do
		local off = slot.Pos - target
		if mount and slot.Host == hm then
			-- along the surface only: a wall slot stands a little out from its wall (the slots of the other sides don't count)
			local out = off:Dot(normal)
			if math.abs(out) < 2.5 then off -= normal * out end
		end
		local d = off.Magnitude
		if d < bestD and slot.Host.Parent then
			best, bestD = slot, d
		end
	end

	local hold -- what the ghost's bracket hangs on (BuildGhost)
	if best then
		result, reason = PlacementRules.SlotPlacement(item, best.Host, best.Name, s.Ignore)
		spec = { HostId = best.Host:GetAttribute("PlacedId"), Slot = best.Name }
		cf = result and result.CFrame or CFrame.new(best.Pos + Vector3.new(0, size.Y / 2, 0))
		s.ActiveMarker = tostring(spec.HostId) .. best.Name
		hold = result and { Item = item, Host = best.Host, Result = result, Slot = best.Name }
	elseif mount then
		if hm:GetAttribute("Owner") == player.UserId or hm:GetAttribute("CastleId") then -- (the castle is everybody's)
			result, reason = PlacementRules.MountPlacement(item, hm, mount, s.Ignore)
		else
			reason = "You can only mount on your own structures"
		end
		spec = { HostId = hm:GetAttribute("PlacedId"), Mount = mount }
		if result then
			cf = result.CFrame
			hold = { Item = item, Host = hm, Result = result }
		else
			local floor, fit, out = PlacementRules.MountFloor(item, hm, mount)
			cf = floor * CFrame.new(0, size.Y / 2, 0)
			hold = { Item = item, Host = hm, Result = { CFrame = cf, Size = size, Mount = fit, Out = out } }
		end
	else
		local x, z, rot = target.X, target.Z, s.Rot
		if gridOn then
			x, z = snapGrid(x), snapGrid(z)
		end
		local baseY, stacked
		if PlacementRules.Connects(item) then
			local sx, sz, srot, info = PlacementRules.Snap(item, x, z, rot, s.Ignore)
			if info then
				s.ActiveMarker = tostring(info.HostId) .. info.Side[1] .. "," .. info.Side[2]
				baseY = info.BaseY
				stacked = info.Stack
				deckHost = info.Stack and info.Host or nil
			end
			x, z, rot = sx, sz, srot
		end
		if item.Category == "Turret" and not table.find(item.Mounts or {}, "Ground") then
			reason = "Point at a glowing slot on a room or platform"
		else
			result, reason = PlacementRules.GroundPlacement(item, x, z, rot, s.Ignore, baseY, stacked)
			if not result and mountWhy then reason = mountWhy end -- (a fallen room, a wall inside a fortress)
		end
		spec = { X = x, Z = z, Rotation = rot }
		cf = result and result.CFrame or (CFrame.new(x, target.Y + size.Y / 2, z) * CFrame.Angles(0, math.rad(rot), 0))
	end

	-- MOVE: the turrets mounted on it come along, so they have to fit there too
	local from = s.Move and s.Move.Model.PrimaryPart
	if result and from and #s.Move.Riders > 0 then
		local fits, why = PlacementRules.RidersFit(from.CFrame, result.CFrame, size.Y / 2, s.Move.Riders, s.Ignore)
		if not fits then result, reason = nil, why end
	end

	s.Valid = result ~= nil
	s.Reason = reason
	s.Spec = s.Valid and spec or nil
	deckPreview(s, deckHost, result and result.CFrame or nil, size)
	-- (mounted: its ring shoots past that structure, D38)
	local host = best and best.Host or mount and hm or nil
	s.Ghost:Show(cf, result, s.Valid, host, hold)
	linked(s, s.Valid and cf or nil, host and host:GetAttribute("CastleId"))
	open(item.Category == "Turret" and host or nil)
	ui.SetStatus(s.Valid, s.Valid and "Good spot!" or tostring(reason or "Can't place here"))
end

function targetRay(s)
	local cam = workspace.CurrentCamera
	if s.DragPos then
		return cam:ViewportPointToRay(s.DragPos.X, s.DragPos.Y)
	end
	local vp = cam.ViewportSize
	local pref = preferred()
	if pref == Enum.PreferredInput.Touch then
		if s.TouchPos then
			return cam:ScreenPointToRay(s.TouchPos.X, s.TouchPos.Y)
		end
		return cam:ViewportPointToRay(vp.X / 2, vp.Y * 0.6)
	elseif pref == Enum.PreferredInput.Gamepad then
		return cam:ViewportPointToRay(vp.X / 2, vp.Y * 0.55)
	end
	local m = UIS:GetMouseLocation()
	return cam:ViewportPointToRay(m.X, m.Y)
end

-- The mouse is over a button (the build bar's PLACE, ROTATE, ...): the ghost goes back to where the pointer last
-- rested (REST_SECONDS) and stays there. Until 2026-12-17 the way down to PLACE (over open ground) dragged the
-- ghost along under it, so PLACE dropped a piece meant for a fortress deck on the ground in front of it.
local function pointerOnButton(s)
	if s.DragPos or s.Screen or preferred() ~= Enum.PreferredInput.KeyboardAndMouse then return false end
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local m = UIS:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	for _, g in ipairs(pg:GetGuiObjectsAtPosition(m.X - inset.X, m.Y - inset.Y)) do
		if g:IsA("GuiButton") then return true end
	end
	return false
end

local function step(dt)
	local s = current
	if not s then
		return
	end
	local now = os.clock()
	if now - s.LastMarkers > FORCE_INTERVAL then
		s.LastMarkers = now
		refreshMarkers(s)
	end
	animateMarkers(s)
	s.Ghost:Update(dt)
	if (s.LastPos or s.Rest) and pointerOnButton(s) then -- (once the ghost has a spot: a session starts on a card)
		local r = s.Rest
		if not s.OnButton then
			s.OnButton = true
			if r and (not s.LastPos or (r.Target - s.Target).Magnitude > MOVE_EPS or r.HitModel ~= s.HitModel) then
				s.Target, s.HitModel, s.HitNormal = r.Target, r.HitModel, r.HitNormal
				s.LastPos, s.LastRot, s.LastCheck = r.Target, s.Rot, now
				evaluate(s)
			end
		elseif s.Target and (s.Rot ~= s.LastRot or now - s.LastCheck >= FORCE_INTERVAL) then
			s.LastRot, s.LastCheck = s.Rot, now
			evaluate(s)
		end
		return
	end
	s.OnButton = false
	local ray
	if s.Screen then ray = s.Screen.Ray() else ray = targetRay(s) end
	if not ray then -- (the castle's screen: the pointer is on a button, a finger isn't on the ghost)
		-- (once it was somewhere: turned, or pointed at too short after the last look)
		local since = now - s.LastCheck
		if s.HitNormal and (s.Rot ~= s.LastRot or s.Target ~= s.LastPos and since >= CHECK_INTERVAL or since >= FORCE_INTERVAL) then
			s.LastPos, s.LastRot, s.LastCheck = s.Target, s.Rot, now
			evaluate(s)
		end
		return
	end
	local point, normal, hm = lookAt(s, ray)
	if not point then
		ui.SetStatus(false, "Point at the ground")
		s.Valid, s.Spec = false, nil
		linked(s, nil)
		return
	end
	s.Target = point
	local hitChanged = hm ~= s.HitModel or not s.HitNormal or normal:Dot(s.HitNormal) < 0.9
	s.HitModel, s.HitNormal = hm, normal
	local cand = s.RestCand
	if not cand or cand.HitModel ~= hm or (point - cand.Target).Magnitude > MOVE_EPS then
		s.RestCand = { Target = point, HitModel = hm, HitNormal = normal, At = now }
	elseif now - cand.At >= REST_SECONDS then
		s.Rest = cand
	end
	local moved = hitChanged or not s.LastPos or (point - s.LastPos).Magnitude > MOVE_EPS or s.Rot ~= s.LastRot
	local since = now - s.LastCheck
	if (moved and since >= CHECK_INTERVAL) or since >= FORCE_INTERVAL then
		s.LastPos, s.LastRot, s.LastCheck = point, s.Rot, now
		evaluate(s)
	end
end

---------------------------------------------------------------- session

local function newGhost(s)
	if s.Ghost then
		s.Ghost:Destroy()
	end
	local ask = s.Spot and s.Spot.Ask
	if ask then
		s.Ghost = BuildGhost.new(s.Item, s.Entry.Mutation, { Radius = ask.Ring, Color = RING_COLOR.Range }, BuildGhost.Piece(s.Item, s.Entry.Mutation))
	else
		s.Ghost = BuildGhost.new(s.Item, s.Entry.Mutation, ringFor(s.Item, s.Entry))
	end
	s.GhostMutation = s.Entry.Mutation or ""
end

-- Switch the session to another bag entry of the same item (after placing / if the entry vanished).
local function continueWith(s, entry)
	s.Entry = entry
	if (entry.Mutation or "") ~= s.GhostMutation then
		newGhost(s)
	end
	s.Valid, s.Spec, s.LastPos, s.LastCheck = false, nil, nil, 0
	s.OnButton = false
	s.LastMarkers = 0
	ui.SetCount(#sameItemEntries(s))
end

-- the castle's build screen (castle step 2): with the switch on, B and STRUCTURES open it instead of the tray
function BuildController.IsBuilding(): boolean
	local c = castle()
	return current ~= nil or c ~= nil and c.IsOpen()
end

-- what is being placed and where: item, the ghost's target (its hitbox CFrame) and whether the spot is valid; nil when
-- not placing (LaunchPadController draws a pad's arc from it)
function BuildController.Preview()
	local s = current
	if not (s and s.Ghost and s.Ghost.Target) then return nil end
	return s.Item, s.Ghost.Target, s.Valid
end

function BuildController.Stop(only: boolean?)
	local c = only ~= true and castle()
	if c then c.Close() end
	local s = current
	if bar then
		bar.HideTray(s ~= nil and not s.Screen)
	end
	if not s then
		setContext()
		return
	end
	current = nil
	RunService:UnbindFromRenderStep("BuildPreview")
	if s.Dimmed then
		for part, v in pairs(s.Dimmed) do
			if part.Parent then part.LocalTransparencyModifier = v end
		end
	end
	clearMarkers(s)
	clearDeckPreview(s)
	linked(s, nil)
	open(nil)
	s.Ghost:Destroy()
	if s.SwapHL then
		s.SwapHL:Destroy()
	end
	setContext()
	ui.Hide()
	ui = bar
end

-- this session is over (its castle screen stays open)
local function finish(s)
	BuildController.Stop(s.Screen ~= nil)
end

-- what the castle's build screen has in its hand: the bag entry, and is it one that stands already?
function BuildController.Held()
	local s = current
	if not (s and s.Screen) then return nil end
	return s.Entry, s.Move ~= nil
end

function BuildController.Begin(entry, opts)
	local item = entry and ItemCatalog.ById[entry.ItemId]
	if not item or (item.Category ~= "Turret" and item.Category ~= "Structure") then
		return
	end
	if GameConfig.Castle.On and GameConfig.Castle.Replaces[item.Kind] then
		if RoomRules.Of(item) then castle().Room(entry) end -- (a special room: a part of the castle)
		return -- (the castle takes its place)
	end
	local screen = opts ~= nil and opts.Screen or nil
	if current or castle() and not screen then
		BuildController.Stop(screen ~= nil)
	end
	local drag = opts ~= nil and opts.Drag == true
	local move = opts ~= nil and opts.Move or nil
	ui = screen or bar
	local s = {
		Entry = entry, Item = item, Rot = 0, Markers = {}, Slots = {}, Used = {},
		LastCheck = 0, LastMarkers = 0, Valid = false, Busy = false,
		Target = Vector3.zero, Drag = drag, DragPos = drag and opts.Point or nil, Screen = screen,
		Move = move, Ignore = move and move.Ignore or nil, Spot = opts ~= nil and opts.Spot or nil,
	}
	if move then
		-- the original stays where it is, faded, until the server moves it
		s.Dimmed = {}
		for _, m in ipairs(move.Ignore) do
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					s.Dimmed[d] = d.LocalTransparencyModifier
					d.LocalTransparencyModifier = math.max(d.LocalTransparencyModifier, 0.65)
				end
			end
		end
		local _, ry = move.Model:GetPivot():ToEulerAnglesYXZ()
		s.Rot = (math.floor(math.deg(ry) / 15 + 0.5) * 15) % 360
	end
	newGhost(s)
	current = s
	if not drag then
		ui.Show(item, entry.Mutation, s.Spot and s.Spot.Ask.Name)
		ui.SetGrid(gridOn, GRID)
		ui.SetCount((move or s.Spot) and 1 or #sameItemEntries(s))
	end
	setContext()
	RunService:BindToRenderStep("BuildPreview", Enum.RenderPriority.Camera.Value + 1, step)
end

-- MOVE on the select card (user request 2026-12-14): place one of your placed things somewhere else. The
-- preview looks through the thing itself and the turrets mounted on it; PlacementService:Move keeps its health
-- and kills and moves mounted turrets along.
function BuildController.BeginMove(model, screen)
	local id = model and model:GetAttribute("PlacedId")
	local item = id and ItemCatalog.ById[model:GetAttribute("ItemId") or ""]
	if not item or model:GetAttribute("Owner") ~= player.UserId or not canBuild() then
		return
	end
	local mut = model:GetAttribute("Mutation")
	local entry = {
		Uid = "move:" .. id, ItemId = item.Id, Mutation = (mut ~= "" and mut) or nil,
		Trait = model:GetAttribute("Trait"),
	}
	local ignore, riders = { model }, {}
	local placed = placedFolder()
	if placed and item.Category == "Structure" then
		for _, m in ipairs(placed:GetChildren()) do
			if m ~= model and m:IsA("Model") and m:GetAttribute("ManHost") == id then
				table.insert(ignore, m) -- mounted on it, in a slot or on a side: moves with it
				table.insert(riders, m)
			end
		end
	end
	BuildController.Begin(entry, { Move = { Id = id, Model = model, Ignore = ignore, Riders = riders }, Screen = screen })
end

-- The second piece of one of your placed turrets (item.Act.Ask Kind "Spot"): pick where it stands. Nothing to lose: it
-- stands somewhere already.
function BuildController.BeginSpot(model)
	local id = model and model:GetAttribute("PlacedId")
	local item = id and ItemCatalog.ById[model:GetAttribute("ItemId") or ""]
	local ask = item and item.Act and item.Act.Ask
	local hb = model and model.PrimaryPart
	if not ask or ask.Kind ~= "Spot" or not hb or model:GetAttribute("Owner") ~= player.UserId or not canBuild() then
		return
	end
	local mut = model:GetAttribute("Mutation")
	BuildController.Begin({ Uid = "spot:" .. id, ItemId = item.Id, Mutation = (mut ~= "" and mut) or nil },
		{ Spot = { Id = id, Ask = ask, Foot = hb.Position - Vector3.new(0, hb.Size.Y / 2, 0) } })
end

-- A turret with a second piece was just placed near `at`: go on with that piece as soon as the turret is here.
local function secondPiece(item, at: Vector3)
	local ask = item.Act and item.Act.Ask
	if not (ask and ask.Kind == "Spot" and ask.Place) then return end
	task.spawn(function()
		for _ = 1, 20 do
			local pf = placedFolder()
			for _, m in ipairs(pf and pf:GetChildren() or {}) do
				local hb = m:IsA("Model") and m:GetAttribute("ItemId") == item.Id and m:GetAttribute("Owner") == player.UserId and m.PrimaryPart
				if hb and (hb.Position - at).Magnitude < 4 then
					if not current then BuildController.BeginSpot(m) end
					return
				end
			end
			task.wait(0.1)
		end
	end)
end

-- Groups of placeable bag items for the tray (one card per item + mutation). keep(item), one(entry): only these.
local function trayGroups(keep, one)
	local groups, byKey = {}, {}
	for _, e in ipairs(inventory) do
		local it = ItemCatalog.ById[e.ItemId]
		if it and (it.Category == "Turret" or it.Category == "Structure") and (not keep or keep(it)) and (not one or one(e)) then
			local key = tostring(e.ItemId) .. "|" .. tostring(e.Mutation or "")
			local g = byKey[key]
			if not g then
				g = { Item = it, Entry = e, Count = 0, Key = key }
				byKey[key] = g
				table.insert(groups, g)
			end
			g.Count += 1
		end
	end
	-- any number of the same turret may be placed, up to the turret cap (D4)
	table.sort(groups, function(a, b)
		if a.Item.Category ~= b.Item.Category then
			return a.Item.Category == "Turret"
		end
		local ca, cb = a.Item.Chance or 0, b.Item.Chance or 0
		if ca ~= cb then
			return ca > cb
		end
		local ma, mb = UIKit.mutationMult(a.Entry.Mutation), UIKit.mutationMult(b.Entry.Mutation)
		if ma ~= mb then
			return ma > mb
		end
		return tostring(a.Item.Name) < tostring(b.Item.Name)
	end)
	return groups
end

BuildController.Groups = trayGroups -- (for the castle's build screen)

local function pickFromTray(g)
	if canBuild() then
		BuildController.Begin(g.Entry)
	end
end

function BuildController.OpenTray()
	if not canBuild() then
		return
	end
	bar.ShowTray(trayGroups(), pickFromTray)
	setContext()
end

-- BUILD button / B: opens the tray; closes the tray or leaves build mode if either is open.
function BuildController.ToggleTray()
	local c = castle()
	if current or bar.TrayVisible() then
		BuildController.Stop()
	elseif c then
		c.Toggle()
	else
		BuildController.OpenTray()
	end
end

function BuildController.Rotate()
	local s = current
	if s then
		local stepDeg = s.Item.Kind == "Room" and 90 or P.RotateStep
		s.Rot = (s.Rot + stepDeg) % 360
	end
end

function BuildController.ToggleGrid()
	if not current then
		return
	end
	gridOn = not gridOn
	ui.SetGrid(gridOn, GRID)
	current.LastPos = nil
end

function BuildController.Confirm()
	local s = current
	if not s or s.Busy then
		return
	end
	if not s.Valid or not s.Spec then
		ui.Flash(tostring(s.Reason or "Can't place here"))
		return
	end
	s.Busy = true
	ui.SetBusy(true)
	local uid = s.Entry.Uid
	local spec = s.Spec
	if s.Move then
		spec = table.clone(s.Spec)
		spec.MoveId = s.Move.Id
		uid = ""
	end
	local stands = s.Ghost.Target
	local remote = s.Spot and RS.Remotes:FindFirstChild("TurretAsk") or placeRequest
	local okCall, ok, message = pcall(remote.InvokeServer, remote, s.Spot and s.Spot.Id or uid, spec)
	s.Busy = false
	ui.SetBusy(false)
	if okCall and ok then
		handOffDeckPreview(s) -- (stacked on a fortress: its rooms stay cut down)
	end
	if current ~= s then
		return -- cancelled while waiting
	end
	if s.Spot then
		if okCall and ok then
			finish(s)
		else
			ui.Flash(okCall and tostring(message or "Can't place it here") or "Placing failed, try again")
		end
		return
	end
	if s.Move then
		if okCall and ok then
			require(script.Parent.NotifyController).Toast(tostring(message or "Moved"), "success")
			finish(s)
		else
			ui.Flash(okCall and tostring(message or "Can't move it here") or "Moving failed, try again")
		end
		return
	end
	if s.Drag then
		if not (okCall and ok) then
			require(script.Parent.NotifyController).Toast(okCall and tostring(message or "Can't place here") or "Placing failed, try again", "error")
		end
		finish(s)
		if okCall and ok and stands and not spec.SwapId then secondPiece(s.Item, stands.Position) end
		return
	end
	if okCall and ok then
		s.Used[uid] = true
		if s.Item.Category == "Structure" then
			local nextEntries = sameItemEntries(s)
			if nextEntries[1] then
				continueWith(s, nextEntries[1])
				ui.Flash("Placed! " .. #nextEntries .. " more in your bag", true)
				return
			end
		end
		finish(s)
		if stands and not spec.SwapId then secondPiece(s.Item, stands.Position) end
	else
		ui.Flash(okCall and tostring(message or "Can't place here") or "Placing failed, try again")
	end
end

---------------------------------------------------------------- drag (TurretHotbarController)

-- Starts a drag session from a hotbar card. point = viewport point (UIS:GetMouseLocation() space).
function BuildController.BeginDrag(entry, point: Vector2?)
	if not canBuild() then
		return false
	end
	BuildController.Begin(entry, { Drag = true, Point = point })
	return current ~= nil and current.Drag
end

function BuildController.IsDragging(): boolean
	return current ~= nil and current.Drag == true
end

function BuildController.SetDragPoint(point: Vector2)
	if current and current.Drag then
		current.DragPos = point
	end
end

-- valid, status text, swapping (for the hotbar's floating chip)
function BuildController.DragStatus()
	local s = current
	if not s or not s.Drag then
		return false, "", false
	end
	local swapping = s.Spec ~= nil and s.Spec.SwapId ~= nil
	return s.Valid, tostring(s.Valid and (s.Reason or "Drop to place") or (s.Reason or "Can't place here")), swapping
end

-- Release over the world: place when the spot is good, else cancel with the reason.
function BuildController.Drop()
	local s = current
	if not s or not s.Drag then
		return
	end
	if s.Valid and s.Spec then
		task.spawn(BuildController.Confirm)
	else
		require(script.Parent.NotifyController).Toast(tostring(s.Reason or "Can't place here"), "error")
		BuildController.Stop()
	end
end

function BuildController:Start()
	local remotes = RS:WaitForChild("Remotes")
	placeRequest = remotes:WaitForChild("PlaceRequest")
	bar = BuildUI.Create({
		OnPlace = BuildController.Confirm,
		OnRotate = BuildController.Rotate,
		OnCancel = BuildController.Stop,
		OnGrid = BuildController.ToggleGrid,
		OnTrayClose = BuildController.Stop,
	})
	ui = bar

	local inputs = RS:WaitForChild("Inputs")
	context = inputs:WaitForChild("BuildContext", 10)
	if context then
		context.Enabled = false
		context:WaitForChild("Rotate").Pressed:Connect(BuildController.Rotate)
		context:WaitForChild("Cancel").Pressed:Connect(BuildController.Stop)
		context:WaitForChild("Confirm").Pressed:Connect(function()
			task.spawn(BuildController.Confirm)
		end)
		local grid = context:WaitForChild("ToggleGrid", 5)
		if grid then
			grid.Pressed:Connect(BuildController.ToggleGrid)
		end
	else
		warn("[BuildController] ReplicatedStorage.Inputs.BuildContext missing; keys disabled")
	end
	task.spawn(function()
		local play = inputs:WaitForChild("PlayContext", 10)
		local toggle = play and play:WaitForChild("ToggleBuild", 10)
		if toggle then
			toggle.Pressed:Connect(BuildController.ToggleTray)
		end
	end)

	-- Left click places (PC). Clicks on UI are game-processed and ignored.
	UIS.InputBegan:Connect(function(input, processed)
		if current and not current.Screen and not processed and input.UserInputType == Enum.UserInputType.MouseButton1
			and preferred() ~= Enum.PreferredInput.Touch then
			task.spawn(BuildController.Confirm)
		end
	end)

	-- Touch: tapping or dragging on the world moves the ghost (never places).
	local tracked = nil
	UIS.TouchStarted:Connect(function(input, processed)
		if current and not processed and not tracked then
			tracked = input
			current.TouchPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UIS.TouchMoved:Connect(function(input)
		if current and input == tracked then
			current.TouchPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UIS.TouchEnded:Connect(function(input)
		if input == tracked then
			tracked = nil
		end
	end)
	UIS.TouchTapInWorld:Connect(function(pos, processedByUI)
		if current and not processedByUI then
			current.TouchPos = pos
		end
	end)

	-- Keep a copy of the bag. If the item being placed left it, continue with another copy or stop.
	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		inventory = type(list) == "table" and list or {}
		if bar.TrayVisible() and not current then
			bar.ShowTray(trayGroups(), pickFromTray)
		end
		local s = current
		if not s or s.Move or s.Spot then
			return
		end
		for _, e in ipairs(inventory) do
			if e.Uid == s.Entry.Uid then
				ui.SetCount(#sameItemEntries(s))
				return
			end
		end
		s.Used[s.Entry.Uid] = true
		local nextEntries = sameItemEntries(s)
		if nextEntries[1] and not s.Busy then
			continueWith(s, nextEntries[1])
		elseif not s.Busy then
			finish(s)
		end
	end)
	local runState = RS:WaitForChild("RunState")
	runState:GetAttributeChangedSignal("State"):Connect(function()
		if not canBuild() then
			BuildController.Stop()
		end
	end)
	player.CharacterRemoving:Connect(BuildController.Stop)
end

return BuildController
