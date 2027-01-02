--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EatPose = require(ReplicatedStorage.Client.EatPose)
local HeldGrip = require(ReplicatedStorage.Client.HeldGrip)

local DRINK = { 9114171955, 9114172114, 9114171960 }
local CRUNCH, CHEW = { 9113138343 }, { 9113138268 }

local SOUNDS = { Burger = { 16647579 }, Pizza = { 22593942 }, ["Bloxy Cola"] = { 10722059 }, Chips = { 9114225109 }, Apple = CRUNCH, Salad = CRUNCH, Soda = DRINK, Smoothie = DRINK } :: { [string]: { number } }

type State = { On: boolean, Fade: number, Time: number, Bites: number, Food: string, Size: Vector3, Sound: Sound?, Grip: JointInstance?, Rest: CFrame? }
local Eating = {}
local states: { [Model]: State } = {}

local function Held(character: Model): (BasePart?, string)
	local tool = character:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	if not tool or not handle or not handle:IsA("BasePart") or not EatPose.Ways[tool.Name] then return nil, "" end
	return handle, tool.Name
end


local function Hear(character: Model, state: State)
	local list = SOUNDS[state.Food] or CHEW
	if state.Sound and list ~= DRINK then return end
	if state.Sound then state.Sound:Destroy() end
	local sound = Instance.new("Sound")
	sound.Name, sound.Volume, sound.RollOffMinDistance, sound.RollOffMaxDistance = "Eating", 0.6, 4, 35
	sound.SoundId = "rbxassetid://" .. list[math.random(#list)]
	sound.Parent = character:FindFirstChild("Head")
	sound:Play()
	state.Sound = sound
end

local function Set(joint: Instance?, part: CFrame, size: number, weight: number)
	if not joint or not joint:IsA("Motor6D") then return end
	local posed = joint.C0:Inverse() * (part.Rotation + part.Position * size) * joint.C1
	joint.Transform = joint.Transform:Lerp(posed, weight)
end

local function LetGo(state: State)
	if state.Grip and state.Rest and state.Grip.Parent then state.Grip.C0 = state.Rest end
	state.Grip, state.Rest = nil, nil
end

local function Over(character: Model, state: State)
	LetGo(state)
	if state.Sound then state.Sound:Destroy() end
	states[character] = nil

	local torso = character:FindFirstChild("Torso")
	local shoulder = torso and torso:FindFirstChild("Right Shoulder")
	if shoulder and shoulder:IsA("Motor6D") then shoulder.Transform = CFrame.identity end
end

function Eating.Pose(character: Model, dt: number)
	local state = states[character]
	local eating = character:GetAttribute("Eating") == true
	if not eating and not state then return end
	local handle, food = Held(character)
	eating = eating and handle ~= nil
	if handle and eating and not (state and state.On) then
		if state and state.Sound then state.Sound:Destroy() end
		local fade = if state then state.Fade else 0
		if state then LetGo(state) end
		state = { On = true, Fade = fade, Time = fade * EatPose.RAISE, Bites = 0, Food = food, Size = handle.Size } :: State
		states[character] = state
	end
	if not state then return end
	state.On = eating

	if not handle and character:FindFirstChildOfClass("Tool") then
		Over(character, state)
		return
	end

	state.Fade = math.clamp(state.Fade + (if eating then dt else -dt) / EatPose.RAISE, 0, 1)
	if state.Fade <= 0 then
		Over(character, state)
		return
	end
	if eating then state.Time += dt end
	local done = math.clamp((state.Time - EatPose.RAISE) / (EatPose.TIME - EatPose.RAISE), 0, 1)
	if eating and state.Fade >= 1 and done * EatPose.BITES >= state.Bites and state.Bites < EatPose.BITES then
		state.Bites += 1
		Hear(character, state)
	end

	local torso, arm = character:FindFirstChild("Torso") :: BasePart?, character:FindFirstChild("Right Arm")
	if not torso or not arm then return end
	local size = torso.Size.Y / 2
	local pose = EatPose.Pose(state.Food, state.Size / size, done)
	local weight = state.Fade * state.Fade * (3 - 2 * state.Fade)
	Set(torso:FindFirstChild("Right Shoulder"), pose.Arm, size, weight)
	Set(torso:FindFirstChild("Neck"), pose.Head, size, weight)
	local grip = HeldGrip(arm)
	if not handle or not grip or grip.Part1 ~= handle then return end
	if state.Grip ~= grip then
		LetGo(state)
		state.Grip, state.Rest = grip, grip.C0
	end
	local held = pose.Arm:Inverse() * pose.Food
	grip.C0 = (state.Rest :: CFrame):Lerp((held.Rotation + held.Position * size) * grip.C1, weight)
end

function Eating.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return Eating
