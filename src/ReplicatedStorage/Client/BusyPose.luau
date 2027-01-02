--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IsFirstPerson = require(ReplicatedStorage.Client.IsFirstPerson)

local BusyPose = {}



local POSES = {
	Wires = { Lean = 8, Right = Vector3.new(0.55, 0.75, -1.5), Left = Vector3.new(-0.5, 0.15, -1.5), Work = Vector3.new(0.12, 0.3, 0.2), Pace = 5 },
	Lock = { Lean = 20, Right = Vector3.new(0.3, 0.15, -1.4), Left = Vector3.new(-0.3, 0, -1.4), Work = Vector3.new(0.06, 0.08, 0.05), Pace = 9 },
	Login = { Lean = 7, Right = Vector3.new(0.35, 0.42, -1.5), Left = Vector3.new(-0.35, 0.42, -1.5), Work = Vector3.new(0.12, 0.07, 0.06), Pace = 13, Seated = true },
	Lift = { Lean = 58, Right = Vector3.new(0.85, 0, -1.5), Left = Vector3.new(-0.85, 0, -1.5), Work = Vector3.new(0.03, 0.12, 0.05), Pace = 2.2 },
}
local RAISE = 0.25
local TURN = 0.3

type State = { Kind: string, Weight: number, Time: number }
local states: { [Model]: State } = {}

local function Arm(joint: Motor6D, side: number, hand: Vector3, size: number, weight: number)
	local shoulder = Vector3.new(1.5 * side, 0.5, 0)
	local way = (hand - shoulder).Unit
	local arm = CFrame.new((shoulder + way * 0.5) * size) * CFrame.fromRotationBetweenVectors(-Vector3.yAxis, way)
	joint.Transform = joint.Transform:Lerp(joint.C0:Inverse() * arm * joint.C1, weight)
end

function BusyPose.Pose(character: Model, dt: number, mine: boolean)
	local kind = character:GetAttribute("Busy")
	local state = states[character]
	if not state then
		if not kind then return end
		state = { Kind = kind :: string, Weight = 0, Time = 0 }
		states[character] = state
	end
	if kind then state.Kind = kind :: string end
	state.Time += dt
	state.Weight = math.clamp(state.Weight + (if kind then dt else -dt) / RAISE, 0, 1)
	local pose = (POSES :: any)[state.Kind]
	if state.Weight == 0 or not pose then
		states[character] = nil
		return
	end
	local root, torso = character:FindFirstChild("HumanoidRootPart") :: BasePart?, character:FindFirstChild("Torso") :: BasePart?
	local rootJoint = root and root:FindFirstChild("RootJoint") :: Motor6D?
	if not root or not torso or not rootJoint then return end

	local at = character:GetAttribute("BusyAt")
	if mine and kind and not pose.Seated and state.Time < TURN and typeof(at) == "Vector3" and not IsFirstPerson(character) then
		local flat = (at - root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.5 then root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + flat), math.min(dt * 14, 1)) end
	end

	local size, weight = torso.Size.Y / 2, state.Weight * state.Weight * (3 - 2 * state.Weight)
	local hips = Vector3.new(0, -size, 0)
	local lean = CFrame.new(hips) * CFrame.Angles(math.rad(-pose.Lean * weight), 0, 0) * CFrame.new(-hips)
	local body = rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse()
	rootJoint.Transform = rootJoint.C0:Inverse() * lean * body * rootJoint.C1
	for _, name in { "Left Hip", "Right Hip" } do
		local joint = torso:FindFirstChild(name) :: Motor6D?
		if joint then
			local hip = body * joint.C0
			joint.Transform = hip:Inverse() * lean:Inverse() * hip * joint.Transform
		end
	end
	if character:FindFirstChildOfClass("Tool") then return end
	local t = state.Time * pose.Pace
	for side, name in { [1] = "Right Shoulder", [-1] = "Left Shoulder" } do
		local joint = torso:FindFirstChild(name) :: Motor6D?
		local work = pose.Work * Vector3.new(math.sin(t * 0.7 + side), math.sin(t + side * 1.3), math.sin(t * 1.3 + side * 2))
		if joint then Arm(joint, side, (if side == 1 then pose.Right else pose.Left) + work, size, weight) end
	end
end

function BusyPose.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return BusyPose
