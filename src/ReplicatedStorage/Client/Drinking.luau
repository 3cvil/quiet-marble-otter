--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeldGrip = require(ReplicatedStorage.Client.HeldGrip)
local MilkPose = require(ReplicatedStorage.Client.MilkPose)

local SWALLOWS = { 9114171955, 9114172114, 9114171960 }
local EASE = 4

type State = { Fade: number, Full: number, Sips: number, Gulp: number, Tip: number, Tool: Instance?, Grip: JointInstance?, Rest: CFrame? }
local Drinking = {}
local states: { [Model]: State } = {}

local function Swallow(bottle: BasePart)
	local sound = bottle:FindFirstChild("Swallow") :: Sound?
	if not sound then
		sound = Instance.new("Sound")
		local new = sound :: Sound
		new.Name, new.Volume, new.RollOffMinDistance, new.RollOffMaxDistance = "Swallow", 0.6, 4, 35
		new.Parent = bottle
	end
	local play = sound :: Sound
	play.SoundId = "rbxassetid://" .. SWALLOWS[math.random(#SWALLOWS)]
	play:Play()
end

local function Level(tool: Instance, bottle: BasePart, full: number, tip: number)
	for name, box in MilkPose.Milk(full, tip) do
		local milk = tool:FindFirstChild(name) :: BasePart?
		local weld = milk and milk:FindFirstChild("Hold") :: Weld?
		if not milk or not weld then continue end
		local gone = box.Size.Y == 0
		milk.Transparency = if gone then 1 else 0
		if not gone then
			milk.Size = box.Size
			weld.C0 = CFrame.new(box.At)
		end
	end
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

function Drinking.Pose(character: Model, dt: number)
	local tool = character:FindFirstChild("Milk")
	local state = states[character]
	if not tool then
		if state then
			LetGo(state)
			states[character] = nil
		end
		return
	end
	local bottle = tool:FindFirstChild("Handle") :: BasePart?
	if not bottle then return end
	local sips = tool:GetAttribute("Sips")
	if type(sips) ~= "number" then sips = MilkPose.SIPS end
	local want = math.clamp((sips :: number) / MilkPose.SIPS, 0, 1)
	if not state or state.Tool ~= tool then
		if state then LetGo(state) end
		state = { Fade = 0, Full = want, Sips = sips :: number, Gulp = 0, Tip = 0, Tool = tool } :: State
		states[character] = state
		Level(tool, bottle, want, 0)
	end
	if (sips :: number) < state.Sips then
		Swallow(bottle)
		state.Gulp = 1
	end
	state.Sips = sips :: number

	local drinking = character:GetAttribute("Drinking") == true
	state.Fade = math.clamp(state.Fade + (if drinking then dt else -dt) / MilkPose.RAISE, 0, 1)
	state.Gulp = math.max(state.Gulp - dt * 2.5, 0)
	local weight = state.Fade * state.Fade * (3 - 2 * state.Fade)
	local full = state.Full + (want - state.Full) * math.min(dt * EASE, 1)
	if math.abs(full - want) < 0.003 then full = want end
	if full ~= state.Full or weight ~= state.Tip then
		state.Full, state.Tip = full, weight
		Level(tool, bottle, full, weight)
	end
	if state.Fade <= 0 then
		if state.Grip then
			LetGo(state)

			local torso = character:FindFirstChild("Torso")
			local shoulder = torso and torso:FindFirstChild("Right Shoulder")
			if shoulder and shoulder:IsA("Motor6D") then shoulder.Transform = CFrame.identity end
		end
		return
	end

	local torso, arm = character:FindFirstChild("Torso") :: BasePart?, character:FindFirstChild("Right Arm")
	if not torso or not arm then return end
	local pose = MilkPose.Drink(full, math.sin(state.Gulp * math.pi))
	local size = torso.Size.Y / 2
	Set(torso:FindFirstChild("Right Shoulder"), pose.Arm, size, weight)
	Set(torso:FindFirstChild("Neck"), pose.Head, size, weight)
	local grip = HeldGrip(arm)
	if not grip or grip.Part1 ~= bottle then return end
	if state.Grip ~= grip then
		LetGo(state)
		state.Grip, state.Rest = grip, grip.C0
	end
	grip.C0 = (state.Rest :: CFrame):Lerp(pose.Arm:Inverse() * pose.Bottle * grip.C1, weight)
end

function Drinking.Cleanup()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end

return Drinking
