
local DayNight = require(game:GetService("ReplicatedStorage"):WaitForChild("DayNight"))
local TvSize = require(script.Parent.Parent:WaitForChild("TvSize"))

local RGB = Color3.fromRGB
local BLACK, WHITE, SOFT, AMBER = RGB(10, 10, 12), RGB(238, 238, 236), RGB(150, 150, 156), RGB(246, 158, 54)

return function(App: any)
	local New, Corner = App.New, App.Corner
	local THIN, PLAIN = App.Font("Roboto", Enum.FontWeight.Light), App.Font("Roboto")
	local Text = App.Writer(PLAIN, WHITE)
	local page = App.Screen("Clock", BLACK, BLACK)

	local dial = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Parent = page })

	local function Spoke(from: number, to: number, wide: number, colour: Color3): any
		return New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = dial }, {
			New("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5 - to), Size = UDim2.new(0, wide, to - from, 0) }, { Corner(wide // 2) }) })
	end
	for i = 0, 11 do Spoke(if i % 3 == 0 then 0.43 else 0.46, 0.5, if i % 3 == 0 then 4 else 2, if i % 3 == 0 then WHITE else SOFT).Rotation = i * 30 end
	local hour, minute = Spoke(-0.03, 0.27, 6, WHITE), Spoke(-0.05, 0.41, 4, AMBER)
	New("Frame", { BackgroundColor3 = AMBER, AnchorPoint = App.Middle, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 12), Parent = dial }, { Corner(6) })
	local digits = Text("", 44, { FontFace = THIN, TextXAlignment = App.Centre, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -30), Size = UDim2.new(1, 0, 0, 50), Parent = page })
	local note = Text("", 16, { TextColor3 = SOFT, TextXAlignment = App.Centre, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 22), Parent = page })
	local function Fit()
		local room = page.AbsoluteSize.Y / TvSize.Inside(page)
		local size = math.clamp(room - 110, 120, 220)
		dial.Size = UDim2.fromOffset(size, size)
		dial.Position = UDim2.new(0.5, 0, 0, (room - 90 - size) // 2)
	end
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
	Fit()

	local function Update()
		local clock = DayNight.Clock()
		hour.Rotation, minute.Rotation = clock % 12 * 30, clock % 1 * 360
		digits.Text = DayNight.Format(clock)
		note.Text = if clock >= 6 and clock < 19 then "Daytime" else "Night"
	end
	page:GetPropertyChangedSignal("Visible"):Connect(Update)

	return { Show = function() App.Go("Clock") end, Update = Update }
end
