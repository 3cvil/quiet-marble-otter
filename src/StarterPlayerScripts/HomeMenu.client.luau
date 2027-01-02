

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local HousingPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HousingPrices"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Make = UIStyle.Make

local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local menuRE = Remotes:WaitForChild("GUIUpdates"):WaitForChild("OpenHousingPurchaseMenu")
local actionRE = Remotes:WaitForChild("HousingPurchase")

local player = Players.LocalPlayer
local WIDTH, HEIGHT, LOSES, ROW = 460, 398, 28, 52
local PICTURE = 190
local MOST_ROWS = 2
local CLOSE_DISTANCE = 8
local TEXT, MUTED = Color3.fromRGB(236, 236, 236), Color3.fromRGB(160, 160, 166)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)

local gui = Make("ScreenGui", { Name = "HomeMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local panel, title = UIStyle.Window("", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = gui })
title.Size = UDim2.new(1, -76, 0, 28)
title.TextTruncate = Enum.TextTruncate.AtEnd
local closeButton = UIStyle.TextButton("X", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = panel }, true)

local body = Make("ScrollingFrame", {
	Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -24, 1, -64),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
}, { Make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
local picture = Make("ImageLabel", { Name = "Picture", LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(40, 40, 45), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop,
	Size = UDim2.new(1, -8, 0, PICTURE), Parent = body }, { Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
local facts = Make("Frame", { Name = "Facts", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 22), Parent = body })
local tierLabel = UIStyle.Label("", 15, { Size = UDim2.new(0.7, 0, 1, 0), TextColor3 = MUTED, Parent = facts })
local stateLabel = UIStyle.Label("", 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.3, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = facts })

local perks = Make("Frame", { Name = "Perks", LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 40), Parent = body }, {
	Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill }),
})
local losesLabel = UIStyle.Label("Your upgrades stay in your old home", 14, { Name = "Loses", LayoutOrder = 4, Size = UDim2.new(1, -8, 0, 20), TextColor3 = Color3.fromRGB(232, 192, 92), Visible = false, Parent = body })
local buttons = Make("Frame", { Name = "Buttons", LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 46), Parent = body }, {
	Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill }),
})

local function Button(name: string, order: number): TextButton
	local button = UIStyle.TextButton("", { Name = name, LayoutOrder = order, Size = UDim2.new(0, 100, 1, 0), Parent = buttons })
	button.Activated:Connect(function() actionRE:FireServer(name) end)
	return button
end
local enterButton, rentButton = Button("Enter", 1), Button("Rent", 2)
enterButton.Text = "Enter"

local rows = 0
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	local tall = HEIGHT + (if losesLabel.Visible then LOSES else 0)
	panel.Size = UDim2.fromOffset(math.min(WIDTH, view.X - 24), math.min(tall + ROW * math.min(rows, MOST_ROWS), view.Y - 24))

	picture.Size = UDim2.new(1, -8, 0, math.clamp(PICTURE - (tall - panel.Size.Y.Offset), 80, PICTURE))
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)

local openedAt: Vector3? = nil
local function Close()
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local function Open(home)
	title.Text = home.Name
	picture.Image = HousingPrices.Pictures[home.Interior] or ""
	picture.Visible = picture.Image ~= ""
	local short = not home.Mine and ShopCatalog.PlayerLevel(player) < home.Level
	stateLabel.Text = if home.Mine then "Your home" elseif home.Taken then "Taken" elseif short then "Level " .. home.Level else ""
	stateLabel.TextColor3 = if home.Mine then GREEN else RED
	enterButton.Visible = home.Mine
	rentButton.Visible = not short and not home.Taken and not home.Mine
	local rent = ("%s %s"):format(ShopCatalog.Format(home.Rent), HousingPrices.RentEvery)
	rentButton.Text = "Rent " .. rent

	local tier = HousingPrices.TierNames[home.Tier] or ""
	tierLabel.Text = if rentButton.Visible or home.Mine then tier else ("%s, %s"):format(tier, rent)
	Afford.Show(rentButton, Afford.Can(home.Rent))
	losesLabel.Visible = home.Loses and rentButton.Visible
	buttons.Visible = enterButton.Visible or rentButton.Visible
	for _, old in perks:GetChildren() do
		if old:IsA("Frame") then old:Destroy() end
	end
	for i, fact in HousingPrices.Facts(home.Tier) do
		local cell = Make("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.new(0, 60, 1, 0), Parent = perks })
		UIStyle.Label(fact[2], 16, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, Parent = cell })
		UIStyle.Label(fact[1], 13, { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = MUTED, Parent = cell })
	end

	for _, row in body:GetChildren() do
		if row.Name == "Neighbour" then row:Destroy() end
	end
	for i, neighbour in home.Neighbours do
		local row = UIStyle.Row("TextButton", { Name = "Neighbour", LayoutOrder = 10 + i, Size = UDim2.new(1, -8, 0, 44), AutoButtonColor = not neighbour.Locked, Active = not neighbour.Locked, Parent = body })
		UIStyle.Label(neighbour.Name, 15, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -110, 1, 0), TextColor3 = TEXT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		UIStyle.Label(if neighbour.Locked then "Locked" else "Enter", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 90, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if neighbour.Locked then MUTED else GREEN, Parent = row })
		if not neighbour.Locked then row.Activated:Connect(function() actionRE:FireServer("Visit", neighbour.Id) end) end
	end
	rows = #home.Neighbours
	Fit()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	openedAt = root and root.Position
	gui.Enabled = true
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if enterButton.Visible then enterButton elseif rentButton.Visible then rentButton else closeButton
	end
end

menuRE.OnClientEvent:Connect(function(open, home)
	if open and type(home) == "table" then Open(home) else Close() end
end)
closeButton.Activated:Connect(Close)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB then Close() end
end)


task.spawn(function()
	while true do
		task.wait(0.3)
		if not gui.Enabled then continue end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or player.Character:GetAttribute("Downed") or (openedAt and (root.Position - openedAt).Magnitude > CLOSE_DISTANCE) then Close() end
	end
end)


local doors = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("HousingInteracts")

local function IsMine(door: Instance): boolean
	local name = door:GetAttribute("PropertyName")
	return name ~= nil and string.find("\n" .. (player:GetAttribute("Homes") or ""), "\n" .. name .. "|", 1, true) ~= nil
end
local function ShowDoor(door: Instance)
	local deadline = os.clock() + 10
	local prompt = door:FindFirstChildOfClass("ProximityPrompt")
	while not prompt and os.clock() < deadline do
		task.wait(0.2)
		prompt = door:FindFirstChildOfClass("ProximityPrompt")
	end
	local mine = IsMine(door)
	if prompt then prompt.ActionText = if mine then "Enter house" else "View house" end
	local beside = door:WaitForChild("ViewHouse", 10)
	local view = beside and beside:WaitForChild("ProximityPrompt", 10)
	if view then view.Enabled = IsMine(door) end
end
doors.ChildAdded:Connect(ShowDoor)
player:GetAttributeChangedSignal("Homes"):Connect(function()
	for _, door in doors:GetChildren() do task.spawn(ShowDoor, door) end
end)
for _, door in doors:GetChildren() do task.spawn(ShowDoor, door) end
