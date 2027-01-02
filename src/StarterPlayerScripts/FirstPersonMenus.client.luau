

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local IsFirstPerson = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("IsFirstPerson"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ZOOM_OUT = 10

local MENUS = {
	GunStore = true, ClothingStore = true, AdminMenu = true, DailyRewards = true, ATMHack = true, HomeGame = true, WorldMap = true,
	SafeMenu = true, HomeMenu = true, HomePanel = true, CarDealer = true, NPCMenu = true, FleaMenu = true, MachineMenu = true,
}

local zooming = false
local function ZoomOut()
	if zooming or not IsFirstPerson(player.Character) then return end
	zooming = true
	local min = player.CameraMinZoomDistance
	player.CameraMinZoomDistance = math.min(ZOOM_OUT, player.CameraMaxZoomDistance)

	RunService.RenderStepped:Wait()
	RunService.RenderStepped:Wait()
	player.CameraMinZoomDistance = min
	zooming = false
end

local function Watch(gui: Instance)
	if not (gui:IsA("ScreenGui") and MENUS[gui.Name]) then return end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then ZoomOut() end
	end)
end
for _, gui in playerGui:GetDescendants() do Watch(gui) end
playerGui.DescendantAdded:Connect(Watch)

player:GetAttributeChangedSignal("InMenu"):Connect(function()
	if player:GetAttribute("InMenu") then ZoomOut() end
end)
