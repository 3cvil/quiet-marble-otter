


local Options = require(script.Parent:WaitForChild("CharacterOptions"))
local Outfits = require(script.Parent:WaitForChild("Outfits"))
local HairFit = require(script.Parent:WaitForChild("HairFit"))

local BUILD_JOINTS = { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local LIMBS = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local STANDARD_HEAD = Options.Heads[1].Scale

local BodyShape = {}


function BodyShape.Base(instance: Instance, name: string, current: any): any
	local value = instance:GetAttribute(name)
	if value == nil then
		instance:SetAttribute(name, current)
		value = current
	end
	return value
end
local Base = BodyShape.Base



function BodyShape.Mark(character: Model, a)
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		local mesh = handle and handle:FindFirstChildOfClass("SpecialMesh")
		local id = mesh and tonumber(string.match(mesh.MeshId, "%d+$"))
		for _, slot in if id then { "Watch", "Ear", "Audio", "Glasses" } else {} do
			local item = Outfits.Get(a[slot])
			if item and item.Mesh == id then handle:SetAttribute("Worn", if item.Band then "Band" elseif slot == "Watch" or slot == "Glasses" then slot else "Ear") end
		end
	end
end

local function FitWorn(character: Model, worn: string, grow: Vector3)
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		local mesh = handle and handle:GetAttribute("Worn") == worn and handle:FindFirstChildOfClass("SpecialMesh")
		if mesh then mesh.Scale = Base(handle, "BaseScale", mesh.Scale) * grow end
	end
end


function BodyShape.FitWatch(character: Model, width: number, bodyScale: number?)
	FitWorn(character, "Watch", Vector3.new(width, 1, width) * (bodyScale or 1))
end

function BodyShape.SetBuild(character: Model, width: number)
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if not torso then return end
	torso.Size = Base(torso, "BaseSize", torso.Size) * Vector3.new(width, 1, 1)
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name) :: BasePart?
		if limb then limb.Size = Base(limb, "BaseSize", limb.Size) * Vector3.new(width, 1, width) end
	end

	for _, name in BUILD_JOINTS do
		local joint = torso:FindFirstChild(name) :: Motor6D?
		if joint then
			local c0 = Base(joint, "BaseC0", joint.C0)
			local c1 = Base(joint, "BaseC1", joint.C1)
			joint.C0 = c0 + Vector3.new(c0.X * (width - 1), 0, 0)
			joint.C1 = c1 + Vector3.new(c1.X * (width - 1), 0, 0)
		end
	end
	BodyShape.FitWatch(character, width)

	local worn = character:FindFirstChild("Wearables")
	for _, shoe in if worn then worn:GetChildren() else {} do
		local weld, mesh = shoe:FindFirstChildOfClass("Weld"), shoe:FindFirstChildOfClass("SpecialMesh")
		if not weld or not mesh or not weld.Part0 or not string.find(weld.Part0.Name, " Leg$") then continue end
		local c0 = Base(weld, "BaseC0", weld.C0)
		mesh.Scale = Base(shoe, "BaseScale", mesh.Scale) * Vector3.new(width, 1, width)
		weld.C0 = c0 + Vector3.new(c0.X, 0, c0.Z) * (width - 1)
	end
end




function BodyShape.FitHair(character: Model, headScale: Vector3, bodyScale: number?)
	local ratio = headScale / STANDARD_HEAD

	local grow = math.max(1, ratio.X, ratio.Y, ratio.Z) * 1.07 * (bodyScale or 1)
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle") :: BasePart?
		if handle and handle:FindFirstChild("HairAttachment") then
			local mesh = handle:FindFirstChildOfClass("SpecialMesh")
			if mesh then
				mesh.Scale = Base(handle, "BaseScale", mesh.Scale) * grow
			else
				handle.Size = Base(handle, "BaseSize", handle.Size) * grow
			end
		end
	end
	FitWorn(character, "Band", Vector3.one * grow)
	FitWorn(character, "Ear", Vector3.new(ratio.X, 1, 1) * (bodyScale or 1))
	FitWorn(character, "Glasses", ratio:Max(Vector3.one) * (bodyScale or 1))
end



function BodyShape.FitMask(character: Model, a, headScale: Vector3)
	local mask, hat = Outfits.Get(a.Mask), Outfits.Get(a.Hat)

	local onHead = (mask and mask.Field == "HatAccessory") or (hat and hat.HidesHair)
	local onFace = mask and mask.Field ~= "HatAccessory"
	if not onHead and not onFace then return end
	local grow = (headScale / STANDARD_HEAD):Max(Vector3.one)
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle") :: BasePart?
		local mesh = handle and handle:FindFirstChildOfClass("SpecialMesh")
		local ours = handle and not handle:GetAttribute("Worn") and ((onHead and handle:FindFirstChild("HatAttachment"))
			or (onFace and (handle:FindFirstChild("FaceFrontAttachment") or handle:FindFirstChild("FaceCenterAttachment"))))
		if handle and mesh and ours then mesh.Scale = Base(handle, "BaseScale", mesh.Scale) * grow
		elseif handle and ours then handle.Size = Base(handle, "BaseSize", handle.Size) * grow end
	end
end


function BodyShape.SetHead(character: Model, headScale: Vector3)
	local head = character:FindFirstChild("Head")
	local mesh = head and head:FindFirstChildOfClass("SpecialMesh")
	if mesh then mesh.Scale = headScale end
	BodyShape.FitHair(character, headScale)
end


local function WornBeard(a): boolean
	local beard: any = Options.Get("FacialHair", a.FacialHair, true)
	return beard ~= nil and beard.Accessory == true and not Outfits.HidesFace(a)
end


local function FitBeard(character: Model, a, headScale: Vector3)
	if not WornBeard(a) or Outfits.Get(a.Mask) then return end
	local grow = (headScale / STANDARD_HEAD):Max(Vector3.one)
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle") :: BasePart?
		local mesh = handle and handle:FindFirstChildOfClass("SpecialMesh")
		if not handle or not mesh or handle:GetAttribute("Worn") then continue end
		if handle:FindFirstChild("FaceFrontAttachment") or handle:FindFirstChild("FaceCenterAttachment") then mesh.Scale = Base(handle, "BaseScale", mesh.Scale) * grow end
	end
end

local hairAt: { [number]: number } = {}
for i, id in HairFit.Hairs do hairAt[id] = i end


function BodyShape.HidesHair(a): boolean
	if Outfits.HidesHair(a) then return true end
	local at = hairAt[a.Hair]
	for _, worn in { a.Hat, a.Mask } do
		local marks = HairFit.Worn[worn]
		if at and marks and string.sub(marks, at, at) == "x" then return true end
	end
	return false
end

local HOOD = Color3.fromRGB(17, 17, 17)
function BodyShape.Description(a): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	local skin = Color3.fromHex(a.Skin)
	local legs = if a.Pants == 0 then Options.JeansColour else skin
	d.HeadColor, d.LeftArmColor, d.RightArmColor = if Outfits.Hooded(a) then HOOD else skin, skin, skin
	d.TorsoColor = if a.Shirt == 0 then Options.TeeColour else skin
	d.LeftLegColor, d.RightLegColor = legs, legs
	d.Shirt, d.Pants = a.Shirt, a.Pants
	d.HairAccessory = if a.Hair == 0 or BodyShape.HidesHair(a) then "" else tostring(a.Hair)
	for field, ids in Outfits.AccessoryFields(a) do
		(d :: any)[field] = ids
	end
	if WornBeard(a) then d.FaceAccessory = if d.FaceAccessory == "" then tostring(a.FacialHair) else `{d.FaceAccessory},{a.FacialHair}` end
	return d
end


function BodyShape.HairTint(a): Vector3
	local hair: any = Options.Get("Hair", a.Hair, true)
	if not hair or not hair.Skin then return Vector3.one end
	local own, painted = Color3.fromHex(a.Skin), Color3.fromHex(hair.Skin)
	return Vector3.new(math.min(own.R / painted.R, 1), math.min(own.G / painted.G, 1), math.min(own.B / painted.B, 1))
end

function BodyShape.DyeHair(character: Model, a)
	local hex = a.HairColour
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle") :: BasePart?

		local mesh = handle and handle:FindFirstChild("HairAttachment") and not handle:GetAttribute("Worn") and handle:FindFirstChildOfClass("SpecialMesh")
		if handle and mesh then
			local texture = Base(mesh, "BaseTexture", mesh.TextureId)
			if hex == "Natural" then
				mesh.TextureId = texture
				mesh.VertexColor = BodyShape.HairTint(a)
			else
				mesh.TextureId = ""
				mesh.VertexColor = Vector3.one
				handle.Color = Color3.fromHex(hex)
				handle.Material = Enum.Material.SmoothPlastic
			end
		end
	end
end


function BodyShape.Fit(character: Model, a)
	local head = character:FindFirstChild("Head")
	if not head then return end
	character:ScaleTo(1)
	local face = head:FindFirstChild("face")
	if face and face:IsA("Decal") then
		face.Texture = Outfits.GrillFace(a) or "rbxassetid://" .. (if a.Face == 0 then Options.Faces[1].Id else a.Face)
	end
	local beard = head:FindFirstChild("FacialHair") :: Decal?
	local drawn: any = Options.Get("FacialHair", a.FacialHair or 0, true)
	if (a.FacialHair or 0) == 0 or (drawn and drawn.Accessory) then
		if beard then beard:Destroy() end
	else
		if not beard then
			local new = Instance.new("Decal")
			new.Name = "FacialHair"
			new.Face = Enum.NormalId.Front
			new.ZIndex = 2
			new.Parent = head
			beard = new
		end
		(beard :: Decal).Texture = "rbxassetid://" .. a.FacialHair
	end
	local headScale = Options.Get("Head", a.Head, true).Scale
	BodyShape.Mark(character, a)
	BodyShape.SetHead(character, headScale)
	BodyShape.FitMask(character, a, headScale)
	FitBeard(character, a, headScale)
	BodyShape.DyeHair(character, a)
	BodyShape.SetBuild(character, Options.Get("Build", a.Build, true).Width)
	character:ScaleTo(Options.Get("Height", a.Height, true).Scale)
end

return BodyShape
