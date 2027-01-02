


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local player = game:GetService("Players").LocalPlayer

local hidden = false
player:GetAttributeChangedSignal("PromptsCovered"):Connect(function()
	if player:GetAttribute("PromptsCovered") then
		hidden = true
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	elseif hidden then
		hidden = false
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if player:GetAttribute("InCreator") or (humanoid and humanoid.Health <= 0) then return end
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
	end
end)

local MenuLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local PAPER, INK, SOFT = Color3.fromRGB(247, 247, 247), Color3.fromRGB(23, 23, 23), Color3.fromRGB(96, 96, 96)
local WHITE_LOOK: { [string]: { [string]: any } } = {
	ChatWindowConfiguration = { BackgroundColor3 = PAPER, BackgroundTransparency = 0.1, TextColor3 = INK, TextStrokeTransparency = 1 },
	ChatInputBarConfiguration = { BackgroundColor3 = PAPER, BackgroundTransparency = 0.1, TextColor3 = INK, PlaceholderColor3 = SOFT, TextStrokeTransparency = 1 },
	ChannelTabsConfiguration = { BackgroundColor3 = PAPER, BackgroundTransparency = 0.1, HoverBackgroundColor3 = Color3.fromRGB(220, 220, 220), TextColor3 = SOFT,
		SelectedTabTextColor3 = INK, TextStrokeTransparency = 1 },
}
local usual: { [string]: { [string]: any } } = {}
local function Paint()
	local white = PlayerSettings.Get("MenuLook") == 1
	if not white and not next(usual) then return end
	for class, look in WHITE_LOOK do
		local part = TextChatService:FindFirstChildOfClass(class) :: any
		if not part then continue end
		if not usual[class] then
			usual[class] = {}
			for name in look do usual[class][name] = part[name] end
		end
		for name, value in if white then look else usual[class] do part[name] = value end
	end
end
MenuLook.Changed:Connect(Paint)
Paint()
