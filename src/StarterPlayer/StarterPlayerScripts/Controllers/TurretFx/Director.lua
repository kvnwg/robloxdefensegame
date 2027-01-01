-- TurretFx Director: all turret shows together keep to one budget: so many parts moved in a frame (Data.TurretShow Budget; less on a
-- phone, and with Settings > Performance). While they do, every show is complete. When they don't, the least important ones get
-- cheaper, step by step (Budget.Levels), until it fits: other players' turrets before yours, far and out of the way ones before near
-- ones, common ones before rare ones. The turret you pilot (its model's attribute MannedBy) never does.
--   Cheaper is: fewer loose cubes and puffs of dust, small movements in coarser steps, and the whole show moved in every second or
--   third frame only (never the third one on a client with few frames a second).
--   Never: a show or a part of it that is missing, or anything that is late or elsewhere: messages and timers come in their frame,
--   what flies or rolls (Pools) and the rings that run out are moved in every one, and a warning (s:Spot) is always drawn from the
--   server's clock.
--   A show keeps what it began with until its next one (or Budget.Wait seconds), and comes back up only after Budget.Calm seconds.
-- A castle's special rooms (Controllers.CastleRoomsController) are guests: they pay from the same budget by the same rules, one that is in the
-- middle of its action before one that only turns or smokes (Budget.Acts).
-- Every stage has a Duty (Director.New): Own, Level, Rest (not posed in this frame), Coarse, Cubes (see Levels), Moved (parts, this frame),
-- Live (one of its actors is close and in the picture).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Cfg = require(RS.Shared.Data.TurretShow)
local Rarities = require(RS.Shared.Data.Rarities)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local B = Cfg.Budget
local LEVELS = B.Levels

local Director = {}
local Duty = {}
Duty.__index = Duty
local player = Players.LocalPlayer
local frame, acc = 0, 0
local slow, beat = false, 1 / 60 -- (is this a client with few frames a second? the mean time of one)
local all = {} -- (every stage and every guest)
local guests = {}

-- Those that are posed in every second or third frame take turns, so that no frame has them all: which turn is the emptiest?
local TURNS = 6 -- (frames until it all starts again: 2 x 3)
local function turnFor(d, every: number): number
	local best, least = 0, math.huge
	for phase = 0, every - 1 do
		local sum = 0
		for f = 0, TURNS - 1 do
			if (f + phase) % every == 0 then
				for _, s in pairs(all) do
					local o = s.Duty
					if o ~= d and o.Every > 1 and (f + o.Phase) % o.Every == 0 then sum += o.Full end
				end
			end
		end
		if sum < least then best, least = phase, sum end
	end
	return best
end

-- how much of its full cost a show still has at a level
local function share(level: number): number
	if level == 0 then return 1 end
	local L = LEVELS[level]
	return slow and L.Slow or L.Costs
end

local function set(d, level: number)
	local L, change = LEVELS[level], share(level) / share(d.Level)
	d.Mean *= change
	d.Cost *= change
	d.Level, d.Every, d.Cubes, d.Coarse = level, L and L.Every or 1, L and L.Cubes or 1, L and L.Coarse or 1
	if slow then d.Every = math.min(d.Every, B.SlowEvery) end
	d.Phase = d.Every > 1 and turnFor(d, d.Every) or 0
end

-- (item.Rarity: rarer ones are looked at more)
function Director.New(model, item)
	local tier = Rarities.ById[item.Rarity]
	local d = setmetatable({ Model = model, Own = model:GetAttribute("Owner") == player.UserId, Level = 0, Tier = tier and tier.Order or 1, Want = 0, Since = 0, Due = 0,
		Moved = 0, Mean = 0, Cost = 0, Full = 0, Phase = 0, Rest = false, Live = false }, Duty)
	set(d, 0)
	return d
end

-- g = { Hitbox, Shown, Plays (empty while it only stands there), Acc }: gets a Duty and is reckoned with from now on.
function Director.Guest(g, model, item, own: boolean)
	g.Guest, g.Duty = true, Director.New(model, item)
	g.Duty.Own = own
	guests[g] = true
end
function Director.Leave(g)
	guests[g] = nil
end

-- One loose cube or puff of dust: does it get it? (Of ten, as many as its level says.)
function Duty:Lets(): boolean
	if self.Level == 0 then return true end
	self.Due += self.Cubes
	if self.Due < 1 then return false end
	self.Due -= 1
	return true
end

function Director.Budget(): number
	if Kit.Low() then return B.Low end
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled and B.Phone or B.Desktop
end

-- A new show of this stage begins (a message came while nothing was going on): now it may change.
function Director.Begin(s)
	local d = s.Duty
	if d.Want ~= d.Level and next(s.Plays) == nil then set(d, d.Want) end
end

-- n parts were moved in this frame for no stage in particular (the light of TurretFx.Replay): the budget has that much less for the rest.
local others = 0
function Director.Other(n: number)
	others = math.max(n, others - 4)
end

---------------------------------------------------------------- who pays
local list = {}
local function before(a, b) -- the more important one first
	return a.Rank > b.Rank
end

local function rank(s, d): number
	if d.Model:GetAttribute("MannedBy") == player.UserId then return math.huge end
	local far = (s.Hitbox.Position - Kit.CamPos()).Magnitude
	return (d.Own and 1e6 or 0) + (s.Shown and 1e4 or 0) - far * B.PerStud + d.Tier * B.PerTier + (s.Guest and (next(s.Plays) and B.Acts or -B.Acts) or 0)
end

local function decide(stages, now: number)
	table.clear(list)
	local total = others
	for _, s in pairs(stages) do
		local d = s.Duty
		d.Rank, d.Next = rank(s, d), 0
		d.Full = d.Cost / share(d.Level)
		total += d.Full
		table.insert(list, d)
	end
	Director.Full = total
	table.sort(list, before)
	-- other players' first, all of them a step before any of them two, then yours; the least important one of them first
	local budget = Director.Budget() * B.Share
	for step = 1, #LEVELS + B.OwnMost do
		local own = step > #LEVELS
		local level = own and step - #LEVELS or step
		for i = #list, 1, -1 do
			if total <= budget then break end
			local d = list[i]
			if d.Own == own and d.Rank < math.huge then
				total += d.Full * (share(level) - share(d.Next))
				d.Next = level
			end
		end
	end
	for _, d in ipairs(list) do
		if d.Rank == math.huge then -- (you got on: it is complete at once)
			d.Want = 0
			if d.Level > 0 then set(d, 0) end
		elseif d.Next >= d.Want then
			if d.Next > d.Want then d.Since = now end
			d.Want, d.Down = d.Next, nil
		else -- (it could have more again: only when that lasts)
			d.Down = d.Down or now
			if now - d.Down >= B.Calm then d.Want, d.Since, d.Down = d.Next, now, nil end
		end
	end
end

---------------------------------------------------------------- every frame
-- Before anything is posed. stages: placed model -> stage.
function Director.Frame(stages, dt: number, now: number)
	frame += 1
	table.clear(all)
	for _, s in pairs(stages) do table.insert(all, s) end
	for g in pairs(guests) do table.insert(all, g) end
	stages = all
	beat += (math.min(dt, 0.2) - beat) * math.min(dt, 1)
	local was = slow
	slow = beat * B.SlowFps > (was and 0.85 or 1)
	if slow ~= was then for _, s in pairs(stages) do set(s.Duty, s.Duty.Level) end end
	-- (what each moved lately, a frame; it falls slowly: a show is reckoned with what it needs while it goes on)
	local new, down = math.min(dt * 7, 1), math.exp(-dt / B.Memory)
	for _, s in pairs(stages) do
		local d = s.Duty
		d.Mean += (d.Moved - d.Mean) * new
		d.Cost = math.max(d.Mean, d.Cost * down)
		d.Moved = 0
	end
	acc += dt
	if acc >= B.Every then
		acc = 0
		decide(stages, now)
	end
	for _, s in pairs(stages) do
		local d = s.Duty
		if d.Want ~= d.Level and (next(s.Plays) == nil or now - d.Since > B.Wait) then set(d, d.Want) end
	end
end

-- Is this stage posed in this frame? Not always when the director made it cheaper (Level), nor when neither it nor anything of it
-- is close and in the picture (then FarHz times a second).
function Director.Turn(s, near: boolean): boolean
	local d = s.Duty
	local go = (d.Every == 1 or (frame + d.Phase) % d.Every == 0) and (near and s.Shown or d.Live or s.Acc >= 1 / Cfg.FarHz)
	if go then d.Live = false end -- (Actors says it again)
	d.Rest = not go
	return go
end

return Director
