



local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Console = require(script.Parent:WaitForChild("HackConsole"))
local HackLines = require(script.Parent:WaitForChild("HackLines"))
local HackTerm = require(script.Parent:WaitForChild("HackTerm"))
local Views = script.Parent:WaitForChild("HackViews")

local New = UIStyle.Make
local theme = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local GREEN, AMBER, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(235, 180, 80), Color3.fromRGB(240, 100, 95)
local WIDE, TALL = 460, 300
local INSIDE = Vector2.new(436, 240)
local LOOKS = {
	ATM = { Accent = Color3.fromRGB(105, 230, 140), Dim = Color3.fromRGB(62, 88, 70), Back = Color3.fromRGB(7, 15, 11), Lines = true },
	Safe = { Accent = Color3.fromRGB(228, 184, 98), Dim = Color3.fromRGB(92, 92, 98), Back = Color3.fromRGB(20, 21, 24), Lines = false },
}
local KEYS = {
	[Enum.KeyCode.Left] = "Left", [Enum.KeyCode.Right] = "Right", [Enum.KeyCode.Up] = "Up", [Enum.KeyCode.Down] = "Down",
	[Enum.KeyCode.DPadLeft] = "Left", [Enum.KeyCode.DPadRight] = "Right", [Enum.KeyCode.DPadUp] = "Up", [Enum.KeyCode.DPadDown] = "Down",
	[Enum.KeyCode.E] = "Go", [Enum.KeyCode.Space] = "Go", [Enum.KeyCode.Return] = "Go", [Enum.KeyCode.ButtonA] = "Go",
	[Enum.KeyCode.Backspace] = "Stop", [Enum.KeyCode.ButtonB] = "Stop",
}
local LOW = { 0.5, 0.25, 0.12 }
local HOLD, REPEAT = 0.25, 0.07



local gui = New("ScreenGui", { Name = "ATMHack", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
gui:SetAttribute("Window", true)
gui:SetAttribute("OwnSounds", true)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
require(script.Parent:WaitForChild("MenuPrompts"))(gui, "Enabled", true)

local panel = New("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(WIDE, TALL), Active = true })
UIStyle.Dress(panel, theme.Panel)
panel:SetAttribute("KeepColour", "Hud")
local fit = New("UIScale", { Parent = panel })
panel.Parent = gui
Console.Frame.Parent = gui
local title = New("TextLabel", { Name = "Job", BackgroundTransparency = 1, FontFace = HackTerm.Font, RichText = true, Text = "", TextColor3 = WHITE, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(382, 18), Parent = panel })
local bar = New("Frame", { Name = "Time", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(14, 33), Size = UDim2.fromOffset(382, 10), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = panel })
local lost = New("Frame", { Name = "Lost", BackgroundColor3 = RED, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = bar })
local left = New("Frame", { Name = "Left", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar })
local screen = New("Frame", { Name = "Screen", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(WIDE / 2, 48 + INSIDE.Y / 2), BorderSizePixel = 0, ClipsDescendants = true, Parent = panel })
screen:SetAttribute("KeepColour", true)

local term = HackTerm.New(14, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(INSIDE.X, INSIDE.Y), Visible = false, ZIndex = 20, Parent = screen })
local bell = New("Frame", { Name = "Bell", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = term.Frame })


local SOUNDS = {
	Ping = { "rbxasset://sounds/electronicpingshort.wav", 0.22, 4 },
	Click = { "rbxassetid://9120098454", 0.3, 6 },
	Clunk = { "rbxassetid://89922982008906", 0.7, 3 },
	Cash = { "rbxassetid://359623376", 0.5, 1 },
}
local pools: { [string]: { At: number, Volume: number, [number]: Sound } } = {}
for name, info in SOUNDS do
	local pool: any = { At = 0, Volume = info[2] }
	for i = 1, info[3] do pool[i] = New("Sound", { Name = "Hack" .. name, SoundId = info[1], Volume = info[2], Parent = SoundService }) end
	pools[name] = pool
end
local function Sound(name: string, pitch: number?, loud: number?)
	local pool = pools[name]
	pool.At = pool.At % #pool + 1
	local sound = pool[pool.At]
	sound.PlaybackSpeed, sound.Volume, sound.TimePosition = (pitch or 1) * (if name == "Ping" then 0.6 else 1),
		 pool.Volume * (loud or 1), 0
	sound:Play()
end
local buzzes: { [string]: HapticEffect } = {}
for name, kind in { Tick = Enum.HapticEffectType.UIHover, Tap = Enum.HapticEffectType.UIClick, Thud = Enum.HapticEffectType.GameplayCollision, Done = Enum.HapticEffectType.UINotification } do
	buzzes[name] = New("HapticEffect", { Name = "Hack" .. name, Type = kind, Parent = workspace })
end
local function Buzz(name: string) buzzes[name]:Play() end

local function Tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, wait: number?): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, wait or 0), goal)
	tween:Play()
	return tween
end



local run: any = nil

local function Now(): number return os.clock() - run.StartedAt end

local function Release()
	for _, link in run.Links do link:Disconnect() end
	table.clear(run.Links)
	table.clear(run.Held)
	ContextActionService:UnbindAction("HackKeys")
end


local function Report(what: string, seconds: number)
	local mine = run
	mine.Body.Visible, term.Frame.Visible = false, true
	HackTerm.Play(term, HackLines.Say(mine.Talker, "Session" .. what, mine.Facts()), seconds)
	if not GuiService.ReducedMotionEnabled then
		bell.BackgroundColor3, bell.BackgroundTransparency = HackTerm.Colours[HackTerm.Ends[what]], 0.7
		Tween(bell, 0.3, { BackgroundTransparency = 1 })
	end
end


local function End(what: string, pause: number, wait: number)
	local mine = run
	mine.Ended, mine.What = true, what
	Release()
	task.delay(pause, function()
		if run ~= mine then return end
		mine.Shown = true
		Report(mine.What, wait * 0.7)
		task.wait(wait)
		if run ~= mine then return end
		Tween(screen, 0.14, { Size = UDim2.fromOffset(INSIDE.X, 3) })
		Tween(screen, 0.12, { Size = UDim2.fromOffset(0, 3) }, nil, 0.15)
		task.wait(0.3)
		if run ~= mine then return end
		run = nil
		Console.Stop()
		HackTerm.Shut(term)
		gui.Enabled = false
		gui:SetAttribute("Wanted", false)
		mine.Glass:Destroy()
	end)
end

local function Win()
	run.Send("HackResult", run.Moves)
	Console.Say("Won")
	Sound("Clunk", 0.7)
	for i, pitch in { 1, 1.26, 1.5, 2 } do task.delay(0.3 + i * 0.07, Sound, "Ping", pitch) end
	task.delay(0.55, Sound, "Cash")
	Buzz("Done")
	End("Won", 0.35, 1.1)
end
local function Lose()
	run.Send("HackResult", false)
	Console.Say("Lost")
	run.ShookAt = os.clock()
	Sound("Ping", 0.4)
	Sound("Clunk", 0.5)
	Buzz("Thud")
	End("Lost", 0.25, 0.8)
end
local function Stop()
	if not run or run.Ended then return end
	run.Send("HackCancel")
	Console.Say("Stopped")
	Sound("Click", 0.7)
	End("Stopped", 0, 0.4)
end
UIStyle.CloseButton(panel, Stop, { Position = UDim2.new(1, -4, 0, 1), Selectable = false })
require(script.Parent:WaitForChild("KeyMenu")).OnHit(gui, Stop)


local function Press(what: number, at: number?): string?
	if not run or run.Ended then return nil end
	local t = at or HackGames.When(run.State, Now())
	local before = HackGames.Left(run.State, t)
	local result = HackGames.Move(run.State, t, what)
	if not result then return nil end
	HackGames.Note(run.State, run.Moves, t, what, result)
	if result == "bad" or result == "lost" then
		run.ShookAt = os.clock()
		local after = HackGames.Left(run.State, t)
		lost.Position, lost.Size, lost.BackgroundTransparency = UDim2.fromScale(after, 0), UDim2.fromScale(before - after, 1), 0
		Tween(lost, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, 0.15)
		if result == "bad" then
			Sound("Ping", 0.5)
			Buzz("Thud")
		end
	end
	if result == "won" then Win() elseif result == "lost" then Lose() else Console.Say(result) end
	return result
end

local function OnPad(): boolean return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end


local function Tools(mine: any, body: Frame): any
	local ui = { Body = body, State = mine.State, Puzzle = mine.State.Puzzle, Accent = mine.Look.Accent, Dim = mine.Look.Dim, Red = RED, Amber = AMBER, White = WHITE, Grey = GREY,
		New = New, Make = New, Label = UIStyle.Label, Tween = Tween, Sound = Sound, Buzz = Buzz, Press = Press, Held = mine.Held, Size = INSIDE, Calm = GuiService.ReducedMotionEnabled }
	function ui.Round(parent: Instance, corner: number?) New("UICorner", { CornerRadius = if corner then UDim.new(0, corner) else UDim.new(0.5, 0), Parent = parent }) end
	function ui.Line(parent: Instance, colour: Color3, thick: number?): UIStroke
		return New("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = colour, Thickness = thick or 1.5, Parent = parent })
	end

	function ui.Button(props: { [string]: any }, pressed: () -> ()): TextButton
		local button = New("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, Selectable = false })
		for name, value in props do button[name] = value end
		button.InputBegan:Connect(function(input)
			if input.UserInputState ~= Enum.UserInputState.Begin then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then pressed() end
		end)
		return button
	end


	function ui.Drag(object: GuiObject, moved: (Vector3?) -> ())
		local held: InputObject? = nil
		local function Drop()
			held, mine.Drop = nil, nil
			moved(nil)
		end
		object.InputBegan:Connect(function(input)
			if held or mine.Ended or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
			if mine.Drop then mine.Drop() end
			held, mine.Drop = input, Drop
			moved(input.Position)
		end)
		table.insert(mine.Links, UserInputService.InputChanged:Connect(function(input)
			if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then moved(input.Position) end
		end))
		table.insert(mine.Links, UserInputService.InputEnded:Connect(function(input)
			if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then Drop() end
		end))
	end

	function ui.Grid(buttons: { [number]: GuiObject }, wide: number, start: number, go: (number) -> ()): (string) -> ()
		local at, high = start, math.ceil(#buttons / wide)
		local box = New("Frame", { Name = "Pick", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3), ZIndex = 8, Visible = OnPad(), Parent = buttons[at] })
		ui.Line(box, WHITE, 3)
		ui.Round(box, 6)
		return function(key)
			if key == "Go" then
				if box.Visible then go(at) end
				box.Visible = true
				return
			end
			if box.Visible then
				local x, y = (at - 1) % wide, (at - 1) // wide
				x = (x + (if key == "Right" then 1 elseif key == "Left" then -1 else 0)) % wide
				y = (y + (if key == "Down" then 1 elseif key == "Up" then -1 else 0)) % high
				local to = y * wide + x + 1
				if buttons[to] then at = to end
				Sound("Click", 1.6, 0.4)
			end
			box.Visible, box.Parent = true, buttons[at]
		end
	end

	function ui.GoKey(): string? return if UIStyle.Touch() then nil elseif OnPad() then "A" else "E" end
	return ui
end

local function KeyDown(key: string)
	if key == "Stop" then
		Stop()
		return
	end
	run.Held[key] = os.clock() + HOLD
	if run.View and run.View.Key then run.View.Key(key) end
end

local function Step(dt: number)
	local mine = run
	if not mine then return end
	local since = os.clock() - mine.ShookAt
	local shake = if since < 0.3 and not GuiService.ReducedMotionEnabled then (1 - since / 0.3) * 7 else 0
	local view = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min((view.Y - 68) / TALL, (view.X - 24) / WIDE), 0.6, 1.5)
	fit.Scale = scale
	local aside = Console.Place(math.min(view.X, gui.AbsoluteSize.X), Vector2.new(WIDE, TALL) * scale)
	panel.Position = UDim2.new(0.5, math.sin(since * 70) * shake - aside, 0.5, 14)
	if mine.Ended then
		if mine.Body.Visible then mine.View.Step(Now(), dt) end
		return
	end
	if not mine.Alive() then
		Stop()
		return
	end
	local t = Now()
	local share = HackGames.Left(mine.State, t)
	left.Size = UDim2.fromScale(share, 1)
	left.BackgroundColor3 = if share > 0.5 then mine.Look.Accent elseif share > 0.25 then AMBER else RED
	left.BackgroundTransparency = if share < 0.25 and t % 0.5 < 0.25 then 0.5 else 0
	if share < 0.25 and t // 1 ~= mine.Beat then
		mine.Beat = t // 1
		Sound("Ping", 0.8, 0.4)
	end
	if LOW[mine.Low] and share < LOW[mine.Low] and share > 0 then
		repeat mine.Low += 1 until not LOW[mine.Low] or share >= LOW[mine.Low]
		Console.Say("Low")
	end
	if share <= 0 then
		Lose()
		return
	end
	if t < HackGames.Boot * 0.8 then return end
	if term.Frame.Visible then term.Frame.Visible, mine.Body.Visible = false, true end
	for key, due in mine.Held do
		if os.clock() >= due then
			mine.Held[key] = os.clock() + REPEAT
			if mine.View.Key and key ~= "Go" then mine.View.Key(key) end
			if mine.Ended then return end
		end
	end
	mine.View.Step(t, dt)
end
RunService.RenderStepped:Connect(Step)

UserInputService.InputBegan:Connect(function(input)

	local key = KEYS[input.KeyCode]
	if key and run and not run.Ended and not UserInputService:GetFocusedTextBox() then KeyDown(key) end
end)
UserInputService.InputEnded:Connect(function(input)
	local key = KEYS[input.KeyCode]
	if key and run then run.Held[key] = nil end
end)

local HackScreen = {}


function HackScreen.Start(puzzle: HackGames.Puzzle, send: (string, any?) -> (), alive: () -> boolean)
	if run then
		if not run.Ended then Release() end
		run.Glass:Destroy()
		run = nil
	end
	local look = if puzzle.Mode == "Safe" then LOOKS.Safe else LOOKS.ATM
	local glass = New("Frame", { Name = "Glass", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(INSIDE.X, INSIDE.Y), BackgroundTransparency = 1, Parent = screen })
	if look.Lines then
		for y = 0, INSIDE.Y - 1, 6 do
			New("Frame", { Name = "Scan", BackgroundColor3 = look.Accent, BackgroundTransparency = 0.94, BorderSizePixel = 0, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1), Parent = glass })
		end
	else
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 150, 158)), Parent = New("Frame", { Name = "Steel", BackgroundColor3 = Color3.fromRGB(40, 42, 47), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = glass }) })
	end
	local body = New("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 2, Parent = glass })
	local mine = { State = HackGames.New(puzzle), Moves = {}, StartedAt = os.clock(), Send = send, Alive = alive, Look = look, Glass = glass, Body = body, Links = {}, Held = {}, ShookAt = -1, Beat = -1, Low = 1, Ended = false } :: any
	run = mine
	mine.Ui = Tools(mine, body)
	mine.View = require(Views:WaitForChild(puzzle.Kind))(mine.Ui)
	mine.Talker = HackLines.New(if look == LOOKS.Safe then "Safe" else "ATM", puzzle.Kind)
	mine.Facts = function(result: string?) return HackLines.Read(HackGames, mine.State, os.clock() - mine.StartedAt, result) end
	Console.Start(mine.Talker, mine.Facts)
	mine.StartedAt = os.clock()

	title.Text = HackLines.Colour(HackLines.Fill("~$ ./{job}  # {hint}", {}, mine.Talker))
	HackTerm.Fit(term, 14, INSIDE - Vector2.one * HackTerm.Pad * 2)
	HackTerm.Open(term)
	task.delay(0.12, function()
		if run == mine and not mine.Ended then HackTerm.Play(term, HackLines.Say(mine.Talker, "SessionStart", mine.Facts()), 0.6) end
	end)
	term.Frame.Visible, bell.BackgroundTransparency = true, 1
	screen.BackgroundColor3 = look.Back
	screen.Size = UDim2.fromOffset(0, 3)
	Tween(screen, 0.08, { Size = UDim2.fromOffset(INSIDE.X, 3) })
	Tween(screen, 0.14, { Size = UDim2.fromOffset(INSIDE.X, INSIDE.Y) }, nil, 0.09)
	lost.BackgroundTransparency = 1
	left.Size = UDim2.fromScale(1, 1)
	gui:SetAttribute("Wanted", true)
	gui.Enabled = true
	Sound("Click", 0.8)
	Sound("Ping", 1.5, 0.5)

	local keys = {}
	for key in KEYS do table.insert(keys, key) end
	ContextActionService:BindActionAtPriority("HackKeys", function() return Enum.ContextActionResult.Sink end, false, 3000, table.unpack(keys))
end


function HackScreen.Refused()
	if not run then return end
	if run.Ended then
		if run.What == "Won" then
			run.What = "Late"
			Console.Say("Late")
			if run.Shown then
				HackTerm.Open(term)
				Report("Late", 0.1)
			end
		end
		return
	end
	Console.Say("Late")
	End("Late", 0, 0.5)
end
HackScreen.Stop = Stop

return HackScreen
