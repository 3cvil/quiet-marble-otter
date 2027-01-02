--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))

TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
	local source = message.TextSource
	local from = source and Players:GetPlayerByUserId(source.UserId)
	if not from or message.PrefixText == "" then return nil end
	local properties = Instance.new("TextChatMessageProperties")
	properties.PrefixText = ShopCatalog.WithLevel(from, ShownAs.Name(from)) .. ":"
	return properties
end
