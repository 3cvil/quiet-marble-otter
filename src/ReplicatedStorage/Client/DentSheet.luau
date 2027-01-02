--!strict

local AssetService = game:GetService("AssetService")

local DentSheet = {}

export type Dent = { X: number, Y: number, Wide: number, Deep: number, Hole: boolean }

local CELL = 0.17
local KINDS = { S = { 0.55, 0.15 }, M = { 0.75, 0.25 }, L = { 1.05, 0.36 }, B = { 0.34, 0.13 } }
local BUCKLE = 0.16
local DEEPEST = 0.42
local HOLE = 0.055


function DentSheet.Read(text: string?): { Dent }
	local dents: { Dent } = {}
	for kind, x, y in string.gmatch(text or "", "(%u)(%-?%d+),(%-?%d+)") do
		local size = KINDS[kind]
		if size then table.insert(dents, { X = (tonumber(x) :: number) / 100, Y = (tonumber(y) :: number) / 100, Wide = size[1], Deep = size[2], Hole = kind == "B" }) end
	end
	return dents
end


function DentSheet.Depth(dents: { Dent }, size: Vector2, damage: number, x: number, y: number): number
	local edge = math.min(1, (size.X / 2 - math.abs(x)) / 0.25, (size.Y / 2 - math.abs(y)) / 0.25)
	local deep = BUCKLE * damage * math.cos(math.pi * x / size.X) * math.cos(math.pi * y / size.Y)
	for _, dent in dents do
		local off = math.sqrt((x - dent.X) ^ 2 + (y - dent.Y) ^ 2) / dent.Wide
		if off < 1 then

			local round = math.atan2(y - dent.Y, x - dent.X) * 5 + dent.X * 9 + dent.Y * 7
			local folds = math.abs(round / math.pi % 2 - 1) * 2 - 1
			deep += dent.Deep * (1 - off) ^ 1.2 * (1 + 0.8 * folds * off)
		elseif off < 1.5 then
			deep -= dent.Deep * 0.12 * math.sin((off - 1) * 2 * math.pi)
		end
	end
	return math.clamp(deep, -0.04, DEEPEST) * math.max(edge, 0.12)
end


local function On(dents: { Dent }, size: Vector2, damage: number, x: number, y: number): CFrame
	local across, up = math.ceil(size.X / CELL), math.ceil(size.Y / CELL)
	local wide, tall = size.X / across, size.Y / up
	local i, j = math.clamp(math.floor((x / size.X + 0.5) * across), 0, across - 1), math.clamp(math.floor((y / size.Y + 0.5) * up), 0, up - 1)
	local left, low = (i / across - 0.5) * size.X, (j / up - 0.5) * size.Y
	local right, high = (x - left) / wide, (y - low) / tall
	local function At(a: number, b: number): number return DentSheet.Depth(dents, size, damage, left + a * wide, low + b * tall) end
	local a, c = At(0, 0), At(1, 1)
	local corner = if right >= high then At(1, 0) else At(0, 1)
	local alongX, alongY = if right >= high then corner - a else c - corner, if right >= high then c - corner else corner - a
	local at = Vector3.new(x, y, a + right * alongX + high * alongY)
	return CFrame.lookAlong(at, Vector3.new(alongX / wide, alongY / tall, -1))
end


function DentSheet.Draw(dents: { Dent }, size: Vector2, damage: number, colour: Color3): MeshPart?
	local ok, made = pcall(function(): MeshPart
		local mesh = (AssetService :: any):CreateEditableMesh()
		assert(mesh, "no room for a mesh")
		local across, up = math.ceil(size.X / CELL), math.ceil(size.Y / CELL)
		local function Depth(x: number, y: number): number return DentSheet.Depth(dents, size, damage, x, y) end
		local points: { { number } } = {}
		for i = 0, across do
			for j = 0, up do
				local x, y = (i / across - 0.5) * size.X, (j / up - 0.5) * size.Y
				local lean = Vector3.new((Depth(x + 0.05, y) - Depth(x - 0.05, y)) / 0.1, (Depth(x, y + 0.05) - Depth(x, y - 0.05)) / 0.1, -1).Unit

				local shade = 1 - math.min((1 + lean.Z) * 0.55 + math.max(Depth(x, y), 0) * 0.35, 0.32)
				table.insert(points, {
					mesh:AddVertex(Vector3.new(x, y, Depth(x, y))),
					mesh:AddNormal(lean), mesh:AddNormal(-lean),
					mesh:AddColor(Color3.new(colour.R * shade, colour.G * shade, colour.B * shade), 1),
					mesh:AddUV(Vector2.new(i / across, 1 - j / up)),
				})
			end
		end
		local function Face(a: { number }, b: { number }, c: { number }, side: number)
			local face = mesh:AddTriangle(a[1], b[1], c[1])
			mesh:SetFaceNormals(face, { a[side], b[side], c[side] })
			mesh:SetFaceColors(face, { a[4], b[4], c[4] })
			mesh:SetFaceUVs(face, { a[5], b[5], c[5] })
		end
		local row = up + 1
		for i = 0, across - 1 do
			for j = 1, up do
				local a, b, c, d = points[i * row + j], points[(i + 1) * row + j], points[(i + 1) * row + j + 1], points[i * row + j + 1]
				Face(a, c, b, 2) Face(a, d, c, 2)
				Face(a, b, c, 3) Face(a, c, d, 3)
			end
		end
		local result, content = (AssetService :: any):CreateDataModelContentAsync((Content :: any).fromObject(mesh))
		mesh:Destroy()
		assert(result == Enum.CreateContentResult.Success, tostring(result))
		return (AssetService :: any):CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	end)
	if not ok then
		warn("[DentSheet] " .. tostring(made))
		return nil
	end
	local part = made :: MeshPart
	part.Name, part.Color = "DentSheet", Color3.new(1, 1, 1)
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true
	for _, dent in dents do
		if not dent.Hole then continue end
		local hole = Instance.new("Part")
		hole.Name, hole.Shape = "Hole", Enum.PartType.Cylinder
		hole.Size = Vector3.new(0.02, HOLE, HOLE)
		hole.Material, hole.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(16, 15, 14)
		hole.CanCollide, hole.CanQuery, hole.CanTouch, hole.CastShadow, hole.Massless = false, false, false, false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.Parent = part, hole, hole
		weld.C0 = On(dents, size, damage, dent.X, dent.Y) * CFrame.Angles(0, math.rad(90), 0)
		hole.Parent = part
	end
	return part
end

return DentSheet
