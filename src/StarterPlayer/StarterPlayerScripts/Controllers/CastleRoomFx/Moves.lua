-- CastleRoomFx Moves: what the loose things of a castle's special rooms do (Controllers.CastleRoomsController calls Moves[room id] every
-- frame while the room is in view). The giver always moves a moment before it happens (docs/design-review/castle/COMBOS.md part 5).
--   Moves.<room id>(rec, now, dt)      rec = the controller's: At (where the room is drawn), G[id] = a group of Util.RoomModels Things
--       { Frame, K, CF, Size, Tall, Mix, By } (pose it with CF about its frame, Size, Tall = that along its Y; By = how far its colours go towards
--       Mix; Down = it has fallen off), Ctx, R (Data.CastleRooms), Model, S = kept here from frame to frame. now = server time.
--       rec.Busy = until when it is in the middle of its one action (then it comes before those that only stand there: TurretFx.Director)
--   Moves.Look(rec)                    it looks as at rest from now on
--   Moves.Drop(rec)                    nothing of it is drawn any more (its wires)
--   Moves.Crackle(at, box)             sparks round the post beside a turret that is charged (box = its hitbox)
local RS = game:GetService("ReplicatedStorage")
local Data = require(RS.Shared.Data.CastleRooms)
local RoomModels = require(RS.Shared.Util.RoomModels)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)
local Cubes = require(script.Parent.Cubes)

local DRAW = Data.Draw
local V3, UP = Vector3.new, Vector3.yAxis
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local rgb = Color3.fromRGB
local SMOKE = { rgb(236, 236, 240), rgb(210, 212, 220) }
local SOOT = { rgb(92, 84, 88), rgb(70, 62, 68) }
local EMBER = { rgb(255, 112, 32), rgb(255, 190, 70) }
local WATER = { rgb(118, 206, 255), rgb(70, 170, 255), rgb(206, 240, 255) }
local WIND = { rgb(240, 252, 255), rgb(206, 236, 250) }
local WIRE = rgb(176, 92, 52)
local BOLT = { rgb(255, 252, 232), rgb(255, 222, 66) } -- (yellow: the blue one is what wet monsters do by themselves)
local COLD = { rgb(250, 254, 255), rgb(168, 218, 255), rgb(206, 238, 255), rgb(122, 192, 250) }
local TAR = { rgb(44, 30, 26), rgb(66, 44, 34), rgb(28, 20, 20) }
local STORM = rgb(46, 48, 74)

local Moves = {}

local function r(a: number, b: number): number return a + math.random() * (b - a) end
local function pick(list) return list[math.random(#list)] end
local function ease(k: number): number return k * k * (3 - 2 * k) end
local function place(rec, g): CFrame return rec.At * g.Frame * g.CF end

-- a puff out of a chimney: a cube that swells as it rises
local function puff(rec, id, colours, size, idle)
	local g = rec.G[id]
	if not g or g.Down then return end
	Cubes.Loose(place(rec, g) * ANG(0, r(0, 3), 0), V3(1, 1, 1) * size, pick(colours), 1.9, { V = V3(r(-0.6, 0.6), r(2.6, 3.4), r(-0.6, 0.6)), Swell = 1.9, Spin = 0.06, Idle = idle })
end
local function smokes(rec, now, id, colours, size)
	if now >= (rec.S.Puff or 0) then
		rec.S.Puff = now + DRAW.Puff * r(0.8, 1.2) * (Cubes.Quality() == "Desktop" and 1 or 1.8)
		puff(rec, id, colours, size, true)
	end
end
-- lightning from one point to another: crooked, for a blink
local function zap(a: Vector3, b: Vector3, n: number, wide: number, seconds: number, bend: number?)
	local was, long = a, (b - a).Magnitude
	bend = bend or math.min(long * 0.16, 1.6)
	for k = 1, n do
		local to = k == n and b or a:Lerp(b, k / n) + V3(r(-bend, bend), r(-bend, bend) * 0.5, r(-bend, bend))
		if (to - was).Magnitude > 0.05 then
			Cubes.Loose(CFrame.lookAt((was + to) / 2, to), V3(wide, wide, (to - was).Magnitude + wide * 0.7), BOLT[k % 2 + 1], seconds, { Glow = true, Keep = true })
		end
		was = to
	end
end

---------------------------------------------------------------- the Kitchen
-- the attribute Cook = "placed id|server time it leaves his hand|snack"
local function eaten(boxes, at)
	for k = 1, 5 do
		Cubes.Loose(at * CFrame.new(r(-0.4, 0.4), 0, r(-0.4, 0.4)), V3(1, 1, 1) * r(0.3, 0.5), boxes[k % #boxes + 1].Color, 0.5, { V = V3(r(-6, 6), r(4, 9), r(-6, 6)), G = 34, Spin = 1 })
	end
end

local function snack(rec, now)
	local S, T = rec.S, rec.S.Throw
	if not T then return end
	local u = (now - T.At) / rec.R.Fly
	if u < 0 then return end
	if not T.Parts then
		T.Parts, T.Boxes = {}, RoomModels.Snack(T.Snack)
		for i, b in ipairs(T.Boxes) do T.Parts[i] = Cubes.Take(b.Size * DRAW.Snack, b.Color) end
		T.From = (rec.At * CFrame.new(RoomModels.Hand(rec.Kind, rec.Ctx))).Position
		T.Bites = 0
	end
	local mouth = T.To and T.To.PrimaryPart
	local to = mouth and mouth.Position + UP * (mouth.Size.Y / 2 + 0.6) or T.Last or T.From
	T.Last = to
	local at
	if u < 1 then
		at = T.From:Lerp(to, u) + UP * rec.R.Arc * 4 * u * (1 - u)
	else -- it eats: three bites
		at = to
		local bites = math.min(math.floor((u - 1) * rec.R.Fly / 0.13) + 1, 3)
		if bites > T.Bites then
			T.Bites = bites
			eaten(T.Boxes, CFrame.new(to))
			if bites == 1 then Kit.Sound("RoomEat", to) end
		end
	end
	if T.Bites >= 3 then
		for _, p in ipairs(T.Parts) do Cubes.Give(p) end
		S.Throw = nil
		return
	end
	local k = DRAW.Snack * (1 - T.Bites / 3)
	local cf = CFrame.new(at) * ANG(u < 1 and u * 9 or 0, u < 1 and u * 5 or 0, 0)
	for i, b in ipairs(T.Boxes) do
		if T.Drawn ~= T.Bites then T.Parts[i].Size = b.Size * k end
		Cubes.Move(T.Parts[i], cf * CFrame.new(b.CFrame.Position * k) * b.CFrame.Rotation)
	end
	T.Drawn = T.Bites
end

function Moves.Kitchen(rec, now)
	local G, S, R = rec.G, rec.S, rec.R
	smokes(rec, now, "Smoke", SMOKE, 1)
	local cook, arm = G.Cook, G.Arm
	local swing = nil
	local said = rec.Model:GetAttribute("Cook")
	if said ~= S.Said then
		S.Said = said
		local id, at, what = string.match(said or "", "^([^|]+)|([%d.]+)|(%a+)$")
		if id and now - tonumber(at) < 1 then
			rec.Busy = tonumber(at) + rec.R.Fly + 0.5
			if S.Throw and S.Throw.Parts then for _, p in ipairs(S.Throw.Parts) do Cubes.Give(p) end end
			S.Throw = { At = tonumber(at), Snack = what, To = rec.Find(id), Id = id }
			S.Empty = S.Empty or {}
			S.Empty[id] = tonumber(at)
			puff(rec, "Smoke", SMOKE, 1.5)
		end
	end
	if S.Throw then
		local u = now - S.Throw.At
		-- he leans back with it, then throws
		if u < 0 then swing = ease(math.clamp(1 + u / R.Wind, 0, 1)) * -115
		elseif u < 0.1 then swing = -115 + 1750 * u
		else swing = 60 * math.max(1 - (u - 0.1) / 0.3, 0) end
		if u >= 0 and not S.Throw.Heard then
			S.Throw.Heard = true
			Kit.Sound("RoomCook", rec.At.Position)
		end
	end
	if cook then
		local lean = swing and swing / 115 or 0
		cook.CF = CFrame.new(0, 0.1 * math.abs(sin(now * 2.6)), 0) * ANG(rad(-9) * lean, rad(swing and 0 or 16 * sin(now * 0.7)), rad(3) * sin(now * 1.9))
		arm.CF = ANG(rad(swing or 14 * sin(now * 2.6) - 14), 0, rad(swing and 0 or -8))
		-- (the next one is in his hand while he aims; the plates empty as he throws and fill up again)
		for i = 1, rec.Ctx.Serves do
			local plate = G["Plate" .. i]
			local id = rec.Serves[i]
			local thrown = id and S.Empty and S.Empty[id]
			local k = 1
			if thrown then k = now < thrown - R.Wind and 1 or math.clamp((now - thrown - R.Every * 0.55) / 0.35, 0, 1) end
			if plate then plate.Food = k end
		end
	end
	snack(rec, now)
end

---------------------------------------------------------------- the Forge
function Moves.Forge(rec, now, dt)
	local G, S = rec.G, rec.S
	smokes(rec, now, "Sparks", SOOT, 0.9)
	local beat = rec.Model:GetAttribute("Beat")
	if beat ~= S.Beat then
		S.Beat = beat
		if beat and now - beat < 1 then
			S.Blow = now
			rec.Busy = now + 0.8
			Kit.Sound("RoomBellows", rec.At.Position)
			local g = G.Sparks
			if g and not g.Down then
				for _ = 1, 5 do Cubes.Loose(place(rec, g), V3(1, 1, 1) * r(0.3, 0.55), pick(EMBER), r(0.7, 1.1), { V = V3(r(-4, 4), r(9, 15), r(-4, 4)), G = 16, Glow = true, Spin = 0.8 }) end
			end
		end
	end
	-- the bellows breathe by themselves, and hard when it is at work
	local b = S.Blow and (now - S.Blow) / 0.7 or 2
	local down = b < 1 and (b < 0.25 and b / 0.25 or 1 - (b - 0.25) / 0.75) or 0.18 + 0.18 * sin(now * 1.5)
	if G.Bag then
		G.Bag.Tall = 1 - 0.6 * down
		G.Board.CF = CFrame.new(0, -2.25 * G.Bag.K * 0.6 * down, 0) * ANG(rad(-7 * down), 0, 0)
	end
	if G.Coals then
		S.Heat = math.max((S.Heat or 0) - dt * 1.4, b < 0.3 and 1 or 0)
		G.Coals.Size = 1 + 0.12 * S.Heat + 0.03 * sin(now * 9)
		if S.Heat > 0.5 and not G.Coals.Down and math.random() < dt * 18 then
			Cubes.Loose(place(rec, G.Coals) * CFrame.new(r(-1.8, 1.8), r(1, 4), -0.6), V3(1, 1, 1) * r(0.2, 0.35), pick(EMBER), 0.6, { V = rec.At:VectorToWorldSpace(G.Coals.Frame.LookVector) * r(2, 6) + UP * r(2, 6), G = 9, Glow = true })
		end
	end
end

---------------------------------------------------------------- the Windmill
function Moves.Windmill(rec, now, dt)
	local G, S = rec.G, rec.S
	if not G.Sails then return end
	local blow = rec.Model:GetAttribute("Blow")
	if blow ~= S.Blow then
		S.Blow = blow
		if blow and now - blow < 1 then
			S.Gust = now
			rec.Busy = now + 1
			Kit.Sound("RoomWind", rec.At.Position)
		end
	end
	-- it speeds up at once and takes its time to calm down
	local t = S.Gust and now - S.Gust or 9
	S.Speed = DRAW.Turn + (DRAW.Gale - DRAW.Turn) * (t < 0.35 and ease(t / 0.35) or math.max(1 - (t - 0.35) / 1.7, 0) ^ 2)
	S.Angle = ((S.Angle or 0) + S.Speed * dt) % 360
	G.Sails.CF = ANG(0, 0, rad(S.Angle))
	if t < 0.8 and not G.Sails.Down and now >= (S.Streak or 0) then
		S.Streak = now + 0.05
		local at = rec.At * G.Sails.Frame
		local a = r(0, 6.28)
		Cubes.Loose(at * CFrame.new(math.cos(a) * r(2, 8), math.sin(a) * r(2, 8), -0.6), V3(0.22, 0.22, 3.4), pick(WIND), 0.4, { V = at.LookVector * r(34, 46), Clear = 0.35 })
	end
end

---------------------------------------------------------------- what puts a coat on: Water Spout, Ice House, Tar Kettle
-- a fat jet out of a mouth, in pieces along its way: it grows out, stands, and its tail falls after it. o = { Colours, Clear, Out (studs), Up, Wide, Hold }
local JET = 6
local function jet(rec, on, i, t, mouth, down, up, o)
	local list = on["Jet" .. i]
	local time = rec.R.Fly
	if t < 0 or t > o.Hold + time or not up then
		for _, p in ipairs(list or {}) do Cubes.Hide(p) end
		return
	end
	if not list then
		list = {}
		on["Jet" .. i] = list
		for k = 1, JET do list[k] = Cubes.Take(V3(1, 1, 1), o.Colours[k % 2 + 1], o.Clear ~= nil, o.Clear and o.Clear + 0.03 * k or nil) end
	end
	local v, up0 = mouth.LookVector * (o.Out / time), o.Up
	local g = 2 * (down + up0 * time) / (time * time)
	local function at(u) return mouth.Position + v * u + UP * (up0 * u - 0.5 * g * u * u) end
	for k, p in ipairs(list) do
		local a, b = math.clamp((k - 1) / JET * time, t - o.Hold, t), math.clamp(k / JET * time, t - o.Hold, t)
		if b - a < 0.01 then
			Cubes.Hide(p)
		else
			local from, to = at(a), at(b)
			local wide = (0.8 + 0.28 * k + 0.12 * sin(t * 40 + k * 2)) * o.Wide
			p.Size = V3(wide, wide * 0.8, (to - from).Magnitude + 0.5)
			Cubes.Move(p, CFrame.lookAt((from + to) / 2, to))
		end
	end
end
local function jetsOff(on)
	for i = 1, 4 do
		for _, p in ipairs(on and on["Jet" .. i] or {}) do Cubes.Give(p) end
		if on then on["Jet" .. i] = nil end
	end
end
local LIONS = { Colours = WATER, Clear = 0.15, Up = 7, Wide = 1, Hold = 0.5 }
local POUR = { Colours = TAR, Up = 1, Wide = 1.5, Hold = 0.55 }

-- The attribute Spit: -> on = { At, Sides }, t = seconds since it came out (before: negative), swell = 0 to 1 while it gathers
local function spits(rec, now, sound: string)
	local S = rec.S
	local at = rec.Model:GetAttribute("Spit")
	if at ~= S.Spit then
		S.Spit = at
		jetsOff(S.On)
		S.On = at and now - at < 1 and { At = at, Sides = "," .. (rec.Model:GetAttribute("Wets") or "") .. "," } or nil
		if S.On then rec.Busy = at + 1.4 end
	end
	local on = S.On
	local t = on and now - on.At or 9
	if on and t >= 0 and not on.Heard then
		on.Heard = true
		Kit.Sound(sound, rec.At.Position)
	end
	return on, t, t < 0 and ease(math.clamp(1 + t / rec.R.Swell, 0, 1)) or math.max(1 - t / 0.25, 0)
end
local function uses(on, spot): boolean
	return on ~= nil and string.find(on.Sides, "," .. spot.Side .. ",", 1, true) ~= nil
end
-- where it comes down, once: fn(point on the ground, k = 1 to 3 across the side, its frame)
local function lands(rec, on, t, fn)
	if not on or t < rec.R.Fly or on.Landed then return end
	on.Landed = true
	for _, spot in ipairs(rec.Ctx.Spots) do
		if uses(on, spot) and rec.Ground then
			local face = rec.At * RoomModels.Face(rec.Kind, spot.Side, 0)
			for k = 1, 3 do
				local p = (face * CFrame.new((k - 2) * rec.Wide * 0.42, 0, -rec.R.Out * (k == 2 and 0.72 or 0.5))).Position
				fn(V3(p.X, rec.Ground, p.Z), k, face)
			end
		end
	end
end

function Moves.WaterSpout(rec, now, dt)
	local G, R = rec.G, rec.R
	local on, t, swell = spits(rec, now, "RoomSpout")
	LIONS.Out = R.Out * 0.8
	for i, spot in ipairs(rec.Ctx.Spots) do
		local head, jaw, cheeks = G["Lion" .. i], G["Jaw" .. i], G["Cheeks" .. i]
		if head and uses(on, spot) then
			local open = t >= 0 and t < 0.6 and math.min(t / 0.06, 1) or t >= 0.6 and math.max(1 - (t - 0.6) / 0.2, 0) or 0
			cheeks.Size = 1 + 0.6 * swell
			head.CF = CFrame.new(0, 0, 0.15 * swell) * ANG(rad(7) * swell - rad(6) * open, 0, 0)
			cheeks.CF, jaw.CF = head.CF, head.CF * CFrame.new(0, -0.5 * open, 0) * ANG(rad(-14) * open, 0, 0)
			local mouth = rec.At * jaw.Frame * CFrame.new(0, -0.2, -0.9)
			local down = mouth.Position.Y - rec.Ground
			jet(rec, on, i, t, mouth, down, not head.Down, LIONS)
			-- and a fan of it out to where it reaches
			if t >= 0 and t < 0.42 and not head.Down and now >= (on["N" .. i] or 0) then
				on["N" .. i] = now + (Cubes.Quality() == "Desktop" and 0.02 or 0.045)
				local out = r(0.35, 1) * R.Out
				local side = r(-1, 1) * (rec.Wide / 2 + R.Spread) * (0.35 + 0.65 * out / R.Out)
				local fly = R.Fly * (0.7 + 0.5 * out / R.Out)
				local v = (mouth.LookVector * out + mouth.RightVector * side) / fly
				local up = 6
				local size = r(0.8, 1.35)
				Cubes.Loose(mouth, V3(size, size, size * 1.5), pick(WATER), fly, { V = v + UP * up, G = 2 * (down + up * fly) / (fly * fly), Spin = 0.4 })
			end
		end
	end
	lands(rec, on, t, function(p) -- a sheet of splashes, and the ground is wet for a moment
		Kit.Disc(p, R.Out * 0.36, WATER[2], 0.55, 1.8)
		for n = 1, 4 do Cubes.Loose(CFrame.new(p + V3(r(-3, 3), 0.3, r(-3, 3))), V3(1, 1, 1) * r(0.5, 0.9), pick(WATER), 0.5, { V = V3(r(-3, 3), r(9, 14), r(-3, 3)), G = 48, Spin = 0.5 }) end
		Kit.Shockwave(p, 1, R.Out * 0.42, { { Width = 0.7, Color = WATER[3], T = 0.25 } }, 0.35, 0.25)
		if Kit.Burst() then Kit.Emit("Cloud", p + UP * 0.6, 5, WATER[3], 1.4, UP) end
	end)
	if G.Water then
		local y = 0.12 * sin(now * 1.7) - 0.35 * swell
		G.Water.CF = CFrame.new(0, y, 0)
		G.Duck.CF = CFrame.new(0, y, 0) * ANG(rad(5) * sin(now * 2.1), now * 0.35 % 6.2832, rad(4) * sin(now * 1.3))
	end
end

---------------------------------------------------------------- the Ice House
-- The doors rattle, fly open, and the cold rolls out over the ground as far as it goes; then they fall shut again.
function Moves.IceHouse(rec, now, dt)
	local G, S, R = rec.G, rec.S, rec.R
	local on, t, swell = spits(rec, now, "RoomFrost")
	local desk = Cubes.Quality() == "Desktop"
	for i, spot in ipairs(rec.Ctx.Spots) do
		local arch, left, right = G["Arch" .. i], G["Left" .. i], G["Right" .. i]
		if not arch then continue end
		local open, shake = 0, 0
		if uses(on, spot) then
			if t < 0 then shake = swell
			elseif t < 0.12 then open = 1.08 * ease(t / 0.12)
			elseif t < 1.1 then open = 1 + 0.08 * math.max(1 - (t - 0.12) / 0.2, 0)
			else open = math.max(1 - ((t - 1.1) / 0.28) ^ 2, 0) end
			if t >= 1.38 and not on.Shut then
				on.Shut = true
				Kit.Sound("RoomBellows", rec.At.Position)
			end
			local cave = place(rec, arch)
			if t >= 0 and t < 0.75 and not arch.Down and now >= (on["N" .. i] or 0) then
				-- it rolls out low, in big pale puffs, wider the farther it gets; and sharp flakes in it
				on["N" .. i] = now + (desk and 0.022 or 0.05)
				local out = r(0.55, 1) * R.Out
				local side = r(-1, 1) * (rec.Wide / 2 + R.Spread) * 0.85
				local from = cave * CFrame.new(r(-2, 2), 0, -1)
				local down = math.max(from.Position.Y - rec.Ground - 0.9, 0)
				local fly = R.Fly * r(0.9, 1.5)
				local v = (cave.LookVector * out + cave.RightVector * side) / fly
				Cubes.Loose(from, V3(1, 0.8, 1) * r(0.9, 1.6), pick(COLD), fly, { V = v, G = 2 * down / (fly * fly), Swell = 2, Spin = 0.1, Clear = 0.08 })
				if desk or math.random() < 0.5 then
					Cubes.Loose(from * CFrame.new(0, 1.5, 0), V3(0.22, 0.22, 1) * r(0.9, 1.3), COLD[1], fly, { V = v * 1.1 + UP * 3, G = 2 * (down + 3 * fly) / (fly * fly), Glow = true, Spin = 0.5 })
				end
			end
		elseif not arch.Down and now >= (S.Drift or 0) then -- (a little of it always gets out under the doors)
			S.Drift = now + 0.5
			local foot = place(rec, arch) * CFrame.new(r(-2.2, 2.2), 0.3, -1.4)
			Cubes.Loose(foot, V3(0.9, 0.5, 0.9) * r(0.7, 1.1), pick(COLD), 1.5, { V = foot.LookVector * r(1, 2) - UP * 0.1, Swell = 1.7, Clear = 0.35, Idle = true })
		end
		local jitter = shake * sin(now * 70) * 3
		left.CF, right.CF = ANG(0, rad(118 * open + jitter), 0), ANG(0, rad(-118 * open + jitter), 0)
	end
	lands(rec, on, t, function(p, k)
		Kit.Disc(p, R.Out * 0.38, COLD[2], 0.35, 2.4)
		Kit.Shockwave(p, 1, R.Out * 0.45, { { Width = 1.1, Color = COLD[1], T = 0.15 } }, 0.3, 0.25)
		for n = 1, desk and 4 or 2 do -- and ice grows where it got to
			local a, size = n * 1.7 + k, r(1, 1.7)
			local lean = V3(math.cos(a), 0, math.sin(a))
			local at = p + lean * r(1.2, R.Out * 0.3)
			Cubes.Loose(CFrame.lookAt(at - UP * 0.6 * size, at - UP * 0.6 * size + (UP + lean * 0.5)) * ANG(rad(90), 0, 0), V3(0.5, 2, 0.5) * size, pick(COLD), 0.75, { V = UP * 9 * size, G = 24 * size })
		end
		if Kit.Burst() then Kit.Emit("Cloud", p + UP * 0.8, 6, COLD[1], 1.8, UP) end
	end)
	if G.Penguin then -- it knows what is coming: it flaps, and hops when the doors fly open
		local hop = t >= 0 and t < 0.5 and math.abs(sin(t / 0.25 * math.pi)) or 0
		local flap = t < 0 and swell or t < 0.5 and 1 or 0
		local wag = rad(5) * sin(now * 2.3) * (1 - flap)
		G.Penguin.CF = CFrame.new(0, hop * 0.9, 0) * ANG(0, rad(28) * sin(now * 0.6) * (1 - flap), wag)
		for n = 1, 2 do
			local m = n == 1 and -1 or 1
			local off = G.Penguin.Frame:ToObjectSpace(G["Wing" .. n].Frame)
			G["Wing" .. n].CF = off:Inverse() * G.Penguin.CF * off * ANG(0, 0, m * rad(8 + 6 * sin(now * 2.3) + 75 * flap * (0.6 + 0.4 * sin(now * 26))))
		end
	end
end

---------------------------------------------------------------- the Tar Kettle
function Moves.TarKettle(rec, now, dt)
	local G, S, R = rec.G, rec.S, rec.R
	local on, t, swell = spits(rec, now, "RoomTar")
	POUR.Out = R.Out * 0.45
	for i, spot in ipairs(rec.Ctx.Spots) do
		local pot, tar = G["Pot" .. i], G["Tar" .. i]
		if not pot then continue end
		local tilt = 2 * sin(now * 1.3 + i)
		if uses(on, spot) then
			-- it rocks harder and harder, leans back, and over it goes; then it swings back up and out
			if t < -0.18 then tilt = -14 * swell * sin(now * 17)
			elseif t < 0 then tilt = -20 * (1 + t / 0.18)
			elseif t < 0.2 then tilt = -20 + 138 * ease(t / 0.2)
			elseif t < 0.75 then tilt = 118 + 3 * sin(t * 30)
			elseif t < 1.15 then tilt = 118 * (1 - ease((t - 0.75) / 0.4))
			else tilt = 16 * math.exp(-(t - 1.15) * 3) * sin((t - 1.15) * 9) end
			local mouth = place(rec, pot) * CFrame.new(0, 1.2, -2.2)
			local out = (rec.At * pot.Frame).LookVector
			local lip = CFrame.lookAt(mouth.Position, mouth.Position + out)
			local down = lip.Position.Y - rec.Ground
			jet(rec, on, i, t - 0.12, lip, down, not pot.Down, POUR)
			if t >= 0.12 and t < 0.6 and not pot.Down and now >= (on["N" .. i] or 0) then
				on["N" .. i] = now + (Cubes.Quality() == "Desktop" and 0.03 or 0.06)
				local far, fly = r(0.2, 1) * R.Out * 0.9, R.Fly * r(0.85, 1.1)
				local side = r(-1, 1) * (rec.Wide / 2 + R.Spread) * (0.3 + 0.6 * far / R.Out)
				local size = r(0.7, 1.4)
				Cubes.Loose(lip, V3(size, size, size * 1.3), pick(TAR), fly, { V = (out * far + lip.RightVector * side) / fly + UP * 2, G = 2 * (down + 2 * fly) / (fly * fly), Spin = 0.3 })
			end
		elseif now >= (S["B" .. i] or 0) and not pot.Down then -- (a slow bubble, and a little steam)
			S["B" .. i] = now + r(0.5, 0.9)
			Cubes.Loose(place(rec, pot) * CFrame.new(r(-1.3, 1.3), 1.35, r(-1.3, 1.3)), V3(1, 0.8, 1) * r(0.5, 0.8), TAR[2], 0.5, { V = UP * 1.1, Swell = 1.6, Idle = true })
		end
		pot.CF = ANG(rad(-tilt), 0, 0)
		local full = (not uses(on, spot) or t < 0.1) and 1 or t < 1.2 and 0 or math.min((t - 1.2) / 1.5, 1)
		S["Full" .. i] = math.min(full, (S["Full" .. i] or 1) + dt / 1.5)
		if tar then
			tar.CF = pot.CF * CFrame.new(0, -0.5 * (1 - S["Full" .. i]), 0)
			tar.Size = S["Full" .. i] > 0.02 and 1 or 0
		end
	end
	lands(rec, on, t - 0.12, function(p) -- a black puddle that stays a while
		Kit.Disc(p, R.Out * 0.5, TAR[3], 0.12, 3)
		Kit.Disc(p + V3(r(-1.5, 1.5), 0.02, r(-1.5, 1.5)), R.Out * 0.27, TAR[2], 0.1, 2.6)
		for _ = 1, 4 do Cubes.Loose(CFrame.new(p + V3(r(-2.5, 2.5), 0.3, r(-2.5, 2.5))), V3(1, 1, 1) * r(0.5, 1), pick(TAR), 0.55, { V = V3(r(-4, 4), r(7, 12), r(-4, 4)), G = 46, Spin = 0.4 }) end
		if Kit.Burst() then Kit.Emit("Smoke", p + UP * 0.6, 3, TAR[2], 1.1, UP) end
	end)
	if G.Crow then -- it looks down, and flutters up when it goes over
		local up = t >= 0 and t < 1 and math.sin(t * math.pi) or 0
		G.Crow.CF = CFrame.new(0, 1.8 * up, 0) * ANG(rad(t < 0 and 24 * swell or 0), rad(30) * math.floor(sin(now * 0.9) * 2 + 0.5) / 2 * (1 - swell), rad(18) * up * sin(now * 40))
	end
end

---------------------------------------------------------------- the Storm Spire
-- a wire to every turret it serves: it hangs through a little; down to one that hangs on a wall it goes over the edge of the roof
local function post(m)
	local box = m and m.PrimaryPart
	return box and (box.CFrame * RoomModels.Beside("StormSpire", box.Size) * CFrame.new(0, 2, 0)).Position or nil
end
local function wires(rec, now)
	local S = rec.S
	S.Wires = S.Wires or {}
	local from = (rec.At * CFrame.new(RoomModels.Hand(rec.Kind, rec.Ctx))).Position
	local roof = rec.At.Position.Y + rec.Box.Size.Y / 2
	local W = DRAW.Wire
	for id, w in pairs(S.Wires) do
		if not table.find(rec.Serves, id) or not w.M.Parent then
			for _, p in ipairs(w.Parts) do Cubes.Give(p) end
			S.Wires[id] = nil
		end
	end
	local gone = rec.G.Mast and rec.G.Mast.Down
	for _, id in ipairs(rec.Serves) do
		local w = S.Wires[id]
		if not w and now >= (S.Search or 0) then
			local m = rec.Find(id)
			if m then
				w = { M = m, Parts = {} }
				S.Wires[id] = w
			end
		end
		local to = w and post(w.M)
		if not to then continue end
		if w.To and (w.To - to).Magnitude < 0.02 and (w.From - from).Magnitude < 0.02 and w.Gone == gone then continue end
		w.To, w.From, w.Gone = to, from, gone
		local P, last = {}, to.Y < roof - 1 and V3(to.X, roof + 1, to.Z) or to
		local sag = (last - from).Magnitude * W.Sag
		for k = 0, W.Parts do
			local u = k / W.Parts
			P[k + 1] = from:Lerp(last, u) - UP * sag * 4 * u * (1 - u)
		end
		if last ~= to then table.insert(P, to) end
		w.P = P
		for k = 1, #P - 1 do
			local a, b = P[k], P[k + 1]
			w.Parts[k] = w.Parts[k] or Cubes.Take(V3(1, 1, 1), WIRE)
			w.Parts[k].Size = V3(W.Thick, W.Thick, (b - a).Magnitude + 0.1)
			if gone then Cubes.Hide(w.Parts[k]) else Cubes.Move(w.Parts[k], CFrame.lookAt((a + b) / 2, b)) end
		end
		for k = #P, #w.Parts do
			Cubes.Give(w.Parts[k])
			w.Parts[k] = nil
		end
	end
	if now >= (S.Search or 0) then S.Search = now + 0.5 end
end
local function along(P, u: number): Vector3
	local all = 0
	for k = 1, #P - 1 do all += (P[k + 1] - P[k]).Magnitude end
	local left = u * all
	for k = 1, #P - 1 do
		local l = (P[k + 1] - P[k]).Magnitude
		if left <= l then return P[k]:Lerp(P[k + 1], left / math.max(l, 0.01)) end
		left -= l
	end
	return P[#P]
end

function Moves.StormSpire(rec, now, dt)
	local G, S, R = rec.G, rec.S, rec.R
	wires(rec, now)
	local said = rec.Model:GetAttribute("Strike")
	if said ~= S.Said then
		S.Said = said
		local id, at = string.match(said or "", "^([^|]+)|([%d.]+)$")
		S.Strike = id and now - tonumber(at) < 1 and { Id = id, At = tonumber(at) } or nil
		if S.Strike then rec.Busy = S.Strike.At + R.Run + 0.4 end
	end
	local cloud, ball, coil = G.Cloud, G.Ball, G.Coil
	if not cloud then return end
	local T = S.Strike
	local t = T and now - T.At or 9
	local k = t < 0 and ease(math.clamp(1 + t / R.Gather, 0, 1)) or math.max(1 - t / 0.5, 0)
	local bob = CFrame.new(0.3 * sin(now * 0.8), 0.25 * sin(now * 1.3), 0)
	local shake = t < 0 and k * 0.16 or 0
	-- it swells and darkens, shakes with anger and comes down a bit; the bolt makes it jump
	cloud.Size = 1 + 0.26 * k + (t >= 0 and t < 0.12 and 0.12 or 0)
	cloud.Mix, cloud.By = STORM, k
	if t >= 0 and t < 0.24 then cloud.Mix, cloud.By = BOLT[1], 0.85 - 0.5 * (t // 0.08 % 2) end -- (lit up from inside, it flickers)
	cloud.CF = bob * CFrame.new(r(-shake, shake), -1.2 * k, r(-shake, shake)) * ANG(0, rad(10) * sin(now * 0.5), rad(4) * sin(now * 1.1))
	ball.Size = 1 + 0.05 * sin(now * 5) + (t < 0 and 0.25 or 0.7) * k
	ball.Mix, ball.By = BOLT[2], k
	coil.Mix, coil.By = BOLT[2], k * 0.85
	if T and t < 0 and now >= (T.Next or 0) and not cloud.Down then -- (it crackles between cloud and coils)
		T.Next = now + 0.11
		local a = place(rec, cloud) * CFrame.new(r(-2, 2), -1.4, r(-1, 1))
		zap(a.Position, a.Position + V3(r(-1.3, 1.3), -r(0.8, 1.8), r(-1.3, 1.3)), 2, 0.16, 0.09, 0.4)
	end
	if T and t >= 0 then
		local needle = place(rec, ball).Position
		if not T.Struck then
			T.Struck = true
			Kit.Sound("RoomBolt", needle)
		end
		if t < 0.22 and now >= (T.Again or 0) and not cloud.Down and not ball.Down then
			T.Again = now + 0.075
			zap(place(rec, cloud).Position - UP * 1.2, needle + UP * 0.5, 4, 1.05, 0.09, 1.3)
			if Kit.Burst() then Kit.Emit("Spark", needle, 5, BOLT[2], 1.3) end
		end
		local w = S.Wires[T.Id]
		if w and w.P and not w.Gone then
			local u = (t - 0.05) / (R.Run - 0.05)
			if u >= 0 and u < 1.15 then -- three sparks, one after the other, and a tail
				T.Beads = T.Beads or { Cubes.Take(V3(1, 1, 1) * 1.25, BOLT[1], true), Cubes.Take(V3(1, 1, 1) * 0.95, BOLT[2], true), Cubes.Take(V3(1, 1, 1) * 0.7, BOLT[2], true) }
				for k, p in ipairs(w.Parts) do -- (and the wire behind them glows)
					if u * #w.Parts > k then p.Color = BOLT[2] end
				end
				for n, p in ipairs(T.Beads) do
					Cubes.Move(p, CFrame.new(along(w.P, math.clamp(u - (n - 1) * 0.07, 0, 1)) + V3(r(-0.1, 0.1), r(-0.1, 0.1), 0)) * ANG(now * 20, now * 13, 0))
				end
			elseif u >= 1.15 and not T.There then
				T.There = true
				for _, p in ipairs(T.Beads or {}) do Cubes.Give(p) end
				T.Beads = nil
				for _, p in ipairs(w.Parts) do p.Color = WIRE end
				Moves.Crackle(CFrame.new(w.To), w.M.PrimaryPart, 5)
			end
		end
	end
end

function Moves.Crackle(at: CFrame, box, n: number?)
	for _ = 1, n or 1 do
		local a = r(0, 6.28)
		if math.random() < 0.55 or not box then
			zap(at.Position, at.Position + V3(math.cos(a), r(-0.4, 0.9), math.sin(a)) * r(0.8, 1.5), 2, 0.14, 0.1, 0.35)
		else -- (or over to the turret)
			local half = box.Size / 2
			zap(at.Position, (box.CFrame * CFrame.new(math.cos(a) * half.X * 0.8, r(-0.3, 0.9) * half.Y, math.sin(a) * half.Z * 0.8)).Position, 3, 0.16, 0.1, 0.5)
		end
	end
end

---------------------------------------------------------------- the Observatory
-- The dome turns to where things come down; when one does the telescope lunges out, flashes, and a ray of light goes over to it.
function Moves.Observatory(rec, now, dt)
	local G, S = rec.G, rec.S
	local dome, scope = G.Dome, G.Scope
	if not dome then return end
	local look = rec.Model:GetAttribute("Gaze")
	if look ~= S.Saw then
		S.Saw = look
		local to = rec.Model:GetAttribute("GazeAt")
		if look and now - look < 1 and typeof(to) == "Vector3" then
			S.Flash, S.To = now, to
			rec.Busy = now + 0.8
			Kit.Sound("RoomStars", rec.At.Position)
		end
	end
	local t = S.Flash and now - S.Flash or 9
	local turn = rec.At * dome.Frame
	local want, pitch = (S.Yaw0 or 0) + rad(24) * sin(now * 0.35), rad(32 + 8 * sin(now * 0.5))
	if S.To and t < 1.6 then
		local p = (turn * CFrame.new(0, 1.9, 0)):PointToObjectSpace(S.To)
		want, pitch = math.atan2(-p.X, -p.Z), math.clamp(math.atan2(p.Y, math.sqrt(p.X * p.X + p.Z * p.Z)), rad(-32), rad(55))
		S.Yaw0 = want
	end
	S.Yaw, S.Pitch = S.Yaw or 0, S.Pitch or pitch
	local d = (want - S.Yaw + math.pi) % (2 * math.pi) - math.pi
	S.Yaw += d * math.min(dt * (t < 1 and 16 or 2.5), 1)
	S.Pitch += (pitch - S.Pitch) * math.min(dt * (t < 1 and 16 or 2.5), 1)
	dome.CF = ANG(0, S.Yaw, 0)
	local off = dome.Frame:ToObjectSpace(scope.Frame)
	local lunge = t < 0.5 and math.sin(math.min(t / 0.5, 1) * math.pi) or 0
	scope.CF = off:Inverse() * dome.CF * off * ANG(S.Pitch, 0, 0) * CFrame.new(0, 0, -1.3 * lunge)
	scope.Size = 1 + 0.12 * lunge
	if S.To and t < 0.5 and not scope.Down then
		local lens = (place(rec, scope) * CFrame.new(0, 0, -5.3 * scope.K)).Position
		local long = (S.To - lens).Magnitude
		if long > 4 and long < 130 then
			S.Ray = S.Ray or { Cubes.Take(V3(1, 1, 1), rgb(236, 226, 255), true, 0.35), Cubes.Take(V3(1, 1, 1), rgb(190, 140, 255), true, 0.75) }
			local thin = math.sin(math.clamp(t / 0.5, 0, 1) * math.pi)
			for n, p in ipairs(S.Ray) do
				local wide = (n == 1 and 0.5 or 1.7) * math.max(thin, 0.05)
				p.Size = V3(wide, wide, long)
				Cubes.Move(p, CFrame.lookAt((lens + S.To) / 2, S.To))
			end
		end
	elseif S.Ray then
		for _, p in ipairs(S.Ray) do Cubes.Give(p) end
		S.Ray = nil
	end
	if now >= (S.Twinkle or 0) and not dome.Down then -- (a star falls out of it now and then)
		S.Twinkle = now + r(0.5, 1)
		Cubes.Loose(turn * CFrame.new(r(-2.5, 2.5), r(3, 4.4), r(-2.5, 2.5)), V3(1, 1, 1) * r(0.24, 0.4), rgb(255, 236, 170), 0.9, { V = UP * r(0.6, 1.6), Glow = true, Spin = 0.3, Idle = true })
	end
end

-- (not looked at: only what must not hang in the air)
function Moves.Look(rec)
	local S = rec.S
	local T = S.Throw
	if T and T.Parts then for _, p in ipairs(T.Parts) do Cubes.Give(p) end end
	S.Throw = nil
	jetsOff(S.On)
	S.On = nil
	for _, p in ipairs(S.Strike and S.Strike.Beads or {}) do Cubes.Give(p) end
	S.Strike = nil
	for _, p in ipairs(S.Ray or {}) do Cubes.Give(p) end
	S.Ray = nil
end

function Moves.Drop(rec)
	for _, w in pairs(rec.S.Wires or {}) do for _, p in ipairs(w.Parts) do Cubes.Give(p) end end
	rec.S.Wires = nil
end

return Moves
