


local CarryPose = {}

CarryPose.WIDTH = 2.05

local REACH = Vector3.new(0, -0.62, -1)


function CarryPose.Arm(side: number, width: number): CFrame
	local y = -REACH.Unit
	local z = Vector3.new(0, -1, 0)
	z = (z - y * z:Dot(y)).Unit
	local rot = CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
	return rot + (Vector3.new(side * width / 2, 0.5, 0) - rot * Vector3.new(-side * 0.5, 0.5, 0))
end

local WIDE = CarryPose.WIDTH + 0.01
CarryPose.Right, CarryPose.Left = CarryPose.Arm(1, WIDE), CarryPose.Arm(-1, WIDE)


function CarryPose.Box(size: Vector3): CFrame
	return CFrame.new(0, -0.95 + size.Y / 2, -0.55 - size.Z / 2)
end


function CarryPose.Grip(box: CFrame, right: CFrame?): CFrame
	local hand = CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	return box:Inverse() * (right or CarryPose.Right) * hand
end



function CarryPose.Fit(tool: Tool)
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local main: BasePart?, most = nil, 0
	local parts = {}
	for _, part in tool:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 1 or part == handle then continue end
		table.insert(parts, part)
		local size = part.Size
		local area = math.max(size.X * size.Y, size.Y * size.Z, size.X * size.Z)
		if area > most then main, most = part, area end
	end
	if not handle or not main then return end

	local frame = main.CFrame
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in parts do
		local at, half = frame:ToObjectSpace(part.CFrame), part.Size / 2
		local reach = Vector3.new(
			math.abs(at.RightVector.X) * half.X + math.abs(at.UpVector.X) * half.Y + math.abs(at.LookVector.X) * half.Z,
			math.abs(at.RightVector.Y) * half.X + math.abs(at.UpVector.Y) * half.Y + math.abs(at.LookVector.Y) * half.Z,
			math.abs(at.RightVector.Z) * half.X + math.abs(at.UpVector.Z) * half.Y + math.abs(at.LookVector.Z) * half.Z)
		low, high = low:Min(at.Position - reach), high:Max(at.Position + reach)
	end
	local size = high - low
	local sides = {
		{ Way = frame.RightVector, Long = size.X }, { Way = frame.UpVector, Long = size.Y }, { Way = -frame.LookVector, Long = size.Z },
	}

	table.sort(sides, function(a, b) return math.abs(a.Way:Dot(handle.CFrame.UpVector)) > math.abs(b.Way:Dot(handle.CFrame.UpVector)) end)
	local up, across, deep = sides[1], sides[2], sides[3]
	if math.abs(deep.Long - CarryPose.WIDTH) < math.abs(across.Long - CarryPose.WIDTH) then across, deep = deep, across end
	local top = if up.Way:Dot(handle.CFrame.UpVector) < 0 then -up.Way else up.Way
	local box = CFrame.fromMatrix(frame * ((low + high) / 2), across.Way, top)
	local width = across.Long + 0.01
	local right = CarryPose.Arm(1, width)
	local held = CarryPose.Box(Vector3.new(across.Long, up.Long, deep.Long))
	tool.Grip = CarryPose.Grip(held * box:ToObjectSpace(handle.CFrame), right)
	tool:SetAttribute("TwoHands", true)
	tool:SetAttribute("CarryWidth", width)
end

return CarryPose
