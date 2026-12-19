-- [sky] delete: paste the paths the list printed for the strays (one entry per model; a path twice deletes two
-- models of that name there), run it in Edit mode, run the list again, then save the place
local paths = {
	-- "Workspace.Example.PebbleShooter",
}
for _, path in ipairs(paths) do
	local inst = game
	for name in string.gmatch(path, "[^%.]+") do
		inst = inst and inst:FindFirstChild(name)
	end
	if inst and inst ~= game and inst:IsDescendantOf(workspace) then
		print("[sky] deleting " .. inst:GetFullName())
		inst:Destroy()
	else
		warn("[sky] not found: " .. path)
	end
end
