


local Logo = {}

Logo.IMAGE = "rbxassetid://96988379366964"
Logo.ASPECT = 1141 / 319

local RED_TOP, RED_BOTTOM = Color3.fromRGB(226, 40, 38), Color3.fromRGB(128, 12, 14)



function Logo.Make(props: { Height: number, Position: UDim2?, AnchorPoint: Vector2?, Align: number?, ZIndex: number?, Transparency: number?, Parent: Instance? }): CanvasGroup
	local height = props.Height
	local width = math.floor(height * Logo.ASPECT)
	local group = Instance.new("CanvasGroup")
	group.Name = "Logo"
	group.BackgroundTransparency = 1
	group.GroupTransparency = props.Transparency or 0
	group.Size = UDim2.fromOffset(width, height)
	group.Position = props.Position or UDim2.new()
	group.AnchorPoint = props.AnchorPoint or Vector2.zero
	group.ZIndex = props.ZIndex or 1
	if Logo.IMAGE ~= "rbxassetid://0" then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = Logo.IMAGE
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = UDim2.fromScale(1, 1)
		image.Parent = group
	else
		local align = props.Align or 0.5
		local xAlign = if align < 0.25 then Enum.TextXAlignment.Left elseif align > 0.75 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
		local function Text(offset: number, colour: Color3, transparency: number)
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Text = "Game"
			label.FontFace = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold)
			label.TextScaled = true
			label.TextColor3 = colour
			label.TextTransparency = transparency
			label.TextXAlignment = xAlign
			label.Position = UDim2.fromOffset(offset, offset)
			label.Size = UDim2.fromScale(1, 1)
			label.Parent = group
			return label
		end
		Text(math.max(2, height // 30), Color3.new(0, 0, 0), 0.35)
		local face = Text(0, Color3.new(1, 1, 1), 0)
		local paint = Instance.new("UIGradient")
		paint.Rotation = 90
		paint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, RED_TOP), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(190, 26, 28)), ColorSequenceKeypoint.new(1, RED_BOTTOM),
		})
		paint.Parent = face
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(40, 4, 6)
		stroke.Thickness = math.max(1, height / 60)
		stroke.Parent = face
	end
	group.Parent = props.Parent
	return group
end

return Logo
