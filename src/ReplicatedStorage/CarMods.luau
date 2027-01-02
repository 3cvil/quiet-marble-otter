









local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CarCharacter = require(ReplicatedStorage.Client.CarCharacter)
local CarWheelFit = require(ReplicatedStorage.Client.CarWheelFit)

local CarWear = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarWear"))

local CarMods = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local BLACK = rgb(8, 8, 10)



CarMods.Categories = {
	{
		Key = "Paint", Name = "Paint", Options = {
			{ Key = "Stock", Name = "Factory paint", Price = 0 },
			{ Key = "Black", Name = "Jet black", Price = 1500, Color = rgb(18, 18, 20) },
			{ Key = "White", Name = "Ice white", Price = 1500, Color = rgb(232, 234, 236) },
			{ Key = "Silver", Name = "Silver", Price = 1500, Color = rgb(160, 164, 170) },
			{ Key = "Grey", Name = "Gunmetal", Price = 1500, Color = rgb(62, 66, 72) },
			{ Key = "Brown", Name = "Root beer", Price = 1500, Color = rgb(70, 36, 20) },
			{ Key = "Maroon", Name = "Maroon", Price = 2500, Color = rgb(92, 16, 26) },
			{ Key = "Orange", Name = "Sunset orange", Price = 2500, Color = rgb(220, 96, 20) },
			{ Key = "Yellow", Name = "Taxi yellow", Price = 2500, Color = rgb(236, 180, 20) },
			{ Key = "SkyBlue", Name = "Sky blue", Price = 3000, Color = rgb(70, 140, 220) },
			{ Key = "Red", Name = "Candy red", Price = 4000, Color = rgb(170, 14, 20) },
			{ Key = "Teal", Name = "Teal", Price = 4000, Color = rgb(20, 120, 130) },
			{ Key = "Lime", Name = "Lime", Price = 5000, Color = rgb(120, 200, 40) },
			{ Key = "Green", Name = "Racing green", Price = 6000, Color = rgb(18, 70, 40) },
			{ Key = "Blue", Name = "Midnight blue", Price = 6000, Color = rgb(20, 34, 90) },
			{ Key = "Pink", Name = "Hot pink", Price = 10000, Color = rgb(230, 70, 150) },
			{ Key = "Purple", Name = "Royal purple", Price = 15000, Color = rgb(80, 30, 130) },
			{ Key = "Mint", Name = "Mint", Price = 0, Friends = 1, Color = rgb(130, 230, 185) },
			{ Key = "Gold", Name = "Gold", Price = 0, Friends = 3, Color = rgb(224, 168, 40) },
		},
	},
	{
		Key = "Finish", Name = "Paint finish", Options = {
			{ Key = "Stock", Name = "Gloss", Price = 0 },
			{ Key = "Matte", Name = "Matte", Price = 6000, Material = Enum.Material.Rubber, Reflectance = 0 },
			{ Key = "Metallic", Name = "Metal flake", Price = 30000, Material = Enum.Material.Foil },
			{ Key = "Chrome", Name = "Chrome", Price = 250000, Material = Enum.Material.Foil, Reflectance = 0.6 },
		},
	},
	{
		Key = "Exhaust", Name = "Exhaust", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Stock exhaust", Price = 0 },
			{ Key = "Sport", Name = "Sport exhaust", Price = 6000, Note = "Louder, the odd pop" },
			{ Key = "Straight", Name = "Straight pipe", Price = 45000, Note = "Very loud, shoots flames" },
		},
	},
	{


		Key = "Suspension", Name = "Suspension", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "Factory", Price = 0, Stiff = 1, Firm = 0, Roll = 1.3 },
			{ Key = "Street", Name = "Street", Price = 3500, Stiff = 1.3, Firm = 0.35, Roll = 1.5, Note = "Firmer, less body roll" },
			{ Key = "Sport", Name = "Sport coilovers", Price = 8000, Stiff = 1.7, Firm = 0.6, Roll = 1.9, Note = "Flat in corners" },
			{ Key = "Race", Name = "Race coilovers", Price = 15000, Stiff = 2.2, Firm = 0.8, Roll = 2.5, Note = "Stiffest" },
		},
	},
	{

		Key = "Height", Name = "Ride height", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "Stock height", Price = 0, Drop = 0 },
			{ Key = "Lowered", Name = "Lowered", Price = 2000, Drop = -0.35 },
			{ Key = "Slammed", Name = "Slammed", Price = 20000, Drop = -0.7, Note = "Very low" },
			{ Key = "Raised", Name = "Raised", Price = 2000, Drop = 0.4 },
			{ Key = "Lifted", Name = "Lifted", Price = 20000, Drop = 0.9, Note = "Sits tall" },
		},
	},
	{
		Key = "Spoiler", Name = "Spoiler", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "Stock", Price = 0 },
			{ Key = "Ducktail", Name = "Ducktail", Price = 4000 },
			{ Key = "Street", Name = "Street wing", Price = 15000 },
			{ Key = "GT", Name = "GT wing", Price = 60000 },
		},
	},
	{
		Key = "Rims", Name = "Rim colour", Options = {
			{ Key = "Stock", Name = "Stock", Price = 0 },
			{ Key = "Black", Name = "Gloss black", Price = 2000, Color = rgb(20, 20, 22) },
			{ Key = "Red", Name = "Red", Price = 2000, Color = rgb(170, 20, 24) },
			{ Key = "White", Name = "White", Price = 2000, Color = rgb(230, 230, 230) },
			{ Key = "Chrome", Name = "Chrome", Price = 30000, Color = rgb(220, 222, 226), Material = Enum.Material.Foil, Reflectance = 0.5 },
			{ Key = "Gold", Name = "Gold", Price = 120000, Color = rgb(212, 160, 40), Material = Enum.Material.Foil, Reflectance = 0.3 },
		},
	},
	{
		Key = "Bars", Name = "Handlebars", For = { Bicycle = true }, Options = {
			{ Key = "Stock", Name = "Stock", Price = 0 },
			{ Key = "Red", Name = "Red", Price = 2000, Color = rgb(170, 20, 24) },
			{ Key = "Blue", Name = "Blue", Price = 2000, Color = rgb(30, 80, 190) },
			{ Key = "White", Name = "White", Price = 2000, Color = rgb(230, 230, 230) },
			{ Key = "Chrome", Name = "Chrome", Price = 30000, Color = rgb(220, 222, 226), Material = Enum.Material.Foil, Reflectance = 0.5 },
			{ Key = "Gold", Name = "Gold", Price = 120000, Color = rgb(212, 160, 40), Material = Enum.Material.Foil, Reflectance = 0.3 },
		},
	},
	{


		Key = "Tint", Name = "Window tint", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Stock", Price = 0 },
			{ Key = "Light", Name = "Satin black", Price = 1000, Color = BLACK, Reflectance = 0.15, Clear = 0.35 },
			{ Key = "Dark", Name = "Gloss black", Price = 4000, Color = BLACK, Reflectance = 0.3, Clear = 0.15 },
			{ Key = "Limo", Name = "Mirror black", Price = 20000, Color = BLACK, Reflectance = 0.55, Clear = 0.04 },
		},
	},
	{
		Key = "Underglow", Name = "Underglow", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "None", Price = 0 },
			{ Key = "Blue", Name = "Blue", Price = 10000, Color = rgb(40, 110, 255) },
			{ Key = "Red", Name = "Red", Price = 10000, Color = rgb(255, 40, 50) },
			{ Key = "Green", Name = "Green", Price = 15000, Color = rgb(40, 255, 90) },
			{ Key = "White", Name = "White", Price = 40000, Color = rgb(235, 240, 255) },
			{ Key = "Purple", Name = "Purple", Price = 75000, Color = rgb(170, 60, 255) },
			{ Key = "Gold", Name = "Gold", Price = 0, Friends = 10, Color = rgb(255, 180, 40) },
		},
	},

	{
		Key = "Engine", Name = "Engine", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Stock engine", Price = 0, Accel = 1, Top = 1, Torque = 1 },
			{ Key = "L2", Name = "Engine tune 2", Price = 6000, Accel = 1.07, Top = 1.03, Torque = 1.05 },
			{ Key = "L3", Name = "Engine tune 3", Price = 12000, Accel = 1.14, Top = 1.06, Torque = 1.1 },
			{ Key = "L4", Name = "Engine tune 4", Price = 22000, Accel = 1.2, Top = 1.1, Torque = 1.15, Note = "Best there is" },
		},
	},
	{
		Key = "Turbo", Name = "Turbo", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "No turbo", Price = 0, Accel = 1, Torque = 1 },
			{ Key = "Turbo", Name = "Turbo", Price = 15000, Accel = 1.1, Torque = 1.1, Note = "Pulls harder" },
		},
	},
	{
		Key = "Brakes", Name = "Brakes", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Stock brakes", Price = 0, Brake = 1 },
			{ Key = "Street", Name = "Street brakes", Price = 2000, Brake = 1.2 },
			{ Key = "Sport", Name = "Sport brakes", Price = 4500, Brake = 1.4 },
			{ Key = "Race", Name = "Race brakes", Price = 8000, Brake = 1.65 },
		},
	},
	{

		Key = "Tyres", Name = "Tyres", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Road tyres", Price = 0, Grip = 1, Drift = 0.55 },
			{ Key = "Drift", Name = "Drift tyres", Price = 3000, Grip = 0.95, Drift = 0.35, Note = "Slides easily" },
			{ Key = "Grip", Name = "Sticky tyres", Price = 4000, Grip = 1.15, Drift = 0.7, Note = "More grip" },
		},
	},
	{
		Key = "RunFlats", Name = "Run-flats", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "None", Price = 0 },
			{ Key = "Fitted", Name = "Run-flat tyres", Price = 8000, Note = "Can't be shot out" },
		},
	},
	{


		Key = "Armour", Name = "Armour plating", For = { Car = true }, Options = {
			{ Key = "Stock", Name = "None", Price = 0, Stops = 0, Accel = 1, Top = 1 },
			{ Key = "Light", Name = "Light plating", Price = 9000, Stops = 0.1, Accel = 0.96, Top = 0.98, Note = "10% bulletproof, a bit slower" },
			{ Key = "Steel", Name = "Steel plating", Price = 22000, Stops = 0.2, Accel = 0.91, Top = 0.95, Note = "20% bulletproof, slower" },
			{ Key = "Heavy", Name = "Heavy plating", Price = 45000, Stops = 0.3, Accel = 0.84, Top = 0.91, Note = "30% bulletproof, slowest" },
		},
	},
	{
		Key = "Headlights", Name = "Headlights", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Halogen", Price = 0 },
			{ Key = "Xenon", Name = "Xenon white", Price = 1500, Color = rgb(225, 238, 255) },
			{ Key = "Yellow", Name = "Golden yellow", Price = 3000, Color = rgb(255, 205, 80) },
			{ Key = "Orange", Name = "Orange", Price = 4000, Color = rgb(255, 140, 40) },
			{ Key = "Blue", Name = "Blue", Price = 6000, Color = rgb(90, 150, 255) },
			{ Key = "Ice", Name = "Ice blue", Price = 12000, Color = rgb(160, 225, 255) },
			{ Key = "Green", Name = "Green", Price = 18000, Color = rgb(90, 255, 120) },
			{ Key = "Red", Name = "Red", Price = 25000, Color = rgb(255, 50, 50) },
			{ Key = "Pink", Name = "Pink", Price = 35000, Color = rgb(255, 100, 190) },
			{ Key = "Purple", Name = "Purple", Price = 60000, Color = rgb(170, 90, 255) },
		},
	},
	{
		Key = "TyreSmoke", Name = "Tyre smoke", For = { Car = true, Motorbike = true }, Options = {
			{ Key = "Stock", Name = "Grey", Price = 0 },
			{ Key = "White", Name = "White", Price = 1000, Color = rgb(245, 245, 245) },
			{ Key = "Black", Name = "Black", Price = 3000, Color = rgb(25, 25, 28) },
			{ Key = "Orange", Name = "Orange", Price = 5000, Color = rgb(255, 130, 30) },
			{ Key = "Yellow", Name = "Yellow", Price = 5000, Color = rgb(255, 220, 40) },
			{ Key = "Red", Name = "Red", Price = 8000, Color = rgb(230, 40, 40) },
			{ Key = "Green", Name = "Green", Price = 12000, Color = rgb(60, 220, 80) },
			{ Key = "Blue", Name = "Blue", Price = 15000, Color = rgb(50, 120, 255) },
			{ Key = "Pink", Name = "Pink", Price = 25000, Color = rgb(255, 90, 180) },
			{ Key = "Purple", Name = "Purple", Price = 45000, Color = rgb(150, 60, 230) },
		},
	},
}

function CarMods.Find(category: string, option: string)
	for _, cat in CarMods.Categories do
		if cat.Key == category then
			for _, opt in cat.Options do
				if opt.Key == option then return opt, cat end
			end
		end
	end
	return nil
end


function CarMods.Kind(car: Model): string
	return if car:GetAttribute("Bicycle") then "Bicycle" elseif car:GetAttribute("Bike") then "Motorbike" else "Car"
end


function CarMods.Position(car: Model): Vector3
	local chassis = car:FindFirstChild("Chassis", true)
	return if chassis and chassis:IsA("BasePart") then chassis.Position else car:GetPivot().Position
end




CarMods.OwnWing = { ["Nisura 350 Wide"] = true, ["Nisura Skyrun"] = true, ["Astor D11"] = true, ["Astor D11 Race"] = true,
	["Lambra Aventa"] = true, ["Lambra Aventa SV"] = true }
local NO_SPOILER = { ["Brute Bastion"] = true, Dubstepper = true, ["Haulmark Pickup"] = true }
for name in CarMods.OwnWing do NO_SPOILER[name] = true end
local NEEDS = { Paint = "Paint", Finish = "Paint", Rims = "Rim", Tint = "Glass", Bars = "Bars" }
function CarMods.CategoriesFor(car: Model)
	local kind, out, has = CarMods.Kind(car), {}, {}
	local ready = car:GetAttribute("ModsReady")
	local body = ready and car:FindFirstChild("Model")
	if body then
		for _, p in body:GetDescendants() do
			for _, mark in NEEDS do
				if p:GetAttribute(mark) then has[mark] = true end
			end
		end
	end
	for _, cat in CarMods.Categories do
		if cat.Key == "Exhaust" and car:GetAttribute("Electric") then continue end
		if (cat.Key == "RunFlats" or cat.Key == "Armour") and car:GetAttribute("Armoured") then continue end
		if cat.Key == "Spoiler" and NO_SPOILER[(car:GetAttribute("SaveId") or car.Name)] then continue end
		local need = NEEDS[cat.Key]
		if (not cat.For or cat.For[kind]) and (not body or not need or has[need]) then table.insert(out, cat) end
	end
	return out
end

local BICYCLE_PRICE = 0.1
function CarMods.Price(car: Model, opt): number
	return if CarMods.Kind(car) == "Bicycle" then math.round(opt.Price * BICYCLE_PRICE) else opt.Price
end



local function Body(car: Model): Instance?
	return car:FindFirstChild("Model")
end

local function Chassis(car: Model): BasePart?
	return car:FindFirstChild("Chassis", true) :: BasePart?
end

local function LightKind(name: string): string?
	local n = name:lower()
	if n:find("glass") then return nil end
	if n:find("headlight") or n:find("front light") then return "Head" end
	if n:find("rearlight") or n:find("taillight") or n:find("back lower light") then return "Tail" end
	if n:find("back upper light") or n == "reverse" then return "Reverse" end
	return nil
end

local function KeepStock(part: BasePart)
	if part:GetAttribute("StockColor") then return end
	part:SetAttribute("StockColor", part.Color)
	part:SetAttribute("StockMaterial", part.Material.Name)
	part:SetAttribute("StockReflectance", part.Reflectance)
	part:SetAttribute("StockTransparency", part.Transparency)
end

local BIKE_MARKS = { Paint = "Paint", Rim = "Rim", Glass = "Glass", Bars = "Bars" }
local function PrepareBike(body: Instance)
	for _, p in body:GetDescendants() do
		local mark = p:IsA("BasePart") and p:GetAttribute("ModPart")
		if not mark then continue end
		if mark == "Head" or mark == "Tail" then p:SetAttribute("CarLight", mark)
		elseif BIKE_MARKS[mark] then p:SetAttribute(BIKE_MARKS[mark], true) end
		KeepStock(p)
	end
end



local function IsWindow(part: Instance): boolean
	return part:IsA("BasePart") and part.Transparency < 1 and (part.Material == Enum.Material.Glass or part.Name == "Windshield")
end

local function Blacken(part: BasePart)
	part.Color, part.Transparency, part.Reflectance = BLACK, 0, 0
	part:SetAttribute("Glass", true)
end


function CarMods.BlackWindows(car: Instance)
	for _, part in car:GetDescendants() do
		if IsWindow(part) then Blacken(part :: BasePart) end
	end
end


function CarMods.Prepare(car: Model)
	local body = Body(car)
	if not body or car:GetAttribute("ModsReady") then return end
	if CarMods.Kind(car) ~= "Car" then
		PrepareBike(body)
		car:SetAttribute("ModsReady", true)
		return
	end

	local shell
	for _, name in { "Main_Shell", "Shell", "Body" } do
		for _, p in body:GetDescendants() do
			if p:IsA("BasePart") and p.Name == name and p.Transparency < 1 then shell = p break end
		end
		if shell then break end
	end
	local wheels = body:FindFirstChild("Wheels")
	for _, p in body:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local inWheel = wheels and p:IsDescendantOf(wheels)
		local kind = LightKind(p.Name)
		if kind and (p.Material == Enum.Material.Neon or p.Name == "Reverse") then
			p:SetAttribute("CarLight", kind)
			KeepStock(p)
		elseif inWheel then
			local n = p.Name:lower()
			if not (n:find("tyre") or n:find("tire") or n:find("rubber") or n == "back") then
				p:SetAttribute("Rim", true)
				KeepStock(p)
			end
		elseif IsWindow(p) then
			Blacken(p)
			KeepStock(p)
		elseif shell and p.Transparency < 1 and p.Material ~= Enum.Material.Neon then
			local a, b = p.Color, shell.Color
			if math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03 then
				p:SetAttribute("Paint", true)
				KeepStock(p)
			end
		end
	end
	car:SetAttribute("ModsReady", true)
end



local STEEP = 0.85


local function BootLip(car: Model): (CFrame?, number, BasePart?, RaycastParams?, string?)
	local chassis, body = Chassis(car), Body(car)
	if not chassis or not body then return nil, 0, nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local seen = {}
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then table.insert(seen, p) end
	end
	params.FilterDescendantsInstances = seen
	local cf = chassis.CFrame
	local flatCF = CFrame.lookAlong(cf.Position, cf.LookVector * Vector3.new(1, 0, 1), Vector3.yAxis)
	local back = -flatCF.LookVector
	local lastHit, lastD = nil, 0
	for d = 2, 20, 0.5 do
		local from = flatCF.Position + back * d + Vector3.new(0, 15, 0)
		local hit = workspace:Raycast(from, Vector3.new(0, -30, 0), params)
		if not hit then break end
		lastHit, lastD = hit, d
	end
	if not lastHit then return nil, 0, nil end


	local spot, overGlass, strip = lastHit, false, nil
	for d = lastD - 1.4, 2, -0.4 do
		local hit = workspace:Raycast(flatCF.Position + back * d + Vector3.new(0, 15, 0), Vector3.new(0, -30, 0), params)
		if not hit then break end
		spot = hit
		local glass, flat = hit.Instance:GetAttribute("Glass"), hit.Normal.Y > STEEP
		if glass and not flat then overGlass = true end
		if flat and not (glass and overGlass) then

			for e = d, if glass then lastD else 0, 0.1 do
				local lid = workspace:Raycast(flatCF.Position + back * e + Vector3.new(0, 15, 0), Vector3.new(0, -30, 0), params)
				if lid and not lid.Instance:GetAttribute("Glass") and lid.Normal.Y > STEEP then
					strip = lid
					break
				end
			end
			break
		end
	end

	local right = flatCF.RightVector
	local probe = spot.Position - Vector3.new(0, 0.4, 0)
	local r = workspace:Raycast(probe + right * 12, -right * 24, params)
	local l = workspace:Raycast(probe - right * 12, right * 24, params)
	local centre, width = spot.Position, 6
	if r and l then
		width = math.max(3, (r.Position - l.Position):Dot(right))
		centre = spot.Position + right * ((r.Position + l.Position) / 2 - spot.Position):Dot(right)
	end
	if strip then return flatCF.Rotation + centre + strip.Position - spot.Position, width, strip.Instance :: BasePart, params, "Lid" end
	return flatCF.Rotation + centre, width, spot.Instance :: BasePart, params, if overGlass then "Roof" else nil
end





local WINGS = {
	Ducktail = { Share = 0.86, Back = 0.55, Roof = 0.7, Strip = 0.2, Lift = 0.9, Tilt = 0.5, Tall = 2.4, Kick = 0.16, Painted = true, Touch = {
		Vector3.new(2.8, -0.13, -0.3), Vector3.new(1.8, -0.05, 0.2), Vector3.new(0, -0.01, 0.3) } },
	Street = { Share = 0.88, Back = 0.25, Roof = 0.3, Strip = 0.4, Lift = 0, Tilt = 0.3, Tall = 1, Kick = 0, Painted = true, Touch = {
		Vector3.new(2.85, -0.58, -0.6), Vector3.new(2.65, -0.52, 0.2) } },
	GT = { Share = 1, Back = 0.7, Roof = 0.3, Strip = 0.8, Lift = 0, Tilt = 0, Tall = 1, Kick = 0, Painted = false, Touch = { Vector3.new(1.6, -1.03, -0.75), Vector3.new(1.6, -1.03, -0.4) } },
}
local SUNK = 0.04
local LEVEL = 0.3

local function BuildSpoiler(car: Model, kind: string, panel: BasePart?)
	local spec, meshes = WINGS[kind], ReplicatedStorage:FindFirstChild("CarSpoilers")
	local mesh = spec and meshes and meshes:FindFirstChild(kind)
	if not mesh then return end
	local at, width, base, params, on = BootLip(car)
	if not at or not base then return end
	if on then at *= CFrame.new(0, 0, if on == "Roof" then -spec.Roof else spec.Strip - spec.Back) end

	local function Height(x: number, z: number): number?
		local hit = workspace:Raycast(at * Vector3.new(x, 2, z), at:VectorToWorldSpace(Vector3.new(0, -4, 0)), params)
		return if hit then at:PointToObjectSpace(hit.Position).Y else nil
	end
	local place, scale
	for share = spec.Share, spec.Share * 0.6, -0.06 do
		scale = width * share / mesh.Size.X
		local front, back = Height(0, spec.Back - 0.6), Height(0, spec.Back + 0.4)
		local tilt = if front and back then math.clamp(math.atan(front - back), -spec.Tilt, spec.Tilt) else 0
		local lie = CFrame.new(0, 0, spec.Back) * CFrame.Angles(tilt - spec.Kick, 0, 0)
		local low, high = math.huge, -math.huge
		for _, touch in spec.Touch do
			for _, side in { -1, 1 } do
				local spot = lie * (touch * Vector3.new(side, spec.Tall, 1) * scale)
				local body = Height(spot.X, spot.Z) or -1
				low, high = math.min(low, body - spot.Y), math.max(high, body - spot.Y)
			end
		end
		place = at * CFrame.new(0, low + (high - low) * spec.Lift - SUNK, 0) * lie
		if high - low <= LEVEL then break end
	end
	local model = Instance.new("Model")
	model.Name = "ModSpoiler"
	local wing = mesh:Clone()
	wing.Size *= Vector3.new(1, spec.Tall, 1) * scale
	wing.CFrame = place
	if spec.Painted and panel then
		wing.Color, wing.Material, wing.Reflectance = panel.Color, panel.Material, panel.Reflectance
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = wing, base
	weld.Parent = wing
	wing.Parent = model
	model.Parent = car
end








local CORNERS = { front = { "WheelFRSuspension", "WheelFLSuspension" }, rear = { "WheelRRSuspension", "WheelRLSuspension" } }
local BARS = { front = { "AntiRollBarFR", "AntiRollBarFL" }, rear = { "AntiRollBarRR", "AntiRollBarRL" } }

local function Stock(folder: Instance, name: string): number
	local key = "stock_" .. name
	local v = folder:GetAttribute(key)
	if v == nil then
		v = folder:GetAttribute(name) or 0
		folder:SetAttribute(key, v)
	end
	return v :: number
end


local function Fit(folder: Instance, name: string, value: number)
	folder:SetAttribute("fit_" .. name, value)
	folder:SetAttribute(name, value)
end

local FLAT_SAG = 0.8
local FLAT_LEFT, FLAT_WIDE = 0.25, 1.22


local function Tyre(car: Model, name: string): ({ BasePart }, number)
	local body = Body(car)
	local wheels = body and body:FindFirstChild("Wheels")
	local shown = wheels and wheels:FindFirstChild((name:gsub("^Wheel", "")))
	local tyres, rim = {}, 0
	for _, part in if shown then shown:GetDescendants() else {} do
		if not part:IsA("BasePart") then continue end
		local n = part.Name:lower()
		if n:find("tyre") or n:find("tire") or n:find("rubber") then
			table.insert(tyres, part)
		else
			local size = part.Size
			rim = math.max(rim, size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) - math.min(size.X, size.Y, size.Z))
		end
	end
	return tyres, rim
end



local function SetWheel(car: Model, holder: Instance)
	local hub = holder:FindFirstChild("Wheel")
	if not hub or not hub:IsA("BasePart") then return end
	local flat, bare = holder:GetAttribute("Flat") == true, holder:GetAttribute("Bare") == true
	local whole = holder:GetAttribute("WholeSize") :: Vector3?
	if not flat and not whole then return end
	local size = whole or hub.Size
	if not whole then holder:SetAttribute("WholeSize", size) end
	local share, tyres = 1, nil
	if flat then
		local rim
		tyres, rim = Tyre(car, holder.Name)
		if #tyres == 0 then rim = 0 end
		share = if rim > 0 then math.clamp(rim / size.Y, 0.6, 0.92) elseif car:GetAttribute("Bike") then 0.78 else 0.85
		if not bare then share += (1 - share) * FLAT_LEFT end
	else
		tyres = Tyre(car, holder.Name)
	end
	if hub.Size ~= size * share then hub.Size = size * share end
	for _, tyre in tyres :: { BasePart } do
		local clear = tyre:GetAttribute("WholeClear")
		if bare and clear == nil then
			tyre:SetAttribute("WholeClear", tyre.Transparency)
			tyre.Transparency = 1
		elseif not bare and clear ~= nil then
			tyre.Transparency = clear
			tyre:SetAttribute("WholeClear", nil)
		end
		local round = tyre:GetAttribute("WholeSize") :: Vector3?
		if flat and not round then
			round = tyre.Size
			tyre:SetAttribute("WholeSize", round)
		end
		if round then
			local thin = math.min(round.X, round.Y, round.Z)
			local fat = if flat and not bare then FLAT_WIDE else 1
			tyre.Size = Vector3.new(round.X * (if round.X == thin then fat else 1), round.Y * (if round.Y == thin then fat else 1), round.Z * (if round.Z == thin then fat else 1))
			if not flat then tyre:SetAttribute("WholeSize", nil) end
		end
	end
	local springs = holder.Parent and holder.Parent.Parent and holder.Parent.Parent:FindFirstChild("Suspension")
	local spring = springs and springs:FindFirstChild(holder.Name .. "Suspension")
	local length = springs and springs:GetAttribute(if holder.Name:find("F") then "frontSuspensionLength" else "rearSuspensionLength")
	if spring and spring:IsA("SpringConstraint") and type(length) == "number" then
		spring.FreeLength = length - (if flat and not car:GetAttribute("Bike") then math.max(FLAT_SAG - size.Y * (1 - share) / 2, 0) else 0)
	end
end


function CarMods.Wear(car: Model)
	local rig = car:FindFirstChild("Car Rig")
	if not rig then return end
	local top, pull, grip = CarWear.Limits(CarWear.Of(car))
	local function Set(folder: Instance?, name: string, share: number)
		local fit = folder and (folder:GetAttribute("fit_" .. name) or folder:GetAttribute(name))
		if type(fit) ~= "number" then return end
		(folder :: Instance):SetAttribute("fit_" .. name, fit);
		(folder :: Instance):SetAttribute(name, fit * share)
	end
	local engine, wheels = rig:FindFirstChild("Engine"), rig:FindFirstChild("Wheels")
	Set(engine, "forwardMaxSpeed", top)
	Set(engine, "acceleration", pull)
	Set(wheels, "staticFriction", grip)
	Set(wheels, "kineticFriction", grip)
	for _, holder in if wheels then wheels:GetChildren() else {} do SetWheel(car, holder) end
end


function CarMods.WearTop(car: Model): number
	return (CarWear.Limits(CarWear.Of(car)))
end



function CarMods.Burst(car: Model, wheel: Instance)
	local flats = 0
	for _, side in if car:GetAttribute("Bike") then { "L", "R" } else { wheel.Name:sub(-1) } do
		local one = (wheel.Parent :: Instance):FindFirstChild(wheel.Name:sub(1, -2) .. side)
		if not one or one:GetAttribute("Flat") then continue end
		one:SetAttribute("Flat", true)
		flats += 1
	end
	car:SetAttribute("Flats", (car:GetAttribute("Flats") or 0) + flats)
	CarMods.Wear(car)
end


function CarMods.Worn(car: Model): boolean
	return CarWear.Any(CarWear.Of(car))
end


function CarMods.Mend(car: Model)
	car:SetAttribute("Flats", nil)
	car:SetAttribute("EngineHurt", nil)
	car:SetAttribute("SteerBent", nil)
	local rig = car:FindFirstChild("Car Rig")
	local wheels = rig and rig:FindFirstChild("Wheels")
	for _, wheel in if wheels then wheels:GetChildren() else {} do
		for _, name in { "Flat", "Bare", "Bent", "Worn" } do wheel:SetAttribute(name, nil) end
	end
	CarMods.Wear(car)
end

local MOST_DROP = 0.7


local CARRIES = { front = 1.19, rear = 1.51 }

local function SetSuspension(car: Model, setup, wanted: number)
	local rig = car:FindFirstChild("Car Rig")
	local susp = rig and rig:FindFirstChild("Suspension")
	local roll = rig and rig:FindFirstChild("AntiRoll")
	if not susp then return end
	local g = workspace.Gravity
	local own = CarCharacter.For(car).Damp
	local ratio = own + (1 - own) * setup.Firm
	for side, springs in CORNERS do
		local drop = CarWheelFit.Drop((car:GetAttribute("SaveId") or car.Name), side, wanted, MOST_DROP)
		local k0 = Stock(susp, side .. "SuspensionStiffness")
		local free0 = Stock(susp, side .. "SuspensionLength")
		local rest = susp:GetAttribute(if side == "front" then "restFrontLength" else "restRearLength") or free0 - 1
		local load = math.max(free0 - rest, 0.2) * k0
		local k = k0 * setup.Stiff
		local free = free0 - load * CARRIES[side] * (1 / k0 - 1 / k) + drop
		local damping = ratio * 2 * math.sqrt(k * load / g)
		susp:SetAttribute(side .. "SuspensionStiffness", k)
		susp:SetAttribute(side .. "SuspensionDamping", damping)
		susp:SetAttribute(side .. "SuspensionLength", free)


		for _, name in springs do
			local s = susp:FindFirstChild(name)
			if s and s:IsA("SpringConstraint") then
				s.Stiffness, s.Damping, s.FreeLength = k, damping, free
				s.MaxLength = math.max(s.MaxLength, free + 1)
			end
		end
		if roll then
			local rk = Stock(roll, side .. "AntiRollBarStiffness") * setup.Roll


			local rd = math.min(Stock(roll, side .. "AntiRollBarDamping"), 60)
			roll:SetAttribute(side .. "AntiRollBarStiffness", rk)
			roll:SetAttribute(side .. "AntiRollBarDamping", rd)
			for _, name in BARS[side] do
				local b = roll:FindFirstChild(name)
				if b and b:IsA("SpringConstraint") then b.Stiffness, b.Damping = rk, rd end
			end
		end
	end
end

local function SetLook(p: BasePart, color: Color3?, material: Enum.Material?, reflectance: number?, transparency: number?)
	p.Color = color or p:GetAttribute("StockColor") or p.Color
	local stockMat = p:GetAttribute("StockMaterial")
	p.Material = material or (if stockMat then (Enum.Material :: any)[stockMat] else p.Material)
	p.Reflectance = reflectance or p:GetAttribute("StockReflectance") or 0
	p.Transparency = transparency or p:GetAttribute("StockTransparency") or p.Transparency

	local look = p:FindFirstChildOfClass("SurfaceAppearance")
	if look then look.Color = p.Color end
end


function CarMods.Apply(car: Model, mods: { [string]: string }?)
	mods = mods or {}
	CarMods.Prepare(car)
	local body = Body(car)
	if not body then return end
	local paint = CarMods.Find("Paint", mods.Paint or "Stock")
	local finish = CarMods.Find("Finish", mods.Finish or "Stock")
	local rims = CarMods.Find("Rims", mods.Rims or "Stock")
	local bars = CarMods.Find("Bars", mods.Bars or "Stock")
	local tint = CarMods.Find("Tint", mods.Tint or "Stock")
	local spoiler = mods.Spoiler or "Stock"
	local glow = CarMods.Find("Underglow", mods.Underglow or "Stock")

	local paintColor: Color3? = paint and paint.Color
	local panel: BasePart? = nil
	for _, p in body:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		if p:GetAttribute("Paint") then
			SetLook(p, paintColor, finish and finish.Material, finish and finish.Reflectance)
			panel = panel or p
		elseif p:GetAttribute("Rim") then
			SetLook(p, rims and rims.Color, rims and rims.Material, rims and rims.Reflectance)
		elseif p:GetAttribute("Bars") then
			SetLook(p, bars and bars.Color, bars and bars.Material, bars and bars.Reflectance)
		elseif p:GetAttribute("Glass") then
			SetLook(p, tint and tint.Color, nil, tint and tint.Reflectance, if CarMods.Kind(car) == "Car" then nil else tint and tint.Clear)
		end
	end

	for _, old in car:GetChildren() do
		if old.Name == "ModSpoiler" then old:Destroy() end
	end
	if spoiler ~= "Stock" and not NO_SPOILER[(car:GetAttribute("SaveId") or car.Name)] then
		BuildSpoiler(car, spoiler, panel)
	end

	local chassis = Chassis(car)
	if chassis then
		local glowAt = chassis:FindFirstChild("ModUnderglow")
		if glow and glow.Color then
			if not glowAt then
				glowAt = Instance.new("Attachment")
				glowAt.Name = "ModUnderglow"
				glowAt.Parent = chassis
				local light = Instance.new("PointLight")
				local small = CarMods.Kind(car) ~= "Car"
				light.Range, light.Brightness, light.Shadows = if small then 8 else 12, if small then 6 else 4, false
				light.Parent = glowAt
			end

			local at = glowAt :: Attachment
			local hull = if CarMods.Kind(car) == "Car" then nil else body:FindFirstChild("BodyHull") :: BasePart?
			at.WorldPosition = if hull then hull.Position - Vector3.new(0, 1.7, 0) else chassis.Position - Vector3.new(0, chassis.Size.Y / 2 + 0.6, 0)
			local light = at:FindFirstChildOfClass("PointLight")
			if light then light.Color = glow.Color end
		elseif glowAt then
			glowAt:Destroy()
		end
	end

	local setup = CarMods.Find("Suspension", mods.Suspension or "Stock") or CarMods.Find("Suspension", "Stock")
	local height = CarMods.Find("Height", mods.Height or "Stock")
	SetSuspension(car, setup, height and height.Drop or 0)


	local rig = car:FindFirstChild("Car Rig")
	local engineFolder = rig and rig:FindFirstChild("Engine")
	local wheelFolder = rig and rig:FindFirstChild("Wheels")
	local engine = CarMods.Find("Engine", mods.Engine or "Stock") or CarMods.Find("Engine", "Stock")
	local turbo = CarMods.Find("Turbo", mods.Turbo or "Stock") or CarMods.Find("Turbo", "Stock")
	local brakes = CarMods.Find("Brakes", mods.Brakes or "Stock") or CarMods.Find("Brakes", "Stock")
	local tyres = CarMods.Find("Tyres", mods.Tyres or "Stock") or CarMods.Find("Tyres", "Stock")
	local armour = not car:GetAttribute("Armoured") and CarMods.Find("Armour", mods.Armour or "Stock") or CarMods.Find("Armour", "Stock")
	if engineFolder then
		local accel, torque = engine.Accel * turbo.Accel * armour.Accel, engine.Torque * turbo.Torque
		Fit(engineFolder, "acceleration", Stock(engineFolder, "acceleration") * accel)
		Fit(engineFolder, "forwardMaxSpeed", Stock(engineFolder, "forwardMaxSpeed") * engine.Top * armour.Top)
		engineFolder:SetAttribute("minSpeedTorque", Stock(engineFolder, "minSpeedTorque") * torque)
		engineFolder:SetAttribute("maxSpeedTorque", Stock(engineFolder, "maxSpeedTorque") * torque)
		engineFolder:SetAttribute("braking", Stock(engineFolder, "braking") * brakes.Brake)
	end
	if wheelFolder then
		Fit(wheelFolder, "staticFriction", Stock(wheelFolder, "staticFriction") * tyres.Grip)
		Fit(wheelFolder, "kineticFriction", Stock(wheelFolder, "kineticFriction") * tyres.Grip)
		wheelFolder:SetAttribute("driftGrip", tyres.Drift)
	end
	CarMods.Wear(car)
	if CarWear.Of(car).Flats > 0 then
		task.delay(0.2, function()
			if car.Parent then CarMods.Wear(car) end
		end)
	end

	local head = CarMods.Find("Headlights", mods.Headlights or "Stock")
	local smoke = CarMods.Find("TyreSmoke", mods.TyreSmoke or "Stock")
	car:SetAttribute("HeadlightColor", head and head.Color)
	car:SetAttribute("TyreSmokeColor", smoke and smoke.Color)
	car:SetAttribute("RunFlats", car:GetAttribute("Armoured") == true or mods.RunFlats == "Fitted")
	car:SetAttribute("Plating", if armour.Stops > 0 then armour.Stops else nil)

	car:SetAttribute("Exhaust", mods.Exhaust or "Stock")
end

return CarMods
