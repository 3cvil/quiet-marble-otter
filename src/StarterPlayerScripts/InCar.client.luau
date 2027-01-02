

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarExit = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarExit"))
local GetIn = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GetIn"))

local LocalPlayer = Players.LocalPlayer
local TAG_ABOVE_ROOF = 0.9
local STILL_HERE = 9

type Rider = { Car: Model, Chassis: BasePart, Parts: { BasePart | Decal }, Tag: BillboardGui?, TagWas: Vector3?, Out: boolean?, Added: RBXScriptConnection }
local riders: { [Model]: Rider } = {}

local function Drawn(object: Instance): boolean
	return object:IsA("BasePart") or object:IsA("Decal")
end

local function Show(character: Model)
	local rider = riders[character]
	if not rider then return end
	riders[character] = nil
	rider.Added:Disconnect()
	for _, part in rider.Parts do part.LocalTransparencyModifier = 0 end
	if rider.Tag and rider.TagWas then rider.Tag.StudsOffsetWorldSpace = rider.TagWas end
end

local function Hide(character: Model, seat: BasePart, car: Model, chassis: BasePart)
	Show(character)
	local parts = {}
	for _, object in character:GetDescendants() do
		if Drawn(object) then table.insert(parts, object) end
	end
	local rider: Rider = { Car = car, Chassis = chassis, Parts = parts, Added = character.DescendantAdded:Connect(function(object)
		if Drawn(object) then table.insert(parts, object :: any) end
	end) }
	local head = character:FindFirstChild("Head") :: BasePart?
	local tag = head and head:FindFirstChild("NametagGUI")
	if head and tag and tag:IsA("BillboardGui") then
		local headAt = chassis.CFrame:PointToObjectSpace(seat.CFrame.Position).Y + 2.5
		rider.Tag, rider.TagWas = tag, tag.StudsOffsetWorldSpace
		local lift = CarExit.Shape(car, chassis).Top + TAG_ABOVE_ROOF - headAt - tag.StudsOffset.Y
		tag.StudsOffsetWorldSpace = Vector3.new(0, math.max(lift, 0), 0)
	end
	riders[character] = rider
end

local function Watch(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 30) :: Humanoid?
	if not humanoid then return end
	local last: BasePart? = nil
	local function Changed()
		local seat = humanoid.SeatPart
		local car, chassis = CarExit.CarOf(seat)
		if car and chassis and seat and not car:GetAttribute("Bike") then Hide(character, seat, car, chassis) else Show(character) end
		local left = last
		last = if car then seat else nil
		if player ~= LocalPlayer or seat or not left or humanoid.Health <= 0 or character:GetAttribute("SwappingSeat") then return end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not left:IsDescendantOf(workspace) or (root.Position - left.Position).Magnitude > STILL_HERE then return end
		task.defer(function()
			if humanoid.SeatPart or not left:IsDescendantOf(workspace) then return end
			local spot = CarExit.Spot(left, character)
			if spot then character:PivotTo(spot) end
		end)
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Changed)
	character.Destroying:Once(function() Show(character) end)
	Changed()
end

local function Added(player: Player)
	player.CharacterAdded:Connect(function(character) Watch(player, character) end)
	if player.Character then Watch(player, player.Character) end
end
Players.PlayerAdded:Connect(Added)
for _, player in Players:GetPlayers() do task.spawn(Added, player) end



local riding: Model? = nil
local panes: { BasePart } = {}
local low, high = Vector3.zero, Vector3.zero
local clear = false
local function SeeOut(rider: Rider?)
	local car = if rider then rider.Car else nil
	if car ~= riding then
		for _, pane in panes do pane.LocalTransparencyModifier = 0 end
		if riding then riding:SetAttribute("SeeOut", nil) end
		table.clear(panes)
		riding, clear = car, false
		low, high = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in if car then car:GetDescendants() else {} do
			if not (part:IsA("BasePart") and part:GetAttribute("Glass")) then continue end
			local at, half = (rider :: Rider).Chassis.CFrame:ToObjectSpace(part.CFrame), part.Size / 2
			local reach = at.XVector:Abs() * half.X + at.YVector:Abs() * half.Y + at.ZVector:Abs() * half.Z
			low, high = low:Min(at.Position - reach), high:Max(at.Position + reach)
			table.insert(panes, part)
		end
	end
	if not rider then return end
	local at = rider.Chassis.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
	local inside = at.X > low.X and at.X < high.X and at.Z > low.Z and at.Z < high.Z and at.Y > 0 and at.Y < high.Y
	if inside == clear then return end
	clear = inside
	for _, pane in panes do pane.LocalTransparencyModifier = if inside then 1 else 0 end
	rider.Car:SetAttribute("SeeOut", if inside then true else nil)
end



local lookedAt = 0
RunService:BindToRenderStep("InCarHide", Enum.RenderPriority.Last.Value, function()
	local all = os.clock() - lookedAt > 0.25
	if all then lookedAt = os.clock() end
	for character, rider in riders do
		if not character:IsDescendantOf(workspace) then
			Show(character)
			continue
		end
		local out = character:GetAttribute("LeaningOut") == true
		if rider.Out ~= out or (not out and (all or character == LocalPlayer.Character)) then
			for _, part in rider.Parts do
				local want = if out and not GetIn.Below[part.Name] then 0 else 1
				if part.LocalTransparencyModifier ~= want then part.LocalTransparencyModifier = want end
			end
			rider.Out = out
		end
	end
	SeeOut(if LocalPlayer.Character then riders[LocalPlayer.Character] else nil)
end)

GetIn.Start()
