


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local BodyShape = require(ReplicatedStorage:WaitForChild("BodyShape"))
local Options = require(ReplicatedStorage:WaitForChild("CharacterOptions"))
local ShopFormat = require(ReplicatedStorage:WaitForChild("ShopCatalog")).Cost
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Afford = require(Client:WaitForChild("Afford"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShopShut = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShopShut"))
local RangeSlider = require(Client:WaitForChild("RangeSlider"))
local PadPick = require(Client:WaitForChild("PadPick"))
local PadWay = require(Client:WaitForChild("PadWay"))
local UISound = require(Client:WaitForChild("UISound"))
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local openRE = remotes:WaitForChild("SurgeryOpen")
local buyRF = remotes:WaitForChild("SurgeryBuy")

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local TABS = { "Face", "Skin", "Head", "Body" }
local HEAD_SHOT = { Face = true, Head = true }

local New, Label = UIStyle.Make, UIStyle.Label

local gui = New("ScreenGui", { Name = "Surgery", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel, title = UIStyle.Window("", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gui })
local status = Label("", 14, { Position = UDim2.new(1, -364, 0, 14), Size = UDim2.fromOffset(300, 22), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREY, Parent = panel })
local Say = require(Client:WaitForChild("BankLine"))(status)
local TALL = if UIStyle.Touch() then 46 else 40
local TABS_TALL = if UIStyle.Touch() then 46 else 36

local view = New("ViewportFrame", { BackgroundColor3 = Color3.fromRGB(56, 60, 66), BorderSizePixel = 0, Ambient = Color3.fromRGB(150, 150, 155), LightColor = Color3.fromRGB(255, 250, 240),
	LightDirection = Vector3.new(-0.5, -0.7, -1), Position = UDim2.fromOffset(14, 50), Active = true, Parent = panel },
	{ New("UICorner", { CornerRadius = UDim.new(0, THEME.Row.Corner) }) })
view:SetAttribute("KeepColour", true)
local camera = New("Camera", { FieldOfView = 30, Parent = view })
view.CurrentCamera = camera
local world = New("WorldModel", { Parent = view })

local right = New("Frame", { BackgroundTransparency = 1, Parent = panel })
UIStyle.ShopSize(panel, Vector2.new(640, 440), function(width: number)
	local you = if width > 800 then 300 else 210
	view.Size = UDim2.new(0, you, 1, -64)
	right.Position, right.Size = UDim2.fromOffset(you + 26, 50), UDim2.new(1, -you - 40, 1, -64)
end)
local tabs = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TABS_TALL), Parent = right },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local list = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, TABS_TALL + 8), Size = UDim2.new(1, 0, 1, -TABS_TALL - TALL - 16), Selectable = false,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, Parent = right })
local done = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(100, TALL), Parent = right }, true)
local buy = UIStyle.TextButton("", { TextSize = 18, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(1, -112, 0, TALL), Parent = right })

local level, clinic = "Cheap", Options.Clinics.Cheap
local current: { [string]: any } = {}
local pick: { Key: string, Value: any }? = nil
local clerk: Vector3? = nil
local reach = 17
local tab = "Face"
local busy = false
local body: Model? = nil
local turn = 0
local refresh: { () -> () } = {}
local connections: { RBXScriptConnection } = {}

local function Value(key: string): any return if pick and pick.Key == key then pick.Value else current[key] end




local REST = {
	RootJoint = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), Neck = CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	["Right Shoulder"] = CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), ["Left Shoulder"] = CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	["Right Hip"] = CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), ["Left Hip"] = CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
}

local function CopyBody(): Model?
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return nil end
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	local masked = character:GetAttribute("Masked") ~= nil
	for _, kit in copy:GetChildren() do
		if (kit:IsA("Model") and kit.Name:sub(1, 7) == "Armour ") or kit.Name == "BandageWrap" then kit:Destroy() end
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("ParticleEmitter") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
			d.Transparency = d:GetAttribute("UnderArmour") or d.Transparency
		end
	end
	copy:ScaleTo(1)
	for _, d in copy:GetDescendants() do
		if d:IsA("Motor6D") and REST[d.Name] then
			d.C0, d.Transform = REST[d.Name], CFrame.identity
			d:SetAttribute("BaseC0", REST[d.Name])
		end
	end
	if masked then
		for _, accessory in copy:GetChildren() do
			local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
			if handle and (handle:FindFirstChild("HatAttachment") or handle:FindFirstChild("FaceFrontAttachment") or handle:FindFirstChild("FaceCenterAttachment")) then accessory:Destroy() end
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff end
	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	return copy
end

local function Skin(copy: Model, hex: string)
	local old, new = Color3.fromHex(current.Skin), Color3.fromHex(hex)
	local colours = copy:FindFirstChildOfClass("BodyColors")
	for part, property in { Head = "HeadColor3", Torso = "TorsoColor3", ["Left Arm"] = "LeftArmColor3", ["Right Arm"] = "RightArmColor3", ["Left Leg"] = "LeftLegColor3", ["Right Leg"] = "RightLegColor3" } do
		local limb = copy:FindFirstChild(part) :: BasePart?
		if not limb then continue end
		if limb:GetAttribute("IsSkin") == nil then limb:SetAttribute("IsSkin", limb.Color:ToHex() == old:ToHex()) end
		if not limb:GetAttribute("IsSkin") then continue end
		limb.Color = new
		if colours then (colours :: any)[property] = new end
	end
end


local function Show()
	local copy = body
	if not copy then return end
	copy:ScaleTo(1)
	local head = copy:FindFirstChild("Head")
	local face = head and head:FindFirstChild("face") :: Decal?
	if face and pick and pick.Key == "Face" then
		if not face:GetAttribute("Worn") then face:SetAttribute("Worn", face.Texture) end
		face.Texture = "rbxassetid://" .. pick.Value
	elseif face and face:GetAttribute("Worn") then
		face.Texture = face:GetAttribute("Worn")
	end
	Skin(copy, Value("Skin"))
	BodyShape.SetHead(copy, Options.Get("Head", Value("Head"), true).Scale)
	BodyShape.SetBuild(copy, Value("Build"))
	copy:ScaleTo(Value("Height"))

	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	root.CFrame = CFrame.new(0, 3 * Value("Height"), 0) * CFrame.Angles(0, turn, 0)
	local at = if HEAD_SHOT[tab] then Vector3.new(0, 4.45 * Value("Height"), 0) else Vector3.new(0, 2.75, 0)
	camera.CFrame = CFrame.lookAt(at + Vector3.new(0, 0, if HEAD_SHOT[tab] then -6.2 else -13.5), at)
end



local function Refresh()
	for _, step in refresh do step() end
	Show()
	local price = pick and Options.SurgeryPrice(level, pick.Key, pick.Value, current.Owned)
	buy.Text = if not price then "Pick one" elseif price == 0 then "Change" else "Pay " .. ShopFormat(price)
	buy.Active, buy.AutoButtonColor = price ~= nil, price ~= nil
	done.Text = if price then "Cancel" else "Done"
	Afford.Show(buy, price ~= nil and Afford.Can(Hell.Price(price :: number)))
end


local function Warn()
	local hurt = clinic.Hurt
	Say(if hurt and pick then ("Takes %d-%d%% of your health"):format(hurt[1] * 100, hurt[2] * 100) else "", RED)
end

local function Pick(key: string, value: any)
	if busy then return end
	local now = current[key]
	local same = now == value or (type(now) == "number" and math.abs(now - value) < Options.STEP / 2)
	pick = if same then nil else { Key = key, Value = value }
	Warn()
	Refresh()
end

local function Card(order: number, name: string, key: string, value: any, picture: (GuiButton) -> ())
	local card = New("TextButton", { Text = "", AutoButtonColor = false, LayoutOrder = order, Parent = list },
		{ New("UIStroke", { Color = WHITE, Thickness = 2, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	UIStyle.Dress(card, THEME.Row)
	picture(card)
	if name ~= "" then
		local label = Label(name, 13, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -20), Size = UDim2.new(1, -8, 0, 17), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Parent = card })
		New("UITextSizeConstraint", { MaxTextSize = 13, Parent = label })
	end
	local cost = Label("", 14, { FontFace = THEME.Bold, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -3), Size = UDim2.new(1, -8, 0, 17), TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
	PadWay(list, card, buy)
	local function Choose() if Options.SurgeryPrice(level, key, value) then Pick(key, value) end end
	PadPick(card, buy, Choose)
	card.Activated:Connect(Choose)
	table.insert(refresh, function()
		local mine = current[key] == value
		local price = Options.SurgeryPrice(level, key, value, current.Owned)
		cost.Text = if mine then "Current" elseif not price then "Fresh Face" elseif price == 0 then "Owned" else ShopFormat(price)
		cost.TextColor3 = if mine or not price then GREY else GREEN
		local stroke = card:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Enabled = Value(key) == value end
	end)
end

local function Grid(width: number, height: number)
	New("UIGridLayout", { CellSize = UDim2.new(1 / width, -8, 0, height), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	New("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), Parent = list })
end

local function Swatch(card: GuiButton, colour: Color3, image: string?)
	local box = New("ImageLabel", { BackgroundColor3 = colour, BorderSizePixel = 0, Image = image or "", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, if image then -46 else -28), ScaleType = Enum.ScaleType.Fit, Parent = card },
		{ New("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	box:SetAttribute("KeepColour", true)
	return box
end


local pictures: { { Card: GuiButton, Box: ImageLabel, Image: string } } = {}
local AHEAD = 200
local function LoadPictures()
	local top = list.AbsolutePosition.Y - AHEAD
	local bottom = top + list.AbsoluteSize.Y + 2 * AHEAD
	for i = #pictures, 1, -1 do
		local it = pictures[i]
		local y = it.Card.AbsolutePosition.Y
		if it.Card.AbsoluteSize.Y > 0 and y + it.Card.AbsoluteSize.Y > top and y < bottom then
			it.Box.Image = it.Image
			table.remove(pictures, i)
		end
	end
end
list:GetPropertyChangedSignal("CanvasPosition"):Connect(LoadPictures)
list:GetPropertyChangedSignal("AbsoluteSize"):Connect(LoadPictures)

local PAGES = {}
function PAGES.Face()
	Grid(4, 124)

	local faces = table.clone(Options.Faces)
	table.move(Options.ShopFaces, 1, #Options.ShopFaces, #faces + 1, faces)
	local dear = Options.Clinics.Dear == clinic
	local function Rank(face): number
		if current.Owned and current.Owned[tostring(face.Id)] then return -1 end
		return if dear and face.Price <= Options.Clinics.Cheap.TopFace then face.Price + 1e9 else face.Price
	end
	table.sort(faces, function(a, b) return if a.Price == b.Price then a.Name < b.Name else Rank(a) < Rank(b) end)
	for order, face in faces do
		Card(order, face.Name, "Face", face.Id, function(card)
			local box = Swatch(card, WHITE, "")
			table.insert(pictures, { Card = card, Box = box, Image = "rbxassetid://" .. face.Id })
			table.insert(refresh, function() box.BackgroundColor3 = Color3.fromHex(Value("Skin")) end)
		end)
	end
	task.spawn(function()
		for _ = 1, 10 do
			task.wait()
			LoadPictures()
		end
	end)
end
function PAGES.Skin()
	Grid(4, 84)
	for order, hex in Options.Skin do
		Card(order, "", "Skin", hex, function(card) Swatch(card, Color3.fromHex(hex)) end)
	end
end
function PAGES.Head()
	Grid(2, 50)
	local function Heads(list, from: number)
		for order, head in list do Card(from + order, head.Name, "Head", head.Name, function() end) end
	end
	Heads(Options.Heads, 0)
	Heads(Options.ShopHeads, #Options.Heads)
end
function PAGES.Body()
	New("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for order, key in { "Height", "Build" } do
		local row = New("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 116), Parent = list })
		Label(key, 17, { Size = UDim2.new(0.5, 0, 0, 24), Position = UDim2.fromOffset(4, 0), Parent = row })
		Label(ShopFormat(clinic[key]), 16, { TextColor3 = GREEN, Size = UDim2.new(0.5, -8, 0, 24), Position = UDim2.fromScale(0.5, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
		local slide = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), Parent = row })
		local range = table.clone(Options.Ranges[key])
		if clinic.Wide then range.Min, range.Max = range.StoreMin, range.StoreMax end
		table.insert(refresh, RangeSlider(slide, range, connections, function() return Value(key) end, function(value) Pick(key, value) end))
	end
end

local function Open(name: string)
	tab, pick = name, nil
	table.clear(refresh)
	table.clear(pictures)
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	list:ClearAllChildren()
	list.CanvasPosition = Vector2.zero
	for _, button in tabs:GetChildren() do
		if button:IsA("TextButton") then UIStyle.Open(button, button.Name == name) end
	end
	PAGES[name]()
	Refresh()
end
for order, name in TABS do
	local button = UIStyle.Row("TextButton", { Name = name, LayoutOrder = order, AutoButtonColor = false, Size = UDim2.new(0.25, -5, 1, 0), Parent = tabs })
	button.Text, button.TextColor3, button.FontFace, button.TextSize = name, WHITE, THEME.Bold, 16
	UIStyle.Outline(button)
	button.Activated:Connect(function() if not busy then Open(name) end end)
end



local function SetOpen(on: boolean)
	gui.Enabled = on
	if on then return end
	clerk, pick = nil, nil
	table.clear(pictures)
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	table.clear(refresh)
	list:ClearAllChildren()
	if body then body:Destroy() end
	body = nil
end

local function NewBody()
	if body then body:Destroy() end
	body = CopyBody()
	if body then body.Parent = world end
end

buy.Activated:Connect(function()
	local wanted = pick
	if busy or not wanted then return end
	busy = true
	Say("Operating", GREY)
	local ok, success, message, now = pcall(buyRF.InvokeServer, buyRF, wanted.Key, wanted.Value)
	busy = false
	if not gui.Enabled then return end
	Say(if ok then message else "Try again", if ok and success then GREEN else RED, 3)
	if not (ok and success) then UISound.Play("Error") end
	if ok and success and now then

		local face = body and body:FindFirstChild("face", true)
		if wanted.Key == "Face" and face then face:SetAttribute("Worn", "rbxassetid://" .. wanted.Value) end
		current, pick = now, nil
		Refresh()
	end
end)
done.Activated:Connect(function() SetOpen(false) end)
UIStyle.CloseButton(panel, function() SetOpen(false) end)
require(Client:WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)

openRE.OnClientEvent:Connect(function(newLevel: string, name: string, now, at: Vector3, leave: number)
	if not now or not now.Skin then return end
	level, clinic = newLevel, Options.Clinics[newLevel]
	current, clerk, reach, turn = now, at, leave, 0
	title.Text = name
	Warn()
	NewBody()
	Open("Face")
	SetOpen(true)
end)


local dragFrom: number? = nil
view.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragFrom = input.Position.X end
end)
UserInputService.InputChanged:Connect(function(input)
	if not dragFrom or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch) then return end
	turn += (input.Position.X - dragFrom) * 0.012
	dragFrom = input.Position.X
	Show()
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragFrom = nil end
end)

player.CharacterAdded:Connect(function() if gui.Enabled then SetOpen(false) end end)
RunService.Heartbeat:Connect(function()
	if not clerk then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local gone = root and (root.Position - clerk).Magnitude > reach
	local shut = ShopShut(clerk)
	if shut then Notify.Show("Closed") elseif gone then Notify.Show("Too far away") end
	if shut or gone or not root or player.Character:GetAttribute("Downed") then SetOpen(false) end
end)
