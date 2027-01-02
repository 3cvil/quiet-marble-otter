







local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")

local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local GamepassIDs = require(ReplicatedStorage:WaitForChild("GamepassIDs"))
local SpawnPicker = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SpawnPicker"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local PadMenu = require(ReplicatedStorage.Client:WaitForChild("PadMenu"))
local KeyMenu = require(ReplicatedStorage.Client:WaitForChild("KeyMenu"))
local RespawnNow = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Character"):WaitForChild("RespawnNow")
local ChoosingSpawn = ReplicatedStorage.RemoteEvents.Character:WaitForChild("ChoosingSpawn")
local ReportRF = ReplicatedStorage:WaitForChild("AdminRemotes"):WaitForChild("ReportPlayer", math.huge)

local MapMarkers = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapMarkers"))

local LocalPlayer = Players.LocalPlayer
local theme = UIStyle.Current()

local GRADE_IN = 1.2
local CARD_DELAY = 0.7
local MIN_DEAD_TIME = 0.5
local KILL_CREDIT_TIME = 20
local LOOK_AT_KILLER_AFTER = 1.4
local KILLER_RANGE = 400
local RED = Color3.fromRGB(225, 70, 65)
local WIDE = 300

local function New(class: string, props, children)
	local object = Instance.new(class)
	for k, v in props do if k ~= "Parent" then object[k] = v end end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end

local gui = New("ScreenGui", { Name = "DeathScreen", IgnoreGuiInset = true, ClipToDeviceSafeArea = false, ResetOnSpawn = false, DisplayOrder = 80,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false, Parent = LocalPlayer:WaitForChild("PlayerGui") })



local shade = New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0,
	Position = UDim2.fromOffset(-200, -30), Size = UDim2.new(1, 400, 1, 60), Parent = gui }, {
	New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 0.25) }) }),
})

local black = New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), ZIndex = 5, Parent = gui })



local stage = New("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui })
stage:SetAttribute("OutlineOnKey", true)
local card = New("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if TvSize.On() then -54 else -22),
	Size = UDim2.new(1, -32, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, GroupTransparency = 1,
	Parent = stage }, {
	New("UISizeConstraint", { MaxSize = Vector2.new(440, math.huge) }),
	New("UIPadding", { PaddingBottom = UDim.new(0, 2) }),
	New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder }),
})
TvSize.Grow(card)
local function Label(order: number, size: number, bold: boolean, color: Color3)
	return New("TextLabel", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 4),
		FontFace = if bold then theme.Bold else theme.Font, TextSize = size, TextColor3 = color, Text = "",
		TextStrokeTransparency = 0.6, Parent = card })
end
local title = Label(1, 16, true, RED)
local killer = Label(2, 30, true, Color3.new(1, 1, 1))
local how = Label(3, 17, false, Color3.fromRGB(205, 205, 205))
local alive = Label(4, 15, false, Color3.fromRGB(160, 160, 160))
New("Frame", { LayoutOrder = 6, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 8), Parent = card })
local button = New("TextButton", { LayoutOrder = 7, Size = UDim2.fromOffset(WIDE, 46), AutoButtonColor = true,
	FontFace = theme.Bold, TextSize = 18, Text = "Respawn", Parent = card })
UIStyle.Dress(button, theme.Button)
button.TextColor3 = theme.Button.TextColor
button:SetAttribute("PadFirst", true)
New("Frame", { LayoutOrder = 10, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 4), Parent = card })
local row = New("Frame", { LayoutOrder = 11, BackgroundTransparency = 1, Size = UDim2.fromOffset(WIDE, 44), Parent = card }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
local change = UIStyle.TextButton("Change spawn", { LayoutOrder = 1, Size = UDim2.new(0.5, -4, 1, 0), Parent = row }, true)
UIStyle.Outline(change)
local report = UIStyle.TextButton("Report", { LayoutOrder = 2, Size = UDim2.new(0.5, -4, 1, 0), Parent = row }, true)
UIStyle.Outline(report)
for _, small in { change, report } do
	New("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.7, Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = small })
end
local barBack = New("Frame", { LayoutOrder = 8, Size = UDim2.fromOffset(WIDE, 3), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = card }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local bar = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.3,
	BorderSizePixel = 0, Parent = barBack }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local countdown = Label(9, 14, false, Color3.fromRGB(170, 170, 170))

local DEAD: ScreenGrade.Look = { Saturation = -0.85, Contrast = 0.12, Brightness = -0.05 }

local diedAt, spawnedAt = nil, os.clock()
local requested = false
local deathPoint: Vector3? = nil
local killerPlayer: Player? = nil
local cam = { Start = nil :: CFrame?, Angle = 0, Look = nil :: Vector3? }




local KEEP_SHOWING = { DeathScreen = true, Chat = true, BubbleChat = true, Freecam = true, ScreenFade = true,
	Announcement = true, HitMarker = true }
local hiddenHud: { [ScreenGui]: { Back: boolean, Watch: RBXScriptConnection } } = {}

local function HideHud()
	KeyMenu.Stop()
	for _, g in LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and not KEEP_SHOWING[g.Name] and not hiddenHud[g] then
			local hidden = { Back = g.Enabled }
			hidden.Watch = g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if hiddenHud[g] and g.Enabled then g.Enabled, hidden.Back = false, true end
			end)
			hiddenHud[g] = hidden
			g.Enabled = false
		end
	end
end

local function ShowHud()
	local back = table.clone(hiddenHud)
	table.clear(hiddenHud)
	for g, hidden in back do
		hidden.Watch:Disconnect()

		if g.Parent and hidden.Back and g:GetAttribute("Wanted") ~= false then g.Enabled = true end
	end
end

local function Duration(seconds: number): string
	seconds = math.floor(seconds)
	if seconds < 60 then return seconds .. "s" end
	local minutes = seconds // 60
	if minutes < 60 then return ("%dm %02ds"):format(minutes, seconds % 60) end
	return ("%dh %02dm"):format(minutes // 60, minutes % 60)
end

local lastHitAt = -math.huge

local function Killer(character: Model): Player?
	local id = character:GetAttribute("LastAttacker")
	if type(id) ~= "number" or id == LocalPlayer.UserId or os.clock() - lastHitAt > KILL_CREDIT_TIME then return nil end
	return Players:GetPlayerByUserId(id)
end

local function KillerHead(): BasePart?
	local character = killerPlayer and killerPlayer.Character
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local reporting = false
report.Activated:Connect(function()
	local target = killerPlayer
	if not target or reporting or report.Text ~= "Report" then return end
	reporting = true
	report.Text = "..."
	local weapon = how.Text
	local ok, sent, message = pcall(ReportRF.InvokeServer, ReportRF, target.UserId, "Exploiting",
		"From the death screen" .. (if weapon ~= "" then ": " .. weapon else ""))
	reporting = false
	local already = ok and type(message) == "string" and message:find("already", 1, true) ~= nil
	if ok and (sent or already) then
		report.Text, report.TextColor3 = "Reported", Color3.fromRGB(95, 200, 110)
	else
		report.Text, report.TextColor3 = "Wait", Color3.fromRGB(224, 162, 58)
		task.delay(3, function()
			if report.Text == "Wait" then report.Text, report.TextColor3 = "Report", RED end
		end)
	end
end)

local picker
change.Activated:Connect(function()
	if not diedAt or requested then return end
	if not LocalPlayer:GetAttribute("VIP") then
		if not Hell.On() then Fresh.BuyPass(LocalPlayer, GamepassIDs.VIP) end
		return
	end
	picker = picker or SpawnPicker.Sheet(gui, function()
		card.Visible = true
		ChoosingSpawn:FireServer(false)
	end)
	picker.Open()
	card.Visible = false
	ChoosingSpawn:FireServer(true)
end)
local function Choosing(): boolean return picker ~= nil and picker.IsOpen() end


local BLACK_IN = 0.2
local blackSince: number? = nil
local function GoBlack()
	if blackSince then return end
	blackSince = os.clock()
	TweenService:Create(black, TweenInfo.new(BLACK_IN), { BackgroundTransparency = 0 }):Play()
end


local function LoadingScreen(on: boolean) GuiService:SetGameplayPausedNotificationEnabled(on) end


local SETTLE_MAX, LOADING_MAX, SETTLE_RADIUS = 3.5, 8, 90
local QUEUE_CALM = 40
local function Settle(character: Model)
	local params, around = RaycastParams.new(), OverlapParams.new()
	params.FilterDescendantsInstances, around.FilterDescendantsInstances = { character }, { character }
	around.MaxParts = 1500
	local start, last, calm = os.clock(), -1, 0
	while os.clock() - start < (if LocalPlayer.GameplayPaused then LOADING_MAX else SETTLE_MAX) and character.Parent and not diedAt do
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and not LocalPlayer.GameplayPaused and workspace:Raycast(root.Position, Vector3.new(0, -20, 0), params) then
			local parts = #workspace:GetPartBoundsInRadius(root.Position, SETTLE_RADIUS, around)
			calm = if math.abs(parts - last) <= 3 and ContentProvider.RequestQueueSize < QUEUE_CALM then calm + 1 else 0
			last = parts
			if calm >= 3 then return end
		end
		task.wait(0.1)
	end
end

local function RequestRespawn()
	if not diedAt or requested or os.clock() - diedAt < MIN_DEAD_TIME then return end
	requested = true
	button.Text = "Respawning..."
	GoBlack()
	RespawnNow:FireServer()
end
button.Activated:Connect(RequestRespawn)

local function Held(): boolean return LocalPlayer:GetAttribute("AdminJail") == true or LocalPlayer:GetAttribute("AdminFrozen") == true or LocalPlayer:GetAttribute("Captive") == true end
local resetOff = false
local function ResetButton()
	while resetOff ~= Held() do
		local off = Held()
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", not off) then resetOff = off else task.wait(1) end
	end
end
for _, name in { "AdminJail", "AdminFrozen", "Captive" } do LocalPlayer:GetAttributeChangedSignal(name):Connect(ResetButton) end
task.spawn(ResetButton)
UserInputService.InputBegan:Connect(function(input)

	if Choosing() or UserInputService:GetFocusedTextBox() then return end
	local picked = GuiService.SelectedObject
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA and (not picked or picked == button) then RequestRespawn() end
end)
PadMenu(stage, "Visible", function() end)

local function OnDied(character: Model)


	if character ~= LocalPlayer.Character or Held() then return end
	LoadingScreen(false)
	diedAt, requested = os.clock(), false
	local head = character:FindFirstChild("Head")
	deathPoint = if head and head:IsA("BasePart") then head.Position else character:GetPivot().Position
	killerPlayer = Killer(character)

	title.Text = if killerPlayer then "Killed by" else "You died"
	local shownName = if killerPlayer then ShopCatalog.FaceName(killerPlayer) else ""
	killer.Text = if killerPlayer and shownName == ShownAs.Name(killerPlayer) then ShopCatalog.WithLevel(killerPlayer, shownName) else shownName
	killer.Visible = killerPlayer ~= nil
	local how_ = {}
	local killerHead = KillerHead()
	if killerPlayer and killerPlayer.Character then
		local tool = killerPlayer.Character:FindFirstChildWhichIsA("Tool")
		if tool then table.insert(how_, tool.Name) end
		if killerHead and deathPoint then
			table.insert(how_, ("%d m away"):format(math.floor((killerHead.Position - deathPoint).Magnitude * MapMarkers.METRE + 0.5)))
		end
	end
	how.Text = table.concat(how_, ", ")
	report.Visible = killerPlayer ~= nil and not Hell.On()
	report.Text, report.TextColor3 = "Report", RED
	local vip = LocalPlayer:GetAttribute("VIP")
	change.Visible = vip == true or not Hell.On()
	change.Text, change.TextColor3 = if vip then "Change spawn" else "VIP spawn", if vip then Color3.new(1, 1, 1) else SpawnPicker.GOLD
	how.Visible = how.Text ~= ""
	alive.Text = "Alive for " .. Duration(diedAt - spawnedAt)
	local device = UserInputService.PreferredInput
	button.Text = if device == Enum.PreferredInput.Gamepad then "Respawn [A]" elseif device == Enum.PreferredInput.Touch then "Respawn" else "Respawn [Space]"

	local camera = workspace.CurrentCamera
	cam.Start = camera.CFrame
	local flat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	cam.Angle = if flat.Magnitude > 0.01 then math.atan2(-flat.X, -flat.Z) else 0
	cam.Look = deathPoint
	camera.CameraType = Enum.CameraType.Scriptable

	ScreenGrade.Set("Dead", DEAD, 1, GRADE_IN)
	shade.BackgroundTransparency = 1
	card.GroupTransparency = 1
	black.BackgroundTransparency = 1
	blackSince = nil
	gui.Enabled = true
	TweenService:Create(shade, TweenInfo.new(GRADE_IN), { BackgroundTransparency = 0 }):Play()
	task.delay(0.35, function() if diedAt then HideHud() end end)
	task.delay(CARD_DELAY, function()
		if not diedAt then return end
		stage.Visible = true
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
	end)
end

local function OnCharacterAdded(character: Model)
	spawnedAt = os.clock()
	if diedAt then
		diedAt = nil
		if picker then picker.Close() end
		black.BackgroundTransparency = 0
		card.GroupTransparency = 1

		local picked = GuiService.SelectedObject
		if picked and picked:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
		stage.Visible = false
		ScreenGrade.Set("Dead", DEAD, 0)
		ShowHud()
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
		if humanoid then camera.CameraSubject = humanoid end
		local fade = TweenService:Create(black, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		fade.Completed:Connect(function() if not diedAt then gui.Enabled = false end end)
		task.spawn(function()
			Settle(character)
			if diedAt then return end
			LoadingScreen(true)

			local root = character:FindFirstChild("HumanoidRootPart")
			local view = if root and root:IsA("BasePart") and camera.CameraType == Enum.CameraType.Custom then ScreenFlow.BehindView(root) else nil
			if view then ScreenFlow.TurnCamera(view) end
			fade:Play()
		end)
	end
	lastHitAt = -math.huge
	character:GetAttributeChangedSignal("LastAttackTime"):Connect(function() lastHitAt = os.clock() end)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then humanoid.Died:Once(function() OnDied(character) end) end
end



local function CameraStep(dt: number, t: number)
	local camera = workspace.CurrentCamera
	if not deathPoint or not cam.Start then return end
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end
	cam.Angle += dt * math.rad(5)
	local offset = CFrame.Angles(0, cam.Angle, 0) * Vector3.new(0, 0, 11)
	local eye = deathPoint + offset + Vector3.new(0, 6, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { LocalPlayer.Character }
	if killerPlayer and killerPlayer.Character then table.insert(ignore, killerPlayer.Character) end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(deathPoint, eye - deathPoint, params)
	if hit then eye = hit.Position + (deathPoint - eye).Unit * 1 end

	local want = deathPoint
	local killerHead = KillerHead()
	if t > LOOK_AT_KILLER_AFTER and killerHead and (killerHead.Position - deathPoint).Magnitude < KILLER_RANGE then
		want = killerHead.Position
	end
	cam.Look = (cam.Look or want):Lerp(want, 1 - math.exp(-dt * 3))
	local lift = math.clamp(t / 1.0, 0, 1)
	lift = 1 - (1 - lift) ^ 3
	local target = CFrame.lookAt(eye, cam.Look)
	camera.CFrame = cam.Start:Lerp(target, lift)
end

RunService.RenderStepped:Connect(function(dt)
	if not diedAt then return end
	local t = os.clock() - diedAt
	CameraStep(dt, t)
	if Choosing() then return end
	local left = math.max(Players.RespawnTime - t, 0)
	if left <= BLACK_IN then GoBlack() end
	if blackSince and os.clock() - blackSince > 4 then black.BackgroundTransparency = 1 end
	bar.Size = UDim2.fromScale(left / Players.RespawnTime, 1)
	local spot = if LocalPlayer:GetAttribute("VIP") then SpawnPicker.Chosen() else "Random"
	countdown.Text = if spot == "Random" then ("Respawning in %d"):format(math.ceil(left)) else ("%s in %d"):format(spot, math.ceil(left))
	local ready = t >= MIN_DEAD_TIME and not requested
	button.AutoButtonColor = ready
	button.TextTransparency = if ready or requested then 0 else 0.5
end)

LocalPlayer.CharacterAdded:Connect(OnCharacterAdded)
if LocalPlayer.Character then OnCharacterAdded(LocalPlayer.Character) end
