


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local UserGameSettings = UserSettings():GetService("UserGameSettings")
local Controls = require(Player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()

local FreeLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FreeLook"))
local IsFirstPerson = require(ReplicatedStorage.Client:WaitForChild("IsFirstPerson"))

local KEYS = { [Enum.KeyCode.LeftAlt] = true, [Enum.KeyCode.RightAlt] = true }

local heading: CFrame? = nil
local savedRotation: Enum.RotationType? = nil
local stopped: Humanoid? = nil

local BUTTONS = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.MouseButton2] = true }
local function HasGun(): boolean
	local tool = Player.Character and Player.Character:FindFirstChildOfClass("Tool")
	return tool ~= nil and (tool:HasTag("Gun") or tool:GetAttribute("Toy") ~= nil)
end

local function Flat(cframe: CFrame): CFrame
	local look = cframe.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 1e-3 then return CFrame.identity end
	return CFrame.lookAt(Vector3.zero, look.Unit)
end

local function Start()
	if heading then return end
	if HasGun() and (Player.Character:GetAttribute("GunADS") or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then return end
	heading = Flat(workspace.CurrentCamera.CFrame)
	FreeLook.Held = workspace.CurrentCamera.CFrame.Rotation
	savedRotation = UserGameSettings.RotationType
	UserGameSettings.RotationType = Enum.RotationType.MovementRelative
end

local function Stop()
	if not heading then return end
	heading, FreeLook.Held = nil, nil
	if stopped and not (stopped.Parent and stopped.Parent:GetAttribute("Downed")) then stopped.AutoRotate = true end
	stopped = nil
	if savedRotation then UserGameSettings.RotationType = savedRotation end
	savedRotation = nil
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if KEYS[input.KeyCode] then Start() elseif BUTTONS[input.UserInputType] and HasGun() then Stop() end
end)
UserInputService.InputEnded:Connect(function(input)
	if KEYS[input.KeyCode] then Stop() end
end)
UserInputService.WindowFocusReleased:Connect(Stop)
Player.CharacterAdded:Connect(Stop)



RunService:BindToRenderStep("FreeLook", Enum.RenderPriority.Input.Value + 1, function()
	if not heading then return end
	local move = Controls:GetMoveVector()
	Player:Move(heading:VectorToWorldSpace(move), false)
end)

RunService:BindToRenderStep("FreeLookBody", Enum.RenderPriority.Camera.Value + 1, function()
	if not heading then return end
	UserGameSettings.RotationType = Enum.RotationType.MovementRelative

	local character = Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and IsFirstPerson(character) and not humanoid.Sit and not character:GetAttribute("Downed") then
		humanoid.AutoRotate = false
		stopped = humanoid
	end
end)
