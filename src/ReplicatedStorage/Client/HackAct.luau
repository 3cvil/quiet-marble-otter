--!strict





local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Breakables = require(ReplicatedStorage.Breakables)
local HackPose = require(ReplicatedStorage.Client.HackPose)
local HeldGrip = require(ReplicatedStorage.Client.HeldGrip)
local Sparks = require(ReplicatedStorage.Client.Sparks)

local DEVICE = "Hacking Device"
local CLICK = "rbxassetid://376178316"
local AMBER, RED, BLUE = Color3.fromRGB(255, 170, 40), Color3.fromRGB(230, 50, 40), Color3.fromRGB(70, 150, 255)
local WELCOME, READING, FAILED = "WELCOME\nINSERT CARD", "READING CARD", "CARD ERROR"
local TOOL_LATE = 0.6
local RIBBON = { { Width = 0.11, Color = Color3.fromRGB(120, 122, 128), Z = 0 }, { Width = 0.02, Color = Color3.fromRGB(170, 40, 36), Z = 0.02 } }

type State = {
	At: number, On: ObjectValue, Target: Model?, Context: HackPose.Context, Status: any,
	Tool: Tool?, Frame: CFrame, Port: Attachment?, Docked: BasePart?,
	Grip: JointInstance?, Rest: CFrame?, Last: { [Motor6D]: CFrame },
	Card: BasePart?, CardFrame: CFrame, Tail: Attachment?, Held: CFrame?, Made: { Instance },
	ReachedFrom: CFrame?, Clicked: boolean, Tapped: boolean, Sparked: boolean, Pulled: boolean, Label: TextLabel?, Lit: { Part: BasePart, Color: Color3 }?,
}
local HackAct = {}
local states: { [Model]: State } = {}
local warned = false

local function Play(at: Instance, id: string, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Volume, sound.PlaybackSpeed = "HackSound", id, volume, speed
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 4, 35
	sound.Parent = at
	sound:Play()
	task.delay(2, sound.Destroy, sound)
end

local function Motor(parent: Instance?, name: string): Motor6D?
	local joint = parent and parent:FindFirstChild(name)
	return if joint and joint:IsA("Motor6D") then joint else nil
end
local function Posed(joint: Motor6D): CFrame return joint.C0 * joint.Transform * joint.C1:Inverse() end



local function Set(state: State, joint: Motor6D?, part: CFrame, weight: number)
	if not joint then return end
	local from = if state.Last[joint] == joint.Transform then CFrame.identity else joint.Transform
	joint.Transform = from:Lerp(joint.C0:Inverse() * part * joint.C1, weight)
	state.Last[joint] = joint.Transform
end



local function DropTool(state: State)
	if state.Grip and state.Rest and state.Grip.Parent then state.Grip.C0 = state.Rest end
	if state.Docked then state.Docked.LocalTransparencyModifier = 0 end
	state.Grip, state.Rest, state.Tool, state.Docked, state.Port = nil, nil, nil, nil, nil
end

local FLAT = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)

local function TakeTool(state: State, tool: Tool, handle: BasePart)
	state.Tool = tool
	local frame, port, docked = handle:FindFirstChild("Device"), handle:FindFirstChild("Port"), tool:FindFirstChild("Card")
	state.Frame = if frame and frame:IsA("Attachment") then frame.CFrame else FLAT
	local hold = docked and docked:FindFirstChild("Card")
	if port and port:IsA("Attachment") and docked and docked:IsA("BasePart") and hold and hold:IsA("Attachment") then
		state.Port, state.Docked, state.CardFrame = port, docked, hold.CFrame
	elseif not warned then
		warned = true
		warn("[HackAct] the Hacking Device has no Card to plug in: run tools/studio/hacking_device.luau")
	end
end



local function PutCardAway(state: State)
	if state.Docked then state.Docked.LocalTransparencyModifier = 0 end
	for _, thing in state.Made do thing:Destroy() end
	table.clear(state.Made)
	state.Card, state.Tail = nil, nil
end

local function TakeCardOut(state: State)
	local docked, port = state.Docked, state.Port
	if not docked or not port then return end
	local card = docked:Clone()
	for _, thing in card:GetDescendants() do
		if thing:IsA("JointInstance") or thing:IsA("WeldConstraint") then thing:Destroy() end
	end
	card.Name, card.Anchored, card.CanCollide, card.CanTouch, card.CanQuery, card.LocalTransparencyModifier = "HackCard", true, false, false, false, 0
	local tail = Instance.new("Attachment")
	tail.Name = "Tail"
	tail.Parent = card
	for _, look in RIBBON do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = port, tail
		beam.Width0, beam.Width1, beam.Color, beam.ZOffset = look.Width, look.Width, ColorSequence.new(look.Color), look.Z
		beam.Transparency, beam.LightInfluence, beam.LightEmission = NumberSequence.new(0), 1, 0
		beam.FaceCamera, beam.Segments = true, 14
		beam.Parent = card
	end
	card.Parent = workspace:FindFirstChild("Temp") or workspace
	table.insert(state.Made, card)
	state.Card, state.Tail = card, tail
	docked.LocalTransparencyModifier = 1
end

local function PlaceCard(state: State, at: CFrame)
	local card, tail, port = state.Card, state.Tail, state.Port
	if not card or not tail or not port then return end
	card.CFrame = at * state.CardFrame:Inverse()

	local out, droop = at * CFrame.new(0, 0, HackPose.CARD.Z / 2), 0
	local from = port.WorldPosition
	local far = (out.Position - from).Magnitude
	droop = 0.2 + far * 0.4
	local way = (at.ZVector - Vector3.yAxis * 0.3).Unit
	tail.WorldCFrame = CFrame.lookAlong(out.Position, way) * CFrame.Angles(0, -math.pi / 2, 0)
	for _, beam in card:GetChildren() do
		if beam:IsA("Beam") and math.abs(beam.CurveSize1 - droop) > 0.01 then beam.CurveSize0, beam.CurveSize1 = droop * 0.8, droop end
	end
end




local function Slot(target: Model?): (CFrame?, BasePart?)
	local part = target and target:FindFirstChild("CardSlot")
	local body = target and target.PrimaryPart
	if not part or not part:IsA("BasePart") or not body then return nil, nil end
	local out = part.CFrame.ZVector
	local front = if out:Dot(part.Position - body.Position) >= 0 then part.CFrame else part.CFrame * CFrame.Angles(0, math.pi, 0)
	return front * CFrame.new(0, 0, part.Size.Z / 2), part
end

local function Relight(state: State)
	if state.Lit and state.Lit.Part.Parent then state.Lit.Part.Color = state.Lit.Color end
	state.Lit = nil

	local label = state.Label
	if label and (label.Text == READING or label.Text == FAILED) then label.Text = WELCOME end
	state.Label = nil
end

local function Light(state: State, part: BasePart, colour: Color3)
	if not state.Lit then state.Lit = { Part = part, Color = part.Color } end
	if part.Color ~= colour then part.Color = colour end
end

local function Say(state: State, text: string)
	local label = state.Label
	if not label then
		local screen = state.Target and state.Target:FindFirstChild("Screen")
		local found = screen and screen:FindFirstChild("Text", true)
		if not found or not found:IsA("TextLabel") or found.Text ~= WELCOME then return end
		label = found
		state.Label = found
	end
	if label and label.Text ~= text and (label.Text == WELCOME or label.Text == READING) then label.Text = text end
end

local function Spark(at: BasePart)
	Sparks.Short(at.CFrame * CFrame.new(0, 0, -at.Size.Z / 2), 9, 0.22, 0.16)
	Play(at, Breakables.Sounds.Spark, 0.25, 1.5)
end



local LEGS = { "Left Hip", "Right Hip" }
local JOINTS = { "Neck", "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip" }


local function LetGo(character: Model, state: State)
	PutCardAway(state)
	DropTool(state)
	Relight(state)
	states[character] = nil
	local torso, root = character:FindFirstChild("Torso"), character:FindFirstChild("HumanoidRootPart")
	local joints = { Motor(root, "RootJoint") }
	for _, name in JOINTS do table.insert(joints, Motor(torso, name)) end
	for _, joint in joints do
		if state.Last[joint] == joint.Transform then joint.Transform = CFrame.identity end
	end
end

local function Broken(state: State): boolean
	local status = state.Target and state.Target:GetAttribute("Status")
	return status ~= state.Status and status == "Wrecked"
end

function HackAct.Pose(character: Model)
	local at, state = character:GetAttribute("HackAt"), states[character]
	if type(at) ~= "number" then
		if state then LetGo(character, state) end
		return
	end
	local torso, root = character:FindFirstChild("Torso") :: BasePart?, character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local arm, humanoid = character:FindFirstChild("Right Arm"), character:FindFirstChildOfClass("Humanoid")
	local on = character:FindFirstChild("HackOn")
	if not torso or not root or not arm or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") or character:GetAttribute("CarriedBy") then
		if state then LetGo(character, state) end
		return
	end
	local t = workspace:GetServerTimeNow() - at
	if state and state.At ~= at then
		LetGo(character, state)
		state = nil :: any
	end
	if not state then
		if not on or not on:IsA("ObjectValue") or t < 0 then return end
		local size = torso.Size.Y / 2
		state = {
			At = at, On = on, Target = on.Value :: Model?, Status = nil,
			Context = { Body = { Size = size, Wide = torso.Size.X / torso.Size.Y }, Plan = HackPose.Plan(at * 7 + root.Size.X) },
			Frame = FLAT, CardFrame = CFrame.identity, Last = {}, Made = {},
			Clicked = t > HackPose.CLICK + 0.3, Tapped = false, Sparked = false, Pulled = false,
		} :: State
		states[character] = state
	end
	local context = state.Context
	if not state.Target then state.Target = state.On.Value :: Model? end
	local target = state.Target
	if target and state.Status == nil then state.Status = target:GetAttribute("Status") or false end


	local tool = character:FindFirstChildOfClass("Tool")
	if state.Tool and tool ~= state.Tool then
		LetGo(character, state)
		states[character] = state
		context.End, context.EndAt = "Off", -math.huge
		return
	end
	if context.EndAt == -math.huge then return end
	if not state.Tool then
		local handle = tool and tool.Name == DEVICE and tool:FindFirstChild("Handle")
		if tool and handle and handle:IsA("BasePart") then
			TakeTool(state, tool, handle)
		elseif t > TOOL_LATE then
			return
		end
	end


	local slot, reader = Slot(target)
	local ends = character:GetAttribute("HackEnd")
	local far = if slot and target and target.PrimaryPart then (root.Position - target.PrimaryPart.Position).Magnitude else 0
	local gone = state.On.Parent ~= nil and (not target or not target.Parent)
	local pulled = state.Held ~= nil and far > HackPose.CABLE

	local rootJoint = Motor(root, "RootJoint")
	local space = CFrame.new(0, if rootJoint and state.Last[rootJoint] ~= rootJoint.Transform then math.min(Posed(rootJoint).Y, 0) else 0, 0)
	local world = root.CFrame * space
	context.Slot = if slot then world:ToObjectSpace(slot) else nil
	local machine = target and target.PrimaryPart
	local function Reach(): HackPose.Reach?
		return if machine and context.Slot then HackPose.Reach(context.Body, context.Slot, world:ToObjectSpace(machine.CFrame), machine.Size / 2) else nil
	end
	if not context.End and (type(ends) == "string" or gone or Broken(state)) then
		local how = if type(ends) == "string" and HackPose.ENDS[ends] and not gone then ends else "Off"
		context.CardWasIn = state.Clicked and state.Held ~= nil and not state.Pulled
		if context.CardWasIn and how ~= "Off" and context.Slot then

			context.Reach = Reach()
			if not context.Reach or not context.Reach.Ok or pulled then how = "Off" end
		end
		context.End, context.EndAt, context.CardFrom = how, t, if state.Held then world:ToObjectSpace(state.Held) else nil
	elseif not context.End and context.Slot and state.Docked and t < HackPose.CLICK - 0.3 then

		local seen = state.ReachedFrom
		if not seen or (seen.Position - context.Slot.Position).Magnitude > 0.04 or seen.ZVector:Dot(context.Slot.ZVector) < 0.999 then
			context.Reach, state.ReachedFrom = Reach(), context.Slot
		end
	end
	if not state.Docked then context.Reach = nil end

	local pose = HackPose.At(context, t)
	local weight = pose.Weight
	if context.End and context.EndAt and t > context.EndAt + HackPose.ENDS[context.End] then
		LetGo(character, state)
		states[character] = state
		context.EndAt = -math.huge
		return
	end


	if rootJoint then
		local before = Posed(rootJoint)
		local legs = {}
		for _, name in LEGS do
			local hip = Motor(torso, name)
			if hip then
				if state.Last[hip] == hip.Transform then hip.Transform = CFrame.identity end
				legs[hip] = (if state.Last[rootJoint] == rootJoint.Transform then CFrame.identity else before) * Posed(hip)
			end
		end
		Set(state, rootJoint, space * pose.Chest, weight)
		local chest = Posed(rootJoint)
		for hip, leg in legs do
			hip.Transform = hip.C0:Inverse() * chest:ToObjectSpace(leg) * hip.C1
			state.Last[hip] = hip.Transform
		end
		local neck = Motor(torso, "Neck")
		if neck then
			Set(state, neck, CFrame.new(neck.C0.Position) * (pose.Chest.Rotation:Inverse() * pose.Head) * CFrame.new(-neck.C1.Position), weight)
		end
	end
	Set(state, Motor(torso, "Right Shoulder"), pose.Right, weight)
	Set(state, Motor(torso, "Left Shoulder"), pose.Left, weight * pose.LeftWeight)

	local grip = HeldGrip(arm)
	if state.Tool and grip and grip.Part1 and grip.Part1.Parent == state.Tool then
		if state.Grip ~= grip then state.Grip, state.Rest = grip, grip.C0 end
		local held = pose.Right:Inverse() * pose.Device * state.Frame:Inverse() * grip.C1
		grip.C0 = (state.Rest :: CFrame):Lerp(held, weight)
	end


	local card = pose.Card
	if card and pulled and not context.End and not state.Pulled then
		state.Pulled = true
		if reader then Play(reader, CLICK, 0.3, 1.3) end
	end
	if card and state.Pulled then card = nil end
	if card and state.Docked then
		if not state.Card then
			TakeCardOut(state)
			if t < HackPose.CLICK and state.Docked then Play(state.Docked, CLICK, 0.15, 1.7) end
		end
		state.Held = world * card
		PlaceCard(state, state.Held :: CFrame)
	elseif state.Card then
		PutCardAway(state)
		state.Held = nil
		if context.End == "Won" and state.Docked then Play(state.Docked, CLICK, 0.15, 1.5) end
	end


	if reader and state.Held and not context.End then
		if pose.In then
			if not state.Clicked then
				state.Clicked = true
				Play(reader, CLICK, 0.4, 0.9)
			end
			Say(state, READING)
			Light(state, reader, if t < HackPose.OPEN + 0.2 and math.floor((t - HackPose.CLICK) * 14) % 2 == 1 then BLUE else AMBER)
		end
	elseif reader and context.End == "Lost" and context.CardWasIn and context.EndAt then
		Light(state, reader, RED)
		Say(state, FAILED)
		if not state.Sparked and t - context.EndAt > 0.16 then
			state.Sparked = true
			Spark(reader)
		end
	elseif not context.End or context.End == "Off" or not state.Held then
		Relight(state)
	end


	if pose.Tap > 0.9 and not state.Tapped then
		state.Tapped = true
		local tapped = state.Tool and state.Tool:FindFirstChild("Handle")
		if tapped and character ~= (game:GetService("Players").LocalPlayer :: any).Character
			and (torso.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 40 then Play(tapped, CLICK, 0.07, 2) end
	elseif pose.Tap < 0.4 then
		state.Tapped = false
	end
end


function HackAct.Mine(character: Model): (HackPose.Context?, Model?)
	local state = states[character]
	if not state then return nil, nil end
	return state.Context, state.Target
end
HackAct.Slot = Slot

HackAct.Motor, HackAct.Posed, HackAct.Set, HackAct.Light, HackAct.Relight, HackAct.Play = Motor, Posed, Set, Light, Relight, Play

function HackAct.Cleanup()
	for character, state in states do
		if not character.Parent then LetGo(character, state) end
	end
end

return HackAct
