





local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local Logo = require(script.Parent:WaitForChild("Logo"))
local StudioIntro = require(script.Parent:WaitForChild("StudioIntro"))


local PICTURES = { "rbxassetid://86004421288581", "rbxassetid://84038849044092", "rbxassetid://135304916019741", "rbxassetid://78202653573753" }
local PICTURE_TIME = 5
local PICTURE_FADE = 1
local PUSH_IN = 1.1
local DRIFT = 0.025
local SKIP_AFTER = 3
local TIP_TIME = 4
local FADE = 0.6
local GIVE_UP = 45

local TITLE_FONT = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold)
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json")
local RED = Color3.fromRGB(176, 28, 32)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local TIPS = {
	"Gunstores will buy your guns back. Don't expect to get a good deal though.",
	"You can favourite guns at the gunstore.",
	"Bottom Dollar Cleaning pays more for dirty money than QuikClean.",
	"Box deliveries pay straight into your bank.",
	"Stuck? Open \"Guide\" on your phone.",
}

local HINTS = {
	"Make sure you don't run out of ammo! You can buy ammo at the Gun Store for most guns.",
	"Apartments come with a personal safe and spawn, and you keep yours when you leave the game.",
	"Make sure to join the Studio Studios group for $5,000, 10% more XP and bigger daily rewards.",
	"If you don't follow Owner on Roblox, all guns do 95% less damage and are less accurate.",
	"If you leave the game when engaged in combat, you will lose all of your weapons.",
	"What do you think the next update should be?",
	"The original name for Game was \"Chicago: Street Rampage\"",
	"Hacking is not allowed (still).",
	"Dead bodies eventually despawn, so make sure you pick up your enemies guns from their body and have fun!",
	"Game was created 07/30/2025.",
	"You should like and favourite the game.",
	"More expensive guns have less recoil, larger magazine size and inflict more damage.",
	"LEGO Gang on top!",
	"There are a few secrets hidden around the map.",
	"I don't w*pe - d3xrk 20/10/2025",
	".-. . ... --- .-.. ...- . / .- --.. ----- - ... / .-. .. ..- ..-. / --.- -- ..--- -.- / --- .--. -.-. -...",
	"you arent lagging - you just have a skill issue!",
	"if you keep dying - shoot them first!",
	"...",
	"does anyone even read these?",
	"gta 6 ain't got nothing on game",
	"game name: game",
	"b l o o d l i n e",
	"<.> <.>",
	"Most cars don't stop bullets. Except for armoured ones.",
	"Game >> {insert any other game}",
}
local INPUT_TIPS = {
	[Enum.PreferredInput.KeyboardAndMouse] = { "M opens the map", "P opens your phone", "Hold Shift to run" },
	[Enum.PreferredInput.Gamepad] = { "D-pad right opens your phone", "Hold L3 to run" },
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local still = GuiService.ReducedMotionEnabled

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end
local function Tween(object, seconds, goal, style): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal)
	tween:Play()
	return tween
end
local function Shuffle(list)
	for i = #list, 2, -1 do
		local j = math.random(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end



local function Screen(insets, order)
	return New("ScreenGui", { Name = "LoadingScreen", ScreenInsets = insets, ResetOnSpawn = false, DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })
end
local gui = Screen(Enum.ScreenInsets.None, 210)
local safe = Screen(Enum.ScreenInsets.DeviceSafeInsets, 211)

for _, screen in { gui, safe } do
	screen:GetPropertyChangedSignal("Enabled"):Connect(function() screen.Enabled = true end)
end

local back = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, Size = UDim2.fromScale(1, 1), Parent = gui },
	{ New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(15, 14, 17), Color3.fromRGB(4, 4, 5)) }) })
local slides = {}
for i = 1, 2 do
	slides[i] = New("ImageLabel", { BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = gui })
end


local function Shade(rotation, keys)
	local points = {}
	for _, key in keys do table.insert(points, NumberSequenceKeypoint.new(key[1], key[2])) end
	return New("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = gui },
		{ New("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(points) }) })
end
local shade = Shade(0, { { 0, 0.35 }, { 0.22, 1 }, { 0.78, 1 }, { 1, 0.35 } })
local shadeTop = Shade(90, { { 0, 0.5 }, { 0.14, 1 }, { 0.3, 1 }, { 0.44, 0.55 }, { 0.58, 1 }, { 0.72, 1 }, { 1, 0.15 } })

local centre = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44),
	Size = UDim2.fromOffset(520, 150), ZIndex = 4, Parent = gui })
local title = Logo.Make({ Height = 80, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Transparency = 1, Parent = centre })
local track = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 88), Size = UDim2.fromOffset(220, 3), Parent = centre })
local glint = New("UIGradient", { Offset = Vector2.new(-1, 0), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RED),
	ColorSequenceKeypoint.new(0.35, RED), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 112)), ColorSequenceKeypoint.new(0.65, RED), ColorSequenceKeypoint.new(1, RED) }) })
local fill = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track }, { glint })

local tip = New("TextLabel", { BackgroundTransparency = 1, Text = "", FontFace = FONT, TextSize = 16, TextColor3 = Color3.fromRGB(215, 215, 215),
	TextTransparency = 1, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.new(1, -328, 0, 44), AutomaticSize = Enum.AutomaticSize.Y, Parent = safe })
local outline = New("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local skip = New("TextButton", { Name = "Skip", FontFace = TITLE_FONT, TextSize = 16, TextColor3 = WHITE, BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.4, Visible = false, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -20), Size = UDim2.fromOffset(128, 44), Parent = safe },
	{ New("UICorner", { CornerRadius = UDim.new(0, 6) }), outline })
local credit = New("TextLabel", { BackgroundTransparency = 1, Text = "STUDIO STUDIOS", FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
	TextSize = 13, TextColor3 = WHITE, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -32), Size = UDim2.fromOffset(140, 20), Parent = safe })


local group = SoundService:FindFirstChild("UI") or New("SoundGroup", { Name = "UI", Parent = SoundService })
local function Sound(id: number, volume: number, looped: boolean?): Sound
	return New("Sound", { SoundId = "rbxassetid://" .. id, Volume = volume, Looped = looped == true, SoundGroup = group, Parent = SoundService })
end
local hit, rumble = Sound(9125484526, 0.4), Sound(9112795571, 0, true)
local rack, click = Sound(7129228370, 0.35), Sound(9120098454, 0.25)


local brought = TeleportService:GetArrivingTeleportGui()
if brought and brought:IsA("ScreenGui") then
	brought.Name, brought.DisplayOrder, brought.ResetOnSpawn = "LoadingScreen", 212, false
	brought.Parent = playerGui
	task.delay(0.8, brought.Destroy, brought)
end

local function Bring()
	if not player:GetAttribute("Moving") or not gui.Parent then return end
	local copy = gui:Clone()
	copy.Enabled = true
	for _, item in copy:GetDescendants() do
		if item:IsA("CanvasGroup") then item.GroupTransparency = 0 end
	end
	TeleportService:SetTeleportGui(copy)
end
player:GetAttributeChangedSignal("Moving"):Connect(Bring)
Bring()

ReplicatedFirst:RemoveDefaultLoadingScreen()
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
if not still then
	TweenService:Create(glint, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()
end

local plain = false
local SEEN = "StudioIntroSeen"
local HOP_WAIT = 4
local wanted, playing = false, false
local played = TeleportService:GetTeleportSetting(SEEN) == true


local function IsFresh(): boolean
	return workspace:GetAttribute("Fresh") == true or (RunService:IsStudio() and workspace:GetAttribute("StudioFresh") == true)
end
local black: Frame? = nil
local lift: Tween? = nil

local function StudioSkips(): boolean
	if IsFresh() then return workspace:GetAttribute("FreshIntro") == false end
	return RunService:IsStudio() and workspace:GetAttribute("StudioSkipIntro") == true
end

local function FadeOut(objects, seconds)
	for _, object in objects do
		if object:IsA("UIStroke") then
			Tween(object, seconds, { Transparency = 1 })
		elseif object:IsA("CanvasGroup") then
			Tween(object, seconds, { GroupTransparency = 1 })
		elseif object:FindFirstAncestorOfClass("CanvasGroup") then
			continue
		elseif object:IsA("GuiObject") then
			local goal: { [string]: any } = { BackgroundTransparency = 1 }
			if object:IsA("ImageLabel") then goal.ImageTransparency = 1
			elseif object:IsA("TextLabel") or object:IsA("TextButton") then goal.TextTransparency = 1 end
			Tween(object, seconds, goal)
		end
	end
end


local function Skip()
	if plain or not skip.Visible then return end
	click:Play()
	plain, wanted = true, true
	skip.Active, skip.Selectable = false, false
	FadeOut({ slides[1], slides[2], shade, shadeTop, tip, skip, outline, credit }, 0.35)
end
local function SkipText()
	local input = UserInputService.PreferredInput
	skip.Text = if input == Enum.PreferredInput.Gamepad then "Skip [B]" elseif input == Enum.PreferredInput.Touch then "Skip" else "Skip [Space]"
end
SkipText()
local connections = {
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(SkipText),
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonB then Skip() end
	end),
}
skip.Activated:Connect(Skip)
skip:SetAttribute("OwnSounds", true)


task.spawn(function()
	local ids = {}
	for _, id in PICTURES do
		if id ~= "rbxassetid://0" then table.insert(ids, id) end
	end
	Shuffle(ids)
	local n, turn, shownAt = 1, 1, -math.huge
	while #ids > 0 and not plain do
		local slide, old = slides[turn], slides[3 - turn]
		slide.Image = ids[n]
		local ok = false
		ContentProvider:PreloadAsync({ slide }, function(_, status) ok = status == Enum.AssetFetchStatus.Success end)
		if not (ok or slide.IsLoaded) then
			table.remove(ids, n)
			if n > #ids then n = 1 end
			continue
		end
		task.wait(math.max(0, shownAt + PICTURE_TIME - os.clock()))
		if plain then return end
		shownAt = os.clock()
		slide.ZIndex, old.ZIndex = 2, 1

		local side = if turn == 1 then 1 else -1
		slide.Size = UDim2.fromScale(1.02, 1.02)
		slide.Position = UDim2.fromScale(0.5 - side * DRIFT / 2, 0.5)
		Tween(slide, PICTURE_FADE, { ImageTransparency = 0 })
		if not still then
			TweenService:Create(slide, TweenInfo.new(PICTURE_TIME + PICTURE_FADE, Enum.EasingStyle.Linear),
				{ Size = UDim2.fromScale(PUSH_IN, PUSH_IN), Position = UDim2.fromScale(0.5 + side * DRIFT / 2, 0.5) }):Play()
		end
		task.wait(PICTURE_FADE)
		if plain then return end
		old.ImageTransparency = 1
		if #ids == 1 then return end
		n, turn = n % #ids + 1, 3 - turn
	end
end)

if not played then task.spawn(StudioIntro.Preload, gui) end
Tween(title, 0.6, { GroupTransparency = 0 })
Tween(credit, 0.6, { TextTransparency = 0.45 })
task.spawn(function()
	local from = os.clock()
	while not hit.IsLoaded and os.clock() - from < 3 do task.wait() end
	if plain then return end
	if hit.IsLoaded then hit:Play() end
	rumble:Play()
	Tween(rumble, 2, { Volume = 0.2 })
end)

task.spawn(function()
	local order = table.clone(TIPS)
	table.move(HINTS, 1, #HINTS, #order + 1, order)
	for _, line in INPUT_TIPS[UserInputService.PreferredInput] or {} do table.insert(order, line) end
	Shuffle(order)
	local n = 0
	while not plain do
		n = n % #order + 1
		tip.Text = if player:GetAttribute("GoingTo") then player:GetAttribute("BanText") or "Moving you. Please wait."
			elseif player:GetAttribute("Moving") then "Finding you a better server. Please wait." else order[n]
		Tween(tip, 0.25, { TextTransparency = 0 })
		task.wait(TIP_TIME)
		if plain then return end
		Tween(tip, 0.25, { TextTransparency = 1 })
		task.wait(0.25)
	end
end)



local started = os.clock()
local shown, last = 0, started
local arrived = nil
local moving = 0
local card, cardBack = nil, nil
local sceneReady = false

local function Ready(): boolean
	if not arrived then return false end
	if not (player:GetAttribute("InCreator") and player:GetAttribute("IntroSeen")) then return true end
	local character = player.Character
	return character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil
		and (ContentProvider.RequestQueueSize < 8 or os.clock() - arrived > 6)
end


local function MayPlay(): boolean
	if played or playing or not arrived or StudioSkips() or player:GetAttribute("Moving") or player:GetAttribute("GoingTo") then return false end
	if IsFresh() and workspace:GetAttribute("FreshIntro") == nil then return false end
	if not player:GetAttribute("Settled") and (not player:GetAttribute("JoinFlow") or os.clock() - arrived < HOP_WAIT) then return false end
	return StudioIntro.Ready()
end
local function Hush()
	Tween(rumble, 0.5, { Volume = 0 })
	Tween(hit, 0.5, { Volume = 0 })
end

local function PlayStudio()
	playing, plain = true, true
	skip.Visible = false
	local cover = New("Frame", { BackgroundColor3 = BLACK, BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Size = UDim2.fromScale(1, 1), ZIndex = 19, Parent = gui })
	black = cover
	local closed = false
	local function Close()
		if closed then return end
		closed = true
		Hush()
		local close = Tween(cover, 0.4, { BackgroundTransparency = 0 })
		Tween(tip, 0.3, { TextTransparency = 1 })
		Tween(credit, 0.3, { TextTransparency = 1 })
		task.wait(0.45)
		close:Cancel()
		cover.BackgroundTransparency = 0
		for _, object in { back, slides[1], slides[2], shade, shadeTop, centre, tip, credit } do object.Visible = false end
	end
	local ok, problem = pcall(StudioIntro.Play, cover, { [gui] = true, [safe] = true }, Close)
	if not ok then warn("Studio intro failed:", problem) end
	cover.BackgroundTransparency = 0
	back.Visible, centre.Visible = true, true
	playing, played = false, true
	TeleportService:SetTeleportSetting(SEEN, true)
end
while not arrived or os.clock() - arrived - math.min(moving, GIVE_UP) < GIVE_UP do
	if not arrived and game:IsLoaded() then
		arrived = os.clock()
		if played and IsFresh() then
			played = false
			task.spawn(StudioIntro.Preload, gui)
		end
	end
	if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	end
	if not card then
		local found = playerGui:FindFirstChild("JoinCover")
		if found and Ready() and not playing then
			card = found
			cardBack = card:FindFirstChildOfClass("Frame")

			gui.Name, safe.Name = "JoinCover", "JoinCover"
		elseif not found and player:GetAttribute("IntroDone") then
			break
		end
	end
	if wanted and MayPlay() then task.spawn(PlayStudio) end
	if black and played and not lift and not player:GetAttribute("SceneReady") then
		lift = Tween(black, 0.3, { BackgroundTransparency = 1 })
	end
	if card and player:GetAttribute("SceneReady") then
		sceneReady = true
		break
	end
	if card and (not card.Parent or not cardBack or cardBack.BackgroundTransparency > 0) then break end

	local done, nextStep = 0, 0.5
	if card then done, nextStep = 0.7, 1
	elseif player:GetAttribute("JoinFlow") then done, nextStep = 0.6, 0.7
	elseif arrived then done, nextStep = 0.5, 0.6 end
	local now = os.clock()
	if player:GetAttribute("Moving") then moving += now - last end
	local rate = if shown < done then 8 else 0.2
	shown += ((if shown < done then done else nextStep) - shown) * (1 - math.exp(-rate * (now - last)))
	last = now
	fill.Size = UDim2.fromScale(shown, 1)
	if now - started > SKIP_AFTER and not plain then skip.Visible = true end
	task.wait()
end

plain = true
Tween(fill, 0.2, { Size = UDim2.fromScale(1, 1) })
if rack.IsLoaded and not playing then rack:Play() end
Hush()
if sceneReady and not played and not playing and not StudioSkips() then
	local spent = 0
	while not MayPlay() and spent < 35 do spent += math.min(task.wait(), 0.25) end
	if not player:GetAttribute("Moving") then
		task.wait(0.25)
		PlayStudio()
	end
end
while playing do task.wait() end
if black then

	if lift then
		lift:Cancel()
		Tween(black, 0.3, { BackgroundTransparency = 0 }).Completed:Wait()
	end
	black.Active = false
	for _, object in { back, slides[1], slides[2], shade, shadeTop, centre, tip, credit, skip } do object.Visible = false end
	player:SetAttribute("StingOver", true)
	local from = os.clock()
	while card and card.Parent and os.clock() - from < 1.2 do task.wait() end
end
player:SetAttribute("StingOver", true)
for _, connection in connections do connection:Disconnect() end
back.Active = false
FadeOut(gui:GetDescendants(), FADE)
FadeOut(safe:GetDescendants(), FADE)
task.wait(FADE)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
if player:GetAttribute("InCreator") or player:GetAttribute("PromptsCovered") then
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end
gui:Destroy()
safe:Destroy()
for _, sound in { hit, rumble, rack, click } do sound:Destroy() end
