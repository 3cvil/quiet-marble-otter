


local BikeRough = {}

local LASTS, FADES = 1, 0.4
local COMES = 8
local AIMING = 0.35
local SLOW, FAST = 12, 50
local STEER = 0.6
local GRIP = 0.32
local LOOSE = 0.65
local SWAY = 0.3
local KICK, KICK_MOST, KICK_FOR = 0.38, 1.1, 0.2
local FLAT_FRONT = { Steer = -0.3, Sway = 0.55, Loose = 0.3 }
local FLAT_REAR = { Steer = 0.15, Sway = 0.3, Loose = 0.5 }

function BikeRough.New()
	return {
		Since = math.huge, Bad = 0, Kick = 0, Time = 0,

		Steer = 1,
		Grip = 1,
		Back = 1,
		Turn = 0,
	}
end
export type Rough = typeof(BikeRough.New())


function BikeRough.Step(rough: Rough, shots: number, aiming: boolean, front: boolean, rear: boolean, speed: number, dt: number, random: () -> number)
	if not (math.abs(speed) < 1e4) then speed = 0 end
	local pace = math.clamp((math.abs(speed) - SLOW) / (FAST - SLOW), 0, 1)
	rough.Since = if shots > 0 then 0 else rough.Since + dt
	local bad = math.max(math.clamp(1 - (rough.Since - LASTS) / FADES, 0, 1), if aiming then AIMING else 0)
	rough.Bad += (bad - rough.Bad) * (1 - math.exp(-COMES * dt))
	if bad == 0 and rough.Bad < 0.01 then rough.Bad = 0 end
	rough.Kick *= math.exp(-dt / KICK_FOR)
	for _ = 1, math.min(shots, 3) do rough.Kick += KICK * (0.6 + 0.8 * random()) * (if random() < 0.5 then -1 else 1) end
	rough.Kick = math.clamp(rough.Kick, -KICK_MOST, KICK_MOST)
	if math.abs(rough.Kick) < 0.005 then rough.Kick = 0 end
	rough.Time = (rough.Time + dt) % 1000
	local much = rough.Bad * pace
	local steer, sway, loose = STEER * much, SWAY * much, LOOSE * much
	for flat, is in { [FLAT_FRONT] = front, [FLAT_REAR] = rear } do
		if not is then continue end
		steer += flat.Steer * pace
		sway += flat.Sway * pace
		loose += flat.Loose * pace
	end
	rough.Steer, rough.Grip, rough.Back = 1 + steer, 1 - GRIP * much, 1 - math.min(loose, 0.85)
	rough.Turn = sway * (math.sin(rough.Time * 2.3) + math.sin(rough.Time * 3.9)) * 0.5 + rough.Kick * pace
end

return BikeRough
