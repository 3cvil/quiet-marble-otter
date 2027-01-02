--!strict













local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local FarCopies = {}

local TAG, COPY = "TopGone", "FarCopy"
local AWAY = Vector3.new(0, 60000, 0)
local AGAIN = 0.7
local BUDGET = 0.004
local FAR, NEAR = 330, 280
local LOOK_EVERY = 0.25

type House = { Due: number, Away: boolean, On: { RBXScriptConnection } }
local houses: { [Model]: House } = {}


local function Copies(model: Model): { Model }
	local list = if model:HasTag(COPY) then { model } else {}
	for _, thing in model:GetChildren() do
		if thing:IsA("Model") and thing:HasTag(COPY) then table.insert(list, thing) end
	end
	return list
end

function FarCopies.Hide(model: Model)
	for _, copy in Copies(model) do
		local home, were, pivots = copy:GetPivot(), {}, {}
		for _, thing in copy:GetDescendants() do
			if thing:IsA("BasePart") then were[thing] = thing.CFrame elseif thing:IsA("Model") then pivots[thing] = thing.WorldPivot end
		end
		copy:PivotTo(home + AWAY)
		for part, at in were do part.CFrame = at end
		for inside, at in pivots do inside.WorldPivot = at end
		copy.WorldPivot = home
	end
end

function FarCopies.Renew(model: Model)
	for _, copy in Copies(model) do
		local where = copy.Parent
		if not where then continue end
		copy.Parent = nil
		copy:PivotTo(copy:GetPivot())
		copy.Parent = where
	end
end

local function Add(thing: Instance)
	if not thing:IsA("Model") or houses[thing] then return end
	local house: House = { Due = os.clock() + AGAIN, Away = false, On = {} }
	local function Changed() house.Due = os.clock() + AGAIN end
	house.On = { thing.DescendantAdded:Connect(Changed), thing.DescendantRemoving:Connect(Changed) }
	houses[thing] = house
end
local renewing = false
local function Home(model: Model, house: House)
	house.Away = false
	renewing = true
	FarCopies.Renew(model)
	renewing = false
end
local function Remove(thing: Instance)
	local house = houses[thing :: Model]
	if not house or renewing or thing:HasTag(TAG) and thing:IsDescendantOf(workspace) then return end
	houses[thing :: Model] = nil
	for _, one in house.On do one:Disconnect() end
	if house.Away then FarCopies.Renew(thing :: Model) end
end

function FarCopies.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(Add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(Remove)
	for _, thing in CollectionService:GetTagged(TAG) do Add(thing) end
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since < LOOK_EVERY or not next(houses) then return end
		since = 0
		local began, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
		for model, house in houses do
			local off = (model:GetPivot().Position - eye).Magnitude
			if house.Away and off < NEAR then
				Home(model, house)
			elseif off > FAR and began >= house.Due then
				if house.Away then
					Home(model, house)
					house.Due = began + AGAIN
				else
					house.Due, house.Away = math.huge, true
					FarCopies.Hide(model)
				end
			end
			if os.clock() - began > BUDGET then return end
		end
	end)
end

return FarCopies
