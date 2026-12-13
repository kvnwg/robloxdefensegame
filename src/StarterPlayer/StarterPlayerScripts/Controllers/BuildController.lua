-- BuildController: build mode for placing turrets and structures from the inventory.
-- InventoryController calls BuildController.Begin(entry) (entry = {Uid, ItemId, Mutation, ...}).
-- The ghost follows the mouse on PC, or the last touch on the world on mobile (touch never places).
-- Turrets snap to free compatible room/platform slots within SLOT_SNAP studs; rooms snap edge to edge.
-- Keys come from the ReplicatedStorage.Inputs.BuildContext input actions (R rotate, Q/Backspace cancel,
-- gamepad R2 place); left click places on PC; PLACE / ROTATE / CANCEL buttons always show.
-- The server decides: PlaceRequest:InvokeServer(uid, spec) -> ok, message.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemModels = require(RS.Shared.Util.ItemModels)
local PlacementRules = require(RS.Shared.Util.PlacementRules)
local GameConfig = require(RS.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local BuildGhost = require(script.Parent.BuildGhost)
local BuildUI = require(script.Parent.BuildUI)

local SLOT_SNAP = 4
local CHECK_INTERVAL = 0.05
local FORCE_INTERVAL = 0.5
local MOVE_EPS = 0.25

local BuildController = {}
local current = nil -- active build session (nil when not building)
local ui, context, placeRequest

local function isTouch()
	return UIS.PreferredInput == Enum.PreferredInput.Touch
end

local function placedFolder()
	return workspace:FindFirstChild("Placed")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function castRay(ray: Ray)
	local list = { workspace.Terrain }
	local placed = placedFolder()
	if placed then
		table.insert(list, placed)
	end
	rayParams.FilterDescendantsInstances = list
	return workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)
end

-- Free slots on placed rooms/platforms that this turret can mount on: { {Host, Name, Pos} }
local function freeSlots(item)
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
				if slotType and table.find(item.Mounts or {}, slotType) and not host:GetAttribute("Used_" .. a.Name) then
					table.insert(list, { Host = host, Name = a.Name, Pos = a.WorldPosition })
				end
			end
		end
	end
	return list
end

local function clearMarkers(s)
	for _, m in ipairs(s.Markers) do
		m:Destroy()
	end
	s.Markers = {}
end

local function refreshMarkers(s)
	clearMarkers(s)
	s.Slots = freeSlots(s.Item)
	for i, slot in ipairs(s.Slots) do
		if i > 80 then
			break
		end
		local p = Instance.new("Part")
		p.Name = "SlotMarker"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.9, 0.9, 0.9)
		p.Material = Enum.Material.Neon
		p.Color = UIKit.Yellow
		p.Transparency = 0.25
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = CFrame.new(slot.Pos + Vector3.new(0, 0.45, 0))
		p.Parent = BuildGhost.Folder()
		table.insert(s.Markers, p)
	end
end

-- Decide where the item would go for the current target point. Sets s.Spec / s.Valid / s.Reason.
local function evaluate(s)
	local item, target = s.Item, s.Target
	local size = ItemModels.Size(item)
	local result, reason, spec, cf

	local best, bestD = nil, SLOT_SNAP
	for _, slot in ipairs(s.Slots) do
		local d = (slot.Pos - target).Magnitude
		if d < bestD and slot.Host.Parent then
			best, bestD = slot, d
		end
	end

	if best then
		result, reason = PlacementRules.SlotPlacement(item, best.Host, best.Name)
		spec = { HostId = best.Host:GetAttribute("PlacedId"), Slot = best.Name }
		cf = result and result.CFrame or CFrame.new(best.Pos + Vector3.new(0, size.Y / 2, 0))
	else
		local x, z, rot = target.X, target.Z, s.Rot
		if item.Kind == "Room" then
			x, z, rot = PlacementRules.SnapRoom(item, x, z, rot)
		end
		if item.Category == "Turret" and not table.find(item.Mounts or {}, "Ground") then
			reason = "Point at a yellow slot on a room or platform"
		else
			result, reason = PlacementRules.GroundPlacement(item, x, z, rot, nil)
		end
		spec = { X = x, Z = z, Rotation = rot }
		cf = result and result.CFrame or (CFrame.new(x, target.Y + size.Y / 2, z) * CFrame.Angles(0, math.rad(rot), 0))
	end

	s.Valid = result ~= nil
	s.Reason = reason
	s.Spec = s.Valid and spec or nil
	s.Ghost:Show(cf, result, s.Valid)
	ui.SetStatus(s.Valid, s.Valid and "Good spot!" or tostring(reason or "Can't place here"))
end

local function targetRay(s)
	local cam = workspace.CurrentCamera
	if isTouch() then
		if s.TouchPos then
			return cam:ScreenPointToRay(s.TouchPos.X, s.TouchPos.Y)
		end
		local vp = cam.ViewportSize
		return cam:ViewportPointToRay(vp.X / 2, vp.Y * 0.6)
	end
	local m = UIS:GetMouseLocation()
	return cam:ViewportPointToRay(m.X, m.Y)
end

local function step()
	local s = current
	if not s then
		return
	end
	local now = os.clock()
	if now - s.LastMarkers > FORCE_INTERVAL then
		s.LastMarkers = now
		refreshMarkers(s)
	end
	local hit = castRay(targetRay(s))
	if not hit then
		ui.SetStatus(false, "Point at the ground")
		s.Valid, s.Spec = false, nil
		return
	end
	s.Target = hit.Position
	local moved = not s.LastPos or (hit.Position - s.LastPos).Magnitude > MOVE_EPS or s.Rot ~= s.LastRot
	local since = now - s.LastCheck
	if (moved and since >= CHECK_INTERVAL) or since >= FORCE_INTERVAL then
		s.LastPos, s.LastRot, s.LastCheck = hit.Position, s.Rot, now
		evaluate(s)
	end
end

function BuildController.IsBuilding(): boolean
	return current ~= nil
end

function BuildController.Stop()
	local s = current
	if not s then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep("BuildPreview")
	clearMarkers(s)
	s.Ghost:Destroy()
	if context then
		context.Enabled = false
	end
	ui.Hide()
end

function BuildController.Begin(entry)
	local item = entry and ItemCatalog.ById[entry.ItemId]
	if not item or (item.Category ~= "Turret" and item.Category ~= "Structure") then
		return
	end
	BuildController.Stop()
	local s = {
		Entry = entry, Item = item, Rot = 0, Markers = {}, Slots = {},
		LastCheck = 0, LastMarkers = 0, Valid = false, Busy = false,
		Target = Vector3.zero,
	}
	s.Ghost = BuildGhost.new(item, entry.Mutation)
	current = s
	if context then
		context.Enabled = true
	end
	ui.Show(item, entry.Mutation)
	RunService:BindToRenderStep("BuildPreview", Enum.RenderPriority.Camera.Value + 1, step)
end

function BuildController.Rotate()
	local s = current
	if s then
		local stepDeg = s.Item.Kind == "Room" and 90 or GameConfig.Placement.RotateStep
		s.Rot = (s.Rot + stepDeg) % 360
	end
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
	local okCall, ok, message = pcall(placeRequest.InvokeServer, placeRequest, s.Entry.Uid, s.Spec)
	s.Busy = false
	ui.SetBusy(false)
	if current ~= s then
		return -- cancelled while waiting
	end
	if okCall and ok then
		BuildController.Stop()
	else
		ui.Flash(okCall and tostring(message or "Can't place here") or "Placing failed, try again")
	end
end

function BuildController:Start()
	local player = Players.LocalPlayer
	local remotes = RS:WaitForChild("Remotes")
	placeRequest = remotes:WaitForChild("PlaceRequest")
	ui = BuildUI.Create({
		OnPlace = BuildController.Confirm,
		OnRotate = BuildController.Rotate,
		OnCancel = BuildController.Stop,
	})

	local inputs = RS:WaitForChild("Inputs")
	context = inputs:WaitForChild("BuildContext", 10)
	if context then
		context.Enabled = false
		context:WaitForChild("Rotate").Pressed:Connect(BuildController.Rotate)
		context:WaitForChild("Cancel").Pressed:Connect(BuildController.Stop)
		context:WaitForChild("Confirm").Pressed:Connect(function()
			task.spawn(BuildController.Confirm)
		end)
	else
		warn("[BuildController] ReplicatedStorage.Inputs.BuildContext missing; keys disabled")
	end

	-- Left click places (PC). Clicks on UI are game-processed and ignored.
	UIS.InputBegan:Connect(function(input, processed)
		if current and not processed and input.UserInputType == Enum.UserInputType.MouseButton1 and not isTouch() then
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

	-- Leave build mode if the item left the inventory or the run ended.
	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		if not current or type(list) ~= "table" then
			return
		end
		for _, e in ipairs(list) do
			if e.Uid == current.Entry.Uid then
				return
			end
		end
		BuildController.Stop()
	end)
	local runState = RS:WaitForChild("RunState")
	runState:GetAttributeChangedSignal("State"):Connect(function()
		local st = runState:GetAttribute("State")
		if st ~= "Intermission" and st ~= "Wave" then
			BuildController.Stop()
		end
	end)
	player.CharacterRemoving:Connect(BuildController.Stop)
end

return BuildController
