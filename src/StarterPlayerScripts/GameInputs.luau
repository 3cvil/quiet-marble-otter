



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))



local ACTIONS = {
	Phone = Enum.KeyCode.DPadRight,
	Interaction = Enum.KeyCode.DPadUp,
	Map = false,
	MapToggle = false,
	Radio = false,
	RadioSkip = false,
	Seat = false,
	IndicateLeft = false,
	IndicateRight = false,
	CarKeys = false,
}

local context = Instance.new("InputContext")
context.Name = "GameContext"
context.Priority = 0
local actions: { [string]: InputAction } = {}
local keyboard: { [string]: InputBinding } = {}
local padButtons: { [InputBinding]: Enum.KeyCode } = {}

for id, pad in ACTIONS do
	local action = Instance.new("InputAction")
	action.Name = id
	action.Type = Enum.InputActionType.Bool
	local key = Instance.new("InputBinding")
	key.Name = "Keyboard"
	key.KeyCode = PlayerSettings.Key(id)
	key.Parent = action
	if pad then
		local button = Instance.new("InputBinding")
		button.Name = "Gamepad"
		button.KeyCode = pad
		button.Parent = action
		padButtons[button] = pad
	end
	action.Parent = context
	actions[id], keyboard[id] = action, key
end

context.Parent = ReplicatedStorage:WaitForChild("Inputs")


local player = game:GetService("Players").LocalPlayer
player:GetAttributeChangedSignal("PadMenu"):Connect(function()
	local busy = player:GetAttribute("PadMenu") == true
	for button, pad in padButtons do button.KeyCode = if busy then Enum.KeyCode.Unknown else pad end
end)


if PlayerSettings.Changed then
	PlayerSettings.Changed:Connect(function()
		for id, binding in keyboard do binding.KeyCode = PlayerSettings.Key(id) end
	end)
end


local ProximityPromptService = game:GetService("ProximityPromptService")
local shown: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(prompt) shown[prompt] = true end)
ProximityPromptService.PromptHidden:Connect(function(prompt) shown[prompt] = nil end)
local function Taken(id: string): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return false end
	for prompt in shown do
		if prompt.GamepadKeyCode == ACTIONS[id] then return true end
	end
	return false
end

local GameInputs = {}


function GameInputs.Pressed(id: string, fn: () -> ())
	local action = actions[id]
	assert(action, "GameInputs: no action " .. id)
	return action.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() and not Taken(id) then fn() end
	end)
end


function GameInputs.Released(id: string, fn: () -> ())
	local action = actions[id]
	assert(action, "GameInputs: no action " .. id)
	return action.Released:Connect(fn)
end

return GameInputs
