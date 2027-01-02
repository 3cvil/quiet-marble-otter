

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Products = require(ReplicatedStorage:WaitForChild("DeveloperProductIDs")).MultiUse
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local HomeUpgrades = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HomeUpgrades"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Make = UIStyle.Make
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HomePanel")
local HidePrompts = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))

local player = Players.LocalPlayer
local FULL = Vector2.new(480, 520)
local CLOSE_DISTANCE = 9
local MUTED = Color3.fromRGB(160, 160, 166)
local GREEN, AMBER, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(232, 192, 92), Color3.fromRGB(240, 100, 95)
local DOOR_COLORS = { Locked = GREEN, Friends = AMBER, Unlocked = RED }

local gui = Make("ScreenGui", { Name = "HomePanel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
HidePrompts(gui, "Enabled")
local panel = UIStyle.Window("Home", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = gui })
local closeButton = UIStyle.TextButton("X", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = panel }, true)
local bank = UIStyle.Label("", 15, { Name = "Bank", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 4), Size = UDim2.fromOffset(180, 44), TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
require(ReplicatedStorage.Client:WaitForChild("BankLine"))(bank)
local body = Make("ScrollingFrame", {
	Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -24, 1, -60),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
}, {
	Make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	Make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 4) }),
})

local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(FULL.X, view.X - 24), math.min(FULL.Y, view.Y - 24))
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)

local openedAt: Vector3? = nil
local waiting = false
local function Close()
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local Ask

local order = 0
local function Next(): number
	order += 1
	return order
end

local function Heading(text: string)
	UIStyle.Label(text, 14, { LayoutOrder = Next(), Size = UDim2.new(1, 0, 0, 24), TextColor3 = MUTED, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = body })
end

local function Line(height: number): Frame
	return Make("Frame", { LayoutOrder = Next(), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), Parent = body }, {
		Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end


local ROBUX = "\u{E002}"
local robuxPrices: { [number]: string } = {}
local function ShowPrice(label: TextLabel, item): boolean
	if not item.Product then
		label.Text = ShopCatalog.Cost(item.Price)
		return true
	end
	local id = Products[item.Product]
	if id == 0 or Hell.On() then
		label.Text, label.TextColor3 = "Soon", MUTED
		return false
	end
	label.Text = robuxPrices[id] or "Buy"
	if not robuxPrices[id] then
		task.spawn(function()
			local ok, sale = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Product)
			if not ok or not sale.PriceInRobux then return end
			robuxPrices[id] = ROBUX .. sale.PriceInRobux
			label.Text = robuxPrices[id]
		end)
	end
	return true
end

local function Draw(info)
	order = 0
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end

	Heading("Door")
	local doors = Line(44)
	doors.UIListLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
	for i, state in HomeUpgrades.Doors do
		local on = info.Door == state
		local button = UIStyle.TextButton(state, { Name = state, LayoutOrder = i, Size = UDim2.new(0, 90, 1, 0), Parent = doors }, true)
		button.TextColor3 = if on then DOOR_COLORS[state] else MUTED
		button.BackgroundTransparency = if on then 0.2 else 0.6
		button.Activated:Connect(function() Ask("Door", state) end)
	end

	if info.Cars then
		Heading("Garage")
		if #info.Cars == 0 then UIStyle.Label("Empty", 15, { LayoutOrder = Next(), Size = UDim2.new(1, 0, 0, 28), Parent = body }) end
		for _, name in info.Cars do
			local row = UIStyle.Row("TextButton", { Name = "Car", LayoutOrder = Next(), Size = UDim2.new(1, 0, 0, 44), Parent = body })
			UIStyle.Label(name, 15, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -90, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			UIStyle.Label("Drive", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 70, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
			row.Activated:Connect(function()
				Close()
				remote:InvokeServer("Car", name)
			end)
		end
	end

	Heading("Upgrades")
	for _, have in info.Gear do
		local item = HomeUpgrades.Find(HomeUpgrades.Gear, have.Key)
		local row = UIStyle.Row("TextButton", { Name = item.Key, LayoutOrder = Next(), Size = UDim2.new(1, 0, 0, 44), AutoButtonColor = not have.Owned, Parent = body })
		UIStyle.Label(item.Name .. (if item.Note then "  " .. item.Note else ""), 15, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -110, 1, 0), Parent = row })
		local price = UIStyle.Label(item.Done or "Owned", 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 90, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if have.Owned then GREEN else Color3.new(1, 1, 1), Parent = row })
		if have.Owned then continue end
		if ShowPrice(price, item) then row.Activated:Connect(function() Ask("Buy", item.Key) end) else row.AutoButtonColor = false end
	end

	for _, look in HomeUpgrades.Looks do
		Heading(("%s  %s"):format(look.Name, ShopCatalog.Cost(look.Price)))
		local swatches = Line(44)
		for i, option in look.Options do
			local on = info.Look[look.Key] == option.Id
			local swatch = Make("TextButton", { Name = look.Key .. option[1], LayoutOrder = i, Text = "", Size = UDim2.fromOffset(44, 44), BackgroundColor3 = option[2] }, {
				Make("UICorner", { CornerRadius = UDim.new(0, 4) }),
				Make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner, Color = Color3.new(1, 1, 1), Thickness = if on then 3 else 1, Transparency = if on then 0 else 0.75 }),
			})
			swatch:SetAttribute("KeepColour", true)
			swatch.Parent = swatches
			if not on then swatch.Activated:Connect(function() Ask("Look", look.Key, option.Id) end) end
		end
	end
end

function Ask(...)
	if waiting then return end
	waiting = true
	local selected = GuiService.SelectedObject
	local name = selected and selected:IsDescendantOf(body) and selected.Name
	local at = body.CanvasPosition
	local ok, info = pcall(remote.InvokeServer, remote, ...)
	waiting = false
	if not ok or not info then
		Close()
		return
	end
	if not gui.Enabled then return end
	Draw(info)
	body.CanvasPosition = at
	if name then GuiService.SelectedObject = body:FindFirstChild(name, true) end
end

local function Open()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or gui.Enabled then return end
	openedAt = root.Position
	body.CanvasPosition = Vector2.zero
	gui.Enabled = true
	Ask("Info")
	if gui.Enabled and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = body:FindFirstChild("Locked", true) end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "HomePanel" and prompt:GetAttribute("Owner") == player.UserId then Open() end
end)
ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name == "HomePanel" and prompt:GetAttribute("Owner") ~= player.UserId then prompt.Enabled = false end
	local part = prompt.Parent
	local house = part and part.Name == "LockPart" and part.Parent
	if not house or house:GetAttribute("OwnerUserId") ~= player.UserId or prompt.Name == "HomePanel" then return end

	local function Show() prompt.ActionText = player:GetAttribute("HomeLock") or "Lock" end
	Show()
	local changed = player:GetAttributeChangedSignal("HomeLock"):Connect(Show)
	prompt.PromptHidden:Once(function() changed:Disconnect() end)
end)
closeButton.Activated:Connect(Close)

ReplicatedStorage.RemoteEvents:WaitForChild("GUIUpdates"):WaitForChild("UpdateStorageGUI").OnClientEvent:Connect(function(action)
	if action == "ExtraStoragePurchased" and gui.Enabled then Ask("Info") end
end)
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
