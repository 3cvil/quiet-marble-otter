


return function(button: GuiButton, press: () -> (), other: () -> boolean)
	local held = false
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then held = false end
	end)
	button.SecondaryActivated:Connect(function(input: InputObject?)
		held = other() and input ~= nil and input.UserInputType == Enum.UserInputType.Touch
	end)
	button.Activated:Connect(function()
		if held then held = false return end
		press()
	end)
end
