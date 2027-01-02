

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CarryPose = require(game:GetService("ReplicatedStorage"):WaitForChild("CarryPose"))

local BLEND = 0.12
local LEVEL, MOST = 0.9, math.rad(60)

local fades = {}
local arms = {}

local function SetJoint(joint: Motor6D, partInTorso: CFrame, weight: number)
	local posed = joint.C0:Inverse() * partInTorso * joint.C1
	joint.Transform = if weight >= 1 then posed else joint.Transform:Lerp(posed, weight)
end

local function Pose(character: Model, dt: number)
	local tool = character:FindFirstChildOfClass("Tool")
	local active = tool ~= nil and tool:GetAttribute("TwoHands") == true
	local fade = fades[character]
	if not active and not fade then return end
	local torso = character:FindFirstChild("Torso")
	local right = torso and torso:FindFirstChild("Right Shoulder")
	local left = torso and torso:FindFirstChild("Left Shoulder")
	if not (right and right:IsA("Motor6D") and left and left:IsA("Motor6D")) then return end
	fade = math.clamp((fade or 0) + (if active then dt else -dt) / BLEND, 0, 1)
	if fade <= 0 then

		right.Transform, left.Transform = CFrame.identity, CFrame.identity
		fades[character] = nil
		return
	end
	fades[character] = fade
	local width = tool and tool:GetAttribute("CarryWidth")
	local pair = arms[width or 0]
	if not pair then
		pair = if width then { CarryPose.Arm(1, width), CarryPose.Arm(-1, width) } else { CarryPose.Right, CarryPose.Left }
		arms[width or 0] = pair
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local lean = if root then math.asin(math.clamp(-root.CFrame:VectorToObjectSpace(torso.CFrame.LookVector).Y, -1, 1)) else 0
	local up = CFrame.new(0, 0.5, 0) * CFrame.Angles(math.clamp(lean * LEVEL, 0, MOST), 0, 0) * CFrame.new(0, -0.5, 0)
	SetJoint(right, up * pair[1], fade)
	SetJoint(left, up * pair[2], fade)
end

RunService.PreSimulation:Connect(function(dt)
	for _, player in Players:GetPlayers() do
		if player.Character then Pose(player.Character, dt) end
	end
	for character in fades do
		if not character.Parent then fades[character] = nil end
	end
end)
