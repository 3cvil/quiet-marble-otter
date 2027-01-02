






local GunModVisuals = {}
local MESHES = game:GetService("ReplicatedStorage"):WaitForChild("GunModMeshes")
local GunMods = require(script.Parent:WaitForChild("GunMods"))

local METAL = Color3.fromRGB(32, 32, 34)
local DARK = Color3.fromRGB(20, 20, 22)


local function Boxes(tool: Instance, handle: BasePart)
	local boxes = {}
	for _, part in tool:GetDescendants() do

		if part:IsA("BasePart") and part.Transparency < 1 and part ~= handle and not (part.Parent and part.Parent.Name == "Mods") then
			local cf = handle.CFrame:ToObjectSpace(part.CFrame)
			local half = part.Size / 2
			local min, max, corners = Vector3.one * math.huge, -Vector3.one * math.huge, {}
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)
						min, max = min:Min(p), max:Max(p)
						table.insert(corners, p)
					end
				end
			end
			table.insert(boxes, { Min = min, Max = max, Corners = corners })
		end
	end
	return boxes
end


local function Surface(boxes, z: number): (number, number)
	local top, bottom = math.huge, -math.huge
	for _, box in boxes do
		if z >= box.Min.Z and z <= box.Max.Z and box.Min.Y <= 0.05 and box.Max.Y >= -0.05 then
			top = math.min(top, box.Min.X)
			bottom = math.max(bottom, box.Max.X)
		end
	end
	if top == math.huge then return -0.2, 0.2 end
	return top, bottom
end

local function Part(model: Instance, handle: BasePart, shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3?, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = handle.CFrame * at
	part.Color = color or METAL
	part.Material = material or Enum.Material.Metal
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Parent = model
	return part
end


local ALONG = CFrame.Angles(0, math.rad(90), 0)
local function Tube(model, handle, length, width, centre: Vector3, color: Color3?)
	return Part(model, handle, Enum.PartType.Cylinder, Vector3.new(length, width, width), CFrame.new(centre) * ALONG, color)
end

local BUILD = {}

BUILD.Suppressor = function(g) Tube(g.Model, g.Handle, g.Scale * 1.1, g.Bore * 2.2, g.Muzzle + Vector3.zAxis * g.Scale * 0.5) end
BUILD.Compensator = function(g)
	Tube(g.Model, g.Handle, g.Scale * 0.28, g.Bore * 1.5, g.Muzzle + Vector3.zAxis * g.Scale * 0.12)
	Tube(g.Model, g.Handle, g.Scale * 0.05, g.Bore * 1.7, g.Muzzle + Vector3.zAxis * g.Scale * 0.2, DARK)
end
BUILD.MuzzleBrake = function(g)
	local size = Vector3.new(g.Bore * 1.6, g.Bore * 2.2, g.Scale * 0.34)
	Part(g.Model, g.Handle, Enum.PartType.Block, size, CFrame.new(g.Muzzle + Vector3.zAxis * g.Scale * 0.15))
	for i = 0, 1 do
		local slot = Vector3.new(g.Bore * 1.65, g.Bore * 2.3, g.Scale * 0.05)
		Part(g.Model, g.Handle, Enum.PartType.Block, slot, CFrame.new(g.Muzzle + Vector3.zAxis * g.Scale * (0.08 + i * 0.12)), DARK)
	end
end
BUILD.FlashHider = function(g)
	Tube(g.Model, g.Handle, g.Scale * 0.26, g.Bore * 1.3, g.Muzzle + Vector3.zAxis * g.Scale * 0.11)
	for _, y in { -1, 1 } do
		Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(g.Bore * 1.35, g.Bore * 0.2, g.Scale * 0.16),
			CFrame.new(g.Muzzle + Vector3.new(0, y * g.Bore * 0.3, g.Scale * 0.16)), DARK)
	end
end


local function Mount(g, length: number)
	local measured = g.Tool:GetAttribute("ModTop")
	if typeof(measured) == "Vector3" then

		local z: number = measured.Z
		if g.Small then z = math.max(z, (g.Rear :: number) + length / 2 + 0.06) end
		return z, measured.X
	end
	local z = g.OpticZ
	return z, Surface(g.Boxes, z)
end



local function Coated(lens: BasePart, transparency: number)
	lens.Transparency = transparency
	lens.Reflectance = 0.18
end

local OPTIC_LINE = { RedDot = { 0.205, 15 * 0.205 / 19.4 }, Holo = { 0.18, 0.17 }, Scope = { 0.22, 0.45 } }






local function Finish(mesh: MeshPart, kind: string)
	local finish = MESHES:FindFirstChild("Finish")
	local look = finish and finish:FindFirstChild(kind)
	if look and not mesh:FindFirstChildOfClass("SurfaceAppearance") then look:Clone().Parent = mesh end
end

local RED_DOT_K = 0.205 / 19.4
local RED_DOT_TURN = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, -Vector3.xAxis)
BUILD.RedDot = function(g)
	local s = g.Scale
	local k = s * RED_DOT_K
	local z, top = Mount(g, 30 * k)
	local mesh = MESHES.RedDot:Clone()
	mesh.Size = mesh.Size * k
	mesh.CFrame = g.Handle.CFrame * CFrame.new(top - 12.8 * k, 0, z) * RED_DOT_TURN
	mesh.Anchored = true
	Finish(mesh, "Metal")
	mesh.Parent = g.Model
	local axis = top - 19.4 * k
	Coated(Part(g.Model, g.Handle, Enum.PartType.Cylinder, Vector3.new(k * 0.4, k * 16, k * 16),
		CFrame.new(axis, 0, z + 13 * k) * ALONG, Color3.fromRGB(70, 20, 20), Enum.Material.Glass), 0.8)
	Part(g.Model, g.Handle, Enum.PartType.Ball, Vector3.one * s * 0.012,
		CFrame.new(axis, 0, z + 12 * k), Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
end
BUILD.Holo = function(g)
	local s = g.Scale
	local z, top = Mount(g, s * 0.45)
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.07, s * 0.24, s * 0.44), CFrame.new(top - s * 0.035, 0, z))

	for _, y in { -1, 1 } do
		Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.22, s * 0.03, s * 0.3), CFrame.new(top - s * 0.18, y * s * 0.105, z + s * 0.05))
	end
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.03, s * 0.24, s * 0.3), CFrame.new(top - s * 0.3, 0, z + s * 0.05))
	Coated(Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.18, s * 0.18, s * 0.01),
		CFrame.new(top - s * 0.18, 0, z + s * 0.12), Color3.fromRGB(60, 80, 70), Enum.Material.Glass), 0.55)
end
BUILD.Scope = function(g)
	local s = g.Scale
	local z, top = Mount(g, s * 0.9)
	local axis = top - s * 0.22
	Tube(g.Model, g.Handle, s * 0.75, s * 0.16, Vector3.new(axis, 0, z))
	Tube(g.Model, g.Handle, s * 0.22, s * 0.24, Vector3.new(axis, 0, z + s * 0.42))
	Tube(g.Model, g.Handle, s * 0.18, s * 0.22, Vector3.new(axis, 0, z - s * 0.4))
	Tube(g.Model, g.Handle, s * 0.12, s * 0.2, Vector3.new(axis, 0, z))
	for _, dz in { -0.2, 0.2 } do
		Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.16, s * 0.12, s * 0.08), CFrame.new(top - s * 0.08, 0, z + dz * s))
	end
end



local function MagTip(g): (number, number)
	local measured = g.Tool:GetAttribute("ModMag")
	if typeof(measured) == "Vector3" then return measured.X, measured.Z end
	local bestX, bestZ = -math.huge, g.MagZ
	for _, box in g.Boxes do
		for _, p in box.Corners do
			if p.Z >= g.MagWindow[1] and p.Z <= g.MagWindow[2] and math.abs(p.Y) < 0.3 and p.X > bestX then
				bestX, bestZ = p.X, p.Z
			end
		end
	end
	if bestX == -math.huge then
		local _, bottom = Surface(g.Boxes, g.MagZ)
		return bottom, g.MagZ
	end
	return bestX, bestZ
end


local function MagBase(g): (CFrame, number)
	local measured = g.Tool:GetAttribute("ModMagBase")
	if typeof(measured) == "Vector3" then
		return CFrame.new(measured.X, 0, measured.Z) * CFrame.Angles(0, math.rad(g.Tool:GetAttribute("ModMagLean") or 0), 0), measured.Y
	end
	local bottom, z = MagTip(g)
	return CFrame.new(bottom, 0, z), g.Scale * 0.2
end



local FINISHES = {
	FinishTan = { Color = Color3.fromRGB(150, 124, 88) },
	FinishOlive = { Color = Color3.fromRGB(78, 84, 56) },
	FinishTungsten = { Color = Color3.fromRGB(92, 94, 98) },
	FinishChrome = { Color = Color3.fromRGB(196, 198, 204), Reflectance = 0.28 },
	FinishGold = { Color = Color3.fromRGB(205, 165, 62), Reflectance = 0.22 },
}

local function Finished(part: BasePart, finish): (Color3, number)
	local stock: Color3 = part:GetAttribute("StockColor") or part.Color
	local shine: number = part:GetAttribute("StockReflectance") or part.Reflectance
	local _, sat, v = stock:ToHSV()
	if finish and part.Material ~= Enum.Material.Wood and part.Material ~= Enum.Material.Neon and v < 0.52 and sat < 0.6 then

		return finish.Color:Lerp(Color3.new(0, 0, 0), math.clamp(0.25 - v, 0, 0.25)), finish.Reflectance or shine
	end
	return stock, shine
end
local function FinishOf(fitted: { [string]: boolean }?)
	for id in fitted or {} do if FINISHES[id] then return FINISHES[id] end end
	return nil
end

local function OwnMagazine(root: Instance): BasePart?
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") and (part:GetAttribute("OwnMag") or part.Name == "Magazine") and not part:GetAttribute("ModPart") then return part end
	end
	return nil
end

local HANGING = { AKMS = true, ["AK-74U"] = true, Draco = true, MP5K = true, ["Skorpion EVO"] = true, ["AR-15"] = true, M4A1 = true, ["Ruger 10/22"] = true }

BUILD.ExtendedMag = function(g)
	local base, deep = MagBase(g)
	local own = OwnMagazine(g.Tool)
	if own then
		local more = math.max(0.24, g.Scale * 0.34)
		local mag = own:Clone()
		for _, child in mag:GetChildren() do
			if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then child:Destroy() end
		end
		local at = g.Handle.CFrame:ToObjectSpace(own.CFrame)
		if HANGING[g.Tool:GetAttribute("SaveId") or g.Tool.Name] then

			local axis, best = Vector3.xAxis, 0
			for _, a in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
				local down = math.abs(at:VectorToWorldSpace(a).X)
				if down > best then axis, best = a, down end
			end
			local size = own.Size:Dot(axis)
			local grow = Vector3.one + axis * (more / size)
			local mesh = mag:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh.Scale *= grow else mag.Size *= grow end
			mag.CFrame = g.Handle.CFrame * CFrame.new(more / 2, 0, 0) * at
		else

			local slim = Vector3.one
			for _, a in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
				local out = at:VectorToWorldSpace(a)
				if math.abs(out.Z) > 0.7 then slim -= a * 0.1 elseif math.abs(out.Y) > 0.7 then slim -= a * 0.06 end
			end
			local mesh = mag:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh.Scale *= slim else mag.Size *= slim end
			mag.CFrame = g.Handle.CFrame * CFrame.new(base.XVector * more) * at
		end
		mag.Color, mag.Reflectance = Finished(own, FinishOf(g.Fitted))
		mag.Name = "Magazine"
		mag.Transparency = own:GetAttribute("MagTransparency") or own.Transparency
		mag:SetAttribute("OwnMag", nil)
		mag:SetAttribute("MagTransparency", nil)
		mag.Anchored, mag.CanCollide, mag.CanQuery, mag.CanTouch, mag.CastShadow = true, false, false, false, false
		mag.Parent = g.Model
		return
	end
	local long, thick = math.max(0.2, g.Scale * 0.3), math.clamp(deep * 0.45, 0.1, 0.2)
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(long + 0.06, thick, deep), base * CFrame.new(long / 2 - 0.03, 0, 0))
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(0.035, thick + 0.03, deep + 0.04), base * CFrame.new(long, 0, 0), DARK)
end



local function PistolGrip(g): (CFrame, number, number, number)
	local base, deep = MagBase(g)

	local own = g.Tool:GetAttribute("GripBase")
	if typeof(own) == "Vector3" then
		base, deep = CFrame.new(own.X, 0, own.Z) * CFrame.Angles(0, math.rad(g.Tool:GetAttribute("GripLean") or 0), 0), own.Y
	end

	local muzzle = g.Tool:FindFirstChild("Muzzle", true)
	local barrel = if muzzle then g.Handle.CFrame:PointToObjectSpace(muzzle.Position) else Vector3.new(-0.4, 0, 0)
	local long = math.clamp(base.X - barrel.X - 0.2, 0.3, 0.75)
	return base * CFrame.new(-long / 2 - 0.03, barrel.Y, 0), long, deep, g.Tool:GetAttribute("GripHalf") or 0.115
end
local STIPPLE = "rbxassetid://74619900770399"
local function GripPanels(g, size: Vector3, at: CFrame, half: number, color: Color3, material: Enum.Material)
	for _, side in { -1, 1 } do
		Part(g.Model, g.Handle, Enum.PartType.Block, size, at * CFrame.new(0, side * half, 0), color, material)
	end
end
BUILD.StippledGrip = function(g)
	local at, long, deep, half = PistolGrip(g)
	GripPanels(g, Vector3.new(long * 0.82, 0.02, deep * 0.7), at, half, Color3.fromRGB(38, 38, 40), Enum.Material.SmoothPlastic)
	for _, panel in g.Model:GetChildren() do
		if panel:IsA("BasePart") and panel.Material == Enum.Material.SmoothPlastic then
			for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
				local dots = Instance.new("Texture")
				dots.Texture, dots.Face, dots.StudsPerTileU, dots.StudsPerTileV = STIPPLE, face, 0.14, 0.14
				dots.Parent = panel
			end
		end
	end
end
BUILD.RubberGrip = function(g)
	local at, long, deep, half = PistolGrip(g)

	local round = half * 2 + 0.02
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(long * 0.7, round, math.max(deep + 0.05 - round, 0.02)), at, Color3.fromRGB(26, 26, 27), Enum.Material.Rubber)
	for _, side in { -1, 1 } do
		Part(g.Model, g.Handle, Enum.PartType.Cylinder, Vector3.new(long * 0.7, round, round),
			at * CFrame.new(0, 0, side * math.max(deep + 0.05 - round, 0) / 2), Color3.fromRGB(26, 26, 27), Enum.Material.Rubber)
	end
end
BUILD.WalnutGrip = function(g)
	local at, long, deep, half = PistolGrip(g)
	GripPanels(g, Vector3.new(long * 0.86, 0.028, deep * 0.74), at, half, Color3.fromRGB(94, 58, 36), Enum.Material.Wood)
	GripPanels(g, Vector3.new(0.03, 0.034, 0.03), at * CFrame.new(long * 0.3, 0, 0), half, Color3.fromRGB(150, 140, 120), Enum.Material.Metal)
end
local DRUM_BODY = Color3.fromRGB(46, 46, 49)

local PISTOL_DRUM_TURN = CFrame.new(0, 0, 0, 0.0261105, -0.0713055, 0.9971128, -0.9996573, 0, 0.0261771, -0.0018666, -0.9974545, -0.071281)
BUILD.DrumMag = function(g)
	local s = g.Scale

	local own = OwnMagazine(g.Tool)
	local body, shine = DRUM_BODY, 0
	if own then
		body, shine = Finished(own, FinishOf(g.Fitted))
		body = g.Tool:GetAttribute("DrumColor") or body
	end
	local bottom, z = MagTip(g)


	local source = MESHES:FindFirstChild("PistolDrum")
	local middle = g.Tool:GetAttribute("ModDrum")
	if source and (middle or g.Tool:GetAttribute("Category") == "Pistol") then
		local drum = source:Clone()
		if typeof(middle) ~= "Vector3" then middle = Vector3.new(bottom - 0.02, 0.0475, z + 0.1) end
		local k = g.Tool:GetAttribute("DrumScale") or 0.85
		drum.Size *= k
		middle -= Vector3.xAxis * (1 - k) * 0.4
		drum.CFrame = g.Handle.CFrame * CFrame.new(middle)
			* CFrame.Angles(0, math.rad(g.Tool:GetAttribute("ModDrumTilt") or 0), 0) * PISTOL_DRUM_TURN
		drum.Color, drum.Reflectance = body, shine

		drum.Material = if own and own:IsA("MeshPart") then own.Material else Enum.Material.SmoothPlastic
		drum.Anchored, drum.CanCollide, drum.CanQuery, drum.CanTouch, drum.CastShadow = true, false, false, false, false
		drum.Parent = g.Model
		return
	end




	local base, deep = MagBase(g)
	local lean = g.Tool:GetAttribute("ModMagLean") or 0
	local hang = math.rad(math.clamp(lean, -38, 38) - lean)
	local at = base * CFrame.new(s * (g.Tool:GetAttribute("DrumDrop") or -0.1), 0, 0) * CFrame.Angles(0, hang + math.rad(90), 0)
	local thick = math.max(s * 0.3, deep * 1.08)
	local plate = body:Lerp(Color3.new(0, 0, 0), 0.22)
	for _, ring in { { 0, 0.74, body }, { 0.04, 0.6, plate }, { 0.07, 0.18, body } } do
		Part(g.Model, g.Handle, Enum.PartType.Cylinder, Vector3.new(thick + s * ring[1], s * ring[2], s * ring[2]), at, ring[3], Enum.Material.SmoothPlastic).Reflectance = shine
	end
end

local function Under(g): (number, number)
	local measured = g.Tool:GetAttribute("ModUnder")
	if typeof(measured) == "Vector3" then return measured.X, measured.Z end
	local _, bottom = Surface(g.Boxes, g.GripZ)
	return bottom, g.GripZ
end
BUILD.VerticalGrip = function(g)
	local s = g.Scale
	local bottom, z = Under(g)
	Part(g.Model, g.Handle, Enum.PartType.Cylinder, Vector3.new(s * 0.42, s * 0.13, s * 0.13), CFrame.new(bottom + s * 0.21, 0, z))
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.05, s * 0.12, s * 0.2), CFrame.new(bottom + s * 0.02, 0, z))
end
BUILD.AngledGrip = function(g)
	local s = g.Scale
	local bottom, z = Under(g)
	Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(s * 0.14, s * 0.12, s * 0.42),
		CFrame.new(bottom + s * 0.08, 0, z) * CFrame.Angles(0, math.rad(-25), 0))
end





local MODELLED = {}
do
	local function Muzzle(g) return g.Muzzle end
	local function Rail(g) local z, top = Mount(g, 0) return Vector3.new(top, 0, z) end
	local function Rail2(g) local bottom, z = Under(g) return Vector3.new(bottom, 0, z) end
	local function Bore(g) return g.Bore / 2 end

	local LONG_CAN = { ["Remington 700"] = true, ["M1 Garand"] = true, ["M249"] = true, ["MG42"] = true }
	MODELLED.Suppressor = { Centre = Vector3.new(7.45, 0, 0), Unit = function(g) return g.Bore * 0.4 end, At = Muzzle, Pick = function(g)
		if g.Scale < 0.65 then return "SuppressorShort", Vector3.new(4.7, 0, 0) end
		if LONG_CAN[g.Tool:GetAttribute("SaveId") or g.Tool.Name] then return "SuppressorLong", Vector3.new(10.45, 0, 0) end
		return "Suppressor", Vector3.new(7.45, 0, 0)
	end }
	MODELLED.Compensator = { Centre = Vector3.new(2, 0, 0), Unit = Bore, At = Muzzle }
	MODELLED.MuzzleBrake = { Centre = Vector3.new(2.3, 0, 0), Unit = Bore, At = Muzzle }
	MODELLED.FlashHider = { Centre = Vector3.new(1.8, 0, 0), Unit = Bore, At = Muzzle }



	local HOLO_K = 0.58 / 0.5068
	MODELLED.Holo = { Centre = Vector3.new(0.1249, 0.1315, -0.002), Unit = function(g) return g.Scale * HOLO_K end, At = Rail, Finish = "Gun" }
	MODELLED.Scope = { Centre = Vector3.new(-0.15, 3.45, 0.5), Unit = function(g) return g.Scale * 0.95 / 33.1 end, At = Rail }
	MODELLED.VerticalGrip = { Centre = Vector3.new(0, -4.75, 0), Unit = function(g) return g.Scale * 0.45 / 9.5 end, At = Rail2, Finish = "Grip" }
	MODELLED.AngledGrip = { Centre = Vector3.new(0, -2.6, 0), Unit = function(g) return g.Scale * 0.42 / 7 end, At = Rail2, Finish = "Grip" }
end


local MODEL_GLASS = {
	Holo = function(g, place)
		local lens = MESHES:FindFirstChild("HoloLens")
		if lens then
			lens = lens:Clone()
			lens.Size *= place.K
			lens.CFrame = g.Handle.CFrame * place.At(Vector3.new(0, 0.1883, 0))
			lens.Parent = g.Model
			return
		end
		Coated(Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(0.1, 3.4, 3.6) * place.K,
			place.At(Vector3.new(-1.75, 3.6, 0)), Color3.fromRGB(60, 80, 70), Enum.Material.Glass), 0.55)
	end,
	Scope = function(g, place)
		for _, x in { 16.1, -16.4 } do
			Coated(Part(g.Model, g.Handle, Enum.PartType.Cylinder, Vector3.new(0.2, 3.6, 3.6) * place.K,
				place.At(Vector3.new(x, 4.2, 0)), Color3.fromRGB(40, 60, 80), Enum.Material.Glass), 0.6)
		end
	end,
}

for name, spec in MODELLED do
	local blocks = BUILD[name]
	BUILD[name] = function(g)
		local meshName, centre = name, spec.Centre
		if spec.Pick then meshName, centre = spec.Pick(g) end
		local source = MESHES:FindFirstChild(meshName) or MESHES:FindFirstChild(name)
		if not (source and source:IsA("MeshPart")) then return blocks(g) end
		if source.Name ~= meshName then centre = spec.Centre end
		local k = spec.Unit(g)
		local frame = CFrame.new(spec.At(g)) * RED_DOT_TURN
		local mesh = source:Clone()
		mesh.Size = source.Size * k
		mesh.CFrame = g.Handle.CFrame * frame * CFrame.new(centre * k)
		mesh.Color, mesh.Material = METAL, Enum.Material.Metal

		if spec.Finish == "Gun" then mesh.Color = Color3.fromRGB(55, 55, 56) end
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = true, false, false, false, false
		Finish(mesh, spec.Finish or "Metal")
		mesh.Parent = g.Model
		local glass = MODEL_GLASS[name]
		if glass then
			glass(g, { K = k, At = function(p: Vector3) return frame * CFrame.new(p * k) end })
		end
	end
end

if MESHES:FindFirstChild("Holo") then OPTIC_LINE.Holo = { 0.1883 * 0.58 / 0.5068, 0.1281 * 0.58 / 0.5068 } end
if MESHES:FindFirstChild("Scope") then OPTIC_LINE.Scope = { 4.2 * 0.95 / 33.1, 16.7 * 0.95 / 33.1 } end






local KIT = MESHES:FindFirstChild("Kit")


local KIT_OPTIC_EYE = { RedDot = { 0.69, 0.031 }, Holo = { 0.68, -0.009 }, Scope = { 0.6, 0 } }


local KIT_OPTIC_SEAT = { RedDot = 0.045, Holo = 0.04, Scope = 0.04 }

local function SightSide(tool: Instance): number
	local at = tool:GetAttribute("SightFront") or tool:GetAttribute("Sight")
	return if typeof(at) == "Vector3" then at.Y else 0
end
local function KitScale(g): number
	local k = g.Tool:GetAttribute("KitScale")
	if typeof(k) == "number" then return k end
	return if g.Tool:GetAttribute("Category") == "Pistol" then 1.35 else 1.2
end

local function OpticScale(g, id: string): number
	return KitScale(g) * (if not g.Small then 1 elseif id == "Holo" then 0.68 else 0.78)
end
local function RailScale(g): number
	return KitScale(g) * math.clamp(g.Scale * 1.15, 0.55, 1)
end
local function PlaceKit(g, source: Model, centre: Vector3, k: number)
	for _, src in source:GetChildren() do
		if src:IsA("BasePart") then
			local part = src:Clone()
			part.Size *= k
			local mesh = part:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh.Scale *= k mesh.Offset *= k end
			part.CFrame = g.Handle.CFrame * CFrame.new(centre) * CFrame.new(src.Position * k) * src.CFrame.Rotation
			part.Parent = g.Model
		end
	end
end
if KIT then
	local LONG_CAN = { ["Remington 700"] = true, ["M1 Garand"] = true, ["M249"] = true, ["MG42"] = true }
	local function Optic(id: string)
		return function(g)
			local source = KIT[id]
			local k = OpticScale(g, id)
			local size = source:GetAttribute("Size") * k
			local z, top = Mount(g, size.Z)
			local side = SightSide(g.Tool) - KIT_OPTIC_EYE[id][2] * k
			PlaceKit(g, source, Vector3.new(top - size.X / 2 + KIT_OPTIC_SEAT[id] * k, side, z), k)
			local tube = id == "Scope" and g.Model:FindFirstChildWhichIsA("BasePart")
			if tube then
				local front = Instance.new("Attachment")
				front.Name = "ScopeFront"
				front.CFrame = tube.CFrame:ToObjectSpace(g.Handle.CFrame * CFrame.new(top + KIT_OPTIC_SEAT[id] * k - size.X * KIT_OPTIC_EYE[id][1], side, z + size.Z / 2 + 0.02))
				front.Parent = tube
			end
		end
	end
	local function Grip(id: string)
		return function(g)
			local source = KIT[id]
			local k = RailScale(g)
			local size = source:GetAttribute("Size") * k
			local bottom, z = Under(g)
			PlaceKit(g, source, Vector3.new(bottom + size.X / 2, 0, z), k)
		end
	end



	local function Side(boxes, z0: number, z1: number, bore: number): number
		local side = 0.05
		for _, box in boxes do
			if box.Max.Z >= z0 and box.Min.Z <= z1 and box.Min.X <= bore + 0.15 and box.Max.X >= bore - 0.15 then
				side = math.max(side, box.Max.Y)
			end
		end
		return side
	end


	local function Below(boxes, z0: number, z1: number, bore: number): number
		local bottom = -math.huge
		for _, box in boxes do
			if box.Max.Z >= z0 and box.Min.Z <= z1 and box.Min.Y <= 0.05 and box.Max.Y >= -0.05 and box.Max.X - box.Min.X < 0.45 and box.Min.X < bore + 0.05 then
				bottom = math.max(bottom, box.Max.X)
			end
		end
		return if bottom == -math.huge then 0 else bottom + 0.1
	end
	local function RailPart(id: string, kitName: string)
		return function(g)
			local source = KIT:FindFirstChild(kitName)
			if not source then return end

			local pistol = g.Tool:GetAttribute("Category") == "Pistol"
				or ((g.Tool:GetAttribute("SaveId") or g.Tool.Name) == "Glock 19 Switch" and not (g.Fitted.VerticalGrip or g.Fitted.AngledGrip))
			local k = if pistol then KitScale(g) * 0.45 else RailScale(g)
			local size = source:GetAttribute("Size") * k

			local front = if pistol then g.Muzzle.Z - g.Scale * 0.12
				else math.min(select(2, Under(g)) + g.Length * 0.06 + size.Z / 2, g.Muzzle.Z - g.Scale * 0.3)
			local z = front - size.Z / 2
			local centre
			local rail = g.Tool:GetAttribute("ModRail")
			if typeof(rail) == "Vector3" then
				centre = Vector3.new(rail.X + size.X / 2, 0, rail.Z)
			elseif pistol then
				centre = Vector3.new(Below(g.Boxes, z - size.Z / 2, front, g.Muzzle.X) + size.X / 2, 0, z)
			else
				centre = Vector3.new(g.Muzzle.X, Side(g.Boxes, z - size.Z / 2, front, g.Muzzle.X) + size.Y / 2, z)
			end
			local before = #g.Model:GetChildren()
			PlaceKit(g, source, centre, k)


			if centre.Y ~= 0 then
				Part(g.Model, g.Handle, Enum.PartType.Block, Vector3.new(size.X * 0.3, centre.Y, size.Z * 0.3), CFrame.new(centre.X, centre.Y / 2, centre.Z), DARK)
			end
			local holder = g.Model:GetChildren()[before + 1]
			if not holder then return end
			local emitter = Instance.new("Attachment")
			emitter.Name = "Emitter"
			emitter:SetAttribute("Kind", id)
			local tip = centre + Vector3.new(0, 0, size.Z / 2 + 0.01)
			emitter.CFrame = holder.CFrame:ToObjectSpace(g.Handle.CFrame * CFrame.lookAt(tip, tip + Vector3.zAxis))
			emitter.Parent = holder
		end
	end
	BUILD.RedLaser = RailPart("RedLaser", "LaserRed")
	BUILD.IRLaser = RailPart("IRLaser", "LaserGreen")
	BUILD.Flashlight = RailPart("Flashlight", "Flashlight")
	BUILD.WeaponLight = RailPart("WeaponLight", "WeaponLight")
	for _, id in { "Holo", "RedDot", "Scope" } do if KIT:FindFirstChild(id) then BUILD[id] = Optic(id) end end
	for _, id in { "VerticalGrip", "AngledGrip" } do if KIT:FindFirstChild(id) then BUILD[id] = Grip(id) end end
	if KIT:FindFirstChild("Suppressor") then
		BUILD.Suppressor = function(g)
			local id = if g.Scale < 0.65 then "SuppressorShort" elseif LONG_CAN[g.Tool:GetAttribute("SaveId") or g.Tool.Name] then "SuppressorLong" else "Suppressor"
			local source = KIT:FindFirstChild(id) or KIT.Suppressor
			local k = KitScale(g) * (if g.Small then 0.85 else 1)
			local size = source:GetAttribute("Size") * k

			PlaceKit(g, source, g.Muzzle + Vector3.new(0, 0, size.Z / 2), k)
		end
	end
end


local function Geometry(tool: Instance, handle: BasePart, fitted: { [string]: boolean }?)
	local boxes = Boxes(tool, handle)
	local rear, front = math.huge, -math.huge
	for _, box in boxes do rear, front = math.min(rear, box.Min.Z), math.max(front, box.Max.Z) end
	if #boxes == 0 then rear, front = -1.5, 1.5 end
	local muzzlePart = tool:FindFirstChild("Muzzle", true)
	local muzzle = if muzzlePart and muzzlePart:IsA("BasePart") then handle.CFrame:PointToObjectSpace(muzzlePart.Position) else Vector3.new(-0.3, 0, front)
	local length = front - rear
	local pistol = tool:GetAttribute("Category") == "Pistol"
	local g = {
		Model = Instance.new("Model"), Tool = tool, Handle = handle, Boxes = boxes, Muzzle = muzzle,

		Scale = math.clamp(length / 3.2, 0.45, 1.1),
		Bore = if pistol then 0.07 else 0.09,
		OpticZ = rear + length * (if pistol then 0.4 else 0.38),
		MagZ = if pistol then 0 else rear + length * 0.5,
		MagWindow = if pistol then { -0.4, 0.3 } else { 0.1, rear + length * 0.65 },
		GripZ = rear + length * 0.7,
		Length = length, Rear = rear, Fitted = fitted or {},
		Small = pistol or (tool:GetAttribute("SaveId") or tool.Name) == "Glock 19 Switch",
	}
	return g
end

function GunModVisuals.Build(tool: Instance, fitted: { [string]: boolean }): Model?
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return nil end
	local any = false
	for id in fitted do if BUILD[id] then any = true end end
	if not any then return nil end
	local g = Geometry(tool, handle, fitted)
	g.Model.Name = "Mods"
	for id in fitted do
		local build = BUILD[id]
		if build then build(g) end
		for _, part in g.Model:GetChildren() do
			if not part:GetAttribute("Mod") then part:SetAttribute("Mod", id) end
		end
	end
	for _, part in g.Model:GetChildren() do part:SetAttribute("ModPart", true) end
	return g.Model
end



local OWN_PARTS = { Barrel = { "Barrel" }, Magazine = { "Magazine", "Box" }, Trigger = { "Trigger", "Trigger Mechanism", "Trigger Left" } }
function GunModVisuals.Spot(tool: Instance, slot: string): Model?
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return nil end
	local model = Instance.new("Model")
	for _, name in OWN_PARTS[slot] or {} do
		for _, part in tool:GetDescendants() do
			if part.Name == name and part:IsA("BasePart") and part.Transparency < 1 and not part:GetAttribute("ModPart") then part:Clone().Parent = model end
		end
		if #model:GetChildren() > 0 then return model end
	end
	local g = Geometry(tool, handle)
	g.Model = model
	local s = g.Scale
	local function Box(size: Vector3, at: CFrame) Part(model, handle, Enum.PartType.Block, size, at) end
	if slot == "Muzzle" then
		Tube(model, handle, s * 0.3, g.Bore * 1.7, g.Muzzle - Vector3.zAxis * s * 0.1)
	elseif slot == "Barrel" then
		local long = g.Length * 0.5
		Tube(model, handle, long, g.Bore * 1.3, g.Muzzle - Vector3.zAxis * long / 2)
	elseif slot == "Optic" then
		local z, top = Mount(g, 0)
		Box(Vector3.new(0.06, 0.16, s * 0.4), CFrame.new(top, 0, z))
	elseif slot == "Magazine" or slot == "Ammo" or slot == "Magwell" then
		local base, deep = MagBase(g)
		local long = if slot == "Magwell" then s * 0.12 else s * 0.5
		local up = if slot == "Magwell" then 0 else long / 2
		Box(Vector3.new(long, 0.2, deep), base * CFrame.new(-up, 0, 0))
	elseif slot == "Grip" then
		if tool:GetAttribute("Category") == "Pistol" then
			local at, long, deep, half = PistolGrip(g)
			Box(Vector3.new(long, half * 2 + 0.03, deep), at)
		else
			local bottom, z = Under(g)
			Box(Vector3.new(0.08, 0.2, s * 0.5), CFrame.new(bottom, 0, z))
		end
	elseif slot == "Rail" then
		local bottom, z = Under(g)
		if tool:GetAttribute("Category") == "Pistol" then
			local rail = tool:GetAttribute("ModRail")
			local at = if typeof(rail) == "Vector3" then Vector3.new(rail.X, 0, rail.Z) else Vector3.new(bottom, 0, g.Muzzle.Z - s * 0.4)
			Box(Vector3.new(0.06, 0.16, s * 0.4), CFrame.new(at))
		else
			Box(Vector3.new(0.12, 0.3, s * 0.35), CFrame.new(g.Muzzle.X, 0, z + g.Length * 0.06))
		end
	elseif slot == "Trigger" then
		Box(Vector3.new(0.14, 0.08, 0.06), CFrame.new(-0.02, 0, s * 0.3))
	end
	if #model:GetChildren() == 0 then return nil end
	return model
end

function GunModVisuals.Paint(root: Instance, fitted: { [string]: boolean })
	local finish = FinishOf(fitted)

	local own = OwnMagazine(root)
	if own then
		local stock = own:GetAttribute("MagTransparency")
		local replaced = fitted.ExtendedMag or (fitted.DrumMag and own:GetAttribute("DrumReplaces"))
		if replaced and stock == nil then
			own:SetAttribute("MagTransparency", own.Transparency)
			own.Transparency = 1
		elseif stock ~= nil and not replaced then
			own.Transparency = stock
			own:SetAttribute("MagTransparency", nil)
		end
	end
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Muzzle" and not part:GetAttribute("ModPart") and not part:FindFirstAncestor("Mods") then
			if part:GetAttribute("StockColor") == nil then
				if not finish then continue end
				part:SetAttribute("StockColor", part.Color)
				part:SetAttribute("StockReflectance", part.Reflectance)
			end
			part.Color, part.Reflectance = Finished(part, if part.Transparency < 1 then finish else nil)
		end
	end
end


function GunModVisuals.OpticSight(tool: Instance, optic: string): Vector3?
	local line = OPTIC_LINE[optic]
	local handle = tool:FindFirstChild("Handle")
	if not (line and handle and handle:IsA("BasePart")) then return nil end
	local g = Geometry(tool, handle)
	g.Model:Destroy()
	local kitOptic = KIT and KIT:FindFirstChild(optic)
	if kitOptic then
		local k = OpticScale(g, optic)
		local size = kitOptic:GetAttribute("Size") * k
		local z, top = Mount(g, size.Z)
		local eye = KIT_OPTIC_EYE[optic]
		return Vector3.new(top - size.X * eye[1] + KIT_OPTIC_SEAT[optic] * k, SightSide(tool), z - size.Z / 2)
	end
	local z, top = Mount(g, 0)
	return Vector3.new(top - g.Scale * line[1], 0, z - g.Scale * line[2])
end



local OPTICS = { "RedDot", "Holo", "Scope" }
local function ShowIrons(tool: Tool, fitted: { [string]: boolean })
	local handle = tool:FindFirstChild("Handle")
	local rail = tool:GetAttribute("ModTop")
	if not (handle and handle:IsA("BasePart") and typeof(rail) == "Vector3") then return end

	if tool:GetAttribute("Category") == "Pistol" then return end
	local optic = false
	for _, id in OPTICS do if fitted[id] then optic = true end end
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Muzzle" and not part:FindFirstAncestor("Mods") then
			local saved = part:GetAttribute("IronTransparency")
			if saved then
				if not optic then part.Transparency = saved part:SetAttribute("IronTransparency", nil) end
			elseif optic and part.Transparency < 1 then
				local offset = handle.CFrame:ToObjectSpace(part.CFrame)
				local height = math.abs(offset:VectorToWorldSpace(part.Size).X)
				local length = math.abs(offset:VectorToWorldSpace(part.Size).Z)

				if part:GetAttribute("IronSight") or (height < 0.45 and length < 0.5 and offset.Position.X - height / 2 < rail.X - 0.05) then
					part:SetAttribute("IronTransparency", part.Transparency)
					part.Transparency = 1
				end
			end
		end
	end
end



function GunModVisuals.Refit(tool: Tool)
	local old = tool:FindFirstChild("Mods")
	if old then old:Destroy() end
	ShowIrons(tool, GunMods.Fitted(tool))
	GunModVisuals.Paint(tool, GunMods.Fitted(tool))
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return end
	local model = GunModVisuals.Build(tool, GunMods.Fitted(tool))
	if not model then return end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = handle, part
			weld.Parent = part
		end
	end

	for _, emitter in model:GetDescendants() do
		if emitter:IsA("Attachment") and emitter.Name == "Emitter" then emitter:AddTag("GunEmitter") end
	end
	model.Parent = tool
end

return GunModVisuals
