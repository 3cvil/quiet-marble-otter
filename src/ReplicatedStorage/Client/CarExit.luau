


local CarExit = {}

local GAP = 1.7
local BODY = Vector3.new(2.6, 4.2, 1.6)
local STEP = 4.5

local function IsBody(part: Instance): boolean
	return part:IsA("BasePart") and part.Transparency < 0.95 and part.Name ~= "Engine"
end


local shapes: { [Model]: { Half: number, Top: number } } = setmetatable({}, { __mode = "k" }) :: any
function CarExit.Shape(car: Model, chassis: BasePart): { Half: number, Top: number }
	local known = shapes[car]
	if known then return known end
	local half, top = chassis.Size.X / 2, chassis.Size.Y / 2
	for _, part in car:GetDescendants() do
		if IsBody(part) then
			local at, size = chassis.CFrame:ToObjectSpace(part.CFrame), part.Size / 2
			local wide = math.abs(at.RightVector.X) * size.X + math.abs(at.UpVector.X) * size.Y + math.abs(at.LookVector.X) * size.Z
			local tall = math.abs(at.RightVector.Y) * size.X + math.abs(at.UpVector.Y) * size.Y + math.abs(at.LookVector.Y) * size.Z
			if math.abs(at.Position.X) < 12 and math.abs(at.Position.Y) < 12 and math.abs(at.Position.Z) < 20 then
				half = math.max(half, math.abs(at.Position.X) + wide)
				top = math.max(top, at.Position.Y + tall)
			end
		end
	end
	known = { Half = math.min(half, 8), Top = math.min(top, 9) }
	shapes[car] = known
	return known
end


function CarExit.CarOf(seat: Instance?): (Model?, BasePart?)
	if not (seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat"))) then return nil, nil end
	local rig = if seat.Parent and seat.Parent.Name == "PassengerSeats" then seat.Parent.Parent else seat.Parent
	local car = rig and rig.Name == "Car Rig" and rig.Parent
	local chassis = rig and rig:FindFirstChild("Chassis")
	if car and car:IsA("Model") and chassis and chassis:IsA("BasePart") then return car, chassis end
	return nil, nil
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true
local room = OverlapParams.new()
room.FilterType = Enum.RaycastFilterType.Exclude
room.RespectCanCollide = true

local function FeetToRoot(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then return 3 end
	return root.Size.Y / 2 + humanoid.HipHeight + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
end


local function Standing(from: Vector3, at: Vector3, turn: CFrame, up: number): CFrame?
	local ground = workspace:Raycast(at + Vector3.yAxis * STEP, -Vector3.yAxis * (STEP * 2 + up), rays)
	if not ground or ground.Normal.Y < 0.6 then return nil end
	local stand = Vector3.new(at.X, ground.Position.Y + up, at.Z)
	if #workspace:GetPartBoundsInBox(turn + stand + Vector3.yAxis * 0.4, BODY, room) > 0 then return nil end
	if workspace:Raycast(from, stand + Vector3.yAxis - from, rays) then return nil end
	return turn + stand
end

function CarExit.Spot(seat: BasePart, character: Model): CFrame?
	local car, chassis = CarExit.CarOf(seat)
	if not car or not chassis or not (chassis.Position.Magnitude < 1e5) then return nil end
	local shape = CarExit.Shape(car, chassis)
	local ignore: { Instance } = { car, character }
	rays.FilterDescendantsInstances, room.FilterDescendantsInstances = ignore, ignore

	local look = chassis.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then look = chassis.CFrame.UpVector * Vector3.new(1, 0, 1) end
	local turn = CFrame.lookAlong(Vector3.zero, look.Unit)
	local across = (seat.Position - chassis.Position):Dot(turn.RightVector)
	local side = if math.abs(across) > 0.3 then math.sign(across) elseif seat:GetAttribute("ExitLeft") == true then -1 else 1
	local up = FeetToRoot(character)

	local base = seat.Position - Vector3.yAxis * math.max(0, seat.Position.Y - chassis.Position.Y - 2)
	local from = base + Vector3.yAxis * 1.5
	local middle = base - turn.RightVector * across
	for _, way in { side, -side } do
		for _, along in { 0, 1.5, -1.5, 3, -3 } do
			local at = middle + turn.RightVector * way * (shape.Half + GAP) + turn.LookVector * along
			local spot = Standing(from, at, turn, up)
			if spot then return spot end
		end
	end

	local tall = math.max(shape.Top, if chassis.CFrame.UpVector.Y < 0.5 then shape.Half else 0)
	return turn + middle * Vector3.new(1, 0, 1) + Vector3.yAxis * (chassis.Position.Y + tall + up + 0.2)
end

return CarExit
