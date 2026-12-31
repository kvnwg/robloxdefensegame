--!nocheck
-- crowd_of_shows.luau: what many turret shows at once cost a player's client (user: "also the game is so laggy. can u make it
-- run more optimally"). The real acts fight a wave 90 horde (300 monsters at once) and the real client code draws them, as in replay.luau. From the repo root:
--   lune run tools/turrets/crowd_of_shows.luau each [1/4]      every show alone for 18 s, the heaviest first (in 4 parts)
--   lune run tools/turrets/crowd_of_shows.luau a [low] [phone] [cover] [seconds]    the 6 heaviest shows, all yours, for 60 s
--   lune run tools/turrets/crowd_of_shows.luau b [low] [phone] [seconds]    4 players with 6 each, mixed, two alike among them
-- low = Settings > Performance, full = with no budget (every show complete, whatever it costs). For every show and helper it says:
--   moved     parts in the frame's BulkMoveTo: the average and the most of any frame; wasted = of those, the ones already in that place,
--             see-through or outside the picture
--   writes    other properties written (sizes, colours, see-through, rings, beams) a frame
--   new       Instances made a second (after the first 10 s)
--   ms        script time a frame here. Lune is not Roblox: only good for comparing shows with each other, and before with after
-- cover = also how much of the crowd in front of the wall is hidden behind what the shows do there (seen from the wall, the turrets
--             themselves don't count): on average, by each show, and for how long more than half of it is.
-- What Roblox needs to draw it all can't be measured here: docs/design-review/castle/turrets/NOTE.md, "Many shows at once".
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local W = require("./world")
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local Crowd = require("./crowd")
local clock = os.clock

local what = process.args[1] or "a"
local opt = {}
for i = 2, #process.args do opt[process.args[i]] = true end
local SECONDS, WARM = what == "each" and 18 or 60, what == "each" and 6 or 10
for i = 2, #process.args do SECONDS = tonumber(process.args[i]) or SECONDS end
if SECONDS <= WARM then WARM = SECONDS / 3 end

---------------------------------------------------------------- counting
local cur                                    -- whose code runs: "Playtime", or a helper's name
local owner, kind = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }) -- of every loose part
local T, counting, frames, hookTime = {}, false, 0, 0
local function row(name)
	local r = T[name]
	if not r then
		r = { Moved = 0, Peak = 0, Now = 0, Same = 0, Hidden = 0, Off = 0, Looked = 0, Writes = 0, New = 0, Ms = 0, No = {} }
		T[name] = r
	end
	return r
end
local function timed(name, fn)
	return function(...)
		local before, made, hooks, t0 = cur, W.Made, hookTime, clock()
		cur = name or before
		local a, b, c = fn(...)
		if counting then
			local r = row(cur)
			r.Ms += (clock() - t0 - (hookTime - hooks)) * 1000
			r.New += W.Made - made
		end
		cur = before
		return a, b, c
	end
end
local writes = {} -- [property] = how often
local sized = {} -- [part's kind: whose] = its sizes written
W.OnWrite = function(p, k)
	if counting and cur and k ~= "Parent" then
		if k == "Size" then
			local key = (kind[p] or "?") .. ": " .. (owner[p] or p.Name)
			sized[key] = (sized[key] or 0) + 1
		end
		row(cur).Writes += 1
		writes[k] = (writes[k] or 0) + 1
	end
end
local most = { 0, 0, 0, 0 }
local frameMoved, peak, all, kinds, tick = 0, 0, 0, {}, 0
local list = {}
local function seen(p) -- in the picture? (a stud of margin; what is behind other things counts as seen)
	local cam = W.Camera
	local d = cam.CFrame:PointToObjectSpace(p)
	local up = math.tan(math.rad(cam.FieldOfView / 2))
	local side = up * cam.ViewportSize.X / cam.ViewportSize.Y
	return d.Z < 2 and math.abs(d.Y) < -d.Z * up + 3 and math.abs(d.X) < -d.Z * side + 3
end
W.OnBulk = function(parts, cfs)
	if not counting then return end
	local t0 = clock()
	for _, p in ipairs(parts) do if p.Name ~= "Chunk" then frameMoved += 1 end end
	tick += 1
	local look = tick % 5 == 0
	for i, p in ipairs(parts) do
		local o, k = owner[p] or p.Name, kind[p] or p.Name
		local r = row(o)
		r.Moved += 1
		r.Now += 1
		kinds[k] = (kinds[k] or 0) + 1
		if look then
			r.Looked += 1
			local to = cfs[i]
			if p.CFrame == to then r.Same += 1 elseif p.Transparency >= 0.99 then r.Hidden += 1 elseif not seen(to.Position) then r.Off += 1 end
		end
	end
	hookTime += clock() - t0
end

local Controller = W.Require("TurretShowController")
local Stage, Pools, Actors, Copies, Kit = W.Require("TurretFx.Stage"), W.Require("TurretFx.Pools"), W.Require("TurretFx.Actors"), W.Require("TurretFx.Copies"), W.Require("MonsterFx.Kit")
Controller.Step = timed("(controller)", Controller.Step)
local whole = row("(controller)")
local function wrap(t, name, label, after)
	local fn = timed(label, t[name])
	t[name] = function(self, ...)
		local out = fn(self, ...)
		if after then after(self, out, ...) end
		return out
	end
end
local function mine(parts, s, k)
	for _, e in ipairs(parts) do
		local p = e.Part or e
		owner[p], kind[p] = s.Item.Id, k
	end
end
-- (what a show asked for and didn't get, because there were too many)
local function no(s, thing)
	if counting then
		local r = row(s.Item.Id).No
		r[thing] = (r[thing] or 0) + 1
	end
end
wrap(Stage, "Actor", nil, function(s, a, prop) if a then mine(a.Parts, s, "actor") else no(s, prop) end end)
wrap(Stage, "Throw", nil, function(s, w, prop) if w then mine(w.Prop.Parts, s, "throw") elseif not s.Gone then no(s, prop) end end)
wrap(Stage, "Room", nil, function(s, n, want)

	if n < want and counting then
		local r = row(s.Item.Id).No
		r.cubes = (r.cubes or 0) + want - n
	end
end)
wrap(Stage, "Stick", nil, function(s, _, w) if w and w.Extra[1] then mine(w.Extra[#w.Extra].Prop.Parts, s, "throw") end end)
wrap(Stage, "Cube", nil, function(s, c) if c then mine({ c.P }, s, "cube") end end)
wrap(Stage, "Rope", nil, function(s, _, name, points)
	if s.Ropes[name] then mine(s.Ropes[name].Parts, s, "rope") elseif points then no(s, "a rope") end
end)
for _, name in ipairs({ "Time", "Pose" }) do
	local fn = Stage[name]
	local by = {}
	Stage[name] = function(s, ...)
		local id = s.Item.Id
		by[id] = by[id] or timed(id, fn)
		return by[id](s, ...)
	end
end
Pools.Step, Actors.Step, Kit.Step = timed("(throws, cubes)", Pools.Step), timed("(actors, ropes)", Actors.Step), timed("(rings, chunks)", Kit.Step)
local new = Stage.new
local stages, levels, each = {}, {}, {} -- (levels[whose and which] = frames at each level of TurretFx.Director; each = parts moved in every frame)
Stage.new = function(...)
	local s = new(...)
	stages[s] = true
	mine(s.Model:GetDescendants(), s, "model")
	return s
end
local wrapped = {}
local function wrapShow(id)
	if wrapped[id] then return end
	wrapped[id] = true
	local show = W.Require("TurretShows." .. id)
	for _, k in ipairs({ "Step", "Setup" }) do if show[k] then show[k] = timed(id, show[k]) end end
	for _, k in ipairs({ "On", "OnSet" }) do for name, fn in pairs(show[k] or {}) do show[k][name] = timed(id, fn) end end
end

---------------------------------------------------------------- what hides the crowd
local cover = { N = 0, Sum = 0, By = {}, Half = 0, Long = 0, Run = 0, Two = 0, Line = {} }
local EVERY = 6 -- frames
local function look()
	local eye = W.Camera.CFrame.Position
	local things = {}
	for _, p in ipairs(Kit.Folder():GetDescendants()) do
		-- (what turns to glass for whoever is close to it, a.Clear of an actor, doesn't hide them)
		if owner[p] and 1 - (1 - p.Transparency) * (1 - (p.LocalTransparencyModifier or 0)) < 0.5 and kind[p] ~= "cube" and p.CFrame.Position.Y > -500 and p.Size.Magnitude > 1.2 then
			table.insert(things, { p, p.CFrame:PointToObjectSpace(eye), p.Size / 2, owner[p], p.Shape == roblox.Enum.PartType.Ball })
		end
	end
	local all, hid, by = 0, 0, {}
	for _, m in ipairs(W.Workspace.Enemies:GetChildren()) do
		local root = m.PrimaryPart
		local at = root and root.CFrame.Position
		if at and at.Z > -70 and at.Z < 0 and seen(at) then
			all += 1
			local head, got = at + V(0, 1, 0), {}
			for _, t in ipairs(things) do
				if not got[t[4]] then
					local a, d, h = t[2], t[1].CFrame:PointToObjectSpace(head) - t[2], t[3]
					local from, to = 0, 1
					if t[5] then
						local k = math.clamp(-a:Dot(d) / d:Dot(d), 0, 1)
						if (a + d * k).Magnitude > h.X then to = -1 end
					else
						for _, x in ipairs({ "X", "Y", "Z" }) do
							local s, v, w = a[x], d[x], h[x]
							if math.abs(v) < 1e-6 then
								if math.abs(s) > w then to = -1 end
							else
								local p, q = (-w - s) / v, (w - s) / v
								from, to = math.max(from, math.min(p, q)), math.min(to, math.max(p, q))
							end
						end
					end
					if from < to then got[t[4]] = true end
				end
			end
			if next(got) then hid += 1 end
			for id in pairs(got) do by[id] = (by[id] or 0) + 1 end
		end
	end
	if all < 5 then return end
	cover.N += 1
	cover.Sum += hid / all
	local big = 0
	for id, n in pairs(by) do
		cover.By[id] = (cover.By[id] or 0) + n / all
		if n / all > 0.15 then big += 1 end
	end
	if big > 1 then cover.Two += 1 end
	if hid / all > 0.5 then
		cover.Half += 1
		cover.Run += 1
		if cover.Run == 1 then cover.Here = {} end
		for id, n in pairs(by) do cover.Here[id] = (cover.Here[id] or 0) + n / all end
		if cover.Run > cover.Long then cover.Long, cover.LongBy, cover.LongAt = cover.Run, cover.Here, frames / 60 end
	else
		cover.Run = 0
	end
	table.insert(cover.Line, math.floor(hid / all * 9.99))
end

---------------------------------------------------------------- a fight
W.SolveEvery = 8 -- (the goblins' own joints aren't what is measured here)
if opt.low then W.Player:SetAttribute("LowFx", true) end
if opt.full then
	local budget = W.Shared("Data", "TurretShow").Budget
	budget.Desktop, budget.Phone, budget.Low = math.huge, math.huge, math.huge
end
if opt.phone then
	W.Touch()
	W.Camera.ViewportSize = roblox.Vector2.new(844, 390)
end
W.Start({ NoMonsters = true })
local Replay = require("./replay")

local made = {} -- new Instances in every 10 s: do the pools fill up, or does a show make new ones all the time?
local function fight(who, eye)
	table.clear(made)
	table.clear(T)
	T["(controller)"] = whole
	for k in pairs(whole) do whole[k] = k == "No" and {} or 0 end
	table.clear(kinds)
	table.clear(writes)
	peak, all, frames = 0, 0, 0
	for _, p in ipairs(Crowd.List[who] or who) do
		for _, id in ipairs(p[3]) do wrapShow(id) end
	end
	Crowd.Camera(W, eye)
	local id, options = Crowd.Fight(W, who, { Alive = what == "each" and 100 or 300 })
	local step, R = Replay(W, id, options)
	local t0, wall = W.Now, clock()
	while W.Now - t0 < SECONDS do
		counting = false
		step(1 / 60)
		counting = W.Now - t0 >= WARM
		frameMoved = 0
		local had = W.Made
		W.Step(1 / 60)
		local tens = (W.Now - t0) // 10 + 1
		made[tens] = (made[tens] or 0) + W.Made - had
		if counting then
			frames += 1
			all += frameMoved
			peak = math.max(peak, frameMoved)
			local a, r = Actors.Counts()
			local t, c = Pools.Counts()
			for i, v in ipairs({ a, r, t, c }) do most[i] = math.max(most[i], v) end
			if frameMoved > 0 then table.insert(each, frameMoved) end
			for s in pairs(stages) do
				if s.Duty and not s.Gone then
					local key = (s.Own and "yours " or "others' ") .. s.Item.Id
					levels[key] = levels[key] or { 0, 0, 0, 0 }
					levels[key][s.Duty.Level + 1] += 1
				end
			end
			for _, r in pairs(T) do r.Peak, r.Now = math.max(r.Peak, r.Now), 0 end
			if opt.cover and frames % EVERY == 0 then look() end
		end
	end
	counting = false
	local problems = R.Problems()
	if #problems > 0 or #W.Warns > 0 then print("PROBLEMS", table.concat(problems, " | "), table.concat(W.Warns, " | ")) end
	R.Stop()
	for _ = 1, 240 do W.Step(1 / 60) end
	return clock() - wall
end

local function line(name, r)
	local looked = math.max(r.Looked, 1)
	print(string.format("%-18s %7.1f %6d   %4.0f%% %4.0f%% %4.0f%%  %7.1f %7.1f %8.3f", name, r.Moved / frames, r.Peak, r.Same / looked * 100, r.Hidden / looked * 100,
		r.Off / looked * 100, r.Writes / frames, r.New / (frames / 60), r.Ms / frames))
end
local function refused(name, r)
	local l = {}
	for thing, times in pairs(r.No) do table.insert(l, thing .. " " .. times) end
	if #l > 0 then print("   didn't get: " .. name .. ": " .. table.concat(l, ", ")) end
end
local HEAD = "show                 moved   most   still   gone   off    writes   new/s       ms"

if what == "each" then
	local part, parts = 1, 1
	for a in pairs(opt) do if a:match("/") then part, parts = tonumber(a:match("^%d+")), tonumber(a:match("%d+$")) end end
	print(HEAD)
	for n, f in ipairs(fs.readDir("src/StarterPlayer/StarterPlayerScripts/Controllers/TurretShows")) do
		local id = f:match("^(%w+)")
		if n % parts == part % parts then
			fight({ { 7, Crowd.MINE, { id } } }, "a")
			local r = row(id)
			for _, h in ipairs({ "Chunk" }) do if T[h] then r.Moved += T[h].Moved end end
			line(id, r)
			refused(id, r)
		end
	end
	return
end

local took = fight(Crowd.List[what] and what or error("a, b or each"), what)
print(string.format("%s%s%s: %d s of a fight (the first %d not counted), %.0f s to work out", what, opt.low and ", Settings > Performance" or "", (opt.phone and ", a phone" or "") .. (opt.full and ", no budget" or ""), SECONDS, WARM, took))
print(HEAD)
local names = {}
for name in pairs(T) do table.insert(names, name) end
table.sort(names, function(a, b) return T[a].Moved + T[a].Ms > T[b].Moved + T[b].Ms end)
local w, n = 0, 0
for _, name in ipairs(names) do
	line(name, T[name])
	if name ~= "(controller)" then w += T[name].Writes n += T[name].New end
end
print(string.format("all: %.0f parts moved a frame, at most %d; %.1f writes a frame, %.1f new Instances a second, %.2f ms a frame (without the chunks of Kit.Chunks, which have their own limit)", all / frames, peak,
	w / frames, n / (frames / 60), (whole.Ms + (T["(rings, chunks)"] and T["(rings, chunks)"].Ms or 0)) / frames))
local tens = {}
for i = 1, math.ceil(SECONDS / 10) do tens[i] = tostring(made[i] or 0) end
print("new Instances in every 10 s of the fight: " .. table.concat(tens, ", "))
print(string.format("at once at most: %d actors, %d ropes, %d throws, %d cubes", most[1], most[2], most[3], most[4]))
local function top(t, per)
	local l = {}
	for k, v in pairs(t) do table.insert(l, { k, v }) end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local out = {}
	for i = 1, math.min(#l, 12) do out[i] = string.format("%s %.1f", l[i][1], l[i][2] / per) end
	return table.concat(out, ", ")
end
table.sort(each)
print(string.format("half of the frames moved up to %d, 95 of 100 up to %d", each[math.ceil(#each / 2)] or 0, each[math.ceil(#each * 0.95)] or 0))
if opt.cover then
	local sec = EVERY / 60
	print(string.format("of the crowd in front of the wall %.0f%% hidden on average; more than half of it for %.1f s a minute, at most %.1f s at a stretch; two at once in the way for %.1f s a minute",
		cover.Sum / cover.N * 100, cover.Half / cover.N * 60, cover.Long * sec, cover.Two / cover.N * 60))
	print("by whom: " .. top(cover.By, cover.N / 100))
	if cover.LongBy then print(string.format("the longest stretch ends at %.1f s; by whom: %s", cover.LongAt + WARM, top(cover.LongBy, cover.Long / 100))) end
	print("every " .. sec .. " s, tenths of it: " .. table.concat(cover.Line))
end
for _, name in ipairs(names) do refused(name, T[name]) end
local list = {}
for key, l in pairs(levels) do
	local sum = l[1] + l[2] + l[3] + l[4]
	if l[1] < sum then table.insert(list, string.format("%s %d/%d/%d/%d", key, l[1] / sum * 100, l[2] / sum * 100, l[3] / sum * 100, l[4] / sum * 100)) end
end
table.sort(list)
print("made cheaper (% of the time complete / level 1 / 2 / 3): " .. (#list > 0 and table.concat(list, ", ") or "none"))
print("moved, by kind: " .. top(kinds, frames))
print("written, by property: " .. top(writes, frames))
print("sizes written: " .. top(sized, frames))
