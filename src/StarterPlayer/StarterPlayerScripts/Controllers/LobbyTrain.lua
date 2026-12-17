-- LobbyTrain: runs the little train of the Grasslands portal (MapTools.LobbyPortalScapes) on the client.
-- The Train model carries Center (CFrame), Radius, Speed (rad/s) and Spacing (rad between cars); each car model
-- has Index (0 = engine). Cars face -Z, which is the direction of travel for a growing angle.
local RunService = game:GetService("RunService")

local LobbyTrain = {}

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

function LobbyTrain.Setup(ctx)
	local scapes = ctx.Lobby:WaitForChild("PortalScapes", 30)
	if not scapes then return end
	local trains = {}
	for _, d in ipairs(scapes:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Train" and typeof(d:GetAttribute("Center")) == "CFrame" then
			local cars = {}
			for _, c in ipairs(d:GetChildren()) do
				local root = c:IsA("Model") and (c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart", true))
				if root then
					-- weld the car to one anchored root here on the client: moving it moves one part, not each
					for _, p in ipairs(c:GetDescendants()) do
						if p:IsA("BasePart") and p ~= root then
							p.Anchored = false
							local w = Instance.new("WeldConstraint")
							w.Part0, w.Part1 = root, p
							w.Parent = p
						end
					end
					root.Anchored = true
					table.insert(cars, { Root = root, RootOff = c:GetPivot():ToObjectSpace(root.CFrame),
						Index = c:GetAttribute("Index") or 0 })
				end
			end
			table.insert(trains, {
				Center = d:GetAttribute("Center"), Radius = d:GetAttribute("Radius") or 16,
				Speed = d:GetAttribute("Speed") or 0.3, Spacing = d:GetAttribute("Spacing") or 0.36, Cars = cars,
			})
		end
	end
	if #trains == 0 then return end
	local t0 = os.clock()
	local RANGE = 260 -- studs from the camera; past it the train stands still (it picks up where the clock says)
	local roots, cframes = {}, {}
	local frame = 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ctx.Alive() then conn:Disconnect() return end
		local t = os.clock() - t0
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position
		frame += 1
		table.clear(roots)
		table.clear(cframes)
		for _, tr in ipairs(trains) do
			if camPos and (tr.Center.Position - camPos).Magnitude > RANGE + tr.Radius then continue end
			if cam then
				local seen, dist = inView(cam, tr.Center.Position, tr.Radius + 8)
				if not seen or frame % moveEvery(dist) ~= 0 then continue end
			end
			for _, car in ipairs(tr.Cars) do
				local a = t * tr.Speed - car.Index * tr.Spacing
				roots[#roots + 1] = car.Root
				cframes[#cframes + 1] = tr.Center * CFrame.Angles(0, a, 0) * CFrame.new(tr.Radius, 0, 0) * car.RootOff
			end
		end
		if #roots > 0 then
			workspace:BulkMoveTo(roots, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return LobbyTrain
