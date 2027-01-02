


local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local CarPictures = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarPictures"))
local PadPick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadPick"))
local SearchBox = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SearchBox"))
local CarStats = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarStats"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local Make = UIStyle.Make

local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local OpenGUIRE = Remotes:WaitForChild("OpenGUIRE")
local DealershipEventRE = Remotes:WaitForChild("DealershipEvent")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FULL = Vector2.new(780, 470)
local LIST_SHARE = 0.38
local CLOSE_DISTANCE = 18
local TEXT, MUTED = Color3.fromRGB(236, 236, 236), Color3.fromRGB(160, 160, 166)
local GREEN = Color3.fromRGB(120, 200, 110)
local FIELD = Color3.fromRGB(40, 40, 45)

local gui = Make("ScreenGui", { Name = "CarDealer", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = playerGui })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local panel, titleLabel = UIStyle.Window("Vehicle dealership", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = gui })

local list = Make("ScrollingFrame", {
	Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 54), Size = UDim2.new(LIST_SHARE, -18, 1, -68),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
}, {
	Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	Make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }),
})

local none = UIStyle.Label("Nothing found", 15, { Name = "None", TextColor3 = MUTED, Position = UDim2.fromOffset(26, 56), Size = UDim2.new(LIST_SHARE, -40, 0, 44), Visible = false, Parent = panel })


local stock = {}
local Narrow
local SEARCH = 180
titleLabel.Size, titleLabel.TextScaled = UDim2.new(1, -SEARCH - 84, 0, 28), true
Make("UITextSizeConstraint", { MaxTextSize = 22, Parent = titleLabel })
local search = SearchBox.New({ Parent = panel, Right = UDim2.new(1, -58, 0, 26), Width = SEARCH, Lists = { list }, Changed = function()
	list.CanvasPosition = Vector2.zero
	Narrow()
end })
function Narrow()
	local any = false
	for _, car in stock do
		local shown = not search.On() or search.Has(car.Name, car.About, if car.Mine then "Owned" else "")
		list:FindFirstChild(car.Name).Visible = shown
		any = any or shown
	end
	none.Visible = not any
end

local side = Make("Frame", { Name = "Car", BackgroundTransparency = 1, Position = UDim2.new(LIST_SHARE, 8, 0, 56), Size = UDim2.new(1 - LIST_SHARE, -24, 1, -72), Parent = panel })
local stage = Make("ViewportFrame", {
	Name = "Stage", BackgroundColor3 = Color3.fromRGB(62, 64, 70), Size = UDim2.new(1, 0, 1, -160), Ambient = Color3.fromRGB(150, 150, 155),
	LightColor = Color3.fromRGB(255, 246, 232), LightDirection = Vector3.new(-0.6, -1, -0.5), Parent = side,
}, { Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
local camera = Make("Camera", { FieldOfView = 30, Parent = stage })
stage.CurrentCamera = camera

local nameLabel = UIStyle.Label("", 20, { Name = "CarName", Position = UDim2.new(0, 0, 1, -152), Size = UDim2.new(1, -110, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd, Parent = side })
local priceLabel = UIStyle.Label("", 18, { Name = "Price", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, -152), Size = UDim2.fromOffset(110, 24), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREEN, Parent = side })
local aboutLabel = UIStyle.Label("", 14, { Name = "About", Position = UDim2.new(0, 0, 1, -128), Size = UDim2.new(1, 0, 0, 18), TextColor3 = MUTED, TextTruncate = Enum.TextTruncate.AtEnd, Parent = side })


local STATS = { "Top speed", "Acceleration", "Handling", "Drift", "Health", "Braking" }
local bars: { [string]: { Row: Frame, Fill: Frame } } = {}
for i, title in STATS do
	local row = Make("Frame", { Name = title, BackgroundTransparency = 1, Position = UDim2.new((i - 1) // 3 * 0.5, (i - 1) // 3 * 8, 1, -104 + (i - 1) % 3 * 18), Size = UDim2.new(0.5, -8, 0, 14), Parent = side })
	UIStyle.Label(title, 13, { Size = UDim2.fromOffset(84, 14), Parent = row })
	local back = Make("Frame", { BackgroundColor3 = FIELD, Position = UDim2.fromOffset(88, 4), Size = UDim2.new(1, -88, 0, 6), Parent = row }, { Make("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	bars[title] = { Row = row, Fill = Make("Frame", { Name = "Fill", BackgroundColor3 = TEXT, Size = UDim2.fromScale(0, 1), Parent = back }, { Make("UICorner", { CornerRadius = UDim.new(0, 3) }) }) }
end
local function ShowStats(car)
	local stats: any = CarStats.For(car.Name, string.find(car.About, "^Motorbike") ~= nil)
	local all: any = if stats then table.clone(stats) else {}
	all["Top speed"], all.Acceleration = car.Speed, car.Pull
	for title, bar in bars do
		bar.Row.Visible = all[title] ~= nil
		bar.Row.Size = UDim2.new(if stats then 0.5 else 1, if stats then -8 else 0, 0, 14)
		bar.Fill.Size = UDim2.fromScale(all[title] or 0, 1)
	end
end
local buyButton = UIStyle.TextButton("", { Name = "Buy", Position = UDim2.new(0, 0, 1, -46), Size = UDim2.new(1, 0, 0, 46), Parent = side })

local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(FULL.X, view.X - 24), math.min(FULL.Y, view.Y - 24))
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)



local shown: Model? = nil
local picked: any = nil
local reach, height = 10, 5

local function ShowCar(car)
	picked = car
	nameLabel.Text = car.Name
	priceLabel.Text = if car.Mine then "Owned" else ShopCatalog.Format(car.Price)
	local ready = car.Mine or Afford.Can(car.Price)
	priceLabel.TextColor3 = if car.Mine then TEXT elseif ready then GREEN else MUTED
	aboutLabel.Text = car.About
	ShowStats(car)
	buyButton.Text = if car.Mine then "Spawn" else "Buy for " .. ShopCatalog.Format(car.Price)
	Afford.Show(buyButton, ready)
	for _, row in list:GetChildren() do
		if row:IsA("GuiButton") then row.BackgroundTransparency = if row.Name == car.Name then THEME.Row.Selected else THEME.Row.Transparency end
		local outline = row:FindFirstChild("Picked")
		if outline then (outline :: UIStroke).Enabled = row.Name == car.Name end
	end
	if shown then shown:Destroy() shown = nil end
	task.spawn(function()
		local model = CarPictures.Get(car.Name)
		if model and picked == car then
			if shown then shown:Destroy() end
			shown, reach, height = model, model:GetAttribute("Reach"), model:GetAttribute("Height")
			model.Parent = stage
		end
	end)
end

RunService.RenderStepped:Connect(function()
	if not gui.Enabled or not shown then return end

	local size = stage.AbsoluteSize
	local narrow = math.min(1, size.X / math.max(size.Y, 1) * 0.62)
	local distance = reach / math.sin(math.rad(camera.FieldOfView / 2)) * 0.68 / narrow

	distance = math.max(distance, height / 2 / math.tan(math.rad(camera.FieldOfView / 2)) * 1.3 + reach * 0.9)
	local angle = os.clock() * 0.5
	camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle), 0.32, math.cos(angle)).Unit * distance, Vector3.yAxis * reach * -0.1)
end)



local openedAt: Vector3? = nil
local function Close()
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local function Open(cars, title: string?)
	if title then titleLabel.Text = title end
	for _, child in list:GetChildren() do
		if child:IsA("GuiButton") then child:Destroy() end
	end
	stock = cars
	local keep = if gui.Enabled and picked then picked.Name else nil
	local first
	for i, car in cars do
		local row = UIStyle.Row("TextButton", { Name = car.Name, LayoutOrder = i, Size = UDim2.new(1, -8, 0, 44), AutoButtonColor = true, Parent = list })
		Make("UIStroke", { Name = "Picked", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = TEXT, Thickness = 1.2, Transparency = 0.3, Enabled = false, Parent = row })
		UIStyle.Label(car.Name, 15, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -96, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		UIStyle.Label(if car.Mine then "Owned" else ShopCatalog.Format(car.Price), 14, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 84, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if car.Mine then TEXT elseif Afford.Can(car.Price) then GREEN else MUTED, Parent = row,
		})
		row.NextSelectionRight = buyButton
		row.Activated:Connect(function() ShowCar(car) end)
		PadPick(row, buyButton, function() if picked ~= car then ShowCar(car) end end, 0.2)
		if car.Name == keep or not first then first = car end
	end
	if not first then return end
	Narrow()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	openedAt = root and root.Position
	gui.Enabled = true
	ShowCar(first)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = if keep then buyButton else list:FindFirstChild(first.Name) end
end

OpenGUIRE.OnClientEvent:Connect(function(name, _, cars, title)
	if name == "CarDealer" and type(cars) == "table" then Open(cars, title) end
end)
buyButton.Activated:Connect(function()
	if not picked then return end
	DealershipEventRE:FireServer(if picked.Mine then "Spawn" else "Purchase", picked.Name)
	if picked.Mine then Close() end
end)
UIStyle.CloseButton(panel, Close)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB and not UserInputService:GetFocusedTextBox() then Close() end
end)


task.spawn(function()
	while true do
		task.wait(0.3)
		if not gui.Enabled then continue end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or (openedAt and (root.Position - openedAt).Magnitude > CLOSE_DISTANCE) then Close() end
	end
end)
