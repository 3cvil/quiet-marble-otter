


local KEY_SLOW, KEY_FAST = 0.26, 0.5
local HAND_SLOW, HAND_FAST = 0.16, 0.34
local LOOSE = 0.6
local BACK = 0.5
local SOFT = 0.7
local FULL_TO, LEAST = 0.3, 0.42

local CarSteer = {}


function CarSteer.Reach(pace: number): number
	return 1 - (1 - LEAST) * math.clamp((pace - FULL_TO) / (1 - FULL_TO), 0, 1)
end


function CarSteer.Step(wheel: number, asked: number, keys: boolean, pace: number, dt: number, drifting: boolean?): number
	asked = math.clamp(asked, -1, 1)
	if asked ~= asked then asked = 0 end
	if not keys then asked = asked * (1 - SOFT) + asked * asked * asked * SOFT end
	pace = if drifting then 0 else math.clamp(pace, 0, 1)
	asked *= CarSteer.Reach(pace)
	local seconds = if keys then KEY_SLOW + (KEY_FAST - KEY_SLOW) * pace else HAND_SLOW + (HAND_FAST - HAND_SLOW) * pace
	if drifting then seconds *= LOOSE end
	if asked * wheel < 0 or math.abs(asked) < math.abs(wheel) then seconds *= BACK end
	return wheel + math.clamp(asked - wheel, -dt / seconds, dt / seconds)
end

return CarSteer
