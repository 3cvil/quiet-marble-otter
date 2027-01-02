


local UserInputService = game:GetService("UserInputService")

local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))

return function(menu: Instance, property: string, close: () -> ())
	menu:SetAttribute("PadClose", true)
	KeyMenu.Watch(menu, property)
	KeyMenu.SetClose(menu, close)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and (menu :: any)[property] and not UserInputService:GetFocusedTextBox() then close() end
	end)
end
