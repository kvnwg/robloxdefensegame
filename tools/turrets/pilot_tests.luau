--!nocheck
-- pilot_tests.luau: turrets that are played their own way (docs/design-review/piloting/PLAN.md), on the game's own ManningService, PilotService,
-- TurretActs and acts: getting on and off in every way, what a cheating client can send, the buff (1.5x with the hands in the lap, never more
-- than 2.25x), resting, that other turrets are manned as before, and a test for each way.
--   lune run tools/turrets/pilot_tests.luau      from the repo root
local process = require("@lune/process")
local fs = require("@lune/fs")
local H = require("./harness")
local Robot = require("./robot")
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
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end

-- every turret with a way of its own, but the test below knows only the hands of those the robot can play
local WAYS = {}
do
	local W = H.World()
	for _, item in ipairs(W.Catalog.Everything) do if item.Act and item.Act.Pilot then table.insert(WAYS, item.Id) end end
	table.sort(WAYS)
	if #process.args > 0 then WAYS = table.clone(process.args) end -- (only those named)
end

---------------------------------------------------------------- a run with a wall and the turret on it
local function world(id, o)
	o = o or {}
	local W = H.World({ Wave = 25, Seed = o.Seed or 1, Player = V3(0, 3, 60) })
	W.Stub("CombatService", { PullShield = function() end })
	W.Stub("PlacementRules", { Overlaps = function() return false end })
	local game = W.Player.Parent
	local players = game:GetService("Players")
	rawset(players, "PlayerAdded", rbx.Signal())
	local function person(player, root)
		local char = player.Character
		rawset(player, "CharacterRemoving", rbx.Signal())
		local hum = rbx.Make("Humanoid", "Humanoid", char)
		for k, v in pairs({ Health = 100, HipHeight = 2, AutoRotate = true, AutomaticScalingEnabled = true, RigType = rbx.Enum.HumanoidRigType.R15,
			Died = rbx.Signal(), UnequipTools = function() end }) do rawset(hum, k, v) end
		rawset(root, "Size", V3(2, 2, 1))
		rawset(root, "Anchored", false)
		rawset(root, "SetNetworkOwner", function() end)
		rawset(char, "FindFirstChildOfClass", function() return hum end)
		rawset(char, "PivotTo", function(_, cf) rawset(root, "CFrame", cf) rawset(root, "Position", cf.Position) end)
		return hum
	end
	W.Hum, W.Char = person(W.Player, W.Root), W.Player.Character
	-- a second player
	local other = rbx.Make("Player", "Other")
	rawset(other, "UserId", 2)
	local char2 = rbx.Make("Model", "Other")
	local root2 = rbx.Make("Part", "HumanoidRootPart", char2)
	rawset(root2, "CFrame", CFrame.new(0, 3, 60))
	rawset(root2, "Position", V3(0, 3, 60))
	rawset(other, "Character", char2)
	char2.Parent = game
	rawset(other, "Parent", game)
	person(other, root2)
	rawset(players, "GetPlayers", function() return { W.Player, other } end)
	W.Other, W.OtherChar = other, char2
	function W.Place:Get(pid)
		for _, p in ipairs(W.Placed) do if p.Id == pid then return p end end
		return nil
	end
	W.StartTurrets()
	W.Wall1 = W.Wall({ X = 0, Z = 0, W = 60, H = 12, D = 10 })
	function W.Turret2(tid, x)
		local t = W.Turret1(tid, { X = x, Y = 12, Host = W.Wall1, Slot = 1 })
		local hb = t.Model.PrimaryPart
		if not hb or not rawget(t.Model, "PrimaryPart") then
			hb = rbx.Make("Part", "Hitbox", t.Model)
			rawset(hb, "CFrame", t.CFrame)
			rawset(hb, "Size", t.Size)
			rawset(t.Model, "PrimaryPart", hb)
		end
		return t
	end
	W.T = W.Turret2(id, 0)
	local P = W.T.Item.Act.Pilot
	two = P ~= nil and P.Keys.Left ~= nil
	local workspace = W.T.Model.Parent
	rawset(workspace, "ChildAdded", rbx.Signal())
	rawset(workspace, "GetPartBoundsInBox", function() return {} end)
	local cast = workspace.Raycast
	rawset(workspace, "Raycast", function(self, from, dir)
		local hit = cast(self, from, dir)
		if hit then hit.Distance = (hit.Position - from).Magnitude end
		return hit
	end)
	W.Man = W.req("ServerScriptService/Services/ManningService")
	W.Pilots = W.req("ServerScriptService/Services/PilotService")
	W.Man:Init()
	return W
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		if fn then fn(DT) end
		W.Step(DT)
	end
end
local function mount(W, t, who, char)
	(char or W.Char):PivotTo(CFrame.new(t.CFrame.X + 4, 12 + 3, t.CFrame.Z))
	return W.Man:Mount(who or W.Player, t.Id, false)
end
local two = false -- (a way with two buttons: they say which)
local function send(W, name, ...)
	local a = table.pack(...)
	if two and name == "ManButton" then a[7], a.n = a[7] or 1, 7 end
	W.Remotes:WaitForChild(name).OnServerEvent:Fire(table.unpack(a, 1, a.n))
end
local function crowd(W, n, health, at)
	local out = {}
	for i = 1, n do
		out[i] = W.Spawn({ Health = health or 1e12, Speed = 0.001, At = (at or V3(0, 0, -26)) + V3((i * 7 % 13) - 6, 0, (i * 5 % 11) - 5) })
	end
	return out
end
local function flat3(v) return math.sqrt(v.X * v.X + v.Z * v.Z) end
local function clean(W, what)
	local p = W.Problems()
	ok(#p == 0, "%s: %s", what, table.concat(p, " | "))
end
-- its DPS now against what it is with nobody on it (what stands high or has grown is stronger by that)
local function buff(W, t)
	local G = W.req("ReplicatedStorage/Shared/Data/TurretActRules").Grow
	local st, a = t.Stats, W.Acts:Get(t)
	local own = (a.A.Height or a.A.Grow) and (a._height or 1) * (a.A.Grow and a._grown or 1) or 1
	return a.Dps / (st.Damage * st.FireRate * math.clamp(own, G.From, G.To))
end

---------------------------------------------------------------- the sums
print("the sums")
do
	local W = H.World()
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	ok(near(M.Buff(0), 1.5) and near(M.Buff(1), 2.25) and near(M.Buff(99), 2.25) and near(M.Buff(-5), 1.5), "1.5x to 2.25x, whatever Skill says")
	ok(near(M.Turn(3, -3, 0.1), 3.1) and near(M.Turn(-3, 3, 9), 3), "it turns the short way round, no further than asked")
	ok(M.Text(1.5) == "1.5x" and M.Text(2.25) == "2.25x" and M.Text(2) == "2x", "numbers: %s %s %s", M.Text(1.5), M.Text(2.25), M.Text(2))
	local T = { Early = 0.5, From = 1, To = 1.4, Late = 2 }
	ok(M.Timing(0.2, T) == "Early" and M.Timing(1.2, T) == "Golden" and M.Timing(1.8, T) == "Late", "early, golden, late")
	ok(select(2, M.Timing(0.75, T)) == 0.5 and M.Timing(0.8, T, 1.5) == "Golden", "half early is half good; quicker bread is golden sooner")
	-- rolling into a wall that lies across: along it, not through it
	local s = { X = 0, Z = 0, Yaw = 0 }
	local function hit(x, z, dx, dz, max)
		if dz < 0 and z + 10 <= max * -dz then return math.max((z + 10) / -dz, 0), 0, 1 end
		return nil
	end
	for _ = 1, 60 do M.Roll(s, 0.7, DT, 20, 3, hit) end
	ok(s.Z >= -10.01 and s.X < -5, "along a wall it slides (%.1f, %.1f)", s.X, s.Z)
	local a, b = { X = 0, Z = 0, Yaw = 0 }, { X = 0, Z = 0, Yaw = 0 }
	for _ = 1, 60 do M.Roll(a, 2, 1 / 30, 20, 3) end
	for _ = 1, 120 do M.Roll(b, 2, 1 / 60, 20, 3) end
	ok(math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) < 1, "the same way at 30 and at 60 frames a second")
end

---------------------------------------------------------------- every way: on, off, idle, best
for _, id in ipairs(WAYS) do
	print(id)
	local W = world(id)
	local t, root = W.T, W.Root
	crowd(W, 12)
	steps(W, 3)
	ok(near(buff(W, t), 1, 1e-6), "alone it has its own DPS (x%.3f)", buff(W, t))
	ok(not W.Man:Mount(W.Player, t.Id, false), "not from across the map")
	local on, why = mount(W, t)
	ok(on, "you can get on (%s)", tostring(why))
	ok(root.Anchored and W.Player:GetAttribute("Manning") == t.Id and t.Model:GetAttribute("MannedBy") == 1, "you stand at it and clients know")
	local P = t.Item.Act.Pilot
	ok(type(P.Crowd) == "number" and P.Crowd >= 0.8 and P.Crowd <= 1.25, "its pay for hitting many has a ceiling (Act.Pilot.Crowd %s)", tostring(P.Crowd))
	local seat, k = t.Model:GetAttribute("ManSeat"), t.Item.ModelScale or 1
	ok(near(seat.X, P.Seat.X * k) and near(seat.Z, P.Seat.Z * k), "at the place its data says")

	-- the hands in the lap: it fights by itself, half as fast again
	local hits = 0
	W.Acts.Watch = function(o) if o.Obj == t then hits += 1 end end
	local shows = {}
	W.Acts.WatchShow = function(_, name) shows[name] = (shows[name] or 0) + 1 end
	-- (some turrets throw them out of their own reach: others come)
	local function keep()
		local a = W.Acts:Get(t)
		if a and #a:Seen() < 8 then crowd(W, 6) end
	end
	steps(W, 0.2) -- (it is worked out anew with every look)
	local lowest, highest = 9, 0
	steps(W, 8, function()
		keep()
		local b = buff(W, t)
		lowest, highest = math.min(lowest, b), math.max(highest, b)
	end)
	ok(near(lowest, 1.5, 1e-6) and near(highest, 1.5, 1e-6), "idle it is exactly 1.5x (x%.4f to x%.4f)", lowest, highest)
	ok(hits > 3, "idle it goes on by itself (%d hits)", hits)
	ok(t.Model:GetAttribute("Piloting") == nil and (t.Model:GetAttribute("PilotSkill") or 0) == 0, "clients see that nobody plays")
	local byItself = shows
	-- the robot plays
	shows = {}
	local own = W.req("ServerScriptService/Services/Acts/" .. id)
	local theirs, acts = own.Act, 0
	own.Act = function(...) acts += 1 return theirs(...) end
	local before = acts
	steps(W, 4, keep)
	ok(acts > before, "(this test would see its own act: %d)", acts)
	local hands = Robot.Hands(W, W.Player, Robot.Brain(W, t, "Perfect", 3), 0.06)
	local most, least, began = 0, 9, false
	steps(W, 20, function(dt) -- (monsters come in no fixed order here: it isn't the same game twice)
		hands(W.Clock(), dt)
		if not began then began, acts = t.Model:GetAttribute("Piloting") == true, 0 end -- (until the first press is there it goes on by itself)
		keep()
		local b = buff(W, t)
		most, least = math.max(most, b), math.min(least, b)
	end)
	ok(most <= 2.25 + 1e-6 and least >= 1.5 - 1e-6, "played it stays between 1.5x and 2.25x (x%.4f to x%.4f)", least, most)
	ok(W.Acts:Get(t)._most == P.Crowd, "and that holds while it is played")
	ok(most > 1.75, "%s: played well it gets near the top (x%.2f)", id, most)
	ok(t.Model:GetAttribute("Piloting") == true and near(t.Model:GetAttribute("PilotSkill"), W.Pilots:Of(W.Player).Skill, 0.06), "clients see how good it goes")
	ok(acts == 0, "its own act rests meanwhile (%d)", acts)
	own.Act = theirs
	crowd(W, 12, 1e18) -- (it may have chased the others away, or finished them)
	-- three seconds of nothing: by itself again
	shows = {}
	steps(W, 3.3 + (P.Patience and P.Patience + 0.5 or 0)) -- (Patience: a way in which waiting is part of it; those go on half a second longer)
	ok(t.Model:GetAttribute("Piloting") == nil, "after 3 seconds of nothing it fights by itself")
	shows = {}
	steps(W, 8, keep) -- (longer than the slowest of them needs: the Shrink Lamp can shrink the same monster again after 6.2 s)
	local again = false -- (any of them: some come only now and then)
	for name in pairs(byItself) do again = again or shows[name] ~= nil end
	ok(again or next(byItself) == nil, "by itself it does again what it did before")
	ok(near(buff(W, t), 1.5, 1e-6), "and is back at 1.5x (x%.4f)", buff(W, t))
	-- off
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1)
	ok(not root.Anchored and W.Player:GetAttribute("Manning") == nil and t.Model:GetAttribute("MannedBy") == nil and t.Model:GetAttribute("PilotSkill") == nil
		and t.Model:GetAttribute("Piloting") == nil, "off again, nothing left behind")
	ok(near(buff(W, t), 1, 1e-6) and W.Acts:Get(t)._most == nil, "its own DPS again (x%.3f)", buff(W, t))
	hits = 0
	steps(W, 5)
	ok(hits > 0, "and it fights on")
	-- messages from somebody who isn't on it any more do nothing
	send(W, "ManPilot", W.Player, 1e6, 0.5, 0)
	send(W, "ManButton", W.Player, true, 1e6 + 1, 0.5, 0)
	steps(W, 1)
	ok(near(buff(W, t), 1, 1e-6), "off it, a client's words don't count")
	clean(W, id)

	-- every other way off, in the middle of playing
	for _, how in ipairs({ "died", "left", "sold", "run", "moved", "switch", "character" }) do
		W = world(id, { Seed = 2 })
		t = W.T
		crowd(W, 10)
		mount(W, t)
		hands = Robot.Hands(W, W.Player, Robot.Brain(W, t, "Average", 4), 0.06)
		steps(W, 2.2, function(dt) hands(W.Clock(), dt) end)
		ok(W.Man:IsManning(W.Player), "%s: on it", how)
		if how == "died" then W.Hum.Died:Fire()
		elseif how == "left" then W.Player.Parent:GetService("Players").PlayerRemoving:Fire(W.Player)
		elseif how == "sold" then W.Remove(t)
		elseif how == "run" then W.RunState:SetAttribute("State", "GameOver")
		elseif how == "moved" then W.Char:PivotTo(CFrame.new(40, 3, 40))
		elseif how == "character" then W.Player.CharacterRemoving:Fire()
		else
			local second = W.Turret2(id, 14)
			steps(W, 0.2)
			while W.Acts:Get(t).Air and W.Acts:Get(t).Air.Trip do steps(W, DT) end -- (nobody climbs onto anything in the air)
			ok(mount(W, second), "switch: on the other one")
			ok(W.Player:GetAttribute("Manning") == second.Id and t.Model:GetAttribute("MannedBy") == nil, "switch: off the first")
			W.Man:Dismount(W.Player, "asked")
		end
		steps(W, 0.5)
		ok(not W.Man:IsManning(W.Player) and W.Pilots:Of(W.Player) == nil and t.Model:GetAttribute("PilotSkill") == nil, "%s: off it, no pilot left", how)
		send(W, "ManButton", W.Player, false, 1e6, 0.5, 0, 1)
		steps(W, 4)
		if how ~= "sold" then ok(near(buff(W, t), 1, 1e-6), "%s: its own DPS again", how) end
		local gone = 0
		for _, m in pairs(W.Enemy:GetEnemies()) do if m.Gone then gone += 1 end end
		if how == "sold" then ok(gone == 0, "%s: nobody stays gone", how) end
		clean(W, id .. " " .. how)
	end
end

---------------------------------------------------------------- clients that cheat
print("cheats")
do
	local nan, inf = 0 / 0, math.huge
	for _, id in ipairs(WAYS) do
		local W = world(id)
		local t = W.T
		crowd(W, 12)
		mount(W, t)
		local function bad(what, fn)
			fn()
			steps(W, 0.3)
			local p = W.Pilots:Of(W.Player)
			ok(p and p.X == p.X and p.Y == p.Y and math.abs(p.X) <= 90 and math.abs(p.Y) <= 90, "%s, %s: the pointer stays sane (%s, %s)", id, what, tostring(p and p.X), tostring(p and p.Y))
			ok(buff(W, t) <= 2.25 + 1e-6 and buff(W, t) == buff(W, t), "%s, %s: x%.2f", id, what, buff(W, t))
		end
		send(W, "ManPilot", W.Player, 1, 0.3, 0.2)
		bad("NaN", function() send(W, "ManPilot", W.Player, 2, nan, nan) send(W, "ManPilot", W.Player, nan, 0, 0) send(W, "ManButton", W.Player, true, 3, nan, inf, nan) end)
		bad("infinity", function() send(W, "ManPilot", W.Player, 4, inf, -inf) send(W, "ManPilot", W.Player, inf, 1, 1) end)
		bad("far", function() send(W, "ManPilot", W.Player, 5, 9999, -9999) end)
		bad("too far", function() send(W, "ManPilot", W.Player, 6, 1e9, 1e9) end)
		bad("rubbish", function()
			send(W, "ManPilot", W.Player, "7", {}, true)
			send(W, "ManPilot", W.Player)
			send(W, "ManButton", W.Player, "down", 8, 0, 0)
			send(W, "ManButton", W.Player, true, 9, 0, 0, -5)
			send(W, "ManButton", W.Player, false, 10, 0, 0, inf)
			send(W, "ManButton", W.Player, false, 11, 0, 0, "x")
		end)
		-- somebody who isn't on it
		send(W, "ManPilot", W.Other, 1e5, 0.9, 0.9)
		send(W, "ManButton", W.Other, true, 1e5 + 1, 0.9, 0.9)
		steps(W, 0.2)
		ok(W.Pilots:Of(W.Other) == nil and W.Pilots:Of(W.Player).X ~= 0.9, "%s: somebody else's words don't reach it", id)
		local on = mount(W, t, W.Other, W.OtherChar)
		ok(not on, "%s: nobody else gets on it", id)
		-- old numbers
		local p = W.Pilots:Of(W.Player)
		send(W, "ManPilot", W.Player, 5000, 0.5, 0)
		send(W, "ManPilot", W.Player, 4000, -0.5, 0)
		ok(near(p.X, 0.5), "%s: an old message doesn't count (%.2f)", id, p.X)
		-- a press and the next move in the same frame: it counts where they pressed
		local way, seen = W.Acts:Get(t)._act.Pilot, nil
		if way.Press then
			send(W, "ManButton", W.Player, false, 5001, 0.3, 0, 0, 1)
			steps(W, 0.1)
			local press = way.Press
			rawset(way, "Press", function(a, b, ...) seen = seen or b.X return press(a, b, ...) end)
			send(W, "ManButton", W.Player, true, 5002, 0.4, 0, nil, 1)
			send(W, "ManPilot", W.Player, 5003, -0.7, 0)
			steps(W, 0.1)
			ok(seen and near(seen, 0.4) and near(p.X, -0.7), "%s: a press counts where they pointed when they pressed (%s, then %.2f)", id, tostring(seen), p.X)
			rawset(way, "Press", press)
		end
		clean(W, id .. " cheats")
	end
	-- the button ends where the finger is: 40 clicks a second (more than the server takes) that end with the button up, or down; then a rest with
	-- the finger still on it
	for _, id in ipairs(WAYS) do
		local W = world(id)
		local t = W.T
		local keys = t.Item.Act.Pilot.Keys
		if keys.Button or keys.Left then
			crowd(W, 12)
			mount(W, t)
			local S = W.req("ReplicatedStorage/Shared/Data/Piloting").Send
			local p, n = W.Pilots:Of(W.Player), 0
			local presses, lets, take = 0, 0, p._take
			rawset(p, "_take", function(self, e)
				if e.Down then presses += 1 else lets += 1 end
				return take(self, e)
			end)
			local function press(down) n += 1 send(W, "ManButton", W.Player, down, n, 0.5, -20, 0.01, 1) end
			local function down() if keys.Left then return p.Sides[1] end return p.Held end
			for clicks, last in ipairs({ false, true }) do
				local due, is = 0, false
				presses, lets = 0, 0
				steps(W, 3, function(dt)
					due += dt * 80
					while due >= 1 do due -= 1 is = not is press(is) end
				end)
				if is ~= last then press(last) end
				if last then steps(W, 1.1) else steps(W, DT) end -- (up: at once; down: as soon as there is room again)
				ok(down() == last, "%s: 40 clicks a second that end %s: the button is %s", id, last and "down" or "up", down() and "down" or "up")
				ok(presses <= 4 * S.Buttons / 2 + 1 and presses >= S.Buttons and presses - lets == (last and 1 or 0), "%s: of 120 clicks in 3 s it takes %d, and lets go %d times", id, presses, lets)
				if clicks == 1 then steps(W, 1.1) end
			end
			-- still down, but nothing else: it rests; the next move finds the finger where it is
			for _ = 1, 9 do if p.Playing then steps(W, 1.5) end end -- (3 seconds; in some ways waiting for what you did is playing, too)
			ok(not p.Playing and not down(), "%s: only holding it and nothing else: it fights by itself", id)
			n += 1
			send(W, "ManPilot", W.Player, n, -0.5, -24)
			steps(W, 0.1)
			ok(p.Playing and down(), "%s: and on the next move the button is down, as the finger is", id)
			press(false)
			steps(W, DT)
			ok(not down(), "%s: up again", id)
			clean(W, id .. " clicks")
		end
	end
	-- a thousand messages a second, for ten seconds: never quicker or stronger than a hand could be
	for _, id in ipairs(WAYS) do
		local W = world(id)
		local t = W.T
		crowd(W, 12)
		mount(W, t)
		local n, dealt = 0, 0
		W.Acts.Watch = function(o, _, real) if o.Obj == t then dealt += real * o.Dps end end
		local took, made = 0, 0
		local p = W.Pilots:Of(W.Player)
		local insert = p._point
		rawset(p, "_point", function(self, ...) took += 1 return insert(self, ...) end)
		W.Acts.WatchShow = function(_, name) if name ~= "Track" then made += 1 end end
		local worst = 0
		steps(W, 10, function()
			for i = 1, 33 do
				n += 1
				send(W, "ManPilot", W.Player, n, i % 2 == 0 and 1 or -1, i % 3)
				n += 1
				send(W, "ManButton", W.Player, i % 2 == 0, n, i % 2 == 0 and 1 or -1, 0, 1.1, i % 4 < 2 and 1 or 2)
			end
			worst = math.max(worst, buff(W, t))
		end)
		local S = W.req("ReplicatedStorage/Shared/Data/Piloting").Send
		local most = S.Hz * 3
		ok(took <= 11 * most, "%s: of 20000 messages in 10 s it takes %d", id, took)
		ok(worst <= 2.25 + 1e-6, "%s: a flood is at most x%.2f", id, worst)
		local st = t.Stats
		local cards = dealt / (st.Damage * st.FireRate) / 10
		ok(cards <= 2.25 * 1.25 * 1.25, "%s: a flood does %.2f times its card's DPS", id, cards) -- (crowd factor 1.25, and the purse it had saved)
		ok(made <= 15 * 10 + 1, "%s: a flood makes %d shows in 10 s", id, made)
		clean(W, id .. " flood")
	end
end

---------------------------------------------------------------- turrets without a way of their own
print("the others")
do
	local W = world("JunkCannon")
	local t = W.T
	t.Item.Act.Pilot = nil -- (as it was before it had a way of its own)
	crowd(W, 12)
	ok(mount(W, t), "on a turret without a way")
	ok(W.Pilots:Of(W.Player) == nil and t.Model:GetAttribute("PilotSkill") == nil, "it has a gunner, no pilot")
	local hits = 0
	W.Acts.Watch = function() hits += 1 end
	steps(W, 4)
	local still = hits
	steps(W, 3)
	ok(hits - still == 0, "it waits for the trigger (%d hits)", hits - still)
	local eye = t.CFrame.Position + V3(0, 3, 0)
	steps(W, 5, function() send(W, "ManAim", W.Player, eye, (V3(0, 0, -26) - eye).Unit, true) end)
	ok(hits > still, "and fires where its gunner aims")
	ok(near(buff(W, t), 2.25, 1e-6), "at 1.5 x 1.5 (x%.3f)", buff(W, t))
	W.Man:Dismount(W.Player, "asked")
	steps(W, 4)
	ok(near(buff(W, t), 1, 1e-6), "off again")
	clean(W, "the others")
end

---------------------------------------------------------------- the ways themselves
local function shown(W)
	local list = {}
	W.Acts.WatchShow = function(_, name) table.insert(list, { Name = name, At = W.Clock() }) end
	return list
end
local function count(list, name)
	local n = 0
	for _, e in ipairs(list) do if e.Name == name then n += 1 end end
	return n
end

if table.find(WAYS, "GiantCat") then
	print("the laser pointer")
	local W = world("GiantCat")
	local t = W.T
	local P = t.Item.Act.Pilot
	mount(W, t)
	local list = shown(W)
	local n = 0
	local function dot(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local act = W.Acts:Get(t)
	dot(0, -20)
	W.Step(DT)
	dot(0, -21)
	W.Step(DT)
	ok(count(list, "Out") == 1 and act.Cat ~= nil and act.Cat.Do == "Down", "the first move brings her down")
	steps(W, P.Down + 0.1)
	-- after the dot: as fast as she can and no faster, past it when it turns, round and back
	local C, fastest, past = act.Cat, 0, 0
	local wasX, wasZ = C.X, C.Z
	for i = 1, 75 do
		dot(i < 38 and 20 or -20, -26 + 3 * (i % 2)) -- (it never stands still)
		W.Step(DT)
		fastest = math.max(fastest, math.sqrt((C.X - wasX) ^ 2 + (C.Z - wasZ) ^ 2) / DT)
		wasX, wasZ = C.X, C.Z
		if i >= 38 then past = math.max(past, C.X) end
	end
	ok(fastest <= P.Run * 1.05 and fastest > P.Run * 0.6, "she runs %.1f studs a second at the most", fastest)
	ok(C.X < 5, "and is on her way back (%.1f)", C.X)
	-- a dot that hardly moves is no fun: she stands at it and does nothing
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	steps(W, 1, function() dot(-20 + 0.4 * math.random(), -26) end)
	list = shown(W)
	C.Tease, C.Ran = 0, 0
	steps(W, 1.5, function() dot(-20 + 0.4 * math.random(), -26) end)
	ok(count(list, "Pounce") == 0, "not teased she doesn't jump")
	-- teased, then held still on a crowd: a jump on all of them
	local mobs = crowd(W, 12, 1e12, V3(6, 0, -28))
	for i = 1, 75 do
		local a = i * 0.35
		dot(6 + math.cos(a) * 10, -28 + math.sin(a) * 7)
		W.Step(DT)
	end
	ok(C.Tease > 0.95, "teased all the way (%.2f)", C.Tease)
	ok(count(list, "Bat") >= 3, "swatting as she runs (%d)", count(list, "Bat"))
	local before = {}
	for i, m in ipairs(mobs) do before[i] = m.Health end
	local skill, landed = W.Pilots:Of(W.Player).Skill, 0
	local swats
	steps(W, 0.24 + 0.05 + P.Wiggle + P.AirMost + 0.5, function()
		dot(6 + 0.3 * math.random(), -28)
		if C.Do == "Wiggle" and not swats then
			swats = true
			for i, m in ipairs(mobs) do before[i] = m.Health end
		end
	end)
	for i, m in ipairs(mobs) do if m.Health < before[i] then landed += 1 end end
	ok(count(list, "Pounce") == 1 and C.Do == "Lie", "held still: she wiggles and jumps")
	ok(landed >= 10, "on all of them (%d of 12)", landed)
	ok(W.Pilots:Of(W.Player).Skill > skill + 0.15, "and that counts (%.2f, was %.2f)", W.Pilots:Of(W.Player).Skill, skill)
	-- she stays there, purring, till the dot runs
	steps(W, 1, function() dot(6 + 0.3 * math.random(), -28) end)
	ok(C.Do == "Lie", "she stays")
	steps(W, 0.3, function() dot(-10, -30) end)
	ok(C.Do == "Run", "till the dot runs off")
	-- at its own wall, and behind it: she never is in it
	local into = false
	for i = 1, 260 do
		dot(12 * math.sin(i * 0.12), i % 90 < 60 and 2 * math.cos(i * 0.2) or 12)
		W.Step(DT)
		if math.abs(C.X) < 30 and math.abs(C.Z) < 5 + P.Body - 0.3 then into = true end
	end
	ok(not into, "teased along the wall she never runs or jumps into it")
	-- got off: home, and in a while she swats from her cushion again
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.2)
	ok(act.Cat == nil and count(list, "Home") == 1, "off her: she goes home")
	list = shown(W)
	steps(W, P.Home - 0.35)
	ok(count(list, "Swat") == 0, "on her way she doesn't swat from the cushion")
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	crowd(W, 12)
	steps(W, 5)
	ok(count(list, "Swat") >= 1, "then she does (%d)", count(list, "Swat"))
	clean(W, "cat")
end

if table.find(WAYS, "BabyVolcano") then
	print("burping a baby")
	local W = world("BabyVolcano")
	local t = W.T
	local P, A = t.Item.Act.Pilot, t.Item.Act
	mount(W, t)
	local got = {}
	local act = W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local mobs = crowd(W, 12, 1e12, V3(0, 0, -30))
	local n = 0
	local function button(down, x, z) n += 1 send(W, "ManButton", W.Player, down, n, x, z) end
	-- so many pats, one every `gap` seconds
	local function pats(count, gap, x, z)
		for _ = 1, count do
			button(true, x, z)
			steps(W, gap / 2)
			button(false, x, z)
			steps(W, gap / 2)
			if last("Burp") then return end
		end
	end
	local p = W.Pilots:Of(W.Player)
	-- one: a hiccup, and it doesn't count
	pats(1, 0.16, 0, -30)
	ok(last("Pat") ~= nil and act.Gas ~= nil, "a press is a pat")
	table.clear(got) -- (whatever it threw before)
	steps(W, P.Stop + P.Late + 0.1)
	ok(last("Burp") ~= nil and #last("Burp")[2] <= 2 and last("Burp")[6] == false, "one pat: a hiccup")
	steps(W, A.Fly + P.Swell + 0.2)
	ok(p.Skill == 0, "that is worth nothing (%.2f)", p.Skill)
	-- a few, then a stop
	table.clear(got)
	pats(6, 0.16, 0, -30)
	ok(last("Burp") == nil, "it waits as long as it is patted")
	steps(W, P.Stop + P.Late + 0.1)
	local some = last("Burp") and #last("Burp")[2] or 0
	ok(some >= 4 and some <= 6, "six pats and a stop: %d lumps", some)
	steps(W, 2)
	-- as fast as a hand can: full, and it doesn't wait for the stop
	table.clear(got)
	local skill = p.Skill
	pats(20, 0.15, 0, -30)
	local b = last("Burp")
	ok(b ~= nil and #b[2] == P.Globs + P.GlobsMore and b[6] == true, "patted full it erupts by itself (%d lumps)", b and #b[2] or 0)
	local far = 0
	for _, at in ipairs(b and b[2] or {}) do far = math.max(far, math.sqrt(at.X ^ 2 + (at.Z + 30) ^ 2)) end
	ok(far <= P.Around + 8, "all of it where the ring is (%.1f studs off at the most)", far)
	local before = {}
	for i, m in ipairs(mobs) do before[i] = m.Health end
	steps(W, A.Fly + P.Swell + 0.7)
	local hit = 0
	for i, m in ipairs(mobs) do if m.Health < before[i] then hit += 1 end end
	ok(hit >= 10 and p.Skill > skill + 0.1, "it hits %d of 12 and counts (%.2f, was %.2f)", hit, p.Skill, skill)
	-- the pools burn on while it is patted again
	for i, m in ipairs(mobs) do before[i] = m.Health end
	steps(W, 1)
	hit = 0
	for i, m in ipairs(mobs) do if m.Health < before[i] then hit += 1 end end
	ok(hit >= 6, "its pools burn %d of them", hit)
	-- slow pats come to nothing
	steps(W, 1)
	table.clear(got)
	local most = 0
	for _ = 1, 8 do
		button(true, 0, -30)
		steps(W, 0.1)
		button(false, 0, -30)
		steps(W, 0.45)
		most = math.max(most, last("Burp") and #last("Burp")[2] or 0)
	end
	ok(most <= 2, "patted slowly it only hiccups (%d lumps)", most)
	-- a hundred clicks a second: no quicker than a hand
	steps(W, 1)
	table.clear(got)
	local full, t0 = 0, W.Clock()
	steps(W, 10, function() for i = 1, 4 do button(i % 2 == 1, 0, -30) end end)
	for _, e in ipairs(got) do if e[1] == "Burp" and e[6] then full += 1 end end
	ok(full <= 10 / (1 / (P.Pat * P.Quick)) + 1, "a clicking machine gets %d full ones in %.0f s", full, W.Clock() - t0)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 3)
	ok(act.Gas == nil, "off it, nothing left behind")
	clean(W, "baby")
end

if table.find(WAYS, "HungryChest") then
	print("a trail of coins into a mouth")
	local W = world("HungryChest")
	local t = W.T
	local P, A = t.Item.Act.Pilot, t.Item.Act
	mount(W, t)
	local got = {}
	local act = W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function button(x, z)
		for _, down in ipairs({ true, false }) do n += 1 send(W, "ManButton", W.Player, down, n, x, z) steps(W, 0.04) end
	end
	n += 1
	send(W, "ManPilot", W.Player, n, 0, -40)
	steps(W, P.Rise + 0.1)
	local M = act.Maw
	ok(M ~= nil and last("Maw") ~= nil and M.At.Z < -A.Bite and math.abs(M.At.X) < 1, "its mouth lies in front of the wall")
	ok(M.At.Z + A.Bite < 0 and M.At.Z > -30, "clear of it (%.1f studs out)", -M.At.Z)
	-- nobody comes by himself
	local far = M.At + V3(0, 0, -34)
	local mobs = {}
	for i = 1, 8 do mobs[i] = W.Spawn({ Health = 1e12, Speed = 9, At = far + V3((i % 4) * 2.4 - 3.6, 0, -math.floor(i / 4) * 2.4) }) end
	local tempted = {}
	local real = W.Enemy.Tempt
	W.Enemy.Tempt = function(self, m, o, at, s) tempted[m] = at return real(self, m, o, at, s) end
	steps(W, 0.4)
	ok(next(tempted) == nil, "34 studs away nobody cares for its gold")
	button(far.X, far.Z + 8)
	ok(last("Coin") ~= nil and #M.Coins == 1, "a press throws a coin")
	steps(W, P.Toss + 0.4)
	local to = 0
	for _, at in pairs(tempted) do if math.abs(at.Z - (far.Z + 8)) < 1 then to += 1 end end
	ok(to >= 4, "%d of 8 come for it", to)
	button(far.X, far.Z + 19)
	button(far.X, far.Z + 21)
	ok(#M.Coins == P.Coins and last("Snap") == nil, "three coins lie there")
	steps(W, 3.5)
	local inside = #act:Near(M.At, A.Bite)
	ok(inside >= 5, "from coin to coin, and in: %d of 8", inside)
	local before, p = {}, W.Pilots:Of(W.Player)
	for i, m in ipairs(mobs) do before[i] = m.Health end
	button(far.X, far.Z)
	local s = last("Snap")
	ok(s ~= nil and #M.Coins == 0 and #s[4] >= 1 and #s[4] <= A.Swallow, "the coins are out: a press shuts it (%d inside)", s and #s[4] or 0)
	ok(p.Skill > 0, "and that counts (%.2f)", p.Skill)
	-- it chews: a press waits
	button(M.At.X, M.At.Z)
	ok(#got > 0 and last("Snap") == s, "it can't bite while it chews")
	steps(W, P.Chew + 0.6)
	local hit = 0
	for i, m in ipairs(mobs) do if m.Health < before[i] then hit += 1 end end
	ok(hit >= 5, "%d are bitten", hit)
	ok(last("Snap") ~= s or #M.Coins == 1, "but the press was kept")
	-- pointing another way: the first coin of a trail turns it
	while #M.Coins > 0 do button(far.X, far.Z) steps(W, 0.3) end
	steps(W, P.Chew + 0.3)
	local was = M.At
	button(38, -4)
	ok((M.At - was).Magnitude > 8 and M.At.X > 5, "it turns to where you throw the first coin (%.0f, %.0f)", M.At.X, M.At.Z)
	was = M.At
	button(0, -40)
	ok(M.At == was, "and stays there for the rest of the trail")
	W.Enemy.Tempt = real
	W.Man:Dismount(W.Player, "asked")
	steps(W, 3)
	ok(act.Maw == nil and last("Maw")[2] == nil, "off it: the mouth goes back into the ground")
	clean(W, "chest")
end

if table.find(WAYS, "SnowballRoller") then
	print("steering the snowball")
	local W = world("SnowballRoller")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local t = W.T
	local far = crowd(W, 14, 1e12, V3(24, 0, -26)) -- off to the right
	mount(W, t)
	local list = shown(W)
	local n = 0
	local function steer(x) n += 1 send(W, "ManPilot", W.Player, n, x, 0) end
	local function press(down) n += 1 send(W, "ManButton", W.Player, down, n, W.Pilots:Of(W.Player).X, 0) end
	steer(0.001)
	steer(0.05)
	steps(W, 0.1)
	local act = W.Acts:Get(t)
	ok(act.Steered ~= nil and count(list, "Steer") == 1, "the first move sends a ball off")
	local ball = act.Steered
	local fastest, turned = 0, 0
	local wasX, wasZ, wasYaw
	local x = 0.05
	for _ = 1, 45 do
		x -= 0.09
		steer(math.max(x, -0.75))
		W.Step(DT)
		if W.Clock() > ball.From and act.Steered == ball then
			if wasX then
				fastest = math.max(fastest, math.sqrt((ball.X - wasX) ^ 2 + (ball.Z - wasZ) ^ 2) / DT)
				turned = math.max(turned, math.abs(M.Wrap(ball.Yaw - wasYaw)) / DT)
			end
			wasX, wasZ, wasYaw = ball.X, ball.Z, ball.Yaw
		end
	end
	local P = t.Item.Act.Pilot
	ok(fastest <= P.Speed * 1.05 and turned <= P.Turn * 1.05, "it keeps to its speed (%.1f) and turn (%.2f)", fastest, turned)
	ok(ball.X > 6, "it goes where it is steered (%.1f, %.1f)", ball.X, ball.Z)
	ok(ball.R > t.Item.Act.Radius + 0.1, "and grows as it rolls (%.2f)", ball.R)
	for _ = 1, 90 do
		if ball.Picked >= 4 or act.Steered ~= ball then break end
		steer(M.Yaw(V3(24 - ball.X, 0, -26 - ball.Z)))
		W.Step(DT)
	end
	ok(ball.Picked >= 4, "it picks up who it meets (%d)", ball.Picked)
	local inside = 0
	for _, m in ipairs(far) do if m.Gone then inside += 1 end end
	ok(inside > 0, "small ones are in it (%d)", inside)
	press(true)
	steps(W, 0.1)
	ok(act.Steered ~= ball and count(list, "Burst") == 1, "a press bursts it")
	press(false)
	ok(W.Pilots:Of(W.Player).Skill > 0.1, "and a good catch counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	steps(W, P.Next + 0.2, function() steer(math.random()) end)
	ok(act.Steered ~= nil and act.Steered ~= ball, "the next ball comes by itself")
	-- straight out and never burst: at the end of its range
	ball = act.Steered
	for i = 1, 200 do
		steer(0.6 + 0.02 * (i % 2))
		W.Step(DT)
		if act.Steered ~= ball then break end
	end
	local out = math.sqrt(ball.X ^ 2 + ball.Z ^ 2)
	ok(act.Steered ~= ball and out <= act.Range + 1.5, "at the end of its range it bursts by itself (%.1f of %.1f)", out, act.Range)
	-- back at its own wall: along it, never into it
	local into = false
	for i = 1, 260 do
		steer(math.pi - 0.3 + 0.02 * (i % 2))
		W.Step(DT)
		local b = act.Steered
		if b and W.Clock() > b.From and math.abs(b.X) < 30 and math.abs(b.Z) < 4.9 then into = true end
	end
	ok(not into, "steered back at the wall it slides along it")
	-- on a boss it bursts
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	W.Spawn({ Health = 1e15, Size = 4, Boss = true, Speed = 0.001, At = V3(0, 0, -30) })
	steps(W, 2, function() steer(0.01 * math.random()) end)
	list = shown(W)
	steps(W, 4, function() steer(0.01 * math.random()) end)
	ok(count(list, "Burst") >= 1, "on a boss it bursts")
	-- got off while one rolls: it goes on and bursts
	for _ = 1, 60 do steer(0.01 * math.random()) W.Step(DT) if act.Steered and W.Clock() > act.Steered.From then break end end
	ball = act.Steered
	W.Man:Dismount(W.Player, "asked")
	steps(W, 8)
	ok(ball ~= nil and act.Steered == nil, "its pilot off, the ball rolls on and bursts")
	clean(W, "snowball")
end

if table.find(WAYS, "TheFisherman") then
	print("fishing")
	local W = world("TheFisherman")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	mount(W, t)
	steps(W, 3)
	-- one alone out there, and a crowd 16 studs to its right
	local one = W.Spawn({ Health = 1e12, Size = 1.4, Speed = 0.001, At = V3(-8, 0, -28) })
	local mobs = crowd(W, 9, 1e12, V3(8, 0, -28))
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local function button(down, x, z) n += 1 send(W, "ManButton", W.Player, down, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	button(true, -8, -28)
	steps(W, P.Cast + 0.1)
	ok(one.Gone ~= nil and last("Hang") ~= nil and last("Hang")[2] == one, "a press hooks the one at the ring")
	local health = mobs[1].Health
	for i = 1, 20 do at(-8 + 16 * i / 20, -28) W.Step(DT) end
	steps(W, 0.3)
	ok(one.Gone ~= nil and mobs[1].Health == health, "it hangs there while the button is down, nobody is hurt")
	ok(last("Track") ~= nil and last("Track")[2].X > 4, "over the ring (%.1f)", last("Track") and last("Track")[2].X or 0)
	button(false, 8, -28)
	steps(W, P.Fall + 0.15)
	ok(one.Gone == nil and near(one.Ground.X, 8, 1.5), "let go: it is down where the ring was (%.1f)", one.Ground.X)
	local hurt = 0
	for _, m in ipairs(mobs) do if m.Health < 1e12 then hurt += 1 end end
	ok(hurt >= 6 and one.Health < 1e12 and last("Drop")[4] == hurt, "it hurts itself and those under it (%d)", hurt)
	ok(p.Skill > 0.25, "from high up on so many: that counts (%.2f)", p.Skill)
	-- nobody there: a boot, and the closest get it
	table.clear(got)
	local before, skill = 0, p.Skill
	for _, m in ipairs(mobs) do before += m.Health end
	button(true, -20, -14)
	steps(W, P.Cast + 0.1)
	button(false, -20, -14)
	ok(last("Boot") ~= nil and last("Hang") == nil, "nobody at the ring: an old boot")
	steps(W, P.Boot + 0.1)
	local after = one.Health
	for _, m in ipairs(mobs) do after += m.Health end
	ok(after < before + one.MaxHealth, "it still hits somebody")
	ok(p.Skill < skill, "but that wasn't good (%.2f)", p.Skill)
	-- held on to for too long: it slips off
	table.clear(got)
	steps(W, 4)
	button(true, 8, -28)
	steps(W, P.Cast + P.Hold + P.Fall + 0.2)
	ok(last("Let") ~= nil and last("Let")[5] == true and last("Drop") ~= nil, "too long: it slips off by itself")
	button(false, 8, -28)
	-- its line is only so long
	steps(W, 4)
	local m
	button(true, 8, -28)
	steps(W, P.Cast + 0.1)
	m = last("Hang")[2]
	local from = last("Hang")[3]
	at(-50, -28)
	steps(W, 1)
	button(false, -50, -28)
	steps(W, 0.6)
	local ground
	ground = m.Ground
	ok(ground and (ground - from).Magnitude <= P.Reach + 3, "it swings %.1f studs at most (%.1f)", P.Reach, ground and (ground - from).Magnitude or 0)
	-- a boss: he only tugs
	for _, e in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(e) end
	local boss = W.Spawn({ Health = 1e15, Size = 4, Boss = true, Speed = 0.001, At = V3(0, 0, -30) })
	steps(W, 0.5)
	table.clear(got)
	button(true, 0, -30)
	steps(W, P.Cast + P.Tug * P.Tugs + 0.3)
	local tugs = 0
	for _, e in ipairs(got) do if e[1] == "Tug" then tugs += 1 end end
	ok(tugs == P.Tugs and boss.Gone == nil and boss.Health < 1e15, "a boss is tugged at %d times", tugs)
	button(false, 0, -30)
	-- off it with one on the line: it comes down
	W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-10, 0, -20) })
	steps(W, 0.5)
	button(true, -10, -20)
	steps(W, P.Cast + 0.4)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1.5)
	local gone = 0
	for _, e in pairs(W.Enemy:GetEnemies()) do if e.Gone then gone += 1 end end
	ok(act.Fishing == nil and gone <= 1, "got off with one on the line: it is let down")
	clean(W, "fishing")
end

if table.find(WAYS, "JackInTheBox") then
	print("cranking")
	local M = H.World().req("ReplicatedStorage/Shared/Util/PilotMoves")
	local x, far = 0, 0
	for i = 1, 400 do
		local to = M.Round(i * 1.7)
		ok(math.abs(to) <= 20, "round and round it stays in reach")
		if i % 3 ~= 0 then -- (every third message is lost)
			far += M.Since(to, x)
			x = to
		end
	end
	ok(near(far, 400 * 1.7, 1e-6), "no turn is lost with a message (%.2f)", far)
	ok(M.Since(5, 5 + 1e-9) == 0, "standing still is no turn")

	local W = world("JackInTheBox")
	local t = W.T
	local P, A = t.Item.Act.Pilot, t.Item.Act
	mount(W, t)
	local mobs = crowd(W, 9, 1e12, V3(4, 0, -26))
	steps(W, 0.5)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function all(name) local list = {} for _, e in ipairs(got) do if e[1] == name then table.insert(list, e) end end return list end
	local n, turned = 0, 0
	local function crank(turns, speed) -- so many turns, 20 messages a second
		for _ = 1, math.floor(turns / speed * 20 + 0.5) do
			n += 1
			turned += speed / 20
			send(W, "ManPilot", W.Player, n, M.Round(turned * P.Studs), 0)
			steps(W, 0.05)
		end
	end
	local function button()
		n += 1
		send(W, "ManButton", W.Player, true, n, M.Round(turned * P.Studs), 0)
		steps(W, 0.05)
		n += 1
		send(W, "ManButton", W.Player, false, n, M.Round(turned * P.Studs), 0)
	end
	local p = W.Pilots:Of(W.Player)
	button()
	ok(#all("Pop") == 0, "nothing in the spring: no pop")
	crank(1, 2)
	local few = #all("Note")
	ok(few >= 3 and few <= 6, "a turn is some notes of the tune (%d)", few)
	button()
	steps(W, 0.1)
	local small = all("Pop")[1]
	ok(small and small[5] < 0.3 and small[3] < 6, "popped early he is small (%.2f, %.1f studs)", small and small[5] or -1, small and small[3] or -1)
	crank(1, 2)
	ok(#all("Pop") == 1, "while he is out there is no other pop")
	steps(W, 2)
	table.clear(got)
	-- the whole tune, all by itself at the end; how far they run
	local before = {}
	for i, m in ipairs(mobs) do before[i] = m.Ground end
	W.Pilots:Of(W.Player).Skill = 0
	crank(6.6, 2.4)
	steps(W, 0.6)
	local pops = all("Pop")
	ok(#all("Note") >= A.PopAt - 1 and #pops == 1 and pops[1][5] == 1 and near(pops[1][3], P.Radius[2]), "the whole tune: %d notes, and out he comes at its end (%d)", #all("Note"), #pops)
	local ran = 0
	for i, m in ipairs(mobs) do if (m.Ground - before[i]).Magnitude > 2 then ran += 1 end end
	ok(ran >= 5, "they run (%d)", ran)
	ok(p.Skill > 0.35, "that counts (%.2f)", p.Skill)
	-- the handle stands still: the spring lets go
	steps(W, 2.2)
	table.clear(got)
	crank(2.5, 2.4)
	ok(#all("Pop") == 0, "not while you turn")
	steps(W, P.Slip + 0.3)
	ok(#all("Pop") == 1, "it stands still: out he comes")
	-- hands of a machine: no faster than the handle goes
	steps(W, 2.2)
	table.clear(got)
	crank(8, 30)
	ok(#all("Note") <= 0.3 * P.Fast * 1.1 * P.Eighths + 2, "never faster than the handle can go (%d notes)", #all("Note"))
	clean(W, "cranking")
end

if table.find(WAYS, "HornetHive") then
	print("sweeping")
	local M = H.World().req("ReplicatedStorage/Shared/Util/PilotMoves")
	ok(near(M.Off(3, 4, 0, 0, 6, 0), 4) and near(M.Off(9, 4, 0, 0, 6, 0), 5) and near(M.Off(1, 0, 1, 1, 1, 1), 1), "how far off its way")
	local W = world("HornetHive")
	local t = W.T
	local P = t.Item.Act.Pilot
	mount(W, t)
	steps(W, 3)
	-- a row of monsters, one of them off to the side
	local row = {}
	for i = 1, 6 do row[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-15 + 5 * i, 0, -26) }) end
	local off = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(0, 0, -40) })
	local hits, act, got = {}, W.Acts:Get(t), {}
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	at(-18, -26)
	steps(W, 0.8)
	W.Acts.Watch = function(o, m) if o.Obj == t then hits[m] = (hits[m] or 0) + 1 end end
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, name) return show(self, name, ...) end)
	-- once along the row
	for i = 1, 24 do at(-18 + 1.6 * i, -26) steps(W, 1 / 30) end
	steps(W, 0.3)
	local stung = 0
	for _, m in ipairs(row) do stung += hits[m] or 0 end
	ok(stung == 6 and not hits[off], "swept along the row: each of them once (%d), nobody else", stung)
	ok(table.find(got, "Jab") ~= nil and table.find(got, "Track") ~= nil, "others see it")
	local p = W.Pilots:Of(W.Player)
	ok(p.Skill > 0.02, "that counts (%.2f)", p.Skill)
	-- standing on one of them: now and then, not all the time
	steps(W, 1.5)
	at(0, -40)
	hits = {}
	steps(W, 2.4)
	ok(hits[off] and hits[off] >= 2 and hits[off] <= 3, "hovering over one: again every %.1f s (%d)", P.Again, hits[off] or 0)
	-- it goes only so fast
	at(-40, -10)
	steps(W, 0.1)
	ok(act.Flight and act.Flight.X > -14, "there is no jumping across the map (%.1f)", act.Flight and act.Flight.X or 0)
	-- stings bring hornets too, and a kill brings less than it does without a pilot (it kills far more now)
	steps(W, 1.2) -- (first the last sting of the one before is paid: it can come due just as they leave)
	at(-40.5, -10)
	W.Spawn({ Health = 1, Speed = 0.001, At = V3(-40, 0, -10) })
	local before = act.Kills
	hits = {}
	steps(W, 1.5)
	stung = 0
	for _, k in pairs(hits) do stung += k end -- (one, or two if it stings the one it leaves once more)
	ok(stung >= 1 and stung <= 2 and near(act.Kills, before + 1 / P.Hatch[2] + stung / P.Stings, 1e-6), "a kill counts (%.3f with %d stings)", act.Kills - before, stung)
	act.Kills = 0.99
	W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-40, 0, -10) })
	steps(W, 3)
	ok(act.Kills > 1 and t.Model:GetAttribute("Act_Swarm") == t.Item.Act.Hornets + 1, "and so do stings: one more hornet (%.3f)", act.Kills)
	clean(W, "sweeping")
end

if table.find(WAYS, "FrogKing") then
	print("snapping and jumping")
	local W = world("FrogKing")
	local t = W.T
	local A = t.Item.Act
	local P = A.Pilot
	mount(W, t)
	local act, got, hits = W.Acts:Get(t), {}, {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	W.Acts.Watch = function(o, m) if o.Obj == t then hits[m] = (hits[m] or 0) + 1 end end
	local function all(name) local list = {} for _, e in ipairs(got) do if e[1] == name then table.insert(list, e) end end return list end
	local n = 0
	local function point(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local function click(x, z)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		n += 1
		send(W, "ManButton", W.Player, false, n, x, z)
	end
	local p = W.Pilots:Of(W.Player)

	-- mud
	point(10, -30)
	steps(W, 0.3)
	click(10, -30)
	steps(W, 0.3)
	ok(#all("Tongue") == 1 and #all("Lick") == 1 and all("Lick")[1][3] == true, "nobody there: a mouthful of mud")
	ok(p.Skill == 0, "which costs nothing")
	-- three beside each other (and enough others far away: only a share of all there are may be gone at once)
	crowd(W, 30, 1e12, V3(40, 0, -90))
	local three = {}
	for i = 1, 3 do three[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-10 + 1.6 * i, 0, -24) }) end
	point(-7, -24)
	steps(W, 0.5)
	click(-7, -24)
	steps(W, P.Tongue + 0.1)
	local bite = all("Bite")[1]
	ok(bite and #bite[2] == 3, "three that stand together stick to it (%d)", bite and #bite[2] or 0)
	local gone = 0
	for _, m in ipairs(three) do if m.Gone then gone += 1 end end
	ok(gone == 3, "and are gone for a moment")
	steps(W, A.Chew + 0.2)
	for _, m in ipairs(three) do ok(m.Health > 0 and not m.Gone and hits[m] == 1, "chewed and back on the lane") end
	ok(near(act.Eaten, 3 * A.Belly / P.Belly, 1e-6), "his belly knows (%.2f)", act.Eaten)
	-- the same ones at once: they hold on, he licks one of them
	click(-7, -24)
	steps(W, 0.4)
	ok(#all("Bite") == 1 and #all("Lick") == 2 and not all("Lick")[2][3], "nobody is eaten twice in a row")
	-- clicking like mad is no faster
	got = {}
	for _ = 1, 60 do click(-7, -24) steps(W, 1 / 30) end
	ok(#all("Tongue") <= math.ceil(2 / P.Every) + 1, "clicking like mad: a tongue every %.1f s (%d in 2 s)", P.Every, #all("Tongue"))

	-- full: the jump, at most so far
	steps(W, P.Every + 0.2)
	act.Eaten = A.Belly
	crowd(W, 12, 1e12, V3(0, 0, -24))
	steps(W, 0.1)
	got, hits = {}, {}
	point(0, -48)
	click(0, -48)
	steps(W, 0.1)
	local leap = all("Leap")[1]
	ok(leap ~= nil and #all("Tongue") == 0, "full, a click is the jump")
	ok(leap and math.sqrt((leap[2].X - act.Foot.X) ^ 2 + (leap[2].Z - act.Foot.Z) ^ 2) <= A.Leap + 0.1, "no farther than he can")
	-- a click too soon does nothing; one as he lands bounces him on
	click(0, -20)
	steps(W, P.Crouch + P.Air - 0.1 - 0.12)
	ok(#all("Flop") == 0 and #all("Boing") == 0 and act.Jump and not act.Jump.Want, "too soon for a bounce: nothing")
	point(0, -24)
	click(0, -24)
	steps(W, 0.2)
	local first = all("Boing")[1]
	ok(#all("Flop") == 1 and first ~= nil and math.sqrt((first[2].X - act.Foot.X) ^ 2 + (first[2].Z - act.Foot.Z + 24) ^ 2) < 0.1, "down, and up again to where you point")
	ok(act.Eaten == A.Belly, "still fat: that is what he bounces on")
	local was = p.Skill
	steps(W, P.Air)
	ok(#all("Flop") == 2 and p.Skill > was and all("Flop")[2][4] >= 10, "the second landing hits the crowd (%d) and counts", all("Flop")[2] and all("Flop")[2][4] or 0)
	click(0, -24)
	steps(W, P.Air + 0.15)
	ok(#all("Boing") == 2 and #all("Flop") == 3, "and once more")
	click(0, -24)
	steps(W, 0.1)
	ok(#all("Boing") == 2 and act.Eaten == 0, "twice at most, then he is thin again")
	-- home, and the tongue works again (a click on the way home waits for it)
	steps(W, P.Lie)
	click(-7, -24)
	steps(W, P.Home + 0.2)
	ok(#all("Tongue") == 1, "home, a tongue again (%d)", #all("Tongue"))

	-- off in the middle of a jump: he still comes down, and goes on by himself
	act.Eaten = A.Belly
	steps(W, 1)
	got = {}
	click(0, -24)
	steps(W, 0.2)
	ok(#all("Leap") == 1, "up again")
	W.Man:Dismount(W.Player)
	steps(W, 0.8)
	ok(#all("Flop") == 1 and #all("Tongue") == 0, "got off in the air: he lands")
	steps(W, 4)
	ok(#all("Tongue") > 0, "and eats by himself")
	clean(W, "snapping")

	-- a flyer is seen from above
	W = world("FrogKing")
	t = W.T
	mount(W, t)
	act, got, n = W.Acts:Get(t), {}, 0
	local show2 = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show2(self, name, ...) end)
	W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(1.5, 0, -24) })
	local bird = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-1.5, 0, -24), Flying = true })
	point(0.5, -24)
	steps(W, 0.4)
	click(0.5, -24)
	steps(W, 0.3)
	local caught = all("Bite")[1]
	ok(caught and caught[2][1] == bird, "a flyer goes first")
	clean(W, "a flyer")
end

if table.find(WAYS, "GiantToaster") then
	print("toasting")
	local W = world("GiantToaster")
	local t = W.T
	local mobs = crowd(W, 12)
	mount(W, t)
	local got = {}
	local act = W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local n = 0
	local function button(down, held) n += 1 send(W, "ManButton", W.Player, down, n, 0, -26, held) end
	local function toast(seconds, says)
		table.clear(got)
		button(true)
		steps(W, seconds)
		button(false, says or seconds)
		steps(W, 0.1)
		for _, e in ipairs(got) do if e[1] == "Toast" then return e[2], e[8] end end
		return nil
	end
	local T = t.Item.Act.Pilot.Timing
	ok(toast(0.2) == "Early", "let go too soon: white bread")
	steps(W, 1.5)
	local kind, row = toast((T.From + T.To) / 2)
	ok(kind == "Golden" and row == 1, "let go in time: golden (%s, %s)", tostring(kind), tostring(row))
	local burning = 0
	for _ = 1, 45 do
		W.Step(DT)
		burning = 0
		for _, m in ipairs(mobs) do if m.BurnUntil and m.BurnUntil > W.Clock() then burning += 1 end end
		if burning > 0 then break end
	end
	ok(burning > 0, "golden slices set them on fire (%d)", burning)
	steps(W, 1)
	local Q = t.Item.Act.Pilot.Quick
	kind, row = toast((T.From + T.To) / 2 / (1 + Q))
	ok(kind == "Golden" and row == 2, "the second in a row toasts quicker (%s, %s)", tostring(kind), tostring(row))
	steps(W, 1)
	ok(toast(T.To + 0.15) == "Late", "let go too late: black")
	ok(act.Row == 0, "and the row is over")
	steps(W, 1.5)
	-- forgotten
	table.clear(got)
	button(true)
	steps(W, t.Item.Act.Pilot.Burnt + 0.3)
	local popped = nil
	for _, e in ipairs(got) do if e[1] == "Toast" then popped = e[2] end end
	ok(popped == "Late", "forgotten it pops by itself, black (%s)", tostring(popped))
	table.clear(got)
	button(false, 2.4)
	steps(W, 0.3)
	ok(#got == 0, "and letting go then does nothing more")
	-- lies about how long
	steps(W, 1.5)
	ok(toast(0.2, 1.1) == "Early", "0.2 s held and called 1.1: the server's clock counts")
	steps(W, 1.5)
	ok(toast(1.0, 1.15) == "Golden", "a little off for the lag: the client's word counts")
	-- it lands where the ring is, never past its range
	send(W, "ManPilot", W.Player, 9000, 0, -500)
	local p = W.Pilots:Of(W.Player)
	ok(math.sqrt(p.X ^ 2 + p.Y ^ 2) <= W.Player:GetAttribute("ManningRange") + 0.01, "the ring stays in range (%.1f)", p.Y)
	clean(W, "toast")
end

if table.find(WAYS, "TubeMan") then
	print("swinging")
	local W = world("TubeMan")
	local t = W.T
	crowd(W, 14, 1e12, V3(0, 0, -17))
	mount(W, t)
	local got = {}
	local act = W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, W.Clock(), ... }) return show(self, name, ...) end)
	local n = 0
	local function lever(x) n += 1 send(W, "ManPilot", W.Player, n, x, 0) end
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	lever(1)
	steps(W, 0.1)
	local s = last("Swing") -- (each side reaches a little over the middle: Act.Pilot.Middle, 8 degrees)
	ok(s and s[3] == 1 and s[4].X > t.CFrame.X - 3.2, "to the right: the right arm, on the right (%s)", s and tostring(s[4]) or "none")
	steps(W, 0.35)
	lever(-1)
	steps(W, 0.1)
	s = last("Swing")
	ok(s and s[3] == -1 and s[4].X < t.CFrame.X + 3.2, "to the left: the left arm, on the left (%s)", s and tostring(s[4]) or "none")
	steps(W, 0.35)
	ok(W.Pilots:Of(W.Player).Skill > 0.1, "in time: the swing grows (%.2f)", W.Pilots:Of(W.Player).Skill)
	-- holding it over does nothing more
	local before = #got
	steps(W, 1.2, function() lever(-1 + 0.05 * (n % 2)) end)
	ok(#got == before, "leaning on it is one slap, not many")
	-- too hasty
	lever(1)
	steps(W, 0.1)
	local skill = W.Pilots:Of(W.Player).Skill
	lever(-1)
	steps(W, 0.1)
	ok(last("Knot") ~= nil and W.Pilots:Of(W.Player).Skill < skill, "turned round before the arm is down: a knot")
	local knots = #got
	lever(1)
	steps(W, 0.1)
	ok(#got == knots, "tied up he does nothing")
	-- a steady swing gets longer arms and quicker
	steps(W, 0.6)
	local side = 1
	for _ = 1, 16 do
		side = -side
		lever(side)
		steps(W, 0.4)
	end
	s = last("Swing")
	ok(s[6] < 0.25 and s[7] > 0.8, "a steady swing is quicker (%.2f s) and good (%.2f)", s[6], s[7])
	-- it turns to a crowd that comes from the side
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	crowd(W, 10, 1e12, V3(20, 0, -6))
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	for _ = 1, 8 do
		side = -side
		lever(side)
		steps(W, 0.4)
	end
	ok(M.Wrap(act.Way) < -0.8, "he turns to the crowd by himself (%.2f)", act.Way)
	clean(W, "tube man")
end

if table.find(WAYS, "MonsterFlinger") then
	print("the elephant's hammer throw")
	local M = H.World().req("ReplicatedStorage/Shared/Util/PilotMoves")
	local PM = H.World().req("ReplicatedStorage/Shared/Util/PilotMath")
	local W = world("MonsterFlinger")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	ok(near(M.Turns(P.Once, P.Once, P.Twice), 1, 1e-6) and near(M.Turns(P.Twice, P.Once, P.Twice), 2, 1e-6), "once round, twice round, as the data says")
	mount(W, t)
	steps(W, 3)
	-- one alone to the left, a crowd ahead
	local one = W.Spawn({ Health = 1e12, Size = 1.6, Speed = 0.001, At = V3(-24, 0, -10) })
	local mobs = crowd(W, 9, 1e12, V3(4, 0, -28))
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function button(down, x, z) n += 1 send(W, "ManButton", W.Player, down, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	local function to(x, z) return PM.Yaw(V3(x, 0, z)) end
	-- lets go when the line points at x, z for the k-th time
	local function when(k, x, z)
		local w = last("Whirl")
		local was
		for i = 0, 200 do
			local off = PM.Wrap(w[5] - 2 * math.pi * M.Turns(i / 100, P.Once, P.Twice) - to(x, z))
			if was and was > 0 and off <= 0 and was < 1 then
				k -= 1
				if k == 0 then return i / 100 end
			end
			was = off
		end
		return nil
	end
	button(true, -24, -10)
	steps(W, P.Grab + 0.07)
	ok(one.Gone ~= nil and last("Whirl") ~= nil and last("Whirl")[2] == one, "a press grabs the one you look at")
	ok(last("Whirl")[4] <= P.Most + 1e-6 and last("Whirl")[4] > P.Once, "and round it goes for %.2f s at most", last("Whirl")[4])
	local fresh = true
	for _, m in ipairs(mobs) do if m.Health < 1e12 then fresh = false end end
	steps(W, when(1, 4, -28) - 0.05)
	ok(fresh and one.Gone ~= nil, "nobody is hurt while it goes round")
	button(false, 4, -28)
	W.Step(DT)
	local toss = last("Toss")
	ok(toss ~= nil and math.abs(toss[3].X - 4) < 6 and math.abs(toss[3].Z + 28) < 6, "let go: it flies into the crowd it points at")
	steps(W, P.Fly + P.Slide + 0.1)
	local hurt = 0
	for _, m in ipairs(mobs) do if m.Health < 1e12 then hurt += 1 end end
	ok(hurt >= 6 and one.Health < 1e12 and one.Gone == nil, "it goes through them and is back on its feet (%d)", hurt)
	ok((one.Ground - V3(4, 0, -28)).Magnitude < 20, "about where it was thrown to")
	local once = p.Skill
	ok(once > 0.1, "that counts (%.2f)", once)
	-- the wrong way: round the world, and down where it stood
	table.clear(got)
	steps(W, 3)
	local where = one.Ground
	button(true, where.X, where.Z)
	steps(W, P.Grab + 0.4)
	button(false, 0, 40)
	W.Step(DT)
	local world_ = last("World")
	ok(last("Toss") == nil and world_ ~= nil, "nobody that way: round the world")
	local skill = p.Skill
	steps(W, world_[4] + 0.1)
	ok(world_[2].Gone == nil and (world_[2].Ground - world_[3]).Magnitude < 4, "and down where it was")
	ok(p.Skill <= skill and one.Health > 0, "that wasn't good")
	-- never let go: he gets dizzy
	table.clear(got)
	steps(W, 3)
	button(true, 4, -28)
	steps(W, P.Grab + P.Most + P.Slack + 0.1)
	ok(act.Swing == nil and (last("Toss") or last("World")), "held for too long: he lets go by himself")
	button(false, 4, -28)
	steps(W, 1.2)
	local gone = 0
	for _, e in pairs(W.Enemy:GetEnemies()) do if e.Gone then gone += 1 end end
	ok(gone == 0, "nobody is still up there (%d)", gone)
	-- off it with one in the trunk
	button(true, 4, -28)
	steps(W, P.Grab + 0.2)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1.8)
	gone = 0
	for _, e in pairs(W.Enemy:GetEnemies()) do if e.Gone then gone += 1 end end
	ok(act.Swing == nil and gone <= 1, "got off with one in the trunk: it is let go")
	-- a boss is slapped
	for _, e in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(e) end
	mount(W, t)
	steps(W, 2)
	local boss = W.Spawn({ Health = 1e15, Size = 4, Boss = true, Speed = 0.001, At = V3(0, 0, -20) })
	steps(W, 0.3)
	table.clear(got)
	button(true, 0, -20)
	steps(W, P.Grab + 0.1)
	ok(boss.Gone == nil and last("Whirl") ~= nil and last("Whirl")[2] == false, "a boss is too heavy: the trunk goes round alone")
	button(false, 0, -20)
	steps(W, P.Slap + 0.1)
	ok(last("Slap") ~= nil and boss.Health < 1e15 and boss.Health > 1e15 * 0.5, "and slaps him")
	clean(W, "the hammer throw")
end

if table.find(WAYS, "JunkCannon") then
	print("vacuuming")
	local W = world("JunkCannon")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	mount(W, t)
	steps(W, 3)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local function button(down, x, z) n += 1 send(W, "ManButton", W.Player, down, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	at(0, -20)
	W.Step(DT)
	at(0.5, -20)
	W.Step(DT)
	local spill = last("Spill")
	ok(spill ~= nil and #spill[4] == P.Pieces, "the first move spills its junk")
	local reach, inside = 0, 0
	for _, s in ipairs(spill[4]) do
		reach = math.max(reach, math.sqrt((s.X - act.Foot.X) ^ 2 + (s.Z - act.Foot.Z) ^ 2))
		if math.abs(s.X) < 30 and math.abs(s.Z) < 5 then inside += 1 end
	end
	ok(reach <= act.Range and inside == 0, "within reach (%.1f of %.1f), none in the wall (%d)", reach, act.Range, inside)
	-- over every piece with the button down
	local function sweep()
		for i = 1, P.Pieces do
			local c = act.Heap[i]
			if not c.In then
				for _ = 1, 4 do at(c.X - act.Foot.X + math.random(), c.Z - act.Foot.Z) W.Step(DT) end
			end
		end
	end
	local mobs = crowd(W, 14, 1e12, V3(4, 0, -28))
	steps(W, P.Out, function() at(0, -20 + math.random()) end)
	ok(#act.Heap.In == 0, "nothing goes up without the button")
	button(true, 0, -20)
	sweep()
	local have = #act.Heap.In
	ok(have >= P.Pieces - 1, "the draught takes what it passes over (%d of %d)", have, P.Pieces)
	local told = {}
	steps(W, 0.2)
	for _, g in ipairs(got) do if g[1] == "Nozzle" then for _, i in ipairs(g[3]) do told[i] = true end end end
	local many = 0
	for _ in pairs(told) do many += 1 end
	ok(many == #act.Heap.In, "and the clients hear of every piece (%d)", many)
	at(4, -28)
	W.Step(DT)
	local fresh = true
	for _, m in ipairs(mobs) do if m.Health < 1e12 then fresh = false end end
	button(false, 4, -28)
	W.Step(DT)
	local salvo = last("Salvo")
	ok(fresh and salvo ~= nil and #salvo[2] == have and #salvo[4] == have, "let go: all of it goes out")
	ok(near(salvo[3].X, 4, 0.1) and near(salvo[3].Z, -28, 0.1), "where it points")
	steps(W, P.Fly + P.Ripple + 0.1)
	local hurt = 0
	for _, m in ipairs(mobs) do if m.Health < 1e12 then hurt += 1 end end
	ok(hurt >= 10 and p.Skill > 0.25, "on all of them (%d, %.2f)", hurt, p.Skill)
	steps(W, P.Lie + 0.1, function() at(4, -28 + math.random()) end)
	local lie = 0
	for i = 1, P.Pieces do if not act.Heap[i].In and act.Heap[i].From <= W.Clock() then lie += 1 end end
	ok(lie == P.Pieces, "and there it lies again (%d)", lie)
	-- nothing in it
	table.clear(got)
	local skill = p.Skill
	button(true, 0, 30)
	at(0, 30)
	W.Step(DT)
	button(false, 0, 30)
	W.Step(DT)
	ok(last("Puff") ~= nil and last("Salvo") == nil and p.Skill < skill, "nothing in it: pfft")
	-- too greedy: it sneezes, and draws on as long as the button is down
	table.clear(got)
	button(true, 4, -28)
	sweep()
	steps(W, P.Choke + 0.8, function() at(4 + math.random(), -28) end)
	ok(last("Salvo") ~= nil and last("Salvo")[6] == true, "for too long: it has to sneeze")
	ok(act.Heap.On ~= nil, "and draws on")
	button(false, 4, -28)
	steps(W, 0.1)
	-- an item its owner's full bag deleted is in the next shot
	table.clear(got)
	local item = W.Catalog.Everything[1].Id
	W.Acts:Junk(W.Player, item)
	steps(W, 1.2, function() at(4 + math.random(), -28) end)
	button(true, 4, -28)
	sweep()
	button(false, 4, -28)
	W.Step(DT)
	ok(last("Mine") ~= nil and last("Mine")[4] == item, "what your bag deleted comes along")
	-- off it with something in the bag
	steps(W, 1.2, function() at(4 + math.random(), -28) end)
	button(true, 4, -28)
	sweep()
	table.clear(got)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1)
	ok(last("Salvo") ~= nil and last("Tidy") ~= nil and act.Heap == nil, "got off: out with it, and it is swept up")
	clean(W, "vacuuming")
end

if table.find(WAYS, "HotPotato") then
	print("hot potato")
	local W = world("HotPotato")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	mount(W, t)
	steps(W, 3)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local function press(x, z)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		n += 1
		send(W, "ManButton", W.Player, false, n, x, z, 0.05)
	end
	local p = W.Pilots:Of(W.Player)
	local function to(m) return m.Position.X - act.Foot.X, m.Position.Z - act.Foot.Z end
	local mobs = {}
	for i = 1, 12 do mobs[i] = crowd(W, 1, 1e12, V3(-12 + 4 * ((i - 1) % 4), 0, -20 - 4 * ((i - 1) // 4)))[1] end
	at(0, -20)
	W.Step(DT)
	at(0.5, -20)
	W.Step(DT)
	-- the first
	press(to(mobs[1]))
	W.Step(DT)
	ok(last("Lob") ~= nil and last("Lob")[3] == mobs[1].Model or last("Lob")[3] == mobs[1], "a press throws it at whoever the pointer is on")
	steps(W, P.Windup + P.Fly + P.Hop + 0.05)
	ok(act.Rally ~= nil and act.Rally.M == mobs[1] and not act.Rally.Air, "who has it then")
	ok(mobs[1].Health < 1e12, "and burns their fingers")
	-- on and on
	for i = 2, P.Throws + 1 do
		press(to(mobs[i]))
		W.Step(DT)
		ok(act.Rally ~= nil and act.Rally.M == mobs[i] and act.Rally.N == i - 1, "on to the next one (%d)", i - 1)
		if not act.Rally then break end
		if i <= P.Throws then steps(W, P.Hand + P.Hop + 0.05) end
	end
	ok(last("Pass")[6] == P.Throws, "the last throw (%d)", last("Pass")[6])
	table.clear(got)
	press(to(mobs[1]))
	steps(W, P.Hand + P.UhOh + 0.1)
	local bang = last("Bang")
	ok(bang ~= nil and bang[5] == P.Throws and near(bang[4], P.Bang[2], 0.01) and not bang[6], "it is the last one's, and as big as it gets")
	ok(p.Skill > 0.5, "well played (%.2f)", p.Skill)
	-- a press while it flies counts when it is caught; the same one twice: they count as further away
	steps(W, 1, function() at(5 + math.random(), -20) end)
	press(to(mobs[1]))
	W.Step(DT)
	press(to(mobs[2]))
	steps(W, P.Windup + P.Fly + P.Hop + 0.08)
	ok(act.Rally ~= nil and act.Rally.N == 1 and act.Rally.M == mobs[2], "a press in good time")
	-- too slow
	table.clear(got)
	local skill = p.Skill
	steps(W, P.Hand + P.Fuse[1] + P.Slack + 0.2, function() at(5 + math.random(), -20) end)
	bang = last("Bang")
	ok(bang ~= nil and bang[6] == true and bang[5] == 1 and bang[4] < 6, "too slow: a small bang in their hands")
	ok(p.Skill < skill, "which isn't worth much")
	-- all alone they juggle it
	for i = 2, 12 do W.Enemy:Despawn(mobs[i]) end
	steps(W, P.Next + 0.1, function() at(5 + math.random(), -20) end)
	press(to(mobs[1]))
	steps(W, P.Windup + P.Fly + P.Hop + 0.05)
	press(to(mobs[1]))
	steps(W, P.Hand + 0.05)
	ok(act.Rally ~= nil and act.Rally.N == 1 and act.Rally.M == mobs[1], "all alone they juggle it")
	-- they are gone, and nobody is about: it goes off where it is
	table.clear(got)
	W.Enemy:Despawn(mobs[1])
	steps(W, 0.2)
	ok(act.Rally == nil and last("Bang") ~= nil, "nobody left: it goes off where it lies")
	local one = crowd(W, 1, 1e12, V3(0, 0, -20))[1]
	-- GameConfig.Combos: one that somebody else set on fire can't throw it on
	local config = W.req("ReplicatedStorage/Shared/Data/GameConfig")
	for _, on in ipairs({ false, true }) do
		config.Combos = on
		steps(W, 1.5, function() at(5 + math.random(), -20) end)
		one.BurnUntil, one.CoatBy = W.Clock() + 5, "GiantToaster"
		local extra, watch = 0, W.Acts.Watch
		W.Acts.Watch = function(_, _, real, _, opts) if opts and opts.Extra then extra += real end end
		table.clear(got)
		press(to(one))
		steps(W, P.Windup + P.Fly + 0.1)
		bang = last("Bang")
		W.Acts.Watch = watch
		if on then
			ok(bang ~= nil and bang[5] == P.Throws and near(bang[4], P.Bang[2], 0.01) and act.Rally == nil, "in burning hands it goes off at once, as big as it gets")
			ok(extra > 0, "and harder (%.2f)", extra)
		else
			ok(bang == nil and act.Rally ~= nil and extra == 0, "without combos a burning one throws it on like any other")
			steps(W, P.Fuse[1] + P.Slack + 0.2)
		end
	end
	config.Combos = false
	-- off it with one in the air
	steps(W, P.Next + 0.1, function() at(5 + math.random(), -20) end)
	press(to(one))
	steps(W, 0.1)
	table.clear(got)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.3)
	ok(act.Rally == nil and last("Bang") ~= nil, "got off: it goes off")
	clean(W, "hot potato")
end

if table.find(WAYS, "DiscoBall") then
	print("on the beat")
	local W = world("DiscoBall")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local BPS = W.req("ReplicatedStorage/Shared/Data/TurretShow").Held.BeatsPerSecond
	local off, no = M.OffBeat(10.1, 2)
	ok(near(off, 0.1, 1e-9) and no == 20, "how far beside the beat")
	off, no = M.OffBeat(10.4, 2)
	ok(near(off, -0.1, 1e-9) and no == 21, "and before the next one")
	mount(W, t)
	steps(W, 3)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	local function press()
		n += 1
		send(W, "ManButton", W.Player, true, n, 0.5, -24)
		n += 1
		send(W, "ManButton", W.Player, false, n, 0.5, -24, 0.05)
		W.Step(DT)
	end
	-- to the next beat, and so many seconds past it (with the lag it is used to)
	local function beat(late)
		repeat
			at(0.5 + 0.3 * math.random(), -24)
			W.Step(DT)
			local d = M.OffBeat(W.Clock() + 1e6 + DT - (act.Desk and act.Desk.Lag or 0.06) - late, BPS)
		until math.abs(d) <= DT * 0.51
	end
	at(0, -24)
	W.Step(DT)
	local mobs = crowd(W, 14, 1e12, V3(0, 0, -24))
	steps(W, 1.5, function() at(0.5 + 0.3 * math.random(), -24) end)
	ok((act.Spot - V3(0.5, act.Spot.Y, -24)).Magnitude < 1.5, "the ball goes where you point")
	ok(t.Model:GetAttribute("Act_Lamps") == 0, "no lamp yet")
	for i = 1, P.Lamps - 1 do
		beat(0)
		press()
		ok(act.Desk.N == i, "on the beat: lamp %d (%d)", i, act.Desk.N)
	end
	ok(last("Tap")[3] == true and last("Tap")[2] == P.Lamps - 1, "everybody hears it")
	local hurt = 0
	for _, m in ipairs(mobs) do if m.Health < 1e12 then hurt += 1 end end
	ok(hurt == 14, "and all of them get the flash (%d)", hurt)
	beat(0)
	press()
	ok(last("Drop") ~= nil and #last("Drop")[3] > 0 and act.Desk.N == 0, "the eighth: the beat drops and they dance")
	local dance = 0
	for _, m in ipairs(mobs) do if m.Model:GetAttribute("HoldKind") == "Dance" and m.Held then dance += 1 end end
	ok(dance > 0 and dance < #mobs, "which their Grit pays for, and never all at once (%d of %d)", dance, #mobs)
	ok(p.Skill > 0.5, "well played (%.2f)", p.Skill)
	-- a bar when every tap is right
	table.clear(got)
	beat(0.22)
	press()
	ok(last("Tap") ~= nil and last("Tap")[3] == true, "after the drop every tap is right")
	steps(W, P.Party / BPS, function() at(0.5 + 0.3 * math.random(), -24) end)
	for i = 1, 4 do beat(0) press() end
	ok(act.Desk.N == 4, "four again (%d)", act.Desk.N)
	-- beside it
	local skill = p.Skill
	beat(0.24)
	press()
	ok(last("Tap")[3] == false and act.Desk.N == 4 - P.Scratch, "beside the beat it screeches (%d)", act.Desk.N)
	ok(p.Skill < skill, "which isn't good")
	beat(0)
	press()
	press()
	ok(last("Tap")[3] == false and act.Desk.N == 5 - 2 * P.Scratch, "twice on one beat neither (%d)", act.Desk.N)
	-- a beat nobody taps
	beat(0)
	press()
	local lit = act.Desk.N
	table.clear(got)
	steps(W, 1 / BPS + P.Late + 0.1, function() at(0.5 + 0.3 * math.random(), -24) end)
	ok(act.Desk.N == math.max(lit - P.Miss, 0) and last("Beat") ~= nil, "a beat without a tap: a lamp goes out (%d to %d)", lit, act.Desk.N)
	-- far away: a late line learns
	act.Desk.Lag = 0.06
	for i = 1, 10 do
		repeat
			at(0.5 + 0.3 * math.random(), -24)
			W.Step(DT)
		until math.abs((M.OffBeat(W.Clock() + 1e6 + DT - 0.17, BPS))) <= DT * 0.51
		press()
	end
	ok(act.Desk.Lag > 0.13 and act.Desk.Lag <= P.Lag[2], "it learns how late your taps come (%.2f)", act.Desk.Lag)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.3)
	ok(act.Desk == nil and t.Model:GetAttribute("Act_Lamps") == nil, "got off: the lamps go out")
	clean(W, "on the beat")
end

if table.find(WAYS, "GardenGnomes") then
	print("statues")
	local W = world("GardenGnomes")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local P = t.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	mount(W, t)
	steps(W, 3)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	local function press(x, z)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		W.Step(DT)
	end
	local function look(held, x, z)
		n += 1
		send(W, "ManButton", W.Player, false, n, x or 0, z or -24, held)
		W.Step(DT)
	end
	at(0, -24)
	W.Step(DT)
	local mobs = crowd(W, 14, 1e12, V3(0, 0, -24))
	for _, m in ipairs(crowd(W, 3, 1e12, V3(34, 0, -24))) do table.insert(mobs, m) end
	local function hurt(from, to) local k = 0 for i = from, to do if mobs[i].Health < 1e12 then k += 1 end end return k end
	steps(W, 0.4, function() at(math.random(), -24) end)
	ok(hurt(1, 17) == 0, "while you look they do nothing")
	-- eyes shut
	press(0, -24)
	local L = act.Den
	ok(L.At ~= nil and last("Sneak") ~= nil and last("Sneak")[4] == L.Turn, "eyes shut: off they go, and everybody hears when somebody turns round (%.2f s)", L.Turn)
	ok(L.Turn >= P.Turn[1] and L.Turn <= P.Turn[2], "which is anybody's guess")
	steps(W, L.Come + 0.1)
	ok(hurt(1, 14) >= 12 and hurt(15, 17) == 0, "they whack everybody there (%d), and nobody else (%d)", hurt(1, 14), hurt(15, 17))
	steps(W, math.max(L.Turn + 0.2 - (W.Clock() - L.From), 0))
	ok(L.At ~= nil, "they go on until you look")
	look(L.Turn + 0.2)
	local f = last("Freeze")
	ok(f ~= nil and f[3] == 1 and #f[4] > 0 and #f[4] <= P.Pots, "just after somebody turned round: nobody has done anything (%d wear a pot)", f and #f[4] or -1)
	ok(p.Skill > 0.3 and L.Row == 1, "well played (%.2f)", p.Skill)
	local x, z = M.Scatter(2, #act.Gnomes, P.Stand)
	ok((act.Gnomes[2].At - V3(x, act.Gnomes[2].At.Y, -24 + z)).Magnitude < 0.6, "they stand where every client puts them")
	-- too early
	local turn, skill
	press(0, -24)
	steps(W, 0.6)
	look(0.6)
	ok(last("Freeze")[3] == 0 and L.Row == 1, "too early: nothing lost")
	-- somewhere else, and their hands come down by themselves when the word never comes
	press(34, -24)
	turn, skill = L.Turn, p.Skill
	steps(W, turn + P.Grace + 0.35, function() at(34 + math.random(), -24) end) -- (a hand is never quite still: 3 s of nothing and it rests, with a new Den)
	ok(last("Freeze")[3] == 2 and L.At == nil, "nobody looks for too long: they are caught")
	ok(hurt(15, 17) == 3, "but the others had their share all the same (%d)", hurt(15, 17))
	ok(p.Skill < skill and L.Row == 0, "which isn't good (%.2f to %.2f)", skill, p.Skill)
	look(9, 34, -24)
	ok(#got > 0 and last("Freeze")[3] == 2 and L.At == nil, "letting go after that is nothing")
	-- nobody there
	press(-46, 6)
	turn = L.Turn
	steps(W, turn + 0.2)
	look(turn + 0.2, -46, 6)
	ok(last("Freeze")[3] == 1 and #last("Freeze")[4] == 0 and L.Row == 0, "nobody there: nothing to be proud of")
	-- looking for long: flowerpots
	table.clear(got)
	steps(W, P.Peek + 1, function() at(math.random(), -24) end)
	ok(last("Gnomes") ~= nil and #last("Gnomes")[3] == #act.Gnomes, "eyes open for long: flowerpots")
	-- off in the middle of it
	press(0, -24)
	steps(W, 0.5)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.2)
	ok(act.Den == nil and act.Gnomes[1].At ~= nil, "got off: they stand there and go on by themselves")
	clean(W, "statues")
end

if table.find(WAYS, "PaintPopper") then
	print("match three")
	local W = world("PaintPopper")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local A = t.Item.Act
	local P = A.Pilot
	mount(W, t)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local function count(name) local k = 0 for _, g in ipairs(got) do if g[1] == name then k += 1 end end return k end
	local n = 0
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local p = W.Pilots:Of(W.Player)
	local function spit(x, z, held)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		steps(W, held or 0.05)
		n += 1
		send(W, "ManButton", W.Player, false, n, x, z, held or 0.05)
		W.Step(DT)
	end
	at(0, -24)
	W.Step(DT)
	local far = crowd(W, 1, 1e12, V3(40, 0, 0))[1]
	local mobs = crowd(W, 14, 1e12, V3(0, 0, -24))
	steps(W, 2.5, function() at(math.random(), -24) end)
	ok(last("Dab") ~= nil and count("Pop") == 0 and count("Spit") == 0, "they come with paint on, and nothing pops by itself")
	local painted = 0
	for _, q in pairs(act.Paint) do if q.C >= 1 and q.C <= A.Colours then painted += 1 end end
	ok(painted >= 6 and painted <= P.Dabs, "%d of them have some", painted)
	-- the button turns the colour
	local c = act.Colour
	spit(40, 0, 0.05)
	ok(act.Colour == c and last("Spit")[2] == c, "a tap: the colour it has")
	spit(40, 0, P.Turn * 1.5)
	ok(act.Colour == c % 3 + 1 and last("Spit")[2] == act.Colour, "held a little: the next one")
	spit(40, 0, P.Turn * 2.5)
	ok(act.Colour == (c + 2) % 3 + 1, "held longer: the one after that (%d to %d)", c % 3 + 1, act.Colour)
	steps(W, 1.2)
	ok(act.Paint[far] ~= nil and far.Health < 1e12, "it is painted and hit")
	-- three of a kind
	table.clear(act.Paint)
	table.clear(got)
	local spot = mobs[1]
	act.Game.Next = W.Clock() + 99
	local near = {}
	for i = 2, #mobs do
		local d = (mobs[i].Position - spot.Position).Magnitude
		if d <= A.Near - 0.5 then table.insert(near, mobs[i]) end
	end
	ok(#near >= 2, "(enough of them beside each other)")
	act.Paint[near[1]] = { C = 2, N = 1, Ends = W.Clock() + 9 }
	act.Colour = 2
	local skill = p.Skill
	act.Saved = 0
	spit(spot.Position.X, spot.Position.Z)
	steps(W, 0.8)
	ok(last("Splat") ~= nil and count("Pop") == 0, "two of a colour: not yet")
	ok(act.Saved > 0, "but some of it waits for the pop")
	local wet = {}
	for m, q in pairs(act.Paint) do if q.C == 2 then wet[m] = true end end
	local third
	for _, m in ipairs(near) do if not wet[m] and (m.Position - spot.Position).Magnitude <= A.Near - 0.5 then third = m break end end
	spit(third.Position.X, third.Position.Z)
	steps(W, 0.5)
	local pop = nil
	for _, g in ipairs(got) do if g[1] == "Pop" then pop = g break end end
	ok(pop ~= nil and pop[2] == 2 and #pop[3] >= 3 and pop[5] == 1, "three: they pop")
	ok(p.Skill > skill, "well played (%.2f to %.2f)", skill, p.Skill)
	-- what flies about can make the next three
	table.clear(got)
	table.clear(act.Paint)
	local sorted = table.clone(mobs)
	table.sort(sorted, function(a, b) return (a.Position - spot.Position).Magnitude < (b.Position - spot.Position).Magnitude end)
	for i, m in ipairs(sorted) do act.Paint[m] = { C = i <= 3 and 1 or i % 2 == 0 and 3 or 2, N = 1, Ends = W.Clock() + 9 } end
	act.Colour = 1
	spit(spot.Position.X, spot.Position.Z)
	steps(W, 0.5 + P.Chain * (P.Chains + 1))
	local row = 0
	for _, g in ipairs(got) do if g[1] == "Pop" then row = math.max(row, g[5]) end end
	ok(row >= 2 and row <= P.Chains, "the paint that flies about pops the next ones (%d in a row)", row)
	-- the wrong colour, nobody there: funny at most
	table.clear(act.Paint)
	table.clear(got)
	spit(-44, 6)
	steps(W, 1)
	ok(count("Spit") == 1 and count("Splat") == 0 and count("Pop") == 0, "nobody there: it flies all the same")
	-- off in the middle of it
	spit(mobs[1].Position.X, mobs[1].Position.Z)
	W.Man:Dismount(W.Player, "asked")
	table.clear(got)
	steps(W, 3)
	ok(act.Game == nil and count("Spit") > 0, "got off: it goes on by itself")
	clean(W, "match three")
end

---------------------------------------------------------------- the Human Cannonball: you are the shot (how the body stays safe: ride_tests.luau)
if table.find(WAYS, "HumanCannonball") then
	print("human cannonball")
	local W = world("HumanCannonball")
	local t = W.T
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local mobs = crowd(W, 14, 1e12, V3(0, 0, -30))
	mount(W, t)
	local act, p = W.Acts:Get(t), W.Pilots:Of(W.Player)
	local P, n, got = act.A.Pilot, 0, {}
	local base = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return base(self, name, ...) end)
	local function count(name) local c = 0 for _, g in ipairs(got) do if g[1] == name then c += 1 end end return c end
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end return nil end
	local function at(x, z) n += 1 send(W, "ManPilot", W.Player, n, x, z) end
	local function tap(x, z)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		steps(W, DT)
		n += 1
		send(W, "ManButton", W.Player, false, n, x, z, DT)
		steps(W, DT)
	end
	-- one flight with so many somersaults, the last one too late when `late`; -> what the landing did to them, its gauge before and after
	local function flight(x, z, flips, late)
		table.clear(got)
		tap(x, z)
		local before, skill = 0, p.Skill
		for _, m in ipairs(mobs) do before += m.Health end
		steps(W, 0.1, function() at(x + math.random() * 0.3, z) end)
		for _ = 1, flips do
			tap(x, z)
			steps(W, P.Flip - DT, function() at(x + math.random() * 0.3, z) end)
		end
		if late then
			steps(W, math.max(act.Air.Trip.Until - W.Clock() - 0.15, 0), function() at(x + math.random() * 0.3, z) end)
			tap(x, z)
		end
		steps(W, 2.2, function() if act.Air.Trip then at(x + math.random() * 0.3, z) end end)
		local after = 0
		for _, m in ipairs(mobs) do after += m.Health end
		return before - after, skill, p.Skill
	end
	steps(W, 1)
	local dealt, was, is = flight(0, -30, 3)
	local slam = last("Slam")
	ok(count("Boom") == 1 and count("Slam") == 1 and slam[4] == 3 and slam[5] == true, "out, three somersaults, down on your feet")
	ok(dealt > 0 and is > was, "a good one hurts them and counts (%.2f to %.2f)", was, is)
	ok(W.Man:IsManning(W.Player) and act.Air.Trip == nil and t.Model:GetAttribute("Act_Out") == nil, "back in it, ready again")
	p.Skill = 0
	local _, a0, a1 = flight(0, -30, 0)
	p.Skill = 0
	local _, _, b1 = flight(0, -30, 3)
	ok(b1 > a1 and a1 > a0, "without a somersault it counts less (%.2f, %.2f)", a1, b1)
	p.Skill = 0
	local flop, _, c1 = flight(0, -30, 1, true)
	ok(last("Slam")[5] == false and flop > 0 and c1 < a1, "one you don't finish: a belly flop, which hurts them too (%.2f)", c1)
	p.Skill = 0
	local miss, _, d1 = flight(-45, 10, 3)
	ok(count("Slam") == 1 and miss == 0 and d1 <= 0.01, "nobody there: a fine jump, and nothing for it (%.2f)", d1)
	-- as quick as a hand can: not one trip on top of another
	table.clear(got)
	local from = W.Clock()
	while W.Clock() < from + 6 do tap(math.random(), -30) end
	ok(count("Boom") <= 6 / (P.Air[1] + P.Stay + P.Back) + 1 and count("Boom") >= 2, "hammered: one trip after the other (%d in 6 s)", count("Boom"))
	ok(count("Cough") == 0, "and it never coughs without a reason")
	-- one click just before they are back in it: kept, and off they go; one long before: not
	for _, early in ipairs({ 0.1, 0.5 }) do
		steps(W, 3, function() at(math.random(), -30) end)
		tap(0, -30)
		local trip = act.Air.Trip
		while act.Air.Trip and not (trip.Phase == "Back" and trip.At + trip.S - (W.Clock() + 1e6) < early) do
			at(math.random(), -30)
			steps(W, DT)
		end
		table.clear(got)
		tap(0.2, -30)
		steps(W, 1, function() at(math.random(), -30) end)
		ok(count("Boom") == (early < P.Early and 1 or 0), "a click %.1f s too soon: %d shots", early, count("Boom"))
	end
	-- hands off: the dummy goes, never the pilot
	table.clear(got)
	steps(W, 9)
	ok(count("Fire") >= 2 and count("Boom") == 0 and last("Fire")[6] == false, "hands off: the dummy goes, you stay in it")
	clean(W, "human cannonball")
end

if table.find(WAYS, "RockGoat") then
	print("the run-up")
	local W = world("RockGoat")
	local t = W.T
	crowd(W, 14, 1e12, V3(0, 0, -30))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local P, n = t.Item.Act.Pilot, 0
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	local function butt(seconds)
		table.clear(got)
		n += 1
		send(W, "ManButton", W.Player, true, n, 0.001 * n, 0)
		steps(W, seconds)
		n += 1
		send(W, "ManButton", W.Player, false, n, 0.001 * n, 0, seconds)
		steps(W, 0.1)
		local e = last("Run")
		if not e then return nil end
		local at = e[6][1]
		return e[2], math.sqrt((at.X - t.CFrame.X) ^ 2 + (at.Z - t.CFrame.Z) ^ 2), e[8]
	end
	local u1, d1, r1 = butt(0.3)
	steps(W, 1)
	local u2, d2, r2 = butt(1.0)
	ok(u1 and u2 and u1 < u2 and d1 < d2 and r1 < r2, "the longer the run-up, the further (%.0f, %.0f studs) and bigger (%.1f, %.1f)", d1 or 0, d2 or 0, r1 or 0, r2 or 0)
	steps(W, 2.5)
	ok(last("Rolled") and last("Rolled")[2] >= 4 and W.Pilots:Of(W.Player).Skill > 0.15, "into the crowd: %d hit, and that counts (%.2f)", last("Rolled") and last("Rolled")[2] or -1, W.Pilots:Of(W.Player).Skill)
	-- held too long he goes by himself, as far as he can
	table.clear(got)
	n += 1
	send(W, "ManButton", W.Player, true, n, 0.5, 0)
	steps(W, P.RunUp + P.Wait + 0.2)
	ok(last("Run") and last("Run")[2] == 1, "held too long he goes by himself")
	n += 1
	send(W, "ManButton", W.Player, false, n, 0.5, 0, 3)
	table.clear(got)
	steps(W, 0.2)
	ok(last("Run") == nil, "and letting go then does nothing more")
	steps(W, 1)
	-- hammering the button doesn't make him quicker
	table.clear(got)
	for _ = 1, 60 do
		n += 1
		send(W, "ManButton", W.Player, n % 2 == 0, n, 0.1, 0)
		W.Step(DT)
	end
	local runs = 0
	for _, e in ipairs(got) do if e[1] == "Run" then runs += 1 end end
	ok(runs <= 2 / P.Next + 1, "hammered he butts %d times in 2 s", runs)
	-- nobody there: dizzy
	steps(W, 3)
	table.clear(got)
	n = 2000
	send(W, "ManPilot", W.Player, n, math.pi * 0.9, 0)
	steps(W, 0.1)
	n += 1
	send(W, "ManButton", W.Player, true, n, math.pi * 0.9, 0)
	steps(W, 0.8)
	n += 1
	send(W, "ManButton", W.Player, false, n, math.pi * 0.9, 0, 0.8)
	steps(W, 3)
	ok(last("Rolled") and last("Rolled")[2] == 0, "into the grass: nobody, and he sees stars")
	clean(W, "goat")
end

if table.find(WAYS, "RewindClock") then
	print("time is a slider")
	local W = world("RewindClock")
	local t = W.T
	local P = t.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local s = { A = 0, V = 0, To = 0, Zero = 0 }
	M.Clock(s, 170, 1 / 60, P.Hand)
	ok(math.abs(s.To - P.Hand.Ahead) < 1e-6, "your hand is never farther ahead than %d degrees (%.0f)", P.Hand.Ahead, s.To)
	local fast = 0
	for _ = 1, 600 do
		M.Clock(s, s.A + 100, 1 / 60, P.Hand)
		fast = math.max(fast, s.V)
	end
	ok(fast <= P.Hand.Speed + 1e-6 and math.abs(s.A - s.Zero - 360) < 1, "however quick you are: %.0f degrees a second, and one round saved at most (%.0f)", fast, s.A - s.Zero)
	local low = 1
	for _ = 1, 600 do
		M.Clock(s, s.A - 100, 1 / 60, P.Hand)
		low = math.min(low, s.A - s.Zero)
	end
	ok(low >= 0 and low < 0.01 and s.To >= s.Zero - P.Hand.Strain - 1e-6, "back to where that time began, and no farther (%.3f)", low)
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	mount(W, t)
	steps(W, 0.2)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local move, moved = W.Enemy.Move, {}
	function W.Enemy:Move(m, ...)
		local studs, secs = move(self, m, ...)
		if studs > 0 then moved[m] = (moved[m] or 0) + studs end
		return studs, secs
	end
	local n, p = 0, W.Pilots:Of(W.Player)
	local function hand(seconds, by, each) -- (slides on, or back)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			n += 1
			send(W, "ManPilot", W.Player, n, -math.rad(act.Desk and act.Desk.A + by or by) % (2 * math.pi), 0)
			W.Step(DT)
			if each then each() end
		end
	end
	-- a crowd that walks in, a boss among them
	local mobs = {}
	for i = 1, 20 do mobs[i] = W.Spawn({ Health = 1e15, Speed = 6, At = V3(i % 5 * 3 - 6, 0, -62 - i // 5 * 3) }) end
	local boss = W.Spawn({ Health = 1e18, Speed = 4, Size = 4, Boss = true, At = V3(10, 0, -60) })
	hand(1.2, 20)
	ok(act.Desk ~= nil and act.Dial ~= nil and act.Desk.Zero <= act.Desk.A, "the dial lies there and the hand is yours")
	local d = act.Desk
	local hit = 0
	for _ = 1, 200 do
		if d.A - d.Zero > 356 then break end
		hand(0.1, 70)
	end
	for _, m in ipairs(mobs) do if m.Health < 1e15 then hit += 1 end end
	ok(hit >= 18 and next(moved) == nil and d.Saved > 0, "on: it mows through them (%d of 20), nobody is moved, and it saves something (%.1f s)", hit, d.Saved)
	local was = {}
	for _, m in ipairs(mobs) do was[m] = m.Position.Z end
	local at = boss.Position.Z
	table.clear(got)
	hand(0.9, -75)
	local back, left, out = 0, d.A - d.Zero, {}
	for _, m in ipairs(mobs) do if moved[m] then back += 1 end end
	ok(back >= 15 and not moved[boss] and left > 60 and left < 320, "back: those it struck walk back (%d of 20), the boss doesn't, and it is as far back as your hand (%.0f left)", back, left)
	hand(2, -75, function() for m in pairs(moved) do out[m] = math.max(out[m] or 0, (was[m] or 0) - m.Position.Z) end end)
	local most, walked = 0, 0
	for m, studs in pairs(moved) do
		most = math.max(most, studs)
		if out[m] > 6 then walked += 1 end
	end
	ok(most <= P.Studs + 1 and walked >= 12, "never farther than %d studs a round (%.1f), the way they came (%d are farther out than before)", P.Studs, most, walked)
	ok(d.A == d.Zero and d.Saved < 0.05 and d.Turn == nil and p.Skill > 0.1, "all of it is used up, and that was a good one (%.2f)", p.Skill)
	local names = {}
	for _, e in ipairs(got) do names[e[1]] = (names[e[1]] or 0) + 1 end
	ok((names.Walk or 0) >= 3 and (names.Wind or 0) >= 10, "everybody sees it (%d steps back, %d times where the hand is)", names.Walk or 0, names.Wind or 0)
	-- nothing saved: nobody walks
	table.clear(moved)
	hand(1.5, -75)
	ok(next(moved) == nil, "no time saved: nobody walks back")
	-- nobody it never touched walks back
	local fresh = W.Spawn({ Health = 1e15, Speed = 0.001, At = act.Dial.At + V3(-20, 0, -2) })
	hand(0.3, 40)
	hand(1, -75)
	ok(not moved[fresh], "nor does somebody it never struck")
	-- a hand gone wild: never more than its DPS is worth, and nobody is held or moved more than the clock does by itself
	local function lost() local sum = 0 for _, m in ipairs(mobs) do sum += 1e15 - m.Health end return sum + 1e18 - boss.Health + 1e15 - fresh.Health end
	local before, from = lost(), W.Clock()
	table.clear(moved)
	for _ = 1, 400 do
		n += 1
		send(W, "ManPilot", W.Player, n, math.random() * 2 * math.pi, 0)
		W.Step(DT)
	end
	local dps, sum = act.Dps * (P.Crowd or 1), 0
	for _, studs in pairs(moved) do sum = math.max(sum, studs) end
	ok(lost() - before <= dps * (W.Clock() - from + act.A.Bank + 1), "a hand gone wild gets what its DPS is worth, no more (%.2f)", (lost() - before) / (dps * (W.Clock() - from)))
	ok(sum <= 36 + 2 * (W.Clock() - from) + 1, "and what their grit allows (%.0f studs in %.0f s)", sum, W.Clock() - from)
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Desk == nil, "off it: it goes by itself again")
	W.Enemy.Move = move
	clean(W, "clock")
end

if table.find(WAYS, "PopUpBook") then
	print("a word of dominoes")
	local W = world("PopUpBook")
	local t = W.T
	local P = t.Item.Act.Pilot
	local L = P.Letters
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- where they stand
	local rng = W.rbx.Random.new(4)
	local fine, straight, cut, rows = true, 0, 0, 0
	for i = 1, 300 do
		local n, points = rng:NextInteger(4, 7), {}
		for k = 1, rng:NextInteger(0, 40) do points[k] = { rng:NextNumber(-24, 24), rng:NextNumber(0, 44) } end
		local corner = i % 2 == 0 and rng:NextInteger(2, n - 1) or nil
		local row, list = M.Letters(n, points, L, corner), {}
		for k, w in ipairs(row) do
			list[k] = { X = w[1], Z = -w[2] }
			if w[2] < L.From - 1e-6 or w[2] > L.To + 1e-6 or math.abs(w[1]) > L.Side + 1e-6 or k > 1 and w[2] >= row[k - 1][2] then fine = false end
		end
		local fell = #M.Topple(list, n, list[n - 1].X - list[n].X, list[n - 1].Z - list[n].Z, L)
		if corner then
			rows += 1
			if fell < n then cut += 1 end
		elseif fell == n then straight += 1 end
	end
	ok(fine, "the letters stand on the page, one behind the other, the first one farthest off")
	ok(straight >= 135, "a word without a corner: one push and all of it lies (%d of 150)", straight)
	ok(cut >= rows * 0.8, "a corner stops it: push again (%d of %d)", cut, rows)
	-- what the finger runs into
	local list, s = { { X = 0, Z = -10 }, { X = 1, Z = -18 } }, {}
	M.Poke(list, s, 0, 0, L)
	local i, dx, dz
	for k = 1, 10 do
		i, dx, dz = M.Poke(list, s, 0, -k, L)
		if i then break end
	end
	ok(i == 1 and dz < -0.95, "the finger runs into the first letter and pushes it on, away from you")
	local way = M.Topple(list, i, dx, dz, L)
	ok(#way == 2 and way[2][1] == 2, "and that one knocks over the next")
	s = {}
	local under = { { X = 0, Z = 0 } }
	local poked = M.Poke(under, s, 0, 1, L) or M.Poke(under, s, 1, 1, L) or M.Poke(under, s, 1, 6, L)
	ok(not poked and M.Poke(under, s, 1, 1, L) == 1, "one that stood up under the finger has to be left first")
	-- on the field
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local act, got = W.Acts:Get(t), {}
	act._act.WaveStart(act, 1)
	mount(W, t)
	steps(W, 0.2)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function last(name) for k = #got, 1, -1 do if got[k][1] == name then return got[k] end end end
	local function count(name) local n = 0 for _, e in ipairs(got) do if e[1] == name then n += 1 end end return n end
	local n, x, z = 0, 24, -30
	local function hand(tx, tz, seconds)
		local k = math.max(math.floor(seconds / DT + 0.5), 1)
		local fx, fz = x, z
		for i = 1, k do
			x, z = fx + (tx - fx) * i / k, fz + (tz - fz) * i / k
			n += 1
			send(W, "ManPilot", W.Player, n, x + (i % 2) * 0.3, z)
			W.Step(DT)
		end
	end
	local mobs = {}
	for i = 1, 30 do mobs[i] = W.Spawn({ Health = 1e15, Speed = 0.001, At = V3(i % 5 * 3 - 6, 0, -14 - i // 5 * 5) }) end
	local function lost() local sum = 0 for _, m in ipairs(mobs) do sum += 1e15 - m.Health end return sum end
	hand(25, -30, 1.6)
	local F, word = act.Story, last("Word")
	ok(act.Book and word and #word[2] == #act.Page and F.List and #F.List == 5, "wave 1: the shark's page, and SHARK stands on it")
	hand(25, -31, 0.5)
	ok(lost() == 0 and count("Fall") == 0, "letters that stand there do nothing")
	-- from the near end, away from you, until they all lie
	local function push()
		local a
		for i = #F.List, 1, -1 do if not F.List[i].Down then a = i break end end
		if not a then return false end
		local l, b = F.List[a], F.List[a - 1]
		local dx, dz = 0, -1
		if b and not b.Down then
			local d = math.sqrt((b.X - l.X) ^ 2 + (b.Z - l.Z) ^ 2)
			dx, dz = (b.X - l.X) / d, (b.Z - l.Z) / d
		end
		hand(24, l.Z, 0.2)
		x, z = l.X - dx * 5.5, l.Z - dz * 5.5 -- (a mouse goes there in no time; a cut in this test)
		F.X, F.Z, F.PX, F.PZ = x, z, x, z
		for _, o in ipairs(F.List) do if not o.Down and (o.X - x) ^ 2 + (o.Z - z) ^ 2 < L.Touch ^ 2 then return true end end
		hand(l.X, l.Z, 0.12)
		return true
	end
	local pushes, when = 0, W.Clock()
	while F.List and F.Left > 0 and pushes < 9 do
		push()
		pushes += 1
	end
	ok(F.List and F.Left == 0 and pushes <= 5, "pushed over, all five (%d pushes)", pushes)
	local fell = 0
	for _, e in ipairs(got) do if e[1] == "Fall" then fell += #e[2] end end
	ok(fell == 5 and count("Leap") == 0, "each of them fell once, and the shark waits until they all lie")
	steps(W, 1.7)
	ok(count("Leap") == 1 and F.Saved == 0 and lost() > 0, "then it jumps out, with all that the letters have put by (%d, %.2f s, %.0f)", count("Leap"), F.Saved, lost())
	hand(x + 1, z, 0.4)
	ok(count("Word") == 2 and F.List and F.Left == 5, "and the word stands there again")
	-- the next wave: the next word
	act._act.WaveStart(act, 4)
	hand(25, -30, 1.8)
	ok(last("Word") and #last("Word")[2] == 7 and #F.List == 7, "the next page, the next word: VOLCANO")
	-- a hand gone wild gets what its DPS is worth, no more
	local from, before = W.Clock(), lost()
	for i = 1, 500 do hand((math.random() - 0.5) * 40, -4 - math.random() * 44, DT) end
	local secs, dps = W.Clock() - from, act.Dps * P.Crowd
	ok(lost() - before <= dps * (secs + act.A.Bank + 1), "a hand gone wild gets what its DPS is worth, no more (%.2f)", (lost() - before) / (dps * secs))
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Story == nil and act.At == nil and act.Wish == nil and count("Hush") == 1, "off it: the letters lie down, and it reads by itself again")
	before = lost()
	steps(W, 4)
	ok(lost() > before, "...as before")
	-- over its own roof
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	act.Book, act.Laid = nil, -99
	local up = {}
	for i = 1, 9 do up[i] = W.Spawn({ Health = 1e15, Speed = 0.001, Flying = true, Size = 3, At = V3((i % 3 - 1) * 4, 0, (i // 3 - 1) * 2) }) end
	mount(W, t)
	hand(25, 1, 1.8)
	F = act.Story
	ok(act.Book and act.Book.Up and F.List and math.abs(F.List[1].P.Y - act.Foot.Y) < 0.1, "with flyers over its own roof the word stands up there")
	while F.List and F.Left > 0 do push() end
	steps(W, 1.7)
	local hit = 0
	for _, m in ipairs(up) do if m.Health < 1e15 then hit += 1 end end
	ok(hit >= 3, "and falls on those up there (%d of 9)", hit) -- (how many is chance: the volcano throws its rocks where it likes)
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	clean(W, "book")
end

if table.find(WAYS, "WeatherJar") then
	print("three weathers, one button")
	local W = world("WeatherJar")
	local t = W.T
	local P = t.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- a swipe is quick and goes far
	local function swipe(studs, seconds)
		local s, x, dx, dz = {}, nil, nil, nil
		for i = 0, 30 do
			local u = math.min(i / 30 / seconds, 1) * studs
			x, _, dx, dz = M.Swipe(s, u * 0.6, u * -0.8, i / 30, P.Swipe)
			if x then return true, dx, dz end
		end
		return false
	end
	local yes, dx, dz = swipe(P.Swipe.Far + 3, 0.15)
	ok(yes and math.abs(dx - 0.6) < 1e-6 and math.abs(dz + 0.8) < 1e-6, "a swipe, and which way")
	ok(not swipe(P.Swipe.Far - 3, 0.15) and not swipe(P.Swipe.Far * 2, 0.8), "a small one or a slow one isn't")
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	mount(W, t)
	steps(W, 0.2)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function count(name) local n = 0 for _, e in ipairs(got) do if e[1] == name then n += 1 end end return n end
	local move, moved = W.Enemy.Move, {}
	function W.Enemy:Move(m, to, ...)
		local from = m.Ground or m.Position
		local studs, secs = move(self, m, to, ...)
		if studs > 0 then moved[m] = (moved[m] or 0) + studs moved.Worst = math.min(moved.Worst or 0, math.sqrt(to.X ^ 2 + to.Z ^ 2) - math.sqrt(from.X ^ 2 + from.Z ^ 2)) end -- (the castle is at 0, 0)
		return studs, secs
	end
	local n, p, x, z = 0, W.Pilots:Of(W.Player), 0, -40
	local function hand(tx, tz, seconds)
		local k = math.max(math.floor(seconds / DT + 0.5), 1)
		local fx, fz = x, z
		for i = 1, k do
			x, z = fx + (tx - fx) * i / k, fz + (tz - fz) * i / k
			n += 1
			send(W, "ManPilot", W.Player, n, x, z)
			W.Step(DT)
		end
	end
	local function button(down, held)
		n += 1
		send(W, "ManButton", W.Player, down, n, x, z, held)
	end
	local mobs = {}
	for i = 1, 20 do mobs[i] = W.Spawn({ Health = 1e15, Speed = 0.001, At = V3(i % 5 * 3 - 6, 0, -36 - i // 5 * 3) }) end
	local boss = W.Spawn({ Health = 1e18, Speed = 0.001, Size = 4, Boss = true, At = V3(8, 0, -42) })
	local function lost() local sum = 0 for _, m in ipairs(mobs) do sum += 1e15 - m.Health end return sum + 1e18 - boss.Health end
	hand(1, -40, 0.3)
	hand(0, -42, 1)
	local F = act.Sky
	ok(F ~= nil and lost() > 0 and #F.Wet == 0 and F.Water == 1, "it hangs over them and drizzles, and nothing is missing from it")
	button(true)
	hand(1, -41, 1.2)
	ok(F.Pours, "held: hail")
	ok(#F.Wet >= 1 and F.Water < 0.65 and F.Water > 0.4 and F.Saved > 0, "a puddle under it, the cloud is thinner (%.2f), and something is put by (%.1f s)", F.Water, F.Saved)
	hand(0, -42, 2)
	ok(F.Water == 0 and not F.Pours, "and then it has rained out")
	button(false, 3.2)
	ok(count("Zap") == 0, "letting go of that is no tap")
	local soaked = 0
	for _, m in ipairs(mobs) do if (m.SoakUntil or 0) > W.Clock() then soaked += 1 end end
	ok(soaked == 0, "its own puddles don't count as wet: the lightning isn't paid twice")
	-- a tap beside the crowd, in reach of the puddle: everybody in it
	hand(0, -42, 0.2)
	local before, skill = lost(), p.Skill
	button(true)
	hand(0, -42, 0.08)
	button(false, 0.08)
	steps(W, DT * 2)
	local zapped
	for _, e in ipairs(got) do if e[1] == "Zap" then zapped = e end end
	ok(zapped and #zapped[3] >= 1 and zapped[5] >= 12 and lost() > before and F.Saved < 0.5 and p.Skill > skill, "a tap: lightning through the puddle (%d hit), with all that was put by", zapped and zapped[5] or 0)
	ok(#F.Wet == 0, "and the puddle has gone up in steam")
	-- wind: away from the castle
	hand(0, -28, 0.5)
	table.clear(moved)
	hand(3, -60, 0.15)
	hand(3, -60, 0.1)
	local pushed = 0
	for _, m in ipairs(mobs) do if moved[m] then pushed += 1 end end
	ok(count("Gust") == 1 and pushed >= 12 and not moved[boss] and F.Water > 0.95, "a swipe: it blows them away (%d of 20, never the boss), and the cloud is full again", pushed)
	local far = 0
	for m, studs in pairs(moved) do if m ~= "Worst" then far = math.max(far, studs) end end
	ok(far <= P.Gust.Push + 0.5, "%.1f studs, and it has to go by their grit", far)
	hand(0, -28, 0.15)
	hand(0, -28, 0.1)
	ok(count("Gust") == 1, "no wind out of a full cloud: move as quickly as you like")
	-- towards the castle: nobody comes any closer
	steps(W, 2)
	button(true)
	hand(0, -50, 1.4)
	button(false, 1.4)
	hand(0, -66, 0.6)
	table.clear(moved)
	hand(4, -30, 0.15)
	hand(4, -30, 0.1)
	ok(count("Gust") == 2 and (moved.Worst or 0) >= -0.3, "a swipe home: wind, but nobody is blown towards the castle (%.1f)", moved.Worst or 0)
	-- a lightning strike at nothing: no harm done
	hand(50, -30, 1.2)
	local saved = F.Saved
	button(true)
	hand(50, -30, 0.06)
	button(false, 0.06)
	steps(W, DT * 2)
	ok(count("Zap") == 2 and F.Saved >= saved, "lightning at nobody: what was put by stays")
	-- a hand gone wild: what its DPS is worth, and no more pushing than their grit allows
	local from = W.Clock()
	before = lost()
	table.clear(moved)
	for i = 1, 500 do
		if i % 3 == 0 then button(i % 6 == 0, math.random() * 0.3) end
		hand((math.random() - 0.5) * 30, -20 - math.random() * 50, DT)
	end
	local most, secs = 0, W.Clock() - from
	for m, studs in pairs(moved) do if m ~= "Worst" then most = math.max(most, studs) end end
	local dps = act.Dps * (P.Crowd or 1)
	ok(lost() - before <= dps * (secs + act.A.Bank + 1), "a hand gone wild gets what its DPS is worth, no more (%.2f)", (lost() - before) / (dps * secs))
	ok(most <= 36 + 2 * secs + 1, "and what their grit allows (%.0f studs in %.0f s)", most, secs)
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Sky == nil and count("Dry") == 1, "off it: the puddles dry up, and it goes by itself again")
	W.Enemy.Move = move
	clean(W, "weather")
end

if table.find(WAYS, "HauntedOrgan") then
	print("the lane is a keyboard")
	local W = world("HauntedOrgan")
	local t = W.T
	local P = t.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	ok(M.Key(P.Edges, 0) == 1 and M.Key(P.Edges, 25) == 3 and M.Key(P.Edges, 500) == 7, "which key lies there")
	local list = { { Position = V3(0, 0, -25), R = 2 }, { Position = V3(12, 0, -25), R = 2 }, { Position = V3(0, 0, -40), R = 2 } }
	ok(#M.OnSlab(list, 0, 0, 0, 21, 30, 11) == 2 and #M.OnSlab(list, 0, 0, 0, 21, 30, 6) == 1 and #M.OnSlab(list, 0, 0, math.pi, 21, 30, 11) == 0, "and who stands on it")
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	mount(W, t)
	steps(W, 0.2)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function played()
		local out = {}
		for _, e in ipairs(got) do if e[1] == "Strike" then for _, i in ipairs(e[3]) do table.insert(out, i) end end end
		return out
	end
	local span = act.Range / act.A.Range
	local n, p = 0, W.Pilots:Of(W.Player)
	local function hand(i, side) -- (over key i)
		n += 1
		send(W, "ManPilot", W.Player, n, side or 0.4, -(P.Edges[i] + P.Edges[i + 1]) / 2 * span)
		W.Step(DT)
	end
	-- nobody there: sour, and no pipe
	hand(3)
	steps(W, 0.3)
	ok(played()[1] == -5 and act.Desk.Air == 0, "nobody on it: a sour note (%s)", tostring(played()[1]))
	-- a crowd down the whole lane
	local mobs = {}
	for i = 1, 7 do for k = 1, 5 do
		mobs[#mobs + 1] = W.Spawn({ Health = 1e15, Speed = 0.001, At = V3(k * 2 - 6, 0, -(P.Edges[i] + P.Edges[i + 1]) / 2 * span) })
	end end
	steps(W, 1.3)
	table.clear(got)
	hand(1)
	steps(W, 0.5)
	local d = act.Desk
	ok(d.Air >= 1 and mobs[1].Health < 1e15 and mobs[35].Health == 1e15, "a good one lights a pipe and hurts whoever stands on that key, nobody else")
	-- one jump from the first to the seventh plays all on the way
	table.clear(got)
	hand(7)
	steps(W, 0.4)
	local row = played()
	local all = {}
	for _, i in ipairs(row) do all[math.abs(i)] = true end
	local many = 0
	for i = 1, 6 do if all[i] then many += 1 end end
	ok(many == 6 and row[1] == 6, "from the first to the seventh: every key on the way (%s)", table.concat(row, " "))
	local before = 0
	for _, m in ipairs(mobs) do if m.Health < 1e15 then before += 1 end end
	ok(before == #mobs, "and all of them get it (%d of %d)", before, #mobs)
	for i = 1, 200 do
		if d.Air >= P.Pipes then break end
		steps(W, P.Fresh + 0.1)
		hand(i % 2 == 0 and 7 or 6)
		steps(W, 0.3)
	end
	ok(d.Air == P.Pipes and act.Chorus == nil and t.Model:GetAttribute("Act_Air") == P.Pipes, "all pipes lit, and it waits for the sweep (%d lit, %s)", d.Air, tostring(t.Model:GetAttribute("Act_Air")))
	local saved = d.Saved
	ok(saved > 0 and saved <= act.A.Bank * 0.8, "with what it saved for it (%.1f s)", saved)
	-- too slowly: no chorus
	for i = 6, 1, -1 do hand(i) steps(W, 0.45) end
	ok(act.Chorus == nil, "key by key is no sweep")
	table.clear(got)
	hand(7)
	ok(act.Chorus ~= nil and d.Air == 0, "all in one go: the chorus (%d lit)", d.Air)
	local best = 0 -- (it fades while nobody plays on)
	steps(W, 4, function() best = math.max(best, p.Skill) end)
	local rode = false
	for _, e in ipairs(got) do if e[1] == "Hit" then rode = true end end
	ok(act.Chorus == nil and rode and best > 0.3, "it rides through them, and that is well played (%.2f)", best)
	-- hammering about: never more than its DPS is worth
	local lost = 0
	for _, m in ipairs(mobs) do lost += 1e15 - m.Health end
	local from = W.Clock()
	for i = 1, 300 do hand(i % 7 + 1, math.random() * 6 - 3) end
	steps(W, 0.5)
	local after = 0
	for _, m in ipairs(mobs) do after += 1e15 - m.Health end
	local dps = act.Dps * (P.Crowd or 1)
	ok((after - lost) <= dps * (W.Clock() - from + act.A.Bank + 1), "a hand gone wild gets what its DPS is worth, no more (%.2f)", (after - lost) / (dps * (W.Clock() - from)))
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Desk == nil and t.Model:GetAttribute("Act_Air") == nil, "off it: the keyboard is gone")
	clean(W, "organ")
end

if table.find(WAYS, "TornadoJar") then
	print("swing the storm about")
	local W = world("TornadoJar")
	local t = W.T
	local A = t.Item.Act
	local P = A.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local s, most, past = { X = 0, Z = 0, Vx = 0, Vz = 0 }, 0, 0
	for _ = 1, 120 do
		local x = s.X
		M.Drift(s, 40, 0, DT, P.Speed, P.Gain, P.Soft)
		most, past = math.max(most, math.abs(s.X - x) / DT), math.max(past, s.X)
	end
	ok(most <= P.Speed + 1e-6 and past > 40.5 and math.abs(s.X - 40) < 1.5, "it is heavy: past your hand and back (%.1f studs a second, up to %.1f, then %.1f)", most, past, s.X)
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local mobs = {}
	for i = 1, 24 do mobs[i] = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3((i * 7 % 13) - 6, 0, -38 + (i * 5 % 11) - 5) }) end
	mount(W, t)
	steps(W, 0.2)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, W.Clock(), ... }) return show(self, name, ...) end)
	local n, p = 0, W.Pilots:Of(W.Player)
	local function hand(x, z)
		n += 1
		send(W, "ManPilot", W.Player, n, x + 0.4 * (n % 2), z)
		W.Step(DT)
	end
	local gusts, slowed, burning, leapt = {}, false, false, 0
	local took = act.Take
	rawset(act, "Take", function(self, ...)
		if #gusts == 0 or W.Clock() - gusts[#gusts] > 0.01 then table.insert(gusts, W.Clock()) end
		return took(self, ...)
	end)
	rawset(act, "Slow", function() slowed = true end)
	rawset(act, "Burn", function() burning = true end)
	-- to every thing that lies about, past it a little
	hand(0, -20)
	local sides, fulls, last = {}, 0, nil
	local before = act.At
	for _ = 1, 30 / DT do
		local F = act.Storm
		local thing = F.Thing
		if thing and thing ~= last then
			last = thing
			local c = F.Thick
			table.insert(sides, (thing.X - c.X) * (c.X - F.X) + (thing.Z - c.Z) * (c.Z - F.Z))
		end
		fulls = math.max(fulls, #F.Load)
		if thing then hand(thing.X, thing.Z) else hand(F.Thick and F.Thick.X or 0, F.Thick and F.Thick.Z or -38) end
		leapt = math.max(leapt, (act.At - before).Magnitude)
		before = act.At
	end
	local count, kinds, load, fine = {}, {}, "", true
	for _, e in ipairs(got) do
		count[e[1]] = (count[e[1]] or 0) + 1
		if e[1] == "Pick" then
			fine = fine and not load:find(e[3])
			load ..= e[3]
			kinds[e[3]] = true
		elseif e[1] == "Burst" then
			fine = fine and #load == P.Holds
			load = ""
		end
	end
	ok(leapt <= P.Speed * DT + 0.5, "the storm goes, it doesn't jump (%.2f studs a step)", leapt)
	ok((count.Pick or 0) >= 6 and (count.Burst or 0) >= 2 and fulls == P.Holds and fine, "three different ones, then out with everything (%d things, %d times)", count.Pick or 0, count.Burst or 0)
	local through = 0
	for _, d in ipairs(sides) do if d > 0 then through += 1 end end
	ok(through >= #sides * 0.6, "the next one lies on the other side of them (%d of %d)", through, #sides)
	local soonest = 1e9
	for i = 2, #gusts do soonest = math.min(soonest, gusts[i] - gusts[i - 1]) end
	ok(#gusts >= 2 and soonest >= A.GustEvery - DT, "it lifts them no oftener than by itself (%d times, at least %.1f s apart)", #gusts, soonest)
	ok(not slowed and not burning, "what you put into it is for show and for the great hit: nobody walks slower or burns for it")
	ok(p.Skill > 0.5, "and that is well played (%.2f)", p.Skill)
	-- wherever a cheating hand is: it stays in reach and off the turret
	for i = 1, 60 do hand(i % 2 == 0 and 9000 or 0, i % 2 == 0 and -9000 or 0) end
	local far = (V3(act.At.X, 0, act.At.Z) - V3(act.Foot.X, 0, act.Foot.Z)).Magnitude
	ok(far <= act.Range + 1 and far > 3, "a hand in the clouds: it stays in reach (%.0f studs)", far)
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 1.5)
	local legs = 0
	for _ = 1, 30 do
		W.Step(DT)
		if act.Leg then legs += 1 end
	end
	ok(act.Storm == nil and t.Model:GetAttribute("Act_Load") == nil and legs > 15, "hands in the lap: it wanders by itself, with nothing in it")
	W.Man:Dismount(W.Player)
	steps(W, 1.5)
	ok(act.Storm == nil and act.At ~= nil, "off it: the storm goes on by itself")
	clean(W, "tornado")
end

if table.find(WAYS, "DragonEgg") then
	print("sit on it, ride it")
	local W = world("DragonEgg")
	local t = W.T
	local A = t.Item.Act
	local E, R = A.Pilot.Egg, A.Pilot.Ride
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local s, fell = { A = 0.02, V = 0 }, 0
	while math.abs(s.A) < E.Over and fell < 20 do
		M.Balance(s, 0, DT, E)
		fell += DT
	end
	ok(fell > 1 and fell < 6, "nobody leans against it: it tips over after %.1f s", fell)
	s = { A = 0.12, V = 0 }
	local off = 0
	for _ = 1, 6 / DT do
		M.Balance(s, -(s.A * 0.16 + s.V * 0.05), DT, E)
		off = math.max(off, math.abs(s.A))
	end
	ok(off < 0.3 and math.abs(s.A) < 0.1, "a hand against it: it stays up (%.2f at most, then %.2f)", off, s.A)
	local f, quick, out = { X = 0, Z = 0, Yaw = 0, Turn = 0 }, 0, 0
	for i = 1, 40 / DT do
		local x, z = f.X, f.Z
		M.Fly(f, i * DT < 20 and 0 or 2, DT, R.Speed, R, 78)
		quick, out = math.max(quick, math.sqrt((f.X - x) ^ 2 + (f.Z - z) ^ 2) / DT), math.max(out, math.sqrt(f.X * f.X + f.Z * f.Z))
	end
	ok(quick <= R.Speed + 1e-3 and out <= 78 + 1e-6 and out > 50, "straight on it comes round at the end of its reach by itself (%.0f studs a second, %.0f studs out)", quick, out)

	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	local mobs = {}
	for i = 1, 30 do mobs[i] = W.Spawn({ Health = 1e30, Speed = 0.001, At = V3((i * 7 % 13) - 6, 0, -38 + (i * 5 % 11) - 5) }) end
	mount(W, t)
	steps(W, 0.2)
	local act, got = W.Acts:Get(t), {}
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local list = {} for _, e in ipairs(got) do if e[1] == name then table.insert(list, e) end end return list end
	local n, b = 0, 0
	local function hand(x, z)
		n += 1
		send(W, "ManPilot", W.Player, n, x + 0.6 * (n % 2), z)
	end
	local function button(down)
		b += 1
		send(W, "ManButton", W.Player, down, b, 0, 0, 0.02)
	end
	local function sit(seconds, lean, press)
		steps(W, seconds, function()
			hand(lean * E.Studs, 0)
			if press then button(b % 2 == 0) end
		end)
	end
	-- the egg
	sit(E.Late * 2 + 0.6, 0)
	ok(#all("Sparks") == 2, "sat on nicely it spits by itself, every %.1f s (%d)", E.Late, #all("Sparks"))
	ok(#all("Sparks")[1][3] == E.Sparks[2], "with all it has (%d sparks)", #all("Sparks")[1][3])
	table.clear(got)
	sit(6, 0, true)
	ok(#all("Sparks") <= math.ceil(6 / E.Least) and #all("Sparks") >= 5, "clicking like mad: no oftener than every %.1f s (%d in 6 s)", E.Least, #all("Sparks"))
	ok(#all("Sparks")[2][3] < E.Sparks[2], "and only a few sparks at a time (%d)", #all("Sparks")[2][3])
	local p = W.Pilots:Of(W.Player)
	table.clear(got)
	sit(0.2, E.Over + 0.05)
	ok(#all("Fell") == 1 and all("Fell")[1][3] == 1, "too far to the right: it tips over, to the right")
	table.clear(got)
	sit(E.Up * 0.5, 0, true)
	ok(#all("Sparks") == 0, "lying there it spits nothing")
	sit(1.1, 0)
	button(false) -- (of so many clicks a second some are dropped: the last one let go of may be one of them)
	sit(E.Up, 0)
	local before = p.Skill
	table.clear(got)
	sit(E.Late * 3, 0)
	ok(#all("Fell") == 0 and #all("Sparks") >= 2 and p.Skill > before, "up again, and on it goes (%.2f to %.2f)", before, p.Skill)
	sit(E.Warm, 0)
	ok(act.Toasty and t.Model:GetAttribute("Act_Toasty") == true, "kept warm for %d s: toasty", E.Warm)
	local waves = act.Waves
	W.RunState:SetAttribute("WaveLive", false)
	steps(W, 0.1)
	local one = act.Waves - waves
	W.RunState:SetAttribute("Wave", 26)
	W.RunState:SetAttribute("WaveLive", true)
	steps(W, 0.1)
	local two = act.Waves - waves - one
	W.RunState:SetAttribute("WaveLive", false)
	steps(W, 0.1)
	ok(one + two == 2 and one == 1 and act.Waves == waves + 2 and not act.Toasty, "that wave counts twice, the next one once (+%d, +%d)", one, two)
	W.RunState:SetAttribute("WaveLive", true)
	-- it hatches under them, and grows
	local at0 = act.Form
	W.Acts:Age(W.Player, 16)
	W.RunState:SetAttribute("WaveLive", false)
	steps(W, 0.1)
	W.RunState:SetAttribute("WaveLive", true)
	steps(W, 0.1)
	ok(at0 == 0 and act.Form >= 2 and act.K and not act.K.Egg and W.Pilots:Of(W.Player) ~= nil, "it hatched under them: they ride it (form %d)", act.Form)
	-- the dragon
	table.clear(got)
	local jump, last = 0, act.K.At
	steps(W, 3, function()
		hand(n % 2 == 0 and 9000 or -9000, 0)
		jump = math.max(jump, (V3(act.K.At.X, 0, act.K.At.Z) - V3(last.X, 0, last.Z)).Magnitude)
		last = act.K.At
	end)
	ok(jump <= math.max(R.Speed, R.Swoop) * 1.2 * DT * 2 + 0.05, "a hand that jumps about: it flies, it doesn't jump (%.2f studs a step)", jump)
	local breath = A.Forms[act.Form].Long / R.Air
	local z, blown, blowing, longest = 0, 0, 0, 0
	button(true)
	steps(W, 8, function()
		z -= R.Swoop * DT
		if z < -60 then z = 0 end
		hand(0, z)
		blowing = act.K.Blow and blowing + DT or 0
		if act.K.Blow then blown += DT end
		longest = math.max(longest, blowing)
	end)
	ok(blown > 0.3 and longest <= breath + 0.1 and blown <= breath + 0.2, "held for ever: one breath, %.1f s of it (%.1f s in 8 s)", breath, blown)
	button(false)
	-- well flown: over them, again and again, with fire
	table.clear(got)
	local hurt = act.Dealt or 0
	local dir, on = -1, false
	z = -20
	steps(W, 14, function()
		z += dir * R.Swoop * DT
		if z < -76 then dir = 1 elseif z > 6 then dir = -1 end
		hand(0, z)
		local reach = R.Near[1] + R.Near[2] * A.Forms[act.Form].Size
		local over = math.abs(z + dir * reach + 38) < 12
		if over ~= on then
			on = over
			button(on)
		end
	end)
	local good, many = 0, 0
	for _, e in ipairs(all("Swoop")) do good, many = math.max(good, e[4]), math.max(many, e[3]) end
	ok(#all("Swoop") >= 3 and good > 0.6 and many >= 8, "over them with fire: %d swoops, the best over %d of them (%.2f)", #all("Swoop"), many, good)
	ok(p.Skill > 0.35, "and that is well played (%.2f)", p.Skill)
	-- left alone, it fights by itself from its nest
	table.clear(got)
	if on then button(false) end
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 5)
	ok(#all("Breath") >= 1 and act.K == nil, "hands in the lap: it breathes by itself (%d)", #all("Breath"))
	ok(t.Model:GetAttribute("Act_Ride") == nil and t.Model:GetAttribute("Act_Blow") == nil and t.Model:GetAttribute("Act_Lean") == nil, "and is no longer where they flew it")
	hand(0, -20)
	steps(W, 0.3, function() hand(0, -20) end)
	ok(act.K ~= nil, "a hand on it: it flies again")
	W.Man:Dismount(W.Player, "asked")
	table.clear(got)
	steps(W, 4)
	ok(act.K == nil and #all("Breath") >= 1 and t.Model:GetAttribute("Act_Ride") == nil, "off it: it goes on by itself")
	clean(W, "dragon")
end

if table.find(WAYS, "SpringGlove") then
	print("pool")
	local W = world("SpringGlove")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local dir = V3(0, 0, -1)
	local function ball(x, z) return { Position = V3(x, 0, z), R = 2 } end
	local one, two = ball(0.5, -10), ball(-0.5, -16)
	local m, side, far = M.First({ two, one }, 0, 0, dir, 40, 0.5)
	ok(m == one and far == 10 and side > 0, "the first on the line gets it, a bit to its left (%.2f)", side)
	ok(M.Carom(dir, side, P.Side).X > 0.1 and M.Carom(dir, -side, P.Side).X < -0.1 and M.Carom(dir, 0, P.Side).Z == -1, "and flies off to the other side; hit in the middle, straight on")
	ok(M.First({ one }, 0, 0, dir, 8, 0.5) == nil and M.First({ ball(4, -10) }, 0, 0, dir, 40, 0.5) == nil and M.First({ ball(0, 6) }, 0, 0, dir, 40, 0.5) == nil, "too far, beside it, behind it: nobody")
	-- (at set places, like the balls in a rack: three on the line, the rest behind them, no two of them as near as each other, so that every punch finds the same ones)
	for _, at in ipairs({ { 0, -12 }, { 0, -15.5 }, { 0, -19 }, { -3.6, -22.1 }, { 3.6, -22.3 }, { -7.4, -23.2 }, { 7.4, -23.4 }, { 0.1, -24.5 }, { -3.7, -26.2 }, { 3.7, -26.5 }, { 0, -28.4 } }) do
		W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(at[1], 0, at[2]) })
	end
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function count(name) local c = 0 for _, e in ipairs(got) do if e[1] == name then c += 1 end end return c end
	for i = 1, 40 do
		send(W, "ManButton", W.Player, i % 2 == 1, i, 0, 0, 0.02)
		W.Step(DT)
	end
	local most = 40 * DT / P.Next + 1
	ok(count("Punch") >= 1 and count("Punch") <= most, "hammered it punches %d times in %.1f s", count("Punch"), 40 * DT)
	local best = 0 -- (it runs out again after a while: the most there was)
	steps(W, 1, function() best = math.max(best, W.Pilots:Of(W.Player).Skill) end)
	local fewest = math.huge
	for _, e in ipairs(got) do if e[1] == "Crash" then fewest = math.min(fewest, e[3]) end end
	-- (this rack gives four punches into 6, 7, 4 or 5, and 5 of them: Skill 0.47 to 0.50)
	ok(count("Pow") == 4 and count("Crash") == 4 and fewest >= 4 and best > 0.4, "into the crowd: %d punches, %d crash into %d or more, and that counts (%.2f)",
		count("Pow"), count("Crash"), fewest, best)
	table.clear(got)
	local empty = math.pi
	while M.First(act:Seen(), t.CFrame.X, t.CFrame.Z, M.Dir(empty), 60, 3) do empty += 0.3 end
	send(W, "ManPilot", W.Player, 2000, empty, 0)
	steps(W, 0.1)
	send(W, "ManButton", W.Player, true, 2001, empty, 0)
	steps(W, 0.5)
	local said = nil
	for _, e in ipairs(got) do if e[1] == "Pow" then said = e[2] end end
	ok(count("Pow") == 1 and said == false, "nobody there: it says so (%d)", count("Pow"))
	clean(W, "glove")
end

if table.find(WAYS, "WantedPoster") then
	print("find the bandit")
	local W = world("WantedPoster")
	local t, P = W.T, W.T.Item.Act.Pilot
	local mobs = crowd(W, 16, 1e12, V3(0, 0, -30))
	local boss = W.Spawn({ Boss = true, Health = 1e12, Speed = 0.001, At = V3(0, 0, -30) })
	steps(W, 0.5)
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function count(name) local c = 0 for _, e in ipairs(got) do if e[1] == name then c += 1 end end return c end
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	local n = 0
	local function look(x, z) n += 1 send(W, "ManPilot", W.Player, n, x - act.Foot.X + n % 2, z - act.Foot.Z) end
	local function shoot(x, z)
		look(x, z)
		n += 1 send(W, "ManButton", W.Player, true, n, x - act.Foot.X, z - act.Foot.Z)
		n += 1 send(W, "ManButton", W.Player, false, n, x - act.Foot.X, z - act.Foot.Z, 0.02)
	end
	look(0, -30)
	steps(W, 1.2, function() look(0, -30) end)
	ok(act.Mask ~= nil and count("Mask") == 1 and last("Mask")[2] == act.Mask.M.Model, "somebody has put a mask on, and everybody sees who")
	ok(act.Mask and act.Mask.M ~= boss, "not the boss")
	-- too slow: it shoots his hat off; that costs you nothing but what you had won
	steps(W, P.Draws + 0.1, function() look(0, -30) end)
	ok(count("Drew") == 1, "after %.1f s it shoots first", P.Draws)
	ok(buff(W, t) >= 1.5 - 1e-3, "and you do no less than before (%.2f)", buff(W, t))
	-- the next one, shot at once
	steps(W, P.Again + 0.4, function() look(0, -30) end)
	local bandit = act.Mask and act.Mask.M
	ok(bandit ~= nil and last("Mask")[2] == bandit.Model, "then somebody else has")
	if bandit then
		table.clear(got)
		shoot(bandit.Position.X + 1, bandit.Position.Z)
		steps(W, 0.1)
		local g = last("Gotcha")
		ok(g and #g[2] == P.Bullets and g[2][1] == bandit.Model and g[2][2] == bandit.Model, "shot: %d bullets, the first two for the bandit", g and #g[2] or 0)
		ok(g and g[3] < 2, "it knows how quick you were (%.2f s)", g and g[3] or -1)
		steps(W, 1)
		ok(W.Pilots:Of(W.Player).Skill > 0.4, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
		ok(bandit.Health < 1e12, "both bullets hit")
	end
	-- a finger that never stops
	table.clear(got)
	local from = W.Clock()
	for i = 1, 60 do if i % 2 == 0 then shoot(0, 40) end W.Step(DT) end -- (behind him: nobody there)
	local most = (W.Clock() - from) / (P.Every * 0.8) + 1
	ok(count("Shot") <= most and count("Shot") >= 5, "hammered it shoots %d times in 2 s", count("Shot"))
	ok(last("Shot") and #last("Shot")[3] == 1 and math.abs(last("Shot")[3][1].Z - 40) < 1.5, "at nobody: into the ground")
	ok(act.Saved <= P.Most + 1e-6, "and puts no more than %g seconds aside (%.1f)", P.Most, act.Saved)
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Mask == nil, "nobody on it: no mask")
	clean(W, "wanted")
end

if table.find(WAYS, "GenieLamp") then
	print("three wishes")
	local W = world("GenieLamp")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- the sums: a hand that trembles is no stroke, one that goes to and fro is
	local hand, n = {}, 0
	for i = 0, 50 do if M.Stroke(hand, 0.1 * (i % 2), 0.45) then n += 1 end end
	ok(n == 0, "a tremble isn't rubbing (%d)", n)
	hand, n = {}, 0
	for i = 0, 60 do if M.Stroke(hand, math.sin(i * math.pi / 6) * 0.6, 0.45) then n += 1 end end
	ok(n >= 9 and n <= 11, "five times to and fro is ten strokes (%d)", n)
	local function at(x, z) return { X = x, Z = z } end
	local list, sum = M.Spots({ at(0, 0), at(1, 0), at(0, 1), at(20, 0), at(21, 0), at(50, 0) }, 3, 2)
	ok(#list == 2 and list[1].N == 3 and list[2].N == 2 and sum == 5, "two rounds: the thickest spot, then the next (%d)", sum)
	ok(#M.Spots({}, 3, 2) == 0 and #M.Spots({ at(0, 0) }, 3, 5) == 1, "nobody, one")
	local mobs = crowd(W, 14, 1e12, V3(0, 0, -30))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function count(name) local c = 0 for _, e in ipairs(got) do if e[1] == name then c += 1 end end return c end
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	local no = 0
	local function lever(x) no += 1 send(W, "ManPilot", W.Player, no, x, 0) end
	local function wish(x)
		no += 1 send(W, "ManButton", W.Player, true, no, x, 0)
		no += 1 send(W, "ManButton", W.Player, false, no, x, 0, 0.02)
		steps(W, DT)
	end
	local function rub(strokes)
		for i = 1, strokes do
			lever(i % 2 == 0 and 0.7 or -0.7)
			steps(W, 0.13)
		end
	end
	lever(0)
	steps(W, 0.1)
	wish(0)
	ok(count("Granted") == 0 and act.Obj.Model:GetAttribute("Act_Rub") == 0, "not rubbed: no wish")
	rub(P.Rubs + 1)
	ok(act.OutAt ~= nil and act.Obj.Model:GetAttribute("Act_Rub") == 1, "rubbed: he is out")
	wish(-0.8)
	ok(count("Granted") == 1 and last("Granted")[2] == 1 and count("Fist") == 1, "left: the fist")
	ok(act.OutAt == nil and last("Offer")[2] == 1, "he is back in his lamp, the fist sleeps")
	steps(W, 1)
	ok(last("Hit") and last("Hit")[4] >= 5, "it hits the thick of them (%d)", last("Hit") and last("Hit")[4] or -1)
	rub(P.Rubs + 2)
	wish(-0.8)
	ok(count("Granted") == 1, "the one you had last sleeps")
	wish(0)
	ok(count("Granted") == 2 and last("Granted")[2] == 2, "the middle one: anvils")
	steps(W, 1.2)
	ok(count("Anvil") >= 2 and count("Anvil") == count("Clang"), "every anvil lands (%d, %d)", count("Anvil"), count("Clang"))
	rub(P.Rubs + 2)
	wish(0.8)
	ok(last("Granted")[2] == 3 and last("Trio") and #last("Trio")[2] >= 1, "right: golden ones, %d", last("Trio") and #last("Trio")[2] or 0)
	ok(#act:Helpers() == 0, "nobody of the act's own runs about meanwhile")
	local skill = W.Pilots:Of(W.Player).Skill
	ok(skill > 0.2, "good wishes count (%.2f)", skill)
	-- never making up your mind
	rub(P.Rubs + 2)
	local was = count("Granted")
	for i = 1, 40 do lever(0.1 * (i % 2)) steps(W, 0.1) end
	ok(count("Granted") == was + 1 and last("Granted")[4] == true, "after %.1f s he picks one himself", P.WishIn)
	-- a cheat: a press a frame without rubbing
	table.clear(got)
	lever(0)
	steps(W, P.Least + 0.1)
	for i = 1, 60 do if i % 3 == 0 then wish(i % 2 == 0 and 0.1 or 0) else steps(W, DT) end end
	ok(count("Granted") == 0, "no rubbing, no wishes (%d)", count("Granted"))
	-- and one who rubs 30 times a second (the lever thrown from end to end with every press) gets one every P.Least seconds at most
	table.clear(got)
	for i = 1, 60 do if i % 2 == 0 then wish(i % 4 == 0 and 1 or -1) else steps(W, DT) end end
	ok(count("Granted") <= 1 + math.ceil(2 / P.Least), "no more than one in %.2f s (%d in 2 s)", P.Least, count("Granted"))
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Obj.Model:GetAttribute("Act_Rub") == nil, "nobody on it: he is as he was")
	steps(W, 3)
	clean(W, "genie")
end

if table.find(WAYS, "GiantBathtub") then
	print("riding the wave")
	local W = world("GiantBathtub")
	local t, P, A = W.T, W.T.Item.Act.Pilot, W.T.Item.Act
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- the sums
	local s1, w1 = M.Wave(A, A.Long, 1)
	local s0, w0 = M.Wave(A, A.Long, 0)
	ok(near(s0, 0, 1e-6) and near(s1, A.Long, 1e-6) and near(w0, A.Wide[1], 1e-6) and near(w1, A.Wide[2], 1e-6), "the wave starts at the tub and ends where it should (%.1f to %.1f)", s0, s1)
	local x, frames = 0, 0
	while x < 0.999 and frames < 200 do x, frames = M.Slide(x, V3(1, 0, 0), V3(0, 0, -1), P, DT), frames + 1 end
	ok(near(frames * DT, 1 / P.Slide, 0.05), "from the middle to the right end it slides %.2f s", frames * DT)
	ok(M.Slide(0, V3(0, 0, -1), V3(0, 0, -1), P, DT) == 0, "straight ahead is the middle")

	crowd(W, 26, 1e12, V3(0, 0, -30))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function count(name) local c = 0 for _, e in ipairs(got) do if e[1] == name then c += 1 end end return c end
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	local no, wag = 0, 0
	local function look(yaw) no += 1 wag = 0.02 - wag send(W, "ManPilot", W.Player, no, yaw + wag, 0) end
	local function press()
		no += 1 send(W, "ManButton", W.Player, true, no, wag, 0)
		no += 1 send(W, "ManButton", W.Player, false, no, wag, 0, 0.02)
		steps(W, DT)
	end
	local function till(s, fn) -- (the hand is never quite still)
		for i = 1, math.ceil(s / 0.2) do look(0) steps(W, 0.2) if fn and fn() then return end end
	end
	look(0)
	steps(W, 0.1)
	if act.Flood then till(6, function() return act.Flood == nil end) end -- (it had tipped over by itself)
	till(1.5)
	table.clear(got)
	press()
	ok(count("Tip") == 1 and last("Tip")[5] == true and act.Flood and act.Flood.Pilot ~= nil, "a press tips it over, and they ride it")
	press()
	ok(count("Hop") == 0, "no hopping before the water is down")
	steps(W, act.Flood.From - W.Clock() + 0.3)
	press()
	ok(count("Hop") == 1, "on the wave a press is a hop")
	press()
	ok(count("Hop") == 1, "not in the air")
	steps(W, P.Air + 0.1)
	ok(count("Stomp") == 1, "and it comes down")
	local keep = act.Flood.Keep
	ok(last("Stomp")[3] == 0 and act.Flood.Dry ~= nil or last("Stomp")[3] > 0 and keep < act.Flood.Shot.Total * P.HopShare, "on nobody it lies there a moment and keeps its money, on somebody it is spent (%d hit)", last("Stomp")[3])
	till(4, function() return act.Flood == nil end)
	steps(W, P.Dive.Seconds + 0.2)
	ok(count("Quack") == 1 and count("Squash") == 1 and last("Squash")[3] > 0, "at the end a dive into the thick of them (%d hit)", last("Squash") and last("Squash")[3] or -1)
	ok(W.Pilots:Of(W.Player).Skill > 0, "that counts")
	-- a press while the duck is still coming home isn't lost
	table.clear(got)
	press()
	till(1)
	ok(count("Tip") == 1, "a moment too early: it tips as soon as the duck is back")
	-- getting off in the middle: the wave rolls on
	steps(W, act.Flood.From - W.Clock() + 0.4)
	W.Man:Dismount(W.Player)
	steps(W, 0.1)
	ok(act.Flood and act.Flood.Pilot == nil and act.Obj.Model:GetAttribute("Act_Slide") == nil, "off: it rolls on without them")
	steps(W, 4)
	ok(count("Squash") == 1 and (act.Obj.Model:GetAttribute("PilotSkill") or 0) == 0, "to the end, and nobody's score")
	-- getting on while one is rolling: straight onto it
	crowd(W, 14, 1e12, V3(0, 0, -30))
	for i = 1, 240 do if act.Flood and W.Clock() > act.Flood.From then break end steps(W, DT) end
	ok(act.Flood ~= nil and not act.Flood.Ride, "its own wave")
	mount(W, t)
	no = 0
	till(0.4) -- (the turret looks now and then who is on it)
	ok(count("Board") == 1 and act.Flood and act.Flood.Pilot ~= nil, "getting on puts you on the duck")
	steps(W, 4)
	W.Man:Dismount(W.Player)
	steps(W, 2)
	clean(W, "bathtub")
end

if table.find(WAYS, "ShrinkLamp") then
	print("a ring round them")
	local W = world("ShrinkLamp")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- the sums: a tidy crowd of 13 within 6 studs, one far off
	local points = { { X = 0, Z = 0 }, { X = 40, Z = 0 } }
	for i = 1, 6 do
		local a = i * math.pi / 3
		table.insert(points, { X = 3 * math.cos(a), Z = 3 * math.sin(a) })
		table.insert(points, { X = 6 * math.cos(a), Z = 6 * math.sin(a) })
	end
	local best, bx, bz, br = M.BestHoop(points, P)
	local n, f = M.Hoop(points, 0, 0, 6.2, P)
	local _, tight = M.Hoop(points, 0, 0, 3.1, P)
	local _, loose = M.Hoop(points, 0, 0, 13, P)
	ok(n == 13 and f > tight and f > loose, "the ring that fits is worth the most (%.2f; too small %.2f, too wide %.2f)", f, tight, loose)
	ok(math.abs(bx) + math.abs(bz) < 0.1 and br >= 6 and br < 7.5 and f / best > 0.93, "and the best is found (%.1f studs)", br)
	ok(M.BestHoop({}, P) == 0 and select(2, M.Hoop({}, 0, 0, 5, P)) == 0, "nobody there")

	crowd(W, 26, 1e12, V3(0, 0, -30))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, ... }) return show(self, name, ...) end)
	local function all(name) local list = {} for _, e in ipairs(got) do if e[1] == name then table.insert(list, e) end end return list end
	local no, wag = 0, 0
	local function at(x, z) no += 1 wag = 0.05 - wag send(W, "ManPilot", W.Player, no, x + wag - t.CFrame.X, z - t.CFrame.Z) end
	local function button(down, x, z) no += 1 send(W, "ManButton", W.Player, down, no, x - t.CFrame.X, z - t.CFrame.Z, not down and 0.2 or nil) end
	local function ring(x, z, r)
		at(x, z)
		button(true, x, z)
		steps(W, 0.15)
		at(x + r / 2, z)
		steps(W, 0.1)
		button(false, x + r, z)
		steps(W, 0.1)
	end
	at(0, -30)
	steps(W, 0.5)
	table.clear(got)
	local before = act.Obj.Model:GetAttribute("Act_Wide")
	at(0, -30)
	button(true, 0, -30)
	steps(W, 0.1)
	at(9, -30)
	steps(W, 0.3)
	ok(math.abs(before - P.Dim) <= 0.25 and act.Obj.Model:GetAttribute("Act_Wide") == 9, "everybody sees the ring open")
	ok(#all("Zap") == 0, "nothing until you let go")
	button(false, 9, -30)
	steps(W, 0.1)
	local z = all("Zap")[1]
	ok(#all("Zap") == 1 and near(z[3], 9, 0.1) and z[4] >= 15 and z[5] > 0.5, "let go: zap, everybody in it (%d, a fit of %.2f)", z and z[4] or -1, z and z[5] or -1)
	ok(#all("Shrink") == 1 and act.Count >= 15, "and they are tiny (%d)", act.Count)
	ok(W.Pilots:Of(W.Player).Skill > 0, "that counts")
	table.clear(got)
	steps(W, 0.5)
	ring(0, -30, 9)
	z = all("Zap")
	ok(#z == 1 and #z[1][7] <= P.Flat and #z[1][7] > 0, "once more: they are flat (%d squeak)", #z[1][7])
	-- a hand that goes too far, and one that doesn't move
	table.clear(got)
	ring(0, -30, 40)
	ring(0, -30, 0)
	z = all("Zap")
	ok(#z == 2 and z[1][3] == P.Wide and z[2][3] == P.Least, "never wider or smaller than it goes")
	-- nobody in it
	table.clear(got)
	local skill = W.Pilots:Of(W.Player).Skill
	ring(30, 20, 4)
	z = all("Zap")[1]
	ok(z and z[4] == 0 and #all("Shrink") == 0 and W.Pilots:Of(W.Player).Skill <= skill, "nobody in it: a flash in the grass")
	-- letting go twice, or without a ring
	table.clear(got)
	button(false, 0, -30)
	button(false, 5, -30)
	steps(W, 0.1)
	ok(#all("Zap") == 0, "no ring, no zap")
	-- getting off in the middle of one
	at(0, -30)
	button(true, 0, -30)
	steps(W, 0.1)
	W.Man:Dismount(W.Player)
	steps(W, 0.5)
	ok(act.Hoop == nil and act.Obj.Model:GetAttribute("Act_Wide") == nil and #all("Zap") == 0, "off in the middle: no ring is left")
	steps(W, 1)
	ok(act.Spot ~= nil, "and it shines by itself again")
	clean(W, "shrink lamp")
end

if table.find(WAYS, "SnowGlobe") then
	print("upside down")
	local W = world("SnowGlobe")
	local t, A = W.T, W.T.Item.Act
	local P = A.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local s, n = {}, 0
	for i = 0, 200 do if M.Shake(s, 5 * math.sin(i * 0.1), 3, 2.6) then n += 1 end end
	ok(n == 7, "to and fro: one a turn (%d)", n)
	s, n = {}, 0
	for i = 0, 200 do if M.Shake(s, i * 0.5, 0, 2.6) then n += 1 end end
	ok(n == 1, "off in one direction isn't shaking (%d)", n)
	s, n = {}, 0
	for i = 0, 200 do if M.Shake(s, math.sin(i), math.cos(i), 2.6) then n += 1 end end
	ok(n == 0, "nor is a hand that trembles (%d)", n)
	s, n = {}, 0
	for i = 0, 126 do if M.Shake(s, 5 * math.sin(i * 0.1), 5 * math.cos(i * 0.1), 2.6) then n += 1 end end
	ok(n >= 3 and n <= 5, "round and round is (%d)", n)

	local list = crowd(W, 24, 1e13, V3(0, 0, -40))
	local boss = W.Spawn({ Health = 1e14, Speed = 0.001, At = V3(2, 0, -44), Boss = true })
	local alone = W.Spawn({ Health = 1e13, Speed = 0.001, At = V3(45, 0, 0) })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function button(down, x, z) no += 1 send(W, "ManButton", W.Player, down, no, x - t.CFrame.X, z - t.CFrame.Z, not down and 0.2 or nil) end
	local function up() local c = 0 for _, m in ipairs(list) do if m.Held and m.Model:GetAttribute("HoldKind") == "Globe" then c += 1 end end return c end
	local function lost() local c = 0 for _, m in ipairs(list) do c += m.MaxHealth - m.Health end return c end
	local function shake(x, z, times)
		for i = 1, times do at(x + (i % 2 == 0 and 4 or -4), z) steps(W, 0.12) end
	end
	local function skill() return W.Pilots:Of(W.Player).Skill end
	at(0, -40)
	steps(W, 0.5)
	table.clear(got)
	button(true, 0, -40)
	steps(W, 0.1)
	ok(#all("Grab") == 1 and up() >= 5 and up() <= 8, "over them: those in the middle fall up, a third at most (%d of 24)", up())
	local mob = 0
	for _, m in ipairs(list) do if m.Held then mob = math.max(mob, m.HoldUntil - W.Clock()) end end
	ok((boss.Held and boss.HoldUntil - W.Clock() or 0) < mob - 0.4, "a boss comes down much sooner (%.2f s, the others %.2f)", boss.Held and boss.HoldUntil - W.Clock() or 0, mob)
	local before = lost()
	shake(0, -40, 7)
	ok(#all("Rattle") >= 5 and lost() > before, "shaken: they bump about in there (%d)", #all("Rattle"))
	ok(#all("Bang") == 0, "and it stays up there while you hold it")
	before = lost()
	button(false, 0, -40)
	steps(W, 0.1)
	local b = all("Bang")[1]
	ok(b and b[3] >= 15 and b[4] >= 5 and b[5] > 0.9, "let go: down it comes, a full storm (%d, %d, %.2f)", b and b[3] or -1, b and b[4] or -1, b and b[5] or -1)
	steps(W, 0.3)
	ok(lost() > before and up() == 0, "they are on their feet, and hurt")
	ok(alone.Health == alone.MaxHealth, "nobody else")
	local good = skill()
	ok(good > 0.2, "that counts (%.2f)", good)
	-- somewhere else than where you put it
	table.clear(got)
	at(0, -40)
	steps(W, 0.5)
	button(true, 0, -40)
	steps(W, 0.1)
	at(30, 10)
	steps(W, 0.4)
	button(false, 30, 10)
	steps(W, 0.5)
	b = all("Bang")[1]
	ok(b and flat3(b[2] - V3(0, 0, -40)) < 0.5 and b[5] < 0.6, "it stays over the place you put it on, and hardly shaken is hardly a storm (%.2f)", b and b[5] or -1)
	-- too long
	table.clear(got)
	steps(W, 0.5)
	at(0, -40)
	button(true, 0, -40)
	shake(0, -40, 20)
	ok(#all("Grab") == 1 and #all("Bang") == 1 and all("Bang")[1].At - all("Grab")[1].At < P.Up + 0.1, "held too long: it slips (%.2f s)", all("Bang")[1] and all("Bang")[1].At - all("Grab")[1].At or -1)
	button(false, 0, -40)
	-- pressed early
	table.clear(got)
	steps(W, 1)
	at(0, -40)
	button(true, 0, -40)
	steps(W, 0.4)
	button(false, 0, -40)
	steps(W, 0.1)
	button(true, 0, -40)
	steps(W, 0.2)
	ok(#all("Grab") == 1, "not again at once")
	steps(W, 0.5)
	ok(#all("Grab") == 2, "but it doesn't forget the press")
	button(false, 0, -40)
	steps(W, 0.6)
	-- where nobody is
	table.clear(got)
	at(-45, 0)
	steps(W, 0.6)
	local was = skill()
	button(true, -45, 0)
	steps(W, 0.5)
	button(false, -45, 0)
	steps(W, 0.6)
	b = all("Bang")[1]
	ok(b and b[3] == 0 and skill() < was, "nobody home")
	-- hands off in the middle of it
	table.clear(got)
	at(0, -40)
	button(true, 0, -40)
	steps(W, 1)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 2)
	ok(act.Hand == nil and up() == 0, "off in the middle of it: nobody stays up there")
	clean(W, "upside down")
end

if table.find(WAYS, "TwoDoors") then
	print("in and out")
	local W = world("TwoDoors")
	local t, A = W.T, W.T.Item.Act
	local P = A.Pilot
	local list = crowd(W, 24, 1e13, V3(0, 0, -45))
	local others = crowd(W, 12, 1e13, V3(24, 0, -37))
	local boss = W.Spawn({ Health = 1e14, Speed = 0.001, At = V3(-50, 0, 0), Boss = true })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function press(x, z)
		no += 1
		send(W, "ManButton", W.Player, true, no, x - t.CFrame.X, z - t.CFrame.Z)
		no += 1
		send(W, "ManButton", W.Player, false, no, x - t.CFrame.X, z - t.CFrame.Z, 0.05)
	end
	local function gone() local c = 0 for _, m in ipairs(list) do if m.Gone then c += 1 end end return c end
	local function lost(l) local c = 0 for _, m in ipairs(l) do c += m.MaxHealth - m.Health end return c end
	local function near2(l, x, z, r) local c = 0 for _, m in ipairs(l) do if flat3(m.Position - V3(x, 0, z)) < r then c += 1 end end return c end
	local function skill() return W.Pilots:Of(W.Player).Skill end
	at(0, -45)
	steps(W, 0.6)
	ok(flat3(t.Model:GetAttribute("Act_Sky") - V3(0, 0, -45)) < 1, "the blue door hangs over your pointer")

	-- round and round, then away with them
	table.clear(got)
	local before = lost(others)
	press(0, -45)
	steps(W, 0.05)
	ok(#all("Hatch") == 1 and flat3(all("Hatch")[1][2] - V3(0, 0, -45)) < 1, "a press opens the trapdoor under it")
	steps(W, P.Drop + 0.1)
	local in1 = gone()
	ok(#all("Fell") == 1 and in1 >= 5 and in1 <= P.Eats, "whoever stands there falls in (%d)", in1)
	steps(W, P.Laps[1] + P.Laps[2])
	ok(#all("Lap") == 3 and gone() == in1 and #all("Out") == 0, "as long as the doors are over each other they fall round and round (%d)", #all("Lap"))
	local bitten = lost(list)
	ok(bitten > 0, "and are bitten each time")
	at(24, -37)
	steps(W, 0.8)
	local o = all("Out")[1]
	ok(o and flat3(o[2] - V3(24, 0, -37)) < 1.5 and o[4] >= 3, "pulled away: they come down over there (%d times round)", o and o[4] or -1)
	ok(gone() == 0 and near2(list, 24, -37, 8) >= in1 - 2, "and that is where they are now (%d of %d)", near2(list, 24, -37, 8), in1)
	ok(lost(others) > before, "on the heads of others")
	local good = skill()
	ok(good > 0.15, "that counts (%.2f)", good)
	for _, m in ipairs(list) do ok(m.Health > 0, "nobody is swallowed for good") break end

	-- nobody pulls it away: by itself it ends on the spot
	table.clear(got)
	crowd(W, 9, 1e13, V3(-32, 0, -42))
	steps(W, 3.5)
	at(-32, -42)
	steps(W, 0.4)
	press(-32, -42)
	steps(W, 2.6)
	ok(#all("Lap") == #P.Laps - 1 and #all("Out") == 1 and gone() == 0, "it doesn't go on forever (%d)", #all("Lap"))
	ok(#all("Out") == 1 and flat3(all("Out")[1][2] - V3(-32, 0, -42)) < 1.5, "then they land beside the trapdoor")

	-- the wrong places
	table.clear(got)
	at(-20, 40)
	steps(W, 0.6)
	press(-20, 40)
	steps(W, 0.5)
	ok(#all("Shut") == 1 and all("Shut")[1][3] == false and #all("Fell") == 0, "nobody there: it shuts again")
	table.clear(got)
	at(-50, 0)
	steps(W, 0.6)
	before = boss.MaxHealth - boss.Health
	press(-50, 0)
	steps(W, 0.5)
	ok(#all("Shut") == 1 and all("Shut")[1][3] == true and not boss.Gone, "a boss doesn't fit through")
	ok(boss.MaxHealth - boss.Health > before, "but it bites")
	table.clear(got)
	press(0, 0)
	steps(W, 1.4)
	ok(#all("Hatch") >= 1 and flat3(all("Hatch")[1][2] - V3(t.CFrame.X, 0, t.CFrame.Z)) >= P.Near - 1, "never in its own castle")

	-- hammering gains nothing: one at a time
	table.clear(got)
	at(0, -45)
	steps(W, 0.6)
	for _ = 1, 60 do press(0, -45) steps(W, 0.05) end
	ok(#all("Hatch") <= 6, "one trapdoor at a time (%d in 3 s)", #all("Hatch"))

	-- off in the middle of it
	steps(W, 3.5)
	at(24, -37)
	steps(W, 0.5)
	press(24, -37)
	steps(W, 0.4)
	ok(act.Trap and #act.Trap.In > 0, "they are falling")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.2)
	ok(gone() == 0 and t.Model:GetAttribute("Act_Sky") == nil, "off in the middle: they are all back, the blue door flies home")
	table.clear(got)
	steps(W, 4)
	ok(#all("Lick") > 0, "and the two go on by themselves")
	clean(W, "in and out")
end

if table.find(WAYS, "CastleGiant") then
	print("two fists")
	local W = world("CastleGiant")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local foot = V3(0, 0, 0)
	ok(near(M.Beside(foot, { X = 0, Z = -20 }, 6).X, 6) and near(M.Beside(foot, { X = 0, Z = -20 }, -6).X, -6), "right is right and left is left")
	ok(near(select(2, M.Clear(foot, 0, -3, 13)), -13) and near(select(2, M.Clear(foot, 0, -30, 13)), -30), "never nearer to its wall than so much")

	local list = crowd(W, 24, 1e13, V3(0, 0, -34))
	local boss = W.Spawn({ Health = 1e14, Speed = 0.001, At = V3(2, 0, -40), Boss = true })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function key(side, down)
		local p = W.Pilots:Of(W.Player)
		no += 1
		send(W, "ManButton", W.Player, down, no, p.X, p.Y, not down and 0.05 or nil, side)
	end
	local function tap(side) key(side, true) steps(W, 0.05) key(side, false) end
	local function both(apart) key(1, true) steps(W, apart or 0) key(2, true) steps(W, 0.05) key(1, false) key(2, false) end
	local function skill() return W.Pilots:Of(W.Player).Skill end
	local function lost(m) return m.MaxHealth - m.Health end
	local function sum() local s = 0 for _, m in ipairs(list) do s += lost(m) end return s end
	steps(W, 0.5)
	ok(#all("Arms") == 0 and act.Arms == nil, "they wait for your hand")
	at(0, -34)
	steps(W, 1)
	ok(#all("Arms") == 1 and act.Arms and flat3(act.Arms.At - V3(0, 0, -34)) < 1.5, "up they come, and go where you point")
	-- one, and the other
	table.clear(got)
	tap(1)
	steps(W, 0.3)
	local l = all("Slam")
	ok(#l == 1 and l[1][2] == 1 and l[1][3].X < -3 and l[1][4] >= 3 and l[1][5] == 1, "left: the left one comes down, on the left (%s hit)", tostring(l[1] and l[1][4]))
	tap(2)
	steps(W, 0.3)
	l = all("Slam")
	ok(#l == 2 and l[2][2] == 2 and l[2][3].X > 3 and l[2][5] == 2, "right: the other, on the right: two in turn")
	-- the same one again is worth less
	at(0.5, -34)
	steps(W, 0.3)
	local before = skill()
	tap(1) steps(W, 0.5)
	local turn = skill() - before
	before = skill()
	tap(1) steps(W, 0.5)
	ok(skill() - before < turn, "the same one twice: worth less (%.3f, %.3f)", skill() - before, turn)
	ok(all("Slam")[4][5] == all("Slam")[3][5], "and they don't charge")
	-- hammering
	table.clear(got)
	local from = W.Clock()
	for i = 1, 30 do
		if i % 4 == 0 then at(i % 8 == 0 and 0 or 0.5, -34) end
		tap(i % 2 + 1)
		steps(W, 0.09)
	end
	local most = 2 * math.ceil((W.Clock() - from) / P.Next) + 2
	ok(#all("Slam") <= most and #all("Slam") >= 8, "hammering: no more than each fist can (%d in %.1f s)", #all("Slam"), W.Clock() - from)
	-- four in turn, then both: the clap
	steps(W, 1.2)
	at(0, -34)
	steps(W, 0.3)
	act.Arms.Row, act.Arms.Last = 0, nil
	table.clear(got)
	for _, m in ipairs(crowd(W, 30, 1e13, V3(0, 0, -34))) do table.insert(list, m) end -- (the first ones have been knocked about)
	for i = 1, P.Charge do
		tap(i % 2 + 1)
		steps(W, 0.3)
	end
	ok(act.Arms.Row >= P.Charge and act.Arms.Save > 0, "in turn: they glow (%d), and have put %.2f s aside", act.Arms.Row, act.Arms.Save)
	table.clear(got)
	steps(W, 0.3)
	at(0.5, -34)
	local save, had = act.Arms.Save, sum()
	both(0.05)
	steps(W, 0.5)
	local c = all("Crush")
	ok(#c == 1 and c[1][4] == true and c[1][3] >= 8 and #all("Slam") == 0, "both at once: a clap and no blow (%s hit)", tostring(c[1] and c[1][3]))
	ok(sum() > had and act.Arms.Save == 0 and save > 0 and act.Arms.Row == 0, "and it pays out what was put aside")
	ok(lost(boss) > 0 and flat3(boss.Ground - V3(2, 0, -40)) < 0.5, "a boss is hit and stands where he stood")
	-- pressed 0.1 s too soon, both
	steps(W, P.ClapNext - 0.7)
	table.clear(got)
	at(0, -34)
	both()
	steps(W, 0.8)
	c = all("Crush")
	ok(#c == 1 and c[1][4] == false and #all("Slam") == 0, "a little too soon: it still claps, but they don't glow")
	-- where nobody is
	for i = 1, 6 do at(-50 + i % 2, -20) steps(W, 0.25) end
	table.clear(got)
	before = skill()
	tap(1)
	steps(W, 0.3)
	ok(all("Slam")[1] and all("Slam")[1][4] == 0 and skill() < before, "nobody there: ow")
	-- far away and too near
	for i = 1, 10 do at(900, -900 + (i % 2) * 90) steps(W, 0.25) end
	ok(flat3(act.Arms.At - t.CFrame.Position) <= act.Range + 0.5, "never further than it reaches (%.0f)", flat3(act.Arms.At - t.CFrame.Position))
	for i = 1, 10 do at(0.3 * (i % 2), -1) steps(W, 0.25) end
	ok(flat3(act.Arms.At - t.CFrame.Position) >= P.Near - 0.5, "nor through its own wall (%.0f)", flat3(act.Arms.At - t.CFrame.Position))
	-- the hand rests
	table.clear(got)
	steps(W, 3.6)
	ok(act.Arms == nil and act.Obj.Model:GetAttribute("Act_Arms") == nil and #all("Arms") == 1 and all("Arms")[1][2] == nil, "a hand that rests: they go")
	steps(W, 6)
	ok(#all("Punch") >= 1, "and it punches by itself again")
	at(3, -30)
	steps(W, 1)
	ok(act.Arms ~= nil, "a hand again: there they are")
	tap(1)
	W.Man:Dismount(W.Player)
	steps(W, 0.5)
	ok(act.Arms == nil and act.Obj.Model:GetAttribute("Act_Arms") == nil, "off in the middle of a blow: gone")
	clean(W, "castle giant")
end

if table.find(WAYS, "GraveDigger") then
	print("on foot, and his graves")
	local W = world("GraveDigger")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- the sums: legs, and walls
	local S, fast = { X = 0, Z = 0, VX = 0, VZ = 0 }, 0
	for _ = 1, 120 do
		local x = S.X
		M.Walk(S, 30, 0, 1 / 60, P)
		fast = math.max(fast, (S.X - x) * 60)
	end
	ok(fast <= P.Speed + 0.01 and fast > P.Speed * 0.9 and near(S.X, 30, 0.6) and math.abs(S.Z) < 1e-6, "he walks there, at %.0f studs a second at most, and stops", fast)
	S = { X = 0, Z = 0, VX = 0, VZ = 0 }
	local through = false
	for _ = 1, 180 do
		M.Walk(S, 20, 20, 1 / 60, P, function(x, _, dx, _, max) -- (a wall across x = 8)
			local d = dx > 0.01 and (8 - x) / dx or nil
			if d and d <= max then return math.max(d, 0), -1, 0 end
			return nil
		end)
		if S.X > 8.01 then through = true end
	end
	ok(not through and S.Z > 18, "a wall: along it, never through (%.1f, %.1f)", S.X, S.Z)
	local a = { X = 0, Z = 0, VX = 0, VZ = 0 }
	for _ = 1, 30 do M.Walk(a, 30, 0, 1 / 30, P) end
	local b = { X = 0, Z = 0, VX = 0, VZ = 0 }
	for _ = 1, 60 do M.Walk(b, 30, 0, 1 / 60, P) end
	ok(math.abs(a.X - b.X) < 1, "the server's 30 steps a second and the client's 60 come out alike (%.1f, %.1f)", a.X, b.X)

	local list = crowd(W, 14, 1e12, V3(0, 0, -30))
	local apart = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(34, 0, -34) })
	local boss = W.Spawn({ Health = 1e13, Speed = 0.001, At = V3(3, 0, -36), Boss = true })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function press()
		local p = W.Pilots:Of(W.Player)
		no += 1
		send(W, "ManButton", W.Player, true, no, p.X, p.Y)
		steps(W, 0.06)
		no += 1
		send(W, "ManButton", W.Player, false, no, p.X, p.Y, 0.06)
	end
	local function lost(m) return m.MaxHealth - m.Health end
	-- he stands at x, z (his hand moves a little, or the turret would fight by itself)
	local function go(x, z, seconds)
		local left = seconds
		while left > 0 do
			at(x + (no % 2) * 0.4, z)
			steps(W, 0.25)
			left -= 0.25
		end
	end
	steps(W, 0.5)
	ok(#all("Leap") == 0 and act.Walk == nil, "he waits for your hand")
	at(0, -30)
	steps(W, 0.1)
	ok(#all("Leap") == 1 and all("Leap")[1][2] ~= nil, "down he jumps")
	press()
	ok(#all("Whirl") == 0, "no blow in the air")
	steps(W, 0.5)
	table.clear(got)
	go(0, -30, 1.5)
	ok((V3(act.Walk.X, 0, act.Walk.Z) - V3(0, 0, -30)).Magnitude < 1.5, "he walks to your point (%.1f, %.1f)", act.Walk.X, act.Walk.Z)
	local says = act.Obj.Model:GetAttribute("Act_Walk")
	ok(typeof(says) == "Vector3" or type(says) == "table" and math.abs(says.X - act.Walk.X) < 1, "and everybody hears where he is")
	table.clear(got)
	for _, m in ipairs(list) do m.Before = lost(m) end
	apart.Before = lost(apart)
	local bossAt = boss.Ground
	press()
	steps(W, 0.1)
	local w, hurt = all("Whirl")[1], 0
	for _, m in ipairs(list) do if lost(m) > m.Before then hurt += 1 end end
	ok(w and w[3] == hurt + 1 and hurt == 14, "one blow, all round him: %d of 14 and the boss", hurt)
	ok(lost(apart) == apart.Before, "who is further off isn't hit")
	ok(W.Pilots:Of(W.Player).Skill > 0.1, "that counts")
	ok(#all("Grave") == 1 and #act.Stones == 1, "so many at once: one goes under")
	steps(W, 0.4)
	ok((boss.Ground - bossAt).Magnitude < 0.5, "a boss isn't thrown")
	-- the grave: not yet, then up
	local stone = act.Stones[1]
	table.clear(got)
	go(stone.At.X, stone.At.Z, 0.4)
	press()
	ok(#all("Rise") == 0 and #all("Whirl") == 1 and all("Whirl")[1][4] == 0, "too fresh to be dug up")
	go(stone.At.X, stone.At.Z, 1.2)
	table.clear(got)
	local up = #act:Helpers()
	press()
	ok(#all("Rise") >= 1 and all("Whirl")[1][4] >= 1 and #act:Helpers() > up, "dug up: somebody climbs out")
	-- somebody who hammers the button
	table.clear(got)
	local from = W.Clock()
	for _ = 1, 24 do
		press()
		steps(W, 0.04)
	end
	local most = math.ceil((W.Clock() - from) / P.Next) + 1
	ok(#all("Whirl") <= most and #all("Whirl") >= most * 0.5, "hammering the button: no more than one every %.2f s (%d)", P.Next, #all("Whirl"))
	ok(#act.Stones <= P.Most and #act:Helpers() <= act.A.Dead.Most, "at most %d graves (%d), %d of his dead (%d)", P.Most, #act.Stones, act.A.Dead.Most, #act:Helpers())
	-- nobody there
	go(-44, -4, 3)
	table.clear(got)
	local skill, sum = W.Pilots:Of(W.Player).Skill, 0
	press()
	ok(all("Whirl")[1] and all("Whirl")[1][3] == 0 and all("Whirl")[1][4] == 0 and W.Pilots:Of(W.Player).Skill < skill, "nobody there: only worms (%s)", tostring(all("Whirl")[1] and all("Whirl")[1][3]))
	-- a point far away, or not a number
	at(4000, -9000)
	at(0 / 0, 5)
	for i = 1, 12 do
		at(300, -300 + (i % 2) * 40)
		steps(W, 0.25)
	end
	ok(V3(act.Walk.X - t.CFrame.X, 0, act.Walk.Z - t.CFrame.Z).Magnitude <= act.Range + 0.5, "never further than he reaches (%.0f)", V3(act.Walk.X - t.CFrame.X, 0, act.Walk.Z - t.CFrame.Z).Magnitude)
	-- every tenth that dies near him: a grave where it fell
	go(0, -30, 3)
	table.clear(got)
	table.clear(act.Stones)
	local E = W.req("ServerScriptService/Services/EnemyService")
	for i = 1, act.A.Every10 * 2 do
		local m = W.Spawn({ Health = 1, Speed = 0.001, At = V3(-20 + (i > 10 and 40 or 0), 0, -14) })
		E:Damage(m, 10, W.Player)
	end
	ok(#all("Grave") == 2 and #all("Rise") == 0, "every tenth that dies near him gets a grave (%d)", #all("Grave"))
	-- the hand rests: home he goes
	table.clear(got)
	steps(W, 3.6)
	ok(act.Walk == nil and act.Obj.Model:GetAttribute("Act_Walk") == nil and #all("Leap") == 1 and all("Leap")[1][2] == nil and #act.Stones == 0,
		"a hand that rests: he jumps home, the graves close")
	table.clear(got)
	steps(W, 5)
	ok(#all("Swing") >= 2 and #all("Whirl") == 0, "and he works by himself again")
	at(3, -20)
	steps(W, 1)
	ok(act.Walk ~= nil, "a hand again: down he comes")
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Walk == nil and act.Obj.Model:GetAttribute("Act_Walk") == nil, "off: he is at home")
	clean(W, "grave digger")
end

if table.find(WAYS, "GhostTrain") then
	print("a train and its loops")
	local W = world("GhostTrain")
	local t, P = W.T, W.T.Item.Act.Pilot
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	-- the sums: once round a circle of 9 studs
	local function round(r, turn)
		local S = M.Rails(V3(r, 0, 0), 0, P)
		local first
		for i = 1, 400 do
			local a = i / 400 * turn
			if M.Lay(S, V3(r * math.cos(a), 0, r * math.sin(a)), P) then first = first or M.Loop(S, P.Close, P) end
			if first then break end
		end
		return S, first
	end
	local S, first = round(9, math.pi * 2)
	ok(first ~= nil, "once round closes a loop")
	local x, z, area, wide = M.Land(S, first)
	ok(math.abs(x) < 1.5 and math.abs(z) < 1.5 and area > 200 and area < 270 and near(wide, 9, 1.5), "the land in it: %.0f square studs", area)
	ok(M.Inside(S, first, 0, 0) and M.Inside(S, first, 5, -4) and not M.Inside(S, first, 12, 0) and not M.Inside(S, first, 8, 8), "who is in it")
	ok(select(2, round(9, math.pi * 1.5)) == nil, "three quarters round: open")
	S = M.Rails(V3(0, 0, 0), 0, P)
	local far, straight = 0, false
	for i = 1, 600 do -- a hand that points off the edge for 10 seconds
		local nx, nz = M.Drive(S, 0, P.Fast, 1 / 60, P, 0, 0, 80)
		if M.Lay(S, V3(nx, 0, nz), P) and M.Loop(S, P.Close, P) then straight = true end
		far = math.max(far, math.sqrt(nx * nx + nz * nz))
	end
	ok(far < 81 and far > 60, "at the end of its reach it comes round by itself (%.1f studs out)", far)
	ok(#S.Trail <= P.Track / P.Lay + 1, "and the old track goes")

	local list = crowd(W, 14, 1e12, V3(0, 0, -30))
	local apart = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(30, 0, -60) })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	-- round and round x, z for so many seconds, as its pilot's client does
	local function loops(x, z, r, seconds, speed)
		local a, last = math.pi / 2, 0
		steps(W, seconds, function(dt)
			a += speed / r * dt
			last += dt
			if last >= 0.05 then last = 0 at(x + r * math.cos(a), z + r * math.sin(a)) end
		end)
	end
	steps(W, 0.5)
	ok(#all("Depart") == 0 and act.Snake == nil, "it waits for your hand")
	at(1, 1)
	steps(W, 0.3)
	ok(#all("Depart") == 1 and act.Snake ~= nil and act.Obj.Model:GetAttribute("Act_Cars") == P.Wagons[1], "off it goes, with %d wagons", P.Wagons[1])
	-- a client that says it is far away
	local from = act.Snake.At
	at(60, -30)
	steps(W, 0.5)
	local went = (act.Snake.At - from).Magnitude
	ok(went <= P.Fast * 1.15 * 0.6 + 0.5 and went > 5, "never faster than it can go (%.0f studs in half a second)", went)
	steps(W, 1.5)
	local function lost(m) return m.MaxHealth - m.Health end
	table.clear(got)
	local skill, before = W.Pilots:Of(W.Player).Skill, lost(apart)
	loops(0, -30, 10, 4.6, 30)
	local l = all("Loop")
	ok(#l >= 1 and #l <= 2, "round them once: a loop (%d)", #l)
	ok(l[1] and l[1][4] >= 10 and l[1][5] > 0.6, "with %d in it, a good one (%.2f)", l[1] and l[1][4] or 0, l[1] and l[1][5] or 0)
	ok(W.Pilots:Of(W.Player).Skill > skill, "that counts")
	local hurt, runs = 0, 0
	for _, m in ipairs(list) do if lost(m) > 0 then hurt += 1 end end
	ok(hurt >= 10 and lost(apart) == before, "who is in it is haunted (%d), who isn't isn't", hurt)
	for _, e in ipairs(all("Hit")) do runs += #e[2] end
	-- the same ones over and over are worth less
	loops(0, -30, 10, 5, 30)
	l = all("Loop")
	local again, less = 0, 0
	for i = 2, #l do
		if l[i - 1][5] > 0.6 and l[i].At - l[i - 1].At < P.Dizzy - 0.1 then
			again += 1
			if l[i][5] <= 0.35 then less += 1 end
		end
	end
	ok(again >= 1 and less == again, "the same ones again at once: less (%d of %d)", less, again)
	-- through the middle of them: run over
	table.clear(got)
	for i = 0, 40 do
		at(0, -48 + i * 1.5)
		steps(W, 0.05)
	end
	for _, e in ipairs(all("Hit")) do runs += #e[2] end
	ok(runs >= 5, "it runs over who is in its way (%d)", runs)
	loops(0, -30, 7, 6, 30)
	ok((act.Obj.Model:GetAttribute("Act_Cars") or 0) > P.Wagons[1] and act.Obj.Model:GetAttribute("Act_Cars") <= P.Wagons[2], "more wagons (%s)",
		tostring(act.Obj.Model:GetAttribute("Act_Cars")))
	-- round nobody
	table.clear(got)
	loops(-40, -20, 9, 4, 30)
	l = all("Loop")
	ok(#l >= 1 and l[#l][4] == 0 and l[#l][5] == 0, "round nobody: nobody got on")
	-- the hand rests: it ends, the turret goes on by itself
	steps(W, 3.6)
	ok(act.Snake == nil and act.Obj.Model:GetAttribute("Act_Nose") == nil and act.Obj.Model:GetAttribute("Act_Cars") == nil, "a hand that rests: it is gone")
	table.clear(got)
	steps(W, 14)
	ok(#all("Horn") >= 1 and #all("Ghosts") >= 1, "and the turret sends its own again")
	at(3, 1)
	steps(W, 0.3)
	ok(act.Snake ~= nil, "a hand again: there it is")
	W.Man:Dismount(W.Player)
	steps(W, 0.3)
	ok(act.Snake == nil and act.Obj.Model:GetAttribute("Act_Nose") == nil, "off: it is gone")
	clean(W, "ghost train")
end

if table.find(WAYS, "Mousetrap") then
	print("greed")
	local W = world("Mousetrap")
	local t, P = W.T, W.T.Item.Act.Pilot
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function last(name) for i = #got, 1, -1 do if got[i][1] == name then return got[i] end end end
	local n = 0
	local function button(down, held)
		n += 1
		send(W, "ManButton", W.Player, down, n, 0, -20, held)
	end
	-- nobody there: it lies open till the cheese is gone, as long as you hold
	button(true)
	steps(W, 0.2)
	ok(last("Leap") and math.abs(last("Leap")[2].Z - act.Foot.Z + 20) < 0.5 and math.abs(last("Leap")[2].X - act.Foot.X) < 0.5, "it leaps to the pointer")
	steps(W, 1)
	ok(last("Snap") == nil, "and lies there open")
	steps(W, 3)
	ok(last("Snap") and last("Snap")[3] == 0 and last("Snap").At - last("Leap").At <= P.Fly + P.Wait + 0.1, "after %.1f s it snaps by itself", last("Snap") and last("Snap").At - last("Leap").At or -1)
	button(false, 4)
	-- a crowd eats the cheese quicker, and stops for it
	for i = 1, 12 do W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(i % 4 - 1.5, 0, -21 + i % 3) }) end
	table.clear(got)
	button(true)
	steps(W, 3)
	local quick = last("Snap") and last("Snap").At - last("Leap").At or 9
	ok(quick < P.Fly + P.Wait * 0.85 and last("Snap")[3] >= 4, "with %d on it: after %.1f s", last("Snap") and last("Snap")[3] or -1, quick)
	button(false, 3)
	steps(W, 0.6)
	-- let go: now
	table.clear(got)
	button(true)
	steps(W, P.Fly + 0.3)
	ok(last("Snap") == nil, "still open")
	button(false, P.Fly + 0.3)
	steps(W, 0.1)
	ok(last("Snap") ~= nil, "let go: snap")
	ok(W.Pilots:Of(W.Player).Skill > 0.1, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	-- a tap: there and shut, and hammering doesn't make it quicker
	steps(W, 1)
	table.clear(got)
	for _ = 1, 60 do
		button(n % 2 == 0, 0.02)
		W.Step(DT)
	end
	local leaps = 0
	for _, e in ipairs(got) do if e[1] == "Leap" then leaps += 1 end end
	ok(leaps >= 1 and leaps <= 2 / (P.Fly + P.Next) + 1, "hammered it leaps %d times in 2 s", leaps)
	-- off with the trap out there: it shuts, and the turret goes on by itself
	button(true)
	steps(W, 0.8)
	W.Man:Dismount(W.Player, "asked")
	table.clear(got)
	steps(W, 5)
	ok(last("Snap") ~= nil and last("Leap") ~= nil and last("Leap")[4] == nil, "off: it shuts, and leaps by itself again")
	clean(W, "trap")
end

if table.find(WAYS, "LogRoller") then
	print("a tower of logs")
	local W = world("LogRoller")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local t, P = W.T, W.T.Item.Act.Pilot
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, m in ipairs(got) do if m[1] == name then table.insert(l, m) end end return l end
	local n = 0
	local yaw = M.Yaw(V3(0, 0, -1))
	-- press when the one on the hook has been hanging there so long (nil: say nothing); said: what the client claims
	local function drop(at, said)
		while W.Clock() - act.Hung < at do steps(W, 1 / 30) end
		n += 1
		send(W, "ManButton", W.Player, true, n, yaw, 0, said or W.Clock() - act.Hung)
		steps(W, 1 / 30)
		n += 1
		send(W, "ManButton", W.Player, false, n, yaw, 0, 0.03)
		steps(W, 1 / 30)
	end
	local function round(i) return P.Swing[1] + (P.Swing[2] - P.Swing[1]) * (i - 1) / (P.Logs - 1) end
	for i = 1, 10 do W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(i % 4 * 2 - 3, 0, -14 - i) }) end
	n += 1
	send(W, "ManPilot", W.Player, n, yaw, 0) -- (wakes the pilot, and he the crane)
	steps(W, 0.1)
	ok(act.Hung and #all("Crane") == 1, "the crane comes up")
	table.clear(got)
	act.Pile, act.Lean, act.Goes = {}, 0, nil
	for i = 1, P.Logs do drop(round(i) / 4, round(i) / 4) end
	local drops = all("Drop")
	ok(#drops == P.Logs, "four presses, %d logs", #drops)
	local worst = 0
	for _, d in ipairs(drops) do worst = math.max(worst, math.abs(d[3])) end
	ok(worst < 0.01, "in the middle: %.3f off", worst)
	ok(#all("Timber") == 0, "they lie there for a moment")
	local before = W.Pilots:Of(W.Player).Skill
	ok(before >= P.Score.Drop * 2.8, "straight ones count (%.2f)", before)
	steps(W, P.Timber + 0.1)
	local go = all("Timber")[1]
	ok(go and #go[2] == P.Logs and not go[4], "the last one sets all of them rolling")
	if go then
		local straight, dir = true, M.Dir(yaw)
		for _, l in ipairs(go[2]) do
			local way = l[3]
			local d = way[#way] - way[1]
			straight = straight and d.Magnitude > 10 and d.Unit:Dot(dir) > 0.99
		end
		ok(straight, "all of them the way it points")
	end
	local top = 0
	for _ = 1, 30 do
		steps(W, 0.1)
		top = math.max(top, W.Pilots:Of(W.Player).Skill)
	end
	ok(#all("Break") >= P.Logs and top > before + 0.05, "and what they roll over counts (%.2f)", top)
	-- one that is far off takes the pile down with it, and it still rolls: funny, not lost
	table.clear(got)
	drop(round(1) / 4, round(1) / 4)
	drop(round(2) / 2, round(2) / 2)
	local d = all("Drop")
	ok(#d == 2 and math.abs(d[2][3]) > 0.95 and d[2][4], "one right at the side slips")
	steps(W, P.Timber + 0.1)
	go = all("Timber")[1]
	ok(go and #go[2] == 2 and go[4] == true, "and the pile comes down, all over the place")
	-- a client that says something else than the clock allows isn't believed
	steps(W, 1)
	table.clear(got)
	drop(round(1), round(1) / 4)
	d = all("Drop")[1]
	ok(d and math.abs(d[3]) > 0.6, "a lie about the swing (%.2f off)", d and d[3] or 0)
	steps(W, 1.5)
	table.clear(got)
	-- hammering: only what hangs on the hook drops
	for i = 1, 60 do
		n += 1
		send(W, "ManButton", W.Player, i % 2 == 1, n, yaw, 0, 0)
		steps(W, 1 / 30)
	end
	ok(#all("Drop") <= 2 / P.Next + 1, "30 presses in 2 s drop %d", #all("Drop"))
end

if table.find(WAYS, "PopcornPot") then
	print("the fire")
	local W = world("PopcornPot")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local t, P = W.T, W.T.Item.Act.Pilot
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local n = 0
	local function button(down, held)
		n += 1
		send(W, "ManButton", W.Player, down, n, 0, -18, held)
	end
	local function rains(burnt) local l = {} for _, m in ipairs(got) do if m[1] == "Rain" and (m[5] == true) == burnt then table.insert(l, m) end end return l end
	for i = 1, 14 do W.Spawn({ Health = 1e12, Speed = 0.001, At = V3((i % 4 - 1.5) * 3, 0, -13 - i // 4 * 3) }) end
	-- cold: a kernel now and then
	n += 1
	send(W, "ManPilot", W.Player, n, 0, -18)
	steps(W, 2.4)
	local cold = rains(false)
	ok(#cold >= 4 and #cold[#cold][3] == P.Drops[1] and act.Heat < 0.1, "nobody at the fire: %d kernel, heat %.2f", #cold[#cold][3], act.Heat)
	ok(W.Pilots:Of(W.Player).Skill < 0.02, "and that is no art (%.2f)", W.Pilots:Of(W.Player).Skill)
	-- held all the time: it goes up, once, and can again
	table.clear(got)
	button(true)
	local at = W.Clock()
	for _ = 1, 200 do if #rains(true) == 0 then steps(W, 1 / 30) end end
	local burnt = rains(true)[1]
	ok(burnt and #burnt[3] == P.Drops[3] and burnt.At - at > 1.5 and burnt.At - at < 4, "held on: it goes up after %.1f s", burnt and burnt.At - at or -1)
	ok(math.abs(act.Heat - P.After) < 0.1, "and is cooler then (%.2f)", act.Heat)
	button(false, 3)
	-- kept in the gold
	table.clear(got)
	local down = false
	for _ = 1, 30 * 6 do
		local want = down and act.Heat < 0.7 or not down and act.Heat < 0.63
		if want ~= down then down = want button(down, 0.3) end
		steps(W, 1 / 30)
	end
	local golden = rains(false)
	ok(#golden[#golden][3] == P.Drops[2] and golden[#golden][4] >= P.Good[1] and golden[#golden][4] <= P.Good[2], "in the gold: %d kernels at %.2f", #golden[#golden][3], golden[#golden][4])
	ok(W.Pilots:Of(W.Player).Skill > 0.6, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	-- a client whose messages come late finds back to the same heat
	local flame, heat = 0.2, 0.1
	local flame2, heat2 = 0.9, 0.8
	for i = 1, 240 do
		local on = i // 12 % 3 ~= 0
		flame, heat = M.Heat(flame, heat, on, 1 / 60, P.Heat)
		flame2, heat2 = M.Heat(flame2, heat2, (i - 6) // 12 % 3 ~= 0, 1 / 60, P.Heat)
	end
	ok(math.abs(heat - heat2) < 0.1, "0.1 s late, and wrong at first: %.3f apart after 4 s", math.abs(heat - heat2))
	local a, b = M.Heat(0.3, 0.3, true, 0.5, P.Heat)
	local c, d = 0.3, 0.3
	for _ = 1, 50 do c, d = M.Heat(c, d, true, 0.01, P.Heat) end
	ok(math.abs(a - c) < 0.03 and math.abs(b - d) < 0.03, "the same in one step and in fifty")
end

if table.find(WAYS, "BananaMonkey") then
	print("the monkey surfs")
	local W = world("BananaMonkey")
	local t, P = W.T, W.T.Item.Act.Pilot
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, m in ipairs(got) do if m[1] == name then table.insert(l, m) end end return l end
	local n = 0
	local function banana(x, z)
		n += 1
		send(W, "ManButton", W.Player, true, n, x, z)
		n += 1
		send(W, "ManButton", W.Player, false, n, x, z)
	end
	local function hurt(m) return 1e12 - m.Health end
	local row = {}
	for i = 1, 4 do row[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-9 + i * 5, 0, -16) }) end
	n += 1
	send(W, "ManPilot", W.Player, n, -10, -16)
	steps(W, 0.1)
	ok(not act.Surf, "he waits on his palm")
	banana(-10, -16)
	steps(W, 0.1)
	ok(#all("Leap") == 1 and act.Surf and act.Surf.Phase == "Leap", "a banana: he jumps after it")
	banana(14, -16)
	banana(14, -16)
	steps(W, P.Next)
	ok(#act.Surf.Queue == 1, "two at once are one (%d)", #act.Surf.Queue)
	banana(14, -26)
	steps(W, 0.16)
	banana(0, -26)
	steps(W, 0.04)
	local q = act.Surf.Queue
	ok(#q == P.Ahead and math.abs(q[1].X - q[2].X - 14) < 0.5, "never more than %d wait: the newest takes the place of the last (%d)", P.Ahead, #q)
	local rows = hurt(row[1])
	steps(W, 1.1)
	local on = 0
	for _, m in ipairs(row) do if hurt(m) > 0 then on += 1 end end
	ok(on == 4, "he goes through all four on his way (%d; the first had %.0f before)", on, rows)
	steps(W, 1.2)
	ok(#all("Slide") >= 3 and W.Pilots:Of(W.Player).Skill > 0.02, "%d stretches, and it counts (%.2f)", #all("Slide"), W.Pilots:Of(W.Player).Skill)
	-- (they stood on one line, a few studs apart: he is through them in half a second)
	local flew = 0
	for i, m in ipairs(row) do if math.abs(m.Ground.X - (-9 + i * 5)) > 1 or math.abs(m.Ground.Z + 16) > 1 then flew += 1 end end
	ok(flew >= 1 and flew <= 3, "all were hit, only now and then one goes flying (%d of 4)", flew)
	-- no more bananas: he runs out, sits there, goes home
	steps(W, P.Out + P.Dizzy + P.Home + 0.4)
	local home = all("Home")[1]
	ok(home and home[5] == false and not act.Surf, "without a banana he goes home")
	-- a press on his way home is not lost
	banana(-10, -16)
	steps(W, P.Leap + P.Out + 0.1)
	table.clear(got)
	ok(act.Surf and act.Surf.Phase == "Home", "he is on his way home")
	banana(6, -16)
	steps(W, P.Dizzy + P.Home + 0.1)
	ok(#all("Leap") == 1, "the banana thrown meanwhile is the next one (%d)", #all("Leap"))
	-- pressed like mad
	steps(W, 3)
	table.clear(got)
	for i = 1, 60 do banana(-10 + i % 2 * 20, -16) steps(W, 1 / 30) end
	ok(#all("Dot") <= 2 / (P.Next * 0.7) + 1, "60 presses in 2 s throw %d", #all("Dot"))
	-- nobody plays any more: he comes home, and the turret goes on by itself
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 1.5)
	table.clear(got)
	steps(W, 3)
	ok(not act.Surf and #all("Toss") >= 1, "left alone he throws them himself again (%d)", #all("Toss"))
end

---------------------------------------------------------------- the yo-yo
if table.find(WAYS, "GiantYoYo") then
	print("the yo-yo is a flail")
	local W = world("GiantYoYo")
	local t, P = W.T, W.T.Item.Act.Pilot
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, m in ipairs(got) do if m[1] == name then table.insert(l, m) end end return l end
	local n = 0
	local function hold(on, x, z)
		n += 1
		send(W, "ManButton", W.Player, on, n, x, z)
	end
	local function ring(x, z)
		n += 1
		send(W, "ManPilot", W.Player, n, x, z)
	end
	local function hurt(m) return 1e12 - m.Health end
	local function round(seconds, wide, quick) -- the ring goes round and round
		local fastest = 0
		steps(W, seconds, function()
			ring(math.cos(W.Clock() * quick) * wide, -20 + math.sin(W.Clock() * quick) * wide)
			local F = act.Fling
			if F and not F.Home then fastest = math.max(fastest, math.sqrt(F.VX ^ 2 + F.VZ ^ 2)) end
		end)
		return fastest
	end
	local four = {}
	for i = 1, 4 do four[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-9 + i * 3.6, 0, -20 + (i % 2) * 6) }) end
	ring(0, -20)
	steps(W, 0.3)
	ok(not act.Fling, "in the hand until you press")
	hold(true, 0, -20)
	steps(W, 0.1)
	ok(act.Fling and #all("Fling") == 1, "pressed: out it goes")
	steps(W, 1.4)
	local F = act.Fling
	ok(F and math.sqrt((F.X - act.Foot.X) ^ 2 + (F.Z - act.Foot.Z + 20) ^ 2) < 6, "it hangs on the ring")
	local quick = round(2, 5, 5.6)
	ok(quick >= P.Fast and quick <= P.Swing.Max + 1e-6, "round and round makes it fast (%.0f studs a second, at most %d)", quick, P.Swing.Max)
	local on = 0
	for _, m in ipairs(four) do if hurt(m) > 0 then on += 1 end end
	ok(on == 4, "it hits all four (%d)", on)
	ok(W.Pilots:Of(W.Player).Skill > 0.1, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	hold(false, 0, -20)
	steps(W, 0.1)
	local home = all("Yank")[1]
	ok(home and home[6] == false, "let go: home it comes")
	hold(true, 0, -20)
	steps(W, 1.2)
	ok(#all("Fling") == 2, "pressed while it was on its way: out again at once (%d)", #all("Fling"))
	-- held too long
	round(P.Last + 0.5, 1, 2)
	home = all("Yank")[2]
	ok(home and home[6] == true, "it runs down after %.0f s and has to be dragged home", P.Last)
	round(3, 1, 2)
	ok(#all("Fling") == 2 and not act.Fling, "still held: it doesn't go out again by itself")
	hold(false, 0, -20)
	-- a tap brings it back as soon as it is out there
	hold(true, 0, -20)
	steps(W, 0.05)
	hold(false, 0, -20)
	steps(W, 1.6)
	ok(#all("Fling") == 3 and #all("Yank") == 3 and not act.Fling, "a tap: out and back (%d, %d)", #all("Fling"), #all("Yank"))
	-- pressed like mad
	table.clear(got)
	for i = 1, 60 do hold(i % 2 == 1, 0, -20) steps(W, 1 / 30) end
	ok(#all("Fling") <= 4, "60 times in 2 s: it is thrown %d times", #all("Fling"))
	-- nobody plays any more: home, and the turret goes on by itself
	hold(false, 0, -20)
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 3)
	table.clear(got)
	steps(W, 3)
	ok(not act.Fling and #all("Cast") >= 1, "left alone it walks the dog by itself again (%d)", #all("Cast"))
	-- off the turret with it out there: nothing hangs in the air
	hold(true, 0, -20)
	steps(W, 1)
	ok(act.Fling ~= nil, "out once more")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 4)
	ok(not act.Fling, "got off: it goes home by itself")
	clean(W, "the yo-yo")
end

---------------------------------------------------------------- the chickens
if table.find(WAYS, "ChickenCoop") then
	print("the chickens run along your corn")
	local W = world("ChickenCoop")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local t, P = W.T, W.T.Item.Act.Pilot
	local D = { { X = 0, Z = 0 } }
	ok(M.Draw(D, 100, 0, P) == P.Most - 1 and #D == P.Most and near(D[P.Most].X, (P.Most - 1) * P.Gap), "one quick sweep: every egg in its place (%d)", #D)
	D = { { X = 0, Z = 0 } }
	ok(M.Draw(D, 100, 0, P, function(x) return x > 5 end) == 2, "a wall ends it")
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, m in ipairs(got) do if m[1] == name then table.insert(l, m) end end return l end
	local n = 0
	local function hand(on, x, z)
		n += 1
		send(W, "ManButton", W.Player, on, n, x, z)
	end
	local function draw(x1, x2, z)
		hand(true, x1, z)
		for i = 1, 8 do
			steps(W, 1 / 30)
			n += 1
			send(W, "ManPilot", W.Player, n, x1 + (x2 - x1) * i / 8, z)
		end
		steps(W, 1 / 30)
		hand(false, x2, z)
	end
	local function hurt(m) return 1e12 - m.Health end
	local four, beside = {}, W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(0, 0, -36) })
	for i = 1, 4 do four[i] = W.Spawn({ Health = 1e12, Speed = 0.001, At = V3(-16 + i * 6, 0, -20) }) end
	draw(-14, 14, -20)
	steps(W, 0.1)
	local r = all("Rush")[1]
	ok(r and #r[2] >= 7 and #r[2] <= P.Most, "let go: the hens are off along %d grains", r and #r[2] or 0)
	ok(hurt(four[1]) == 0, "and nothing goes off yet")
	steps(W, P.Out + (P.Most - 1) * P.Gap / P.Run)
	ok(act.Trail and not act.Trail.Went, "the eggs lie there")
	draw(-14, 14, -36)
	local c = all("Crack")[1]
	ok(c and c[2] == 4, "the next press sets them off (%s hit)", tostring(c and c[2]))
	steps(W, 0.5)
	local a, b = hurt(four[1]), hurt(four[4])
	ok(a > 0 and near(a, b, a * 0.25), "all four get their share (%.0f, %.0f: the gauge goes up in between)", a, b)
	ok(W.Pilots:Of(W.Player).Skill > 0, "it counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	ok(#all("Rush") == 2, "and the next line is on its way (%d)", #all("Rush"))
	steps(W, P.Out + 1 + P.Wait + 0.6)
	ok(#all("Crack") == 2 and hurt(beside) > 0 and not act.Trail, "left alone they go off by themselves (%d)", #all("Crack"))
	-- a tap is no line
	hand(true, 0, -20)
	steps(W, 0.05)
	hand(false, 0, -20)
	steps(W, 1)
	ok(#all("Rush") == 2, "a tap draws nothing")
	-- pressed like mad
	table.clear(got)
	for i = 1, 60 do hand(i % 2 == 1, i % 3 * 12 - 12, -20) steps(W, 1 / 30) end
	ok(#all("Rush") <= 4, "60 times in 2 s: %d lines", #all("Rush"))
	-- nobody plays any more
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 1)
	table.clear(got)
	steps(W, 4)
	ok(not act.Trail and not act.Draw and #all("Hop") >= 1, "left alone it lets them out by itself again (%d)", #all("Hop"))
	draw(-14, 14, -20)
	steps(W, 0.2)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 2)
	ok(not act.Trail and not act.Draw, "got off: what lies there goes off, and that is that")
	clean(W, "the chickens")
end

if table.find(WAYS, "Playtime") then
	print("past bedtime")
	local W = world("Playtime")
	local t, P = W.T, W.T.Item.Act.Pilot
	local mobs = crowd(W, 24, 1e18, V3(0, 0, -40))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local r = {} for _, e in ipairs(got) do if e[1] == name then table.insert(r, e) end end return r end
	local function last(name) local r = all(name) return r[#r] end
	local no, down = 0, false
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function key(d, x, z) no += 1 down = d send(W, "ManButton", W.Player, d, no, (x or 0) - t.CFrame.X, (z or -40) - t.CFrame.Z) end
	local function pilot() return W.Pilots:Of(W.Player) end
	local function lost() local s = 0 for _, m in ipairs(mobs) do s += m.MaxHealth - m.Health end return s end
	-- there and back through them for so many seconds
	local function play(s)
		local till = W.Clock() + s
		while W.Clock() < till - 1e-6 do
			at(math.sin(W.Clock() * 5) * 9, -40)
			for _ = 1, 6 do if W.Clock() < till - 1e-6 then W.Step(DT) end end
		end
	end
	local T = function() return act.Toy end
	play(0.5)
	ok(T() ~= nil and T().Door == nil and #all("Toy") == 0, "nothing happens before you play")
	local before = lost()
	key(true)
	play(1)
	ok(lost() > before and #all("Toy") >= 2 and last("Toy")[2] == "Car", "the car drives through them (%d messages)", #all("Toy"))
	ok(pilot().Skill > 0, "it counts (%.2f)", pilot().Skill)
	ok(T().Save > 0, "something is put aside (%.2f s)", T().Save / act._rate)
	local wait = T().Door - T().Beat
	ok(wait <= P.Play[2] and T().Door - W.Clock() > 1, "somebody will come (in %.1f s)", T().Door - W.Clock())
	-- just in time
	local function toDoor(before_) play(math.max(T().Door - before_ - W.Clock(), 0)) end
	toDoor(P.Steps * P.Step - 0.1)
	ok(#all("Steps") == 1 and near(last("Steps")[2], P.Steps * P.Step, 0.06), "footsteps, %.2f s before", last("Steps")[2])
	toDoor(0.2)
	local skill = pilot().Skill
	key(false)
	play(0.05)
	ok(#all("Up") == 1 and not T().Down, "let go")
	play(0.15 + P.Grace + 0.1)
	ok(last("Look")[2] == 3 and pilot().Skill > skill, "just in time (%.2f, %.2f)", skill, pilot().Skill)
	ok(T().Row == 1, "one in a row")
	before = lost()
	local toys = #all("Toy")
	key(true)
	play(0.5)
	ok(#all("Toy") == toys and lost() == before and T().Want, "while they look nobody plays")
	play(P.Look - 0.4)
	ok(#all("Box") == 1 and last("Box")[3] == P.Rains[3], "they have gone: the whole box (%d toys)", last("Box")[3])
	ok(T().Kind == "Dino" and T().Down, "the next toy, and your finger was still down")
	before = lost()
	key(false)
	play(0.3)
	ok(lost() == before, "the box isn't down yet")
	play(P.Tip - 0.3 + P.Rain * P.Rains[3])
	ok(lost() > before, "down it comes")
	key(true)
	-- caught
	toDoor(0)
	play(P.Grace + 0.1)
	ok(last("Look")[2] == 1 and not T().Down and T().Row == 0, "busted")
	local save, boxes = T().Save, #all("Box")
	ok(save > 0, "something is put aside")
	play(P.Look + 0.1)
	ok(#all("Box") == boxes and T().Save == save and T().Kind == "Plane", "no box, and nothing is lost (%.2f s)", save / act._rate)
	-- early
	key(false)
	steps(W, 0.1)
	key(true)
	play(1)
	toDoor(P.Late + 0.5)
	key(false)
	play(P.Late + 0.5 + P.Grace + 0.1)
	ok(last("Look")[2] == 2, "phew")
	play(P.Look + 0.1)
	ok(last("Box")[3] == P.Rains[2] and T().Save == 0 and T().Kind == "Car", "a smaller box, and the car again")
	-- bosses stay where they are
	local boss = W.Spawn({ Boss = true, Health = 1e18, Size = 4, Speed = 0.001, At = V3(0, 0, -40) })
	local stood = boss.Position
	key(true)
	play(1)
	ok(flat3(boss.Position - stood) < 0.1, "no toy moves a boss (%.2f)", flat3(boss.Position - stood))
	local function put(m, x, z) m.Ground = V3(x, m.Ground.Y, z) m.Position = V3(x, m.Position.Y, z) end
	put(boss, 0, 400)
	-- nobody there: the toy is played with all the same
	for _, m in ipairs(mobs) do put(m, 0, 400) end
	key(false)
	for _ = 1, 80 do if T().Door and not T().Seen and T().Door - W.Clock() > 1.3 then break end play(0.1) if not T().Door then key(true) end end
	key(true)
	skill = pilot().Skill
	play(1)
	ok(pilot().Skill >= skill - 1e-6, "nobody there: that isn't bad play (%.2f, %.2f)", skill, pilot().Skill)
	for i, m in ipairs(mobs) do put(m, i % 6 * 3 - 8, -44 + i % 4 * 3) end
	-- rubbish
	table.clear(got)
	local from = W.Clock()
	for i = 1, 90 do
		key(i % 2 == 1, i % 20, -40)
		W.Step(DT)
	end
	ok(#got <= 15 * (W.Clock() - from) + 2, "hammering: %d messages in %.1f s", #got, W.Clock() - from)
	-- left alone with the toy in its hand; got off
	key(true)
	play(1)
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 0.3)
	ok(act.Toy == nil and last("Room") and last("Room")[2] == nil, "left alone: it puts the toy away")
	key(false)
	key(true)
	play(1)
	ok(act.Toy ~= nil and last("Room")[2] ~= nil, "and takes it out again")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.5)
	ok(act.Toy == nil and last("Room")[2] == nil, "got off: the same")
	steps(W, 8)
	clean(W, "past bedtime")
end

if table.find(WAYS, "InstantReplay") then
	print("take one")
	local W = world("InstantReplay")
	local t, P = W.T, W.T.Item.Act.Pilot
	local mobs = {}
	for i = 1, 24 do mobs[i] = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3((i % 6 - 2.5) * 3, 0, -36 - math.floor((i - 1) / 6) * 3) }) end
	local other = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3(44, 0, -30) })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local r = {} for _, e in ipairs(got) do if e[1] == name then table.insert(r, e) end end return r end
	local function last(name) local r = all(name) return r[#r] end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function key(d, x, z) no += 1 send(W, "ManButton", W.Player, d, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function pilot() return W.Pilots:Of(W.Player) end
	local function lost(m) return m.MaxHealth - m.Health end
	local function sum() local s = 0 for _, m in ipairs(mobs) do s += lost(m) end return s end
	-- the picture there for so many seconds (a little to and fro)
	local function look(s, x, z)
		local till = W.Clock() + s
		while W.Clock() < till - 1e-6 do
			at(x + math.sin(W.Clock() * 7) * 0.5, z)
			for _ = 1, 6 do if W.Clock() < till - 1e-6 then W.Step(DT) end end
		end
	end
	local C = function() return act.Cam end
	look(1, 0, -40)
	ok(C() ~= nil and C().Take == nil and #all("Take") == 0 and sum() == 0, "nothing is filmed before you press")
	ok(math.abs(C().X) < 2 and math.abs(C().Z + 40) < 2, "the picture is where you point (%.1f, %.1f)", C().X, C().Z)
	-- a good take
	key(true, 0, -40)
	look(0.6, 0, -40)
	ok(C().Take ~= nil and #C().Take.List >= 21 and last("Frame")[3] == true, "it films: %d on film", #C().Take.List)
	ok(sum() == 0, "they aren't hurt while it films")
	key(false, 0, -40)
	steps(W, 0.05)
	local T = last("Take")
	ok(T ~= nil and T[3] == 3 and T[4] >= 21 and T[5] == 1, "take 1, everybody is on it (%s, %s, %s)", tostring(T and T[3]), tostring(T and T[4]), tostring(T and T[5]))
	ok(#T[6] == P.Echoes, "%d of them run", #T[6])
	ok(pilot().Skill > 0, "it counts (%.2f)", pilot().Skill)
	ok(sum() == 0, "and not hurt before they have run into themselves")
	look(P.Lead + P.Next * P.Echoes + 0.1, 0, -40)
	local n = 0
	for _, m in ipairs(mobs) do if lost(m) > 0 then n += 1 end end
	ok(n >= 21, "all on film are hurt (%d)", n)
	ok(lost(other) == 0, "who wasn't in the picture isn't")
	ok(C().Save > 0, "something is kept for the end (%.2f s)", C().Save / act._rate)
	-- let go at once: a take is never shorter than that
	key(true, 0, -40)
	W.Step(DT)
	key(false, 0, -40)
	look(P.Least - 0.15, 0, -40)
	ok(#all("Take") == 1, "a tap films for a moment all the same")
	look(0.25, 0, -40)
	ok(#all("Take") == 2 and last("Take")[3] == 3 and last("Take")[5] == 2, "take 2")
	-- nobody in it
	look(1, -60, 60)
	local skill, save = pilot().Skill, C().Save
	key(true, -60, 60)
	look(0.6, -60, 60)
	key(false, -60, 60)
	steps(W, 0.05)
	ok(last("Take")[3] == 0 and C().Good == 2 and C().Save == save, "nobody in it: nothing happens and nothing is lost")
	-- too fast
	look(0.8, -40, -38)
	key(true, -40, -38)
	local blurry = false
	for _ = 1, 3 do
		look(0.45, 60, -38)
		look(0.45, -60, -38)
	end
	for i = 4, #all("Take") do blurry = blurry or all("Take")[i][3] == 1 end
	ok(blurry and C().Good == 2, "panned too fast: blurry, and no good take (%d)", C().Good)
	key(false, -60, -38)
	look(1.2, 0, -40)
	-- the whole reel, then it's a wrap
	local before, good = sum(), C().Good
	key(true, 0, -40)
	look(P.Roll + 0.1, 0, -40)
	ok(near(last("Take")[7], P.Roll, 0.1), "a reel is %.1f s", last("Take")[7])
	look(P.The.Wait + 0.05, 0, -40)
	ok(#all("End") == 1 and good == 2, "three good takes: THE END (%d before)", good)
	ok(flat3(last("End")[2] - V3(0, 0, -40)) < 4, "where you point")
	before = sum()
	look(P.The.Fall + P.The.Top + 0.1, 0, -40)
	ok(sum() > before and C().Good < P.Takes, "the letters are felt")
	-- the castle's own hits of that time are on it, too
	local goat = W.Turret1("RockGoat", { X = -10, Z = 3 })
	local lit = false
	for _ = 1, 4 do look(P.Roll, 0, -40) lit = lit or last("Take")[8] == true end
	ok(lit, "what the castle did is on the film")
	W.Remove(goat)
	-- nobody on the map
	local function put(m, x, z) m.Ground = V3(x, m.Ground.Y, z) m.Position = V3(x, m.Position.Y, z) end
	while (C().Next or 0) > W.Clock() do look(0.2, 0, -40) end
	look(0.5, 0, -40)
	key(false, 0, -40)
	look(0.1, 0, -40)
	while (C().Next or 0) > W.Clock() do look(0.05, 0, -40) end
	for _, m in ipairs(mobs) do put(m, 0, 400) end
	put(other, 0, 400)
	key(true, 0, -40)
	skill = pilot().Skill
	look(P.Roll + 0.3, 0, -40)
	ok(last("Take")[3] == 0, "an empty take")
	ok(pilot().Skill >= skill - 1e-6, "nobody there: that isn't bad play (%.2f, %.2f)", skill, pilot().Skill)
	for i, m in ipairs(mobs) do put(m, i % 6 * 3 - 8, -44 + i % 4 * 3) end
	-- rubbish
	table.clear(got)
	local from = W.Clock()
	for i = 1, 90 do
		key(i % 2 == 1, i % 20, -40)
		W.Step(DT)
	end
	ok(#got <= 15 * (W.Clock() - from) + 2, "hammering: %d messages in %.1f s", #got, W.Clock() - from)
	-- left alone while it films; got off
	key(true, 0, -40)
	look(0.5, 0, -40)
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 0.3)
	ok(act.Cam == nil and last("Frame")[2] == nil, "left alone: it films by itself")
	key(false, 0, -40)
	key(true, 0, -40)
	look(0.5, 0, -40)
	ok(act.Cam ~= nil and act.Cam.Take ~= nil, "and you are behind the camera again")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.5)
	ok(act.Cam == nil and last("Frame")[2] == nil, "got off: the same")
	steps(W, 8)
	clean(W, "take one")
end

if table.find(WAYS, "BossOnALeash") then
	print("fetch")
	local W = world("BossOnALeash")
	local t, P, A = W.T, W.T.Item.Act.Pilot, W.T.Item.Act
	local mobs = {}
	for i = 1, 24 do mobs[i] = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3((i % 6 - 2.5) * 3.2, 0, -48 - math.floor((i - 1) / 6) * 3.2) }) end
	local other = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3(60, 0, 20) })
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local r = {} for _, e in ipairs(got) do if e[1] == name then table.insert(r, e) end end return r end
	local function last(name) local r = all(name) return r[#r] end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function key(d, x, z) no += 1 send(W, "ManButton", W.Player, d, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function pilot() return W.Pilots:Of(W.Player) end
	local function lost(m) return m.MaxHealth - m.Health end
	local function sum() local s = 0 for _, m in ipairs(mobs) do s += lost(m) end return s end
	local function put(m, x, z) m.Ground = V3(x, m.Ground.Y, z) m.Position = V3(x, m.Position.Y, z) end
	local function back() for i, m in ipairs(mobs) do put(m, (i % 6 - 2.5) * 3.2, -48 - math.floor((i - 1) / 6) * 3.2) end end
	-- points there for so many seconds (a little to and fro)
	local function run(s, x, z)
		local till = W.Clock() + s
		while W.Clock() < till - 1e-6 do
			at(x + math.sin(W.Clock() * 7) * 0.5, z)
			for _ = 1, 6 do if W.Clock() < till - 1e-6 then W.Step(DT) end end
		end
	end
	local function toss(x, z) key(true, x, z) W.Step(DT) key(false, x, z) end
	local D = function() return act.Dog end
	at(0, -20)
	W.Step(DT)
	ok(D() ~= nil and #all("Out") == 1 and near(last("Out")[3], P.Leap), "down it jumps, into the lane")
	ok(flat3(D().At - act.Foot) < A.Lands + 1, "near its doghouse")
	run(P.Leap + 1, 0, -20)
	ok(flat3(D().At - V3(0, 0, -20)) < 3, "it runs where you point (%.1f off)", flat3(D().At - V3(0, 0, -20)))
	ok(sum() == 0, "nobody is hurt where nobody is")
	-- never farther than its chain
	run(3, 0, -140)
	ok(flat3(D().At - act.Foot) <= A.Chain - P.Slack + 0.5 and flat3(D().At - act.Foot) > A.Chain - P.Slack - 3, "as far as the chain lets it (%.1f studs)", flat3(D().At - act.Foot))
	local trampled = 0
	for _, m in ipairs(mobs) do if lost(m) > 0 then trampled += 1 end end
	ok(trampled >= 6, "whoever was in its way was run over (%d)", trampled)
	local moved = 0
	for _, m in ipairs(mobs) do if math.abs(m.Ground.X) > 11 or m.Ground.Z < -62 then moved += 1 end end
	ok(moved <= 24 and lost(other) == 0, "%d of them aside", moved)
	local one = D().Shot.Left
	ok(one > 0 and one <= P.Most * act._rate + 0.1, "it saves up (%.1f s), not for ever", one)
	back()
	-- thrown, caught, down on them
	run(1.5, 0, -22)
	local skill = pilot().Skill
	local was = sum()
	toss(0, -52)
	ok(#all("Throw") == 1 and flat3(last("Throw")[2] - V3(0, 0, -52)) < 2, "a press throws the ball where you point")
	local fly = last("Throw")[3]
	ok(near(fly, P.Fly[1] + P.Fly[2] * 30, 0.1), "it is in the air for %.2f s", fly)
	toss(20, -30)
	ok(#all("Throw") == 1, "no second ball")
	D().Want = nil
	run(fly + 0.1, 0, -52)
	ok(#all("Catch") == 1 and last("Catch")[3] == 1 and #all("Miss") == 0, "it is there when it comes down: caught")
	run(P.Bound + 0.1, 0, -52)
	local T = last("Thump")
	ok(T and T[3] == 1 and T[4] >= 18, "and comes down on them (%s)", tostring(T and T[4]))
	ok(sum() > was, "they feel it")
	ok(pilot().Skill > skill, "it counts (%.2f)", pilot().Skill)
	ok(lost(other) == 0, "who isn't there doesn't")
	-- too near: caught, but no step to the big one
	back()
	run(1, 0, -52)
	toss(0, -50)
	run(P.Fly[1] + P.Bound + 0.4, 0, -50)
	ok(last("Catch")[3] == 0 and D().Row == 1, "thrown at its own feet: caught, and it counts for nothing")
	-- missed: nothing is lost
	run(0.5, 0, -52)
	local row, left = D().Row, D().Shot.Left
	toss(0, -24)
	run(1.6, 30, -52)
	ok(#all("Miss") == 1 and D().Row == row, "not there: the ball squeaks, and the row stays (%d)", D().Row)
	ok(D().Shot.Left >= left * 0.6, "what it has saved up too (%.1f of %.1f)", D().Shot.Left, left)
	-- a press too early waits for the ball
	run(1, 0, -24)
	toss(0, -50)
	run(0.3, 0, -50)
	local n = #all("Throw")
	run(0.55, 0, -50)
	back()
	toss(0, -26)
	local early = D().Ball and D().Ball.At.Z
	run(1.3, 0, -50)
	ok(#all("Throw") <= n + 1 and early ~= nil, "a press while it is in the air: woof")
	-- the third one: as big as it ever was
	local tries = 0
	while D().Row ~= 2 and tries < 8 do
		tries += 1
		back()
		local z = tries % 2 == 0 and -50 or -24
		run(0.9, 0, z == -50 and -24 or -50)
		toss(0, z)
		run(P.Fly[1] + P.Fly[2] * 28 + P.Bound + 0.2, 0, z)
	end
	ok(D().Row == 2, "two in a row")
	back()
	run(1, 0, -22)
	was = sum()
	toss(0, -52)
	run(P.Fly[1] + P.Fly[2] * 30 + 0.1, 0, -52)
	ok(last("Catch")[3] == P.Row and D().Row == 0, "the third one")
	local here = D().At
	run(0.3, 30, -30)
	ok(flat3(D().At - here) < 0.1, "nobody steers it while it is up there")
	run(P.True.Wait + 0.2, 0, -52)
	ok(last("Thump")[3] == P.Row and sum() - was > 0.5 * act._rate, "down it comes")
	local hurt = 0
	for _, m in ipairs(mobs) do if lost(m) > 0 then hurt += 1 end end
	ok(hurt == 24, "everybody feels it (%d)", hurt)
	run(1, 20, -40)
	ok(flat3(D().At - here) > 5, "and off it runs again")
	-- a wall in its way
	run(1.5, 0, -20)
	local wall = W.Wall({ X = 0, Z = -36, W = 50, H = 12, D = 4 })
	run(2, 0, -50)
	ok(D().Z > -34.1, "not through a wall (%.1f, %.1f)", D().X, D().Z)
	W.Remove(wall)
	-- nobody on the map: no points, and none lost
	for _, m in ipairs(mobs) do put(m, 300, 300) end
	put(other, 300, 300)
	run(0.5, 0, -24)
	pilot().Skill = 0.5
	toss(0, -50)
	local high = pilot().Skill
	run(1.6, 30, -24)
	ok(#all("Miss") == 2 and pilot().Skill > high - 0.21, "missed with nobody there: it doesn't count against you (%.2f)", pilot().Skill)
	back()
	-- left alone it goes home, and its own act goes on
	local sic = #all("Sic") + #all("Big")
	steps(W, 4)
	ok(D() == nil and last("Out")[2] == nil, "left alone it runs home")
	steps(W, 6)
	ok(#all("Sic") + #all("Big") > sic, "and goes on by itself")
	run(1, 0, -30)
	ok(D() ~= nil and last("Out")[2] ~= nil, "a move of your hand, and it is you again")
	-- getting off in the middle of a throw
	toss(0, -50)
	steps(W, 0.1)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 2)
	ok(D() == nil and pilot() == nil, "off in the middle of it: nothing stays")
	clean(W, "fetch")
end

if table.find(WAYS, "ChessMaster") then
	print("the board")
	local W = world("ChessMaster")
	local t, P, A = W.T, W.T.Item.Act.Pilot, W.T.Item.Act
	local B = W.req("ReplicatedStorage/Shared/Util/ChessBoard")
	local S = A.Square
	-- the rules
	local function men() local l = {} for i, h in ipairs(A.Home) do l[i] = { F = h[1], R = h[2] } end return l end
	local free = function() return nil end
	local function list(l, no, wall)
		local s = {}
		for _, m in ipairs(B.Moves(l, no, wall or free)) do table.insert(s, m.F .. m.R) end
		table.sort(s)
		return table.concat(s, " ")
	end
	local l = men()
	ok(list(l, 5) == "52 63 83" or list(l, 5) == "63 83", "the knight goes over the others, never onto one (%s)", list(l, 5))
	ok(list(l, 6) == "12 13 14 15 16 17 18 21 31", "the rook straight, as far as nobody is in its way (%s)", list(l, 6))
	ok(list(l, 7) == "21 31 51 61" , "the queen is shut in at first (%s)", list(l, 7))
	ok(list(l, 1) == "23 33 34 43", "a pawn one or two ahead, or aslant (%s)", list(l, 1))
	ok(list(l, 6, function(_, _, df) return df == 0 and 3 or 0 end) == "12 13 14", "a wall stops the rook (%s)", list(l, 6, function(_, _, df) return df == 0 and 3 or 0 end))
	local four = B.Moves(l, 2, free)[1].Pawns
	ok(#four == 4 and four[1].R == 3 and four[4].R == 3, "the pawns go all four together")
	l[1].R, l[2].R = 8, 8
	ok(B.Moves(l, 1, free)[1].R == 1, "over the last rank he begins again at the first")
	l = men()
	l[5].F, l[5].R = 3, 3
	four = B.Moves(l, 2, free)[1].Pawns
	ok(four[1] == nil and four[2] ~= nil, "one with somebody in his way stays, the others go")
	l = men()
	l[4].F, l[3].F = 8, 7
	four = nil
	for _, m in ipairs(B.Moves(l, 1, free)) do if m.F == l[1].F + 1 and m.R == 3 then four = m.Pawns end end
	ok(four and four[4] == nil and four[3] ~= nil, "nobody over the edge")
	-- lifted and put down
	l = men()
	local any = function() return true end
	ok(B.Pick(l, 6.5 * S, 0.5 * S, S, P.Pick, any) == 5, "the man under your hand")
	ok(B.Pick(l, 6.5 * S, 0.5 * S, S, P.Pick, function(no) return no ~= 5 end) ~= 5, "not one who rests")
	ok(B.Pick(l, 4 * S, 6 * S, S, P.Pick, any) == nil, "nobody where nobody is")
	local knight = B.Moves(l, 5, free)
	ok(B.Drop(l[5], knight, 5.5 * S + 2, 2.5 * S - 2, S, P.Drop) ~= nil and B.Drop(l[5], knight, 5.5 * S + 2, 2.5 * S - 2, S, P.Drop).F == 6, "the nearest square he may go to")
	ok(B.Drop(l[5], knight, 6.5 * S + 1, 0.5 * S, S, P.Drop) == nil and B.Drop(l[5], knight, 0, 7 * S, S, P.Drop) == nil, "over his own, or far from all of them: nowhere")
	-- whom it hits
	local pts = { { U = 5.5 * S, V = 2.5 * S, R = 1 }, { U = 5.5 * S + 9, V = 2.5 * S, R = 1 }, { U = 0, V = 0, R = 1 } }
	for _, m in ipairs(knight) do if m.F == 6 then
		local n, check = B.Hits(l, 5, m, pts, A, pts[2])
		ok(n == 2 and check, "who stands round where he comes down (%d)", n)
	end end
	local n = B.Hits(l, 6, { F = 1, R = 8, Line = true }, { { U = 4, V = 30, R = 1 }, { U = 8, V = 50, R = 1 }, { U = 12, V = 30, R = 1 } }, A)
	ok(n == 2, "and who stands in the rook's way (%d)", n)
	local board = CFrame.lookAt(V3(3, 0, -5), V3(13, 0, -5))
	local u, v = B.Put(board, S, B.At(board, S, 6, 3))
	ok(near(u, 5.5 * S) and near(v, 2.5 * S), "there and back (%.2f, %.2f)", u, v)

	-- played
	local mobs = crowd(W, 24, 1e18, V3(0, 0, -34))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local r = {} for _, e in ipairs(got) do if e[1] == name then table.insert(r, e) end end return r end
	local function last(name) local r = all(name) return r[#r] end
	local no = 0
	local function at(p) no += 1 send(W, "ManPilot", W.Player, no, p.X - t.CFrame.X, p.Z - t.CFrame.Z) end
	local function key(down, p) no += 1 send(W, "ManButton", W.Player, down, no, p.X - t.CFrame.X, p.Z - t.CFrame.Z) end
	local function pilot() return W.Pilots:Of(W.Player) end
	local function lost() local s = 0 for _, m in ipairs(mobs) do s += m.MaxHealth - m.Health end return s end
	local function sq(f, r) return B.At(CFrame.lookAt(act.Board.From, act.Board.From + act.Board.Dir), S, f, r) end
	local function man(i) return sq(act.Men[i].F, act.Men[i].R) end
	-- lifts man i and lets him go at p
	local function carry(i, p)
		key(true, man(i))
		steps(W, 0.1)
		key(false, p)
		steps(W, 0.05)
	end
	local function keep() at(act.Board and sq(4, 4) + V3(0.3 * (no % 2), 0, 0) or V3(0, 0, -30 - no % 2)) end
	local function pass(s) for _ = 1, math.ceil(s / 0.5) do keep() steps(W, 0.5) end end
	steps(W, 0.3)
	local own = act.Board ~= nil
	at(V3(0, 0, -30))
	steps(W, 0.1)
	ok(act.Board ~= nil and (own or #all("Lay") == 1), "the board lies where you point")
	pass(1.5)
	ok(act.King ~= nil and last("King") and last("King")[2] == act.King.Model, "one of them wears the crown")
	local before = lost()
	act.Men[5].F, act.Men[5].R = 4, 2 -- (the knight, with the crowd two ahead)
	act.Men[2].F = 2 -- (out of his way, and out of the rook's)
	carry(5, sq(5, 4))
	ok(#all("Take") == 1 and last("Take")[2] == 5, "he is in your hand")
	ok(act.Men[5].F == 5 and act.Men[5].R == 4 and last("Jump")[2][1] == 5 and last("Jump")[4] == P.Fall, "and where you let him go")
	ok(lost() == before, "he isn't down yet")
	steps(W, P.Fall + 0.1)
	local hit = last("Hit")
	ok(lost() > before and hit and hit[3] > 0, "down he comes: %s hit, %s", tostring(hit and hit[3]), tostring(hit and hit[4]))
	ok(pilot().Skill > 0, "it counts (%.2f)", pilot().Skill)
	ok(act.Save > 0, "something is put aside (%.2f s)", act.Save / act._rate)
	-- he rests, somebody else can
	local takes = #all("Take")
	carry(5, sq(7, 5))
	ok(#all("Take") == takes and act.Men[5].F == 5, "he rests for a moment")
	carry(6, sq(1, 6))
	ok(act.Men[6].R == 6 and #last("Slide")[3] == 2 and #act.Slides == 1, "the rook's turn")
	steps(W, 1)
	ok(#act.Slides == 0, "and he is there")
	-- against the rules
	pass(P.Rest)
	before = #all("Jump") + #all("Slide")
	carry(6, sq(6, 2))
	ok(act.Men[6].F == 1 and #all("Back") == 1 and #all("Jump") + #all("Slide") == before, "not by the rules: he is put back")
	carry(5, sq(8, 8))
	ok(act.Men[5].F == 5 and #all("Back") == 2, "nor there")
	-- the pawns
	local was = {}
	for i = 1, 4 do was[i] = act.Men[i].F .. act.Men[i].R end
	pass(0.5)
	carry(3, sq(act.Men[3].F, act.Men[3].R + 1))
	local went = 0
	for i = 1, 4 do if act.Men[i].F .. act.Men[i].R ~= was[i] then went += 1 end end
	ok(went == #last("Jump")[2] and went >= 3 and last("Jump")[2][1] == 3, "the pawns go together, the one in your hand first (%d)", went)
	steps(W, 1)
	-- three checks are mate
	local function check()
		act.Checks = act.Checks or 0
		act.Ready = { 0, 0, 0, 0 }
		-- (put the knight a jump away from who wears the crown)
		for _ = 1, 40 do if act.King then break end keep() steps(W, 0.1) end
		local ku, kv = B.Put(CFrame.lookAt(act.Board.From, act.Board.From + act.Board.Dir), S, act.King.Position)
		local f, r = math.clamp(math.floor(ku / S) + 1, 1, 8), math.clamp(math.floor(kv / S) + 1, 1, 8)
		for i, m in ipairs(act.Men) do if m.F == f and m.R == r then m.F, m.R = 8, i % 8 + 1 end end
		act.Men[5].F, act.Men[5].R = f > 4 and f - 1 or f + 1, r > 4 and r - 2 or r + 2
		for i, m in ipairs(act.Men) do if i ~= 5 and m.F == act.Men[5].F and m.R == act.Men[5].R then m.F = 8 end end
		carry(5, sq(f, r))
		steps(W, P.Fall + 0.1)
		return last("Hit")
	end
	act.Checks = 0
	hit = check()
	ok(hit[5] == 1, "check (%s)", tostring(hit[5]))
	hit = check()
	ok(hit[5] == 2, "and again (%s)", tostring(hit[5]))
	local save = act.Save / act._rate
	before = lost()
	hit = check()
	ok(hit[5] == P.Checks and #all("Mate") == 1 and act.Checks == 0, "the third is mate (%s)", tostring(hit[5]))
	ok(act.Save == 0 and save > 0 and save <= P.Most + 1e-6, "all that was put aside goes into it (%.1f s)", save)
	ok(act.Men[1].R == A.Home[1][2] and act.Men[5].F == A.Home[5][1], "and all go home")
	carry(5, sq(6, 3))
	ok(act.Men[5].F == A.Home[5][1] and act.Hand == nil, "nobody moves while the board kicks")
	local mid = lost()
	steps(W, A.Mate)
	ok(lost() > mid, "everybody on it is hit")
	-- a move that hits nobody: no penalty
	pass(1)
	for _, m in ipairs(mobs) do m.Position = V3(0, m.Position.Y, 60) end
	-- beside the board: he lays it there
	local lays = #all("Lay")
	for i = 1, 30 do at(V3(-40 - i % 2, 0, 3)) W.Step(DT) end
	steps(W, 0.3)
	ok(#all("Lay") == lays + 1 and act.Board.Dir.X < -0.9, "point beside it for a moment: it lies there (%.2f)", act.Board.Dir.X)
	-- rubbish
	table.clear(got)
	local from = W.Clock()
	for i = 1, 90 do
		keep()
		key(i % 2 == 1, i % 2 == 1 and man(5) or man(5) + V3(2, 0, 0))
		W.Step(DT)
	end
	ok(#got <= 15 * (W.Clock() - from) + 2, "hammering: %d messages in %.1f s", #got, W.Clock() - from)
	-- left alone in the middle of a move; got off
	key(true, man(5))
	steps(W, 0.1)
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 0.3)
	ok(act.Hand == nil and act.King == nil, "left alone: he puts him back, nobody wears a crown")
	pass(0.5)
	key(true, man(6))
	steps(W, 0.1)
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.5)
	ok(act.Hand == nil, "got off: the same")
	steps(W, 8)
	clean(W, "the board")
end

if table.find(WAYS, "MoonWinch") then
	print("the moon")
	local W = world("MoonWinch")
	local t, P, A = W.T, W.T.Item.Act.Pilot, W.T.Item.Act
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	ok(near(M.High(0, 0.7), 0) and near(M.High(0.7, 0.7), 1) and near(M.High(1.4, 0.7), 0), "up, and down again")
	ok(M.OnTop(0.7, 0.7, P) == 1 and M.OnTop(0.7 + P.Gold, 0.7, P) > 0.999 and M.OnTop(0.7 - P.Off, 0.7, P) < 1e-6, "at the top it is right, far from it quite wrong")
	ok(M.OnTop(0.5, 0.7, P) > M.OnTop(0.4, 0.7, P), "nearly is better than not at all")
	ok(#P.Tops == #P.Ups and P.Tops[#P.Tops] > P.Tops[1], "a top and a time for every bounce")

	local list = crowd(W, 16, 1e13, V3(0, 0, -30))
	mount(W, t)
	local got, act = {}, W.Acts:Get(t)
	local show = act.Show
	rawset(act, "Show", function(self, name, ...) table.insert(got, { name, At = W.Clock(), ... }) return show(self, name, ...) end)
	local function all(name) local l = {} for _, e in ipairs(got) do if e[1] == name then table.insert(l, e) end end return l end
	local no = 0
	local function at(x, z) no += 1 send(W, "ManPilot", W.Player, no, x - t.CFrame.X, z - t.CFrame.Z) end
	local function key(down, since) local p = W.Pilots:Of(W.Player) no += 1 send(W, "ManButton", W.Player, down, no, p.X, p.Y, since) end
	local function skill() return W.Pilots:Of(W.Player).Skill end
	local function lost() local s = 0 for _, m in ipairs(list) do s += m.MaxHealth - m.Health end return s end
	-- (waits until it is so long after the top, then slams it and lets it land)
	local way = 0
	local function slam(off, since)
		for _ = 1, 200 do
			if act.Ball and not act.Ball.Slam and W.Clock() >= act.Ball.T0 + act.Ball.Up + off - 0.02 and W.Clock() < act.Ball.T0 + act.Ball.Up + off + 0.1 then break end
			way += 1
			if way % 15 == 0 then at(way % 2 == 0 and 0.4 or 0, -30) end
			W.Step(DT)
		end
		local was = #all("Thud")
		key(true, since and since(act.Ball) or nil)
		W.Step(DT)
		key(false)
		for _ = 1, 30 do if #all("Thud") > was then break end W.Step(DT) end
		return all("Thud")[#all("Thud")]
	end
	steps(W, 0.5)
	ok(#all("Ball") == 0 and act.Ball == nil, "it waits for your hand")
	at(0, -30)
	steps(W, 0.1)
	ok(#all("Ball") == 1 and act.Ball and act.Ball.N == 1, "here it comes")
	-- three at the top: higher each time, then the whole moon
	local before = lost()
	local e = slam(0)
	ok(e and e[5] == 1 and e[4] == 2 and e[3] > 0 and lost() > before, "slammed at the top: right, and the next one goes higher (%s hit, next %s)", tostring(e and e[3]), tostring(e and e[4]))
	ok(act.Ball.Save > 0, "something is put aside (%.2f s)", act.Ball.Save / act._rate)
	local one = skill()
	ok(one > 0, "it counts (%.2f)", one)
	e = slam(0.03)
	ok(e[4] == 3, "and higher (%d)", e[4])
	e = slam(-0.03)
	ok(e[4] == #P.Tops and not e[6], "and now the whole moon (%d)", e[4])
	local save = act.Ball.Save / act._rate
	before = lost()
	e = slam(0)
	ok(e[6] == true and e[4] == 1, "it lands, and begins again with a small one")
	ok(act.Ball.Save == 0 and lost() - before > 0.9 * save * act._rate, "all that was put aside came down with it (%.1f s)", save)
	ok(save <= P.Most + 1e-6, "never more than so much of it")
	ok(act.Ball.T0 - W.Clock() > P.LieBig - 0.2, "it lies there for a moment")
	-- too soon, too late, not at all
	local good = skill()
	e = slam(-P.Off - 0.05)
	ok(e[5] == 0 and e[4] == 1 and e[3] > 0, "much too soon: a pat, it begins again (%s, %s hit)", tostring(e[5]), tostring(e[3]))
	slam(0)
	e = slam(0.13)
	ok(e[5] > 0.5 and e[5] < 1 and e[4] == 2, "a little late: no higher, no lower (%.2f)", e[5])
	local n = #all("Thud")
	before = lost()
	for i = 1, 60 do if i % 10 == 0 then at(i % 20 == 0 and 0.3 or 0, -30) end W.Step(DT) end
	ok(#all("Thud") > n and all("Thud")[n + 1][5] == nil and lost() > before, "nobody slams it: it bounces by itself, and still hits")
	ok(#all("Slam") == 7, "one message for each slam (%d)", #all("Slam"))
	-- what it gets is what it is owed
	ok(W.Pilots:Of(W.Player).Skill <= 1, "never better than that")
	-- a client that says it pressed at the top when it didn't
	act.Ball.N, act.Ball.Up = 1, P.Ups[1]
	e = slam(-P.Off - 0.05, function(B) return B.Up end)
	ok(e[5] < 1, "\"I pressed at the top\", half a second before it: no (%.2f)", e[5])
	e = slam(-0.15, function(B) return B.Up end)
	ok(e[5] == 1, "a slow line: it counts when it was pressed")
	-- hammering it
	table.clear(got)
	local from = W.Clock()
	for i = 1, 60 do
		if i % 10 == 0 then at(i % 20 == 0 and 0.3 or 0, -30) end
		key(i % 2 == 1)
		W.Step(DT)
	end
	ok(#all("Slam") <= (W.Clock() - from) / (P.Slam + P.Lie) + 1, "hammering: once a bounce (%d)", #all("Slam"))
	-- never on the castle
	for _ = 1, 40 do at(0, -1 - 0.1 * (_ % 2)) W.Step(DT) end
	ok(flat3(act.Ball.At - act.Foot) >= P.Near - 1.5, "pointed at its own wall it stays before it (%.1f)", flat3(act.Ball.At - act.Foot))
	act.Ball.N, act.Ball.Up = #P.Tops, P.Ups[#P.Tops]
	for _ = 1, 20 do if act.Ball.Slam then break end at(0, -1 - 0.1 * (_ % 2)) W.Step(DT) end
	ok(flat3(act.Ball.At - act.Foot) >= A.Radius * P.NearBig - 3, "the whole moon a good deal further (%.1f)", flat3(act.Ball.At - act.Foot))
	-- nobody plays any more, and off
	steps(W, W.req("ReplicatedStorage/Shared/Data/Piloting").Idle + 1)
	ok(act.Ball == nil and all("Ball")[1] and all("Ball")[1][2] == nil, "left alone it goes home")
	table.clear(got)
	steps(W, 6)
	ok(#all("Pull") >= 3 and #all("Thud") == 0, "and is pulled down as ever (%d)", #all("Pull"))
	at(0, -30)
	steps(W, 2)
	ok(act.Ball ~= nil, "and you can have it again")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1)
	ok(act.Ball == nil, "got off: it goes home")
	steps(W, 14)
	clean(W, "the moon")
end

-- each way has a brain for the robot and a file for the client
for _, id in ipairs(WAYS) do
	ok(fs.isFile("src/StarterPlayer/StarterPlayerScripts/Controllers/TurretPilots/" .. id .. ".lua"), "%s: no Controllers.TurretPilots.%s", id, id)
end

if table.find(WAYS, "Copycat") then
	print("the copycat")
	-- its shows with what is in them
	local function hear(a)
		local list, show = {}, a.Show
		a.Show = function(self, name, ...)
			table.insert(list, { Name = name, ... })
			return show(self, name, ...)
		end
		return list
	end
	local function last(list, name)
		for i = #list, 1, -1 do if list[i].Name == name then return list[i] end end
		return nil
	end
	-- nobody there to paint: its strokes, pulled by hand
	local W = world("Copycat")
	local t = W.T
	local A, P = t.Item.Act, t.Item.Act.Pilot
	local Motif = W.req("ReplicatedStorage/Shared/Util/Motif")
	local PilotMath = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	mount(W, t)
	local act, n = W.Acts:Get(t), 0
	local list = hear(act)
	local function p() return W.Pilots:Of(W.Player) end
	local function go(x, z) n += 1 send(W, "ManPilot", W.Player, n, x + 0.3 * (n % 2), z) end
	local function button(down, x, z) n += 1 send(W, "ManButton", W.Player, down, n, x, z) end
	local function pull(ax, az, bx, bz)
		button(true, ax, az)
		steps(W, 0.2, function() go(bx, bz) end)
		button(false, bx, bz)
		steps(W, P.Every + 0.1, function() go(bx, bz) end)
	end
	local row = {}
	for i = 1, 16 do row[i] = W.Spawn({ Health = 1e26, Speed = 0.001, At = V3((i - 8.5) * 2.5, 0, -50) }) end
	go(0, -50)
	steps(W, 0.3, function() go(0, -50) end)
	ok(act.ByHand == true and p().Playing, "nobody to paint: the brush is yours")
	pull(-20, -50, 20, -50)
	local a = last(list, "Stroke")
	ok(a and math.abs(a[2].X + 20) < 1 and math.abs(a[3].X - 20) < 1 and math.abs(a[2].Z + 50) < 1, "a stroke from where you pressed to where you let go")
	steps(W, 0.3)
	local hit = 0
	for _, m in ipairs(row) do if m.Health < 1e26 then hit += 1 end end
	ok(hit >= 14, "over all of them (%d)", hit)
	ok(p().Skill > 0.3, "and that counts (%.2f)", p().Skill)
	local skill = p().Skill
	pull(20, -80, 20, -95)
	ok(p().Skill <= skill, "one beside them doesn't (%.2f)", p().Skill)
	pull(0, -50, 0, -50)
	a = last(list, "Stroke")
	ok(a and near((a[3] - a[2]).Magnitude, P.Short, 0.5) and math.abs(a[2].Z - a[3].Z) < 1, "a click lies across the lane, %d studs", P.Short)
	pull(0, -50, 0, -50)
	ok(count(list, "Bucket") == 1, "every fourth is the bucket")
	pull(-60, -50, 60, -50)
	a = last(list, "Stroke")
	ok((a[3] - a[2]).Magnitude < P.Long + 0.5, "never longer than the brush lasts (%.0f)", (a[3] - a[2]).Magnitude)
	-- as fast as one can click: no more strokes for that
	local had = count(list, "Stroke") + count(list, "Bucket")
	for _ = 1, 60 do
		button(true, -20, -50)
		button(false, 20, -50)
		W.Step(DT)
	end
	ok(count(list, "Stroke") + count(list, "Bucket") - had <= 3, "no more than one every %.1f s (%d in 2 s)", P.Every, count(list, "Stroke") + count(list, "Bucket") - had)
	clean(W, "the copycat by hand")

	-- three turrets beside it: you choose, and it stays what you chose
	W = world("Copycat")
	t, n = W.T, 0
	act = W.Acts:Get(t)
	local toast, dice = W.Turret2("GiantToaster", 9), W.Turret2("DiceThrower", 24)
	local human = W.Turret2("HumanCannonball", -12)
	steps(W, 1)
	ok(t.Model:GetAttribute("Copy") == "GiantToaster", "by itself it is its nearest neighbour (%s)", tostring(t.Model:GetAttribute("Copy")))
	crowd(W, 20, 1e26)
	mount(W, t)
	list = hear(act)
	local function at(o) return o.CFrame.X - t.CFrame.X, o.CFrame.Z - t.CFrame.Z end
	local function hover(o, secs) local x, z = at(o) steps(W, secs or 0.3, function() go(x, z) end) end
	hover(dice)
	local e = last(list, "Eye")
	ok(e and math.abs(e[1].X - dice.CFrame.X) < 0.1, "it holds the frame round the one you point at")
	ok(p().Lets == true and not p().As and p().Playing, "and goes on by itself meanwhile")
	hover(human)
	e = last(list, "Eye")
	ok(math.abs(e[1].X - toast.CFrame.X) < 0.1 or math.abs(e[1].X - dice.CFrame.X) < 0.1, "never one that fires its pilot")
	ok(t.Model:GetAttribute("Copy") == "GiantToaster", "looking paints nothing")
	local before = p().Number
	hover(dice)
	button(true, at(dice))
	W.Step(DT)
	ok(t.Model:GetAttribute("Copy") == "DiceThrower" and p().As == act._copy and act._copy.Item.Id == "DiceThrower", "a press: that one (%s)", tostring(t.Model:GetAttribute("Copy")))
	ok(t.Model:GetAttribute("PilotAs") == act._copy.ShowId and (t.Model:GetAttribute("PilotFrom") or 0) > before, "the client is told whom it plays now")
	ok(p().Data == act._copy.A.Pilot, "its own way, its own keys")
	-- what was on its way is meant for the Copycat, not for the dice
	local x0 = p().X
	n += 1
	send(W, "ManPilot", W.Player, n, 55, -55)
	ok(p().X == x0, "a late word of before is not heard")
	n = t.Model:GetAttribute("PilotFrom")
	local copy = act._copy
	steps(W, 2, function() n += 1 send(W, "ManPilot", W.Player, n, 0.5 + 0.2 * (n % 2), 0) end)
	ok(p().Playing and t.Model:GetAttribute("Copy_Piloting") == true and t.Model:GetAttribute("Piloting") == nil, "it is played")
	ok(act._copy == copy, "and stays the same picture")
	-- once back: choose again; a second time: off
	n += 1
	send(W, "ManButton", W.Player, true, n, 0, 0, nil, 0)
	W.Step(DT)
	ok(p().As == nil and t.Model:GetAttribute("PilotAs") == nil and t.Model:GetAttribute("MannedBy") == 1, "back: you choose again, still on it")
	ok(act._copy == copy and p().Data == t.Item.Act.Pilot, "it stays the dice meanwhile")
	n = t.Model:GetAttribute("PilotFrom")
	hover(dice, 1)
	button(true, at(dice))
	W.Step(DT)
	ok(p().As == copy, "the one it is already: at once")
	n = t.Model:GetAttribute("PilotFrom")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 2)
	ok(t.Model:GetAttribute("Copy") == "DiceThrower" and t.Model:GetAttribute("PilotAs") == nil and t.Model:GetAttribute("PilotFrom") == nil, "off: it stays what you chose (%s)", tostring(t.Model:GetAttribute("Copy")))
	-- what it copies goes while you play it: you choose again, and it is its neighbour
	mount(W, t)
	n = 0
	hover(dice, 0.3)
	button(true, at(dice))
	W.Step(DT)
	n = t.Model:GetAttribute("PilotFrom")
	ok(p().As ~= nil, "on it again")
	W.Remove(dice)
	steps(W, 1.5)
	ok(p().As == nil and t.Model:GetAttribute("Copy") == "GiantToaster" and t.Model:GetAttribute("PilotAs") == nil, "the dice are sold: the toaster, and you choose again (%s)", tostring(t.Model:GetAttribute("Copy")))
	W.Remove(toast)
	n = t.Model:GetAttribute("PilotFrom")
	steps(W, 1.5, function() go(0, -40) end)
	ok(act.ByHand == true and t.Model:GetAttribute("Copy") == nil, "only the cannon left: the brush is yours")
	W.Man:Dismount(W.Player, "asked")
	steps(W, 1.5)
	ok(t.Model:GetAttribute("Copy") == "HumanCannonball", "by itself it may be that one")
	clean(W, "the copycat")

	-- whoever it is, however well it is played: its own DPS times the gauge, never more because a strong one stands beside it
	local few = #process.args == 0 and { "TubeMan", "DiceThrower", "BabyVolcano", "GhostTrain" } or nil
	for _, other in ipairs(W.Catalog.Everything) do
		if Motif.Can(other, A) and (not few or table.find(few, other.Id)) then
			W = world("Copycat")
			t = W.T
			local o = W.Turret2(other.Id, 14)
			steps(W, 0.5)
			local dps = t.Item.Stats.Damage * t.Item.Stats.FireRate
			local got, hurt, skills, times = 0, W.Enemy.Damage, 0, 0
			function W.Enemy:Damage(m, amount, source)
				if not source or source.Taker ~= t then return false, 0 end -- (its neighbour's hits hurt nobody here)
				got += amount
				return hurt(self, m, amount, source)
			end
			local r = Robot.On(W, t, "Perfect", { Seed = 4 })
			W.Player:SetAttribute("ManningRange", A.Range)
			local seconds = 24
			local made = 0
			steps(W, seconds, function()
				made += 1
				if made % 5 == 0 then W.Spawn({ Health = dps * 20, Speed = 9, Offset = V3((made * 37 % 21) - 10, 0, 0) }) end
				r.Step(DT)
				local a = W.Acts:Get(t)
				-- (the seconds it is paid for: also those when everybody in its reach lies in the bin or hangs in its hand)
				if #(a._copy or a)._list > 0 then skills, times = skills + PilotMath.Buff(p().Skill), times + 1 end
			end)
			W.Enemy.Damage = hurt
			local gauge = skills / math.max(times, 1)
			local share = got / dps / (times * DT + W.req("ReplicatedStorage/Shared/Data/TurretActRules").PlacedPurse) -- (and what a turret has just after it is placed)
			ok(p().As and t.Model:GetAttribute("Copy") == other.Id, "%s: it is played as that (%s)", other.Id, tostring(t.Model:GetAttribute("Copy")))
			ok(gauge > 1.55, "%s: and played well (gauge %.2fx)", other.Id, gauge)
			ok(share > 0.75, "%s: it pays (%.2f of its own DPS)", other.Id, share)
			-- (what hits so many at once that it is paid more than its card for it, piloted or not, Act.Pilot.Crowd: so much more here as well)
			local most = gauge * math.max(other.Act.Pilot.Crowd, 1.12)
			ok(share <= most, "%s: never more than its own DPS times the gauge (%.2f, gauge %.2fx, at most %.2f)", other.Id, share, gauge, most)
			print(("    as %s: gauge %.2fx, %.2f of its own DPS"):format(other.Id, gauge, share))
			r.Off()
			steps(W, 1)
			clean(W, "the copycat as " .. other.Id)
		end
	end
end

if table.find(WAYS, "FlyingSaucer") then
	print("the saucer")
	local W = world("FlyingSaucer")
	local t = W.T
	local A, P = t.Item.Act, t.Item.Act.Pilot
	local Flight = W.req("ReplicatedStorage/Shared/Util/SaucerFlight")
	local Way = W.req("ServerScriptService/Services/Acts/FlyingSaucer").Pilot
	mount(W, t)
	local list = shown(W)
	local act, n, press = W.Acts:Get(t), 0, 0
	local function go(x, z) n += 1 send(W, "ManPilot", W.Player, n, x + 0.3 * (n % 2), z) end
	local function button(down, x, z)
		press += 1
		send(W, "ManButton", W.Player, down, press, x, z)
	end
	go(0, -50)
	W.Step(DT)
	local F = act.Fly
	ok(F ~= nil and count(list, "Steer") == 1, "out it comes, yours")
	-- it comes after your hand, late, as Util.SaucerFlight says (the client flies the same way), and swings past
	local own, past = { X = F.X, Z = F.Z, VX = F.VX, VZ = F.VZ }, 0
	steps(W, 3, function()
		go(0, -70)
		past = math.min(past, F.Z)
	end)
	ok(math.abs(F.Z + 70) < 3, "to your hand (%.1f)", F.Z)
	ok(past < -70.3, "and a bit past it on the way (%.1f)", past)
	for _ = 1, 60 do Flight.Fly(own, 40, -40, 1 / 60, P) end
	local two = { X = act.Foot.X, Z = own.Z, VX = 0, VZ = 0 }
	Flight.Fly(two, 40, -40, 0.5, P)
	local three = { X = act.Foot.X, Z = own.Z, VX = 0, VZ = 0 }
	for _ = 1, 30 do Flight.Fly(three, 40, -40, 1 / 60, P) end
	ok(near(two.X, three.X, 0.05) and near(two.Z, three.Z, 0.05), "the same however many steps it takes")
	-- the beam: up to Act.Lift of them, the cow, never a boss
	local function stand(x, z) F.X, F.Z, F.VX, F.VZ = x, z, 0, 0 end
	local function cow(x, z) F.Cow.Mode, F.Cow.X, F.Cow.Z, F.Cow.Since = "Grass", x, z, W.Clock() end
	local at = V3(0, 0, -60)
	local many = crowd(W, 14, 1e13, at)
	local boss = W.Spawn({ Health = 1e16, Speed = 0.001, At = at + V3(4, 0, 2), Boss = true })
	local was = boss.Position
	stand(0, -60)
	cow(5, -60)
	button(true, 0, -60)
	steps(W, 1, function() go(0, -60) end)
	local up = 0
	for _, m in ipairs(many) do if m.Gone then up += 1 end end
	ok(up == A.Lift and #F.List == A.Lift, "%d of them under it (at most %d)", up, A.Lift)
	ok(F.Cow.Mode == "Up" and count(list, "CowUp") == 1, "and the cow")
	ok(not boss.Gone and (boss.Position - was).Magnitude < 1, "but never a boss")
	-- let go at full speed: they land on ahead and slide on through those who stand there
	local row = {}
	for i = 1, 16 do row[i] = W.Spawn({ Health = 1e13, Speed = 0.001, At = V3((i - 8) * 2.2, 0, -84) }) end
	F.X, F.Z, F.VX, F.VZ = -40, -84, 50, 0
	local before = {}
	for i, m in ipairs(row) do before[i] = m.Health end
	local mid, stop = Way.Lands(act, F)
	ok(mid.X > F.X + 15 and stop.X > mid.X + 15, "it would land ahead (%.0f) and slide on (%.0f)", mid.X - F.X, stop.X - mid.X)
	local skill = W.Pilots:Of(W.Player).Skill
	button(false, 0, -84)
	W.Step(DT)
	ok(count(list, "Drop") == 1 and #F.List == 0, "let go: they fall")
	steps(W, P.Fall + P.Slide + 0.1, function() go(0, -84) end)
	local hit = 0
	for i, m in ipairs(row) do if m.Health < before[i] then hit += 1 end end
	ok(count(list, "Bomb") == 1 and hit >= 8, "the cow goes through them: %d of 16", hit)
	ok(W.Pilots:Of(W.Player).Skill > skill + 0.15, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	local still = 0
	for _, m in ipairs(many) do if m.Gone then still += 1 end end
	ok(still == 0, "everybody is down again (%d not)", still)
	ok(F.Cow.Mode == "Grass" and math.abs(F.Cow.X - stop.X) < 3, "the cow gets up where she stopped")
	steps(W, P.Graze + 6, function() go(-40, -60) end)
	local far = math.sqrt((F.Cow.X - F.X) ^ 2 + (F.Cow.Z - F.Z) ^ 2)
	ok(far < P.CowNear + 2, "and comes trotting after it (%.0f studs from it)", far)
	-- held too long: they slip out, one way or another everybody comes down
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	steps(W, 3.2, function() go(0, -60) end)
	local five = crowd(W, 5, 1e13, at)
	stand(0, -60)
	button(true, 0, -60)
	local most, all, away = 0, 0, 0
	steps(W, 20, function()
		go(0, -60)
		F.VX, F.VZ = 0, 0
		for i, m in ipairs(five) do
			all += DT
			if m.Gone then away += DT else m.Position = at + V3(i - 3, m.Position.Y, 0) end
			most = math.max(most, m.Gone and 1 or 0)
		end
	end)
	ok(count(list, "Slip") > 0, "held for too long they slip out")
	ok(most > 0 and away / all < 0.45, "and it can't keep the same five: %.0f%% of 20 s with the beam on them (their Grit: 3 s, and 0.3 more a second)", 100 * away / all)
	button(false, 0, -60)
	steps(W, 1, function() go(0, -60) end)
	-- off while they hang there: down they come, and it goes on by itself; then home
	steps(W, 4, function() go(0, -60) end)
	stand(0, -60)
	button(true, 0, -60)
	steps(W, 0.5, function() go(0, -60) end)
	W.Man:Dismount(W.Player, "asked")
	steps(W, P.Fall + 0.3)
	local left = 0
	for _, m in ipairs(five) do if m.Gone then left += 1 end end
	ok(act.Fly == nil and count(list, "Leave") >= 1, "off: it does as it likes again")
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	steps(W, A.Stay + A.Out + 2)
	ok(t.Model:GetAttribute("Act_Away") ~= true, "and home when nobody is there")
	-- however it flies, nothing it throws lies on the castle
	local on = 0
	for i = 1, 400 do
		local a = i * 0.7
		local p, q = Way.Lands(act, { X = (i * 37 % 120) - 60, Z = (i * 53 % 110) - 55, VX = math.cos(a) * P.Speed, VZ = math.sin(a) * P.Speed })
		for _, e in ipairs({ p, q }) do if math.abs(e.X) < 29.5 and math.abs(e.Z) < 4.5 then on += 1 end end
	end
	ok(on == 0, "never on the castle (%d)", on)
	clean(W, "the saucer")
end

if table.find(WAYS, "LandWhale") then
	print("the whale under the lane")
	local W = world("LandWhale")
	local t = W.T
	local A, P = t.Item.Act, t.Item.Act.Pilot
	local Way = W.req("ServerScriptService/Services/Acts/LandWhale").Pilot
	mount(W, t)
	local list = shown(W)
	local act, n, press = W.Acts:Get(t), 0, 0
	local function look(yaw) n += 1 send(W, "ManPilot", W.Player, n, yaw + 0.02 * (n % 2), 0) end
	local function tap(yaw, since)
		press += 1
		send(W, "ManButton", W.Player, true, press, yaw, 0, since)
		send(W, "ManButton", W.Player, false, press, yaw, 0, 0.05)
	end
	look(0)
	W.Step(DT)
	look(0)
	steps(W, 0.5, function() look(0) end)
	local D = act.Dive
	ok(D and D.On and count(list, "Steer") == 1, "under the lane it goes")
	-- it never stops, and goes round where you look
	local wasX, wasZ, slow, fast = D.X, D.Z, math.huge, 0
	for i = 1, 30 do
		look(0.6)
		W.Step(DT)
		local v = math.sqrt((D.X - wasX) ^ 2 + (D.Z - wasZ) ^ 2) / DT
		wasX, wasZ, slow, fast = D.X, D.Z, math.min(slow, v), math.max(fast, v)
	end
	ok(slow > P.Speed * 0.9 and fast < P.Speed * 1.1, "always as fast (%.0f to %.0f)", slow, fast)
	ok(near(D.Yaw, 0.6, 0.15), "round to where you look (%.2f)", D.Yaw)
	-- a tap: out it comes, with who stood there; a boss stays where it is
	local function put(yaw) D.X, D.Z, D.Yaw, D.Since = 0, -30, yaw, W.Clock() - 1 end
	put(0)
	local hole = V3(0, 0, -30 - P.Run - P.Speed * 0.03)
	local small = crowd(W, 3, 1e12, hole)
	for i, m in ipairs(small) do m.Position = hole + V3(i - 2, 0, 0) end
	local boss = W.Spawn({ Health = 1e15, Speed = 0.001, At = hole + V3(3, 0, 0), Boss = true })
	ok(boss.Data.IsBoss == true, "(a boss)")
	local at = boss.Position
	tap(0)
	steps(W, P.Under + 0.1, function() look(0) end)
	ok(D.L ~= nil and count(list, "Leap") == 1, "a tap: out of the ground")
	ok(count(list, "Gulp") == 1, "with a mouthful")
	ok((boss.Position - at).Magnitude < 1, "but never a boss")
	-- and another: down on the crowd, where its shadow is
	local fallers = crowd(W, 16, 1e12, D.L.Lands[1] + D.L.Lands[3] - D.L.Lands[2])
	local before = {}
	for i, m in ipairs(fallers) do before[i] = m.Health end
	local skill = W.Pilots:Of(W.Player).Skill
	steps(W, P.Soonest, function() look(0) end)
	tap(0, W.Clock() - D.L.T0)
	local flopped, lies
	steps(W, P.Drop + 0.25, function()
		if D.L and D.L.Up and not flopped then flopped, lies = true, D.L.Mid end
	end)
	local hit = 0
	for i, m in ipairs(fallers) do if m.Health < before[i] then hit += 1 end end
	ok(flopped and count(list, "Flop") == 1, "another tap: down it comes")
	ok(hit >= 12, "on %d of the 16", hit)
	ok(W.Pilots:Of(W.Player).Skill > skill + 0.3, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	steps(W, P.Lie + 0.1, function() look(0) end)
	ok(D.L == nil and act.Dive == D, "and under it is again")
	-- no tap: it needs air after a while, and comes up by itself
	local leaps = count(list, "Leap")
	steps(W, P.Breath + P.Under + 0.2, function() look(0) end)
	ok(count(list, "Leap") == leaps + 1, "out for air by itself after %.1f s", P.Breath)
	-- off in the middle of a jump: it ends it, and goes on by itself
	W.Man:Dismount(W.Player, "asked")
	steps(W, P.Air + P.Lie + 1)
	ok(act.Dive == nil, "off in mid-air: it lands, and then it does as it likes")
	for _, m in pairs(W.Enemy:GetEnemies()) do W.Enemy:Despawn(m) end
	steps(W, A.Stay + A.Out + 2)
	ok(t.Model:GetAttribute("Act_Away") ~= true, "and home to its tub when nobody is there")
	-- wherever it jumps, it never lies on the castle
	local on, lost = 0, 0
	for i = 1, 400 do
		local x, z, yaw = (i * 37 % 120) - 60, (i * 53 % 110) - 55, i * 0.7
		if math.abs(x) > 33 or math.abs(z) > 8 then
			local d = V3(-math.sin(yaw), 0, -math.cos(yaw))
			for _, mid in ipairs(Way.Lands(act, x, z, yaw)) do
				for k = -4, 4 do
					local q = mid + d * (A.Long / 2 - 1) * (k / 4)
					if math.abs(q.X) < 29.5 and math.abs(q.Z) < 4.5 then on += 1 break end
				end
				if math.sqrt((mid.X - x) ^ 2 + (mid.Z - z) ^ 2) > 110 then lost += 1 end
			end
		end
	end
	ok(on == 0, "never on the castle (%d)", on)
	ok(lost == 0, "nor far off from where it jumped (%d)", lost)
	-- the same five swallowed again and again: their Grit runs out, it can't keep them
	mount(W, t)
	steps(W, 0.5, function() look(0) end)
	D = act.Dive
	local five = crowd(W, 5, 1e12, hole)
	local away, all = 0, 0
	for _ = 1, 12 do
		put(0)
		D.L = nil
		tap(0)
		steps(W, P.Under + 2.2, function()
			look(0)
			for i, m in ipairs(five) do
				all += DT
				if m.Gone or m.Taken or m.Away then away += DT elseif m.Position.Y < 1 then m.Position = hole + V3(i - 3, 0, 0) end
			end
		end)
	end
	ok(away > 0 and away / all < 0.35, "the same five, swallowed again and again: away %.0f%% of the time", 100 * away / all)
	clean(W, "the whale")
end

if table.find(WAYS, "StarBear") then
	print("the night sky")
	local W = world("StarBear")
	local t = W.T
	local P = t.Item.Act.Pilot
	local Turn = W.req("ReplicatedStorage/Shared/Util/StarTurn")
	mount(W, t)
	local list = shown(W)
	local act, n, press = W.Acts:Get(t), 0, 0
	local function look(u, v) n += 1 send(W, "ManPilot", W.Player, n, u * Turn.Stud, -v * Turn.Stud) end
	local function tap(u, v)
		press += 1
		send(W, "ManButton", W.Player, true, press, u * Turn.Stud, -v * Turn.Stud)
		send(W, "ManButton", W.Player, false, press, u * Turn.Stud, -v * Turn.Stud, 0.05)
		W.Step(DT)
	end
	local people = crowd(W, 14, 1e15, V3(0, 0, -45))
	steps(W, 4) -- (they make room for each other first)
	local where = {}
	for i, m in ipairs(people) do where[i] = m.Position end
	look(0, 0)
	W.Step(DT)
	look(1, 0)
	W.Step(DT)
	local S = act.Sky
	ok(S ~= nil and count(list, "Sky") == 1, "a sky comes up")
	tap(1, 0)
	ok(count(list, "Bear") == 0, "no bear before it is there")
	steps(W, P.First, function() look(1, 0) end)
	-- turned to the right side: every star falls into its place once, and one comes down for each of them
	ok(count(list, "Stars") == 0 or S.Best < Turn.Count, "a heap of stars (%d sit)", S.Best)
	steps(W, 1, function() look(S.U, S.V) end)
	ok(S.Best == Turn.Count, "turned to the right side all of them sit (%d)", S.Best)
	ok(count(list, "Stars") >= 1 and count(list, "Stars") <= 5, "and stars come down, not one message each (%d)", count(list, "Stars"))
	local skill = W.Pilots:Of(W.Player).Skill
	tap(S.U, S.V)
	ok(near(act.Walks.Size, P.Large, 0.01), "BEAR! As big as it gets (%.2f)", act.Walks.Size)
	ok(W.Pilots:Of(W.Player).Skill > skill + 0.3, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	local before = {}
	for i, m in ipairs(people) do before[i] = m.Health end
	steps(W, P.Come + 0.1, function() look(S.U, S.V) end)
	local hit = 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
	ok(count(list, "Landed") == 1 and hit >= 10, "on %d of the 14", hit)
	-- three in a row: the Great Bear; then it starts again
	local function good()
		steps(W, P.Next + 0.3, function() look(0, 0) end)
		S = act.Sky
		look(S.U, S.V)
		W.Step(DT)
		tap(S.U, S.V)
	end
	good()
	ok(near(act.Walks.Size, P.Large, 0.01) and act.Good == 2, "the second one")
	good()
	ok(near(act.Walks.Size, P.Great, 0.01) and act.Good == 0, "the third one is the Great Bear (%.2f)", act.Walks.Size)
	-- pressed in a heap: a small bear with something wrong about it, and it still does its work
	steps(W, P.Next + 0.3, function() look(0, 0) end)
	S = act.Sky
	local u, v = S.U > 0 and S.U - 40 or S.U + 40, S.V
	for i, m in ipairs(people) do before[i] = m.Health end
	tap(u, v)
	ok(near(act.Walks.Size, P.Small, 0.01), "in a heap: a little one (%.2f)", act.Walks.Size)
	steps(W, P.Come + 0.1, function() look(u, v) end)
	hit = 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
	ok(hit >= 1, "but it does land on somebody (%d)", hit)
	-- the next sky is always somewhere else, and within reach of your hand
	local least, most = math.huge, 0
	local x, y = 0, 0
	for i = 1, 300 do
		local s = Turn.Next(x, y, i * 1.7, P.Far[1] + (P.Far[2] - P.Far[1]) * (i * 0.618 % 1), P.Most)
		least = math.min(least, select(3, Turn.Off(x, y, s)))
		most = math.max(most, math.sqrt(s.U ^ 2 + s.V ^ 2))
		x, y = s.U * Turn.Stud, -s.V * Turn.Stud
	end
	ok(least > P.Lost and most <= math.min(P.Most, P.Hand) + 1e-6, "every sky has to be turned (%.0f degrees at least, %.0f from the middle at most)", least, most)
	local moved = 0
	for i, m in ipairs(people) do moved = math.max(moved, flat3(m.Position - where[i])) end
	ok(moved < 2, "it holds and moves nobody (%.1f studs)", moved)
	-- off while the bear is out
	W.Man:Dismount(W.Player, "asked")
	steps(W, 0.2)
	ok(act.Sky == nil and act.Walks == nil and count(list, "Dawn") == 1, "off: the sky goes down, and the bear with it")
	steps(W, 4)
	clean(W, "the night sky")
end

if table.find(WAYS, "TheCursor") then
	print("your own mouse")
	local W = world("TheCursor")
	local t = W.T
	local A, P = t.Item.Act, t.Item.Act.Pilot
	local Box = W.req("ReplicatedStorage/Shared/Util/CursorBox")
	mount(W, t)
	local list = shown(W)
	local act, n, press = W.Acts:Get(t), 0, 0
	local hx, hz = 0, -40
	local function hand(x, z) hx, hz = x, z n += 1 send(W, "ManPilot", W.Player, n, x - act.Foot.X + 0.3 * (n % 2), z - act.Foot.Z) end -- (it has to move, or the mouse has it again)
	local function button(down)
		if down then press += 1 end
		send(W, "ManButton", W.Player, down, press, hx - act.Foot.X, hz - act.Foot.Z, not down and 0.3 or nil)
		W.Step(DT)
	end
	local function drag(x, z, w, d) -- (round x, z)
		hand(x - w / 2, z + d / 2)
		W.Step(DT)
		button(true)
		hand(x + w / 2, z - d / 2)
		steps(W, 0.2, function() hand(hx, hz) end)
		button(false)
	end
	local function put(m, i) m.Ground = V3((i % 4) * 3 - 4, 0, -45 - (i % 3) * 3) m.Position = m.Ground + V3(0, 2, 0) end
	hand(0, -40)
	steps(W, 0.5, function() hand(0, -40) end)
	local H = act.Hand
	ok(H ~= nil and count(list, "Mine") == 1, "the mouse is yours")
	local people = crowd(W, 12, 1e18, V3(0, 0, -45))
	crowd(W, 3, 1e18, V3(50, 0, -45)) -- (out of the way)
	steps(W, 0.3, function() hand(0, -40) end)
	-- the box holds who stands in it, nobody else
	local seen = act:Seen()
	local b = Box.Of(V3(-9, 0, -36), V3(9, 0, -54), V3(0, 0, -1), A)
	local inside = Box.In(seen, b)
	ok(#inside == 12, "a box round them: %d of them in it", #inside)
	ok(Box.Of(V3(0, 0, 0), V3(500, 0, -500), V3(0, 0, -1), A).W == A.Wide and Box.Of(V3(0, 0, 0), V3(500, 0, -500), V3(0, 0, -1), A).D == A.Deep, "never bigger than the turret's own")
	-- only a click: nothing
	drag(0, -45, 1, 1)
	ok(H.Load == nil and count(list, "Grab") == 0, "a click does nothing")
	local before = {}
	for i, m in ipairs(people) do before[i] = m.Health end
	local skill = W.Pilots:Of(W.Player).Skill
	drag(0, -45, 18, 18)
	local L = H.Load
	ok(L ~= nil and count(list, "Grab") == 1, "let go, and they hang there")
	ok(L and #L.List >= 6 and #L.List <= A.Files, "%d of them, never more than %d", L and #L.List or 0, A.Files)
	local hit = 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
	ok(hit == 12, "the box hits all 12 (%d)", hit)
	local sk1 = W.Pilots:Of(W.Player).Skill
	ok(sk1 > skill, "that counts (%.2f)", sk1)
	-- over the bin: in they go, and they come out beside it
	ok(W.Acts:Get(t) == act and flat3(L.Bin - V3(0, 0, -45)) < 45, "the bin stands beside them (%.0f studs)", flat3(L.Bin - V3(0, 0, -45)))
	local models = {}
	for i, e in ipairs(L.List) do models[i] = e.M end
	hand(L.Bin.X, L.Bin.Z)
	W.Step(DT)
	W.Step(DT)
	ok(count(list, "Dunk") == 1 and H.Load == nil, "over the bin: in they go")
	ok(W.Pilots:Of(W.Player).Skill > sk1, "and that is the better half of it (%.2f)", W.Pilots:Of(W.Player).Skill)
	steps(W, P.Slam + P.Burp + 0.2, function() hand(hx, hz) end)
	local back = 0
	for _, m in ipairs(models) do if not m.Gone and m.Health > 0 and flat3(m.Position - L.Bin) < A.Out + 4 then back += 1 end end
	ok(back == #models, "they climb out again beside it (%d of %d)", back, #models)
	-- held too long: they slip off
	for i, m in ipairs(people) do put(m, i) end
	steps(W, 20, function() hand(0, -40) end) -- (their Grit comes back)
	local slips = count(list, "Slip")
	drag(0, -48, 18, 18)
	steps(W, P.Carry + P.Fall + 0.3, function() hand(0, -60) end)
	ok(count(list, "Slip") > slips and H.Load == nil, "too slow: they slip off")
	local gone = 0
	for _, m in ipairs(people) do if m.Gone then gone += 1 end end
	ok(gone == 0, "and nobody hangs there any more (%d)", gone)
	-- a boss never comes along
	local boss = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3(-50, 0, -50), Boss = true })
	local at = boss.Position
	drag(-50, -50, 16, 16)
	ok(H.Load == nil and count(list, "Busy") == 1, "a boss: FILE IN USE")
	steps(W, 1, function() hand(-20, -50) end)
	ok(flat3(boss.Position - at) < 1, "and it stays where it is")
	-- three good ones, and the next one is the blue screen
	H.Row = P.Row
	local blue = count(list, "Blue")
	for i, m in ipairs(people) do put(m, i) before[i] = m.Health end
	hand(0, -48)
	steps(W, 0.3, function() hand(0, -48) end)
	drag(0, -48, 20, 18)
	ok(count(list, "Blue") == blue + 1 and H.Load == nil, "after three good ones the computer has had enough")
	button(true)
	ok(H.Box == nil, "and hears nobody while it falls")
	button(false)
	steps(W, P.Crash + 0.1, function() hand(hx, hz) end)
	hit = 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
	ok(count(list, "Fatal") == 1 and hit == 12 and H.Row == 0, "FATAL ERROR, on all 12 (%d)", hit)
	-- the same ones again and again: their Grit runs out
	local away, all = 0, 0
	for _ = 1, 10 do
		H.Row = 0
		drag(0, -48, 18, 18)
		steps(W, 2.6, function()
			hand(0, -60)
			for i, m in ipairs(people) do
				all += DT
				if m.Gone then away += DT else put(m, i) end
			end
		end)
	end
	ok(away > 0 and away / all < 0.35, "the same ones, picked up again and again: away %.0f%% of the time", 100 * away / all)
	-- off while they hang there
	steps(W, 20, function() hand(0, -40) end)
	H.Row = 0
	drag(0, -48, 18, 18)
	ok(H.Load ~= nil, "(they hang there)")
	W.Man:Dismount(W.Player, "asked")
	steps(W, P.Fall + 0.2)
	gone = 0
	for _, m in ipairs(people) do if m.Gone then gone += 1 end end
	ok(act.Hand == nil and gone == 0, "off: they come down first (%d still gone)", gone)
	steps(W, 3)
	clean(W, "the mouse")
end

if table.find(WAYS, "PocketBlackHole") then
	print("a slingshot round a black hole")
	local W = world("PocketBlackHole")
	local t = W.T
	local A, P = t.Item.Act, t.Item.Act.Pilot
	local Orbit = W.req("ReplicatedStorage/Shared/Util/StarOrbit")
	local people = crowd(W, 14, 1e18, V3(0, 0, -50))
	mount(W, t)
	local list = shown(W)
	local act, n, press = W.Acts:Get(t), 0, 0
	local hx, hz = 0, 0
	local function hand(x, z) hx, hz = x, z n += 1 send(W, "ManPilot", W.Player, n, x + 0.3 * (n % 2), z) end
	local function button(down)
		if down then press += 1 end
		send(W, "ManButton", W.Player, down, press, hx, hz, not down and 0.5 or nil)
		W.Step(DT)
	end
	local function ready() -- (until the next star lies there)
		for _ = 1, 400 do
			if act.Sling and W.Clock() >= act.Sling.Up then return act.Sling end
			hand(0, 0)
			W.Step(DT)
		end
		return nil
	end
	local function shoot(x, z)
		hand(0, 0)
		button(true)
		hand(x, z)
		W.Step(DT)
		hx, hz = x, z
		button(false)
	end
	local S = ready()
	ok(S ~= nil and count(list, "Sling") == 1, "a star lies beside the hole")
	ok(S and near(flat3(S.From - S.Hole), P.Rest, 1), "%.0f studs from it", S and flat3(S.From - S.Hole) or 0)
	shoot(0.5, 0.5)
	ok(act.Star == nil and act.Sling == S, "hardly pulled: it stays where it is")
	-- the best way there is: round it goes, hits them, falls in, and they are burped out
	local most, bx, bz = Orbit.Best(act:Seen(), S, P)
	ok(most >= 8, "there is a way through %d of the 14", most)
	local before = {}
	for i, m in ipairs(people) do before[i] = m.Health end
	shoot(bx, bz)
	local F = act.Star
	ok(F ~= nil and F.How == "In" and F.Hits >= most - 2, "off it goes, for %d of them", F and F.Hits or 0)
	local t0 = W.Clock()
	steps(W, #F.Way * Orbit.Every + 0.1, function() hand(0, 0) end)
	ok(count(list, "Gulp") == 1, "and in, after %.1f s", W.Clock() - t0)
	local hit, gone = 0, 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end if m.Gone then gone += 1 end end
	ok(hit >= F.Hits - 1, "it went through %d", hit)
	ok(gone >= 1 and gone <= A.Files[2], "%d are slurped up with it", gone)
	ok(W.Pilots:Of(W.Player).Skill > 0.4, "and that counts (%.2f)", W.Pilots:Of(W.Player).Skill)
	steps(W, P.Eat + P.Quiet + A.Out + 0.2, function() hand(0, 0) end)
	gone = 0
	for _, m in ipairs(people) do if m.Gone then gone += 1 end end
	ok(count(list, "Belch") == 1 and gone == 0, "burped out again, all of them (%d)", gone)
	-- straight in; far too hard: never for nothing
	local function find(how)
		for i = 0, 71 do
			for _, k in ipairs({ 1, 0.8, 0.6, 0.4 }) do
				local a = i * math.pi / 36
				local x, z = math.cos(a) * P.Pull * k, math.sin(a) * P.Pull * k
				if select(2, Orbit.Way(act.Sling, x, z, P)) == how then return x, z end
			end
		end
		return nil
	end
	S = ready()
	local x, z = find("Eaten")
	ok(x ~= nil, "(there is a way straight in)")
	if x then
		shoot(x, z)
		steps(W, 1.2, function() hand(0, 0) end)
		ok(count(list, "Gulp") == 2 and act.Meals == 1, "straight in: it eats it, and that is no good one")
	end
	S = ready()
	x, z = find("Off")
	ok(x ~= nil, "(and one that flies off)")
	if x then
		for i, m in ipairs(people) do before[i] = m.Health end
		shoot(x, z)
		steps(W, P.Most + P.Meteor + 0.2, function() hand(0, 0) end)
		hit = 0
		for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
		ok(count(list, "Away") == 1 and count(list, "Star") == 1 and hit >= 5, "too hard: it comes back down on %d of them", hit)
	end
	-- nobody lets go: it goes by itself
	S = ready()
	hand(0, 0)
	button(true)
	_, bx, bz = Orbit.Best(act:Seen(), S, P)
	steps(W, P.Hold + 0.2, function() hand(bx, bz) end)
	ok(act.Sling ~= S, "after %.0f s the elastic lets go by itself", P.Hold)
	button(false)
	-- three good ones: the Big Bang
	S = ready()
	act.Meals = P.Row - 1
	for i, m in ipairs(people) do before[i] = m.Health end
	_, bx, bz = Orbit.Best(act:Seen(), S, P)
	shoot(bx, bz)
	steps(W, #act.Star.Way * Orbit.Every + P.Swell + 0.2, function() hand(0, 0) end)
	hit = 0
	for i, m in ipairs(people) do if m.Health < before[i] then hit += 1 end end
	ok(count(list, "Swell") == 1 and count(list, "Bang") == 1 and act.Meals == 0, "the third good one is too much for it")
	ok(hit >= 13, "the Big Bang hits hardly fewer than all of them (%d of 14)", hit)
	-- a boss is never swallowed, and the same few can't be kept
	for _, m in ipairs(people) do W.Enemy:Despawn(m) end
	local boss = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3(0, 0, -50), Boss = true })
	local five = crowd(W, 5, 1e18, V3(0, 0, -50))
	local away, all, at = 0, 0, boss.Position
	for _ = 1, 12 do
		S = ready()
		_, bx, bz = Orbit.Best(act:Seen(), S, P)
		shoot(bx, bz)
		steps(W, 3, function()
			hand(0, 0)
			for i, m in ipairs(five) do
				all += DT
				if m.Gone then away += DT else m.Ground = V3(i * 2 - 6, 0, -50) m.Position = m.Ground + V3(0, 2, 0) end
			end
		end)
	end
	ok(not boss.Gone and flat3(boss.Position - at) < 1, "a boss is never swallowed")
	ok(away > 0 and away / all < 0.35, "the same five, slurped up again and again: away %.0f%% of the time", 100 * away / all)
	-- the star always lies where there is room for it, wherever they stand
	local wall, n2 = 0, 0
	local Aim = W.req("ReplicatedStorage/Shared/Util/ActAim")
	for _, m in ipairs(five) do W.Enemy:Despawn(m) end
	W.Enemy:Despawn(boss)
	for i = 1, 24 do
		local a = i * math.pi / 12
		local m = W.Spawn({ Health = 1e18, Speed = 0.001, At = V3(math.cos(a) * 42, 0, math.sin(a) * 30) })
		act.Was, act.Sling, act.Star, act.Next = nil, nil, nil, 0
		W.Step(DT)
		S = act.Sling
		if S then
			n2 += 1
			if Aim.Wall(act, S.From) < 5 or Aim.Wall(act, S.Hole) < 8 then wall += 1 end
		end
		W.Enemy:Despawn(m)
		W.Step(DT)
	end
	ok(n2 == 24 and wall == 0, "the star and the hole never lie in the wall (%d of %d)", wall, n2)
	-- off while it flies
	crowd(W, 8, 1e18, V3(0, 0, -50))
	act.Was, act.Sling, act.Star, act.Next = nil, nil, nil, 0
	S = ready()
	_, bx, bz = Orbit.Best(act:Seen(), S, P)
	shoot(bx, bz)
	steps(W, 0.4, function() hand(0, 0) end)
	W.Man:Dismount(W.Player, "asked")
	W.Step(DT)
	ok(act.Star == nil and act.Sling == nil and count(list, "Pack") == 1, "off while it flies: back into the pocket")
	steps(W, 8)
	-- and on again while it eats by itself: who is in it comes out
	mount(W, t)
	steps(W, 1.6)
	gone = 0
	for _, m in pairs(W.Enemy:GetEnemies()) do if m.Gone then gone += 1 end end
	ok(gone == 0, "on again while it eats: nobody stays in it (%d)", gone)
	clean(W, "the black hole")
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed > 0 and 1 or 0)
