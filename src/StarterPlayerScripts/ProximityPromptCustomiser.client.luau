




local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local MenuLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook"))
local DoubleClock = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("DoubleClock"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local PromptShare = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptShare"))
local StreamIn = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("StreamIn"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local VehiclePrompt = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("VehiclePrompt"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local JobRanks = require(ReplicatedStorage:WaitForChild("JobRanks"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local THEME = UIStyle.Current()
local BOX = THEME.HudBox or THEME.Small
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local RED = Color3.fromRGB(176, 28, 32)
local FILL = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.499, WHITE), ColorSequenceKeypoint.new(0.501, RED), ColorSequenceKeypoint.new(1, RED) })
local EMPTY, FULL = Vector2.new(0, 0.51), Vector2.new(0, -0.51)
local HEIGHT = 50
local KEY = 34
local COMPACT_HEIGHT, COMPACT_KEY = 42, 30
local TAP = 0.6
local EDGE = 8
local TOP_BAR = 62
local MONEY_WIDTH, MONEY_BOTTOM = 230, 122
local FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)


local SHORT = {
	["Break into Electrical Box"] = "Break in",
	["Open Storage Locker"] = "Open locker",
	["Open Safe"] = "Open safe",
	["Unlock Door"] = "Unlock",
	["Enter Driver"] = "Drive",
	["Enter Passenger"] = "Get in",
	["Go down"] = "Enter subway",
	["Go up"] = "Exit",
	["Take the train"] = "Take train",
	["Open"] = "Open",
	["Close"] = "Close",
}

local function WeaponOut(): boolean
	local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
	return tool ~= nil and (tool:HasTag("Gun") or MeleeConfig.Of(tool) ~= nil)
end

local function Armed(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and WeaponOut()
end


local function Commas(text: string): string
	return (text:gsub("%$(%d%d%d%d+)", function(digits) return ShopCatalog.Format(tonumber(digits) :: number) end))
end


local function PayText(prompt: ProximityPrompt): string
	local pay = prompt:GetAttribute("Pay")
	if type(pay) ~= "number" then return "" end
	local more = JobRanks.Pay(JobRanks.Level(JobRanks.Of(LocalPlayer, prompt:GetAttribute("Job") or "")), LocalPlayer:GetAttribute("GroupMember") == true, LocalPlayer:GetAttribute("DoubleJobs") == true or ShopCatalog.Boosted(LocalPlayer, "DoubleJobMoney"), pay) * (if DoubleClock.On(LocalPlayer) then 2 else 1) - pay
	return if more > 0 then (" ~$%d (+$%d)"):format(pay, more) else (" ~$%d"):format(pay)
end


local function GoesText(prompt: ProximityPrompt): string?
	local kind = prompt:GetAttribute("Goes")
	return if kind then Goes.Text(kind, Goes.Wait(LocalPlayer, kind)) else nil
end

local Folder = Instance.new("ScreenGui")
Folder.Name = "ProximityPrompts"
Folder.ResetOnSpawn = false
Folder.IgnoreGuiInset = true
Folder.DisplayOrder = 5
Folder.Parent = PlayerGui

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do if key ~= "Parent" then instance[key] = value end end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end

local function KeyText(prompt: ProximityPrompt): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then return if prompt.HoldDuration > 0.2 then "Hold" else "Tap" end
	local vehicleKey = prompt:GetAttribute("VehicleKey")
	if vehicleKey then return vehicleKey end
	if input == Enum.PreferredInput.Gamepad then return (prompt.GamepadKeyCode.Name:gsub("Button", ""):gsub("DPad", "D-")) end
	local names = { LeftShift = "Shift", LeftControl = "Ctrl", Return = "Enter", Space = "Space" }
	return names[prompt.KeyboardKeyCode.Name] or prompt.KeyboardKeyCode.Name
end


local shown = {}
local shownCount = 0

local function WorldPosition(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	return if parent:IsA("Attachment") then parent.WorldPosition
		elseif parent:IsA("BasePart") then parent.Position
		elseif parent:IsA("Model") then parent:GetPivot().Position
		else nil
end



local KEY_ORDER = { E = 1, F = 2, R = 3, G = 4, T = 5, V = 6 }
local blocks, blockCount = setmetatable({}, { __mode = "k" }), 0
local function Rank(prompt: ProximityPrompt): number
	return prompt:GetAttribute("Order") or KEY_ORDER[PromptShare.Key(prompt).Name] or 9
end
local function Before(a: ProximityPrompt, b: ProximityPrompt): boolean
	local blockA, blockB = blocks[a] or 0, blocks[b] or 0
	if blockA ~= blockB then return blockA < blockB end
	local keyA, keyB = Rank(a), Rank(b)
	if keyA ~= keyB then return keyA < keyB end
	return (shown[a] or math.huge) < (shown[b] or math.huge)
end
local function JoinBlock(prompt: ProximityPrompt)

	local owner = prompt:FindFirstAncestorOfClass("Model") or prompt:FindFirstAncestorWhichIsA("BasePart") or prompt.Parent
	if not blocks[owner] then
		blockCount += 1
		blocks[owner] = blockCount
	end
	blocks[prompt] = blocks[owner]
end



local CHEST = 0.4
local BESIDE = 2.2

local BOTTOM_BAR, BAR_GAP = 100, 14
local barHeight, barAt = BOTTOM_BAR, 0
local function BottomBar(): number
	if os.clock() - barAt > 0.25 then
		barAt = os.clock()
		local corner, size, live = HudLayout.Rect("Toolbar")
		local view = workspace.CurrentCamera.ViewportSize.Y
		local top = if live and corner and size and size.Y > 0 then corner.Y - Folder.AbsolutePosition.Y else 0
		barHeight = if top > view * 0.6 then math.max(BOTTOM_BAR, view - top + BAR_GAP) else BOTTOM_BAR
	end
	return barHeight
end


local KEEP_CLEAR = { "Jump", "Fire", "Aim", "Reload", "Sprint", "Crouch", "More", "Kick", "Grab", "Block", "Emotes", "Drop", "Mode", "Light", "Car", "Goggles", "Map", "Scanner" }
local boxes: { { Corner: Vector2, Far: Vector2 } } = {}
local boxesAt = 0
local function Aside(x: number, half: number, top: number, bottom: number): number
	if not UIStyle.Touch() then return x end
	if os.clock() - boxesAt > 0.25 then
		boxesAt = os.clock()
		table.clear(boxes)
		for _, id in KEEP_CLEAR do
			local corner, size, live = HudLayout.Rect(id)
			if live and corner and size then
				corner -= Folder.AbsolutePosition
				table.insert(boxes, { Corner = corner, Far = corner + size })
			end
		end
		for _, object: any in CollectionService:GetTagged("KeepClear") do
			if object.AbsoluteSize.X < 1 or not object:IsDescendantOf(PlayerGui) or not HudLayout.Showing(object) then continue end
			local corner = object.AbsolutePosition - Folder.AbsolutePosition
			table.insert(boxes, { Corner = corner, Far = corner + object.AbsoluteSize })
		end
	end
	local wide = workspace.CurrentCamera.ViewportSize.X
	local low, high = half, wide - half
	for _, box in boxes do
		if box.Corner.Y < bottom and box.Far.Y > top then
			if box.Corner.X + box.Far.X > wide then high = math.min(high, box.Corner.X - half) else low = math.max(low, box.Far.X + half) end
		end
	end
	return if low <= high then math.clamp(x, low, high) else x
end



local held, heldAt = 0, 0
local function Highest(x: number, half: number, tall: number): number
	local words = math.max(TopStack.Low(x - half, x + half), TopStack.Fixed()) + GuiService:GetGuiInset().Y + 6
	if UIStyle.Touch() then
		if os.clock() - heldAt > 1 then held = 0 end
		held, heldAt = math.max(held, words), os.clock()
		words = held
	end
	return math.max(TOP_BAR, math.min(words, workspace.CurrentCamera.ViewportSize.Y - BottomBar() - tall))
end
local function Person(prompt: ProximityPrompt): BasePart?
	if prompt:GetAttribute("Compact") then return nil end
	local model = prompt:FindFirstAncestorOfClass("Model")
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid.RootPart else nil
end




local halves: { [ProximityPrompt]: number } = setmetatable({}, { __mode = "k" }) :: any
local function Slot(prompt: ProximityPrompt, position: Vector3): (number, Vector3, number, number)
	local slot, base, above, widest = 0, position, 0, halves[prompt]
	for other in shown do
		local at = other ~= prompt and not Person(other) and WorldPosition(other)

		local reach = if blocks[other] == blocks[prompt] or prompt:GetAttribute("VehicleKey") then 4 else 2.2
		if at and (at - position).Magnitude < reach then
			if Before(other, prompt) then slot += 1 else above += 1 end
			widest = math.max(widest, halves[other] or 0)
			if at.Y > base.Y then base = at end
		end
	end
	return slot, base, above, widest
end


local function SideSlot(prompt: ProximityPrompt, root: BasePart): (number, number)
	local slot, count = 0, 1
	for other in shown do
		if other ~= prompt and Person(other) == root then
			count += 1
			if Before(other, prompt) then slot += 1 end
		end
	end
	return slot, count
end




local GAP = 6
local placed: { [ProximityPrompt]: { Left: number, Right: number, Top: number, Bottom: number, Person: boolean? } } = {}
local function InTheWay(prompt: ProximityPrompt, left: number, right: number, top: number, bottom: number)
	for other, box in placed do
		if other ~= prompt and shown[other] and (box.Person or Before(other, prompt))
			and box.Left < right and box.Right > left and box.Top < bottom and box.Bottom > top then return box end
	end
	return nil
end
local function FreeSpot(prompt: ProximityPrompt, x: number, half: number, bottom: number, high: number, highest: number): (number, number)
	for _, up in { true, false } do
		local at = bottom
		for _ = 1, 8 do
			local box = InTheWay(prompt, x - half, x + half, at - high, at)
			if not box then
				if Aside(x, half, at - high, at) ~= x then break end
				return x, at
			end
			at = if up then box.Top - GAP else box.Bottom + GAP + high
			if at - high < highest or at > workspace.CurrentCamera.ViewportSize.Y - BottomBar() + 1 then break end
		end
	end
	local best: number?
	for _, left in { true, false } do
		local at = x
		for _ = 1, 8 do
			local box = InTheWay(prompt, at - half, at + half, bottom - high, bottom)
			if not box then
				if not best or math.abs(at - x) < math.abs(best - x) then best = at end
				break
			end
			at = if left then box.Left - GAP - half else box.Right + GAP + half
			if at - half < EDGE or at + half > workspace.CurrentCamera.ViewportSize.X - EDGE or Aside(at, half, bottom - high, bottom) ~= at then break end
		end
	end
	return best or x, bottom
end

local built = {}




local function TooEarly(prompt: ProximityPrompt): boolean
	return prompt.ActionText == "Hack ATM" and ((LocalPlayer:GetAttribute("TutorialStep") or 0) :: number) > 0 and not LocalPlayer:GetAttribute("TutorialHidden")
end
local function IfSeen(prompt: ProximityPrompt, show: () -> ())
	task.defer(function()
		if prompt.MaxActivationDistance > 0 and not TooEarly(prompt) then show() end
	end)
end

local function Build(prompt: ProximityPrompt)
	built[prompt] = true
	local bin: { RBXScriptConnection } = {}
	local function On(signal: RBXScriptSignal, callback) table.insert(bin, signal:Connect(callback)) end

	local compact = prompt:GetAttribute("Compact") == true

	local parts = prompt:GetAttribute("Parts") or ""
	local partsHeight = if parts == "" then 0 else 14 * #parts:split("\n")
	local HEIGHT = (if compact then COMPACT_HEIGHT else HEIGHT) + partsHeight
	local KEY = if compact then COMPACT_KEY else KEY
	local textScale = if compact then 0.95 else 1

	local gui = New("Frame", { Name = "Prompt", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(260, HEIGHT), Parent = Folder })

	local follow
	local panel
	TvSize.Grow(gui, TvSize.Hud)
	local function Place()
		local HEIGHT = HEIGHT * TvSize.Hud()
		if not shown[prompt] then return end
		placed[prompt] = nil
		local position = WorldPosition(prompt)
		if not position then return end
		local root = Person(prompt)
		if root then
			local camera = workspace.CurrentCamera
			local chest, onScreen = camera:WorldToViewportPoint(root.Position + Vector3.yAxis * CHEST)
			gui.Visible = onScreen
			if not onScreen then return end
			local view, half = camera.ViewportSize, panel.AbsoluteSize.X / panel.Pop.Scale / 2 + EDGE
			local middle = chest.X
			if UIStyle.Touch() and WeaponOut() then middle = math.min(middle, camera:WorldToViewportPoint(root.Position - camera.CFrame.RightVector * BESIDE).X - half) end
			local x = math.clamp(middle, half, math.max(half, view.X - half))
			local slot, count = SideSlot(prompt, root)
			local tall = count * (HEIGHT + 6) - 6
			local highest = Highest(x, half, tall)
			local top = math.clamp(chest.Y, highest, math.max(highest, view.Y - BottomBar() - tall))
			x = Aside(x, half, top, top + tall)
			local low = top + slot * (HEIGHT + 6) + HEIGHT
			placed[prompt] = { Left = x - half + EDGE, Right = x + half - EDGE, Top = low - HEIGHT, Bottom = low, Person = true }
			gui.Position = UDim2.fromOffset(x, low)
			return
		end
		local slot, above, half
		halves[prompt] = panel.AbsoluteSize.X / 2 + EDGE
		slot, position, above, half = Slot(prompt, position)
		local point, onScreen = workspace.CurrentCamera:WorldToViewportPoint(position)
		gui.Visible = onScreen
		if not onScreen then return end
		local screen = workspace.CurrentCamera.ViewportSize.X
		local x = if half * 2 < screen then math.clamp(point.X, half, screen - half) else screen / 2
		local y = math.min(point.Y - 10, workspace.CurrentCamera.ViewportSize.Y - BottomBar()) - slot * (HEIGHT + 6)

		local highest = math.max(Highest(x, half, (slot + above + 1) * (HEIGHT + 6)), if x + half > screen - MONEY_WIDTH * TvSize.Hud() - TvSize.Edge() then 58 + TvSize.Down(MONEY_BOTTOM - 58) else 0)
		y += math.max(0, highest - (y - HEIGHT - above * (HEIGHT + 6)))
		x = Aside(x, half, y - HEIGHT - above * (HEIGHT + 6), y + slot * (HEIGHT + 6))
		half = halves[prompt] - EDGE
		x, y = FreeSpot(prompt, x, half, y, HEIGHT, highest)
		placed[prompt] = { Left = x - half, Right = x + half, Top = y - HEIGHT, Bottom = y }
		gui.Position = UDim2.fromOffset(x, y)
	end
	panel = New("CanvasGroup", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X, GroupTransparency = 1, Parent = gui },
		{ New("UIPadding", { PaddingLeft = UDim.new(0, if compact then 5 else 8), PaddingRight = UDim.new(0, if compact then 9 else 14) }),
		  New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, if compact then 6 else 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		  New("UIScale", { Name = "Pop" }) })
	UIStyle.Dress(panel, BOX)



	local keyBox = New("Frame", { Name = "Key", BackgroundColor3 = WHITE, Size = UDim2.fromOffset(KEY, KEY), LayoutOrder = 1,
		Parent = panel }, { New("UICorner", { CornerRadius = UDim.new(0, BOX.Corner) }) })
	local edge = New("UIStroke", { Color = BLACK, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	edge:SetAttribute("KeepColour", true)
	edge.Parent = keyBox
	keyBox:SetAttribute("KeepColour", true)
	local fill = New("UIGradient", { Name = "Fill", Rotation = 90, Offset = EMPTY, Color = FILL, Parent = keyBox })
	local keyLabel = New("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = THEME.Bold, TextSize = 17,
		TextColor3 = BLACK, ZIndex = 2, Parent = keyBox })

	local texts = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, KEY + partsHeight), AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2, Parent = panel },
		{ New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
	local action = New("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 19 * textScale),
		FontFace = THEME.Bold, TextSize = 17 * textScale, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = texts })
	local object = New("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 15),
		FontFace = THEME.Bold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2, Parent = texts })
	UIStyle.Outline(action)
	UIStyle.Outline(object)
	if parts ~= "" then
		UIStyle.Outline(New("TextLabel", { Name = "Parts", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, partsHeight),
			FontFace = THEME.Bold, TextSize = 12, Text = parts, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 3, Parent = texts }))
	end
	panel:SetAttribute("Window", false)
	MenuLook.Watch(panel)

	local function Refresh()
		local words = SHORT[prompt.ActionText]
		if prompt.ActionText == "Enter Driver" or prompt.ActionText == "Enter Passenger" then
			local rig = prompt:FindFirstAncestor("Car Rig")
			local car = rig and rig.Parent
			if car and car:GetAttribute("Bike") then words = if prompt.ActionText == "Enter Driver" then "Ride" else "Passenger" end
		end
		action.Text = words or if prompt.ActionText:find("^Talk to ") then "Talk" else Commas(prompt.ActionText) .. PayText(prompt)
		local goes = GoesText(prompt)
		object.Text = goes or prompt.ObjectText
		object.Visible = goes ~= nil or prompt.ObjectText ~= "" and not words
		keyBox.Visible = not prompt.ActionText:find("^Time left")
		keyLabel.Text = KeyText(prompt)
		keyLabel.TextSize = math.floor((if #keyLabel.Text > 2 then 12 else 17) * textScale)
		keyBox.Size = UDim2.fromOffset(math.max(KEY, keyLabel.TextBounds.X / TvSize.Hud() + 14), KEY)
	end


	local button = New("TextButton", { Name = "Tap", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = gui })

	local function FitTap()
		button.Size = UDim2.new(0, math.ceil(panel.AbsoluteSize.X / panel.Pop.Scale / TvSize.Hud()), 1, 0)
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(FitTap)
	FitTap()
	local holding = false
	local function Release()
		if holding then
			holding = false
			prompt:InputHoldEnd()
		end
	end
	button.InputBegan:Connect(function(input)

		if input.UserInputState ~= Enum.UserInputState.Begin then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = true
			if prompt:GetAttribute("VehicleKey") then
				VehiclePrompt.Use(prompt, function() return holding end)
			else
				prompt:InputHoldBegin()
			end
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then Release() end
	end)


	button.MouseLeave:Connect(function()
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then Release() end
	end)
	On(UserInputService.InputEnded, function(input)
		if holding and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then Release() end
	end)

	local connections = {}
	local function Show()
		shownCount += 1
		shown[prompt] = shownCount
		JoinBlock(prompt)
		Refresh()
		Place()
		if follow then follow:Disconnect() end
		local ticked = os.clock()
		follow = RunService.RenderStepped:Connect(function()
			Place()
			if os.clock() - ticked > 0.25 then
				ticked = os.clock()
				object.Text = GoesText(prompt) or object.Text
			end
			button.Visible = holding or not Armed()
		end)
		panel.Pop.Scale = 0.85
		TweenService:Create(panel, FADE, { GroupTransparency = 0 }):Play()
		TweenService:Create(panel.Pop, FADE, { Scale = 1 }):Play()
		for _, c in connections do c:Disconnect() end
		connections = {
			prompt:GetPropertyChangedSignal("ActionText"):Connect(Refresh),
			prompt:GetAttributeChangedSignal("Pay"):Connect(Refresh),
			LocalPlayer:GetAttributeChangedSignal("JobXP"):Connect(Refresh),
			LocalPlayer:GetAttributeChangedSignal("DoubleTime"):Connect(Refresh),
			prompt:GetPropertyChangedSignal("ObjectText"):Connect(Refresh),
			prompt:GetAttributeChangedSignal("VehicleKey"):Connect(Refresh),
			prompt:GetPropertyChangedSignal("KeyboardKeyCode"):Connect(Refresh),
			prompt:GetPropertyChangedSignal("GamepadKeyCode"):Connect(Refresh),
		}
	end
	On(prompt.PromptShown, function() IfSeen(prompt, Show) end)
	On(prompt.PromptHidden, function()
		shown[prompt], placed[prompt] = nil, nil
		Release()
		for _, c in connections do c:Disconnect() end
		connections = {}
		local out = TweenService:Create(panel, FADE, { GroupTransparency = 1 })
		out:Play()
		out.Completed:Once(function()
			if panel.GroupTransparency > 0.99 then
				if follow then follow:Disconnect() follow = nil end
				gui.Visible = false
			end
		end)
	end)
	local holds, heldAt = 0, 0
	On(prompt.PromptButtonHoldBegan, function()
		holds += 1
		heldAt = os.clock()
		Refresh()
		local hold = holds
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Offset = FULL }):Play()

		task.delay(prompt.HoldDuration / 2, function()
			if holds == hold then TweenService:Create(keyLabel, TweenInfo.new(0.1), { TextColor3 = WHITE }):Play() end
		end)
	end)
	On(prompt.PromptButtonHoldEnded, function()
		holds += 1
		local held, ended = os.clock() - heldAt, holds
		if held < math.min(prompt.HoldDuration * 0.9, TAP) then
			action.Text = "Hold"
			task.delay(1, function() if holds == ended and shown[prompt] then Refresh() end end)
		end
		TweenService:Create(fill, TweenInfo.new(0.2), { Offset = EMPTY }):Play()
		TweenService:Create(keyLabel, TweenInfo.new(0.15), { TextColor3 = BLACK }):Play()
	end)
	On(prompt.Triggered, function()
		panel.Pop.Scale = 0.92
		TweenService:Create(panel.Pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	local function Gone()
		shown[prompt], placed[prompt], built[prompt] = nil, nil, nil
		for _, c in bin do c:Disconnect() end
		for _, c in connections do c:Disconnect() end
		if follow then follow:Disconnect() end
		gui:Destroy()
	end
	On(prompt.Destroying, Gone)
	On(prompt.AncestryChanged, function()
		if not prompt:IsDescendantOf(workspace) then Gone() end
	end)
	Show()
end

local function Setup(prompt: ProximityPrompt)
	prompt.Style = Enum.ProximityPromptStyle.Custom
end
ProximityPromptService.PromptShown:Connect(function(prompt)
	if built[prompt] or prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	IfSeen(prompt, function() if not built[prompt] then Build(prompt) end end)
end)

for _, item in workspace:GetDescendants() do
	if item:IsA("ProximityPrompt") then Setup(item) end
end
StreamIn.Each({ "ProximityPrompt" }, Setup)
