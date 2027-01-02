





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local AnimationOrder = require(ReplicatedStorage:WaitForChild("AnimationOrder"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local GamepassIDs = require(ReplicatedStorage:WaitForChild("GamepassIDs"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Client = ReplicatedStorage:WaitForChild("Client")
local ChatCommands = require(Client:WaitForChild("ChatCommands"))
local HandsUp = require(Client:WaitForChild("HandsUp"))
local PromptWants = require(Client:WaitForChild("PromptWants"))

local Player = Players.LocalPlayer

local THEME = UIStyle.Current()
local FONT = Font.new(THEME.Family, Enum.FontWeight.Bold)
local PER_PAGE = 8
local RADIUS = 150
local SLOT = 92
local ACROSS = RADIUS * 2 + SLOT + 12
local TOUCH = UIStyle.Touch()
local WHITE, BLACK, GREY = Color3.new(1, 1, 1), Color3.new(0, 0, 0), Color3.fromRGB(200, 200, 200)
local WARN, WARN_LIT = Color3.fromRGB(240, 180, 60), Color3.fromRGB(150, 70, 0)


local emotes = { { Name = "Hands up", Level = 0, Run = function() return HandsUp.Set() end } }
local levels = {}
for level in AnimationOrder do table.insert(levels, tonumber(level)) end
table.sort(levels)
for _, level in levels do
	for _, info in AnimationOrder[level] or AnimationOrder[tostring(level)] do
		local animation = Instance.new("Animation")
		animation.Name = info[1]
		animation.AnimationId = "rbxassetid://" .. info[2]
		table.insert(emotes, { Name = info[1], Animation = animation, Level = level })
	end
end
local pages = math.max(1, math.ceil(#emotes / PER_PAGE))



local hasPass = false
local answered, asking = false, false
local function Look()
	local ok, owns = pcall(Fresh.OwnsPass, Player, GamepassIDs.AllEmotes)
	if ok then hasPass, answered = owns, true end
end

task.spawn(function()
	for _, after in { 0, 8, 20, 60, 180 } do
		task.wait(after)
		if not answered then Look() end
		if answered then return end
	end
end)
Fresh.PassesChanged(Look)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, passId, bought)
	if who == Player and passId == GamepassIDs.AllEmotes and bought then hasPass, answered = true, true end
end)
local function Unlocked(emote): boolean
	return hasPass or ShopCatalog.PlayerLevel(Player) >= emote.Level
end



local current: AnimationTrack? = nil
local function Stop()
	if current then current:Stop(0.25) current = nil end
end

local function Play(emote): string?
	if emote.Run then
		Stop()
		local why = emote.Run()
		if not why then Player:SetAttribute("EmotedAt", os.clock()) end
		return why
	end
	if not Unlocked(emote) and Hell.On() then return "Level " .. emote.Level end
	if not Unlocked(emote) and not answered then
		if asking then return nil end
		asking = true
		Look()
		asking = false
	end
	if not Unlocked(emote) then Fresh.BuyPass(Player, GamepassIDs.AllEmotes) return nil end
	Stop()
	local character = Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or humanoid.Health <= 0 then return "Not now" end
	if character:FindFirstChildOfClass("Tool") then return "Empty your hands" end
	if emote.Animator ~= animator then
		emote.Animator, emote.Track = animator, animator:LoadAnimation(emote.Animation)
		emote.Track.Priority = Enum.AnimationPriority.Action
	end
	emote.Track:Play(0.2)
	current = emote.Track
	Player:SetAttribute("EmotedAt", os.clock())
	return nil
end



local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do if key ~= "Parent" then instance[key] = value end end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end

local gui = New("ScreenGui", { Name = "EmoteWheel", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 20,
	Parent = Player:WaitForChild("PlayerGui") })
gui:SetAttribute("Window", TOUCH)
local dim = New("TextButton", { Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = BLACK, BackgroundTransparency = 0.6,
	Size = UDim2.fromScale(1, 1), Parent = gui })
local wheel = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(ACROSS, ACROSS), Parent = dim },
	{ New("UIScale", { Name = "Fit" }) })
local ring = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(RADIUS * 2 + SLOT, RADIUS * 2 + SLOT), Parent = wheel },
	{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
UIStyle.Dress(ring, THEME.Panel)
ring:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local hole = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(RADIUS * 2 - SLOT - 10, RADIUS * 2 - SLOT - 10), BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, Parent = wheel },
	{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local centreName = New("TextLabel", { BackgroundTransparency = 1, RichText = true, Text = "", FontFace = FONT, TextSize = 22, TextColor3 = WHITE,
	TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.4), Parent = hole })
UIStyle.Outline(centreName)
local pageLabel = New("TextLabel", { BackgroundTransparency = 1, Text = "", FontFace = Font.new(THEME.Family), TextSize = 15,
	TextColor3 = GREY, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66),
	Size = UDim2.fromScale(0.5, 0.14), Parent = hole })
local function Arrow(text, x)
	local button = New("TextButton", { Text = text, FontFace = FONT, TextSize = 20, TextColor3 = WHITE, AutoButtonColor = true,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.66), Size = if TOUCH then UDim2.fromOffset(52, 52) else UDim2.fromOffset(34, 34), Parent = hole })
	UIStyle.Dress(button, THEME.Small)
	return button
end
local prev, nextButton = Arrow("<", 0.2), Arrow(">", 0.8)

local slots = {}
for i = 1, PER_PAGE do
	local angle = math.rad((i - 1) * (360 / PER_PAGE) - 90)
	local slot = New("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, math.cos(angle) * RADIUS, 0.5, math.sin(angle) * RADIUS), Size = UDim2.fromOffset(SLOT, SLOT), Parent = wheel })
	UIStyle.Dress(slot, THEME.Row)
	local corner = slot:FindFirstChildOfClass("UICorner") or New("UICorner", { Parent = slot })
	corner.CornerRadius = UDim.new(1, 0)
	local label = New("TextLabel", { BackgroundTransparency = 1, Text = "", FontFace = FONT, TextScaled = true, TextColor3 = WHITE, TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.88, 0.58), Parent = slot },
		{ New("UITextSizeConstraint", { MaxTextSize = if TOUCH then 18 else 15 }) })
	UIStyle.Outline(label)

	local lock = New("TextLabel", { BackgroundTransparency = 1, Text = "", FontFace = Font.new(THEME.Family), TextSize = if TOUCH then 15 else 12,
		TextColor3 = GREY, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.84), Size = UDim2.fromScale(0.8, 0.17), Parent = slot })
	UIStyle.Outline(lock)
	slots[i] = { Button = slot, Label = label, Lock = lock }
end


local WAYS = {
	Right = { [1] = 2, [2] = 3, [4] = 3, [5] = 4, [6] = 5, [7] = "prev", [8] = 1 },
	Left = { [1] = 8, [2] = 1, [3] = "next", [4] = 5, [5] = 6, [6] = 7, [8] = 7 },
	Down = { [1] = "next", [2] = 3, [3] = 4, [4] = 5, [6] = 5, [7] = 6, [8] = 7 },
	Up = { [2] = 1, [3] = 2, [4] = 3, [5] = "next", [6] = 7, [7] = 8, [8] = 1 },
}
local function Link()
	for way, from in WAYS do
		for i, slot in slots do
			local to = from[i]
			local button = if to == "prev" then prev elseif to == "next" then nextButton elseif to then slots[to].Button else nil
			slot.Button["NextSelection" .. way] = if button and button.Visible then button else nil
		end
	end
	prev.NextSelectionLeft, nextButton.NextSelectionRight = slots[7].Button, slots[3].Button
	for _, arrow in { prev, nextButton } do arrow.NextSelectionUp, arrow.NextSelectionDown = slots[1].Button, slots[5].Button end
end

local function Small(title: string, under: string): string
	return ('%s\n<font size="15">%s</font>'):format(title, under)
end

local page = 1
local hovered: number? = nil
local function Highlight(index: number?)
	hovered = index
	for i, slot in slots do
		local on = i == index and slot.Emote ~= nil
		TweenService:Create(slot.Button, TweenInfo.new(0.12), {
			BackgroundColor3 = if on then WHITE else THEME.Row.Color,
			BackgroundTransparency = if on then 0.1 else THEME.Row.Transparency,
			Size = if on then UDim2.fromOffset(SLOT + 10, SLOT + 10) else UDim2.fromOffset(SLOT, SLOT),
		}):Play()
		slot.Label.TextColor3 = if on then BLACK else WHITE
		slot.Lock.TextColor3 = if slot.Emote and slot.Emote.Run then (if on then WARN_LIT else WARN) elseif on then Color3.fromRGB(60, 60, 60) else GREY
	end
	local emote = index and slots[index].Emote
	centreName.Text = if not emote then "Emotes"
		elseif emote.Run then (if HandsUp.Up() then "Hands down" else Small("Hands up", ('<font color="#%s">%s</font>'):format(WARN:ToHex(), HandsUp.Warning)))
		elseif Unlocked(emote) then emote.Name
		else Small(emote.Name, "Level " .. emote.Level .. " or All Emotes pass")
end
local function ShowPage(n: number)
	page = (n - 1) % pages + 1
	for i, slot in slots do
		local emote = emotes[(page - 1) * PER_PAGE + i]
		slot.Emote = emote
		slot.Label.Text = if emote then emote.Name else ""
		local open = emote == nil or Unlocked(emote)
		slot.Lock.Text = if emote and not open then "Level " .. emote.Level else ""
		local warned = emote ~= nil and emote.Run ~= nil and not HandsUp.Up()
		if emote and emote.Run and not warned then slot.Label.Text = "Hands down" end
		if warned then slot.Lock.Text = HandsUp.Warning end

		slot.Label.Position, slot.Label.Size = UDim2.fromScale(0.5, if warned then 0.33 else 0.5), UDim2.fromScale(0.88, if warned then 0.3 else 0.58)
		slot.Lock.Position, slot.Lock.Size = UDim2.fromScale(0.5, if warned then 0.68 else 0.84), UDim2.fromScale(0.8, if warned then 0.36 else 0.17)
		slot.Label.TextTransparency = if open then 0 else 0.5
		slot.Button.Visible = emote ~= nil
		slot.Button:SetAttribute("PadLast", emote ~= nil and (not open or emote.Run ~= nil) or nil)
	end
	pageLabel.Text = ("%d / %d"):format(page, pages)
	prev.Visible, nextButton.Visible = pages > 1, pages > 1
	Link()
	Highlight(nil)
end

local function SetOpen(open: boolean)
	gui.Enabled = open
	if open then
		local view = workspace.CurrentCamera.ViewportSize
		wheel.Fit.Scale = math.min(TvSize.Window(), (math.min(view.X, view.Y) - 16) / ACROSS)
		ShowPage(page)
	end
end
local function Toggle() SetOpen(not gui.Enabled) end
local function Pick(emote)
	local why = Play(emote)
	SetOpen(false)
	if why then Notify.Show(why) end
end

for i, slot in slots do
	slot.Button.MouseEnter:Connect(function() Highlight(i) end)
	slot.Button.SelectionGained:Connect(function() Highlight(i) end)
	slot.Button.Activated:Connect(function()
		if slot.Emote then Pick(slot.Emote) end
	end)
end
prev.Activated:Connect(function() ShowPage(page - 1) end)
nextButton.Activated:Connect(function() ShowPage(page + 1) end)
UIStyle.CloseButton(wheel, function() SetOpen(false) end, { Position = UDim2.fromScale(1, 0) })
for _, arrow in { prev, nextButton } do arrow.SelectionGained:Connect(function() Highlight(nil) end) end
require(Client:WaitForChild("PadMenu"))(gui, "Enabled", function() SetOpen(false) end)
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled", true)

dim.Activated:Connect(function(input)
	local emote = hovered and slots[hovered].Emote
	if emote and input and input.UserInputType == Enum.UserInputType.MouseButton1 then Pick(emote) else SetOpen(false) end
end)


UserInputService.InputChanged:Connect(function(input)
	if not gui.Enabled then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local centre = wheel.AbsolutePosition + wheel.AbsoluteSize / 2
		local offset = UserInputService:GetMouseLocation() - Vector2.new(0, GuiService:GetGuiInset().Y) - centre
		if offset.Magnitude < hole.AbsoluteSize.X / 2 then return end
		local angle = math.deg(math.atan2(offset.Y, offset.X)) + 90
		Highlight(math.round(angle / (360 / PER_PAGE)) % PER_PAGE + 1)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		ShowPage(page - math.sign(input.Position.Z))
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Escape then SetOpen(false) end
end)
local function Bind()
	ContextActionService:UnbindAction("Emotes")
	ContextActionService:BindAction("Emotes", function(_, state, input)
		local humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")

		if input.KeyCode == Enum.KeyCode.DPadLeft and (Player:GetAttribute("PadMenu") or (humanoid and humanoid.SeatPart) or PromptWants(input.KeyCode)) then return Enum.ContextActionResult.Pass end
		if state == Enum.UserInputState.Begin then Toggle() end
		return Enum.ContextActionResult.Pass
	end, UserInputService.TouchEnabled, PlayerSettings.Key("Emotes"), Enum.KeyCode.DPadLeft)
	ContextActionService:SetTitle("Emotes", "Emotes")
	ContextActionService:SetPosition("Emotes", UDim2.new(1, -170, 1, -170))
end
Bind()
if PlayerSettings.Changed then PlayerSettings.Changed:Connect(Bind) end
HudActions.Register("Emotes", 2, Toggle)

local function Watch(character: Model)
	SetOpen(false)
	current = nil
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if humanoid.MoveDirection.Magnitude > 0 then Stop() end
	end)
	humanoid.Jumping:Connect(Stop)
	character.ChildAdded:Connect(function(child) if child:IsA("Tool") then Stop() end end)
end
Player.CharacterAdded:Connect(Watch)
if Player.Character then task.spawn(Watch, Player.Character) end




ChatCommands.Provide("Emote", function(emote)
	if emote.Run then Stop() return HandsUp.Set(true) end
	if not Unlocked(emote) then return "Level " .. emote.Level end
	return Play(emote)
end, function()
	local list = {}
	for _, emote in emotes do
		table.insert(list, { Name = emote.Name, Note = if emote.Run then HandsUp.Warning elseif Unlocked(emote) then nil else "Level " .. emote.Level, Value = emote })
	end
	return list
end)
ChatCommands.Provide("Hands", HandsUp.Set)
