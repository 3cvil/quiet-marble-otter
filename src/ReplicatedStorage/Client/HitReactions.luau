

local Players = game:GetService("Players")
local Client = script.Parent
local BodyLean = require(Client:WaitForChild("BodyLean"))
local IsFirstPerson = require(Client:WaitForChild("IsFirstPerson"))

local RISE = 0.035
local SWING = 9
local NEAR = 120

local HitReactions = {}
local hurt = {}

local function Undo(state)
	for joint, was in state.Joints do

		if joint.Transform == was.Wrote then joint.Transform = was.Under end
	end
	table.clear(state.Joints)
end



function HitReactions.Add(model: Model, by: CFrame, way: Vector3, degrees: number, stop: number, fold: boolean?)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if hurt[model] then Undo(hurt[model]) end
	local at = root.CFrame.Rotation
	local from = root.CFrame:PointToObjectSpace(by.Position) * Vector3.new(1, 0, 1)
	from = if from.Magnitude > 0.1 then from.Unit else -Vector3.zAxis
	local across = at:VectorToObjectSpace(by.RightVector * way.X)
	local push = (across - from * (1 - math.abs(way.X) * 0.5)) * Vector3.new(1, 0, 1)
	push = if push.Magnitude > 0.1 then push.Unit else -from
	local share = degrees / 20
	hurt[model] = {
		At = os.clock(), Hold = RISE + stop, Fade = 0.09 + 0.05 * share,
		Axis = Vector3.yAxis:Cross(push), Tilt = math.rad(if fold then -degrees else degrees),
		Twist = math.rad(degrees) * 1.1 * from:Cross(across).Y,

		Move = push * share * (if fold then 0.3 else 0) + Vector3.yAxis * math.min(way.Y, 0) * share * 0.35,
		Joints = {},
	}
end


local function Tip(joint: Motor6D, turn: CFrame)
	local at = joint.C0.Position
	joint.Transform = joint.C0:Inverse() * CFrame.new(at) * turn * CFrame.new(-at) * joint.C0 * joint.Transform
end

local function Pose(model: Model, state, share: number)
	local torso = model:FindFirstChild("Torso")
	local root, head = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Head")
	local upper = model:FindFirstChild("UpperTorso")
	local waist = upper and upper:FindFirstChild("Waist")
	local neck = if upper then head and head:FindFirstChild("Neck") else torso and torso:FindFirstChild("Neck")
	if not neck or not root or not (torso or waist) then return end
	local joints = if waist then { waist, neck } else { root:FindFirstChild("RootJoint"), torso:FindFirstChild("Left Hip"), torso:FindFirstChild("Right Hip"), neck }
	for _, joint in joints do state.Joints[joint] = { Under = joint.Transform } end
	local turn = CFrame.fromAxisAngle(state.Axis, state.Tilt * share)
	local body = turn * CFrame.Angles(0, state.Twist * share, 0)
	if waist then
		Tip(waist, body)
	else
		BodyLean(model, body, state.Move * math.max(share, 0), 0, 1)
	end
	Tip(neck, turn * CFrame.Angles(0, state.Twist * share * 0.6, 0))
	for _, joint in joints do state.Joints[joint].Wrote = joint.Transform end
end

local function Update(model: Model, state)
	Undo(state)
	local after = os.clock() - state.At - state.Hold
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if after > state.Fade * 5 or not model.Parent or not humanoid or humanoid.Health <= 0 or model:GetAttribute("Downed") then
		hurt[model] = nil
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	if (model:GetPivot().Position - eye).Magnitude > NEAR or (Players.LocalPlayer.Character == model and IsFirstPerson(model)) then return end
	local rising = math.min((os.clock() - state.At) / RISE, 1)
	Pose(model, state, if after < 0 then rising else math.exp(-after / state.Fade) * math.cos(SWING * after))
end


function HitReactions.Step()
	for model, state in hurt do Update(model, state) end
end

function HitReactions.Again(model: Model)
	if hurt[model] then Update(model, hurt[model]) end
end

return HitReactions
