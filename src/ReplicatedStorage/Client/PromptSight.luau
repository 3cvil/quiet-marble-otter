


local PromptSight = {}

local WALL_HEIGHT = 7
local WALL_WIDTH = 2
local AT_PROMPT = 1.25
local OWN_SIZE = 16
local LOOKS = 10

function PromptSight.Position(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if not parent then return nil end
	if parent:IsA("Attachment") then return parent.WorldPosition end
	return if parent:IsA("PVInstance") then parent:GetPivot().Position else nil
end

local function Tall(part: BasePart): boolean
	local cf, size = part.CFrame, part.Size
	local x, y, z = math.abs(cf.RightVector.Y), math.abs(cf.UpVector.Y), math.abs(cf.LookVector.Y)
	if x * size.X + y * size.Y + z * size.Z < WALL_HEIGHT then return false end

	local width = if y >= x and y >= z then math.max(size.X, size.Z) elseif x >= z then math.max(size.Y, size.Z) else math.max(size.X, size.Y)
	return width >= WALL_WIDTH
end



local function Behind(part: BasePart, target: Vector3, from: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { part }
	return workspace:Raycast(target, from - target, params) ~= nil
end

function PromptSight.Wall(from: Vector3, prompt: ProximityPrompt, character: Instance?): BasePart?
	local target = PromptSight.Position(prompt)
	if not target then return nil end
	local ignore: { Instance } = { prompt.Parent :: Instance }
	if character then table.insert(ignore, character) end

	local own: Model? = nil
	local model = prompt:FindFirstAncestorWhichIsA("Model")
	while model and model ~= workspace do
		local size = model:GetExtentsSize()
		if math.max(size.X, size.Y, size.Z) >= OWN_SIZE then break end
		own = model
		model = model:FindFirstAncestorWhichIsA("Model")
	end
	if own then table.insert(ignore, own) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	for _ = 1, LOOKS do
		local hit = workspace:Raycast(from, target - from, params)
		if not hit then return nil end
		local part = hit.Instance
		if part:IsA("BasePart") and part.Anchored and part.CanCollide and part.Transparency < 0.9
			and Tall(part) and not part:FindFirstAncestor("Spawned Cars") and not part:FindFirstAncestor("TB_SodaFridge")
			and ((hit.Position - target).Magnitude > AT_PROMPT or Behind(part, target, from)) then
			return part
		end
		params:AddToFilter(part)
	end
	return nil
end

return PromptSight
