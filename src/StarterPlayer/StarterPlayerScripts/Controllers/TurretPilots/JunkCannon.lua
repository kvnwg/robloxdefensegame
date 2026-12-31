-- Piloting the Junk Cannon (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a vacuum cleaner that shoots. Its boots, pans and clocks lie
-- about on the lane. Hold and sweep the draught over them: plop, plop, plop, into the bag. Let go over the monsters and all of it comes down
-- on them at once: the fuller the bag, the wider and harder. Then it lies there, and you sweep again. Too greedy: it has to sneeze.
-- The draught, every piece that is drawn up and the shot are here at once, with the same rules as on the server; what it hits is the
-- server's, and where the pieces come to lie.
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, SMOKE = Color3.fromHex("ffffff"), Color3.fromHex("e9e4d8")

local Way = { On = {} }

function Way.Start(k)
	-- On = it draws since; Got = the numbers it drew up; Free = when it may draw again; Mine = the shot I showed already, and when
	k.Glide = nil
	k.My = { Got = {}, Sucks = 0, Free = 0, X = 0, Z = 0, Wide = 0 }
end

local function fire(k, sneeze: boolean?)
	local P, my, s = k.P, k.My, k.S
	local n, list = #my.Got, my.Got
	my.Got, my.On, my.First, my.Sucks, my.Free = {}, nil, nil, 0, k.Now + P.Next
	if n == 0 then
		k:Do("Puff")
		k:Word("PFFT.", SMOKE)
		my.Puffed = k.Now
		return
	end
	local much = n / P.Pieces
	local wide = (P.Wide[1] + (P.Wide[2] - P.Wide[1]) * much) * (sneeze and P.Sneeze or 1)
	local spots = {}
	for i, no in ipairs(list) do
		local dx, dz = PilotMoves.Scatter(i, n, wide * 0.85)
		local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
		local on = 1 + (P.On[1] + (P.On[2] - P.On[1]) * ((no * 0.618) % 1)) / d
		spots[i] = s:Ground(k.Spot.X + dx * on, k.Spot.Z + dz * on)
	end
	k:Aim(k.Spot)
	k:Do("Salvo", list, k.Spot, spots, wide, sneeze)
	my.Mine = { At = k.Now, List = list }
	k:Kick(-1.2 - 3.4 * much, 0, 0.3 + 0.9 * much)
	k:Punch(3 + 8 * much)
	k:Buzz(much > 0.6 and "Burst" or "PlaceLock")
	if sneeze then k:Word("ACHOO!", Color3.fromHex("9cc659"), true) elseif n >= P.Pieces then k:Word("ALL OF IT!", C.Gold, true) elseif n >= P.Enough then k:Word("JUNK DAY!", C.Gold) end
end

function Way.Press(k)
	local my = k.My
	my.On = math.max(k.Now, my.Free)
	k:Sound("RollWhoosh", { Speed = 0.7, Volume = 0.8 })
	k:Buzz("PlaceTick")
	k:Kick(-0.4, 0, 0.15)
end

function Way.Release(k)
	if k.My.On then fire(k) end
end

---------------------------------------------------------------- what the server says
function Way.On.Nozzle(k, _, new)
	if not k.Playing or not k.S.Heap then return end
	-- (a piece I didn't see it draw up: it has it all the same)
	for _, i in ipairs(new) do
		local c = k.S.Heap[i]
		if c and k.My.On and not table.find(k.My.Got, i) and k.Show.Suck(k.S, i) then table.insert(k.My.Got, i) end
	end
	return true
end

function Way.On.Salvo(k, list, at, spots, _, sneeze)
	local my, H = k.My, k.S.Heap
	local mine = my.Mine
	my.Mine = nil
	if not mine or k.Now - mine.At > 1 or not H then
		my.Got, my.On, my.First = {}, nil, nil
		if sneeze and k.Playing then k:Word("ACHOO!", Color3.fromHex("9cc659"), true) end
		return
	end
	-- where each comes to lie; and those that weren't in it, or that I didn't see
	local seen = {}
	for j, i in ipairs(list) do
		local c = H[i]
		seen[i] = true
		if c then
			c.At = spots[j]
			if c.In then
				c.In = false
				c.Go = { T = k.Now, Fly = k.P.Fly, Lie = k.P.Lie, From = k.S:Point("Barrel", 0, 2.85, -2.1), Mid = at, High = k.P.High }
			end
		end
	end
	for _, i in ipairs(mine.List) do
		local c = H[i]
		if c and not seen[i] and c.Home then c.At = c.Home end
	end
	return true
end

function Way.On.Puff(k)
	local my = k.My
	if my.Puffed and k.Now - my.Puffed < 1 then my.Puffed = nil return true end
	return not k.Playing
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	local H = s.Heap
	local ax, az = my.X, my.Z
	my.X, my.Z = k.X, k.Y
	s.At = now
	if not my.On and k.Held and k.Playing and now >= my.Free + P.Sorry then my.On = now end
	local on = my.On and now >= my.On and k.Playing
	if on and H then
		s.Draw = { At = k.Spot, Till = now + 0.1 }
		my.Sucks = math.min(my.Sucks + dt / P.Gulp, 2)
		while my.Sucks >= 1 and #my.Got < P.Pieces do
			local best, bestD
			for i = 1, P.Pieces do
				local c = H[i]
				if c and not c.In and not c.Go then
					local d = PilotMoves.Off(c.At.X - k.Foot.X, c.At.Z - k.Foot.Z, ax, az, k.X, k.Y)
					if d <= P.Nozzle and d < (bestD or math.huge) then best, bestD = i, d end
				end
			end
			if not best then break end
			my.Sucks -= 1
			H[best].Home = H[best].At
			k.Show.Suck(s, best)
			table.insert(my.Got, best)
			my.First = my.First or now
			k:Buzz("PlaceTick")
			k:Kick(0.15, (math.random() - 0.5) * 0.4, -0.04)
			if #my.Got == P.Pieces then
				k:Word("FULL! FIRE!", C.Gold, true)
				k:Sound("RevealPop", { Speed = 0.8 })
				k:Buzz("Light")
			end
		end
		if my.First and now - my.First >= P.Choke then fire(k, true) end
	end
	if k.Playing then k:Aim(k.Spot) end
	-- one ring: as wide as it draws, and with something in the bag as wide as it would hit
	local n = #my.Got
	local far = PilotAim.Thick(k, cf, k.Spot)
	my.Wide += ((n > 0 and P.Wide[1] + (P.Wide[2] - P.Wide[1]) * n / P.Pieces or P.Nozzle) - my.Wide) * (1 - math.exp(-14 * dt))
	local r = math.max(my.Wide, 1)
	s:Spot("Aim", k.Spot, r, n >= P.Enough and C.Gold or n > 0 and Color3.fromHex("ff8a2b") or WHITE, (on or n > 0) and 0.05 or 0.3, r - (n > 0 and 0.55 or 0.36) * far, true)
	k:Label(n >= P.Enough and "LET GO!" or nil)
	return cf, CAM.Fov - (on and 2 or 0), k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S.Draw = nil
end

return Way
