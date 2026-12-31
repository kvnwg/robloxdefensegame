--!nocheck
-- dps_table.luau: the DPS of each new turret (docs/design-review/castle/TURRET-BUILD.md, "The list") from its odds, with the
-- game's own formula (Data.TurretRoles.Balance), and how many of its hardest hits (HitCap) a monster takes, solo, by day,
-- no mutation or trait. Run from the repo root:  lune run tools/turrets/dps_table.luau [doc|old]
--   doc: write the DPS column of the list in TURRET-BUILD.md
--   old: also what today's turrets of each tier do in a crowd (Util.TurretPower), to compare
local fs = require("@lune/fs")
local process = require("@lune/process")
local L = require("../balance/loader")
local shared, req = L.shared, L.require
local WaveMath = req(shared.Util.WaveMath)
local Worlds = req(shared.Data.Worlds)
local Rarities = req(shared.Data.Rarities)
local B = req(shared.Data.TurretRoles).Balance
local NF = req(shared.Util.NumberFormat)

local Rules = req(shared.Data.TurretActRules)
local HOLD, MOVE, HITCAP = Rules.Dps.Soft.Hold, Rules.Dps.Soft.Move, Rules.Hit.Normal
local DOC = "docs/design-review/castle/TURRET-BUILD.md"
local WAVES = { 1, 10, 25, 50, 75, 99 }

local SUFFIX = { K = 1e3, M = 1e6, B = 1e9, T = 1e12, Qa = 1e15, Qi = 1e18, Sx = 1e21, Sp = 1e24 }
local function base(chance)
	local r = Rarities.FromChance(chance)
	return B.BaseDps * chance ^ B.Exponent * ((B.TierDpsMult or {})[r.Id] or 1) * B.FireRateMult * B.DamageMult, r
end

if process.args[1] == "old" then
	local TP, IC = req(shared.Util.TurretPower), req(shared.Util.ItemCatalog)
	local sum = {}
	for _, it in ipairs(IC.All) do
		if it.Category == "Turret" then
			local p = TP.Dps(it) * TP.Crowd(it) / base(it.Chance)
			local t = sum[it.Rarity] or { n = 0, s = 0, lo = 1e9, hi = 0 }
			sum[it.Rarity] = t
			t.n += 1; t.s += p; t.lo = math.min(t.lo, p); t.hi = math.max(t.hi, p)
		end
	end
	print("today's turrets: crowd damage over the formula's single-target DPS (average, lowest, highest)")
	for _, r in ipairs(Rarities.List) do local t = sum[r.Id]; if t then print(("  %-10s x%.2f  (%.2f to %.2f)"):format(r.Id, t.s / t.n, t.lo, t.hi)) end end
	print("")
end

-- average health of a wave's monsters
local columns = { { "Grasslands", 1 }, { "Grasslands", 25 }, { "Grasslands", 50 }, { "Grasslands", 99 }, { "Desert", 99 }, { "Volcano", 99 } }
local avg, head = {}, {}
for i, c in ipairs(columns) do
	local world, h = Worlds.ById[c[1]], 0
	for _, x in ipairs(WaveMath.MixShares(world, c[2]) or {}) do h += WaveMath.Health(world, x.Enemy, c[2], 1, 1) * x.Share end
	avg[i] = h
	head[i] = ("%s %d (%s)"):format(c[1], c[2], NF.Short(h))
end
print("hardest hits (" .. HITCAP .. " s of its DPS on one monster) an average monster takes at: " .. table.concat(head, " / "))
print(("%-10s %-18s %-7s %-9s"):format("Tier", "Turret", "1 in", "DPS"))

local tier, prev, bad = nil, nil, 0
local out = {}
for line in (fs.readFile(DOC) .. "\n"):gmatch("([^\n]*)\n") do
	local t, idCell, id, n, suf, rest = line:match("^| ?(%w*) ?| ((%u%w+)[^|]*) | ([%d%.]+)(%a*) |(.*)$")
	if id and rest then
		rest = rest:gsub("^ [%d%.]+%a* | ", " ", 1):gsub("^ %? | ", " ", 1)
		local marks = rest:match("| ?([%u ]-) ?|$") or ""
		if t ~= "" then tier = t end
		local chance = tonumber(n) * (suf ~= "" and SUFFIX[suf] or 1)
		local b, r = base(chance)
		if r.Id ~= tier then bad += 1; print(id .. " is listed as " .. tostring(tier) .. " but its odds make it " .. r.Id) end
		local dps = b * Rules.Dps.Crowd[r.Id] * (marks:find("H") and HOLD or 1) * (marks:find("M") and MOVE or 1)
		local hits = {}
		for i, h in ipairs(avg) do hits[i] = NF.Short(math.max(1, math.ceil(h / (dps * HITCAP)))) end
		local under = prev and dps < prev
		if under then bad += 1 end
		print(("%-10s %-18s %-7s %-9s %s%s"):format(tier, id, n .. suf, NF.Short(dps), table.concat(hits, " / "), under and "   UNDER the one before" or ""))
		prev = dps
		line = ("| %s | %s | %s%s | %s |%s"):format(t, idCell, n, suf, NF.Short(dps), rest):gsub("^|  |", "| |")
	end
	out[#out + 1] = line
end
print(bad == 0 and "every rarer turret has more DPS" or bad .. " PROBLEMS")
if process.args[1] == "doc" then fs.writeFile(DOC, table.concat(out, "\n")) end
process.exit(bad == 0 and 0 or 1)
