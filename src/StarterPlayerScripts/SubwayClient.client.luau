
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIStyle = require(ReplicatedStorage.UIStyle)
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local MenuPrompts = require(ReplicatedStorage.Client.MenuPrompts)
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Subway")
local player = Players.LocalPlayer

local ROW, GAP, TOP = 38, 6, 48
local MOVED, LOADING = 20, 10
local REACH = 16

local gui = UIStyle.Make("ScreenGui", { Name = "Subway", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 20, Parent = player:WaitForChild("PlayerGui") })
local fade = UIStyle.Make("Frame", { Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 10, Parent = gui })
local rideText = UIStyle.Label("", 28 * TvSize.Hud(), { Position = UDim2.fromScale(0, 0.45), Size = UDim2.fromScale(1, 0.1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 11, Parent = gui })

local panel, title = UIStyle.Window("", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, Parent = gui })
title.Size, title.TextTruncate = UDim2.new(1, -76, 0, 28), Enum.TextTruncate.AtEnd
local scale = UIStyle.Make("UIScale", { Parent = panel })
local list = UIStyle.Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, TOP), Size = UDim2.new(1, -24, 1, -TOP - 52), Parent = panel },
	{ UIStyle.Make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }) })
local done = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(110, 32), Parent = panel }, true)
MenuPrompts(panel, "Visible")

local openedAt: Vector3? = nil
local function Root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function Close()
	panel.Visible = false
	openedAt = nil
end
done.Activated:Connect(Close)
UIStyle.CloseButton(panel, Close)
require(ReplicatedStorage.Client.PadClose)(panel, "Visible", Close)

local function Open(here: string, stations)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end

	local touch = UIStyle.Touch()
	local top, rowHigh, gap, under = if touch then 54 else TOP, if touch then 44 else ROW, if touch then 4 else GAP, if touch then 8 else 52
	done.Visible = not touch
	list.Position, list.Size = UDim2.fromOffset(12, top), UDim2.new(1, -24, 1, -top - under)
	list.UIListLayout.Padding = UDim.new(0, gap)
	local rows = 0
	for _, station in stations do
		if station.name ~= here then
			rows += 1
			local row = UIStyle.Row("TextButton", { LayoutOrder = rows, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, rowHigh), Parent = list })
			UIStyle.Label(station.name, 16, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -84, 1, 0), Parent = row })
			UIStyle.Label("$" .. station.price, 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 60, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
			row.Activated:Connect(function()
				Close()
				remote:FireServer("Ride", station.name)
			end)
		end
	end
	title.Text = here
	local height = top + rows * (rowHigh + gap) + under
	panel.Size = UDim2.fromOffset(300, height)
	scale.Scale = math.min(TvSize.Window(), (workspace.CurrentCamera.ViewportSize.Y - 24) / height)
	local root = Root()
	openedAt = root and root.Position
	panel.Visible = true
end

local function FadeTo(alpha: number, seconds: number)
	local tween = TweenService:Create(fade, TweenInfo.new(seconds), { BackgroundTransparency = alpha })
	tween:Play()
	return tween
end


local function Arrive(from: Vector3?, within: number)
	GuiService:SetGameplayPausedNotificationEnabled(false)
	local ends = os.clock() + within
	while from and os.clock() < ends do
		local root = Root()
		if not root or (root.Position - from).Magnitude > MOVED then break end
		task.wait()
	end
	task.wait(0.15)
	ends = os.clock() + LOADING
	while player.GameplayPaused and os.clock() < ends do task.wait() end
	GuiService:SetGameplayPausedNotificationEnabled(true)
end

remote.OnClientEvent:Connect(function(action, a, b)
	local root = Root()
	local from = root and root.Position
	if action == "Fade" then
		FadeTo(0, a).Completed:Wait()
		Arrive(from, 2)
		FadeTo(1, a)
	elseif action == "Open" then
		Open(a, b)
	elseif action == "Ride" then
		rideText.Text = a
		FadeTo(0, 0.5).Completed:Wait()
		Arrive(from, b + 2)
		rideText.Text = ""
		FadeTo(1, 0.6)
	end
end)


while true do
	task.wait(0.25)
	if openedAt then
		local root = Root()
		if not root or (root.Position - openedAt).Magnitude > REACH then Close() end
	end
end
