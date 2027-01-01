-- Combos: what the turrets do together (user request 2026-12-31: "i want them to compliment eachother and have interesting things";
-- plan docs/design-review/castle/COMBOS.md, numbers Data.Combos). Everything here waits for GameConfig.Combos = true.
-- Services.TurretActs calls it: Landed (a hit was made), Done (a hit, share or blast is over), Bolt (lightning on a wet one), Lit (a fire
-- touches one), Coat (soaked, burning), Carry (one is thrown), Wallet and Earn (what an extra hit costs).
--   Coats   one at a time on a monster: Burning (m.BurnUntil), Wet (m.SoakUntil), Frosted, Iced, Tarred (m.Coat, for clients the
--           attribute Coat = "Frosted <server time it ends>"). m.CoatBy = the item id of who brought it.
--   Extra   what sets a coat off hits with opts.Extra = true: TurretActs pays that from the turret's combo purse (t._combo) and under
--           the same hit limits. It sets nothing off itself, so nothing goes on for ever.
--   Rooms   t.Obj.Rooms[room id] = { Item, Model } of the castle's special rooms that serve this turret (Services.CastleRooms sets it): Forge,
--           Windmill and Observatory work here with every hit (Landed), the Kitchen feeds it (Hungry, Feed; TurretActs asks Again after a
--           go), the Storm Spire charges it (Hungry, Charge) for its next hit.
--           On the room's model for clients: Beat (Forge), Blow (Windmill), Gaze (Observatory) = server time, GazeAt = where. On the turret's: Charged
--   Run Stats  obj.RunStat.With[item id] = the damage it did with that turret or room this run (Book; Services.RunStatsService)
--   Shows   Combo(what, how, from, points, wide) in the turret's own name: "Shards", "Flare", "Gust", "Bolt", "Steam", "Jump", "Rim" ... (TurretFx.SetOffs)
-- No combo holds, slows or moves a monster (Data.Grit).
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Cfg = require(Data:WaitForChild("Combos"))
local ATTR = require(Data:WaitForChild("TurretShow")).Attr

local P, SET, COATS = Cfg.Purse, Cfg.SetOff, Cfg.Coats
local EXTRA = { Extra = true }
local TELL = 0.1 -- seconds between two messages of one turret; what comes in between goes with the next
local ICE = { Frosted = true, Iced = true }

local Combos = {}

function Combos.On(): boolean return GameConfig.Combos == true end

---------------------------------------------------------------- the purse
-- c = { Left (seconds of its DPS), Hold, Own and Extra (seconds it did so far by itself, by combos), Used[combo] = when it last worked,
--   By[combo] and With[item id of who brought the coat] = extra seconds, Wait = what is to be settled, Say = what clients aren't told yet }
local function purse(t)
	local c = t._combo
	if not c then
		c = { Left = P.Start, Hold = math.max(P.Hold, (t._bank or 0) * P.HoldBank), Own = 0, Extra = 0, Used = {}, By = {}, With = {}, Wait = {}, Say = {}, Told = -1 }
		t._combo = c
	end
	return c
end
Combos.Of = purse

-- how many combos worked for it lately (what its purse fills by)
local function working(c, now)
	local n = 0
	for _, at in pairs(c.Used) do if now - at < P.Window then n += 1 end end
	return math.clamp(n, 1, P.Most)
end

-- For TurretActs' wallet: the seconds there are for an extra hit, and how to take them (less than 0: back).
function Combos.Wallet(t, want: number)
	local c = purse(t)
	return math.clamp(want, 0, c.Left), function(s)
		c.Left = math.clamp(c.Left - s, 0, c.Hold)
		c.Extra += s
		if c.Now then c.By[c.Now] = (c.By[c.Now] or 0) + s end
		if c.Who then c.With[c.Who] = (c.With[c.Who] or 0) + s end
	end
end

-- an extra fire that was put out: the rest comes back
function Combos.Earn(t, s: number)
	local c = purse(t)
	c.Left = math.min(c.Left + s, c.Hold)
	c.Extra -= s
end

-- does things in the name of a combo (what they cost is written down for it and for whoever brought the coat)
local function pay(c, combo: string, who: string?, now: number, fn, ...)
	c.Used[combo] = now
	local was, whose = c.Now, c.Who -- (lightning that jumps on to a wet one: one combo in the other)
	c.Now, c.Who = combo, who
	fn(...)
	c.Now, c.Who = was, whose
end
-- the same for something that was paid long ago (a fire that burns on)
function Combos.As(t, who: string?, fn, ...)
	local c = purse(t)
	local whose = c.Who
	c.Who = who
	fn(...)
	c.Who = whose
end

-- A hit has landed (damage; real = the seconds of its DPS it was): so much of it was done together with another one.
function Combos.Book(t, damage: number, real: number, extra: boolean?)
	local rec, c = t.Obj.RunStat, purse(t)
	if not (damage > 0) or not (real > 0) then return end
	local function give(who: string?, share: number)
		if not who or share <= 0 then return end
		rec.With = rec.With or {}
		rec.With[who] = (rec.With[who] or 0) + damage * math.min(share, 1)
	end
	if extra then return give(c.Who, 1) end
	local bolt = c.Bolt or 0
	give(c.BoltBy, bolt / real)
	give(c.FedBy, math.min(c.Fed or 0, real - bolt) / real) -- (what the Kitchen gave it)
end

---------------------------------------------------------------- telling clients
local function flush(t)
	local c = purse(t)
	c.Told, c.Later = os.clock(), nil
	local voice = c.Voice
	if not voice then -- (it speaks for the turret, but doesn't use up the turret's own messages)
		voice = { Item = t.Item, Obj = t.Obj, ShowId = t.ShowId, _showAt = -1, _shows = 0 }
		c.Voice = voice
	end
	voice.Pos = t.Pos
	for _, e in pairs(c.Say) do t.Show(voice, "Combo", e.What, e.How, e.From, e.Points, e.Wide) end
	table.clear(c.Say)
end

-- (key: what may go into one message with it; nil: all of this `what`)
local function tell(t, what: string, how: string?, from: Vector3?, at: Vector3, wide: number?, key: string?)
	local c = purse(t)
	key = key or what
	local e = c.Say[key]
	if not e then
		e = { What = what, How = how, From = from, Points = {}, Wide = wide }
		c.Say[key] = e
	end
	if #e.Points < 12 then table.insert(e.Points, at) end
	if wide and wide > (e.Wide or 0) then e.Wide = wide end
	if not c.Later then
		c.Later = true
		t:Later(math.max(c.Told + TELL - os.clock(), 0), flush)
	end
end

---------------------------------------------------------------- the coats
-- What a monster wears right now: "Burning", "Wet", "Frosted", "Iced", "Tarred" or nil.
function Combos.CoatOf(m, now: number?): string?
	now = now or os.clock()
	local coat = m.Coat
	if coat and now < coat.Until then return coat.Kind end
	if now < (m.SoakUntil or 0) then return "Wet" end
	if now < (m.BurnUntil or 0) then return "Burning" end
	return nil
end

local function strip(m)
	if not m.Coat then return end
	m.Coat = nil
	m.Model:SetAttribute(ATTR.Coat, nil)
end

local function dry(m)
	if not m.SoakUntil then return end
	m.SoakUntil = nil
	m.Model:SetAttribute(ATTR.Soak, nil)
end

local function out(t, m)
	t:_putOut(m)
	if not m.BurnUntil then return end
	m.BurnUntil = nil -- (it only wore the flames of a hit)
	m.Model:SetAttribute(ATTR.Burn, nil)
end

-- seconds this coat of its lasts
local function left(m, kind, now)
	return (kind == "Burning" and m.BurnUntil or kind == "Wet" and m.SoakUntil or m.Coat.Until) - now
end

-- it only looks (and counts as) on fire: a hit that is hot, without a fire of its own
local function light(m, s, now)
	m.BurnUntil = now + s
	m.Model:SetAttribute(ATTR.Burn, workspace:GetServerTimeNow() + s)
end

-- It wears this one from now on. (Burning and Wet: TurretActs has lit or soaked it already, here the others only go.)
function Combos.Coat(t, m, kind: string, seconds: number?)
	if m.Health <= 0 then return end
	local now = os.clock()
	local was = Combos.CoatOf(m, now)
	m.CoatBy, m.LitBy, m.CoatFrom = t.Item.Id, nil, t -- (CoatFrom: which turret itself, for the Tornado Jar)
	if kind == "Wet" or kind == "Burning" then
		strip(m)
		if kind == "Burning" then dry(m) else out(t, m) end
		return
	end
	if kind == "Frosted" and (was == "Wet" or was == "Iced") then kind = "Iced" end
	out(t, m)
	dry(m)
	local ends = now + (seconds or COATS[kind].Seconds)
	local coat = m.Coat
	if coat and coat.Kind == kind and ends - coat.Until < 1 then return end -- (snow on snow: not written with every flake)
	m.Coat = { Kind = kind, Until = ends }
	m.Model:SetAttribute(ATTR.Coat, ("%s %.1f"):format(kind, workspace:GetServerTimeNow() + ends - now))
end

-- A fire touches it. true: it was used up (it dried a wet one, thawed a frosted one). base = the hit in seconds, for a flare.
local function fire(t, m, base: number, now: number): boolean
	if now < (m.NoFire or 0) then return true end
	local kind = Combos.CoatOf(m, now)
	if kind == "Wet" or ICE[kind] then
		m.NoFire = now + Cfg.FireRest
		tell(t, "Steam", kind, nil, m.Position)
		if kind == "Wet" then dry(m) else t:Soak(m, COATS.Wet.Seconds) end
		return true
	elseif kind == "Tarred" then
		strip(m)
		table.insert(purse(t).Wait, { Kind = "Flare", M = m, At = m.Position, Real = math.max(base, SET.Flare.Least), Who = m.CoatBy })
	end
	return false
end

-- Tar comes down on one that burns (t = whose fire it is): it flares up at once.
function Combos.Poured(t, m, by: string)
	m.CoatBy = by
	table.insert(purse(t).Wait, { Kind = "Flare", M = m, At = m.Position, Real = SET.Flare.Poured, Who = by })
end

-- For TurretActs Burn, before it lights one. true: this fire is used up.
function Combos.Lit(t, m, seconds: number): boolean
	return fire(t, m, seconds, os.clock())
end

---------------------------------------------------------------- hits
-- Lightning on a wet one: how many times as hard it hits. What is on top comes out of the combo purse. room = what the hit limit leaves;
-- extra = it is a combo's hit itself (a Storm Spire's).
function Combos.Bolt(t, m, secs: number, room: number, extra: boolean?): number
	local c = purse(t)
	local more = math.min(secs * SET.Bolt.Part, room, c.Left * SET.Bolt.Spend)
	if c.Left < P.Least or more <= 0 then return 1 end
	pay(c, "Bolt", m.CoatBy, os.clock(), function()
		local _, take = Combos.Wallet(t, more)
		take(more)
	end)
	if not extra then
		more /= t._boost or 1 -- (a pilot makes the hit stronger, not what comes on top)
		c.Bolt, c.BoltBy = more, m.CoatBy
	end
	tell(t, "Bolt", nil, nil, m.Position)
	return 1 + more / secs
end

---------------------------------------------------------------- the special rooms
-- on the room's model, for clients: at most once every `gap` seconds
local function mark(room, name: string, at: number, gap: number, where: Vector3?)
	local now = os.clock()
	if room.Model and now >= (room[name] or 0) then
		room[name] = now + gap
		if where then room.Model:SetAttribute(name .. "At", where) end
		room.Model:SetAttribute(name, workspace:GetServerTimeNow() + at)
	end
end

-- Windmill: a gust takes what came down light since the last one, and lets it down again farther out, where most of them are.
local function gust(t)
	local c, S = purse(t), SET.Windmill
	local g = c.Gust
	c.Gust = nil
	if not g or g.Sum <= 0 or not g.At then return end
	local way = Vector3.new(g.At.X - t.Pos.X, 0, g.At.Z - t.Pos.Z)
	way = way.Magnitude > 0.1 and way.Unit or t.Front
	local land, most
	for _, deg in ipairs(S.Turns) do
		local p = g.At + CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(way) * S.Out
		local n = #t:Near(p, S.Radius)
		if not most or n > most then land, most = p, n end
	end
	land = t:Ground(land.X, land.Z)
	tell(t, "Drift", nil, g.At, land, S.Radius)
	t:Later(S.Fly, function()
		local s = math.min(g.Sum * S.Part, c.Left * S.Spend)
		if s >= P.Least then pay(c, "Windmill", g.Room.Item, os.clock(), t.Blast, t, land, S.Radius, s, EXTRA) end
	end)
end
local function blow(t, c, room, at: Vector3, real: number, now: number)
	local g = c.Gust
	if not g then
		g = { Sum = 0, W = 0, Room = room }
		c.Gust = g
	end
	g.Sum += real
	if not g.Due and now >= (c.WindAt or 0) and c.Left >= P.Least then
		g.Due = true
		c.WindAt = now + SET.Windmill.Every
		mark(room, "Blow", SET.Windmill.Gather, 0.5)
		t:Later(SET.Windmill.Gather, gust)
	end
	if g.Due then -- (where it came down just now)
		g.W += real
		g.At = g.At and g.At:Lerp(at, real / g.W) or at
	end
end

-- Kitchen: would it eat? Storm Spire: could it use a bolt?
function Combos.Hungry(t, room: string?): boolean
	return #t._list > 0 and purse(t).Left >= SET[room or "Kitchen"].Hungry
end
-- It has eaten: what the combo purse holds pays for its next hits, and its next go comes twice. who = the item id of that Kitchen
function Combos.Feed(t, who: string?)
	local c = purse(t)
	local s = math.min(c.Left, SET.Kitchen.Most)
	local got = s * SET.Kitchen.Worth
	pay(c, "Kitchen", who, os.clock(), function()
		local _, take = Combos.Wallet(t, s)
		take(got)
	end)
	c.Left = math.max(c.Left - (s - got), 0)
	t._snack += got
	c.Again, c.FedBy = true, who
end
-- For TurretActs: it pays s seconds of a hit out of the snack
function Combos.Ate(t, s: number)
	local c = purse(t)
	c.Fed = (c.Fed or 0) + s
end
-- For TurretActs, after a go: how long till the next one
function Combos.Again(t, wait: number): number
	local S = SET.Kitchen
	t._combo.Again = nil
	return math.min(math.max(wait * S.Again, S.Soon), wait)
end

-- Storm Spire: the spark has run down the wire: the turret's next hit jumps on (SETTLE.Jump).
function Combos.Charge(t, room)
	t.Obj.Charge = { Room = room, Ends = os.clock() + SET.StormSpire.Holds }
	t.Obj.Model:SetAttribute("Charged", workspace:GetServerTimeNow() + SET.StormSpire.Holds)
end

---------------------------------------------------------------- hits, on
-- A hit of the turret's own was made: real = seconds of its DPS it did to it, lost = those past its health.
function Combos.Landed(t, m, opts, real: number, lost: number)
	local c, now = purse(t), os.clock()
	local own = math.max(real - lost - (c.Bolt or 0), 0)
	c.Bolt = nil
	if c.Fed then -- (what the Kitchen gave it isn't its own)
		local fed = math.min(c.Fed, own)
		own -= fed
		c.Fed = c.Fed - fed > 1e-6 and c.Fed - fed or nil
	end
	c.Own += own
	c.Left = math.min(c.Left + own * P.Rate * working(c, now), c.Hold)
	if opts and opts.Tick then return end -- (a fire burning on)
	local what = opts and opts.Kind and Cfg.Kinds[opts.Kind]
	local force = Cfg.HitOf(t.Item.Id, opts and opts.Kind)
	if what == "Wind" then force = "Wind" end
	local kind = Combos.CoatOf(m, now)
	if force == "Heavy" and ICE[kind] and c.Left >= P.Least then
		strip(m)
		table.insert(c.Wait, { Kind = "Shards", M = m, At = m.Position, Real = real, Iced = kind == "Iced", From = opts and opts.From or t.Pos, Who = m.CoatBy })
	elseif force == "Wind" and kind == "Burning" and c.Left >= P.Least then
		table.insert(c.Wait, { Kind = "Gust", M = m, At = m.Position, Real = real, From = opts and opts.From or t.Pos, Who = m.CoatBy })
	end
	local rooms = t.Obj.Rooms
	if rooms then
		local T = Cfg.Turrets[t.Item.Id]
		if rooms.Forge and what ~= "Lightning" and (what ~= "Fire" or T.Leaves) and m.Health > 0 then
			table.insert(c.Wait, { Kind = "Hot", M = m, At = m.Position, Real = real * (T.Hotter or 1), Hit = opts, Warm = what == "Cold" or what == "Water", Room = rooms.Forge })
		end
		if rooms.Windmill then blow(t, c, rooms.Windmill, m.Position, real, now) end
		if rooms.Observatory and c.Left >= P.Least then
			table.insert(c.Wait, { Kind = "Rim", M = m, At = m.Position, Real = real, Hit = opts, Room = rooms.Observatory })
		end
		local charge = t.Obj.Charge
		if charge and now < charge.Ends and c.Left >= P.Least then table.insert(c.Wait, { Kind = "Jump", M = m, At = m.Position, Charge = charge }) end
	end
	if m.Health <= 0 then
		if what == "Fire" and kind == "Tarred" then fire(t, m, real, now) end -- (it goes up in flames all the same)
		return
	end
	if what == "Fire" then
		if not fire(t, m, real, now) then
			if now + COATS.Burning.Seconds > (m.BurnUntil or 0) + 0.5 then light(m, COATS.Burning.Seconds, now) end
			Combos.Coat(t, m, "Burning")
		end
	elseif what == "Cold" then
		Combos.Coat(t, m, "Frosted")
	elseif what == "Water" then
		t:Soak(m, COATS.Wet.Seconds)
	end
end

-- Those of a list near a point who may catch fire, the nearest first.
local function dryOnes(t, at: Vector3, r: number, now: number, skip)
	local out = {}
	for _, x in ipairs(t:Near(at, r)) do
		local kind = Combos.CoatOf(x, now)
		if x ~= skip and (kind == nil or kind == "Tarred") and now >= (x.NoFire or 0) and not x.Gone then
			table.insert(out, { M = x, D = (x.Position - at).Magnitude, Tar = kind == "Tarred" })
		end
	end
	table.sort(out, function(a, b) return a.D < b.D end)
	return out
end

local SETTLE = {}

-- Everybody near a broken one gets the shards of the nearest.
function SETTLE.Shards(t, c, list, now)
	local S = SET.Shards
	local hit, total = {}, 0
	for i = 1, math.min(#list, 40) do
		local b = list[i]
		local r, got = b.Iced and S.IcedRadius or S.Radius, false
		for _, x in ipairs(t:Near(b.At, r)) do
			if x ~= b.M and not x.Gone then
				got = true
				local d = (x.Position - b.At).Magnitude
				if not hit[x] or d < hit[x].D then
					total += b.Real - (hit[x] and hit[x].B.Real or 0)
					hit[x] = { D = d, B = b }
				end
			end
		end
		if not got and b.M.Health > 0 and not hit[b.M] then -- (nobody there: into itself)
			hit[b.M] = { D = 0, B = b }
			total += b.Real
		end
	end
	for _, b in ipairs(list) do
		tell(t, "Shards", Cfg.Turrets[t.Item.Id].Break, b.From, b.At, b.Iced and S.IcedRadius or S.Radius)
	end
	if total <= 0 then return end
	local k = math.min(S.Part, c.Left * (1 - (1 - S.Spend) ^ #list) / total)
	for x, e in pairs(hit) do
		pay(c, "Shards", e.B.Who, now, t.Hurt, t, x, e.B.Real * k, { Extra = true, From = e.B.At })
	end
end

-- The tarred one flares up with everybody round it: a hit at once, and then they burn; other tarred ones among them flare up as well.
function SETTLE.Flare(t, c, list, now)
	local S = SET.Flare
	local hit, order, from = {}, {}, {}
	for _, b in ipairs(list) do
		if not hit[b.M] then
			hit[b.M] = b
			if b.M.Health > 0 then table.insert(order, b.M) end
			table.insert(from, b)
		end
	end
	local i = 0
	while i < #from do
		i += 1
		local b = from[i]
		tell(t, "Flare", nil, nil, b.At, S.Radius)
		for _, e in ipairs(dryOnes(t, b.At, S.Radius, now, b.M)) do
			if not hit[e.M] then
				hit[e.M] = b
				table.insert(order, e.M)
				if e.Tar and #from < S.Chain then
					strip(e.M)
					table.insert(from, { M = e.M, At = e.M.Position, Real = b.Real, Who = b.Who })
				end
			end
		end
	end
	local total = 0
	for _, x in ipairs(order) do total += hit[x].Real end
	if total <= 0 then return end
	local k = math.min(S.Part, c.Left * S.Spend / total)
	for _, x in ipairs(order) do
		local b, at = hit[x], x.Position
		if S.Now > 0 then pay(c, "Flare", b.Who, now, t.Hurt, t, x, b.Real * k * S.Now, { Extra = true, From = b.At or at }) end
		pay(c, "Flare", b.Who, now, t.Burn, t, x, b.Real * k * (1 - S.Now), S.Over, EXTRA) -- (nothing for one that is dead)
	end
end

-- The fire is blown on to those behind it.
function SETTLE.Gust(t, c, list, now)
	local S = SET.Gust
	for _, b in ipairs(list) do
		local way = Vector3.new(b.At.X - t.Pos.X, 0, b.At.Z - t.Pos.Z)
		way = way.Magnitude > 0.1 and way.Unit or t.Front
		local to = {}
		for _, e in ipairs(dryOnes(t, b.At, S.Radius, now, b.M)) do
			local off = e.M.Position - b.At
			if #to < S.To and off.X * way.X + off.Z * way.Z > -1 then table.insert(to, e.M) end
		end
		if #to > 0 then
			local each = math.min(b.Real * S.Part, c.Left * S.Spend / #to)
			for _, x in ipairs(to) do
				tell(t, "Gust", nil, b.At, x.Position)
				pay(c, "Gust", b.Who, now, t.Burn, t, x, each, S.Over, EXTRA)
			end
		end
	end
end

-- What a hot thing leaves on the ground (SET.Forge Leaves): e = { A, B (its ends; a round one: twice the same), R (of a ring), W (studs to
-- each side), Until, Left (seconds of DPS it holds), Each (one monster takes at most), Got[monster], Room }
local EMBERS = SET.Forge
local function onIt(e, m): boolean
	local p, a, b = m.Position, e.A, e.B
	if math.abs(p.Y - a.Y) > EMBERS.High then return false end
	local dx, dz = b.X - a.X, b.Z - a.Z
	local k = math.clamp(((p.X - a.X) * dx + (p.Z - a.Z) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
	local d = Vector3.new(p.X - a.X - dx * k, 0, p.Z - a.Z - dz * k).Magnitude
	return math.abs(d - (e.R or 0)) <= e.W + (m.Radius or 2)
end

-- for clients: a new bit of it, from a to b (they know by Leaves how long it glows)
local function glows(t, kind: string, a: Vector3, b: Vector3, wide: number?)
	local key = "Embers" .. kind
	tell(t, "Embers", kind, nil, a, wide, key)
	tell(t, "Embers", kind, nil, b, wide, key)
end

-- Who stands in them now catches fire, out of the combo purse; the purse is empty: it only looks (and counts as) on fire.
local function embers(t)
	local c, now = purse(t), os.clock()
	c.Looks = nil
	for i = #c.Embers, 1, -1 do
		local e = c.Embers[i]
		if now >= e.Until then
			table.remove(c.Embers, i)
			continue
		end
		if e.Told and (e.B - e.Told).Magnitude > 0.5 then -- (the end of a furrow)
			glows(t, e.Kind, e.Told, e.B)
			e.Told, e.Seen = e.B, true
		elseif e.Told and not e.Seen and (e.B - e.A).Magnitude <= 0.5 then -- (it hit only one: no more than a spot)
			glows(t, "Chip", e.A, e.A)
			e.Seen = true
		end
		for _, x in ipairs(t:Near((e.A + e.B) / 2, (e.B - e.A).Magnitude / 2 + (e.R or 0) + e.W)) do
			if e.Got[x] or x.Gone or x.Burrowed or not onIt(e, x) then continue end
			e.Got[x] = true
			local s = math.min(e.Each, e.Left, c.Left * EMBERS.Spend)
			if fire(t, x, s, now) then continue end
			if s >= P.Least / 4 then
				e.Left -= s
				pay(c, "Forge", e.Room.Item, now, t.Burn, t, x, s, EMBERS.Over, EXTRA)
			else
				light(x, EMBERS.Over, now)
				Combos.Coat(t, x, "Burning")
			end
			x.CoatBy, x.LitBy = e.Room.Item, t.Obj
		end
	end
	if #c.Embers > 0 then
		c.Looks = true
		t:Later(EMBERS.Look, embers)
	end
	Combos.Done(t) -- (red hot on tar)
end

-- hit = one it comes from
local function lie(t, c, kind: string, a: Vector3, b: Vector3, hit, now: number)
	local L = EMBERS.Leaves[kind]
	local e = { Kind = kind, A = a, B = b, W = L.Wide, Until = now + L.Seconds, Left = 0, Each = 0, Got = {}, Room = hit.Room }
	c.Embers = c.Embers or {}
	table.insert(c.Embers, e)
	if #c.Embers > EMBERS.Most then table.remove(c.Embers, 1) end
	if not c.Looks then
		c.Looks = true
		t:Later(EMBERS.Look, embers)
	end
	return e
end
local function feed(e, list)
	for _, b in ipairs(list) do
		e.Left += b.Real * EMBERS.Lies
		e.Each = math.max(e.Each, b.Real * EMBERS.Step)
		e.Got[b.M] = true
	end
end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function unit(v: Vector3, other: Vector3): Vector3 return v.Magnitude > 0.05 and v.Unit or other end

-- on the ground where the thing itself is: the middle of its blast, or where it hits from when that is close by, else where that monster stands
local function spot(t, b): Vector3
	local o = b.Hit
	local at = o and (o.At or o.From)
	if not at or not o.At and flat(at - b.At).Magnitude > EMBERS.Near then at = b.At end
	return t:Ground(at.X, at.Z)
end
-- one of this kind that glows there already
local function there(c, kind: string, at: Vector3, r: number, now: number)
	for _, e in ipairs(c.Embers or {}) do
		if e.Kind == kind and now < e.Until and ((e.A + e.B) / 2 - at).Magnitude <= r then return e end
	end
	return nil
end
-- it glows up again there, for clients too once half of its time is over
local function again(t, e, L, now: number)
	if e.Until - now >= L.Seconds / 2 then return end
	e.Until = now + L.Seconds
	glows(t, e.Kind, e.A, e.B)
end

-- a point against a furrow: how far along it, how far beside it, how long it is
local function beside(e, at: Vector3): (number, number, number)
	local way, off = flat(e.B - e.A), flat(at - e.A)
	if way.Magnitude <= 0.5 then return 0, 0, 0 end
	local far = off:Dot(way.Unit)
	return far, (off - way.Unit * far).Magnitude, way.Magnitude
end

local LEAVE = {}

-- a furrow: on from where the same log was before (and a spot where it bursts)
function LEAVE.Row(t, c, L, list, now)
	if list[1].Hit and list[1].Hit.At then return LEAVE.Chip(t, c, EMBERS.Leaves.Chip, list, now) end
	c.Rows = c.Rows or setmetatable({}, { __mode = "k" })
	for _, b in ipairs(list) do
		local key, at = b.Hit and b.Hit.Shot or c, spot(t, b)
		local e, over = c.Rows[key], nil
		for _, x in ipairs(c.Embers or {}) do
			local far, side, long = beside(x, at)
			if x.Key == key and now < x.Until and far > 0 and far < long and side < L.Wide + 1 then over = x end
		end
		if over then -- (over its own furrow once more)
			again(t, over, L, now)
			feed(over, { b })
			continue
		end
		if e and now < e.Until and (at - e.B).Magnitude <= L.Long then
			local far, side = beside(e, at)
			if side > L.Bend or far < 0 or far > L.Long then
				if (e.B - e.Told).Magnitude > 0.5 then glows(t, "Row", e.Told, e.B) end
				local was = e
				e = lie(t, c, "Row", was.B, at, b, now)
				e.Told = was.B
			else
				e.B, e.Until = at, now + L.Seconds
			end
		else
			e = lie(t, c, "Row", at, at, b, now)
			e.Told = at
		end
		e.Key = key
		c.Rows[key] = e
		feed(e, { b })
		if (e.B - e.Told).Magnitude >= L.Tell then
			glows(t, "Row", e.Told, e.B)
			e.Told = e.B
		end
	end
end

function LEAVE.Chip(t, c, L, list, now)
	local at = spot(t, list[1])
	local e = there(c, "Chip", at, L.Same, now)
	if e then again(t, e, L, now) else
		e = lie(t, c, "Chip", at, at, list[1], now)
		glows(t, "Chip", at, at)
	end
	feed(e, list)
end

function LEAVE.Ring(t, c, L, list, now)
	local o, at, far = list[1].Hit, spot(t, list[1]), 0
	if o and o.At then far = o.R else
		for _, b in ipairs(list) do far = math.max(far, flat(b.At - at).Magnitude + 1.5) end
	end
	local e = lie(t, c, "Ring", at, at, list[1], now)
	e.R = math.clamp(far, L.Least, L.Widest)
	feed(e, list)
	glows(t, "Ring", at, at, e.R)
end

function LEAVE.Split(t, c, L, list, now)
	local b = list[1]
	local e = there(c, "Split", t:Ground(b.At.X, b.At.Z), L.Same, now)
	if e then
		again(t, e, L, now)
		return feed(e, list)
	end
	local way = unit(flat(b.At - (b.Hit and b.Hit.From or t.Pos)), t.Front) * L.Long
	local one, two = b.At - way * 0.3, b.At + way * 0.7
	one, two = t:Ground(one.X, one.Z), t:Ground(two.X, two.Z)
	feed(lie(t, c, "Split", one, two, b, now), list)
	glows(t, "Split", one, two)
end

-- a glove: nothing yet, its print comes where that one lands (Combos.Carry)
function LEAVE.Fist(t, c, _, list, now)
	c.Fist = { List = list, At = now }
end
local function stamp(t, m)
	local c, now = purse(t), os.clock()
	local f = c.Fist
	c.Fist = nil
	if not f or now - f.At > EMBERS.Leaves.Fist.Flies then return end
	local at = t:Ground(m.Position.X, m.Position.Z)
	feed(lie(t, c, "Fist", at, at, f.List[1], now), f.List)
	glows(t, "Fist", at, at)
end

-- Forge: what it hit with was red hot. Snow and water from there are only warm: it hits harder, nothing burns.
function SETTLE.Hot(t, c, list, now)
	local S, total = SET.Forge, 0
	for _, b in ipairs(list) do total += b.Real end
	if c.Left < P.Least or total <= 0 then return end
	mark(list[1].Room, "Beat", 0, 0.8)
	local most = c.Left * S.Spend / total
	local T = Cfg.Turrets[t.Item.Id]
	local leaves = T and not list[1].Warm and (T.Leaves or T.Break)
	local k = math.min(leaves and S.Hit or S.Part, most)
	if leaves then LEAVE[leaves](t, c, S.Leaves[leaves], list, now) end
	for _, b in ipairs(list) do
		if b.M.Health > 0 and not b.M.Gone then
			if b.Warm then
				pay(c, "Forge", b.Room.Item, now, t.Hurt, t, b.M, b.Real * math.min(S.Warm, most), EXTRA)
			elseif not fire(t, b.M, b.Real, now) then
				pay(c, "Forge", b.Room.Item, now, t.Burn, t, b.M, b.Real * k, S.Over, EXTRA)
				b.M.CoatBy, b.M.LitBy = b.Room.Item, t.Obj -- (LitBy: its own red hot hits don't set anything off for itself)
			end
		end
	end
end

-- Storm Spire: from one it hit, lightning jumps from monster to monster, to those it didn't hit if there are any.
function SETTLE.Jump(t, c, list, now)
	local S, charge = SET.StormSpire, list[1].Charge
	if t.Obj.Charge ~= charge then return end
	t.Obj.Charge = nil
	t.Obj.Model:SetAttribute("Charged", nil)
	local hit, got, chain = {}, {}, {}
	for _, b in ipairs(list) do hit[b.M] = true end
	local at = list[1].At
	for _ = 1, S.Jumps do
		local best, far
		for _, x in ipairs(t:Near(at, S.Reach)) do
			if not got[x] and not x.Gone then
				local d = (x.Position - at).Magnitude + (hit[x] and 1000 or 0)
				if not far or d < far then best, far = x, d end
			end
		end
		if not best or hit[best] and #chain > 0 and not hit[chain[#chain]] then break end -- (it doesn't run back into those it came from)
		got[best], at = true, best.Position
		table.insert(chain, best)
	end
	if #chain == 0 then return end
	local each, from = c.Left * S.Spend / #chain, list[1].At
	for i, x in ipairs(chain) do
		tell(t, "Jump", nil, list[1].At, x.Position)
		pay(c, "StormSpire", charge.Room.Item, now, t.Hurt, t, x, math.min(each, c.Left), { Extra = true, Kind = "Lightning", From = from })
		from = x.Position
	end
end

-- Observatory: whoever stands on the rim of it gets it too.
function SETTLE.Rim(t, c, list, now)
	local S, hit, sum = SET.Observatory, {}, 0
	for _, b in ipairs(list) do
		hit[b.M] = true
		sum += b.Real
	end
	if sum <= 0 or c.Left < P.Least then return end
	local o, on, rim = list[1].Hit, {}, {}
	local mid, r = o and o.At, o and o.R
	if mid and r then
		r *= S.Wider
		for _, x in ipairs(t:Near(mid, r)) do on[x] = true end
	else
		mid, r = Vector3.zero, 0
		for _, b in ipairs(list) do mid += b.At / #list end
		for i, b in ipairs(list) do
			r = math.max(r, (b.At - mid).Magnitude + S.Near)
			if i <= 20 then for _, x in ipairs(t:Near(b.At, S.Near)) do on[x] = true end end
		end
	end
	for x in pairs(on) do if not hit[x] and not x.Gone then table.insert(rim, x) end end
	local part = S.Part
	if #rim == 0 then
		part = S.Core
		for x in pairs(hit) do if x.Health > 0 and not x.Gone then table.insert(rim, x) end end
	end
	if #rim == 0 then return end
	local each = math.min(sum / #list * part, c.Left * S.Spend / #rim)
	for _, x in ipairs(rim) do
		pay(c, "Observatory", list[1].Room.Item, now, t.Hurt, t, x, each, { Extra = true, From = o and o.From, Kind = o and o.Kind })
	end
	if now >= (c.RimAt or 0) then
		c.RimAt = now + S.Every
		mark(list[1].Room, "Gaze", 0, 0.5, mid)
		tell(t, "Rim", part == S.Core and "Core" or nil, mid, mid, r)
	end
end

-- A hit, a share or a blast is over: what it set off happens now, all of it together.
function Combos.Done(t)
	local c = t._combo
	if not c or #c.Wait == 0 or c.Busy then return end
	c.Busy = true
	local hot = false
	repeat
		local wait, by, now = c.Wait, {}, os.clock()
		c.Wait = {}
		for _, e in ipairs(wait) do
			by[e.Kind] = by[e.Kind] or {}
			table.insert(by[e.Kind], e)
		end
		for _, kind in ipairs({ "Shards", "Flare", "Gust", "Hot", "Jump", "Rim" }) do
			if by[kind] then SETTLE[kind](t, c, by[kind], now) end
		end
		hot = by.Hot ~= nil and not hot -- (red hot on tar: it flares up now, not with the next hit)
	until not hot or #c.Wait == 0
	c.Busy = nil
end

---------------------------------------------------------------- thrown ones
-- One that was thrown in a coat came down: it still wears it (s = the seconds it had left when it took off), and whoever is near
-- there gets it too.
function Combos.Thrown(t, m, kind: string, s: number)
	local now, S = os.clock(), SET.Carry
	if m.Health <= 0 then return end
	if Combos.CoatOf(m, now) ~= kind then
		if kind == "Burning" then light(m, s, now) elseif kind == "Wet" then t:Soak(m, s) else Combos.Coat(t, m, kind, s) end
	end
	if Combos.CoatOf(m, now) ~= kind then return end
	local c, who, n = purse(t), m.CoatBy, 0
	local list = t:Near(m.Position, S.Radius)
	table.sort(list, function(a, b) return (a.Position - m.Position).Magnitude < (b.Position - m.Position).Magnitude end)
	for _, x in ipairs(list) do
		if n >= S.To then break end
		if x ~= m and not x.Gone and Combos.CoatOf(x, now) ~= kind then
			if kind == "Burning" then
				local each = math.min(S.Seconds, c.Left * S.Spend / S.To)
				pay(c, "Carry", who, now, t.Burn, t, x, each, S.Over, EXTRA)
			elseif kind == "Wet" then
				t:Soak(x, s)
			else
				Combos.Coat(t, x, kind, s)
			end
			x.CoatBy = who
			n += 1
		end
	end
end

-- For TurretActs Move and Take: opts (or the function it comes back with), with that added. key = "OnLand" or "OnBack".
function Combos.Carry(t, m, opts, key: string)
	local T = Cfg.Turrets[t.Item.Id]
	local now = os.clock()
	local f = purse(t).Fist
	if f and key == "OnLand" and f.List[1].M == m then
		local o = table.clone(opts or {})
		local fn = o.OnLand
		function o.OnLand(x, ...)
			if fn then fn(x, ...) end
			stamp(t, m)
		end
		opts = o
	end
	local kind = T and T.Throws and Combos.CoatOf(m, now)
	if not kind or kind == "Burning" and m.LitBy == t.Obj then return opts end
	local s = left(m, kind, now)
	local o = type(opts) == "function" and { OnBack = opts } or table.clone(opts or {})
	local fn = o[key]
	o[key] = function(x, ...)
		if fn then fn(x, ...) end
		Combos.Thrown(t, m, kind, s)
	end
	return o
end

---------------------------------------------------------------- food
-- A monster that burns within r studs of a point, or nil (food beside it goes off: PopcornPot, ChickenCoop, HotPotato). Somebody else's
-- fire: what a hot potato lit itself doesn't count.
function Combos.FireAt(t, point: Vector3, r: number)
	local now = os.clock()
	for _, x in ipairs(t:Near(point, r)) do
		if Combos.CoatOf(x, now) == "Burning" and not x.Gone and x.CoatBy ~= t.Item.Id and x.LitBy ~= t.Obj then return x end
	end
	return nil
end

-- What goes off there hits harder: `seconds` = what it does anyway. Once more on top, out of the combo purse.
function Combos.Cooked(t, by, point: Vector3, r: number, seconds: number)
	local c, S = purse(t), SET.Food
	if c.Left < P.Least then return end
	local more = math.min(seconds * S.Part, c.Left * S.Spend)
	pay(c, "Food", by and by.CoatBy, os.clock(), t.Blast, t, point, r, more, EXTRA)
	tell(t, "Food", nil, nil, point, r)
end

return Combos
