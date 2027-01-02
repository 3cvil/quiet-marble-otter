


local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local ActivityPanel = require(Client:WaitForChild("ActivityPanel"))
local ItemTips = require(Client:WaitForChild("ItemTips"))
local Places = require(Client:WaitForChild("Places"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local player = Players.LocalPlayer

local STAYS = 14
local READ = 8
local AGAIN = 300
local TIMES = 3

local panel = ActivityPanel.New("SellHint", true)
panel.Bottom.TextTransparency = 0.2

type Offer = { Tip: ItemTips.Tip, Item: string, Tool: Tool? }
local shown: Offer?
local waiting: Offer?
local since = 0
local cut: Offer?
local turn = 0
local said: { [string]: number } = {}

local function Hide()
	turn += 1
	shown = nil
	panel.Show(false)
	panel.Button.Visible = false
end

local fighting = false
ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("InCombatUpdate").OnClientEvent:Connect(function(mode)
	fighting = mode == true
	if fighting and shown then Hide() end
end)


local function At(kind: string): boolean
	local root, at = player.Character and player.Character.PrimaryPart, Places.Nearest(kind)
	return root ~= nil and at ~= nil and (at - Vector2.new(root.Position.X, root.Position.Z)).Magnitude < 40
end

local function WithDealer(): boolean
	local root = player.Character and player.Character.PrimaryPart
	local npcs = workspace:FindFirstChild("NPCs")
	for _, npc in if root and npcs then npcs:GetChildren() else {} do
		if ItemTips.Buyers[npc.Name] and npc:IsA("Model") and (npc:GetPivot().Position - root.Position).Magnitude < 20 then return true end
	end
	return At("Market")
end

local function InWindow(): boolean
	return player:GetAttribute("WindowOpen") == true or player:GetAttribute("MenuOpen") == true
end

local function Busy(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if fighting or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") then return true end
	local held = character:FindFirstChildOfClass("Tool")
	if held and held:HasTag("Gun") then return true end
	if InWindow() or player:GetAttribute("HouseUntil") or WithDealer() then return true end
	if (player:GetAttribute("TutorialStep") or 0) > 0 and not player:GetAttribute("TutorialHidden") then return true end
	for _, name in { "Race", "RaceInvite", "Skydive" } do
		local other = player.PlayerGui:FindFirstChild(name)
		if other and other:IsA("ScreenGui") and other.Enabled then return true end
	end
	return false
end


local prompts: { [ProximityPrompt]: boolean } = {}
local function KeyTaken(key: Enum.KeyCode): boolean
	for prompt in prompts do
		if key == prompt.KeyboardKeyCode or key == prompt.GamepadKeyCode then return true end
	end
	return false
end
local function Label()
	local using, key = UserInputService.PreferredInput, ""
	if using == Enum.PreferredInput.Gamepad then key = if KeyTaken(Enum.KeyCode.ButtonY) then "" else "  (Y)"
	elseif using ~= Enum.PreferredInput.Touch then key = if KeyTaken(Enum.KeyCode.G) then "" else "  (G)" end
	panel.Button.Text = "Set Waypoint" .. key
end
ProximityPromptService.PromptShown:Connect(function(prompt)
	prompts[prompt] = true
	Label()
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	prompts[prompt] = nil
	Label()
end)

local function Show(offer: Offer)
	local tip, using = offer.Tip, UserInputService.PreferredInput
	local touch, pad = using == Enum.PreferredInput.Touch, using == Enum.PreferredInput.Gamepad
	turn += 1
	local mine = turn
	shown, since, cut = offer, os.clock(), nil
	panel.Top.Text = tip.Top
	panel.Bottom.Text = ItemTips.Fill(tip.Bottom, offer.Item, if touch then "tap" elseif pad then "press RT" else "click")
	Label()
	panel.Button.Visible = tip.Kind ~= nil
	panel.Show(true)
	task.spawn(function()
		local over = os.clock() + STAYS
		repeat task.wait(0.5) until turn ~= mine or os.clock() > over or WithDealer()
		if turn == mine then Hide() end
	end)
end

local function Offer(offer: Offer)
	local tip, tool = offer.Tip, offer.Tool
	if PlayerSettings.Get("SellHints") == 0 or (said[tip.Id] and os.clock() - said[tip.Id] < AGAIN) then return end
	if tool and tool:GetAttribute("Withdrawn") then return end
	local seen = PlayerSettings.Get("TipsSeen")
	if ItemTips.Times(seen, tip) >= TIMES or (not tool and WithDealer()) or (tip.Kind == "Laundromat" and At("Laundromat")) then return end
	if shown or Busy() then
		waiting = offer
		return
	end
	said[tip.Id] = os.clock()
	PlayerSettings.Set("TipsSeen", seen .. tip.Id)
	Show(offer)
end

local function Has(tool: Tool): boolean
	return tool.Parent ~= nil and (tool.Parent == player.Character or tool.Parent == player:FindFirstChildOfClass("Backpack"))
end
task.spawn(function()
	while true do
		task.wait(1)
		if cut and not shown and not Busy() then
			local offer = cut
			cut = nil
			if not offer.Tool or Has(offer.Tool) then Show(offer) end
		end
		local offer = waiting
		if offer and not shown and not Busy() then
			waiting = nil
			if not offer.Tool or Has(offer.Tool) then Offer(offer) end
		end
	end
end)

local wasOn = PlayerSettings.Get("SellHints")
PlayerSettings.Changed:Connect(function()
	local on = PlayerSettings.Get("SellHints")
	if on == wasOn then return end
	wasOn = on
	if on == 1 then
		table.clear(said)
		PlayerSettings.Set("TipsSeen", "")
	else
		waiting, cut = nil, nil
		if shown then Hide() end
	end
end)

local function Route()
	local kind = shown and shown.Tip.Kind
	if not kind then return end
	Hide()
	Places.Route(kind)
end
panel.Button.Activated:Connect(Route)
for _, name in { "WindowOpen", "MenuOpen" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if not shown or not InWindow() then return end
		if os.clock() - since < READ then cut = shown end
		Hide()
	end)
end
UserInputService.InputBegan:Connect(function(input, taken)
	if input.KeyCode ~= Enum.KeyCode.G and input.KeyCode ~= Enum.KeyCode.ButtonY then return end
	if KeyTaken(input.KeyCode) or not shown or UserInputService:GetFocusedTextBox() or (taken and player:GetAttribute("MenuOpen")) then return end
	Route()
end)


local spawned = os.clock()
local function Settled(): boolean
	return player:GetAttribute("ToolsLoaded") == true and not player:GetAttribute("InMenu") and os.clock() - spawned > 4
end

local function Watch(holder: Instance)
	holder.ChildAdded:Connect(function(tool)
		local tip = tool:IsA("Tool") and Settled() and ItemTips.For(tool)
		if tip then Offer({ Tip = tip, Item = tool.Name, Tool = tool }) end
	end)
	holder.ChildRemoved:Connect(function(tool)
		if not shown or tool ~= shown.Tool then return end
		task.defer(function()
			if shown and shown.Tool == tool and not Has(tool) then Hide() end
		end)
	end)
end
local function OnCharacter(character: Model)
	spawned = os.clock()
	Watch(character)
	Watch(player:WaitForChild("Backpack"))
end
player.CharacterAdded:Connect(OnCharacter)
if player.Character then OnCharacter(player.Character) end
