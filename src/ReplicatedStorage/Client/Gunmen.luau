--!strict




local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local HitReactions = require(Client:WaitForChild("HitReactions"))
local ClerkFall = require(Client:WaitForChild("ClerkFall"))

local Gunmen = {}

Gunmen.TAG = "Gunman"
local FAR = 220
local AWAY = 0.45
local TURN, FASTEST = 11, math.rad(460)
local STEP = 16
local UP = 0.2
local LOADING, LIFT = math.rad(26), 0.5
local DOWN = 0.12
local BLEND = 0.13
local CHEST = 0.7
local FLINCH = 9
local BODY, ARMS = math.rad(26), math.rad(26)
local JOINTS = { { "HumanoidRootPart", "RootJoint" }, { "Torso", "Left Hip" }, { "Torso", "Right Hip" }, { "Torso", "Neck" } }
local SHOULDERS = { "Right Shoulder", "Left Shoulder" }

type Man = {
	Model: Model, Root: BasePart, Since: number, Over: number?, Yaw: number, Lift: number, Place: Vector3, Seen: Vector3, HitAt: any,
	Arms: { [Motor6D]: CFrame },
}
local men: { [Model]: Man } = {}
local arriving: { [Model]: boolean } = {}

function Gunmen.Has(model: Model): boolean
	return men[model] ~= nil or model:HasTag(Gunmen.TAG)
end


local last: { [Model]: ClerkFall.From } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
function Gunmen.Last(model: Model): ClerkFall.From
	return last[model] or ClerkFall.STANDING
end

local function Start(model: Model): Man?
	local root, torso = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Torso")
	if not root or not root:IsA("BasePart") or not torso then return nil end
	local man: Man = {
		Model = model, Root = root, Since = os.clock(), Yaw = 0, Lift = 0, Place = Vector3.zero, Seen = Vector3.new(0, 0, -8), HitAt = model:GetAttribute("HitAt"),
		Arms = {},
	}
	for _, name in SHOULDERS do
		local joint = torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then man.Arms[joint] = joint.Transform end
	end
	return man
end


local function Aim(man: Man)
	local model = man.Model
	local spot = model:GetAttribute("GunAt")
	if typeof(spot) ~= "Vector3" then
		local who = Players:GetPlayerByUserId(model:GetAttribute("ActWho") or 0)
		local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		spot = if root and root:IsA("BasePart") then root.Position + Vector3.yAxis * CHEST else nil
	end
	if not spot then return end
	local seen = man.Root.CFrame:PointToObjectSpace(spot)
	if seen.Magnitude < 500 then man.Seen = seen end
end


function Gunmen.Split(yaw: number): (number, number)
	local arms = math.clamp(math.abs(yaw) - BODY, 0, ARMS) * math.sign(yaw)
	return yaw - arms, arms
end

local function Pose(man: Man, now: number, dt: number, pose: (Model) -> ())
	local model = man.Model
	local over = man.Over ~= nil
	if not over then Aim(man) end
	local home = model:GetAttribute("Home")
	if typeof(home) ~= "CFrame" then home = man.Root.CFrame end
	local place = if over then Vector3.zero else home:PointToObjectSpace(man.Root.Position)
	man.Place = man.Place:Lerp(place, 1 - math.exp(-STEP * dt))


	local seen = man.Seen
	local up = seen - Vector3.new(0, 0.6, 0)
	local want = if over then 0 else math.atan2(-up.X, -up.Z)


	local tool = model:FindFirstChildOfClass("Tool")
	local loading = tool and (tool:GetAttribute("ReloadEnd") or 0) - workspace:GetServerTimeNow() or 0
	if loading > 0.25 then want = LOADING elseif now - man.Since < UP then want *= 0.3 end
	local off = want - man.Yaw
	man.Yaw += math.clamp(off * (1 - math.exp(-TURN * dt)), -FASTEST * dt, FASTEST * dt)
	local body, arms = Gunmen.Split(man.Yaw)
	man.Lift += ((if loading > 0.25 then LIFT else 0) - man.Lift) * (1 - math.exp(-TURN * dt))
	local pitch = man.Lift + math.clamp(math.atan2(up.Y, math.max(math.sqrt(up.X ^ 2 + up.Z ^ 2), 0.5)), -DOWN, 1.1)
	local left = want - body
	model:SetAttribute("AimPitch", pitch)
	model:SetAttribute("HeadLook", Vector2.new(math.clamp(left, -1, 1), pitch))
	model:SetAttribute("GunAiming", not over)
	model:SetAttribute("GunADS", not over)


	for _, where in JOINTS do
		local part = model:FindFirstChild(where[1])
		local joint = part and part:FindFirstChild(where[2])
		if joint and joint:IsA("Motor6D") then joint.Transform = CFrame.identity end
	end
	pose(model)
	if arms ~= 0 then
		local turn = CFrame.Angles(0, arms, 0)
		for joint in man.Arms do joint.Transform = joint.C0:Inverse() * turn * joint.C0 * joint.Transform end
	end
	local along = (now - man.Since) / BLEND
	if along < 1 then
		local share = along * along * (3 - 2 * along)
		for joint, from in man.Arms do joint.Transform = from:Lerp(joint.Transform, share) end
	end
	local rootJoint = man.Root:FindFirstChild("RootJoint")
	if rootJoint and rootJoint:IsA("Motor6D") then
		local stood = CFrame.new(man.Place) * CFrame.Angles(0, body, 0)
		if not over then
			local was = last[model] or {} :: any
			was.Body, was.Right, was.Left = stood, CFrame.identity, CFrame.identity
			for joint in man.Arms do was[if joint.Name == "Right Shoulder" then "Right" else "Left"] = joint.C0 * joint.Transform * joint.C1:Inverse() end
			last[model] = was
		end
		rootJoint.Transform = rootJoint.C0:Inverse() * man.Root.CFrame:ToObjectSpace(home * stood) * rootJoint.C0 * rootJoint.Transform
	end

	local hit = model:GetAttribute("HitAt")
	if hit ~= man.HitAt then
		man.HitAt = hit
		local from = man.Root.CFrame * seen
		HitReactions.Add(model, CFrame.lookAt(from, man.Root.Position), -Vector3.zAxis, FLINCH, 0.02)
	end
	HitReactions.Again(model)
end



function Gunmen.Step(dt: number, pose: (Model, boolean?) -> ())
	for model in arriving do
		local man = if model:HasTag(Gunmen.TAG) and model:IsDescendantOf(workspace) then Start(model) else nil
		if man or not model:HasTag(Gunmen.TAG) then arriving[model], men[model] = nil, man :: any end
	end
	if next(men) == nil then return end
	local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
	for model, man in men do
		if not model:IsDescendantOf(workspace) then
			men[model] = nil
			continue
		end

		if man.Over and (now >= man.Over or model:GetAttribute("Act") == "Down") then
			men[model] = nil
			for _, name in { "AimPitch", "HeadLook", "GunAiming", "GunADS" } do model:SetAttribute(name, nil) end
			pose(model, true)
			continue
		end
		if not man.Over and (man.Root.Position - eye).Magnitude > FAR then continue end
		Pose(man, now, math.min(dt, 0.1), pose)
	end
end

local function Added(model: Instance)
	if model:IsA("Model") then arriving[model] = true end
end
local function Removed(model: Instance)
	local man = men[model :: Model]
	if man then man.Over = os.clock() + AWAY end
end
CollectionService:GetInstanceAddedSignal(Gunmen.TAG):Connect(Added)
CollectionService:GetInstanceRemovedSignal(Gunmen.TAG):Connect(Removed)
for _, model in CollectionService:GetTagged(Gunmen.TAG) do Added(model) end

return Gunmen
