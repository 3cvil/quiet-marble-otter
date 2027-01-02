
local ProximityPromptService = game:GetService("ProximityPromptService")

local shown: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(prompt) shown[prompt] = true end)
ProximityPromptService.PromptHidden:Connect(function(prompt) shown[prompt] = nil end)

return function(key: Enum.KeyCode): boolean
	for prompt in shown do
		if prompt.Parent and prompt.Enabled then
			if prompt.KeyboardKeyCode == key or prompt.GamepadKeyCode == key then return true end
		else
			shown[prompt] = nil
		end
	end
	return false
end
