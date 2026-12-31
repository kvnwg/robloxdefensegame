--!nocheck
-- example.luau: the Popgun of docs/design-review/castle/TURRET-BUILD.md ("Writing a model and a show"), read out of the document,
-- so model_tests.luau and show_tests.luau can check that what builders copy really works. -> { Id, Chance, Model, Show, Act }
local fs = require("@lune/fs")
local L = require("../gadgets/loader")

local E = { Id = "Popgun", Chance = 40, Act = { Every = 1.2, Blast = 7, Fly = 0.6, Range = 40 } }
local code = {}
for block in fs.readFile("docs/design-review/castle/TURRET-BUILD.md"):gmatch("```lua\n(.-)```") do
	if block:find("^%-%- Popgun") then table.insert(code, block) end
end
E.Model, E.Show = code[2], code[3] -- (the first is its act: act_tests.luau runs that one)
L.files["src/ReplicatedStorage/Shared/TurretModels/Popgun.lua"] = E.Model
return E
