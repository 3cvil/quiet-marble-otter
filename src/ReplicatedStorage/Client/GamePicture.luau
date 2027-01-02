--!strict



local GamePaint = require(script.Parent:WaitForChild("GamePaint"))

local FOV = 28
local GamePicture = {}

export type Picture = { Frame: ViewportFrame, World: WorldModel, Unit: number, Place: (number, number, number?) -> Vector3, Part: ({ [string]: any }) -> BasePart, Box: (number, number, number, number, number, number, { [string]: any }?) -> BasePart, Disc: (number, number, number, number, number, { [string]: any }?) -> BasePart, Rod: (BasePart?, Vector3, Vector3, number, { [string]: any }?) -> BasePart, Shade: (Vector3, Vector3, number) -> () }
type Look = { Unit: number, Wide: number, Tall: number, Back: Color3?, Ambient: Color3?, Light: Color3?, From: Vector3? }

function GamePicture.New(ui: any, table_: GuiObject, look: Look): Picture
	local frame: ViewportFrame = ui.Make("ViewportFrame", { Name = "Picture", Size = UDim2.fromScale(1, 1), BackgroundColor3 = look.Back or Color3.fromRGB(16, 18, 20), BorderSizePixel = 0, ZIndex = 0,
		Ambient = look.Ambient or Color3.fromRGB(72, 78, 88), LightColor = look.Light or Color3.fromRGB(255, 248, 236), LightDirection = look.From or Vector3.new(-0.3, -1, -0.62), Parent = table_ })
	local world: WorldModel = ui.Make("WorldModel", { Parent = frame })
	local away = look.Tall * look.Unit / 2 / math.tan(math.rad(FOV / 2))
	local camera: Camera = ui.Make("Camera", { FieldOfView = FOV, CFrame = CFrame.new(0, 0, away), Parent = frame })
	frame.CurrentCamera = camera

	for i, turn in { 0, 90 } do
		local edge = ui.Make("Frame", { Name = "Edge" .. i, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 1, Parent = table_ })
		ui.Make("UIGradient", { Rotation = turn, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.78, 1), NumberSequenceKeypoint.new(1, 0.45) }), Parent = edge })
	end
	local picture = { Frame = frame, World = world, Unit = look.Unit } :: any

	function picture.Place(x: number, y: number, near: number?): Vector3
		local closer = 1 - (near or 0) / away
		return Vector3.new(x * look.Unit * closer, -y * look.Unit * closer, near or 0)
	end
	function picture.Part(props: { [string]: any }): BasePart
		local part: BasePart = ui.Make(props.ClassName or "Part", { Anchored = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
		for name, value in props do if name ~= "ClassName" then (part :: any)[name] = value end end
		if not props.Parent then part.Parent = world end
		return part
	end

	function picture.Box(x: number, y: number, near: number, wide: number, tall: number, deep: number, props: { [string]: any }?): BasePart
		local closer = 1 - (near + deep / 2) * look.Unit / away
		local all = { Size = Vector3.new(wide * closer, tall * closer, deep) * look.Unit, Position = Vector3.new(x * closer, -y * closer, near) * look.Unit, Material = Enum.Material.SmoothPlastic } :: { [string]: any }
		for name, value in props or {} do all[name] = value end
		return picture.Part(all)
	end

	function picture.Disc(x: number, y: number, near: number, wide: number, deep: number, props: { [string]: any }?): BasePart
		local all = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(deep, wide, wide) * look.Unit, CFrame = CFrame.new(picture.Place(x, y, near * look.Unit) :: Vector3) * CFrame.Angles(0, math.rad(-90), 0), Material = Enum.Material.Metal } :: { [string]: any }
		for name, value in props or {} do all[name] = value end
		return picture.Part(all)
	end

	function picture.Rod(part: BasePart?, from: Vector3, to: Vector3, thick: number, props: { [string]: any }?): BasePart
		local rod = part
		if not rod then
			local all = { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal } :: { [string]: any }
			for name, value in props or {} do all[name] = value end
			rod = picture.Part(all)
		end
		local by = to - from
		if by.Magnitude < 1e-4 then by = Vector3.new(1e-4, 0, 0) end
		(rod :: BasePart).Size = Vector3.new(by.Magnitude, thick * look.Unit, thick * look.Unit);
		(rod :: BasePart).CFrame = CFrame.lookAt((from + to) / 2, to, if math.abs(by.Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis) * CFrame.Angles(0, math.rad(90), 0)
		return rod :: BasePart
	end

	function picture.Shade(at: Vector3, size: Vector3, dark: number)
		local content = GamePaint.Content("Shade")
		if not content then return end
		local ground = picture.Part({ Name = "Shade", Transparency = 1, Size = size, Position = at })
		local decal: any = ui.Make("Decal", { Face = Enum.NormalId.Top, Transparency = 1 - dark, Parent = ground })
		pcall(function() decal.TextureContent = content end)
	end
	return picture
end


function GamePicture.Bounds(model: Instance, root: CFrame): (CFrame, Vector3)
	local low: Vector3, high: Vector3 = Vector3.one * 1e6, Vector3.one * -1e6
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency > 0.9 then continue end
		local at, half = root:ToObjectSpace(part.CFrame), part.Size / 2
		local axes, sides, reach = { at.RightVector, at.UpVector, at.LookVector }, { half.X, half.Y, half.Z }, Vector3.zero
		for i, axis in axes do reach += axis:Abs() * sides[i] end
		for i, axis in axes do
			local one, other = sides[i % 3 + 1], sides[(i + 1) % 3 + 1]
			if math.abs(one - other) > one * 0.03 then continue end
			local round = Vector3.new(math.sqrt(math.max(0, 1 - axis.X ^ 2)), math.sqrt(math.max(0, 1 - axis.Y ^ 2)), math.sqrt(math.max(0, 1 - axis.Z ^ 2))) * one
			reach = reach:Min(axis:Abs() * sides[i] + round)
		end
		low, high = low:Min(at.Position - reach), high:Max(at.Position + reach)
	end
	return root * CFrame.new((low :: Vector3 + high :: Vector3) / 2), high :: Vector3 - low :: Vector3
end


function GamePicture.Upright(at: CFrame): CFrame
	return if at.UpVector.Y > 0.9 then CFrame.lookAt(at.Position, at.Position + at.LookVector * Vector3.new(1, 0, 1)) else at
end


function GamePicture.Copy(thing: Instance): Model?
	local was = thing.Archivable
	thing.Archivable = true
	local ok, copy = pcall(function() return thing:Clone() end)
	thing.Archivable = was
	if not ok or not copy then return nil end
	for _, bit in copy:GetDescendants() do
		if bit:IsA("BasePart") then
			bit.Anchored = true
			bit.Reflectance = 0
			if bit.Transparency > 0.9 then bit.Transparency = 1 end
		elseif not (bit:IsA("Model") or bit:IsA("Folder") or bit:IsA("DataModelMesh") or bit:IsA("SurfaceAppearance") or bit:IsA("FaceInstance")) then
			pcall(function() bit:Destroy() end)
		end
	end
	return copy :: Model
end

return GamePicture
