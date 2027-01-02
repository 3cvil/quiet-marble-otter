


local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local CallFace = {}

local LOOKS = { "BasePart", "DataModelMesh", "Decal", "Shirt", "Pants", "ShirtGraphic", "BodyColors", "CharacterMesh", "SurfaceAppearance",
	"Attachment", "WrapTarget", "WrapLayer", "Accoutrement", "Humanoid", "HumanoidDescription", "Model", "Folder" }
local FPS = 20

local function Keep(object: Instance): boolean
	if object:IsA("BackpackItem") then return false end
	for _, class in LOOKS do
		if object:IsA(class) then return true end
	end
	return false
end

function CallFace.Copy(character: Model): Model?
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = was
	if not copy then return nil end
	for _, object in copy:GetDescendants() do
		if object:IsA("BasePart") then
			object.Anchored = true
			object.CanCollide = false
			object.LocalTransparencyModifier = 0
		elseif object:IsA("Humanoid") then
			object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			object.BreakJointsOnDeath = false
			object.EvaluateStateMachine = false
		end
		if not Keep(object) then object:Destroy() end
	end
	return copy
end

local RANGE = 110
CallFace.MOVED = 40
local SCENE_LOOKS = { "Decal", "DataModelMesh", "SurfaceAppearance" }


function CallFace.Scene(character: Model, count: number): Model?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil end
	local centre = root.Position
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local found = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, RANGE, params) do
		if part.Transparency > 0.9 or part:IsA("Terrain") then continue end
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then continue end

		local offset = part.CFrame:PointToObjectSpace(centre)
		local half = part.Size / 2
		local near = offset - Vector3.new(math.clamp(offset.X, -half.X, half.X), math.clamp(offset.Y, -half.Y, half.Y), math.clamp(offset.Z, -half.Z, half.Z))
		local sizes = { part.Size.X, part.Size.Y, part.Size.Z }
		table.sort(sizes)
		table.insert(found, { Part = part, Score = sizes[2] * sizes[3] / (near.Magnitude + 6) ^ 2 })
	end
	table.sort(found, function(a, b) return a.Score > b.Score end)
	local scene = Instance.new("Model")
	for i = 1, math.min(count, #found) do
		local copy = found[i].Part:Clone()
		if not copy then continue end
		for _, object in copy:GetChildren() do
			local keep = false
			for _, class in SCENE_LOOKS do keep = keep or object:IsA(class) end
			if not keep then object:Destroy() end
		end
		copy.Anchored = true
		copy.Parent = scene
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(centre, Vector3.new(0, -60, 0), rayParams)
	if hit and hit.Instance == workspace.Terrain then
		local ground = Instance.new("Part")
		ground.Anchored = true
		ground.Size = Vector3.new(400, 1, 400)
		ground.Position = hit.Position - Vector3.new(0, 0.6, 0)
		ground.Color = workspace.Terrain:GetMaterialColor(if hit.Material == Enum.Material.Water then Enum.Material.Sand else hit.Material)
		ground.Material = if hit.Material == Enum.Material.Water then Enum.Material.Sand else hit.Material
		ground.Parent = scene
	end
	scene:SetAttribute("At", root.CFrame)
	return scene
end

local function Parts(character: Instance): { [string]: BasePart }
	local found = {}
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") and not object:FindFirstAncestorWhichIsA("BackpackItem") and object.Parent then
			local key = object.Parent.Name .. "/" .. object.Name
			if object.Parent == character then key = object.Name end
			local n, first = 1, key
			while found[key] do
				n += 1
				key = first .. n
			end
			found[key] = object
		end
	end
	return found
end


local function Light(frame: ViewportFrame)
	local day = math.clamp((math.sin((Lighting.ClockTime - 6) / 12 * math.pi) + 0.15) / 0.5, 0, 1)
	frame.BackgroundColor3 = Color3.fromRGB(22, 26, 42):Lerp(Color3.fromRGB(142, 154, 170), day)
	frame.Ambient = Color3.fromRGB(96, 98, 122):Lerp(Color3.fromRGB(150, 155, 165), day)
	frame.LightColor = Color3.fromRGB(120, 120, 140):Lerp(Color3.fromRGB(255, 244, 225), day)
	frame.LightDirection = -Lighting:GetSunDirection() * (if day > 0 then 1 else -1)
end



function CallFace.Show(frame: ViewportFrame, copy: Model, live: () -> Model?, scenery: () -> Model?, showing: () -> boolean): () -> ()
	local world = Instance.new("WorldModel")
	copy.Parent = world
	world.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 55
	camera.Parent = frame
	frame.CurrentCamera = camera

	local mine = Parts(copy)
	local from: Model? = nil
	local theirs: { [string]: BasePart } = {}
	local scene: Model?, shown: Model? = nil, nil
	local nextScan, left = 0, 0
	local facing = Vector3.new(0, 0, -1)
	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = { copy }
	local loop = RunService.RenderStepped:Connect(function(dt)
		left -= dt
		if left > 0 or not showing() then return end
		left = 1 / FPS
		local now = os.clock()
		local character = live()
		if character ~= from or now > nextScan then
			from, nextScan = character, now + 2
			theirs = if character then Parts(character) else {}
			Light(frame)
			local newest = scenery()
			if newest and newest ~= scene then
				scene = newest
				if shown then shown:Destroy() end
				shown = newest:Clone()
				shown.Parent = world
			end
		end
		local base = theirs.HumanoidRootPart
		local root = mine.HumanoidRootPart
		if base and base.Parent then
			for key, part in mine do
				local real = theirs[key]
				if real and real.Parent then part.CFrame = real.CFrame end
			end
		elseif root and shown then
			local at = shown:GetAttribute("At") :: CFrame
			if (root.Position - at.Position).Magnitude > 1 then
				local shift = at * root.CFrame:Inverse()
				for _, part in mine do part.CFrame = shift * part.CFrame end
			end
		end
		local head = mine.Head
		local at = (if head then head.Position else Vector3.new(0, 1.5, 0)) + Vector3.new(0, -0.15, 0)

		local drift = Vector3.new(math.noise(now * 0.35, 1) * 0.3, math.noise(now * 0.3, 7) * 0.2, 0)

		local look = if head then head.CFrame.LookVector * Vector3.new(1, 0, 1) else facing
		if look.Magnitude > 0.1 then facing = facing:Lerp(look.Unit, 0.35) end
		if facing.Magnitude < 0.1 then facing = look.Unit end
		local arm = facing.Unit * 3.4 + Vector3.new(0, 0.2, 0) + drift
		local wall = world:Raycast(at, arm * 1.1, rayParams)
		if wall then arm = arm.Unit * math.max(wall.Distance - 0.3, 1.2) end
		camera.CFrame = CFrame.lookAt(at + arm, at)
	end)
	return function()
		loop:Disconnect()
		world:Destroy()
		camera:Destroy()
	end
end

return CallFace
