



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))

local TurretPose = {}

local LEAN = CFrame.new(-0.35, 0, -0.45) * CFrame.Angles(math.rad(-6), 0, 0)
local LEFT_HAND = Vector3.new(-0.2, 0.16, -1.55)

local TRAVERSE, ELEVATE = math.rad(110), math.rad(70)
local EASE = 9
local ON_AIM = 1.5

local posed = {}

local function Wrap(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end


function TurretPose.Clamp(yaw: number, pitch: number): (number, number)
	return Wrap(yaw), math.clamp(pitch, math.rad(GunSpread.DOWN), math.rad(GunSpread.UP))
end



function TurretPose.Aim(character: Model, from: Vector3, aim: Vector3): (Vector3, number)
	local data = posed[character]
	local _, chassis = GunSpread.Mounted(character)
	if not data or not chassis then return aim, 0 end
	local way = chassis.CFrame:VectorToWorldSpace((CFrame.Angles(0, data.Yaw, 0) * CFrame.Angles(data.Pitch, 0, 0)).LookVector)
	local to = aim - from
	local off = math.deg(way:Angle(to))
	if off <= ON_AIM then return aim, off end
	return from + way * math.max(to.Magnitude, 20), off
end

local function Arm(torso: BasePart, name: string, hand: Vector3)
	local joint = torso:FindFirstChild(name .. " Shoulder")
	local arm = joint and joint.Part1
	if not arm then return end
	local root = joint.C0.Position
	local way = (hand - root).Unit
	local x = Vector3.yAxis:Cross(-way).Unit
	local length = arm.Size.Y
	local frame = CFrame.fromMatrix(hand - way * length / 2, x, -way, x:Cross(-way))
	joint.Transform = joint.C0:Inverse() * frame * joint.C1
end

function TurretPose.Pose(character: Model, dt: number, look)
	local tool, chassis = GunSpread.Mounted(character)
	local root, torso = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChild("Torso")
	local joint = root and root:FindFirstChild("RootJoint")
	local turret = tool and tool.Parent
	local yawJoint, pitchJoint = turret and turret:FindFirstChild("Yaw"), turret and turret:FindFirstChild("Pitch")
	if not (chassis and torso and joint and yawJoint and pitchJoint and look) then
		if posed[character] then
			posed[character] = nil
			character:SetAttribute("LeaningOut", nil)
		end
		return
	end
	local data = posed[character]
	if not data then
		data = { Yaw = 0, Pitch = 0 }
		posed[character] = data
	end
	character:SetAttribute("LeaningOut", true)
	local yaw, pitch = TurretPose.Clamp(look.Yaw, look.Pitch)
	local blend = math.min(dt * EASE, 1)
	data.Yaw = Wrap(data.Yaw + math.clamp(Wrap(yaw - data.Yaw) * blend, -TRAVERSE * dt, TRAVERSE * dt))
	data.Pitch += math.clamp((pitch - data.Pitch) * blend, -ELEVATE * dt, ELEVATE * dt)
	local turn = CFrame.Angles(0, data.Yaw, 0)
	yawJoint.Transform = turn
	pitchJoint.Transform = CFrame.Angles(data.Pitch, 0, 0)


	local seated = chassis.CFrame:ToObjectSpace(root.CFrame)
	local ring = yawJoint.C0
	local round = seated:Inverse() * ring * turn * ring:Inverse() * seated
	local duck = CFrame.new(0, -math.max(math.sin(data.Pitch), 0) * 1.5, 0)
	local body = round * duck * LEAN * joint.C0 * joint.C1:Inverse()
	joint.Transform = joint.C0:Inverse() * body * joint.C1
	for name, x in { ["Left Hip"] = -0.5, ["Right Hip"] = 0.5 } do
		local hip = torso:FindFirstChild(name)
		if hip then hip.Transform = hip.C0:Inverse() * CFrame.new(x, -2, 0) * hip.C1 end
	end
	local neck = torso:FindFirstChild("Neck")
	if neck then
		local head = CFrame.new(neck.C0.Position) * CFrame.Angles(0, math.clamp(Wrap(look.Yaw - data.Yaw), -1.2, 1.2), 0) * CFrame.Angles(look.Pitch + math.rad(6), 0, 0) * CFrame.new(-neck.C1.Position)
		neck.Transform = neck.C0:Inverse() * head * neck.C1
	end

	local gun = ring * turn * pitchJoint.C0 * pitchJoint.Transform * pitchJoint.C1:Inverse()
	local inTorso = (seated * body):Inverse() * gun
	Arm(torso, "Right", inTorso * (tool:GetAttribute("RightHand") or Vector3.zero))
	Arm(torso, "Left", inTorso * LEFT_HAND)
end

function TurretPose.Cleanup()
	for character in posed do
		if not character.Parent then posed[character] = nil end
	end
end

return TurretPose
