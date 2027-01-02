


local MPH = 5280 / 3600
local COAST = 7
local PARK_SPEED, PARK = 2, 60
local GRIP = 220
local STEEPEST = math.sin(math.rad(35))

local BicycleDrive = {}


local function Constraint(name: string, at: Attachment): LinearVelocity
	local hold = Instance.new("LinearVelocity")
	hold.Name = name
	hold.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	hold.RelativeTo = Enum.ActuatorRelativeTo.World
	hold.Attachment0 = at
	hold.Enabled = false
	hold.Parent = at.Parent
	return hold
end

function BicycleDrive.New(bike: Model, seat: VehicleSeat, rider: Model)
	local rig = bike:FindFirstChild("Car Rig") :: any
	local chassis = rig.Chassis :: BasePart
	local engine, inputs = rig.Engine, rig.Inputs


	local light: { BasePart } = {}
	for _, part in rider:GetDescendants() do
		if part:IsA("BasePart") and not part.Massless then
			part.Massless = true
			table.insert(light, part)
		end
	end
	local tyres: { [BasePart]: PhysicalProperties? } = {}
	for _, part in rig:GetChildren() do
		if part.Name == "BikeTyre" then
			tyres[part] = part.CustomPhysicalProperties
			part.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 100, 1)
		end
	end

	local at = Instance.new("Attachment")
	at.Name = "BikeDrive"
	at.Parent = chassis
	local push = Constraint("BikeDrive", at)
	local grip = Constraint("BikeGrip", at)
	grip.LineVelocity = 0

	local drive = {}


	function drive:Step(onGround: boolean, climb: number?)
		push.Enabled, grip.Enabled = onGround, onGround
		if not onGround then return end
		at.Position = chassis.CFrame:PointToObjectSpace(chassis.AssemblyCenterOfMass)
		push.LineDirection, grip.LineDirection = chassis.CFrame.LookVector, chassis.CFrame.RightVector
		local mass = chassis.AssemblyMass
		local speed = chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector)
		local throttle = seat.ThrottleFloat
		if math.abs(throttle) < 0.01 then throttle = math.clamp(inputs:GetAttribute("throttleInput") or 0, -1, 1) end
		local target, pull = 0, COAST
		if inputs:GetAttribute("handBrakeInput") then
			pull = engine:GetAttribute("braking") * MPH
		elseif math.abs(throttle) > 0.05 then
			if throttle * speed < -1 then
				pull = engine:GetAttribute("braking") * MPH
			else
				target = throttle * engine:GetAttribute(if throttle > 0 then "forwardMaxSpeed" else "reverseMaxSpeed") * MPH
				pull = if math.abs(speed) > math.abs(target) then COAST else engine:GetAttribute("acceleration") * MPH
			end
		elseif climb and math.abs(speed) < PARK_SPEED then
			pull = PARK
		end
		if climb then pull += workspace.Gravity * math.min(math.abs(climb), STEEPEST) end
		push.LineVelocity, push.MaxForce = target, mass * pull
		grip.MaxForce = mass * GRIP
	end

	function drive:Destroy()
		push:Destroy()
		grip:Destroy()
		at:Destroy()
		for _, part in light do part.Massless = false end
		for part, was in tyres do part.CustomPhysicalProperties = was end
	end
	return drive
end

return BicycleDrive
