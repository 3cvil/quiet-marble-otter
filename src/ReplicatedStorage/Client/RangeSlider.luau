


local UserInputService = game:GetService("UserInputService")

local Options = require(game:GetService("ReplicatedStorage"):WaitForChild("CharacterOptions"))
local DragCursor = require(game:GetService("ReplicatedStorage"):WaitForChild("DragCursor"))
local UIStyle = require(game:GetService("ReplicatedStorage"):WaitForChild("UIStyle"))
local PadSlider = require(script.Parent:WaitForChild("PadSlider"))

local WHITE = Color3.new(1, 1, 1)
local New = UIStyle.Make
local function Corner(pixels: number) return New("UICorner", { CornerRadius = UDim.new(0, pixels) }) end

return function(body: GuiObject, range: any, connections: { RBXScriptConnection }, get: () -> number, send: (number) -> ()): () -> ()
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 18), Parent = body })
	local track = New("TextButton", {
		Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(60, 60, 66),
		Size = UDim2.new(1, -36, 0, 8), Position = UDim2.fromOffset(14, 14), Parent = body,
		Selectable = false,
	}, { Corner(4) })
	local fill = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.2, Size = UDim2.fromScale(0.5, 1), Parent = track }, { Corner(4) })
	local knob = New("Frame", {
		BackgroundColor3 = WHITE, Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2, Parent = track,
	}, { Corner(13) })
	local hit = New("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.5, -22), ZIndex = 3, Parent = track })
	local function End(text: string, props)
		local label = New("TextLabel", { BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = UIStyle.Current().Font, TextSize = 15, TextTransparency = 0.35 })
		for key, value in props do label[key] = value end
	end
	End(range.Low, { TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, 0, 0, 20), Position = UDim2.fromOffset(4, 42), Parent = body })
	End(range.High, { TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.5, -8, 0, 20), Position = UDim2.new(0.5, -14, 0, 42), Parent = body })

	local function Place(value: number)
		local alpha = math.clamp((value - range.Min) / (range.Max - range.Min), 0, 1)
		knob.Position = UDim2.fromScale(alpha, 0.5)
		fill.Size = UDim2.fromScale(alpha, 1)
	end
	local sentAt, pending = 0, nil :: number?
	local function Send(value: number, force: boolean)
		pending = value
		if force or os.clock() - sentAt >= 0.1 then
			sentAt = os.clock()
			pending = nil
			send(value)
		end
	end
	local function ValueAt(x: number): number
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		return math.round((range.Min + alpha * (range.Max - range.Min)) / Options.STEP) * Options.STEP
	end
	local nudge = math.max(Options.STEP, (range.Max - range.Min) / 20)
	PadSlider.Watch(hit, function(push)
		local value = math.clamp((pending or get()) + push * nudge, range.Min, range.Max)
		value = math.round(value / Options.STEP) * Options.STEP
		Place(value)
		Send(value, false)
	end, function()
		if pending then Send(pending, true) end
	end)
	local held = false
	DragCursor.Watch(hit)
	hit.InputBegan:Connect(function(input)
		if input.UserInputState ~= Enum.UserInputState.Begin then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			held = true
			DragCursor.Grab(hit, true)
			local value = ValueAt(input.Position.X)
			Place(value)
			Send(value, false)
		end
	end)
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if held and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local value = ValueAt(input.Position.X)
			Place(value)
			Send(value, false)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if held and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			held = false
			DragCursor.Grab(hit, false)
			Send(pending or get(), true)
		end
	end))
	return function()
		if not held then Place(get()) end
	end
end
