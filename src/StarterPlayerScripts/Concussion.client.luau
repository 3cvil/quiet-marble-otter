


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local DAZED: ScreenGrade.Look = { Saturation = -0.7, Contrast = 0.15, Tint = Color3.fromRGB(255, 215, 190), Blur = 9 }

local amount = 0

RunService:BindToRenderStep("Concussion", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local left = (character and character:GetAttribute("ConcussedUntil") or 0) - workspace:GetServerTimeNow()
	local target = if humanoid and humanoid.Health > 0 and left > 0 then math.min(left, 1) else 0
	amount += (target - amount) * math.min(dt * (if target > amount then 10 else 3), 1)
	if amount <= 0.01 then return ScreenGrade.Set("Dazed", DAZED, 0) end

	local t, sway = os.clock(), CameraFeel.Share
	ScreenGrade.Set("Dazed", DAZED, amount * (1 - 0.3 * sway * (1 - math.abs(math.sin(t * 2.2)))))
	if Camera.CameraType == Enum.CameraType.Custom then Camera.CFrame *= CFrame.Angles(0, 0, math.rad(1.6 * amount * sway * math.sin(t * 1.7))) end
end)
