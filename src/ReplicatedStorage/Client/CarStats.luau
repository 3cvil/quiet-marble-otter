--!strict


local CarCharacter = require(script.Parent:WaitForChild("CarCharacter"))
local CarHealth = require(script.Parent:WaitForChild("CarHealth"))

export type Facts = { Hold: number, Slow: number, Build: number, Tail: number, Drift: number, Held: number, Brake: number? }
export type Bars = { Handling: number, Drift: number, Health: number, Braking: number? }


local BIKE: Facts = { Hold = 125 / 196.2, Slow = 5, Build = 0.1, Tail = 0, Drift = 38, Held = 38 }

local CarStats = {}


local function Share(value: number, worst: number, best: number): number return math.clamp((value - worst) / (best - worst), 0, 1) end


function CarStats.For(name: string, motorbike: boolean): Bars?
	local character = CarCharacter.ByName[name]
	local facts: Facts? = if character then character :: any elseif motorbike then BIKE else nil
	if not facts then return nil end
	local tough = 1 - CarHealth.ARMOUR_STOPS
	return {
		Handling = 0.15 + 0.85 * (0.7 * Share(facts.Hold, 0.5, 1) + 0.15 * Share(facts.Slow, 13, 10) + 0.15 * Share(facts.Build, 0.38, 0.14)),
		Drift = 0.1 + 0.9 * (0.5 * Share(facts.Drift, 24, 38) + 0.3 * Share(facts.Tail, 0, 11) + 0.2 * Share(facts.Held, 34, 46)),
		Health = if character and character.Kind == "Armoured" then 1 else tough,
		Braking = if facts.Brake then 0.15 + 0.85 * Share(facts.Brake, 0.36, 0.6) else nil,
	}
end

return CarStats
