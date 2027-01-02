
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Make = require(ReplicatedStorage:WaitForChild("UIStyle")).Make

local HISS = "rbxassetid://85775672653646"
local NEAR = 60
local WIDE, HIGH = 128, 74
local SHEETS = 4
local FLICKER, CALM = 1 / 14, 1 / 4
local PIXELS = 50
local SPEED = 34
local BARS = { { 235, 235, 235 }, { 220, 208, 62 }, { 70, 200, 206 }, { 72, 190, 74 }, { 196, 74, 190 }, { 200, 58, 48 }, { 52, 70, 196 } }
local LOGO = { Color3.fromRGB(240, 100, 95), Color3.fromRGB(120, 200, 110), Color3.fromRGB(110, 170, 240), Color3.fromRGB(232, 192, 92), Color3.fromRGB(210, 130, 230) }

local player = Players.LocalPlayer



local sheets: { EditableImage } = {}
local made = false
local function MakeSheets()
	if made then return end
	made = true
	for _ = 1, SHEETS do
		local ok, image = pcall(function() return AssetService:CreateEditableImage({ Size = Vector2.new(WIDE, HIGH) }) end)
		if not ok or not image then return end
		local dots = buffer.create(WIDE * HIGH * 4)
		for i = 0, WIDE * HIGH - 1 do
			local shade = math.floor(math.random() ^ 1.5 * 225) + 15
			buffer.writeu32(dots, i * 4, shade + shade * 256 + math.min(shade + 8, 255) * 65536 + 4278190080)
		end
		image:WritePixelsBuffer(Vector2.zero, image.Size, dots)
		table.insert(sheets, image)
		task.wait()
	end
end



type TV = { Screen: BasePart, Gui: SurfaceGui, Static: ImageLabel, Bar: Frame, Card: Frame, Room: Frame, Logo: TextLabel, Sound: Sound, Light: Light?,
	Shown: number, Next: number, Sheet: number, At: Vector2, Way: Vector2, Tint: number }
local sets: { [BasePart]: TV } = {}

local function Add(screen: BasePart): TV
	local gui = Make("SurfaceGui", { Name = "HouseTV", Adornee = screen, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = PIXELS,
		LightInfluence = 0, Brightness = 1.4, MaxDistance = NEAR, ClipsDescendants = true, ResetOnSpawn = false, Active = false, Parent = player:WaitForChild("PlayerGui") })
	local static = Make("ImageLabel", { BackgroundColor3 = Color3.fromRGB(110, 110, 116), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ResampleMode = Enum.ResamplerMode.Pixelated, Parent = gui })
	local bar = Make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.16), Parent = static })
	local card = Make("Frame", { BackgroundColor3 = Color3.fromRGB(16, 16, 20), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	for i, c in BARS do
		Make("Frame", { BackgroundColor3 = Color3.fromRGB(c[1], c[2], c[3]), BorderSizePixel = 0, Position = UDim2.fromScale((i - 1) / #BARS, 0), Size = UDim2.new(1 / #BARS, 1, 0.76, 0), Parent = card })
	end
	Make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.78), Size = UDim2.fromScale(1, 0.2), FontFace = Font.fromEnum(Enum.Font.BuilderSansBold),
		Text = "NO SIGNAL", TextColor3 = Color3.fromRGB(236, 236, 236), TextSize = 26, Parent = card })
	local room = Make("Frame", { BackgroundColor3 = Color3.fromRGB(8, 8, 12), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	local logo = Make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(112, 44), FontFace = Font.fromEnum(Enum.Font.BuilderSansExtraBold),
		Text = "BRIMSDON\nTV", TextSize = 22, LineHeight = 0.85, TextColor3 = LOGO[1], Parent = room })
	local tv: TV = { Screen = screen, Gui = gui, Static = static, Bar = bar, Card = card, Room = room, Logo = logo, Light = screen:FindFirstChildOfClass("SurfaceLight"),
		Sound = Make("Sound", { Name = "Hiss", SoundId = HISS, Looped = true, Volume = 0.1, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 4, RollOffMaxDistance = 32, Parent = screen }),
		Shown = -1, Next = 0, Sheet = 1, At = Vector2.new(30, 40), Way = Vector2.new(1, 0.8), Tint = 1 }
	sets[screen] = tv
	return tv
end

local function Show(tv: TV, channel: number)
	tv.Shown = channel
	tv.Gui.Enabled = channel > 0
	tv.Static.Visible, tv.Card.Visible, tv.Room.Visible = channel == 1, channel == 2, channel == 3
	if channel == 1 then
		task.spawn(MakeSheets)
		tv.Sound:Play()
	else
		tv.Sound:Stop()
	end
	if tv.Light then
		tv.Light.Enabled, tv.Light.Range, tv.Light.Brightness = channel > 0, 12, if channel == 3 then 0.3 else 0.8
		tv.Light.Color = Color3.fromRGB(190, 205, 235)
	end
end

local function Draw(tv: TV, now: number, dt: number)
	if tv.Shown == 1 then
		if now < tv.Next then return end
		tv.Next = now + if GuiService.ReducedMotionEnabled then CALM else FLICKER
		if #sheets > 0 then
			tv.Sheet = tv.Sheet % #sheets + 1
			tv.Static.ImageContent = Content.fromObject(sheets[tv.Sheet])
		end
		tv.Bar.Position = UDim2.fromScale(0, (now * 0.22) % 1.2 - 0.18)
		if tv.Light then tv.Light.Brightness = 0.65 + 0.25 * math.random() end
	elseif tv.Shown == 3 then
		local room, size = tv.Room.AbsoluteSize, tv.Logo.AbsoluteSize
		local most = room - size
		local at, way = tv.At + tv.Way * SPEED * dt, tv.Way
		if at.X <= 0 or at.X >= most.X then way = Vector2.new(if at.X <= 0 then 1 else -1, way.Y) end
		if at.Y <= 0 or at.Y >= most.Y then way = Vector2.new(way.X, if at.Y <= 0 then 0.8 else -0.8) end
		if way ~= tv.Way then
			tv.Tint = tv.Tint % #LOGO + 1
			tv.Logo.TextColor3 = LOGO[tv.Tint]
		end
		tv.At, tv.Way = Vector2.new(math.clamp(at.X, 0, math.max(most.X, 0)), math.clamp(at.Y, 0, math.max(most.Y, 0))), way
		tv.Logo.Position = UDim2.fromOffset(tv.At.X, tv.At.Y)
	end
end



local function Remove(screen: Instance)
	local tv = sets[screen :: BasePart]
	if not tv then return end
	sets[screen :: BasePart] = nil
	tv.Gui:Destroy()
	tv.Sound:Destroy()
end
CollectionService:GetInstanceRemovedSignal("HouseTV"):Connect(Remove)

local looked = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	if now - looked > 0.5 then
		looked = now
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, screen in CollectionService:GetTagged("HouseTV") do
			local near = (screen.Position - eye).Magnitude < NEAR
			local tv = sets[screen]
			if near and not tv then tv = Add(screen) elseif tv and not near then Remove(screen) tv = nil end
			local channel = screen:GetAttribute("Channel") or 0
			if tv and tv.Shown ~= channel then Show(tv, channel) end
		end
	end
	for _, tv in sets do Draw(tv, now, dt) end
end)
CollectionService:GetInstanceAddedSignal("HouseTV"):Connect(function() looked = 0 end)
