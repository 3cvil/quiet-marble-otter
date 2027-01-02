








local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local GymConfig = require(ReplicatedStorage:WaitForChild("GymConfig"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local MenuPrompts = require(ReplicatedStorage.Client.MenuPrompts)
local UISound = require(ReplicatedStorage.Client.UISound)
local THEME = UIStyle.Current()
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local GymRE = remotes:WaitForChild("Gym")
local BuyRF = remotes:WaitForChild("GymBuy")

local player = Players.LocalPlayer
local HUD = THEME.HudBox or THEME.Small
local WHITE, MUTED = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)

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
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextSize = props.TextSize or 15
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local label = New("TextLabel", props)
	UIStyle.Outline(label)
	return label
end
local function Clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d:%02d"):format(seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

local gui = New("ScreenGui", { Name = "Gym", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })




local buyPanel = New("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(330, 250),
	Active = true, Visible = false, Parent = gui,
})
UIStyle.Dress(buyPanel, THEME.Panel)
MenuPrompts(buyPanel, "Visible")
local buyTitle = Text({ FontFace = THEME.Bold, TextSize = 22, Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(250, 26), Parent = buyPanel })
local buyLeft = Text({ TextColor3 = MUTED, TextSize = 14, Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -36, 0, 18), Parent = buyPanel })
local buyMessage = Text({ TextSize = 14, Position = UDim2.new(0, 18, 1, -30), Size = UDim2.new(1, -36, 0, 18), Parent = buyPanel })
local buyClose = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = buyPanel }, true)
local buyGym: string? = nil
local buyPrompt: ProximityPrompt? = nil
local bundleRows = {}
for i, bundle in GymConfig.Bundles do
	local row = New("TextButton", {
		Position = UDim2.fromOffset(18, 72 + (i - 1) * 46), Size = UDim2.new(1, -36, 0, 40),
		Text = "", Parent = buyPanel,
	})
	UIStyle.Dress(row, THEME.Row)
	Text({
		Text = bundle.Hours .. (if bundle.Hours == 1 then " hour" else " hours") .. (if bundle.Off > 0 then ("  -%d%%"):format(bundle.Off * 100) else ""),
		FontFace = THEME.Bold, TextSize = 16, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.7, 0, 1, 0), Parent = row,
	})
	local price = Text({ FontFace = THEME.Bold, TextColor3 = GREEN, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -12, 1, 0), Parent = row })
	bundleRows[i] = price
	row.Activated:Connect(function()
		if not buyGym then return end
		local ok, result = pcall(BuyRF.InvokeServer, BuyRF, buyGym, bundle.Hours)
		local bought = ok and result == true
		buyMessage.TextColor3 = if bought then GREEN else RED
		if not bought then UISound.Play("Error") end
		buyMessage.Text = if bought then "Bought " .. bundle.Hours .. "h"
			elseif ok and type(result) == "string" then result else ""
	end)
end
local function ShowBuyTime()
	if buyGym then buyLeft.Text = "Time left " .. Clock(player:GetAttribute("GymTime" .. buyGym) or 0) end
end
player.AttributeChanged:Connect(function(name)
	if name:sub(1, 7) == "GymTime" then ShowBuyTime() end
end)
buyClose.Activated:Connect(function() buyPanel.Visible = false; buyPrompt = nil end)





local BOX_W, BOX_H, BAG_H = 380, 120, 82
local game_ = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(BOX_W, BOX_H), Visible = false, Parent = gui,
})
HudLayout.AboveBar(gui, 94, function(above) game_.Position = UDim2.new(0.5, 0, 1, -above) end)
TvSize.Grow(game_, TvSize.Hud)
UIStyle.Dress(game_, HUD)
local gameTitle = Text({ FontFace = THEME.Bold, TextSize = 16, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(0.6, 0, 0, 20), Parent = game_ })
local gameTime = Text({ FontFace = THEME.Bold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.6, 0, 0, 8), Size = UDim2.new(0.4, -12, 0, 20), Parent = game_ })
local gameHint = Text({ FontFace = THEME.Bold, TextColor3 = MUTED, TextSize = 14, TextWrapped = true, Position = UDim2.new(0, 12, 1, -48), Size = UDim2.fromOffset(130, 40), Parent = game_ })
local feedback = Text({ FontFace = THEME.Bold, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 144, 1, -48), Size = UDim2.fromOffset(120, 40), Parent = game_ })
local leave = UIStyle.TextButton("Leave (X)", { TextSize = 14, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), Size = UDim2.fromOffset(100, 44), Parent = game_ }, true)
UIStyle.Dress(leave, HUD)
UIStyle.Outline(leave)


local track = New("Frame", { Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -24, 0, 26), Parent = game_ })
UIStyle.Dress(track, THEME.Row)
local zone = New("Frame", { BackgroundColor3 = GREEN, BackgroundTransparency = 0.35, Parent = track }, { Round(4) })
local marker = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, Size = UDim2.new(0, 6, 1, 8), Position = UDim2.fromScale(0, 0.5), Parent = track }, { Round(3) })
local fill = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, Size = UDim2.fromScale(0, 1), Parent = track }, { Round(4) })


local bag = New("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(220, 130), Visible = false, Parent = game_ })
UIStyle.Dress(bag, HUD)
local target = New("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = GREEN, Text = "", AutoButtonColor = false, Parent = bag,
}, { Round(20), New("UIStroke", { Color = WHITE, Thickness = 2 }) })
target:SetAttribute("OwnSounds", true)

local current: { Kind: string, Info: any, Gym: string }? = nil
local state = { Marker = 0.5, Fill = 0, LastRep = 0, LastSent = 0, Target = Vector2.new(0.5, 0.5), Goal = Vector2.new(0.5, 0.5) }
local LIFT_TIME = 1.3
local LIFT_ZONE = { 0.72, 0.92 }
local TREAD_ZONE = { 0.4, 0.7 }
local TREAD_DRIFT = 0.32
local TREAD_PUSH = 0.09

local function Flash(text: string, colour: Color3?)
	feedback.Text = text
	feedback.TextColor3 = colour or RED
end

local function SendRep()
	local now = os.clock()
	if current and now - state.LastSent >= current.Info.MinGap then
		state.LastSent = now
		GymRE:FireServer("Rep", true)
		return true
	end
	return false
end

local function HitTarget()
	if SendRep() then
		Flash("Hit", GREEN)
		state.Goal = Vector2.new(0.2 + math.random() * 0.6, 0.15 + math.random() * 0.7)
	end
end

local function Press(pad: boolean?)
	if not current then return end
	local kind = current.Kind
	if kind == "Treadmill" then
		state.Marker = math.min(1, state.Marker + TREAD_PUSH)
	elseif kind == "PunchingBag" then
		if pad then HitTarget() end
	else
		if state.Fill >= LIFT_ZONE[1] and state.Fill <= LIFT_ZONE[2] then
			if SendRep() then Flash("Good", GREEN) end
		else
			Flash(if state.Fill < LIFT_ZONE[1] then "Early" else "Late")
		end
		state.Fill = 0
	end
end

target.Activated:Connect(function()
	if current and current.Kind == "PunchingBag" then HitTarget() end
end)

local function Open(machine: Model)
	local kind = machine:GetAttribute("GymMachine")
	local info = GymConfig.Machines[kind]
	if not info then return end
	current = { Kind = kind, Info = info, Gym = machine:GetAttribute("Gym") }
	player:SetAttribute("Training", true)
	state.Marker, state.Fill, state.LastSent = 0.5, 0, 0
	state.Target, state.Goal = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
	gameTitle.Text = info.Label
	feedback.Text = ""
	local isBag, isTread = kind == "PunchingBag", kind == "Treadmill"
	game_.Size = UDim2.fromOffset(BOX_W, if isBag then BAG_H else BOX_H)
	bag.Visible = isBag
	track.Visible = not isBag
	marker.Visible = isTread
	fill.Visible = not isTread
	local z = if isTread then TREAD_ZONE else LIFT_ZONE
	zone.Position = UDim2.fromScale(z[1], 0)
	zone.Size = UDim2.fromScale(z[2] - z[1], 1)
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local press = if pad then "Press A" elseif UIStyle.Touch() then "Tap" else "Click"
	gameHint.Text = press .. (if isBag then (if pad then " to punch" else " the green dot") elseif isTread then " to stay on the green" else " when it reaches green")
	leave.Text = if pad then "Leave (B)" elseif UIStyle.Touch() then "Leave" else "Leave (X)"
	game_.Visible = true

	ContextActionService:BindActionAtPriority("GymPress", function(_, inputState, input: InputObject)
		if inputState == Enum.UserInputState.Begin then
			if input.KeyCode == Enum.KeyCode.ButtonB then GymRE:FireServer("Leave") else Press(input.KeyCode == Enum.KeyCode.ButtonA) end
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB)
end
local function Close(reason: string?)
	current = nil
	player:SetAttribute("Training", nil)
	game_.Visible = false
	ContextActionService:UnbindAction("GymPress")
	if reason then
		require(ReplicatedStorage:WaitForChild("Notify")).Show("Gym", reason)
	end
end
leave.Activated:Connect(function() GymRE:FireServer("Leave") end)

GymRE.OnClientEvent:Connect(function(action, arg)
	if action == "Start" then
		Open(arg)
	elseif action == "Stop" then
		Close(arg)
	elseif action == "Warn" and current then
		Flash("Train")
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not current then return end
	if input.KeyCode == Enum.KeyCode.X and not processed then
		GymRE:FireServer("Leave")
	elseif (input.UserInputType == Enum.UserInputType.MouseButton1 and not processed)
		or (input.UserInputType == Enum.UserInputType.Touch and not processed) then
		Press()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if not current then return end
	gameTime.Text = Clock(player:GetAttribute("GymTime" .. current.Gym) or 0)
	local kind = current.Kind
	if kind == "Treadmill" then
		state.Marker = math.max(0, state.Marker - TREAD_DRIFT * dt * (0.8 + 0.4 * math.noise(os.clock())))
		marker.Position = UDim2.fromScale(state.Marker, 0.5)
		local inZone = state.Marker >= TREAD_ZONE[1] and state.Marker <= TREAD_ZONE[2]
		marker.BackgroundColor3 = if inZone then WHITE else RED
		if inZone and os.clock() - state.LastSent >= current.Info.MinGap + 0.1 then
			SendRep()
		end
	elseif kind == "PunchingBag" then
		state.Target = state.Target:Lerp(state.Goal, math.min(1, dt * 1.6))
		if (state.Target - state.Goal).Magnitude < 0.02 then
			state.Goal = Vector2.new(0.2 + math.random() * 0.6, 0.15 + math.random() * 0.7)
		end
		target.Position = UDim2.fromScale(state.Target.X, state.Target.Y)
	else
		state.Fill += dt / LIFT_TIME
		if state.Fill > 1 then
			state.Fill = 0
			Flash("Missed")
		end
		fill.Size = UDim2.fromScale(state.Fill, 1)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "GymCounterPrompt" then return end
	local gym = prompt.Parent and prompt.Parent:GetAttribute("GymCounter")
	local info = GymConfig.Gyms[gym]
	if not info then return end
	buyGym, buyPrompt = gym, prompt
	buyTitle.Text = info.Name
	buyMessage.TextColor3 = GREEN
	buyMessage.Text = if info.Gain > 1 then ("%dx gains"):format(info.Gain) else ""
	for i, bundle in GymConfig.Bundles do
		bundleRows[i].Text = ShopCatalog.Cost(GymConfig.Price(gym, bundle.Hours) or 0)
	end
	ShowBuyTime()
	buyPanel.Visible = true
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		if buyPrompt and buyPanel.Visible then
			local part = buyPrompt.Parent
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not (part and part:IsA("BasePart") and root) or (part.Position - root.Position).Magnitude > buyPrompt.MaxActivationDistance + 4 then
				buyPanel.Visible = false
				buyPrompt = nil
			end
		end
	end
end)





local REP_POSE = 0.8

local fistSounds = ReplicatedStorage:FindFirstChild("MeleeSounds") and ReplicatedStorage.MeleeSounds:FindFirstChild("Fist")
local heardRep: { [Model]: number } = {}
local function PunchSound(root: BasePart)
	local list = fistSounds and fistSounds:GetChildren()
	if not list or #list == 0 then return end
	local sound = list[math.random(#list)]:Clone()
	sound.Volume = 0.3
	sound.RollOffMaxDistance = 60
	sound.Parent = root
	sound:Play()
	sound.Ended:Once(function() sound:Destroy() end)
end
RunService.PreSimulation:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local kind = character and character:GetAttribute("GymKind")
		local torso = character and character:FindFirstChild("Torso")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if kind and torso and root then
			local rs, ls = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
			local rh, lh = torso:FindFirstChild("Right Hip"), torso:FindFirstChild("Left Hip")
			local rootJoint = root:FindFirstChild("RootJoint")
			if not (rs and ls and rh and lh and rootJoint) then continue end
			local at = character:GetAttribute("GymRepAt") or 0
			local since = now - at
			local bump = if since >= 0 and since < REP_POSE then math.sin(math.pi * since / REP_POSE) else 0
			if kind == "Treadmill" then
				local running = since < 2
				local swing = math.sin(now * (if running then 10 else 5)) * (if running then 0.9 else 0.4)
				rh.Transform, lh.Transform = CFrame.Angles(0, 0, swing), CFrame.Angles(0, 0, swing)
				rs.Transform, ls.Transform = CFrame.Angles(0, 0, -swing), CFrame.Angles(0, 0, -swing)
			elseif kind == "SquatRack" then

				rs.Transform, ls.Transform = CFrame.Angles(0, 0, 2.6), CFrame.Angles(0, 0, -2.6)
				rootJoint.Transform = CFrame.new(0, 0, -1.1 * bump)
				rh.Transform, lh.Transform = CFrame.Angles(0, 0, 1.0 * bump), CFrame.Angles(0, 0, -1.0 * bump)
			elseif kind == "LegPress" or kind == "LegExtension" then

				rh.Transform, lh.Transform = CFrame.Angles(0, 0, 0.6 * bump), CFrame.Angles(0, 0, -0.6 * bump)
			elseif kind == "PunchingBag" then
				if at > 0 and heardRep[character] ~= at then
					for other in heardRep do
						if not other.Parent then heardRep[other] = nil end
					end
					heardRep[character] = at
					PunchSound(root)
				end

				local right = math.floor(at * 10) % 2 == 0
				local GUARD, PUNCH = 1.1, 0.5
				rs.Transform = CFrame.Angles(0, 0, GUARD + (if right then PUNCH * bump else 0))
				ls.Transform = CFrame.Angles(0, 0, -GUARD - (if right then 0 else PUNCH * bump))
			end
		end
	end
end)
