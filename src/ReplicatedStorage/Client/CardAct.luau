--!strict




local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HackAct = require(ReplicatedStorage.Client.HackAct)
local HackPose = require(ReplicatedStorage.Client.HackPose)

local V = Vector3.new

local CardAct = {}
CardAct.OPEN = 1.35
CardAct.ENDS = { Out = 0.95, Kept = 0.4, Off = 0.4 } :: { [string]: number }

local GRAB, READY, HOME, FREE = 0.24, 0.7, 1, 1.3
local CLICK = "rbxassetid://376178316"
local AMBER, RED = Color3.fromRGB(255, 170, 40), Color3.fromRGB(230, 50, 40)

local LIE = CFrame.new(0, 0, 0.05) * CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(-1, 0, 0), V(0, 0, 1))
local KEYPAD = V(-0.4, 0.42, -1.5)

type State = {
	At: number, Target: Model?, Reach: HackPose.Reach?, Last: { [Motor6D]: CFrame }, Lit: any, Label: TextLabel?,
	Card: BasePart?, Tool: Tool?, Held: CFrame?, EndAt: number?, End: string?, WasIn: boolean, Clicked: boolean, Pulled: boolean, Over: boolean,
}
local states: { [Model]: State } = {}

local function Between(t: number, from: number, to: number): number
	local u = math.clamp((t - from) / (to - from), 0, 1)
	return u * u * (3 - 2 * u)
end

local function Show(tool: Tool?, shown: boolean)
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not handle then return end
	handle.LocalTransparencyModifier = if shown then 0 else 1
	for _, face in handle:GetChildren() do
		if face:IsA("SurfaceGui") then face.Enabled = shown end
	end
end

local function PutAway(state: State)
	if state.Card then state.Card:Destroy() end
	state.Card = nil
end

local function LetGo(character: Model, state: State)
	PutAway(state)
	Show(state.Tool, true)
	HackAct.Relight(state :: any)
	states[character] = nil
	for joint, was in state.Last do
		if joint.Transform == was then joint.Transform = CFrame.identity end
	end
end

local function TakeOut(state: State)
	local handle = state.Tool and state.Tool:FindFirstChild("Handle") :: BasePart?
	if not handle or state.Card then return end
	local card = handle:Clone()
	for _, thing in card:GetDescendants() do
		if thing:IsA("JointInstance") or thing:IsA("WeldConstraint") then thing:Destroy() elseif thing:IsA("SurfaceGui") then thing.Enabled = true end
	end
	card.Name, card.Anchored, card.CanCollide, card.CanTouch, card.CanQuery, card.LocalTransparencyModifier = "SwipeCard", true, false, false, false, 0
	card.Parent = workspace:FindFirstChild("Temp") or workspace
	state.Card = card
end

function CardAct.Pose(character: Model)
	local at, state = character:GetAttribute("CardAt"), states[character]
	local torso, root = character:FindFirstChild("Torso") :: BasePart?, character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if type(at) ~= "number" or not torso or not root or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") then
		if state then LetGo(character, state) end
		return
	end
	if state and state.At ~= at then
		LetGo(character, state)
		state = nil :: any
	end
	local on = character:FindFirstChild("CardOn")
	if not state then
		if not on or not on:IsA("ObjectValue") then return end
		state = { At = at, Last = {}, WasIn = false, Clicked = false, Pulled = false, Over = false } :: State
		states[character] = state
	end
	if state.Over then return end
	local target = state.Target or (on and on:IsA("ObjectValue") and on.Value :: Model?) or nil
	state.Target = target
	local slot, reader = HackAct.Slot(target)
	local machine = target and target.PrimaryPart
	if not slot or not reader or not machine then return end
	local t = workspace:GetServerTimeNow() - at

	local tool = character:FindFirstChildOfClass("Tool")
	if not state.Tool and tool and tool.Name == "Loaded Card" then state.Tool = tool end
	if state.Tool then Show(state.Tool, false) end


	local world = root.CFrame
	local body: HackPose.Body = { Size = torso.Size.Y / 2, Wide = torso.Size.X / torso.Size.Y }
	local mouth, frame = world:ToObjectSpace(slot), world:ToObjectSpace(machine.CFrame)
	local ends = character:GetAttribute("CardEnd")
	if not state.End and type(ends) == "string" then
		state.End, state.EndAt = if CardAct.ENDS[ends] then ends else "Off", t
		if state.End == "Out" and not state.WasIn then state.End = "Off" end
	end
	if not state.WasIn or state.End == "Out" and t - (state.EndAt :: number) < 0.2 then state.Reach = HackPose.Reach(body, mouth, frame, machine.Size / 2) end
	local reach = state.Reach
	if not reach or reach.Ready[3] == math.huge then
		if state.End then
			LetGo(character, state)
			state.Over, states[character] = true, state
		end
		return
	end
	local since = if state.EndAt then t - state.EndAt else -1


	local pocketHand = V(-1.4 * body.Wide, -0.75, -0.35) * body.Size
	local pocket = CFrame.new(pocketHand) * CFrame.Angles(math.rad(-90), 0, 0) * HackPose.CARD_END:Inverse()
	local ready, home = HackPose.InSlot(mouth, -0.12), HackPose.InSlot(mouth, HackPose.HOME)
	local card: CFrame?, hand, far, into = nil, 0, 0, 0
	if state.End == "Out" then
		far = 1 - Between(since, 0.24, 0.48)
		into = Between(since, 0, 0.2) - Between(since, 0.5, 0.8)
		hand = Between(since, 0, 0.22) - Between(since, 0.78, 0.95)
		card = if since < 0.48 then ready:Lerp(home, far) elseif since < 0.8 then ready:Lerp(pocket, Between(since, 0.48, 0.8)) else nil
	elseif state.End == "Off" then
		hand = 0
	elseif state.End ~= "Kept" then

		local u = math.clamp((t - READY) / (HOME - READY), 0, 1)
		far = 0.82 * Between(u, 0, 0.72) + 0.18 * Between(u, 0.82, 1)
		into = Between(t, GRAB, READY) - Between(t, HOME + 0.04, FREE)
		hand = Between(t, 0, GRAB) - Between(t, HOME + 0.04, FREE)
		if t >= GRAB then card = if t < READY then pocket:Lerp(ready, Between(t, GRAB, READY)) + V(0, 0.18, 0) * math.sin(Between(t, GRAB, READY) * math.pi) else ready:Lerp(home, far) end
		if t >= HOME then state.WasIn = true end
	end


	local keys = if state.End then 1 - Between(since, 0, 0.3) else Between(t, HOME, FREE)
	local weight = Between(t, 0, 0.2) * (if state.End then 1 - Between(since, CardAct.ENDS[state.End] - 0.3, CardAct.ENDS[state.End]) else 1)
	local turn = (reach.Ready[1] + (reach.In[1] - reach.Ready[1]) * far) * into + 6 * keys
	local lean = 3 + (reach.Ready[2] + (reach.In[2] - reach.Ready[2]) * far - 3) * into + 5 * keys + math.sin(t * 1.7) * 0.5
	local chest = HackPose.Chest(body, turn, lean)
	local rootJoint = HackAct.Motor(root, "RootJoint")
	if rootJoint then
		local before = HackAct.Posed(rootJoint)
		local stood = if state.Last[rootJoint] == rootJoint.Transform then CFrame.identity else before
		local legs: { [Motor6D]: CFrame } = {}
		for _, name in { "Left Hip", "Right Hip" } do
			local hip = HackAct.Motor(torso, name)
			if hip then
				if state.Last[hip] == hip.Transform then hip.Transform = CFrame.identity end
				legs[hip] = stood * HackAct.Posed(hip)
			end
		end
		HackAct.Set(state :: any, rootJoint, chest, weight)
		local now = HackAct.Posed(rootJoint)
		for hip, leg in legs do
			hip.Transform = hip.C0:Inverse() * now:ToObjectSpace(leg) * hip.C1
			state.Last[hip] = hip.Transform
		end
		local neck = HackAct.Motor(torso, "Neck")
		if neck then
			local look = math.rad(14 * into - 4 * keys)
			HackAct.Set(state :: any, neck, CFrame.new(neck.C0.Position) * chest.Rotation:Inverse() * CFrame.Angles(0, look, 0) * CFrame.Angles(math.rad(-16), 0, 0) * CFrame.new(-neck.C1.Position), weight)
		end
	end
	local under = V(0, -1, 0.15)
	if hand > 0 then
		local hold = card or pocket
		local arm = HackPose.Arm(body, -1, chest:PointToObjectSpace((hold * HackPose.CARD_END).Position), HackPose.LeftHold(body), chest:VectorToObjectSpace(-hold.UpVector):Lerp(under, 0.35))
		HackAct.Set(state :: any, HackAct.Motor(torso, "Left Shoulder"), arm, weight * hand)
	end

	local n = t * 3
	local tap = math.sin(math.clamp(n % 1 / 0.4, 0, 1) * math.pi) * keys
	local key = KEYPAD + V(math.sin(n // 1 * 2.4) * 0.3, 0.14 - 0.14 * tap, math.cos(n // 1 * 1.7) * 0.16)

	local rest = V(1.55 * body.Wide, -1.3, -0.3) * body.Size
	local spot = rest:Lerp(frame:PointToWorldSpace(key), keys)
	local right = HackPose.Arm(body, 1, chest:PointToObjectSpace(spot), V(0, -1, -0.3 * body.Wide) * body.Size, under)
	HackAct.Set(state :: any, HackAct.Motor(torso, "Right Shoulder"), right, weight)


	if card then
		TakeOut(state)
	elseif state.End or t < GRAB then
		PutAway(state)
	end
	if state.Card and card then state.Card.CFrame = world * card * LIE end
	if state.WasIn and not state.Clicked then
		state.Clicked = true
		HackAct.Play(reader, CLICK, 0.4, 0.9)
	end
	if state.WasIn and state.End ~= "Out" then
		HackAct.Light(state :: any, reader, if state.End == "Kept" then RED else AMBER)
	elseif state.End == "Out" and since > 0.3 then
		HackAct.Relight(state :: any)
		if not state.Pulled then
			state.Pulled = true
			HackAct.Play(reader, CLICK, 0.3, 1.3)
		end
	end
	if state.End and since > CardAct.ENDS[state.End] then
		LetGo(character, state)
		state.Over, states[character] = true, state
	end
end

function CardAct.Cleanup()
	for character, state in states do
		if not character.Parent then LetGo(character, state) end
	end
end

return CardAct
