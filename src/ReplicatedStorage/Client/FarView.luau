--!strict






local LOW, HIGH = 203.3, 204.4
local MIDDLE = Vector2.new(-900, 200)
local FAR = 90
local STREETS = 0.5

local UNDER = { Pavement = 0.2, Road = 0.3, Joint = 0.3, Lot = 0.6, GapFill = 0.8, HoleFill = 0.8, Fill = 0.8 }

local FarView = {}
local wanted: { [string]: number } = {}
local shown = 0
local folder: Folder? = nil
local streets: Folder? = nil
local sea: Part

local function Streets(): Folder
	local all = Instance.new("Folder")
	all.Name = "Streets"
	local city = workspace:FindFirstChild("City")
	for _, name in { "Roads", "Ground", "HoleFill" } do
		local from = city and city:FindFirstChild(name)
		if not from then continue end
		for _, slab in from:GetDescendants() do
			local under = UNDER[slab.Name]
			if not under or not slab:IsA("BasePart") or slab.Transparency < 1 then continue end
			local copy = slab:Clone()
			copy:ClearAllChildren()
			copy.Transparency, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = 0, false, false, false, false
			copy.CFrame -= Vector3.yAxis * under
			copy.Parent = all
		end
	end
	return all
end

local function Build()
	folder = Instance.new("Folder")
	folder.Name = "FarView"
	sea = Instance.new("Part")
	sea.Name = "Sea"
	sea.Anchored, sea.CanCollide, sea.CanTouch, sea.CanQuery, sea.CastShadow = true, false, false, false, false
	sea.Material, sea.Color, sea.Size = Enum.Material.SmoothPlastic, Color3.fromRGB(38, 104, 128), Vector3.new(2048, 1, 2048)
	sea.Reflectance = 0.12
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType, mesh.Scale = Enum.MeshType.Brick, Vector3.new(FAR, 1, FAR)
	mesh.Parent = sea
	sea.Parent = folder
end


function FarView.Show(who: string, share: number)
	wanted[who] = if share > 0 then share else nil
	local most = 0
	for _, one in wanted do most = math.max(most, math.min(one, 1)) end
	if most == shown then return end
	shown = most
	if most == 0 then
		if folder then folder.Parent = nil end
		if streets then streets:Destroy() end
		streets = nil
		return
	end
	if not folder then Build() end
	sea.CFrame = CFrame.new(MIDDLE.X, LOW + (HIGH - LOW) * most - 0.5, MIDDLE.Y)
	if most >= STREETS and not streets then
		streets = Streets()
		streets.Parent = folder
	elseif most < STREETS and streets then
		streets:Destroy()
		streets = nil
	end
	if folder then folder.Parent = workspace end
end

return FarView
