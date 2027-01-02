








local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))
local Make = UIStyle.Make

local HIGH = 44
local WIDEST = 360
local NARROW = 930
local LEFT, GAP = 18, 8
local MIDDLE = Vector2.new(0.5, 0.5)
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)
local ICONS = "rbxassetid://72388626683358"
local GLASS, CROSS = Vector2.new(102, 204), Vector2.new(204, 306)

type Look = { Back: Color3, Ink: Color3, Soft: Color3, Font: Font, Corner: number }
type Props = {
	Parent: GuiObject,
	Right: UDim2,
	Width: number | UDim,
	Lists: { ScrollingFrame },
	Changed: () -> (),
	Fold: string?,
	Left: number?,
	Laid: ((wide: number) -> ())?,
	Over: ((over: boolean) -> ())?,
	Look: Look?,
}

local SearchBox = {}



local SPELLINGS = { colour = "color", armour = "armor", tyre = "tire", grey = "gray", jewellery = "jewelry" }


local function Plain(text: string): string
	return (string.gsub(string.gsub(string.lower(text), "'", ""), "%W+", " "))
end

local function Words(text: string): { string }
	local words = {}
	for word in string.gmatch(Plain(text), "%w+") do
		table.insert(words, if #word > 3 and string.match(word, "[^s]s$") then string.sub(word, 1, -2) else word)
	end
	return words
end


local function Holds(text: string, words: { string }): boolean
	local plain = Plain(text)
	local theirs = plain
	for ours, other in SPELLINGS do theirs = string.gsub(theirs, ours, other) end
	local all = plain .. " " .. theirs .. " " .. string.gsub(plain, " ", "")
	for _, word in words do
		if not string.find(all, word, 1, true) then return false end
	end
	return true
end



local function Icon(at: Vector2, size: number, colour: Color3, props: { [string]: any }): ImageLabel
	local icon = Make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = ICONS, ImageRectSize = Vector2.new(102, 102), ImageRectOffset = at, ImageColor3 = colour,
		AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size) })
	for name, value in props do icon[name] = value end
	return icon
end

function SearchBox.New(props: Props)
	local theme, look = UIStyle.Current(), props.Look
	local ink, soft = if look then look.Ink else WHITE, if look then look.Soft else GREY
	local width = if type(props.Width) == "number" then UDim.new(0, props.Width) else props.Width
	local words: { string } = {}
	local folded, open = false, false

	local box: TextBox = Make("TextBox", { Name = "Search", Text = "", PlaceholderText = "Search", PlaceholderColor3 = soft, TextColor3 = ink, TextSize = 16,
		FontFace = if look then look.Font else theme.Font, ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(1, 0.5), Position = props.Right, ZIndex = 3 }, {
		Make("UIPadding", { PaddingLeft = UDim.new(0, 38), PaddingRight = UDim.new(0, HIGH) }),
		Icon(GLASS, 20, soft, { Position = UDim2.new(0, -19, 0.5, 0), ZIndex = 3 }),
	})
	local wipe: TextButton = Make("TextButton", { Name = "ClearSearch", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(HIGH, HIGH), ZIndex = 4, Parent = box }, { Icon(CROSS, 16, soft, { ZIndex = 4 }) })
	local button: TextButton = Make("TextButton", { Name = "OpenSearch", Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = props.Right, Size = UDim2.fromOffset(HIGH, HIGH), ZIndex = 3 },
		{ Icon(GLASS, 20, ink, { ZIndex = 3 }) })
	for _, object in { box, button } :: { GuiObject } do
		if look then
			object.BackgroundColor3, object.BorderSizePixel = look.Back, 0
			Make("UICorner", { CornerRadius = UDim.new(0, look.Corner), Parent = object })
		else
			UIStyle.Dress(object, theme.Small)
			object.BackgroundColor3, object.BackgroundTransparency = WHITE, 0.92
		end
	end
	for _, object in { box, wipe, button } :: { GuiObject } do object:SetAttribute("PadLast", true) end
	box.Parent, button.Parent = props.Parent, props.Parent

	local wasOver = false
	local function Show()
		local over = folded and open
		if over then
			local left = props.Left or LEFT
			if UIStyle.Touch() then left = math.max(left, GuiService.TopbarInset.Min.X + GAP - props.Parent.AbsolutePosition.X) end
			box.Size = UDim2.fromOffset(math.min(WIDEST, props.Parent.AbsoluteSize.X / TvSize.Inside(props.Parent) + props.Right.X.Offset - left), HIGH)
		else
			box.Size = UDim2.new(width, UDim.new(0, HIGH))
		end
		box.Visible, button.Visible = over or not folded, folded and not over
		wipe.Visible = over or box.Text ~= ""
		if over ~= wasOver then
			wasOver = over
			if props.Over then props.Over(over) end
		end
	end
	local function Fold()
		folded = props.Fold == "Always" or (props.Fold == "Narrow" and workspace.CurrentCamera.ViewportSize.X < NARROW)
		if props.Laid then props.Laid(if folded then HIGH else width.Offset) end
		Show()
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fold)


	local function SetOpen(to: boolean, from: GuiObject)
		local steering = GuiService.SelectedObject == from
		open = to
		Show()
		if steering then GuiService.SelectedObject = if box.Visible then box else button end
	end
	button.Activated:Connect(function()
		SetOpen(true, button)
		box:CaptureFocus()
	end)
	wipe.Activated:Connect(function()
		box.Text = ""
		SetOpen(false, wipe)
	end)
	box.FocusLost:Connect(function()
		if open and #words == 0 then SetOpen(false, box) end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local now = Words(box.Text)
		local same = table.concat(now, " ") == table.concat(words, " ")
		words = now
		Show()
		if not same then props.Changed() end
	end)


	local cut: { [ScrollingFrame]: number } = {}
	local function Shorten()
		local up = UserInputService.OnScreenKeyboardVisible and box:IsFocused()
		for _, list in props.Lists do
			local was, now, times = cut[list] or 0, 0, TvSize.Inside(list)
			if up then
				local bottom = list.AbsolutePosition.Y + list.AbsoluteSize.Y + GuiService:GetGuiInset().Y + was * times
				now = math.max(0, math.ceil((bottom - UserInputService.OnScreenKeyboardPosition.Y) / times))
			end
			list.Size -= UDim2.fromOffset(0, now - was)
			cut[list] = now
		end
	end
	for _, name in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition" } do UserInputService:GetPropertyChangedSignal(name):Connect(Shorten) end
	box.Focused:Connect(Shorten)
	box.FocusLost:Connect(Shorten)

	local function Clear()
		words, open = {}, false
		box.Text = ""
		box:ReleaseFocus()
		Show()
	end
	local gui = props.Parent:FindFirstAncestorWhichIsA("LayerCollector") :: ScreenGui
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled then Clear() end
	end)
	Fold()

	return {
		On = function(): boolean return #words > 0 end,
		Has = function(...: string): boolean return Holds(table.concat({ ... }, " "), words) end,
		Clear = Clear,
	}
end

return SearchBox
