



local GymConfig = {}

GymConfig.Gyms = {
	Cheap = { Name = "Iron Pit Gym", HourPrice = 150, Gain = 1 },
	Premium = { Name = "Summit Fitness", HourPrice = 600, Gain = 2 },
}


GymConfig.Bundles = {
	{ Hours = 1, Off = 0 },
	{ Hours = 3, Off = 0.1 },
	{ Hours = 5, Off = 0.2 },
}

function GymConfig.Price(gym: string, hours: number): number?
	local info = GymConfig.Gyms[gym]
	if not info then return nil end
	for _, bundle in GymConfig.Bundles do
		if bundle.Hours == hours then return math.floor(info.HourPrice * hours * (1 - bundle.Off)) end
	end
	return nil
end



GymConfig.Machines = {
	Treadmill = { Label = "Treadmill", MinGap = 0.8, Train = { Speed = 3, Stamina = 0.6, Health = 0.5 } },
	LegPress = { Label = "Leg press", MinGap = 1.0, Train = { Stamina = 4, Health = 1 }, Seated = true, Legs = true },
	LegExtension = { Label = "Leg extension", MinGap = 1.0, Train = { Stamina = 4, Health = 1 }, Seated = true, Legs = true },
	SquatRack = { Label = "Squat rack", MinGap = 1.0, Train = { Stamina = 4, Health = 1 }, Legs = true },
	PunchingBag = { Label = "Punching bag", MinGap = 0.4, Train = { Power = 2, Health = 0.5 } },
}

GymConfig.IDLE_WARN = 50
GymConfig.IDLE_KICK = 60

return GymConfig
