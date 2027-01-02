--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BandagePose = require(ReplicatedStorage.Client.BandagePose)
local HeavyArmour = require(ReplicatedStorage.HeavyArmour)
local HeldGrip = require(ReplicatedStorage.Client.HeldGrip)
local IsFirstPerson = require(ReplicatedStorage.Client.IsFirstPerson)

local WRAPPING = 131079594340516
local BLEND = 0.18
local WALKING = 2
local WALK_TURN = 0.65
local OWN_EYES = Vector3.new(0, -0.45, -0.75)
local GAUZE, UNDER = Color3.fromRGB(238, 234, 225), Color3.fromRGB(212, 206, 194)
local PIECES = BandagePose.BANDS * BandagePose.SIDES

local PLATED = 0.71

type State = {
	Weight: number, Still: number, Done: number, Turn: number, Started: boolean,
	Wrap: Folder?, Arm: number?, Bands: { BasePart }, Strip: BasePart?, Sound: Sound?,
	Grip: JointInstance?, Rest: CFrame?, Sizes: { [BasePart]: Vector3 },
}
local BandageAct = {}
local states: { [Model]: State } = {}

local function Gauze(name: string, size: Vector3, color: Color3, to: BasePart, at: CFrame, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name, part.Size, part.Color, part.Material = name, size, color, Enum.Material.Fabric
	part.CanCollide, part.CanQuery, part.CanTouch, part.Massless, part.CastShadow = false, false, false, true, false
	local hold = Instance.new("Weld")
	hold.Name, hold.Part0, hold.Part1, hold.C0 = "Hold", to, part, at
	part.CFrame = to.CFrame * at
	hold.Parent = part
	part.Parent = parent
	return part
end

local function Thick(character: Model): number? return if character:FindFirstChild("Armour Left Arm") then PLATED else nil end

local function Wrapped(character: Model, state: State, count: number)
	local arm = character:FindFirstChild("Left Arm") :: BasePart?
	if not arm then return end
	local folder = state.Wrap
	if not folder or folder.Parent ~= character then
		folder = Instance.new("Folder")
		;(folder :: Folder).Name = "BandageWrap"
		;(folder :: Folder).Parent = character
		state.Wrap, state.Bands, state.Strip = folder, {}, nil
	end
	local thick = Thick(character)
	while #state.Bands > (if thick == state.Arm then count else 0) do (table.remove(state.Bands) :: BasePart):Destroy() end
	state.Arm = thick
	for n = #state.Bands + 1, math.min(count, PIECES) do
		local at, size = BandagePose.Piece(n, thick)
		local wide, tall = arm.Size.X, arm.Size.Y / 2
		local spot = CFrame.new(at.Position * Vector3.new(wide, tall, wide)) * at.Rotation
		table.insert(state.Bands, Gauze("Gauze", Vector3.new(size.X * wide, size.Y * tall, size.Z), if (n - 1) // BandagePose.SIDES % 2 == 0 then GAUZE else UNDER, arm, spot, folder :: Folder))
	end
end

local function LetGo(state: State)
	if state.Grip and state.Rest and state.Grip.Parent then state.Grip.C0 = state.Rest end
	state.Grip, state.Rest = nil, nil
	for part, size in state.Sizes do part.Size = size end
	table.clear(state.Sizes)
	if state.Strip then state.Strip:Destroy() state.Strip = nil end
	if state.Sound then state.Sound:Destroy() state.Sound = nil end
end

local function Set(joint: Instance?, part: CFrame, size: number, weight: number)
	if not joint or not joint:IsA("Motor6D") then return end
	local posed = joint.C0:Inverse() * (part.Rotation + part.Position * size) * joint.C1
	joint.Transform = joint.Transform:Lerp(posed, weight)
end

local function Turned(character: Model, torso: BasePart, turn: number, still: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local joint = root and root:FindFirstChild("RootJoint")
	if not joint or not joint:IsA("Motor6D") then return end
	local body = joint.C0 * joint.Transform * joint.C1:Inverse()
	joint.Transform = joint.C0:Inverse() * CFrame.Angles(0, turn, 0) * body * joint.C1
	local legs = CFrame.Angles(0, -turn * (1 - still), 0)
	for _, name in { "Left Hip", "Right Hip" } do
		local hip = torso:FindFirstChild(name)
		if hip and hip:IsA("Motor6D") then hip.Transform = hip.C0:Inverse() * legs * hip.C0 * hip.Transform end
	end
end


local function Roll(character: Model, state: State, pose: BandagePose.Pose, size: number, weight: number)
	local arm = character:FindFirstChild("Right Arm")
	local tool = character:FindFirstChild("Bandage")
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	local grip = arm and HeldGrip(arm)
	if not grip or not handle or grip.Part1 ~= handle then return end
	if state.Grip ~= grip then
		LetGo(state)
		state.Grip, state.Rest = grip, grip.C0
	end
	local right = pose.Right.Rotation + pose.Right.Position * size
	local roll = pose.Roll.Rotation + pose.Roll.Position * size
	grip.C0 = (state.Rest :: CFrame):Lerp(right:Inverse() * roll * grip.C1, weight)
	for _, part in { handle, (tool :: Instance):FindFirstChild("Core"), (tool :: Instance):FindFirstChild("Tail") } :: { any } do
		if not state.Sizes[part] then state.Sizes[part] = part.Size end
		local full, across = state.Sizes[part], pose.Across * size
		local to = if part.Name == "Handle" then Vector3.new(BandagePose.Wide, across, across)
			elseif part.Name == "Core" then Vector3.new(BandagePose.Wide + 0.04, 0.16, 0.16)
			else Vector3.one * 0.05
		part.Size = full:Lerp(to, weight)
	end
end

local function Strip(torso: BasePart, state: State, pose: BandagePose.Pose, size: number, shift: Vector3)
	local line = pose.Strip
	local folder = state.Wrap
	if not line or not folder or state.Weight < 1 then
		if state.Strip then state.Strip:Destroy() state.Strip = nil end
		return
	end
	local from, to, along = line.From * size, line.To * size, pose.Roll.RightVector
	local way = to - from
	local at = CFrame.fromMatrix((from + to) / 2 + shift, along, along:Cross(way).Unit)
	if not state.Strip then state.Strip = Gauze("Strip", Vector3.one * 0.05, GAUZE, torso, at, folder) end
	local strip = state.Strip :: BasePart
	strip.Size = Vector3.new(BandagePose.Strip * size, 0.035, way.Magnitude)
	;(strip:FindFirstChild("Hold") :: Weld).C0 = at
end

function BandageAct.Pose(character: Model, dt: number)
	local ends, worn = character:GetAttribute("Bandaging"), character:GetAttribute("Bandaged")
	local state = states[character]
	if not state then
		if not ends and not worn then return end
		state = { Weight = 0, Still = 1, Done = 0, Turn = 0, Started = false, Bands = {}, Sizes = {} } :: State
		states[character] = state
	end
	local now = workspace:GetServerTimeNow()
	local on = type(ends) == "number"
	local wearing = type(worn) == "number" and now < worn
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if not torso then return end
	if on then
		local takes = BandagePose.TIME * HeavyArmour.Scale(character, "HEAL")
		state.Done = math.clamp(1 - ((ends :: number) - now) / takes, 0, 1)
		if not state.Started then
			state.Started = true
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and state.Weight <= 0 then state.Turn = BandagePose.Turn(root.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)) end
			local sound = Instance.new("Sound")
			sound.Name, sound.SoundId, sound.Volume = "Wrapping", "rbxassetid://" .. WRAPPING, 1.8
			sound.RollOffMinDistance, sound.RollOffMaxDistance = 5, 40
			sound.Parent = torso
			sound:Play()
			state.Sound = sound
		end
	else
		state.Started = false
	end
	state.Weight = math.clamp(state.Weight + (if on then dt else -dt) / BLEND, 0, 1)
	Wrapped(character, state, if on then BandagePose.At(state.Done).Pieces elseif wearing then PIECES else 0)

	if state.Weight <= 0 then
		if state.Grip or state.Sound then
			LetGo(state)

			for _, name in { "Right Shoulder", "Left Shoulder" } do
				local shoulder = torso:FindFirstChild(name)
				if shoulder and shoulder:IsA("Motor6D") then shoulder.Transform = CFrame.identity end
			end
		end
		if not on and not wearing then
			if state.Wrap then state.Wrap:Destroy() end
			states[character] = nil
		end
		return
	end
	if not on and state.Sound then state.Sound:Destroy() state.Sound = nil end

	local pose = BandagePose.At(state.Done, Thick(character))
	local weight = state.Weight * state.Weight * (3 - 2 * state.Weight)
	local size = torso.Size.Y / 2
	local speed = (torso.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	state.Still = math.clamp(state.Still + (if speed < WALKING then dt else -dt) / 0.25, 0, 1)
	local sitting = character:FindFirstChildOfClass("Humanoid")
	local own = character == Players.LocalPlayer.Character and IsFirstPerson(character)
	local shift = if own then OWN_EYES else Vector3.zero
	if not (sitting and sitting.SeatPart) and not own then
		Turned(character, torso, state.Turn * weight * (WALK_TURN + (1 - WALK_TURN) * state.Still), state.Still)
	end
	Set(torso:FindFirstChild("Left Shoulder"), pose.Left + shift / size, size, weight)
	Set(torso:FindFirstChild("Right Shoulder"), pose.Right + shift / size, size, weight)
	Set(torso:FindFirstChild("Neck"), pose.Head, size, weight)
	Roll(character, state, pose, size, weight)
	Strip(torso, state, pose, size, shift)
end

function BandageAct.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return BandageAct
