

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Places = require(Client:WaitForChild("Places"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UISound = require(Client:WaitForChild("UISound"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Machines")
local Pictures = ReplicatedStorage:WaitForChild("MachinePictures")

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)
local GREEN, AMBER, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(232, 192, 92), Color3.fromRGB(240, 100, 95)
local TONES = { Take = GREEN, Start = GREEN, Run = AMBER, Jam = RED }
local SIZES = { Shop = Vector2.new(620, 380), Home = Vector2.new(680, 450) }
local MARGIN, TOP, KEY, GAP = 12, 52, 44, 8
local PACKED, WORDS = 64, 20
local CLOSE_DISTANCE = 9
local REFRESH = 3
local BUY_AGAIN = 0.6
local FOV, FROM = 30, Vector3.new(0.6, 0.4, -1).Unit


local gui = UIStyle.Make("ScreenGui", { Name = "MachineMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
local backdrop = UIStyle.Make("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Selectable = false, Parent = gui,
})
local panel, title = UIStyle.Window("Machines", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = backdrop })
local function Page(name: string): Frame
	return UIStyle.Make("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, TOP), Size = UDim2.new(1, -32, 1, -TOP - MARGIN), Parent = panel })
end
local function List(across: boolean, props: { [string]: any }): ScrollingFrame
	local list = UIStyle.Make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5,
		AutomaticCanvasSize = if across then Enum.AutomaticSize.X else Enum.AutomaticSize.Y, ScrollingDirection = if across then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
	}, { UIStyle.Make("UIListLayout", { FillDirection = if across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for name, value in props do (list :: any)[name] = value end
	return list
end

local shop, home = Page("Shop"), Page("Home")
local goods = List(false, { Name = "Goods", Size = UDim2.new(1, 0, 1, -WORDS - GAP), Parent = shop })
local cards = UIStyle.Make("Frame", { Name = "Places", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -KEY - PACKED - WORDS - 3 * GAP), Parent = home }, {
	UIStyle.Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
})
UIStyle.Label("Packed away", 14, { TextColor3 = GREY, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -KEY - PACKED - 2 * GAP), Size = UDim2.new(1, 0, 0, WORDS), Parent = home })
local packs = List(true, { Name = "Packed", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -KEY - GAP), Size = UDim2.new(1, 0, 0, PACKED), Parent = home })
local put = UIStyle.TextButton("Put in", { Name = "Put", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(120, KEY), Parent = home })
local pack = UIStyle.TextButton("Pack away", { Name = "Pack", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -120 - GAP, 1, 0), Size = UDim2.fromOffset(120, KEY), Parent = home }, true)
local said = {}
for page, props in { [shop] = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, WORDS) },
	[home] = { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -240 - 2 * GAP, 0, KEY), TextWrapped = true } } do
	said[page] = UIStyle.Label("", 15, props)
	said[page].Parent = page
end

local function Room() goods.Size = UDim2.new(1, 0, 1, if said[shop].Text == "" then 0 else -WORDS - GAP) end
said[shop]:GetPropertyChangedSignal("Text"):Connect(Room)
Room()

local mode = "Shop"
local function Fit()
	local view, size = workspace.CurrentCamera.ViewportSize, SIZES[mode]
	panel.Size = UDim2.fromOffset(math.min(size.X, view.X - 2 * MARGIN), math.min(size.Y, view.Y - 2 * MARGIN))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)

local answered = false
local function Say(text: string, colour: Color3?)
	local label = said[if mode == "Shop" then shop else home]
	label.Text, label.TextColor3 = text, colour or GREY
	answered = text ~= "" and colour ~= nil
end


local seen: any = nil
local seenAt = 0
local place, packed = "1", nil :: number?
local sure: string? = nil
local clocks: { [string]: TextLabel } = {}
local Ask: (string, string?, number?) -> ()
local Draw: () -> ()


local trying, bought = false, 0
local function Go(action: string, which: string, number: number?)
	if trying then return end
	trying = true
	Ask(action, which, number)
	trying = false
end
local function Buy(id: string)
	if trying or os.clock() - bought < BUY_AGAIN then return end
	Go("Buy", id)
	bought = os.clock()
end

local function Picture(id: string, props: { [string]: any })
	local model = Pictures:FindFirstChild(id)
	if not model then return end
	local copy = model:Clone()
	local frame, size = copy:GetBoundingBox()
	local camera = UIStyle.Make("Camera", { FieldOfView = FOV, CFrame = CFrame.lookAt(frame.Position + FROM * (size.Magnitude / 2 / math.sin(math.rad(FOV / 2))) * 0.9, frame.Position) })
	local view = UIStyle.Make("ViewportFrame", { Name = "Picture", BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 155), LightDirection = Vector3.new(-1, -1.5, 1) }, { copy, camera })
	view.CurrentCamera = camera
	for name, value in props do view[name] = value end
end

local function Clear(list: Instance)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end
local function Mark(box: GuiObject, on: boolean)
	UIStyle.Make("Frame", { Name = "Mark", BorderSizePixel = 0, BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, 0), Size = UDim2.new(1, -12, 0, 3), Visible = on, Parent = box })
	if on then box.BackgroundTransparency = THEME.Row.Selected end
end
local function Dim(button: TextButton, on: boolean) button.TextTransparency = if on then 0 else 0.5 end

local function DrawShop()
	Clear(goods)
	local high = math.max(math.floor((panel.Size.Y.Offset - TOP - MARGIN - WORDS - 3 * GAP) / 3), 76)
	for i, info in seen.Rows do
		local row = UIStyle.Row("Frame", { Name = info.Id, LayoutOrder = i, Size = UDim2.new(1, -6, 0, high), Parent = goods })
		Picture(info.Id, { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(high - 4, high - 4), Parent = row })
		local wide = UDim2.new(1, -high - 158, 0, 20)
		UIStyle.Label(info.Name, 17, { Position = UDim2.new(0, high + 8, 0.5, -32), Size = wide, Parent = row })
		UIStyle.Label(info.Makes, 13, { TextColor3 = GREY, Position = UDim2.new(0, high + 8, 0.5, -10), Size = wide, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		UIStyle.Label(if info.Owned > 0 then ("You own %d"):format(info.Owned) else "", 13, { TextColor3 = GREEN, Position = UDim2.new(0, high + 8, 0.5, 12), Size = wide, Parent = row })
		local buy = UIStyle.TextButton((if sure == info.Id then "Buy anyway" else "Buy %s"):format(ShopCatalog.Cost(info.Price)), {
			Name = "Buy" .. info.Id, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(130, KEY), Parent = row,
		})
		buy.Activated:Connect(function() Buy(info.Id) end)
	end
end


local function Picked(): any
	for _, info in seen.Places do
		if info.Key == place then return info end
	end
	return seen.Places[1]
end

local function DrawHome()
	Clear(cards)
	Clear(packs)
	table.clear(clocks)
	local many = #seen.Places
	for i, info in seen.Places do
		local card = UIStyle.Row("TextButton", { Name = "Place" .. info.Key, LayoutOrder = i, Size = UDim2.new(1 / many, -GAP * (many - 1) / many, 1, 0), Parent = cards })
		if info.Id then Picture(info.Id, { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -52), Parent = card }) end
		UIStyle.Label(info.Name or ("Place " .. info.Key), 15, { Position = UDim2.new(0, 10, 1, -46), Size = UDim2.new(1, -16, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local state = UIStyle.Label(info.Says, 13, { TextColor3 = TONES[info.Step or ""] or GREY, Position = UDim2.new(0, 10, 1, -26), Size = UDim2.new(1, -16, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		if info.Left then clocks[info.Key] = state end
		Mark(card, info.Key == place)
		card.Activated:Connect(function()
			place = info.Key
			Say("")
			Draw()
		end)
	end
	local there = false
	for _, info in seen.Packed do there = there or info.Number == packed end
	if not there then packed = if seen.Packed[1] then seen.Packed[1].Number else nil end
	for i, info in seen.Packed do
		local box = UIStyle.Row("TextButton", { Name = "Packed" .. i, LayoutOrder = i, Size = UDim2.fromOffset(196, PACKED - 4), Parent = packs })
		Picture(info.Id, { Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(PACKED - 10, PACKED - 10), Parent = box })
		local note = info.Note ~= ""
		UIStyle.Label(info.Name, 14, { Position = UDim2.fromOffset(PACKED - 4, if note then 10 else 0), Size = if note then UDim2.new(1, -PACKED - 24, 0, 20) else UDim2.new(1, -PACKED - 24, 1, 0), Parent = box })
		if note then UIStyle.Label(info.Note, 13, { TextColor3 = GREY, Position = UDim2.fromOffset(PACKED - 4, 30), Size = UDim2.new(1, -PACKED - 24, 0, 18), Parent = box }) end
		if info.Count > 1 then UIStyle.Label("x" .. info.Count, 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 34, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = box }) end
		Mark(box, info.Number == packed)
		box.Activated:Connect(function()
			packed = info.Number
			Say("")
			Draw()
		end)
	end
	local at = if seen.Seller then Places.Nearest("Van") else nil
	if at then
		local go = UIStyle.Row("TextButton", { Name = "Seller", LayoutOrder = 99, Size = UDim2.fromOffset(216, PACKED - 4), Parent = packs })
		UIStyle.Label("Buy machines from " .. seen.Seller, 14, { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -20, 0, 20), Parent = go })
		UIStyle.Label("Set waypoint", 13, { TextColor3 = GREY, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -20, 0, 18), Parent = go })
		go.Activated:Connect(function()
			Places.RouteTo(at, true)
			Say("Waypoint set", GREEN)
		end)
	elseif #seen.Packed == 0 then
		UIStyle.Label("None", 15, { LayoutOrder = 1, Size = UDim2.new(1, 0, 1, -4), Parent = packs })
	end
	local info = Picked()
	put.Visible, pack.Visible = #seen.Packed > 0, info.Id ~= nil
	put.Text = if info.Id then "Swap" else "Put in"
	Dim(put, not info.Why)
	Dim(pack, not info.Why)
	if not answered then Say(info.Why or "") end
end

local function Tick()
	for _, info in seen and seen.Places or {} do
		if not info.Left or not clocks[info.Key] then continue end
		local left = math.max(info.Left - math.floor(os.clock() - seenAt), 0)
		clocks[info.Key].Text = ("%s %d:%02d"):format(info.Says, left // 60, left % 60)
	end
end


function Draw()
	local selected = GuiService.SelectedObject
	local name = selected and selected:IsDescendantOf(gui) and selected.Name
	local down, along = goods.CanvasPosition, packs.CanvasPosition
	if mode == "Shop" then DrawShop() else DrawHome() end
	Tick()
	goods.CanvasPosition, packs.CanvasPosition = down, along
	if name then GuiService.SelectedObject = panel:FindFirstChild(name, true) end
end

local openedAt = Vector3.zero
local function Close() gui.Enabled = false end


local function Looks(answer: any): string
	local words = { sure or "", answer.Seller or "" }
	for _, info in answer.Rows or {} do table.insert(words, info.Id .. info.Owned) end
	for _, info in answer.Places or {} do table.insert(words, (info.Id or "") .. info.Says) end
	for _, info in answer.Packed or {} do table.insert(words, info.Number .. info.Note .. info.Count) end
	return table.concat(words, "|")
end

local asked, drawn = 0, ""
local visit = 0
function Ask(action: string, which: string?, number: number?)
	asked += 1
	local mine, opened = asked, visit
	local ok, answer = pcall(function() return Remote:InvokeServer(action, which, number) end)
	if not gui.Enabled or visit ~= opened or not ok then return end
	if answer == nil then
		Close()
		return
	end
	if answer.Busy then return end
	if answer.Said then
		sure = answer.Sure
		Say(answer.Said, if answer.Good then GREEN elseif sure then AMBER else RED)
		if not answer.Good and not sure then UISound.Play("Error") end
	end
	if mine ~= asked then return end

	if action == "Put" and answer.Good and #(answer.Packed or {}) > 0 then
		for _, info in answer.Places do
			if not info.Id then
				place = info.Key
				break
			end
		end
	end
	seen, seenAt = answer, os.clock()
	local looks = Looks(answer)
	if looks == drawn then return end
	drawn = looks
	Draw()
end


local function Try(action: string, number: number?)
	local info = seen and Picked()
	if trying or not info then return end
	if info.Why then
		Say(info.Why, RED)
		answered = false
		return
	end
	Go(action, info.Key, number)
end
put.Activated:Connect(function() if packed then Try("Put", packed) end end)
pack.Activated:Connect(function() Try("Pack") end)
UIStyle.CloseButton(panel, Close)
UIStyle.CloseOutside(backdrop, panel, Close)
require(Client:WaitForChild("PadClose"))(gui, "Enabled", Close)

local function Open(window: string, heading: string)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if gui.Enabled or not root then return end
	mode, title.Text, seen, sure, packed, drawn, openedAt = window, heading, nil, nil, nil, "", root.Position
	shop.Visible, home.Visible = window == "Shop", window == "Home"
	Clear(goods)
	Clear(cards)
	Clear(packs)
	table.clear(clocks)
	put.Visible, pack.Visible = false, false
	goods.CanvasPosition, packs.CanvasPosition = Vector2.zero, Vector2.zero
	Say("")
	Fit()
	visit += 1
	local mine = visit
	gui.Enabled = true
	Ask(window)
	while true do
		task.wait(REFRESH)
		if not gui.Enabled or visit ~= mine then return end
		if not trying then Ask(window) end
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player then return end
	if prompt.Name == "VanManPrompt" then
		Open("Shop", prompt.ObjectText .. "'s machines")
	elseif prompt.Name == "MachinesPrompt" and prompt:GetAttribute("Owner") == player.UserId then
		place = prompt:GetAttribute("Slot")
		Open("Home", "Machines")
	end
end)
ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name == "MachinesPrompt" and prompt:GetAttribute("Owner") ~= player.UserId then prompt.Enabled = false end
end)


task.spawn(function()
	while true do
		task.wait(0.3)
		if not gui.Enabled then continue end
		local character = player.Character
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") or (root.Position - openedAt).Magnitude > CLOSE_DISTANCE then
			Close()
		else
			Tick()
		end
	end
end)
