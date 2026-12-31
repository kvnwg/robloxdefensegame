--!nocheck
-- ride_tests.luau: the player who is the shot (the human cannonball), on the game's own ManningService, HumanShot, TurretActs and
-- RideMath: climbing in, being fired, landing only where it is safe, and everything that can go wrong on the way. Also that
-- manning any other turret (D27) is as it was.
--   lune run tools/turrets/ride_tests.luau      from the repo root
local process = require("@lune/process")
local H = require("./harness")
local rbx = H.rbx
local V3, CFrame = rbx.Vector3.new, rbx.CFrame
local DT = 1 / 30
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function near(a, b, tol) return (a - b).Magnitude <= (tol or 0.05) end

---------------------------------------------------------------- a run with two turrets on a wall: one you climb into, one you man
local RIDER = { Y = 3, Z = -1.5, Tilt = 40, Ring = 8 }
local function item(id, rider)
	return { Id = id, Name = id, Category = "Turret", Chance = 1000, Description = "Test", Color = rbx.Color3.fromRGB(1, 2, 3),
		Mounts = { "Ground", "Roof", "Wall" }, Act = { Every = 2, Range = 60, Full = 5, Lob = true, Rider = rider,
			Tags = { { Key = "Test", Label = "TEST", Detail = "Test", Color = "Grey" } } } }
end
-- the act: whoever is in it flies to the aim; empty, a dummy does
local FLY = 1.2
local shots, plain -- what each of the two fired
local act = { Act = function(t)
	local m, aim = t:Pick("Pack", 8)
	if not aim then return nil end
	local spot = t.A.Rider and t:Ride(aim, 14, FLY) or nil
	table.insert(t.A.Rider and shots or plain, { Aim = aim, Rode = spot })
	local shot = t:Shot(t:Budget(t.A.Every))
	t:Later(FLY, function()
		t:Blast(spot or aim, 8, shot.Total, { Shot = shot })
		t:Done(shot)
	end)
	return t.A.Every
end }

-- o.Ground(x, z) -> height, normal, instance of the first solid thing from the sky; o.Blocked(cframe) -> something stands there
local function world(o)
	o = o or {}
	shots, plain = {}, {}
	local W = H.World({ Wave = 25, Seed = o.Seed or 1, Turrets = { item("Rider", RIDER), item("Plain") }, Player = V3(0, 3, 60) })
	for _, id in ipairs({ "Rider", "Plain" }) do W.Module("ServerScriptService/Services/Acts", id, act) end
	W.Shields = {}
	W.Stub("CombatService", { PullShield = function(_, p, s) table.insert(W.Shields, { p, s }) end })
	W.Stub("PlacementRules", { Overlaps = function(cf) return o.Blocked ~= nil and o.Blocked(cf) end })

	-- the parts of the place the harness leaves out
	local game = W.Player.Parent
	local RS, players = game:GetService("ReplicatedStorage"), game:GetService("Players")
	rawset(players, "PlayerAdded", rbx.Signal())
	local char, root = W.Player.Character, W.Root
	rawset(W.Player, "CharacterRemoving", rbx.Signal())
	local hum = rbx.Make("Humanoid", "Humanoid", char)
	for k, v in pairs({ Health = 100, HipHeight = 2, AutoRotate = true, AutomaticScalingEnabled = true, RigType = rbx.Enum.HumanoidRigType.R15,
		Died = rbx.Signal(), UnequipTools = function() end }) do rawset(hum, k, v) end
	rawset(root, "Size", V3(2, 2, 1))
	rawset(root, "Anchored", false)
	rawset(root, "SetNetworkOwner", function(_, p) W.OwnerOfBody = p end)
	rawset(char, "FindFirstChildOfClass", function() return hum end)
	rawset(char, "PivotTo", function(_, cf) rawset(root, "CFrame", cf) rawset(root, "Position", cf.Position) end)
	W.Hum, W.Char, W.Players = hum, char, players
	function W.Place:Get(id)
		for _, p in ipairs(W.Placed) do if p.Id == id then return p end end
		return nil
	end
	W.StartTurrets()

	W.Wall1 = W.Wall({ X = 0, Z = 0, W = 60, H = 12, D = 10 })
	local function turret(id, x)
		local t = W.Turret1(id, { X = x, Y = 12, Host = W.Wall1, Slot = 1 })
		local hb = rbx.Make("Part", "Hitbox", t.Model)
		rawset(hb, "CFrame", t.CFrame)
		rawset(hb, "Size", t.Size)
		rawset(t.Model, "PrimaryPart", hb)
		return t
	end
	W.Rider, W.Plain = turret("Rider", -10), turret("Plain", 10)
	if o.Real then W.Real = turret(o.Real, -10 + 20 * 2) end

	-- the ground (o.Ground), and nothing beside the spots
	local workspace = W.Rider.Model.Parent
	rawset(workspace, "ChildAdded", rbx.Signal())
	rawset(workspace, "GetPartBoundsInBox", function() return {} end)
	rawset(workspace, "Raycast", function(_, from, dir)
		if dir.Y >= -1e-6 then return nil end
		local k = from.Y / -dir.Y
		if k < 0 or k > 1 then return nil end
		local p = from + dir * k
		local y, n, inst, mat = 0, V3(0, 1, 0), nil, nil
		if o.Ground and math.abs(dir.X) + math.abs(dir.Z) < 1e-6 then y, n, inst, mat = o.Ground(p.X, p.Z) end
		if not y then return nil end
		return { Position = V3(p.X, y, p.Z), Normal = n or V3(0, 1, 0), Distance = (V3(p.X, y, p.Z) - from).Magnitude, Instance = inst, Material = mat }
	end)
	W.Man = W.req("ServerScriptService/Services/ManningService")
	W.Shot = W.req("ServerScriptService/Services/HumanShot")
	W.Man:Init()
	W.Remotes = RS:WaitForChild("Remotes")
	return W
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		W.Step(DT)
		if fn then fn() end
	end
end
local function standBeside(W, t) W.Char:PivotTo(CFrame.new(t.CFrame.X + 4, 12 + 3, t.CFrame.Z)) end
local function mount(W, t)
	standBeside(W, t)
	return W.Man:Mount(W.Player, t.Id, false)
end
-- the gunner looks at a point on the ground and holds (or lets go of) the trigger
local function aim(W, t, at, firing)
	local eye = t.CFrame.Position + V3(0, 3, 0)
	W.Remotes:WaitForChild("ManAim").OnServerEvent:Fire(W.Player, eye, (at - eye).Unit, firing)
end
local function hold(W, t, at, seconds, fn) steps(W, seconds, function() if W.Man:IsManning(W.Player) then aim(W, t, at, true) end if fn then fn() end end) end
local function clean(W, what)
	local p = W.Problems()
	ok(#p == 0, "%s: %s", what, table.concat(p, " | "))
end
local GOAL = V3(-6, 0, -34)

---------------------------------------------------------------- the flight itself
print("the flight")
do
	local W = H.World()
	local R = W.req("ReplicatedStorage/Shared/Util/RideMath")
	local a, b = V3(3, 20, 4), V3(30, 3, -40)
	ok(near(R.At(a, b, 14, 0), a) and near(R.At(a, b, 14, 1), b), "it starts in the barrel and ends on the spot")
	ok(near(R.At(a, b, 14, 0.5), (a + b) / 2 + V3(0, 14, 0)), "14 studs up in the middle")
	local out = V3(b.X - a.X, 0, b.Z - a.Z).Unit
	local start, down = R.Pose(a, b, 14, 0.02), R.Pose(a, b, 14, 1)
	ok(start.UpVector:Dot(out) > 0.4, "head first on the way out (%.2f)", start.UpVector:Dot(out))
	ok(down.UpVector.Y > 0.999 and down.LookVector:Dot(out) > 0.999, "on its feet at the end, looking ahead")
	local last, worst = start, 0
	for i = 2, 100 do
		local now = R.Pose(a, b, 14, i / 100)
		worst = math.max(worst, math.acos(math.clamp(last.UpVector:Dot(now.UpVector), -1, 1)))
		last = now
	end
	ok(worst < 0.5, "it never snaps round (%.2f rad in 1/100 of the way)", worst)
	local spots, far = R.Spots(V3(1, 2, 3), 18, 3), 0
	local sorted = near(spots[1], V3(1, 2, 3))
	for _, p in ipairs(spots) do
		local d = (p - V3(1, 2, 3)).Magnitude
		sorted = sorted and d >= far - 0.01 and d <= 18.01
		far = math.max(far, d)
	end
	ok(sorted and #spots > 60 and #spots < 200, "the nearest spots first, up to 18 studs off (%d)", #spots)
end

---------------------------------------------------------------- climbing in and being shot
print("a shot")
do
	local W = world()
	local t, root = W.Rider, W.Root
	local mobs = {}
	for i = 1, 5 do mobs[i] = W.Spawn({ Health = 1e9, Speed = 0.001, At = GOAL + V3(i - 3, 0, 0) }) end
	ok(not W.Man:Mount(W.Player, t.Id, false), "not from across the map")
	local done, why = mount(W, t)
	ok(done, "you can climb in (%s)", tostring(why))
	ok(t.Model:GetAttribute("ManTilt") == RIDER.Tilt and t.Model:GetAttribute("ManSeat").Z < 0, "clients know you lie in the barrel")
	ok(root.Anchored and root.CFrame.UpVector:Dot(V3(0, 0, -1)) > 0.5, "the body leans out of the barrel")
	local seat = root.Position
	W.Remotes:WaitForChild("ManAim")
	steps(W, 3, function() aim(W, t, GOAL, false) end)
	ok(W.Man:IsManning(W.Player) and #shots == 0 and near(root.Position, seat), "nothing happens until you fire (%d shots)", #shots)
	hold(W, t, GOAL, 0.6)
	ok(#shots == 1 and shots[1].Rode ~= nil, "one press, one shot, and it is you (%d)", #shots)
	ok(not W.Man:IsManning(W.Player) and W.Player:GetAttribute("Manning") == nil and t.Model:GetAttribute("MannedBy") == nil, "out of the turret")
	ok(W.Shot.IsFlying(W.Player) and root.Anchored and near(root.Position, seat), "in the air: the server holds the body")
	local s = W.rbx.Sent.ManRide
	ok(s and s.Calls == 1 and s.Last[1] == 1 and near(s.Last[2], seat) and near(s.Last[3], shots[1].Rode + V3(0, 3.1, 0), 0.2) and s.Last[5] == FLY,
		"every client hears of it once")
	ok(#W.Shields == 1 and W.Shields[1][2] >= FLY + 1, "nobody can hurt you till after the landing")
	standBeside(W, t)
	rawset(root, "Position", seat)
	ok(not W.Man:Mount(W.Player, W.Plain.Id, true), "no turret can be manned from the air")
	steps(W, FLY)
	ok(not W.Shot.IsFlying(W.Player) and not root.Anchored and W.Hum.AutoRotate and W.OwnerOfBody == W.Player, "down, and free to run")
	ok(near(root.Position, shots[1].Rode + V3(0, 3.1, 0), 0.2) and near(shots[1].Rode, V3(GOAL.X, 0, GOAL.Z), 6), "where you aimed (%s)", tostring(root.Position))
	local lost = 0
	for _, m in ipairs(mobs) do lost += m.MaxHealth - m.Health end
	local dps = t.Item.Stats.Damage * t.Item.Stats.FireRate
	ok(lost > 0 and lost <= dps * 2 * 1.5 * 1.5 * 2, "the landing hurts them (%.1f s of its DPS)", lost / dps)
	W.DoneLost = lost / dps
	steps(W, 3)
	ok(#shots >= 2 and shots[2].Rode == nil, "empty, it goes on with its dummy")
	ok(mount(W, t), "and you can climb in again")
	clean(W, "a shot")
	-- a shot with you in it does the gunner's damage, the dummy the turret's own
	local W2 = world()
	for i = 1, 5 do mobs[i] = W2.Spawn({ Health = 1e9, Speed = 0.001, At = GOAL + V3(i - 3, 0, 0) }) end
	steps(W2, 1.6)
	lost = 0
	for _, m in ipairs(mobs) do lost += m.MaxHealth - m.Health end
	ok(#shots == 1 and lost > 0 and W.DoneLost > lost / dps * 1.2, "with you it hits harder than with the dummy (%.2f and %.2f s)", W.DoneLost, lost / dps)
end

---------------------------------------------------------------- only where it is safe
print("landing")
do
	local placed
	local cases = {
		{ "a building there", { Ground = function(x, z)
			if math.abs(x + 6) < 7 and math.abs(z + 34) < 7 then return 9, V3(0, 1, 0), placed end
			return 0
		end }, function(p) return math.abs(p.X + 6) >= 7 or math.abs(p.Z + 34) >= 7 end },
		{ "a cliff there", { Ground = function(x) if x > -10 then return 0, V3(0.8, 0.6, 0) end return 0 end }, function(p) return p.X <= -10 end },
		{ "water there", { Ground = function(x) if x > -10 then return 0, V3(0, 1, 0), nil, rbx.Enum.Material.Water end return 0 end }, function(p) return p.X <= -10 end },
		{ "a treetop there", { Ground = function(x) if x > -10 then return 20 end return 0 end }, function(p) return p.X <= -10 and p.Y == 0 end },
		{ "something placed there", { Blocked = function(cf) return cf.Position.X > -10 end }, function(p) return p.X <= -10 end },
		{ "nothing under it", { Ground = function(x) if x > -10 then return nil end return 0 end }, function(p) return p.X <= -10 end },
	}
	for _, c in ipairs(cases) do
		local W = world(c[2])
		placed = rbx.Make("Folder", "Placed", W.Rider.Model.Parent)
		local at = W.Shot.Spot(GOAL)
		ok(at and c[3](at) and (at - GOAL).Magnitude <= 18.1, "%s: the next free spot (%s)", c[1], tostring(at))
		ok(at and near(at, GOAL, 12), "%s: not farther than it has to be", c[1])
		clean(W, c[1])
	end
	local W = world({ Blocked = function() return true end })
	ok(W.Shot.Spot(GOAL) == nil, "no room anywhere: no landing")
	ok(W.Shot.Spot(V3(500, 0, 0)) == nil, "never off the map")
	mount(W, W.Rider)
	hold(W, W.Rider, GOAL, 1)
	ok(#shots >= 1 and shots[1].Rode == nil and W.Man:IsManning(W.Player), "then the dummy flies and you stay in")
	clean(W, "no room")
	-- something is built on the spot while you fly
	local built = false
	W = world({ Blocked = function(cf) return built and cf.Position.X > -9 end })
	mount(W, W.Rider)
	hold(W, W.Rider, GOAL, 0.5)
	built = true
	steps(W, FLY + 0.1)
	ok(W.Root.Position.X <= -9 and not W.Root.Anchored, "built over while you fly: beside it (%s)", tostring(W.Root.Position))
	clean(W, "built over")
end

---------------------------------------------------------------- when something happens on the way
print("on the way")
do
	local function flying(o)
		local W = world(o)
		mount(W, W.Rider)
		hold(W, W.Rider, GOAL, 0.6)
		ok(W.Shot.IsFlying(W.Player), "flying")
		return W
	end
	local W = flying()
	W.Remove(W.Rider)
	steps(W, FLY)
	ok(not W.Root.Anchored and near(W.Root.Position, V3(GOAL.X, 3.1, GOAL.Z), 6), "the turret is sold: you still land")
	clean(W, "sold")

	W = flying()
	rawset(W.Hum, "Health", 0)
	W.Hum.Died:Fire()
	ok(not W.Shot.IsFlying(W.Player) and not W.Root.Anchored, "dead: the body is let go")
	steps(W, FLY)
	clean(W, "dead")

	W = flying()
	W.Players.PlayerRemoving:Fire(W.Player)
	ok(not W.Shot.IsFlying(W.Player), "left: forgotten")
	steps(W, FLY)
	clean(W, "left")

	W = flying()
	W.RunState:SetAttribute("State", "GameOver")
	ok(not W.Shot.IsFlying(W.Player) and not W.Root.Anchored and near(W.Root.Position, V3(GOAL.X, 3.1, GOAL.Z), 6), "the run ends: down at once")
	steps(W, FLY)
	clean(W, "run over")

	W = flying()
	W.Char:PivotTo(CFrame.new(100, 3, 100))
	steps(W, FLY)
	ok(near(W.Root.Position, V3(100, 3, 100)) and not W.Root.Anchored, "put somewhere else meanwhile: you stay there")
	clean(W, "moved")

	-- asked off the turret before the shot: put down beside it, as from any turret
	W = world()
	mount(W, W.Rider)
	W.Man:Dismount(W.Player, "asked")
	ok(not W.Root.Anchored and W.Root.CFrame.UpVector.Y > 0.99 and W.Rider.Model:GetAttribute("ManTilt") == nil, "climbing out: on your feet")
	clean(W, "climbing out")
end

---------------------------------------------------------------- manning any other turret is as it was (D27)
print("the others")
do
	local W = world()
	local t = W.Plain
	ok(mount(W, t), "manned")
	local seat = t.Model:GetAttribute("ManSeat")
	ok(seat.Z > 0 and seat.X == 0 and t.Model:GetAttribute("ManTilt") == nil and W.Root.CFrame.UpVector.Y > 0.999, "standing behind it")
	hold(W, t, GOAL, 5)
	ok(W.Man:IsManning(W.Player) and W.Root.Anchored and #plain >= 3, "you stay on it while it fires (%d shots)", #plain)
	for _, s in ipairs(plain) do ok(s.Rode == nil, "it never fires you") end
	ok(W.rbx.Sent.ManRide == nil and #W.Shields == 0, "no flight, no shield")
	local gap = 2 / 1.5
	ok(#plain <= math.ceil(5 / gap) + 1, "half again as often, no more (%d in 5 s)", #plain)
	W.Man:Dismount(W.Player, "asked")
	ok(not W.Root.Anchored and W.Hum.AutoRotate and not W.Man:IsManning(W.Player), "off again")
	clean(W, "the others")
end

---------------------------------------------------------------- the turret it is for: its pilot goes out and comes back on the rope
-- (docs/design-review/piloting/NOTE.md "how the player's own body stays safe": a test for every line of it)
print("the round trip")
do
	local HERE = V3(30, 0, 0) -- the cannon's foot
	local AT = V3(30, 0, -34)
	local BODY = V3(0, 3.1, 0)
	local n = 0
	local function cannon(o)
		o = o or {}
		o.Real = "HumanCannonball"
		local W = world(o)
		W.Got, W.Tells = {}, {}
		W.rbx.OnSend = function(name, ...)
			if name == "TurretShow" then
				for _, msg in ipairs((select(2, ...))) do W.Got[msg[2]] = (W.Got[msg[2]] or 0) + 1 W.Got["Last" .. msg[2]] = msg end
			elseif name == "ManRide" then table.insert(W.Tells, table.pack(...)) end
		end
		W.Mobs = {}
		for i = 1, 6 do W.Mobs[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = AT + V3((i - 1) % 3 * 4.5 - 4.5, 0, i <= 3 and -2.3 or 2.3) }) end
		ok(mount(W, W.Real), "climbed in")
		W.Home = W.Root.Position
		steps(W, 0.2)
		return W
	end
	local function point(W, at)
		n += 1
		W.Remotes:WaitForChild("ManPilot").OnServerEvent:Fire(W.Player, n, at.X - HERE.X, at.Z - HERE.Z)
		W.Aimed = at
	end
	local function press(W)
		n += 1
		local a = W.Aimed or AT
		W.Remotes:WaitForChild("ManButton").OnServerEvent:Fire(W.Player, true, n, a.X - HERE.X, a.Z - HERE.Z)
		steps(W, DT)
		n += 1
		W.Remotes:WaitForChild("ManButton").OnServerEvent:Fire(W.Player, false, n, a.X - HERE.X, a.Z - HERE.Z, DT)
		steps(W, DT)
	end
	local function shoot(o, at)
		local W = cannon(o)
		point(W, at or AT)
		press(W)
		return W
	end
	local function lost(W)
		local sum = 0
		for _, m in ipairs(W.Mobs) do sum += m.MaxHealth - m.Health end
		return sum
	end
	local function trip(W) return W.Acts:Get(W.Real).Air.Trip end
	local function free(W) return not W.Root.Anchored and not W.Man:IsManning(W.Player) and not W.Shot.IsFlying(W.Player) and W.Real.Model:GetAttribute("MannedBy") == nil end
	local function flat(v) return V3(v.X, 0, v.Z) end

	-- out, down, back
	local W = shoot()
	local P = W.Real.Item.Act.Pilot
	ok(W.Shot.IsFlying(W.Player) and W.Root.Anchored and W.Got.Boom == 1, "a click, and you are off")
	ok(W.Man:IsManning(W.Player) and W.Real.Model:GetAttribute("MannedBy") == 1 and W.Real.Model:GetAttribute("Act_Out") == true, "the turret stays yours")
	ok(#W.Shields == 1 and W.Shields[1][2] >= P.Air[1] + P.Flat + P.Back, "nobody can hurt you till you are back (%.1f s)", W.Shields[1][2])
	local other = rbx.Make("Player", "Other")
	ok(not W.Man:Mount(other, W.Real.Id, true), "and nobody else can get on")
	steps(W, 0.12)
	press(W)
	steps(W, P.Flip)
	press(W)
	ok(#trip(W).Flips == 2, "two clicks in the air, two somersaults (%d)", #trip(W).Flips)
	press(W)
	ok(#trip(W).Flips == 2, "not a third before the second is over")
	local seen, back = nil, nil
	steps(W, 2, function()
		if not seen and (W.Root.Position - W.Home).Magnitude > 3 then seen = W.Root.Position end
		if seen and not back and (W.Root.Position - W.Home).Magnitude < 0.1 then back = true end
	end)
	ok(seen and near(flat(seen), flat(AT), 2) and near(seen, flat(seen) + BODY, 0.2), "down where you aimed (%s)", tostring(seen))
	ok(back and W.Root.Anchored and W.Man:IsManning(W.Player) and not W.Shot.IsFlying(W.Player) and W.Real.Model:GetAttribute("Act_Out") == nil, "and back in the barrel, ready again")
	ok(W.Got.Slam == 1 and W.Got.LastSlam[5] == 2 and W.Got.LastSlam[6] == true and lost(W) > 0, "a slam with two somersaults that hurts them")
	local last = W.Tells[#W.Tells]
	ok(last[7].Seat and near(last[3], W.Home, 0.1), "clients hear of the way back")
	press(W)
	ok(W.Shot.IsFlying(W.Player), "and off again")
	clean(W, "a round trip")

	-- one somersault too many
	W = shoot()
	local left = trip(W).S
	steps(W, left - 0.2)
	press(W)
	steps(W, 0.3)
	ok(W.Got.Slam == 1 and W.Got.LastSlam[5] == 1 and W.Got.LastSlam[6] == false and lost(W) > 0, "not finished: a belly flop, and it still hurts them")
	steps(W, 2)
	ok(W.Man:IsManning(W.Player) and near(W.Root.Position, W.Home, 0.1), "and you come back all the same")
	clean(W, "a belly flop")

	-- steering, and where it is safe
	W = shoot()
	point(W, AT + V3(14, 0, 0))
	steps(W, 1.2)
	ok(near(trip(W).Spot, AT + V3(14, 0, 0), 1.5), "you steer in the air (%s)", tostring(trip(W).Spot))
	steps(W, 0.4)
	ok(near(flat(W.Root.Position), AT + V3(14, 0, 0), 1.5), "and that is where you come down")
	clean(W, "steering")
	W = shoot({ Blocked = function(cf) return cf.Position.X > 36 end })
	point(W, AT + V3(20, 0, 0))
	steps(W, 1.45)
	ok(W.Root.Position.X > 33 and W.Root.Position.X <= 36 and W.Root.Position.Y < 4, "never where something stands (%s)", tostring(W.Root.Position))
	clean(W, "steering into a wall")
	local built = false
	W = shoot({ Blocked = function(cf) return built and cf.Position.X > 28 end })
	steps(W, 1.2)
	built = true
	steps(W, 0.4)
	ok(W.Root.Position.X <= 28.1 and W.Root.Position.Y < 4, "built over while you fly: beside it (%s)", tostring(W.Root.Position))
	clean(W, "built over")
	W = shoot({ Blocked = function() return true end })
	ok(not W.Shot.IsFlying(W.Player) and W.Man:IsManning(W.Player) and W.Got.Cough == 1 and near(W.Root.Position, W.Home, 0.1), "nowhere safe: it coughs, you stay in it")
	clean(W, "a cough")

	-- when something happens on the way: in the air (0.6 s), on the ground, on the rope
	local ways = {
		{ "sold", function(W) W.Remove(W.Real) steps(W, 0.3) end },
		{ "got off", function(W) W.Man:Dismount(W.Player, "asked") end },
	}
	for _, e in ipairs(ways) do
		W = shoot()
		steps(W, 0.5)
		e[2](W)
		steps(W, 2)
		ok(free(W) and near(flat(W.Root.Position), AT, 2) and W.Root.Position.Y < 4, "%s in the air: down on the spot, free, no way back (%s)", e[1], tostring(W.Root.Position))
		clean(W, e[1] .. " in the air")
		W = shoot()
		while (W.Root.Position - W.Home).Magnitude < 3 do steps(W, DT) end
		W.Shot.LetGo(W.Player, "asked")
		ok(not W.Root.Anchored and near(flat(W.Root.Position), AT, 2), "%s on the ground: free where you stand", e[1])
		e[2](W)
		steps(W, 1.5)
		ok(not W.Shot.IsFlying(W.Player), "%s on the ground: and nothing pulls you back", e[1])
		W = shoot()
		while W.Root.Position.Y > 6 do steps(W, DT) end
		while W.Root.Position.Y < 6 do steps(W, DT) end
		e[2](W)
		steps(W, 1.5)
		ok(free(W) and not near(W.Root.Position, W.Home, 0.5) and near(flat(W.Root.Position), HERE, 12), "%s on the rope: beside it (%s)", e[1], tostring(W.Root.Position))
		clean(W, e[1] .. " on the rope")
	end
	for _, at in ipairs({ 0.5, 1.6, 2.1 }) do
		W = shoot()
		steps(W, at)
		rawset(W.Hum, "Health", 0)
		W.Hum.Died:Fire()
		ok(free(W), "dead after %.1f s: the body is let go", at)
		steps(W, 2)
		clean(W, "dead")
		W = shoot()
		steps(W, at)
		W.RunState:SetAttribute("State", "GameOver")
		ok(free(W) and W.Root.CFrame.UpVector.Y > 0.99, "the run ends after %.1f s: down at once, on your feet", at)
		ok(at > 2 or near(flat(W.Root.Position), AT, 2), "the run ends after %.1f s: on the safe spot (%s)", at, tostring(W.Root.Position))
		steps(W, 2)
		clean(W, "run over")
		W = shoot()
		steps(W, at)
		W.Players.PlayerRemoving:Fire(W.Player)
		ok(not W.Shot.IsFlying(W.Player), "left after %.1f s: forgotten", at)
		steps(W, 2)
		clean(W, "left")
	end
	W = shoot()
	steps(W, 0.5)
	W.Char:PivotTo(CFrame.new(100, 3, 100))
	steps(W, 2)
	ok(free(W) and near(W.Root.Position, V3(100, 3, 100)), "put somewhere else meanwhile: you stay there (%s)", tostring(W.Root.Position))
	clean(W, "moved")

	-- hands off: in the air it ends by itself; in the barrel the dummy goes, never you
	W = shoot()
	steps(W, 8)
	ok(W.Man:IsManning(W.Player) and near(W.Root.Position, W.Home, 0.1) and W.Got.Boom == 1, "nothing done (a menu): back in the barrel, and there you wait")
	ok((W.Got.Fire or 0) >= 1 and W.Got.LastFire[7] == false, "the dummy goes (%d)", W.Got.Fire or 0)
	clean(W, "hands off")
	W.rbx.OnSend = nil
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
