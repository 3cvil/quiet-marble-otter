

local fs, luau = require("./gamefiles"), require("@lune/luau")

local G, MPH, ROAD = 196.2, 5280 / 3600, 0.95
local DIR = "src/ReplicatedStorage/Client/"
local modules = {}
local folder = { WaitForChild = function(_, name) return modules[name] end }
local function Load(name: string): any
	modules[name] = luau.load(fs.readFile(DIR .. name .. ".luau"), { debugName = name, environment = { script = { Parent = folder }, require = function(of) return of end } })()
	return modules[name]
end
local CarCharacter, CarGears, CarTyre, CarSteer = Load("CarCharacter"), Load("CarGears"), Load("CarTyre"), Load("CarSteer")
local CarDrive, CarWear = Load("CarDrive"), Load("CarWear")



local CARS = {
	["Vexus Lightning"] = { 105, 50, 5.3, 6.61, true },
	["Edan Classic"] = { 75, 20, 6.59, 5.58 },
	["Haulmark Pickup"] = { 85, 28, 5.3, 9.71, true },
	["Valla 240"] = { 70, 18, 6.59, 5.69 },
	["Valla 240 Rally"] = { 82, 26, 6.59, 5.69 },
	["Fennick ST"] = { 82, 26, 6.59, 3.83 },
	["Bavaro M3 Classic"] = { 95, 36, 6.59, 3.98 },
	["Stallion '65"] = { 95, 36, 6.59, 5.5 },
	["Bravado Gauntlet"] = { 95, 36, 6.59, 4.53 },
	["Bravado Demon"] = { 108, 50, 6.59, 5.19 },
	["Bravado Daytona"] = { 108, 50, 6.59, 6.03 },
	["Stallion Hooni"] = { 122, 62, 6.59, 5.5 },
	["Mazuka RX"] = { 95, 36, 6.59, 3.16 },
	["Nisura 350"] = { 95, 36, 6.59, 4.57 },
	["Nisura 350 Wide"] = { 108, 50, 6.59, 4.57 },
	["Nisura Skyrun"] = { 108, 50, 6.59, 4.57 },
	["Astor D7"] = { 108, 50, 6.59, 4.13 },
	["Pfister 993 Wide"] = { 122, 62, 6.59, 3.67 },
	["Voltra Roadster"] = { 122, 62, 6.59, 3.46 },
	["Astor D11"] = { 122, 62, 6.59, 4.48 },
	["Astor D11 Race"] = { 122, 62, 6.59, 4.48 },
	["Pfister 935"] = { 138, 75, 6.59, 3.67 },
	["Lexor LF"] = { 138, 75, 6.59, 4.43 },
	["Maclan 720"] = { 138, 75, 6.59, 4.63 },
	["Lambra Aventa"] = { 138, 75, 6.59, 5.23 },
	["Lambra Aventa SV"] = { 138, 75, 6.59, 5.23 },
	["Konig Agera"] = { 150, 85, 6.59, 3.47 },
	["Brute Bastion"] = { 85, 28, 5.3, 9.24, true },
	["Dubstepper"] = { 115, 40, 5.3, 9.71, true },
}

type Shop = { Pull: number?, Top: number?, Brakes: number?, Grip: number?, Loose: number? }


local function Car(name: string, fps: number, shop: Shop?, ground: number?, wear: any?)
	local spec, character = CARS[name], CarCharacter.ByName[name]
	local tune = shop or {} :: Shop
	local big = spec[5] == true
	local mass = (if big then 150 else 112) + (character.Mass - 1) * (if big then 105 else 77)
	local inertia = mass * (if big then 34 else 28)
	local halfX = if big then 4.4 else 3.5
	local frontWeight, rearWeight = if big then 24 else 18, if big then 14 else 10.4
	local middle = (rearWeight * spec[4] - frontWeight * spec[3]) / mass
	local frontZ, rearZ = spec[3] + middle, spec[4] - middle
	local base = frontZ + rearZ
	local high = 2.5
	local top = math.round(CarCharacter.TopSpeed(spec[1]) * character.Top) * (tune.Top or 1) * MPH
	local pull = CarCharacter.Acceleration(spec[2]) * (tune.Pull or 1) * MPH
	local state = CarDrive.New(character)
	local car = { X = 0, Z = 0, Yaw = 0, Vx = 0, Vz = 0, Spin = 0, Time = 0, Gas = 0, Wheel = 0, Hand = false, Keys = true, State = state, Top = top, Shake = nil :: number?, Ax = 0, Az = 0, Worst = 0, Lean = 0, Slope = 0 }
	local steer, feel = 0, CarWear.NewFeel()
	car.Feel, car.Read, car.Random = feel, nil :: any, function() return 0.5 end
	local slides = { 0, 0 }
	local surface = ground or 1
	local read = { Top = top, Reverse = 30 * MPH, Pull = pull, Brakes = tune.Brakes or 1, Grip = tune.Grip or 1, Sliding = 0.8 * (tune.Grip or 1), Loose = tune.Loose or 0.55, Ground = surface, Shaken = 0, Climb = 0, Base = base, Back = rearZ, Half = halfX, Slides = slides }
	car.Read = read
	local STEP = 1 / 960
	local pointed = 0
	function car.Along() return car.Vx * math.sin(car.Yaw) + car.Vz * math.cos(car.Yaw) end
	function car.Across() return car.Vx * math.cos(car.Yaw) - car.Vz * math.sin(car.Yaw) end
	function car.Speed() return math.sqrt(car.Vx ^ 2 + car.Vz ^ 2) end
	function car.Slip() return math.deg(math.atan2(-car.Across(), math.max(car.Along(), 0.1))) end
	function car.Tail() return math.deg(math.atan2(-(car.Across() - car.Spin * rearZ), math.max(car.Along(), 0.1))) end
	function car.Frame()
		local dt = 1 / fps
		car.Time += dt
		steer = CarSteer.Step(steer, car.Wheel, car.Keys, car.Speed() / top, dt, state.Drifting or car.Hand)
		read.Forward, read.Side, read.Yaw = car.Along(), car.Across(), car.Spin
		read.Throttle, read.Steer, read.Handbrake = car.Gas, steer, car.Hand
		read.Reach = CarSteer.Reach(car.Speed() / top)
		read.Shaken, read.Climb = math.max(read.Shaken - dt / 0.5, 0), car.Slope
		if car.Shake then read.Shaken, car.Shake = car.Shake, nil end
		if wear then
			local topShare, pullShare, gripShare = CarWear.Limits(wear)
			read.Top, read.Pull, read.Grip, read.Sliding = top * topShare, pull * pullShare, (tune.Grip or 1) * gripShare, 0.8 * (tune.Grip or 1) * gripShare
			CarWear.Step(feel, wear, read.Forward, if state.Braking then 0 else math.abs(car.Gas), if state.Braking then math.abs(car.Gas) else 0, 1.3, dt, car.Random)
			read.Steer *= if steer > 0 then feel.Right else feel.Left
			read.Bias, read.Front, read.Rear, read.Drag, read.Miss, state.Box.Late = feel.Bias, feel.Front, feel.Rear, feel.Drag, feel.Miss > 0, CarWear.Late(wear.Engine)
		end
		CarDrive.Step(state, read, car.Time, dt)
		for key, value in state do
			if type(value) == "number" and value ~= value then error(`{name}: {key} is not a number`) end
		end
		car.Worst = math.max(car.Worst, math.abs(state.Twist), math.abs(car.Spin) * 10)
		local before = { car.Vx, car.Vz }
		for _ = 1, math.round(dt / STEP) do
			local s, c = math.sin(car.Yaw), math.cos(car.Yaw)
			pointed += math.clamp(state.Lock - pointed, -5 * STEP, 5 * STEP)
			local along, across = car.Along(), car.Across()
			local fSide, fAlong, moment = state.PushSide * mass, (state.PushAlong - G * car.Slope) * mass, (state.Twist + feel.Shake) * mass * 21
			for i, at in { { halfX, frontZ }, { -halfX, frontZ }, { halfX, -rearZ }, { -halfX, -rearZ } } do
				local front = i <= 2
				local vAlong, vAcross = along - car.Spin * at[1], across + car.Spin * at[2]
				local lock = if front then pointed else 0
				local ls, lc = math.sin(lock), math.cos(lock)
				local roll, slide = vAlong * lc + vAcross * ls, -vAlong * ls + vAcross * lc
				local drive = if front then state.FrontDrive else state.RearDrive
				local turning = if front then state.FrontSpeed else state.RearSpeed
				local over = if drive == "Free" then 0 elseif drive == "Lock" then roll else roll - turning + math.sign(at[1]) * state.Differ
				local load = mass / 2 * ((G * math.sqrt(1 - car.Slope ^ 2) * (if front then rearZ else frontZ) + (if front then -1 else 1) * (car.Az + G * car.Slope) * high) / base) * (1 - math.sign(at[1]) * car.Ax * high / (G * halfX))
				load = math.max(load, 0)
				local size = math.sqrt(over * over + slide * slide)
				local force = -(if front then state.FrontGrip else state.RearGrip) * ROAD * surface * load / math.max(size, 0.4)
				local fr, fs2 = force * over, force * slide
				local a, b = fr * lc - fs2 * ls, fr * ls + fs2 * lc
				fAlong += a
				fSide += b
				moment += b * at[2] - a * at[1]
			end
			car.Vx += (fAlong * s + fSide * c) / mass * STEP
			car.Vz += (fAlong * c - fSide * s) / mass * STEP
			car.Spin += moment / inertia * STEP
			car.Yaw += car.Spin * STEP
			car.X += car.Vx * STEP
			car.Z += car.Vz * STEP
			car.Az += (fAlong / mass - car.Az) * STEP * 15
			car.Ax += (fSide / mass - car.Ax) * STEP * 15
		end
		slides[1], slides[2] = 0, if state.RearDrive == "Free" then 0 else math.abs(state.RearSpeed - car.Along())
		car.Pull = math.sqrt((car.Vx - before[1]) ^ 2 + (car.Vz - before[2]) ^ 2) / dt / G
	end
	function car.Run(seconds: number, each: (() -> ())?)
		for _ = 1, math.round(seconds * fps) do
			car.Frame()
			if each then each() end
		end
	end
	function car.At(speed: number) car.Vx, car.Vz = speed * math.sin(car.Yaw), speed * math.cos(car.Yaw) state.Engine = speed car.Frame() end
	return car
end

return { Car = Car, Cars = CARS, CarCharacter = CarCharacter, CarGears = CarGears, CarTyre = CarTyre, CarSteer = CarSteer, CarWear = CarWear, G = G, MPH = MPH }
