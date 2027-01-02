--!strict





local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local ChatCommands = require(script.Parent:WaitForChild("ChatCommands"))
local PressOrHold = require(script.Parent:WaitForChild("PressOrHold"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)
local GAP, EDGE = 4, 8
local MOST, MOST_TOUCH = 7, 5
local NARROWEST, WIDEST = 260, 420
local FOCUS_GAP = 0.05
local STAYS = 4

local CommandBox = {}

export type Words = {
	Key: Enum.KeyCode,
	Suggest: (text: string) -> ({ ChatCommands.Row }, string?),
	Enter: (text: string, rows: { ChatCommands.Row }, picked: number?) -> (string, boolean),
	Send: (text: string) -> (),
	Hold: ((row: ChatCommands.Row) -> boolean)?,
}
local words: { [string]: Words } = {}
local first = "/"

local gui = UIStyle.Make("ScreenGui", { Name = "CommandBox", ResetOnSpawn = false, DisplayOrder = 40, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
local bar = UIStyle.Make("Frame", { Name = "Bar", Visible = false, Active = true, Parent = gui })
UIStyle.Dress(bar, THEME.Panel)
local box = UIStyle.Make("TextBox", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), Text = "", PlaceholderText = "/",
	PlaceholderColor3 = GREY, FontFace = THEME.Font, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	ClipsDescendants = true, Parent = bar }) :: TextBox
local list = UIStyle.Make("ScrollingFrame", { Name = "List", Visible = false, Active = true, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = gui }, {
	UIStyle.Make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
}) :: ScrollingFrame
UIStyle.Dress(list, THEME.Panel)
local nextUp = UIStyle.Make("TextLabel", { Name = "Next", Visible = false, BackgroundTransparency = 1, Text = "", FontFace = THEME.Font, TextSize = 16, TextColor3 = GREY,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = bar }) :: TextLabel
local slash = UIStyle.TextButton("/", { Name = "Slash", Visible = false, TextSize = 22, Size = UDim2.fromOffset(44, 44), Parent = gui }, true)
local other = UIStyle.TextButton("", { Name = "Other", Visible = false, TextSize = 22, Size = UDim2.fromOffset(44, 44), Parent = gui }, true)

local rows: { ChatCommands.Row } = {}
local buttons: { TextButton } = {}
local picked: number? = nil
local Close: () -> ()

local function Bar(): any
	return TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
end



local under: { At: Vector2, Size: Vector2 }? = nil
local function Cover(on: boolean)
	local config = Bar()
	if not config or on == (under ~= nil) then return end
	under = if on then { At = config.AbsolutePosition, Size = config.AbsoluteSize } else nil
	config.Enabled = not on
end



local function RowHeight(): number return if UIStyle.Touch() then 40 else 28 end

local function Place()
	local config = Bar()
	local view, origin = gui.AbsoluteSize, gui.AbsolutePosition
	local at, size = (if under then under.At else config.AbsolutePosition) - origin, if under then under.Size else config.AbsoluteSize
	local wide = math.clamp(size.X, NARROWEST, math.min(WIDEST, view.X - 2 * EDGE))
	local tall = math.clamp(size.Y, if UIStyle.Touch() then 44 else 34, 52)
	local floor = view.Y
	if UserInputService.OnScreenKeyboardVisible then floor = math.min(floor, UserInputService.OnScreenKeyboardPosition.Y - GuiService:GetGuiInset().Y) end
	local x = math.clamp(at.X, EDGE, math.max(EDGE, view.X - wide - EDGE))
	local y = math.clamp(at.Y, 0, math.max(0, floor - tall))
	bar.Position, bar.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(wide, tall)
	local row = RowHeight()
	local want = math.min(#rows, if UIStyle.Touch() then MOST_TOUCH else MOST) * row
	local below, above = floor - (y + tall + GAP) - GAP, y - 2 * GAP
	local up = below < want and above > below
	local high = math.max(row, math.min(want, if up then above else below))
	list.Size = UDim2.fromOffset(wide, high)
	list.Position = UDim2.fromOffset(x, if up then y - GAP - high else y + tall + GAP)
end



local function Mark()
	for i, button in buttons do
		button.BackgroundTransparency = if i == (picked or 1) then 0.8 else 1
	end
	local row = RowHeight()
	local top = ((picked or 1) - 1) * row
	if top < list.CanvasPosition.Y then list.CanvasPosition = Vector2.new(0, top)
	elseif top + row > list.CanvasPosition.Y + list.AbsoluteSize.Y then list.CanvasPosition = Vector2.new(0, top + row - list.AbsoluteSize.Y) end
end

local function Write(text: string)
	box.Text = text
	box.CursorPosition = #text + 1
end


local function Of(text: string): Words
	return words[string.match(text, "^%s*(.)") or ""] or words["/"]
end

local function Take(row: ChatCommands.Row)
	if row.Ready then
		Close()
		Of(row.Text).Send(row.Text)
	else
		Write(row.Text)
		box:CaptureFocus()
	end
end

local function Draw()
	local after: string?
	rows, after = Of(box.Text).Suggest(box.Text)
	local x = 10 + box.TextBounds.X + (if string.match(box.Text, "%s$") then 8 else 6)
	nextUp.Text, nextUp.Visible = after or "", after ~= nil
	nextUp.Position, nextUp.Size = UDim2.fromOffset(x, 0), UDim2.new(1, -x - 6, 1, 0)
	picked = nil
	for _, button in buttons do button:Destroy() end
	table.clear(buttons)
	for i, row in rows do
		local share = if row.Note and #row.Note > #row.Show then 0.4 else 0.6
		local button = UIStyle.Make("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, RowHeight()), Parent = list }) :: TextButton
		UIStyle.Label(row.Show, 16, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(if row.Note then share else 1, -10, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = button })
		if row.Note then
			UIStyle.Label(row.Note, 14, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(share, 0), Size = UDim2.new(1 - share, -10, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd, Parent = button })
		end
		button.MouseEnter:Connect(function()
			for j, each in buttons do each.BackgroundTransparency = if j == i then 0.8 else 1 end
		end)
		PressOrHold(button, function() Take(row) end, function()
			local hold = Of(row.Text).Hold
			return hold ~= nil and hold(row)
		end)
		buttons[i] = button
	end
	list.Visible = bar.Visible and #rows > 0
	list.CanvasPosition = Vector2.zero
	Place()
	Mark()
end




local tookPad = false
bar:GetPropertyChangedSignal("Visible"):Connect(function()
	local player = Players.LocalPlayer
	if bar.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and not player:GetAttribute("PadMenu") then
		tookPad = true
		player:SetAttribute("PadMenu", true)
	elseif not bar.Visible and tookPad then
		tookPad = false
		player:SetAttribute("PadMenu", false)
	end
end)

function CommandBox.Open(text: string)
	slash.Visible, other.Visible = false, false
	first = string.match(text, "^%s*(.)") or "/"
	if not words[first] then first = "/" end
	Cover(true)
	bar.Visible = true
	box.PlaceholderText = first
	Write(text)
	Draw()
	box:CaptureFocus()
end

function Close()
	bar.Visible, list.Visible = false, false
	Cover(false)
	if box:IsFocused() then box:ReleaseFocus() end
	box.Text = ""
end
CommandBox.Close = Close

box:GetPropertyChangedSignal("Text"):Connect(function()
	if not bar.Visible then return end
	local typed = box.Text
	if string.find(typed, "[\t\r\n]") then Write((string.gsub(typed, "[\t\r\n]", ""))) return end
	local doubled = string.match(typed, "^" .. first .. "[" .. first .. "%s]*" .. first .. "(.*)$")
	if doubled then Write(first .. doubled) return end
	Draw()
end)


function CommandBox.Refresh()
	if bar.Visible then Draw() end
end

UserInputService.InputBegan:Connect(function(input)
	if not bar.Visible then return end
	local key = input.KeyCode
	if (key == Enum.KeyCode.DPadDown or key == Enum.KeyCode.DPadUp) and #rows > 0 then
		picked = ((picked or 1) - 1 + (if key == Enum.KeyCode.DPadDown then 1 else -1)) % #rows + 1
		Mark()
	elseif key == Enum.KeyCode.ButtonA and rows[picked or 1] then
		Take(rows[picked or 1])
	elseif key == Enum.KeyCode.ButtonB then
		Close()
	end
	if not (bar.Visible and box:IsFocused()) then return end
	if key == Enum.KeyCode.Tab then
		local row = rows[picked or 1]
		if row then task.defer(function() if bar.Visible then Write(row.Text) end end) end
	elseif (key == Enum.KeyCode.Down or key == Enum.KeyCode.Up) and #rows > 0 then
		picked = ((picked or 1) - 1 + (if key == Enum.KeyCode.Down then 1 else -1)) % #rows + 1
		Mark()
	end
end)

local function Over(input: InputObject?, frame: GuiObject): boolean
	if not (input and frame.Visible) then return false end
	local at, from, size = input.Position, frame.AbsolutePosition, frame.AbsoluteSize
	return at.X >= from.X and at.Y >= from.Y and at.X <= from.X + size.X and at.Y <= from.Y + size.Y
end
box.FocusLost:Connect(function(enter: boolean, input: InputObject?)
	if not bar.Visible then return end
	if not enter then

		if input and not (Over(input, list) or Over(input, bar)) then Close() end
		if not input then task.delay(0.3, function() if bar.Visible and not box:IsFocused() then Close() end end) end
		return
	end
	local text, ready = Of(box.Text).Enter(box.Text, rows, picked)
	if ready then
		Close()
		if string.match(text, "%S") then Of(text).Send(text) end
	else
		Write(text)
		task.defer(function() if bar.Visible then box:CaptureFocus() end end)
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if not bar.Visible or box:IsFocused() then return end
	local press = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	if input.KeyCode == Enum.KeyCode.Escape or (press and not (Over(input, list) or Over(input, bar))) then Close() end
end)
UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(function() if bar.Visible then Place() end end)
Players.LocalPlayer:GetAttributeChangedSignal("PromptsCovered"):Connect(function()
	if Players.LocalPlayer:GetAttribute("PromptsCovered") and bar.Visible then Close() end
end)




function CommandBox.Add(start: string, theirs: Words?)
	if not theirs and bar.Visible and first == start then Close() end
	words[start] = theirs :: any
	other.Text = if theirs then start else ""
	if not theirs then other.Visible = false end
end


function CommandBox.Start(how: ChatCommands.Choices, run: (text: string) -> ())
	words["/"] = {
		Key = Enum.KeyCode.Slash,
		Suggest = function(text) return ChatCommands.Suggest(text, how) end,
		Enter = function(text, listed, at) return ChatCommands.Enter(text, listed, at, how) end,
		Send = run,
	}
	local config = Bar()
	if not config then return end
	local since, ended, fresh = 0, 0, false
	local left = false
	local turn = 0
	config:GetPropertyChangedSignal("IsFocused"):Connect(function()
		turn += 1
		local mine = turn
		if config.IsFocused then
			since, fresh = os.clock(), not left
			if UIStyle.Touch() and not bar.Visible then
				local at, size = config.AbsolutePosition - gui.AbsolutePosition, config.AbsoluteSize
				slash.Position = UDim2.fromOffset(math.min(at.X + size.X + 6, gui.AbsoluteSize.X - 44 - EDGE), math.max(0, at.Y + (size.Y - 44) / 2))
				slash.Visible = true

				local x, y = slash.Position.X.Offset, slash.Position.Y.Offset
				local beside = x + 2 * 44 + 6 + EDGE <= gui.AbsoluteSize.X
				other.Position = UDim2.fromOffset(if beside then x + 50 else x, if beside then y else y + 50)
				other.Visible = other.Text ~= ""
			end
		else
			ended, fresh = os.clock(), false
			task.delay(STAYS, function() if turn == mine then slash.Visible, other.Visible = false, false end end)
		end
	end)
	for _, button in { slash, other } do
		button.Activated:Connect(function()
			if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then CommandBox.Open(button.Text) end
		end)
	end
	UserInputService.InputBegan:Connect(function(input, used)

		if (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter) and os.clock() - ended < FOCUS_GAP then left = false end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local key = input.KeyCode

		if not config.IsFocused then
			if used or bar.Visible or not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) or UserInputService:GetFocusedTextBox() then return end
			for character, theirs in words do
				if character ~= "/" and theirs.Key == key then CommandBox.Open(character) end
			end
			return
		end
		if os.clock() - since < FOCUS_GAP then return end
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		local start: string? = nil
		for character, theirs in words do if theirs.Key == key then start = character end end
		if key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
			left, fresh = false, true
		elseif start and fresh and not shift then
			fresh = false
			CommandBox.Open(start)
		elseif key ~= Enum.KeyCode.LeftShift and key ~= Enum.KeyCode.RightShift and key ~= Enum.KeyCode.Escape then
			left, fresh = true, false
		end
	end)
end

return CommandBox
