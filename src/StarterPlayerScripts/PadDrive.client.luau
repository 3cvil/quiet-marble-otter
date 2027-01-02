



local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BikePoses = require(ReplicatedStorage:WaitForChild("BikePoses"))
local GunContext = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("GunContext")

local player = Players.LocalPlayer
local PAD = Enum.UserInputType.Gamepad1
local WHILE_DRIVING = { Reload = Enum.KeyCode.DPadRight, Rack = Enum.KeyCode.None, SwitchFiremode = Enum.KeyCode.None, Unload = Enum.KeyCode.None }

local usual: { [InputBinding]: { Key: Enum.KeyCode, Driving: Enum.KeyCode } } = {}
for name, key in WHILE_DRIVING do
	for _, binding in GunContext:WaitForChild(name):GetChildren() do
		if binding:IsA("InputBinding") and (string.match(binding.KeyCode.Name, "^Button") or string.match(binding.KeyCode.Name, "^DPad")) then
			usual[binding] = { Key = binding.KeyCode, Driving = key }
		end
	end
end

local driving = false
local function Update()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local now = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		and (BikePoses.Driving(character) or (seat ~= nil and seat.Name == "Helm"))
	if now == driving then return end
	driving = now
	player:SetAttribute("PadDrive", now or nil)
	ContextActionService:UnbindActivate(PAD, if now then Enum.KeyCode.ButtonR2 else Enum.KeyCode.ButtonR1)
	ContextActionService:BindActivate(PAD, if now then Enum.KeyCode.ButtonR1 else Enum.KeyCode.ButtonR2)
	for binding, keys in usual do binding.KeyCode = if now then keys.Driving else keys.Key end
end

local function OnCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 30)
	if humanoid then humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Update) end
	Update()
end
player.CharacterAdded:Connect(OnCharacter)
if player.Character then task.spawn(OnCharacter, player.Character) end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Update)
