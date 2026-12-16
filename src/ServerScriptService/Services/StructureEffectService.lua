-- StructureEffectService: structures that do something to monsters by themselves (user request 2026-12-16, "u can add
-- some structures that might damage them though, like a large spiked ring").
--
-- One handler per structure Kind in Handlers: { Every = seconds between its ticks, Run = function(obj, now, enemies,
-- dt) }. A placed structure whose Kind has a handler is tracked from PlacementService:OnAdded until it goes, and runs
-- on its own clock (spread out so rings placed together don't all tick in the same frame). New kinds plug in by adding
-- a handler; they share:
--   Near(enemies, pos, radius, bottom?, top?, flyers?): the monsters whose edge is within radius of pos (flat), nearest
--       first, optionally only those whose body overlaps [bottom, top] in height; flyers only when asked.
--   Hurt(obj, state, amount, kind, from): damage dealt for the structure's owner, like a turret hit (Coins, kill
--       counts, the hit-stop of Data.HitReact; source.Obj names the structure for the run stats), and its kills
--       counted on it (obj.Kills + model attribute Kills, as TurretService does).
--   Fx(obj, text): sets the model attribute StructureFx = "<n>;<text>" for clients (StructureFxController); n counts
--       up, so the same text still fires a change.
-- In Studio every structure with an effect prints what it did every GameConfig.<Kind>.LogSeconds.
--
-- Spikes (spiked rings, GameConfig.Spikes): every TickSeconds a ring hurts up to item.SpikeTargets ground monsters
-- touching it (their edge within Reach of the ring's edge, their body at the spikes' height) for Stats.Damage a second
-- each. Flyers aren't hurt; bosses are. Clients get the ring-local angles (degrees) of up to FxPoints of them.

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)

local StructureEffectService = {}
local Handlers = {}
StructureEffectService.Handlers = Handlers

local IS_STUDIO = RunService:IsStudio()
local CHECK = 0.05 -- how often the clocks are checked (each handler ticks on its own Every)
local tracked = {} -- [obj] = { Next, Seq, LogAt, Damage, Kills, Hit = { [state] = true } }

---------------------------------------------------------------- shared helpers

function StructureEffectService.Near(enemies, pos: Vector3, radius: number, bottom: number?, top: number?, flyers: boolean?)
	local out = {}
	local px, pz = pos.X, pos.Z
	for _, s in pairs(enemies) do
		if flyers or not s.Data.Flying then
			local g = s.Ground
			local r = s.Radius or 2
			local dx, dz = g.X - px, g.Z - pz
			local d2 = dx * dx + dz * dz
			local reach = radius + r
			if d2 <= reach * reach then
				-- the body spans about Ground .. Ground + 2 x Height (Height = the root's height above its feet)
				if (not bottom or g.Y + 2 * (s.Height or 2) >= bottom) and (not top or g.Y <= top) then
					table.insert(out, { S = s, D = math.sqrt(d2) - r })
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.D < b.D end)
	return out
end

function StructureEffectService.Hurt(obj, s, amount: number, kind: string, from: Vector3?): boolean
	if amount <= 0 then return false end
	local before = s.Health
	local source = { Player = obj.Owner, CoinBonus = obj.Stats and obj.Stats.CoinBonus, Kind = kind, From = from, Obj = obj }
	local killed = EnemyService:Damage(s, amount, source)
	local t = tracked[obj]
	if t then
		t.Damage += math.min(amount, math.max(before, 0))
		t.Hit[s] = true
	end
	if killed then
		obj.Kills = (obj.Kills or 0) + 1
		if obj.Model and obj.Model.Parent then obj.Model:SetAttribute("Kills", obj.Kills) end
		if t then t.Kills += 1 end
	end
	return killed
end

function StructureEffectService.Fx(obj, text: string)
	local t = tracked[obj]
	if not t or not obj.Model or not obj.Model.Parent then return end
	t.Seq = (t.Seq % 999) + 1
	obj.Model:SetAttribute("StructureFx", t.Seq .. ";" .. text)
end

---------------------------------------------------------------- Spikes (spiked rings)

local SPIKES = GameConfig.Spikes or {}
Handlers.Spikes = {
	Every = SPIKES.TickSeconds or 0.25,
	Config = SPIKES,
	Run = function(obj, now, enemies, dt)
		local cf, size = obj.CFrame, obj.Size
		local c = cf.Position
		local bottom, top = c.Y - size.Y / 2, c.Y + size.Y / 2
		-- the ring is a disc of radius size.X / 2 to monsters (EnemyService pushOut), so touching = near its edge;
		-- a little slack below it for monsters on lower ground beside a foundation
		local list = StructureEffectService.Near(enemies, c, size.X / 2 + (SPIKES.Reach or 1.5), bottom - 2, top, false)
		if #list == 0 then return end
		local dmg = (obj.Stats.Damage or 0) * dt
		local fx = {}
		for i = 1, math.min(#list, obj.Item.SpikeTargets or 1) do
			local s = list[i].S
			if #fx < (SPIKES.FxPoints or 3) then
				local lp = cf:PointToObjectSpace(s.Ground)
				table.insert(fx, tostring(math.floor(math.deg(math.atan2(lp.Z, lp.X)) + 0.5)))
			end
			StructureEffectService.Hurt(obj, s, dmg, "Spikes", c)
		end
		StructureEffectService.Fx(obj, table.concat(fx, ","))
	end,
}

---------------------------------------------------------------- loop

local function logOf(obj, t, now)
	local h = Handlers[obj.Kind]
	local every = h and h.Config and h.Config.LogSeconds or 0
	if not IS_STUDIO or every <= 0 or now - t.LogAt < every then return end
	local secs = now - t.LogAt
	if t.Damage > 0 or t.Kills > 0 then
		local n = 0
		for _ in pairs(t.Hit) do n += 1 end
		print(("[StructureEffectService] %s (%s) of %s: %.4g damage/s to %d monsters, %d kills in %.0f s"):format(
			obj.Item.Name, tostring(obj.Item.Rarity), obj.Owner and obj.Owner.Name or "?", t.Damage / secs, n, t.Kills, secs))
	end
	t.LogAt, t.Damage, t.Kills = now, 0, 0
	table.clear(t.Hit)
end

local function tick(now)
	local enemies = EnemyService:GetEnemies()
	local any = next(enemies) ~= nil
	for obj, t in pairs(tracked) do
		local h = Handlers[obj.Kind]
		if h and now >= t.Next then
			local every = h.Every or 0.25
			-- an exact clock: the next tick is one period after this one was due (after a stall, start again now)
			if now - t.Next > every then t.Next = now end
			t.Next += every
			if any and not obj.Dead and obj.Model and obj.Model.Parent then
				local ok, err = pcall(h.Run, obj, now, enemies, every)
				if not ok then warn("[StructureEffectService] " .. tostring(obj.Kind) .. ": " .. tostring(err)) end
			end
		end
		logOf(obj, t, now)
	end
end

function StructureEffectService:Init()
	PlacementService:OnAdded(function(obj)
		local h = Handlers[obj.Kind]
		if h and obj.Category == "Structure" then
			local now = os.clock()
			tracked[obj] = { Next = now + math.random() * (h.Every or 0.25), Seq = 0, LogAt = now, Damage = 0, Kills = 0, Hit = setmetatable({}, { __mode = "k" }) }
		end
	end)
	PlacementService:OnRemoved(function(obj)
		tracked[obj] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK)
			local ok, err = pcall(tick, os.clock())
			if not ok then warn("[StructureEffectService] " .. tostring(err)) end
		end
	end)
end

---------------------------------------------------------------- Gadgets: war bells and launch pads (Data.Gadgets)
-- (Kept together here so the handlers above stay as they were.)
--
-- Bell: every TickSeconds it looks for ground monsters within Stats.LureRadius; when there are some and its ring is due
-- (item.Bell.Every) it rings: every ground monster in the radius (nearest first, MaxLured at most; flyers and "Phase"
-- ghosts don't hear it) turns on it for item.Bell.Lure seconds (EnemyService:Lure; bosses BossLure of that and never
-- stopped), and from Mythic up the shockwave stops them for item.Bell.Stop seconds (no damage). Clients get "R<n>" (n
-- monsters lured): the bell swings, the shockwave runs out, a toll sounds and "!" pops over the nearest monsters.
-- LaunchPad: every TickSeconds, when it is charged, it throws up to item.Pad.Batch ground monsters standing on it (not
-- bosses or flyers) back towards their rift (else the way they came), item.Pad.Fling studs (shorter or turned if that
-- spot is unsafe: Util.LaunchPadMath.FlingLanding), and each takes Stats.Damage when it lands; then it recharges for
-- item.Pad.Recharge seconds. Clients get "M<n>" (the plate springs, a thud). Players are thrown by their own client
-- (Controllers.LaunchPadController); it tells the server through Remotes.LaunchPad (pad id, where to), which checks the
-- player stands by the pad and isn't launching faster than Cooldown, and sends "P<UserId>" to every client.
-- Studio: each bell and pad prints what it did every LogSeconds (bells: rings and monsters lured; pads: monsters thrown,
-- their landing damage and kills), and every player launch.

local Gadgets = require(Data:WaitForChild("Gadgets"))
local LaunchPadMath = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("LaunchPadMath"))
local BELL, PAD = Gadgets.Bell, Gadgets.LaunchPad
local gadgetState = setmetatable({}, { __mode = "k" }) -- [obj] = per-bell / per-pad counters

local function gstate(obj, now)
	local g = gadgetState[obj]
	if not g then
		g = { Next = now, LogAt = now, Rings = 0, Lured = 0, Bosses = 0, Stopped = 0, Thrown = 0, Damage = 0, Kills = 0, Launches = 0 }
		gadgetState[obj] = g
	end
	return g
end

local function ownerName(obj)
	return obj.Owner and obj.Owner.Name or "?"
end

local function isPhase(s)
	local ab = s.Data.Abilities
	return ab ~= nil and table.find(ab, "Phase") ~= nil
end

Handlers.Bell = {
	Every = BELL.TickSeconds or 0.25,
	Config = { LogSeconds = 0 }, -- (its own log line)
	Run = function(obj, now, enemies)
		local g = gstate(obj, now)
		local spec = obj.Item.Bell
		if spec and now >= g.Next then
			local c = obj.CFrame.Position
			local list = StructureEffectService.Near(enemies, c, obj.Stats.LureRadius or 30, nil, nil, false)
			local n = 0
			for _, e in ipairs(list) do
				if n >= (BELL.MaxLured or 150) then break end
				local s = e.S
				if not isPhase(s) then
					local boss = s.Data.IsBoss
					local stop = (not boss) and spec.Stop or 0
					if EnemyService:Lure(s, obj, now + spec.Lure * (boss and BELL.BossLure or 1), stop, BELL.StopImmune) then
						n += 1
						if boss then g.Bosses += 1 end
						if stop > 0 then g.Stopped += 1 end
					end
				end
			end
			if n > 0 then
				g.Next = now + spec.Every
				g.Rings += 1
				g.Lured += n
				StructureEffectService.Fx(obj, "R" .. n)
			end
		end
		if IS_STUDIO and now - g.LogAt >= (BELL.LogSeconds or 5) then
			if g.Rings > 0 then
				print(("[StructureEffectService] %s (%s) of %s: rang %d times in %.0f s, lured %d monsters (%d bosses briefly), stopped %d"):format(
					obj.Item.Name, tostring(obj.Item.Rarity), ownerName(obj), g.Rings, now - g.LogAt, g.Lured, g.Bosses, g.Stopped))
			end
			g.LogAt, g.Rings, g.Lured, g.Bosses, g.Stopped = now, 0, 0, 0, 0
		end
	end,
}

-- which way a monster is thrown: back towards its rift (the first point of its route), else against its facing,
-- else away from the map centre
local function throwDir(s, from)
	local rift = s.Points and s.Points[1]
	if rift then
		local d = Vector3.new(rift.X - from.X, 0, rift.Z - from.Z)
		if d.Magnitude > 4 then return d.Unit end
	end
	local f = s.Facing
	if f and Vector3.new(f.X, 0, f.Z).Magnitude > 0.1 then return -Vector3.new(f.X, 0, f.Z).Unit end
	local o = Vector3.new(from.X, 0, from.Z)
	return o.Magnitude > 1 and o.Unit or Vector3.new(0, 0, 1)
end

-- the solids monsters can't land in, with the height of their tops (the structure's top)
local function landingSolids()
	local out = {}
	for _, b in ipairs(EnemyService:Solids() or {}) do -- (nil before PlacementService starts)
		local o = b.Obj
		local top = o and o.CFrame and o.Size and (o.CFrame.Y + o.Size.Y / 2) or math.huge
		table.insert(out, { CF = b.CF, X = b.X, Z = b.Z, HX = b.HX, HZ = b.HZ, Reach = b.Reach, Round = b.Round, Top = top })
	end
	return out
end

local function groundY(x, z) return EnemyService:GroundY(x, z) end

Handlers.LaunchPad = {
	Every = PAD.TickSeconds or 0.25,
	Config = { LogSeconds = 0 }, -- (its own log line)
	Run = function(obj, now, enemies)
		local g = gstate(obj, now)
		local spec = obj.Item.Pad
		if spec and now >= g.Next then
			local cf, size = obj.CFrame, obj.Size
			local c = cf.Position
			local bottom, top = c.Y - size.Y / 2, c.Y + size.Y / 2
			-- ground monsters whose middle is over the pad
			local list = StructureEffectService.Near(enemies, c, size.X * 0.75, bottom - 3, top + 2, false)
			local solids, thrown = nil, 0
			for _, e in ipairs(list) do
				if thrown >= spec.Batch then break end
				local s = e.S
				local lp = cf:PointToObjectSpace(Vector3.new(s.Ground.X, c.Y, s.Ground.Z))
				if not s.Data.IsBoss and not s.Knock and now >= (s.FlingImmune or 0)
					and math.abs(lp.X) <= size.X / 2 + 0.5 and math.abs(lp.Z) <= size.Z / 2 + 0.5 then
					solids = solids or landingSolids()
					local to, dist, arc = LaunchPadMath.FlingLanding(s.Ground, throwDir(s, s.Ground), spec.Fling, {
						MinDist = PAD.MinFling, Radius = s.Radius, MaxRadius = PAD.FlingMaxRadius, MaxClimb = PAD.FlingMaxClimb,
						Solids = solids, GroundY = groundY,
						ArcFrac = PAD.FlingArc.Frac, ArcMin = PAD.FlingArc.Min, ArcMax = PAD.FlingArc.Max,
					})
					if to then
						local dur = PAD.FlingTime.Base + PAD.FlingTime.PerStud * dist
						if EnemyService:Fling(s, to, arc, dur, PAD.LandStun) then
							thrown += 1
							s.FlingImmune = now + dur + (PAD.FlingImmune or 1)
							local dmg = obj.Stats.Damage or 0
							task.delay(dur, function()
								local before = s.Health
								if EnemyService:GetEnemies()[s.Model] == s and before and before > 0 then
									local killed = StructureEffectService.Hurt(obj, s, dmg, "LaunchPad", to)
									g.Damage += math.min(dmg, before)
									if killed then g.Kills += 1 end
								end
							end)
						end
					end
				end
			end
			if thrown > 0 then
				g.Next = now + spec.Recharge
				g.Thrown += thrown
				StructureEffectService.Fx(obj, "M" .. thrown)
			end
		end
		if IS_STUDIO and now - g.LogAt >= (PAD.LogSeconds or 5) then
			if g.Thrown > 0 then
				print(("[StructureEffectService] %s (%s) of %s: threw %d monsters back in %.0f s, %.4g landing damage, %d kills"):format(
					obj.Item.Name, tostring(obj.Item.Rarity), ownerName(obj), g.Thrown, now - g.LogAt, g.Damage, g.Kills))
			end
			g.LogAt, g.Thrown, g.Damage, g.Kills = now, 0, 0, 0
		end
	end,
}

-- players: the client says it launched from a pad (Remotes.LaunchPad: pad id, "Roof" | "Ground", flat distance, rise)
do
	local Remotes = RS:WaitForChild("Remotes")
	local remote = Remotes:FindFirstChild("LaunchPad")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "LaunchPad"
		remote.Parent = Remotes
	end
	local last = setmetatable({}, { __mode = "k" })
	remote.OnServerEvent:Connect(function(player, padId, kind, dist, rise)
		if type(padId) ~= "string" then return end
		local now = os.clock()
		if now - (last[player] or -math.huge) < (PAD.Cooldown or 0.9) * 0.8 then return end
		local obj = PlacementService:Get(padId)
		if not obj or obj.Kind ~= "LaunchPad" or obj.Dead or not tracked[obj] then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local c = obj.CFrame.Position
		if Vector3.new(hrp.Position.X - c.X, 0, hrp.Position.Z - c.Z).Magnitude > obj.Size.X / 2 + (PAD.MaxPadDistance or 14) then return end
		last[player] = now
		StructureEffectService.Fx(obj, "P" .. player.UserId) -- (that player's own client already played it)
		if IS_STUDIO then
			print(("[StructureEffectService] %s (%s) of %s threw %s onto %s, %.0f studs away, %+.0f studs up"):format(
				obj.Item.Name, tostring(obj.Item.Rarity), ownerName(obj), player.Name, kind == "Roof" and "a roof" or "the ground",
				tonumber(dist) or 0, tonumber(rise) or 0))
		end
	end)
end

return StructureEffectService
