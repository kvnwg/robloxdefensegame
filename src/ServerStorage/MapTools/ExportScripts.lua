-- ExportScripts (edit-time tool): posts every script's Source to the local backup receiver
-- (tools in the repo) and writes tools/studio_manifest.txt. Usage from the command bar:
--   require(game.ServerStorage.MapTools.ExportScripts:Clone())()
return function()
	local HttpService = game:GetService("HttpService")
	local ROOTS = { "Workspace", "ReplicatedStorage", "ReplicatedFirst", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer" }
	local EXT = { ModuleScript = ".lua", Script = ".server.lua", LocalScript = ".client.lua" }
	local function adler32(s)
		local a, b = 1, 0
		for i = 1, #s do a = (a + string.byte(s, i)) % 65521 b = (b + a) % 65521 end
		return b * 65536 + a
	end
	local batch, size, lines = {}, 0, {}
	local function flush()
		if next(batch) == nil then return end
		HttpService:PostAsync("http://127.0.0.1:8765/", HttpService:JSONEncode(batch))
		batch, size = {}, 0
	end
	for _, rootName in ipairs(ROOTS) do
		for _, inst in ipairs(game:GetService(rootName):GetDescendants()) do
			local ext = EXT[inst.ClassName]
			if ext and inst.Archivable then
				local parts, node = {}, inst
				while node and node ~= game do table.insert(parts, 1, node.Name) node = node.Parent end
				local path = table.concat(parts, "/") .. ext
				batch[path] = inst.Source
				local s = string.gsub(inst.Source, "\r\n", "\n")
				table.insert(lines, ("%s %d %d"):format(path, #s, adler32(s)))
				size += #inst.Source
				if size > 200000 then flush() end
			end
		end
	end
	table.sort(lines)
	batch["../tools/studio_manifest.txt"] = table.concat(lines, "\n")
	flush()
	return #lines
end
