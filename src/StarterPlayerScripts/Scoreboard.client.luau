


local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local MenuLook = require(Client:WaitForChild("MenuLook"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(Client:WaitForChild("TvSize"))
local THEME = UIStyle.Current()

local player = Players.LocalPlayer
local ROW, SMALL_ROW, HEAD, TOP, GAP, EDGE = 28, 18, 22, 46, 12, 14
local WIDE = 430
local GREY, WHITE = Color3.fromRGB(190, 190, 190), Color3.new(1, 1, 1)
local MATE = Color3.fromRGB(120, 220, 140)

local NUMBERS = { { "Level", 172, 44 }, { "Kills", 124, 40 }, { "Deaths", 74, 48 }, { "Ping", 10, 48 } }

local gui = UIStyle.Make("ScreenGui", { Name = "Scoreboard", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true,
	DisplayOrder = 8, Parent = player:WaitForChild("PlayerGui") })
local outside = UIStyle.Make("TextButton", { Name = "Outside", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
	Visible = false, Selectable = false, Parent = gui })
local panel = UIStyle.Make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Parent = gui })
UIStyle.Dress(panel, THEME.Panel)
panel:SetAttribute("Window", false)
UIStyle.Label("Players", 22, { Position = UDim2.fromOffset(EDGE, 10), Size = UDim2.new(0.5, 0, 0, 28), Parent = panel })
local count = UIStyle.Label("", 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -EDGE, 0, 10), Size = UDim2.new(0.5, 0, 0, 28),
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREY, Parent = panel })
local body = UIStyle.Make("ScrollingFrame", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(EDGE, TOP),
	Size = UDim2.new(1, -2 * EDGE, 1, -TOP - EDGE), CanvasSize = UDim2.new(), ScrollBarThickness = 3, Parent = panel })

local Name = ShownAs.Name
local function Sorted(): { Player }
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		local killsA, killsB = a:GetAttribute("Kills") or 0, b:GetAttribute("Kills") or 0
		if killsA ~= killsB then return killsA > killsB end
		local levelA, levelB = ShopCatalog.ShownLevel(a), ShopCatalog.ShownLevel(b)
		if levelA ~= levelB then return levelA > levelB end
		return Name(a) < Name(b)
	end)
	return list
end

local function Cells(parent: Instance, values: { string }, size: number, colour: Color3)
	for i, column in NUMBERS do
		UIStyle.Label(values[i], size, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -column[2], 0, 0), Size = UDim2.new(0, column[3], 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = colour, Parent = parent })
	end
end

local function Draw()
	local list = Sorted()
	local view = gui.AbsoluteSize / TvSize.Window()
	local most = math.max(1, (view.X - 40 + GAP) // (WIDE + GAP))
	local room = view.Y * 0.74 - TOP - EDGE - HEAD
	local columns = math.clamp(math.ceil(#list / math.max(4, room // ROW)), 1, most)
	local tall = math.ceil(#list / columns)
	local high = math.clamp(room // tall, SMALL_ROW, ROW)
	local wide = math.min(WIDE, view.X - 40 - 2 * EDGE)
	count.Text = ("%d / %d"):format(#list, Players.MaxPlayers)
	panel.Size = UDim2.fromOffset(columns * (wide + GAP) - GAP + 2 * EDGE, TOP + EDGE + HEAD + math.min(tall * high, room))
	body.CanvasSize = UDim2.fromOffset(0, HEAD + tall * high)
	body:ClearAllChildren()
	for column = 0, columns - 1 do
		local x = column * (wide + GAP)
		local head = UIStyle.Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(wide, HEAD), Parent = body })
		local titles = {}
		for i, number in NUMBERS do titles[i] = number[1] end
		Cells(head, titles, 13, GREY)
	end
	local crew = player:GetAttribute("CrewId")
	for i, who in list do
		local column, line = (i - 1) // tall, (i - 1) % tall
		local mine = who == player
		local row = UIStyle.Row("Frame", { Name = Name(who), Position = UDim2.fromOffset(column * (wide + GAP), HEAD + line * high),
			Size = UDim2.fromOffset(wide, high - 3), Parent = body })
		if mine then row.BackgroundTransparency = THEME.Row.Selected end
		local mate = not mine and crew ~= nil and who:GetAttribute("CrewId") == crew
		local crewName = who:GetAttribute("CrewName")
		local nameRoom = wide - 230
		UIStyle.Label(Name(who), 16, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, if crewName then nameRoom * 0.62 else nameRoom, 1, 0),
			TextColor3 = if mate then MATE else WHITE, TextScaled = true, Parent = row })
		if crewName then
			UIStyle.Label(crewName, 14, { Position = UDim2.fromOffset(10 + nameRoom * 0.66, 0), Size = UDim2.new(0, nameRoom * 0.34, 1, 0),
				TextColor3 = if mate then MATE else GREY, TextScaled = true, Parent = row })
		end
		for _, label in row:GetChildren() do
			if label:IsA("TextLabel") then
				UIStyle.Make("UITextSizeConstraint", { MaxTextSize = label.TextSize, MinTextSize = 8, Parent = label })
			end
		end
		local ping = who:GetAttribute("Ping")
		Cells(row, { tostring(ShopCatalog.ShownLevel(who)), tostring(who:GetAttribute("Kills") or 0), tostring(who:GetAttribute("Deaths") or 0),
			if ping then tostring(ping) else "-" }, 15, WHITE)
	end
end

local Show: (on: boolean, stay: boolean?) -> ()
local close = UIStyle.CloseButton(panel, function() Show(false) end, { Position = UDim2.new(1, -8, 0, 1), Selectable = false, Visible = false })
function Show(on: boolean, stay: boolean?)
	if on and (player:GetAttribute("InMenu") or player:GetAttribute("InCreator")) then return end
	outside.Visible = on and stay == true
	close.Visible = outside.Visible
	count.Position = UDim2.new(1, if close.Visible then -60 else -EDGE, 0, 10)
	gui:SetAttribute("Wanted", on)
	if on == gui.Enabled then return end
	gui.Enabled = on
	if not on then return end
	Draw()
	task.spawn(function()
		while true do
			task.wait(1)
			if not gui.Enabled then return end
			Draw()
		end
	end)
end
MenuLook.Watch(panel)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then Show(false) end
end)


ContextActionService:BindActionAtPriority("Scoreboard", function(_, state)
	if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then Show(true) end
	return Enum.ContextActionResult.Pass
end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Tab)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Tab or (input.KeyCode == Enum.KeyCode.ButtonB and outside.Visible) then Show(false) end
end)
UserInputService.WindowFocusReleased:Connect(function() Show(false) end)
outside.Activated:Connect(function() Show(false) end)
HudActions.Register("Players", 8.5, function() Show(not gui.Enabled, true) end)
