

local CarCharacter = require(script.Parent:WaitForChild("CarCharacter"))
type Character = CarCharacter.Character

local IDLE = 0.12
local LAST = 1.05
local UP, UP_LIGHT = 0.94, 0.55
local UP_LATE, SHIFT_LATE = 0.045, 1.6
local DOWN, DOWN_LIGHT = 0.68, 0.4
local WAIT, WAIT_BRAKING = 0.35, 0.2
local HOLD, LIFT = 0.4, 1.5
local REV_RATE, REV_FREE = 14, 7
local LOW, HIGH = 1.75, 0.68

local CarGears = { Idle = IDLE }

export type Box = { Gear: number, Revs: number, Load: number, Since: number, ShiftedAt: number, Pedal: number, Held: number, Late: number }

function CarGears.New(): Box
	return { Gear = 0, Revs = IDLE, Load = 0, Since = math.huge, ShiftedAt = 0, Pedal = 0, Held = 0, Late = 0 }
end


local function Line(character: Character, gear: number): number
	return LAST * (gear / character.Gears) ^ 0.85
end

local function RevsAt(character: Character, gear: number, share: number): number
	return math.clamp(IDLE + (1 - IDLE) * share / Line(character, math.max(gear, 1)), IDLE, 1)
end


function CarGears.At(character: Character, top: number, speed: number, throttle: number): (number, number)
	local share = math.abs(speed) / math.max(top, 1)
	if not (share < 100) then return IDLE, 0 end
	if speed < -1 then return RevsAt(character, 1, share), -1 end
	if share < 0.01 then return IDLE, 0 end
	local gear = 1
	local up = UP_LIGHT + (UP - UP_LIGHT) * throttle
	while gear < character.Gears and RevsAt(character, gear, share) > up do gear += 1 end
	return RevsAt(character, gear, share), gear
end


local function Gap(box: Box, character: Character): number return character.Shift * (1 + SHIFT_LATE * box.Late) end


function CarGears.Step(box: Box, character: Character, top: number, speed: number, throttle: number, now: number, dt: number)
	local share = math.abs(speed) / math.max(top, 1)
	box.Since += dt
	local gas = math.max(throttle, 0)
	local braking = math.max(-throttle, 0)
	local pedal = math.max(gas, braking)
	if pedal >= box.Pedal then box.Held = HOLD
	else
		box.Held -= dt
		pedal = if box.Held > 0 then box.Pedal else math.max(pedal, box.Pedal - LIFT * dt)
	end
	box.Pedal = pedal
	local wanted = box.Gear
	if speed < -1 and throttle <= 0 then wanted = -1
	elseif share < 0.01 and throttle == 0 then wanted = 0
	elseif box.Gear < 1 then wanted = 1
	elseif box.Since > WAIT + (WAIT_BRAKING - WAIT) * braking then
		if box.Gear < character.Gears and RevsAt(character, box.Gear, share) > UP_LIGHT + (UP + UP_LATE * box.Late - UP_LIGHT) * pedal then wanted = box.Gear + 1
		else
			local down = DOWN_LIGHT + (DOWN - DOWN_LIGHT) * pedal
			while wanted > 1 and share < Line(character, wanted - 1) * down do
				wanted -= 1
				if braking < 0.5 then break end
			end
		end
	end
	if wanted ~= box.Gear then
		if wanted >= 1 and box.Gear >= 1 then box.Since, box.ShiftedAt = 0, now end
		box.Gear = wanted
	end
	local shifting = box.Since < Gap(box, character)
	local pull = if box.Gear == -1 then math.max(-throttle, 0) else gas
	local target = if box.Gear == 0 then IDLE else RevsAt(character, box.Gear, share)
	if box.Gear ~= 0 and share < 0.05 then target = math.max(target, IDLE + 0.22 * pull) end
	box.Revs += (target - box.Revs) * (1 - math.exp(-dt * (if box.Gear == 0 then REV_FREE else REV_RATE)))
	box.Load = if shifting then 0 elseif pull > 0 then pull elseif share > 0.02 then -box.Revs * 0.6 else 0
end


function CarGears.Pull(box: Box, character: Character, top: number, speed: number): number
	if box.Since < Gap(box, character) then return 0.1 end
	local share = math.clamp(math.abs(speed) / math.max(top, 1), 0, 1)
	local fade = LOW + (HIGH - LOW) * share
	if character.Gears == 1 then return fade end
	return fade * (0.84 + 0.3 * math.sin(math.pi * math.clamp((RevsAt(character, box.Gear, share) - 0.1) / 0.98, 0, 1)))
end

return CarGears
