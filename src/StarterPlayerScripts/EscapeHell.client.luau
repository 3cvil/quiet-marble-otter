


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if not Hell.On() then return end

local Client = ReplicatedStorage:WaitForChild("Client")
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local TopStack = require(Client:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()

local RED = Color3.fromRGB(240, 100, 95)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")



local hud = UIStyle.Make("ScreenGui", { Name = "EscapeHell", ResetOnSpawn = false, DisplayOrder = 3, Parent = playerGui })
local button = UIStyle.WordButton("Escape hell", { Name = "Escape", TextColor3 = RED, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(132, if UIStyle.Touch() then 44 else 24), Parent = hud })
TopStack.Track(button, 0.5)

local function Show() hud.Enabled = not player:GetAttribute("HudCovered") and not player:GetAttribute("InMenu") end
for _, name in { "HudCovered", "InMenu" } do player:GetAttributeChangedSignal(name):Connect(Show) end
Show()



local gui = UIStyle.Make("ScreenGui", { Name = "EscapeHellOffer", ResetOnSpawn = false, DisplayOrder = 30, Parent = playerGui })
local window, title = UIStyle.Window("Escape hell", { Name = "Offer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(300, 168), Active = true, Visible = false, Parent = gui })
title.Size = UDim2.new(1, -76, 0, 28)
local x = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = window }, true)
local line = UIStyle.Label("", 17, { Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 44), TextWrapped = true, Parent = window })
local buy = UIStyle.TextButton("", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -32, 0, 44), Parent = window })
buy:SetAttribute("PadFirst", true)
require(Client:WaitForChild("MenuPrompts"))(window, "Visible")

local joked = false
local function Close() window.Visible = false end
local function Open()
	joked = false
	line.Text, line.TextColor3 = "Price: your soul", THEME.Button.Color
	buy.Text = "Buy"
	window.Visible = true
end
buy.Activated:Connect(function()
	if joked then Close() return end
	joked = true
	line.Text, line.TextColor3 = "Joking! Don't break the rules.", RED
	buy.Text = "OK"
end)
x.Activated:Connect(Close)
require(Client:WaitForChild("PadClose"))(window, "Visible", Close)

local function Toggle() if window.Visible then Close() else Open() end end
button.Activated:Connect(Toggle)
HudActions.Register("Escape hell", 0, Toggle)
