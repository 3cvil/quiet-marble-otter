--!strict


local TILT = CFrame.Angles(math.rad(27), math.rad(24), 0)
local FOV, NEAR = 24, 2.75
local FAR: { [string]: number } = { Cola = 3.2, Lemonade = 3.2, Cookie = 3.3, Noodles = 2.95, ["Egg rolls"] = 3.1 }


return function(ui: any, parent: Instance, name: string, x: number, y: number, size: number, props: { [string]: any }?): any
	local picture = ui.Make("ViewportFrame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(128, 126, 124), LightColor = Color3.fromRGB(255, 244, 226), LightDirection = Vector3.new(-0.35, -1, -0.6) })
	for key, value in props or {} do picture[key] = value end
	local camera = ui.Make("Camera", { FieldOfView = FOV, CFrame = CFrame.new(0, 0, FAR[name] or NEAR), Parent = picture })
	picture.CurrentCamera = camera
	picture.Parent = parent
	local dishes = game:GetService("ReplicatedStorage"):FindFirstChild("GameModels")
	local dish = dishes and dishes:FindFirstChild(name)
	if typeof(dish) == "Instance" and dish:IsA("Model") then
		local copy = dish:Clone()
		copy:PivotTo(TILT)
		copy.Parent = picture
	end
	return picture
end
