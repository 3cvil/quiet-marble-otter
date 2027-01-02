


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local TouchTray = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TouchTray"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local ShopCatalog = require(game:GetService("ReplicatedStorage"):WaitForChild("ShopCatalog"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local DropRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("DropTool")
local GiveRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("GiveTool")
local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local GIVE_RANGE = 12
local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local WAIT = 2
local PAD_HOLD = 0.5

local function New(class, props)
	local object = Instance.new(class)
	for key, value in props do if key ~= "Parent" then object[key] = value end end
	object.Parent = props.Parent
	return object
end
local HUD = THEME.HudBox or THEME.Small

local function Button(text, props, style)
	style = style or THEME.Button
	local button = New("TextButton", { Text = text, FontFace = THEME.Bold, TextSize = 18, TextColor3 = WHITE, AutoButtonColor = true })
	UIStyle.Dress(button, style)
	if button.TextColor3 == WHITE then UIStyle.Outline(button) end
	for key, value in props do button[key] = value end
	return button
end

local gui = New("ScreenGui", { Name = "DropTool", ResetOnSpawn = false, DisplayOrder = 20, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

local dropGui, dropButton = TouchTray.Make("DropButton", "Button")
dropGui.DisplayOrder = 20
HudLayout.Watch("Drop", function()
	HudLayout.Button("Drop", dropButton)
	TouchTray.Face("Drop", dropButton)
end)

local shade = New("Frame", { Name = "Shade", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })
local box = New("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 116), Parent = shade })
UIStyle.Dress(box, THEME.Panel)
New("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), Parent = box })
local title = New("TextLabel", { BackgroundTransparency = 1, FontFace = THEME.Bold, TextSize = 22, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -40, 0, 28), Parent = box })
local cancel = Button("Keep it", { Name = "Keep", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, -6, 0, 44), Parent = box }, THEME.Small)
local confirm = Button("", { Name = "Confirm", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.5, -6, 0, 44), Parent = box })
UIStyle.Outline(title)
local ROWS = 40


local amountRow = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, ROWS), Size = UDim2.new(1, 0, 0, 44), Visible = false, Parent = box })
New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = amountRow })
local oneButton = Button("1", { LayoutOrder = 1, Size = UDim2.fromOffset(56, 44), TextSize = 16, Parent = amountRow }, THEME.Small)
local halfButton = Button("Half", { LayoutOrder = 2, Size = UDim2.fromOffset(68, 44), TextSize = 16, Parent = amountRow }, THEME.Small)
local allButton = Button("All", { LayoutOrder = 3, Size = UDim2.fromOffset(56, 44), TextSize = 16, Parent = amountRow }, THEME.Small)
local amountBox = New("TextBox", { LayoutOrder = 4, Size = UDim2.new(1, -198, 0, 44), FontFace = THEME.Bold, TextSize = 18, TextColor3 = WHITE,
	ClearTextOnFocus = true, PlaceholderText = "Amount", Text = "", Parent = amountRow })
UIStyle.Dress(amountBox, THEME.Small)
UIStyle.Outline(amountBox)
amountBox.PlaceholderColor3 = GREY
local giveButton = Button("", { Name = "Give", Position = UDim2.fromOffset(0, ROWS), Size = UDim2.new(1, 0, 0, 44), Visible = false, Parent = box }, THEME.Small)

local pending
local openedAt = 0
local amount, stackSize = 1, 1
local giveTo: Player? = nil


local function StackSize(tool: Tool): (number, boolean)
	local rounds = tool:FindFirstChild("Rounds")
	local isAmmo = rounds ~= nil and rounds:IsA("ValueBase") and tool:GetAttribute("AmmoType") ~= nil
	if tool:HasTag("Gun") then return 1, false end
	local total = 0
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		if container then
			for _, other in container:GetChildren() do
				if other:IsA("Tool") and other.Name == tool.Name and other:GetAttribute("AmmoType") == tool:GetAttribute("AmmoType") then
					local r = other:FindFirstChild("Rounds")
					total += if isAmmo then (if r and r:IsA("ValueBase") then r.Value else 0) else 1
				end
			end
		end
	end
	return math.max(total, 1), isAmmo
end

local function SetAmount(n: number)
	amount = math.clamp(math.floor(n), 1, stackSize)
	amountBox.Text = tostring(amount)
end
oneButton.Activated:Connect(function() SetAmount(1) end)
halfButton.Activated:Connect(function() SetAmount(math.max(1, stackSize // 2)) end)
allButton.Activated:Connect(function() SetAmount(stackSize) end)
amountBox.FocusLost:Connect(function()
	local n = tonumber((string.gsub(amountBox.Text, "[^%d]", "")))
	SetAmount(n or amount)
end)

local function Nearest(): Player?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local best, bestDistance = nil, GIVE_RANGE
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if other ~= player and otherRoot and humanoid and humanoid.Health > 0 and not character:GetAttribute("Downed") then
			local d = (otherRoot.Position - root.Position).Magnitude
			if d <= bestDistance then best, bestDistance = other, d end
		end
	end
	return best
end

local function Held(): Tool?
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool or tool:HasTag("CantBePickedUp") or tool.Name == "Fists" or tool:GetAttribute("Melee") == "Fists" then return nil end
	return tool
end

local function Close()
	pending = nil
	shade.Visible = false
end

local function Ask()
	local tool = Held()
	if not tool then return end
	pending = tool
	openedAt = os.clock()
	local isAmmo
	stackSize, isAmmo = StackSize(tool)
	amountRow.Visible = stackSize > 1
	SetAmount(stackSize)
	amountBox.PlaceholderText = if isAmmo then "Rounds" else "How many"
	giveTo = Nearest()
	giveButton.Visible = giveTo ~= nil
	giveButton.Text = if giveTo then "Give to " .. ShopCatalog.FaceName(giveTo) else ""
	local extra = (if amountRow.Visible then 52 else 0) + (if giveButton.Visible then 52 else 0)
	giveButton.Position = UDim2.fromOffset(0, ROWS + (if amountRow.Visible then 52 else 0))
	box.Size = UDim2.fromOffset(380, 116 + extra)
	title.Text = (if giveTo then "Drop or give " else "Drop ") .. tool.Name .. "?"
	shade.Visible = true
end
dropButton.Activated:Connect(Ask)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and PlayerSettings.Is("DropTool", input) then Ask() end
end)

local padPress = 0
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode ~= Enum.KeyCode.DPadDown or processed or player:GetAttribute("PadMenu") then return end
	local press = os.clock()
	padPress = press
	task.delay(PAD_HOLD, function()
		if padPress == press and not player:GetAttribute("PromptsCovered") then Ask() end
	end)
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.DPadDown then padPress = 0 end
end)
cancel:SetAttribute("PadFirst", true)
local ClientModules = ReplicatedStorage:WaitForChild("Client")
require(ClientModules:WaitForChild("MenuPrompts"))(shade, "Visible")
require(ClientModules:WaitForChild("PadClose"))(shade, "Visible", Close)
cancel.Activated:Connect(Close)
UIStyle.CloseButton(box, Close, { Position = UDim2.new(1, 14, 0, -12) })
confirm.Activated:Connect(function()
	if not pending or os.clock() - openedAt < WAIT then return end
	local tool = pending
	Close()
	if tool.Parent == player.Character then DropRE:FireServer(tool, amount) end
end)
giveButton.Activated:Connect(function()
	local tool, target = pending, giveTo
	Close()
	if not (tool and target and tool.Parent == player.Character) then return end
	GiveRE:FireServer("Offer", tool, amount, target)
end)


local offerCard = New("Frame", { Name = "Offer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(360, 86),
	Visible = false, Parent = gui })
TopStack.Track(offerCard, TopStack.Order.Offer)
local offerText = New("TextLabel", { BackgroundTransparency = 1, FontFace = THEME.Bold, TextSize = 16, TextColor3 = WHITE, TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.new(1, 0, 0, 40), Parent = offerCard })
UIStyle.Outline(offerText)
local offerNo = UIStyle.WordButton("No", { TextSize = 18, TextColor3 = Color3.fromRGB(240, 100, 95), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, 0, 0, 44), Parent = offerCard })
local offerYes = UIStyle.WordButton("Take", { TextSize = 18, TextColor3 = Color3.fromRGB(120, 200, 110), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.5, 0, 0, 44), Parent = offerCard })
local offerId: string? = nil
local offerEnds = 0
local function Answer(yes: boolean)
	if not offerId then return end
	GiveRE:FireServer("Answer", offerId, yes)
	offerId = nil
	offerCard.Visible = false
end

offerCard:GetPropertyChangedSignal("Visible"):Connect(function()
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	offerYes.Text = if pad then "Take  [D-Up]" else "Take"
	if offerCard.Visible then player:SetAttribute("OfferUp", true)
	else task.delay(0.2, function() if not offerCard.Visible then player:SetAttribute("OfferUp", nil) end end) end
end)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.DPadUp and not player:GetAttribute("PadMenu") then Answer(true) end
end)
offerYes.Activated:Connect(function() Answer(true) end)
offerNo.Activated:Connect(function() Answer(false) end)
GiveRE.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "Offer" then
		offerId, offerEnds = a, os.clock() + (tonumber(d) or 15)
		offerText.Text = ("%s offers %s"):format(tostring(b), tostring(c))
		offerCard.Visible = true
	elseif kind == "Offered" then
		GunCrosshair.Hint("Offered to " .. tostring(a))
	elseif kind == "Result" then
		GunCrosshair.Hint(if b then tostring(a) .. " took it" else tostring(a) .. " said no")
	end
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		if offerId then
			local left = offerEnds - os.clock()
			if left <= 0 then offerId = nil offerCard.Visible = false
			else offerNo.Text = ("No (%d)"):format(math.ceil(left)) end
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local tool = Held()
	local sample = HudLayout.Sample("Drop")
	dropGui.Enabled = UIStyle.Touch() and HudLayout.On("Drop") and (sample or not (shade.Visible or player:GetAttribute("HudCovered") or player:GetAttribute("MenuList")))
	TouchTray.Set("Drop", dropButton, tool ~= nil or sample)
	if not shade.Visible then return end

	if pending ~= tool then Close() return end
	local left = WAIT - (os.clock() - openedAt)
	local what = if stackSize > 1 then "Drop " .. amount else "Drop it"
	confirm.Text = if left > 0 then ("%s (%d)"):format(what, math.ceil(left)) else what
	confirm.AutoButtonColor = left <= 0
	confirm.TextTransparency = if left > 0 then 0.55 else 0
end)
