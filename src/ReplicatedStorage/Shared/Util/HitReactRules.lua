-- HitReactRules: when a hit stops a monster (Data.HitReact). The server uses it for the real stop (EnemyService); each
-- client runs it on the same hits to know when a monster stands, so its walk can hold still (EnemyHitReactController).
-- Pure: no Roblox calls, so it gives the same answer everywhere.
local HitReactRules = {}

-- Does a hit from `source` stop monsters? Turret and player hits do; hazards (weather, lava) give no such source.
function HitReactRules.SourceStops(cfg, source): boolean
	if type(source) ~= "table" then
		return false
	end
	if source.Player ~= nil then
		return true
	end
	local kinds = cfg and cfg.StopKinds
	return type(kinds) == "table" and source.Kind ~= nil and kinds[source.Kind] == true
end

-- Seconds after a stop ends before the monster can be stopped again (never below MinImmuneSeconds).
function HitReactRules.ImmuneSeconds(cfg, isBoss: boolean?): number
	local s = isBoss and (cfg.BossImmuneSeconds or cfg.ImmuneSeconds) or cfg.ImmuneSeconds
	return math.max(tonumber(s) or 0, tonumber(cfg.MinImmuneSeconds) or 0.1)
end

-- A hit lands at `now` on a monster that can't be stopped until `immuneUntil`. Returns its new stopUntil and
-- immuneUntil, or nil when this hit doesn't stop it (the stop is off, or the monster is standing or immune).
-- noStop (optional): the monster can't be stopped right now (model attribute NoStop: a Tank, a dashing Charge, a Leap
-- in the air, a Burrow underground; Data.MonsterPowers). It still flashes white (D22).
function HitReactRules.TryStop(cfg, now: number, immuneUntil: number?, isBoss: boolean?, noStop: boolean?): (number?, number?)
	if type(cfg) ~= "table" or cfg.Enabled == false or noStop then
		return nil, nil
	end
	local stop = tonumber(cfg.StopSeconds) or 0
	if stop <= 0 or now < (immuneUntil or 0) then
		return nil, nil
	end
	local stopUntil = now + stop
	return stopUntil, stopUntil + HitReactRules.ImmuneSeconds(cfg, isBoss)
end

-- The largest share of the time a monster under steady fire stands still (0..1).
function HitReactRules.StandShare(cfg, isBoss: boolean?): number
	if type(cfg) ~= "table" or cfg.Enabled == false then
		return 0
	end
	local stop = tonumber(cfg.StopSeconds) or 0
	if stop <= 0 then
		return 0
	end
	return stop / (stop + HitReactRules.ImmuneSeconds(cfg, isBoss))
end

return HitReactRules
