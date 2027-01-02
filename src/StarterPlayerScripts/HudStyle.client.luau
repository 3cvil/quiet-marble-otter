
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local THEME = UIStyle.Current()

local function IsHudBox(object)
	if not object:IsA("Frame") or object.BackgroundTransparency < 0.9 or object.BackgroundTransparency > 0.99 then return false end
	local stroke = object:FindFirstChildOfClass("UIStroke")
	return stroke ~= nil and stroke.Thickness > 1.5 and stroke.Name ~= "StyleOutline"
end

local RED = Color3.fromRGB(176, 28, 32)
local function Near(a: Color3, b: Color3) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.15 end


local function OldButtonColour(object)
	if not (object:IsA("GuiObject") and object.BackgroundTransparency > 0.7 and object.BackgroundTransparency < 0.85) then return nil end
	if Near(object.BackgroundColor3, Color3.new(0, 1, 0)) then return "Yes" end
	if Near(object.BackgroundColor3, Color3.new(1, 0, 0)) then return "No" end
	return nil
end

local function Restyle(object)
	if object:FindFirstAncestor("Rolling") then return end
	local old = OldButtonColour(object)
	if old == "Yes" then
		UIStyle.Dress(object, THEME.Button)
		for _, text in object:GetDescendants() do if text:IsA("TextLabel") then text.TextColor3 = THEME.Button.TextColor end end
		if object:IsA("TextButton") then object.TextColor3 = THEME.Button.TextColor end
	elseif old == "No" then
		UIStyle.Dress(object, { Color = RED, Transparency = 0, Corner = THEME.Button.Corner })
	elseif object:IsA("Frame") and Near(object.BackgroundColor3, Color3.new(1, 1, 1)) and object.BackgroundTransparency >= 0.88 and object.BackgroundTransparency < 0.99
		and not object:FindFirstChildOfClass("UIStroke") and object.Parent and object.Parent:IsA("ScreenGui") then
		UIStyle.Dress(object, THEME.HudBox or THEME.Panel)
	end
	if (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) and object.FontFace.Family:find("SourceSans") then
		object.FontFace = Font.new(THEME.Family, if object.FontFace.Weight == Enum.FontWeight.Regular then Enum.FontWeight.Medium else object.FontFace.Weight)
	end
	if IsHudBox(object) then
		object:FindFirstChildOfClass("UIStroke"):Destroy()
		UIStyle.Dress(object, THEME.HudBox)
	elseif (object:IsA("TextLabel") or object:IsA("TextButton")) and object.FontFace.Family == "rbxassetid://16658237174" then
		object.FontFace = Font.new(THEME.Family, object.FontFace.Weight)
		local stroke = object:FindFirstChildOfClass("UIStroke")
		if stroke and stroke.Color == Color3.new(0, 0, 0) then
			if THEME.TextStroke then
				stroke.Transparency = THEME.TextStroke.Transparency
			else
				stroke.Enabled = false
			end
		end
	end
end

local function Watch(gui)
	if not THEME.HudBox or not StarterGui:FindFirstChild(gui.Name) then return end
	for _, object in gui:GetDescendants() do Restyle(object) end
	gui.DescendantAdded:Connect(function(object) task.defer(Restyle, object) end)
end
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, gui in playerGui:GetChildren() do Watch(gui) end
playerGui.ChildAdded:Connect(Watch)
