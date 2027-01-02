--!strict



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CameraFeel = require(Client:WaitForChild("CameraFeel"))
local LampSpots = require(Client:WaitForChild("LampSpots"))
local TuneShots = require(Client:WaitForChild("TuneShots"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))

local TuneCamera = {}

local STEP, HIDE = "TuneCamera", "TuneCameraRiders"
local MOVE, ROUND_CAR = 0.4, 0.3
local BALL = 0.5
local BACK_OUT = 4
local FOLLOW = 8
local CHECK = 0.25
local MOVED, TURNED, STILL = 1, math.cos(math.rad(5)), 2
local MOUSE, FINGER, STICK = math.rad(0.4), math.rad(0.6), math.rad(150)
local DEAD = 0.2
local LAMP_AT, LAMP_BRIGHT, LAMP_REACH = CFrame.new(-2, 2.5, 1), 0.8, 24
local SANE = 1e5

type View = {
	Car: Model, Chassis: BasePart, Panel: GuiObject,
	Floor: BasePart, Low: Vector3, High: Vector3,
	Shape: TuneShots.Shape, Window: TuneShots.Window,
	Key: string, Goal: TuneShots.Pose, From: TuneShots.Pose, Pose: TuneShots.Pose,
	At: number, Takes: number,
	Flat: CFrame, Solved: CFrame,
	Turn: number, Up: number,
	Room: number, Checked: number,
	Links: { RBXScriptConnection },
}
local view: View? = nil
local hidden: { [BasePart | Decal]: boolean } = {}
local lamp: Part? = nil
local held: { [InputObject]: Vector3 } = {}
local stick = Vector2.zero

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true


local function Flat(chassis: BasePart, floor: number): CFrame
	local at, look = chassis.Position, chassis.CFrame.LookVector
	return CFrame.new(at.X, floor, at.Z) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
end

local function Window(panel: GuiObject): TuneShots.Window
	local camera, inset = workspace.CurrentCamera :: Camera, GuiService:GetGuiInset()
	local left = panel.AbsolutePosition.X + inset.X
	return TuneShots.Free(camera.ViewportSize, left, left + panel.AbsoluteSize.X, inset.Y, camera.FieldOfView)
end



local function Open(from: Vector3, to: Vector3, middle: Vector3): number
	if workspace:Raycast(middle, from - middle, rays) then return 0 end
	local way = to - from
	local hit = workspace:Spherecast(from, BALL, way, rays)
	if hit then return hit.Distance / way.Magnitude end
	hit = workspace:Raycast(from, way, rays)
	return if hit then math.max(hit.Distance - BALL, 0) / way.Magnitude else 1
end
local function Middle(now: View): Vector3 return (now.Shape.Whole.Low + now.Shape.Whole.High) / 2 end

local function Solve(now: View, chassis: BasePart)
	local flat = Flat(chassis, now.Flat.Y)
	now.Solved = flat
	local middle = flat * Middle(now)
	now.Goal = TuneShots.For(now.Key, now.Shape, now.Window, function(from, to)
		local a, b = flat * from, flat * to
		return Open(a, b, middle), TuneShots.Inside(now.Floor.CFrame:PointToObjectSpace(a), now.Floor.CFrame:PointToObjectSpace(b), now.Low, now.High)
	end, now.Pose.Turn)
end


local function Blocked(now: View, pose: TuneShots.Pose): boolean
	return TuneShots.InCar(pose, Open(now.Flat * pose.Focus, now.Flat * TuneShots.Place(pose).Position, now.Flat * Middle(now)), now.Shape.Whole)
end

local function SetOff(now: View)
	now.From, now.At = now.Pose, os.clock()
	now.Turn, now.Up = 0, 0
	local round = math.abs(math.atan2(math.sin(now.Goal.Turn - now.From.Turn), math.cos(now.Goal.Turn - now.From.Turn)))
	now.Takes = if GuiService.ReducedMotionEnabled then 0 else MOVE + ROUND_CAR * round / math.pi
	for part = 0.2, 0.8, 0.2 do
		if Blocked(now, TuneShots.Keep(TuneShots.Between(now.From, now.Goal, part), now.Shape.Whole)) then now.Takes = 0 end
	end
end


local function Riders(car: Model)
	local now: { [BasePart | Decal]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or not humanoid.SeatPart or not humanoid.SeatPart:IsDescendantOf(car) then continue end
		for _, part in (player.Character :: Model):GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then now[part] = true end
		end
	end
	for part in hidden do
		if not now[part] then part.LocalTransparencyModifier = 0 end
	end
	hidden = now
end


local function Through(out: { Instance })
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(out, player.Character) end
	end
	rays.FilterDescendantsInstances = out
end

local function Check(now: View)
	now.Checked = os.clock()
	Through({ now.Car })
	if now.Shape.Bike then Riders(now.Car) end
end

local function Moved(now: View): boolean
	local window, was = Window(now.Panel), now.Window
	if math.abs(window.Left - was.Left) + math.abs(window.Right - was.Right) + math.abs(window.Bottom - was.Bottom) + math.abs(window.Top - was.Top) > 0.02 then return true end
	if now.Chassis.AssemblyLinearVelocity.Magnitude > STILL then return false end
	local flat = Flat(now.Chassis, now.Flat.Y)
	return (flat.Position - now.Solved.Position).Magnitude > MOVED or flat.LookVector:Dot(now.Solved.LookVector) < TURNED
end


local function Posed(now: View, turn: number, up: number): (TuneShots.Pose, number)
	local share = if now.Takes > 0 then math.min((os.clock() - now.At) / now.Takes, 1) else 1
	local pose = TuneShots.Between(now.From, now.Goal, share * share * (3 - 2 * share))
	pose.Turn += turn
	pose.Up += up
	return TuneShots.Keep(pose, now.Shape.Whole), pose.Up
end


local function LookRound(now: View, turn: number, up: number)
	local function Fits(a: number, b: number): boolean
		return not Blocked(now, (Posed(now, a, b)))
	end
	up *= UserSettings():GetService("UserGameSettings"):GetCameraYInvertValue()
	local stuck = not Fits(now.Turn, now.Up)
	if stuck or Fits(now.Turn + turn, now.Up) then now.Turn += turn end
	if stuck or Fits(now.Turn, now.Up + up) then now.Up += up end
end

local function Step(dt: number)
	local now = view
	if not now or not now.Chassis.Parent then return end
	if not (now.Chassis.Position.Magnitude < SANE) then return end
	if os.clock() - now.Checked > CHECK then
		Check(now)
		if Moved(now) then
			now.Window = Window(now.Panel)
			Solve(now, now.Chassis)
			SetOff(now)
		end
	end
	now.Flat = now.Flat:Lerp(Flat(now.Chassis, now.Flat.Y), 1 - math.exp(-FOLLOW * dt))
	if stick.Magnitude > DEAD then LookRound(now, stick.X * STICK * dt, -stick.Y * STICK * dt) end

	local pose, up = Posed(now, now.Turn, now.Up)
	now.Pose = pose
	if now.Up ~= 0 then now.Up += pose.Up - up end

	if ScreenFlow.Held() or Players.LocalPlayer:GetAttribute("Captive") then return end

	local place, focus = now.Flat * TuneShots.Place(now.Pose), now.Flat * now.Pose.Focus
	local open = Open(focus, place.Position, now.Flat * Middle(now))
	now.Room = if open < now.Room then open else now.Room + (open - now.Room) * (1 - math.exp(-BACK_OUT * dt))
	local camera = workspace.CurrentCamera :: Camera
	camera.CFrame = place.Rotation + focus:Lerp(place.Position, now.Room)
	camera.Focus = CFrame.new(focus)
	if lamp then lamp.CFrame = camera.CFrame * LAMP_AT end
end

local function Hide()
	for part in hidden do part.LocalTransparencyModifier = 1 end
end

local function Listen(now: View)
	local function On(signal: any, call: (...any) -> ())
		local link: RBXScriptConnection = signal:Connect(call)
		table.insert(now.Links, link)
	end
	local mouse, touch = Enum.UserInputType.MouseMovement, Enum.UserInputType.Touch
	On(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		local kind = input.UserInputType
		if not processed and (kind == touch or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2) then held[input] = input.Position end
	end)
	On(UserInputService.InputChanged, function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.new(input.Position.X, input.Position.Y)
		elseif input.UserInputType == touch and held[input] then
			local by = input.Position - held[input]
			held[input] = input.Position
			LookRound(now, by.X * FINGER, by.Y * FINGER)
		elseif input.UserInputType == mouse then
			for button, was in held do
				if button.UserInputType == touch then continue end

				local by = if UserInputService.MouseBehavior == Enum.MouseBehavior.Default then input.Position - was else input.Delta
				held[button] = input.Position
				LookRound(now, by.X * MOUSE, by.Y * MOUSE)
				break
			end
		end
	end)
	On(UserInputService.InputEnded, function(input: InputObject)
		held[input] = nil
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then stick = Vector2.zero end
	end)
	On(UserInputService.WindowFocusReleased, function() table.clear(held) end)
end

function TuneCamera.Close()
	local now = view
	if not now then return end
	view = nil
	RunService:UnbindFromRenderStep(STEP)
	RunService:UnbindFromRenderStep(HIDE)
	for _, link in now.Links do link:Disconnect() end
	table.clear(held)
	stick = Vector2.zero
	for part in hidden do part.LocalTransparencyModifier = 0 end
	table.clear(hidden)
	CameraFeel.Posed = false
	if lamp then lamp:Destroy() end
	lamp = nil
end

local function Lamp(): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.Transparency, part.Anchored, part.CastShadow = "TuneLamp", Vector3.one * 0.2, 1, true, false
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	local light = Instance.new("PointLight")
	light.Brightness, light.Range, light.Shadows, light.Color, light.Parent = LAMP_BRIGHT, LAMP_REACH, false, Color3.fromRGB(255, 247, 235), part
	part.CFrame = (workspace.CurrentCamera :: Camera).CFrame
	part.Parent = workspace.CurrentCamera
	return part
end


function TuneCamera.Open(car: Model, panel: GuiObject, pad: Vector3)
	TuneCamera.Close()
	local chassis = car:FindFirstChild("Chassis", true)
	if VRService.VREnabled or not chassis or not chassis:IsA("BasePart") then return end
	Through({ (workspace :: any).Organised.Other.CarDealership["Spawned Cars"] })
	local ground = workspace:Raycast(pad + Vector3.yAxis * 3, Vector3.yAxis * -10, rays)
	local roof = workspace:Raycast(pad + Vector3.yAxis * 3, Vector3.yAxis * 60, rays)
	if not ground or not roof then return end
	local floor = ground.Instance :: BasePart
	local half = floor.Size / 2

	local flat = Flat(chassis, ground.Position.Y)
	local spots = LampSpots[(car:GetAttribute("SaveId") or car.Name) :: string]
	local shape = TuneShots.Measure(car, chassis, flat, spots and spots.Head)
	local start = TuneShots.Read(flat:ToObjectSpace((workspace.CurrentCamera :: Camera).CFrame), (shape.Whole.Low + shape.Whole.High) / 2)
	local now: View = {
		Car = car, Chassis = chassis, Panel = panel,
		Floor = floor, Low = Vector3.new(-half.X, half.Y, -half.Z), High = Vector3.new(half.X, half.Y + roof.Position.Y - ground.Position.Y, half.Z),
		Shape = shape, Window = Window(panel),
		Key = "Whole", Goal = start, From = start, Pose = start,
		At = 0, Takes = 0, Flat = flat, Solved = flat, Turn = 0, Up = 0, Room = 1, Checked = 0, Links = {},
	}
	view = now
	CameraFeel.Posed = true
	lamp = Lamp()
	Check(now)
	Solve(now, chassis)
	SetOff(now)
	Listen(now)
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, Step)
	if shape.Bike then RunService:BindToRenderStep(HIDE, Enum.RenderPriority.Last.Value + 1, Hide) end
end


function TuneCamera.Look(key: string)
	local now = view
	if not now or not now.Chassis.Parent then return end
	if key ~= now.Key then
		now.Key = key
		Solve(now, now.Chassis)
	elseif now.Turn == 0 and now.Up == 0 then
		return
	end
	SetOff(now)
end

return TuneCamera
