


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FoldLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FoldLayout"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudFold = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudFold"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local UISound = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("UISound"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local THEME = UIStyle.Current()

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local ActionRF = remotes:WaitForChild("Crew")
local StateRE = remotes:WaitForChild("CrewState")

local HUD = THEME.HudBox or THEME.Panel
local WHITE, MUTED = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local STATUS = {
	Alive = { "Alive", GREEN },
	Downed = { "Down", Color3.fromRGB(240, 204, 64) },
	Dead = { "Dead", RED },
	Away = { "Away", MUTED },
}
local STATUS_WIDTH = 44
local TOUCH = UIStyle.Touch()
local TALL = if TOUCH then 44 else 34
local PANEL_SIZE = Vector2.new(460, 520)
local WIDE = 620
local NO_CREW = 170

local New = UIStyle.Make
local function Text(props: { [string]: any })
	return UIStyle.Label(props.Text or "", props.TextSize or 15, props)
end
local function Button(text: string, props: { [string]: any }): TextButton
	return UIStyle.TextButton(text, props, true)
end

local function Member(parent: Instance, right: number, size: number)
	local name = Text({ FontFace = THEME.Bold, TextSize = size, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -right - STATUS_WIDTH - 6, 1, 0), Parent = parent })
	local word = Text({ FontFace = THEME.Bold, TextSize = size, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -right, 0, 0), Size = UDim2.new(0, STATUS_WIDTH, 1, 0), Parent = parent })
	return function(member)
		local status = STATUS[member.Status]
		local here = Players:GetPlayerByUserId(member.Id)
		name.Text = (if member.Leader then "★ " else "") .. (if here and not ShownAs.Other(here) then ShopCatalog.WithLevel(here, member.Name) else member.Name)
		word.Text, word.TextColor3 = if status then status[1] else "", if status then status[2] else WHITE
	end
end

local state = nil
local gui = New("ScreenGui", { Name = "Crew", ResetOnSpawn = false, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })



local hud = New("Frame", {
	Name = "CrewList", BackgroundTransparency = 1, Size = UDim2.fromOffset(if TOUCH then 196 else 220, 0),
	AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = gui,
}, { New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }),
	New("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }) })
UIStyle.Dress(hud, HUD)
HudLayout.Put("Crew", hud, Vector2.zero, UDim2.fromOffset(14, 14), 1)
hud:SetAttribute("Window", false)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook")).Watch(hud)
local hudTitle = Text({ LayoutOrder = 0, TextScaled = true, Size = UDim2.new(1, -FoldLayout.Room(TOUCH), 0, 20), Parent = hud })
New("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = 16, Parent = hudTitle })
HudFold.Add("Crew", hud, Vector2.new(6, 15), false, function() HudActions.Run("Crew") end)
local hudRows = {}

local function SortedMembers()
	local members = table.clone(state.Members)
	local order = { Alive = 1, Downed = 2, Dead = 3, Away = 4 }
	table.sort(members, function(a, b)
		if a.Leader ~= b.Leader then return a.Leader end
		if order[a.Status] ~= order[b.Status] then return order[a.Status] < order[b.Status] end
		return a.Name < b.Name
	end)
	return members
end




local function Place()
	if UIStyle.Touch() then
		if player:GetAttribute("HudCovered") or not gui.Enabled then return end
		local at = Vector2.new(14, 14)
		for _, id in { "Map", "Ammo" } do
			local corner, size, showing = HudLayout.Rect(id)
			if showing and not HudLayout.Moved(id) and not (id == "Ammo" and HudLayout.Mirrored()) then
				at = Vector2.new(corner.X, corner.Y + size.Y + 8) - gui.AbsolutePosition
			end
		end
		HudLayout.Put("Crew", hud, Vector2.zero, UDim2.fromOffset(math.round(at.X), math.round(at.Y)), 1)
		return
	end
	local chat = player.PlayerGui:FindFirstChild("Chat")
	local box = chat and chat:FindFirstChildWhichIsA("GuiObject")
	local x, mine = 14, hud.AbsoluteSize
	local over, _, mapped = HudLayout.Rect("Map")
	if mapped and not HudLayout.Moved("Map") then
		local at = over - gui.AbsolutePosition - Vector2.new(0, 8)
		local corner, size, armed = HudLayout.Rect("Ammo")
		if armed then
			local from = corner - gui.AbsolutePosition
			if from.X < at.X + mine.X and from.X + size.X > at.X and from.Y < at.Y and from.Y + size.Y > at.Y - mine.Y then at = Vector2.new(at.X, from.Y - 8) end
		end
		local chatEnd = if box and box.Visible then box.AbsolutePosition.Y + box.AbsoluteSize.Y - gui.AbsolutePosition.Y else 0
		if at.Y - mine.Y >= chatEnd + 4 then
			HudLayout.Put("Crew", hud, Vector2.new(0, 1), UDim2.fromOffset(math.round(at.X), math.round(at.Y)), 1)
			return
		end
	end
	local y = if box then box.AbsolutePosition.Y + box.AbsoluteSize.Y else workspace.CurrentCamera.ViewportSize.Y * 0.3
	y += 8
	local function On(id: string): (number?, number)
		local corner, size, showing = HudLayout.Rect(id)
		if not showing then return nil, 0 end
		local from = corner - gui.AbsolutePosition
		local to = from + size
		return if from.X < x + mine.X and to.X > x and from.Y < y + mine.Y and to.Y > y then to.X else nil, to.Y
	end

	local right, bottom = On("Map")
	if right and bottom + 8 + mine.Y <= gui.AbsoluteSize.Y then y = bottom + 8
	elseif right then x = math.round(right + 8) end
	right = On("Ammo")
	if right then x = math.round(right + 8) end
	HudLayout.Put("Crew", hud, Vector2.zero, UDim2.fromOffset(x, y), 1)
end
task.spawn(function()
	while true do
		if hud.Visible then Place() end
		task.wait(1)
	end
end)
HudLayout.Placed:Connect(function(id: string)
	if hud.Visible and (id == "Map" or id == "Ammo") then Place() end
end)

local function UpdateHud()
	hud.Visible = state ~= nil and not player:GetAttribute("InCreator") and not player:GetAttribute("HudCovered") and not player:GetAttribute("ListOverBar")
		and not player:GetAttribute("ActionsOpen") and not player:GetAttribute("WindowOpen") and HudLayout.On("Crew")
	Place()
	if not state then return end
	hudTitle.Text = state.Name
	local members = if HudFold.Is("Crew", HudFold.Folded) then {} else SortedMembers()
	for i, member in members do
		local row = hudRows[i]
		if not row then
			local frame = New("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 18), Parent = hud })
			row = { Frame = frame, Show = Member(frame, 0, 14) }
			hudRows[i] = row
		end
		row.Show(member)
		row.Frame.Visible = true
	end
	for i = #members + 1, #hudRows do hudRows[i].Frame.Visible = false end
end
HudLayout.Watch("Crew", UpdateHud)
for _, name in { "HudCovered", "ListOverBar", "ActionsOpen", "WindowOpen" } do player:GetAttributeChangedSignal(name):Connect(UpdateHud) end



local backdrop = New("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Visible = false, Parent = New("ScreenGui", {
		Name = "CrewMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 31, Parent = player.PlayerGui }),
})
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(backdrop, "Visible")
local panel = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
	Active = true, Parent = backdrop,
})
UIStyle.Dress(panel, THEME.Panel)
local scale = New("UIScale", { Parent = panel })
local Render
local short = false
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	local was = short
	short = view.Y - 24 < PANEL_SIZE.Y
	local wide = if short then WIDE else PANEL_SIZE.X
	scale.Scale = math.min(TvSize.Window(), (view.X - 24) / wide)
	panel.Size = UDim2.fromOffset(wide, math.min(if state then PANEL_SIZE.Y else NO_CREW, (view.Y - 24) / scale.Scale))
	if short ~= was and state and backdrop.Visible then Render() end
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
TvSize.Changed(Fit)

local title = Text({ TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(22, 14), Size = UDim2.new(1, -160, 0, 32), Parent = panel })
local count = Text({ FontFace = THEME.Bold, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 14), Size = UDim2.fromOffset(60, 32), Parent = panel })
local closeButton = Button("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(44, 44), Parent = panel })
local message = Text({ FontFace = THEME.Bold, TextColor3 = RED, TextSize = 14, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -8),
	Size = UDim2.new(1, -44, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
local body = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 58), Size = UDim2.new(1, -44, 1, -90), Parent = panel })

local busy = false
local function Act(action: string, value: any)
	if busy then return end
	busy = true
	message.Text = ""
	local ok, problem = pcall(ActionRF.InvokeServer, ActionRF, action, value)
	busy = false
	if not ok then
		message.Text = "No answer"
	elseif problem then
		message.Text = problem
	end
	if message.Text ~= "" then UISound.Play("Error") end
	task.delay(0.3, function() if backdrop.Visible then Render() end end)
end

local function Clear()
	for _, child in body:GetChildren() do child:Destroy() end
end


local function List(heading: string, position: UDim2, size: UDim2)
	local box = New("Frame", { BackgroundTransparency = 1, Position = position, Size = size, Parent = body })
	Text({ Text = heading, FontFace = THEME.Bold, Size = UDim2.new(1, 0, 0, 20), Parent = box })
	return New("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -24), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = MUTED, Parent = box,
	}, { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }), New("UIPadding", { PaddingRight = UDim.new(0, 8) }) })
end
local function Row(order: number, parent: Instance)
	return UIStyle.Row("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, TALL), Parent = parent })
end
local function Inner(row: Instance)
	return New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = row })
end
local function EndButton(text: string, colour: Color3, row: Instance): TextButton
	return Button(text, { TextColor3 = colour, TextSize = 14, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 64, 1, 0), Parent = row })
end

local function RenderNoCrew()
	title.Text, count.Text = "Crew", ""
	local box = New("TextBox", {
		FontFace = THEME.Font, PlaceholderText = "Name, 3 to 20 letters", PlaceholderColor3 = MUTED, Text = "",
		TextColor3 = WHITE, TextSize = 16, ClearTextOnFocus = false, Size = UDim2.new(1, -110, 0, 44), Parent = body,
	}, { New("UIStroke", { Color = WHITE, Thickness = 1.2, Transparency = 0.82, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }), New("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })
	UIStyle.Dress(box, THEME.Small)
	box.TextXAlignment = Enum.TextXAlignment.Left
	UIStyle.TextButton("Start", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(100, 44), Parent = body }).Activated:Connect(function()
		Act("Create", box.Text)
	end)
end

local disbandArmed = false
local leadArmed: number? = nil
local function RenderCrew()
	local leader = state.Leader == player.UserId
	title.Text, count.Text = state.Name, ("%d / %d"):format(#state.Members, state.Max)


	local foot = -TALL - 12
	local both = leader and not short
	local list = List("Members", UDim2.new(), UDim2.new(if leader and short then 0.5 else 1, if leader and short then -8 else 0, if both then 0.55 else 1, foot * (if both then 0.55 else 1)))
	for i, member in SortedMembers() do
		local row = Row(i, list)
		local kick = leader and member.Id ~= player.UserId
		local lead = kick and not short
		Member(Inner(row), if lead then 128 elseif kick then 60 else 0, 15)(member)
		if kick then EndButton("Kick", RED, row).Activated:Connect(function() Act("Kick", member.Id) end) end
		if lead then
			local button = EndButton(if leadArmed == member.Id then "Sure?" else "Leader", WHITE, row)
			button.Position = UDim2.new(1, -68, 0, 0)
			button.Activated:Connect(function()
				if leadArmed == member.Id then
					leadArmed = nil
					Act("Lead", member.Id)
					return
				end
				leadArmed = member.Id
				Render()
				task.delay(4, function() if leadArmed == member.Id then leadArmed = nil end end)
			end)
		end
	end

	if leader then
		local invite = List("Invite", if short then UDim2.new(0.5, 8, 0, 0) else UDim2.new(0, 0, 0.55, foot * 0.55 + 10),
			if short then UDim2.new(0.5, -8, 1, foot) else UDim2.new(1, 0, 0.45, foot * 0.45 - 10))
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and not other:GetAttribute("CrewId") then
				n += 1
				local row = Row(n, invite)
				Text({ Text = ShopCatalog.WithLevel(other, ShownAs.Name(other)), FontFace = THEME.Bold, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -60, 1, 0), Parent = Inner(row) })
				EndButton("Invite", GREEN, row).Activated:Connect(function() Act("Invite", other) end)
			end
		end
		if n == 0 then Text({ Text = "Nobody", FontFace = THEME.Bold, TextColor3 = MUTED, Size = UDim2.new(1, 0, 0, 24), Parent = invite }) end
	end


	local split = UIStyle.Row(if leader then "TextButton" else "Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, -6, 0, TALL), Parent = body })
	local inner = Inner(split)
	Text({ Text = "Money split", FontFace = THEME.Bold, Size = UDim2.fromScale(1, 1), Parent = inner })
	Text({ Text = if state.Split then "On" else "Off", FontFace = THEME.Bold, TextColor3 = if state.Split then GREEN else RED, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1), Parent = inner })
	if leader then split.Activated:Connect(function() Act("Split", not state.Split) end) end
	Button(if not leader then "Leave" elseif disbandArmed then "Sure?" else "Disband", { TextColor3 = RED, AnchorPoint = Vector2.one, Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.5, -6, 0, TALL), Parent = body })
		.Activated:Connect(function()
			if leader and not disbandArmed then
				disbandArmed = true
				Render()
				task.delay(4, function() disbandArmed = false end)
				return
			end
			disbandArmed = false
			Act("Leave")
		end)
end

function Render()
	Fit()
	Clear()
	if state then RenderCrew() else RenderNoCrew() end
end

local function SetOpen(open: boolean)
	backdrop.Visible = open
	if open then
		message.Text = ""
		disbandArmed, leadArmed = false, nil
		Render()
	end
end

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Event:Connect(function() SetOpen(true) end)
openEvent.Parent = script
closeButton.Activated:Connect(function() SetOpen(false) end)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(backdrop, "Visible", function() SetOpen(false) end)
UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then task.defer(SetOpen, false) end
end)



local lastShape = ""
local function Shape(): string
	if not state then return "none" end
	local parts = { state.Name, tostring(state.Split) }
	for _, m in state.Members do table.insert(parts, m.Id .. m.Status) end
	table.sort(parts)
	return table.concat(parts, "|")
end
Players.PlayerAdded:Connect(function() if backdrop.Visible and state then Render() end end)
Players.PlayerRemoving:Connect(function() if backdrop.Visible and state then task.defer(Render) end end)



local card = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(300, 86), Visible = false, Parent = gui,
})
TopStack.Track(card, TopStack.Order.Offer)
local cardFrom = Text({ FontFace = THEME.Bold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 22), Parent = card })
local cardCrew = Text({ FontFace = THEME.Bold, TextColor3 = MUTED, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 18), Parent = card })
local cardToken = 0
local cardCrewId: string? = nil
local function Answer(accept: boolean)
	card.Visible = false
	cardToken += 1
	local token = cardToken
	task.spawn(function()
		local ok, problem = pcall(ActionRF.InvokeServer, ActionRF, "Respond", accept, cardCrewId)
		if ok and problem and cardToken == token then cardFrom.Text, cardCrew.Text = "Crew", problem; cardCrew.TextColor3 = RED; card.Visible = true; task.delay(3, function() if cardToken == token then card.Visible = false end end) end
	end)
end
local function CardButton(text: string, colour: Color3, side: number, accept: boolean)
	local button = UIStyle.WordButton(text, { TextSize = 18, TextColor3 = colour, AnchorPoint = Vector2.new(side, 1), Position = UDim2.fromScale(side, 1), Size = UDim2.new(0.5, 0, 0, 44), Parent = card })
	button.Activated:Connect(function() Answer(accept) end)
end
CardButton("Join", GREEN, 0, true)
CardButton("No", RED, 1, false)



StateRE.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "State" then
		state = data
		UpdateHud()
		local shape = Shape()
		if backdrop.Visible and shape ~= lastShape then Render() end
		lastShape = shape
	elseif kind == "Invite" then
		cardFrom.Text, cardCrew.Text, cardCrew.TextColor3 = data.From, "Crew: " .. data.Crew, MUTED
		cardCrewId = data.Id
		card.Visible = true
		cardToken += 1
		local token = cardToken
		task.delay(data.Time or 60, function()
			if cardToken == token then card.Visible = false end
		end)
	end
end)

HudActions.Register("Crew", 1, function() SetOpen(not backdrop.Visible) end)

local function UpdateShown()
	local inCreator = player:GetAttribute("InCreator") == true
	backdrop.Parent.Enabled = not inCreator
	card.Visible = card.Visible and not inCreator
	UpdateHud()
end
player:GetAttributeChangedSignal("InCreator"):Connect(UpdateShown)
UpdateShown()
