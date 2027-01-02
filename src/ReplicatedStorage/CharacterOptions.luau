


local Outfits = require(script.Parent:WaitForChild("Outfits"))
local LimitedFaces = require(script.Parent:WaitForChild("Prices"):WaitForChild("LimitedFaces"))
local Options = {}

Options.Skin = {
	"FFDBC4", "F1C27D", "E0AC69", "D1A27A", "C68642", "B07850",
	"A0673F", "8D5524", "7A4A2A", "6B3E26", "5A3220", "4A2716",
}


Options.Faces = {
	{ Id = 9250431, Name = "Concerned", Price = 500 },
	{ Id = 7699115, Name = "Sad", Price = 500 },
	{ Id = 12777582, Name = "Smirk", Price = 900 },
	{ Id = 8560912, Name = "Anguished", Price = 600 },
}




Options.ShopFaces = {
	{ Id = 144080495, Name = "Smile", Price = 750 },
	{ Id = 8560915, Name = "Stare", Price = 750 },
	{ Id = 12145059, Name = "Freckles", Price = 800 },
	{ Id = 22877631, Name = "Whistle", Price = 800 },
	{ Id = 161124757, Name = "Yawn", Price = 800 },
	{ Id = 15637705, Name = "-_-", Price = 900 },
	{ Id = 7074882, Name = "Drool", Price = 900 },
	{ Id = 20418518, Name = "Err", Price = 900 },
	{ Id = 7699086, Name = "Silly Fun", Price = 1000 },
	{ Id = 31117192, Name = "Skeptic", Price = 1000 },
	{ Id = 405705854, Name = "¬_¬", Price = 1000 },
	{ Id = 115978221, Name = "Cookie Thief", Price = 1200 },
	{ Id = 15431991, Name = ":3", Price = 1500 },
	{ Id = 236455674, Name = "Happy Wink", Price = 1500 },
	{ Id = 209713384, Name = "Joyful Smile", Price = 1500 },
	{ Id = 226216895, Name = "Laughing Fun", Price = 1500 },
	{ Id = 26424652, Name = "Know-It-All Grin", Price = 2000 },
	{ Id = 398670843, Name = "Nouveau George", Price = 2000 },
	{ Id = 657217430, Name = "Drill Sergeant", Price = 3000 },
	{ Id = 20722053, Name = "Shiny Teeth", Price = 4000 },
	{ Id = 238984437, Name = "Sly Guy", Price = 5000 },
	{ Id = 8329434, Name = "Sinister", Price = 7000 },
	{ Id = 30394849, Name = "Awesome Face", Price = 9000 },
	{ Id = 7074749, Name = "Chill", Price = 10000 },
	{ Id = 616394568, Name = "Friendly Smile", Price = 10000 },
	{ Id = 7074780, Name = "Check It", Price = 14000 },
	{ Id = 12466911, Name = "Ghostface", Price = 16000 },
	{ Id = 255828374, Name = "Serious Scar", Price = 20000 },
	{ Id = 7317591, Name = "Slickfang", Price = 26000 },
	{ Id = 616395480, Name = "Winning Smile", Price = 30000 },
	{ Id = 8329438, Name = "Stitchface", Price = 35000 },
	{ Id = 83022608, Name = "Woman Face", Price = 40000 },
	{ Id = 83017053, Name = "Man Face", Price = 50000 },
	{ Id = 42070872, Name = "Epic Face", Price = 60000 },
}


for _, face in LimitedFaces do
	local price = 12 * face.Robux ^ 0.85
	local round = 10 ^ (math.floor(math.log10(price)) - 1)
	table.insert(Options.ShopFaces, { Id = face.Id, Name = face.Name, Price = math.floor(price / round + 0.5) * round, Limited = true })
end
table.sort(Options.ShopFaces, function(x, y) return x.Price < y.Price end)






Options.Clinics = {
	Cheap = { Hurt = { 0.4, 0.85 }, TopFace = 2000, Skin = 2000, Head = 1500, Height = 3000, Build = 2000 },
	Dear = { FaceRate = 2, Skin = 5000, Head = 12000, Height = 25000, Build = 20000, Wide = true },
}




Options.Hairs = {
	{ Id = 0, Name = "Bald", Price = 200, Kind = "Fades" },
	{ Id = 6712905660, Name = "Low fade", Price = 700, Kind = "Fades" },
	{ Id = 7442838146, Name = "360 waves", Price = 1200, Kind = "Fades" },
	{ Id = 6065664364, Name = "Short middle part", Price = 1000, Kind = "Short", Dyes = true },
	{ Id = 77767414375205, Name = "Quiff", Price = 1500, Kind = "Short", Skin = "EEBC94" },
	{ Id = 15064154675, Name = "Buzz cut fade", Price = 300, Kind = "Fades", Skin = "CD8D6B", From = 5 },
}




Options.ShopHairs = {
	{ Id = 12521049513, Name = "Old man", Price = 400, Kind = "Wild" },
	{ Id = 7149238152, Name = "Bleached crop", Price = 600, Kind = "Fades" },
	{ Id = 4602272974, Name = "Man bun", Price = 800, Kind = "Tied up" },
	{ Id = 6603506004, Name = "Slick back", Price = 1100, Kind = "Short" },
	{ Id = 4875445470, Name = "Side part", Price = 1400, Kind = "Short" },
	{ Id = 9057554547, Name = "Top knot", Price = 1600, Kind = "Tied up" },
	{ Id = 5805097132, Name = "Mohawk strip", Price = 1700, Kind = "Wild" },
	{ Id = 5644883846, Name = "Curtains", Price = 1800, Kind = "Short" },
	{ Id = 5152970710, Name = "Wavy fade", Price = 1900, Kind = "Fades" },
	{ Id = 7323152045, Name = "Pixie cut", Price = 2000, Kind = "Short" },
	{ Id = 5315583660, Name = "Low buns", Price = 2200, Kind = "Tied up" },
	{ Id = 6441537838, Name = "Brown shag", Price = 2400, Kind = "Long" },
	{ Id = 14409480919, Name = "Messy brown", Price = 2500, Kind = "Short" },
	{ Id = 7323156450, Name = "Blonde pixie", Price = 4000, Kind = "Short" },
	{ Id = 5153045569, Name = "Curly fade", Price = 4300, Kind = "Fades" },
	{ Id = 4584980640, Name = "Flat top", Price = 4600, Kind = "Fades" },
	{ Id = 5164439083, Name = "High top fade", Price = 5000, Kind = "Fades" },
	{ Id = 9057570794, Name = "Swept back", Price = 5300, Kind = "Short" },
	{ Id = 5132115339, Name = "Pompadour", Price = 5600, Kind = "Short" },
	{ Id = 430064194, Name = "Green mohawk", Price = 5900, Kind = "Wild" },
	{ Id = 398673196, Name = "Blonde ponytail", Price = 6200, Kind = "Tied up" },
	{ Id = 5100703261, Name = "Afro", Price = 6500, Kind = "Afros" },
	{ Id = 1708329071, Name = "Black ponytail", Price = 6900, Kind = "Tied up" },
	{ Id = 6008020755, Name = "Mullet", Price = 7300, Kind = "Short" },
	{ Id = 11207845538, Name = "Taper afro", Price = 7700, Kind = "Afros" },
	{ Id = 5460154557, Name = "Short box braids", Price = 8000, Kind = "Braids" },
	{ Id = 6026456165, Name = "Blonde mullet", Price = 8400, Kind = "Short" },
	{ Id = 4584983773, Name = "Drop dreads", Price = 9000, Kind = "Dreads" },
	{ Id = 6983893148, Name = "Cornrows", Price = 9500, Kind = "Braids" },
	{ Id = 5551033198, Name = "Short waves", Price = 10000, Kind = "Long" },
	{ Id = 5198069544, Name = "Loose cornrows", Price = 10500, Kind = "Braids" },
	{ Id = 5269079172, Name = "Twist braids", Price = 11000, Kind = "Braids" },
	{ Id = 15815125864, Name = "Brown buzz", Price = 12000, Kind = "Fades", Skin = "9E5E34" },
	{ Id = 11510446398, Name = "Long layers", Price = 13000, Kind = "Long" },
	{ Id = 5865642319, Name = "Pink bob", Price = 14000, Kind = "Wild" },
	{ Id = 5882586480, Name = "Blonde bob", Price = 14500, Kind = "Long" },
	{ Id = 14650778834, Name = "Curly taper", Price = 15000, Kind = "Fades", Skin = "A2683A" },
	{ Id = 12432342407, Name = "Edgar", Price = 16000, Kind = "Short" },
	{ Id = 6441570748, Name = "Red shag", Price = 17000, Kind = "Wild" },
	{ Id = 12094575759, Name = "Short dreads", Price = 18000, Kind = "Dreads" },
	{ Id = 5314006793, Name = "Messy buns", Price = 19000, Kind = "Tied up" },
	{ Id = 5594237373, Name = "Loose bun", Price = 20000, Kind = "Tied up" },
	{ Id = 9782482420, Name = "Red dreads", Price = 21000, Kind = "Dreads" },
	{ Id = 5832723245, Name = "Braided buns", Price = 22000, Kind = "Braids" },
	{ Id = 6983883787, Name = "Box braids", Price = 24000, Kind = "Braids" },
	{ Id = 5460221044, Name = "Half blonde dreads", Price = 25000, Kind = "Dreads" },
	{ Id = 17750359523, Name = "Zigzag cornrows", Price = 27000, Kind = "Braids" },
	{ Id = 11630630438, Name = "Big afro", Price = 28000, Kind = "Afros" },
	{ Id = 12143093583, Name = "Ginger afro", Price = 29000, Kind = "Afros" },
	{ Id = 5269153561, Name = "Dreadlocks", Price = 30000, Kind = "Dreads" },
	{ Id = 17750322963, Name = "Straight backs", Price = 33000, Kind = "Braids" },
	{ Id = 109454097917178, Name = "Ginger bun", Price = 34000, Kind = "Tied up" },
	{ Id = 15740769955, Name = "Rainbow afro", Price = 36000, Kind = "Wild" },
	{ Id = 6474474179, Name = "Tied-up dreads", Price = 38000, Kind = "Dreads" },
	{ Id = 18502586004, Name = "Curly top fade", Price = 40000, Kind = "Fades", Skin = "9D5E36" },
	{ Id = 11506622360, Name = "Two-strand twists", Price = 42000, Kind = "Dreads" },
	{ Id = 15789807245, Name = "Curly afro", Price = 44000, Kind = "Afros" },
	{ Id = 7069864579, Name = "Black pigtails", Price = 46000, Kind = "Tied up" },
	{ Id = 4101492391, Name = "Green buns", Price = 48000, Kind = "Wild" },
	{ Id = 15497774898, Name = "Twisted dreads", Price = 50000, Kind = "Dreads" },
	{ Id = 13251161977, Name = "Side plait", Price = 54000, Kind = "Braids" },
	{ Id = 4753277513, Name = "Purple tip dreads", Price = 56000, Kind = "Dreads" },
	{ Id = 4584989841, Name = "Blue tip dreads", Price = 57000, Kind = "Dreads" },
	{ Id = 4584989218, Name = "Blonde tip dreads", Price = 58000, Kind = "Dreads" },
	{ Id = 4584985321, Name = "Red tip dreads", Price = 58000, Kind = "Dreads" },
	{ Id = 6148758946, Name = "Half-up braids", Price = 62000, Kind = "Braids" },
	{ Id = 6148932143, Name = "Pink tip braids", Price = 65000, Kind = "Braids" },
	{ Id = 8863075600, Name = "Striped dreads", Price = 68000, Kind = "Dreads" },
	{ Id = 10424317416, Name = "Braids and bun", Price = 70000, Kind = "Braids" },
	{ Id = 4124391938, Name = "Ocean bun", Price = 74000, Kind = "Wild" },
	{ Id = 7204667370, Name = "Red beaded dreads", Price = 80000, Kind = "Dreads" },
	{ Id = 4602272400, Name = "Space buns", Price = 85000, Kind = "Tied up" },
	{ Id = 12120692026, Name = "Tied-back dreads", Price = 90000, Kind = "Dreads" },
	{ Id = 14446227049, Name = "Beaded dreads", Price = 95000, Kind = "Dreads" },
	{ Id = 11630675559, Name = "Long afro", Price = 100000, Kind = "Afros" },
	{ Id = 7062090410, Name = "Pearl locs", Price = 105000, Kind = "Dreads" },
	{ Id = 14459516276, Name = "Half red dreads", Price = 110000, Kind = "Dreads" },
	{ Id = 10346262002, Name = "Pineapple dreads", Price = 115000, Kind = "Dreads" },
	{ Id = 5165675549, Name = "Rainbow tips", Price = 120000, Kind = "Wild" },
	{ Id = 18440691089, Name = "Long straight", Price = 130000, Kind = "Long" },
	{ Id = 10372847638, Name = "Two-tone waves", Price = 140000, Kind = "Long" },
	{ Id = 8828638935, Name = "Long box braids", Price = 150000, Kind = "Braids" },
	{ Id = 8658632417, Name = "Platinum braid", Price = 165000, Kind = "Braids" },
	{ Id = 16010181724, Name = "Afro puff", Price = 175000, Kind = "Afros" },
	{ Id = 5918193105, Name = "Blonde half-up", Price = 190000, Kind = "Long" },
	{ Id = 8656642779, Name = "High ponytails", Price = 200000, Kind = "Tied up" },
	{ Id = 11749330306, Name = "Freeform dreads", Price = 210000, Kind = "Dreads" },
	{ Id = 17755688885, Name = "Long waves", Price = 240000, Kind = "Long" },
	{ Id = 15056822231, Name = "Long sleek", Price = 260000, Kind = "Long" },
	{ Id = 15537525492, Name = "Knotless braids", Price = 290000, Kind = "Braids", Skin = "CC8C6C" },
	{ Id = 15329836770, Name = "Copper locs", Price = 310000, Kind = "Dreads" },
	{ Id = 13514915099, Name = "Long blonde locs", Price = 350000, Kind = "Dreads" },
	{ Id = 5063916112, Name = "Blue braids", Price = 380000, Kind = "Braids" },
	{ Id = 12011530730, Name = "Butterfly locs", Price = 420000, Kind = "Dreads", Skin = "985C34" },
}


Options.HairKinds = { "Fades", "Short", "Afros", "Dreads", "Braids", "Tied up", "Long", "Wild" }

function Options.Cuts(kind: string)
	local cuts = {}
	for _, list in { Options.Hairs, Options.ShopHairs } do
		for _, hair in list do
			if hair.Kind == kind then table.insert(cuts, hair) end
		end
	end
	table.sort(cuts, function(x, y) return x.Price < y.Price end)
	return cuts
end


Options.FacialHair = {
	{ Id = 0, Name = "Clean shaven" },
	{ Id = 106782873148247, Name = "Stubble" },
	{ Id = 78548887294763, Name = "Moustache" },
	{ Id = 129324440514347, Name = "Chin beard" },
	{ Id = 124596213763596, Name = "Goatee" },
	{ Id = 80789054887437, Name = "Full beard" },
}


Options.ShopBeards = {
	{ Id = 5231327743, Name = "Handlebar", Accessory = true },
	{ Id = 7422503598, Name = "Circle beard", Accessory = true },
	{ Id = 7037667927, Name = "Big moustache", Accessory = true },
	{ Id = 4142997121, Name = "Pointed goatee", Accessory = true },
	{ Id = 5231324178, Name = "Mutton chops", Accessory = true },
	{ Id = 7177948497, Name = "Thick beard", Accessory = true },
	{ Id = 6036497214, Name = "Bushy beard", Accessory = true },
	{ Id = 4315331611, Name = "Long brown beard", Accessory = true },
	{ Id = 4524480406, Name = "Long white beard", Accessory = true },
}


Options.HairColours = {
	{ Hex = "Natural", Name = "Natural" },
	{ Hex = "1C1A18", Name = "Black" },
	{ Hex = "3B2A20", Name = "Dark brown" },
	{ Hex = "5C3D24", Name = "Brown" },
	{ Hex = "8A6A4A", Name = "Light brown" },
	{ Hex = "C9A86A", Name = "Blonde" },
	{ Hex = "E6D8B0", Name = "Bleached" },
	{ Hex = "C4622D", Name = "Ginger" },
}

Options.ShopHairColours = {
	{ Hex = "7D7F84", Name = "Grey" },
	{ Hex = "C3C7CE", Name = "Silver" },
	{ Hex = "F0F0EE", Name = "White" },
	{ Hex = "6B1F2A", Name = "Burgundy" },
	{ Hex = "B3202A", Name = "Red" },
	{ Hex = "D9772B", Name = "Orange" },
	{ Hex = "E07AA8", Name = "Pink" },
	{ Hex = "6D3FA0", Name = "Purple" },
	{ Hex = "2F5FB5", Name = "Blue" },
	{ Hex = "2A8C8C", Name = "Teal" },
	{ Hex = "3E8E41", Name = "Green" },
}





Options.Barbers = {
	Cheap = { TopCut = 2500, Dye = 400, Beard = 200 },
	Dear = { CutRate = 1.5, Dye = 2000, Beard = 1000 },
}


Options.Shirts = {
	{ Id = 73903454589274, Name = "White tee" },
	{ Id = 7152111550, Name = "Beater" },
	{ Id = 11647573081, Name = "Tank top", Rough = true },
	{ Id = 8398622225, Name = "White dress shirt" },
	{ Id = 4835363096, Name = "Hard Time", Rough = true },
	{ Id = 5802305537, Name = "Freelancer" },
	{ Id = 387457082, Name = "Worn jacket", Rough = true },
}
Options.Pants = {
	{ Id = 5484963163, Name = "Blue jeans" },
	{ Id = 9108403554, Name = "Black jeans" },
	{ Id = 105141806648052, Name = "Grey sweatpants" },
	{ Id = 93076815399758, Name = "Black joggers" },
	{ Id = 119052949363941, Name = "Tracksuit bottoms" },
	{ Id = 136386908997379, Name = "Cargos" },
}
Options.TeeColour = Color3.fromRGB(236, 236, 236)
Options.JeansColour = Color3.fromRGB(45, 52, 70)


Options.Heads = {
	{ Name = "Standard", Scale = Vector3.new(1.25, 1.25, 1.25) },
	{ Name = "Narrow", Scale = Vector3.new(1.14, 1.28, 1.22) },
	{ Name = "Wide", Scale = Vector3.new(1.34, 1.2, 1.26) },
	{ Name = "Long", Scale = Vector3.new(1.18, 1.34, 1.24) },
}

Options.ShopHeads = {
	{ Name = "Small", Scale = Vector3.new(1.1, 1.13, 1.1), Premium = true },
	{ Name = "Gaunt", Scale = Vector3.new(1.06, 1.36, 1.18), Premium = true },
	{ Name = "Big", Scale = Vector3.new(1.4, 1.38, 1.36), Premium = true },
}



Options.STEP = 0.01
Options.Ranges = {
	Height = { Min = 0.92, Max = 1.08, StoreMin = 0.86, StoreMax = 1.16, Field = "Scale", Low = "Short", High = "Tall" },
	Build = { Min = 0.88, Max = 1.14, StoreMin = 0.8, StoreMax = 1.24, Field = "Width", Low = "Slim", High = "Broad" },
}

local function Pick(list, key)
	local item = list[math.random(1, #list)]
	return if key then item[key] else item
end

function Options.Random()
	return {
		Skin = Pick(Options.Skin),
		Face = Options.Faces[1].Id,
		Hair = Pick(Options.Hairs, "Id"),
		HairColour = "Natural",
		FacialHair = 0,
		Shirt = Options.Shirts[1].Id,
		Pants = Options.Pants[1].Id,
		Head = "Standard",
		Hat = 0, Mask = 0, Neck = 0, Grill = 0, Bag = 0, Shoes = 0, Watch = 0, Ear = 0, Audio = 0, Glasses = 0, Vest = 0, Belt = 0,
		Height = 1,
		Build = 1,
	}
end


local FAIR, MEDIUM = 4, 7
local FAIR_DYES, MEDIUM_DYES = { "3B2A20", "5C3D24", "8A6A4A", "C9A86A", "C4622D" }, { "3B2A20", "5C3D24" }
function Options.NewLook()
	local look = Options.Random()
	local tone = math.random(#Options.Skin)
	look.Skin = Options.Skin[tone]
	local suits = {}
	for _, hair in Options.Hairs do
		if tone >= (hair.From or 1) then table.insert(suits, hair) end
	end
	local hair = Pick(suits)
	if hair.Id == 0 and math.random() < 0.75 then hair = Pick(suits) end
	look.Hair = hair.Id
	if hair.Dyes and tone <= MEDIUM and math.random() < 0.7 then look.HairColour = Pick(if tone <= FAIR then FAIR_DYES else MEDIUM_DYES) end
	look.Face, look.Pants = Pick(Options.Faces, "Id"), Pick(Options.Pants, "Id")
	repeat
		local shirt = Pick(Options.Shirts)
		look.Shirt = shirt.Id
	until not shirt.Rough
	look.Head = Pick(Options.Heads, "Name")
	if math.random() < 0.5 then look.FacialHair = Pick(Options.FacialHair, "Id") end
	for _, key in { "Height", "Build" } do
		local range = Options.Ranges[key]
		look[key] = math.round((range.Min + math.random() * (range.Max - range.Min)) / Options.STEP) * Options.STEP
	end
	return look
end


Options.Fields = {
	Skin = { Options.Skin },
	Face = { Options.Faces, "Id" },
	Hair = { Options.Hairs, "Id" },
	HairColour = { Options.HairColours, "Hex" },
	FacialHair = { Options.FacialHair, "Id" },
	Shirt = { Options.Shirts, "Id" },
	Pants = { Options.Pants, "Id" },
	Head = { Options.Heads, "Name" },
	Height = {},
	Build = {},

	Hat = {}, Mask = {}, Neck = {}, Grill = {}, Bag = {}, Shoes = {}, Watch = {}, Ear = {}, Audio = {}, Glasses = {}, Vest = {}, Belt = {},
}


Options.StoreOnly = { Hair = Options.ShopHairs, HairColour = Options.ShopHairColours, FacialHair = Options.ShopBeards, Face = Options.ShopFaces, Head = Options.ShopHeads }




function Options.Get(key: string, value: any, withStore: boolean?)
	local range = Options.Ranges[key]
	if range then
		local low, high = if withStore then range.StoreMin else range.Min, if withStore then range.StoreMax else range.Max
		if type(value) ~= "number" or value ~= value or value < low - 1e-6 or value > high + 1e-6 then return nil end
		return { [range.Field] = value }
	end
	local field = Options.Fields[key]
	if not field then return nil end
	if not field[1] then
		if value == 0 then return { Id = 0 } end
		local item = withStore and Outfits.Get(value)
		return if item and item.Slot == key then item else nil
	end
	for _, item in field[1] do
		if (if field[2] then item[field[2]] else item) == value then return item end
	end
	for _, item in withStore and Options.StoreOnly[key] or {} do
		if item[field[2]] == value then return item end
	end
	local item = withStore and Outfits.Get(value)
	return if item and item.Slot == key then item else nil
end


function Options.SurgeryPrice(level: string, key: string, value: any, owned: { [string]: boolean }?): number?
	local clinic = Options.Clinics[level]
	if not clinic then return nil end
	if key == "Face" then
		local face = Options.Get(key, value, true)
		if not face then return nil end
		if clinic.TopFace and face.Price > clinic.TopFace then return nil end
		if owned and owned[tostring(value)] then return 0 end
		if clinic.TopFace then return face.Price end
		return if face.Price <= Options.Clinics.Cheap.TopFace then face.Price * clinic.FaceRate else face.Price
	end
	if key ~= "Skin" and key ~= "Head" and key ~= "Height" and key ~= "Build" then return nil end
	return if Options.Get(key, value, clinic.Wide) then clinic[key] else nil
end


function Options.BarberPrice(level: string, key: string, value: any, owned: { [string]: boolean }?): number?
	local barber = Options.Barbers[level]
	if not barber or (key ~= "Hair" and key ~= "HairColour" and key ~= "FacialHair") then return nil end
	local item = Options.Get(key, value, true)
	if not item or (key == "Hair" and barber.TopCut and item.Price > barber.TopCut) then return nil end
	if owned and owned[key .. ":" .. tostring(value)] then return 0 end
	if key == "HairColour" then return barber.Dye end
	if key == "FacialHair" then return barber.Beard end
	return if barber.CutRate and item.Price <= Options.Barbers.Cheap.TopCut then item.Price * barber.CutRate else item.Price
end


function Options.Sanitize(appearance)
	local clean = Options.Random()
	if type(appearance) == "table" then
		for key in Options.Fields do
			if Options.Get(key, appearance[key], true) ~= nil then clean[key] = appearance[key] end
		end
	end
	return clean
end

return Options
