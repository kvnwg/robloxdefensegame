-- TurretFx Replay: what the turrets on this client did in the last few seconds, filmed and played again in light (Instant Replay:
-- s:Film, s:Replay, s:Echo). While somebody films, Hz times a second it writes down where everything is that the turrets throw, send out or
-- reach with, and where the monsters are. Played again it is a pool of glowing blocks, the same shapes on the same way; the
-- turrets, their models and the monsters of now are not touched. A turret with Act.Films isn't filmed itself.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local Pools = require(script.Parent.Pools)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Replay = {}
local C = Cfg.Replay
local FAR = Kit.FAR
local NEON = Enum.Material.Neon

---------------------------------------------------------------- filming
local film, spare = {}, {} -- frames { T, N, P (parts), S (sizes), C (where), Mob = { [monster] = where } }, the oldest first
local till, next_ = 0, 0

local function note(f, p)
	local size = p.Size
	if f.N >= C.MaxFilmed or p.Transparency > 0.7 or math.max(size.X, size.Y, size.Z) < C.Small then return end
	local cf = p.CFrame
	if cf.Position.Y < -1000 then return end
	f.N += 1
	f.P[f.N], f.S[f.N], f.C[f.N] = p, size, cf
end

local function shoot(now: number, stages)
	local f = table.remove(spare) or { P = {}, S = {}, C = {}, Mob = {} }
	f.T, f.N = now, 0
	table.clear(f.Mob)
	for _, s in pairs(stages) do
		if s.Shown and not s.A.Films then
			for a in pairs(s.Actors) do
				if a.Seen then for _, e in ipairs(a.Parts) do note(f, e.Part) end end
			end
			for _, r in pairs(s.Ropes) do
				for i = 1, r.Used do if r.At[i] then note(f, r.Parts[i]) end end -- (those in the picture)
			end
			-- of the turret itself only what it reaches out with
			local at, near = s.Hitbox.Position, s.Hitbox.Size.X * 0.8
			for _, g in ipairs(s.List) do
				if g.To or (g.Long or 1) > 1.4 or (g.World.Position - at).Magnitude > near then
					for _, p in ipairs(g.Parts) do note(f, p) end
				end
			end
		end
	end
	Pools.Each(function(p) note(f, p) end)
	local mobs = workspace:FindFirstChild("Enemies")
	for _, m in ipairs(mobs and mobs:GetChildren() or {}) do
		local root = m:IsA("Model") and m.PrimaryPart
		if root then f.Mob[m] = root.CFrame end
	end
	table.insert(film, f)
	while film[1].T < now - C.Seconds do table.insert(spare, table.remove(film, 1)) end
end

-- Somebody is filming (each frame anew).
function Replay.Keep(now: number)
	till = now + 1
end

---------------------------------------------------------------- the light
local pool, lit = {}, 0

local function take(shape, size: Vector3, colour: Color3, alpha: number)
	if lit >= (Kit.Low() and math.floor(C.MaxLit * Cfg.LowShare) or C.MaxLit) then return nil end
	local p = table.remove(pool) or Kit.Part(size, colour, NEON)
	lit += 1
	if p.Shape ~= shape then p.Shape = shape end
	p.Size, p.Color, p.Transparency = size, colour, alpha
	return p
end

local function give(p, parts, cframes)
	lit -= 1
	table.insert(pool, p)
	table.insert(parts, p)
	table.insert(cframes, FAR)
end

-- how light a filmed part is drawn, 0 to 1; not two beside each other quite the same, or a paw would be one bright blot
local function lightOf(c: Color3, i: number): number
	return math.clamp((c.R * 0.3 + c.G * 0.59 + c.B * 0.11 - 0.22) * 1.25 - (i % 3) * 0.13, 0, 1)
end

local function shapeOf(p) return p:IsA("Part") and p.Shape or Enum.PartType.Block end

---------------------------------------------------------------- the last seconds again
local reels = {} -- { Film, T0, D, From, To, Lit = { [filmed part] = { Part, Seen } }, Look }

-- Plays the last `window` seconds in `seconds`, from `at` (server time) on. look = { Dark, Light (its two colours), Alpha }
function Replay.Play(at: number, wait: number, window: number, seconds: number, look)
	local cut = {}
	for _, f in ipairs(film) do if f.T >= at - window then table.insert(cut, f) end end
	if #cut < 2 then return end
	film = {} -- (these frames are the reel's now; filming goes on with others)
	table.insert(reels, { Film = cut, T0 = at + wait, D = seconds, I = 1, Lit = {}, Look = look })
end

local function run(r, now: number, parts, cframes): boolean
	local k = (now - r.T0) / r.D
	if k < 0 then return true end
	local list = r.Film
	if k >= 1 then
		for _, e in pairs(r.Lit) do give(e.Part, parts, cframes) end
		for _, f in ipairs(list) do
			table.clear(f.P) -- (it may keep no part from being thrown away)
			table.insert(spare, f)
		end
		return false
	end
	local t = list[1].T + (list[#list].T - list[1].T) * k
	while r.I < #list - 1 and list[r.I + 1].T <= t do r.I += 1 end
	local a, b = list[r.I], list[r.I + 1]
	if r.At ~= r.I then -- the next picture: who is on it
		r.At = r.I
		r.Next = {}
		for i = 1, b.N do r.Next[b.P[i]] = i end
		r.Mark = (r.Mark or 0) + 1
		for i = 1, a.N do
			local p = a.P[i]
			local e = r.Lit[p]
			if not e then
				local part = take(shapeOf(p), a.S[i], r.Look.Dark:Lerp(r.Look.Light, lightOf(p.Color, i)), r.Look.Alpha)
				if part then
					e = { Part = part, Size = a.S[i] }
					r.Lit[p] = e
				end
			end
			if e then e.Seen, e.I = r.Mark, i end
		end
		for p, e in pairs(r.Lit) do
			if e.Seen ~= r.Mark then
				give(e.Part, parts, cframes)
				r.Lit[p] = nil
			end
		end
	end
	local q = math.clamp((t - a.T) / math.max(b.T - a.T, 1e-3), 0, 1)
	for p, e in pairs(r.Lit) do
		local cf, size = a.C[e.I], a.S[e.I]
		local j = r.Next[p]
		if j then
			local cf2 = b.C[j]
			-- (so far in a tenth of a second: it went back to its pool and is another one now)
			if (cf2.Position - cf.Position).Magnitude < C.Jump then cf = cf:Lerp(cf2, q) end
		end
		if (size - e.Size).Magnitude > 0.08 * size.Magnitude then
			e.Size = size
			e.Part.Size = size
		end
		table.insert(parts, e.Part)
		table.insert(cframes, cf)
	end
	return true
end

---------------------------------------------------------------- one monster as it was
local echoes = {} -- { M, Way, T0, D, Body = { { Part, Off } }, Look, Done }

-- The way monster m came in the last `ago` seconds, up to where it is. Stood it still, it comes from `out` studs away at angle `turn`.
local function wayOf(m, now: number, ago: number, out: number, turn: number)
	local root = m.PrimaryPart
	local way = {}
	for _, f in ipairs(film) do
		if f.T >= now - ago and f.Mob[m] then table.insert(way, f.Mob[m].Position) end
	end
	local here = root.Position
	local far = way[1] and (Vector3.new(way[1].X - here.X, 0, way[1].Z - here.Z)).Magnitude or 0
	if far < out * 0.5 then
		way = { here + Vector3.new(math.cos(turn), 0, math.sin(turn)) * out }
	end
	table.insert(way, here)
	return way
end

-- Monster m as it was `ago` seconds ago, in light, runs the way it came and into itself after `seconds`. look = { Dark, Light, Alpha,
-- Out, Turn, Done(at) }. Returns false when there is no light left for it.
function Replay.Echo(at: number, m, ago: number, seconds: number, look): boolean
	local root = m.PrimaryPart
	if not root then return false end
	-- its body: the biggest parts of it, as it stands now
	local big = {}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root and p.Transparency < 0.6 then
			table.insert(big, { P = p, V = p.Size.X * p.Size.Y * p.Size.Z })
		end
	end
	table.sort(big, function(x, y) return x.V > y.V end)
	local body = {}
	for i = 1, math.min(#big, C.Body) do
		local p = big[i].P
		local part = take(shapeOf(p), p.Size, look.Dark:Lerp(look.Light, lightOf(p.Color, i)), look.Alpha)
		if part then table.insert(body, { Part = part, Off = root.CFrame:ToObjectSpace(p.CFrame) }) end
	end
	if #body == 0 then return false end
	table.insert(echoes, { M = m, Way = wayOf(m, at, ago, look.Out, look.Turn), T0 = at, D = seconds, Body = body, Look = look, High = root.Size.Y })
	return true
end

local function runEcho(e, now: number, parts, cframes): boolean
	local k = (now - e.T0) / e.D
	local root = e.M.PrimaryPart
	local n = #e.Way
	if k >= 1 then
		for _, b in ipairs(e.Body) do give(b.Part, parts, cframes) end
		if e.Look.Done then e.Look.Done(e.Last or e.Way[n]) end
		return false
	end
	local q = math.max(k, 0) ^ 1.7 -- slowly at first, then it sees where it is going
	local x = 1 + q * (n - 1)
	local i = math.min(math.floor(x), n - 1)
	local p = e.Way[i]:Lerp(e.Way[i + 1], x - i)
	if root then p += (root.Position - e.Way[n]) * q end -- (it has walked on meanwhile)
	local d = e.Last and p - e.Last or e.Way[n] - e.Way[1]
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude > 0.02 then e.Dir = d.Unit end
	e.Last = p
	local step = now * 11 + e.T0 * 7
	local cf = CFrame.lookAt(p, p + (e.Dir or Vector3.zAxis)) * CFrame.new(0, math.abs(math.sin(step)) * 0.16 * e.High, 0) * CFrame.Angles(math.rad(-16 * math.min(k * 3, 1)), 0, math.sin(step) * 0.12)
	for _, b in ipairs(e.Body) do
		table.insert(parts, b.Part)
		table.insert(cframes, cf * b.Off)
	end
	return true
end

---------------------------------------------------------------- every frame
-- stages: every turret with a show ([model] = its Stage). What moved is on the frame's list already; the light goes on it, too.
function Replay.Step(now: number, stages, parts, cframes)
	if now < till and now >= next_ then
		next_ = now + 1 / C.Hz
		shoot(now, stages)
	elseif now > till and #film > 0 then
		film, spare = {}, {}
	end
	for i = #reels, 1, -1 do if not run(reels[i], now, parts, cframes) then table.remove(reels, i) end end
	for i = #echoes, 1, -1 do if not runEcho(echoes[i], now, parts, cframes) then table.remove(echoes, i) end end
end

function Replay.Counts(): (number, number)
	return lit, #film
end

return Replay
