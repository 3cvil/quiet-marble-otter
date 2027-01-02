




local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local StanceRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Movement"):WaitForChild("Stance")

local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))

local WALK_SPEED = 12
local SPRINT_SPEED = 22
local CROUCH_SPEED = 6
local HAND_SLOW_PER_KG = 0.03
local MIN_SPEED_SCALE = 0.7
local SPRINT_DRAIN = 10
local DRAIN_PER_KG = 0.08
local REGEN_DELAY = 1.75
local CARRY_SPEED_SCALE = 0.6
local CARRY_DRAIN = 2.5

local character = script.Parent
if character ~= Players.LocalPlayer.Character then return end
local humanoid = character:WaitForChild("Humanoid")

local stamina = Instance.new("NumberValue")
stamina.Name = "StaminaValue"
stamina.Value = MeleeConfig.MAX_STAMINA
stamina.Parent = character


local bindId = game:GetService("HttpService"):GenerateGUID(false)
local SPRINT = "Sprint" .. bindId
local CROUCH = "Crouch" .. bindId


for name in ContextActionService:GetAllBoundActionInfo() do
	if name:match("^Sprint%x+%-") or name:match("^Crouch%x+%-") then ContextActionService:UnbindAction(name) end
end

local wantSprint = false
local resumeSprint = false
local crouching = false
local crouchedAt = 0
local sinceStaminaUsed = math.huge
local lastStamina = stamina.Value

local function SetCrouch(on: boolean)
	if crouching == on then return end
	crouching = on
	crouchedAt = os.clock()
	character:SetAttribute("Crouching", on)
	StanceRemote:FireServer(on)
end

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))
local function OnSprint(_, inputState, input: InputObject?)

	local touch = input ~= nil and input.UserInputType == Enum.UserInputType.Touch
	if touch then
		if inputState == Enum.UserInputState.Begin then
			wantSprint, resumeSprint = not wantSprint, false
			if wantSprint then SetCrouch(false) end
		end
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin then
		wantSprint = true
		SetCrouch(false)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		wantSprint, resumeSprint = false, false
	end
	return Enum.ContextActionResult.Pass
end
local function OnCrouch(_, inputState, input: InputObject?)
	if input and input.KeyCode == Enum.KeyCode.ButtonB and Players.LocalPlayer:GetAttribute("PadMenu") then return Enum.ContextActionResult.Pass end
	if inputState == Enum.UserInputState.Begin and not character:GetAttribute("Downed") then SetCrouch(not crouching) end
	return Enum.ContextActionResult.Pass
end

local sprintKey: Enum.KeyCode?, crouchKey: Enum.KeyCode? = nil, nil
local function BindKeys()

	local sprint, crouch = PlayerSettings.Key("Sprint"), PlayerSettings.Key("Crouch")
	if sprint ~= sprintKey then
		sprintKey = sprint
		ContextActionService:BindAction(SPRINT, OnSprint, true, sprint, Enum.KeyCode.ButtonL3)
		ContextActionService:SetTitle(SPRINT, "Sprint")
		ContextActionService:SetPosition(SPRINT, UDim2.new(1, -170, 1, -150))
	end
	if crouch ~= crouchKey then
		crouchKey = crouch
		ContextActionService:BindAction(CROUCH, OnCrouch, true, crouch, Enum.KeyCode.ButtonB)
		ContextActionService:SetTitle(CROUCH, "Crouch")
		ContextActionService:SetPosition(CROUCH, UDim2.new(1, -170, 1, -90))
	end
end
BindKeys()
local keysChanged = PlayerSettings.Changed:Connect(BindKeys)

local SHOT_WALK = 0.5
local shotAt = -math.huge
character:GetAttributeChangedSignal("LocalShot"):Connect(function() shotAt = os.clock() end)



UserInputService.JumpRequest:Connect(function()
	if crouching and os.clock() - crouchedAt > 0.25 then SetCrouch(false) end
end)

local heartbeat
local function Stop()
	ContextActionService:UnbindAction(SPRINT)
	ContextActionService:UnbindAction(CROUCH)
	keysChanged:Disconnect()
	if heartbeat then heartbeat:Disconnect() end
end
humanoid.Died:Connect(function()
	SetCrouch(false)
	Stop()
end)
character.AncestryChanged:Connect(function()
	if not character.Parent then Stop() end
end)


stamina.Changed:Connect(function(value)
	if value < lastStamina then sinceStaminaUsed = 0 end
	lastStamina = value
end)

local aimWasHeld = false
local jumpOn = nil
heartbeat = RunService.Heartbeat:Connect(function(dt)
	local held = character:FindFirstChildOfClass("Tool")
	local heldWeight = if held then (held:GetAttribute("Weight") or 0) + GunMods.ExtraWeight(held) else 0
	local speedScale = math.max(MIN_SPEED_SCALE, 1 - heldWeight * HAND_SLOW_PER_KG)

	if held and held:GetAttribute("WalkScale") then speedScale = math.min(speedScale, held:GetAttribute("WalkScale")) end

	local carrying = character:GetAttribute("Carrying") ~= nil
	if carrying then speedScale = CARRY_SPEED_SCALE end


	local stunned = math.max(character:GetAttribute("Stunned") or 0, character:GetAttribute("GrabbedUntil") or 0) > workspace:GetServerTimeNow()

	local downed = character:GetAttribute("Downed") == true or humanoid.Health <= 0
	if downed then
		wantSprint, resumeSprint = false, false
		SetCrouch(false)
	end
	if stunned or downed then speedScale = 0 end
	if character:GetAttribute("MeleeBlocking") then speedScale = math.min(speedScale, 0.6) end

	local seat = humanoid.SeatPart
	local afloat = seat ~= nil and seat.Parent ~= nil and seat.Parent:HasTag("WaterCraft")
	local canJump = not afloat and not stunned and not downed and not crouching and os.clock() >= (character:GetAttribute("JumpReadyAt") or 0)
	if canJump ~= jumpOn then
		jumpOn = canJump
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	end


	local aimHeld = held ~= nil and (held:HasTag("Gun") or (held:GetAttribute("Toy") ~= nil and held:GetAttribute("BuiltInOptic") ~= nil)) and not held:GetAttribute("NoADS")
		and PlayerSettings.Held("Aim")
	if aimHeld and not aimWasHeld then
		wantSprint, resumeSprint = false, wantSprint
	elseif aimWasHeld and not aimHeld and resumeSprint then
		wantSprint, resumeSprint = not crouching, false
	end
	aimWasHeld = aimHeld

	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local sprinting = wantSprint and moving and not humanoid.SeatPart and os.clock() - shotAt > SHOT_WALK and not crouching and stamina.Value > 0 and not character:GetAttribute("MeleeBlocking") and not character:GetAttribute("ReloadingLocal") and not character:GetAttribute("Eating")
	if character:GetAttribute("Sprinting") ~= sprinting then character:SetAttribute("Sprinting", sprinting) end

	local coil = held ~= nil and (held:GetAttribute("SpeedMultiplier") or 1) > 1
	if sprinting and not coil then
		stamina.Value = math.max(0, stamina.Value - dt * SPRINT_DRAIN * (if carrying then CARRY_DRAIN else 1 + heldWeight * DRAIN_PER_KG)
			* HeavyArmour.Scale(character, "DRAIN") / (character:GetAttribute("SkillStamina") or 1))
		if stamina.Value <= 0 then wantSprint = false end
	else
		sinceStaminaUsed += dt
		if sinceStaminaUsed > REGEN_DELAY then
			stamina.Value = MeleeConfig.Breathe(stamina.Value, dt)
		end
	end

	local speed = if crouching then CROUCH_SPEED elseif sprinting then SPRINT_SPEED else WALK_SPEED

	local boost = if held and speedScale > 0 and not carrying
		then held:GetAttribute("SpeedMultiplier") or 1 else 1

	local skill = if crouching then 1 else character:GetAttribute("SkillSpeed") or 1
	humanoid.WalkSpeed = speed * speedScale * boost * skill * HeavyArmour.Scale(character, if sprinting then "SPRINT" else "WALK")
		* (Players.LocalPlayer:GetAttribute("AdminSpeed") or 1)
end)
