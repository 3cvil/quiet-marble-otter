

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Foods = require(ReplicatedStorage:WaitForChild("Foods"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local THEME = UIStyle.Current()
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Food")

local player = Players.LocalPlayer
local FIELD = Color3.fromRGB(40, 40, 45)
local TEXT = Color3.fromRGB(236, 236, 236)
local MUTED = Color3.fromRGB(150, 150, 156)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local TOUCH = UIStyle.Touch()
local COLUMNS = if TOUCH then 2 else 1
local ROW = if TOUCH then 46 else 40
local PANEL_SIZE = Vector2.new(if TOUCH then 560 else 360, 128 + math.ceil(#Foods.List / COLUMNS) * (ROW + 6))

local function New(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then object[key] = value end
	end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end
local function Round(radius: number) return New("UICorner", { CornerRadius = UDim.new(0, radius) }) end
local function Text(props: { [string]: any })
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or THEME.Font
	props.TextColor3 = props.TextColor3 or TEXT
	props.TextSize = props.TextSize or 15
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return New("TextLabel", props)
end

local gui = New("ScreenGui", { Name = "FoodMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })
local panel = New("Frame", {
	Name = "Panel", AnchorPoint = if TOUCH then Vector2.new(0.5, 0.5) else Vector2.new(1, 0.5), Position = if TOUCH then UDim2.fromScale(0.5, 0.5) else UDim2.new(1, -112, 0.5, 0), Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
	Active = true, Visible = false, Parent = gui,
})
UIStyle.Dress(panel, THEME.Panel)
require(ReplicatedStorage.Client.MenuPrompts)(panel, "Visible")
local UISound = require(ReplicatedStorage.Client.UISound)
local scale = New("UIScale", { Parent = panel })
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(TvSize.Window(), (view.X - 24) / PANEL_SIZE.X, (view.Y - 24) / PANEL_SIZE.Y)
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
TvSize.Changed(Fit)

local title = Text({ Text = "Corner store", FontFace = THEME.Bold, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(276, 26), Parent = panel })
local stomachLabel = Text({ TextColor3 = MUTED, TextSize = 14, Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -36, 0, 18), Parent = panel })
local stomachBar = New("Frame", { BackgroundColor3 = FIELD, Position = UDim2.fromOffset(18, 66), Size = UDim2.new(1, -36, 0, 8), Parent = panel }, { Round(4) })
local stomachFill = New("Frame", { BackgroundColor3 = TEXT, Size = UDim2.fromScale(0, 1), Parent = stomachBar }, { Round(4) })
local message = Text({ TextSize = 14, Position = UDim2.new(0, 18, 1, -30), Size = UDim2.new(1, -36, 0, 18), Parent = panel })

local function ShowStomach()
	local full = player:GetAttribute("Stomach") or 0
	stomachLabel.Text = ("Stomach: %d / %d"):format(full, Foods.STOMACH_MAX)
	stomachFill.Size = UDim2.fromScale(math.clamp(full / Foods.STOMACH_MAX, 0, 1), 1)
end
player:GetAttributeChangedSignal("Stomach"):Connect(ShowStomach)

local busy = false
for i, food in Foods.List do
	local wide = (PANEL_SIZE.X - 36 - (COLUMNS - 1) * 6) / COLUMNS
	local row = New("TextButton", {
		Position = UDim2.fromOffset(18 + (i - 1) % COLUMNS * (wide + 6), 84 + (i - 1) // COLUMNS * (ROW + 6)), Size = UDim2.fromOffset(wide, ROW),
		AutoButtonColor = true, Text = "", Parent = panel,
	})
	UIStyle.Dress(row, THEME.Row)
	Text({ Text = food.Name, FontFace = THEME.Bold, TextSize = 16, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, 0, 1, 0), Parent = row })
	Text({
		Text = if food.Health > 0 then "Healthy" else "", TextColor3 = GREEN, TextSize = 13,
		Position = UDim2.new(0.42, 0, 0, 0), Size = UDim2.new(0.3, 0, 1, 0), Parent = row,
	})
	Text({
		Text = "$" .. Hell.Price(food.Price), FontFace = THEME.Bold, TextColor3 = GREEN, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -12, 1, 0), Parent = row,
	})
	row.Activated:Connect(function()
		if busy then return end
		busy = true
		local ok, result = pcall(Remote.InvokeServer, Remote, "Buy", food.Name)
		busy = false
		if ok and result == true then
			message.Text = food.Name .. " added to your backpack"
			message.TextColor3 = GREEN
		elseif ok and type(result) == "string" then
			message.Text = result
			message.TextColor3 = RED
			UISound.Play("Error")
		end
	end)
end

local openPrompt: ProximityPrompt? = nil
local function Close()
	panel.Visible = false
	openPrompt = nil
end
UIStyle.CloseButton(panel, Close)
require(ReplicatedStorage.Client:WaitForChild("PadClose"))(panel, "Visible", Close)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "FoodPrompt" then return end
	openPrompt = prompt
	message.Text = ""
	local interior = prompt:FindFirstAncestor("Interior")
	title.Text = interior and interior.Parent and interior.Parent:GetAttribute("ShopName") or "Corner store"
	pcall(Remote.InvokeServer, Remote, "Stomach")
	ShowStomach()
	panel.Visible = true
end)


task.spawn(function()
	while true do
		task.wait(0.5)
		if openPrompt then
			local fridge = openPrompt.Parent
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not (fridge and fridge:IsA("Attachment") and fridge:IsDescendantOf(workspace) and root) or (fridge.WorldPosition - root.Position).Magnitude > openPrompt.MaxActivationDistance + 4 then
				Close()
			else
				local interior = fridge:FindFirstAncestor("Interior")
				local clerk = interior and interior.Parent and interior.Parent:FindFirstChild("Clerk")
				if clerk and clerk:HasTag("Shut") then
					Close()
					Notify.Show("Closed")
				end
			end
		end
	end
end)
