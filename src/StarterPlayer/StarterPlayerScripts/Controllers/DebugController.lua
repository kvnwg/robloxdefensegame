local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DebugController = {}

function DebugController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DebugRequest")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("DebugPanel")
	local toggle = gui:WaitForChild("ToggleButton")
	local list = gui:WaitForChild("Buttons")

	local actions = {
		["Kill all"] = { "KillAll" },
		["+1 wave"] = { "SkipWaves", 1 },
		["+5 waves"] = { "SkipWaves", 5 },
		["Next boss"] = { "SkipToBoss" },
		["Hurt me 25%"] = { "HurtPlayers", 0.25 },
		["Kill me"] = { "HurtPlayers", 1 },
		["Toggle night"] = { "ToggleNight" },
		["Break structure"] = { "BreakStructure" },
		["Hit structure 30%"] = { "HitStructure", 0.3 },
		["+1K coins"] = { "AddCoins", 1000 },
		["Luck x1M"] = { "LuckBoost", 1e6 },
		["Give meta"] = { "GiveMeta" },
		["Unlock worlds"] = { "UnlockWorlds" },
		["+5 rebirth pts"] = { "GiveRebirthPoints", 5 },
		["Daily day 7"] = { "DailyDay", 7 },
	}
	for label, args in pairs(actions) do
		local b = list:WaitForChild("Btn_" .. label)
		b.Activated:Connect(function()
			request:FireServer(table.unpack(args))
		end)
	end

	toggle.Activated:Connect(function()
		list.Visible = not list.Visible
	end)

	local function refresh()
		gui.Enabled = runState:GetAttribute("IsStudio") == true
	end
	runState:GetAttributeChangedSignal("IsStudio"):Connect(refresh)
	refresh()
end

return DebugController
