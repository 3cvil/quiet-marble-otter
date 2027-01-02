--!strict






local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ToyHold = {}

local V, rad = Vector3.new, math.rad

type Way = {
	Right: Vector3, Left: Vector3,
	Pivot: Vector3,
	At: Vector3,
	Twist: number,
	Eye: Vector3,
	Glass: Vector3?,
}
local WAYS: { [string]: Way } = {
	RPG = { Right = V(-0.25, 0.1, -0.85), Left = V(-0.25, 0.62, -1.62), Pivot = V(-0.25, 0.62, 0.45), At = V(1.06, 1, 0.45), Twist = rad(28), Eye = V(1.15, -1.3, -0.75), Glass = require(script.Parent:WaitForChild("ToySums")).SCOPE.Eye },
	Lightning = { Right = V(-0.1, -0.05, -0.2), Left = V(-0.1, 0, -1.55), Pivot = V(-0.1, 0.3, 0.4), At = V(0.85, 0.15, -0.35), Twist = rad(28), Eye = V(0.85, -0.95, -1.35) },
}
ToyHold.Ways = WAYS
ToyHold.MOST = rad(55)
local PALM = 0.3
local ELBOW = 0.45
local EYE_RIGHT, EYE_LEFT = V(1.7, -2.7, 0.3), V(-0.7, -2.6, -0.5)
local CARRY = rad(24)
local KICKS = 0.45
local HIP, FRONT = CFrame.new(-0.7, -1.5, -0.1) * CFrame.Angles(rad(-35), 0, 0), CFrame.new(0, 0, -1.05)

local RELIEF, AIMS, LOWERS = 0.45, 0.3, 16

export type Sizes = { Wide: number, High: number, Arm: number }
export type Held = { Toy: CFrame, Right: CFrame, Left: CFrame, Twist: CFrame }


local function Arm(elbow: Vector3, grip: Vector3, length: number): CFrame
	local way = (grip - elbow).Unit
	local across = Vector3.yAxis:Cross(-way)
	across = if across.Magnitude > 0.01 then across.Unit else Vector3.xAxis
	return CFrame.fromMatrix(grip + way * (PALM - length / 2), across, -way, across:Cross(-way))
end

local function Smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end


function ToyHold.Loading(share: number): (CFrame?, number)
	if share >= 1 then return CFrame.identity, 0 end
	if share < 0.4 then return nil, Smooth((share - 0.12) / 0.28) end
	if share < 0.72 then return HIP:Lerp(FRONT, Smooth((share - 0.4) / 0.32)), 1 end
	return FRONT:Lerp(CFrame.identity, Smooth((share - 0.72) / 0.24)), 1 - Smooth((share - 0.86) / 0.14)
end

function ToyHold.Solve(kind: string, pitch: number, sizes: Sizes, kick: number, eye: Vector3?, lean: CFrame?, load: number?, aim: number?): Held
	local way = WAYS[kind]
	local length = sizes.High * 2
	pitch = math.clamp(pitch, -ToyHold.MOST, ToyHold.MOST)
	local left = way.Left
	if load then
		local rocket, off = ToyHold.Loading(load)
		left = left:Lerp((rocket or HIP) * left, off)
		pitch += off * rad(9)
	end
	if eye then
		local view = CFrame.new(eye) * CFrame.Angles(pitch, 0, 0)
		local at = if way.Glass then way.Eye:Lerp(V(0, 0, -RELIEF) - way.Glass, Smooth(aim or 0)) else way.Eye
		local toy = view * CFrame.new(at + V(0, 0, kick * 0.45)) * CFrame.Angles(kick * rad(6), 0, 0)
		return { Toy = toy, Twist = CFrame.identity, Right = Arm(view * EYE_RIGHT, toy * way.Right, length), Left = Arm(view * EYE_LEFT, toy * (left - V(0, 0.28, 0)), length) }
	end
	local twist = CFrame.Angles(0, -way.Twist, 0)
	local at = V(way.At.X * (0.7 + 0.3 * sizes.Wide), way.At.Y * sizes.High, way.At.Z)

	local toy = CFrame.new(at + V(0, 0, kick * 0.3)) * (if lean then lean.Rotation:Inverse() else CFrame.identity) * CFrame.Angles(pitch + kick * rad(7), 0, 0) * CFrame.new(-way.Pivot)
	toy = twist:Inverse() * toy
	local slid = left + V(0, 0, 0.5 * math.max(pitch, 0) / ToyHold.MOST)
	local out = sizes.Wide + sizes.Arm / 2
	local up = sizes.High * 0.5 - ELBOW
	return {
		Toy = toy, Twist = twist,
		Right = Arm(V(out, up, 0), toy * way.Right, length),
		Left = Arm(V(-out, up, 0), toy * slid, length),
	}
end



local aimed = 0
function ToyHold.Aim(character: Model?, tool: Tool?, firstPerson: boolean, dt: number): number
	local ShoulderSwap, PlayerSettings = require(script.Parent.ShoulderSwap), require(ReplicatedStorage.PlayerSettings) :: any
	local way = tool and WAYS[tool:GetAttribute("Toy") or ""]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and tool and way and way.Glass and firstPerson and ShoulderSwap.Aims(tool)) or character:GetAttribute("Downed") or not humanoid or humanoid.Health <= 0 then
		if aimed > 0 and character then character:SetAttribute("GunADS", nil) end
		aimed = 0
		return 0
	end
	local wants = PlayerSettings.Held("Aim") and not character:GetAttribute("Sprinting")
	local was = aimed
	aimed = if wants then math.min(aimed + dt / AIMS, 1) else aimed * math.exp(-LOWERS * dt)
	if aimed < 0.01 and not wants then aimed = 0 end

	if (aimed > 0) ~= (was > 0) then character:SetAttribute("GunADS", if aimed > 0 then true else nil) end
	return Smooth(aimed)
end

type State = { Tool: Instance, Pitch: number, Fade: number, Kick: number, Loads: number?, Takes: number, Grip: JointInstance?, Rest: CFrame? }
local states: { [Model]: State } = {}
local OFF = { "Downed", "CarriedBy", "Carrying", "HandsUp", "OnFire", "Bandaging" }

local function PartIn(joint: Motor6D): CFrame return joint.C0 * joint.Transform * joint.C1:Inverse() end
local function Put(joint: Motor6D, part: CFrame, weight: number)
	joint.Transform = joint.Transform:Lerp(joint.C0:Inverse() * part * joint.C1, weight)
end
local function LetGo(character: Model, state: State)
	if state.Grip and state.Rest and state.Grip.Parent then state.Grip.C0 = state.Rest end
	states[character] = nil

	local torso = character:FindFirstChild("Torso")
	for _, name in { "Right Shoulder", "Left Shoulder" } do
		local joint = torso and torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then joint.Transform = CFrame.identity end
	end
end

local function Holding(character: Model): (Tool?, string?)
	local tool = character:FindFirstChildOfClass("Tool")
	local kind = tool and tool:GetAttribute("Toy")
	if not tool or type(kind) ~= "string" or not WAYS[kind] then return nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or humanoid.PlatformStand then return nil, nil end
	for _, name in OFF do
		if character:GetAttribute(name) then return nil, nil end
	end
	return tool, kind
end


function ToyHold.Pose(character: Model, dt: number, head: { Pitch: number }?, aim: (Model) -> Vector3)
	local tool, kind = Holding(character)
	local state = states[character]
	if state and state.Tool ~= tool then
		LetGo(character, state)
		state = nil :: any
	end
	if not tool or not kind then return end
	local torso, root = character:FindFirstChild("Torso") :: BasePart?, character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local arm, handle = character:FindFirstChild("Right Arm") :: BasePart?, tool:FindFirstChild("Handle")
	if not torso or not root or not arm or not handle then return end
	if not state then
		state = { Tool = tool, Pitch = 0, Fade = 0, Kick = 0, Takes = 1 } :: State
		states[character] = state
	end

	local want, eye = if head then head.Pitch else 0, nil :: Vector3?
	local mine = character == Players.LocalPlayer.Character
	if mine and require(ReplicatedStorage.Client.IsFirstPerson)(character) then
		want = math.asin(math.clamp(workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1))
		state.Pitch = want
		eye = V(0, torso.Size.Y * 0.75, 0) + (character:FindFirstChildOfClass("Humanoid") :: Humanoid).CameraOffset
	elseif mine then
		local off = aim(character) - (root.CFrame * V(1, 1.2, 0))
		if off.Magnitude > 3 then want = math.atan2(off.Y, V(off.X, 0, off.Z).Magnitude) end
	end
	if not eye and character:GetAttribute("Sprinting") then want = CARRY end
	state.Pitch += (want - state.Pitch) * (1 - math.exp(-14 * dt))
	state.Fade = math.min(state.Fade + dt / 0.2, 1)
	state.Kick = math.max(state.Kick - dt / KICKS, 0)

	local load = if state.Loads then (os.clock() - state.Loads) / state.Takes else nil
	if load and load >= 1 then load, state.Loads = nil, nil end

	local waist = root:FindFirstChild("RootJoint")
	local chest = if waist and waist:IsA("Motor6D") then PartIn(waist) else CFrame.identity
	local held = ToyHold.Solve(kind, state.Pitch, { Wide = torso.Size.X / 2, High = torso.Size.Y / 2, Arm = arm.Size.X }, state.Kick * state.Kick, eye, chest, load, if eye then aimed else 0)
	if eye then
		held.Toy, held.Right, held.Left = chest:Inverse() * held.Toy, chest:Inverse() * held.Right, chest:Inverse() * held.Left
	end
	local weight = state.Fade * state.Fade * (3 - 2 * state.Fade)
	if waist and waist:IsA("Motor6D") then
		local twist = CFrame.identity:Lerp(held.Twist, weight)
		Put(waist, PartIn(waist) * twist, 1)
		for _, name in { "Right Hip", "Left Hip" } do
			local hip = torso:FindFirstChild(name)
			if hip and hip:IsA("Motor6D") then Put(hip, twist:Inverse() * PartIn(hip), 1) end
		end
	end
	local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
	if not right or not left or not right:IsA("Motor6D") or not left:IsA("Motor6D") then return end
	Put(right, held.Right, weight)
	Put(left, held.Left, weight)
	local grip = require(ReplicatedStorage.Client.HeldGrip)(arm)
	if not grip or grip.Part1 ~= handle then return end
	if state.Grip ~= grip then state.Grip, state.Rest = grip, grip.C0 end
	grip.C0 = (state.Rest :: CFrame):Lerp(held.Right:Inverse() * held.Toy * grip.C1, weight)
end


function ToyHold.Kick(character: Model?, takes: number)
	local state = character and states[character]
	if state then state.Kick, state.Loads, state.Takes = 1, os.clock(), takes end
end


function ToyHold.Jolt(character: Model?, much: number)
	local state = character and states[character]
	if state then state.Kick = math.max(state.Kick, much) end
end

function ToyHold.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return ToyHold
