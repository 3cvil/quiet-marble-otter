


local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local Stance = require(ReplicatedStorage:WaitForChild("Stance"))

local character = script.Parent
if character ~= Players.LocalPlayer.Character then return end
local humanoid = character:WaitForChild("Humanoid")

local SIDE, UP = 0.019, 0.025
local SMOOTHING = 12
local SPRINTING = 14
local SPRINT_FOV, CROUCH_FOV = 8, -3
local FOV_IN, FOV_OUT = 5, 8

local STEP_ROLL, SPRINT_ROLL, STRAFE_ROLL = 0.06, 0.19, 1.3
local GUNNER_UP, GUNNER_FORWARD = 0.5, 1.1
local THROW_SIDE, THROW_UP = 2.4, 0.6

local LAND_STIFF, LAND_DAMP = 240, 0.55
local LAND_PUSH, LAND_MOST = 0.16, 9
local JUMP_PUSH = 1.6

local phase, strength = 0, 0
local stepped = 0
local running, crouched, strafe = 0, 0, 0
local dip, dipSpeed = 0, 0
local airborne, falling = false, 0
local bob = Vector3.zero

local function FirstPerson(camera: Camera): boolean
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
end

local feel = RunService.RenderStepped:Connect(function(dt)
	local root = humanoid.RootPart
	local seat = humanoid.SeatPart
	local camera = workspace.CurrentCamera
	local share = if GuiService.ReducedMotionEnabled then 0 else PlayerSettings.Get("CameraMotion")
	local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local up = humanoid.Health > 0 and not seat and not character:GetAttribute("Downed")
	local moving = up and humanoid.MoveDirection.Magnitude > 0 and speed > 0.5 and humanoid.FloorMaterial ~= Enum.Material.Air


	strength += ((if moving then math.min(speed / 16, 1.4) else 0) - strength) * (1 - math.exp(-dt * 9))
	if moving then
		phase += dt * (2.2 + speed * 0.47)
		local at = character:GetAttribute("StepAt")
		if at and at ~= stepped then
			stepped = at
			phase -= ((phase + math.pi / 2) % math.pi - math.pi / 2) * 0.5
		end
	end
	CameraFeel.Phase, CameraFeel.Strength, CameraFeel.Share = phase, strength, share
	local aiming = character:GetAttribute("GunADS") == true
	local target = Vector3.new(math.cos(phase) * SIDE, math.abs(math.sin(phase)) * UP, 0) * strength * share * (if aiming then 0.5 else 1)

	local torso = character:FindFirstChild("Torso")
	local crouching = character:GetAttribute("Crouching") == true
	if torso and crouching then target -= Vector3.yAxis * Stance.DROP * torso.Size.Y / 2 end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Throwable") and root and not FirstPerson(camera) then
		target += root.CFrame:VectorToObjectSpace(camera.CFrame.RightVector) * THROW_SIDE + Vector3.yAxis * THROW_UP
	end
	if seat and seat.Name == "Gunner" and root then
		target = Vector3.zero
		if FirstPerson(camera) then
			local way = root.CFrame:VectorToObjectSpace(camera.CFrame.LookVector) * Vector3.new(1, 0, 1)
			if way.Magnitude > 0.1 then target = way.Unit * GUNNER_FORWARD + Vector3.yAxis * GUNNER_UP end
		end
	elseif root and character:GetAttribute("LeaningOut") and FirstPerson(camera) then
		local lean = GunSpread.LeansOut(character)
		if lean then target = lean.Position end
	end


	local inAir = up and humanoid.FloorMaterial == Enum.Material.Air
	if inAir then
		if not airborne and velocity.Y > 12 then
			dipSpeed -= JUMP_PUSH
			CameraFeel.JumpedAt = os.clock()
		end
		falling = math.max(-velocity.Y, 0)
	elseif airborne and up then
		dipSpeed -= math.min(falling * LAND_PUSH, LAND_MOST)
		CameraFeel.LandSpeed, CameraFeel.LandedAt = falling, os.clock()
		falling = 0
	end
	airborne = inAir
	for _ = 1, math.clamp(math.ceil(dt * 120), 1, 30) do
		local step = math.min(dt, 0.25) / math.clamp(math.ceil(dt * 120), 1, 30)
		dipSpeed += (-LAND_STIFF * dip - 2 * LAND_DAMP * math.sqrt(LAND_STIFF) * dipSpeed) * step
		dip += dipSpeed * step
	end

	bob = bob:Lerp(target, 1 - math.exp(-dt * SMOOTHING))
	humanoid.CameraOffset = bob + Vector3.yAxis * dip * share

	local run = if moving and speed > SPRINTING and not aiming then math.clamp((speed - SPRINTING) / 6, 0, 1) else 0
	running += (run - running) * (1 - math.exp(-dt * (if run > running then FOV_IN else FOV_OUT)))
	crouched += ((if crouching and up then 1 else 0) - crouched) * (1 - math.exp(-dt * FOV_OUT))
	local fov = (SPRINT_FOV * running + CROUCH_FOV * crouched) * share
	CameraFeel.Fov = if math.abs(fov) < 0.02 then 0 else fov
	local side = if moving and root then velocity:Dot(camera.CFrame.RightVector) / 16 else 0
	strafe += (math.clamp(side, -1, 1) - strafe) * (1 - math.exp(-dt * 7))
end)



local ROLL = "MoveRoll"
pcall(function() RunService:UnbindFromRenderStep(ROLL) end)
RunService:BindToRenderStep(ROLL, Enum.RenderPriority.Camera.Value + 2, function()
	local camera = workspace.CurrentCamera
	if not character.Parent or camera.CameraType ~= Enum.CameraType.Custom or humanoid.SeatPart or GuiService.ReducedMotionEnabled then return end
	if not FirstPerson(camera) then return end
	local degrees = math.cos(phase) * strength * (STEP_ROLL + (SPRINT_ROLL - STEP_ROLL) * running) - strafe * STRAFE_ROLL
	degrees *= PlayerSettings.Get("CameraMotion") * (if character:GetAttribute("GunADS") then 0.3 else 1)
	if math.abs(degrees) > 0.01 then camera.CFrame *= CFrame.Angles(0, 0, math.rad(degrees)) end
end)
character.AncestryChanged:Connect(function()
	if character.Parent then return end
	feel:Disconnect()
	CameraFeel.Fov = 0
end)
humanoid.Died:Connect(function() CameraFeel.Fov = 0 end)
