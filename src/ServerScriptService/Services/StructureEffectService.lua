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
-- AxeArch, ShockFence, Brazier (axe arches, lightning fences, flame braziers, GameConfig.Traps): see their section.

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
local tracked = {} -- [obj] = { Next, Seq, LogAt, Damage, Kills, Hit = { [state] = true }, HitN }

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
		-- (counted as it is first hit: Hit is weak, so a monster killed before the log line dropped out of it and the
		-- line read "to 0 monsters" beside real damage, Studio check 2026-12-17)
		if not t.Hit[s] then t.Hit[s] = true; t.HitN += 1 end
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

---------------------------------------------------------------- Traps (axe arches, lightning fences, flame braziers)
-- User request 2026-12-16, "i just need u to come up with more creative ideas thatn just blocks of buildings". Shapes
-- and clocks: Util.TrapRules (item.Axe / item.Fence / item.Brazier); tuning: GameConfig.Traps; drawing:
-- StructureFxController. Each hit deals obj.Stats.Damage (one chop / zap / burst: mutation and trait included).
--   AxeArch: each blade swings on the server-time clock (no network while it swings). Every tick, the ground monsters
--     under the arch that the head sweeps through within half a tick of now (across, in depth and in height) are
--     chopped, once a pass (one way across) each, up to item.Axe.Targets a pass. Fx "b:x:wx,wy,wz|..." (blade,
--     arch-local x, world point).
--   ShockFence: monsters (fliers too) touching the line between the pylons, or that crossed it since the last tick,
--     from the ground up to the top wire, are zapped (each again after item.Fence.Zap seconds), nearest the line
--     first, up to item.Fence.Zaps a tick; each zap jumps on to item.Fence.Chains more within ChainRange, weaker each
--     jump. Fx "x,y,z>x,y,z>...|..." (from the wire, to each monster in the chain).
--   Brazier: when a ground monster is within reach and the last burst is BurstSeconds old, it bursts: a ring of fire
--     runs out (TrapRules.RingRadius) and burns each monster it reaches once (up to item.Brazier.Targets a ring); from
--     Mythic a second, weaker ring follows. Fx "<server time of the burst>".

local TrapRules = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("TrapRules"))
local TRAPS = GameConfig.Traps or {}
local trapStates = setmetatable({}, { __mode = "k" }) -- [obj] = per-structure memory (weak: gone with the obj)
local function weak() return setmetatable({}, { __mode = "k" }) end
local function trapState(obj)
	local st = trapStates[obj]
	if not st then
		st = { Last = {}, Pass = {}, Count = {}, Zapped = weak(), Side = weak(), SideAt = weak(), Rings = {}, LastBurst = -math.huge,
			Phase = TrapRules.Phase(obj.Id) }
		trapStates[obj] = st
	end
	return st
end
local function fmt(v) return string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z) end

local AXE = TRAPS.AxeArch or {}
Handlers.AxeArch = {
	Every = AXE.TickSeconds or 0.25,
	Config = AXE,
	Run = function(obj, now, enemies, dt)
		local A = obj.Item.Axe
		if not A then return end
		local cf, size = obj.CFrame, obj.Size
		local base = cf.Y - size.Y / 2
		local list = StructureEffectService.Near(enemies, cf.Position, size.X / 2 + 1, base - 2, base + A.Clear, false)
		if #list == 0 then return end
		local st = trapState(obj)
		local t = workspace:GetServerTimeNow()
		local half, reach, ch = A.Opening / 2, AXE.Reach or 1.4, A.Chord / 2
		local fx = {}
		for b, bz in ipairs(A.Blades) do
			local lo, hi = TrapRules.AxeSweep(A, t - dt / 2, t + dt / 2, st.Phase, b)
			local pass = TrapRules.AxePass(A, t, st.Phase, b)
			if st.Pass[b] ~= pass then st.Pass[b], st.Count[b] = pass, 0 end
			local last = st.Last[b] or weak()
			st.Last[b] = last
			for _, e in ipairs(list) do
				if st.Count[b] >= A.Targets then break end
				local s = e.S
				local r = s.Radius or 2
				local lp = cf:PointToObjectSpace(s.Ground)
				if last[s] ~= pass and math.abs(lp.Z - bz) <= reach + r and math.abs(lp.X) <= half + r
					and lp.X >= lo - ch - r and lp.X <= hi + ch + r then
					-- the head at this point of its arc: from the edge up HeadH; the body: feet up 2 x Height
					local x = math.clamp(lp.X, lo, hi)
					local edge = base + TrapRules.AxeEdgeAt(A, x)
					local feet = s.Ground.Y
					if feet <= edge + A.HeadH and feet + 2 * (s.Height or 2) >= edge - 0.3 then
						last[s] = pass
						st.Count[b] += 1
						local p = cf:PointToWorldSpace(Vector3.new(lp.X, 0, bz))
						local wp = Vector3.new(p.X, math.max(edge, feet) + 1, p.Z)
						StructureEffectService.Hurt(obj, s, obj.Stats.Damage or 0, "AxeArch", wp)
						if #fx < (AXE.FxPoints or 4) then
							table.insert(fx, string.format("%d:%.1f:%s", b, lp.X, fmt(wp)))
						end
					end
				end
			end
		end
		if #fx > 0 then StructureEffectService.Fx(obj, table.concat(fx, "|")) end
	end,
}

local FENCE = TRAPS.ShockFence or {}
Handlers.ShockFence = {
	Every = FENCE.TickSeconds or 0.25,
	Config = FENCE,
	Run = function(obj, now, enemies, dt)
		local F = obj.Item.Fence
		if not F then return end
		local cf, size = obj.CFrame, obj.Size
		local base = cf.Y - size.Y / 2
		local half = F.Span / 2
		local chainR = F.Chains > 0 and F.ChainRange * F.Chains or 0
		local list = StructureEffectService.Near(enemies, cf.Position, F.Length / 2 + 2 + chainR, nil, nil, true)
		if #list == 0 then return end
		local st = trapState(obj)
		local low, high = base + 0.3, base + F.Top + 1
		local reach = FENCE.Reach or 0.8
		local cands = {}
		for _, e in ipairs(list) do
			local s = e.S
			local r = s.Radius or 2
			local fly = s.Data.Flying
			local pos = fly and s.Position or s.Ground
			local lp = cf:PointToObjectSpace(pos)
			local bottom = fly and pos.Y - r or pos.Y
			local top = fly and pos.Y + r or pos.Y + 2 * (s.Height or 2)
			if math.abs(lp.X) <= half + r / 2 and top >= low and bottom <= high then
				local side = lp.Z >= 0 and 1 or -1
				-- crossed: on the other side at the last tick (an older memory doesn't count: it may have walked round)
				local crossed = st.Side[s] ~= nil and st.Side[s] ~= side and now - (st.SideAt[s] or -math.huge) <= 1.5 * dt
				st.Side[s], st.SideAt[s] = side, now
				if (crossed or math.abs(lp.Z) <= reach + r) and (st.Zapped[s] == nil or now - st.Zapped[s] >= F.Zap) then
					table.insert(cands, { S = s, LP = lp, Mid = (math.max(bottom, low) + math.min(top, high)) / 2 })
				end
			else
				st.Side[s] = nil -- out of the line's reach: a later crossing has to start again from one side
			end
		end
		if #cands == 0 then return end
		table.sort(cands, function(a, b) return math.abs(a.LP.Z) < math.abs(b.LP.Z) end)
		local dmg = obj.Stats.Damage or 0
		local hit = {}
		local fx = {}
		local zaps = 0
		-- for the jumps: the monsters' positions as plain numbers and a grid of them (cells as wide as the longest
		-- jump, so a jump looks only at the 3 x 3 cells round the monster it leaves), made once a tick when needed
		local PX, PY, PZ, grid, cell
		for _, c in ipairs(cands) do
			if zaps >= F.Zaps then break end
			local s = c.S
			if hit[s] or s.Health <= 0 then continue end -- a jump got it already this tick
			zaps += 1
			st.Zapped[s] = now
			-- the bolt leaves the wire nearest the monster's middle
			local wireY, best = F.Wires[1], math.huge
			for _, h in ipairs(F.Wires) do
				local d = math.abs(base + h - c.Mid)
				if d < best then wireY, best = h, d end
			end
			-- (wire heights count from the base, cf is the hitbox's centre: until 2026-12-17 every bolt left 6.4 studs above
			-- its wire on an Uncommon fence, the top wire's in mid-air over the pylons)
			local from = cf:PointToWorldSpace(Vector3.new(math.clamp(c.LP.X, -half, half), wireY - size.Y / 2, 0))
			local chain = #fx < (FENCE.FxPoints or 4) and { fmt(from), fmt(s.Position) } or nil
			hit[s] = true
			StructureEffectService.Hurt(obj, s, dmg, "ShockFence", from)
			-- the zap jumps on to the nearest monsters not hit yet this tick, weaker each jump
			local amount, cur = dmg, s
			for _ = 1, F.Chains do
				if not grid then
					PX, PY, PZ, grid = table.create(#list), table.create(#list), table.create(#list), {}
					local maxR = 0
					for _, e in ipairs(list) do maxR = math.max(maxR, e.S.Radius or 2) end
					cell = F.ChainRange + maxR
					for i, e in ipairs(list) do
						local p = e.S.Position
						PX[i], PY[i], PZ[i] = p.X, p.Y, p.Z
						local key = math.floor(p.X / cell) * 100003 + math.floor(p.Z / cell)
						local bucket = grid[key]
						if bucket then table.insert(bucket, i) else grid[key] = { i } end
					end
				end
				amount *= F.ChainFalloff
				local cp = cur.Position
				local cx, cy, cz = cp.X, cp.Y, cp.Z
				local ix, iz = math.floor(cx / cell), math.floor(cz / cell)
				local nxt, nd = nil, F.ChainRange
				for gx = ix - 1, ix + 1 do
					for gz = iz - 1, iz + 1 do
						local bucket = grid[gx * 100003 + gz]
						if bucket then
							for _, i in ipairs(bucket) do
								local o = list[i].S
								if not hit[o] and o.Health > 0 then
									local dx, dy, dz = PX[i] - cx, PY[i] - cy, PZ[i] - cz
									local r = o.Radius or 2
									local d2, lim = dx * dx + dy * dy + dz * dz, nd + r
									if d2 <= lim * lim then nxt, nd = o, math.sqrt(d2) - r end
								end
							end
						end
					end
				end
				if not nxt then break end
				hit[nxt] = true
				if chain then table.insert(chain, fmt(nxt.Position)) end
				StructureEffectService.Hurt(obj, nxt, amount, "ShockFence", cp)
				cur = nxt
			end
			if chain then table.insert(fx, table.concat(chain, ">")) end
		end
		StructureEffectService.Fx(obj, table.concat(fx, "|"))
	end,
}

local FIRE = TRAPS.Brazier or {}
Handlers.Brazier = {
	Every = FIRE.TickSeconds or 0.25,
	Config = FIRE,
	Run = function(obj, now, enemies, dt)
		local B = obj.Item.Brazier
		if not B then return end
		local cf, size = obj.CFrame, obj.Size
		local c = cf.Position
		local base = c.Y - size.Y / 2
		local list = StructureEffectService.Near(enemies, c, B.Radius, base - (FIRE.Below or 3), base + (FIRE.Above or 3), false)
		local st = trapState(obj)
		local t = workspace:GetServerTimeNow()
		if #list > 0 and t - st.LastBurst >= B.Every then
			st.LastBurst = t
			table.insert(st.Rings, { T0 = t, Frac = 1, Hit = weak(), N = 0 })
			if B.Rings >= 2 then table.insert(st.Rings, { T0 = t + B.Delay, Frac = B.SecondFrac, Hit = weak(), N = 0 }) end
			StructureEffectService.Fx(obj, string.format("%.3f", t))
		end
		local dmg = obj.Stats.Damage or 0
		for i = #st.Rings, 1, -1 do
			local ring = st.Rings[i]
			local a = (t + dt / 2 - ring.T0) / B.Travel -- half a tick ahead: the fire reaches them about when it shows
			if a > 2 then
				table.remove(st.Rings, i) -- burned out while no monster was about
			elseif a > 0 then
				local radius = TrapRules.RingRadius(B, a)
				for _, e in ipairs(list) do
					if ring.N >= B.Targets then break end
					if e.D <= radius and not ring.Hit[e.S] then
						ring.Hit[e.S] = true
						ring.N += 1
						StructureEffectService.Hurt(obj, e.S, dmg * ring.Frac, "Brazier", c)
					end
				end
				if a >= 1 then table.remove(st.Rings, i) end -- it reached its full reach
			end
		end
	end,
}

---------------------------------------------------------------- loop

local function logOf(obj, t, now)
	local h = Handlers[obj.Kind]
	local every = h and h.Config and h.Config.LogSeconds or 0
	if not IS_STUDIO or every <= 0 or now - t.LogAt < every then return end
	local secs = now - t.LogAt
	if t.Damage > 0 or t.Kills > 0 then
		local n = t.HitN
		print(("[StructureEffectService] %s (%s) of %s: %.4g damage/s to %d monsters, %d kills in %.0f s"):format(
			obj.Item.Name, tostring(obj.Item.Rarity), obj.Owner and obj.Owner.Name or "?", t.Damage / secs, n, t.Kills, secs))
	end
	t.LogAt, t.Damage, t.Kills, t.HitN = now, 0, 0, 0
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
			tracked[obj] = { Next = now + math.random() * (h.Every or 0.25), Seq = 0, LogAt = now, Damage = 0, Kills = 0, Hit = setmetatable({}, { __mode = "k" }), HitN = 0 }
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
-- LaunchPad: every TickSeconds it throws every ground monster standing on it (not bosses or flyers; a monster that
-- just landed waits FlingImmune) back towards their rift (else the way they came), item.Pad.Fling studs (shorter or
-- turned if that spot is unsafe: Util.LaunchPadMath.FlingLanding), and each takes Stats.Damage when it lands. No
-- recharge and no limit since 2026-12-17 ("anyone who steps on it getse launched, no cool down"; until then 3 to 8 at
-- a time, then 1.1 to 2.2 s of recharge). Clients get "M<n>" (the plate springs, a thud). Players are thrown by their
-- own client (Controllers.LaunchPadController); it tells the server through Remotes.LaunchPad (pad id, where to),
-- which checks the player stands by the pad and ignores reports closer together than MinReportGap (spam: every
-- flight lasts longer), and sends "P<UserId>" to every client.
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
		if spec then
			local cf, size = obj.CFrame, obj.Size
			local c = cf.Position
			local bottom, top = c.Y - size.Y / 2, c.Y + size.Y / 2
			-- ground monsters whose middle is over the pad
			local list = StructureEffectService.Near(enemies, c, size.X * 0.75, bottom - 3, top + 2, false)
			local solids, thrown = nil, 0
			for _, e in ipairs(list) do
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
		if now - (last[player] or -math.huge) < (PAD.MinReportGap or 0.25) then return end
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
