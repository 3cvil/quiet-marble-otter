
local ProximityPromptService = game:GetService("ProximityPromptService")

local shown: { [ProximityPrompt]: boolean? } = {}
ProximityPromptService.PromptShown:Connect(function(prompt) shown[prompt] = true end)
ProximityPromptService.PromptHidden:Connect(function(prompt) shown[prompt] = nil end)

return function(key: Enum.KeyCode): ProximityPrompt?
	if key == Enum.KeyCode.Unknown then return nil end
	for prompt in shown do
		if prompt.Parent and prompt.Enabled and (prompt.KeyboardKeyCode == key or prompt.GamepadKeyCode == key) then return prompt end
	end
	return nil
end
