-- The Hungry Chest (Shared.Turrets.HungryChest): throws gold at the thickest crowd; every monster near it goes for it (t:Tempt). Then
-- the jaws: a bite for all round it (t:Share), and up to Swallow of them are gone for a moment (t:Take), are chewed and come out
-- again where they stood, if they live. Each that dies pays extra Coins (t:Coins).
-- Shows: Bait(where, seconds in the air, seconds it lies there, how wide the jaws are); Snap(where, how wide, those it swallowed,
--   where each comes out, seconds till then, monsters bitten); Burp(how many died, how many Coins they left).
--   Piloted: Maw(where the mouth lies in the lane, the way it looks (radians)): it comes up there and stays, Maw() = gone; Coin(where, seconds
--   in the air, how many lie there now); Snap and Burp as well.
local Shared = game:GetService("ReplicatedStorage").Shared
local Util = Shared.Util
local Piloting = require(Shared.Data.Piloting)
local ActAim = require(Util.ActAim)
local PilotMath = require(Util.PilotMath)
local PilotTricks = require(Util.PilotTricks)
local HungryChest = {}

-- One bite round `at`, paid from the shot. spit(m, i) -> where it wants to spit that one out (nil: where it stood). -> monsters bitten
local function snap(t, at, shot, spit): number
	local A = t.A
	local list = t:Near(at, A.Bite)
	local n, dead = t:Share(list, shot.Total * A.Snap, { Shot = shot, Kind = "Bite", From = at })
	table.sort(list, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	local inside, lands, secs = {}, {}, A.Chew
	for _, m in ipairs(list) do
		if #inside >= A.Swallow then break end
		if m.Health > 0 and not m.Gone and not m.Data.IsBoss and m.Radius <= A.Gulp then
			local s, land = t:Take(m, "Eaten", A.Chew, spit and { To = spit(m, #inside + 1), Over = true, Arc = 6 } or nil)
			if s > 0 then
				table.insert(inside, m)
				table.insert(lands, land)
				secs = math.min(secs, s)
			end
		end
	end
	t:Show("Snap", at, A.Bite, inside, lands, secs, n)
	local function burp()
		t:Done(shot)
		if dead > 0 then t:Show("Burp", dead, t:Coins(dead * A.Gold, at)) end
	end
	-- (nobody fitted: a second bite for those too big or too stubborn)
	local chew = #inside > 0 and inside or list
	if #chew == 0 then burp() return n end
	for bite = 1, 2 do
		t:Later(secs * (0.3 + 0.3 * (bite - 1)), function()
			local each = shot.Left / #chew / (3 - bite)
			for _, m in ipairs(chew) do
				if m.Health > 0 then
					local _, killed = t:Hurt(m, each, { Shot = shot, Kind = "Bite", From = at })
					if killed then dead += 1 end
				end
			end
			if bite == 2 then burp() end
		end)
	end
	return n
end

function HungryChest.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Bite)
	if not aim then return nil end
	t:Aim(aim)
	if m then aim = ActAim.Crowd(t, m, A.Bite, A.Toss) end
	local at = t:Ground(aim.X, aim.Z)
	t:Show("Bait", at, A.Toss, A.Wait, A.Bite)
	t:Later(A.Toss, function()
		for _, x in ipairs(t:Near(at, A.Lure)) do t:Tempt(x, A.Wait + 0.1, at) end
	end)
	t:Later(A.Toss + A.Wait, function() snap(t, at, t:Shot(t:Budget(A.Every))) end)
	return A.Every
end

---------------------------------------------------------------- piloted
-- Its mouth lies open at the foot of the wall and you sit in it: a trail of coins leads the monsters in, then you shut it.
local Pilot = {}
HungryChest.Pilot = Pilot

-- where the mouth lies when it looks along yaw
local function lie(t, yaw: number)
	local C, P = t.Maw, t.A.Pilot
	local dir = PilotMath.Dir(yaw)
	local at = ActAim.Clear(t, t:Edge(dir) + dir * (t.A.Bite + P.Off), t.A.Bite + 0.5)
	C.At, C.Yaw = at, yaw
	t:Show("Maw", at, yaw)
end

-- it looks another way when you point past it for `after` seconds
local function turn(t, p, now, after)
	local C = t.Maw
	local yaw = PilotMath.Yaw(Vector3.new(p.X, 0, p.Y))
	if math.abs(PilotMath.Wrap(yaw - C.Yaw)) <= math.rad(t.A.Pilot.Turn) then C.Past = nil return end
	C.Past = C.Past or now
	if now - C.Past >= after then
		C.Past = nil
		lie(t, yaw)
	end
end

-- t.Maw = { At, Yaw, Coins = { { At, Down, Ends }, ... }, Shot = what it has saved, Open = when it opens again, Want = a press that waits, In = { [monster] = since when it is in there }, Off = { [monster] = till when it has had enough },
--   Lick = the first one is in it, Ripe = it can hardly wait any more: now is the moment }
function Pilot.Start(t, p)
	t.Maw = { Coins = {}, Shot = t:Shot(0), Open = os.clock() + t.A.Pilot.Rise, NextLure = 0, In = {}, Off = {} }
	lie(t, PilotMath.Yaw(Vector3.new(p.X, 0, p.Y)))
end

local function shut(t, p, C, now)
	local A, P = t.A, t.A.Pilot
	local there = PilotTricks.Mouthful(#t:Near(C.At, P.Lure.Of), P)
	local any, first = #t:Seen() > 0, now -- (since when the first one has been in it)
	for _, m in ipairs(t:Near(C.At, A.Bite)) do first = math.min(first, C.In[m] or now) end
	local dir = PilotMath.Dir(C.Yaw)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local at = C.At
	local n = snap(t, at, C.Shot, function(_, i)
		return at + dir * (A.Bite + P.Spit) + side * ((i % 2 == 0 and 1 or -1) * i * 1.3)
	end)
	C.Shot, C.Coins, C.Want, C.Ripe, C.Lick = t:Shot(0), {}, nil, nil, nil
	table.clear(C.In)
	table.clear(C.Off)
	C.Open = now + P.Chew
	p.PaidAt = now
	if any then p:Score(math.min(n / there, 1) ^ P.Strict * PilotTricks.Ripe(now - first, P), P.Score) end
end

function Pilot.Press(t, p, now)
	if t.Maw then t.Maw.Want = now end
end

function Pilot.Step(t, p, now, dt)
	local A, P, C = t.A, t.A.Pilot, t.Maw
	p.PaidAt = now
	if C.Shot.Left < P.Most * t._rate then t:Feed(C.Shot, dt * t._rate) end
	t:Aim(p:Spot(t))
	for i = #C.Coins, 1, -1 do if now >= C.Coins[i].Ends then table.remove(C.Coins, i) end end
	if C.Want and now >= C.Open then
		C.Want = nil
		local to = p:Spot(t)
		if PilotTricks.Bite(#C.Coins, #t:Near(C.At, A.Bite), to.X - C.At.X, to.Z - C.At.Z, P) then shut(t, p, C, now) else
			if #C.Coins == 0 then turn(t, p, now, 0) end -- (the first coin says where the trail goes)
			table.insert(C.Coins, { X = to.X, Z = to.Z, Down = now + P.Toss, Ends = now + P.Toss + P.Lies })
			t:Show("Coin", to, P.Toss, #C.Coins)
		end
	end
	if #C.Coins == 0 and now >= C.Open then turn(t, p, now, P.After) end
	-- (waiting for them to come is playing too)
	local last = C.Coins[#C.Coins]
	if last and now < last.Down + P.Patience then p.MovedAt = math.max(p.MovedAt, now - Piloting.Idle + 0.5) end
	-- everyone goes from coin to coin, always nearer to the mouth, and in
	if now < C.NextLure or now < C.Open then return end
	C.NextLure = now + P.Lure.Every
	local first = now
	for _, m in ipairs(t:Near(C.At, P.Lure.Of)) do
		local dx, dz = m.Ground.X - C.At.X, m.Ground.Z - C.At.Z
		local far = math.sqrt(dx * dx + dz * dz)
		local x, z = PilotTricks.Trail(m.Ground.X, m.Ground.Z, C, now, P)
		-- (who has stood in it for so long finds that there is nothing to eat, and climbs out again)
		if far > A.Bite then C.In[m] = nil else
			C.In[m] = C.In[m] or now
			if now - C.In[m] > P.Bored then
				C.In[m], C.Off[m] = nil, now + P.Off2
				if C.Ripe then C.Ripe = false t:Show("Ripe", false) end
			else first = math.min(first, C.In[m]) end
		end
		if (C.Off[m] or 0) > now then
			local d = PilotMath.Dir(C.Yaw)
			local out = far > 1 and Vector3.new(dx / far, 0, dz / far) or d
			x, z = C.At.X + (out.X + d.X) * (A.Bite + 9), C.At.Z + (out.Z + d.Z) * (A.Bite + 9)
		end
		if x then t:Tempt(m, P.Lure.Every * 2, t:Ground(x, z)) end
	end
	if first < now and not C.Lick then
		C.Lick = true
		t:Show("Lick")
	end
	if C.Ripe == nil and now - first >= P.Ripe - P.Lure.Every then
		C.Ripe = true
		t:Show("Ripe", true)
	end
end

function Pilot.Rest(t)
	local C = t.Maw
	if not C then return end
	t.Maw = nil
	t:Done(C.Shot)
	t:Show("Maw")
end

return HungryChest
