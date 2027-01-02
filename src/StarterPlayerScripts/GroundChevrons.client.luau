


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapMarkers = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapMarkers"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))

local CHEVRON = MapMarkers.CHEVRON
local GOLD = MapMarkers.GOLD
local TURN = 90

local PLATES, PLATES_LOW = 10, 6
local GAP = 8
local SPEED = 10
local LEAD = 4
local LIFT = 0.06
local GROUND = 231.5
local LOOK_EVERY = 0.4
local ARROW_RANGE = 40

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GroundChevrons"

type Plate = { Part: BasePart, Image: ImageLabel, Id: number?, LookAt: number, Hit: Vector3, Normal: Vector3, Shade: number }
local function HiddenPart(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.Transparency = name, size, 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	return part
end
local plates: { Plate } = {}
for i = 1, PLATES do
	local part = HiddenPart("Chevron", Vector3.new(6, 0.05, 6))
	local face = Instance.new("SurfaceGui")
	face.Face, face.LightInfluence, face.Brightness, face.MaxDistance = Enum.NormalId.Top, 0, 2, 120
	face.SizingMode, face.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 20
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.Size, image.Rotation, image.Image, image.ImageTransparency = 1, UDim2.fromScale(1, 1), TURN, CHEVRON, 1
	image.Parent = face
	face.Parent = part
	part.Parent = folder
	plates[i] = { Part = part, Image = image, LookAt = 0, Hit = Vector3.zero, Normal = Vector3.yAxis, Shade = 1 }
end

local spotAt: Vector3?
local THING, PERSON = 4, 6.2
local spotLift = THING
local screen = Instance.new("ScreenGui")
screen.Name, screen.DisplayOrder, screen.ResetOnSpawn, screen.Enabled = "GuideArrow", 1, false, false
local arrowImage = Instance.new("ImageLabel")
arrowImage.BackgroundTransparency, arrowImage.AnchorPoint, arrowImage.Rotation, arrowImage.Image = 1, Vector2.new(0.5, 0.5), 180, CHEVRON
arrowImage.Parent = screen
screen.Parent = PlayerGui



for _, plate in plates do plate.Image.ImageColor3 = GOLD end
arrowImage.ImageColor3 = GOLD


local low = false
local okSettings, userSettings = pcall(function() return UserSettings():GetService("UserGameSettings") end)
local function ReadQuality()
	local level = if okSettings then userSettings.SavedQualityLevel.Value else 0
	low = level >= 1 and level <= 4
	for _, plate in plates do plate.Id = nil end
end
ReadQuality()
if okSettings then userSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(ReadQuality) end



local points: { Vector2 }?
local left: { number } = {}

local function Measure(new: { Vector2 }?)
	points = new
	table.clear(left)
	for _, plate in plates do plate.LookAt = 0 end
	if not new then return end
	left[#new] = 0
	for i = #new - 1, 1, -1 do left[i] = left[i + 1] + (new[i + 1] - new[i]).Magnitude end
end


local function Remaining(route: { Vector2 }, leg: number, here: Vector2): number
	local best, studs = math.huge, left[leg]
	for i = math.max(leg - 1, 1), math.min(leg + 4, #route - 1) do
		local a, ab = route[i], route[i + 1] - route[i]
		local t = if ab.Magnitude > 0 then math.clamp((here - a):Dot(ab) / ab:Dot(ab), 0, 1) else 0
		local off = (a + ab * t - here).Magnitude
		if off < best then best, studs = off, left[i] - ab.Magnitude * t end
	end
	return studs
end


local function PointAt(route: { Vector2 }, leg: number, studs: number): Vector2
	for i = math.max(leg - 1, 1), #route - 1 do
		if left[i + 1] <= studs then
			return route[i + 1]:Lerp(route[i], math.min((studs - left[i + 1]) / math.max(left[i] - left[i + 1], 0.001), 1))
		end
	end
	return route[#route]
end




local params = RaycastParams.new()
params.RespectCanCollide = true
params.IgnoreWater = true
local function Ground(at: Vector2, level: number): (Vector3, Vector3)
	local from, bottom = level + 5, level - 9
	for _ = 1, 3 do
		local hit = workspace:Raycast(Vector3.new(at.X, from, at.Y), Vector3.new(0, bottom - from, 0), params)
		if not hit then break end
		if hit.Instance.Anchored and not hit.Instance:FindFirstAncestor("Spawned Cars") then return hit.Position, if hit.Normal.Y > 0.5 then hit.Normal else Vector3.yAxis end
		from = hit.Position.Y - 0.1
	end
	return Vector3.new(at.X, GROUND, at.Y), Vector3.yAxis
end



local STEP_UP = 1.5
local function Stand(route: { Vector2 }, leg: number, studs: number, level: number): (Vector3, Vector3)
	local hit, up = Ground(PointAt(route, leg, studs), level)
	if low then return hit, up end
	local on, onUp = Ground(PointAt(route, leg, math.max(studs - SPEED * LOOK_EVERY, 0)), level)
	local rise = on.Y - (hit.Y - (up.X * (on.X - hit.X) + up.Z * (on.Z - hit.Z)) / up.Y)
	if rise > 0.1 and rise < STEP_UP then return on, onUp end
	return hit, up
end

local moving: { BasePart }, frames: { CFrame } = {}, {}

local function Lay(route: { Vector2 }, leg: number, root: BasePart, move: boolean)
	local now = os.clock()
	local total = Remaining(route, leg, Vector2.new(root.Position.X, root.Position.Z))
	local travel = if low then 0 else now * SPEED
	local count = if low then PLATES_LOW else PLATES
	local reach = LEAD + count * GAP
	local pulse = if low then 0.2 + 0.2 * math.sin(now * 2.5) else 0


	local nearest = (total - LEAD + travel) // GAP
	local level = root.Position.Y - 3
	table.clear(moving)
	table.clear(frames)
	for i = 1, PLATES do
		local id = nearest - i + 1
		local plate = plates[if i <= count then id % count + 1 else i]
		local studs = id * GAP - travel
		local ahead = total - studs
		local seen = if i <= count and studs > 0
			then math.min((ahead - LEAD) / 6, (reach - ahead) / GAP, studs / 5, 1) * (0.9 - pulse)
			else 0
		local shade = math.round((1 - math.max(seen, 0)) * 25) / 25
		if shade ~= plate.Shade then
			plate.Shade = shade
			plate.Image.ImageTransparency = shade
		end
		if i > count or studs <= 0 or not (move or plate.Id ~= id) then continue end
		local at = PointAt(route, leg, studs)
		if plate.Id ~= id or now >= plate.LookAt then
			plate.LookAt = now + LOOK_EVERY
			plate.Id = id
			plate.Hit, plate.Normal = Stand(route, leg, studs, level)
		end
		local hit, up = plate.Hit, plate.Normal
		level = hit.Y
		local way = PointAt(route, leg, math.max(studs - 2, 0)) - PointAt(route, leg, studs + 2)
		if way.Magnitude < 0.01 then continue end

		local y = hit.Y - (up.X * (at.X - hit.X) + up.Z * (at.Y - hit.Z)) / up.Y
		local right = Vector3.new(way.X, 0, way.Y):Cross(up).Unit
		table.insert(moving, plate.Part)
		table.insert(frames, CFrame.fromMatrix(Vector3.new(at.X, y, at.Y) + up * LIFT, right, up))
	end
	if #moving > 0 then workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end




local function Free(): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and root and humanoid) or humanoid.Health <= 0 or character:GetAttribute("Downed") then return nil end
	if not MapMarkers.Shown() or player:GetAttribute("HudCovered") or player:GetAttribute("InCreator")
		or player:GetAttribute("InHouseOf") or PlayerGui:FindFirstChild("KickedOut") then return nil end
	return root, humanoid
end

local function Leading(route: { Vector2 }): boolean
	if player:GetAttribute("GuidedRoute") then return true end
	local job = MapMarkers.Job
	return job ~= nil and (route[#route] - job).Magnitude < 2
end

local walker: BasePart?
local function Check()
	local root, humanoid = Free()
	local route = MapMarkers.Route()
	local show = root ~= nil and humanoid ~= nil and humanoid.SeatPart == nil and route ~= nil and Leading(route)
	walker = if show then root else nil
	folder.Parent = if show then workspace else nil

	local spot = player:GetAttribute("GuideSpot")
	local near = root ~= nil and not player:GetAttribute("PromptsCovered")
		and typeof(spot) == "Vector3" and (spot - root.Position).Magnitude < ARROW_RANGE
	if near and spot ~= spotAt then
		spotLift = THING
		for _, part in workspace:GetPartBoundsInRadius(spot, 1.5) do
			local body = part:FindFirstAncestorOfClass("Model")
			if body and body ~= player.Character and body:FindFirstChildOfClass("Humanoid") then spotLift = PERSON end
		end
	end
	spotAt = if near then spot else nil
	screen.Enabled = near
end

local CLOSE, CLOSE_PERSON = 8, 18
local MOST = 64
local BOB = 1.1

local function PlaceArrow(spot: Vector3)
	local camera = workspace.CurrentCamera
	local at = camera:WorldToScreenPoint(spot + Vector3.new(0, spotLift - 0.4 * math.cos(os.clock() * 2 * math.pi / BOB), 0))
	arrowImage.Visible = at.Z > 0
	if at.Z <= 0 then return end

	local size = math.min(14 + 1.8 * camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView / 2)) * math.max(at.Z, 4)), MOST)
	local under = TopStack.Under(at.X, at.Y, size)
	local character = player.Character

	local close = character ~= nil and (character:GetPivot().Position - spot).Magnitude < (if spotLift == PERSON then CLOSE_PERSON else CLOSE)
	if under > 0 and character and (close or character:GetAttribute("GunAiming")) then arrowImage.Visible = false end
	arrowImage.Size = UDim2.fromOffset(size, size)
	arrowImage.Position = UDim2.fromOffset(at.X, at.Y + under)
end

local checked, moved, drawn = 0, 0, 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now - checked > 0.15 then
		checked = now
		Check()
	end
	if spotAt then PlaceArrow(spotAt) end
	local root = walker
	if not (root and root.Parent) then return end
	if low and now - drawn < 0.1 then return end
	drawn = now
	local route, leg = MapMarkers.Route()
	if route ~= points then
		Measure(route)
		moved = 0
	end
	if not (route and leg) then
		folder.Parent = nil
		walker = nil
		return
	end
	local move = not low or now - moved > LOOK_EVERY
	if move then moved = now end
	Lay(route, leg, root, move)
end)
