-- Run in Roblox Studio (Edit datamodel, e.g. via the MCP execute_luau tool).
-- Returns one line per script: "<src-relative path> <byte length> <adler32>".
-- Save the output to tools/studio_manifest.txt, then run tools/verify_export.py.

local ROOTS = { "Workspace", "ReplicatedStorage", "ReplicatedFirst", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer" }
local EXT = { ModuleScript = ".lua", Script = ".server.lua", LocalScript = ".client.lua" }

local function adler32(s)
	local a, b = 1, 0
	for i = 1, #s do
		a = (a + string.byte(s, i)) % 65521
		b = (b + a) % 65521
	end
	return b * 65536 + a
end

local lines = {}
for _, rootName in ipairs(ROOTS) do
	local root = game:GetService(rootName)
	for _, inst in ipairs(root:GetDescendants()) do
		local ext = EXT[inst.ClassName]
		if ext then
			local parts = {}
			local node = inst
			while node and node ~= game do
				table.insert(parts, 1, node.Name)
				node = node.Parent
			end
			local path = table.concat(parts, "/") .. ext
			local src = string.gsub(inst.Source, "\r\n", "\n")
			table.insert(lines, ("%s %d %d"):format(path, #src, adler32(src)))
		end
	end
end
table.sort(lines)
return table.concat(lines, "\n")
