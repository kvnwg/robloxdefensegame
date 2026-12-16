-- ChatTagController: a gold [VIP] tag before the name of players with the VIP attribute (the Double Roll pass,
-- MonetizationService; user request 2026-12-15, "vip ads chat tag"). TextChatService only.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local ChatTagController = {}

local TAG = "<font color=\"#FFC21A\"><b>[VIP]</b></font> "

function ChatTagController:Start()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	TextChatService.OnIncomingMessage = function(message)
		local props = Instance.new("TextChatMessageProperties")
		local src = message.TextSource
		local p = src and Players:GetPlayerByUserId(src.UserId)
		if p and p:GetAttribute("VIP") then
			props.PrefixText = TAG .. message.PrefixText
		end
		return props
	end
end

return ChatTagController
