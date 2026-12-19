-- WaveClock: the time a wave has to be cleared in (user request 2026-12-19, "timelimit of 2 minutes to beat each round.
-- at 1:30, highligh all mobs that are alive in red and visible through walls"; GameConfig.Run.WaveClock).
-- RunManager starts it when a wave starts (WaveLive) and stops it when the wave ends, the run ends or an admin skips;
-- when it runs out with monsters alive, RunManager removes the stuck ones and otherwise ends the run (EndReason
-- "TimeUp"). It stops while a rare-pull cutscene plays (Hold, RollService: overlapping holds of several players don't
-- add up, the latest end counts) and while every player is down and the revive offer is open (Pause / Resume,
-- RunManager). It requires no other service, so RunManager and RollService both use it without a require cycle.
-- Clients read RunState (HUDController's clock row, MonsterAlertController's red glow):
--   WaveClockTotal   the wave's seconds; 0 = no clock (between waves, or switched off)
--   WaveClockEnd     server time (workspace:GetServerTimeNow) it runs out while it counts; 0 while paused or stopped
--   WaveClockLeft    seconds left, written when it starts, pauses, resumes or is set (count down from WaveClockEnd)
--   WaveClockAlert   true from AlertLeft seconds left: every monster still alive glows red through walls
--   WaveClockOn      false while an admin has switched the clock off for this server (admin TOOLS; nothing saved)
-- Attributes change only on those events, never every frame.

local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local RunState = RS:WaitForChild("RunState")

local WaveClock = {}

local function cfg()
	return GameConfig.Run.WaveClock or {}
end

local on = cfg().Enabled ~= false -- the admin switch (SetEnabled); starts as the data says
local running = false
local total = 0       -- this wave's seconds
local left = 0        -- seconds left (kept up to date every frame while it counts)
local endsAt = 0      -- server time it runs out while counting; 0 while paused
local expired = false -- reached 0:00 (stays true until the clock stops)
local alert = false
local pauses = {}     -- [name] = true: paused until Resume(name) (the revive offer)
local holdUntil = 0   -- server time the latest hold ends (rare-pull cutscenes)
local last = { Left = nil, Total = 0, TimeUp = false } -- the clock that stopped last (the play log reads it)

local function now()
	return workspace:GetServerTimeNow()
end

local function isPaused(t)
	return next(pauses) ~= nil or t < holdUntil
end

local function publish()
	RunState:SetAttribute("WaveClockTotal", running and total or 0)
	RunState:SetAttribute("WaveClockEnd", running and endsAt or 0)
	RunState:SetAttribute("WaveClockLeft", running and math.max(0, left) or 0)
	RunState:SetAttribute("WaveClockAlert", running and alert or false)
end

local function step()
	if not running or expired then return end
	local t = now()
	local changed = false
	if isPaused(t) then
		if endsAt > 0 then -- pauses now: keep what is left
			left = math.max(0, endsAt - t)
			endsAt = 0
			changed = true
		end
	else
		if endsAt == 0 then -- counts again from what was left
			endsAt = t + left
			changed = true
		end
		left = math.max(0, endsAt - t)
	end
	local a = left <= (cfg().AlertLeft or 30)
	if a ~= alert then
		alert = a
		changed = true
	end
	if left <= 0 and endsAt > 0 then
		expired = true
		changed = true
	end
	if changed then publish() end
end

-- Starts the wave's clock at `seconds`. Returns false (and no clock) while it is switched off.
function WaveClock:Start(seconds: number): boolean
	if running then self:Stop() end -- (never two at once)
	last = { Left = nil, Total = 0, TimeUp = false } -- this wave's, filled in when it stops
	if not on then
		self:Stop()
		return false
	end
	running, expired = true, false
	total = math.max(1, tonumber(seconds) or 120)
	left = total
	alert = left <= (cfg().AlertLeft or 30)
	endsAt = isPaused(now()) and 0 or now() + left -- a cutscene or the revive offer already going: it starts paused
	publish()
	return true
end

-- Stops the clock (the wave ended, an admin skipped). Pauses and holds stay: they belong to the run, not the wave.
function WaveClock:Stop()
	if running then
		last = { Left = math.max(0, left), Total = total, TimeUp = expired }
	end
	running, expired, alert = false, false, false
	total, left, endsAt = 0, 0, 0
	publish()
end

-- A run starts or ends: no clock, no pause, no hold.
function WaveClock:Reset()
	self:Stop()
	table.clear(pauses)
	holdUntil = 0
end

-- Paused until Resume(name) (several names can pause it at once).
function WaveClock:Pause(name: string)
	pauses[name or "Pause"] = true
	step()
end

function WaveClock:Resume(name: string)
	pauses[name or "Pause"] = nil
	step()
end

-- Holds the clock for `seconds` from now (a rare-pull cutscene); holds overlap, they don't add up.
function WaveClock:Hold(seconds: number)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then return end
	holdUntil = math.max(holdUntil, now() + seconds)
	step()
end

function WaveClock:Running(): boolean
	return running
end

function WaveClock:Expired(): boolean
	step()
	return running and expired
end

function WaveClock:Left(): number
	step()
	return running and left or 0
end

function WaveClock:Total(): number
	return running and total or 0
end

function WaveClock:Paused(): boolean
	return running and endsAt == 0 and not expired
end

-- The clock that stopped last: { Left = seconds left when it stopped (nil: there was none), Total, TimeUp = it ran out }.
function WaveClock:Last()
	return last
end

-- Seconds of the clock for a wave (the last wave of a world gets LastWaveSeconds).
function WaveClock:SecondsFor(wave: number): number
	local c = cfg()
	if wave >= (GameConfig.Run.WavesToClear or 100) then
		return c.LastWaveSeconds or c.Seconds or 120
	end
	return c.Seconds or 120
end

-- Admin TOOLS: the clock on or off for this server (nothing saved). Off stops a running clock at once; on starts
-- with the next wave.
function WaveClock:SetEnabled(value: boolean)
	on = value == true
	RunState:SetAttribute("WaveClockOn", on)
	if not on then
		self:Stop()
		last = { Left = nil, Total = 0, TimeUp = false } -- (the play log shows this wave as one without a clock)
	end
end

function WaveClock:Enabled(): boolean
	return on
end

-- Admin TOOLS: sets the seconds left on a running clock (to test the red glow and the time-out). Returns false
-- without a running clock.
function WaveClock:SetLeft(seconds: number): boolean
	if not running then return false end
	expired = false
	left = math.max(0, tonumber(seconds) or 0)
	total = math.max(total, left) -- (the bar never shows more than full)
	if endsAt > 0 then endsAt = now() + left end
	alert = left <= (cfg().AlertLeft or 30)
	publish()
	step()
	return true
end

RunState:SetAttribute("WaveClockOn", on)
publish()
RunService.Heartbeat:Connect(step)

return WaveClock
