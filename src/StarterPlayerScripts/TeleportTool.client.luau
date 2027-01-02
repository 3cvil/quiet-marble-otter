




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local WarningText = require(ReplicatedStorage:WaitForChild("WarningText"))

local RequestRF = ReplicatedStorage:WaitForChild("AdminRemotes"):WaitForChild("AdminRequest")
local player = Players.LocalPlayer
local STEP = "TeleportTool"
local RANGE = 2000

local SCALE, HOME = 0.1, Vector3.new(0, 9000, 0)
local TILT, FOV = math.rad(62), 40
local PAD_SPEED = 900

local MapWorld
local model: Model?
local tool: Tool?
local looking = false
local fovWas = 70
local pick: Vector3? = nil
local cursor = Vector2.zero

local ring = Instance.new("Part")
ring.Name = "TeleportMarker"
ring.Shape = Enum.PartType.Cylinder
ring.Material = Enum.Material.Neon
ring.Color = Color3.fromRGB(90, 200, 255)
ring.Transparency = 0.45
ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
local beam = ring:Clone()
beam.Name = "TeleportBeam"

local gui = Instance.new("ScreenGui")
gui.Name = "TeleportTool"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = UIStyle.TextButton("", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150),
	Size = UDim2.fromOffset(110, 36), Parent = gui }, true)
UIStyle.Outline(button)

local function MapMode(): boolean
	return PlayerSettings.Get("TeleportMap") == 1
end

local function ShowMode()
	button.Text = (if MapMode() then "Map" else "Aim") .. (if UIStyle.Touch() then "" else " (R)")
end



local function BuildModel(): Model
	MapWorld = MapWorld or require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapWorld"))
	local size: Vector2 = MapWorld.Size
	local built = Instance.new("Model")
	built.Name = "TeleportMap"
	local function Plate(name: string, width: number, height: number, y: number, color: Color3): Part
		local plate = Instance.new("Part")
		plate.Name = name
		plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.CastShadow = true, false, false, false, false
		plate.Color = color
		plate.Material = Enum.Material.SmoothPlastic
		plate.Size = Vector3.new(width, height, 1)

		plate.CFrame = CFrame.fromMatrix(HOME + Vector3.new(0, y, 0), Vector3.xAxis, Vector3.zAxis, -Vector3.yAxis)
		plate.Parent = built
		return plate
	end
	Plate("Back", 2000, 2000, -3, MapWorld.Colors.Void)
	local picture = Plate("Picture", size.X * SCALE, size.Y * SCALE, -0.5, MapWorld.Colors.Void)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = size
	surface.LightInfluence = 0
	surface.Brightness = 2
	surface.ClipsDescendants = true
	surface.Parent = picture
	local photo = MapWorld.Photo
	local shift = photo.Origin - MapWorld.Min
	for _, t in photo.Tiles do
		local tile = Instance.new("ImageLabel")
		tile.BackgroundTransparency = 1
		tile.Image = t[1]
		tile.Rotation = 180
		tile.Position = UDim2.fromOffset(size.X - (shift.X + t[2] + t[4]), size.Y - (shift.Y + t[3] + t[5]))
		tile.Size = UDim2.fromOffset(t[4], t[5])
		tile.Parent = surface
	end
	return built
end


local function MapCamera(camera: Camera): CFrame
	local look = Vector3.new(0, -math.sin(TILT), math.cos(TILT))
	local up = math.tan(math.rad(FOV / 2)) * 0.9
	local across = up * camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local half = MapWorld.Size * SCALE / 2
	local away = 0
	local frame = CFrame.lookAt(HOME, HOME + look)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local corner = frame:PointToObjectSpace(HOME + Vector3.new(half.X * x, 0, half.Y * z))
			away = math.max(away, corner.Z + math.abs(corner.Y) / up, corner.Z + math.abs(corner.X) / across)
		end
	end
	return frame - look * away
end

local function Look(on: boolean)
	if looking == on then return end
	looking = on
	pick = nil
	local camera = workspace.CurrentCamera
	if on then
		model = model or BuildModel();
		(model :: Model).Parent = camera
		fovWas = camera.FieldOfView
		cursor = camera.ViewportSize / 2
	else
		if model then model.Parent = nil end
		camera.FieldOfView = fovWas
		if camera.CameraType == Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Custom end
	end
end



local function Pointer(camera: Camera, dt: number): Vector2
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return UserInputService:GetMouseLocation() end
	if not looking then return camera.ViewportSize / 2 end
	for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.15 then
			cursor += Vector2.new(input.Position.X, -input.Position.Y) * PAD_SPEED * dt
			cursor = Vector2.new(math.clamp(cursor.X, 0, camera.ViewportSize.X), math.clamp(cursor.Y, 0, camera.ViewportSize.Y))
		end
	end
	return cursor
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function Mark(at: Vector3?, normal: Vector3, radius: number, height: number)
	ring.Parent = if at then workspace.CurrentCamera else nil
	beam.Parent = ring.Parent
	if not at then return end
	local flat = CFrame.lookAt(at, at + normal, if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.rad(90), 0)
	ring.Size = Vector3.new(radius * 0.08, radius * 2, radius * 2)
	ring.CFrame = flat
	beam.Size = Vector3.new(height, radius * 0.16, radius * 0.16)
	beam.CFrame = CFrame.new(at + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
end

local function Step(dt: number)
	local camera = workspace.CurrentCamera
	if looking then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = FOV
		camera.CFrame = MapCamera(camera)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	local at = Pointer(camera, dt)
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	if looking then
		local distance = (HOME.Y - ray.Origin.Y) / math.min(ray.Direction.Y, -0.001)
		local on = ray.Origin + ray.Direction * distance
		local centre = (MapWorld.Min + MapWorld.Max) / 2
		local x, z = centre.X + (on.X - HOME.X) / SCALE, centre.Y + (on.Z - HOME.Z) / SCALE
		local inside = x > MapWorld.Min.X and x < MapWorld.Max.X and z > MapWorld.Min.Y and z < MapWorld.Max.Y
		pick = if inside then Vector3.new(x, 0, z) else nil
		Mark(if inside then on else nil, Vector3.yAxis, 2.2, 14)
	elseif MapMode() then
		pick = nil
		Mark(nil, Vector3.yAxis, 1, 1)
	else
		params.FilterDescendantsInstances = { player.Character :: any, camera }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * RANGE, params)
		pick = if hit then hit.Position else nil
		Mark(pick, if hit then hit.Normal else Vector3.yAxis, 2, 5)
	end
end



local function Switch()
	if not tool then return end
	PlayerSettings.Set("TeleportMap", if MapMode() then 0 else 1)
	ShowMode()
	Look(MapMode())
end
button.Activated:Connect(Switch)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not tool then return end
	if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonX then Switch() end
end)

local busy = false
local function Go()
	if busy or not tool then return end
	if MapMode() and not looking then Look(true) return end
	local to, fromMap = pick, looking
	if not to then return end
	busy = true
	local ok, success, message = pcall(function()
		return RequestRF:InvokeServer("TeleportPoint", to, fromMap)
	end)
	busy = false
	if ok and success then
		Look(false)
	else
		WarningText.ShowOverhead(if ok then message else "That didn't work.")
	end
end

local function PutAway()
	if not tool then return end
	tool = nil
	RunService:UnbindFromRenderStep(STEP)
	Look(false)
	gui.Enabled = false
	ring.Parent, beam.Parent = nil, nil
end

local function TakeOut(held: Tool)
	tool = held
	ShowMode()
	gui.Enabled = true
	Look(MapMode())
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value - 1, Step)
end

local known = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local function Watch(item: Instance)
	if not item:IsA("Tool") or item.Name ~= "Teleport" then return end
	local old = item:FindFirstChildOfClass("LocalScript")
	if old then old.Enabled = false end
	if not known[item] then
		known[item] = true
		item.Activated:Connect(Go)
	end
	TakeOut(item)
end
local function Character(character: Model)
	PutAway()
	character.ChildAdded:Connect(Watch)
	character.ChildRemoved:Connect(function(item) if item == tool then PutAway() end end)
	for _, item in character:GetChildren() do Watch(item) end
end
player.CharacterAdded:Connect(Character)
if player.Character then Character(player.Character) end
