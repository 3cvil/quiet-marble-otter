



local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local PHONE = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local FAR = if PHONE then 170 else 240
local BACK = 25
local GOODS = if PHONE then 50 else 75
local EVERY = 0.4
local CLOSE = 120
local STEPS, STEP = 4, 0.08
local USUAL = math.tan(math.rad(35))

type Person = { Was: { [any]: number }, Hidden: boolean, Turn: number, Link: RBXScriptConnection?, Far: number, Back: number }
local people: { [Model]: Person } = {}

local function Add(model: Instance?)
	if not model or not model:IsA("Model") or people[model] or Players:GetPlayerFromCharacter(model) then return end
	people[model] = { Was = {}, Hidden = false, Turn = 0, Far = FAR, Back = FAR - BACK }
end

local function AddGoods(model: Instance)
	if not model:IsA("Model") or people[model] then return end
	people[model] = { Was = {}, Hidden = false, Turn = 0, Far = GOODS, Back = GOODS - 5 }
end

local function Note(person: Person, thing: any)
	if (thing:IsA("BasePart") or thing:IsA("Decal")) and thing.LocalTransparencyModifier < 1 and not person.Was[thing] then
		person.Was[thing] = thing.LocalTransparencyModifier
	end
end

local function Fade(model: Model, person: Person, hide: boolean, atOnce: boolean?)
	person.Hidden = hide
	person.Turn += 1
	local turn = person.Turn
	if hide then
		for _, thing in model:GetDescendants() do Note(person, thing) end
		person.Link = model.DescendantAdded:Connect(function(thing)
			Note(person, thing)
			if person.Was[thing] then (thing :: any).LocalTransparencyModifier = 1 end
		end)
	elseif person.Link then
		person.Link:Disconnect()
		person.Link = nil
	end
	for i = if atOnce then STEPS else 1, STEPS do
		local shown = if hide then 1 - i / STEPS else i / STEPS
		for thing, was in person.Was do thing.LocalTransparencyModifier = 1 - (1 - was) * shown end
		if i < STEPS then task.wait(STEP) end
		if person.Turn ~= turn then return end
	end
	if not hide then table.clear(person.Was) end
end

local city = workspace:WaitForChild("City")
city.DescendantAdded:Connect(function(thing)
	if thing:IsA("Humanoid") then Add(thing.Parent) end
end)
for _, thing in city:GetDescendants() do
	if thing:IsA("Humanoid") then Add(thing.Parent) end
end
CollectionService:GetInstanceAddedSignal("Idler"):Connect(Add)
for _, model in CollectionService:GetTagged("Idler") do Add(model) end
CollectionService:GetInstanceAddedSignal("ShopGoods"):Connect(AddGoods)
for _, model in CollectionService:GetTagged("ShopGoods") do AddGoods(model) end

while true do
	local camera = workspace.CurrentCamera
	local from, zoom = camera.CFrame.Position, math.tan(math.rad(camera.FieldOfView / 2)) / USUAL
	for model, person in people do
		if not model:IsDescendantOf(workspace) then
			if person.Link then person.Link:Disconnect() end
			person.Turn += 1
			for thing, was in person.Was do thing.LocalTransparencyModifier = was end
			people[model] = nil
			continue
		end
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
		local at: Vector3
		if root and root:IsA("BasePart") then at = root.Position elseif person.Far == GOODS then at = model:GetPivot().Position else continue end
		local away = (at - from).Magnitude * zoom
		if not person.Hidden and away > person.Far then task.spawn(Fade, model, person, true)
		elseif person.Hidden and away < person.Back then
			task.spawn(Fade, model, person, false, away < (if person.Far == GOODS then 25 else CLOSE))
		end
	end
	task.wait(EVERY)
end
