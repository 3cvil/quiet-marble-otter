

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))

local WarningText = {}

local label: TextLabel? = nil
local shown = 0

local function Label(): TextLabel
	if label and label.Parent and label.Parent.Parent then return label end
	local gui = Instance.new("ScreenGui")
	gui.Name = "WarningText"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.new(0.5, 0, 1, if TvSize.On() then -230 else -130)
	text.Size = UDim2.new(1, 0, 0, 28)
	text.FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold)
	text.TextSize = 20
	text.TextColor3 = Color3.fromRGB(235, 64, 64)
	text.TextTransparency = 1
	TvSize.Grow(text, TvSize.Hud)
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Transparency = 1
	stroke.Parent = text
	label = text
	return text
end

function WarningText.Show(message: string, seconds: number?)
	local text = Label()
	local stroke = text:FindFirstChildOfClass("UIStroke") :: UIStroke
	shown += 1
	local id = shown
	text.Text = message
	TweenService:Create(text, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0.35 }):Play()
	task.delay(seconds or 2.5, function()
		if shown ~= id then return end
		TweenService:Create(text, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	end)
end




local OVERHEAD_OFFSET = Vector3.new(0, 2.65, 0)
local overhead: BillboardGui? = nil
local overheadShown = 0
local OVERHEAD_RED = Color3.fromRGB(230, 95, 95)
local function Overhead(): TextLabel?
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not head then return nil end
	if not (overhead and overhead.Adornee == head and overhead.Parent) then
		if overhead then overhead:Destroy() end
		local gui = Instance.new("BillboardGui")
		gui.Name = "OverheadWarning"
		gui.Adornee = head
		gui.Size = UDim2.fromScale(5.4, 0.55)
		gui.StudsOffsetWorldSpace = OVERHEAD_OFFSET
		gui.LightInfluence = 0
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold)
		text.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 20
		cap.Parent = text
		text.TextTransparency = 1
		text.TextStrokeTransparency = 1
		text.Parent = gui
		overhead = gui
	end
	return (overhead :: BillboardGui):FindFirstChildOfClass("TextLabel")
end

function WarningText.ShowOverhead(message: string, seconds: number?)
	local text = Overhead()
	if not text then return WarningText.Show(message, seconds) end
	overheadShown += 1
	local id = overheadShown
	text.Text, text.TextColor3 = message, OVERHEAD_RED
	TweenService:Create(text, TweenInfo.new(0.2), { TextTransparency = 0.3, TextStrokeTransparency = 0.75 }):Play()
	task.delay(seconds or 2.5, function()
		if overheadShown ~= id then return end
		TweenService:Create(text, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end

return WarningText
