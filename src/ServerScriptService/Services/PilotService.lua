-- PilotService: turrets that are played their own way (user request 2026-12-31: "each turret has a different way the player pilots
-- it"; plan and contract: docs/design-review/piloting/PLAN.md, numbers: Data.Piloting and the turret's Act.Pilot).
-- ManningService gets the player on and off (D27) and gives every gunner of such a turret a pilot p (Begin / End); TurretActs asks p
-- every step whether the pilot plays (Step). While they do, the turret's Services.Acts.<Id>.Pilot decides what happens instead of its Act:
--   Start(t, p)              the pilot begins to play (the first move or press; again after a rest)
--   Step(t, p, now, dt)      every step of the engine
--   Press(t, p, now, since), Release(t, p, now, held)   the button; held = seconds; since = what the client's way says a press is measured
--                            from (its Since), in seconds, or nil: its own word, so hold it against your own clock
--   Rest(t, p)               has stopped: 3 seconds of nothing (the turret fights by itself, still 1.5x), or got off
--   (a way with two buttons, Act.Pilot.Keys.Left and Right: one more, side = 1 (left) or 2 (right); p.Sides[side] = is it down)
-- (all optional). p.X, p.Y = the pointer (Act.Pilot.Pointer says what it is), p.Held, p.HeldAt (when it went down), p.Skill;
-- p:Spot(t) = the ground at the pointer (Pointer = "Point"); p:Score(well, weight) = something went so well (0 to 1) and counts so much; p:Due(t) = the seconds of the turret's act there are to pay
-- for since the last time it was asked.
-- A turret that becomes another one (the Copycat; its copy c = t._copy): p:Become(t, c) = from now on c is played, its own way, with its own pointer and
-- keys; p:Become(t, nil) = the turret itself again. GET OFF on c means that too (the client sends side 0). While its own way plays, p.Lets = true
-- leaves the fighting to the turret.
-- Everything the client says is checked: whose turret, NaN and infinity, order, how often, how far; the rest the acts decide. The buff is
-- Rate x (1 to 1.5 by Skill), so at best 2.25x whatever is sent.
-- Remotes: ManPilot (unreliable: number, x, y), ManButton (reliable: down, number, x, y, held, side). Model attributes for clients: PilotSkill
-- (0 to 1), Piloting (true while the pilot plays; of a copy: as Copy_Piloting), PilotAs (the ShowId of the copy they play) and PilotFrom (messages count
-- from this number on: those on their way when it became somebody else are meant for the other one).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Data"):WaitForChild("Piloting"))
local PilotMath = require(Shared:WaitForChild("Util"):WaitForChild("PilotMath"))

local PilotService = {}
local byPlayer = {} -- [player] = p
local P = {}
P.__index = P
local SEND, SKILL = Cfg.Send, Cfg.Skill

local function number(v, most: number?): boolean
	return type(v) == "number" and v == v and math.abs(v) < (most or 1e4)
end

-- a call into a way: an error is reported once and the turret goes on by itself
local told = {}
local function safe(t, what: string, fn, ...): boolean
	if not fn then return true end
	local ok, err = pcall(fn, ...)
	if ok then return true end
	local key = t.Item.Id .. what .. tostring(err)
	if not told[key] then
		told[key] = true
		warn(("[PilotService] %s.%s: %s"):format(t.Item.Id, what, tostring(err)))
	end
	return false
end

---------------------------------------------------------------- the pilot
-- where the pointer is, within what this way allows; returns whether that is a move
function P:_within(x: number, y: number): (number, number)
	local kind = self.Data.Pointer
	if kind == "Yaw" then
		x, y = PilotMath.Wrap(x), 0
	elseif kind == "Lever" then
		x, y = math.clamp(x, -1, 1), 0
	else
		local most = (tonumber(self.Player:GetAttribute("ManningRange")) or 30) * (self.As and self.As._reach or 1)
		local far = math.sqrt(x * x + y * y)
		if far > most then x, y = x * most / far, y * most / far end
	end
	return x, y
end
function P:_point(x: number, y: number): boolean
	local kind = self.Data.Pointer
	x, y = self:_within(x, y)
	local dx, dy = x - self.X, y - self.Y
	if kind == "Yaw" then dx = PilotMath.Wrap(dx) end
	if self.Pointed and dx * dx + dy * dy < SEND.Moved[kind] ^ 2 then return false end
	self.X, self.Y, self.Pointed = x, y, true
	return true
end

function P:Score(well: number, weight: number)
	self.Skill = PilotMath.Score(self.Skill, well, weight)
	self.ScoreAt = os.clock()
	self:_buff()
end

function P:Spot(t): Vector3
	return t:Ground(t.Foot.X + self.X, t.Foot.Z + self.Y)
end

function P:Due(t): number
	local now = os.clock()
	local s = math.clamp(now - self.PaidAt, 0, t._bank)
	self.PaidAt = now
	return math.max(s, 0.05) * t._rate
end

-- its Skill as damage, and for clients
function P:_buff()
	self.Man.DamageMult = PilotMath.Damage(self.Skill)
	local shown = math.floor(self.Skill * 50 + 0.5) / 50
	local model = self.Man.Obj.Model
	if self.Shown ~= shown and model then
		self.Shown = shown
		model:SetAttribute("PilotSkill", shown)
	end
end

function P:_play(t, on: boolean)
	if self.Playing == on then return end
	self.Playing = on
	self.PaidAt, self.PlayedAt = os.clock(), os.clock()
	t._most = on and self.Data.Crowd or nil -- (what the buff shows is what it does: a pilot hits more at once than it does by itself)
	if not on then self.Held, self.Sides, self.Said = false, { false, false }, {} end
	local model = self.Man.Obj.Model
	if model then model:SetAttribute(t._host and "Copy_Piloting" or "Piloting", on or nil) end
	local way = t._act.Pilot
	safe(t, on and "Pilot.Start" or "Pilot.Rest", on and way.Start or way.Rest, t, self)
end

-- t (the turret itself) is somebody else from now on: c = its copy, nil = nobody, itself
function P:Become(t, c)
	local was = self.T
	if was and (not was._host or t._copy == was) then self:_play(was, false) else self.Playing = false end
	self.As, self.T, self.Data, self.Lets, self.Turned = c, nil, (c or t).A.Pilot, nil, true
	self.X, self.Y, self.Pointed, self.Held, self.Sides = 0, 0, false, false, { false, false }
	self.Said, self.Finger = {}, {} -- (a finger that is still down pressed the other one)
	self.Number += SEND.Skip
	self.From = self.Number
	local now = os.clock()
	self.MovedAt, self.ScoreAt = c and -math.huge or now, now + SKILL.Turn -- (as when you get on: by itself until you move)
	table.clear(self.Buttons)
	local model = self.Man.Obj.Model
	model:SetAttribute("PilotAs", c and c.ShowId or nil)
	model:SetAttribute("PilotFrom", self.From)
end

-- Services.TurretActs, every step: does the pilot play? (false: the turret fights by itself)
function P:Step(t, now: number, dt: number): boolean
	local engine, host = t, t._host or t
	if not host._act.Pilot then return false end
	if self.As and self.As ~= host._copy then self:Become(host, nil) end -- (whoever it was is gone)
	t = self.As or host
	local way = t._act.Pilot
	self.T, self.Turned = t, nil
	local on = now - self.MovedAt < Cfg.Idle
	self:_play(t, on)
	if on then self:_finger() end
	local fine = true
	local nowX, nowY = self.X, self.Y
	for _, e in ipairs(self.Buttons) do
		self.X, self.Y = e.X, e.Y -- (where they pointed when they pressed: a later move may have come in the same frame)
		local side = e.Side
		local was = self.Held
		if side then was = self.Sides[side] end
		if e.Back then
			self:Become(host, nil)
			return true
		elseif e.Down ~= was and on then
			if side then
				self.Sides[side] = e.Down
				self.Held = self.Sides[1] or self.Sides[2]
			else self.Held = e.Down end
			if e.Down then
				self.HeldAt, self.DownAt[side or 1] = e.At, e.At
				fine = safe(t, "Pilot.Press", way.Press, t, self, now, e.Held, side) and fine
			else
				-- (its own word for how long, when that can be: the message takes different times down and up)
				local held = e.At - (self.DownAt[side or 1] or e.At)
				if e.Held and math.abs(e.Held - held) <= SEND.HeldSlack then held = e.Held end
				fine = safe(t, "Pilot.Release", way.Release, t, self, now, math.max(held, 0), side) and fine
			end
			if self.Turned then return true end -- (somebody else now: from the next step on)
		end
	end
	self.X, self.Y = nowX, nowY
	table.clear(self.Buttons)
	if on and fine then fine = safe(t, "Pilot.Step", way.Step, t, self, now, dt) end
	-- Skill runs out
	if self.Skill > 0 and now - self.ScoreAt > (on and SKILL.Keep or 0) then
		self.Skill = math.max(self.Skill - (on and SKILL.Fall or SKILL.IdleFall) * dt, 0)
		self:_buff()
	end
	if engine ~= host and host._copy ~= engine then return true end -- (the copy that asked is gone: its way took it away)
	return on and fine and t == engine and not self.Lets
end

---------------------------------------------------------------- what the client says
-- too many a second of this kind? (true: take it)
local function room(p, key: string, most: number): boolean
	local now = os.clock()
	local w = p.Windows[key]
	if now - w.At >= 1 then w.At, w.N = now, 0 end
	w.N += 1
	return w.N <= most
end
-- numbers that are none are dropped
local function real(n, x, y): boolean
	return number(n, 1e9) and number(x) and number(y)
end

local function onPilot(player, n, x, y)
	local p = byPlayer[player]
	if not p or not real(n, x, y) or not room(p, "Move", SEND.Hz * 3) or n <= p.Number then return end
	p.Number = n
	if p:_point(x, y) then p.MovedAt = os.clock() end
end

-- The button always ends up where the player's finger is, however quick they click. Only presses are counted (SEND.Buttons messages a second are half
-- as many presses); a press that was taken (Said) always gets its "up". Finger = the last press whose "up" hasn't come: one that was too many is taken
-- as soon as there is room, and so is one that is still held when the pilot plays on after a rest. So a flood is never more than that many
-- presses, and one message a button is all that is kept.
function P:_take(e)
	self.Said[e.Side or 1] = e.Down
	table.insert(self.Buttons, e)
end

local function onButton(player, down, n, x, y, held, side)
	local p = byPlayer[player]
	if not p or type(down) ~= "boolean" or not real(n, x, y) then return end
	if p.From and n <= p.From then return end
	if side == 0 then -- (GET OFF on what it has become)
		if p.As and down and room(p, "Button1", SEND.Buttons / 2) then table.insert(p.Buttons, { X = p.X, Y = p.Y, Back = true }) end
		return
	end
	local two = p.Data.Keys.Left ~= nil
	if two and side ~= 1 and side ~= 2 or not two and not p.Data.Keys.Button then return end
	side = two and side or nil
	local key, now = side or 1, os.clock()
	p.MovedAt = now
	if n > p.Number and room(p, "Move", SEND.Hz * 3) then
		p.Number = n
		p:_point(x, y)
	end
	local e = { X = 0, Y = 0, Down = down, At = now, Held = number(held) and held >= 0 and held or nil, Side = side }
	e.X, e.Y = p:_within(x, y)
	p.Finger[key] = down and e or nil
	if down == (p.Said[key] or false) then return end -- (up again after a press that was too many, or said twice)
	if not down or room(p, "Button" .. key, SEND.Buttons / 2) then p:_take(e) end
end

-- every step while the pilot plays: a finger that is down and hasn't counted yet
function P:_finger()
	for key = 1, 2 do
		local e = self.Finger[key]
		if e and not self.Said[key] and room(self, "Button" .. key, SEND.Buttons / 2) then
			e.At = math.max(e.At, self.PlayedAt)
			self:_take(e)
		end
	end
end

---------------------------------------------------------------- on and off (ManningService)
-- m: the gunner's record. Makes them a pilot when their turret has a way of its own.
function PilotService:Begin(m)
	local act = m.Obj.Item.Act
	if not act or not act.Pilot then return end
	local now = os.clock()
	local p = setmetatable({ Man = m, Player = m.Player, Data = act.Pilot, X = 0, Y = 0, Held = false, HeldAt = now, Sides = { false, false }, Said = {}, Finger = {}, DownAt = {}, Skill = 0, Playing = false,
		Number = -1, MovedAt = -math.huge, ScoreAt = now, PaidAt = now, Buttons = {}, Windows = { Move = { At = now, N = 0 }, Button1 = { At = now, N = 0 }, Button2 = { At = now, N = 0 } } }, P)
	m.Pilot, m.FireRateMult = p, Cfg.Buff.Rate
	byPlayer[m.Player] = p
	p:_buff()
end

function PilotService:End(m)
	local p = m.Pilot
	if not p then return end
	if byPlayer[m.Player] == p then byPlayer[m.Player] = nil end
	local t = p.T
	if t and not m.Obj.Dead and (not t._host or t._host._copy == t) then p:_play(t, false) end
	local model = m.Obj.Model
	if model and model.Parent then
		model:SetAttribute("PilotSkill", nil)
		model:SetAttribute("Piloting", nil)
		model:SetAttribute("PilotAs", nil)
		model:SetAttribute("PilotFrom", nil)
	end
end

function PilotService:Of(player) return byPlayer[player] end

function PilotService:Init()
	local Remotes = RS:WaitForChild("Remotes")
	local function remote(name, class)
		local r = Remotes:FindFirstChild(name)
		if not r then
			r = Instance.new(class)
			r.Name = name
			r.Parent = Remotes
		end
		return r
	end
	remote("ManPilot", "UnreliableRemoteEvent").OnServerEvent:Connect(onPilot)
	remote("ManButton", "RemoteEvent").OnServerEvent:Connect(onButton)
end

return PilotService
