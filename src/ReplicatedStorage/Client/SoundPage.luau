

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local PadSlider = require(script.Parent:WaitForChild("PadSlider"))

local function Percent(v: number): string return if v == 0 then "Off" else ("%d%%"):format(math.round(v * 100)) end
local function Signed(v: number): string return if v > 0 then "+" .. v else tostring(v) end
local function Side(v: number): string
	local much = math.round(math.abs(v) * 100)
	return if much == 0 then "Middle" elseif v < 0 then ("Left %d%%"):format(much) else ("Right %d%%"):format(much)
end
type Slider = { any }
local FIRST: { Slider } = {
	{ "Other people", "MusicOthers", 0, 1, 0.05, Percent },
	{ "Noise cancelling", "MusicNoise", 0, 1, 0.05, Percent },
}
local SECOND: { Slider } = {
	{ "Pitch", "MusicPitch", -6, 6, 1, Signed },
	{ "Reverb", "MusicReverb", 0, 1, 0.05, Percent },
	{ "Echo", "MusicEcho", 0, 1, 0.05, Percent },
	{ "8D", "MusicRound", 0, 1, 0.05, Percent },
	{ "Balance", "MusicBalance", -1, 1, 0.1, Side },
}
local BANDS = #PlayerSettings.MusicBands
local EQ_MAX = 12

local PRESETS: { { any } } = {
	{ "Flat", { 0, 0, 0, 0, 0, 0 } },
	{ "Bass boost", { 7, 5, 1, 0, 0, 0 } },
	{ "Deep bass", { 11, 5, -2, -1, 0, 1 } },
	{ "Vocals", { -4, -2, 1, 4, 4, 1 } },
	{ "Treble", { 0, 0, 0, 1, 4, 7 } },
	{ "Hip-hop", { 6, 4, 0, 1, 2, 3 } },
	{ "Rock", { 5, 3, -1, 1, 3, 5 } },
	{ "Late night", { -6, -3, 1, 2, 0, -5 } },
}
local EFFECTS = { "Normal", "Muffled", "Old radio", "Wobble" }
local ROW, EQ_HIGH = 46, 118
local GREEN, INK, WHITE = Color3.fromRGB(62, 207, 110), Color3.fromRGB(10, 26, 16), Color3.new(1, 1, 1)
local SIDE, HEAD = 16, 44

return function(kit: any)
	local New, Text, Corner = kit.New, kit.Text, kit.Corner
	local page = kit.Page("Sound")
	kit.Header(page, "Sound", "Spoonify")
	local refreshers: { () -> () } = {}

	local bottom = 60
	local function Card(title: string, high: number): Frame
		local card = New("Frame", { Name = title, Position = UDim2.fromOffset(10, bottom), Size = UDim2.new(1, -20, 0, HEAD + high), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93, BorderSizePixel = 0, Parent = page }, { Corner(14) })
		Text(title, 16, { FontFace = kit.Theme.Bold, Position = UDim2.fromOffset(SIDE, 12), Size = UDim2.new(1, -2 * SIDE, 0, 20), Parent = card })
		bottom += HEAD + high + 10
		return card
	end

	local function IsPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end

	local function Drag(hit: GuiButton, track: Frame, slider: Slider, tall: boolean)
		local _, key, min, max, step = table.unpack(slider)
		local function Put(v: number) PlayerSettings.Set(key, math.round(math.clamp(v, min, max) / step) * step) end
		local function From(input: InputObject)
			local at = if tall then 1 - (input.Position.Y - track.AbsolutePosition.Y) / track.AbsoluteSize.Y
				else (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
			Put(min + at * (max - min))
		end
		local dragging = false
		DragCursor.Watch(hit)
		hit.InputBegan:Connect(function(input)
			if not IsPress(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
			dragging = true
			page.ScrollingEnabled = false
			DragCursor.Grab("SoundPage", true)
			From(input)
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then From(input) end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if not dragging or not IsPress(input) then return end
			dragging = false
			page.ScrollingEnabled = true
			DragCursor.Grab("SoundPage", false)
		end)
		PadSlider.Watch(hit, function(push) Put(PlayerSettings.Get(key) + push * step) end)
	end

	local function Row(slider: Slider, y: number, card: Frame)
		local title, key, min, max, _, show = table.unpack(slider)
		Text(title, 14, { Position = UDim2.fromOffset(SIDE, y), Size = UDim2.new(1, -140, 0, 18), Parent = card })
		local value = Text("", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIDE, 0, y), Size = UDim2.fromOffset(110, 18), TextColor3 = kit.Grey,
			TextXAlignment = Enum.TextXAlignment.Right, Parent = card })
		local track = New("Frame", { Position = UDim2.fromOffset(SIDE, y + 27), Size = UDim2.new(1, -2 * SIDE, 0, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8,
			BorderSizePixel = 0, Parent = card }, { Corner(2) })
		local fill = New("Frame", { BackgroundColor3 = GREEN, BorderSizePixel = 0, Parent = track }, { Corner(2) })
		local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, Parent = track }, { Corner(7) })
		local hit = New("TextButton", { Name = key, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, y + 15), Size = UDim2.new(1, -16, 0, 30), Parent = card })
		Drag(hit, track, slider, false)
		table.insert(refreshers, function()
			local v = PlayerSettings.Get(key)
			local at, zero = (v - min) / (max - min), math.max(-min, 0) / (max - min)
			fill.Position, fill.Size = UDim2.fromScale(math.min(at, zero), 0), UDim2.fromScale(math.abs(at - zero), 1)
			knob.Position = UDim2.fromScale(at, 0.5)
			local missing = key == "MusicNoise" and player:GetAttribute("NoQuiet") == true
			value.Text = if missing then "Not in this car" else show(v)
			fill.BackgroundTransparency, knob.BackgroundTransparency = if missing then 0.6 else 0, if missing then 0.6 else 0
		end)
	end
	local function Pill(name: string, props: { [string]: any }, press: () -> (), isOn: () -> boolean)
		local button = New("TextButton", { Text = name, FontFace = kit.Theme.Bold, TextSize = 13, AutoButtonColor = true }, { Corner(16) })
		for k, v in props do button[k] = v end
		button.Activated:Connect(press)
		table.insert(refreshers, function()
			local on = isOn()
			button.BackgroundColor3, button.BackgroundTransparency = if on then GREEN else WHITE, if on then 0 else 0.88
			button.TextColor3 = if on then INK else WHITE
		end)
	end

	local function Sliders(title: string, list: { Slider })
		local card = Card(title, #list * ROW + 2)
		for i, slider in list do Row(slider, HEAD + (i - 1) * ROW, card) end
	end
	Sliders("Volume", FIRST)

	local function IsPreset(gains: { number }): boolean
		for band, gain in gains do
			if PlayerSettings.Get("MusicEq" .. band) ~= gain then return false end
		end
		return true
	end
	local box = Card("Equaliser", 48 + EQ_HIGH + 50)
	local preset = Text("", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIDE, 0, 13), Size = UDim2.fromOffset(110, 18), TextColor3 = GREEN,
		TextXAlignment = Enum.TextXAlignment.Right, Parent = box })
	table.insert(refreshers, function()
		preset.Text = "Custom"
		for _, one in PRESETS do
			if IsPreset(one[2]) then preset.Text = one[1] end
		end
	end)
	local presets = New("ScrollingFrame", { Name = "Presets", Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = box }, {
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, SIDE), PaddingRight = UDim.new(0, SIDE) }),
	})
	for i, one in PRESETS do
		local name, gains = one[1], one[2]
		Pill(name, { Size = UDim2.fromOffset(26 + #name * 7, 32), LayoutOrder = i, Parent = presets }, function()
			for band, gain in gains do PlayerSettings.Set("MusicEq" .. band, gain) end
		end, function() return IsPreset(gains) end)
	end


	local graph = New("Frame", { Name = "Graph", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEAD + 48 + 18), Size = UDim2.new(1, 0, 0, EQ_HIGH), Parent = box })
	New("Frame", { Position = UDim2.new(0, SIDE, 0.5, 0), Size = UDim2.new(1, -2 * SIDE, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.75,
		BorderSizePixel = 0, Parent = graph })
	local curve = New("Path2D", { Color3 = GREEN, Thickness = 3, ZIndex = 2, Parent = graph })
	table.insert(refreshers, function()
		local points = {}
		for i = 1, BANDS do points[i] = Vector2.new((i - 0.5) / BANDS, 0.5 - PlayerSettings.Get("MusicEq" .. i) / EQ_MAX / 2) end
		local controls = {}
		for i, at in points do
			local lean = ((points[i + 1] or at) - (points[i - 1] or at)) / 6
			table.insert(controls, Path2DControlPoint.new(UDim2.fromScale(at.X, at.Y), UDim2.fromScale(-lean.X, -lean.Y), UDim2.fromScale(lean.X, lean.Y)))
		end
		curve:SetControlPoints(controls)
	end)
	for i, hertz in PlayerSettings.MusicBands do
		local middle = (i - 0.5) / BANDS
		local key = "MusicEq" .. i
		local value = Text("", 12, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(middle, 0, 0, -8), Size = UDim2.new(1 / BANDS, 0, 0, 14),
			TextXAlignment = Enum.TextXAlignment.Center, Parent = graph })
		Text(if hertz < 1000 then tostring(hertz) else ("%gk"):format(hertz / 1000), 12, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(middle, 0, 1, 10),
			Size = UDim2.new(1 / BANDS, 0, 0, 14), TextColor3 = kit.Grey, TextXAlignment = Enum.TextXAlignment.Center, Parent = graph })
		local track = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(middle, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = graph })
		local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, ZIndex = 3, Parent = track }, { Corner(7) })
		local hit = New("TextButton", { Name = key, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(middle, 0, 0, -10),
			Size = UDim2.new(1 / BANDS, 0, 1, 20), Parent = graph })
		Drag(hit, track, { "", key, -EQ_MAX, EQ_MAX, 1 }, true)
		table.insert(refreshers, function()
			local gain = PlayerSettings.Get(key)
			knob.Position = UDim2.fromScale(0.5, 0.5 - gain / EQ_MAX / 2)
			value.Text = Signed(gain)
		end)
	end

	Sliders("Tune", SECOND)

	local high = math.ceil(#EFFECTS / 2) * 40 + 4
	local effects = Card("Effect", high)
	for i, name in EFFECTS do
		local across, down = (i - 1) % 2, (i - 1) // 2
		local value = (table.find(PlayerSettings.MusicEffects, name) :: number) - 1
		Pill(name, { Position = UDim2.new(across / 2, if across == 0 then SIDE else 4, 0, HEAD + down * 40), Size = UDim2.new(0.5, -SIDE - 4, 0, 34), Parent = effects },
			function() PlayerSettings.Set("MusicEffect", value) end, function() return PlayerSettings.Get("MusicEffect") == value end)
	end
	page.CanvasSize = UDim2.fromOffset(0, bottom)

	local reset = New("TextButton", { Text = "Reset", FontFace = kit.Theme.Bold, TextSize = 13, TextColor3 = GREEN, BackgroundTransparency = 1, AutoButtonColor = true,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(60, 30), Parent = page })
	reset.Activated:Connect(function()
		for _, list in { FIRST, SECOND } do
			for _, slider in list do PlayerSettings.Set(slider[2], PlayerSettings.Defaults[slider[2]]) end
		end
		for i = 1, BANDS do PlayerSettings.Set("MusicEq" .. i, 0) end
		PlayerSettings.Set("MusicEffect", 0)
	end)

	local function Refresh()
		for _, refresh in refreshers do refresh() end
	end
	PlayerSettings.Changed:Connect(Refresh)
	player:GetAttributeChangedSignal("NoQuiet"):Connect(Refresh)
	Refresh()
end
