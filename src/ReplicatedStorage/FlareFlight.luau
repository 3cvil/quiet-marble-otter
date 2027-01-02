



local FlareFlight = {}



FlareFlight.SPEED = 110



FlareFlight.GRAVITY = 18
FlareFlight.LIFT_DRAG = 0.35
FlareFlight.FALL = 6
FlareFlight.DRAG = 0.35
FlareFlight.LIFE = 16
FlareFlight.FULL = 0.5
FlareFlight.SPENT = 6

function FlareFlight.Step(position: Vector3, velocity: Vector3, dt: number): (Vector3, Vector3)
	local vy = velocity.Y
	if vy > 0 then vy *= math.exp(-FlareFlight.LIFT_DRAG * dt) end
	vy = math.max(vy - FlareFlight.GRAVITY * dt, -FlareFlight.FALL)
	local keep = math.exp(-FlareFlight.DRAG * dt)
	velocity = Vector3.new(velocity.X * keep, vy, velocity.Z * keep)
	return position + velocity * dt, velocity
end



FlareFlight.JOIN = 0.3
function FlareFlight.Drawn(position: Vector3, off: Vector3, shown: number): Vector3
	local x = math.clamp(shown / FlareFlight.JOIN, 0, 1)
	return position + off * (1 - x * x * (3 - 2 * x))
end


function FlareFlight.Strength(age: number): number
	return math.clamp(1 - (age - FlareFlight.FULL) / (FlareFlight.SPENT - FlareFlight.FULL), 0, 1)
end

return FlareFlight
