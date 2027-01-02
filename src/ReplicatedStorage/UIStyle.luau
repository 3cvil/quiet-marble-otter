

local GOTHAM = "rbxasset://fonts/families/GothamSSm.json"
local HUD_FONT = "rbxassetid://16658237174"
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local UIStyle = {}

UIStyle.Themes = {
	Hud = {
		Font = Font.new(HUD_FONT, Enum.FontWeight.Medium),
		Bold = Font.new(HUD_FONT, Enum.FontWeight.Bold),
		Family = HUD_FONT,
		Panel = { Color = WHITE, Transparency = 0.94, Corner = 0, Stroke = { Thickness = 1.8, Transparency = 0.85 } },
		Row = { Color = WHITE, Transparency = 0.95, Selected = 0.82, Corner = 0 },
		Small = { Color = WHITE, Transparency = 0.9, Corner = 0, Stroke = { Thickness = 1.5, Transparency = 0.8 } },
		Button = { Color = WHITE, Transparency = 0.82, TextColor = WHITE, Corner = 0, Stroke = { Thickness = 1.8, Transparency = 0.35 } },
		TextStroke = { Transparency = 0.2, Thickness = 1 },
		HudBox = nil,
	},
	Store = {
		Font = Font.new(GOTHAM),
		Bold = Font.new(GOTHAM, Enum.FontWeight.Bold),
		Family = GOTHAM,
		Panel = { Color = BLACK, Transparency = 0.35, Corner = 12 },
		Row = { Color = BLACK, Transparency = 0.7, Selected = 0.3, Corner = 8 },
		Small = { Color = BLACK, Transparency = 0.6, Corner = 8 },
		Button = { Color = WHITE, Transparency = 0, TextColor = BLACK, Corner = 10 },
		TextStroke = nil,
		HudBox = { Color = BLACK, Transparency = 0.45, Corner = 8 },
	},
	Blend = {
		Font = Font.new(GOTHAM),
		Bold = Font.new(HUD_FONT, Enum.FontWeight.Bold),
		Family = HUD_FONT,

		Panel = { Color = BLACK, Transparency = 0.08, Corner = 6, Stroke = { Thickness = 1.2, Transparency = 0.82 } },
		Row = { Color = BLACK, Transparency = 0.68, Selected = 0.3, Corner = 4 },
		Small = { Color = BLACK, Transparency = 0.6, Corner = 4 },
		Button = { Color = WHITE, Transparency = 0, TextColor = BLACK, Corner = 6 },
		TextStroke = { Transparency = 0.65, Thickness = 1 },
		HudBox = { Color = BLACK, Transparency = 0.5, Corner = 4, Stroke = { Thickness = 1.2, Transparency = 0.82 } },
	},
}

function UIStyle.Name(): string
	local name = workspace:GetAttribute("UIStyle")
	return if UIStyle.Themes[name] then name else "Blend"
end

function UIStyle.Current()
	return UIStyle.Themes[UIStyle.Name()]
end



function UIStyle.Touch(): boolean
	local UserInputService = game:GetService("UserInputService")
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (game:GetService("RunService"):IsStudio() and workspace:GetAttribute("ForcePhoneHud") == true)
end



UIStyle.BOX_TAG = "Box"
function UIStyle.Follow(object: GuiObject)
	if game:GetService("RunService"):IsClient() then object:AddTag(UIStyle.BOX_TAG) end
end


function UIStyle.Dress(object: GuiObject, style)
	object.BackgroundColor3 = style.Color
	object.BackgroundTransparency = style.Transparency

	if style.TextColor and (object:IsA("TextButton") or object:IsA("TextLabel") or object:IsA("TextBox")) then
		(object :: any).TextColor3 = style.TextColor
	end
	local corner = object:FindFirstChildOfClass("UICorner")
	if style.Corner > 0 then
		corner = corner or Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, style.Corner)
		corner.Parent = object
	elseif corner then
		corner:Destroy()
	end
	local stroke
	for _, child in object:GetChildren() do
		if child:IsA("UIStroke") and child.Name == "StyleOutline" then stroke = child end
	end
	if style.Stroke then
		stroke = stroke or Instance.new("UIStroke")
		stroke.Name = "StyleOutline"
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = WHITE
		stroke.Thickness = style.Stroke.Thickness
		stroke.Transparency = style.Stroke.Transparency
		stroke.Parent = object
	elseif stroke then
		stroke:Destroy()
	end
	UIStyle.Follow(object)
end


function UIStyle.Outline(label: GuiObject)
	local theme = UIStyle.Current()
	if not theme.TextStroke then return end
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextOutline"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = BLACK
	stroke.Thickness = theme.TextStroke.Thickness
	stroke.Transparency = theme.TextStroke.Transparency
	stroke.Parent = label
end



function UIStyle.Stronger(label: TextLabel): TextLabel
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Thickness, stroke.Transparency = 1.25, 0.25 end
	return label
end




function UIStyle.Make(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then object[k] = v end
	end
	for _, child in children or {} do child.Parent = object end
	if props.Parent then object.Parent = props.Parent end
	return object
end

local function Apply(object: Instance, props: { [string]: any }?)
	for k, v in props or {} do
		if k ~= "Parent" then (object :: any)[k] = v end
	end
	if props and props.Parent then object.Parent = props.Parent end
	return object
end


function UIStyle.Label(text: string, size: number, props: { [string]: any }?): TextLabel
	local theme = UIStyle.Current()
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextSize = size
	label.TextColor3 = WHITE
	label.FontFace = if size >= 16 then theme.Bold else theme.Font
	label.TextXAlignment = Enum.TextXAlignment.Left
	UIStyle.Outline(label)
	return Apply(label, props) :: TextLabel
end


function UIStyle.TextButton(text: string, props: { [string]: any }?, quiet: boolean?): TextButton
	local theme = UIStyle.Current()
	local button = Instance.new("TextButton")
	button.Text = text
	button.TextSize = 15
	button.FontFace = theme.Bold
	button.AutoButtonColor = true
	UIStyle.Dress(button, if quiet then theme.Small else theme.Button)
	button.TextColor3 = if quiet then WHITE else theme.Button.TextColor
	return Apply(button, props) :: TextButton
end


function UIStyle.WordButton(text: string, props: { [string]: any }?): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundTransparency = 1
	button.Text = text
	button.TextSize = 16
	button.TextColor3 = WHITE
	button.FontFace = UIStyle.Current().Bold
	UIStyle.Outline(button)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		button.TextTransparency = if button.GuiState == Enum.GuiState.Press then 0.5 elseif button.GuiState == Enum.GuiState.Hover then 0.25 else 0
	end)
	return Apply(button, props) :: TextButton
end


function UIStyle.Window(title: string, props: { [string]: any }?): (Frame, TextLabel)
	local frame = Instance.new("Frame")
	UIStyle.Dress(frame, UIStyle.Current().Panel)
	local heading = UIStyle.Label(title, 22, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 28), Parent = frame })
	return Apply(frame, props) :: Frame, heading
end



function UIStyle.ShopSize(panel: GuiObject, least: Vector2, laid: ((width: number) -> ())?)
	local function Fit()
		local view = workspace.CurrentCamera.ViewportSize
		local size = Vector2.new(math.clamp(math.floor(view.X * 0.86), least.X, 1000), math.clamp(math.floor(view.Y * 0.8), least.Y, 580))
		panel:SetAttribute("FullHeight", size.Y)
		panel.Size = UDim2.fromOffset(size.X, size.Y)
		if laid then laid(size.X) end
	end
	Fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
end



local FINGER, BIGGEST = 44, 64
function UIStyle.CloseButton(window: Instance, close: () -> (), props: { [string]: any }?): TextButton
	local x = UIStyle.TextButton("X", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(FINGER, FINGER),
		ZIndex = (if window:IsA("GuiObject") then window.ZIndex else 1) + 5 }, true)
	Apply(x, props)
	x.Activated:Connect(function() close() end)
	x:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local drawn, side = x.AbsoluteSize.Y, x.Size.Y.Offset
		if drawn < 1 or (drawn >= FINGER - 0.5 and drawn <= FINGER + 2) or not UIStyle.Touch() then return end
		local need = math.clamp(math.ceil(FINGER * side / drawn), FINGER, BIGGEST)
		if need ~= side then x.Size = UDim2.fromOffset(need, need) end
	end)
	x.Parent = window
	return x
end


function UIStyle.CloseOutside(backdrop: GuiButton, panel: GuiObject, close: () -> ())
	backdrop.Activated:Connect(function(input)
		local at, from, size = input.Position, panel.AbsolutePosition, panel.AbsoluteSize
		local pointer = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		if pointer and at.X >= from.X and at.Y >= from.Y and at.X <= from.X + size.X and at.Y <= from.Y + size.Y then return end
		close()
	end)
end


function UIStyle.Open(row: GuiObject, open: boolean)
	local style = UIStyle.Current().Row
	row.BackgroundTransparency = if open then style.Selected else style.Transparency
	local outline = row:FindFirstChild("SelectedOutline") :: UIStroke?
	if not outline then
		outline = Instance.new("UIStroke") :: UIStroke
		outline.Name, outline.Color, outline.Thickness = "SelectedOutline", Color3.new(1, 1, 1), 1.5
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		outline.Parent = row
	end
	(outline :: UIStroke).Enabled = open
	row:SetAttribute("PadStart", open or nil)
end


function UIStyle.Row(class: string, props: { [string]: any }?): any
	local row = Instance.new(class)
	UIStyle.Dress(row, UIStyle.Current().Row)
	if row:IsA("TextButton") then row.Text = "" end
	return Apply(row, props)
end

return UIStyle
