





local Wearables = {}

local FOLDER = "Wearables"

local WRIST = CFrame.new(0, -0.62, 0)

local SHOE_LIFT = 0.02

local function Part(parent: Instance, name: string, size: Vector3, colour: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = colour
	part.Material = material or Enum.Material.SmoothPlastic
	if shape then part.Shape = shape end
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Massless = true
	part.CastShadow = false
	part.Anchored = false
	part.Parent = parent
	return part
end







local SNEAKER = { Left = "rbxassetid://7018365844", Right = "rbxassetid://7018365851", Native = Vector3.new(0.3192, 0.3689, 0.7645) }



local BOOT_FOOT = { Left = "rbxassetid://542892923", Native = Vector3.new(0.6798, 0.3587, 1.1894) }



local function Shoe(left: number, right: number, native: Vector3, size: Vector3, heel: number)
	local mesh = { Left = "rbxassetid://" .. left, Right = "rbxassetid://" .. right, Native = native }
	return { { "Shoe", size, CFrame.new(0, size.Y / 2, heel - size.Z / 2), "Upper", nil, mesh } }
end

local SHOES = {
	SockSlides = Shoe(91107550483135, 122483099573196, Vector3.new(0.7607, 1.0005, 1.1457), Vector3.new(1.22, 1, 1.9), 0.64),
	LowTops = Shoe(131163881412217, 101324265847006, Vector3.new(0.7316, 0.6479, 1.1636), Vector3.new(1.16, 0.75, 1.55), 0.57),
	SkateShoes = Shoe(112698872344403, 140582858579149, Vector3.new(0.7712, 0.6848, 1.2433), Vector3.new(1.16, 0.75, 1.55), 0.57),
	Mids = Shoe(101514463240051, 72039249545778, Vector3.new(1.1126, 0.917, 1.8015), Vector3.new(1.2, 0.8, 1.6), 0.58),
	WorkBoots = Shoe(116041823912800, 133383091696045, Vector3.new(0.9, 0.8192, 1.2689), Vector3.new(1.18, 0.95, 1.7), 0.62),
	ArmyBoots = Shoe(138022860307492, 76669794482456, Vector3.new(0.752, 0.9586, 1.2698), Vector3.new(1.16, 1.1, 1.7), 0.6),
	LeatherBoots = Shoe(135411711945895, 102694971005867, Vector3.new(0.8444, 1.0119, 1.342), Vector3.new(1.16, 1.1, 1.9), 0.62),
	Slides = Shoe(121249024631207, 123263772462728, Vector3.new(0.7607, 0.4362, 1.1457), Vector3.new(1.22, 0.6, 1.85), 0.62),
	HighTops = Shoe(91739916082456, 100900992147943, Vector3.new(0.7596, 0.8612, 1.1848), Vector3.new(1.2, 1.05, 1.65), 0.59),
	CowboyBoots = Shoe(107754427605436, 130819737620108, Vector3.new(0.7826, 1.6201, 1.2458), Vector3.new(1.3, 1.6, 2.1), 0.75),
	Trainer = {
		{ "Shoe", Vector3.new(1.18, 0.54, 1.48), CFrame.new(0, 0.27, -0.2), "Upper", nil, SNEAKER, Enum.Material.Fabric },
	},
	Boot = {
		{ "Boot", Vector3.new(1.22, 0.56, 1.5), CFrame.new(0, 0.28, -0.2), "Upper", nil, BOOT_FOOT, Enum.Material.Fabric },

		{ "Shaft", Vector3.new(1.06, 0.56, 1.06), CFrame.new(0, 0.5, 0.02), "Upper", nil, nil, Enum.Material.Fabric },
	},
	Slide = {

		{ "Sole", Vector3.new(1.14, 0.14, 1.4), CFrame.new(0, 0.07, -0.14), "Sole", nil, SNEAKER },
		{ "Strap", Vector3.new(1.08, 0.2, 0.5), CFrame.new(0, 0.2, -0.3), "Upper" },
		{ "Logo", Vector3.new(0.3, 0.04, 0.2), CFrame.new(0, 0.31, -0.3), "Trim" },
	},
}


local function WatchPieces(side: number)
	return {
		{ "Band", Vector3.new(1.05, 0.14, 1.05), CFrame.new(), "Band" },
		{ "Case", Vector3.new(0.1, 0.42, 0.42), CFrame.new(0.56 * side, 0, 0), "Case", Enum.PartType.Cylinder },
		{ "Face", Vector3.new(0.02, 0.34, 0.34), CFrame.new(0.615 * side, 0, 0), "Face", Enum.PartType.Cylinder },
	}
end




local function EarringPieces(item, headScale: Vector3)
	local size = (item.StudSize or 0.12) * 0.75
	local pieces = {}
	for _, side in { -1, 1 } do
		table.insert(pieces, { if side < 0 then "LeftStud" else "RightStud", Vector3.new(size, size, size),
			CFrame.new(side * (0.5 * headScale.X + size * 0.15), -0.15 * headScale.Y, 0.04 * headScale.Z), "Stud", Enum.PartType.Ball })
	end
	return pieces
end


local EARBUDS = { Left = "rbxassetid://4295966491", Texture = "rbxassetid://4307122081", Native = Vector3.new(1.385, 0.4, 0.3) }
local function EarbudPieces(_, headScale: Vector3)
	return { { "Buds", Vector3.new(1.35 * headScale.X / 1.25, 0.4, 0.3), CFrame.new(0, -0.006, -0.062), "Bud", nil, EARBUDS } }
end


local BAND_PIECES = 7
local function HeadphonePieces(_, headScale: Vector3, hair: Vector2?)
	local pieces = {}
	local across, up = 0.5 * headScale.X + 0.13, 0.5 * headScale.Y + 0.14
	if hair then across, up = math.clamp(hair.X + 0.08, across, across + 0.3), math.clamp(hair.Y + 0.03, up, up + 0.5) end
	for _, side in { -1, 1 } do
		local name = if side < 0 then "Left" else "Right"
		local x = side * (across - 0.13)
		table.insert(pieces, { name .. "Pad", Vector3.new(0.12, 0.5, 0.5), CFrame.new(x + side * 0.04, 0, 0), "Pad", Enum.PartType.Cylinder })
		table.insert(pieces, { name .. "Cup", Vector3.new(0.12, 0.44, 0.44), CFrame.new(x + side * 0.14, 0, 0), "Cup", Enum.PartType.Cylinder })
	end
	local function At(i: number): Vector3
		local angle = math.pi * i / BAND_PIECES

		local c, s = math.cos(angle), math.sin(angle)
		return Vector3.new(math.sign(c) * math.abs(c) ^ 0.65 * across, math.max(s, 0) ^ 0.65 * up, 0)
	end
	for i = 1, BAND_PIECES do
		local a, b = At(i - 1), At(i)
		table.insert(pieces, { "Band" .. i, Vector3.new(0.08, (b - a).Magnitude + 0.05, 0.2),
			CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X) - math.pi / 2), "Band" })
	end
	return pieces
end


local function HairSize(character: Model, head: BasePart): Vector2?
	local most = nil
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and (accessory.AccessoryType == Enum.AccessoryType.Hair or accessory.AccessoryType == Enum.AccessoryType.Hat) then
			local at, half = head.CFrame:PointToObjectSpace(handle.Position), handle.Size / 2
			local size = Vector2.new(math.abs(at.X) + half.X, at.Y + half.Y)
			most = if most then most:Max(size) else size
		end
	end
	return most
end
local HEAD = { Earrings = EarringPieces, Earbuds = EarbudPieces, Headphones = HeadphonePieces }
local DEFAULT_HEAD = Vector3.new(1.25, 1.25, 1.25)

local function Colour(item, key: string): Color3
	if item.Texture then return Color3.fromRGB(163, 162, 165) end
	local value = item.Colours and item.Colours[key]
	return if typeof(value) == "Color3" then value else Color3.fromRGB(30, 30, 32)
end

local function Material(item, key: string): Enum.Material
	if key == "Case" or (key == "Band" and item.Metal) then return Enum.Material.Metal end
	if (key == "Face" or key == "Stud") and item.Iced then return Enum.Material.Glass end
	if key == "Stud" then return Enum.Material.Metal end
	if key == "Upper" and item.Leather then return Enum.Material.Leather end
	return Enum.Material.SmoothPlastic
end


local function Build(parent: Instance, item, pieces, anchor: CFrame, side: string, alone: boolean?)
	local built = {}
	for _, piece in pieces do
		if alone and piece[1] == "Shaft" then continue end
		local material = Material(item, piece[4])
		if piece[7] and material == Enum.Material.SmoothPlastic then material = piece[7] end
		local part = Part(parent, side .. piece[1], piece[2], Colour(item, piece[4]), material, piece[5])
		local mesh = piece[6]
		if mesh then
			local special = Instance.new("SpecialMesh")
			special.MeshType = Enum.MeshType.FileMesh
			special.MeshId = mesh[side] or mesh.Left
			special.Scale = piece[2] / mesh.Native
			if item.Texture then
				special.TextureId = item.Texture
			elseif mesh.Texture then
				special.TextureId = mesh.Texture
				special.VertexColor = Vector3.new(part.Color.R, part.Color.G, part.Color.B)
			end
			special.Parent = part
		end
		if item.Iced and (piece[4] == "Face" or piece[4] == "Stud") then
			part.Reflectance = 0.4
			part.Transparency = 0.15
		end
		part.CFrame = anchor * piece[3]
		table.insert(built, { Part = part, Offset = piece[3] })
	end
	return built
end

local function Weld(part: BasePart, to: BasePart, c0: CFrame)
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = to, part
	weld.C0 = c0
	weld.Parent = part
end


function Wearables.Wrist(character: Model): Attachment?
	local arm = character:FindFirstChild("Left Arm")
	if not arm then return nil end
	local wrist = arm:FindFirstChild("LeftWristAttachment")
	if not wrist then
		wrist = Instance.new("Attachment")
		wrist.Name = "LeftWristAttachment"
		wrist.CFrame = WRIST
		wrist.Parent = arm
	end
	return wrist
end




function Wearables.Dress(character: Model, items: { any }, headScale: Vector3?)
	local old = character:FindFirstChild(FOLDER)
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local headphones = nil
	for _, item in items do
		if item.Slot == "Audio" then headphones = item.Wearable end
	end
	for _, item in items do
		if headphones and item.Wearable == "Earrings" then continue end
		if item.Wearable == "Watch" then
			local arm = character:FindFirstChild("Left Arm")
			local wrist = Wearables.Wrist(character)
			if arm and wrist then
				for _, piece in Build(folder, item, WatchPieces(-1), arm.CFrame * wrist.CFrame, "Watch") do
					Weld(piece.Part, arm, wrist.CFrame * piece.Offset)
				end
			end
		elseif HEAD[item.Wearable] then
			local head = character:FindFirstChild("Head")
			if head then
				for _, piece in Build(folder, item, HEAD[item.Wearable](item, headScale or DEFAULT_HEAD, HairSize(character, head)), head.CFrame, "Ear") do
					Weld(piece.Part, head, piece.Offset)
				end
			end
		elseif SHOES[item.Wearable] then
			for _, side in { "Left", "Right" } do
				local leg = character:FindFirstChild(side .. " Leg")
				if leg then
					local bottom = CFrame.new(0, -leg.Size.Y / 2 + SHOE_LIFT, 0)
					for _, piece in Build(folder, item, SHOES[item.Wearable], leg.CFrame * bottom, side) do
						Weld(piece.Part, leg, bottom * piece.Offset)
					end
				end
			end
		end
	end
	folder.Parent = character
end


function Wearables.Preview(item): Model
	local model = Instance.new("Model")
	if item.Wearable == "Watch" then
		Build(model, item, WatchPieces(-1), CFrame.Angles(0, math.rad(90), 0), "Watch")
	elseif HEAD[item.Wearable] then

		local buds = item.Wearable == "Earbuds"
		local built = Build(model, item, HEAD[item.Wearable](item, if item.Wearable == "Earrings" then Vector3.new(0.5, 1, 1) else DEFAULT_HEAD),
			if buds then CFrame.Angles(0, math.rad(-30), 0) else CFrame.new(), "Ear")
		if buds then built[1].Part.Size = Vector3.new(1, 0.4, 0.3) end
	elseif SHOES[item.Wearable] then
		Build(model, item, SHOES[item.Wearable], CFrame.new(-0.62, 0, 0), "Left", true)
		Build(model, item, SHOES[item.Wearable], CFrame.new(0.62, 0, 0), "Right", true)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then part.Anchored = true end
	end
	return model
end

return Wearables
