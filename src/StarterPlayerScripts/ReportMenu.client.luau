

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local AdminRanks = require(ReplicatedStorage:WaitForChild("AdminRanks"))
local THEME = UIStyle.Current()
local AdminRemotes = ReplicatedStorage:WaitForChild("AdminRemotes")
local AnnounceRE = AdminRemotes:WaitForChild("Announcement")
local StaffMessageRE = AdminRemotes:WaitForChild("StaffMessage", math.huge)
local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local FONT, FONT_BOLD = THEME.Font, THEME.Bold
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local GOLD = Color3.fromRGB(232, 186, 72)
local GREEN, RED = Color3.fromRGB(90, 200, 110), Color3.fromRGB(230, 90, 80)

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end
local function Text(text, size, props)
	local label = New("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = FONT, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in props do label[key] = value end
	UIStyle.Outline(label)
	return label
end
local function Panel(props)
	local frame = New("Frame", {})
	UIStyle.Dress(frame, THEME.Panel)
	for key, value in props do frame[key] = value end
	return frame
end
local function SmallButton(text, props)
	local button = New("TextButton", { Text = text, FontFace = FONT_BOLD, TextSize = 16, TextColor3 = WHITE, Size = UDim2.fromOffset(40, 40) })
	UIStyle.Dress(button, THEME.Small)
	UIStyle.Outline(button)
	for key, value in props do button[key] = value end
	return button
end
local function WhiteButton(text, parent, props)
	local button = New("TextButton", { Text = text, FontFace = FONT_BOLD, TextSize = 18, TextColor3 = THEME.Button.TextColor, AutoButtonColor = true, Parent = parent })
	UIStyle.Dress(button, THEME.Button)
	if THEME.Button.TextColor == WHITE then UIStyle.Outline(button) end
	for key, value in props do button[key] = value end
	return button
end
local function Field(placeholder, props)
	local box = New("TextBox", {
		Text = "", PlaceholderText = placeholder, PlaceholderColor3 = GREY, TextColor3 = WHITE, FontFace = FONT, TextSize = 16,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, { New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	UIStyle.Dress(box, THEME.Small)
	for key, value in props or {} do box[key] = value end
	return box
end
local function Clear(list)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end


local bannerGui = New("ScreenGui", { Name = "Announcement", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 120, Parent = PlayerGui })
local BANNER_FOR = 9
local ALARM = Color3.fromRGB(255, 125, 125)
local HEADS = { Restart = "Restart", Staff = "Staff message", Warning = "Warning" }
local function ShowBanner(message, from, kind, userId, rank)
	local banner = New("Frame", { Name = "Banner", AutomaticSize = Enum.AutomaticSize.XY }, {
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }),
	})

	local room = workspace.CurrentCamera.ViewportSize.X - 60
	if type(userId) == "number" then
		room -= 56
		local face = New("ImageLabel", { LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(28, 28, 28), Size = UDim2.fromOffset(44, 44), Parent = banner },
			{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		task.spawn(function()
			local ok, image = pcall(Players.GetUserThumbnailAsync, Players, userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			if ok then face.Image = image end
		end)
	end
	local words = New("Frame", { LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Parent = banner },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })
	local function Line(order, text, size, props)
		local label = UIStyle.Label(text, size, { LayoutOrder = order, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new() })
		for key, value in props do label[key] = value end
		New("UISizeConstraint", { MaxSize = Vector2.new(math.min(400, room), math.huge), Parent = label })
		label.Parent = words
	end
	local head = (HEADS[kind] or "Announcement") .. "   " .. tostring(from) .. (if type(rank) == "string" then "   " .. rank else "")
	Line(1, head, 13, { FontFace = FONT_BOLD, TextColor3 = if kind == "Restart" or kind == "Warning" then ALARM else GREY })
	Line(2, tostring(message), 16, { FontFace = FONT })
	task.delay(BANNER_FOR, TopStack.Slot(banner, bannerGui, TopStack.Order.Announcement))
end
AnnounceRE.OnClientEvent:Connect(ShowBanner)
StaffMessageRE.OnClientEvent:Connect(function(message, from) ShowBanner(message, from, "Staff") end)


local restartPill = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(250, 22), Visible = false, Parent = bannerGui })
TopStack.Track(restartPill, TopStack.Order.Restart)
local restartText = Text("", 16, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = ALARM, Size = UDim2.fromScale(1, 1), Parent = restartPill })
task.spawn(function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	while true do
		local at = ReplicatedStorage:GetAttribute("RestartAt")
		local left = if at then math.max(0, math.ceil(at - workspace:GetServerTimeNow())) else 0
		restartPill.Visible = left > 0
		if left > 0 then restartText.Text = ("Server restart in %d:%02d"):format(left // 60, left % 60) end
		task.wait(0.5)
	end
end)


local ReportRF = AdminRemotes:WaitForChild("ReportPlayer", math.huge)
local reportGui = New("ScreenGui", { Name = "ReportMenu", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 7, Parent = PlayerGui })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(reportGui, "Enabled")
local reportWindow = Panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(470, 500), Parent = reportGui })
New("TextButton", { Modal = true, BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(1, 1), Parent = reportWindow })
New("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), Parent = reportWindow })
Text("Report a player", 22, { FontFace = FONT_BOLD, Size = UDim2.new(1, -50, 0, 30), Parent = reportWindow })
local reportClose = SmallButton("X", { TextSize = 20, Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -4), Parent = reportWindow })
local function Label(text, y)
	Text(string.upper(text), 13, { FontFace = FONT_BOLD, TextColor3 = GOLD, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 18), Parent = reportWindow })
end
Label("Who", 42)
local reportSearch = Field("Type their name", { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 38), Parent = reportWindow })
local reportPicks = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 74), Parent = reportWindow })
New("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.new(1 / 3, -4, 0, 34), SortOrder = Enum.SortOrder.LayoutOrder, Parent = reportPicks })
Label("What did they do", 194)
local reportReasons = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 216), Size = UDim2.new(1, 0, 0, 74), Parent = reportWindow })
New("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.new(1 / 3, -4, 0, 34), SortOrder = Enum.SortOrder.LayoutOrder, Parent = reportReasons })
local reportDetails = Field("What happened? (optional)", { MultiLine = true, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
	TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(0, 302), Size = UDim2.new(1, 0, 0, 70), Parent = reportWindow })
reportDetails:FindFirstChildOfClass("UIPadding").PaddingTop = UDim.new(0, 8)
local reportSend = WhiteButton("Send report", reportWindow, { Position = UDim2.fromOffset(0, 384), Size = UDim2.new(1, 0, 0, 44) })
local reportStatus = Text("", 15, { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 436), Size = UDim2.new(1, 0, 0, 30), Parent = reportWindow })

local reportTarget: Player?, reportReason: string? = nil, nil
local function DrawReportPicks()
	Clear(reportPicks)
	local query = string.lower(reportSearch.Text)
	local shown = 0
	for _, other in Players:GetPlayers() do
		if other == Player or shown >= 6 then continue end
		local name, also = ShownAs.Name(other), ShownAs.Also(other)
		if query ~= "" and not (string.find(string.lower(name), query, 1, true) or (also and string.find(string.lower(also), query, 1, true))) then continue end
		shown += 1
		local pick = SmallButton(name, { TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = shown,
			TextColor3 = if other == reportTarget then GOLD else WHITE, Parent = reportPicks })
		pick.Activated:Connect(function()
			reportTarget = other
			DrawReportPicks()
		end)
	end
	if shown == 0 then
		Text(if query == "" then "No one else is here." else "No one matches.", 15, { TextColor3 = GREY, Parent = reportPicks })
	end
end
local reasonButtons = {}
for i, reason in AdminRanks.ReportReasons do
	local button = SmallButton(reason, { TextSize = 14, LayoutOrder = i, Parent = reportReasons })
	button.Activated:Connect(function()
		reportReason = reason
		for other, b in reasonButtons do b.TextColor3 = if other == reason then GOLD else WHITE end
	end)
	reasonButtons[reason] = button
end

local function SetReportOpen(open: boolean)
	reportGui.Enabled = open
	if not open then return end
	reportTarget, reportReason = nil, nil
	reportSearch.Text, reportDetails.Text, reportStatus.Text = "", "", ""
	for _, b in reasonButtons do b.TextColor3 = WHITE end
	DrawReportPicks()
end
reportSearch:GetPropertyChangedSignal("Text"):Connect(function() if reportGui.Enabled then DrawReportPicks() end end)
reportClose.Activated:Connect(function() SetReportOpen(false) end)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(reportGui, "Enabled", function() SetReportOpen(false) end)
reportSend.Activated:Connect(function()
	if not reportTarget then reportStatus.Text, reportStatus.TextColor3 = "Pick who you're reporting.", RED return end
	if not reportReason then reportStatus.Text, reportStatus.TextColor3 = "Pick what they did.", RED return end
	reportStatus.Text, reportStatus.TextColor3 = "Sending", GREY
	local ok, success, message = pcall(ReportRF.InvokeServer, ReportRF, reportTarget.UserId, reportReason, string.sub(reportDetails.Text, 1, 300))
	reportStatus.Text = if ok then message else "Not sent. Try again"
	reportStatus.TextColor3 = if ok and success then GREEN else RED
	if ok and success then task.delay(1.5, function() reportGui.Enabled = false end) end
end)

if not Hell.On() then require(ReplicatedStorage:WaitForChild("HudActions")).Register("Report", 9, function() SetReportOpen(true) end) end
