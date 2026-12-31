-- HumanShotFx: a player flying out of the human cannonball, on every screen (the server decides where: Services.HumanShot,
-- Remotes.ManRide), and the ring on the ground that shows the one in the barrel where they will come down.
-- The body is anchored by the server while it flies; each client moves it by Util.RideMath, so all see the same flight:
-- head first, then a flip onto the feet. Controllers.ManningController runs this (it owns the camera and the barrel).
--   Start(onMine)       onMine() is called when it is you who flies
--   Flying(userId) -> boolean
--   Mark(point, radius) every frame in the barrel: the ring lies there; Mark(nil) puts it away
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local R = require(RS.Shared.Data.Manning).Ride
local RideMath = require(RS.Shared.Util.RideMath)
local UIKit = require(script.Parent.UIKit)

local HumanShotFx = {}
local rides = {} -- [user id] = { Root, From, To, At (server time), S, Arc }

function HumanShotFx.Flying(userId: number): boolean
	return rides[userId] ~= nil
end

-- before the camera, so your own follows your body
local function step()
	local now = workspace:GetServerTimeNow()
	for id, r in pairs(rides) do
		local root = r.Root
		local k = (now - r.At) / r.S
		-- down when the server lets go of the body (it puts it on the same spot), or when that word doesn't come
		if not root.Parent or (k >= 1 and not root.Anchored) or now > r.At + r.S + R.HoldOn then
			rides[id] = nil
		elseif root.Anchored then
			root.CFrame = RideMath.Pose(r.From, r.To, r.Arc, k)
		end
	end
	if next(rides) == nil then RunService:UnbindFromRenderStep("HumanShot") end
end

---------------------------------------------------------------- the ring where you come down
local DOTS = 16
local ring = nil -- { Folder, Parts, Shown }
local function makeRing()
	local fx = workspace:FindFirstChild("ClientFx")
	if not fx then
		fx = UIKit.new("Folder", { Name = "ClientFx" }, workspace)
	end
	local folder = UIKit.new("Folder", { Name = "LandingRing" }, fx)
	local parts = {}
	for i = 1, DOTS do
		parts[i] = UIKit.new("Part", {
			Name = "Dot", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = i % 2 == 0 and UIKit.T.Color.Red or UIKit.T.Color.Text, Size = Vector3.new(1.5, 0.3, 0.6),
		}, folder)
	end
	return { Folder = folder, Parts = parts, CF = table.create(DOTS) }
end
function HumanShotFx.Mark(point: Vector3?, radius: number?)
	if not point then
		if ring then ring.Folder:Destroy() end
		ring = nil
		return
	end
	ring = ring or makeRing()
	local turn, r = os.clock() * 0.8, (radius or 8) * (1 + 0.04 * math.sin(os.clock() * 6))
	for i = 1, DOTS do
		local a = turn + i / DOTS * 2 * math.pi
		ring.CF[i] = CFrame.new(point + Vector3.new(math.cos(a) * r, 0.25, math.sin(a) * r)) * CFrame.Angles(0, -a - math.pi / 2, 0)
	end
	workspace:BulkMoveTo(ring.Parts, ring.CF, Enum.BulkMoveMode.FireCFrameChanged)
end

function HumanShotFx.Start(onMine)
	task.spawn(function()
		local remote = RS:WaitForChild("Remotes"):WaitForChild("ManRide", math.huge)
		remote.OnClientEvent:Connect(function(userId, from, to, at, seconds, arc)
			local pl = Players:GetPlayerByUserId(userId)
			local root = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if not root then return end
			if next(rides) == nil then
				RunService:BindToRenderStep("HumanShot", Enum.RenderPriority.Camera.Value - 2, step)
			end
			rides[userId] = { Root = root, From = from, To = to, At = at, S = math.max(seconds, 0.1), Arc = arc }
			if pl == Players.LocalPlayer and onMine then onMine() end
		end)
	end)
end

return HumanShotFx
