-- HumanShotFx: a player flying out of the human cannonball, on every screen (the server decides where: Services.HumanShot,
-- Remotes.ManRide), and the ring on the ground that shows the one in the barrel where they will come down.
-- The body is anchored by the server while it flies; each client moves it by Util.RideMath, so all see the same flight:
-- head first, then a flip onto the feet. Controllers.ManningController runs this (it owns the camera and the barrel).
--   Start(onMine)       onMine() is called when it is you who flies
--   Flying(userId) -> boolean
--   Mark(point, radius) every frame in the barrel: the ring lies there; Mark(nil) puts it away
-- A pilot's round trip (HumanShot.Trip; the last argument of ManRide says what it is about) is drawn from the same message: out with somersaults, down
-- on the feet or the belly, back on the rope into the barrel.
--   Mine(seconds, arc, to, flip) -> ride    you, at once, before the server knows (Controllers.TurretPilots.HumanCannonball): it writes ride.To (where
--                       you steer to, the root part standing there) and ride.Flips; the server's word wins at the end
--   Never()             your own didn't happen after all (it coughed): back in the barrel
--   Of(userId) -> ride: { From, To, At, S, Arc, Flip, Flips, Down ("Feet", "Belly"), Seat (on the way back) } or nil
--   Seat(userId, cf)    every frame from ManningController: where the seat is, with the barrel turned as you see it
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local R = require(RS.Shared.Data.Manning).Ride
local RideMath = require(RS.Shared.Util.RideMath)
local ManningAim = require(RS.Shared.Util.ManningAim)
local UIKit = require(script.Parent.UIKit)

local HumanShotFx = {}
local rides = {} -- [user id] = { Root, From, To, At (server time), S, Arc }; a pilot's has more
local SURE = 0.6 -- seconds a shot of your own waits for the server's word: without it you never left

function HumanShotFx.Flying(userId: number): boolean
	return rides[userId] ~= nil
end

-- where a pilot's body is on its round trip; nil: it is over
local function trip(r, root, now: number, dt: number): CFrame?
	if not root.Parent or not root.Anchored or not r.Sure and now > r.At + SURE then return nil end
	local k = (now - r.At) / r.S
	if r.Seat then
		return k < 1 and RideMath.Home(r.From, r.Turned or r.Seat, r.Arc, k) or nil
	end
	if now > r.At + r.S + R.HoldOn then return nil end
	if r.Server then
		-- your own hand is ahead of the server's word by the way there and back; where you come down is what it says
		local off = (r.Server - r.To).Magnitude
		if not r.Mine or k > 0.82 or off > 14 then r.To = r.To:Lerp(r.Server, 1 - math.exp(-14 * dt)) end
	end
	if k < 1 then return RideMath.Trip(r.From, r.To, r.Arc, k, RideMath.Turn(r.Flips, r.Flip, now)) end
	-- (your own: as you saw it yourself; the word it comes with is out already)
	local down = not r.Mine and r.Down or RideMath.Clean(r.Flips, r.Flip, r.At + r.S) and "Feet" or "Belly"
	local stand = RideMath.Trip(r.From, r.Down and r.Server or r.To, r.Arc, 1, 0)
	return down == "Belly" and RideMath.Belly(stand, r.Up) or stand
end

-- before the camera, so your own follows your body
local function step(dt: number)
	local now = workspace:GetServerTimeNow()
	for id, r in pairs(rides) do
		local root = r.Root
		if r.Flips then
			local cf = trip(r, root, now, dt)
			if cf then
				root.CFrame, r.Shown = cf, cf
			else
				rides[id] = nil
			end
			continue
		end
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

---------------------------------------------------------------- a pilot's round trip
function HumanShotFx.Of(userId: number) return rides[userId] end
function HumanShotFx.Seat(userId: number, cf: CFrame)
	local r = rides[userId]
	if r then r.Turned = cf end
end

local function add(userId: number, r)
	if next(rides) == nil then RunService:BindToRenderStep("HumanShot", Enum.RenderPriority.Camera.Value - 2, step) end
	rides[userId] = r
	return r
end

local function height(root): number -- of its middle over the soles
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	return hum and ManningAim.RootAbove(hum, root) + 0.1 or 3
end

function HumanShotFx.Mine(seconds: number, arc: number, spot: Vector3, flip: number)
	local me = Players.LocalPlayer
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root.Anchored or rides[me.UserId] then return nil end
	local up = height(root)
	return add(me.UserId, { Mine = true, Root = root, From = root.Position, To = spot + Vector3.new(0, up, 0), Up = up, At = workspace:GetServerTimeNow(),
		S = seconds, Arc = arc, Flip = flip, Flips = {} })
end

function HumanShotFx.Never()
	local r = rides[Players.LocalPlayer.UserId]
	if r and r.Mine and not r.Sure then r.At = -math.huge end
end

-- the server's word about a trip
local function told(userId: number, root, from, to: Vector3, at: number, seconds: number, arc: number, o)
	local r = rides[userId]
	if o.Seat then
		if not (r and r.Flips) then r = add(userId, { Root = root, Up = 3, Flips = {} }) end
		-- (from where it was drawn last: the server may have it in the barrel already)
		r.Seat, r.From, r.To, r.Arc, r.S, r.Sure, r.Turned = o.Seat, r.Shown or CFrame.new(from), to, arc, seconds, true, nil
		r.At = r.Mine and workspace:GetServerTimeNow() or at -- (yours: from where you see yourself lie)
		return
	end
	local same = r and r.Flips and not r.Seat and (r.Mine or r.At == at)
	if not same then
		r = add(userId, { Root = root, From = root.Position, To = to, Up = height(root), At = at, S = math.max(seconds, 0.1), Arc = arc, Flips = {} })
	end
	r.Sure, r.Server, r.Flip, r.Down = true, to, o.Flip, o.Down
	if not r.Mine then r.Flips = o.Flips end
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
		remote.OnClientEvent:Connect(function(userId, from, to, at, seconds, arc, trips)
			local pl = Players:GetPlayerByUserId(userId)
			local root = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if not root then return end
			if trips then return told(userId, root, from, to, at, seconds, arc, trips) end
			add(userId, { Root = root, From = from, To = to, At = at, S = math.max(seconds, 0.1), Arc = arc })
			if pl == Players.LocalPlayer and onMine then onMine() end
		end)
	end)
end

return HumanShotFx
