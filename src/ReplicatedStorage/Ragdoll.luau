--!strict




local Ragdoll = {}

local TUCK = 0.18

local LEG_FRICTION, ARM_FRICTION = 12, 1.5

type Joint = { Side: number, Leg: boolean?, Swing: number, Twist: number, Out: number }
local JOINTS: { [string]: Joint } = {
	["Right Shoulder"] = { Side = 1, Swing = 130, Twist = 80, Out = 0.5 },
	["Left Shoulder"] = { Side = -1, Swing = 130, Twist = 80, Out = 0.5 },
	["Right Hip"] = { Side = 1, Leg = true, Swing = 85, Twist = 15, Out = 0.1 },
	["Left Hip"] = { Side = -1, Leg = true, Swing = 85, Twist = 15, Out = 0.1 },
}
local BODY = { "Torso", "Head", "HumanoidRootPart", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function Socket(torso: BasePart, limb: BasePart, name: string, joint: Joint): BallSocketConstraint
	local half = limb.Size.X / 2
	local size = torso.Size
	local at = if joint.Leg then Vector3.new(joint.Side * size.X / 4, -(size.Y / 2 + half - TUCK), 0)
		else Vector3.new(joint.Side * (size.X / 2 + half - TUCK), size.Y / 2 - half, 0)
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = name
	local a0 = Instance.new("Attachment")
	a0.Name = name .. "A0"
	a0.CFrame = CFrame.fromMatrix(at, Vector3.new(joint.Side * joint.Out, -1, 0).Unit, -Vector3.zAxis)
	a0.Parent = torso
	local a1 = Instance.new("Attachment")
	a1.Name = name .. "A1"
	a1.CFrame = CFrame.fromMatrix(Vector3.new(0, limb.Size.Y / 2 - half, 0), -Vector3.yAxis, -Vector3.zAxis)
	a1.Parent = limb
	socket.Attachment0, socket.Attachment1 = a0, a1
	socket.LimitsEnabled, socket.TwistLimitsEnabled = true, true
	socket.UpperAngle, socket.TwistLowerAngle, socket.TwistUpperAngle = joint.Swing, -joint.Twist, joint.Twist
	socket.MaxFrictionTorque = if joint.Leg then LEG_FRICTION else ARM_FRICTION
	socket.Parent = torso
	return socket
end


local function PartsApart(character: Model)
	if character:FindFirstChild("RagdollApart") then return end
	local folder = Instance.new("Folder")
	folder.Name = "RagdollApart"
	for i, name in BODY do
		local a = character:FindFirstChild(name)
		for j = i + 1, #BODY do
			local b = character:FindFirstChild(BODY[j])
			if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
				local apart = Instance.new("NoCollisionConstraint")
				apart.Part0, apart.Part1 = a, b
				apart.Parent = folder
			end
		end
	end
	folder.Parent = character
end


function Ragdoll.Set(character: Model, on: boolean, prefix: string?)
	local torso = character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then return end
	for motorName, joint in JOINTS do
		local motor = torso:FindFirstChild(motorName)
		local limb = motor and motor:IsA("Motor6D") and motor.Part1
		if not limb then continue end
		local name = (prefix or "Ragdoll") .. motorName
		local socket = torso:FindFirstChild(name) :: BallSocketConstraint?
		if on and not socket then socket = Socket(torso, limb, name, joint) end
		if socket then socket.Enabled = on end
		(motor :: Motor6D).Enabled = not on
		limb.CanCollide = on
	end
	if on then PartsApart(character) end
end



local START, FASTER = 0.5, 2.6
local FALL_TIME = 1.5
local LYING = 0.35


local function ArmsOut(character: Model, torso: BasePart)
	for _, side in { -1, 1 } do
		local arm = character:FindFirstChild(if side < 0 then "Left Arm" else "Right Arm")
		if arm and arm:IsA("BasePart") then
			arm.AssemblyLinearVelocity = torso.CFrame.RightVector * side * 14 + Vector3.yAxis * 4
			arm.AssemblyAngularVelocity = torso.CFrame.LookVector * -side * 9
		end
	end
end


local function Held(character: Model): boolean
	return character:GetAttribute("CarriedBy") ~= nil or character:GetAttribute("DraggedBy") ~= nil
end

local function Topple(character: Model, torso: BasePart, feet: Vector3)

	local turn = (torso.CFrame.RightVector * (if math.random() < 0.5 then 1 else -1) + torso.CFrame.LookVector * (math.random() - 0.5)).Unit
	local started = os.clock()
	while torso.Parent and not Held(character) and os.clock() - started < FALL_TIME and torso.CFrame.UpVector.Y > LYING do
		local spin = turn * (START + FASTER * (os.clock() - started))
		torso.AssemblyAngularVelocity = spin
		torso.AssemblyLinearVelocity = spin:Cross(torso.Position - feet)
		if torso.CFrame.UpVector.Y < 0.8 then ArmsOut(character, torso) end
		task.wait()
	end
end


local function PushOver(character: Model, torso: BasePart)
	for _ = 1, 6 do
		if not torso.Parent or Held(character) then return end
		if torso.CFrame.UpVector.Y > LYING and torso.AssemblyLinearVelocity.Magnitude < 4 then
			local way = if math.random() < 0.5 then 1 else -1
			torso.AssemblyAngularVelocity = torso.CFrame.RightVector * -way * 3
			torso.AssemblyLinearVelocity = torso.CFrame.LookVector * way * 9
			ArmsOut(character, torso)
		end
		task.wait(0.5)
	end
end


local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.RespectCanCollide = true
local function Feet(character: Model, root: BasePart): Vector3?
	ground.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), ground)
	return hit and hit.Position
end



function Ragdoll.Fall(character: Model)
	local torso = character:FindFirstChild("Torso") :: BasePart?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (torso and root) or Held(character) or torso.CFrame.UpVector.Y < LYING then return end
	local feet = Feet(character, root)
	if feet then Topple(character, torso, feet) end
	PushOver(character, torso)
end

return Ragdoll
