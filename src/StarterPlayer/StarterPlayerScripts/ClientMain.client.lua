local Controllers = script.Parent:WaitForChild("Controllers")

for _, module in ipairs(Controllers:GetChildren()) do
	if module:IsA("ModuleScript") then
		task.spawn(function()
			local ok, result = pcall(require, module)
			if not ok then
				warn("[ClientMain] failed to require " .. module.Name .. ": " .. tostring(result))
				return
			end
			if type(result) == "table" and type(result.Start) == "function" then
				local ok2, err = pcall(result.Start, result)
				if not ok2 then
					warn("[ClientMain] " .. module.Name .. ":Start failed: " .. tostring(err))
				end
			end
		end)
	end
end
