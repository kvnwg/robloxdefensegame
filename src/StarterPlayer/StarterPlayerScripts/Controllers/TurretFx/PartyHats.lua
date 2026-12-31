-- PartyHats: the paper hats of the Party Cake while somebody pilots it (Controllers.TurretShows.PartyCake and TurretPilots.PartyCake; who gets one:
-- Util.HatLine). A stack of them hangs over the pilot's hand and sways after it; the lowest one drops on whoever is swept over, and a rocket takes it
-- off again.
--   Props(show)                    Hat1 to Hat5, into show.Props
--   Stack(s, at, first, last)      every frame: hats number first to last hang over that point (the pilot's own screen); Stack(s): no stack
--   Give(s, i, monster, from)      hat number i goes onto its head: out of the stack, or from that point
--   Off(s, monster, blow)          the top one flies off (nil: all hats of all of them); blow = how hard
--   Step(s, dt, now), Cleanup(s)
-- s.Hats = { [how] = { A, I, M = whose, J = which one up on that head, From, T0, Size, Part, At } (worn or falling) }, s.Tower = { [i] = { A, P } }
local Heads = require(script.Parent.Heads)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local WAX = { hex("e8413f"), hex("3f8fe8"), hex("8a55d6"), hex("ff8a2b"), hex("3fb85a") } -- the candles' colours (TurretModels.PartyCake)
local PALE = { hex("ffc9bf"), hex("cfe7ff"), hex("e2ccff"), hex("ffe39a"), hex("ccf6c4") }
local CREAM, GOLD = hex("fff6e6"), hex("ffd257")
local DROP = 0.2     -- seconds from the stack onto a head
local HIGH = 1.55    -- a hat's height, 1 = as wide as it is from the middle to the rim
local NEST = 0.52    -- so much of a hat shows under the next one in the stack
local TALL = 9       -- studs the stack is high at most (then they sit closer)
local HANG = 5.4     -- studs the lowest one hangs over the ground: over their heads
local SIZE = 1.7     -- in the stack
local GRAVITY = 60

local PartyHats = {}

function PartyHats.Props(P)
	for i = 1, 5 do
		P["Hat" .. i] = function(k) -- 2 across, its rim at 0
			k:Disc(nil, "Rim", 0, 0.08, 0, 2.05, 0.16, CREAM)
			k:Disc(nil, "Cone", 0, 0.4, 0, 1.66, 0.5, WAX[i])
			k:Disc(nil, "Band", 0, 0.86, 0, 1.2, 0.44, PALE[i])
			k:Disc(nil, "Cone", 0, 1.28, 0, 0.74, 0.44, WAX[i])
			k:Ball(nil, "Pom", 0, 1.68, 0, 0.62, GOLD)
		end
	end
end

local function prop(i) return "Hat" .. (i - 1) % 5 + 1 end

function PartyHats.Stack(s, at, first, last)
	s.Tower = s.Tower or {}
	for i, h in pairs(s.Tower) do
		if not at or i < first or i > last then
			s:Free(h.A)
			s.Tower[i] = nil
		end
	end
	s.TowerAt, s.TowerFirst, s.TowerLast, s.TowerN = at, first, last, last
	if not at then return end
	for i = first, last do
		if not s.Tower[i] then
			local a = s:Actor(prop(i), 0)
			-- (they come from the cake, one after the other)
			if a then s.Tower[i] = { A = a, P = s:Point("Top", 0, 6.4, 0), T0 = s.At + (i - first) * 0.018 } end
		end
	end
end

function PartyHats.Give(s, i, m, from)
	s.Hats = s.Hats or {}
	local root = m and m.Parent and m.PrimaryPart
	local was = s.Tower and s.Tower[i]
	if was then s.Tower[i] = nil end
	if not root then
		if was then s:Free(was.A) end
		return
	end
	local a = was and was.A or s:Actor(prop(i), 0)
	if not a then return end
	local part, off, wide = Heads.Of(m)
	local j = 0
	for _, h in ipairs(s.Hats) do if h.M == m and not h.V then j += 1 end end
	table.insert(s.Hats, { A = a, I = i, M = m, J = j, From = was and was.P or from, T0 = s.At, Part = part, Off = off, Size = math.clamp(wide * 0.62, 0.95, 3.4), Turn = i * 2.4 })
end

function PartyHats.Off(s, m, blow: number?)
	local best = nil
	for _, h in ipairs(s.Hats or {}) do
		if (m == nil or h.M == m) and not h.V then
			if m == nil then
				h.V, h.T0 = V3(math.random() - 0.5, 0.6, math.random() - 0.5) * 12, s.At
			elseif not best or h.J > best.J then best = h end
		end
	end
	if best then
		local a = math.random() * 6.28
		best.V, best.T0 = V3(math.cos(a) * 7, 24 + 8 * math.random(), sin(a) * 7) * (blow or 1), s.At
	end
end

function PartyHats.Step(s, dt: number, now: number)
	-- the stack: the lowest one hangs from your hand, every other one goes after the one under it
	if s.Tower and s.TowerAt then
		local under, n = nil, 0
		local step = math.min(NEST * HIGH * SIZE, TALL / math.max(s.TowerN or 1, 1))
		for i = s.TowerFirst, s.TowerLast do
			local h = s.Tower[i]
			if h and now >= h.T0 then
				n += 1
				local to = under and under.P or s.TowerAt
				local k = 1 - math.exp(-(under and 26 or 40) * dt)
				local up = s.TowerAt.Y + HANG + (n - 1) * step + 0.18 * sin(now * 5)
				h.P = V3(h.P.X + (to.X - h.P.X) * k, h.P.Y + (up - h.P.Y) * (1 - math.exp(-16 * dt)), h.P.Z + (to.Z - h.P.Z) * k)
				-- (it leans the way the stack does)
				local lean = under and h.P - under.P or V3(0, 1, 0)
				local side = V3(math.clamp(lean.X, -0.6, 0.6), 0, math.clamp(lean.Z, -0.6, 0.6))
				h.A.CF = CF(h.P) * ANG(side.Z * 0.9, 0, -side.X * 0.9) * ANG(0, i * 2.4, 0)
				h.A.Size += (SIZE - h.A.Size) * (1 - math.exp(-14 * dt))
				under = h
			end
		end
	end
	for i = #(s.Hats or {}), 1, -1 do
		local h = s.Hats[i]
		local t = now - h.T0
		if h.V then -- off it goes
			if t > 0.75 then
				s:Free(h.A)
				table.remove(s.Hats, i)
			else
				local p = h.At and h.At.Position or h.From
				h.A.CF = CF(p + h.V * t - V3(0, GRAVITY / 2 * t * t, 0)) * (h.At and h.At.Rotation or CFrame.identity) * ANG(t * 9, h.Turn, t * 7)
				h.A.Size = h.Size * math.min((0.75 - t) / 0.2, 1)
			end
		elseif not (h.M.Parent and h.Part.Parent) then -- (its monster is gone: the hat stays behind for a moment)
			h.V, h.T0 = V3(math.random() - 0.5, 1.2, math.random() - 0.5) * 11, now
		else
			local k = math.clamp(t / DROP, 0, 1)
			local on = h.Part.CFrame * h.Off
			local lean = rad(7) * sin(now * 6 + h.Turn) + (k < 1 and 0 or rad(24) * math.exp(-(t - DROP) * 9) * sin((t - DROP) * 30))
			h.At = on * CF(0, h.J * HIGH * 0.62 * h.Size - 0.1 * h.Size, 0) * ANG(lean, h.Turn, lean * 0.7)
			if k < 1 then
				local from = h.From or h.At.Position + V3(0, 6, 0)
				h.A.CF = CF(from:Lerp(h.At.Position, k * k * (3 - 2 * k)) + V3(0, 3 * sin(k * math.pi), 0)) * ANG(0, h.Turn + 9 * (1 - k), 0)
				h.A.Size = SIZE + (h.Size * 1.25 - SIZE) * k
			else
				h.A.CF = h.At
				h.A.Size = h.Size * (1 + 0.25 * math.exp(-(t - DROP) * 14))
			end
		end
	end
end

function PartyHats.Cleanup(s)
	for _, h in ipairs(s.Hats or {}) do s:Free(h.A) end
	for _, h in pairs(s.Tower or {}) do s:Free(h.A) end
	s.Hats, s.Tower, s.TowerAt = nil, nil, nil
end

return PartyHats
