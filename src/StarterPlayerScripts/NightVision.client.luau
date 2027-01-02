


local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local SkyOver = require(ReplicatedStorage.Client:WaitForChild("SkyOver"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local ToggleRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("NightVision")
local LocalPlayer = Players.LocalPlayer

local NIGHT_EXPOSURE, DAY_EXPOSURE = 2.4, 0.9
local WARM_UP = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GRAIN_EVERY = 1 / 20

local GREEN: ScreenGrade.Look = { Saturation = -1, Contrast = 0.12, Tint = Color3.fromRGB(110, 255, 130) }

local gui = Instance.new("ScreenGui")
gui.Name = "NightVision"
gui.ScreenInsets, gui.ResetOnSpawn = Enum.ScreenInsets.None, false
gui.DisplayOrder = -3
gui.Enabled = false
local grain = Instance.new("ImageLabel")
grain.Image = "rbxassetid://128283913672587"
grain.ScaleType, grain.TileSize = Enum.ScaleType.Tile, UDim2.fromOffset(384, 384)
grain.Size, grain.BackgroundTransparency, grain.ImageTransparency = UDim2.new(1, 384, 1, 384), 1, 0.82
grain.Parent = gui
local edge = Instance.new("ImageLabel")
edge.Image = "rbxassetid://86744988708496"
edge.Size, edge.BackgroundTransparency, edge.ZIndex = UDim2.fromScale(1, 1), 1, 2
edge.Parent = gui
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local switch = Instance.new("Sound")
switch.Name = "NightVisionSwitch"
switch.SoundId, switch.Volume = "rbxassetid://376178316", 0.35
switch.Parent = SoundService


local touchGui = UIStyle.Make("ScreenGui", { Name = "GogglesButton", ResetOnSpawn = false, Enabled = false, Parent = LocalPlayer.PlayerGui })
local button = UIStyle.Make("TextButton", { Name = "Button", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -240, 1, -230),
	Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 0.5, BorderSizePixel = 0, Text = "", Parent = touchGui }, {
	UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }),
	UIStyle.Make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	UIStyle.Make("TextLabel", { Name = "Title", BackgroundTransparency = 1, FontFace = UIStyle.Current().Bold, Text = "Night vision" }),
})
UIStyle.Follow(button)
button.Activated:Connect(function() ToggleRE:FireServer() end)
local function Paint(on: boolean)
	button.BackgroundColor3 = if on then Color3.fromRGB(205, 170, 90) else Color3.new(0, 0, 0)
	button.Title.TextColor3 = if on then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
end
Paint(false)

local function Exposure(): number
	local clock = Lighting.ClockTime
	local day = math.clamp(math.min((clock - 5.6) / 1.4, (18.6 - clock) / 1.8), 0, 1)
	local _, share = SkyOver.Get()
	return (NIGHT_EXPOSURE + (DAY_EXPOSURE - NIGHT_EXPOSURE) * day) * (1 - share)
end

local drawing: RBXScriptConnection? = nil
local function Show(on: boolean)
	if on == (drawing ~= nil) then return end
	switch:Play()
	Paint(on)
	ScreenGrade.Set("NightVision", GREEN, if on then 1 else 0)
	gui.Enabled = on
	if on then
		local nextGrain, started = 0, os.clock()
		drawing = RunService.RenderStepped:Connect(function()

			Lighting.ExposureCompensation = Exposure() * TweenService:GetValue(math.min((os.clock() - started) / WARM_UP.Time, 1), WARM_UP.EasingStyle, WARM_UP.EasingDirection)
			if os.clock() >= nextGrain then
				nextGrain = os.clock() + GRAIN_EVERY
				grain.Position = UDim2.fromOffset(-math.random(0, 383), -math.random(0, 383))
			end
		end)
	else
		(drawing :: RBXScriptConnection):Disconnect()
		drawing = nil
		Lighting.ExposureCompensation = 0
	end
end

local function Watch(character: Model)
	local function Check()
		if LocalPlayer.Character == character then Show(character:GetAttribute("NightVision") == true) end
	end
	character:GetAttributeChangedSignal("NightVision"):Connect(Check)
	Check()
end
LocalPlayer.CharacterAdded:Connect(Watch)
LocalPlayer.CharacterRemoving:Connect(function() Show(false) end)
if LocalPlayer.Character then Watch(LocalPlayer.Character) end

local carried = false
local function Bind()
	ContextActionService:UnbindAction("NightVision")
	if not carried then return end
	ContextActionService:BindAction("NightVision", function(_, state)
		if state == Enum.UserInputState.Begin then ToggleRE:FireServer() end
		return Enum.ContextActionResult.Pass
	end, false, PlayerSettings.Key("NightVision"))
end
PlayerSettings.Changed:Connect(Bind)

while true do
	local backpack, character = LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character
	local now = (backpack and backpack:FindFirstChild("Night Vision Goggles") or character and character:FindFirstChild("Night Vision Goggles")) ~= nil
	if now ~= carried then
		carried = now
		Bind()
	end
	touchGui.Enabled = carried and UIStyle.Touch() and not LocalPlayer:GetAttribute("MenuOpen")
	task.wait(0.5)
end
