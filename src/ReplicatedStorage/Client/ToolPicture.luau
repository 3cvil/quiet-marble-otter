--!strict

local ToolPicture = {}

local FOV = 30

function ToolPicture.New(tool: Instance, props: { [string]: any }): ViewportFrame?
	local model = Instance.new("Model")
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and (part.Transparency < 1 or part:GetAttribute("MagTransparency")) and not part:FindFirstAncestor("Mods") then
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then child:Destroy() end
			end
			copy.Anchored = true
			copy.Parent = model
		end
	end
	if not model:FindFirstChildWhichIsA("BasePart") then model:Destroy() return nil end

	local handle = tool:FindFirstChild("Handle")
	local frame, size = model:GetBoundingBox()
	local axis, up = frame.LookVector, Vector3.yAxis
	if handle and handle:IsA("BasePart") and tool:FindFirstChild("Settings") then

		axis, up = handle.CFrame.UpVector, -handle.CFrame.RightVector
	else
		if size.X < size.Z then axis = frame.RightVector end
		if math.abs(axis.Y) > 0.7 then axis = frame.UpVector end
		axis = (axis + Vector3.new(0, 0.35, 0)).Unit
	end
	local right = axis:Cross(up).Unit
	local function Extent(way: Vector3): number
		local inside = frame:VectorToObjectSpace(way)
		return math.abs(inside.X) * size.X + math.abs(inside.Y) * size.Y + math.abs(inside.Z) * size.Z
	end

	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency, view.Ambient, view.LightDirection = 1, Color3.fromRGB(150, 150, 155), Vector3.new(-1, -1.5, -0.8)
	for key, value in props do
		if key ~= "Parent" then (view :: any)[key] = value end
	end
	local half = math.tan(math.rad(FOV / 2))
	local shape = if view.Size.Y.Offset > 0 and view.Size.X.Offset > 0 then view.Size.X.Offset / view.Size.Y.Offset else 1
	local far = math.max(Extent(right) / 2 / (half * shape), Extent(up) / 2 / half) * 1.08 + Extent(axis) / 2
	local camera = Instance.new("Camera")
	camera.FieldOfView, camera.CFrame = FOV, CFrame.lookAt(frame.Position + axis * far, frame.Position, up)
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
	view.Parent = props.Parent
	return view
end

return ToolPicture
