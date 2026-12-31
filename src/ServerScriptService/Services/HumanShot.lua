-- HumanShot: the player who climbed into the human cannonball is its shot (user requests 2026-12-31, "replace all previous
-- turrets with these ideas", "make them all unique and fun and crazy"; docs/design-review/castle/TURRET-BUILD.md). They climb in
-- like onto any turret (Services.ManningService); its act fires them with t:Ride (Services.TurretActs). This decides where they
-- come down and puts them there. Tuning: Data.Manning Ride. The flight is drawn by every client (Remotes.ManRide,
-- Controllers.HumanShotFx) from Util.RideMath; the server keeps the body anchored till it lands, so nothing can throw it off.
--   Spot(at, rootUp) -> the nearest safe spot: open ground with nothing over it, room to stand, on the map; or nil
--   Fly(m, land, arc, seconds)   m = the gunner's record of ManningService; land = where the root part ends up
--   IsFlying(player)
-- Nobody can be hurt from the shot till Ride.Shield seconds after the landing. Gold in reach of the landing comes as always
-- (CoinDropService looks where the server has the body).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local R = require(Shared:WaitForChild("Data"):WaitForChild("Manning")).Ride
local RideMath = require(Shared:WaitForChild("Util"):WaitForChild("RideMath"))
local PlacementRules = require(Shared.Util:WaitForChild("PlacementRules"))
local RunState = RS:WaitForChild("RunState")
local CombatService = require(script.Parent.CombatService)

local HumanShot = {}
local flights = {} -- [player] = { M, From, To (CFrame), Conns }
local remote

---------------------------------------------------------------- where it is safe to land
local solid = RaycastParams.new() -- everything solid but people, monsters and effects
solid.FilterType = Enum.RaycastFilterType.Exclude
solid.RespectCanCollide = true
local around = OverlapParams.new() -- the same, for what stands beside the spot
around.FilterType = Enum.RaycastFilterType.Exclude
around.RespectCanCollide = true
around.MaxParts = 1

local BODY = Vector3.new(3, 5.2, 3) -- room for a body; a kerb or a root under its feet doesn't count
local function free(p: Vector3, near: number): Vector3?
	if p.X * p.X + p.Z * p.Z > R.MaxRadius * R.MaxRadius then return nil end
	-- from high up: the first thing under the sky must be open ground, not a roof, a tree or water
	local hit = workspace:Raycast(Vector3.new(p.X, near + R.Sky, p.Z), Vector3.new(0, -R.Sky - 80, 0), solid)
	if not hit or hit.Normal.Y < R.Steep or hit.Material == Enum.Material.Water then return nil end
	local placed = workspace:FindFirstChild("Placed")
	if placed and hit.Instance and hit.Instance:IsDescendantOf(placed) then return nil end
	if math.abs(hit.Position.Y - near) > R.Climb then return nil end
	local y = hit.Position.Y
	local box = CFrame.new(p.X, y + 0.8 + BODY.Y / 2, p.Z)
	if PlacementRules.Overlaps(box, BODY, nil) or #workspace:GetPartBoundsInBox(box, BODY, around) > 0 then return nil end
	return Vector3.new(p.X, y, p.Z)
end

function HumanShot.Spot(at: Vector3): Vector3?
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ex, pl.Character) end
	end
	for _, n in ipairs({ "Enemies", "DyingEnemies", "ClientFx" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	solid.FilterDescendantsInstances, around.FilterDescendantsInstances = ex, ex
	for _, p in ipairs(RideMath.Spots(at, R.Search, R.Step)) do
		local spot = free(p, at.Y)
		if spot then return spot end
	end
	return nil
end

---------------------------------------------------------------- in the air
function HumanShot.IsFlying(player): boolean
	return flights[player] ~= nil
end

-- The flight is over: down at its spot (or where another script has put the body meanwhile), free to run.
local function land(player, f)
	if flights[player] ~= f then return end
	flights[player] = nil
	for _, c in ipairs(f.Conns) do c:Disconnect() end
	local ch, hum, root = f.M.Character, f.M.Hum, f.M.Root
	if not (ch and ch.Parent and root and root.Parent) then return end
	if hum and hum.Health > 0 and (root.Position - f.From).Magnitude < 2 then
		-- (something was built there while they flew: the next spot)
		local again = HumanShot.Spot(f.To.Position - Vector3.new(0, f.Up, 0))
		local to = again and again + Vector3.new(0, f.Up, 0) or f.To.Position
		ch:PivotTo(CFrame.lookAt(to, to + f.To.LookVector))
	end
	root.Anchored = false
	if player.Parent then pcall(function() root:SetNetworkOwner(player) end) end
	if hum and hum.Parent then hum.AutoRotate = f.M.AutoRotate ~= false end
end

function HumanShot.Fly(m, spot: Vector3, arc: number, seconds: number)
	local player, root = m.Player, m.Root
	local up = m.Seat.RootUp + 0.1
	local from, to = root.Position, spot + Vector3.new(0, up, 0)
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
	local f = { M = m, From = from, To = CFrame.lookAt(to, to + dir), Up = up, Conns = {} }
	flights[player] = f
	CombatService:PullShield(player, seconds + R.Shield)
	remote:FireAllClients(player.UserId, from, to, workspace:GetServerTimeNow(), seconds, arc)
	table.insert(f.Conns, m.Hum.Died:Connect(function() land(player, f) end))
	table.insert(f.Conns, RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if st ~= "Wave" and st ~= "Intermission" then land(player, f) end
	end))
	task.delay(seconds, land, player, f)
end

function HumanShot.Init()
	local Remotes = RS:WaitForChild("Remotes")
	remote = Remotes:FindFirstChild("ManRide")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "ManRide"
		remote.Parent = Remotes
	end
	Players.PlayerRemoving:Connect(function(player)
		local f = flights[player]
		if f then
			flights[player] = nil
			for _, c in ipairs(f.Conns) do c:Disconnect() end
		end
	end)
end

return HumanShot
