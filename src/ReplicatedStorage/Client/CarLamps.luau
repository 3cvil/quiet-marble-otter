--!strict








local CarLamps = {}

CarLamps.DUSK, CarLamps.DAWN = 17.7, 6.7
local STAGGER = 0.35
CarLamps.MURK = 0.25
local STILL = 1.5
local MAIN_FROM, MAIN_BELOW = 38, 26
local MAIN_WAIT = 1.2
local HURT = 0.5
CarLamps.LEAVE = 7
CarLamps.BLINK = 0.68

export type Car = {
	Engine: boolean,
	Show: boolean?,
	Pedal: string?,
	Speed: number,
	Clock: number,
	Snow: number,
	Hell: boolean?,
	Early: number,
	Clear: boolean?,
	Turn: string?,
	Hurt: number?,
	Fire: boolean?,
	Left: number?,
	NoHead: boolean?, NoTail: boolean?,
}
export type Lamps = {
	Head: string,
	Tail: string,
	Reverse: boolean, TurnLeft: boolean, TurnRight: boolean,
}

function CarLamps.Dark(clock: number, early: number): boolean
	return clock >= CarLamps.DUSK + early * STAGGER or clock < CarLamps.DAWN - early * STAGGER
end

function CarLamps.Of(car: Car): Lamps
	local dark = car.Hell == true or CarLamps.Dark(car.Clock, car.Early)
	local murk = car.Hell == true or car.Snow > CarLamps.MURK
	local lit = dark or murk
	local hazards = car.Fire == true or (car.Hurt or 0) >= HURT
	local out: Lamps = { Head = "Off", Tail = "Off", Reverse = false, TurnLeft = hazards, TurnRight = hazards }
	if car.Engine then
		out.Head = if not lit then "Day" elseif car.Clear and not murk then "Main" else "Low"
		if car.Pedal == "Brake" or (not car.Show and car.Pedal ~= "Gas" and car.Pedal ~= "Reverse" and car.Speed < STILL) then out.Tail = "Brake"
		elseif murk then out.Tail = "Murk"
		elseif lit then out.Tail = "Run" end
		out.Reverse = car.Pedal == "Reverse"
		if not hazards then out.TurnLeft, out.TurnRight = car.Turn == "Left", car.Turn == "Right" end
	elseif lit and car.Left and car.Left < CarLamps.LEAVE then
		out.Head, out.Tail = "Low", "Run"
	end
	if car.NoHead then out.Head = "Off" end
	if car.NoTail then out.Tail, out.Reverse = "Off", false end
	return out
end


function CarLamps.Flash(since: number): boolean
	return since % CarLamps.BLINK < CarLamps.BLINK * 0.55
end


function CarLamps.Main(was: boolean, speed: number, ahead: boolean, clearFor: number): boolean
	if ahead or not (speed > MAIN_BELOW) then return false end
	return was or (speed > MAIN_FROM and clearFor >= MAIN_WAIT)
end


function CarLamps.Dazzled(from: Vector3, way: Vector3, other: Vector3): boolean
	local off = other - from
	local far = off.Magnitude
	return far > 1 and far < 190 and off.Unit:Dot(way) > 0.82
end


export type Stalk = { Way: string?, Held: number, Straight: number, Turned: boolean? }
local OVER, STRAIGHT = 0.6, 0.25
local HOLD, CANCEL = 0.3, 0.7
local TURN_SPEED = 32
function CarLamps.Steer(stalk: Stalk, steer: number, speed: number, sliding: boolean, dt: number): string?
	local way = if steer > OVER then "Right" elseif steer < -OVER then "Left" else nil
	if way and not sliding and speed < TURN_SPEED then
		stalk.Straight = 0
		if stalk.Way ~= way then
			stalk.Held += dt
			if stalk.Held >= HOLD then stalk.Way, stalk.Held = way, 0 end
		else
			stalk.Held = 0
		end
	else
		stalk.Held = 0
		if sliding or math.abs(steer) < STRAIGHT or speed >= TURN_SPEED then
			stalk.Straight += dt
			if stalk.Straight >= CANCEL then stalk.Way = nil end
		end
	end
	return stalk.Way
end


function CarLamps.Press(stalk: Stalk, way: string)
	stalk.Way = if stalk.Way == way then nil else way
	stalk.Held, stalk.Straight, stalk.Turned = 0, 0, false
end

function CarLamps.Hand(stalk: Stalk, steer: number, dt: number): string?
	if not stalk.Way then return nil end
	local over = if stalk.Way == "Right" then steer else -steer
	if over > OVER then
		stalk.Held += dt
		stalk.Straight = 0
		if stalk.Held >= HOLD then stalk.Turned = true end
	elseif over < STRAIGHT then
		stalk.Held = 0
		stalk.Straight += dt
		if stalk.Turned and stalk.Straight >= CANCEL then stalk.Way, stalk.Turned = nil, false end
	end
	return stalk.Way
end

return CarLamps
