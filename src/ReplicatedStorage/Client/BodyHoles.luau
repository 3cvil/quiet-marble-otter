--!strict


local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BodyHoles = {}

local PICTURE = "rbxassetid://99225264373970"
local BLOOD = Color3.new(5, 0.3, 0.25)
local ACROSS = 5
local EACH = 12
local LASTS = 90
local FADE = 4
local HEAD = 0.61

type Hole = { Part: BasePart, Decal: Decal, On: BasePart, Body: Model, Humanoid: Humanoid?, Health: number, At: number }
local holes: { Hole } = {}
local most = if UserInputService.TouchEnabled then 24 else 60
local running: RBXScriptConnection? = nil

local function Remove(index: number)
	(table.remove(holes, index) :: Hole).Part:Destroy()
end

local function Tidy()
	local now = os.clock()
	for index = #holes, 1, -1 do
		local hole = holes[index]
		local person, age = hole.Humanoid, now - hole.At
		if person and person.Health < hole.Health then hole.Health = person.Health end
		local healed = person and person.Health > hole.Health and person.Health >= person.MaxHealth
		if age > LASTS or healed or not hole.On:IsDescendantOf(workspace) then
			Remove(index)
			continue
		end

		local unseen = math.max(hole.On.Transparency, hole.On.LocalTransparencyModifier)
		hole.Decal.Transparency = math.max(unseen, math.clamp((age - LASTS + FADE) / FADE, 0, 1))
	end
	if #holes == 0 and running then
		running:Disconnect()
		running = nil
	end
end



function BodyHoles.Place(size: Vector3, round: boolean, at: Vector3, facing: Vector3, across: number): (Vector3?, Vector3?)
	if round then
		if math.abs(facing.Y) > 0.7 then return nil, nil end
		local flat = Vector3.new(at.X, 0, at.Z)
		if flat.Magnitude < 0.05 then return nil, nil end
		local way = flat.Unit
		return way * HEAD + Vector3.new(0, math.clamp(at.Y, -0.4, 0.4), 0), way
	end
	local room = size / 2 - Vector3.one * (across / 2)
	local function Within(value: number, side: number, limit: number): number
		return if math.abs(side) > 0.5 then value else math.clamp(value, -math.max(limit, 0), math.max(limit, 0))
	end
	return Vector3.new(Within(at.X, facing.X, room.X), Within(at.Y, facing.Y, room.Y), Within(at.Z, facing.Z, room.Z)), facing
end


function BodyHoles.Add(on: BasePart, body: Model, at: Vector3, facing: Vector3, width: number, folder: Instance)
	if on.Name == "HumanoidRootPart" then
		local torso = body:FindFirstChild("Torso")
		if not torso or not torso:IsA("BasePart") then return end
		on = torso
	end
	if on.Parent ~= body or on.Transparency >= 1 then return end
	local across = width * ACROSS
	local round = on.Name == "Head" and on.Size.X > 1.5
	local place, way = BodyHoles.Place(on.Size, round, on.CFrame:PointToObjectSpace(at), on.CFrame:VectorToObjectSpace(facing), across)
	if not place or not way then return end

	local count, oldest = 0, nil
	for index, hole in holes do
		if hole.Body == body then
			count += 1
			oldest = oldest or index
		end
	end
	if count >= EACH and oldest then Remove(oldest) elseif #holes >= most then Remove(1) end

	local part = Instance.new("Part")
	part.Name = "BodyHole"
	part.Size = Vector3.new(across, across, 0.02)
	part.Transparency = 1
	part.Massless, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Front
	decal.Texture, decal.Color3 = PICTURE, BLOOD
	decal.Parent = part
	local up = if math.abs(way.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local turned = CFrame.lookAlong(place + way * 0.004, way, up) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	part.CFrame = on.CFrame * turned
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = on, part, turned
	weld.Parent = part
	part.Parent = folder
	local person = body:FindFirstChildOfClass("Humanoid")
	table.insert(holes, { Part = part, Decal = decal, On = on, Body = body, Humanoid = person, Health = if person then person.Health else 0, At = os.clock() })
	if not running then
		local next = 0
		running = RunService.Heartbeat:Connect(function()
			if os.clock() < next then return end
			next = os.clock() + 0.1
			Tidy()
		end)
	end
end

return BodyHoles
