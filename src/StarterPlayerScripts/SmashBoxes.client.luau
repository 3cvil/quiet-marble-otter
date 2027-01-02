--!strict


local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local ATMDamage = require(Client:WaitForChild("ATMDamage"))
local DentSheet = require(Client:WaitForChild("DentSheet"))
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local TAG = "SmashBox"
local SEEN = 160
local REACH = 9

local player = Players.LocalPlayer



type Bent = { Says: string, Mesh: MeshPart?, Drawing: boolean, Welds: { [Weld]: CFrame } }
local bent: { [BasePart]: Bent } = {}

local function Straighten(sheet: BasePart, one: Bent)
	if one.Mesh then one.Mesh:Destroy() end
	for weld, rest in one.Welds do weld.C0 = rest end
	sheet.LocalTransparencyModifier = 0
	bent[sheet] = nil
end


local function Settle(sheet: BasePart, one: Bent, face: CFrame, depth: (number, number) -> number)
	local out = face.LookVector
	for _, weld in sheet:GetDescendants() do
		if not weld:IsA("Weld") or weld.Part0 ~= sheet or not weld.Part1 then continue end
		local rest = one.Welds[weld] or weld.C0
		one.Welds[weld] = rest
		local place = rest * weld.C1:Inverse()
		local half, least = weld.Part1.Size / 2, math.huge
		for _, corner in { Vector3.zero, half, -half, Vector3.new(half.X, half.Y, -half.Z), Vector3.new(-half.X, half.Y, half.Z) } do
			local on = face:PointToObjectSpace(place * corner)
			least = math.min(least, depth(on.X, on.Y))
		end
		weld.C0 = CFrame.new(-out * math.max(least, 0)) * rest
	end
end

local function Draw(sheet: BasePart)
	local face, size = sheet:GetAttribute("SmashFace"), sheet:GetAttribute("SmashSize")
	local damage, marks = sheet:GetAttribute("Smash"), sheet:GetAttribute("SmashDents")
	local one = bent[sheet]
	if type(marks) ~= "string" or marks == "" or typeof(face) ~= "CFrame" or typeof(size) ~= "Vector2" or type(damage) ~= "number" then
		if one then Straighten(sheet, one) end
		return
	end
	local says = marks .. damage
	if one and (one.Drawing or one.Says == says) then return end
	local new: Bent = one or { Says = "", Mesh = nil, Drawing = false, Welds = {} }
	bent[sheet], new.Drawing, new.Says = new, true, says
	local dents = DentSheet.Read(marks)
	local mesh = DentSheet.Draw(dents, size, damage / 100, sheet.Color)
	new.Drawing = false
	if bent[sheet] ~= new or not sheet:IsDescendantOf(workspace) then
		if mesh then mesh:Destroy() end
		return
	end
	if not mesh then return end
	mesh.Material, mesh.MaterialVariant, mesh.Reflectance = sheet.Material, sheet.MaterialVariant, sheet.Reflectance
	mesh.CFrame = sheet.CFrame * face
	local hold = Instance.new("WeldConstraint")
	hold.Part0, hold.Part1, hold.Parent = sheet, mesh, mesh
	mesh.Parent = sheet
	if new.Mesh then new.Mesh:Destroy() end
	new.Mesh = mesh
	sheet.LocalTransparencyModifier = 1
	Settle(sheet, new, face, function(x, y) return DentSheet.Depth(dents, size, damage / 100, x, y) end)
end

local function Near(sheet: BasePart): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and sheet:IsDescendantOf(workspace) and (sheet.Position - camera.CFrame.Position).Magnitude < SEEN
end


local function Machine(sheet: BasePart)
	local damage = sheet:GetAttribute("Smash")
	if sheet:GetAttribute("Machine") and type(damage) == "number" and sheet.Parent then ATMDamage.Show(sheet.Parent :: Model, sheet, damage) end
end

local watched: { [Instance]: { RBXScriptConnection } } = {}

local function Watch(sheet: Instance)
	if not sheet:IsA("BasePart") or watched[sheet] then return end
	local links = {}
	watched[sheet] = links
	table.insert(links, sheet:GetAttributeChangedSignal("Smash"):Connect(function()
		local damage, face = sheet:GetAttribute("Smash"), sheet:GetAttribute("SmashFace")
		if not sheet:GetAttribute("Machine") or type(damage) ~= "number" or damage <= 0 or typeof(face) ~= "CFrame" then return end
		local marks = DentSheet.Read(sheet:GetAttribute("SmashDents") :: string?)
		local last = marks[#marks]
		ATMDamage.Struck(sheet.CFrame * face * CFrame.new(if last then last.X else 0, if last then last.Y else 0, -0.05), damage)
		Machine(sheet)
	end))
	local function Changed()
		task.defer(function()
			if Near(sheet) or bent[sheet] then Draw(sheet) end
		end)
	end
	table.insert(links, sheet:GetAttributeChangedSignal("Smash"):Connect(Changed))
	table.insert(links, sheet:GetAttributeChangedSignal("SmashDents"):Connect(Changed))
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(Watch)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(sheet)
	for _, link in watched[sheet] or {} do link:Disconnect() end
	watched[sheet] = nil
end)
for _, sheet in CollectionService:GetTagged(TAG) do Watch(sheet) end



local THEME: any = UIStyle.Current()
local WHITE = Color3.new(1, 1, 1)
local gui = UIStyle.Make("BillboardGui", { Name = "SmashTip", ResetOnSpawn = false, AlwaysOnTop = true, Enabled = false, LightInfluence = 0, MaxDistance = 40,
	Size = UDim2.fromOffset(150, 44), Parent = player:WaitForChild("PlayerGui") }) :: BillboardGui
local box = UIStyle.Make("Frame", { Name = "Box", Size = UDim2.fromScale(1, 1), Parent = gui })
UIStyle.Dress(box, THEME.HudBox or THEME.Small)
UIStyle.Label("Smash it open", 16, { Name = "What", Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
local track = UIStyle.Make("Frame", { Name = "Track", BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0,
	Position = UDim2.new(0, 10, 1, -12), Size = UDim2.new(1, -20, 0, 5), Parent = box })
local bar = UIStyle.Make("Frame", { Name = "Bar", BackgroundColor3 = Color3.fromRGB(176, 28, 32), BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track })


local function Armed(character: Model): boolean
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and (tool:HasTag("Gun") or MeleeConfig.Of(tool) ~= nil and tool.Name ~= "Fists")
end

local function AtOne(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (character :: Model):GetAttribute("Downed") or player:GetAttribute("PromptsCovered") or player:GetAttribute("InMenu") then return nil end
	local armed = Armed(character :: Model)
	local best: BasePart?, least = nil :: BasePart?, REACH
	for _, sheet in CollectionService:GetTagged(TAG) do
		if not sheet:IsA("BasePart") or not sheet:IsDescendantOf(workspace) then continue end
		local away = (sheet.Position - root.Position).Magnitude
		local face, smash = sheet:GetAttribute("SmashFace"), sheet:GetAttribute("Smash")
		if away >= least or typeof(face) ~= "CFrame" or type(smash) ~= "number" or smash >= 100 then continue end
		if smash == 0 and sheet:GetAttribute("Machine") and not armed then continue end
		if (sheet.CFrame * face):PointToObjectSpace(root.Position).Z < 0 then best, least = sheet, away end
	end
	return best
end

local turn = 0
while true do
	local sheet = AtOne()
	gui.Enabled = sheet ~= nil
	if sheet then
		gui.Adornee = sheet
		local size, face = sheet:GetAttribute("SmashSize"), sheet:GetAttribute("SmashFace") :: CFrame
		local up = if typeof(size) == "Vector2" then size.Y * (if sheet:GetAttribute("Machine") then -0.5 else 0.3) else 0
		gui.StudsOffsetWorldSpace = (sheet.CFrame * face).LookVector * 0.3 + Vector3.new(0, up, 0)
		bar.Size = UDim2.fromScale((sheet:GetAttribute("Smash") :: number) / 100, 1)
	end
	turn += 1
	ATMDamage.Step()
	if turn % 8 == 0 then
		for _, one in CollectionService:GetTagged(TAG) do
			if not one:IsA("BasePart") then continue end
			if Near(one) then
				if one:GetAttribute("SmashDents") then Draw(one) end
				Machine(one)
			elseif bent[one] and not bent[one].Drawing then
				Straighten(one, bent[one])
			end
		end
		for gone, one in bent do
			if not gone:IsDescendantOf(workspace) and not one.Drawing then bent[gone] = nil end
		end
	end
	task.wait(0.15)
end
