

local WaterCraft = {
	Tag = "WaterCraft",
	Surface = 204,
	Sea = { MinX = -5400, MaxX = -1470, MinZ = -4400, MaxZ = 4800 },
	Riding = { MinX = -2950, MinZ = -700, MaxZ = 1060 },
	TooFar = 110,
	Home = CFrame.new(-1684, 210, 20) * CFrame.Angles(0, math.rad(90), 0),
	Buoy = Vector3.new(-1830, 204, 62),
	Smuggler = Vector3.new(-1671, 206.6, 27),
	OutAtSea = -1800,
	Ramps = { { -1930, -60, 20 }, { -2060, 110, 160 }, { -2140, -180, 90 } },
}

WaterCraft.Kinds = {
	JetSki = {
		Name = "Jet ski", Body = "JetSkiBody", BodyAt = CFrame.new(0, 0.6, 0),
		Hull = Vector3.new(3.2, 2.6, 9.6), Rest = 0.5,
		Helm = CFrame.new(0, 1.2, 0.9), Ride = "JetSki",
		Seats = {},
		Speed = 78, Reverse = 14, Accel = 42, Brake = 45, Coast = 14, Grip = 48,
		Turn = 1.55, TurnStill = 0.55, Roll = 22, Nose = 8, Rise = 0.35,
		Wake = 2.2, Pitch = 1.15,
	},
	Speedboat = {
		Name = "Speedboat", Body = "SpeedboatBody", BodyAt = CFrame.new(0, 2.1, 0),
		Hull = Vector3.new(8, 2, 26), Rest = -0.5,
		Helm = CFrame.new(2.65, 1.4, -1.13),
		Seats = { CFrame.new(-2.71, 1.4, -1.16), CFrame.new(-2.54, 1.65, 5.89), CFrame.new(0, 1.65, 5.89), CFrame.new(2.55, 1.65, 5.89) },
		Speed = 92, Reverse = 16, Accel = 27, Brake = 30, Coast = 10, Grip = 34,
		Turn = 1.3, TurnStill = 0.5, Roll = 11, Nose = 7, Rise = 0.6,
		Wake = 6.5, Pitch = 0.8,
	},
}


function WaterCraft.Outside(at: Vector3): Vector3
	local area = WaterCraft.Riding
	return Vector3.new(math.min(at.X - area.MinX, 0), 0, at.Z - math.clamp(at.Z, area.MinZ, area.MaxZ))
end


function WaterCraft.OverSea(at: Vector3): boolean
	local sea = WaterCraft.Sea
	return at.X > sea.MinX and at.X < sea.MaxX and at.Z > sea.MinZ and at.Z < sea.MaxZ
end

return WaterCraft
