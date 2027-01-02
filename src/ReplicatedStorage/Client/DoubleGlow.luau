--!strict



local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Celebrate = require(script.Parent:WaitForChild("Celebrate"))
local Notify = require(game:GetService("ReplicatedStorage"):WaitForChild("Notify"))
local UISound = require(script.Parent:WaitForChild("UISound"))

local DoubleGlow = {}

local GOLD, PALE, DEEP = Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 246, 214), Color3.fromRGB(214, 146, 36)
local WHITE = Color3.new(1, 1, 1)
local STAYS = 3.5
local PASSES = 5

local function Tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, way: Enum.EasingDirection?, delay: number?): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, way or Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	tween:Play()
	return tween
end

local function Sheen(dark: Color3, light: Color3): ColorSequence
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, dark), ColorSequenceKeypoint.new(0.42, dark), ColorSequenceKeypoint.new(0.5, light), ColorSequenceKeypoint.new(0.58, dark), ColorSequenceKeypoint.new(1, dark) })
end

local function Block(name: string, colour: Color3, props: { [string]: any }): Frame
	local block = Instance.new("Frame")
	block.Name, block.BackgroundColor3, block.BorderSizePixel, block.Active = name, colour, 0, false
	for key, value in props do (block :: any)[key] = value end
	return block
end



function DoubleGlow.Say(gui: ScreenGui, under: string)
	Notify.Card({ { Text = "Double time", Size = 18, Color = GOLD }, { Text = under, Size = 14 } }, STAYS)
	Celebrate.Gold(gui)
	Celebrate.Ring()
	UISound.Play("Double")
end




function DoubleGlow.Box(box: Frame): (boolean, number) -> ()
	local gold = Block("Gold", WHITE, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.78, Visible = false, ZIndex = box.ZIndex, Parent = box })
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 4), gold
	local gradient = Instance.new("UIGradient")
	gradient.Color, gradient.Rotation, gradient.Offset, gradient.Parent = Sheen(DEEP, PALE), 20, Vector2.new(-1, 0), gold
	local bar = Block("Left", GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -1), Size = UDim2.new(1, -8, 0, 2), Visible = false, ZIndex = box.ZIndex + 1, Parent = box })
	local lit, passed = false, 0
	return function(on: boolean, left: number)
		bar.Size = UDim2.new(left, -8 * left, 0, 2)
		if on ~= lit then
			lit, gold.Visible, bar.Visible = on, on, on
			passed = 0
		end
		if on and not GuiService.ReducedMotionEnabled and os.clock() - passed >= PASSES then
			passed = os.clock()
			gradient.Offset = Vector2.new(-1, 0)
			Tween(gradient, 1.1, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end
end

return DoubleGlow
