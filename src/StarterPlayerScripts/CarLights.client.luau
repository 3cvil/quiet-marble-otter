









local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local CarExhaust = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarExhaust"))
local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local CarLamps = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarLamps"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local LampGlow = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("LampGlow"))
local LampSpots = require(ReplicatedStorage.Client:WaitForChild("LampSpots"))
local GameInputs = require(script.Parent:WaitForChild("GameInputs"))

local SpawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")
local pedalRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarPedal")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local LIGHT_RANGE = 450
local GLOW_RANGE = 320
local LOOK_AGAIN = 1
local POP_RANGE = 220
local IDLE_EVERY = 0.5


local PIPE_TIPS: { [string]: Vector3 } = {
	["Hondo Blade RR"] = Vector3.new(0.45, -0.79, 1.73),
	["Kova 450 MX"] = Vector3.new(0.65, -0.1, 1.28),
	["Ashby Roadster"] = Vector3.new(0.46, -2.06, 1.55),
	["Vento 125"] = Vector3.new(0.45, -1.76, 2.2),
	["Vexus Lightning"] = Vector3.new(4.74, -0.34, 8.92),
	["Edan Classic"] = Vector3.new(-0.58, -0.58, 10.52),
	["Haulmark Pickup"] = Vector3.new(-0.5, -1.52, 14),
	["Dubstepper"] = Vector3.new(-0.5, -1.52, 14),
	["Brute Bastion"] = Vector3.new(0.6, -1.9, 10.8),
}
local GLOW_RED = Color3.fromRGB(255, 60, 45)
local BRAKE_RED = Color3.fromRGB(255, 26, 26)
local RUNNING_RED = Color3.fromRGB(130, 10, 12)
local BROKEN = Color3.fromRGB(24, 24, 26)
local DARK_RED = Color3.fromRGB(70, 14, 14)
local HEAD_ON = Color3.fromRGB(255, 246, 225)
local REVERSE_WHITE = Color3.fromRGB(245, 245, 255)
local AMBER = Color3.fromRGB(255, 140, 20)
local TAIL_GLOW = { Off = 0, Run = 0.35, Murk = 0.7, Brake = 1 }


local BEAMS = {
	Low = { Angle = 66, Range = 48, Brightness = 3, Down = 0.13 },
	Main = { Angle = 46, Range = 60, Brightness = 5.5, Down = 0.04 },
	Murk = { Angle = 100, Range = 34, Brightness = 3, Down = 0.2 },
}
local TURN_OUT = 0.35

type CarState = {
	car: Model,
	seat: Seat?,
	chassis: BasePart?,
	head: { BasePart },
	tail: { BasePart },
	reverse: { BasePart },
	beams: { SpotLight },
	headGlow: { LampGlow.Lamp },
	brakeGlow: { LampGlow.Lamp },
	turnGlow: { Left: { LampGlow.Lamp }, Right: { LampGlow.Lamp } },
	backGlow: { LampGlow.Lamp },
	aims: { Attachment },
	beamKind: string?,
	early: number,
	turnAt: number,
	turning: boolean,
	main: boolean,
	clearAt: number,
	emptyAt: number?,
	driven: boolean,
	locked: boolean?,
	flashAt: number,
	flashes: number,
	tailLight: { PointLight },
	reverseLight: { PointLight },
	exhaust: Attachment?,
	lastPedal: string?,
	look: string?,
	lookAt: number,
	brake: number,
	crackleUntil: number,
	nextCrackle: number,
	idleUntil: number,
}

local states: { [Model]: CarState } = {}
local far: { [Model]: BasePart } = {}

local function Middle(spots: { CFrame }): Vector3?
	if #spots == 0 then return nil end
	local sum = Vector3.zero
	for _, spot in spots do sum += spot.Position end
	return sum / #spots
end

local function Attach(chassis: BasePart, name: string, worldCF: CFrame): Attachment
	local at = Instance.new("Attachment")
	at.Name = name
	at.Parent = chassis
	at.WorldCFrame = worldCF
	return at
end

local function Setup(car: Model): CarState?
	local chassis = car:FindFirstChild("Chassis", true) :: BasePart?
	local seat = car:FindFirstChild("DriverSeat", true) :: Seat?
	local body = car:FindFirstChild("Model")
	if not chassis or not body then return nil end
	local s: CarState = {
		car = car, seat = seat, chassis = chassis, head = {}, tail = {}, reverse = {}, beams = {}, headGlow = {}, brakeGlow = {}, turnGlow = { Left = {}, Right = {} }, backGlow = {}, aims = {}, tailLight = {}, reverseLight = {},
		crackleUntil = 0, nextCrackle = 0, brake = 0, lookAt = 0,
		early = math.random(), turnAt = 0, turning = false, main = false, clearAt = 0, driven = false, flashAt = -math.huge, flashes = 0, idleUntil = 0,
	}
	for _, p in body:GetDescendants() do
		local kind = p:IsA("BasePart") and p:GetAttribute("CarLight")
		if kind == "Head" then table.insert(s.head, p)
		elseif kind == "Tail" then table.insert(s.tail, p)
		elseif kind == "Reverse" then table.insert(s.reverse, p) end
	end
	local heads = LampGlow.Spots((car:GetAttribute("SaveId") or car.Name), "Head", s.head, chassis.CFrame)
	local tails = LampGlow.Spots((car:GetAttribute("SaveId") or car.Name), "Tail", s.tail, chassis.CFrame)
	for _, spot in heads do table.insert(s.headGlow, LampGlow.New(chassis, spot, "Head")) end
	for _, spot in tails do table.insert(s.brakeGlow, LampGlow.New(chassis, spot, "Tail")) end
	local forward = chassis.CFrame.LookVector
	local up = chassis.CFrame.UpVector
	local right = chassis.CFrame.RightVector

	local known = LampSpots[(car:GetAttribute("SaveId") or car.Name)]
	local shine = {}
	if car:GetAttribute("Bike") or #heads == 0 then
		table.insert(shine, Middle(heads) or chassis.CFrame * (known and known.Beam or Vector3.new(0, 1.5, -7)))
	else
		for _, spot in heads do table.insert(shine, spot.Position) end
	end
	for _, from in shine do
		local pos = from + forward * 0.5
		local at = Attach(chassis, "HeadBeam", CFrame.lookAt(pos, pos + forward - up * 0.12))
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Angle, beam.Range, beam.Brightness = 62, 48, 3
		beam.Color = HEAD_ON
		beam.Shadows = false
		beam.Enabled = false
		beam.Parent = at
		table.insert(s.beams, beam)
		table.insert(s.aims, at)
	end
	local tailAt = Middle(tails) or (chassis.Position - forward * 7)
	if car:GetAttribute("Bicycle") then return s end

	for _, spots in { heads, tails } do
		for _, spot in spots do
			local x = chassis.CFrame:PointToObjectSpace(spot.Position).X
			for _, side in if math.abs(x) > 0.3 then { math.sign(x) } else { -1, 1 } do
				local out = if math.abs(x) > 0.3 then TURN_OUT else 0.55
				table.insert(if side < 0 then s.turnGlow.Left else s.turnGlow.Right, LampGlow.New(chassis, spot + right * side * out, "Turn"))
			end
		end
	end
	local backs = if #s.reverse > 0 then LampGlow.Spots("", "Tail", s.reverse, chassis.CFrame) else {}
	if #backs == 0 then
		for _, spot in tails do
			local x = chassis.CFrame:PointToObjectSpace(spot.Position).X
			table.insert(backs, spot - right * math.sign(x) * 0.6 - up * 0.15)
		end
	end
	for _, spot in backs do table.insert(s.backGlow, LampGlow.New(chassis, spot, "Reverse")) end
	for _, spot in tails do
		local lampAt = Attach(chassis, "TailLight", CFrame.new(spot.Position - forward * 0.8))
		local red = Instance.new("PointLight")
		red.Color, red.Shadows, red.Enabled = BRAKE_RED, false, false
		red.Parent = lampAt
		table.insert(s.tailLight, red)
		local white = Instance.new("PointLight")
		white.Color, white.Range, white.Brightness = REVERSE_WHITE, 9, 1
		white.Shadows, white.Enabled = false, false
		white.Parent = lampAt
		table.insert(s.reverseLight, white)
	end

	local pipe = tailAt - up * 1.4 - right * 1.6 - forward * 0.3
	local tip = PIPE_TIPS[(car:GetAttribute("SaveId") or car.Name)]
	local shell = body:FindFirstChild("Main_Shell", true)
	if tip and seat then
		pipe = seat.CFrame:PointToWorldSpace(tip)
	elseif shell and shell:IsA("BasePart") then
		local high = (pipe - shell.Position):Dot(up) + shell.Size.Y * 0.36
		if high > 0 then pipe -= up * high end
	end
	local exhaust = Attach(chassis, "ExhaustTip", CFrame.lookAt(pipe, pipe - forward))
	local flame = Instance.new("ParticleEmitter")
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.EmissionDirection = Enum.NormalId.Front
	flame.Enabled = false
	flame.Rate = 0
	flame.Lifetime = NumberRange.new(0.06, 0.14)
	flame.Speed = NumberRange.new(14, 22)
	flame.SpreadAngle = Vector2.new(8, 8)
	flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.3) })
	flame.Color = ColorSequence.new(Color3.fromRGB(120, 170, 255), Color3.fromRGB(255, 140, 30))
	flame.LightEmission = 1
	flame.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	flame.Parent = exhaust
	local flash = Instance.new("PointLight")
	flash.Color, flash.Range, flash.Brightness, flash.Shadows, flash.Enabled = Color3.fromRGB(255, 150, 60), 10, 4, false, false
	flash.Parent = exhaust
	s.exhaust = exhaust
	return s
end

local function Look(p: BasePart, on: boolean, onColor: Color3?, offColor: Color3?)
	local stock = p:GetAttribute("StockColor") or p.Color
	local material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local color = if on then onColor or stock else offColor or stock:Lerp(Color3.new(0, 0, 0), 0.55)
	if p.Material ~= material then p.Material = material end
	if p.Color ~= color then p.Color = color end
end


local function Glow(s: CarState, head: number, headColor: Color3, tail: number, eye: Vector3, air: number?, tailAir: number?)
	for _, lamp in s.headGlow do LampGlow.Set(lamp, head, headColor, eye, air) end
	for _, lamp in s.brakeGlow do LampGlow.Set(lamp, tail, GLOW_RED, eye, tailAir or 0) end
end
local function Turns(s: CarState, left: number, right: number, back: number, eye: Vector3)
	for _, lamp in s.turnGlow.Left do LampGlow.Set(lamp, left, AMBER, eye) end
	for _, lamp in s.turnGlow.Right do LampGlow.Set(lamp, right, AMBER, eye) end
	for _, lamp in s.backGlow do LampGlow.Set(lamp, back, REVERSE_WHITE, eye) end
end


local function Aim(s: CarState, kind: string)
	if s.beamKind == kind then return end
	s.beamKind = kind
	local set = BEAMS[kind]
	for i, beam in s.beams do
		beam.Angle, beam.Range, beam.Brightness = set.Angle, set.Range, set.Brightness
		s.aims[i].CFrame = CFrame.lookAlong(s.aims[i].Position, Vector3.new(0, -set.Down, -1))
	end
end



type ShowLamps = { Head: { LampGlow.Lamp }, Tail: { LampGlow.Lamp } }
local showCars: { [BasePart]: ShowLamps } = {}
CollectionService:GetInstanceRemovedSignal("ShowCarLamps"):Connect(function(chassis) showCars[chassis] = nil end)

local function ShowCars(eye: Vector3)
	for _, chassis in CollectionService:GetTagged("ShowCarLamps") do
		local lamps = showCars[chassis]
		local near = (chassis.Position - eye).Magnitude < GLOW_RANGE
		if not lamps then
			if not near then continue end
			local heads, tails = {}, {}
			for _, part in (chassis.Parent :: Instance):GetDescendants() do
				local kind = part:GetAttribute("CarLight")
				if kind == "Head" then table.insert(heads, part) elseif kind == "Tail" then table.insert(tails, part) end
			end
			if #heads + #tails == 0 then continue end
			lamps = { Head = {}, Tail = {} } :: ShowLamps
			if chassis:GetAttribute("Heads") then
				for _, spot in LampGlow.Spots(chassis.Parent:GetAttribute("SaveId") or chassis.Parent.Name, "Head", heads, chassis.CFrame) do table.insert(lamps.Head, LampGlow.New(chassis, spot, "Head")) end
			end
			for _, spot in LampGlow.Spots(chassis.Parent:GetAttribute("SaveId") or chassis.Parent.Name, "Tail", tails, chassis.CFrame) do table.insert(lamps.Tail, LampGlow.New(chassis, spot, "Tail")) end
			showCars[chassis] = lamps
		end
		for _, lamp in lamps.Head do LampGlow.Set(lamp, if near then 1 else 0, chassis:GetAttribute("HeadlightColor") or HEAD_ON, eye) end
		for _, lamp in lamps.Tail do LampGlow.Set(lamp, if near then 0.35 else 0, GLOW_RED, eye, 0) end
	end
end




local function LiftOff(s: CarState, speed: number)
	local kind = s.car:GetAttribute("Exhaust")
	if kind == "Sport" then
		if math.random() < 0.45 then
			for i = 1, math.random(1, 2) do
				task.delay((i - 1) * (0.12 + math.random() * 0.15), CarExhaust.Pop, s.exhaust, 1)
			end
		end
	elseif kind == "Straight" then
		local shots = if speed > 60 then math.random(3, 6) else math.random(2, 4)
		local t = 0.05
		for _ = 1, shots do
			task.delay(t, CarExhaust.Pop, s.exhaust, 2)
			t += 0.08 + math.random() * 0.2
		end
		if math.random() < 0.6 then task.delay(0.1, CarExhaust.Crackle, s.exhaust) end

		s.crackleUntil = os.clock() + 1.8
		s.nextCrackle = os.clock() + t + 0.3
	end
end



local sentPedal, sentAt = nil, 0
local stalk: CarLamps.Stalk, sentTurn, turnSentAt = { Way = nil, Held = 0, Straight = 0 }, nil, 0
local at: any = {}
local function DriverPedal(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "DriverSeat" or not seat:IsDescendantOf(SpawnedCars) then
		sentPedal, sentTurn = nil, nil
		stalk.Way, stalk.Held, stalk.Straight = nil, 0, 0
		return
	end
	if at.Seat ~= seat then
		local car = seat
		while car.Parent ~= SpawnedCars do car = car.Parent :: any end
		local inputs, chassis = car:FindFirstChild("Inputs", true), car:FindFirstChild("Chassis", true)
		if not inputs or not chassis then return end
		at = { Seat = seat, Car = car, Inputs = inputs, Chassis = chassis }
	end
	local car, inputs, chassis = at.Car, at.Inputs, at.Chassis
	local throttle = inputs:GetAttribute("throttleInput") or 0
	local handbrake = inputs:GetAttribute("handBrakeInput")
	local forward = -chassis.CFrame:VectorToObjectSpace(chassis.AssemblyLinearVelocity).Z
	local state
	if handbrake then
		state = "Brake"
	elseif throttle > 0.1 then
		state = if forward < -2 then "Brake" else "Gas"
	elseif throttle < -0.1 then
		state = if forward > 2 then "Brake" else "Reverse"
	else
		state = "Lift"
	end
	if state ~= sentPedal and os.clock() - sentAt > 0.08 then
		sentPedal, sentAt = state, os.clock()
		car:SetAttribute("Pedal", state)
		pedalRE:FireServer(state)
	end
	if car:GetAttribute("Bicycle") then return end
	local steer = inputs:GetAttribute("steeringInput") or 0
	local turn = (if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then CarLamps.Hand(stalk, steer, dt)
		else CarLamps.Steer(stalk, steer, chassis.AssemblyLinearVelocity.Magnitude, handbrake == true, dt)) or "Straight"
	if sentTurn == nil then sentTurn = car:GetAttribute("Turn") or "Straight" end
	if turn ~= sentTurn and os.clock() - turnSentAt > 0.25 then
		sentTurn, turnSentAt = turn, os.clock()
		car:SetAttribute("Turn", if turn ~= "Straight" then turn else nil)
		pedalRE:FireServer(turn)
	end
end


local function Busy(): boolean
	for _, name in { "MenuList", "ActionsOpen", "WindowOpen", "MenuOpen" } do
		if player:GetAttribute(name) then return true end
	end
	return false
end
for id, way in { IndicateLeft = "Left", IndicateRight = "Right" } do
	GameInputs.Pressed(id, function()
		if sentPedal and not Busy() then CarLamps.Press(stalk, way) end
	end)
end


local tick = Instance.new("Sound")
tick.Name, tick.SoundId, tick.Volume, tick.SoundGroup = "Indicator", "rbxassetid://109488088022654", 0.2, SoundService:FindFirstChild("CarEngines") :: SoundGroup?
tick.Parent = SoundService
local ticked = false
local function Tick(on: boolean)
	if on == ticked then return end
	ticked = on
	tick.PlaybackSpeed = if on then 1.1 else 0.9
	tick:Play()
end



local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.05 then return end
	DriverPedal(acc)
	acc = 0
	local now = os.clock()
	local clock, snow, hell = Lighting.ClockTime, tonumber(workspace:GetAttribute("Snowing")) or 0, Hell.On()
	local eye = camera.CFrame.Position

	local driven: { [Model]: Vector3 } = {}
	for car, s in states do
		if s.driven and s.chassis then driven[car] = s.chassis.Position end
	end
	for _, car in SpawnedCars:GetChildren() do
		if not car:IsA("Model") or not car:GetAttribute("ModsReady") then continue end
		local s = states[car]
		if not s then
			local chassis: Instance? = far[car]
			if not chassis or not chassis.Parent then chassis = car:FindFirstChild("Chassis", true) end
			if not chassis or not chassis:IsA("BasePart") then continue end
			far[car] = chassis
			if (chassis.Position - eye).Magnitude > LIGHT_RANGE then continue end
			s = Setup(car)
			if not s then continue end
			states[car], far[car] = s, nil
			local new = s
			car.AttributeChanged:Connect(function() new.idleUntil = 0 end)
		end
		local chassis = s.chassis
		if not chassis or not chassis.Parent then continue end
		local dist = (chassis.Position - eye).Magnitude
		if dist > LIGHT_RANGE then continue end
		if now < s.idleUntil and not (s.seat and s.seat.Occupant) then continue end
		local wrecked = car:GetAttribute("Wrecked")
		if wrecked then

			if s.look == "Wrecked" then continue end
			s.look = "Wrecked"
			for _, beam in s.beams do beam.Enabled = false end
			Glow(s, 0, HEAD_ON, 0, eye)
			Turns(s, 0, 0, 0, eye)
			for _, light in s.tailLight do light.Enabled = false end
			for _, light in s.reverseLight do light.Enabled = false end
			continue
		end
		local show = car:GetAttribute("OnShow") == true
		s.driven = s.seat ~= nil and s.seat.Occupant ~= nil
		local engineOn = s.driven or show
		if engineOn then s.emptyAt = nil elseif s.emptyAt == nil and s.lastPedal then s.emptyAt = now end
		local pedal = if engineOn then car:GetAttribute("Pedal") or "Lift" else nil
		local moving = chassis.AssemblyLinearVelocity.Magnitude
		local dark = CarLamps.Dark(clock, s.early) or hell
		if s.driven and dark then
			local ahead, way = false, chassis.CFrame.LookVector
			for other, where in driven do
				if other ~= car and CarLamps.Dazzled(chassis.Position, way, where) then ahead = true break end
			end
			if ahead then s.clearAt = now end
			s.main = CarLamps.Main(s.main, chassis.AssemblyLinearVelocity:Dot(way), ahead, now - s.clearAt)
		else
			s.main = false
		end
		local lamps = CarLamps.Of({
			Engine = engineOn, Show = show, Pedal = pedal, Speed = moving, Clock = clock, Snow = snow, Hell = hell, Early = s.early, Clear = s.main,
			Turn = car:GetAttribute("Turn"), Hurt = car:GetAttribute("EngineHurt"), Fire = car:GetAttribute("Burning") == true,
			Left = if s.emptyAt then now - s.emptyAt else nil,
			NoHead = car:GetAttribute("SmashedHead"), NoTail = car:GetAttribute("SmashedTail"),
		})
		local braking, reversing, night = lamps.Tail == "Brake", lamps.Reverse, lamps.Head == "Low" or lamps.Head == "Main" or lamps.Tail == "Run" or lamps.Tail == "Murk"
		local throws = lamps.Head == "Low" or lamps.Head == "Main"
		local murk = hell or snow > CarLamps.MURK
		if throws then Aim(s, if lamps.Head == "Main" then "Main" elseif murk then "Murk" else "Low") end


		local locked = car:GetAttribute("isDriverSeatLocked") == true
		if s.locked ~= nil and s.locked ~= locked and not engineOn then s.flashAt, s.flashes = now, if locked then 1 else 2 end
		s.locked = locked
		local turning = lamps.TurnLeft or lamps.TurnRight
		if turning and not s.turning then s.turnAt = now end
		s.turning = turning
		local lit = turning and CarLamps.Flash(now - s.turnAt)
		if car == at.Car then Tick(lit and sentPedal ~= nil) end
		local greet = now - s.flashAt < s.flashes * CarLamps.BLINK and CarLamps.Flash(now - s.flashAt)

		local headColor = car:GetAttribute("HeadlightColor") or HEAD_ON
		local noHead, noTail = car:GetAttribute("SmashedHead"), car:GetAttribute("SmashedTail")

		local look = `{lamps.Head} {lamps.Tail} {reversing} {noHead} {noTail} {headColor}`
		if look ~= s.look or now - s.lookAt > LOOK_AGAIN then
			s.look, s.lookAt = look, now
			for _, p in s.head do Look(p, lamps.Head ~= "Off", headColor, if noHead then BROKEN else nil) end
			for _, beam in s.beams do
				beam.Enabled = throws
				beam.Color = headColor
			end
			for _, p in s.tail do
				if noTail then Look(p, false, nil, BROKEN)
				elseif braking then Look(p, true, BRAKE_RED)
				elseif lamps.Tail ~= "Off" then Look(p, true, RUNNING_RED)
				else Look(p, false, nil, DARK_RED) end
			end
			for _, p in s.reverse do Look(p, reversing and not noTail, REVERSE_WHITE, if noTail then BROKEN else nil) end
			for _, light in s.tailLight do
				light.Enabled = lamps.Tail ~= "Off"
				light.Brightness = if not night then 0.12 elseif braking then 0.75 else 0.4
				light.Range = if braking then 10 else 6
			end
			for _, light in s.reverseLight do light.Enabled = reversing and not noTail end
		end
		local close = dist < GLOW_RANGE
		s.brake = if braking then 1 else math.max(s.brake - 0.3, 0)
		local tail = if not close or noTail then 0 else math.max(s.brake * (if night then 1 else 0.6), if braking then 0 else TAIL_GLOW[lamps.Tail])
		local head = if not close or lamps.Head == "Off" then 0 elseif lamps.Head == "Day" then 0.3 elseif lamps.Head == "Main" then 1.25 else 1
		local tuning = CameraFeel.Posed and car == at.Car
		if tuning then head = math.min(head, 0.3) end
		Glow(s, head, headColor, tail, eye, if not throws or tuning then 0 elseif murk then 1.3 elseif lamps.Head == "Main" then 1.15 else 0.9,
			if night then math.max(s.brake, 0.35) else 0)
		local left = if close and ((lit and lamps.TurnLeft) or greet) then 1 else 0
		local right = if close and ((lit and lamps.TurnRight) or greet) then 1 else 0
		Turns(s, left, right, if close and reversing then 1 else 0, eye)


		if pedal ~= s.lastPedal then
			local was = s.lastPedal
			s.lastPedal = pedal
			if was == "Gas" and (pedal == "Lift" or pedal == "Brake") and dist < POP_RANGE and not car:GetAttribute("Electric") then
				local speed = chassis.AssemblyLinearVelocity.Magnitude
				if car:GetAttribute("OnShow") then LiftOff(s, 60) elseif speed > 25 then LiftOff(s, speed) end
			elseif pedal == "Gas" then
				s.crackleUntil = 0
			end
		end
		if now < s.crackleUntil and now > s.nextCrackle and pedal ~= "Gas" and dist < POP_RANGE then
			s.nextCrackle = now + 0.25 + math.random() * 0.45
			if math.random() < 0.7 then CarExhaust.Pop(s.exhaust, 2) end
		end
		local off = lamps.Head == "Off" and lamps.Tail == "Off" and not turning and s.brake == 0
		if off and not engineOn and now > s.flashAt + s.flashes * CarLamps.BLINK and now > s.crackleUntil and not (s.emptyAt and now - s.emptyAt <= CarLamps.LEAVE) then
			s.idleUntil = now + IDLE_EVERY
		end
	end
	ShowCars(eye)
	for car in states do
		if not car.Parent then states[car] = nil end
	end
	for car in far do
		if not car.Parent then far[car] = nil end
	end
end)
