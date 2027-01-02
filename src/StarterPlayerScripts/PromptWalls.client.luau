






local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local PromptShare = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptShare"))
local PromptSight = require(ReplicatedStorage.Client:WaitForChild("PromptSight"))
local StreamIn = require(ReplicatedStorage.Client:WaitForChild("StreamIn"))
local VehiclePrompt = require(ReplicatedStorage.Client:WaitForChild("VehiclePrompt"))

local LocalPlayer = Players.LocalPlayer
local CHECK_EVERY = 0.15
local FORGET = 60
local SPARE_KEY, SPARE_BUTTON = Enum.KeyCode.F15, Enum.KeyCode.ButtonSelect

local shown: { [ProximityPrompt]: boolean } = {}
local blocked: { [ProximityPrompt]: number } = {}



local function GetOutKey(character: Model): Enum.KeyCode
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return if seat and seat.Name == "DriverSeat" then Enum.KeyCode.F else Enum.KeyCode.E
end
local function InVehicle(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and (seat:FindFirstAncestor("Car Rig") ~= nil or seat.Parent ~= nil and seat.Parent:HasTag("WaterCraft"))
end
local moved: { [ProximityPrompt]: { Key: Enum.KeyCode, Button: Enum.KeyCode } } = {}
local function MoveKey(prompt: ProximityPrompt, inVehicle: boolean, out: Enum.KeyCode)
	local was = moved[prompt]
	if inVehicle and not was and (prompt.KeyboardKeyCode == Enum.KeyCode.E or prompt.GamepadKeyCode == Enum.KeyCode.ButtonX) then
		moved[prompt] = { Key = prompt.KeyboardKeyCode, Button = prompt.GamepadKeyCode }
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = SPARE_KEY, SPARE_BUTTON
	elseif was and not inVehicle then
		moved[prompt] = nil
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = was.Key, was.Button
		prompt:SetAttribute("VehicleKey", nil)
	end
	if moved[prompt] then prompt:SetAttribute("VehicleKey", if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "X" else out.Name) end
end


local function GivesWay(head: Vector3): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return false end
	for _, prompt in CollectionService:GetTagged("BeforePush") do
		if not prompt.Enabled then continue end
		local at = PromptSight.Position(prompt)
		if at and (at - head).Magnitude <= prompt.MaxActivationDistance then return true end
	end
	return false
end


local function BreakingIn(prompt: ProximityPrompt, character: Model): boolean
	if prompt.Name ~= "Deposit" and prompt.Name ~= "Hack" then return false end
	local atm = prompt:FindFirstAncestorOfClass("Model")
	local panel = atm and atm:FindFirstChild("KickPanel")
	local tool = character:FindFirstChildOfClass("Tool")
	return panel ~= nil and (panel:GetAttribute("Smash") or 0) > 0 and tool ~= nil and MeleeConfig.Of(tool) ~= nil
end

local function Check(prompt: ProximityPrompt)
	local character = LocalPlayer.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	local position = PromptSight.Position(prompt)
	if not (head and position) then return end
	local reach = blocked[prompt]
	if reach and (position - head.Position).Magnitude > FORGET then
		blocked[prompt] = nil
		prompt.MaxActivationDistance = reach
		return
	end
	local inVehicle = InVehicle(character)
	local onFoot = prompt.Parent and (prompt.Parent:IsA("Seat") or prompt.Parent:IsA("VehicleSeat") or prompt.Parent.Name == "BreakIn" or prompt.Parent.Name == "Push" or prompt:HasTag("OnFoot"))
	local out = GetOutKey(character)
	MoveKey(prompt, inVehicle, out)

	local hide = inVehicle and (onFoot or prompt.KeyboardKeyCode == out) or prompt.Name == "Push" and GivesWay(head.Position) or BreakingIn(prompt, character) or PromptSight.Wall(head.Position, prompt, character) ~= nil
	if hide and not reach then
		blocked[prompt] = prompt.MaxActivationDistance
		prompt.MaxActivationDistance = 0
	elseif reach and not hide then
		blocked[prompt] = nil
		prompt.MaxActivationDistance = reach
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	shown[prompt] = true
	Check(prompt)
end)
ProximityPromptService.PromptHidden:Connect(function(prompt) shown[prompt] = nil end)


UserInputService.InputBegan:Connect(function(input)
	local key = input.KeyCode
	local character = LocalPlayer.Character
	if not character or (key ~= GetOutKey(character) and key ~= Enum.KeyCode.ButtonX) or UserInputService:GetFocusedTextBox() then return end
	for prompt in shown do
		if moved[prompt] and not blocked[prompt] then
			VehiclePrompt.Use(prompt, function()
				return UserInputService:IsKeyDown(key) or (key == Enum.KeyCode.ButtonX and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key))
			end)
			return
		end
	end
end)


local TIDY = 5
local all: { [ProximityPrompt]: boolean } = {}
local tidied = os.clock()
StreamIn.Each({ "ProximityPrompt" }, function(prompt) all[prompt] = true end)
for _, prompt in workspace:QueryDescendants("ProximityPrompt") do all[prompt :: ProximityPrompt] = true end

local held: ProximityPrompt? = nil
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt) held = prompt end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt) if held == prompt then held = nil end end)
local function Share()
	local character = LocalPlayer.Character
	if not character or InVehicle(character) then return PromptShare.Settle(all, nil) end
	if held and shown[held] and held.Parent then return end
	PromptShare.Settle(all, character:FindFirstChild("HumanoidRootPart") :: BasePart?)
end


local function OnFoot()
	local character = LocalPlayer.Character
	if character and InVehicle(character) then return end
	for prompt in table.clone(moved) do
		if prompt.Parent then MoveKey(prompt, false, Enum.KeyCode.E) else moved[prompt] = nil end
	end
end
local function WatchSeat(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not humanoid then return end
	(humanoid :: Humanoid):GetPropertyChangedSignal("SeatPart"):Connect(function()
		OnFoot()
		Share()
	end)
end
LocalPlayer.CharacterAdded:Connect(WatchSeat)
if LocalPlayer.Character then task.spawn(WatchSeat, LocalPlayer.Character) end

while true do
	task.wait(CHECK_EVERY)
	OnFoot()
	if os.clock() - tidied > TIDY then
		tidied = os.clock()
		for prompt in table.clone(all) do if not prompt:IsDescendantOf(workspace) then all[prompt] = nil end end
	end
	Share()
	for prompt in table.clone(shown) do
		if prompt.Parent then Check(prompt) else shown[prompt] = nil end
	end
	for prompt in table.clone(blocked) do
		if prompt.Parent then Check(prompt) else blocked[prompt] = nil end
	end
end
