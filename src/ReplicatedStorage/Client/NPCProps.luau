--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tools = ReplicatedStorage:WaitForChild("Tools")
local NPCActs = require(script.Parent:WaitForChild("NPCActs"))

local folder = Instance.new("Folder")
folder.Name = "NPCProps_Local"
folder.Parent = workspace



local BAG, BAG_MESH = "rbxassetid://13945854384", Vector3.new(1.811, 1.964, 3.345)
local BAG_LONG, BAG_WIDE = 2.65, 1.34
local BAG_TALL = 1.4
local LIMP = 0.14
local SHUT = 0.8

local BUNDLES = {
	{ -0.32, -0.08, 12, 8 }, { 0.3, 0.1, -20, -6 }, { 0, -0.16, 78, 10 }, { -0.62, 0.12, 40, -8 },
	{ 0.62, -0.1, 25, 6 }, { 0.05, 0.16, -65, -12 }, { -0.3, 0.1, 100, 14 }, { 0.36, -0.12, 60, -14 },
}
local BUNDLE_DEEP, BUNDLE_RISE = 0.42, 0.44

export type Props = { Gun: Tool?, GunName: string?, Bag: BasePart?, Cash: BasePart?, Bundles: { BasePart }? }

local NPCProps = {}

local function Quiet(part: BasePart)
	part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
end


local function MakeGun(name: string): Tool?
	local weapon = require(ReplicatedStorage:WaitForChild("SaveIds")).Tool(name)
	local gun = weapon and weapon:Clone()
	local handle = gun and gun:FindFirstChild("Handle")
	if not gun or not handle then return nil end
	gun:RemoveTag("Gun")
	for _, child in gun:GetDescendants() do
		if child:IsA("BasePart") then
			child.Anchored = child == handle
			Quiet(child)
		elseif child:IsA("BaseScript") then
			child:Destroy()
		end
	end
	return gun
end

local function MakeBag(): BasePart
	local made = ReplicatedStorage:FindFirstChild("HoldupBag")
	local bag: BasePart = if made and made:IsA("MeshPart") then made:Clone() else Instance.new("Part")
	bag.Name = "Bag"
	bag.Color = Color3.fromRGB(38, 40, 44)
	bag.Material = Enum.Material.Fabric
	bag.Anchored = true
	Quiet(bag)
	if not bag:IsA("MeshPart") then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = BAG
		mesh.Parent = bag
	end
	return bag
end

local function MakeCash(): BasePart?
	local loot = Tools:FindFirstChild("LaunderingLoot")
	local money = loot and loot:FindFirstChild("Dirty Money")
	local handle = money and money:FindFirstChild("Handle")
	if not handle then return nil end
	local cash = handle:Clone() :: BasePart
	for _, child in cash:GetChildren() do
		if not child:IsA("DataModelMesh") then child:Destroy() end
	end
	cash.Anchored = true
	Quiet(cash)
	return cash
end

local function Place(part: BasePart?, at: CFrame?)
	if not part then return end
	if at then part.CFrame = at end
	local parent = if at then folder else nil
	if part.Parent ~= parent then part.Parent = parent end
end


local function ShowBag(props: Props, root: CFrame, frame: NPCActs.Frame)
	local at, full, open = frame.Bag, frame.BagFull, frame.BagOpen
	local bag = props.Bag
	if not bag then return end
	if at then
		local mouth = NPCActs.Mouth(full)
		local size = Vector3.new(BAG_WIDE * (1 + LIMP * (1 - full)) * (SHUT + (1 - SHUT) * open), mouth * BAG_TALL, BAG_LONG)
		if (bag.Size - size).Magnitude > 0.004 then
			bag.Size = size
			local mesh = bag:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh.Scale = size / BAG_MESH end
		end
		bag.Transparency = frame.BagFade
		Place(bag, root * at * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(0, math.rad(90), 0))
	else
		Place(bag, nil)
	end
	local bundles = props.Bundles
	if not bundles then
		if not at or full < 0.05 then return end
		bundles = {}
		for _ in BUNDLES do
			local bundle = MakeCash()
			if bundle then table.insert(bundles :: { BasePart }, bundle) end
		end
		props.Bundles = bundles
	end
	for i, bundle in bundles :: { BasePart } do

		local up = math.clamp(full * #BUNDLES - i + 1, 0, 1) * open
		local spot = BUNDLES[i]
		bundle.Transparency = frame.BagFade
		Place(bundle, if at and up > 0 then root * at * CFrame.new(spot[1], NPCActs.Mouth(full) - BUNDLE_DEEP + BUNDLE_RISE * up, spot[2])
			* CFrame.Angles(math.rad(spot[4]), math.rad(spot[3]), 0) else nil)
	end
end


function NPCProps.Show(props: Props, root: CFrame, gunName: string?, frame: NPCActs.Frame)
	local gun, cash = frame.Gun, frame.Cash
	if gunName and props.GunName ~= gunName then
		if props.Gun then props.Gun:Destroy() end
		props.Gun, props.GunName = MakeGun(gunName), gunName
	end
	local tool = props.Gun
	if tool then
		local handle = tool:FindFirstChild("Handle") :: BasePart
		if gun and tool.Parent == folder then
			handle.CFrame = root * gun
		elseif gun then

			tool:PivotTo(root * gun * handle.CFrame:ToObjectSpace(tool:GetPivot()))
			tool.Parent = folder
		elseif tool.Parent then
			tool.Parent = nil
		end
	end
	if frame.Bag and not props.Bag then props.Bag = MakeBag() end
	if cash and not props.Cash then props.Cash = MakeCash() end
	ShowBag(props, root, frame)
	Place(props.Cash, cash and root * cash)
end

function NPCProps.Clear(props: Props)
	if props.Gun then props.Gun:Destroy() end
	if props.Bag then props.Bag:Destroy() end
	if props.Cash then props.Cash:Destroy() end
	for _, bundle in props.Bundles or {} do bundle:Destroy() end
	table.clear(props :: any)
end

return NPCProps
