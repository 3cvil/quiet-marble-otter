

local function Wheel()
	return {
		Slip = 0,
		Side = 0,
		Spin = 0,
		Load = 0,
		Contact = false,
		Ground = Enum.Material.Air,
		At = Vector3.zero,
	}
end

return {
	Car = nil :: Model?,
	Speed = 0,
	Top = 0,
	Throttle = 0,
	Brake = 0,
	Steer = 0,
	Handbrake = false,
	Revs = 0,
	Load = 0,
	Gear = 0,
	ShiftedAt = 0,
	Drifting = false,
	Grounded = false,
	Pitch = 0,
	Roll = 0,
	Missing = false,
	Shaking = 0,
	KnockAt = 0,
	Knock = 0,
	KnockWay = Vector3.zero,
	Wheels = { Wheel(), Wheel(), Wheel(), Wheel() },
}
