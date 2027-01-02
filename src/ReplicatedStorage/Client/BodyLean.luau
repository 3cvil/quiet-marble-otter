







local HIPS, LEG = -1, 2

return function(character: Model, turn: CFrame, move: Vector3, step: number, weight: number)
	local root, torso = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChild("Torso")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if not (humanoid and torso and rootJoint) then return end
	local size = torso.Size.Y / 2
	local posed = rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse()
	local settled = humanoid.Sit or character:HasTag("Idler")
	local about = Vector3.new(0, if settled then HIPS * size else 0, 0)
	local extra = CFrame.identity:Lerp(CFrame.new(about + move * size) * turn * CFrame.new(-about), weight)

	local legs = {}
	if not character:GetAttribute("Crouching") then
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local planted = if settled or humanoid.FloorMaterial == Enum.Material.Air then 0 else 1 - math.clamp(speed / 8, 0, 1)
		local sink = 0
		for _, name in { "Left Hip", "Right Hip" } do
			local joint = torso:FindFirstChild(name)
			if not joint then continue end
			local running = posed * joint.C0 * joint.Transform * joint.C1:Inverse()
			local half = Vector3.new(0, LEG / 2 * size, 0)
			local foot = running * -half + Vector3.new(0, 0, step * size * weight * (if name == "Left Hip" then -0.55 else 0.45))
			local before = running * half
			local hip = extra * before
			local across = (hip - foot) * Vector3.new(1, 0, 1)
			sink = math.max(sink, hip.Y - foot.Y - math.sqrt(math.max((LEG * size) ^ 2 - across.Magnitude ^ 2, 0)))
			table.insert(legs, { Joint = joint, Foot = foot, Before = before, Running = running })
		end
		extra = CFrame.new(0, -sink * planted, 0) * extra
		for _, leg in legs do
			local hip = extra * leg.Before
			local up = (hip - leg.Foot).Unit
			local right = leg.Running.XVector + extra:VectorToWorldSpace(leg.Running.XVector)
			right = (right - up * right:Dot(up)).Unit
			local stood = CFrame.fromMatrix(leg.Foot + up * LEG / 2 * size, right, up, right:Cross(up))
			leg.At = (leg.Running + hip - leg.Before):Lerp(stood, planted * weight)
		end
	end

	local body = extra * posed
	rootJoint.Transform = rootJoint.C0:Inverse() * body * rootJoint.C1
	for _, leg in legs do
		leg.Joint.Transform = leg.Joint.C0:Inverse() * body:Inverse() * leg.At * leg.Joint.C1
	end
end
