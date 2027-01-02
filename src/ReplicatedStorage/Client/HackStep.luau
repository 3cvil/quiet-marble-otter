--!strict



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CameraFeel = require(ReplicatedStorage.Client.CameraFeel)
local HackAct = require(ReplicatedStorage.Client.HackAct)
local HackPose = require(ReplicatedStorage.Client.HackPose)
local IsFirstPerson = require(ReplicatedStorage.Client.IsFirstPerson)

local player = Players.LocalPlayer
local THERE = 0.12
local TURN = 12
local HELD = 0.7

local HackStep = {}
local stop: (() -> ())? = nil


local function Spots(target: Model, body: HackPose.Body, root: BasePart): { Vector3 }
	local machine = target.PrimaryPart
	local slot = HackAct.Slot(target)
	if not machine or not slot then return {} end
	local stand, way = HackPose.Stand(body, machine.CFrame:PointToObjectSpace(root.Position))
	local spots = { machine.CFrame:PointToWorldSpace(stand) }
	if way then table.insert(spots, 1, machine.CFrame:PointToWorldSpace(way)) end
	return spots
end



function HackStep.Begin(character: Model, target: Model, cancel: () -> (), begun: string?, ended: string?, open: number?)
	if stop then stop() end
	local humanoid, root = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if not humanoid or not root or not torso then return end
	local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any):GetControls()
	local startsAt, endsAt, opens = begun or "HackAt", ended or "HackEnd", open or HackPose.OPEN
	local at = character:GetAttribute(startsAt)
	local body = { Size = torso.Size.Y / 2, Wide = torso.Size.X / torso.Size.Y }
	local spots = Spots(target, body, root)
	local began, walking, held = os.clock(), #spots > 0, controls:GetMoveVector().Magnitude > 0.1
	local base: CFrame?, shown: CFrame? = nil, nil
	local links: { RBXScriptConnection } = {}

	local function Unglance()
		local camera = workspace.CurrentCamera
		if base and camera.CFrame == shown then camera.CFrame = base end
		base, shown = nil, nil
	end
	local function Stop()
		stop = nil
		for _, link in links do link:Disconnect() end
		for _, name in { "HackStepEye", "HackStepWalk", "HackStepLook" } do RunService:UnbindFromRenderStep(name) end
		Unglance()
		if humanoid.Parent and not character:GetAttribute("Downed") then humanoid.AutoRotate = true end
	end
	stop = Stop


	local function Quit()
		local early = workspace:GetServerTimeNow() + player:GetNetworkPing() / 2 - (at :: number) < opens - 0.1
		Stop()
		if early then cancel() end
	end
	local function Going(): boolean
		return character.Parent ~= nil and humanoid.Health > 0 and not character:GetAttribute("Downed") and not humanoid.Sit
			and character:GetAttribute(startsAt) == at and character:GetAttribute(endsAt) == nil and target.PrimaryPart ~= nil
			and workspace:GetServerTimeNow() - (at :: number) < opens + 0.2
	end
	table.insert(links, UserInputService.JumpRequest:Connect(Quit))

	RunService:BindToRenderStep("HackStepEye", Enum.RenderPriority.First.Value, Unglance)

	RunService:BindToRenderStep("HackStepWalk", Enum.RenderPriority.Input.Value + 2, function(dt)
		if not Going() then Stop() return end
		local pressed = controls:GetMoveVector().Magnitude > 0.1
		if not pressed then held = false end
		if pressed and (not held or os.clock() - began > HELD) then Quit() return end
		if walking then
			local to = (spots[1] - root.Position) * Vector3.new(1, 0, 1)
			if os.clock() - began > HackPose.WALK then
				walking = false
			elseif to.Magnitude < (if #spots > 1 then 0.8 else THERE) then
				table.remove(spots, 1)
				walking = #spots > 0
			else
				humanoid:Move(to.Unit * (if #spots > 1 then 1 else math.clamp(to.Magnitude, 0.2, 1)))
			end
		end
		if not walking then humanoid:Move(Vector3.zero) end
		humanoid.AutoRotate = false
		local machine = target.PrimaryPart :: BasePart
		local slot = HackAct.Slot(target)
		local face = machine.Position - root.Position
		if slot then face = machine.CFrame.ZVector end
		face *= Vector3.new(1, 0, 1)
		if face.Magnitude < 0.05 then return end
		local now = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local turned = now:Lerp(face.Unit, 1 - math.exp(-TURN * dt))
		if turned.Magnitude < 0.05 then turned = face end
		root.CFrame = CFrame.lookAlong(root.Position, turned.Unit)
	end)
	RunService:BindToRenderStep("HackStepLook", Enum.RenderPriority.Camera.Value + 6, function()
		local camera = workspace.CurrentCamera
		if camera.CameraType ~= Enum.CameraType.Custom or GuiService.ReducedMotionEnabled or CameraFeel.Share <= 0 or not IsFirstPerson(character) then return end
		local context = HackAct.Mine(character)
		if not context then return end
		local aside, down
		if context.Reach and context.Reach.Ok then
			local slot = HackAct.Slot(target)
			if slot then
				local to = slot.Position - camera.CFrame.Position
				local look = camera.CFrame.LookVector
				aside = math.atan2(-to.X, -to.Z) - math.atan2(-look.X, -look.Z)
				aside = (aside + math.pi) % (2 * math.pi) - math.pi
				down = math.asin(to.Unit.Y) - math.asin(math.clamp(look.Y, -1, 1))
			end
		end
		local yaw, pitch = HackPose.View(context.Plan, workspace:GetServerTimeNow() - (at :: number), aside, down)
		if yaw == 0 and pitch == 0 then return end
		base = camera.CFrame
		camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.Angles(0, yaw, 0) * camera.CFrame.Rotation * CFrame.Angles(pitch, 0, 0)
		shown = camera.CFrame
	end)
end

return HackStep
