

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local INFO = require(ReplicatedStorage:WaitForChild("ActivityConfig")).Club
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Club")
local panel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ActivityPanel")).New("Club", false, true)
local activities = workspace:WaitForChild("City"):WaitForChild("Activities")
local player = Players.LocalPlayer

local BEAT, SONG = 60 / INFO.Music.Bpm, INFO.Music.Beats
local HEAR, SEE = 150, 110
local PERFECT, GOOD = 0.085, 0.17
local FALL = 1.5
local LOOKS = {
	{ Color3.fromRGB(255, 50, 150), Color3.fromRGB(120, 60, 255), Color3.fromRGB(40, 190, 255) },
	{ Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 40, 60), Color3.fromRGB(255, 200, 60) },
	{ Color3.fromRGB(40, 230, 160), Color3.fromRGB(30, 130, 255), Color3.fromRGB(170, 255, 90) },
	{ Color3.fromRGB(235, 235, 255), Color3.fromRGB(80, 110, 255), Color3.fromRGB(190, 120, 255) },
}



local speaker, song, muffle
local clock = 0

local function ServerBeat(): number
	return workspace:GetServerTimeNow() / BEAT % SONG
end


local function Between(a: number, b: number): number
	return (b - a + SONG / 2) % SONG - SONG / 2
end

local function StartMusic(room: BasePart)
	speaker = UIStyle.Make("Part", { Name = "ClubSpeaker", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1,
		Size = Vector3.one, CFrame = room.CFrame, Parent = workspace })
	song = UIStyle.Make("Sound", { Name = "Music", SoundId = "rbxassetid://" .. INFO.Music.Id, Looped = true, Volume = 0.3,
		RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 30, RollOffMaxDistance = HEAR, Parent = speaker })
	muffle = UIStyle.Make("EqualizerSoundEffect", { HighGain = -34, MidGain = -16, LowGain = 0, Parent = song })
	clock = ServerBeat()
	song:Play()
end

local function StepMusic(dt: number, inside: boolean)
	muffle.Enabled = not inside
	song.Volume = if inside then 0.5 else 0.28
	clock = (clock + dt / BEAT) % SONG
	if not song.IsLoaded or not song.IsPlaying then return end
	local heard = (song.TimePosition - INFO.Music.First) / BEAT
	if math.abs(Between(heard % SONG, ServerBeat())) > 0.4 or heard >= SONG then
		song.TimePosition = ServerBeat() * BEAT + INFO.Music.First
		clock = ServerBeat()
	else
		clock = (clock + Between(clock, heard % SONG) * math.min(dt * 4, 1)) % SONG
	end
end



local lastBeat, dropUntil = -1, 0
local home: { [BasePart]: CFrame } = {}

local function StepLights(model: Model)
	local look = LOOKS[model:GetAttribute("Look") or 1] or LOOKS[1]
	local fast = os.clock() < dropUntil
	for _, lamp in CollectionService:GetTagged("ClubLamp") do
		home[lamp] = home[lamp] or lamp.CFrame
		local n = lamp:GetAttribute("N")
		local swing = clock * math.pi / (if fast then 2 else 8) + n * 1.3
		lamp.CFrame = home[lamp] * CFrame.Angles(math.sin(swing) * 0.55, math.cos(swing * 0.5) * 0.55, 0)
	end
	local beat = math.floor(clock)
	if beat == lastBeat then return end
	lastBeat = beat

	local step = beat // 2
	for _, lamp in CollectionService:GetTagged("ClubLamp") do
		local colour = look[(lamp:GetAttribute("N") + step // 4) % 3 + 1]
		local light, beam = lamp:FindFirstChildOfClass("SpotLight"), lamp:FindFirstChildOfClass("Beam")
		if light then light.Color = colour end
		if beam then beam.Color = ColorSequence.new(colour) end
	end
	if beat % 2 == 1 and not fast then return end
	for _, tile in CollectionService:GetTagged("ClubTile") do
		local n = tile:GetAttribute("N") + (if fast then beat else step)
		tile.Color = look[n % 3 + 1]:Lerp(Color3.new(), if n % 2 == 0 then 0.35 else 0.75)
	end
	for _, strip in CollectionService:GetTagged("ClubStrip") do strip.Color = look[step // 4 % 3 + 1] end
end

local function Fx(kind: string)
	if kind == "Drop" then
		dropUntil = os.clock() + 5
	elseif kind == "Colour" then
		lastBeat = -1
	else
		for _, burst in CollectionService:GetTagged("ClubBurst") do
			for _, emitter in burst:GetChildren() do
				if emitter.Name == kind then emitter:Emit(16) end
			end
		end
	end
end



local LANES = {
	{ Arrow = "←", Colour = Color3.fromRGB(255, 80, 150), Keys = { Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft, Enum.KeyCode.ButtonX } },
	{ Arrow = "↓", Colour = Color3.fromRGB(80, 190, 255), Keys = { Enum.KeyCode.S, Enum.KeyCode.Down, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonA } },
	{ Arrow = "↑", Colour = Color3.fromRGB(120, 230, 120), Keys = { Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.DPadUp, Enum.KeyCode.ButtonY } },
	{ Arrow = "→", Colour = Color3.fromRGB(255, 190, 60), Keys = { Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonB } },
}
local laneOf = {}
for i, lane in LANES do for _, key in lane.Keys do laneOf[key] = i end end

local WHITE, GREEN, RED = Color3.new(1, 1, 1), Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local MEDALS = {
	{ Name = "Bronze", Colour = Color3.fromRGB(214, 142, 84) },
	{ Name = "Silver", Colour = Color3.fromRGB(205, 212, 222) },
	{ Name = "Gold", Colour = Color3.fromRGB(255, 205, 70) },
}
local WIDE, TALL, TARGET = 64, 250, 206
local theme = UIStyle.Current()
local gui = UIStyle.Make("ScreenGui", { Name = "ClubDance", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
gui:SetAttribute("OwnSounds", true)
gui:SetAttribute("StayOpen", true)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled", true)
local board = UIStyle.Make("Frame", { Name = "Board", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(WIDE * 4, TALL),
	ClipsDescendants = true })
UIStyle.Dress(board, theme.HudBox or theme.Panel)

board.BackgroundColor3, board.BackgroundTransparency = Color3.new(), 0.35
board:SetAttribute("KeepColour", true)
board.Parent = gui
local fit = UIStyle.Make("UIScale", { Parent = board })
local boardUp, barUp = 96, 96
local targets = {}

local function Lay()
	local touch = UIStyle.Touch()
	WIDE, boardUp = if touch then 84 else 64, if touch then 10 else barUp
	board.Size, board.Position = UDim2.fromOffset(WIDE * 4, TALL), UDim2.new(0.5, 0, 1, -boardUp)
	for i, ring in targets do
		local target = ring.Parent
		target.Position, target.Size = UDim2.fromOffset((i - 1) * WIDE, 0), UDim2.fromOffset(WIDE, TALL)
	end
end
HudLayout.AboveBar(gui, barUp, function(above)
	barUp = above
	Lay()
end)
local said = UIStyle.Make("TextLabel", { Name = "Said", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.new(1, 0, 0, 34), ZIndex = 5,
	BackgroundTransparency = 1, FontFace = theme.Bold, TextSize = 26, Text = "", Parent = board })
UIStyle.Outline(said)

local set
local Hit: (number) -> ()
for i, lane in LANES do
	local target = UIStyle.Make("TextButton", { Name = "Lane" .. i, AutoButtonColor = false, Position = UDim2.fromOffset((i - 1) * WIDE, 0), Size = UDim2.fromOffset(WIDE, TALL),
		BackgroundTransparency = 1, Text = "", Parent = board })
	local ring = UIStyle.Make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, TARGET), Size = UDim2.fromOffset(50, 50),
		BackgroundColor3 = lane.Colour, BackgroundTransparency = 0.85, FontFace = theme.Bold, TextSize = 28, TextColor3 = lane.Colour, Text = lane.Arrow, Parent = target })
	UIStyle.Outline(ring)
	UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = ring })
	UIStyle.Make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = lane.Colour, Thickness = 2, Parent = ring })
	targets[i] = ring
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then Hit(i) end
	end)
end

local function Say(text: string, colour: Color3)
	said.Text, said.TextColor3 = text, colour
	set.SaidAt = os.clock()
end


local function SetBeat(): number
	local rough = (workspace:GetServerTimeNow() - set.StartsAt) / BEAT
	return rough + Between(ServerBeat(), clock)
end

function Hit(lane: number)
	if not set then return end
	set.PressedAt[lane] = os.clock()
	local now = SetBeat()
	if now < -2 then return end
	for _, step in set.Steps do
		if step.Done or step.Lane ~= lane then continue end
		local off = math.abs(step.Beat - now) * BEAT
		if step.Beat - now > GOOD / BEAT then break end
		if off > GOOD then continue end
		step.Done = true
		step.Gui:Destroy()
		set.Streak += 1
		if off <= PERFECT then
			set.Perfect += 1
			Say("Perfect", GREEN)
		else
			set.Good += 1
			Say("Good", WHITE)
		end
		return
	end

	set.Wrong += 1
	set.Streak = 0
	Say("Wrong", RED)
end

local function OnPad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function StopSet()
	if not set then return end
	for _, step in set.Steps do step.Gui:Destroy() end
	set = nil
	player:SetAttribute("Dancing", nil)
	panel.Bottom.TextColor3 = WHITE
	gui.Enabled, panel.Button.Visible = false, false
	panel.Show(false)
	ContextActionService:UnbindAction("ClubDance")
	ContextActionService:UnbindAction("ClubStop")
end

local function StepSet()
	local now = SetBeat()
	local over = 0
	for _, step in set.Steps do
		local ahead = (step.Beat - now) * BEAT
		if step.Done then
			over += 1
		elseif ahead < -GOOD then
			step.Done = true
			step.Gui:Destroy()
			set.Streak = 0
			over += 1
			Say("Missed", RED)
		else
			step.Gui.Visible = ahead < FALL
			step.Gui.Position = UDim2.fromOffset((step.Lane - 0.5) * WIDE, TARGET * (1 - ahead / FALL))
		end
	end
	for i, ring in targets do ring.BackgroundTransparency = if os.clock() - (set.PressedAt[i] or 0) < 0.12 then 0.3 else 0.85 end
	if os.clock() - set.SaidAt > 0.6 then said.Text = "" end
	fit.Scale = math.min(TvSize.Window(), (workspace.CurrentCamera.ViewportSize.Y - 154 - boardUp) / TALL)

	local score = math.max(0, math.floor((set.Perfect + set.Good * 0.6 - set.Wrong * 0.5) / math.max(over, 1) * 100 + 0.5))
	if now < -0.5 then
		panel.Top.Text = ("Dancing starts in %d"):format(math.ceil(-now * BEAT))
		panel.Bottom.Text = if UIStyle.Touch() then "Tap a lane when its arrow lands" elseif OnPad() then "Press them on the D-pad or A B X Y" else "Press W A S D or the arrow keys"
	else
		panel.Top.Text = ("Score %d%%   %d in a row"):format(score, set.Streak)

		local aim
		for _, medal in MEDALS do
			aim = medal
			if score < INFO[medal.Name].Score then break end
		end
		panel.Bottom.Text, panel.Bottom.TextColor3 = ("%s needs %d%%"):format(aim.Name, INFO[aim.Name].Score), aim.Colour
	end
	if now > INFO.SetBeats and not set.Sent then
		set.Sent = true
		remote:FireServer("Done", set.Perfect, set.Good, set.Wrong)
	end
end

local function StartSet(startsAt: number, beats: { number }, lanes: { number })
	StopSet()
	local steps = {}
	for i, beat in beats do
		local lane = LANES[lanes[i]]
		local step = UIStyle.Make("TextLabel", { Name = "Step", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = lane.Colour,
			FontFace = theme.Bold, TextSize = 26, TextColor3 = Color3.fromRGB(20, 20, 24), Text = lane.Arrow, Visible = false, ZIndex = 3, Parent = board })
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = step })
		steps[i] = { Beat = beat, Lane = lanes[i], Gui = step, Done = false }
	end
	set = { StartsAt = startsAt, Steps = steps, Perfect = 0, Good = 0, Wrong = 0, Streak = 0, PressedAt = {}, SaidAt = 0, Sent = false }
	panel.Button.Text = if OnPad() then "Stop  (LB)" else "Stop"
	Lay()
	player:SetAttribute("Dancing", true)
	gui.Enabled, panel.Button.Visible = true, true
	panel.Show(true)
	local keys = {}
	for key in laneOf do table.insert(keys, key) end
	ContextActionService:BindActionAtPriority("ClubDance", function(_, state, input)
		if state == Enum.UserInputState.Begin then Hit(laneOf[input.KeyCode]) end
		return Enum.ContextActionResult.Sink
	end, false, 3000, table.unpack(keys))
	ContextActionService:BindActionAtPriority("ClubStop", function(_, state)
		if state == Enum.UserInputState.Begin then remote:FireServer("Stop") end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.ButtonL1)
end
panel.Button.Activated:Connect(function() remote:FireServer("Stop") end)



local NAMES = { "Colours", "Drop", "Confetti", "Smoke" }
local DECK_KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.DPadLeft] = 1, [Enum.KeyCode.DPadUp] = 2, [Enum.KeyCode.DPadRight] = 3, [Enum.KeyCode.DPadDown] = 4 }
local PAD_NAMES = { "←", "↑", "→", "↓" }
local decksUntil, deckUsed = 0, {}
local decks = UIStyle.Make("Frame", { Name = "Decks", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(436, 46),
	BackgroundTransparency = 1, Visible = false, Parent = UIStyle.Make("ScreenGui", { Name = "ClubDecks", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, Parent = player.PlayerGui }) })
UIStyle.Make("UIScale", { Scale = TvSize.Hud(), Parent = decks })
HudLayout.AboveBar(decks.Parent, 100, function(above) decks.Position = UDim2.new(0.5, 0, 1, -above) end)

local function UseDeck(n: number)
	if os.clock() - (deckUsed[n] or 0) < 1 then return end
	deckUsed[n] = os.clock()
	remote:FireServer("Fx", n)
end
for i, name in NAMES do
	local button = UIStyle.Make("TextButton", { Name = name, Position = UDim2.fromOffset((i - 1) * 110, 0), Size = UDim2.fromOffset(106, 46),
		FontFace = theme.Bold, TextSize = 15, TextColor3 = WHITE, Text = name, Parent = decks })
	UIStyle.Dress(button, theme.HudBox or theme.Small)
	UIStyle.Outline(button)
	button:SetAttribute("OwnSounds", true)
	button.Activated:Connect(function() UseDeck(i) end)
end

local function Decks(seconds: number)
	decksUntil = os.clock() + seconds
	local on = seconds > 0
	decks.Visible = on
	for i, name in NAMES do
		decks[name].Text = if UIStyle.Touch() then name else ("%s  %s"):format(if OnPad() then PAD_NAMES[i] else tostring(i), name)
	end
	local booth = activities:FindFirstChild("ClubBooth", true)
	if booth then booth.Enabled = not on end
	if not set then panel.Show(on) end
	if on then
		local keys = {}
		for key in DECK_KEYS do table.insert(keys, key) end
		ContextActionService:BindActionAtPriority("ClubDecks", function(_, state, input)
			if state == Enum.UserInputState.Begin then UseDeck(DECK_KEYS[input.KeyCode]) end
			return Enum.ContextActionResult.Sink
		end, false, 3000, table.unpack(keys))
	else
		ContextActionService:UnbindAction("ClubDecks")
	end
end



local function Door()
	local prompt = activities:FindFirstChild("ClubDoor", true)
	if not prompt then return end
	local band = (player:GetAttribute("ClubBand") or 0) > workspace:GetServerTimeNow()
	prompt.ActionText = if band then "Enter club" else ("Enter club ($%d)"):format(Hell.Price(INFO.Price))
end

local near = false
local checkedAt = 0
RunService.Heartbeat:Connect(function(dt)
	local model = activities:FindFirstChild("Club")
	local room = model and model:FindFirstChild("Room")
	local camera = workspace.CurrentCamera.CFrame.Position
	if os.clock() - checkedAt > 1 then
		checkedAt = os.clock()
		near = room ~= nil and (camera - room.Position).Magnitude < HEAR
		if near then Door() end
		if near and not speaker then
			StartMusic(room)
		elseif not near and speaker then
			speaker:Destroy()
			speaker, song, muffle = nil, nil, nil
			for lamp, rest in home do lamp.CFrame = rest end
			table.clear(home)
		end
	end
	if not near or not room or not speaker then return end
	local at = room.CFrame:PointToObjectSpace(camera)
	local inside = math.abs(at.X) < room.Size.X / 2 and math.abs(at.Y) < room.Size.Y / 2 and math.abs(at.Z) < room.Size.Z / 2
	StepMusic(dt, inside)
	if (camera - room.Position).Magnitude < SEE then StepLights(model) end
	if set then
		StepSet()
	elseif os.clock() < decksUntil then
		panel.Top.Text = "You're the DJ"
		panel.Bottom.Text = ("%d seconds left"):format(math.ceil(decksUntil - os.clock()))
	end
end)

remote.OnClientEvent:Connect(function(action, a, b, c)
	if action == "Dance" then StartSet(a, b, c)
	elseif action == "End" then StopSet()
	elseif action == "Result" then Notify.Show("Night Shift", a)
	elseif action == "Decks" then Decks(a)
	elseif action == "Fx" and near then Fx(a) end
end)
