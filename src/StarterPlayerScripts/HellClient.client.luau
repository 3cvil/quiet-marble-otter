


local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if not Hell.On() then return end

local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local HellFX = require(ReplicatedStorage.Client:WaitForChild("HellFX"))
local TopStack = require(ReplicatedStorage.Client:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer




if not game:IsLoaded() then game.Loaded:Wait() end
local okSettings, userSettings = pcall(function() return UserSettings():GetService("UserGameSettings") end)
local level = if okSettings then userSettings.SavedQualityLevel.Value else 0
local fx = HellFX.new(workspace, UIStyle.Touch() or level >= 1 and level <= 4)

local SHAKE = 0.35
local ZOOMED = 40
local failed = false
local Plan = HellFX.Plan
RunService:BindToRenderStep("HellFX", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	if failed then return end
	local camera = workspace.CurrentCamera
	local t = workspace:GetServerTimeNow()
	fx:Show(Lighting:GetAttribute("StudioScene") == nil)

	local dim = 2 ^ (-0.75 * math.max(Lighting.ExposureCompensation, 0))
	local ok, problem = pcall(fx.Step, fx, t, dt, camera.CFrame, if camera.FieldOfView < ZOOMED then 0.3 else 1, dim)
	if not ok then
		failed = true
		warn("[HellClient]", problem)
		return
	end
	local quake = Plan.Quake(t) * CameraFeel.Share
	local character = player.Character

	if quake > 0.01 and fx.On and camera.CameraType == Enum.CameraType.Custom and not (character and character:GetAttribute("GunADS")) then
		local much = math.rad(SHAKE) * quake
		camera.CFrame *= CFrame.Angles(Plan.Waver(t, 9, 1.5) * much, Plan.Waver(t, 9, 7.5) * much, Plan.Waver(t, 8, 13.5) * much)
	end
end)



local gui = UIStyle.Make("ScreenGui", { Name = "BanLine", ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local label = UIStyle.Label("", 13, { Name = "Left", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(300, 16),
	TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Center, Parent = gui })
TopStack.Track(label, 0)

local function Show()
	local ends, ref = player:GetAttribute("BanEnds"), player:GetAttribute("BanRef")
	gui.Enabled = type(ends) == "number" and not player:GetAttribute("HudCovered") and not player:GetAttribute("InMenu")
	if type(ends) ~= "number" then return end
	label.Text = Hell.Line(ends, workspace:GetServerTimeNow()) .. (if ref then "  |  Ref " .. tostring(ref) else "")
end
for _, name in { "BanEnds", "BanRef", "HudCovered", "InMenu" } do player:GetAttributeChangedSignal(name):Connect(Show) end
while true do
	Show()
	task.wait(10)
end
