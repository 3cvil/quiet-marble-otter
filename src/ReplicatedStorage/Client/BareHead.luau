--!strict


return function(look: any, across: number, parent: GuiObject)
	local head = Instance.new("ImageLabel")
	head.Image = "rbxassetid://" .. look.Face
	head.BackgroundColor3, head.BorderSizePixel = Color3.fromHex(look.Skin), 0
	head.AnchorPoint, head.Position, head.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(across, across)
	head:SetAttribute("KeepColour", true)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.22, 0)
	corner.Parent = head
	head.Parent = parent
end
