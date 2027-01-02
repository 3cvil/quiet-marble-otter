




local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local KeyMenu = require(Client:WaitForChild("KeyMenu"))
local UISound = require(Client:WaitForChild("UISound"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")


local SILENT = { TouchGui = true, ContextActionGui = true, GunButtons = true, BikeControls = true, GogglesButton = true, ProximityPrompts = true }

local MENUS = { "PromptsCovered", "ActionsOpen", "InMenu", "InCreator" }

local STEPS = {}
for _, key in { "Up", "Down", "Left", "Right", "Tab", "Q", "E", "DPadUp", "DPadDown", "DPadLeft", "DPadRight" } do
	STEPS[(Enum.KeyCode :: any)[key]] = true
end

local function InMenu(): boolean
	for _, name in MENUS do
		if player:GetAttribute(name) then return true end
	end
	return false
end

local function Heard(button: GuiButton): boolean
	if not button.Active then return false end
	local size, view = button.AbsoluteSize, workspace.CurrentCamera.ViewportSize
	if size.X > view.X * 0.9 and size.Y > view.Y * 0.5 then return false end
	local at: Instance? = button
	while at and at ~= playerGui do
		if at:GetAttribute("OwnSounds") or SILENT[at.Name] then return false end
		if at.Name == "Toolbar" and at:IsA("ScreenGui") and not player:GetAttribute("WindowOpen") then return false end
		at = at.Parent
	end
	return true
end

local function SoundOf(button: GuiButton): string
	return if KeyMenu.IsClose(button) or (button:IsA("TextButton") and (button.Text == "Back" or button.Text == "Close")) then "Back" else "Click"
end

local restAt = Vector2.zero



local pressed: { Button: GuiButton, At: Vector2, Size: Vector2, Sound: string }? = nil

local function Press(button: GuiButton)
	pressed = if Heard(button) then { Button = button, At = button.AbsolutePosition, Size = button.AbsoluteSize, Sound = SoundOf(button) } else nil
end

UserInputService.InputEnded:Connect(function(input)
	local finger = input.UserInputType == Enum.UserInputType.Touch
	local was = pressed
	if not was or not (finger or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local at = Vector2.new(input.Position.X, input.Position.Y) - was.At
	if at.X < 0 or at.Y < 0 or at.X > was.Size.X or at.Y > was.Size.Y then
		if not finger then pressed = nil end
		return
	end
	pressed = nil
	if was.Button:IsDescendantOf(playerGui) and (was.Button.AbsolutePosition - was.At).Magnitude > 10 then return end
	restAt = UserInputService:GetMouseLocation()
	UISound.Play(was.Sound)
end)



local overAt, overPlace = 0, Vector2.zero
local function Over(button: GuiButton)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse or not InMenu() then return end
	local mouse = UserInputService:GetMouseLocation()
	if (mouse - restAt).Magnitude < 2 then return end
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or not Heard(button) then return end
	restAt = mouse
	local now, place = os.clock(), button.AbsolutePosition
	local redrawn = place == overPlace and now - overAt < 0.3
	overAt, overPlace = now, place
	if not redrawn then UISound.Play("Hover") end
end




local steppedAt = 0
local pushed, pushHeard = false, false

UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.Thumbstick1 then return end
	pushed = input.Position.Magnitude > 0.4
	if not pushed then pushHeard = false end
end)

UserInputService.InputBegan:Connect(function(input)
	if STEPS[input.KeyCode] then
		steppedAt = os.clock()
	elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
		local picked = GuiService.SelectedObject
		if picked and picked:IsA("GuiButton") and Heard(picked) then UISound.Play(SoundOf(picked)) end
	end
end)

GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local picked = GuiService.SelectedObject
	local now = os.clock()
	if not picked or not picked:IsA("GuiButton") then return end
	task.wait()
	local stepped = now - steppedAt < 0.2 or (pushed and not pushHeard)
	steppedAt, pushHeard = 0, pushed
	if stepped and InMenu() and Heard(picked) then UISound.Play("Hover") end
end)



local function Watch(thing: Instance)
	if not thing:IsA("GuiButton") then return end
	thing.MouseButton1Down:Connect(function() Press(thing) end)
	if UserInputService.MouseEnabled then thing.MouseEnter:Connect(function() Over(thing) end) end
end
playerGui.DescendantAdded:Connect(Watch)
for i, thing in playerGui:GetDescendants() do
	Watch(thing)
	if i % 1000 == 0 then task.wait() end
end
