-- PullMoment: the plan of a rare-pull cutscene (D18, docs/design-review/roll-cutscene/), shared by the server
-- (RollService: shield, Auto Roll pause, freeze, knockback, pillar) and the client (Controllers.PullCutscene), so
-- both use the same beat times. Odds are for the player (EffectiveOdds = N / Luck on that roll).
--   Plan(odds) -> nil below GameConfig.Reveal.CutsceneAt, else {
--     Kind = "Surge" | "Cataclysm", Odds, K (0..1, how far towards Cataclysm.MaxAt), Banner,
--     Length (seconds from the Jam), Lead (the short ticker before the Jam),
--     Cataclysm only: RitualAt, RitualSeconds, Beats (ritual beat times), Teases, BlackoutAt, ImplodeAt, ShatterAt,
--       CoronationAt, ReturnAt }
-- Lengths are fixed: Roll Speed and Quick Roll never shorten them.

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local RP = require(Data:WaitForChild("RollPresentation"))

local PullMoment = {}

local function cfg()
	return GameConfig.Reveal or {}
end

function PullMoment.Kind(odds)
	odds = tonumber(odds) or 0
	local r = cfg()
	if odds >= (r.MegaAt or 1e4) then
		return "Cataclysm"
	elseif odds >= (r.CutsceneAt or 1e3) then
		return "Surge"
	end
	return nil
end

function PullMoment.Banner(odds)
	local text = "HUGE PULL!"
	for _, b in ipairs(RP.Banners or {}) do
		if odds >= b.At then
			text = b.Text
		end
	end
	return text
end

function PullMoment.Plan(odds)
	odds = tonumber(odds) or 0
	local kind = PullMoment.Kind(odds)
	if not kind then
		return nil
	end
	local moment = cfg().Moment or {}
	local plan = { Kind = kind, Odds = odds, K = 0, Banner = PullMoment.Banner(odds), Lead = moment.TickerLead or 0.35 }
	if kind == "Surge" then
		plan.Length = RP.Surge.Length or 4.6
		return plan
	end
	local C = RP.Cataclysm
	local lo = math.log10(cfg().MegaAt or 1e4)
	local hi = math.log10(math.max(C.MaxAt or 1e9, 10 ^ (lo + 1)))
	local k = math.clamp((math.log10(math.max(odds, 1)) - lo) / (hi - lo), 0, 1)
	local R = C.Ritual
	plan.K = k
	plan.BlackoutAt = C.BlackoutAt
	plan.RitualAt = C.RitualAt
	plan.RitualSeconds = R.MinSeconds + (R.MaxSeconds - R.MinSeconds) * k
	plan.ImplodeAt = plan.RitualAt + plan.RitualSeconds
	plan.ShatterAt = plan.ImplodeAt - (C.ImplodeAt or -0.5)
	plan.CoronationAt = plan.ShatterAt + (C.ShatterTime or 0.3)
	plan.ReturnAt = plan.CoronationAt + (C.CoronationTime or 1.9)
	plan.Length = plan.ReturnAt + (C.ReturnTime or 0.6)
	-- ritual heartbeats: each gap shorter than the last (BeatAccel), the last one a beat before the implosion
	local n = math.floor(R.MinBeats + (R.MaxBeats - R.MinBeats) * k + 0.5)
	local t0 = plan.RitualAt + 0.3
	local span = plan.RitualSeconds - 0.55
	local a = R.BeatAccel or 0.82
	local sum = 0
	for i = 0, n - 2 do
		sum += a ^ i
	end
	local g = n > 1 and span / sum or 0
	plan.Beats = {}
	local t = t0
	for i = 1, n do
		table.insert(plan.Beats, t)
		t += g * a ^ (i - 1)
	end
	plan.Teases = 1 + math.floor(((R.MaxTeases or 3) - 1) * k + 0.5)
	return plan
end

-- The plan for a player who set Skip Reveals to "below 1 in skipBelow": a SURGE below it is a normal pop (no plan);
-- the CATACLYSM always plays (brief §10.4). The server (Auto Roll pause, shield, freeze) and the client use this.
function PullMoment.PlanFor(odds, skipBelow)
	local plan = PullMoment.Plan(odds)
	if plan and plan.Kind == "Surge" and (tonumber(odds) or 0) < (tonumber(skipBelow) or 0) then
		return nil
	end
	return plan
end

return PullMoment
