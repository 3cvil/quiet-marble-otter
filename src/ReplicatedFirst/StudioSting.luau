



local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local TextService = game:GetService("TextService")

local StudioSting = {}

local V, C = Vector3.new, Color3.fromRGB

local PARTS = {
	{ "BottomGun", 3261531136, V(0.02187, 0.02187, 0.02187), V(0, -0.3687, -0.07507), V(0, 0, 0), C(39, 39, 40) },
	{ "Fire Mechanism", 3261638288, V(0.02187, 0.02187, 0.02187), V(0, -0.1062, -0.1312), V(90, 180, 0), C(46, 46, 47) },
	{ "Magazine Holder", 3261561094, V(0.01562, 0.01562, 0.01562), V(0, -0.5628, -0.4504), V(90, 0, 0), C(55, 55, 56) },
	{ "Magazine Release", 3261555659, V(0.01562, 0.01562, 0.01562), V(0.006256, -0.3064, -0.213), V(-90, -180, 0), C(55, 55, 56) },
	{ "Safety Mechanism", 3261534614, V(0.00875, 0.00875, 0.00875), V(0.02499, -0.1001, -0.04394), V(0, 0, 0), C(46, 46, 47) },
	{ "Spring", 3261789073, V(0.02187, 0.02187, 0.02187), V(0, -0.119, 0.2185), V(90, 0, 0), C(115, 115, 117) },
	{ "Magazine", 3581845700, V(0.02243, 0.01562, 0.01438), V(0, -0.5329, -0.4268), V(-8.571, -180, -90), C(55, 55, 56) },
	{ "Trigger", 3581721365, V(0.01438, 0.01438, 0.01438), V(0.03124, -0.2124, -0.238), V(90, 0, 0), C(46, 46, 47) },
	{ "Slide", 3581611459, V(0.02187, 0.02187, 0.02187), V(0, 0, 0), V(0, 0, 0), C(46, 46, 47) },
}
local MUZZLE = V(0, -0.025, 0.62)
local SHOT = { Id = "rbxassetid://97656425071202", To = 0.55 }
local FLASH = "rbxassetid://128864166444780"
local HOLE = "rbxassetid://11543553259"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local WORD_FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local RED = C(196, 30, 34)

local function New(class, props)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	instance.Parent = props.Parent
	return instance
end
local function Tween(object, seconds, goal, style, direction)
	local tween = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end


function StudioSting.Preload()
	local list = { New("Sound", { SoundId = SHOT.Id }), New("ImageLabel", { Image = FLASH }), New("ImageLabel", { Image = HOLE }) }
	for _, info in PARTS do
		table.insert(list, New("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://" .. info[2] }))
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end


function StudioSting.Play(parent: GuiObject)
	local still = GuiService.ReducedMotionEnabled
	local root = New("Frame", { Name = "StudioSting", BackgroundColor3 = C(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = parent })
	local stage = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1000, 360), Parent = root })
	local scale = New("UIScale", { Parent = stage })
	local function Fit()
		local size = root.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 520), 0.35, 1.4)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
	Fit()


	local view = New("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(360, 360), Position = UDim2.fromOffset(0, 0),
		Ambient = C(70, 72, 80), LightColor = C(255, 240, 225), LightDirection = V(0.4, -1, 0.6), ImageTransparency = 1, Parent = stage })
	local world = New("WorldModel", { Parent = view })
	local gunRoot = CFrame.new(0, 0, 0)
	local slide
	local parts = {}
	for _, info in PARTS do
		local part = New("Part", { Name = info[1], Anchored = true, CanCollide = false, Size = V(0.2, 0.2, 0.2), Color = info[6], Material = Enum.Material.Metal, Parent = world })
		New("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://" .. info[2], Scale = info[3], Parent = part })
		local r = info[5]
		parts[part] = CFrame.new(info[4]) * CFrame.fromOrientation(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
		if info[1] == "Slide" then slide = part end
	end
	local camera = New("Camera", { FieldOfView = 20, Parent = view })
	view.CurrentCamera = camera
	camera.CFrame = CFrame.lookAt(V(-4.8, -0.3, 0.05), V(0, -0.42, 0.05))
	local kick, slideBack, lift = 0, 0, 0
	local function Pose()
		local base = gunRoot * CFrame.new(0, lift, 0) * CFrame.Angles(-math.rad(kick), 0, 0)
		for part, offset in parts do
			part.CFrame = if part == slide then base * CFrame.new(0, 0, -slideBack) * offset else base * offset
		end
	end
	Pose()

	local function MuzzleOnStage(): Vector2
		local p = camera.CFrame:PointToObjectSpace(gunRoot * MUZZLE)
		local t = math.tan(math.rad(camera.FieldOfView) / 2)
		return Vector2.new(view.Position.X.Offset + 180 + (p.X / -p.Z) / t * 180, view.Position.Y.Offset + 180 - (p.Y / -p.Z) / t * 180)
	end



	local function Width(letter: string, size: number): number
		local params = Instance.new("GetTextBoundsParams")
		params.Text, params.Font, params.Size = letter, WORD_FONT, size
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
		return if ok then math.ceil(bounds.X) else math.floor(size * 0.55)
	end
	local function Word(text: string, size: number, spacing: number, colour: Color3, y: number, holes: boolean)
		local row = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(390, y), Size = UDim2.fromOffset(600, size), Parent = stage })
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, spacing), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row })
		local letters = {}
		for i = 1, #text do
			local width = Width(text:sub(i, i), size)
			local holder = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(width, size), LayoutOrder = i, Parent = row })
			local label = New("TextLabel", { BackgroundTransparency = 1, Text = text:sub(i, i), FontFace = WORD_FONT, TextSize = size, TextColor3 = colour,
				TextTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = holder })
			local grow = New("UIScale", { Scale = 1.6, Parent = label })
			table.insert(letters, { label = label, grow = grow, colour = colour, holder = holder, holes = holes, size = size })
		end
		return letters
	end
	local top = Word("STUDIO", 96, 6, C(255, 255, 255), 96, true)
	local bottom = Word("STUDIOS", 38, 20, RED, 196, false)

	local sounds = {}
	for i = 1, 4 do
		sounds[i] = New("Sound", { SoundId = SHOT.Id, Volume = 0.55, PlaybackRegionsEnabled = true, PlaybackRegion = NumberRange.new(0, SHOT.To), Parent = SoundService })
	end
	local nextSound = 1
	local random = Random.new()

	local function Fire(letter)
		local sound = sounds[nextSound]
		nextSound = nextSound % #sounds + 1
		sound.PlaybackSpeed = random:NextNumber(0.96, 1.04)
		sound.TimePosition = 0
		sound:Play()

		task.spawn(function()
			kick, slideBack = kick + 3.2, 0.13
			Pose()
			task.wait(0.03)
			slideBack = 0
			Pose()
			for _ = 1, 4 do
				task.wait()
				kick *= 0.6
				Pose()
			end
		end)

		local at = MuzzleOnStage()
		local clip = New("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(0.15, 0.5), Position = UDim2.fromOffset(at.X, at.Y),
			Size = UDim2.fromOffset(110, 70), ZIndex = 4, Parent = stage })
		local quad = random:NextInteger(0, 3)
		New("ImageLabel", { BackgroundTransparency = 1, Image = FLASH, Size = UDim2.fromScale(2, 2),
			Position = UDim2.fromScale(-(quad % 2), -math.floor(quad / 2)), ZIndex = 4, Parent = clip })
		task.delay(0.045, function() clip:Destroy() end)
		if not still then
			stage.Position = UDim2.new(0.5, random:NextInteger(-5, 5), 0.5, random:NextInteger(-4, 4))
			task.delay(0.04, function() stage.Position = UDim2.fromScale(0.5, 0.5) end)
		end

		if letter then
			local label = letter.label
			label.TextColor3 = C(255, 196, 120)
			label.TextTransparency = 0
			Tween(letter.grow, 0.14, { Scale = 1 }, Enum.EasingStyle.Back)
			Tween(label, 0.5, { TextColor3 = letter.colour })
			local size = letter.size
			if letter.holes then New("ImageLabel", { BackgroundTransparency = 1, Image = HOLE, ImageTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(random:NextNumber(0.3, 0.7), 0, random:NextNumber(0.35, 0.65), 0), Size = UDim2.fromOffset(size * 0.3, size * 0.3),
				Rotation = random:NextInteger(0, 359), ZIndex = 4, Parent = letter.holder }) end
		end
	end


	local loaded = false
	task.spawn(function()
		local list = { sounds[1] }
		for part in parts do table.insert(list, part:FindFirstChildOfClass("SpecialMesh")) end
		table.insert(list, New("ImageLabel", { Image = FLASH }))
		table.insert(list, New("ImageLabel", { Image = HOLE }))
		pcall(function() ContentProvider:PreloadAsync(list) end)
		loaded = true
	end)
	local waitUntil = os.clock() + 3
	while not loaded and os.clock() < waitUntil do task.wait() end


	view.Position = UDim2.fromOffset(-60, 50)
	Tween(view, 0.5, { ImageTransparency = 0, Position = UDim2.fromOffset(0, 40) }, Enum.EasingStyle.Quart)
	task.wait(0.75)
	for _, letter in top do
		Fire(letter)
		task.wait(0.085)
	end
	task.wait(0.3)
	for _, letter in bottom do
		Fire(letter)
		task.wait(0.07)
	end

	task.wait(0.08)
	local at = MuzzleOnStage()
	local wisp = New("ImageLabel", { BackgroundTransparency = 1, Image = SMOKE, ImageTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(40, 40), ZIndex = 2, Parent = stage })
	Tween(wisp, 1.6, { Position = UDim2.fromOffset(at.X - 10, at.Y - 90), Size = UDim2.fromOffset(110, 140), ImageTransparency = 1 }, Enum.EasingStyle.Sine)
	Tween(view, 1.4, { Position = UDim2.fromOffset(-20, 64) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	task.wait(1.5)


	local fade = 0.5
	for _, object in stage:GetDescendants() do
		if object:IsA("TextLabel") then Tween(object, fade, { TextTransparency = 1 })
		elseif object:IsA("ImageLabel") or object:IsA("ViewportFrame") then Tween(object, fade, { ImageTransparency = 1 }) end
	end
	task.wait(fade)
	for _, sound in sounds do sound:Destroy() end
end

return StudioSting
