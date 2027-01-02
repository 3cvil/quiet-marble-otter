

local AssetService = game:GetService("AssetService")

local RoadSlab = {}

local KINDS = 5
local CORNERS, SPLIT = 8, 4

local TARMAC, CUT = Color3.fromRGB(84, 83, 84), Color3.fromRGB(62, 60, 59)
local GRAVEL, EARTH = Color3.fromRGB(158, 144, 126), Color3.fromRGB(104, 78, 58)
local LAYERS = {
	{ Down = 0, In = 0, Rough = 0, Colour = CUT },
	{ Down = 0.3, In = 0.01, Rough = 0.02, Colour = CUT },
	{ Down = 0.35, In = 0.06, Rough = 0.07, Colour = GRAVEL },
	{ Down = 0.6, In = 0.15, Rough = 0.13, Colour = GRAVEL },
	{ Down = 0.84, In = 0.36, Rough = 0.18, Colour = EARTH },
}

local function Draw(seed: number): any
	local rng = Random.new(seed)
	local mesh = (AssetService :: any):CreateEditableMesh()
	assert(mesh, "no room for a mesh")
	local function Shade(colour: Color3): number
		local light = rng:NextNumber(0.82, 1.08)
		return mesh:AddColor(Color3.new(math.min(colour.R * light, 1), math.min(colour.G * light, 1), math.min(colour.B * light, 1)), 1)
	end
	local up, top = mesh:AddNormal(Vector3.yAxis), mesh:AddColor(TARMAC, 1)

	local places: { [number]: Vector3 } = {}
	local function Vertex(at: Vector3): number
		local id = mesh:AddVertex(at)
		places[id] = at
		return id
	end
	local function Face(a: number, b: number, c: number, colour: Color3, flat: boolean?)
		local pa, pb, pc = places[a], places[b], places[c]
		local normal = (pb - pa):Cross(pc - pa)
		if normal.Magnitude < 1e-6 then return end
		local face = mesh:AddTriangle(a, b, c)
		local way = if flat then up else mesh:AddNormal(normal.Unit)
		mesh:SetFaceNormals(face, { way, way, way })
		local shade = if flat then top else Shade(colour)
		mesh:SetFaceColors(face, { shade, shade, shade })
	end


	local corners = {}
	for i = 1, CORNERS do
		local angle = (i + rng:NextNumber(-0.33, 0.33)) / CORNERS * 2 * math.pi
		corners[i] = Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(0.33, 0.5)
	end
	local rim: { Vector3 } = {}
	for i, corner in corners do
		local after = corners[i % CORNERS + 1]
		for piece = 0, SPLIT - 1 do
			local at = corner:Lerp(after, piece / SPLIT)
			table.insert(rim, if piece == 0 then at else at * rng:NextNumber(0.87, 1.05))
		end
	end

	local rings: { { number } } = {}
	for layer, info in LAYERS do
		local ring = {}
		for i, at in rim do
			local out = at * (1 - info.In + rng:NextNumber(-info.Rough, info.Rough))
			ring[i] = Vertex(Vector3.new(out.X, 0.5 - info.Down + rng:NextNumber(-0.5, 0.5) * info.Rough, out.Z))
		end
		rings[layer] = ring
	end
	local count = #rim

	local middle = Vertex(Vector3.new(0, 0.5, 0))
	for i = 1, count do Face(middle, rings[1][i % count + 1], rings[1][i], TARMAC, true) end
	for layer = 1, #rings - 1 do
		local over, under = rings[layer], rings[layer + 1]
		local colour = LAYERS[layer + 1].Colour
		for i = 1, count do
			local n = i % count + 1
			Face(over[i], over[n], under[i], colour)
			Face(over[n], under[n], under[i], colour)
		end
	end
	local bottom = Vertex(Vector3.new(rng:NextNumber(-0.1, 0.1), -0.5, rng:NextNumber(-0.1, 0.1)))
	for i = 1, count do Face(bottom, rings[#rings][i], rings[#rings][i % count + 1], EARTH) end
	return mesh
end

local made: { MeshPart }? = nil


function RoadSlab.Kinds(): { MeshPart }
	if made then return made end
	local kinds = {}
	for seed = 1, KINDS do
		local ok, why = pcall(function()
			local mesh = Draw(seed)
			local result, content = (AssetService :: any):CreateDataModelContentAsync((Content :: any).fromObject(mesh))
			mesh:Destroy()
			assert(result == Enum.CreateContentResult.Success, tostring(result))
			local part = (AssetService :: any):CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
			part.Name, part.Material, part.Color = "RoadSlab", Enum.Material.Asphalt, Color3.new(1, 1, 1)
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			table.insert(kinds, part)
		end)
		if not ok then
			warn("[RoadSlab] " .. tostring(why))
			break
		end
	end
	made = kinds
	return kinds
end

return RoadSlab
