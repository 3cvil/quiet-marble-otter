

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if Hell.On() or workspace:GetAttribute("Learn") then return end

local Client = ReplicatedStorage:WaitForChild("Client")
local InviteRewards = require(ReplicatedStorage:WaitForChild("InviteRewards"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Invites")

local player = Players.LocalPlayer
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local GREEN, RED, GOLD = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95), Color3.fromRGB(232, 186, 72)
local REFRESH = 20
local COLOURS = { Tomorrow = GOLD, ["New account"] = GOLD, ["Not friends"] = RED }
local CASH = ShopCatalog.Format(InviteRewards.CASH)
local New, Label = UIStyle.Make, UIStyle.Label

local gui = New("ScreenGui", { Name = "InviteMenu", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 7, Parent = player:WaitForChild("PlayerGui") })
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel = UIStyle.Window("Invite friends", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 440), Parent = gui })
local close = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 44), Parent = panel }, true)
local invite = UIStyle.TextButton("Invite", { Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 0, 48), TextSize = 18, Parent = panel })
invite:SetAttribute("PadFirst", true)
Label(("%d min together, each:\n%s + %d min double time"):format(InviteRewards.MINUTES, CASH, InviteRewards.DOUBLE), 14, { Position = UDim2.fromOffset(16, 111), Size = UDim2.new(0.62, -16, 0, 34), TextColor3 = GOLD, Parent = panel })
local status = Label("", 14, { Position = UDim2.new(0.62, 0, 0, 118), Size = UDim2.new(0.38, -16, 0, 24), TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
local scroll = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 146), Size = UDim2.new(1, -24, 1, -214),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel },
	{ New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })


local strip = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -24, 0, 48), Parent = panel },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local cells = {}
for i, step in InviteRewards.Steps do
	local count = #InviteRewards.Steps
	local cell = UIStyle.Row("TextButton", { LayoutOrder = i, Size = UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0), AutoButtonColor = false, Interactable = false, Selectable = false, Parent = strip })
	local function Line(size: number, y: number, tall: number): TextLabel
		return Label("", size, { Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -8, 0, tall), TextXAlignment = Enum.TextXAlignment.Center, Parent = cell })
	end
	cells[i] = { Cell = cell, Top = Line(14, 6, 18), Name = Line(13, 24, 18) }
	cells[i].Name.Text = step.Name
end

local names: { [number]: string } = {}
local function ShowName(label: TextLabel, id: number)
	local here = Players:GetPlayerByUserId(id)
	if here then names[id] = here.Name end
	if names[id] then
		label.Text = names[id]
		return
	end
	task.spawn(function()
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		if ok then names[id] = name end
		label.Text = if ok then name else "Friend"
	end)
end

local function Row(friend, order: number, invitedYou: boolean?)
	local row = UIStyle.Row("Frame", { Name = "Friend", Size = UDim2.new(1, -6, 0, 52), LayoutOrder = order, Parent = scroll })
	New("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(40, 40), Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(friend.Id), Parent = row },
		{ New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	ShowName(Label("", 16, { Position = UDim2.fromOffset(56, if invitedYou then 6 else 0), Size = if invitedYou then UDim2.new(1, -170, 0, 22) else UDim2.new(1, -170, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }), friend.Id)
	if invitedYou then Label("Invited you", 13, { Position = UDim2.fromOffset(56, 27), Size = UDim2.new(1, -170, 0, 18), TextColor3 = GREY, Parent = row }) end
	local paid = friend.State == "Paid"
	Label(if paid then "✓" else friend.State or ("%d / %d min"):format(friend.Minutes, InviteRewards.MINUTES), if paid then 20 else 15,
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 100, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if paid then GREEN else COLOURS[friend.State] or WHITE, Parent = row })
end

local drawn = ""
local function Draw(now)
	local friends = now.Friends
	table.sort(friends, function(a, b)
		if (a.State == "Paid") ~= (b.State == "Paid") then return b.State == "Paid" end
		return if a.Minutes == b.Minutes then a.At > b.At else a.Minutes > b.Minutes
	end)
	status.Text = if now.Counts then "" else "No private servers"
	status.TextColor3 = GOLD

	local reached = player:GetAttribute("InviteStep") or 0
	local nextFound = false
	for i, step in InviteRewards.Steps do
		local cell, got = cells[i], reached >= step.Friends
		local title = got and step.Friends == InviteRewards.TITLE_AT
		cell.Top.Text = if title then (if now.Title then "Title on" else "Title off") elseif got then "✓"
			elseif not nextFound then ("%d / %d friend%s"):format(now.Paid, step.Friends, if step.Friends == 1 then "" else "s")
			else step.Friends .. " friends"
		cell.Top.TextColor3 = if title and not now.Title then GREY elseif got then GREEN elseif not nextFound then WHITE else GREY
		cell.Name.TextColor3 = if got or not nextFound then WHITE else GREY
		cell.Cell.Interactable, cell.Cell.Selectable, cell.Cell.AutoButtonColor = title, title, title
		nextFound = nextFound or not got
	end


	local all = {}
	for _, friend in friends do table.insert(all, ("%d %d %s"):format(friend.Id, friend.Minutes, friend.State or "")) end
	if now.By then table.insert(all, ("by %d %d %s"):format(now.By.Id, now.By.Minutes, now.By.State or "")) end
	local text = table.concat(all, "|") .. "."
	if text == drawn then return end
	drawn = text
	for _, row in scroll:GetChildren() do
		if row:IsA("GuiObject") then row:Destroy() end
	end
	if now.By then Row(now.By, 0, true) end
	for i, friend in friends do Row(friend, i) end
	if #friends == 0 and not now.By then
		Label("None yet", 15, { Size = UDim2.new(1, -6, 0, 52), TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Center, Parent = scroll })
	end
end

local function Ask(what: string)
	local ok, now = pcall(remote.InvokeServer, remote, what)
	if ok and now then Draw(now) end
end

local opened = 0
local function SetOpen(open: boolean)
	local other = if open then gui.Parent:FindFirstChild("ServerMenu") else nil
	if other then other.Enabled = false end
	gui.Enabled = open
	opened += 1
	if not open then return end
	status.Text = ""
	local this = opened
	task.spawn(function()
		while gui.Enabled and opened == this do
			Ask("Status")
			task.wait(REFRESH)
		end
	end)
end
close.Activated:Connect(function() SetOpen(false) end)
require(Client:WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)
cells[#cells].Cell.Activated:Connect(function() Ask("Title") end)

local asking = false
invite.Activated:Connect(function()
	if asking then return end
	asking = true
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = ("%d min together: %s and %d min double time each"):format(InviteRewards.MINUTES, CASH, InviteRewards.DOUBLE)
		pcall(SocialService.PromptGameInvite, SocialService, player, options)
	else
		status.Text, status.TextColor3 = "Can't invite now", RED
	end
	asking = false
end)

local TopbarIcons = require(script.Parent:WaitForChild("TopbarIcons"))
TopbarIcons.Add("Invite friends", "rbxasset://textures/ui/Settings/MenuBarIcons/PlayersTabIcon.png", 2, function() SetOpen(not gui.Enabled) end, "Invite")
require(ReplicatedStorage:WaitForChild("HudActions")).Register("Invite friends", 12, function() SetOpen(not gui.Enabled) end)
