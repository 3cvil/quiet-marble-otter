--!strict




local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StrikeHold = {}

local V, rad = Vector3.new, math.rad


type Way = { Middle: Vector3, Hand: Vector3, Tip: number }
local WAYS: { [string]: Way } = {
	Airstrike = { Middle = V(-0.05, 0.5, -0.2), Hand = V(0.86, -0.5, 0.24), Tip = rad(22) },
	Nuke = { Middle = V(-0.1, 0.2, -0.35), Hand = V(1, -0.38, 0.28), Tip = rad(26) },
}
StrikeHold.Ways = WAYS
local AT = V(0, 0.32, -1.62)
local PALM = 0.3
local ELBOW = 0.45
local TAKES = 0.3
local LID = rad(105)

export type Held = { Toy: CFrame, Right: CFrame, Left: CFrame }

local function Arm(elbow: Vector3, grip: Vector3, length: number): CFrame
	local way = (grip - elbow).Unit
	local across = Vector3.yAxis:Cross(-way)
	across = if across.Magnitude > 0.01 then across.Unit else Vector3.xAxis
	return CFrame.fromMatrix(grip + way * (PALM - length / 2), across, -way, across:Cross(-way))
end


function StrikeHold.Solve(kind: string, wide: number, high: number, arm: number): Held
	local way = WAYS[kind]
	local toy = CFrame.new(AT.X, AT.Y * high, AT.Z * high) * CFrame.Angles(way.Tip, 0, 0) * CFrame.new(-way.Middle)
	local out, up = wide + arm / 2, high * 0.5 - ELBOW
	local right, left = toy * (way.Middle + way.Hand), toy * (way.Middle + way.Hand * V(-1, 1, 1))
	return { Toy = toy, Right = Arm(V(out, up, 0), right, high * 2), Left = Arm(V(-out, up, 0), left, high * 2) }
end

type State = { Tool: Instance, Kind: string, Share: number, Grip: JointInstance?, Rest: CFrame?, Lid: JointInstance?, Shut: CFrame? }
local states: { [Model]: State } = {}

local function Put(joint: Motor6D, part: CFrame, weight: number)
	joint.Transform = joint.Transform:Lerp(joint.C0:Inverse() * part * joint.C1, weight)
end
local function LetGo(character: Model, state: State)
	if state.Grip and state.Rest and state.Grip.Parent then state.Grip.C0 = state.Rest end
	if state.Lid and state.Shut and state.Lid.Parent then state.Lid.C1 = state.Shut end
	states[character] = nil

	local torso = character:FindFirstChild("Torso")
	for _, name in { "Right Shoulder", "Left Shoulder" } do
		local joint = torso and torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then joint.Transform = CFrame.identity end
	end
end


function StrikeHold.Open(shut: CFrame, weight: number): CFrame
	return shut * CFrame.Angles(-LID * weight, 0, 0)
end


local function Lid(tool: Instance): JointInstance?
	local cover = tool:FindFirstChild("Cover", true)
	if not cover then return nil end
	for _, thing in tool:GetDescendants() do
		if thing:IsA("JointInstance") and thing.Part1 == cover then return thing end
	end
	return nil
end

function StrikeHold.Pose(character: Model, dt: number)
	local kind = character:GetAttribute("StrikeView")
	local state = states[character]
	if not state and kind == nil then return end
	local tool = character:FindFirstChildOfClass("Tool")
	if state and state.Tool ~= tool then
		LetGo(character, state)
		return
	end
	local torso, arm, handle = character:FindFirstChild("Torso"), character:FindFirstChild("Right Arm"), tool and tool:FindFirstChild("Handle")
	if not tool or not torso or not arm or not handle or not torso:IsA("BasePart") or not arm:IsA("BasePart") then return end
	if not state then
		if type(kind) ~= "string" or not WAYS[kind] or tool:GetAttribute("Toy") ~= kind then return end
		state = { Tool = tool, Kind = kind, Share = 0 } :: State
		states[character] = state
		state.Lid = Lid(tool)
		state.Shut = if state.Lid then state.Lid.C1 else nil
	end
	state.Share = math.clamp(state.Share + (if kind == state.Kind then dt else -dt) / TAKES, 0, 1)
	if state.Share <= 0 then
		LetGo(character, state)
		return
	end
	local weight = state.Share * state.Share * (3 - 2 * state.Share)
	local held = StrikeHold.Solve(state.Kind, torso.Size.X / 2, torso.Size.Y / 2, arm.Size.X)
	local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
	if not right or not left or not right:IsA("Motor6D") or not left:IsA("Motor6D") then return end
	Put(right, held.Right, weight)
	Put(left, held.Left, weight)
	if state.Lid and state.Shut then state.Lid.C1 = StrikeHold.Open(state.Shut, weight) end
	local grip = require(ReplicatedStorage.Client.HeldGrip)(arm)
	if not grip or grip.Part1 ~= handle then return end
	if state.Grip ~= grip then state.Grip, state.Rest = grip, grip.C0 end
	grip.C0 = (state.Rest :: CFrame):Lerp(held.Right:Inverse() * held.Toy * grip.C1, weight)
end

function StrikeHold.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return StrikeHold
