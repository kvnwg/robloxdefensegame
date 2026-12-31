--!nocheck
-- coat_cost.luau: what coats on a whole horde cost a player's client (TurretFx.Coats; Data.Combos Draw). 300 goblins walk in a lane, `n` of them
-- get a new coat every second, all kinds, and ten times a second somebody is hit (white flash). From the repo root:
--   lune run tools/turrets/coat_cost.luau [desktop|phone|low] [n = 60] [off]
--   storm: every one of the 300 gets the same coat in the same frame, once
-- It says: monsters coated, cubes worn (parts that Roblox moves along with them), properties written a frame (average, most in one frame),
-- Instances made, script time (Lune's: only for comparing with "off").
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local W = require("./world")
local Crowd = require("./crowd")
local V = roblox.Vector3.new
local opt, N = {}, 60
for _, a in ipairs(process.args) do
	opt[a] = true
	N = tonumber(a) or N
end
W.Combos = not opt.off
W.SolveEvery = 8
if opt.phone then W.Touch() W.Camera.ViewportSize = roblox.Vector2.new(844, 390) end
if opt.low then W.Player:SetAttribute("LowFx", true) end
Crowd.Camera(W, "a")
W.Start()
math.randomseed(1)
local list = {}
for i = 1, 300 do
	local m = W.Monster(V(0, 0, 0), math.pi, { Size = i % 9 == 5 and 1.7 or 1 })
	list[i] = { M = m, X = (i * 37 % 41 - 20) * 1.6, Z = -4 - i * 0.32, Hp = 100 }
end
local Coats = not opt.off and W.Require("TurretFx.Coats")
local SKIP = { Transform = true, C1 = true, Parent = true, CFrame = true } -- (the walk's joints, and what they move)
local now, total, most, made, props = 0, 0, 0, W.Made, {}
W.OnWrite = function(p, k)
	if SKIP[k] or p.ClassName == "Motor6D" or p.Name == "Root" then return end
	now += 1
	props[k] = (props[k] or 0) + 1
end
local KINDS = { "Frosted", "Iced", "Tarred", "Wet", "Burning" }
local function coat(m, kind)
	if kind == "Wet" then m:SetAttribute("SoakUntil", W.Now + 5)
	elseif kind == "Burning" then m:SetAttribute("BurnUntil", W.Now + 3)
	else m:SetAttribute("Coat", ("%s %.1f"):format(kind, W.Now + 6)) end
end
local frames, seconds, due, hits, cubes, peak, ms, stormed = 0, 20, 0, 0, 0, 0, 0, nil
while frames < seconds * 60 do
	frames += 1
	now = 0
	due += opt.storm and 0 or N / 60
	while due >= 1 do
		due -= 1
		coat(list[math.random(300)].M, KINDS[math.random(5)])
	end
	if opt.storm and frames == 300 then for _, e in ipairs(list) do coat(e.M, "Frosted") end end
	hits += 1 / 6
	while hits >= 1 do
		hits -= 1
		local e = list[math.random(300)]
		e.Hp -= 0.01
		e.M:SetAttribute("Health", e.Hp)
	end
	for _, e in ipairs(list) do
		e.Z += 9 / 60
		if e.Z > -3 then e.Z -= 97 end
		W.Go(e.M, V(e.X, 0, e.Z), math.pi)
	end
	local t0 = os.clock()
	W.Step(1 / 60)
	ms += os.clock() - t0
	total += now
	if now > most then most = now end
	if Coats then
		cubes += Coats.Count()
		peak = math.max(peak, Coats.Count())
	end
	if opt.storm and frames > 300 and not stormed and now < 20 then stormed = frames - 300 end
end
local n = 0
for _, e in ipairs(list) do
	local m = e.M
	local c = m:GetAttribute("Coat")
	if c and tonumber(c:match(" (.+)$")) > W.Now or (m:GetAttribute("SoakUntil") or 0) > W.Now or (m:GetAttribute("BurnUntil") or 0) > W.Now then n += 1 end
end
local by = {}
for k, v in pairs(props) do table.insert(by, { k, v / frames }) end
table.sort(by, function(a, b) return a[2] > b[2] end)
for i, e in ipairs(by) do by[i] = ("%s %.1f"):format(e[1], e[2]) end
print(table.concat(process.args, " "))
print(("  %d wear one at the end; cubes worn %.0f (at most %d); written a frame %.1f (at most %d): %s"):format(n, cubes / frames, peak, total / frames, most, table.concat(by, ", ", 1, math.min(#by, 8))))
print(("  Instances made %d; script %.2f ms a frame%s"):format(W.Made - made, ms / frames * 1000, stormed and ("; the storm was drawn after " .. stormed .. " frames") or ""))
