

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Downed")
local ActionRE = Remotes:WaitForChild("Action")
local KillConfirmRE = Remotes:WaitForChild("KillConfirm")
local FeedbackSounds = ReplicatedStorage:WaitForChild("GunFeedbackSounds")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local StreamIn = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("StreamIn"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local DOWNED_PROMPTS = { Carry = true, Revive = true, Bandage = true, Stomp = true }

local gui = Instance.new("ScreenGui")
gui.Name = "Downed"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 12
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local function Label(name: string, y: number, size: number): TextLabel
	return UIStyle.Label("", size, { Name = name, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, y),
		Size = UDim2.fromOffset(600, size + 6), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Parent = gui })
end
local status = Label("Status", -120, 26)
local hint = Label("Hint", -94, 18)

local tap = UIStyle.Make("TextButton", { Name = "Tap", AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.fromOffset(130, 44), FontFace = THEME.Bold, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), Visible = false, Parent = gui })
UIStyle.Dress(tap, THEME.HudBox or THEME.Small)
UIStyle.Outline(tap)
for _, label in { status, hint } do TvSize.Grow(label, TvSize.Hud) end
local raised = 0
HudLayout.AboveBar(gui, 84, function(above)
	raised = above - 84
	tap.Position, hint.Position = UDim2.new(0.5, 0, 1, -above), UDim2.new(0.5, 0, 1, -84 - 10 * TvSize.Hud() - raised)
end)


local DOWNED: ScreenGrade.Look = { Saturation = -0.25, Contrast = 0.05, Tint = Color3.fromRGB(255, 225, 225) }


local killMark = Instance.new("Frame")
killMark.Name = "KillMark"
killMark.AnchorPoint = Vector2.new(0.5, 0.5)
killMark.Position = UDim2.fromScale(0.5, 0.5)
killMark.Size = UDim2.fromOffset(26, 26)
killMark.BackgroundTransparency = 1
killMark.Visible = false
killMark.Parent = gui
local killScale = Instance.new("UIScale")
killScale.Parent = killMark
local killLines = {}
for _, angle in { 45, -45 } do
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Size = UDim2.fromOffset(26, 3)
	line.Rotation = angle
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Color3.fromRGB(230, 45, 45)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Transparency = 0.3
	stroke.Parent = line
	line.Parent = killMark
	table.insert(killLines, line)
end
local killName = Label("KillName", 0, 16)
killName.AnchorPoint = Vector2.new(0.5, 0)
killName.Position = UDim2.new(0.5, 0, 0.5, 26)
TvSize.Grow(killName, TvSize.Hud)

local killTweens = {}
local killShown = 0
KillConfirmRE.OnClientEvent:Connect(function(victimName)
	for _, t in killTweens do t:Cancel() end
	table.clear(killTweens)
	killMark.Visible = true
	killName.Visible = true
	killName.Text = typeof(victimName) == "string" and victimName or ""
	killScale.Scale = 1.6
	for _, line in killLines do line.BackgroundTransparency = 0 end
	killName.TextTransparency = 0.15
	local settle = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55)
	table.insert(killTweens, TweenService:Create(killScale, settle, { Scale = 1 }))
	for _, line in killLines do table.insert(killTweens, TweenService:Create(line, fade, { BackgroundTransparency = 1 })) end
	table.insert(killTweens, TweenService:Create(killName, fade, { TextTransparency = 1 }))
	for _, t in killTweens do t:Play() end

	killShown += 1
	local mine = killShown
	task.delay(0.95, function()
		if killShown ~= mine then return end
		killMark.Visible = false
		killName.Visible = false
	end)
	local sound = FeedbackSounds.Headshot:GetChildren()[1]:Clone()
	sound.PlaybackSpeed = 0.62
	sound.Volume = 0.45
	sound.Parent = gui
	sound:Play()
	LocalPlayer:SetAttribute("KillThud", os.clock())
	sound.Ended:Once(function() sound:Destroy() end)
end)


local function OnAction(_, inputState)
	if inputState ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
	local character = LocalPlayer.Character
	if not character then return Enum.ContextActionResult.Pass end
	if character:GetAttribute("Downed") and not character:GetAttribute("CarriedBy") then
		ActionRE:FireServer("GiveUp")
		return Enum.ContextActionResult.Sink
	elseif character:GetAttribute("Carrying") then
		ActionRE:FireServer("Drop")
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end
local function BindDrop()
	ContextActionService:BindAction("DownedAction", OnAction, false, PlayerSettings.Key("Drop"), Enum.KeyCode.ButtonY)
end
BindDrop()
tap.Activated:Connect(function() OnAction(nil, Enum.UserInputState.Begin) end)

local function ActionKey(): string
	return if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Y" else PlayerSettings.KeyLabel("Drop")
end
local function ShowAction(words: string)
	local touch = UIStyle.Touch()
	tap.Visible = touch and words ~= ""
	hint.Visible = not touch and words ~= ""
	status.Position = UDim2.new(0.5, 0, 1, (if touch then -136 else -84 - 36 * TvSize.Hud()) - raised)
	tap.Text = words
	hint.Text = `[{ActionKey()}] {words}`
end
PlayerSettings.Changed:Connect(BindDrop)

local function HasBandage(): boolean
	local character = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	return (character ~= nil and character:FindFirstChild("Bandage") ~= nil) or (backpack ~= nil and backpack:FindFirstChild("Bandage") ~= nil)
end

local wasDowned = false
local prompts = {}
local function Track(prompt: Instance)
	if prompt:IsA("ProximityPrompt") and DOWNED_PROMPTS[prompt.Name] then
		prompts[prompt] = true
	end
end
StreamIn.Each({ "ProximityPrompt" }, Track)
for _, d in workspace:GetDescendants() do Track(d) end

local elapsed = 0
local function WantPrompts(): boolean
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and not character:GetAttribute("Downed") and character:GetAttribute("Carrying") == nil
		and not (humanoid.SeatPart and humanoid.SeatPart:FindFirstAncestor("ToyTanks"))
		and not character:GetAttribute("StrikeView")
		and not LocalPlayer:GetAttribute("PromptsCovered") and not LocalPlayer:GetAttribute("Captive")
		and not LocalPlayer:GetAttribute("Training")
		and not LocalPlayer:GetAttribute("ListOverBar")
		and (character:GetAttribute("HackAt") == nil or character:GetAttribute("HackEnd") ~= nil)
end
local function UpdatePrompts()
	local want = WantPrompts()
	if ProximityPromptService.Enabled ~= want then ProximityPromptService.Enabled = want end
end
LocalPlayer:GetAttributeChangedSignal("PromptsCovered"):Connect(UpdatePrompts)
LocalPlayer:GetAttributeChangedSignal("Captive"):Connect(UpdatePrompts)
LocalPlayer:GetAttributeChangedSignal("Training"):Connect(UpdatePrompts)
LocalPlayer:GetAttributeChangedSignal("ListOverBar"):Connect(UpdatePrompts)

local MOVING_STATES = {
	Enum.HumanoidStateType.GettingUp, Enum.HumanoidStateType.Running, Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.Swimming, Enum.HumanoidStateType.Landed,
}
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	local now = LocalPlayer.Character

	if elapsed < 0.1 and (now ~= nil and now:GetAttribute("Downed") == true) == wasDowned then return end
	elapsed = 0
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	local isDowned = alive and character:GetAttribute("Downed") == true
	local carried = character and character:GetAttribute("CarriedBy") ~= nil
	local carrying = alive and character:GetAttribute("Carrying") ~= nil


	if isDowned ~= wasDowned and humanoid then
		wasDowned = isDowned

		for _, state in MOVING_STATES do humanoid:SetStateEnabled(state, alive and not isDowned) end
		humanoid.AutoRotate = alive and not isDowned
		if isDowned then
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)

			local root = character:FindFirstChild("HumanoidRootPart")
			if root then
				local fall = math.rad(if math.random() < 0.5 then 35 else -35)
				root.CFrame *= CFrame.Angles(fall, 0, math.rad((math.random() - 0.5) * 20))
			end
		elseif alive then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
	if isDowned and humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end



	UpdatePrompts()
	ScreenGrade.Set("Downed", DOWNED, if isDowned then 1 else 0, if isDowned then 0.3 else 1)

	status.Visible = isDowned or carrying
	if isDowned then
		status.Text = if carried then "Carried" else ("Down  %ds"):format(character:GetAttribute("DownedLeft") or 0)
		ShowAction(if carried then "" else "Give up")
	elseif carrying then
		status.Text = "Carrying " .. tostring(character:GetAttribute("Carrying"))
		ShowAction("Put down")
	else
		ShowAction("")
	end


	local bandage = HasBandage()
	local busy = not alive or isDowned or carrying
	for prompt in prompts do
		if not prompt:IsDescendantOf(workspace) then
			prompts[prompt] = nil
			continue
		end
		local owner = prompt:FindFirstAncestorOfClass("Model")
		local show = not busy and owner ~= character and owner ~= nil and owner:GetAttribute("CarriedBy") == nil
		if prompt.Name == "Bandage" then show = show and bandage end
		if prompt.Name == "Revive" then show = show and not bandage end
		prompt.Enabled = show
	end
end)


local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local function WatchTools(character: Model)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and character:GetAttribute("Carrying")
			and not (child:HasTag("Gun") and child:GetAttribute("Category") == "Pistol") then
			GunCrosshair.Hint(if UIStyle.Touch() then "Drop player" else `Drop player ({ActionKey()})`)
		end
	end)
end
LocalPlayer.CharacterAdded:Connect(WatchTools)
if LocalPlayer.Character then WatchTools(LocalPlayer.Character) end
