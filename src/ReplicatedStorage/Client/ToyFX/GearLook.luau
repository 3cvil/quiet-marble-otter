--!strict




local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Base = require(script.Parent:WaitForChild("Base"))
local Kit = Base.Kit

local GearLook = {}
local V, rgb = Vector3.new, Color3.fromRGB
local SHELL = "rbxassetid://131012657102345"
local FAR = 450
local LIMBS = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local DROP = { "LuaSourceContainer", "ProximityPrompt", "Sound", "LayerCollector", "Tool", "Constraint", "BodyMover", "Animator", "ForceField", "ParticleEmitter", "Trail", "Beam", "ClickDetector", "Highlight", "Light" }
local WIDE, THIN = 1.75, 0.15

type Squashed = { Part: BasePart, At: CFrame, Size: Vector3, Mesh: SpecialMesh?, Scale: Vector3 }
type Looks = {
	Body: Model, Shown: string?, Like: number?, Thing: { any }, Copy: Model?, Links: { { Real: BasePart, Copy: BasePart } }, Flat: { Squashed }, Since: number, Hidden: boolean, Failed: number,
}
local all: { [Model]: Looks } = {}




local function Copy(from: Model, scale: number): Model?
	local archivable = from.Archivable
	from.Archivable = true
	local copy = from:Clone()
	from.Archivable = archivable
	if not copy or not copy:FindFirstChild("Torso") then
		if copy then copy:Destroy() end
		return nil
	end
	for name in copy:GetAttributes() do copy:SetAttribute(name, nil) end
	for _, tag in copy:GetTags() do copy:RemoveTag(tag) end
	if math.abs(copy:GetScale() - scale) > 0.01 then copy:ScaleTo(scale) end
	for _, thing in copy:GetDescendants() do
		for _, class in DROP do
			if thing:IsA(class) then thing:Destroy() break end
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.BreakJointsOnDeath, humanoid.RequiresNeck, humanoid.EvaluateStateMachine = false, false, false
		humanoid.HealthDisplayType, humanoid.DisplayDistanceType = Enum.HumanoidHealthDisplayType.AlwaysOff, Enum.HumanoidDisplayDistanceType.None
	end
	for _, part in copy:GetDescendants() do
		if part:IsA("Motor6D") then part:Destroy()
		elseif part:IsA("BasePart") then
			for _, tag in part:GetTags() do part:RemoveTag(tag) end
			part.CanCollide, part.CanTouch, part.CanQuery, part.Massless, part.LocalTransparencyModifier = false, false, false, true, 0
		elseif part:IsA("Decal") then part.LocalTransparencyModifier = 0 end
	end
	copy.Name = "GearLook"
	return copy
end

local function Hide(one: Looks, hidden: boolean)
	if not hidden and not one.Hidden then return end
	one.Hidden = hidden
	for _, child in one.Body:GetChildren() do
		if child:IsA("Tool") then continue end
		for _, thing in { child, table.unpack(child:GetDescendants()) } do
			if thing:IsA("BasePart") or thing:IsA("Decal") then (thing :: any).LocalTransparencyModifier = if hidden then 1 else 0 end
		end
	end
end



local function Clear(one: Looks)
	for _, thing in one.Thing do thing:Destroy() end
	if one.Copy then one.Copy:Destroy() end
	one.Thing, one.Copy, one.Links, one.Flat, one.Shown, one.Like = {}, nil, {}, {}, nil, nil
	Hide(one, false)
end

local function Bubble(one: Looks, size: number)
	local ball = Kit.Make("Part", { Name = "Bubble", Shape = Enum.PartType.Ball, Size = Vector3.one * size, Material = Enum.Material.Glass, Color = rgb(190, 232, 255), Transparency = 0.82, Reflectance = 0.12,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, Base.Holder())
	local face = Kit.Make("BillboardGui", { Adornee = ball, Size = UDim2.fromScale(size * 1.04, size * 1.04), LightInfluence = 0.2, Brightness = 1.3, MaxDistance = FAR, AlwaysOnTop = false }, ball)
	Kit.Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = SHELL, ImageTransparency = 0.1 }, face)
	one.Thing = { ball }
end
local function Ice(one: Looks, scale: number)
	local block = Kit.Make("Part", { Name = "Ice", Size = V(5, 6.6, 3.8) * scale, Material = Enum.Material.Glass, Color = rgb(150, 214, 245), Transparency = 0.42, Reflectance = 0.1,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, Base.Holder())
	local crystals = Base.Piece("Ice", nil)
	if crystals then
		crystals:ScaleTo(scale)
		block.Transparency = 1
	end
	Kit.Emitter("Mist", block, 7, Base.Low(), { Texture = Kit.SMOKE, Enabled = true, LightEmission = 0.3, LightInfluence = 0.5, Color = ColorSequence.new(rgb(226, 244, 255)), Size = Kit.Fades(0, 1.5, 1, 4), Transparency = Kit.Fades(0, 1, 0.3, 0.75, 1, 1),
		Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.5, 1.5), Acceleration = V(0, -1, 0), SpreadAngle = Vector2.new(180, 180) })
	one.Thing = { block, crystals }
end

local function Pancake(one: Looks, root: BasePart, scale: number)
	local copy = Copy(one.Body, scale)
	if not copy then return end
	local old = copy:FindFirstChild("HumanoidRootPart")
	local frame = root.CFrame * CFrame.new(0, -3 * scale, 0)

	for _, thing in one.Body:GetChildren() do
		local mine = copy:FindFirstChild(thing.Name)
		if thing:IsA("BasePart") and mine and mine:IsA("BasePart") and mine ~= old then mine.CFrame = thing.CFrame end
	end
	if old then old:Destroy() end

	local head = copy:FindFirstChild("Head")
	local round = head and head:FindFirstChildOfClass("SpecialMesh")
	if head and head:IsA("BasePart") and round and round.MeshType ~= Enum.MeshType.FileMesh then
		local disc = Kit.Make("Part", { Name = "Head", Size = V(1.2, 1.25, 1.25) * scale, Color = head.Color, Material = head.Material, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true,
			CFrame = head.CFrame * CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis, Vector3.xAxis) })
		Kit.Make("SpecialMesh", { MeshType = Enum.MeshType.Cylinder }, disc)
		for _, face in head:GetChildren() do
			if face:IsA("Decal") then face.Face, face.Parent = Enum.NormalId.Right, disc end
		end
		head:Destroy()
		disc.Parent = copy
	end
	for _, part in copy:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		if mesh and mesh.MeshType ~= Enum.MeshType.FileMesh then mesh = nil end
		table.insert(one.Flat, { Part = part, At = frame:ToObjectSpace(part.CFrame), Size = part.Size, Mesh = mesh, Scale = if mesh then mesh.Scale else Vector3.one })
	end
	for _, joint in copy:GetDescendants() do if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then joint:Destroy() end end
	for _, squashed in one.Flat do squashed.Part.Anchored = true end
	copy.Parent = Base.Holder()
	one.Copy = copy
end
local function Squash(one: Looks, root: BasePart, wide: number, thin: number)
	local frame = root.CFrame * CFrame.new(0, -3 * one.Body:GetScale() + 0.05, 0)
	for _, part in one.Flat do
		local at = part.At

		local function Side(axis: Vector3): number return wide + (thin - wide) * math.abs(axis.Y) end
		local by = V(Side(at.RightVector), Side(at.UpVector), Side(at.LookVector))
		if part.Mesh then part.Mesh.Scale = part.Scale * by else part.Part.Size = part.Size * by end
		part.Part.CFrame = frame * (CFrame.new(at.X * wide, at.Y * thin, at.Z * wide) * at.Rotation)
	end
end

local function Double(one: Looks, like: number, scale: number)
	local other = Players:GetPlayerByUserId(like)
	local copy = if other and other.Character then Copy(other.Character, scale) else nil
	if not copy then return end
	local root = copy:FindFirstChild("HumanoidRootPart")
	if root then root:Destroy() end
	for _, name in LIMBS do
		local real, mine = one.Body:FindFirstChild(name), copy:FindFirstChild(name)
		if not (mine and mine:IsA("BasePart")) then continue end
		if real and real:IsA("BasePart") then
			mine.Anchored = true
			mine.CFrame = real.CFrame
			table.insert(one.Links, { Real = real, Copy = mine })
		else
			mine:Destroy()
		end
	end
	copy.Parent = Base.Holder()
	one.Copy = copy
end



local clock = 0
local function Show(one: Looks): boolean
	local body = one.Body
	local root = body:FindFirstChild("HumanoidRootPart")
	local gear = body:GetAttribute("Gear") :: string?
	local like = body:GetAttribute("LooksLike") :: number?
	if not body:IsDescendantOf(workspace) or not (root and root:IsA("BasePart")) or gear == nil and like == nil then return false end
	local at = root.CFrame
	if Base.Far(at.Position) > FAR then
		if one.Shown or one.Like then Clear(one) end
		return true
	end
	local scale = body:GetScale()
	if one.Shown ~= gear or one.Like ~= like then
		if clock < one.Failed then return true end
		Clear(one)
		one.Shown, one.Like, one.Since = gear, like, clock
		if gear == "Bubble" then Bubble(one, 7.6 * scale)
		elseif gear == "Ice" then Ice(one, scale)
		elseif gear == "Flat" then Pancake(one, root, scale) end
		if like and gear ~= "Flat" then
			Double(one, like, scale)
			if not one.Copy then
				one.Like, one.Failed = nil, clock + 1
			end
		end
	end
	local t = clock - one.Since
	if gear == "Bubble" and one.Thing[1] then
		local ball = one.Thing[1] :: BasePart
		local size = 7.6 * scale * math.min(0.3 + t * 3, 1)

		local a, b = 1 + math.sin(t * 5.2) * 0.035, 1 + math.sin(t * 4.1 + 2) * 0.035
		ball.Size = Vector3.one * size
		ball.CFrame = CFrame.new(at.Position)
		local face = ball:FindFirstChildOfClass("BillboardGui")
		if face then

			local eye = Base.Eye() - at.Position
			local far, front = eye.Magnitude, size / 2 + 0.2
			face.Enabled = far > front + 2
			if face.Enabled then
				local smaller = size * 1.04 * (far - front) / far
				face.StudsOffsetWorldSpace = eye.Unit * front
				face.Size = UDim2.fromScale(smaller * a, smaller * b)
			end
		end
	elseif gear == "Ice" and one.Thing[1] then
		for _, thing in one.Thing do thing:PivotTo(at * CFrame.new(0, 0.25 * scale, 0)) end
	elseif gear == "Flat" and one.Copy then

		local thin = if t < 0.07 then 1 + (THIN * 0.6 - 1) * t / 0.07 else THIN * (1 - 0.4 * math.exp(-(t - 0.07) * 9) * math.cos((t - 0.07) * 26))
		if t < 1.2 or t % 1 < 0.05 then Squash(one, root, 1 + (WIDE - 1) * (1 - thin) / (1 - THIN), thin) end
	end
	if one.Copy then
		Hide(one, true)
		for _, link in one.Links do link.Copy.CFrame = link.Real.CFrame end

		local head = body:FindFirstChild("Head")
		local inside = head ~= nil and head:IsA("BasePart") and Base.Far(head.Position) < 1.6
		one.Copy.Parent = if inside then nil else Base.Holder()
	end
	return true
end

local STEP = "GearLook"
local running = false
function GearLook.Step(dt: number)
	clock += dt
	for body, one in all do
		local ok, more = pcall(Show, one)
		if not ok then warn("[GearLook]", more) end
		if not ok or not more then
			all[body] = nil
			pcall(Clear, one)
		end
	end
	if not next(all) and running then
		running = false
		RunService:UnbindFromRenderStep(STEP)
	end
end

function GearLook.Add(body: Model)
	if not all[body] then all[body] = { Body = body, Shown = nil, Like = nil, Thing = {}, Copy = nil, Links = {}, Flat = {}, Since = 0, Hidden = false, Failed = 0 } end
	if running or Base.ByHand then return end
	running = true

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, GearLook.Step)
end

return GearLook
