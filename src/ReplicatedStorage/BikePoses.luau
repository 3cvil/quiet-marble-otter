









local BikePoses = {}

local SMGS = {
	["Micro Uzi"] = true, ["Mini Uzi"] = true, MP5K = true, MP7 = true, P90 = true, ["Skorpion EVO"] = true,
}


function BikePoses.SeatOn(seat: Instance?): (Model?, string?, boolean)
	if not (seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat"))) then return nil, nil, false end
	if seat:GetAttribute("Ride") == "JetSki" then return seat.Parent :: Model, "JetSki", true end
	local rig = if seat.Parent and seat.Parent.Name == "PassengerSeats" then seat.Parent.Parent else seat.Parent
	local car = rig and rig.Name == "Car Rig" and rig.Parent
	if not (car and car:IsA("Model") and car:GetAttribute("Bike")) then return nil, nil, false end
	return car, if car:GetAttribute("Bicycle") then "Bicycle" else "Motorbike", seat.Name == "DriverSeat"
end


function BikePoses.On(character: Model?): string?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local _, kind = BikePoses.SeatOn(humanoid and humanoid.SeatPart)
	return kind
end


function BikePoses.Vehicle(character: Model?): string?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat then return nil end
	local bike = BikePoses.On(character)
	if bike or not seat:FindFirstAncestor("Car Rig") then return bike end
	return if seat.Name == "Gunner" then "Turret" else "Car"
end


function BikePoses.Driving(character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or not BikePoses.Vehicle(character) then return false end
	return seat.Name == "DriverSeat" or seat:GetAttribute("Ride") == "JetSki"
end



function BikePoses.MayHold(tool: Instance, kind: string?, driving: boolean?): boolean
	if kind == "Turret" then return false end
	if not kind or not tool:HasTag("Gun") then return true end
	if driving and kind ~= "Motorbike" then return false end
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	if tool:GetAttribute("Category") == "Pistol" or base == "Glock 19 Switch" then return true end
	return (kind == "Motorbike" or kind == "Car") and SMGS[base] == true
end


local CRANK = Vector3.new(0.04, -1.275, -0.3)
local CRANK_RADIUS = 0.486
local LEFT_START = math.atan2(0.37, 0.315)
local FOOT_X = 0.46
local GRIP = Vector3.new(1.08, 1.6, -1.93)
local PEG = Vector3.new(0.5, -1.5, 1.23)
local TYRE_RADIUS = 1.07
local GEAR = 2.8
local MAX_CADENCE = 13


local ASTRIDE = {
	Motorbike = { Grip = Vector3.new(1, 0.3, -2.6), Peg = Vector3.new(0.7, -1.5, -0.1), Hips = Vector3.new(0, 0.6, 0.2), Lean = math.rad(55) },
	JetSki = { Grip = Vector3.new(1.1, 0.95, -1.95), Peg = Vector3.new(1.25, -1.2, -0.7), Hips = Vector3.new(0, 0.1, 0), Lean = math.rad(14) },
}



local ownPoses = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local function Astride(bike: Model, kind: string)
	local base = ASTRIDE[kind]
	if not base or not bike:GetAttribute("RiderGrip") then return base end
	if not ownPoses[bike] then
		ownPoses[bike] = {
			Grip = bike:GetAttribute("RiderGrip"), Peg = bike:GetAttribute("RiderPeg") or base.Peg,
			Hips = bike:GetAttribute("RiderHips") or base.Hips, Lean = math.rad(bike:GetAttribute("RiderLean") or 55),
		}
	end
	return ownPoses[bike]
end
local pedalled = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local function Bicycle(bike: Model)
	local own = pedalled[bike]
	if not own then
		local grip = bike:GetAttribute("RiderGrip")
		own = {
			Grip = grip or GRIP, Hips = bike:GetAttribute("RiderHips") or Vector3.new(0.035, 0.5, 0.5),
			Lean = math.rad(bike:GetAttribute("RiderLean") or 26), Crank = bike:GetAttribute("CrankRadius") or CRANK_RADIUS, Tyre = bike:GetAttribute("TyreRadius") or TYRE_RADIUS,
			Sways = grip == nil,
		}
		pedalled[bike] = own
	end
	return own
end
local MOTOR_PILLION_LEAN = math.rad(10)

local cranks = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()

local function SetJoint(joint: Motor6D, partInTorso: CFrame)
	joint.Transform = joint.C0:Inverse() * partInTorso * joint.C1
end


local function Limb(root: Vector3, tip: Vector3, length: number, back: Vector3, slide: number): CFrame
	local toTip = tip - root
	local distance = math.max(toTip.Magnitude, 0.05)
	local down = toTip / distance
	local middle = math.clamp(distance - length / 2, length / 2 - slide, length / 2)
	local x = (-down):Cross(back).Unit
	return CFrame.fromMatrix(root + down * middle, x, -down)
end

local function Crank(bike: Model, seat: Instance, isLocal: boolean, dt: number)
	local data = cranks[bike]
	if not data then
		local motor = bike:FindFirstChild("CrankTurn", true)
		local left, right = bike:FindFirstChild("PedalLTurn", true), bike:FindFirstChild("PedalRTurn", true)
		if not (motor and left and right) then return nil end
		local wheels = {}
		for _, joint in bike["Car Rig"].Chassis:GetChildren() do
			if joint:IsA("Motor6D") and joint.Name == "WheelTurn" then table.insert(wheels, joint) end
		end
		data = { Wheels = wheels, Rolled = 0, Angle = LEFT_START, Motor = motor, Left = left, Right = right, Last = 0 }
		cranks[bike] = data
	end
	local base, tyre = seat :: VehicleSeat, Bicycle(bike).Tyre
	local speed = base.AssemblyLinearVelocity:Dot(base.CFrame.LookVector)
	data.Rolled = (data.Rolled + speed / tyre * dt) % (2 * math.pi)
	for _, joint in data.Wheels do joint.Transform = CFrame.Angles(-data.Rolled, 0, 0) end
	local pushing = base.ThrottleFloat > 0.05
	if not isLocal and not pushing then pushing = speed > 4 and speed - data.Last > -dt * 2 end
	data.Last = speed
	if pushing and speed > -1 then
		data.Angle += math.min(math.max(speed, 3) / tyre / GEAR, MAX_CADENCE) * dt
		data.Work = math.min((data.Work or 0) + dt * 4, 1)
	else

		local level = LEFT_START + math.round((data.Angle - LEFT_START) / math.pi) * math.pi
		data.Angle += (level - data.Angle) * math.min(dt * 7, 1)
		data.Work = math.max((data.Work or 0) - dt * 4, 0)
	end
	data.Motor.Transform = CFrame.Angles(-data.Angle, 0, 0)
	data.Left.Transform = CFrame.Angles(data.Angle, 0, 0)
	data.Right.Transform = CFrame.Angles(data.Angle, 0, 0)
	return data
end


local function Pedal(angle: number, side: number, radius: number): Vector3
	local a = LEFT_START - angle + (if side > 0 then math.pi else 0)
	return CRANK + Vector3.new(side * FOOT_X, math.sin(a) * radius + 0.1, -math.cos(a) * radius)
end


local function AimArm(torso: BasePart, arm: BasePart, shoulder: Motor6D, grip: JointInstance, direction: Vector3)
	local armAt = shoulder.C0 * shoulder.Transform * shoulder.C1:Inverse()

	local move = if grip:IsA("Motor6D") then grip.Transform else CFrame.identity
	local gun = armAt * grip.C0 * move * grip.C1:Inverse()
	local barrel = gun:VectorToWorldSpace(Vector3.zAxis)
	local pivot = shoulder.C0.Position
	local turn = CFrame.new(pivot) * CFrame.fromRotationBetweenVectors(barrel, direction) * CFrame.new(-pivot)
	SetJoint(shoulder, turn * armAt)
end


function BikePoses.Pose(character: Model, dt: number, isLocal: boolean, look: any)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local bike, kind, rider = BikePoses.SeatOn(seat)
	if not bike or humanoid.Health <= 0 then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local joint = root and root:FindFirstChild("RootJoint")
	local rightShoulder = torso and torso:FindFirstChild("Right Shoulder")
	local leftShoulder = torso and torso:FindFirstChild("Left Shoulder")
	local rightHip = torso and torso:FindFirstChild("Right Hip")
	local leftHip = torso and torso:FindFirstChild("Left Hip")
	local rightArm = character:FindFirstChild("Right Arm")
	if not (joint and rightShoulder and leftShoulder and rightHip and leftHip and rightArm) then return end

	local tool = character:FindFirstChildOfClass("Tool")
	local gun = tool ~= nil and tool:HasTag("Gun")
	local scale = torso.Size.Y / 2
	local length = 2 * scale
	local width = torso.Size.X
	local torsoAt

	local motor = Astride(bike, kind)
	if motor and not rider then
		joint.Transform = CFrame.Angles(MOTOR_PILLION_LEAN, 0, 0) * joint.Transform
		torsoAt = joint.C0 * joint.Transform * joint.C1:Inverse()
	else
		local driver = if rider then seat else bike["Car Rig"]:FindFirstChild("DriverSeat")
		if not driver then return end

		local weld = seat:FindFirstChild("SeatWeld")
		local rootInSeat = if weld then weld.C0 * weld.C1:Inverse() else seat.CFrame:ToObjectSpace(root.CFrame)
		local fromSeat = (driver.CFrame:ToObjectSpace(seat.CFrame) * rootInSeat):Inverse()
		local hips, lean, sway = Vector3.new(0.035, 0.6, 1.5), math.rad(8), 0
		local data
		local own = Bicycle(bike)
		if motor then
			hips, lean = motor.Hips, motor.Lean
		elseif rider then
			data = Crank(bike, seat, isLocal, dt)
			hips, lean = own.Hips, own.Lean
			if data and own.Sways then sway = math.sin(data.Angle - LEFT_START) * data.Work * math.rad(3.5) end
		end
		torsoAt = fromSeat * CFrame.new(hips) * CFrame.Angles(0, 0, sway) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, scale, 0)
		SetJoint(joint, torsoAt)
		local toTorso = torsoAt:Inverse() * fromSeat
		local back = toTorso:VectorToWorldSpace(Vector3.new(0, -0.3, 1))

		for side, hip in { [-1] = leftHip, [1] = rightHip } do
			local peg = if motor then motor.Peg else PEG
			local foot = if rider and not motor then Pedal(if data then data.Angle else LEFT_START, side, own.Crank) else Vector3.new(side * peg.X, peg.Y, peg.Z)
			SetJoint(hip, Limb(Vector3.new(side * width / 4, -scale, 0), toTorso * foot, length, back, 0.75 * scale))
		end
		for side, shoulder in { [-1] = leftShoulder, [1] = rightShoulder } do
			if tool and (side == 1 or not gun or not rider) then continue end
			local hand = if motor then Vector3.new(side * motor.Grip.X, motor.Grip.Y, motor.Grip.Z)
				elseif rider then Vector3.new(side * own.Grip.X + 0.035, own.Grip.Y, own.Grip.Z) else Vector3.new(side * 0.95, 2.35, 0.1)
			local armRoot = Vector3.new(side * (width / 2 + scale / 2), scale * 0.85, 0)
			SetJoint(shoulder, Limb(armRoot, toTorso * hand, length, toTorso:VectorToWorldSpace(Vector3.new(0, 1, 0.2)), 0.5 * scale))
		end
	end


	local yaw, pitch = if look then look.Yaw else 0, if look then look.Pitch else 0
	local toTorso = torsoAt:Inverse()
	local neck = torso:FindFirstChild("Neck")
	if neck then
		local head = toTorso.Rotation * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		SetJoint(neck, CFrame.new(neck.C0.Position) * head * CFrame.new(-neck.C1.Position))
	end
	local grip = require(script.Parent:WaitForChild("Client"):WaitForChild("HeldGrip"))(rightArm)
	if gun and grip and look then
		local aim = (toTorso.Rotation * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector
		AimArm(torso, rightArm, rightShoulder, grip, aim)
	end
end

return BikePoses
