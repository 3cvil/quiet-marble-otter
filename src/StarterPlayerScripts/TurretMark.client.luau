
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local TurretPose = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TurretPose"))

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local gui = Instance.new("ScreenGui")
gui.Name = "TurretMark"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
local ring = Instance.new("Frame")
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Size = UDim2.fromOffset(22, 22)
ring.BackgroundTransparency = 1
ring.Parent = gui
Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
local line = Instance.new("UIStroke")
line.Thickness = 2
line.Color = Color3.new(1, 1, 1)
line.Parent = ring

RunService.RenderStepped:Connect(function()
	local character = LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not GunSpread.Mounted(character) then
		gui.Enabled = false
		return
	end
	local point, off = TurretPose.Aim(character, head.Position, Mouse.Hit.Position)
	local screen, shown = workspace.CurrentCamera:WorldToViewportPoint(point)
	gui.Enabled = shown and off > 1.5
	ring.Position = UDim2.fromOffset(screen.X, screen.Y)
end)
