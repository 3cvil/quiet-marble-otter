


local Players = game:GetService("Players")

local MapWorld = {}

local GROUND = 231.5
MapWorld.GROUND = GROUND
local CELL = 4
local MARGIN = 0

local scales = workspace:WaitForChild("MapScales", math.huge)
local c1, c2 = scales:WaitForChild("Corner1", math.huge).Position, scales:WaitForChild("Corner2", math.huge).Position
MapWorld.Min = Vector2.new(math.min(c1.X, c2.X) - MARGIN, math.min(c1.Z, c2.Z) - MARGIN)
MapWorld.Max = Vector2.new(math.max(c1.X, c2.X) + MARGIN, math.max(c1.Z, c2.Z) + MARGIN)

if MapWorld.Max.X < 0 then MapWorld.Min = Vector2.new(math.min(MapWorld.Min.X, -1890), MapWorld.Min.Y) end
MapWorld.Size = MapWorld.Max - MapWorld.Min

local RGB = Color3.fromRGB

local BUDGET = 0.003
local sliceStart = os.clock()
function MapWorld.Breathe()
	if os.clock() - sliceStart > BUDGET then
		task.wait()
		sliceStart = os.clock()
	end
end

MapWorld.Colors = {
	Void = RGB(20, 25, 31),
	Water = RGB(38, 66, 98),
	Grass = RGB(50, 78, 54),
	Pavement = RGB(56, 62, 70),
	Road = RGB(168, 173, 180),
	Alley = RGB(140, 145, 152),
	Low = RGB(70, 77, 87),
	BuildingLow = RGB(84, 92, 104),
	BuildingHigh = RGB(122, 131, 144),
	Route = RGB(176, 82, 226),
}


local IGNORE = { [Enum.Material.Snow] = true, [Enum.Material.Glass] = true, [Enum.Material.ForceField] = true, [Enum.Material.Neon] = true }
local ROAD_FOLDERS = { Roads = true, RoadSeams = true }


local SLABS = { Road = "Road", Joint = "Road", Pavement = "Pavement", AlleySlab = "Alley", Lot = "Pavement", HoleFill = "Pavement", GapFill = "Pavement", Fill = "Pavement" }
local SLAB_FOLDERS = { "Roads", "Pavements", "Alleys", "Ground", "HoleFill" }
local function Slab(part: BasePart): string?
	local kind = part.Transparency >= 0.8 and part.CanCollide and SLABS[part.Name]
	if not kind then return nil end
	for _, name in SLAB_FOLDERS do
		if part:FindFirstAncestor(name) then return kind end
	end
	return nil
end


local function Folder(part: Instance): string?
	local node = part.Parent
	for _ = 1, 5 do
		if not node or node == workspace then return nil end
		if ROAD_FOLDERS[node.Name] then return "Road" end
		if node.Name == "Pavements" then return "Pavement" end
		node = node.Parent
	end
	return nil
end


function MapWorld.Street(part: Instance): boolean return Folder(part) ~= nil end

local GRASS = {
	[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true, [Enum.Material.Mud] = true,
}

local SKIP_ROOTS = {
	NPCs = true, NPCProps = true, CreatorRoom = true, Temp = true, ["R6 emotes"] = true, ["punch aims"] = true,
	MiniMapPArtsBackground = true, MapScales = true, FinderParts = true, CardboardBoxSpawns = true,
	["Animation Rig"] = true, ["Animation Rig - Pistol"] = true, ["OwnerRig"] = true,
}

local function Skip(part: BasePart): boolean
	local model = part:FindFirstAncestorWhichIsA("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") or model.Name == "ATM" then return true end
		model = model:FindFirstAncestorWhichIsA("Model")
	end
	return part:FindFirstAncestorWhichIsA("Tool") ~= nil or part:FindFirstAncestorWhichIsA("Accessory") ~= nil
end



local OVER = { Road = 0.06, Alley = 0.03 }
local CLUTTER = 1.5

local function Shape(part: BasePart)
	local dry = part:GetAttribute("DryMaterial")
	local material = if dry then Enum.Material[dry] else part.Material
	local cf, size = part.CFrame, part.Size
	local axes = { { cf.XVector, size.X }, { cf.YVector, size.Y }, { cf.ZVector, size.Z } }
	local halfY = (math.abs(cf.XVector.Y) * size.X + math.abs(cf.YVector.Y) * size.Y + math.abs(cf.ZVector.Y) * size.Z) / 2
	local top, bottom = cf.Y + halfY, cf.Y - halfY
	if top < GROUND - 6 or bottom > GROUND + 150 then return nil end
	local x, z = cf.X, cf.Z
	if x < MapWorld.Min.X or x > MapWorld.Max.X or z < MapWorld.Min.Y or z > MapWorld.Max.Y then return nil end

	local up = 1
	for i = 2, 3 do
		if math.abs(axes[i][1].Y) > math.abs(axes[up][1].Y) then up = i end
	end
	local a, b = axes[up % 3 + 1], axes[(up + 1) % 3 + 1]
	local w = a[2] * Vector2.new(a[1].X, a[1].Z).Magnitude
	local h = b[2] * Vector2.new(b[1].X, b[1].Z).Magnitude
	local rot = math.deg(math.atan2(a[1].Z, a[1].X))



	local function Wall()
		if not part.CanCollide or math.max(w, h) < CLUTTER or top < GROUND + 2.2 or bottom > GROUND + 5 then return nil end
		return { X = x, Z = z, W = w, H = h, Rot = rot, Top = top, Bottom = bottom, Kind = if math.max(w, h) < 6 then "Clutter" else "Wall", ZIndex = 0, Draw = false }
	end
	local slab = Slab(part)
	if not slab and part.Transparency >= 0.8 or IGNORE[material] or w * h < 10 then return Wall() end
	local round = part:IsA("Part") and (part.Shape == Enum.PartType.Ball or (part.Shape == Enum.PartType.Cylinder and up == 1))
	if round then
		local d = math.min(w, h)
		w, h = d, d
	end

	local height = top - bottom
	local kind
	if material == Enum.Material.Water then
		kind = "Water"
	elseif slab then
		kind = slab
	elseif top <= GROUND + 3 or (height <= 2.5 and top <= GROUND + 12) or (w * h >= 2000 and top <= GROUND + 8) then
		local folder = Folder(part)
		kind = if folder then folder
			elseif part.Name:lower():find("road") then "Road"
			elseif GRASS[material] then "Grass"
			else "Pavement"
	elseif top <= GROUND + 5 then
		kind = "Low"
	else
		kind = "Building"
	end


	local square = math.abs(((rot + 45) % 90) - 45) < 3
	local area = w * h
	if (kind == "Building" or kind == "Low") and (area < 50 or (not square and area < 200)) and not round then
		if kind == "Building" then return Wall() end
	end

	local color, zIndex = MapWorld.Colors[kind], 0
	if kind == "Building" then
		color = MapWorld.Colors.BuildingLow:Lerp(MapWorld.Colors.BuildingHigh, math.clamp((top - GROUND) / 60, 0, 1))
		zIndex = 34 + math.clamp(math.floor((top - GROUND) / 3), 0, 45)
	elseif kind == "Low" then
		zIndex = 33
	else
		zIndex = 1 + math.clamp(math.floor((top + (OVER[kind] or 0) - (GROUND - 6)) * 2), 0, 31)
	end

	return {
		X = x, Z = z, W = w, H = h, Rot = rot, Round = round,
		Top = top, Bottom = bottom, Kind = kind, Color = color, ZIndex = zIndex, Slab = slab ~= nil,
		Draw = kind ~= "Low" or (area >= 60 and square),
	}
end


function MapWorld.Scan()
	local shapes = {}
	local count = 0
	for _, root in workspace:GetChildren() do
		if SKIP_ROOTS[root.Name] or root:IsA("Camera") or root:IsA("Terrain") or Players:GetPlayerFromCharacter(root) then continue end
		local list = root:GetDescendants()
		local surface = root.Name == "City" and root:FindFirstChild("Surface")
		if root:IsA("BasePart") then table.insert(list, root) end
		for _, part in list do
			count += 1
			if count % 200 == 0 then MapWorld.Breathe() end
			if part:IsA("BasePart") and not (surface and part.Parent == surface) and not Skip(part) then
				local shape = Shape(part)
				if shape then table.insert(shapes, shape) end
			end
		end
	end
	table.sort(shapes, function(p, q)
		if p.ZIndex ~= q.ZIndex then return p.ZIndex < q.ZIndex end
		return p.Top + (OVER[p.Kind] or 0) < q.Top + (OVER[q.Kind] or 0)
	end)
	return shapes
end


local LOGOS, HOME, MUSIC = "rbxassetid://139642153606386", "rbxassetid://104513198782308", "rbxassetid://72388626683358"






MapWorld.Kinds = {
	ATM = { Label = "ATM Machine", Image = "rbxassetid://81300305635452", Color = RGB(70, 170, 95) },
	Bank = { Label = "Banks", Image = "rbxassetid://121821323216861", Color = RGB(46, 120, 74) },
	Guns = { Label = "Gun Store", Image = "rbxassetid://88100361566393", Color = RGB(200, 70, 60) },
	Food = { Label = "Food", Image = "rbxassetid://95141289577025", Color = RGB(232, 150, 50) },
	Shop = { Label = "Clothes & jewellery", Image = "rbxassetid://96850446714875", Color = RGB(60, 140, 210) },
	Pawn = { Label = "Pawn shop", Letter = "$", Disc = true, Color = RGB(176, 128, 40), Words = "printing plates gold chains" },
	Fuel = { Label = "Fuel", Image = "rbxassetid://131169216533051", Color = RGB(210, 175, 50) },
	Laundromat = { Label = "Laundromat", Image = "rbxassetid://71891157930079", Color = RGB(150, 110, 200) },
	Cars = { Label = "Cars & motorbikes", Image = "rbxassetid://107928438079438", Color = RGB(60, 170, 200) },
	Bikes = { Label = "Bike store", Drawn = "Bicycle", Color = RGB(44, 128, 104), Words = "bicycles bmx cycle shop" },
	Tuning = { Label = "Car tuning", Glyph = { LOGOS, 16 }, Color = RGB(222, 170, 50) },
	Lockers = { Label = "Storage lockers", Image = "rbxassetid://107295704888111", Color = RGB(130, 130, 145) },
	Police = { Label = "Police", Image = "rbxassetid://130836559679028", Color = RGB(60, 90, 200) },
	Housing = { Label = "Housing", Image = "rbxassetid://112920897270442", Color = RGB(220, 120, 160) },
	Home = { Label = "Your home", Glyph = { LOGOS, 8 }, Color = RGB(70, 190, 90) },
	Park = { Label = "Parks", Image = "rbxassetid://81537847146979", Color = RGB(90, 160, 80) },
	Scrap = { Label = "Scrap Dealer (buyer)", Letter = "S", Color = RGB(214, 160, 90), Words = "sell copper wire coil" },
	Tony = { Label = "Businessman Tony", Letter = "T", Color = RGB(120, 150, 215), Words = "hacking device dye pack jammer" },
	Van = { Label = "Vern (machines)", Letter = "V", Color = RGB(196, 188, 170), Words = "cash printer cutter sewing machine white van printing" },
	Job = { Label = "Porch Pirate (buyer)", Letter = "P", Color = RGB(240, 210, 70), Words = "sell sneakers lettuce crates parcels boxes jobs" },
	CardSeller = { Label = "Card Seller", Letter = "C", Color = RGB(120, 220, 230), Words = "card dealer man cards" },
	Homeless = { Label = "Homeless people", Letter = "?", Color = RGB(176, 168, 150), Minor = true, Words = "card dealer man cards tip" },
	Barber = { Label = "Barber", Letter = "B", Disc = true, Color = RGB(200, 90, 120) },
	Surgery = { Label = "Plastic surgery", Glyph = { HOME, 3 }, Color = RGB(40, 170, 170) },
	Gym = { Label = "Gym", Letter = "G", Disc = true, Color = RGB(196, 74, 48) },
	Subway = { Label = "Subway", Letter = "M", Disc = true, Color = RGB(48, 92, 190) },
	Market = { Label = "Flea market", Glyph = { LOGOS, 5 }, Color = RGB(176, 112, 48) },
	Delivery = { Label = "Box delivery", Glyph = { LOGOS, 3 }, Color = RGB(150, 104, 62) },
	Ober = { Label = "Ober HQ", Glyph = { LOGOS, 12 }, Color = RGB(122, 166, 28) },
	CarWash = { Label = "Car wash", Glyph = { MUSIC, 22 }, Color = RGB(50, 130, 215) },
	Nails = { Label = "Nails", Glyph = { HOME, 12 }, Color = RGB(226, 80, 150) },
	Wok = { Label = "Food orders", Glyph = { LOGOS, 18 }, Color = RGB(214, 84, 40) },
	Ironing = { Label = "Ironing", Glyph = { LOGOS, 6 }, Color = RGB(108, 120, 200) },
	Race = { Label = "Races", Glyph = { LOGOS, 15 }, Color = RGB(40, 44, 52) },
	Meet = { Label = "Car meet", Glyph = { LOGOS, 19 }, Color = RGB(130, 78, 200) },
	Club = { Label = "Club", Glyph = { LOGOS, 7 }, Color = RGB(200, 50, 170) },
	Boats = { Label = "Boats", Letter = "B", Disc = true, Color = RGB(30, 120, 170) },
	Skydive = { Label = "Skydiving", Letter = "H", Disc = true, Color = RGB(80, 160, 225) },
	Fun = { Label = "Things to do", Glyph = { LOGOS, 14 }, Color = RGB(70, 190, 190) },
	Supplies = { Label = "Food & supplies", Glyph = { LOGOS, 11 }, Color = RGB(84, 150, 70), Minor = true },
	Copper = { Label = "Scrap copper", Glyph = { LOGOS, 13 }, Color = RGB(190, 104, 56), Minor = true },
	Safe = { Label = "Shop safes", Glyph = { HOME, 11 }, Color = RGB(84, 90, 100), Minor = true },
}
MapWorld.Kinds.Food.Minor = true
MapWorld.MyCar = { Glyph = { LOGOS, 9 } }

MapWorld.KindOrder = {
	"ATM", "Guns", "Shop", "Pawn", "Barber", "Surgery", "Gym", "Food", "Supplies", "Laundromat", "Cars", "Bikes", "Tuning", "Subway", "Lockers", "Home", "Housing",
	"Scrap", "Tony", "Van", "CardSeller", "Homeless", "Market", "Job", "Delivery", "Ober", "CarWash", "Nails", "Wok", "Ironing",
	"Race", "Meet", "Club", "Boats", "Skydive", "Fun", "Safe",
}

local Laundries = require(script.Parent:WaitForChild("Laundries")) :: { [string]: boolean }
local PLACES = {
	["Mo' Guns & Ammo"] = "Guns",
	["Hollis Hunting & Rifle"] = "Guns",
	["Bottom Dollar Cleaning"] = "Laundromat",
}

local FOOD = { ["FOOD MART"] = "Food", LIQUORS = "Food", ["FISH & CHIPS"] = "Food", WINGS = "Food", ["DOLLAR PLUS"] = "Supplies", GROCERY = "Supplies" }

local ACTIVITIES = { ["Car Meet"] = "Meet", Club = "Club", ["Boat hire"] = "Boats", ["Package Run"] = "Boats", Helicopter = "Skydive" }

local function Centre(thing: Instance): Vector3?
	if thing:IsA("Model") then

		if thing.Parent and thing.Parent.Name == "Activities" then return thing:GetPivot().Position end
		local ok, cf = pcall(thing.GetBoundingBox, thing)
		return if ok then cf.Position else nil
	elseif thing:IsA("BasePart") then
		return thing.Position
	end
	local sum, n = Vector3.zero, 0
	for _, d in thing:GetDescendants() do
		if d:IsA("BasePart") then sum += d.Position; n += 1 end
	end
	return if n > 0 then sum / n else nil
end
MapWorld.Centre = Centre




function MapWorld.Places()
	local places = {}
	local function Add(kind, name, instance, building, at: Vector3?)
		if instance then table.insert(places, { Kind = kind, Name = name, Instance = instance, Building = building, At = at }) end
	end
	local organised = workspace:FindFirstChild("Organised")
	if organised then
		local seen = {}
		for _, d in organised:GetDescendants() do
			local kind = PLACES[d.Name]
			if kind and d:IsA("Model") and not seen[d] then
				seen[d] = true

				local keeper
				for _, child in d:GetChildren() do
					if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then keeper = child break end
				end
				Add(kind, d.Name, keeper or d, d)
			end
		end
		local other = organised:FindFirstChild("Other")
		if other then

			local lockers = other:FindFirstChild("StorageLockers")
			for _, locker in if lockers then lockers:GetChildren() else {} do Add("Lockers", "Storage lockers", locker) end
			local dealer = other:FindFirstChild("CarDealership")
			Add("Cars", "Vehicle dealership", dealer and (dealer:FindFirstChild("MapSpot") or dealer))
			local spots = other:FindFirstChild("Spawns") and other.Spawns:FindFirstChild("VIPSpots")
			if spots then
				Add("Housing", "Housing", spots:FindFirstChild("Projects"))
			end

			local homes = other:FindFirstChild("HousingInteracts")
			for _, door in if homes then homes:GetChildren() else {} do
				if door.Name ~= "Door" and door:IsA("BasePart") then Add("Housing", door:GetAttribute("PropertyName") or door.Name, door, nil, door.Position) end
			end
			local boxes = other:FindFirstChild("Electrical Boxes")
			for _, box in if boxes then boxes:GetChildren() else {} do
				if box:IsA("Model") then Add("Copper", "Substation", box, nil, box:GetPivot().Position) end
			end
		end
	end

	local districts = workspace:FindFirstChild("City") and workspace.City:FindFirstChild("Districts")
	if districts then
		for _, zone in districts:GetChildren() do
			for _, b in zone:GetChildren() do
				local name = b:GetAttribute("PlaceName")
				local shop, kind, inside = b:GetAttribute("ShopName") or name, b:GetAttribute("Kind"), b:FindFirstChild("Interior")
				local floor, safe = inside and inside:FindFirstChild("Floor"), inside and inside:FindFirstChild("ShopSafe")
				local panel, market = b:FindFirstChild("WiringPanel"), b:FindFirstChild("FleaMarket")
				if floor and FOOD[kind] and not b:GetAttribute("Derelict") and inside:FindFirstChild("TB_SodaFridge") then Add(FOOD[kind], shop, b, b, floor.Position)
				elseif floor and kind == "GYM" then Add("Gym", shop, b, b, floor.Position) end
				if safe then Add("Safe", "Safe: " .. shop, safe, b, safe:GetPivot().Position) end
				if panel then Add("Copper", "Wiring", panel) end
				if market then Add("Market", "Flea market", market) end
				if name and PLACES[name] then Add(PLACES[name], name, b, b)
				elseif kind == "LAUNDRY" and Laundries[shop] then Add("Laundromat", shop, b, b)
				elseif kind == "PAWN" then Add("Pawn", shop, b, b)
				elseif b:GetAttribute("OutfitStore") then Add("Shop", b:GetAttribute("ShopName"), b, b)
				elseif b:GetAttribute("Customs") then Add("Tuning", b.Name, b.Garage.MapSpot)
				elseif b:GetAttribute("BikeStore") then Add("Bikes", "Bike store", b, b)
				elseif b:GetAttribute("Barber") then Add("Barber", b:GetAttribute("ShopName"), b, b)
				elseif b:GetAttribute("Surgery") then Add("Surgery", b:GetAttribute("ShopName"), b, b) end
			end
		end
	end
	local activities = workspace:FindFirstChild("City") and workspace.City:FindFirstChild("Activities")
	for _, thing in if activities then activities:GetChildren() else {} do
		local kind = ACTIVITIES[thing.Name] or (if thing.Name:find("^Race ") then "Race" else "Fun")
		if thing:GetAttribute("PlaceName") then Add(kind, thing:GetAttribute("PlaceName"), thing, thing) end
	end
	local subway = workspace:FindFirstChild("City") and workspace.City:FindFirstChild("Subway")
	for _, station in if subway then subway:GetChildren() else {} do
		local out = station:FindFirstChild("Entrance") and station.Entrance:FindFirstChild("StreetOut")
		Add("Subway", station.Name .. " station", out)
	end
	local truck = workspace:GetAttribute("DeliveryTruck")
	if typeof(truck) == "Vector3" then Add("Delivery", "Box delivery", workspace:FindFirstChild("DeliveryTruck"), nil, truck) end
	local hq = workspace:FindFirstChild("City") and workspace.City:FindFirstChild("OberHQ")
	Add("Ober", "Ober HQ", hq, hq)
	local npcs = workspace:FindFirstChild("NPCs")
	if npcs then
		for _, npc in npcs:GetChildren() do
			if npc.Name == "Scrap Dealer" then Add("Scrap", "Scrap Dealer", npc)
			elseif npc.Name == "Businessman Tony" then Add("Tony", npc.Name, npc)
			elseif npc.Name == "Vern" then Add("Van", npc.Name, npc)
			elseif npc.Name == "Porch Pirate" then Add("Job", "Porch Pirate", npc) end
		end
	end
	return places
end


function MapWorld.ATMs()
	local other = workspace:FindFirstChild("Organised") and workspace.Organised:FindFirstChild("Other")
	local folder = other and other:FindFirstChild("ATMs")
	return if folder then folder:GetChildren() else {}
end





MapWorld.Photo = if MapWorld.Max.X < 0 then {
	Origin = Vector2.new(-1904, -1007),
	Tiles = {
		{ "rbxassetid://104644472304532", 0, 0, 924, 768 }, { "rbxassetid://101195124977993", 924, 0, 925, 768 },
		{ "rbxassetid://115807707491186", 0, 768, 924, 768 }, { "rbxassetid://71302612384950", 924, 768, 925, 768 },
		{ "rbxassetid://81429359661139", 0, 1536, 924, 769 }, { "rbxassetid://138141001282850", 924, 1536, 925, 769 },
	},
} else {
	Origin = Vector2.new(-1664, -1030),
	Tiles = {
		{ "rbxassetid://70621514198534", 0, 0, 755, 1010 }, { "rbxassetid://89859191387364", 755, 0, 755, 1010 }, { "rbxassetid://84498194337281", 1510, 0, 754, 1010 },
		{ "rbxassetid://139637853252286", 0, 1010, 755, 1010 }, { "rbxassetid://96623887061270", 755, 1010, 755, 1010 }, { "rbxassetid://114015421655220", 1510, 1010, 754, 1010 },
		{ "rbxassetid://118276483399900", 0, 2020, 755, 1010 }, { "rbxassetid://117867492444600", 755, 2020, 755, 1010 }, { "rbxassetid://135864330580984", 1510, 2020, 754, 1010 },
	},
}



local SQRT2 = math.sqrt(2)

local COST = { Road = 4, Alley = 200, Pavement = 120, Grass = 160, Water = 0 }
local NARROW = 250
local WIDE = 3
local STEP = 1.2
local DRIVING = 4



local CENTRE_CELLS = 8
local SUNK = 2.9
local ROAD_MAX = COST.Road + 2 * CENTRE_CELLS


function MapWorld.BuildGrid(shapes)
	local nx, nz = math.ceil(MapWorld.Size.X / CELL), math.ceil(MapWorld.Size.Y / CELL)
	local cost = buffer.create(nx * nz)
	local blocked = buffer.create(nx * nz)
	local tight = buffer.create(nx * nz)
	local done = 0

	local function Paint(s, grow: number, fn)
		local rad = math.rad(s.Rot)
		local cs, sn = math.cos(rad), math.sin(rad)
		local cx, cz = s.X - MapWorld.Min.X, s.Z - MapWorld.Min.Y
		local hw, hh = s.W / 2 + grow, s.H / 2 + grow
		local ex = math.abs(cs) * hw + math.abs(sn) * hh
		local ez = math.abs(sn) * hw + math.abs(cs) * hh
		for gz = math.max(0, math.floor((cz - ez) / CELL)), math.min(nz - 1, math.floor((cz + ez) / CELL)) do
			local pz = (gz + 0.5) * CELL - cz
			for gx = math.max(0, math.floor((cx - ex) / CELL)), math.min(nx - 1, math.floor((cx + ex) / CELL)) do
				local px = (gx + 0.5) * CELL - cx
				if math.abs(px * cs + pz * sn) <= hw and math.abs(-px * sn + pz * cs) <= hh then
					fn(gz * nx + gx)
				end
			end
		end
		done += 1
		if done % 20 == 0 then MapWorld.Breathe() end
	end

	for _, s in shapes do
		local c = COST[s.Kind]
		if c then
			if s.Top < GROUND - SUNK then c = 0 end
			local step = not s.Slab and s.Top >= GROUND + STEP
			local lying = not s.Slab and not step and s.Kind ~= "Road"
			Paint(s, 0, function(i)
				if lying and buffer.readu8(cost, i) == COST.Road then return end
				buffer.writeu8(cost, i, c)
				buffer.writeu8(tight, i, if step then 1 else 0)
			end)
		end
	end
	for _, s in shapes do
		if (s.Kind == "Building" or s.Kind == "Low" or s.Kind == "Wall") and s.Bottom < GROUND + 7 then
			Paint(s, CELL / 2, function(i)
				buffer.writeu8(blocked, i, 1)
				buffer.writeu8(tight, i, 1)
			end)
		elseif s.Kind == "Clutter" then
			Paint(s, CELL / 2, function(i)
				if buffer.readu8(cost, i) ~= COST.Road then buffer.writeu8(tight, i, 1) end
			end)
		end
	end

	local function Wide(clear: (number) -> boolean): buffer
		local wide = buffer.create(nx * nz)
		local above = table.create(nx, 0)
		for z = 0, nz - 1 do
			local along = 0
			for x = 0, nx - 1 do
				local i = z * nx + x
				above[x + 1] = if clear(i) then above[x + 1] + 1 else 0
				along = if above[x + 1] >= WIDE then along + 1 else 0
				if along < WIDE then continue end
				for j = i - (WIDE - 1) * nx, i, nx do buffer.fill(wide, j - WIDE + 1, 1, WIDE) end
			end
			MapWorld.Breathe()
		end
		return wide
	end

	local street, room = Wide(function(i) return buffer.readu8(cost, i) == COST.Road end), Wide(function(i) return buffer.readu8(tight, i) == 0 end)
	for i = 0, nx * nz - 1 do
		if buffer.readu8(cost, i) == 0 then continue end
		if buffer.readu8(room, i) == 0 then
			buffer.writeu8(cost, i, NARROW)
		elseif buffer.readu8(cost, i) == COST.Road and buffer.readu8(street, i) == 0 then
			buffer.writeu8(cost, i, COST.Pavement)
		end
	end


	local road = COST.Road
	local dist = buffer.create(nx * nz)
	for i = 0, nx * nz - 1 do
		buffer.writeu8(dist, i, if buffer.readu8(cost, i) == road and buffer.readu8(blocked, i) == 0 then 255 else 0)
	end
	local function Relax(i, j)
		local d = buffer.readu8(dist, j) + 1
		if d < buffer.readu8(dist, i) then buffer.writeu8(dist, i, d) end
	end
	for z = 0, nz - 1 do
		for x = 0, nx - 1 do
			local i = z * nx + x
			if buffer.readu8(dist, i) > 0 then
				if x > 0 then Relax(i, i - 1) end
				if z > 0 then Relax(i, i - nx) end
				if x > 0 and z > 0 then Relax(i, i - nx - 1) end
				if x < nx - 1 and z > 0 then Relax(i, i - nx + 1) end
			end
		end
	end
	MapWorld.Breathe()
	for z = nz - 1, 0, -1 do
		for x = nx - 1, 0, -1 do
			local i = z * nx + x
			if buffer.readu8(dist, i) > 0 then
				if x < nx - 1 then Relax(i, i + 1) end
				if z < nz - 1 then Relax(i, i + nx) end
				if x < nx - 1 and z < nz - 1 then Relax(i, i + nx + 1) end
				if x > 0 and z < nz - 1 then Relax(i, i + nx - 1) end
			end
		end
	end
	for i = 0, nx * nz - 1 do
		if buffer.readu8(blocked, i) == 1 then
			buffer.writeu8(cost, i, 0)
		else
			local d = buffer.readu8(dist, i)
			if d > 0 then buffer.writeu8(cost, i, road + 2 * math.max(0, CENTRE_CELLS - d)) end
		end
	end


	local group = buffer.create(nx * nz * 2)
	local best, bestSize, groups = 0, 0, 0
	for first = 0, nx * nz - 1 do
		if buffer.readu8(cost, first) == 0 or buffer.readu16(group, first * 2) > 0 then continue end
		groups = math.min(groups + 1, 65535)
		buffer.writeu16(group, first * 2, groups)
		local list, size = { first }, 0
		while #list > 0 do
			local i = table.remove(list) :: number
			size += 1
			if size % 500 == 0 then MapWorld.Breathe() end
			local x, z = i % nx, i // nx
			for _, j in { if x > 0 then i - 1 else i, if x < nx - 1 then i + 1 else i, if z > 0 then i - nx else i, if z < nz - 1 then i + nx else i } do
				if buffer.readu8(cost, j) > 0 and buffer.readu16(group, j * 2) == 0 then
					buffer.writeu16(group, j * 2, groups)
					table.insert(list, j)
				end
			end
		end
		if size > bestSize then best, bestSize = groups, size end
	end
	for i = 0, nx * nz - 1 do
		if buffer.readu16(group, i * 2) ~= best then buffer.writeu8(cost, i, 0) end
	end
	return { NX = nx, NZ = nz, Cost = cost }
end

local function Cell(grid, x: number, z: number): number?
	local gx = math.floor((x - MapWorld.Min.X) / CELL)
	local gz = math.floor((z - MapWorld.Min.Y) / CELL)
	if gx < 0 or gz < 0 or gx >= grid.NX or gz >= grid.NZ then return nil end
	return gz * grid.NX + gx
end


local function NearestOpen(grid, index: number?): number?
	if not index then return nil end
	local nx, nz = grid.NX, grid.NZ
	local x0, z0 = index % nx, index // nx
	for r = 0, 60 do
		for dz = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) == r then
					local x, z = x0 + dx, z0 + dz
					if x >= 0 and z >= 0 and x < nx and z < nz and buffer.readu8(grid.Cost, z * nx + x) > 0 then
						return z * nx + x
					end
				end
			end
		end
	end
	return nil
end

local DIRS = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, SQRT2 }, { 1, -1, SQRT2 }, { -1, 1, SQRT2 }, { -1, -1, SQRT2 } }




local CUT = 10
local function CostAt(grid, p: Vector2): number
	local gx = math.floor((p.X - MapWorld.Min.X) / CELL)
	local gz = math.floor((p.Y - MapWorld.Min.Y) / CELL)
	if gx < 0 or gz < 0 or gx >= grid.NX or gz >= grid.NZ then return 0 end
	return buffer.readu8(grid.Cost, gz * grid.NX + gx)
end

function MapWorld.Open(grid, x: number, z: number): boolean return CostAt(grid, Vector2.new(x, z)) > 0 end


function MapWorld.NearestRoad(grid, at: Vector3, reach: number): Vector2?
	local index = Cell(grid, at.X, at.Z)
	if not index then return nil end
	local nx, x0, z0, cells = grid.NX, index % grid.NX, index // grid.NX, math.ceil(reach / CELL)
	local best: Vector2?, nearest = nil, reach
	for z = math.max(z0 - cells, 0), math.min(z0 + cells, grid.NZ - 1) do
		for x = math.max(x0 - cells, 0), math.min(x0 + cells, nx - 1) do
			local cost = buffer.readu8(grid.Cost, z * nx + x)
			if cost < COST.Road or cost > ROAD_MAX - 4 then continue end
			local middle = Vector2.new(MapWorld.Min.X + (x + 0.5) * CELL, MapWorld.Min.Y + (z + 0.5) * CELL)
			local away = (middle - Vector2.new(at.X, at.Z)).Magnitude
			if away < nearest then best, nearest = middle, away end
		end
	end
	return best
end

local function Smooth(points: { Vector2 }, grid): { Vector2 }
	for pass = 1, 2 do
		local cut = if pass == 1 then CUT else CUT * 0.45
		local out = { points[1] }
		for k = 2, #points - 1 do
			local a, p, b = points[k - 1], points[k], points[k + 1]
			local pa, pb = a - p, b - p
			local la, lb = pa.Magnitude, pb.Magnitude
			local c = math.min(cut, la * 0.45, lb * 0.45)
			local ok = c > 0.5 and pa.Unit:Dot(pb.Unit) > -0.995
			local q1, q2
			if ok then
				q1, q2 = p + pa.Unit * c, p + pb.Unit * c
				local limit = math.max(CostAt(grid, p), ROAD_MAX)
				for t = 0.25, 0.75, 0.25 do
					local v = CostAt(grid, q1:Lerp(q2, t))
					if v == 0 or v > limit then ok = false break end
				end
			end
			if ok then
				table.insert(out, q1)
				table.insert(out, (q1 + q2) * 0.25 + p * 0.5)
				table.insert(out, q2)
			else
				table.insert(out, p)
			end
		end
		table.insert(out, points[#points])
		points = out
	end
	return points
end


function MapWorld.OnRoad(grid, at: Vector2): boolean
	local cost = CostAt(grid, at)
	return cost > 0 and cost <= ROAD_MAX
end

local spare: { buffer }? = nil






local function Search(grid, start: number, goals: { [number]: any }, aim: number?, by: string?, stopped: (() -> boolean)?): (number?, { buffer })
	local nx, nz, cost = grid.NX, grid.NZ, grid.Cost
	local n = nx * nz
	local space = spare or { buffer.create(n * 4), buffer.create(n * 4), buffer.create(n) }
	spare = nil
	local gScore, came, closed = space[1], space[2], space[3]
	buffer.fill(gScore, 0, 0x7F)
	buffer.fill(closed, 0, 0)
	local heapF, heapI, size = {}, {}, 0
	local gx, gz = (aim or 0) % nx, (aim or 0) // nx

	local function Push(i, f)
		size += 1
		local k = size
		while k > 1 do
			local parent = k // 2
			if heapF[parent] <= f then break end
			heapF[k], heapI[k] = heapF[parent], heapI[parent]
			k = parent
		end
		heapF[k], heapI[k] = f, i
	end
	local function Pop()
		local top = heapI[1]
		local lastF, lastI = heapF[size], heapI[size]
		heapF[size], heapI[size] = nil, nil
		size -= 1
		local k = 1
		while true do
			local child = k * 2
			if child > size then break end
			if child < size and heapF[child + 1] < heapF[child] then child += 1 end
			if heapF[child] >= lastF then break end
			heapF[k], heapI[k] = heapF[child], heapI[child]
			k = child
		end
		if size > 0 then heapF[k], heapI[k] = lastF, lastI end
		return top
	end
	local function Guess(i)
		if not aim then return 0 end
		local dx, dz = math.abs(i % nx - gx), math.abs(i // nx - gz)
		return ((dx + dz) + (SQRT2 - 2) * math.min(dx, dz)) * COST.Road * 2
	end

	local off, walking = if by == "Car" then DRIVING else 1, by == "Foot"
	buffer.writef32(gScore, start * 4, 0)
	Push(start, Guess(start))
	local steps = 0
	while size > 0 do
		local current = Pop()
		if buffer.readu8(closed, current) == 1 then continue end
		buffer.writeu8(closed, current, 1)
		if goals[current] then return current, space end
		steps += 1
		if steps % 50 == 0 then
			MapWorld.Breathe()
			if stopped and stopped() then break end
		end
		if steps > 400000 then break end
		local cx, cz = current % nx, current // nx
		local here = buffer.readf32(gScore, current * 4)
		local hereCost = buffer.readu8(cost, current)
		if walking then hereCost = 1 elseif hereCost > ROAD_MAX then hereCost *= off end
		for _, d in DIRS do
			local x, z = cx + d[1], cz + d[2]
			if x < 0 or z < 0 or x >= nx or z >= nz then continue end
			local i = z * nx + x
			local c = buffer.readu8(cost, i)
			if c == 0 or buffer.readu8(closed, i) == 1 then continue end
			if d[3] > 1 and (buffer.readu8(cost, cz * nx + x) == 0 or buffer.readu8(cost, z * nx + cx) == 0) then continue end
			if walking then c = 1 elseif c > ROAD_MAX then c *= off end
			local g = here + d[3] * (c + hereCost) / 2
			if g < buffer.readf32(gScore, i * 4) then
				buffer.writef32(gScore, i * 4, g)
				buffer.writei32(came, i * 4, current)
				Push(i, g + Guess(i))
			end
		end
	end
	return nil, space
end


function MapWorld.FirstReached(grid, from: Vector3, spots: { Vector2 }): number?
	local start = NearestOpen(grid, Cell(grid, from.X, from.Z))
	if not start then return nil end
	local goals: { [number]: number } = {}
	for i, at in spots do
		local cell = NearestOpen(grid, Cell(grid, at.X, at.Y))
		if cell and not goals[cell] then goals[cell] = i end
	end
	if next(goals) == nil then return nil end
	local found, space = Search(grid, start, goals)
	spare = space
	return found and goals[found]
end



function MapWorld.FindPath(grid, from: Vector3, to: Vector3, driving: boolean?, stopped: (() -> boolean)?): { Vector2 }?
	local nx, cost = grid.NX, grid.Cost
	local start, goal = NearestOpen(grid, Cell(grid, from.X, from.Z)), NearestOpen(grid, Cell(grid, to.X, to.Z))
	if not start or not goal then return nil end

	local function Back(space: { buffer }, at: number, began: number): { number }
		local chain = { at }
		while at ~= began do
			at = buffer.readi32(space[2], at * 4)
			table.insert(chain, at)
		end
		return chain
	end
	local kerb, walk = goal, { goal }
	if driving then
		local roads = setmetatable({}, { __index = function(_, i) return buffer.readu8(cost, i) <= ROAD_MAX end })
		local at, space = Search(grid, goal, roads, nil, "Foot", stopped)
		if at then kerb, walk = at, Back(space, at, goal) end
		spare = space
	end
	local by = if driving then "Car" else nil
	local found, space = Search(grid, start, { [kerb] = true }, kerb, by, stopped)
	if not found and kerb ~= goal and not (stopped and stopped()) then
		spare = space
		kerb, walk = goal, { goal }
		found, space = Search(grid, start, { [goal] = true }, goal, by, stopped)
	end
	if not found then
		spare = space
		return nil
	end
	local cells = Back(space, kerb, start)
	spare = space
	for k = 1, #cells // 2 do
		cells[k], cells[#cells - k + 1] = cells[#cells - k + 1], cells[k]
	end
	table.move(walk, 2, #walk, #cells + 1, cells)

	local function Centre(c: number): Vector2
		return Vector2.new(MapWorld.Min.X + (c % nx + 0.5) * CELL, MapWorld.Min.Y + (c // nx + 0.5) * CELL)
	end





	local MAX_DRIFT = 1.5
	local function Clear(a: number, b: number, limit: number, fromK: number, toK: number): boolean
		local ax, az, bx, bz = a % nx, a // nx, b % nx, b // nx
		local steps = math.max(math.abs(bx - ax), math.abs(bz - az)) * 2
		for t = 1, steps - 1 do
			local x = math.floor(ax + (bx - ax) * t / steps + 0.5)
			local z = math.floor(az + (bz - az) * t / steps + 0.5)
			local c = buffer.readu8(cost, z * nx + x)
			if c == 0 or c > limit then return false end
		end
		local lx, lz = bx - ax, bz - az
		local length = math.sqrt(lx * lx + lz * lz)
		if length > 0 then
			for m = fromK + 1, toK - 1 do
				local c = cells[m]
				local px, pz = c % nx - ax, c // nx - az
				if math.abs(px * lz - pz * lx) / length > MAX_DRIFT then return false end
			end
		end
		return true
	end
	local points = { Vector2.new(from.X, from.Z) }
	local anchor, k = 1, 2
	local worst = buffer.readu8(cost, cells[1])
	while k <= #cells do
		worst = math.max(worst, buffer.readu8(cost, cells[k]))

		local limit = if worst <= ROAD_MAX then math.min(worst + 2, ROAD_MAX) else worst
		if not Clear(cells[anchor], cells[k], limit, anchor, k) then
			anchor = k - 1
			table.insert(points, Centre(cells[anchor]))
			worst = math.max(buffer.readu8(cost, cells[anchor]), buffer.readu8(cost, cells[k]))
		end
		k += 1
		if k % 5 == 0 then
			MapWorld.Breathe()
			if stopped and stopped() then return nil end
		end
	end
	table.insert(points, Vector2.new(to.X, to.Z))
	return Smooth(points, grid)
end

return MapWorld
