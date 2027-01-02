

local PEAK_KEPT = 0.8


local GROUND: { [string]: number } = {
	Grass = 0.78, LeafyGrass = 0.76, Ground = 0.74, Mud = 0.6, Sand = 0.66, Snow = 0.58, Ice = 0.4, Glacier = 0.42, Water = 0.6, Salt = 0.75, Rock = 0.9, Pebble = 0.8,
}

local CarTyre = { Kept = PEAK_KEPT }


function CarTyre.Ground(material: Enum.Material, dry: any?): number
	local name = material.Name
	if name == "Snow" and type(dry) == "string" and not string.find(dry, "Grass", 1, true) then name = dry end
	return GROUND[name] or 1
end


function CarTyre.Hold(slip: number): number
	slip = math.abs(slip)
	if slip <= 1 then return math.sin(slip * math.pi / 2) end
	local over = math.min((slip - 1) / 1.5, 1)
	return 1 - (1 - PEAK_KEPT) * over * over * (3 - 2 * over)
end


function CarTyre.Friction(static: number, kinetic: number, slide: number): number
	local share = math.clamp((slide - 3) / 10, 0, 1)
	return static + (kinetic - static) * share * share * (3 - 2 * share)
end


function CarTyre.Left(used: number): number
	return math.sqrt(1 - math.clamp(used, 0, 0.85) ^ 2)
end

return CarTyre
