--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(script.Parent.Parent:WaitForChild("TvSize"))

local Words = {}
local gui: ScreenGui? = nil
local word: TextLabel

local function Gui(): ScreenGui
	local have = gui
	if have and have.Parent then return have end
	local new = UIStyle.Make("ScreenGui", { Name = "ToyWords", ResetOnSpawn = false, DisplayOrder = 40, Enabled = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	word = UIStyle.Label("", 22, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.fromOffset(420, 28), TextXAlignment = Enum.TextXAlignment.Center, Parent = new })
	TvSize.Grow(word, TvSize.Hud)
	gui = new
	return new
end

function Words.Say(text: string, colour: Color3)
	local screen = Gui()
	word.Text, word.TextColor3 = text, colour
	screen.Enabled = true
end
function Words.Off()
	if gui then word.Text = "" end
end
Words.Gui = Gui

return Words
