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

return StructureEffectService
