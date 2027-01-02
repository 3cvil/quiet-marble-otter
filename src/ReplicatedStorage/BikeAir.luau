



local BikeAir = {}

BikeAir.AIRBORNE = 0.9

local TYRE_RADIUS = 1.07
local FLOAT = 0.45
local RAMP_FLOAT = 0.8
local MAX_RISE = 60
local LIP_RISE = 38
local RAMP = math.cos(math.rad(12))
local QUARTER_PIPE = "Ramp"
local STEEP = math.cos(math.rad(48))
local LIP_DRIFT = 5
local HOP = 46
local HOP_GAP = 0.3
local LIP_MEMORY = 0.3
local HOP_CARRY = 0.4
local FLIP, SPIN = math.rad(520), math.rad(430)
local LEVEL = math.rad(200)
local HEAD_ROOM = 4.2
local ON_END = 2.3
local FALL_OFF = math.rad(65)


function BikeAir.Middle(bike: Model): Vector3
	local chassis = bike["Car Rig"].Chassis :: BasePart
	local sum, count = Vector3.zero, 0
	for _, wheel in bike["Car Rig"]:GetDescendants() do
		if wheel:IsA("Part") and wheel.Name == "Wheel" then
			sum += chassis.CFrame:PointToObjectSpace(wheel.Position)
			count += 1
		end
	end
	return if count > 0 then sum / count else Vector3.zero
end


function BikeAir.Clearance(chassis: BasePart, middle: Vector3, rays: RaycastParams): (number, RaycastResult?)
	local at = chassis.CFrame * middle
	local below = workspace:Raycast(at, Vector3.yAxis * -60, rays)
	local under = workspace:Raycast(at, chassis.CFrame.UpVector * -6, rays)
	local hit = if below and under then (if under.Distance < below.Distance then under else below) else below or under
	local bike = chassis.Parent and chassis.Parent.Parent
	return (if hit then hit.Distance else 60) - (bike and bike:GetAttribute("TyreRadius") or TYRE_RADIUS), hit
end


function BikeAir.Crashed(chassis: BasePart, gap: number, ground: RaycastResult?): boolean
	if chassis.AssemblyLinearVelocity.Y >= 2 then return false end
	local up = chassis.CFrame.UpVector
	return up.Y < -0.2 and gap < HEAD_ROOM or ground ~= nil and up:Dot(ground.Normal) < 0.2 and gap < ON_END
end

local function Wrap(angle: number): number
	return math.atan2(math.sin(angle), math.cos(angle))
end


function BikeAir.New(bike: Model, middle: Vector3, rays: RaycastParams, fell: () -> ())
	local chassis = bike["Car Rig"].Chassis :: BasePart
	local float = Instance.new("VectorForce")
	float.Name = "BikeFloat"
	float.RelativeTo = Enum.ActuatorRelativeTo.World
	float.ApplyAtCenterOfMass = true
	float.Force = Vector3.zero
	float.Attachment0 = chassis:FindFirstChildOfClass("Attachment")
	float.Parent = chassis

	local air = { Flying = false, OnPipe = false }
	local pitch, heading, turned, flownFor, lastHop = 0, 0, 0, 0, 0
	local lip: Vector3?, steep, lipAt = nil, false, 0

	function air:Hop()
		if air.Flying or os.clock() - lastHop < HOP_GAP then return end
		lastHop = os.clock()
		local rise = math.min(HOP, MAX_RISE - chassis.AssemblyLinearVelocity.Y)
		chassis.AssemblyLinearVelocity += Vector3.yAxis * rise
	end


	function air:Step(dt: number, nowPitch: number, nowHeading: number, slope: number, steer: number, throttle: number, flipping: boolean): (number?, number?)
		local gap, ground = BikeAir.Clearance(chassis, middle, rays)
		local pipe = ground ~= nil and ground.Instance.Name == QUARTER_PIPE and ground.Normal.Y < RAMP
		local share = if air.Flying or gap > BikeAir.AIRBORNE then FLOAT elseif pipe then RAMP_FLOAT else 0
		air.OnPipe = pipe

		float.Force = if share > 0 and not chassis.Anchored then Vector3.new(0, chassis.AssemblyMass * workspace.Gravity * share, 0) else Vector3.zero

		if not air.Flying then
			if ground and gap <= BikeAir.AIRBORNE then
				if pipe then
					lip, steep, lipAt = (ground.Normal * Vector3.new(1, 0, 1)).Unit, ground.Normal.Y < STEEP, os.clock()
				elseif os.clock() - lipAt > LIP_MEMORY then
					lip = nil
				end
				return nil
			end
			air.Flying = true
			pitch, heading, turned, flownFor = nowPitch, nowHeading, 0, 0
			local hopped = os.clock() - lastHop < HOP_CARRY
			if lip and (steep or hopped) and chassis.AssemblyLinearVelocity:Dot(lip) < 0 then

				chassis.AssemblyLinearVelocity = lip * LIP_DRIFT + Vector3.yAxis * math.min(chassis.AssemblyLinearVelocity.Y, if hopped then MAX_RISE else LIP_RISE)
			end
		end
		flownFor += dt
		if flownFor > 0.1 and BikeAir.Crashed(chassis, gap, ground) then
			air.Flying = false
			fell()
			return nil
		end
		if gap < 0.35 and flownFor > 0.1 and chassis.AssemblyLinearVelocity.Y < 4 then
			air.Flying = false
			if math.abs(Wrap(pitch - slope)) > FALL_OFF then
				fell()
			elseif math.abs(turned) > math.rad(20) then
				local speed = (chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				local away = Vector3.new(-math.sin(heading), 0, -math.cos(heading)) * speed
				chassis.AssemblyLinearVelocity = away + Vector3.yAxis * chassis.AssemblyLinearVelocity.Y
			end
			return Wrap(pitch), heading
		end
		if flipping then
			pitch += (if throttle < 0 then -FLIP else FLIP) * dt
		else
			local off = Wrap(pitch - slope)
			pitch -= math.clamp(off, -LEVEL * dt, LEVEL * dt)
		end
		heading -= steer * SPIN * dt
		turned -= steer * SPIN * dt
		return pitch, heading
	end

	function air:Destroy()
		float:Destroy()
	end
	return air
end

return BikeAir
