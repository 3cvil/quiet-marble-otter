--!strict





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local ChatCommands = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ChatCommands"))

local player = Players.LocalPlayer
local NPCSpeech = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("NPCSpeech"))
local ALOUD = "CrewAloud"


local function Hidden(): BubbleChatMessageProperties
	local hidden = Instance.new("BubbleChatMessageProperties")
	hidden.BackgroundTransparency = 1
	hidden.TextSize = 1
	hidden.TailVisible = false
	return hidden
end


local function Taken(userId: number): Model?
	for _, show in workspace:GetChildren() do
		if show.Name ~= "BanShow" or not show:IsA("Folder") then continue end
		for _, copy in show:GetChildren() do
			if copy:IsA("Model") and copy:GetAttribute("UserId") == userId then return copy end
		end
	end
	return nil
end

TextChatService.OnBubbleAdded = function(message: TextChatMessage)
	if message.TextChannel and message.TextChannel:GetAttribute("PhoneThread") then return Hidden() end
	local source = message.TextSource
	if ChatCommands.IsCommand(message.Text) or (source and source.UserId == player.UserId and ChatCommands.Unsaid(message.Text)) then return Hidden() end
	if message.Metadata == ALOUD and source and source.UserId == player.UserId then return Hidden() end
	local copy = source and Taken(source.UserId)
	if copy then
		NPCSpeech.Say(copy, message.Text)
		return Hidden()
	end
	return nil :: any
end

TextChatService.SendingMessage:Connect(function(message: TextChatMessage)
	local channel = message.TextChannel
	if not (channel and channel:GetAttribute("CrewChannel")) or ChatCommands.IsCommand(message.Text) or ChatCommands.Unsaid(message.Text) then return end
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then general:SendAsync(message.Text, ALOUD) end
end)


local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
local most = if bubbles then bubbles.MaxBubbles else 1
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	if bubbles then bubbles.MaxBubbles = if math.min(view.X, view.Y) <= 500 then 1 else most end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
Fit()

NPCSpeech.Listen()
