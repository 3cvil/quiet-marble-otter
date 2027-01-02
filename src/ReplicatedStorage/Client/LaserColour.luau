

local UserInputService = game:GetService("UserInputService")

local GunMods = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMods"))
local DragCursor = require(game:GetService("ReplicatedStorage"):WaitForChild("DragCursor"))
local PadSlider = require(script.Parent:WaitForChild("PadSlider"))

local LaserColour = {}

local function Rainbow(): ColorSequence
	local points = {}
	for i = 0, 12 do table.insert(points, ColorSequenceKeypoint.new(i / 12, Color3.fromHSV((i / 12) % 1, 1, 1))) end
	return ColorSequence.new(points)
end


function LaserColour.Build(row: GuiObject, list: ScrollingFrame, tool: Instance, remote: RemoteEvent, left: number, right: number)
	local hue, strength = GunMods.LaserTone(tool)

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint, swatch.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
	swatch.Size, swatch.BorderSizePixel = UDim2.fromOffset(30, 30), 0
	swatch.ZIndex = row.ZIndex + 1
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(1, 0), swatch
	swatch.Parent = row

	local bars = {}
	local function Draw()
		swatch.BackgroundColor3 = Color3.fromHSV(hue, strength, 1)
		bars[1].Knob.Position = UDim2.fromScale(hue, 0.5)
		bars[2].Knob.Position = UDim2.fromScale(strength, 0.5)
		bars[2].Shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hue, 1, 1))
		tool:SetAttribute("LaserHue", hue)
		tool:SetAttribute("LaserStrength", strength)
	end
	local function Send() remote:FireServer(tool, hue, strength) end

	for i = 1, 2 do
		local hit = Instance.new("TextButton")
		hit.Text, hit.AutoButtonColor, hit.BackgroundTransparency = "", false, 1
		hit.Position, hit.Size = UDim2.new(0, left, 0.5, (i - 2) * 24), UDim2.new(1, -left - right, 0, 24)
		hit.ZIndex = row.ZIndex + 1
		local bar = Instance.new("Frame")
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5), UDim2.new(1, 0, 0, 8)
		bar.BackgroundColor3, bar.BorderSizePixel, bar.ZIndex = Color3.new(1, 1, 1), 0, row.ZIndex + 1
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(1, 0), bar
		local shade = Instance.new("UIGradient")
		if i == 1 then shade.Color = Rainbow() end
		shade.Parent = bar
		local knob = Instance.new("Frame")
		knob.AnchorPoint, knob.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(6, 18)
		knob.BackgroundColor3, knob.BorderSizePixel, knob.ZIndex = Color3.new(1, 1, 1), 0, row.ZIndex + 2
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.Parent = Color3.new(0, 0, 0), 1, knob
		corner:Clone().Parent = knob
		bar.Parent = hit
		knob.Parent = hit
		bars[i] = { Knob = knob, Shade = shade }

		local function Put(value: number)
			value = math.clamp(value, 0, 1)
			if i == 1 then hue = value else strength = value end
			Draw()
		end
		DragCursor.Watch(hit)
		hit.InputBegan:Connect(function(input)
			if input.UserInputState ~= Enum.UserInputState.Begin then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local function To(x: number) Put((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1)) end
			list.ScrollingEnabled = false
			DragCursor.Grab("LaserColour", true)
			To(input.Position.X)
			local moved, ended
			moved = UserInputService.InputChanged:Connect(function(change)
				if not hit.Parent then return end
				if change == input or (input.UserInputType == Enum.UserInputType.MouseButton1 and change.UserInputType == Enum.UserInputType.MouseMovement) then
					To(change.Position.X)
				end
			end)
			ended = UserInputService.InputEnded:Connect(function(done)
				if done ~= input and done.UserInputType ~= input.UserInputType then return end
				moved:Disconnect()
				ended:Disconnect()
				list.ScrollingEnabled = true
				DragCursor.Grab("LaserColour", false)
				Send()
			end)
		end)
		PadSlider.Watch(hit, function(push) Put((if i == 1 then hue else strength) + push * 0.04) end, Send)
		hit.Parent = row
	end
	Draw()
end

return LaserColour
