-- Piloting the Paint Popper (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): match three. The monsters come with a dab of paint on their
-- heads: red, blue or yellow. Point at one; hold the button and the chameleon turns from colour to colour, let go and it spits the one it
-- has (a tap: the same again). Bands show who would hang together: two of them, and it is a match: they pop, and the paint that flies about can
-- make the next one. The blob and its splat are here at once; who pops is the server's (Services.Acts.PaintPopper).
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local PAINT = { Color3.fromHex("ff4a38"), Color3.fromHex("3d95ff"), Color3.fromHex("ffd433") }
local NAMES = { "RED", "BLUE", "YELLOW" }
local PITCH = { 1, 1.25, 1.5 }
local LINKS = 5 -- bands at most

local Way = { On = {} }

function Way.Start(k)
	-- Colour = the one it had when the button went down, Now = the one it has now; Told = when I last spat (the server's colour isn't mine yet);
	-- Mine = [model] = when I painted it here
	k.Glide = nil
	local c = tonumber(k.S.State.Colour) or 1
	k.My = { Colour = c, Now = c, Told = 0, Mine = {} }
	k.S.Mine = true
end

local function ground(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

-- who gets it, as on the server
local function chosen(k)
	local at = ground(k.Spot or k.Foot)
	local best, bestD
	for _, m in ipairs(k:Monsters()) do
		if ground(m.Position - k.Foot).Magnitude <= k.Range + m.R then
			local d = (ground(m.Position) - at).Magnitude - m.R
			if d < (bestD or k.A.Near) then best, bestD = m, d end
		end
	end
	return best
end

-- those of a colour that would hang together with m: { monster, whose neighbour it is }, and how many coats that makes
local function together(k, m, colour: number)
	local coats, all, list = k.S.Coats or {}, {}, {}
	for _, o in ipairs(k:Monsters()) do
		local on = coats[o.Model]
		if on and on.C == colour and o.Model ~= m.Model then table.insert(all, { o, on.N }) end
	end
	local on = coats[m.Model]
	local n = on and on.C == colour and on.N + 1 or 1
	local open, i = { m }, 1
	while open[i] do
		for _, e in ipairs(all) do
			if not e.In and (ground(e[1].Position) - ground(open[i].Position)).Magnitude <= k.A.Near + e[1].R then
				e.In = true
				n += e[2]
				table.insert(open, e[1])
				table.insert(list, { e[1], open[i] })
			end
		end
		i += 1
	end
	return list, n
end

local function colourAfter(k, held: number): number
	return (k.My.Colour - 1 + math.floor(held / k.P.Turn)) % k.A.Colours + 1
end

function Way.Press(k)
	local my = k.My
	my.Colour = my.Now
	k:Label(NAMES[my.Now])
	k:Sound("UIClick", { Speed = PITCH[my.Now] })
	k:Kick(-0.3, 0, 0.12)
	k:Buzz("PlaceTick")
end

function Way.Release(k, held)
	local A, P, my = k.A, k.P, k.My
	my.Now = colourAfter(k, held)
	my.Colour, my.Told = my.Now, k.Now
	local colour = my.Now
	local m = chosen(k)
	local at = m and m.Position or k.Spot
	local air = math.max((at - (k.Foot + Vector3.new(0, 3.5 * k.Scale, 0))).Magnitude / P.FlySpeed, P.FlyMin)
	k:Label(nil)
	k:Aim(at)
	k:Do("Spit", colour, m and m.Model or false, air, at)
	k:Kick(-0.9, 0, 0.3)
	k:Buzz("PlaceLockSmall")
	if m then
		local model = m.Model
		local _, n = together(k, m, colour)
		my.Mine[model] = k.Now
		k.S:Later(air, function()
			if k.My ~= my or not model.Parent then return end
			k:Do("Splat", colour, model)
			k:Kick(0.3, 0, 0)
			if n >= A.Match then k:Punch(-1.5) end
		end)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Spit() return true end

function Way.On.Splat(k, colour, m)
	local my = k.My
	local on = m and k.S.Coats and k.S.Coats[m]
	return m ~= nil and my.Mine[m] ~= nil and k.Now - my.Mine[m] < 1.5 and on ~= nil and on.C == colour
end

function Way.On.Pop(k, colour, list, _, row)
	if not k.Playing then return end
	row = row or 1
	k:Kick(1 + 0.5 * math.min(#list, 6), (math.random() - 0.5) * 2, -0.25 - 0.08 * #list)
	k:Punch(-2 - math.min(#list, 6))
	k:Buzz((row > 1 or #list > 4) and "Burst" or "Knock")
	if row > 2 then k:Word("COMBO x" .. row .. "!", C.Gold, true)
	elseif row == 2 then k:Word("AND AGAIN!", PAINT[colour])
	elseif #list >= 5 then k:Word("SPLASH!", PAINT[colour], true)
	else k:Word(#list == 4 and "FOUR!" or "POP!", PAINT[colour]) end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local A, P, CAM, my, s, now = k.A, k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	if k.Held then
		local c = colourAfter(k, os.clock() - k.HeldAt)
		if c ~= my.Now then
			my.Now = c
			k:Label(NAMES[c])
			k:Sound("RollTick", { Speed = PITCH[c] })
			k:Buzz("PlaceTick")
		end
	elseif now - my.Told > 0.6 and s.State.Colour and s.State.Colour ~= my.Now then
		my.Now, my.Colour = s.State.Colour, s.State.Colour -- (it changed by itself while nobody played)
	end
	k:Do("Wear", my.Now)
	for model, at in pairs(my.Mine) do if now - at > 1.5 then my.Mine[model] = nil end end

	local far = PilotAim.Thick(k, cf, k.Spot)
	s:Spot("Dot", k.Spot, 0.4 * far, WHITE, 0.1, nil, true)
	local m = k.Playing and chosen(k) or nil
	local links, n = {}, 0
	if m then
		k:Aim(m.Position)
		links, n = together(k, m, my.Now)
		local match = n >= A.Match
		local r = m.R + 1.2 + (match and 0.35 * math.sin(now * 16) or 0)
		local floor = s:Ground(m.Position.X, m.Position.Z)
		s:Spot("Aim", floor, r, PAINT[my.Now], 0, r - (match and 0.75 or 0.5) * far, true)
		s:Spot("Edge", floor, r + 0.26 * far, WHITE, match and 0 or 0.5, r, true)
	else
		s:Spot("Aim")
		s:Spot("Edge")
	end
	for i = 1, LINKS do
		local e = links[i]
		if e then
			local up = Vector3.new(0, 0.7, 0)
			local w = (n >= A.Match and 0.75 or 0.3) * far
			s:Beam("Link" .. i, e[2].Position + up * e[2].R, e[1].Position + up * e[1].R, w, w, PAINT[my.Now], n >= A.Match and 0.1 or 0.45)
		else
			s:Beam("Link" .. i)
		end
	end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s.Mine = nil
	k:Label(nil)
	s:Spot("Aim")
	s:Spot("Edge")
	s:Spot("Dot")
	for i = 1, LINKS do s:Beam("Link" .. i) end
end

return Way
