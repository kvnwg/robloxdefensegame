-- MonsterFx Bursts: the one-off moments of monster powers, from Remotes.MonsterFx events (Data.MonsterFx; event
-- fields in docs/design-review/monster-variety/CONTRACT.md):
--   Heal     a green ring runs out from the healer, motes rise, a "+" pops over each monster it healed
--   Ward     a pulse in the world's shield colour runs out from the warder
--   Explode  the "Mine" explosion (FxController.Splash) + a fire ring, flying rock, flames and a scorch mark
--   Pop      a bomber killed before it blew: smoke, a few sparks, a fizzle
--   Split    a wet pop in the splitter's colour: a bubble bursts, drops fly and splat on the ground
--   Summon   a circle in the world's summon colour draws in round the boss and pulses twice, motes rise off it
--   Slam     shockwave rings, a ring of dust, flying rock, cracks across the ground, a boom and a shake
--   Impact   a charge hits: dust, a few chunks, a thud, a small shake
--   Land     a leap lands: a puff of dust (a boss: a burst of dust; its Slam event does the ring, rock and shake)
--   Dive / Surface  a burrower goes under / comes up: an eruption of dirt (a boss going under: a big ring and a
--            shake; coming up: a column of dirt thrown high, with its Slam event)
-- Ground effects find the ground under the event (terrain or the plaza). Big moments (slams, blasts, summons, boss
-- eruptions) always draw when in view; small ones take this frame's burst budget (Kit.Burst).
local RS = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shots = require(script.Parent.Shots)
local FxController = require(script.Parent.Parent.FxController)
local Enemies = require(RS.Shared.Data.Enemies)

local Bursts = {}

local Cfg = Kit.Cfg
local WHITE = Kit.WHITE
local UP = Vector3.new(0, 1, 0)

local function isVec(v)
	return typeof(v) == "Vector3"
end

-- the ground under p (an event's position may be a monster's middle, or in the air for a flyer)
local function groundAt(p: Vector3): Vector3
	local y = Kit.GroundY(p.X, p.Z, p.Y + 2)
	return Vector3.new(p.X, y or (p.Y - 1), p.Z)
end

local function isBoss(z: number): boolean
	return z >= (Cfg.BossScale or 2.8)
end

---------------------------------------------------------------- Heal
function Bursts.Heal(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Heal
	local R = tonumber(ev.R) or 18
	Kit.Sound(c.Sound, P)
	if Kit.Visible(P, R) then
		local g = groundAt(P)
		Kit.Shockwave(g, R * 0.25, R, {
			{ Delay = 0, Width = 1.1, Color = c.Color, T = 0.08 },
			{ Delay = 0.08, Width = 0.45, Color = c.Light, T = 0.25 },
			{ Delay = 0, Width = nil, Color = c.Color, T = 0.86 },
		}, c.Seconds, c.Fade)
		Kit.Emit("Glow", P, c.Sparkles, c.Color, 1)
	end
	if type(ev.T) == "table" then
		local show = Kit.Powers.ShowRadius or 160
		for i, t in ipairs(ev.T) do
			if isVec(t) and Kit.Near(t, show) then
				Kit.Plus(t + Vector3.new(0, 1.8, 0), c.Color, c.Plus.Stroke, c.Plus.Size, c.Plus.Rise, c.Plus.Seconds, (i - 1) * 0.05)
			end
		end
	end
end

---------------------------------------------------------------- Ward
function Bursts.Ward(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Ward
	local R = tonumber(ev.R) or 16
	local col = Kit.World().Ward
	Kit.Sound(c.Sound, P)
	if Kit.Visible(P, R) then
		local g = groundAt(P)
		Kit.Shockwave(g, R * 0.2, R, {
			{ Delay = 0, Width = 1.3, Color = col, T = 0.1 },
			{ Delay = 0.09, Width = 0.5, Color = col:Lerp(WHITE, 0.6), T = 0.25 },
			{ Delay = 0, Width = nil, Color = col, T = 0.84 },
		}, c.Pulse.Seconds, c.Pulse.Fade)
		Kit.Emit("Glow", P, c.Pulse.Sparkles, col:Lerp(WHITE, 0.3), 1)
	end
end

---------------------------------------------------------------- Explode / Pop
function Bursts.Explode(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Blast
	local R = tonumber(ev.R) or 10
	local g = groundAt(P)
	Kit.Sound(c.Sound, P)
	FxController.Splash(g + Vector3.new(0, 0.8, 0), R, c.Color)
	if Kit.Visible(P, R) then
		Kit.Shockwave(g, R * 0.2, R * 1.05, c.Rings, c.Seconds, c.Fade)
		Kit.Chunks(g + Vector3.new(0, 0.4, 0), c.Chunks, {
			Speed = c.ChunkSpeed, Color = c.ChunkColor, Material = Enum.Material.Basalt, Size = 0.75, Ground = g.Y,
		})
		Kit.Emit("Fire", g + Vector3.new(0, 1, 0), 14, c.Color, 1.6)
		Kit.Emit("Smoke", g + Vector3.new(0, 2, 0), 6, Color3.fromRGB(58, 50, 48), 1.6)
		Kit.Disc(g, R * 0.45, c.Scorch, c.ScorchTransparency, c.ScorchSeconds)
	end
end

function Bursts.Pop(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Blast.Pop
	Kit.Sound(c.Sound, P)
	if Kit.Visible(P, 3) and Kit.Burst() then
		Kit.Emit("Smoke", P, c.Smoke, Color3.fromRGB(96, 90, 86), 0.7)
		Kit.Emit("Spark", P, c.Sparks, Cfg.Fuse.Spark, 0.8)
	end
end

---------------------------------------------------------------- Split
local splits = {} -- recent splits { P, Z, T }: the copies that come out of them hop (SplitNear)
local bubblePool = {}

-- The colour of the monster that split at p: the nearest dying model there, else the world's goo colour.
local function splitColor(p: Vector3, z: number): Color3
	local best, bd = nil, 6 + 4 * z
	for _, name in ipairs({ "DyingEnemies", "Enemies" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			for _, m in ipairs(f:GetChildren()) do
				if m:IsA("Model") and (name == "DyingEnemies" or m:GetAttribute("Dead")) then
					local root = m.PrimaryPart
					if root then
						local d = (root.Position - p).Magnitude
						if d < bd then
							best, bd = m, d
						end
					end
				end
			end
		end
	end
	local def = best and Enemies.ById[best:GetAttribute("EnemyId") or ""]
	if def and typeof(def.Color) == "Color3" then
		return def.Color
	end
	return Kit.World().Goo
end

-- Did a split happen near pos in the last second? (a copy that arrives now hops out of it)
function Bursts.SplitNear(pos: Vector3): boolean
	local now = os.clock()
	local near = (Cfg.Born and Cfg.Born.SplitNear) or 6
	for i = #splits, 1, -1 do
		local s = splits[i]
		if now - s.T > 1 then
			table.remove(splits, i)
		elseif (Vector3.new(s.P.X - pos.X, 0, s.P.Z - pos.Z)).Magnitude <= near + 4 * s.Z then
			return true
		end
	end
	return false
end

function Bursts.Split(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Split
	local Z = math.clamp(tonumber(ev.Z) or 1, 0.3, 8)
	table.insert(splits, { P = P, Z = Z, T = os.clock() })
	if #splits > 24 then
		table.remove(splits, 1)
	end
	Kit.Sound(c.Sound, P)
	if not Kit.Visible(P, 4 * Z) then
		return
	end
	local color = splitColor(P, Z)
	local g = groundAt(P)
	-- the bubble: a ball of the monster's colour that swells and bursts
	local b = table.remove(bubblePool) or Kit.Part(Vector3.one, WHITE, Enum.Material.Glass, Enum.PartType.Ball)
	b.Color = color:Lerp(WHITE, 0.2)
	local d0 = 2.2 * Z
	b.Size = Vector3.new(d0, d0, d0)
	b.CFrame = CFrame.new(g + Vector3.new(0, d0 * 0.45, 0))
	b.Transparency = c.Bubble.Transparency
	local t0 = Kit.Clock()
	Kit.Anim(function(now)
		local k = (now - t0) / c.Bubble.Seconds
		if k >= 1 then
			b.CFrame = Kit.FAR
			table.insert(bubblePool, b)
			return true
		end
		local d = d0 * (1 + (c.Bubble.Grow - 1) * (1 - (1 - k) ^ 2))
		b.Size = Vector3.new(d, d, d)
		b.Transparency = c.Bubble.Transparency + (1 - c.Bubble.Transparency) * k * k
		return false
	end)
	-- drops fly out and splat where they land
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.12)
	Kit.Chunks(g + Vector3.new(0, 0.8 * Z, 0), c.Drops, {
		Shape = "Ball", Speed = 15 + 4 * Z, Size = 0.45 * math.sqrt(Z), Color = color, Ground = g.Y, Up = 0.85, Life = 0.9,
		OnLand = function(p)
			Kit.Disc(p, (0.5 + math.random() * 0.4) * math.sqrt(Z), dark, 0.1, c.SplatSeconds * 0.6)
		end,
	})
	for _ = 1, c.Splats do
		local a = math.random() * math.pi * 2
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * 1.6 * Z
		Kit.Disc(g + off, c.SplatSize * Z * (0.6 + math.random() * 0.5), dark, 0.05, c.SplatSeconds)
	end
	Kit.Emit("Cloud", g + Vector3.new(0, Z, 0), 4, color:Lerp(WHITE, 0.4), 0.8 * Z)
end

---------------------------------------------------------------- Summon
local summons = {} -- recent summons { P, R, T }: the minions that come out of them rise (SummonNear)

-- Did a boss call minions round pos in the last second?
function Bursts.SummonNear(pos: Vector3): boolean
	local now = os.clock()
	local pad = (Cfg.Born and Cfg.Born.SummonNear) or 6
	for i = #summons, 1, -1 do
		local s = summons[i]
		if now - s.T > 1 then
			table.remove(summons, i)
		elseif (Vector3.new(s.P.X - pos.X, 0, s.P.Z - pos.Z)).Magnitude <= s.R + pad then
			return true
		end
	end
	return false
end

function Bursts.Summon(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Summon
	local R = tonumber(ev.R) or 10
	local col = Kit.World().Summon
	table.insert(summons, { P = P, R = R, T = os.clock() })
	if #summons > 12 then
		table.remove(summons, 1)
	end
	Kit.Sound(c.Sound, P)
	if not Kit.Visible(P, R) then
		return
	end
	local g = groundAt(P)
	local ring, glow = Kit.Ring(), Kit.Ring()
	if not ring or not glow then
		Kit.FreeRing(ring)
		Kit.FreeRing(glow)
		return
	end
	local rc = c.Rim
	local rim = rc and Kit.Ring() -- the dark band outside the ring (optional: skipped when the pool is out)
	if rim then
		rim.Color3 = col:Lerp(Color3.new(0, 0, 0), rc.Darken)
		rim.CFrame = Kit.Flat(g, g.Y + 0.32)
	end
	ring.Color3 = col:Lerp(WHITE, 0.15)
	ring.CFrame = Kit.Flat(g, g.Y + 0.34)
	glow.Color3 = col
	glow.CFrame = Kit.Flat(g, g.Y + 0.3)
	local t0 = Kit.Clock()
	local draw, hold, fade = 0.28, c.Seconds, 0.35
	Kit.Anim(function(now)
		local t = now - t0
		if t >= draw + hold + fade then
			Kit.FreeRing(ring)
			Kit.FreeRing(glow)
			Kit.FreeRing(rim)
			return true
		end
		local r = R
		local tr = 0.05
		if t < draw then -- draws in from wide, fading in
			local k = t / draw
			r = R * (1.4 - 0.4 * (1 - (1 - k) ^ 3))
			tr = 1 - 0.95 * k
		elseif t > draw + hold then
			tr = 0.05 + 0.95 * (t - draw - hold) / fade
		end
		-- pulses: the ring brightens and swells a little, the glow inside it flares
		local pulse = 0
		if t >= draw and t <= draw + hold then
			local u = (t - draw) / hold * c.Pulses
			pulse = math.max(0, math.sin((u % 1) * math.pi)) ^ 2
		end
		ring.Radius = r + 0.35 * pulse
		ring.InnerRadius = math.max(0, r - c.Width * (1 + 0.4 * pulse))
		ring.Transparency = tr
		ring.Color3 = col:Lerp(WHITE, 0.15 + 0.45 * pulse)
		ring.Visible = true
		if rim then
			rim.Radius = ring.Radius + rc.Width
			rim.InnerRadius = ring.Radius - 0.05
			rim.Transparency = math.min(1, rc.Transparency + (1 - rc.Transparency) * (tr - 0.05) / 0.95)
			rim.Visible = true
		end
		glow.Radius = r * 0.97
		glow.InnerRadius = 0
		glow.Transparency = math.min(1, c.Glow + (1 - c.Glow) * (tr - 0.05) / 0.95 - 0.18 * pulse)
		glow.Visible = true
		return false
	end)
	-- motes rise off the circle
	local n = Kit.Low() and 6 or 12
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		Kit.Emit("Glow", g + Vector3.new(math.cos(a) * R, 0.3, math.sin(a) * R), math.max(1, math.floor(c.Sparkles / n)), col, 1.1)
	end
end

---------------------------------------------------------------- Slam (landing)
local function cracks(g: Vector3, R: number)
	local c = Cfg.Slam.Land
	local n = Kit.Low() and math.ceil(c.Cracks / 2) or c.Cracks
	local list = {}
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i - 1) / n * math.pi * 2 + (math.random() - 0.5) * 0.5
		local len = R * (0.5 + math.random() * 0.4)
		local bend = (math.random() - 0.5) * 0.7
		local start = g + Vector3.new(math.cos(a), 0, math.sin(a)) * R * 0.12
		local mid = start + Vector3.new(math.cos(a), 0, math.sin(a)) * len * 0.55
		local stop = mid + Vector3.new(math.cos(a + bend), 0, math.sin(a + bend)) * len * 0.45
		for s, seg in ipairs({ { start, mid }, { mid, stop } }) do
			local b = Kit.Box()
			if b then
				b.Color3 = c.CrackColor
				table.insert(list, { B = b, A = seg[1], Z = seg[2], W = c.CrackWidth * (s == 1 and 1 or 0.7), Delay = (s - 1) * 0.06 })
			end
		end
	end
	if #list == 0 then
		return
	end
	local t0 = Kit.Clock()
	local life = c.CrackSeconds
	Kit.Anim(function(now)
		local t = now - t0
		if t >= life then
			for _, s in ipairs(list) do
				Kit.FreeBox(s.B)
			end
			return true
		end
		for _, s in ipairs(list) do
			local lt = t - s.Delay
			if lt <= 0 then
				s.B.Visible = false
			else
				local k = math.min(lt / 0.12, 1)
				local tip = s.A:Lerp(s.Z, k)
				local mid = (s.A + tip) / 2
				local len = (tip - s.A).Magnitude
				if len > 0.05 then
					s.B.CFrame = CFrame.lookAt(mid, tip) + Vector3.new(0, 0.16, 0)
					s.B.Size = Vector3.new(s.W, 0.08, len)
					s.B.Transparency = math.clamp((t - life * 0.55) / (life * 0.45), 0, 1) * 0.95 + 0.05
					s.B.Visible = true
				end
			end
		end
		return false
	end)
end

function Bursts.Slam(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Slam.Land
	local R = tonumber(ev.R) or 15
	local g = groundAt(P)
	Kit.Sound(c.Sound, P)
	Kit.Sound(c.Crack, P)
	Kit.Shake(g, c.Shake, math.max(60, R * (c.Shake.Range or 3)))
	if not Kit.Visible(P, R) then
		return
	end
	Kit.Shockwave(g, R * c.From, R * c.To, c.Rings, c.Seconds, c.Fade)
	local w = Kit.World()
	Kit.EmitRing("Dust", g, R * 0.55, 10, math.max(1, math.floor(c.Dust / 10)), w.Dust, math.clamp(R / 10, 1, 2.6))
	Kit.Emit("Dust", g + Vector3.new(0, 0.5, 0), math.ceil(c.Dust / 3), w.Dust, 1.6, UP)
	Kit.Dirt(g + Vector3.new(0, 0.5, 0), c.Chunks, c.ChunkSpeed, 1.1)
	cracks(g, R)
end

---------------------------------------------------------------- Impact / Land
function Bursts.Impact(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Charge.Impact
	local Z = math.clamp(tonumber(ev.Z) or 1, 0.3, 8)
	Kit.Sound(c.Sound, P, { Volume = math.clamp(0.7 + 0.15 * Z, 0.7, 1.4) })
	Kit.Shake(P, { Intensity = c.Shake.Intensity * math.min(Z, 3) ^ 0.5, Seconds = c.Shake.Seconds }, c.Shake.Range * math.min(Z, 3) ^ 0.5)
	if Kit.Visible(P, 3 * Z) and (isBoss(Z) or Kit.Burst()) then
		local g = groundAt(P)
		local w = Kit.World()
		Kit.EmitRing("Dust", g, 1.2 * Z, 6, math.max(1, math.floor(c.Dust / 6)), w.Dust, math.clamp(Z, 0.7, 2.6))
		Kit.Dirt(g + Vector3.new(0, 0.4, 0), c.Chunks + (isBoss(Z) and 4 or 0), c.ChunkSpeed, 0.6 * math.sqrt(Z))
		Kit.Emit("Spark", P, 6, Color3.fromRGB(255, 236, 200), 0.7)
	end
end

function Bursts.Land(ev)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Leap
	local Z = math.clamp(tonumber(ev.Z) or 1, 0.3, 8)
	local boss = isBoss(Z) or ev.WithSlam == true
	Kit.Sound(c.LandSound, P, { Volume = boss and 1.5 or 0.8 })
	-- a boss's landing also sends a Slam at the same spot (Data.MonsterPowers Leap.Boss.LandRadius; onBatch marks it
	-- WithSlam): that draws the ring, the rock, the cracks and the shake, so here only the dust it lands in
	if Kit.Visible(P, boss and 12 or 3) and (boss or Kit.Burst()) then
		local g = groundAt(P)
		local w = Kit.World()
		if ev.WithSlam then
			Kit.Emit("Dust", g + Vector3.new(0, 0.6, 0), c.LandDust, w.Dust, 2.2, UP)
		else
			Kit.EmitRing("Dust", g, 0.9 * Z, 5, math.max(1, math.floor(c.LandDust / 5)), w.Dust, math.clamp(Z, 0.5, 2.6))
		end
	end
end

---------------------------------------------------------------- Dive / Surface
-- A boss coming up also sends a Slam at the same spot (Burrow.Boss.EruptRadius; onBatch marks it WithSlam) with the
-- ring and the shake: its own surfacing is a column of dirt and dust thrown high. A boss going under (no slam) gets
-- the ring and the shake here.
local function erupt(ev, surfacing: boolean)
	local P = ev.P
	if not isVec(P) then
		return
	end
	local c = Cfg.Burrow.Erupt
	local Z = math.clamp(tonumber(ev.Z) or 1, 0.3, 8)
	local boss = isBoss(Z) or ev.WithSlam == true
	Kit.Sound(c.Sound, P, { Volume = boss and 1.4 or 0.8 })
	if boss and not surfacing then
		Kit.Shake(P, c.BossShake)
	end
	if not Kit.Visible(P, boss and c.BossRadius or 4) then
		return
	end
	if not boss and not Kit.Burst() then
		return
	end
	local g = groundAt(P)
	local w = Kit.World()
	local r = boss and c.BossRadius or 2.2 * Z
	if not (surfacing and ev.WithSlam) then
		Kit.Shockwave(g, r * 0.2, r, {
			{ Delay = 0, Width = boss and 1.6 or 0.8, Color = w.Dust:Lerp(c.Ring, 0.4), T = 0.15 },
		}, 0.3, 0.25)
	end
	Kit.Emit("Dust", g + Vector3.new(0, 0.3, 0), boss and c.Dust or math.ceil(c.Dust / 2), w.Dust, boss and 2 or 1.1 * math.sqrt(Z), UP)
	local speed = c.ChunkSpeed * (boss and (surfacing and 1.5 or 1.2) or 0.8)
	Kit.Chunks(g + Vector3.new(0, 0.3, 0), boss and c.BossChunks or c.Chunks, {
		Speed = speed, Color = w.Dirt, Material = Kit.Material(w.DirtMaterial), Size = (boss and 1.1 or 0.6) * math.sqrt(Z),
		Ground = g.Y, Up = surfacing and 1.4 or 0.9, Spread = boss and r * 0.3 or 0,
	})
end
function Bursts.Dive(ev)
	erupt(ev, false)
end
function Bursts.Surface(ev)
	erupt(ev, true)
end

---------------------------------------------------------------- Shot
function Bursts.Shot(ev)
	Shots.Fire(ev)
end

---------------------------------------------------------------- Enrage (called by MonsterFxController when a boss turns)
function Bursts.Enrage(model: Model, root: BasePart)
	local c = Cfg.Enrage
	local pos = root.Position
	Kit.Sound(c.Sound, pos)
	Kit.Shake(pos, c.Burst.Shake)
	if not Kit.Visible(pos, 20) then
		return
	end
	local h = tonumber(model:GetAttribute("RootHeight")) or 3
	local g = Vector3.new(pos.X, pos.Y - h, pos.Z)
	local scale = tonumber(model:GetAttribute("Scale")) or 3
	local R = 4 + 3 * scale
	Kit.Shockwave(g, R * 0.2, R, {
		{ Delay = 0, Width = 1.8, Color = c.Burst.Ring, T = 0.05 },
		{ Delay = 0.07, Width = 0.7, Color = c.Burst.Ring:Lerp(WHITE, 0.55), T = 0.3 },
		{ Delay = 0, Width = nil, Color = c.Color, T = 0.8 },
	}, 0.4, 0.3)
	Kit.Emit("Steam", pos + Vector3.new(0, h * 0.6, 0), c.Burst.Steam, c.SteamColor, math.clamp(scale / 2, 1, 2.6))
end

---------------------------------------------------------------- dispatch
local HANDLERS = {
	Heal = Bursts.Heal, Ward = Bursts.Ward, Shot = Bursts.Shot, Explode = Bursts.Explode, Pop = Bursts.Pop,
	Split = Bursts.Split, Summon = Bursts.Summon, Slam = Bursts.Slam, Dive = Bursts.Dive, Surface = Bursts.Surface,
	Impact = Bursts.Impact, Land = Bursts.Land,
}

-- A boss's leap landing and its surfacing come with a Slam at the same spot, in the same batch when it isn't full:
-- mark those Land / Surface events WithSlam, so they leave the ring, the rock and the shake to the Slam.
function Bursts.MarkSlams(batch)
	for _, ev in ipairs(batch) do
		if type(ev) == "table" and (ev.K == "Land" or ev.K == "Surface") and isVec(ev.P) then
			for _, o in ipairs(batch) do
				if type(o) == "table" and o.K == "Slam" and isVec(o.P) and (o.P - ev.P).Magnitude < 1 then
					ev.WithSlam = true
					break
				end
			end
		end
	end
end

function Bursts.Handle(ev)
	if type(ev) ~= "table" then
		return
	end
	local f = HANDLERS[ev.K]
	if f then
		local ok, err = pcall(f, ev)
		if not ok then
			warn("[MonsterFx] " .. tostring(ev.K) .. ": " .. tostring(err))
		end
	end
end

return Bursts
