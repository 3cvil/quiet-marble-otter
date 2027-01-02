




local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))

local LIFT = 48
local SMALL = 700


local MAXIMISED = 1.86

local LIFTED = { Toolbar = true, Minimap = true, GunHud = true, HudSkin = true, Phone = true, ThrowableCount = true, HudArea = true }

local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local settings = UserSettings():GetService("UserGameSettings")

local function Lift(): number
	if TvSize.On() then return math.round(workspace.CurrentCamera.ViewportSize.Y * 0.05) - 10 end
	local computer = UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not GuiService:IsTenFootInterface()
	if not computer or settings:InFullScreen() then return 0 end
	local view = workspace.CurrentCamera.ViewportSize
	return if view.Y < SMALL or view.X / view.Y > MAXIMISED then 0 else LIFT
end

local function Apply(gui: Instance)
	if not gui:IsA("ScreenGui") or not LIFTED[gui.Name] then return end
	local pad = gui:FindFirstChild("WindowLift")
	if not pad then
		pad = Instance.new("UIPadding")
		pad.Name = "WindowLift"
		pad.Parent = gui
	end
	pad.PaddingBottom = UDim.new(0, Lift())
end
local function ApplyAll()
	for _, gui in PlayerGui:GetChildren() do Apply(gui) end
end

PlayerGui.ChildAdded:Connect(Apply)
settings.FullscreenChanged:Connect(ApplyAll)
TvSize.Changed(ApplyAll)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ApplyAll)
UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(ApplyAll)
ApplyAll()
