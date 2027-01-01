--!nocheck
-- model_tests.luau: checks every turret model in Shared.TurretModels (docs/design-review/castle/TURRET-BUILD.md, "Writing a
-- model and a show"), built with the game's own ItemModels.Build outside Studio. Run from the repo root:
--   lune run tools/turrets/model_tests.luau [Id ...]      (no ids: all of them)
--   A. it builds, in every rarity and mutation; 25 to 60 parts (the 8 running lamps of a Mythic or rarer foot come on top)
--   B. what the rest of the game needs: Hitbox, Head with YawPivot and Muzzle, a pivot for every group, anchored, not queried
--   C. where it is: on its foot, nothing under it, nothing in the wall behind it, its middle in the middle
--   D. no two turrets look alike
--   E. its show (Controllers.TurretShows.<Id>): the groups and sounds it names exist, and it has a handler for every message
--      and reads every state its act (Services.Acts.<Id>) sends
-- Without ids also the example builders copy from the document (example.luau).
local fs = require("@lune/fs")
local process = require("@lune/process")
local L = require("../gadgets/loader")
local Stub = require("./stub")
local ItemModels = L.requireInst(L.shared.Util.ItemModels)
local Rarities = L.requireInst(L.shared.Data.Rarities)
local Mutations = L.requireInst(L.shared.Data.Mutations)
local Audio = L.requireInst(L.shared.Data.Audio)

local MIN, MAX = 25, 60
local FOOT = 2         -- half the foot
local OUT = 0.3        -- studs the trim may stand out of it
local LOW = 0.6        -- what is lower than this belongs to the foot
local SAME = 0.3       -- the most two turrets may share (parts of the same size and colour)
local CALLS = {}
for name in fs.readFile("src/StarterPlayer/StarterPlayerScripts/Controllers/TurretFx/Stage.lua"):gmatch("\nfunction Stage:(%w+)") do CALLS[name] = true end
local SHOWS = "src/StarterPlayer/StarterPlayerScripts/Controllers/TurretShows/"
local ACTS = "src/ServerScriptService/Services/Acts/"
local PILOTS = "src/StarterPlayer/StarterPlayerScripts/Controllers/TurretPilots/"

local pass, fail = 0, 0
local function check(name, cond, detail)
	if cond then pass += 1 return end
	fail += 1
	print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
end

-- a part's corners, seen from the middle of the foot
local function box(p, up)
	local h = p.Size / 2
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for i = 0, 7 do
		local c = p.CFrame * L.roblox.Vector3.new(i % 2 == 0 and h.X or -h.X, i // 2 % 2 == 0 and h.Y or -h.Y, i // 4 == 0 and h.Z or -h.Z)
		for n, v in ipairs({ c.X, c.Y + up, c.Z }) do
			lo[n], hi[n] = math.min(lo[n], v), math.max(hi[n], v)
		end
	end
	return lo, hi
end

local function visible(model)
	local list, lamps = {}, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			if d.Name == "TierLamp" then lamps += 1 else table.insert(list, d) end
		end
	end
	return list, lamps
end

local ids = #process.args > 0 and process.args or Stub.Models()
if #process.args == 0 then table.insert(ids, require("./example").Id) end
local looks = {}
for _, id in ipairs(ids) do
	local item = Stub.Item(id)
	local ok, model = pcall(ItemModels.Build, item)
	check(id .. " builds", ok, model)
	if not ok then continue end

	---------------------------------------------------------------- A
	local parts, lamps = visible(model)
	local lampsWant = Rarities.ById[item.Rarity].Order >= 6 and 8 or 0
	check(id .. " parts", #parts >= MIN and #parts <= MAX, #parts)
	check(id .. " lamps", lamps == lampsWant, lamps)
	for _, r in ipairs(Rarities.List) do
		local as = table.clone(item)
		as.Rarity, as.ModelScale = r.Id, Stub.Scale[r.Id]
		local fine, m = pcall(ItemModels.Build, as)
		check(id .. " as " .. r.Id, fine, m)
		if fine then
			local own, l = visible(m)
			check(id .. " as " .. r.Id .. " trim", (r.Order >= 6) == (l == 8) and m:FindFirstChild("TierTrim") ~= nil, l .. " lamps, " .. #own .. " parts")
		end
	end
	for _, mut in ipairs(Mutations.List) do
		local fine, m = pcall(ItemModels.Build, item, mut.Id)
		check(id .. " " .. mut.Id, fine and m:FindFirstChild("MutationFx", true) ~= nil, m)
	end

	---------------------------------------------------------------- B
	local hb = model.PrimaryPart
	local head = model:FindFirstChild("Head")
	check(id .. " Hitbox", hb and hb.Name == "Hitbox")
	check(id .. " Act", model:GetAttribute("Act") == true)
	check(id .. " Head", head and head.ClassName == "Model" and head.PrimaryPart and head.PrimaryPart.Name == "YawPivot")
	check(id .. " Muzzle", head and head.PrimaryPart:FindFirstChild("Muzzle") ~= nil)
	local lights, groups = 0, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Light") then lights += 1 end
		if d.ClassName == "Model" then
			groups[d.Name] = true
			check(id .. " group " .. d.Name, hb:FindFirstChild("Pivot_" .. d.Name) ~= nil, "no pivot")
			local has = false
			for _, c in ipairs(d:GetDescendants()) do has = has or c:IsA("BasePart") and c.Transparency < 1 end
			check(id .. " group " .. d.Name, has or d.Name == "Head", "empty")
		elseif d:IsA("BasePart") and d ~= hb then
			if not d.Anchored or d.CanQuery or d.CanTouch then check(id .. " " .. d.Name, false, "must be anchored, not queried, not touched") end
			if d.CanCollide and d.Parent ~= model then check(id .. " " .. d.Name, false, "a moving part is solid") end
		end
	end
	check(id .. " lights", lights <= 1, lights)

	---------------------------------------------------------------- C (at scale 1: ItemModels scales the whole)
	local up = hb.Size.Y / 2
	check(id .. " middle", hb.CFrame.Position.Magnitude < 1e-3, hb.CFrame.Position)
	local floor, back, foot = math.huge, -math.huge, { math.huge, -math.huge, math.huge, -math.huge }
	local look = {}
	for _, p in ipairs(parts) do
		local lo, hi = box(p, up)
		floor, back = math.min(floor, lo[2]), math.max(back, hi[3])
		if lo[2] < LOW and p.Parent == model then
			foot = { math.min(foot[1], lo[1]), math.max(foot[2], hi[1]), math.min(foot[3], lo[3]), math.max(foot[4], hi[3]) }
		end
		if lo[2] < 0.05 and math.max(-lo[1], hi[1], -lo[3], hi[3]) > FOOT + OUT then
			check(id .. " " .. p.Name, false, string.format("stands outside its foot (%.2f to %.2f, %.2f to %.2f)", lo[1], hi[1], lo[3], hi[3]))
		end
		if string.sub(p.Name, 1, 4) ~= "Tier" then
			local s = { p.Size.X, p.Size.Y, p.Size.Z }
			table.sort(s)
			local key = string.format("%.1f %.1f %.1f %s", s[1], s[2], s[3], p.Color:ToHex())
			look[key] = (look[key] or 0) + 1
			look.N = (look.N or 0) + 1
		end
	end
	check(id .. " on the ground", floor > -0.02 and floor < 0.1, floor)
	check(id .. " in the wall behind it", back <= FOOT + OUT, back)
	check(id .. " foot in the middle", math.abs(foot[1] + foot[2]) < 0.6 and math.abs(foot[3] + foot[4]) < 0.6, table.concat(foot, ", "))
	check(id .. " foot fits", math.max(-foot[1], foot[2], -foot[3], foot[4]) <= FOOT + OUT, table.concat(foot, ", "))

	---------------------------------------------------------------- D
	for other, theirs in pairs(looks) do
		local same = 0
		for key, n in pairs(look) do
			if key ~= "N" and theirs[key] then same += math.min(n, theirs[key]) end
		end
		local share = same / math.min(look.N, theirs.N)
		check(id .. " looks like " .. other, share <= SAME, string.format("%d%% of its parts", share * 100))
	end
	looks[id] = look

	---------------------------------------------------------------- E
	local path = SHOWS .. id .. ".lua"
	if fs.isFile(path) then
		local src = fs.readFile(path)
		-- (groups of the loose things it draws itself count too: k:Group in its Props)
		local own = {}
		for line in src:gmatch("[^\n]+") do
			if line:find("k:Group(", 1, true) then for name in line:gmatch('"(%u%w*)"') do own[name] = true end end
		end
		for _, pat in ipairs({ "Groups%.(%u%w*)", "%f[%w]g%.(%u%w*)", 'Point%("(%u%w*)"', 'Put%("(%u%w*)"' }) do
			for name in src:gmatch(pat) do
				if name == "CF" or name == "Size" or name == "Long" or name == "Parts" or name == "World" then continue end -- (g is one group there, not all of them)
				check(id .. " show", groups[name] or own[name], "no group " .. name .. " in the model")
			end
		end
		-- (a value of its own with the name of one of the Stage's calls: s.Hop = 1 and s:Hop() are one and the same)
		for name in src:gmatch("%f[%w]s%.(%u%w*)") do check(id .. " show", not CALLS[name], "s." .. name .. " is a call of the Stage: take another name") end
		for name in src:gmatch('Sound%("(%w+)"') do
			check(id .. " show", Audio.Sfx[name] ~= nil, "no sound " .. name .. " in Data.Audio")
		end
		-- (a part of the show that is a module of its own, TurretFx.<Id of it>: what it listens to counts as well)
		for name in src:gmatch("TurretFx%.(%u%w*)%)") do
			local part = SHOWS:gsub("TurretShows/$", "TurretFx/") .. name .. ".lua"
			if fs.isFile(part) then src ..= fs.readFile(part) end
		end
		if fs.isFile(ACTS .. id .. ".lua") then
			local act = fs.readFile(ACTS .. id .. ".lua")
			for name in act:gmatch('t:Show%("(%w+)"') do
				check(id .. " show", src:find("On%." .. name .. "%f[%W]") ~= nil, "no On." .. name .. ", which its act sends")
			end
			-- (its pilot's screen may be the one that reads it: the Paint Popper's colour)
			local pilot = PILOTS .. id .. ".lua"
			local all = src .. (fs.isFile(pilot) and fs.readFile(pilot) or "")
			for name in act:gmatch('t:Set%("(%w+)"') do
				check(id .. " show", all:find("OnSet%." .. name .. "%f[%W]") or all:find("State%." .. name .. "%f[%W]") or all:find("st%." .. name .. "%f[%W]"),
					"nobody reads the state " .. name .. ", which its act sets")
			end
		end
	elseif id ~= "Popgun" then
		print("(" .. id .. " has no show yet)")
	end
	print(string.format("%-18s %-10s %d parts, %.1f studs tall at scale 1", id, item.Rarity, #parts, (function()
		local top = 0
		for _, p in ipairs(parts) do local _, hi = box(p, up) top = math.max(top, hi[2]) end
		return top
	end)()))
end
print(string.format("%d passed, %d failed", pass, fail))
process.exit(fail == 0 and 0 or 1)
