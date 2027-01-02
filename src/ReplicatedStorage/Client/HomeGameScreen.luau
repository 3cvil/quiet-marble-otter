--!strict


local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local HomeGames = require(script.Parent:WaitForChild("HomeGames"))
local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))
local MenuPrompts = require(script.Parent:WaitForChild("MenuPrompts"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Folder = script.Parent:WaitForChild("HomeGameViews")

local Make = UIStyle.Make
local WIDE, TALL = 460, 306
local INSIDE = Vector2.new(436, 240)
local GREEN, AMBER, RED = Color3.fromRGB(120, 220, 120), Color3.fromRGB(255, 190, 80), Color3.fromRGB(240, 100, 95)
local GRADES = { RED, AMBER, GREEN }
local SLOWEST = 0.1
local SPARE = 6
local ANSWER, SHOWN = 4, 1.1
local STICK, FLICK = 0.15, 0.6
local KEYS = {
	[Enum.KeyCode.Left] = "Left", [Enum.KeyCode.Right] = "Right", [Enum.KeyCode.Up] = "Up", [Enum.KeyCode.Down] = "Down",
	[Enum.KeyCode.A] = "Left", [Enum.KeyCode.D] = "Right", [Enum.KeyCode.W] = "Up", [Enum.KeyCode.S] = "Down",
	[Enum.KeyCode.DPadLeft] = "Left", [Enum.KeyCode.DPadRight] = "Right", [Enum.KeyCode.DPadUp] = "Up", [Enum.KeyCode.DPadDown] = "Down",
	[Enum.KeyCode.E] = "Go", [Enum.KeyCode.Space] = "Go", [Enum.KeyCode.Return] = "Go", [Enum.KeyCode.ButtonA] = "Go",
	[Enum.KeyCode.Backspace] = "Stop", [Enum.KeyCode.ButtonB] = "Stop",
}
local NUMBERS = {}
for i, name in { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero" } do
	NUMBERS[(Enum.KeyCode :: any)[name]], NUMBERS[(Enum.KeyCode :: any)["Keypad" .. name]] = i % 10, i % 10
end




type View = { Key: (string) -> (), Flick: ((string) -> ())?, Digit: ((number) -> ())?, Back: (() -> boolean)?, Step: (number) -> (), Answer: () -> { any }?, Result: ((number) -> ())? }
type Run = { Id: number, Puzzle: HomeGames.Puzzle, Limit: number, Send: (string, number, any?) -> (), Alive: () -> boolean, View: View, Body: Frame, Links: { RBXScriptConnection },
	Held: { [string]: number }, Stick: Vector2, Left: number, Till: number, Ended: boolean, ShutAt: number? }



local gui = Make("ScreenGui", { Name = "HomeGame", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }) :: ScreenGui
gui:SetAttribute("Window", true)
gui:SetAttribute("OwnSounds", true)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
MenuPrompts(gui, "Enabled", true)

local panel, title = UIStyle.Window("", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(WIDE, TALL), Active = true })
local fit = Make("UIScale", { Parent = panel }) :: UIScale
local track = Make("Frame", { Name = "Time", Position = UDim2.fromOffset(12, 46), Size = UDim2.fromOffset(INSIDE.X, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = panel }) :: Frame
local left = Make("Frame", { Name = "Left", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = track }) :: Frame
local ending = UIStyle.Label("", 34, { Name = "Ending", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(WIDE / 2, 56 + INSIDE.Y / 2), Size = UDim2.fromOffset(INSIDE.X, 60), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 30, Parent = panel })
local count = UIStyle.Label("", 18, { Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(WIDE - 58, 10), Size = UDim2.fromOffset(120, 30), TextXAlignment = Enum.TextXAlignment.Right, Visible = false, Parent = panel }) :: TextLabel
panel.Parent = gui


local SOUNDS: { [string]: { any } } = { Click = { "rbxassetid://9120098454", 0.3 }, Clunk = { "rbxassetid://89922982008906", 0.7 }, Ping = { "rbxassetid://15675024286", 0.35 }, Cloth = { "rbxassetid://136224586361044", 0.5 },
	Spark = { "rbxassetid://9116279560", 0.25 } }
local sounds: { [string]: Sound } = {}
for name, info in SOUNDS do
	sounds[name] = Make("Sound", { Name = "HomeGame" .. name, SoundId = info[1], Volume = info[2], Parent = SoundService })
end

local function Sound(name: string, pitch: number)
	if name ~= "Clunk" then pitch = math.clamp(pitch, 0.85, 1.1) end
	sounds[name].PlaybackSpeed, sounds[name].TimePosition = pitch, 0
	sounds[name]:Play()
end
local tap = Make("HapticEffect", { Name = "HomeGameTap", Type = Enum.HapticEffectType.UIClick, Parent = workspace }) :: HapticEffect
local thud = Make("HapticEffect", { Name = "HomeGameThud", Type = Enum.HapticEffectType.GameplayCollision, Parent = workspace }) :: HapticEffect



local run: Run? = nil

local function Release(mine: Run)
	for _, link in mine.Links do link:Disconnect() end
	table.clear(mine.Links)
	table.clear(mine.Held)
	mine.Stick = Vector2.zero
	ContextActionService:UnbindAction("HomeGameKeys")
end

local function Shut()
	local mine = run
	if not mine then return end
	run = nil
	Release(mine)
	Players.LocalPlayer:SetAttribute("AtGame", nil)
	gui.Enabled = false
	gui:SetAttribute("Wanted", false)
	mine.Body:Destroy()
end

local function Stop()
	local mine = run
	if not mine then return end
	mine.Send("Stop", mine.Id)
	if not mine.Ended then Sound("Click", 0.7) end
	Shut()
end
UIStyle.CloseButton(panel, Stop, { Position = UDim2.new(1, -4, 0, 1), Selectable = false })
KeyMenu.OnHit(gui, Stop)


local function Finish()
	local mine = run
	if not mine or mine.Ended then return end
	local answer = mine.View.Answer()
	if not answer then
		Stop()
		return
	end
	mine.Ended, mine.ShutAt = true, os.clock() + ANSWER
	Release(mine)
	mine.Send("Done", mine.Id, answer)
end

local function OnPad(): boolean return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end


local function Tools(mine: Run): any
	local ui = { Body = mine.Body, Puzzle = mine.Puzzle, Size = INSIDE, Make = Make, Label = UIStyle.Label, Sound = Sound, Held = mine.Held, Finish = Finish, OnPad = OnPad, OnTouch = UIStyle.Touch(), Green = GREEN, Amber = AMBER, Red = RED,
		Calm = GuiService.ReducedMotionEnabled, Tap = function() tap:Play() end, Thud = function() thud:Play() end }
	function ui.Stick(): Vector2 return mine.Stick end


	function ui.Slip()
		gui:SetAttribute("StayOpen", true)
		mine.Send("Slip", mine.Id)
	end

	function ui.Say(step: string) title.Text = (HomeGames.Rules(mine.Puzzle.Kind) :: any).Say[step] end

	function ui.Count(text: string) count.Text, count.Visible = text, true end
	function ui.Round(parent: Instance, corner: UDim?) Make("UICorner", { CornerRadius = corner or UDim.new(0.5, 0), Parent = parent }) end
	function ui.Line(parent: Instance, colour: Color3, thick: number): UIStroke
		return Make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = colour, Thickness = thick, Parent = parent })
	end
	function ui.Tween(object: Instance, seconds: number, goal: { [string]: any }, after: number?)
		TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, after or 0), goal):Play()
	end

	function ui.Pressed(object: GuiObject, pressed: () -> ())
		object.InputBegan:Connect(function(input)
			if not mine.Ended and input.UserInputState == Enum.UserInputState.Begin and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then pressed() end
		end)
	end

	function ui.Pointer(object: GuiObject, pressed: (Vector2) -> ())
		object.InputBegan:Connect(function(input)
			if mine.Ended or input.UserInputState ~= Enum.UserInputState.Begin or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
			local corner, size = object.AbsolutePosition, object.AbsoluteSize
			pressed(Vector2.new(input.Position.X - corner.X - size.X / 2, input.Position.Y - corner.Y - size.Y / 2) / fit.Scale)
		end)
	end


	function ui.Drag(object: GuiObject, began: (Vector2) -> (), moved: (Vector2, Vector2) -> (), ended: ((Vector2) -> ())?)
		local function At(input: InputObject): Vector2
			local corner, size = object.AbsolutePosition, object.AbsoluteSize
			return Vector2.new(input.Position.X - corner.X - size.X / 2, input.Position.Y - corner.Y - size.Y / 2) / fit.Scale
		end
		local held: InputObject?, from = nil, Vector3.zero
		object.InputBegan:Connect(function(input)
			if held or mine.Ended or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
			held, from = input, input.Position
			began(At(input))
		end)
		table.insert(mine.Links, UserInputService.InputChanged:Connect(function(input)
			if not held or (input ~= held and not (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then return end
			local by = (input.Position - from) / fit.Scale
			moved(Vector2.new(by.X, by.Y), At(input))
		end))
		table.insert(mine.Links, UserInputService.InputEnded:Connect(function(input)
			if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
				held = nil
				if ended then ended(At(input)) end
			end
		end))
	end

	function ui.Hover(object: GuiObject, moved: (Vector2?) -> ())
		object.InputChanged:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local corner, size = object.AbsolutePosition, object.AbsoluteSize
			moved(Vector2.new(input.Position.X - corner.X - size.X / 2, input.Position.Y - corner.Y - size.Y / 2) / fit.Scale)
		end)
		object.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement then moved(nil) end end)
	end
	return ui
end

RunService.RenderStepped:Connect(function(dt: number)
	local mine = run
	if not mine then return end
	local view = workspace.CurrentCamera.ViewportSize
	fit.Scale = math.clamp(math.min((view.Y - 68) / TALL, (view.X - 24) / WIDE), 0.6, 1.5)
	if mine.ShutAt then
		if os.clock() >= mine.ShutAt then Shut() end
		return
	end
	if not mine.Alive() then
		Stop()
		return
	end
	mine.Left = math.min(mine.Left - math.min(dt, SLOWEST), mine.Till - os.clock())
	local share = math.clamp(mine.Left / mine.Limit, 0, 1)
	left.Size = UDim2.fromScale(share, 1)
	left.BackgroundColor3 = if share > 0.5 then GREEN elseif share > 0.25 then AMBER else RED
	if share <= 0 then Finish() else mine.View.Step(math.min(dt, SLOWEST)) end
end)

local function KeyDown(mine: Run, key: string)
	if key == "Stop" then
		if not (mine.View.Back and mine.View.Back()) then Stop() end
		return
	end
	mine.Held[key] = os.clock()
	mine.View.Key(key)
end
UserInputService.InputBegan:Connect(function(input)

	local key = KEYS[input.KeyCode]
	local mine = run
	if not mine or UserInputService:GetFocusedTextBox() then return end
	if mine.Ended then
		if key == "Stop" then Stop() end
		return
	end
	if key then KeyDown(mine, key) end
	local number = NUMBERS[input.KeyCode]
	if number and mine.View.Digit then mine.View.Digit(number) end
end)
UserInputService.InputEnded:Connect(function(input)
	local key = KEYS[input.KeyCode]
	if key and run then run.Held[key] = nil end
end)
local flicked = false
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.Thumbstick1 then return end
	local at = Vector2.new(input.Position.X, -input.Position.Y)
	local far = at.Magnitude
	local flick = far > FLICK and not flicked
	flicked = far > FLICK or flicked and far > FLICK / 2
	local mine = run
	if not mine or mine.Ended then return end
	mine.Stick = if far > STICK then at.Unit * math.min((far - STICK) / (1 - STICK), 1) else Vector2.zero
	if flick and mine.View.Flick then
		mine.View.Flick(if math.abs(at.X) > math.abs(at.Y) then (if at.X > 0 then "Right" else "Left") else (if at.Y > 0 then "Down" else "Up"))
	end
end)



local function Take(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	local loose = if input.KeyCode == Enum.KeyCode.Thumbstick1 then input.Position.Magnitude <= STICK else state == Enum.UserInputState.End
	return if loose then Enum.ContextActionResult.Pass else Enum.ContextActionResult.Sink
end

local HomeGameScreen = {}


function HomeGameScreen.Start(id: number, puzzle: HomeGames.Puzzle, send: (string, number, any?) -> (), alive: () -> boolean)
	Shut()
	local rules, view = HomeGames.Rules(puzzle.Kind), (require :: any)(Folder:WaitForChild(puzzle.Kind))
	local body = Make("Frame", { Name = "Body", Position = UDim2.fromOffset(12, 56), Size = UDim2.fromOffset(INSIDE.X, INSIDE.Y), BackgroundTransparency = 1, Parent = panel }) :: Frame
	body:SetAttribute("KeepColour", true)
	local mine: Run = { Id = id, Puzzle = puzzle, Limit = rules.Limit, Send = send, Alive = alive, View = nil :: any, Body = body, Links = {}, Held = {}, Stick = Vector2.zero, Left = rules.Limit, Till = os.clock() + rules.Limit + SPARE, Ended = false }
	run = mine
	count.Visible = false
	title.Text, ending.Visible = rules.Title or puzzle.Kind, false
	mine.View = view(Tools(mine))
	gui:SetAttribute("StayOpen", nil)
	Players.LocalPlayer:SetAttribute("AtGame", true)
	gui:SetAttribute("Wanted", true)
	gui.Enabled = true
	Sound("Click", 1)
	local keys: { Enum.KeyCode } = { Enum.KeyCode.Thumbstick1 }
	for key in KEYS do table.insert(keys, key) end
	if mine.View.Digit then for key in NUMBERS do table.insert(keys, key) end end
	ContextActionService:BindActionAtPriority("HomeGameKeys", Take, false, 3000, table.unpack(keys))
end


function HomeGameScreen.Result(id: number, text: string, grade: number)
	local mine = run
	if not mine or mine.Id ~= id then return end
	mine.ShutAt = os.clock() + SHOWN
	ending.Text, ending.TextColor3, ending.Visible = text, GRADES[grade], true
	if mine.View.Result then mine.View.Result(grade) end
	local said = gui:FindFirstChild("Word", true) :: GuiObject?
	if said and said:IsA("TextLabel") then said.Visible = false end
	Sound(if grade > 1 then "Ping" else "Clunk", if grade > 1 then 0.8 + grade * 0.08 else 0.7)
	tap:Play()
end


function HomeGameScreen.Ended(id: number)
	if run and run.Id == id then Shut() end
end

HomeGameScreen.Stop = Stop

return HomeGameScreen
