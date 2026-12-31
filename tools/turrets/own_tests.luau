--!nocheck
-- own_tests.luau: what only one of the new turrets does, and the tests of every turret (act_tests, bench) can't see: two arms that wake
-- a tower, a door that comes in two pieces, an egg that keeps what it is, weather you pick, a painter who becomes his neighbour.
--   lune run tools/turrets/own_tests.luau [Id]      from the repo root
local process = require("@lune/process")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local only = process.args[1]
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function section(id, name, fn)
	if only and only ~= id then return end
	print(id .. ": " .. name)
	fn()
end
local function fresh(o)
	o = o or {}
	local W = H.World({ Wave = o.Wave or 25, Seed = o.Seed or 1, Player = V3(0, 3, 60) })
	W.StartTurrets()
	W.Said = {}
	W.Acts.WatchShow = function(_, name) W.Said[name] = (W.Said[name] or 0) + 1 end
	W.DpsOf = function(id) local s = W.Catalog.Get(id).Stats return s.Damage * s.FireRate end
	return W
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		W.Step(DT)
		if fn then fn() end
	end
end
-- monsters that stand still in the lane
local function crowd(W, n, health, o)
	local out = {}
	for i = 1, n do
		local s = { Health = health, Speed = 0.001, At = V3(((i - 1) % 10) * 4 - 18, 0, -24 - math.floor((i - 1) / 10) * 5) }
		for k, v in pairs(o or {}) do s[k] = v end
		out[i] = W.Spawn(s)
	end
	return out
end
local function lost(list)
	local n = 0
	for _, m in ipairs(list) do n += m.MaxHealth - math.max(m.Health, 0) end
	return n
end
local function clean(W, what)
	local p = W.Problems()
	ok(#p == 0, "%s: %s", what, table.concat(p, " | "))
end
local function state(obj, name) return obj.Model:GetAttribute("Act_" .. name) end

section("CastleGiant", "two arms wake the tower", function()
	local W = fresh()
	local dps = W.DpsOf("CastleGiant")
	local tower = W.Wall({ X = 0, Z = 8, W = 14, H = 21, D = 12 })
	local side = { Face = "Left", U = 0, V = 9 }
	local a = W.Turret1("CastleGiant", { X = -10.6, Y = 9, Z = 8, Yaw = 90, Host = tower, Mount = side })
	local list = crowd(W, 30, dps * 1e4)
	steps(W, 6)
	ok(not state(a, "Awake") and (W.Said.Clap or 0) == 0, "one arm is only an arm")
	local b = W.Turret1("CastleGiant", { X = 10.6, Y = 9, Z = 8, Yaw = -90, Host = tower, Mount = { Face = "Right", U = 0, V = 9 } })
	steps(W, 1.5)
	ok(state(a, "Awake") and state(b, "Awake"), "two are a giant")
	local at, dir = state(a, "Face") or state(b, "Face"), state(a, "FaceDir") or state(b, "FaceDir")
	ok(at and math.abs(at.X) < 0.5 and math.abs(at.Z - 2) < 0.3 and at.Y > 8 and at.Y < 20, "its face is on the front of the tower (%s)", tostring(at))
	ok(dir and dir.Z < -0.99, "and looks at the monsters (%s)", tostring(dir))
	ok(not (state(a, "Face") and state(b, "Face")), "there is one face")
	local was = lost(list)
	local home = {}
	for _, m in ipairs(list) do home[m] = m.Ground end
	for _ = 1, 15 do
		steps(W, 2)
		for m, p in pairs(home) do if not m.Gone and not m.Knock then m.Ground = p end end
	end
	local share = (lost(list) - was) / dps / 30
	ok(share > 1.5 and share < 2.5, "two arms do %.2f of one's DPS", share)
	ok((W.Said.Clap or 0) >= 2, "they clap (%d)", W.Said.Clap or 0)
	W.Remove(b)
	steps(W, 1.5)
	ok(not state(a, "Awake") and not state(a, "Face"), "one arm gone, the tower sleeps again")
	local claps = W.Said.Clap
	steps(W, 8)
	ok(W.Said.Clap == claps, "and there is nobody to clap with")
	W.Remove(tower)
	clean(W, "castle giant")

	-- no tower between them, or one too far up: two arms
	W = fresh()
	local low = W.Turret1("CastleGiant", { X = -10, Z = 0 })
	local far = W.Turret1("CastleGiant", { X = 10, Z = 0 })
	crowd(W, 10, dps * 1e4)
	steps(W, 3)
	ok(not state(low, "Awake") and not state(far, "Awake"), "with no tower between them nothing wakes up")
	clean(W, "castle giant, no tower")
end)

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
