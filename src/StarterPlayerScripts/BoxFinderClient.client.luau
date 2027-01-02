--!strict




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Client = ReplicatedStorage:WaitForChild("Client")
local HudLayout = require(Client:WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
require(Client:WaitForChild("UISound"))

local player = Players.LocalPlayer
local FINDER = "Electrical Box Tracker"
local LEVELS, HEADINGS = 20, 24
local STALE = 2
local BLIND = 0.72
local SHAKE = 1.2
local TURN = 9
local DRAW_EVERY = 0.05
local SLOWEST, FASTEST = 1.3, 0.12

local CASE, EDGE, PRINT = Color3.fromRGB(47, 49, 53), Color3.fromRGB(18, 19, 21), Color3.fromRGB(196, 197, 192)
local GLASS, INK = Color3.fromRGB(157, 171, 142), Color3.fromRGB(26, 32, 24)
local GHOST = 0.94
local LAMPS = { Color3.fromRGB(96, 190, 92), Color3.fromRGB(96, 190, 92), Color3.fromRGB(226, 196, 70), Color3.fromRGB(226, 138, 52), Color3.fromRGB(214, 62, 52) }
local LAMP_OFF = Color3.fromRGB(30, 31, 33)

local New = UIStyle.Make
local theme: any = UIStyle.Current()



local WIDTH, SHORT, TALL = 150, 104, 138
local gui = New("ScreenGui", { Name = "BoxFinder", ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	Parent = player:WaitForChild("PlayerGui") })
local case = New("Frame", { Name = "Meter", Size = UDim2.fromOffset(WIDTH, TALL), BackgroundColor3 = CASE, BorderSizePixel = 0, Parent = gui }, {
	New("UICorner", { CornerRadius = UDim.new(0, 9) }),
	New("UIStroke", { Color = EDGE, Thickness = 1.5 }),
})

local function Box(parent: Instance, x: number, y: number, width: number, height: number, colour: Color3, corner: number?): Frame
	local box = New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundColor3 = colour, BorderSizePixel = 0, Parent = parent })
	if corner then New("UICorner", { CornerRadius = UDim.new(0, corner), Parent = box }) end
	return box
end
local function Print(parent: Instance, text: string, size: number, x: number, y: number, width: number, colour: Color3, side: Enum.TextXAlignment): TextLabel
	return New("TextLabel", { Text = text, TextSize = size, FontFace = theme.Bold, TextColor3 = colour, TextXAlignment = side, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, size + 2), Parent = parent })
end

local lamps: { Frame } = {}
for i = 1, #LAMPS do lamps[i] = Box(case, 9 + (i - 1) * 13, 8, 9, 5, LAMP_OFF, 2) end
Print(case, "OHMSBY", 10, 74, 5, 67, PRINT, Enum.TextXAlignment.Right)

local glass = Box(case, 10, 21, 130, 72, GLASS, 3)
New("UIStroke", { Color = EDGE, Thickness = 3, Parent = glass })
New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(226, 226, 226), Color3.new(1, 1, 1)), Parent = glass })


local PIVOT = Vector2.new(41, 47)
local RINGS = { 14, 24, 34 }
local SPOKE, SPOKES = 20, 9
type Spoke = { Angle: number, Parts: { Frame } }
local spokes: { Spoke } = {}
for i = 1, SPOKES do
	local angle = (i - (SPOKES + 1) / 2) * SPOKE
	local parts = {}
	for ring, radius in RINGS do
		local at = PIVOT + Vector2.new(math.sin(math.rad(angle)), -math.cos(math.rad(angle))) * radius
		local part = Box(glass, at.X, at.Y, radius * math.rad(SPOKE) - 1.5, 5, INK)
		part.AnchorPoint, part.Rotation = Vector2.new(0.5, 0.5), angle
		parts[ring] = part
	end
	spokes[i] = { Angle = angle, Parts = parts }
end
local line = Box(glass, PIVOT.X, PIVOT.Y, 1, 78, INK)
line.AnchorPoint, line.BackgroundTransparency = Vector2.new(0.5, 0.5), 1
Box(line, -0.5, 0, 2, 39, INK)
local hub = Box(glass, PIVOT.X, PIVOT.Y, 5, 5, INK, 3)
hub.AnchorPoint = Vector2.new(0.5, 0.5)


local DIGITS = { [0] = "abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg" }
local DASH = "g"
local function Digit(x: number, y: number): { [string]: Frame }
	local w, h, t = 11, 22, 3
	return {
		a = Box(glass, x + 1, y, w - 2, t, INK), g = Box(glass, x + 1, y + h / 2 - t / 2, w - 2, t, INK), d = Box(glass, x + 1, y + h - t, w - 2, t, INK),
		f = Box(glass, x, y + 2, t, h / 2 - 3, INK), b = Box(glass, x + w - t, y + 2, t, h / 2 - 3, INK),
		e = Box(glass, x, y + h / 2 + 1, t, h / 2 - 3, INK), c = Box(glass, x + w - t, y + h / 2 + 1, t, h / 2 - 3, INK),
	}
end
local digits = { Digit(81, 8), Digit(95, 8), Digit(113, 8) }
Box(glass, 108, 27, 3, 3, INK)
Print(glass, "mG", 11, 94, 34, 30, INK, Enum.TextXAlignment.Right)

local bar: { Frame } = {}
for i = 1, LEVELS do bar[i] = Box(glass, 5 + (i - 1) * 6, 56, 5, 11, INK) end


local lower = New("Frame", { Name = "Lower", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, SHORT - 2), Size = UDim2.fromOffset(WIDTH, TALL - SHORT), Parent = case })
Print(lower, "EM-40", 14, 10, 2, 60, PRINT, Enum.TextXAlignment.Left)
Print(lower, "FIELD METER", 9, 10, 20, 70, PRINT, Enum.TextXAlignment.Left)
for i = 0, 3 do Box(lower, 84, 5 + i * 6, 18, 2, EDGE, 1) end
local sticker = Box(lower, 111, 3, 29, 23, Color3.fromRGB(214, 210, 194), 1)
sticker.Rotation = -2
Print(sticker, "CAL", 9, 0, 1, 29, INK, Enum.TextXAlignment.Center)
Print(sticker, "0417", 10, 0, 10, 29, INK, Enum.TextXAlignment.Center)




local function Place()
	local touch = UIStyle.Touch()
	local small = touch and HudLayout.Device() == "Phone"
	lower.Visible = not small
	case.Size = UDim2.fromOffset(WIDTH, if small then SHORT else TALL)
	local base = if small then 1 else 1.2
	local from = gui.AbsolutePosition
	if touch then
		local at = Vector2.new(14, 8)
		for _, id in { "Map", "Crew" } do
			local corner, size, showing = HudLayout.Rect(id)
			if not (showing and corner and size) or HudLayout.Moved(id) then continue end
			at = corner - from + Vector2.new(size.X + 10, 0)
			if size.Y >= 80 then base = math.min(base, size.Y / case.Size.Y.Offset) end
			break
		end
		HudLayout.Put("Finder", case, Vector2.zero, UDim2.fromOffset(math.round(at.X), math.round(at.Y)), base)
		return
	end
	local corner, _, showing = HudLayout.Rect("Keys")
	local up = if showing and corner and not HudLayout.Moved("Keys") then gui.AbsoluteSize.Y - (corner.Y - from.Y) + 8 else 18
	local _, scanner, scanning = HudLayout.Rect("Scanner")
	local aside = if TvSize.On() and scanning and scanner then TvSize.Edge() + math.round(scanner.X) + 10 else 0
	HudLayout.Put("Finder", case, Vector2.one, UDim2.new(1, -18 - aside, 1, -math.round(up)), base)
end



local level, heading, heardAt = 0, nil :: number?, -math.huge
local shown = 0
local sample = false


local lastYaw = 0
local function Off(): number?
	if not heading then return nil end
	local look = workspace.CurrentCamera.CFrame.LookVector
	if math.abs(look.X) + math.abs(look.Z) > 0.02 then lastYaw = math.deg(math.atan2(look.X, -look.Z)) end
	return (heading * 360 / HEADINGS - lastYaw + 180) % 360 - 180
end

local function Lit(part: Frame, amount: number) part.BackgroundTransparency = GHOST + (0.08 - GHOST) * math.clamp(amount, 0, 1) end
local function Write(digit: { [string]: Frame }, on: string)
	for name, part in digit do Lit(part, if on:find(name, 1, true) then 1 else 0) end
end

local needle = 0
local function Draw(dt: number, live: boolean)
	local off = Off()
	local facing = if off then (math.cos(math.rad(off)) + 1) / 2 else 1
	local target = if live then level * (BLIND + (1 - BLIND) * facing) else 0
	shown += (target - shown) * math.min(1, dt * 5)
	local lit = if live and level > 0 then math.max(1, math.round(shown)) else 0

	for i, part in bar do Lit(part, if i <= lit then 1 else 0) end
	for i, lamp in lamps do lamp.BackgroundColor3 = if lit > (i - 1) * 4 then LAMPS[i] else LAMP_OFF end

	if live then
		local share = shown / LEVELS
		local value = math.clamp(99.9 * share ^ 1.6 * (if heading then 1 + (math.random() - 0.5) * 0.05 else 1), 0, 99.9)
		local tenths = math.round(if heading or level == 0 then value * 10 else 999)
		Write(digits[1], if tenths >= 100 then DIGITS[tenths // 100] else "")
		Write(digits[2], DIGITS[tenths // 10 % 10])
		Write(digits[3], DIGITS[tenths % 10])
	else
		for _, digit in digits do Write(digit, DASH) end
	end



	local reach = (SPOKES - 1) / 2 * SPOKE
	local side = if live and off then math.clamp(off, -reach, reach) else 0
	needle += (side - needle) * math.min(1, dt * TURN)
	line.Rotation = needle + (math.random() - 0.5) * 2 * SHAKE * (if live then shown / LEVELS else 0)
	local rings = if lit == 0 then 0 elseif lit <= 6 then 1 elseif lit <= 13 then 2 else 3
	local faint = if off and math.abs(off) > 90 then 0.5 else 1
	for _, spoke in spokes do
		local amount = if off then math.exp(-((spoke.Angle - needle) / 20) ^ 2) * faint else 0.8
		for ring, part in spoke.Parts do Lit(part, if ring > #RINGS - rings then amount else 0) end
	end
end



local tick = New("Sound", { Name = "BoxFinderTick", SoundId = "rbxassetid://9120098454", Volume = 0.14, SoundGroup = SoundService:WaitForChild("UI"), Parent = SoundService })
local tickIn = 0
local function Tick(dt: number, live: boolean)
	if not live or level == 0 then tickIn = 0.3 return end
	tickIn -= dt
	if tickIn > 0 then return end
	local gap = SLOWEST + (FASTEST - SLOWEST) * math.clamp(shown / LEVELS, 0, 1) ^ 0.7
	tickIn = gap * (0.85 + math.random() * 0.3)
	tick.PlaybackSpeed = 1.75 + math.random() * 0.1
	tick.TimePosition = 0
	tick:Play()
end



ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BoxFinder").OnClientEvent:Connect(function(newLevel: number, newHeading: number?)
	level, heading, heardAt = newLevel, newHeading, os.clock()
end)

local function Holding(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and not (character :: Model):GetAttribute("Downed") and (character :: Model):FindFirstChild(FINDER) ~= nil
end

local COVERED = { "MenuOpen", "WindowOpen", "HudCovered", "InMenu", "InCreator" }
local running: RBXScriptConnection? = nil
local function Update()
	sample = HudLayout.Sample("Finder")
	local show = sample or (HudLayout.On("Finder") and Holding())
	for _, name in COVERED do
		if player:GetAttribute(name) and not (sample and name == "WindowOpen") then show = false end
	end
	gui.Enabled = show
	if not show then
		if running then running:Disconnect() end
		running = nil
		return
	end
	Place()
	if running then return end
	shown, tickIn = 0, 0.3
	local since, placed = 0, 0
	running = RunService.RenderStepped:Connect(function(dt)
		since += dt
		placed += dt
		if since < DRAW_EVERY then return end
		if placed > 0.5 then
			placed = 0
			Place()
		end
		if sample and not Holding() then level, heading, heardAt = 12, 2, os.clock() end
		local live = os.clock() - heardAt < STALE
		Draw(since, live)
		if not sample then Tick(since, live) end
		since = 0
	end)
end

local links: { RBXScriptConnection } = {}
local function Follow(character: Model)
	for _, link in links do link:Disconnect() end
	links = { character.ChildAdded:Connect(Update), character.ChildRemoved:Connect(Update), character:GetAttributeChangedSignal("Downed"):Connect(Update) }
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and player.Character == character then table.insert(links, (humanoid :: Humanoid).Died:Connect(Update)) end
	Update()
end
player.CharacterAdded:Connect(Follow)
if player.Character then task.spawn(Follow, player.Character) end
for _, name in COVERED do player:GetAttributeChangedSignal(name):Connect(Update) end
ScreenFlow.HudBack:Connect(Update)
HudLayout.Watch("Finder", Update)
