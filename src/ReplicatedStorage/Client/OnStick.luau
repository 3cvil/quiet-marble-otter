--!strict


local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local lastTouch: Vector2? = nil
UserInputService.TouchStarted:Connect(function(touch, processed)
	if not processed then lastTouch = Vector2.new(touch.Position.X, touch.Position.Y) end
end)


return function(at: Vector2?): boolean
	local spot = at or lastTouch
	if not spot or UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then return false end
	for _, gui in (Players.LocalPlayer :: any).PlayerGui:GetChildren() do
		local frame = gui.Name == "TouchGui" and gui:FindFirstChild("TouchControlFrame")
		local stick = frame and (frame:FindFirstChild("DynamicThumbstickFrame") or frame:FindFirstChild("ThumbstickFrame"))
		if stick and stick.Visible then
			local from = spot - stick.AbsolutePosition
			if from.X >= 0 and from.Y >= 0 and from.X <= stick.AbsoluteSize.X and from.Y <= stick.AbsoluteSize.Y then return true end
		end
	end
	return false
end
