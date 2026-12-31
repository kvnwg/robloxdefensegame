-- HumanShot: the player who climbed into the human cannonball is its shot (user requests 2026-12-31, "replace all previous
-- turrets with these ideas", "make them all unique and fun and crazy"; docs/design-review/castle/TURRET-BUILD.md). They climb in
-- like onto any turret (Services.ManningService); its act fires them with t:Ride (Services.TurretActs). This decides where they
-- come down and puts them there. Tuning: Data.Manning Ride. The flight is drawn by every client (Remotes.ManRide,
-- Controllers.HumanShotFx) from Util.RideMath; the server keeps the body anchored till it lands, so nothing can throw it off.
--   Spot(at, rootUp) -> the nearest safe spot: open ground with nothing over it, room to stand, on the map; or nil
--   Fly(m, land, arc, seconds)   m = the gunner's record of ManningService; land = where the root part ends up
--   IsFlying(player)
-- Its pilot (Act.Pilot; docs/design-review/piloting/NOTE.md "how the player's own body stays safe") stays on the turret and makes round trips:
--   Trip(m, at, arc, seconds, o) -> trip, or nil (nowhere safe near there). Out, down, and back into the barrel on a rope.
--     o = { Speed, Lock (steering: studs a second, not in the last seconds), Flip (seconds a somersault takes), Stay, Flat (seconds on the
--     ground, after a belly flop), Back, Hop (seconds and studs high on the way back), Down(spot, flips, clean), Home(), Gone() (it ended some
--     other way), Leave(why) (off the turret: ManningService:Dismount) }
--   trip:Steer(point, dt)        the pilot wants to come down there now;  trip:Flip() -> began one;  trip.Spot = where it will be
--   LetGo(player, why) -> true   they got off (or the turret has gone) on the way: this puts them down and sets them free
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

local PilotMoves = require(Shared.Util:WaitForChild("PilotMoves"))

local HumanShot = {}
local LATE = 0.04 -- seconds a click may have been late on its way: who landed on their feet on their own screen did
local flights = {} -- [player] = { M, From, To (CFrame), Conns }; a trip has more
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

-- reach: look no farther than this from it (Ride.Search)
function HumanShot.Spot(at: Vector3, reach: number?): Vector3?
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ex, pl.Character) end
	end
	for _, n in ipairs({ "Enemies", "DyingEnemies", "ClientFx" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	solid.FilterDescendantsInstances, around.FilterDescendantsInstances = ex, ex
	for _, p in ipairs(RideMath.Spots(at, reach or R.Search, R.Step)) do
		local spot = free(p, at.Y)
		if spot then return spot end
	end
	return nil
end

---------------------------------------------------------------- in the air
function HumanShot.IsFlying(player): boolean
	return flights[player] ~= nil
end

-- free to run again, where they are
local function release(player, f)
	local hum, root = f.M.Hum, f.M.Root
	root.Anchored = false
	if player.Parent then pcall(function() root:SetNetworkOwner(player) end) end
	if hum and hum.Parent then hum.AutoRotate = f.M.AutoRotate ~= false end
end

local function forget(player, f)
	flights[player] = nil
	for _, c in ipairs(f.Conns) do c:Disconnect() end
	if f.O and not f.Free then f.O.Gone() end
end

-- The flight is over: down at its spot (or where another script has put the body meanwhile), free to run.
local function land(player, f)
	if flights[player] ~= f then return end
	forget(player, f)
	local ch, hum, root = f.M.Character, f.M.Hum, f.M.Root
	if not (ch and ch.Parent and root and root.Parent) then return end
	if hum and hum.Health > 0 and (root.Position - f.From).Magnitude < 2 then
		-- (something was built there while they flew: the next spot)
		local again = HumanShot.Spot(f.To.Position - Vector3.new(0, f.Up, 0))
		local to = again and again + Vector3.new(0, f.Up, 0) or f.To.Position
		ch:PivotTo(CFrame.lookAt(to, to + f.To.LookVector))
	end
	release(player, f)
end

local function standing(from: Vector3, to: Vector3): CFrame -- there, looking the way they came
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	return CFrame.lookAt(to, to + (dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)))
end

function HumanShot.Fly(m, spot: Vector3, arc: number, seconds: number)
	local player, root = m.Player, m.Root
	local up = m.Seat.RootUp + 0.1
	local from, to = root.Position, spot + Vector3.new(0, up, 0)
	local f = { M = m, From = from, To = standing(from, to), Up = up, Conns = {} }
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

---------------------------------------------------------------- the round trip of a pilot
local Trip = {}
Trip.__index = Trip

-- What clients draw it from, all of it every time (so nothing is wrong for long): the same flight as before when `at` is the same.
-- the last argument = { Flip, Flips (when each began: server time), Down = "Feet" or "Belly" (it has landed), Seat (the way back: into this) }
function Trip:_tell(more)
	local o = more or {}
	o.Flip, o.Flips = self.O.Flip, self.Flips
	self.ToldAt = os.clock()
	remote:FireAllClients(self.M.Player.UserId, self.From, self.To.Position, self.At, self.S, self.Arc, o)
end

function Trip:_on(): boolean return flights[self.M.Player] == self end

-- Another script has put the body somewhere (or it is no longer held): it stays there, free, off the turret.
function Trip:_moved(): boolean
	local root = self.M.Root
	if root and root.Parent and root.Anchored and (root.Position - self.Rest).Magnitude < 2 then return false end
	self.O.Leave("moved") -- (asks LetGo)
	return true
end

function Trip:_put(cf: CFrame)
	self.M.Character:PivotTo(cf)
	self.Rest = cf.Position
end

function Trip:_down()
	if not self:_on() then return end
	if self.Free then return land(self.M.Player, self) end
	if self:_moved() then return end
	local ground = self.To.Position - Vector3.new(0, self.Up, 0)
	local spot = HumanShot.Spot(ground) or ground -- (something was built there while they flew)
	self.To = standing(self.From, spot + Vector3.new(0, self.Up, 0))
	self.Phase, self.Spot = "Down", spot
	self:_put(self.To)
	local clean = RideMath.Clean(self.Flips, self.O.Flip, self.At + self.S + LATE)
	self:_tell({ Down = clean and "Feet" or "Belly" })
	self.O.Down(spot, #self.Flips, clean)
	task.delay(clean and self.O.Stay or self.O.Flat, self._back, self)
end

function Trip:_back()
	if not self:_on() or self:_moved() then return end
	self.Phase = "Back"
	local from, seat = self.To.Position, self.M.Seat.RootCF
	self:_put(seat)
	self.From, self.To, self.At, self.S, self.Arc = from, seat, workspace:GetServerTimeNow(), self.O.Back, self.O.Hop
	self:_tell({ Seat = seat })
	task.delay(self.S, self._home, self)
end

function Trip:_home()
	if not self:_on() or self:_moved() then return end
	flights[self.M.Player] = nil
	for _, c in ipairs(self.Conns) do c:Disconnect() end
	self.O.Home()
end

function Trip:Steer(point: Vector3, dt: number)
	if self.Phase ~= "Out" or self.Free then return end
	local now = os.clock()
	if self.Until - now < self.O.Lock then return end
	PilotMoves.Follow(self, point.X, point.Z, dt, self.O.Speed, 3)
	if now < self.LookAt then return end
	self.LookAt = now + 0.1
	local spot = HumanShot.Spot(Vector3.new(self.X, point.Y, self.Z), R.Step * 2)
	if not spot or (spot - self.Spot).Magnitude < 0.75 then return end
	self.Spot = spot
	self.To = standing(self.From, spot + Vector3.new(0, self.Up, 0))
	self:_tell()
end

function Trip:Flip(): boolean
	if self.Phase ~= "Out" or self.Free then return false end
	local now, last = workspace:GetServerTimeNow(), self.Flips[#self.Flips]
	-- (a hair early counts from the end of the one before: the message was quicker than the last one)
	if now >= self.At + self.S or last and now < last + self.O.Flip * 0.85 then return false end
	table.insert(self.Flips, last and math.max(now, last + self.O.Flip) or now)
	self:_tell()
	return true
end

function HumanShot.Trip(m, at: Vector3, arc: number, seconds: number, o)
	local player, root = m.Player, m.Root
	local spot = not flights[player] and HumanShot.Spot(at)
	if not spot then return nil end
	local up, now = m.Seat.RootUp + 0.1, os.clock()
	local f = setmetatable({
		M = m, O = o, From = root.Position, Rest = root.Position, To = standing(root.Position, spot + Vector3.new(0, up, 0)), Up = up, Conns = {},
		Phase = "Out", Spot = spot, X = spot.X, Z = spot.Z, Arc = arc, S = seconds, At = workspace:GetServerTimeNow(), Until = now + seconds,
		LookAt = now + 0.1, Flips = {},
	}, Trip)
	flights[player] = f
	CombatService:PullShield(player, seconds + o.Flat + o.Back)
	f:_tell()
	table.insert(f.Conns, m.Hum.Died:Connect(function() land(player, f) end))
	table.insert(f.Conns, RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if st ~= "Wave" and st ~= "Intermission" then o.Leave("run") end
	end))
	task.delay(seconds, f._down, f)
	return f
end

function HumanShot.LetGo(player, why: string): boolean
	local f = flights[player]
	if not (f and f.O) then return false end
	if why == "died" or why == "left" or why == "moved" or f.Phase == "Back" then
		forget(player, f) -- (the rest is Dismount's: free where they are, or put down beside the turret)
		return false
	end
	if f.Phase == "Out" then
		f.Free = true -- no way back: they come down as they were going to, and are free there
		f.O.Gone()
		if why == "run" then land(player, f) end
	else
		forget(player, f)
		release(player, f)
	end
	return true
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
