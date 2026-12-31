-- Piloting the Hot Potato (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): click, and it flies at whoever is nearest to your pointer.
-- Then you say who gets it next, and next, and next: every throw makes the bang bigger, and the ring that closes in on whoever has it is the time
-- you have left. Eight throws and it is the last one's. Too slow, and it goes off in their hands. A click while it still flies counts as well.
-- Every throw is here at once, by the same rules as on the server (Services.Acts.HotPotato); who it burns and the bang are the server's.
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, RED, ORANGE = Color3.fromHex("ffffff"), Color3.fromHex("ff4a26"), Color3.fromHex("ff8a2b")

local Way = { On = {} }

function Way.Start(k)
	-- R = the potato that is out: { M (the model that has it or gets it), At, Air, Next, Caught, Due, N = throws so far, Had }; Key = its number in
	-- the show (mine: below 0), No = the server's; Want = a press that waits; Free = when there is a new one
	k.Glide = nil
	k.My = { Free = 0, Key = 0 }
end

local function lives(model): boolean
	return model ~= nil and model.Parent ~= nil and (tonumber(model:GetAttribute("Health")) or 1) > 0
end

local function place(model, at: Vector3): Vector3
	return lives(model) and model.PrimaryPart and model.PrimaryPart.Position or at
end

-- who would get it, as on the server
local function chosen(k, R)
	local x, z = k.Foot.X + k.X, k.Foot.Z + k.Y
	local best, bestD
	for _, m in ipairs(k:Monsters()) do
		if not (R and m.Model == R.M) and not m.Model:GetAttribute("GoneKind") then
			local far = R and math.sqrt((m.Position.X - R.At.X) ^ 2 + (m.Position.Z - R.At.Z) ^ 2) - k.P.Reach
				or math.sqrt((m.Position.X - k.Foot.X) ^ 2 + (m.Position.Z - k.Foot.Z) ^ 2) - k.Range
			if far <= m.R then
				local d = math.sqrt((m.Position.X - x) ^ 2 + (m.Position.Z - z) ^ 2) - m.R + (R and R.Had[m.Model] and k.P.Again or 0)
				if d < (bestD or math.huge) then best, bestD = m, d end
			end
		end
	end
	return best
end

local function toss(k)
	local P, my = k.P, k.My
	local m = chosen(k)
	local at = m and m.Position or k.Spot
	my.Want, my.No, my.Key = nil, nil, my.Key - 1
	my.R = { M = m and m.Model, At = at, Air = true, Next = k.Now + P.Windup + P.Fly, N = 0, Had = {}, From = k.Now }
	k:Aim(at)
	k:Do("Lob", my.Key, m and m.Model or false, at, P.Windup, P.Fly)
	k:Sound("RollWhoosh", { Speed = 1.5, Volume = 0.6 })
	k:Kick(-1.6, 0, 0.35)
	k:Buzz("PlaceLockSmall")
end

local function pass(k)
	local P, my = k.P, k.My
	local R = my.R
	local m = chosen(k, R)
	if m then R.M, R.At = m.Model, m.Position end
	R.N += 1
	R.Air, R.Next, R.Want = true, k.Now + P.Hand, nil
	k:Do("Pass", my.Key, R.M or false, R.At, P.Hand, R.N)
	k:Kick(-0.35 - 0.08 * R.N, (math.random() - 0.5) * 0.8, 0.08)
	k:Buzz("PlaceTick")
end

function Way.Press(k)
	local P, my = k.P, k.My
	local R = my.R
	if not R then
		if k.Now >= my.Free then toss(k) return end
		my.Want = k.Now
	elseif R.N >= P.Throws then
		my.Want = k.Now
	elseif not R.Air and k.Now >= R.Caught + P.Hop then
		pass(k)
		return
	else
		R.Want = k.Now
	end
	k:Sound("PotatoTick", { Speed = 1.7 })
end

---------------------------------------------------------------- what the server says
function Way.On.Lob(k, no, m, at)
	local my = k.My
	if not k.Playing then return end
	if not my.R or my.No then -- (I didn't know)
		my.Key, my.No = no, no
		my.R = { M = m or nil, At = at, Air = true, Next = k.Now + k.P.Fly, N = 0, Had = {}, From = k.Now }
		return
	end
	my.No = no
	local p = k.S.Spuds[my.Key]
	my.R.M, my.R.At = m or nil, at
	if p then p.M, p.At = m or nil, at end
	return true
end

function Way.On.Pass(k, no, m, at, seconds, n)
	local my = k.My
	local R = my.R
	if not R or no ~= my.No then return end
	R.M, R.At = m or nil, at
	if R.N ~= n or not R.Air then -- (it fell out of their hands)
		R.N, R.Air, R.Next = n, true, k.Now + seconds
		k:Do("Pass", my.Key, m, at, seconds, n)
	else
		local p = k.S.Spuds[my.Key]
		if p then p.M, p.At = m or nil, at end
	end
	return true
end

function Way.On.Bang(k, no, at, r, n, late)
	local my = k.My
	if not my.R or no ~= my.No then return end
	k:Do("Bang", my.Key, at, r, n)
	local crisp = n >= k.P.Throws and my.R.N < n -- (whoever got it was on fire already: GameConfig.Combos)
	my.R, my.No, my.Free = nil, nil, k.Now + k.P.Next
	local much = math.min(n / k.P.Throws, 1)
	k:Kick(0.8 + 2.6 * much, (math.random() - 0.5) * 2, -0.2 - 0.5 * much)
	k:Punch(-2 - 6 * much)
	k:Buzz(much > 0.6 and "Burst" or "Light")
	if k.Playing then
		if crisp then k:Word("EXTRA CRISPY!", ORANGE, true) elseif n >= k.P.Throws then k:Word("MASHED!", C.Gold, true) elseif late and n <= 2 then k:Word("TOO SLOW!", WHITE) elseif n >= 4 then k:Word("BANG!", ORANGE) end
	end
	return true
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	local R = my.R
	if R then
		R.At = place(R.M, R.At)
		if R.Air and now >= R.Next then
			-- caught
			R.Air, R.Caught = false, now
			R.Fuse = R.N >= P.Throws and P.UhOh or P.Fuse[1] + (P.Fuse[2] - P.Fuse[1]) * R.N / P.Throws
			R.Due = now + R.Fuse
			if R.M then R.Had[R.M] = true end
			k:Kick(0.3, 0, 0)
			if k.Playing then
				if R.N >= P.Throws then k:Word("UH-OH!", RED, true) elseif R.N == 4 then k:Word("HOT!", ORANGE) elseif R.N == 6 then k:Word("HOTTER!", RED) end
			end
		end
		if not R.Air and R.Want and R.N < P.Throws and now >= R.Caught + P.Hop then pass(k) end
		-- (the server's bang never came)
		if not R.Air and now > R.Due + 1.5 then my.R, my.No, R = nil, nil, nil end
	elseif my.Want and now >= my.Free then
		if now - my.Want < P.Early and k.Playing then toss(k) else my.Want = nil end
		R = my.R
	end

	local far = PilotAim.Thick(k, cf, k.Spot)
	local last = R and R.N >= P.Throws
	local m = k.Playing and not last and chosen(k, R) or nil
	s:Spot("Dot", k.Spot, 0.4 * far, WHITE, 0.1, nil, true)
	if m then
		local at = place(m.Model, m.Position)
		local r = m.R + 1.4
		local on = R and R.Want ~= nil
		s:Spot("Aim", s:Ground(at.X, at.Z), r, on and ORANGE or C.Gold, 0.05, r - 0.42 * far, true)
		if R then
			local p = s.Spuds[my.Key]
			local from = p and p.Pos or R.At
			s:Beam("Throw", from, at + Vector3.new(0, m.R * 0.6, 0), 0.3 * far, 0.3 * far, on and ORANGE or C.Gold, 0.35)
		else
			s:Beam("Throw")
		end
	else
		s:Spot("Aim")
		s:Beam("Throw")
	end
	-- the time that is left: a ring closing in on whoever has it
	if R and not R.Air then
		local left = math.clamp((R.Due - now) / R.Fuse, 0, 1)
		local r = 1.4 + 5 * left
		s:Spot("Time", s:Ground(R.At.X, R.At.Z), r + 0.4 * far, left < 0.4 and RED or WHITE, 0.05, r, true)
	else
		s:Spot("Time")
	end
	if not R and k.Playing then k:Aim(k.Spot) end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s:Spot("Aim")
	s:Spot("Dot")
	s:Spot("Time")
	s:Beam("Throw")
end

return Way
