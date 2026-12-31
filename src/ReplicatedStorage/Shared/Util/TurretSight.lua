--!native
--[[
TurretSight: turrets need a clear line (D38, user request 2026-12-19: "make it so that turrets cant shoot through walls,
except for the structure they're standing on, make sure their range indicator shows their blind spots").

A turret hits a monster only if the straight line from its eye (its hitbox centre + Sight.EyeUp, where its range has
always been measured from) to the monster's centre, or to its head, crosses no sight box. A monster whose head shows
over a wall can be hit; flyers above a wall too.
Sight boxes (GameConfig.Placement.Sight.Kinds): upright boxes turned like the structure.
  "Box"    the hitbox (walls, barricades, rooms, barracks)
  "Cells"  a fortress (item.Fortress): one box per standing room, as high as that room (a room cut down to the deck is
           only that high; a fallen room and its rubble don't block)
  "Deck"   only the top DeckThickness studs of the hitbox (platforms: shots pass under the deck, between the legs)
  "Solids" only item.Solids at full height (axe arches' legs, lightning fences' pylons: shots pass through the gaps)
  false    nothing (spiked rings, launch pads, war bells, flame braziers: low or open)
  A castle part (item.Sight, Util.CastleBody) has boxes of its own, cut down to what still stands of it.
Turrets never block. The structure a turret is mounted on and everything holding that one up (Chain, the same rule as
PlacementService restsOn) never block that turret, so a roof turret shoots down past its own building and a turret on a
wall slot through that wall. A box the eye is inside never blocks.

Used by the server (TurretService through PlacementService:SightPieces / SightSkip) and by the client
(Controllers.SightShade, which shades a range ring's blind spots with Shade), so the ring shows the rule the server
applies. Pure maths on plain numbers; tests: tools/sight/test_sight.luau (Lune).

  Piece(key, cf, size, item, kind, cells?, standing?) -> piece { Key, X, Y, Z, UX, UZ, VX, VZ, SX, SY, SZ, Bottom, Top, Cells?,
      DeckTop?, Boxes }   cf only needs Position, XVector, ZVector. cells: a fortress's rooms { X, Z, Half, H, Dead, Deck };
      standing: how high a castle part still stands, 0..1 (CastleBody.Standing)
  Chain(pieces, host, eyeY?) -> { [piece] = true }: host and everything holding it up (Sight.Joined: and what is joined
      to those, under the eye)
  View(ex, ey, ez, pieces, skip?, reach, bins?) -> a turret's view: the boxes within reach in angle buckets
  Sees(view, x, y, z, headY) -> can it hit a monster with its centre at (x, y, z) and its head at headY?
  Clear(view, x, y, z) -> is the line to that point clear?
  FirstHit(view, x, y, z) -> the share (0..1) of the line from the eye to that point at which it first meets a box, or nil
  Shade(view, range, groundY) -> the triangles { ax, az, bx, bz, cx, cz } (flat, world x/z) the turret can't hit inside
      its range, for a monster Ring.CentreY / Ring.HeadY above groundY
TurretSight.Tests counts box tests (for measuring the cost).
]]

local RS = game:GetService("ReplicatedStorage")
local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))

local P = GameConfig.Placement
local CFG = P.Sight or {}
local RING = CFG.Ring or {}
local FALL = P.Fall or {}
local TOL = FALL.Tolerance or 0.35
local MIN_AREA = FALL.MinOverlapArea or 1

local sqrt, abs, atan2, floor, cos, sin, min, max = math.sqrt, math.abs, math.atan2, math.floor, math.cos, math.sin, math.min, math.max
local PI = math.pi
local TAU = PI * 2
local HUGE = math.huge
local CORNERS = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }

local TurretSight = {}
TurretSight.Tests = 0

---------------------------------------------------------------- boxes
local function newBox(key, x, z, ux, uz, vx, vz, hx, hz, y0, y1)
	return { Key = key, X = x, Z = z, UX = ux, UZ = uz, VX = vx, VZ = vz, HX = hx, HZ = hz, Y0 = y0, Y1 = y1,
		R = sqrt(hx * hx + hz * hz) }
end

-- how a structure blocks: "Cells", "Box", "Deck", "Solids" or false
function TurretSight.Mode(item, kind)
	if type(item) ~= "table" or item.Category == "Turret" then return false end
	if item.Fortress then return "Cells" end
	local m = (CFG.Kinds or {})[kind or item.Kind or ""]
	if m == nil then return "Box" end
	return m
end

function TurretSight.Piece(key, cf, size, item, kind, cells, standing)
	local pos, xv, zv = cf.Position, cf.XVector, cf.ZVector
	local p = {
		Key = key, X = pos.X, Y = pos.Y, Z = pos.Z, UX = xv.X, UZ = xv.Z, VX = zv.X, VZ = zv.Z,
		SX = size.X, SY = size.Y, SZ = size.Z, Bottom = pos.Y - size.Y / 2, Top = pos.Y + size.Y / 2, Boxes = {},
	}
	local F = type(item) == "table" and item.Fortress or nil
	if F and cells then
		p.Cells = cells
		p.DeckTop = p.Bottom + (F.Deck or size.Y)
	end
	local mode = TurretSight.Mode(item, kind)
	local b = p.Boxes
	if type(item) == "table" and item.Sight then
		local up = size.Y * (standing or 1)
		for _, s in ipairs(item.Sight) do
			local top = min(s.Y1, up)
			if top > s.Y0 then
				table.insert(b, newBox(key, p.X + p.UX * s.X + p.VX * s.Z, p.Z + p.UZ * s.X + p.VZ * s.Z, p.UX, p.UZ, p.VX, p.VZ,
					s.W / 2, s.D / 2, p.Bottom + s.Y0, p.Bottom + top))
			end
		end
		return p
	end
	if mode == "Cells" and cells then
		local deck = F.Deck or size.Y
		for _, c in ipairs(cells) do
			if not c.Dead then
				local cx = p.X + p.UX * c.X + p.VX * c.Z
				local cz = p.Z + p.UZ * c.X + p.VZ * c.Z
				table.insert(b, newBox(key, cx, cz, p.UX, p.UZ, p.VX, p.VZ, c.Half, c.Half, p.Bottom,
					p.Bottom + (c.Deck and deck or c.H)))
			end
		end
	elseif mode == "Box" or mode == "Cells" then -- (a fortress without its rooms: its whole box)
		table.insert(b, newBox(key, p.X, p.Z, p.UX, p.UZ, p.VX, p.VZ, size.X / 2, size.Z / 2, p.Bottom, p.Top))
	elseif mode == "Deck" then
		table.insert(b, newBox(key, p.X, p.Z, p.UX, p.UZ, p.VX, p.VZ, size.X / 2, size.Z / 2,
			p.Top - (CFG.DeckThickness or 1), p.Top))
	elseif mode == "Solids" and item.Solids then
		for _, s in ipairs(item.Solids) do
			local cx = p.X + p.UX * s.X + p.VX * s.Z
			local cz = p.Z + p.UZ * s.X + p.VZ * s.Z
			table.insert(b, newBox(key, cx, cz, p.UX, p.UZ, p.VX, p.VZ, s.W / 2, s.D / 2, p.Bottom, p.Top))
		end
	end
	return p
end

---------------------------------------------------------------- what holds a piece up (PlacementService restsOn)
-- world-space footprint rect (PlacementService rectOf)
local function rect(p)
	local hx = abs(p.UX) * p.SX / 2 + abs(p.VX) * p.SZ / 2
	local hz = abs(p.UZ) * p.SX / 2 + abs(p.VZ) * p.SZ / 2
	return p.X - hx, p.X + hx, p.Z - hz, p.Z + hz
end

local function overlapArea(a, b)
	local ax0, ax1, az0, az1 = rect(a)
	local bx0, bx1, bz0, bz1 = rect(b)
	local w, d = min(ax1, bx1) - max(ax0, bx0), min(az1, bz1) - max(az0, bz0)
	if w <= 0.25 or d <= 0.25 then return 0 end
	return w * d
end

-- does o's footprint cover enough of a standing room of fortress q (FortressDeck.RectIn / Overlap)?
local function onDeck(o, q)
	local x0, x1, z0, z1 = HUGE, -HUGE, HUGE, -HUGE
	for _, k in ipairs(CORNERS) do
		local lx, lz = k[1] * o.SX / 2, k[2] * o.SZ / 2
		local rx = o.X + o.UX * lx + o.VX * lz - q.X
		local rz = o.Z + o.UZ * lx + o.VZ * lz - q.Z
		local qx, qz = rx * q.UX + rz * q.UZ, rx * q.VX + rz * q.VZ
		x0, x1, z0, z1 = min(x0, qx), max(x1, qx), min(z0, qz), max(z1, qz)
	end
	for _, c in ipairs(q.Cells) do
		if not c.Dead then
			local w = min(x1, c.X + c.Half) - max(x0, c.X - c.Half)
			local d = min(z1, c.Z + c.Half) - max(z0, c.Z - c.Half)
			if w > 0.25 and d > 0.25 and w * d >= MIN_AREA then return true end
		end
	end
	return false
end

-- does piece o stand on piece q?
function TurretSight.RestsOn(o, q)
	if o == q then return false end
	if q.Cells then return abs(q.DeckTop - o.Bottom) <= TOL and onDeck(o, q) end
	return abs(q.Top - o.Bottom) <= TOL and overlapArea(o, q) >= MIN_AREA
end

-- are o and q side by side (their footprints and heights within j studs of each other, world axes)?
local function joined(o, q, j)
	local ax0, ax1, az0, az1 = rect(o)
	local bx0, bx1, bz0, bz1 = rect(q)
	return bx0 <= ax1 + j and bx1 >= ax0 - j and bz0 <= az1 + j and bz1 >= az0 - j
		and q.Bottom <= o.Top + j and q.Top >= o.Bottom - j
end

-- host and everything holding it up. With Sight.Joined (off: the user's rule is "the structure they're standing on")
-- also every structure joined to those whose top is under the eye (eyeY), as the gunner's see-through (Data.Manning).
function TurretSight.Chain(pieces, host, eyeY)
	local set = {}
	if not host then return set end
	set[host] = true
	local join = CFG.Joined and eyeY
	local J = CFG.JoinStuds or 1
	local list, i = { host }, 1
	while i <= #list do
		local o = list[i]
		for _, q in ipairs(pieces) do
			if not set[q] and (TurretSight.RestsOn(o, q) or (join and q.Top <= eyeY and joined(o, q, J))) then
				set[q] = true
				table.insert(list, q)
			end
		end
		i += 1
	end
	return set
end

---------------------------------------------------------------- the line test
-- Where the segment a -> b first meets box bx (share 0..1 of the way), or nil (slab test in the box's frame).
local function hit(ax, ay, az, bx, by, bz, box)
	TurretSight.Tests += 1
	local rx, rz = ax - box.X, az - box.Z
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local t0, t1 = 0, 1
	-- the box's own x
	local l, d, h = rx * box.UX + rz * box.UZ, dx * box.UX + dz * box.UZ, box.HX
	if d > -1e-9 and d < 1e-9 then
		if l < -h or l > h then return nil end
	else
		local ta, tb = (-h - l) / d, (h - l) / d
		if ta > tb then ta, tb = tb, ta end
		if ta > t0 then t0 = ta end
		if tb < t1 then t1 = tb end
		if t0 > t1 then return nil end
	end
	-- its z
	l, d, h = rx * box.VX + rz * box.VZ, dx * box.VX + dz * box.VZ, box.HZ
	if d > -1e-9 and d < 1e-9 then
		if l < -h or l > h then return nil end
	else
		local ta, tb = (-h - l) / d, (h - l) / d
		if ta > tb then ta, tb = tb, ta end
		if ta > t0 then t0 = ta end
		if tb < t1 then t1 = tb end
		if t0 > t1 then return nil end
	end
	-- height
	if dy > -1e-9 and dy < 1e-9 then
		if ay < box.Y0 or ay > box.Y1 then return nil end
	else
		local ta, tb = (box.Y0 - ay) / dy, (box.Y1 - ay) / dy
		if ta > tb then ta, tb = tb, ta end
		if ta > t0 then t0 = ta end
		if tb < t1 then t1 = tb end
		if t0 > t1 then return nil end
	end
	return t0
end
TurretSight.Hit = hit

---------------------------------------------------------------- a turret's view
function TurretSight.View(ex, ey, ez, pieces, skip, reach, bins)
	local n = bins or CFG.Bins or 180
	local v = { X = ex, Y = ey, Z = ez, N = n, Scale = n / TAU, Bins = {}, Entries = {}, Count = 0, Reach = reach }
	for _, p in ipairs(pieces) do
		if not (skip and skip[p]) then
			for _, b in ipairs(p.Boxes) do
				local dx, dz = b.X - ex, b.Z - ez
				if sqrt(dx * dx + dz * dz) - b.R <= reach then
					-- the eye in the box's frame
					local lx, lz = -dx * b.UX - dz * b.UZ, -dx * b.VX - dz * b.VZ
					local over = abs(lx) <= b.HX and abs(lz) <= b.HZ -- the eye is over (or under) its footprint
					if not (over and ey >= b.Y0 and ey <= b.Y1) then -- a box the eye is inside never blocks
						local ox, oz = max(abs(lx) - b.HX, 0), max(abs(lz) - b.HZ, 0)
						local e = { Box = b, Near2 = ox * ox + oz * oz }
						local lo, hi
						if over then
							lo, hi = -PI, PI
						else
							local c = atan2(dz, dx)
							local dmin, dmax = HUGE, -HUGE
							for _, k in ipairs(CORNERS) do
								local wx = dx + b.UX * k[1] * b.HX + b.VX * k[2] * b.HZ
								local wz = dz + b.UZ * k[1] * b.HX + b.VZ * k[2] * b.HZ
								local a = atan2(wz, wx) - c
								if a > PI then a -= TAU elseif a < -PI then a += TAU end
								if a < dmin then dmin = a end
								if a > dmax then dmax = a end
							end
							lo, hi = c + dmin, c + dmax
						end
						e.Lo, e.Hi = lo, hi
						local i0, i1 = floor((lo + PI) * v.Scale), floor((hi + PI) * v.Scale)
						if hi - lo >= TAU - 1e-9 then i0, i1 = 0, n - 1 end
						for i = i0, i1 do
							local k = i % n + 1
							local bin = v.Bins[k]
							if not bin then
								bin = {}
								v.Bins[k] = bin
							end
							table.insert(bin, e)
						end
						table.insert(v.Entries, e)
						v.Count += 1
					end
				end
			end
		end
	end
	return v
end

local function binOf(v, dx, dz)
	return v.Bins[floor((atan2(dz, dx) + PI) * v.Scale) % v.N + 1]
end

function TurretSight.Clear(v, x, y, z)
	if v.Count == 0 then return true end
	local dx, dz = x - v.X, z - v.Z
	local bin = binOf(v, dx, dz)
	if not bin then return true end
	local d2 = dx * dx + dz * dz
	for i = 1, #bin do
		local e = bin[i]
		if d2 > e.Near2 and hit(v.X, v.Y, v.Z, x, y, z, e.Box) then return false end
	end
	return true
end

function TurretSight.Sees(v, x, y, z, headY)
	if v.Count == 0 then return true end
	local dx, dz = x - v.X, z - v.Z
	local bin = binOf(v, dx, dz)
	if not bin then return true end
	local d2 = dx * dx + dz * dz
	local ex, ey, ez = v.X, v.Y, v.Z
	local blocked = false
	for i = 1, #bin do
		local e = bin[i]
		if d2 > e.Near2 and hit(ex, ey, ez, x, y, z, e.Box) then
			blocked = true
			break
		end
	end
	if not blocked then return true end
	if not headY or headY == y then return false end
	for i = 1, #bin do
		local e = bin[i]
		if d2 > e.Near2 and hit(ex, ey, ez, x, headY, z, e.Box) then return false end
	end
	return true
end

function TurretSight.FirstHit(v, x, y, z)
	if v.Count == 0 then return nil end
	local dx, dz = x - v.X, z - v.Z
	local bin = binOf(v, dx, dz)
	if not bin then return nil end
	local d2 = dx * dx + dz * dz
	local best
	for i = 1, #bin do
		local e = bin[i]
		if d2 > e.Near2 then
			local t = hit(v.X, v.Y, v.Z, x, y, z, e.Box)
			if t and (not best or t < best) then best = t end
		end
	end
	return best
end

---------------------------------------------------------------- blind spots for the range ring
-- the stretch [sIn, sOut] (studs along the flat ray from the eye in direction dx, dz) over box b's footprint, or nil
local function raySpan(ex, ez, dx, dz, b)
	local rx, rz = ex - b.X, ez - b.Z
	local t0, t1 = 0, HUGE
	local l, d, h = rx * b.UX + rz * b.UZ, dx * b.UX + dz * b.UZ, b.HX
	if d > -1e-12 and d < 1e-12 then
		if l < -h or l > h then return nil end
	else
		local ta, tb = (-h - l) / d, (h - l) / d
		if ta > tb then ta, tb = tb, ta end
		if ta > t0 then t0 = ta end
		if tb < t1 then t1 = tb end
		if t0 > t1 then return nil end
	end
	l, d, h = rx * b.VX + rz * b.VZ, dx * b.VX + dz * b.VZ, b.HZ
	if d > -1e-12 and d < 1e-12 then
		if l < -h or l > h then return nil end
	else
		local ta, tb = (-h - l) / d, (h - l) / d
		if ta > tb then ta, tb = tb, ta end
		if ta > t0 then t0 = ta end
		if tb < t1 then t1 = tb end
		if t0 > t1 then return nil end
	end
	return t0, t1
end
TurretSight.RaySpan = raySpan

-- Along one flat ray: a box over [sIn, sOut] that spans heights y0..y1 hides a target at height h (eye at eyeY) when
-- the target is between the two returned distances (b = math.huge: to the end of the range), or never (nil). The
-- vertical plane through the ray cuts an upright box in a rectangle, so this is exact.
function TurretSight.Shadow(sIn, sOut, y0, y1, eyeY, h)
	local dh = h - eyeY
	if dh < -1e-9 then -- the target is below the eye
		local ya, yb = max(y0, h), min(y1, eyeY)
		if ya > yb or ya >= eyeY - 1e-9 then return nil end
		local a = sIn * (eyeY - h) / (eyeY - ya)
		local b = yb < eyeY - 1e-9 and sOut * (eyeY - h) / (eyeY - yb) or HUGE
		return a, b
	elseif dh > 1e-9 then -- above it
		local ya, yb = max(y0, eyeY), min(y1, h)
		if ya > yb or yb <= eyeY + 1e-9 then return nil end
		local a = sIn * dh / (yb - eyeY)
		local b = ya > eyeY + 1e-9 and sOut * dh / (ya - eyeY) or HUGE
		return a, b
	end
	if y0 <= eyeY and eyeY <= y1 then return sIn, HUGE end
	return nil
end

-- sorted, merged copy of a list of { a, b }
local function union(list)
	if #list < 2 then return list end
	table.sort(list, function(p, q) return p[1] < q[1] end)
	local out = { { list[1][1], list[1][2] } }
	for i = 2, #list do
		local cur, last = list[i], out[#out]
		if cur[1] <= last[2] then
			if cur[2] > last[2] then last[2] = cur[2] end
		else
			table.insert(out, { cur[1], cur[2] })
		end
	end
	return out
end

local function intersect(u, w)
	local out, i, j = {}, 1, 1
	while i <= #u and j <= #w do
		local a, b = max(u[i][1], w[j][1]), min(u[i][2], w[j][2])
		if a < b then table.insert(out, { a, b }) end
		if u[i][2] < w[j][2] then i += 1 else j += 1 end
	end
	return out
end

-- the blind stretches along the flat ray at angle th: { { a, b }, ... } within [0, range]
local function blindAt(v, th, range, hc, hh, minLen)
	local dx, dz = cos(th), sin(th)
	local bin = binOf(v, dx, dz)
	if not bin then return {} end
	local uc, uh = {}, {}
	for _, e in ipairs(bin) do
		local b = e.Box
		local sIn, sOut = raySpan(v.X, v.Z, dx, dz, b)
		if sIn and sIn < range then
			local a, z = TurretSight.Shadow(sIn, sOut, b.Y0, b.Y1, v.Y, hc)
			if a and a < range then table.insert(uc, { a, min(z, range) }) end
			a, z = TurretSight.Shadow(sIn, sOut, b.Y0, b.Y1, v.Y, hh)
			if a and a < range then table.insert(uh, { a, min(z, range) }) end
		end
	end
	if #uc == 0 or #uh == 0 then return {} end
	local out = {}
	for _, s in ipairs(intersect(union(uc), union(uh))) do
		if s[2] - s[1] >= minLen then table.insert(out, s) end
	end
	return out
end
TurretSight.BlindAt = blindAt

-- Douglas-Peucker on points { x, z, th }: keeps the ends and every point farther than tol from the line it would leave
local function simplify(pts, tol)
	local n = #pts
	if n <= 2 then return pts end
	local keep = { [1] = true, [n] = true }
	local stack = { { 1, n } }
	while #stack > 0 do
		local seg = table.remove(stack)
		local i0, i1 = seg[1], seg[2]
		local ax, az, bx, bz = pts[i0][1], pts[i0][2], pts[i1][1], pts[i1][2]
		local lx, lz = bx - ax, bz - az
		local len = sqrt(lx * lx + lz * lz)
		local far, fi = -1, nil
		for i = i0 + 1, i1 - 1 do
			local px, pz = pts[i][1] - ax, pts[i][2] - az
			local d = len > 1e-9 and abs(px * lz - pz * lx) / len or sqrt(px * px + pz * pz)
			if d > far then far, fi = d, i end
		end
		if fi and far > tol then
			keep[fi] = true
			table.insert(stack, { i0, fi })
			table.insert(stack, { fi, i1 })
		end
	end
	local out = {}
	for i = 1, n do
		if keep[i] then table.insert(out, pts[i]) end
	end
	return out
end

-- the strip between an inner and an outer line (both in angle order, same first and last angle) as triangles
local function zipper(inner, outer, tris)
	local i, o = 1, 1
	while i < #inner or o < #outer do
		if o >= #outer or (i < #inner and inner[i + 1][3] <= outer[o + 1][3]) then
			table.insert(tris, { inner[i][1], inner[i][2], inner[i + 1][1], inner[i + 1][2], outer[o][1], outer[o][2] })
			i += 1
		else
			table.insert(tris, { inner[i][1], inner[i][2], outer[o][1], outer[o][2], outer[o + 1][1], outer[o + 1][2] })
			o += 1
		end
	end
end

-- The parts of the range the turret can't hit for a monster standing on groundY, as flat triangles (world x/z).
-- Returns tris, info { Samples, Strands }.
function TurretSight.Shade(v, range, groundY, opts)
	opts = opts or RING
	local tris = {}
	if v.Count == 0 or range <= 0 then return tris, { Samples = 0, Strands = 0 } end
	local hc, hh = groundY + (opts.CentreY or 2.5), groundY + (opts.HeadY or 4.5)
	local minLen = opts.MinLength or 0.5
	-- the angles: an even spread plus every box's edges and corners (the outline bends only there)
	local angles = {}
	local n = opts.Samples or 180
	for i = 0, n - 1 do table.insert(angles, -PI + i / n * TAU) end
	local eps = 1e-4
	local function addAngle(a)
		while a < -PI do a += TAU end
		while a >= PI do a -= TAU end
		table.insert(angles, a)
	end
	for _, e in ipairs(v.Entries) do
		local b = e.Box
		local dx, dz = b.X - v.X, b.Z - v.Z
		if sqrt(dx * dx + dz * dz) - b.R < range and e.Hi - e.Lo < TAU - 1e-6 then
			addAngle(e.Lo + eps)
			addAngle(e.Hi - eps)
			addAngle(e.Lo - eps)
			addAngle(e.Hi + eps)
			for _, k in ipairs(CORNERS) do
				local wx = dx + b.UX * k[1] * b.HX + b.VX * k[2] * b.HZ
				local wz = dz + b.UZ * k[1] * b.HX + b.VZ * k[2] * b.HZ
				addAngle(atan2(wz, wx))
			end
		end
	end
	table.sort(angles)
	local list = {}
	for _, a in ipairs(angles) do
		if #list == 0 or a - list[#list] > 1e-6 then table.insert(list, a) end
	end
	local m = #list
	local blind = table.create and table.create(m) or {}
	local start = 1
	for i = 1, m do
		blind[i] = blindAt(v, list[i], range, hc, hh, minLen)
	end
	for i = 1, m do -- start where nothing is blind, so no strand runs over the seam
		if #blind[i] == 0 then
			start = i
			break
		end
	end
	-- strands: runs of blind stretches over neighbouring angles that overlap
	local strands, open = {}, {}
	local ex, ez = v.X, v.Z
	-- (nothing clear anywhere round, e.g. walls on every side: one more step closes the circle)
	local steps = #blind[start] > 0 and m + 1 or m
	for step = 0, steps - 1 do
		local k = start - 1 + step
		local i = k % m + 1
		local th = list[i] + TAU * floor(k / m) -- (past the seam: keep the angles growing)
		local dx, dz = cos(th), sin(th)
		local nextOpen = {}
		local used = {}
		for _, s in ipairs(blind[i]) do
			local found
			for k, st in ipairs(open) do
				if not used[k] then
					local last = st[#st]
					if s[1] < last[3] and last[2] < s[2] then
						found = k
						break
					end
				end
			end
			local pt = { th, s[1], s[2], ex + dx * s[1], ez + dz * s[1], ex + dx * s[2], ez + dz * s[2] }
			if found then
				used[found] = true
				table.insert(open[found], pt)
				table.insert(nextOpen, open[found])
			else
				local st = { pt }
				table.insert(strands, st)
				table.insert(nextOpen, st)
			end
		end
		open = nextOpen
	end
	-- each strand: its inner and outer lines, straightened, zipped into triangles
	local tol = opts.Simplify or 0.25
	local maxT = opts.MaxTriangles or 180
	for _ = 1, 4 do
		table.clear(tris)
		for _, st in ipairs(strands) do
			if #st >= 2 then
				local inner, outer = {}, {}
				for _, pt in ipairs(st) do
					table.insert(inner, { pt[4], pt[5], pt[1] })
					table.insert(outer, { pt[6], pt[7], pt[1] })
				end
				zipper(simplify(inner, tol), simplify(outer, tol), tris)
			end
		end
		if #tris <= maxT then break end
		tol *= 2
	end
	while #tris > maxT do table.remove(tris) end
	return tris, { Samples = m, Strands = #strands }
end

return TurretSight
