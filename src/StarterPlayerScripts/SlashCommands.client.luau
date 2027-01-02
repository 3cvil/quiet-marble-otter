


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Client = ReplicatedStorage:WaitForChild("Client")
local AnimationOrder = require(ReplicatedStorage:WaitForChild("AnimationOrder"))
local ChatCommands = require(Client:WaitForChild("ChatCommands"))
local CommandBox = require(Client:WaitForChild("CommandBox"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local MapWorld = require(Client:WaitForChild("MapWorld"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Places = require(Client:WaitForChild("Places"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local WikiMenu = require(Client:WaitForChild("WikiMenu"))

local player = Players.LocalPlayer
local BUSY = { "InMenu", "InCreator", "HudEditing" }
local SAME = 0.25



local Markers = ReplicatedStorage:WaitForChild("MapData"):WaitForChild("Markers")

local function PlaceChoices(): { ChatCommands.Choice }
	local list: { ChatCommands.Choice }, there, names = { { Name = "Off", Also = { "clear", "none", "stop", "remove" }, Value = false } }, {}, {}
	for _, marker in Markers:GetChildren() do
		local kind, label = marker:GetAttribute("Kind"), marker:GetAttribute("Label")
		if kind then there[kind] = true end
		if kind and label then names[label] = kind end
	end
	local taken = {}
	for _, kind in MapWorld.KindOrder do
		if not there[kind] then continue end
		local words = ChatCommands.Places[kind] or { MapWorld.Kinds[kind].Label }
		taken[ChatCommands.Simple(words[1])] = true
		table.insert(list, { Name = words[1], Also = { table.unpack(words, 2) }, Note = "nearest", Value = { Kind = kind } })
	end
	local own = {}
	for label, kind in names do
		if table.find(MapWorld.KindOrder, kind) and not taken[ChatCommands.Simple(label)] then table.insert(own, { Name = label, Value = { Kind = kind, Label = string.lower(label) } }) end
	end
	table.sort(own, function(a, b) return a.Name < b.Name end)
	table.move(own, 1, #own, #list + 1, list)
	return list
end
ChatCommands.Provide("Waypoint", function(place): string?
	if not place then Places.Clear() return nil end
	return if Places.Route(place.Kind, place.Label) then nil else "Not on the map"
end, PlaceChoices)
ChatCommands.Provide("Commands", function() WikiMenu.Open("commands") end)

local function Choices(kind: string): { ChatCommands.Choice }
	if kind == "Player" then
		local list = {}
		for _, other in Players:GetPlayers() do
			if other ~= player then table.insert(list, { Name = ShownAs.Name(other), Also = { ShownAs.Also(other) }, Value = other }) end
		end
		return list
	end
	local doer = ChatCommands.Doer(if kind == "Place" then "Waypoint" else kind)
	return if doer and doer.List then doer.List() else {}
end



local function Channel(): TextChannel?
	local config = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	local channels = TextChatService:FindFirstChild("TextChannels")
	return (config and config.TargetTextChannel) or (channels and channels:FindFirstChild("RBXGeneral") :: any)
end

local function Do(line: ChatCommands.Line, text: string): string?
	local command = line.Command :: ChatCommands.Command
	if command.Roblox then
		local channel = Channel()
		if channel then channel:SendAsync(text) end
		return nil
	end
	if command.Menu then
		if not HudActions.Has(command.Menu) then return "Not now" end
		HudActions.Run(command.Menu)
		return nil
	end
	local doer = ChatCommands.Doer(command.Do :: string)
	if not doer then return "Not now" end
	local value: any = line.Amount
	if line.Choice then value = line.Choice.Value end
	return doer.Run(value)
end

local taken = {}
local lastText, lastAt = "", 0
local function Run(text: string)
	if text == lastText and os.clock() - lastAt < SAME then return end
	lastText, lastAt = text, os.clock()
	for _, name in BUSY do
		if player:GetAttribute(name) then Notify.Show("Not now") return end
	end
	local slash, word = string.match(text, "^%s*(/?)%s*(%S*)")
	if slash == "" or taken["/" .. string.lower(word)] then
		local channel = Channel()
		if channel then channel:SendAsync(text) end
		return
	end
	if word == "?" then text = "/commands" end
	if word == "" then CommandBox.Open("/") return end
	local line = ChatCommands.Read(text, Choices)
	if line.Missing then CommandBox.Open("/" .. string.match(text, "^%s*/%s*(%S+)") .. " ") return end
	local problem = line.Problem or Do(line, text)
	if problem then Notify.Show(problem) end
end



local folder = TextChatService:WaitForChild("TextChatCommands")
for _, name in { "RBXEmoteCommand", "RBXHelpCommand" } do
	local theirs = folder:FindFirstChild(name) or folder:WaitForChild(name, 5)
	if theirs then theirs.Enabled = false end
end
for _, theirs in folder:GetChildren() do
	if theirs:IsA("TextChatCommand") and theirs.Enabled then taken[string.lower(theirs.PrimaryAlias)], taken[string.lower(theirs.SecondaryAlias)] = true, true end
end
taken[""], taken["/"] = nil, nil

local function Listen(primary: string, secondary: string, shown: boolean)
	if taken[primary] then primary, secondary = secondary, "" end
	if taken[secondary] then secondary = "" end
	if primary == "" then return end
	local command = Instance.new("TextChatCommand")
	command.Name = "Slash_" .. string.gsub(string.sub(primary, 2), "%W", "_")
	command.PrimaryAlias, command.SecondaryAlias = primary, secondary
	command.AutocompleteVisible = shown
	command.Triggered:Connect(function(source: TextSource, text: string)
		if source.UserId == player.UserId then Run(text) end
	end)
	command.Parent = folder
end
local emotes = {}
for _, level in AnimationOrder do
	for _, emote in level do table.insert(emotes, emote[1]) end
end
table.sort(emotes)
for _, alias in ChatCommands.Aliases(emotes) do Listen(alias.Primary, alias.Secondary, alias.Shown) end
Listen("/", "/?", false)


TextChatService.SendingMessage:Connect(function(message: TextChatMessage)
	local channel = message.TextChannel
	if channel and channel:GetAttribute("PhoneThread") then return end
	if ChatCommands.IsCommand(message.Text) then Run(message.Text) end
end)

CommandBox.Start(Choices, Run)
