--!strict


local StealArt = {}

local WHITE = Color3.new(1, 1, 1)

local function Put(class: string, ui: any, parent: Instance, x: number, y: number, wide: number, tall: number, colour: Color3, round: number?, props: { [string]: any }?): any
	local shape = ui.Make(class, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = colour, BorderSizePixel = 0 })
	for name, value in props or {} do shape[name] = value end
	ui.Round(shape, if round then UDim.new(0, round) else nil)
	shape.Parent = parent
	return shape
end

function StealArt.Shape(...: any): any return Put("Frame", ...) end

function StealArt.Picture(...: any): any return Put("CanvasGroup", ...) end

function StealArt.Move(shape: any, x: number, y: number)
	shape.Position = UDim2.new(0.5, x, 0.5, y)
end


function StealArt.Shade(ui: any, object: Instance, dark: number, turn: number?)
	ui.Make("UIGradient", { Rotation = turn or 90, Color = ColorSequence.new(WHITE, Color3.new(dark, dark, dark)), Parent = object })
end

function StealArt.Tube(ui: any, object: Instance, dark: number, turn: number?)
	local edge = Color3.new(dark, dark, dark)
	ui.Make("UIGradient", { Rotation = turn or 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, edge), ColorSequenceKeypoint.new(0.35, WHITE), ColorSequenceKeypoint.new(0.55, WHITE), ColorSequenceKeypoint.new(1, edge) }), Parent = object })
end


function StealArt.Stretch(shape: any, from: Vector2, to: Vector2, thick: number)
	local by, middle = to - from, (from + to) / 2
	shape.Position = UDim2.new(0.5, middle.X, 0.5, middle.Y)
	shape.Size = UDim2.fromOffset(by.Magnitude + thick, thick)
	shape.Rotation = math.deg(math.atan2(by.Y, by.X))
end


function StealArt.Word(ui: any, x: number): (string, Color3) -> ()
	local word = ui.Label("", 22, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 26), Size = UDim2.fromOffset(104, 32), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 25, Parent = ui.Body })
	ui.Round(word)
	local said = 0
	return function(text: string, colour: Color3)
		said += 1
		local mine = said
		word.Text, word.TextColor3, word.Visible = text, colour, true
		task.delay(0.7, function() if said == mine then word.Visible = false end end)
	end
end

return StealArt
