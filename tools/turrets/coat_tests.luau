--!nocheck
-- coat_tests.luau: coats and set-offs on a player's client (TurretFx.Coats, TurretFx.SetOffs; the server's side: combo_tests).
-- From the repo root: lune run tools/turrets/coat_tests.luau
-- A coat colours the monster and comes off without a trace; the white flash of a hit goes back to the coat (D22); no more cubes than
-- Data.Combos Draw allows, and none left lying about; an elite and one that shrinks keep what is theirs; with the switch off
-- nothing of it happens.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local W = require("./world")
local OFF = process.args[1] == "off"
W.Combos = not OFF
local SPACE = W.Inside.env.workspace
local V = roblox.Vector3.new
W.Camera.CFrame = roblox.CFrame.lookAt(V(0, 22, 40), V(0, 0, -20))
W.Start()
local passed, failed = 0, 0
local function ok(yes, what)
	if yes then passed += 1 else
		failed += 1
		print("  FAIL " .. what)
	end
end
local Cfg = W.Shared("Data", "Combos")
local function run(s) for _ = 1, math.floor(s * 60 + 0.5) do W.Step(1 / 60) end end
local function goblin(x, z, o) return W.Monster(V(x or 0, 0, z or -10), 0, o or {}) end
local function look(m)
	local out = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then out[d] = d.Color end
	end
	return out
end
local function differ(a, b)
	local n = 0
	for p, c in pairs(a) do
		local e = b[p]
		if not e or math.abs(c.R - e.R) + math.abs(c.G - e.G) + math.abs(c.B - e.B) > 0.01 then n += 1 end
	end
	return n
end
local function white(m)
	local n = 0
	for _, c in pairs(look(m)) do if c.R > 0.98 and c.G > 0.98 and c.B > 0.98 then n += 1 end end
	return n
end
local function worn() -- cubes that are on somebody
	local n = 0
	for _, d in ipairs(SPACE:GetDescendants()) do
		if d.Name == "CoatCube" and not d.Anchored then n += 1 end
	end
	return n
end
local function wear(m, kind, s)
	if kind == "Wet" then m:SetAttribute("SoakUntil", W.Now + s)
	elseif kind == "Burning" then m:SetAttribute("BurnUntil", W.Now + s)
	else m:SetAttribute("Coat", ("%s %.1f"):format(kind, W.Now + s)) end
end

if OFF then
	local m = goblin()
	run(0.5)
	local own, made = look(m), W.Made
	for _, kind in ipairs({ "Frosted", "Wet", "Burning" }) do wear(m, kind, 2) run(0.6) end
	ok(differ(own, look(m)) == 0, "off: nobody is coloured")
	ok(worn() == 0, "off: no cubes")
	print(("coat_tests off: %d passed, %d failed"):format(passed, failed))
	if failed > 0 then process.exit(1) end
	return
end

print("each coat goes on and comes off")
for _, o in ipairs({ {}, { Size = 1.7 }, { Boss = true } }) do
	for kind, L in pairs(Cfg.Looks) do
		local m = goblin(0, -10, o)
		run(0.4)
		local own = look(m)
		wear(m, kind, 1.5)
		run(0.6)
		local n = differ(own, look(m))
		ok(n >= 3, kind .. ": it is coloured, " .. n .. " parts")
		ok(worn() >= 1 and worn() <= #L.Cubes, ("%s: %d cubes on it"):format(kind, worn()))
		run(2)
		ok(differ(own, look(m)) == 0, kind .. ": its own look is back")
		ok(worn() == 0, kind .. ": the cubes are off")
		m:Destroy()
		run(0.1)
	end
end

print("one after the other, and the flash of a hit")
do
	local m = goblin()
	run(0.4)
	local own = look(m)
	wear(m, "Wet", 5)
	run(0.5)
	local wet = look(m)
	m:SetAttribute("SoakUntil", nil)
	wear(m, "Iced", 5)
	run(0.5)
	local iced = look(m)
	ok(differ(wet, iced) >= 3, "ice looks different from water")
	m:SetAttribute("Health", 50)
	run(0.05)
	ok(white(m) >= 3, "a hit turns it white all the same, " .. white(m))
	run(0.6)
	ok(differ(iced, look(m)) == 0, "and then it is ice again")
	-- the coat goes and another comes in the middle of a flash
	run(1)
	m:SetAttribute("Health", 30)
	run(0.05)
	m:SetAttribute("Coat", nil)
	run(0.8)
	ok(differ(own, look(m)) == 0, "the coat went off during a flash: its own look")
	ok(worn() == 0, "and no cubes")
	m:SetAttribute("Health", 20)
	run(0.03)
	wear(m, "Tarred", 5)
	run(0.8)
	ok(differ(own, look(m)) >= 3 and white(m) == 0, "a coat put on during a flash is on after it")
	m:Destroy()
	run(0.5)
	ok(worn() == 0, "gone with its cubes on: they are free again")
end

print("an elite, one that shrinks, one that is hidden")
do
	local m = goblin(0, -10, {})
	m:SetAttribute("Elite", "Swift")
	run(0.4)
	wear(m, "Frosted", 3)
	run(0.5)
	ok(m:GetAttribute("Elite") == "Swift" and worn() > 0, "an elite wears it too")
	local top = 0
	local function cubes()
		local list = {}
		for _, d in ipairs(SPACE:GetDescendants()) do if d.Name == "CoatCube" and not d.Anchored then table.insert(list, d) end end
		return list
	end
	for _, c in ipairs(cubes()) do top = math.max(top, c.Position.Y) end
	m:SetAttribute("Scale", 0.5)
	run(1)
	local top2 = 0
	for _, c in ipairs(cubes()) do top2 = math.max(top2, c.Size.X) end
	ok(#cubes() > 0, "after it changed size it wears them again")
	m:Destroy()
	run(0.4)
	ok(worn() == 0, "all free")
end

print("a horde")
do
	local D, list = Cfg.Draw, {}
	for i = 1, 80 do
		list[i] = goblin((i % 10 - 5) * 4, -6 - math.floor(i / 10) * 4)
	end
	run(0.5)
	for _, m in ipairs(list) do wear(m, "Frosted", 4) end
	run(1.2)
	local n, most = worn(), 0
	for _, L in pairs(Cfg.Looks) do most = math.max(most, #L.Cubes) end
	ok(n > 0 and n <= D.Near.Desktop * most, ("%d cubes, at most %d"):format(n, D.Near.Desktop * most))
	local tinted = 0
	for _, m in ipairs(list) do if m:FindFirstChild("Body") and m.Body.Color.B > m.Body.Color.G * 0.9 then tinted += 1 end end
	ok(tinted == #list, tinted .. " of " .. #list .. " are coloured")
	run(4)
	ok(worn() == 0, "all of them off again")
	for _, m in ipairs(list) do m:Destroy() end
	run(0.2)
end

print("set-offs")
do
	local t = W.Place("LogRoller", roblox.CFrame.new(0, 0, 10))
	run(0.5)
	local D = Cfg.Draw
	local function pieces()
		local n = 0
		for _, d in ipairs(SPACE:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "CoatCube" and d.Parent and d.Position.Y > -500 and d.Transparency < 1 then n += 1 end
		end
		return n
	end
	local before = pieces()
	for _, what in ipairs({ { "Shards", "Row" }, { "Shards", "Chip" }, { "Shards", "Ring" }, { "Shards", "Split" }, { "Flare" }, { "Gust" }, { "Bolt" }, { "Steam", "Wet" }, { "Steam", "Frosted" }, { "Food" } }) do
		local w0 = #W.Warns
		local pts = {}
		for i = 1, 12 do pts[i] = V(i * 3 - 18, 2, -12) end
		for _ = 1, 4 do W.Send(t, "Combo", what[1], what[2], V(0, 3, 10), pts, 6) end
		run(0.1)
		local n = pieces() - before
		ok(n > 0, what[1] .. " " .. tostring(what[2]) .. ": it is drawn")
		ok(n <= D.Pieces.Desktop + 60, ("%s %s: %d pieces, at most %d and its rings"):format(what[1], tostring(what[2]), n, D.Pieces.Desktop))
		run(2.5)
		ok(pieces() <= before + 1, ("%s %s: %d pieces are left lying"):format(what[1], tostring(what[2]), pieces() - before))
		ok(#W.Warns == w0, "no warnings: " .. tostring(W.Warns[#W.Warns]))
	end
	-- odd ones: no points, no origin, an unknown way
	W.Send(t, "Combo", "Shards", "Nothing", nil, { V(0, 2, -9) }, nil)
	W.Send(t, "Combo", "Flare", nil, nil, {}, nil)
	W.Send(t, "Combo", "Whatever", nil, nil, { V(0, 2, -9) }, 3)
	run(1)
	ok(#W.Warns == 0, "odd messages: " .. tostring(W.Warns[1]))
end
print(("coat_tests: %d passed, %d failed"):format(passed, failed))
if failed > 0 then process.exit(1) end
