-- Piloting the Party Cake (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you carry a tall wobbling stack of party hats over the lane. Hold,
-- and whoever you sweep over gets one, each with the next note of the birthday tune. Let go: every hat gets its candle, and the tune comes back as
-- rockets. The stack is your count: give them all away. Nobody wears one for ever: after a few seconds the candles go by themselves.
-- Who gets a hat is worked out here at once, with the same maths as on the server (Util.HatLine); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local HatLine = require(RS.Shared.Util.HatLine)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local PartyHats = require(script.Parent.Parent.TurretFx.PartyHats)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local HOT = Color3.fromHex("ff5a4a")
local WARN = 0.9 -- seconds before they go by themselves: the ring blinks

local Way = { On = {} }

local function stack(k, open: number)
	local my, s = k.My, k.S
	local n = HatLine.Stack(tonumber(s.State.Candles) or 1, k.P, k.A.Candles)
	my.L, my.Open, my.Down, my.Wish = HatLine.New(n), open, false, false
	s.Extra = n
end

function Way.Start(k)
	k.Glide = nil
	k.My = { F = { X = 0, Z = 0 }, Go = 0 }
	stack(k, k.Now)
	k.S.OnBang = function(no: number)
		local my = k.My
		k:Kick(0.35, (no % 2 * 2 - 1) * 0.3)
		if no == my.Last then
			my.Last = nil
			k:Punch(7)
			k:Kick(-1.6, 0, 1.2)
			k:Buzz("Burst")
			k:Word(my.All and "SURPRISE!" or "HOORAY!", C.Gold, my.All)
		end
	end
end

---------------------------------------------------------------- what the server says (of your own go you know already)
function Way.On.Hats() return true end
function Way.On.Party() return true end

---------------------------------------------------------------- the button
local function give(k, all: boolean?)
	local my = k.My
	while true do
		local m = HatLine.Take(my.L, k.Now, k.P.Every, all)
		if not m then return end
		k:Do("Hats", #my.L.Given, { m })
		k:Kick(0.1)
		k:Buzz("PlaceTick")
		if not all then return end
	end
end

function Way.Press(k)
	k.My.Down = true
end

function Way.Release(k)
	local my, P, s = k.My, k.P, k.S
	if not my.Down then return end
	give(k, true)
	local given = my.L.Given
	local n = #given
	if n == 0 then
		k:Sound("CakeCandle", { Speed = 0.6 })
		k:Word("TOOT!", C.White or Color3.new(1, 1, 1))
	else
		local wide = k.A.Blast[1] + (k.A.Blast[2] - k.A.Blast[1]) * ((tonumber(s.State.Candles) or 1) - 1) / (k.A.Candles - 1)
		for first = 1, n, 12 do
			local mobs, points = {}, {}
			for i = first, math.min(first + 11, n) do
				local root = given[i].PrimaryPart
				local at = root and root.Position or k.Spot
				table.insert(mobs, given[i])
				table.insert(points, s:Ground(at.X, at.Z))
			end
			k:Do("Party", first, mobs, points, P.Lead + (first - 1) * P.Gap, P.Gap, P.Fly, wide)
		end
		my.Last, my.All = n, n >= my.L.N
		k:Punch(5)
		k:Kick(1.2, 0, 1)
		k:Buzz("PlaceLockSmall")
	end
	stack(k, k.Now + (n > 0 and P.Again or 0))
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, k.P.Camera, k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	local focus = k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	local F, L = my.F, my.L
	local ax, az = F.X, F.Z
	PilotMoves.Follow(F, k.Glide.X, k.Glide.Z, dt, P.Hand, P.Soft)
	local at = s:Ground(k.Foot.X + F.X, k.Foot.Z + F.Z)
	s.At = now
	if not k.Playing then -- (it goes on by itself)
		if #L.Given > 0 then
			PartyHats.Off(s)
			stack(k, now)
		end
		PartyHats.Stack(s)
		s:Spot("Aim", at, P.Touch, C.White or Color3.new(1, 1, 1), 0.5, P.Touch - 0.3 * PilotAim.Thick(k, cf, at))
		return cf, CAM.Fov, focus
	end
	k:Aim(at + Vector3.new(0, 2, 0))
	if my.Down and k.Held and now >= my.Open then
		for _, m in ipairs(k:Monsters()) do
			if not m.Model:GetAttribute("GoneKind") then
				HatLine.Sweep(L, m.Model, m.Position.X - k.Foot.X, m.Position.Z - k.Foot.Z, m.R,
					HatLine.Most(m.Model:GetAttribute("IsBoss"), m.Model:GetAttribute("Elite") ~= nil, P), ax, az, F.X, F.Z, P.Touch)
			end
		end
		give(k)
		if #L.Given >= L.N and not my.Wish then
			my.Wish = true
			k:Word("MAKE A WISH!", C.Gold)
			k:Punch(3)
		end
	end
	PartyHats.Stack(s, now >= my.Open and at or nil, #L.Given + 1, L.N)
	-- the time that is left: the ring closes, and blinks at the end
	local left = L.First and math.clamp(1 - (now - L.First) / P.Burn, 0, 1) or 1
	local hot = left * P.Burn < WARN and now * 8 % 1 < 0.5
	local thick = 0.3 * PilotAim.Thick(k, cf, at)
	s:Spot("Aim", at, P.Touch + 0.2, hot and HOT or k.Held and C.Gold or C.White or Color3.new(1, 1, 1), k.Held and 0.1 or 0.35,
		math.max((P.Touch + 0.2 - thick) * left, 0))
	if left <= 0 then k:Let() end
	return cf, CAM.Fov, focus
end

function Way.Stop(k)
	local s = k.S
	s:Spot("Aim")
	PartyHats.Stack(s)
	if #k.My.L.Given > 0 then PartyHats.Off(s) end
	s.OnBang, s.Extra = nil, nil
end

return Way
