--!strict




export type Axle = {
	Tuck: number,
	Room: number,
	Lift: number,
	Rest: number,
}
export type Fit = { front: Axle, rear: Axle }

local CarWheelFit = {}

local function Fit(frontRest: number, rearRest: number, front: { number }, rear: { number }): Fit
	return {
		front = { Rest = frontRest, Tuck = front[1], Room = front[2], Lift = front[3] or 0 },
		rear = { Rest = rearRest, Tuck = rear[1], Room = rear[2], Lift = rear[3] or 0 },
	}
end


local CARS: { [string]: Fit } = {
	["Valla 240"] = Fit(-0.05, -0.21, { 0.2, 0.4 }, { 0.1, 0.6 }),
	["Valla 240 Rally"] = Fit(-0.12, -0.26, { 0.25, 0.45 }, { 0.1, 0.65 }),
	["Fennick ST"] = Fit(-0.33, -0.05, { 0.3, 0.55 }, { 0.25, 0.5 }),
	["Bavaro M3 Classic"] = Fit(-0.32, -0.1, { 0.2, 0.5 }, { 0.25, 0.45 }),
	["Stallion '65"] = Fit(-0.03, -0.13, { 0.4, 0.26, 0.12 }, { 0.25, 0.5 }),
	["Stallion Hooni"] = Fit(-0.03, -0.13, { 0.4, 0.26, 0.12 }, { 0.25, 0.5 }),
	["Bravado Gauntlet"] = Fit(-0.17, 0.01, { 0.3, 0.36 }, { 0.2, 0.44 }),
	["Bravado Demon"] = Fit(-0.07, -0.09, { 0.4, 0.36 }, { 0.2, 0.48 }),
	["Bravado Daytona"] = Fit(0.04, -0.2, { 0.3, 0.7 }, { 0, 0.9 }),
	["Mazuka RX"] = Fit(-0.42, 0.01, { 0.2, 0.5 }, { 0.4, 0.5 }),
	["Nisura 350"] = Fit(-0.26, -0.2, { 0.25, 0.55 }, { 0.05, 0.65 }),
	["Nisura 350 Wide"] = Fit(-0.26, -0.2, { 0.3, 0.2, 0.08 }, { 0.3, 0.3 }),
	["Nisura Skyrun"] = Fit(-0.25, -0.17, { 0.3, 0.2, 0.08 }, { 0.3, 0.3 }),
	["Astor D7"] = Fit(-0.3, -0.12, { 0.25, 0.5 }, { 0.05, 0.65 }),
	["Pfister 993 Wide"] = Fit(-0.36, -0.1, { 0.2, 0.4 }, { 0.4, 0.28, 0.08 }),
	["Pfister 935"] = Fit(-0.36, -0.1, { 0.2, 0.4 }, { 0.4, 0.28, 0.08 }),
	["Voltra Roadster"] = Fit(-0.39, -0.07, { 0.25, 0.36 }, { 0.3, 0.4 }),
	["Astor D11"] = Fit(-0.27, -0.19, { 0.4, 0.44 }, { 0.3, 0.48 }),
	["Astor D11 Race"] = Fit(-0.27, -0.19, { 0.4, 0.44 }, { 0.3, 0.48 }),
	["Lexor LF"] = Fit(-0.27, -0.19, { 0.35, 0.3 }, { 0.3, 0.48 }),
	["Maclan 720"] = Fit(-0.28, -0.25, { 0.4, 0.28, 0.05 }, { 0.4, 0.48 }),
	["Lambra Aventa"] = Fit(-0.23, -0.3, { 0.35, 0.5 }, { 0.15, 0.65 }),
	["Lambra Aventa SV"] = Fit(-0.23, -0.3, { 0.35, 0.5 }, { 0.15, 0.65 }),
	["Konig Agera"] = Fit(-0.4, -0.13, { 0.3, 0.36 }, { 0.5, 0.22, 0.12 }),
}



local SMALL: { [string]: { front: number, rear: number, Up: number, Down: number } } = {
	["Mobility Scooter"] = { front = 0.1, rear = -0.11, Up = 0.18, Down = 0.22 },
}

local GIVE = 0.08
local SPARE = 0.2

function CarWheelFit.For(name: string): Fit?
	return CARS[name]
end



function CarWheelFit.Drop(name: string, side: string, drop: number, most: number): number
	local fit = CARS[name]
	if not fit or not (drop < 0) then return drop end
	local axle = if side == "front" then fit.front else fit.rear
	return drop * math.clamp((axle.Room + axle.Lift - SPARE) / math.max(most, 0.01), 0, 1)
end


function CarWheelFit.Stops(car: Model)
	local small = SMALL[(car:GetAttribute("SaveId") or car.Name) :: string]
	local rig = car:FindFirstChild("Car Rig")
	local chassis, engine = rig and rig:FindFirstChild("Chassis"), rig and rig:FindFirstChild("Engine")
	if not (small and chassis and chassis:IsA("BasePart") and engine) then return end
	for _, motor in engine:GetChildren() do
		local base = if motor:IsA("CylindricalConstraint") then motor.Attachment0 else nil
		if not (motor:IsA("CylindricalConstraint") and base) then continue end
		local rest = (if motor.Name:sub(6, 6) == "F" then small.front else small.rear) - chassis.CFrame:PointToObjectSpace(base.WorldPosition).Y
		motor.LowerLimit, motor.UpperLimit = math.max(motor.LowerLimit, rest - small.Down), math.min(motor.UpperLimit, rest + small.Up)
	end
end






function CarWheelFit.Apply(car: Model)
	local fit = CARS[(car:GetAttribute("SaveId") or car.Name) :: string]
	local rig = car:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	local wheels, engine = rig and rig:FindFirstChild("Wheels"), rig and rig:FindFirstChild("Engine")
	if not (chassis and chassis:IsA("BasePart") and wheels and engine) then return end
	for _, holder in wheels:GetChildren() do
		local wheel = holder:FindFirstChild("Wheel")
		local motor = engine:FindFirstChild(holder.Name .. "Motor")
		if not (wheel and wheel:IsA("BasePart") and motor and motor:IsA("CylindricalConstraint")) then continue end
		local base, hub = motor.Attachment0, motor.Attachment1
		if not (base and hub) then continue end
		local axle = fit and (if holder.Name:sub(6, 6) == "F" then fit.front else fit.rear)
		local side = math.sign(chassis.CFrame:PointToObjectSpace(wheel.Position).X)
		local backwards = hub.WorldAxis:Dot(base.WorldSecondaryAxis) < 0
		if axle or backwards then
			local tuck = if axle then chassis.CFrame.RightVector * side * axle.Tuck else Vector3.zero
			local spun = CFrame.new(wheel.Position) * CFrame.fromAxisAngle(chassis.CFrame.UpVector, math.pi) * CFrame.new(-wheel.Position)
			local held: { [WeldConstraint]: BasePart } = {}
			for _, weld in car:GetDescendants() do
				if not weld:IsA("WeldConstraint") then continue end
				local part = if weld.Part0 == wheel then weld.Part1 elseif weld.Part1 == wheel then weld.Part0 else nil
				if part then held[weld] = part end
			end

			local places: { [BasePart]: CFrame } = {}
			for weld, part in held do
				weld.Enabled = false
				places[part] = if part.Transparency < 1 then part.CFrame - tuck elseif backwards then spun * part.CFrame else part.CFrame
			end
			if backwards then wheel.CFrame = spun * wheel.CFrame end
			for weld, part in held do
				part.CFrame = places[part]
				local fresh = Instance.new("WeldConstraint")
				fresh.Name = weld.Name
				fresh.Part0, fresh.Part1 = wheel, part
				fresh.Parent = weld.Parent
				weld:Destroy()
			end
		end
		if axle then
			local from = chassis.CFrame:PointToObjectSpace(base.WorldPosition).Y
			motor.UpperLimit = math.min(motor.UpperLimit, axle.Rest + axle.Room - GIVE - from)
		end
	end
end

return CarWheelFit
