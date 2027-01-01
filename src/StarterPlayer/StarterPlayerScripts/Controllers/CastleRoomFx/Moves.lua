-- CastleRoomFx Moves: what the loose things of a castle's special rooms do (Controllers.CastleRoomsController calls Moves[room id] every
-- frame while the room is in view). The giver always moves a moment before it happens (docs/design-review/castle/COMBOS.md part 5).
--   Moves.<room id>(rec, now, dt)      rec = the controller's: At (where the room is drawn), G[id] = a group of Util.RoomModels Things
--       { Frame, K, CF, Size, Tall } (pose it with CF about its frame, Size, Tall = that along its Y; Down = it has fallen off), Ctx, R (Data.CastleRooms),
--       Model, S = kept here from frame to frame. now = server time
--   Moves.Look(rec)                    it looks as at rest from now on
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

local Moves = {}

local function r(a: number, b: number): number return a + math.random() * (b - a) end
local function pick(list) return list[math.random(#list)] end
local function ease(k: number): number return k * k * (3 - 2 * k) end
local function place(rec, g): CFrame return rec.At * g.Frame * g.CF end

-- a puff out of a chimney: a cube that swells as it rises
local function puff(rec, id, colours, size)
	local g = rec.G[id]
	if not g or g.Down then return end
	Cubes.Loose(place(rec, g) * ANG(0, r(0, 3), 0), V3(1, 1, 1) * size, pick(colours), 1.9, { V = V3(r(-0.6, 0.6), r(2.6, 3.4), r(-0.6, 0.6)), Swell = 1.9, Spin = 0.06 })
end
local function smokes(rec, now, id, colours, size)
	if now >= (rec.S.Puff or 0) then
		rec.S.Puff = now + DRAW.Puff * r(0.8, 1.2) * (Cubes.Quality() == "Desktop" and 1 or 1.8)
		puff(rec, id, colours, size)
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

---------------------------------------------------------------- the Water Spout
-- the fat jet out of a lion's mouth, in pieces along its way: it grows out, stands, and its tail falls after it
local JET = 6
local function jet(rec, on, i, t, mouth, down, up)
	local list = on["Jet" .. i]
	local time = rec.R.Fly
	if t < 0 or t > 0.5 + time or not up then
		for _, p in ipairs(list or {}) do Cubes.Hide(p) end
		return
	end
	if not list then
		list = {}
		on["Jet" .. i] = list
		for k = 1, JET do list[k] = Cubes.Take(V3(1, 1, 1), WATER[k % 2 + 1], true, 0.12 + 0.03 * k) end
	end
	local out = rec.R.Out * 0.8
	local v, up0 = mouth.LookVector * (out / time), 7
	local g = 2 * (down + up0 * time) / (time * time)
	local function at(u) return mouth.Position + v * u + UP * (up0 * u - 0.5 * g * u * u) end
	for k, p in ipairs(list) do
		local a, b = math.clamp((k - 1) / JET * time, t - 0.5, t), math.clamp(k / JET * time, t - 0.5, t)
		if b - a < 0.01 then
			Cubes.Hide(p)
		else
			local from, to = at(a), at(b)
			local wide = 0.8 + 0.28 * k + 0.12 * sin(t * 40 + k * 2)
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

function Moves.WaterSpout(rec, now, dt)
	local G, S, R = rec.G, rec.S, rec.R
	local at = rec.Model:GetAttribute("Spit")
	if at ~= S.Spit then
		S.Spit = at
		jetsOff(S.On)
		S.On = at and now - at < 1 and { At = at, Sides = "," .. (rec.Model:GetAttribute("Wets") or "") .. "," } or nil
	end
	local on = S.On
	local t = on and now - on.At or 9
	local swell = t < 0 and ease(math.clamp(1 + t / R.Swell, 0, 1)) or math.max(1 - t / 0.25, 0)
	if on and t >= 0 and not on.Heard then
		on.Heard = true
		Kit.Sound("RoomSpout", rec.At.Position)
	end
	for i, spot in ipairs(rec.Ctx.Spots) do
		local head, jaw, cheeks = G["Lion" .. i], G["Jaw" .. i], G["Cheeks" .. i]
		if head and string.find(on and on.Sides or "", "," .. spot.Side .. ",", 1, true) then
			local open = t >= 0 and t < 0.6 and math.min(t / 0.06, 1) or t >= 0.6 and math.max(1 - (t - 0.6) / 0.2, 0) or 0
			cheeks.Size = 1 + 0.6 * swell
			head.CF = CFrame.new(0, 0, 0.15 * swell) * ANG(rad(7) * swell - rad(6) * open, 0, 0)
			cheeks.CF, jaw.CF = head.CF, head.CF * CFrame.new(0, -0.5 * open, 0) * ANG(rad(-14) * open, 0, 0)
			local mouth = rec.At * jaw.Frame * CFrame.new(0, -0.2, -0.9)
			local down = mouth.Position.Y - rec.Ground
			jet(rec, on, i, t, mouth, down, not head.Down)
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
	if on and t >= R.Fly and not on.Landed then -- it comes down: a sheet of splashes, and the ground is wet for a moment
		on.Landed = true
		for _, spot in ipairs(rec.Ctx.Spots) do
			if string.find(on.Sides, "," .. spot.Side .. ",", 1, true) and rec.Ground then
				local face = rec.At * RoomModels.Face(rec.Kind, spot.Side, 0)
				for k = 1, 3 do
					local p = (face * CFrame.new((k - 2) * rec.Wide * 0.42, 0, -R.Out * (k == 2 and 0.72 or 0.5))).Position
					p = V3(p.X, rec.Ground, p.Z)
					Kit.Disc(p, R.Out * 0.36, WATER[2], 0.55, 1.8)
					for n = 1, 4 do Cubes.Loose(CFrame.new(p + V3(r(-3, 3), 0.3, r(-3, 3))), V3(1, 1, 1) * r(0.5, 0.9), pick(WATER), 0.5, { V = V3(r(-3, 3), r(9, 14), r(-3, 3)), G = 48, Spin = 0.5 }) end
					Kit.Shockwave(p, 1, R.Out * 0.42, { { Width = 0.7, Color = WATER[3], T = 0.25 } }, 0.35, 0.25)
					if Kit.Burst() then Kit.Emit("Cloud", p + UP * 0.6, 5, WATER[3], 1.4, UP) end
				end
			end
		end
	end
	if G.Water then
		local y = 0.12 * sin(now * 1.7) - 0.35 * swell
		G.Water.CF = CFrame.new(0, y, 0)
		G.Duck.CF = CFrame.new(0, y, 0) * ANG(rad(5) * sin(now * 2.1), now * 0.35 % 6.2832, rad(4) * sin(now * 1.3))
	end
end

-- (not looked at: only what must not hang in the air)
function Moves.Look(rec)
	local T = rec.S.Throw
	if T and T.Parts then for _, p in ipairs(T.Parts) do Cubes.Give(p) end end
	rec.S.Throw = nil
	jetsOff(rec.S.On)
	rec.S.On = nil
end

return Moves
