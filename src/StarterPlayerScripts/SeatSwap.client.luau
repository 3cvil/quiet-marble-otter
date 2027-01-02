--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CarExit = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarExit"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local PromptWants = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptWants"))
local RailKey = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("RailKey"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local GameInputs = require(script.Parent:WaitForChild("GameInputs"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SeatSwap") :: RemoteEvent

local player = Players.LocalPlayer

local function Seat(): BasePart?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return if CarExit.CarOf(seat) then seat else nil
end
local function Swap()
	if Seat() then remote:FireServer() end
end

local pressedAt: number? = nil
GameInputs.Pressed("Seat", function()
	if RailKey.Shared(player.Character) then pressedAt = os.clock() else Swap() end
end)
GameInputs.Released("Seat", function()
	if pressedAt and os.clock() - pressedAt < RailKey.HOLD then Swap() end
	pressedAt = nil
end)

local padAt: number?, tap = nil, 0
UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.KeyCode ~= Enum.KeyCode.ButtonY or player:GetAttribute("PadMenu") then return end
	local prompt = PromptWants(Enum.KeyCode.ButtonY)
	if not prompt then Swap() elseif prompt.HoldDuration > 0 then padAt, tap = os.clock(), math.min(prompt.HoldDuration, RailKey.HOLD) end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode ~= Enum.KeyCode.ButtonY then return end
	if padAt and os.clock() - padAt < tap then Swap() end
	padAt = nil
end)



local SMALL_SCREEN, SMALL_SCALE = 500, 0.8
local gui = UIStyle.Make("ScreenGui", { Name = "SeatSwap", ResetOnSpawn = false, DisplayOrder = 4, Enabled = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, Parent = player:WaitForChild("PlayerGui") })
local scale = UIStyle.Make("UIScale", { Parent = gui })
local button = UIStyle.Make("TextButton", { Name = "Swap", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -45, 1, -325),
	Size = UDim2.fromOffset(70, 70), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5, BorderSizePixel = 0, Text = "", Parent = gui }, {
	UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }),
	UIStyle.Make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	UIStyle.Make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.56, 0.56), Image = "rbxassetid://128107278572905", ScaleType = Enum.ScaleType.Fit }),
})
UIStyle.Follow(button)
button:AddTag("KeepClear")
button.Activated:Connect(Swap)

local function Others(seat: BasePart): boolean
	local car = CarExit.CarOf(seat)
	local seats = car and car:FindFirstChild("PassengerSeats", true)
	return seats ~= nil and #seats:GetChildren() > 0
end


local PLACE = button.Position
local GAP = 12
local function Lift(): number?
	local corner, size, live = HudLayout.Rect("Fire")
	if not (live and corner and size) then return nil end
	local face = button.Size.Y.Offset * scale.Scale
	local top = gui.AbsolutePosition.Y + gui.AbsoluteSize.Y + PLACE.Y.Offset * scale.Scale
	local right = gui.AbsolutePosition.X + gui.AbsoluteSize.X + PLACE.X.Offset * scale.Scale
	if corner.Y >= top + face or corner.Y + size.Y <= top or corner.X >= right or corner.X + size.X <= right - face then return nil end
	return (corner.Y - GAP - gui.AbsolutePosition.Y) / scale.Scale - button.Size.Y.Offset
end

while true do
	local seat = if UIStyle.Touch() then Seat() else nil
	local lift = if seat then Lift() else nil
	button.Position = if lift then UDim2.new(1, PLACE.X.Offset, 0, lift) else PLACE
	gui.Enabled = seat ~= nil and Others(seat) and not player:GetAttribute("HudCovered") and not player:GetAttribute("ListOverBar") and not player:GetAttribute("MenuOpen")
		and not player:GetAttribute("GunAtPedals")
		and not (lift and player:GetAttribute("TrayOpen"))
	scale.Scale = if math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) < SMALL_SCREEN then SMALL_SCALE else 1
	task.wait(0.3)
end
