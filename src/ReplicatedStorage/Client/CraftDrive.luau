


local WaterCraft = require(script.Parent.Parent:WaitForChild("WaterCraft"))

local CRAWL = 11
local FLOAT_REACH = 0.6

local CraftDrive = {}

local function Line(name: string, at: Attachment): LinearVelocity
	local hold = Instance.new("LinearVelocity")
	hold.Name = name
	hold.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	hold.RelativeTo = Enum.ActuatorRelativeTo.World
	hold.Attachment0, hold.Enabled, hold.Parent = at, false, at.Parent
	return hold
end

function CraftDrive.New(craft: Model, seat: VehicleSeat)
	local info = WaterCraft.Kinds[craft:GetAttribute("Kind")]
	local hull = craft.PrimaryPart :: BasePart
	local at = Instance.new("Attachment")
	at.Name, at.Parent = "CraftDrive", hull
	local push, grip, lift = Line("Push", at), Line("Grip", at), Line("Lift", at)
	grip.LineVelocity, lift.LineDirection = 0, Vector3.yAxis
	local level = Instance.new("AlignOrientation")
	level.Mode, level.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, at
	level.Responsiveness, level.MaxTorque, level.Parent = 14, math.huge, hull

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	local _, heading = hull.CFrame:ToOrientation()
	local roll, nose = 0, 0

	local drive = { Speed = 0, Throttle = 0, Afloat = true, Far = false }

	function drive:Step(dt: number)
		local frame, velocity = hull.CFrame, hull.AssemblyLinearVelocity
		local forward = frame.LookVector
		local flat = Vector3.new(forward.X, 0, forward.Z).Unit
		local speed = velocity:Dot(flat)
		local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
		local mass, share = hull.AssemblyMass, math.clamp(math.abs(speed) / info.Speed, 0, 1)
		local rest = WaterCraft.Surface + info.Rest + info.Rise * share + math.sin(os.clock() * 1.7) * 0.1
		local afloat = WaterCraft.OverSea(frame.Position) and frame.Position.Y <= rest + FLOAT_REACH

		ray.FilterDescendantsInstances = { craft, if seat.Occupant then seat.Occupant.Parent else craft }
		local ground = if afloat then nil else workspace:Raycast(frame.Position, Vector3.new(0, -info.Hull.Y / 2 - 1.5, 0), ray)
		local beached = ground ~= nil and (ground.Instance == workspace.Terrain or math.abs(speed) < CRAWL)


		local real = math.atan2(-flat.X, -flat.Z)
		local off = math.atan2(math.sin(heading - real), math.cos(heading - real))
		heading = real + math.clamp(off, -0.35, 0.35)
		if afloat or beached then
			local bite = math.max(share ^ 0.5, math.abs(throttle) * info.TurnStill)
			heading -= steer * info.Turn * bite * (if speed < -2 then -1 else 1) * dt
		end
		local ease = math.min(dt * 5, 1)
		roll += (-steer * math.rad(info.Roll) * share - roll) * ease
		if afloat then
			nose += (math.rad(info.Nose) * math.max(throttle, 0) * (1 - share * 0.55) - nose) * ease
		elseif not ground then
			nose += (math.rad(-12) - nose) * math.min(dt * 0.9, 1)
		end
		if ground then
			local up = ground.Normal
			local along = CFrame.Angles(0, heading, 0).LookVector
			along = (along - up * along:Dot(up)).Unit
			level.CFrame = CFrame.lookAlong(Vector3.zero, along, up)
			nose = math.asin(math.clamp(along.Y, -1, 1))
		else
			level.CFrame = CFrame.Angles(0, heading, 0) * CFrame.Angles(nose, 0, 0) * CFrame.Angles(0, 0, roll)
		end
		level.Responsiveness = if afloat then 14 else 8

		lift.Enabled = afloat
		lift.LineVelocity = math.clamp((rest - frame.Position.Y) * 8, -20, 14)
		lift.MaxForce = mass * (workspace.Gravity + 260)

		push.Enabled, grip.Enabled = afloat or beached, afloat or beached
		push.LineDirection, grip.LineDirection = flat, flat:Cross(Vector3.yAxis)
		local out = WaterCraft.Outside(frame.Position)
		drive.Far = out.Magnitude > 0
		local target, pull = 0, info.Coast
		if beached then
			target, pull = throttle * CRAWL, 60
		elseif math.abs(throttle) > 0.05 then
			target = throttle * (if throttle > 0 then info.Speed else info.Reverse)
			if drive.Far and flat:Dot(out) * throttle > 0 then target *= 0.2 end
			pull = if throttle * speed < -1 or math.abs(speed) > math.abs(target) then info.Brake else info.Accel
		end
		push.LineVelocity, push.MaxForce = target, mass * pull
		grip.MaxForce = mass * info.Grip
		drive.Speed, drive.Throttle, drive.Afloat = speed, throttle, afloat
	end

	function drive:Destroy()
		for _, thing in { push, grip, lift, level, at } do thing:Destroy() end
	end
	return drive
end

return CraftDrive
