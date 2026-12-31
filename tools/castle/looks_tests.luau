--!nocheck
-- looks_tests.luau: do the looks baked in Studio (tools/castle/bake_looks.luau) still fit the maths? It works out the print of every
-- look that is baked and of all of them one number, which belongs in Data.CastleParts.Bake.Version: the bake writes it on its folder
-- and the game leaves a folder with another number alone (and merges on the player's machine) instead of drawing yesterday's stones.
-- From the repo root:   lune run tools/castle/looks_tests.luau        When it fails: put its number there, then bake again in Studio.
local process = require("@lune/process")
local R = require("./rules")
local Draw = require("./draw")
local CP, Data = Draw.Parts, Draw.Data

local prints, names = {}, {}
for _, style in ipairs(Data.Build.Styles) do
	for _, p in ipairs(R.Seams.Common(R.Ways)) do
		local plan = CP.Plan(p.Shape, style, p.Seed, nil, nil, p.Looks)
		for l, look in ipairs(plan.Looks) do
			if not prints[look.Name] then
				prints[look.Name] = CP.Print(plan, l)
				table.insert(names, look.Name)
			end
		end
	end
end
table.sort(names)
local sum = 17
for _, name in ipairs(names) do
	for n = 1, #name do sum = (sum * 31 + name:byte(n)) % 2147483647 end
	sum = (sum * 31 + prints[name]) % 2147483647
end
local version = sum % 1000000
if version == Data.Bake.Version then
	print(("looks_tests: %d looks, version %d, 0 failed"):format(#names, version))
else
	print(("FAIL  the looks have changed: Data.CastleParts.Bake.Version is %s, it has to be %d (%d looks). Then bake them again in Studio."):format(tostring(Data.Bake.Version), version, #names))
	process.exit(1)
end
