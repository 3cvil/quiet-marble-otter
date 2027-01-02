








local Outfits = {}


Outfits.Slots = {
	Shirt = "Shirt",
	Pants = "Pants",
	Hat = "HatAccessory",
	Mask = "FaceAccessory",
	Neck = "NeckAccessory",
	Grill = "Face",
	Bag = "BackAccessory",
	Vest = "FrontAccessory",
	Belt = "WaistAccessory",
	Watch = "ShouldersAccessory",
	Ear = "FaceAccessory",
	Glasses = "FaceAccessory",
	Audio = "HatAccessory",
	Shoes = "Wearable",
}

Outfits.WearableSlots = { "Shoes" }


Outfits.AccessorySlots = { "Hat", "Mask", "Neck", "Bag", "Vest", "Belt", "Watch", "Audio", "Ear", "Glasses" }
Outfits.SlotNames = {
	Shirt = "Tops", Pants = "Bottoms", Hat = "Hats", Mask = "Masks", Neck = "Chains", Grill = "Grills", Bag = "Bags",
	Shoes = "Shoes", Watch = "Watches", Ear = "Earrings", Audio = "Headphones", Glasses = "Glasses",
	Vest = "Vests", Belt = "Belts",
}


Outfits.Stores = {
	CheapClothes = {
		Name = "Corner Threads", Tier = "Low",
		Names = { Neck = "Scarves" },
		Items = {
			{ Id = 7463902444, Slot = "Shirt", Name = "White tee", Price = 450 },
			{ Id = 6783476455, Slot = "Shirt", Name = "Black tee", Price = 450 },
			{ Id = 6064586452, Slot = "Shirt", Name = "Red flannel", Price = 1800 },
			{ Id = 6824305772, Slot = "Shirt", Name = "Grey hoodie", Price = 1500 },
			{ Id = 10410017295, Slot = "Shirt", Name = "Plain black hoodie", Price = 1800 },
			{ Id = 6111362171, Slot = "Pants", Name = "Black jeans", Price = 900 },
			{ Id = 9129634061, Slot = "Pants", Name = "Blue jeans", Price = 1000 },
			{ Id = 5763072247, Slot = "Pants", Name = "Grey sweats", Price = 600 },
			{ Id = 13885948250, Slot = "Pants", Name = "Charcoal sweats", Price = 600 },
			{ Id = 12051951936, Slot = "Hat", Name = "Black beanie", Price = 500 },
			{ Id = 7028762683, Slot = "Hat", Name = "Tied durag", Price = 500, HidesHair = true },
			{ Id = 5700137935, Slot = "Mask", Name = "Black face mask", Price = 750, Level = 3, Minutes = 12, Field = "FaceAccessory", Half = true },
			{ Id = 95998492025435, Slot = "Mask", Name = "Black bandana", Price = 950, Level = 5, Minutes = 25, Field = "FaceAccessory", Half = true },
			{ Id = 91878493153332, Slot = "Mask", Name = "Red bandana", Price = 1100, Level = 7, Minutes = 35, Field = "FaceAccessory", Half = true },
			{ Id = 103514884963562, Slot = "Mask", Name = "Blue bandana", Price = 1100, Level = 7, Minutes = 35, Field = "FaceAccessory", Half = true },
			{ Id = 14087262871, Slot = "Mask", Name = "Knit ski mask", Price = 1350, Level = 11, Minutes = 65, Field = "HatAccessory", HidesHair = true },
			{ Id = 6238724671, Slot = "Mask", Name = "Ski mask", Price = 1400, Level = 12, Minutes = 75, Field = "HatAccessory" },
			{ Id = 5234245087, Slot = "Bag", Name = "Black backpack", Price = 1500, Field = "BackAccessory" },
			{ Id = 12559212481, Slot = "Audio", Name = "Black headphones", Price = 2000, Mesh = 12553513967, Band = true },

			{ Id = 6756655886, Slot = "Shirt", Name = "Grey tee", Price = 450 },
			{ Id = 14049840851, Slot = "Shirt", Name = "Brown tee", Price = 450 },
			{ Id = 15660937333, Slot = "Shirt", Name = "Green polo", Price = 600 },
			{ Id = 4027146580, Slot = "Shirt", Name = "Striped polo", Price = 650 },
			{ Id = 110064367219801, Slot = "Shirt", Name = "Blue striped tee", Price = 650 },
			{ Id = 1542042010, Slot = "Shirt", Name = "Black long sleeve", Price = 700 },
			{ Id = 4868512798, Slot = "Shirt", Name = "Blue plaid shirt", Price = 900 },
			{ Id = 6716237038, Slot = "Shirt", Name = "Red hoodie", Price = 1500 },
			{ Id = 4971042504, Slot = "Shirt", Name = "White hoodie", Price = 1500 },
			{ Id = 4971030727, Slot = "Shirt", Name = "Light blue hoodie", Price = 1500 },
			{ Id = 6825094876, Slot = "Shirt", Name = "Green hoodie", Price = 1200 },
			{ Id = 6386473549, Slot = "Shirt", Name = "Brown hoodie", Price = 1500 },
			{ Id = 3952849521, Slot = "Pants", Name = "Black shorts", Price = 400 },
			{ Id = 11882389650, Slot = "Pants", Name = "Grey shorts", Price = 350 },
			{ Id = 382537806, Slot = "Pants", Name = "Denim shorts", Price = 800 },
			{ Id = 117958732824074, Slot = "Pants", Name = "Red check pants", Price = 500 },
			{ Id = 12158370830, Slot = "Pants", Name = "Black joggers", Price = 650 },
			{ Id = 8901411706, Slot = "Pants", Name = "Navy joggers", Price = 600 },
			{ Id = 6328367174, Slot = "Pants", Name = "Khaki chinos", Price = 350 },
			{ Id = 7748053751, Slot = "Pants", Name = "Light blue jeans", Price = 900 },
			{ Id = 129459077, Slot = "Pants", Name = "Black slacks", Price = 900 },
			{ Id = 6202310514, Slot = "Hat", Name = "Black visor", Price = 350 },
			{ Id = 7028776561, Slot = "Hat", Name = "Red durag", Price = 500, HidesHair = true },
			{ Id = 7028767359, Slot = "Hat", Name = "Blue durag", Price = 500, HidesHair = true },
			{ Id = 7028770269, Slot = "Hat", Name = "White durag", Price = 450, HidesHair = true },
			{ Id = 1038669, Slot = "Hat", Name = "Grey ribbed beanie", Price = 400 },
			{ Id = 68259961, Slot = "Hat", Name = "Backwards red cap", Price = 650 },
			{ Id = 3210191970, Slot = "Hat", Name = "Backwards black cap", Price = 900 },
			{ Id = 417457845, Slot = "Hat", Name = "Backwards blue cap", Price = 700 },
			{ Id = 4603805914, Slot = "Hat", Name = "Slouchy beanie", Price = 600 },
			{ Id = 8082577925, Slot = "Hat", Name = "Striped beanie", Price = 400 },
			{ Id = 4623271709, Slot = "Hat", Name = "Painter's beret", Price = 400 },
			{ Id = 5063470721, Slot = "Hat", Name = "Cow print hat", Price = 900 },
			{ Id = 5945411921, Slot = "Hat", Name = "White bobble hat", Price = 350 },
			{ Id = 11884330, Slot = "Glasses", Name = "Nerd glasses", Price = 400, Mesh = 11419729 },
			{ Id = 15318115, Slot = "Glasses", Name = "Shutter shades", Price = 600, Mesh = 14356597 },
			{ Id = 4753645975, Slot = "Glasses", Name = "White frames", Price = 500, Mesh = 4173222596 },
			{ Id = 4197739997, Slot = "Glasses", Name = "Black frames", Price = 600, Mesh = 4173222596 },
			{ Id = 5031008665, Slot = "Glasses", Name = "Black sunglasses", Price = 1000, Mesh = 5028142279 },
			{ Id = 7284413042, Slot = "Glasses", Name = "Big square shades", Price = 1200, Mesh = 7284099976 },
			{ Id = 4545294588, Slot = "Glasses", Name = "Vintage glasses", Price = 800, Mesh = 4505098015 },
			{ Id = 1192464705, Slot = "Mask", Name = "Bear face mask", Price = 700, Level = 3, Minutes = 10, Field = "FaceAccessory", Half = true },
			{ Id = 1536058591, Slot = "Mask", Name = "Bunny face mask", Price = 700, Level = 3, Minutes = 10, Field = "FaceAccessory", Half = true },
			{ Id = 4735714475, Slot = "Mask", Name = "Two-tone bandana", Price = 900, Level = 5, Minutes = 20, Field = "FaceAccessory", Half = true },
			{ Id = 134822978, Slot = "Mask", Name = "Grin bandana", Price = 800, Level = 4, Minutes = 15, Field = "FaceAccessory", Half = true },
			{ Id = 68325529, Slot = "Mask", Name = "Shark bandana", Price = 1000, Level = 6, Minutes = 30, Field = "FaceAccessory", Half = true },
			{ Id = 5890477424, Slot = "Neck", Name = "Black scarf", Price = 600 },
			{ Id = 99860652, Slot = "Neck", Name = "Red scarf", Price = 700 },
			{ Id = 99266546, Slot = "Neck", Name = "Navy scarf", Price = 700 },
			{ Id = 323420663, Slot = "Neck", Name = "Purple scarf", Price = 700 },
			{ Id = 8722020568, Slot = "Neck", Name = "Striped scarf", Price = 800, Field = "FrontAccessory" },
			{ Id = 6902079407, Slot = "Audio", Name = "Olive headphones", Price = 2400, Mesh = 6868420854, Band = true },
			{ Id = 4487802862, Slot = "Bag", Name = "Black string bag", Price = 600, Field = "BackAccessory" },
			{ Id = 4566948170, Slot = "Bag", Name = "White string bag", Price = 600, Field = "BackAccessory" },
			{ Id = 8210597039, Slot = "Bag", Name = "Plain backpack", Price = 1100, Field = "BackAccessory" },
			{ Id = 4641740149, Slot = "Bag", Name = "Skateboard", Price = 1900, Field = "BackAccessory" },
		},
	},
	DearClothes = {
		Name = "Northline", Tier = "High",
		Items = {
			{ Id = 6360041322, Slot = "Shirt", Name = "Heavy black hoodie", Price = 5500 },
			{ Id = 6365062265, Slot = "Shirt", Name = "Plaid jacket", Price = 8000 },
			{ Id = 12243583780, Slot = "Shirt", Name = "Camo jacket", Price = 9000 },
			{ Id = 398633584, Slot = "Shirt", Name = "Denim jacket", Price = 20000 },
			{ Id = 11817519744, Slot = "Shirt", Name = "Black puffer", Price = 85000 },
			{ Id = 11799864811, Slot = "Shirt", Name = "Cream puffer", Price = 36000 },
			{ Id = 6671809356, Slot = "Shirt", Name = "Black leather vest", Price = 52000 },
			{ Id = 6752654026, Slot = "Shirt", Name = "Black zip jacket", Price = 16000 },
			{ Id = 11366225914, Slot = "Pants", Name = "Dark wash jeans", Price = 5000 },
			{ Id = 8823302272, Slot = "Pants", Name = "Faded black jeans", Price = 6000 },
			{ Id = 13079130346, Slot = "Pants", Name = "Striped track pants", Price = 4500 },
			{ Id = 94091843396120, Slot = "Pants", Name = "Grey cargos", Price = 7000 },
			{ Id = 12003348165, Slot = "Pants", Name = "Woodland camo pants", Price = 9000 },
			{ Id = 12805077075, Slot = "Hat", Name = "Silk durag", Price = 2000, HidesHair = true },
			{ Id = 6105416783, Slot = "Hat", Name = "Black silk durag", Price = 1500, HidesHair = true },
			{ Id = 4904891637, Slot = "Hat", Name = "Black bucket hat", Price = 3500 },
			{ Id = 4753644287, Slot = "Mask", Name = "Tactical balaclava", Price = 1650, Level = 15, Minutes = 110, Field = "HatAccessory" },
			{ Id = 4436710326, Slot = "Bag", Name = "Duffel bag", Price = 12000, Field = "BackAccessory" },
			{ Id = 6564471080, Slot = "Bag", Name = "Black shoulder bag", Price = 10000, Field = "FrontAccessory" },
			{ Id = 127180346602013, Slot = "Hat", Name = "Black fitted cap", Price = 8000 },
			{ Id = 12329679668, Slot = "Hat", Name = "Striped knit beanie", Price = 4000 },
			{ Id = 89324218109159, Slot = "Bag", Name = "Nylon crossbody bag", Price = 15000, Field = "BackAccessory" },
			{ Id = 15883004898, Slot = "Bag", Name = "Leather sling bag", Price = 25000, Field = "BackAccessory" },
			{ Id = 132808046037949, Slot = "Bag", Name = "Small black backpack", Price = 18000, Field = "BackAccessory" },
			{ Id = 11710217060, Slot = "Audio", Name = "White headphones", Price = 12000, Mesh = 11709662150, Band = true },
			{ Id = 17668440189, Slot = "Audio", Name = "Red studio headphones", Price = 30000, Mesh = 17663122689, Band = true },

			{ Id = 6958019011, Slot = "Shirt", Name = "Green flannel", Price = 3500 },
			{ Id = 5414947143, Slot = "Shirt", Name = "Blue flannel", Price = 3500 },
			{ Id = 382538059, Slot = "Shirt", Name = "Green jersey", Price = 7500 },
			{ Id = 5134719820, Slot = "Shirt", Name = "Plaid overshirt", Price = 4000 },
			{ Id = 12005886437, Slot = "Shirt", Name = "Black silk shirt", Price = 6000 },
			{ Id = 10384344552, Slot = "Shirt", Name = "Black track jacket", Price = 26000 },
			{ Id = 13012008616, Slot = "Shirt", Name = "Red track jacket", Price = 22000 },
			{ Id = 5100724246, Slot = "Shirt", Name = "White denim jacket", Price = 13500 },
			{ Id = 110589119010067, Slot = "Shirt", Name = "Black denim jacket", Price = 42000 },
			{ Id = 11747779517, Slot = "Shirt", Name = "Black bomber", Price = 8000 },
			{ Id = 721552205, Slot = "Shirt", Name = "Olive bomber", Price = 30000 },
			{ Id = 6703354307, Slot = "Shirt", Name = "Suede jacket", Price = 14000 },
			{ Id = 14710418052, Slot = "Shirt", Name = "Green puffer", Price = 34000 },
			{ Id = 5690402156, Slot = "Shirt", Name = "Navy puffer", Price = 32000 },
			{ Id = 12474515044, Slot = "Shirt", Name = "Worn leather jacket", Price = 55000 },
			{ Id = 8656018673, Slot = "Shirt", Name = "Biker jacket", Price = 70000 },
			{ Id = 8656024950, Slot = "Shirt", Name = "Black biker jacket", Price = 65000 },
			{ Id = 12838882033, Slot = "Shirt", Name = "Brown trench coat", Price = 60000 },
			{ Id = 6960786140, Slot = "Pants", Name = "Grey plaid pants", Price = 2500 },
			{ Id = 10365746883, Slot = "Pants", Name = "Olive cargos", Price = 5000 },
			{ Id = 8135876394, Slot = "Pants", Name = "Brown cargos", Price = 4000 },
			{ Id = 105871202954083, Slot = "Pants", Name = "Beige cargos", Price = 3000 },
			{ Id = 151512798, Slot = "Pants", Name = "Ripped black jeans", Price = 14000 },
			{ Id = 10289367250, Slot = "Pants", Name = "Baggy grey jeans", Price = 5500 },
			{ Id = 139701774839433, Slot = "Pants", Name = "Black cargo jeans", Price = 12000 },
			{ Id = 102127897207216, Slot = "Pants", Name = "White cargo jeans", Price = 10000 },
			{ Id = 118620031978504, Slot = "Pants", Name = "Star cargos", Price = 22000 },
			{ Id = 93829637821311, Slot = "Pants", Name = "Black leather pants", Price = 16000 },
			{ Id = 133900013948131, Slot = "Pants", Name = "Studded pants", Price = 40000 },
			{ Id = 6105463772, Slot = "Hat", Name = "Pink silk durag", Price = 1500, HidesHair = true },
			{ Id = 6105419603, Slot = "Hat", Name = "Purple silk durag", Price = 1500, HidesHair = true },
			{ Id = 6105473031, Slot = "Hat", Name = "Green silk durag", Price = 1500, HidesHair = true },
			{ Id = 6147763131, Slot = "Hat", Name = "White silk durag", Price = 1500, HidesHair = true },
			{ Id = 6105450933, Slot = "Hat", Name = "Gold silk durag", Price = 2500, HidesHair = true },
			{ Id = 12805065268, Slot = "Hat", Name = "Paisley durag", Price = 6500, HidesHair = true },
			{ Id = 5132315691, Slot = "Hat", Name = "Cat ear beanie", Price = 1500 },
			{ Id = 4904227849, Slot = "Hat", Name = "Pink bucket hat", Price = 3000 },
			{ Id = 6441016373, Slot = "Hat", Name = "Black bobble hat", Price = 3000 },
			{ Id = 833771553, Slot = "Hat", Name = "Gold star beanie", Price = 10000 },
			{ Id = 425117435, Slot = "Hat", Name = "Black cowboy hat", Price = 16000 },
			{ Id = 21681881, Slot = "Hat", Name = "Black fur hat", Price = 7000 },
			{ Id = 6377316738, Slot = "Hat", Name = "Gold chain cap", Price = 22000 },
			{ Id = 16728048088, Slot = "Hat", Name = "Brown fur trapper", Price = 9000 },
			{ Id = 16727807338, Slot = "Hat", Name = "Black fur trapper", Price = 12000 },
			{ Id = 16728243046, Slot = "Hat", Name = "Leopard trapper", Price = 18000 },
			{ Id = 22070802, Slot = "Glasses", Name = "Teal round shades", Price = 9000, Mesh = 22053998 },
			{ Id = 5098092208, Slot = "Glasses", Name = "White cat-eyes", Price = 6000, Mesh = 5066826245 },
			{ Id = 376526673, Slot = "Glasses", Name = "Purple aviators", Price = 9000, Mesh = 116436358 },
			{ Id = 6377083048, Slot = "Glasses", Name = "Black slim shades", Price = 15000, Mesh = 5548474389 },
			{ Id = 5918690631, Slot = "Glasses", Name = "White slim shades", Price = 12000, Mesh = 5548474389 },
			{ Id = 4143016822, Slot = "Glasses", Name = "Gold rim glasses", Price = 4500, Mesh = 4131800469 },
			{ Id = 5891250919, Slot = "Glasses", Name = "Rose gold glasses", Price = 3500, Mesh = 4131800469 },
			{ Id = 4855031321, Slot = "Glasses", Name = "Silver shades", Price = 20000, Mesh = 4850101059 },
			{ Id = 7852124988, Slot = "Audio", Name = "Pink headphones", Price = 15000, Mesh = 7731577034, Band = true },
			{ Id = 244159564, Slot = "Audio", Name = "Cat headphones", Price = 22000, Mesh = 244661222, Band = true },
			{ Id = 11102539092, Slot = "Audio", Name = "Steel headphones", Price = 18000, Mesh = 11102536718, Band = true },
			{ Id = 12450032029, Slot = "Vest", Name = "Black body warmer", Price = 16000 },
			{ Id = 98752422639730, Slot = "Bag", Name = "Dog backpack", Price = 5000, Field = "BackAccessory" },
			{ Id = 4584653242, Slot = "Bag", Name = "Milk carton bag", Price = 6000, Field = "BackAccessory" },
			{ Id = 9241091711, Slot = "Bag", Name = "Leather satchel", Price = 7500, Field = "FrontAccessory" },
			{ Id = 880236622, Slot = "Bag", Name = "Flame backpack", Price = 35000, Field = "BackAccessory" },
			{ Id = 417455866, Slot = "Bag", Name = "Acoustic guitar", Price = 28000, Field = "BackAccessory" },
			{ Id = 1744123855, Slot = "Bag", Name = "Axe guitar", Price = 90000, Field = "BackAccessory" },
			{ Id = 8675557847, Slot = "Bag", Name = "Electric guitar", Price = 48000, Field = "BackAccessory" },
		},
	},
	CheapJewellery = {
		Name = "Pawn counter", Tier = "Low",
		Items = {

			{ Id = 71376372737571, Slot = "Neck", Name = "Button necklace", Price = 700 },
			{ Id = 123227414715559, Slot = "Neck", Name = "Black link chain", Price = 1800 },
			{ Id = 15779551554, Slot = "Neck", Name = "Steel chain", Price = 1000 },
			{ Id = 16631191022, Slot = "Neck", Name = "Thin silver chain", Price = 1200 },
			{ Id = 71040662847771, Slot = "Neck", Name = "Thin gold chain", Price = 4000 },
			{ Id = 112712185188401, Slot = "Watch", Name = "Black digital watch", Price = 3500, Mesh = 75099884912802 },
			{ Id = 14548334749, Slot = "Ear", Name = "Glass studs", Price = 900, Field = "HatAccessory", Mesh = 14547871576 },
			{ Id = 139695455477560, Slot = "Audio", Name = "White earbuds", Price = 1000, Mesh = 135147844234522 },
			{ Id = 115917081734740, Slot = "Audio", Name = "Black earbuds", Price = 750, Mesh = 131586347350294 },

			{ Id = 31312480, Slot = "Neck", Name = "Dog tags", Price = 2000 },
			{ Id = 4489579014, Slot = "Neck", Name = "Spike choker", Price = 3000 },
			{ Id = 5164293213, Slot = "Neck", Name = "Barbed chain", Price = 5000 },
			{ Id = 11706781815, Slot = "Neck", Name = "Bead cross chain", Price = 6000 },
			{ Id = 4440648072, Slot = "Ear", Name = "Single black cross", Price = 1500, Field = "HatAccessory", Mesh = 4440589064 },
			{ Id = 4316586334, Slot = "Ear", Name = "Black hoops", Price = 1200, Mesh = 4294985331 },
			{ Id = 4339260389, Slot = "Ear", Name = "Silver hoops", Price = 2500, Field = "HatAccessory", Mesh = 4316404429 },
			{ Id = 5830124624, Slot = "Ear", Name = "Black crosses", Price = 4000, Field = "HatAccessory", Mesh = 5829929724 },
			{ Id = 4300266038, Slot = "Ear", Name = "Gold hoops", Price = 3500, Field = "HatAccessory", Mesh = 4294985331 },
			{ Id = 6202810255, Slot = "Ear", Name = "Silver crosses", Price = 5000, Field = "HatAccessory", Mesh = 6201820518 },
			{ Id = 30200159, Slot = "Audio", Name = "Bluetooth earpiece", Price = 750, Mesh = 29760978 },
			{ Id = 78508606609510, Slot = "Watch", Name = "Leather watch", Price = 6000, Mesh = 78095418917827 },
			{ Id = 93321275539394, Slot = "Watch", Name = "Field watch", Price = 5000, Mesh = 139568765300381 },
			{ Id = 109804157351327, Slot = "Watch", Name = "Pink flower watch", Price = 1200, Mesh = 100184208059460 },
		},
	},
	DearJewellery = {
		Name = "Ice Cave Jewelry", Tier = "High",
		Items = {
			{ Id = 4462039580, Slot = "Neck", Name = "Gold chain", Price = 50000 },

			{ Id = 13905724564, Slot = "Neck", Name = "Gold curb chain", Price = 90000 },
			{ Id = 5355321395, Slot = "Neck", Name = "Iced link chain", Price = 700000 },
			{ Id = 13937783062, Slot = "Grill", Name = "Iced gold grill", Price = 400000, Face = "rbxassetid://86247604548901" },
			{ Id = 90243735039431, Slot = "Watch", Name = "Steel watch", Price = 55000, Mesh = 74227310304347 },
			{ Id = 101780259366719, Slot = "Ear", Name = "Gold diamond studs", Price = 250000, Mesh = 115833136555683 },
			{ Id = 11773315272, Slot = "Neck", Name = "Heavy gold cuban", Price = 250000 },
			{ Id = 14255262641, Slot = "Grill", Name = "Diamond grill", Price = 1500000, Face = "rbxassetid://100198098201226" },
			{ Id = 5270699726, Slot = "Neck", Name = "Iced-out chain", Price = 2000000 },
			{ Id = 17540773732, Slot = "Watch", Name = "Gold watch", Price = 85000, Mesh = 17539754183 },
			{ Id = 7335975590, Slot = "Ear", Name = "Diamond studs", Price = 110000, Field = "HatAccessory", Mesh = 7309807685 },
			{ Id = 16550850119, Slot = "Ear", Name = "Big diamond studs", Price = 600000, Field = "HatAccessory", Mesh = 16550797953 },
			{ Id = 17652885791, Slot = "Watch", Name = "Iced-out watch", Price = 1200000, Mesh = 17539754183 },

			{ Id = 5270672491, Slot = "Neck", Name = "Iced gold chain", Price = 1000000 },
			{ Id = 5647159213, Slot = "Ear", Name = "Big silver hoops", Price = 60000, Field = "HatAccessory", Mesh = 5617351863 },
			{ Id = 4508445398, Slot = "Ear", Name = "Pearl studs", Price = 55000, Field = "HatAccessory", Mesh = 4508374102 },
			{ Id = 5410220703, Slot = "Ear", Name = "Diamond clusters", Price = 180000, Field = "HatAccessory", Mesh = 5377110331 },
			{ Id = 76021300489646, Slot = "Watch", Name = "Gold bracelet", Price = 65000, Mesh = 93555266477688 },
			{ Id = 17652916389, Slot = "Watch", Name = "Black and gold watch", Price = 160000, Mesh = 17539754183 },
		},
	},
	CheapShoes = {
		Name = "Sole Stop", Tier = "Low",
		Items = {
			{ Id = 1001, Slot = "Shoes", Wearable = "SockSlides", Name = "Black slides", Price = 350, Texture = "rbxassetid://112412280159554" },
			{ Id = 1002, Slot = "Shoes", Wearable = "LowTops", Name = "White trainers", Price = 900, Texture = "rbxassetid://122190234722788" },
			{ Id = 1003, Slot = "Shoes", Wearable = "LowTops", Name = "Black trainers", Price = 900, Texture = "rbxassetid://80125400324454" },
			{ Id = 1004, Slot = "Shoes", Wearable = "WorkBoots", Name = "Work boots", Price = 1000, Texture = "rbxassetid://107323812740157" },

			{ Id = 1005, Slot = "Shoes", Wearable = "Slides", Name = "White slides", Price = 300, Texture = "rbxassetid://134488120502429" },
			{ Id = 1006, Slot = "Shoes", Wearable = "Slides", Name = "Pink slides", Price = 300, Texture = "rbxassetid://92173501889834" },
			{ Id = 1007, Slot = "Shoes", Wearable = "SockSlides", Name = "Slides and socks", Price = 400, Texture = "rbxassetid://139108466977168" },
			{ Id = 1008, Slot = "Shoes", Wearable = "HighTops", Name = "Black high-tops", Price = 1500, Texture = "rbxassetid://115279553093378" },
			{ Id = 1009, Slot = "Shoes", Wearable = "HighTops", Name = "White high-tops", Price = 1100, Texture = "rbxassetid://138617964108303" },
			{ Id = 1010, Slot = "Shoes", Wearable = "HighTops", Name = "Red high-tops", Price = 1300, Texture = "rbxassetid://94685631059561" },
			{ Id = 1031, Slot = "Shoes", Wearable = "HighTops", Name = "Blue high-tops", Price = 1100, Texture = "rbxassetid://93222678740140" },
			{ Id = 1032, Slot = "Shoes", Wearable = "HighTops", Name = "Pink high-tops", Price = 1100, Texture = "rbxassetid://84640528188755" },
			{ Id = 1033, Slot = "Shoes", Wearable = "HighTops", Name = "Green high-tops", Price = 1100, Texture = "rbxassetid://70515625287693" },
			{ Id = 1034, Slot = "Shoes", Wearable = "SkateShoes", Name = "Brown skate shoes", Price = 1000, Texture = "rbxassetid://118305375988141" },
		},
	},
	DearShoes = {
		Name = "Laced", Tier = "High",
		Items = {
			{ Id = 1011, Slot = "Shoes", Wearable = "SkateShoes", Name = "Triple white low-tops", Price = 15000, Texture = "rbxassetid://122266335504275" },
			{ Id = 1012, Slot = "Shoes", Wearable = "Mids", Name = "Red and black mids", Price = 50000, Texture = "rbxassetid://80798393968344" },
			{ Id = 1013, Slot = "Shoes", Wearable = "LowTops", Name = "Royal blue runners", Price = 12000, Texture = "rbxassetid://74563737184426" },
			{ Id = 1014, Slot = "Shoes", Wearable = "WorkBoots", Name = "Wheat boots", Price = 22000, Texture = "rbxassetid://87397912907896" },
			{ Id = 1015, Slot = "Shoes", Wearable = "LeatherBoots", Name = "Black leather boots", Price = 60000, Texture = "rbxassetid://114962625175461" },

			{ Id = 1041, Slot = "Shoes", Wearable = "LowTops", Name = "Grey low-tops", Price = 7500, Texture = "rbxassetid://94920560373652" },
			{ Id = 1042, Slot = "Shoes", Wearable = "LowTops", Name = "Black low-tops", Price = 10000, Texture = "rbxassetid://86360229306208" },
			{ Id = 1043, Slot = "Shoes", Wearable = "LowTops", Name = "Navy low-tops", Price = 9000, Texture = "rbxassetid://96600934015657" },
			{ Id = 1044, Slot = "Shoes", Wearable = "LowTops", Name = "Red low-tops", Price = 13000, Texture = "rbxassetid://122304972136980" },
			{ Id = 1045, Slot = "Shoes", Wearable = "LowTops", Name = "Yellow low-tops", Price = 11000, Texture = "rbxassetid://83135028086315" },
			{ Id = 1046, Slot = "Shoes", Wearable = "SkateShoes", Name = "Blue skate shoes", Price = 18000, Texture = "rbxassetid://75945631186531" },
			{ Id = 1047, Slot = "Shoes", Wearable = "SkateShoes", Name = "Red skate shoes", Price = 20000, Texture = "rbxassetid://134893572554196" },
			{ Id = 1048, Slot = "Shoes", Wearable = "CowboyBoots", Name = "Brown cowboy boots", Price = 30000, Texture = "rbxassetid://95277624280487" },
			{ Id = 1049, Slot = "Shoes", Wearable = "CowboyBoots", Name = "Black cowboy boots", Price = 35000, Texture = "rbxassetid://85454854033371" },
			{ Id = 1050, Slot = "Shoes", Wearable = "CowboyBoots", Name = "Red cowboy boots", Price = 40000, Texture = "rbxassetid://105383756137467" },
		},
	},


	Surplus = {
		Name = "Army Surplus", Tier = "High", Own = true,
		Names = { Neck = "Scarves", Bag = "Packs", Shoes = "Boots" },
		Items = {
			{ Id = 1478122954, Slot = "Shirt", Name = "Woodland jacket", Price = 2250 },
			{ Id = 6765354661, Slot = "Shirt", Name = "Field camo shirt", Price = 2250 },
			{ Id = 3220302692, Slot = "Shirt", Name = "Desert jacket", Price = 2000 },
			{ Id = 7045485518, Slot = "Shirt", Name = "Pale desert jacket", Price = 2000 },
			{ Id = 11135336826, Slot = "Shirt", Name = "Black combat shirt", Price = 3000 },
			{ Id = 80600137, Slot = "Pants", Name = "Green camo pants", Price = 2750 },
			{ Id = 82620639874249, Slot = "Pants", Name = "Field camo pants", Price = 2250 },
			{ Id = 11480923703, Slot = "Pants", Name = "Knee pad pants", Price = 3500 },
			{ Id = 9953095173, Slot = "Pants", Name = "Desert strap pants", Price = 2750 },
			{ Id = 7045430831, Slot = "Pants", Name = "Pale desert pants", Price = 2000 },
			{ Id = 1021, Slot = "Shoes", Wearable = "ArmyBoots", Name = "Black army boots", Price = 2500, Texture = "rbxassetid://103542075661845" },
			{ Id = 1022, Slot = "Shoes", Wearable = "ArmyBoots", Name = "Tan army boots", Price = 2500, Texture = "rbxassetid://127405453840617" },
			{ Id = 10311225686, Slot = "Hat", Name = "Patrol cap", Price = 800 },
			{ Id = 8029349524, Slot = "Hat", Name = "Green boonie hat", Price = 1200 },
			{ Id = 83988180030833, Slot = "Hat", Name = "Camo boonie hat", Price = 1500 },
			{ Id = 105590105811775, Slot = "Hat", Name = "Black beret", Price = 1500 },
			{ Id = 134000416957262, Slot = "Hat", Name = "Red beret", Price = 1500 },
			{ Id = 8465097035, Slot = "Hat", Name = "Camo beret", Price = 1500 },
			{ Id = 5637451858, Slot = "Hat", Name = "Ghillie hood", Price = 14000, HidesHair = true },
			{ Id = 12204635496, Slot = "Hat", Name = "Steel helmet", Price = 4000, HidesHair = true },
			{ Id = 84358105999481, Slot = "Hat", Name = "Jungle helmet", Price = 10000, HidesHair = true },
			{ Id = 109629720944366, Slot = "Hat", Name = "Desert helmet", Price = 22000, HidesHair = true },
			{ Id = 5197237539, Slot = "Mask", Name = "Field gas mask", Price = 2000, Level = 21, Minutes = 165 },
			{ Id = 5355564336, Slot = "Mask", Name = "Black gas mask", Price = 2300, Level = 25, Minutes = 210 },
			{ Id = 17294477940, Slot = "Mask", Name = "Clear gas mask", Price = 2400, Level = 26, Minutes = 225 },
			{ Id = 8087418890, Slot = "Neck", Name = "Green shemagh", Price = 750 },
			{ Id = 8087425127, Slot = "Neck", Name = "Desert shemagh", Price = 750 },
			{ Id = 11482224080, Slot = "Neck", Name = "Black shemagh", Price = 750 },
			{ Id = 8526739740, Slot = "Neck", Name = "Red shemagh", Price = 750 },
			{ Id = 10679943660, Slot = "Vest", Name = "Olive carrier", Price = 6000 },
			{ Id = 10550816377, Slot = "Vest", Name = "Tan carrier", Price = 6000 },
			{ Id = 7246494294, Slot = "Vest", Name = "Black carrier", Price = 9000 },
			{ Id = 11755643122, Slot = "Vest", Name = "Tan pouch carrier", Price = 20000 },
			{ Id = 80312036729847, Slot = "Vest", Name = "Camo carrier", Price = 45000 },
			{ Id = 11778756196, Slot = "Vest", Name = "Black assault vest", Price = 30000 },
			{ Id = 18602036729, Slot = "Belt", Name = "Pouch belt", Price = 2000 },
			{ Id = 16002542008, Slot = "Belt", Name = "Holster belt", Price = 2250 },
			{ Id = 105590659126671, Slot = "Bag", Name = "Army backpack", Price = 3500 },
			{ Id = 75157479118931, Slot = "Bag", Name = "Camo backpack", Price = 4000 },
			{ Id = 14662476816, Slot = "Bag", Name = "Assault pack", Price = 9000 },

			{ Id = 13175595529, Slot = "Shirt", Name = "Dark camo shirt", Price = 1750 },
			{ Id = 5099980418, Slot = "Shirt", Name = "Flight suit top", Price = 1500 },
			{ Id = 13591793174, Slot = "Shirt", Name = "Snow camo jacket", Price = 2750 },
			{ Id = 9179311185, Slot = "Shirt", Name = "Tiger stripe jacket", Price = 3000 },
			{ Id = 17036482210, Slot = "Shirt", Name = "Olive field jacket", Price = 2500 },
			{ Id = 10609665548, Slot = "Shirt", Name = "Olive combat shirt", Price = 2750 },
			{ Id = 13685180287, Slot = "Shirt", Name = "Tiger combat shirt", Price = 3250 },
			{ Id = 10561976955, Slot = "Shirt", Name = "Dark combat shirt", Price = 3500 },
			{ Id = 135735374735159, Slot = "Shirt", Name = "Officer's coat", Price = 9000 },
			{ Id = 9540576369, Slot = "Pants", Name = "Green field pants", Price = 1500 },
			{ Id = 15010920995, Slot = "Pants", Name = "Snow camo pants", Price = 3000 },
			{ Id = 10006180798, Slot = "Pants", Name = "Olive camo pants", Price = 2500 },
			{ Id = 10006142263, Slot = "Pants", Name = "Black camo pants", Price = 3250 },
			{ Id = 10015610943, Slot = "Pants", Name = "Grey knee pad pants", Price = 3500 },
			{ Id = 8741696706, Slot = "Hat", Name = "Black watch cap", Price = 1000 },
			{ Id = 10705090, Slot = "Hat", Name = "Pith helmet", Price = 900 },
			{ Id = 63689493, Slot = "Hat", Name = "Sheepskin trapper", Price = 1800 },
			{ Id = 10911958, Slot = "Hat", Name = "Camo steel helmet", Price = 2500, HidesHair = true },
			{ Id = 17153079202, Slot = "Hat", Name = "Snow camo trapper", Price = 4500 },
			{ Id = 17153070006, Slot = "Hat", Name = "Dark camo ushanka", Price = 5000 },
			{ Id = 4482799753, Slot = "Hat", Name = "Riot helmet", Price = 10000, HidesHair = true },
			{ Id = 6602077191, Slot = "Hat", Name = "Black rail helmet", Price = 15000, HidesHair = true },
			{ Id = 6342677603, Slot = "Hat", Name = "Pilot helmet", Price = 18000, HidesHair = true },
			{ Id = 78033564, Slot = "Glasses", Name = "Camo goggles", Price = 2000, Mesh = 81501692 },
			{ Id = 4391089678, Slot = "Glasses", Name = "Combat goggles", Price = 2500, Mesh = 4391261066 },
			{ Id = 8263401404, Slot = "Glasses", Name = "Black goggles", Price = 3000, Mesh = 8263197575 },
			{ Id = 5973866061, Slot = "Mask", Name = "Sniper face wrap", Price = 1200, Level = 8, Minutes = 45, Field = "FaceAccessory", Half = true },
			{ Id = 122533214075535, Slot = "Neck", Name = "Black neck gaiter", Price = 900 },
			{ Id = 8466593301, Slot = "Audio", Name = "Combat headset", Price = 5000, Mesh = 8466453339, Band = true },
			{ Id = 5620295422, Slot = "Audio", Name = "Pilot headset", Price = 7000, Mesh = 5620286094, Band = true },
			{ Id = 6993139878, Slot = "Vest", Name = "Black chest rig", Price = 14000 },
			{ Id = 10730111839, Slot = "Belt", Name = "Duty belt", Price = 3000 },
			{ Id = 6741098749, Slot = "Bag", Name = "Black assault pack", Price = 7000, Field = "BackAccessory" },
		},
	},
	Costumes = {
		Name = "Costume Corner", Tier = "Low", Own = true,
		Names = { Neck = "Boas", Belt = "Pool rings", Bag = "Suits and capes" },
		Items = {
			{ Id = 9416188467, Slot = "Shirt", Name = "Blue flower shirt", Price = 750 },
			{ Id = 9926106142, Slot = "Shirt", Name = "Green flower shirt", Price = 750 },
			{ Id = 5144155151, Slot = "Shirt", Name = "Yellow hi-vis", Price = 500 },
			{ Id = 5144157503, Slot = "Shirt", Name = "Orange hi-vis", Price = 500 },
			{ Id = 15014200979, Slot = "Shirt", Name = "Jail top", Price = 1200 },
			{ Id = 10268730314, Slot = "Shirt", Name = "Black suit", Price = 16000 },
			{ Id = 6003728710, Slot = "Shirt", Name = "Referee top", Price = 900 },
			{ Id = 6602162100, Slot = "Shirt", Name = "Chef jacket", Price = 1000 },
			{ Id = 11901141899, Slot = "Shirt", Name = "Fire jacket", Price = 2500 },
			{ Id = 2026105306, Slot = "Shirt", Name = "Pirate coat", Price = 3500 },
			{ Id = 1834929580, Slot = "Shirt", Name = "Space suit", Price = 6000 },
			{ Id = 88519549662877, Slot = "Shirt", Name = "Tuxedo", Price = 55000 },
			{ Id = 4266378773, Slot = "Pants", Name = "Jail pants", Price = 1200 },
			{ Id = 6602166195, Slot = "Pants", Name = "Chef pants", Price = 800 },
			{ Id = 11901151141, Slot = "Pants", Name = "Fire pants", Price = 2000 },
			{ Id = 2026107046, Slot = "Pants", Name = "Pirate pants", Price = 2500 },
			{ Id = 1705678739, Slot = "Pants", Name = "Space pants", Price = 4000 },
			{ Id = 7122094125, Slot = "Pants", Name = "Suit pants", Price = 7500 },
			{ Id = 4036753255, Slot = "Hat", Name = "Hard hat", Price = 500 },
			{ Id = 82367619524356, Slot = "Hat", Name = "Propeller cap", Price = 1000 },
			{ Id = 96968594526885, Slot = "Hat", Name = "Chef hat", Price = 700 },
			{ Id = 10473499273, Slot = "Hat", Name = "Cowboy hat", Price = 2500 },
			{ Id = 11626500507, Slot = "Hat", Name = "Sombrero", Price = 2000 },
			{ Id = 99535226508082, Slot = "Hat", Name = "Traffic cone", Price = 1500 },
			{ Id = 81325652812132, Slot = "Hat", Name = "Bunny ears", Price = 800 },
			{ Id = 17185981221, Slot = "Hat", Name = "Clown wig", Price = 900, HidesHair = true },
			{ Id = 129890054002639, Slot = "Hat", Name = "Pirate hat", Price = 2800 },
			{ Id = 89615321, Slot = "Hat", Name = "Dino hat", Price = 1800, HidesHair = true },
			{ Id = 18860962628, Slot = "Hat", Name = "Wizard hat", Price = 2000 },
			{ Id = 133180595036697, Slot = "Hat", Name = "Fire helmet", Price = 2200, HidesHair = true },
			{ Id = 108829551, Slot = "Hat", Name = "Viking helmet", Price = 3500, HidesHair = true },
			{ Id = 121390996, Slot = "Hat", Name = "Chicken head", Price = 1600, HidesHair = true },
			{ Id = 17645688508, Slot = "Hat", Name = "Space helmet", Price = 5000, HidesHair = true },
			{ Id = 5029259191, Slot = "Hat", Name = "Top hat", Price = 12000 },
			{ Id = 118122602262348, Slot = "Hat", Name = "Royal crown", Price = 60000 },
			{ Id = 7390473176, Slot = "Mask", Name = "Clown nose", Price = 600, Level = 2, Minutes = 5, ShowsFace = true },
			{ Id = 120691071963167, Slot = "Mask", Name = "Eye patch", Price = 675, Level = 3, Minutes = 8, ShowsFace = true },
			{ Id = 16943030589, Slot = "Mask", Name = "Joke glasses", Price = 650, Level = 3, Minutes = 5, ShowsFace = true },
			{ Id = 73465463001928, Slot = "Mask", Name = "Googly eyes", Price = 625, Level = 2, Minutes = 5, ShowsFace = true },
			{ Id = 6976577780, Slot = "Mask", Name = "Giant moustache", Price = 700, Level = 3, Minutes = 10, ShowsFace = true },
			{ Id = 14113875055, Slot = "Mask", Name = "Paper bag", Price = 500, Level = 0, Minutes = 2, Field = "HatAccessory", HidesHair = true },
			{ Id = 13717993067, Slot = "Mask", Name = "Smiley paper bag", Price = 550, Level = 1, Minutes = 3, Field = "HatAccessory", HidesHair = true },
			{ Id = 117889803878996, Slot = "Mask", Name = "Cardboard box", Price = 850, Level = 4, Minutes = 15, Field = "HatAccessory", HidesHair = true },
			{ Id = 14714870398, Slot = "Mask", Name = "Pumpkin head", Price = 1250, Level = 9, Minutes = 50, Field = "HatAccessory", HidesHair = true },
			{ Id = 125025855309047, Slot = "Mask", Name = "Frog head", Price = 900, Level = 5, Minutes = 20, Field = "HatAccessory", HidesHair = true },
			{ Id = 106299826865486, Slot = "Mask", Name = "Cow head", Price = 900, Level = 5, Minutes = 20, Field = "HatAccessory", HidesHair = true },
			{ Id = 75651530526259, Slot = "Mask", Name = "Duck in a top hat", Price = 1300, Level = 10, Minutes = 60, Field = "HatAccessory", HidesHair = true },
			{ Id = 4254774321, Slot = "Mask", Name = "Horse head", Price = 1350, Level = 11, Minutes = 65, Field = "HatAccessory", HidesHair = true },
			{ Id = 14202038160, Slot = "Mask", Name = "TV head", Price = 1500, Level = 14, Minutes = 90, Field = "HatAccessory", HidesHair = true },
			{ Id = 105741429711902, Slot = "Mask", Name = "Red robot head", Price = 2500, Level = 28, Minutes = 240, Field = "HatAccessory", HidesHair = true },
			{ Id = 74954292333929, Slot = "Mask", Name = "Knight helmet", Price = 3000, Level = 36, Minutes = 315, Field = "HatAccessory", HidesHair = true },
			{ Id = 5132738983, Slot = "Neck", Name = "Pink boa", Price = 1000 },
			{ Id = 5132740065, Slot = "Neck", Name = "White boa", Price = 1000 },
			{ Id = 7172656303, Slot = "Belt", Name = "Duck ring", Price = 2500 },
			{ Id = 3798231832, Slot = "Belt", Name = "Unicorn ring", Price = 9000 },
			{ Id = 111452679108036, Slot = "Belt", Name = "Flamingo ring", Price = 3000 },
			{ Id = 73551709683061, Slot = "Belt", Name = "Donut ring", Price = 2500 },
			{ Id = 4820288389, Slot = "Bag", Name = "Red cape", Price = 1500 },
			{ Id = 2985669142, Slot = "Bag", Name = "Butterfly wings", Price = 4000 },
			{ Id = 123791619131335, Slot = "Bag", Name = "Jetpack", Price = 15000 },

			{ Id = 5028584774, Slot = "Bag", Name = "Hot dog suit", Price = 5000, Suit = true },
			{ Id = 4962552589, Slot = "Bag", Name = "Banana suit", Price = 8000, Suit = true },
			{ Id = 5063549346, Slot = "Bag", Name = "Dinosaur suit", Price = 25000, Suit = true },
		},
	},

	HatShop = { Name = "Lid Up", Tier = "Low", Sells = { "Hat" }, Items = {} },
	MaskShop = {
		Name = "Face Off", Tier = "Low", Sells = { "Mask" },
		Items = {
			{ Id = 12668802682, Slot = "Mask", Name = "Grey camo mask", Price = 1600, Level = 15, Minutes = 100, Field = "HatAccessory", HidesHair = true },
			{ Id = 13654885707, Slot = "Mask", Name = "Skull ski mask", Price = 2000, Level = 21, Minutes = 165, Field = "HatAccessory", HidesHair = true },
			{ Id = 14202083330, Slot = "Mask", Name = "Hockey mask", Price = 2200, Level = 24, Minutes = 195, HidesHair = true, Hood = true },
			{ Id = 87376536900748, Slot = "Mask", Name = "Goggle ski mask", Price = 2100, Level = 22, Minutes = 180, Field = "HatAccessory", HidesHair = true },
			{ Id = 14204518881, Slot = "Mask", Name = "Skull hockey mask", Price = 2900, Level = 34, Minutes = 300, HidesHair = true, Hood = true },
			{ Id = 18787627519, Slot = "Mask", Name = "Black fang mask", Price = 3000, Level = 36, Minutes = 315, Half = true },
			{ Id = 6175281289, Slot = "Mask", Name = "Blue LED mask", Price = 3100, Level = 38, Minutes = 330, HidesHair = true, Hood = true },
			{ Id = 15099071051, Slot = "Mask", Name = "Red oni mask", Price = 3900, Level = 52, Minutes = 480, HidesHair = true, Hood = true },
			{ Id = 125852599049025, Slot = "Mask", Name = "Chrome oni", Price = 3600, Level = 47, Minutes = 420, HidesHair = true, Hood = true },
			{ Id = 16122763492, Slot = "Mask", Name = "Samurai helmet", Price = 5000, Level = 80, Minutes = 720, Field = "HatAccessory", HidesHair = true },
			{ Id = 126988241663202, Slot = "Mask", Name = "Gold horn oni", Price = 4700, Level = 72, Minutes = 660, Field = "HatAccessory", HidesHair = true, Hood = true },
			{ Id = 18317000475, Slot = "Mask", Name = "Chrome skull", Price = 3300, Level = 42, Minutes = 360, Field = "HatAccessory", HidesHair = true, Hood = true },
			{ Id = 6342937803, Slot = "Mask", Name = "Gold oni mask", Price = 3500, Level = 45, Minutes = 390, HidesHair = true, Hood = true },
			{ Id = 13446955841, Slot = "Mask", Name = "Gold skull", Price = 4200, Level = 58, Minutes = 540, Field = "HatAccessory", HidesHair = true, Hood = true },
			{ Id = 98516514443491, Slot = "Mask", Name = "Crowned skull", Price = 4500, Level = 65, Minutes = 600, Field = "HatAccessory", HidesHair = true, Hood = true },

			{ Id = 5313561767, Slot = "Mask", Name = "Neon bandana", Price = 1700, Level = 16, Minutes = 120, Field = "FaceAccessory", Half = true },
			{ Id = 1309911, Slot = "Mask", Name = "Ninja mask", Price = 1450, Level = 13, Minutes = 80, Field = "HatAccessory", HidesHair = true },
			{ Id = 17926686, Slot = "Mask", Name = "Camo paintball mask", Price = 1800, Level = 18, Minutes = 135, Field = "FaceAccessory", HidesHair = true },
			{ Id = 113326348, Slot = "Mask", Name = "Goggle helmet", Price = 1900, Level = 20, Minutes = 150, Field = "HatAccessory", HidesHair = true },
			{ Id = 4820120625, Slot = "Mask", Name = "Armoured balaclava", Price = 2600, Level = 30, Minutes = 255, Field = "HatAccessory", HidesHair = true },
			{ Id = 6444709771, Slot = "Mask", Name = "White plague mask", Price = 2600, Level = 30, Minutes = 255, Field = "FaceAccessory", HidesHair = true, Hood = true },
			{ Id = 6444705195, Slot = "Mask", Name = "Black plague mask", Price = 2600, Level = 30, Minutes = 255, Field = "FaceAccessory", HidesHair = true, Hood = true },
			{ Id = 4143035055, Slot = "Mask", Name = "Old plague mask", Price = 2700, Level = 31, Minutes = 270, Field = "FaceAccessory", HidesHair = true, Hood = true },
		},
	},
	BagShop = { Name = "Pack Runners", Tier = "Low", Sells = { "Bag" }, Items = {} },
}


Outfits.CodeItems = {
	{ Id = 135390841452241, Slot = "Neck", Name = "Crimson fur collar", Price = 0, Exclusive = true },
}


local byId = {}
for _, item in Outfits.CodeItems do
	item.Field = Outfits.Slots[item.Slot]
	byId[item.Id] = item
end
for key, store in Outfits.Stores do
	for _, item in store.Items do
		item.Store = key
		item.Field = item.Field or Outfits.Slots[item.Slot]
		byId[item.Id] = item
	end
end

for _, store in Outfits.Stores do
	if store.Sells then
		for _, other in Outfits.Stores do
			for _, item in if other.Sells or other.Own then {} else other.Items do
				if table.find(store.Sells, item.Slot) then table.insert(store.Items, item) end
			end
		end
		table.sort(store.Items, function(a, b) return a.Price < b.Price end)
	end
end


function Outfits.StoreSells(key: string, item): boolean
	local store = Outfits.Stores[key]
	if not store or not item.Store then return false end
	if item.Store == key then return true end
	return store.Sells ~= nil and not Outfits.Stores[item.Store].Own and table.find(store.Sells, item.Slot) ~= nil
end


local SWAPPED = {
	[2867144926] = 6365062265,
	[4928403673] = 398633584,
	[17785091249] = 12329679668,
	[14501060652] = 132808046037949,
	[1101] = 112712185188401, [1102] = 90243735039431, [1111] = 17540773732, [1112] = 17652885791,
	[1121] = 14548334749, [1122] = 101780259366719, [1131] = 7335975590, [1132] = 16550850119,
	[1141] = 139695455477560, [1142] = 115917081734740, [1143] = 12559212481, [1144] = 11710217060, [1145] = 17668440189,
	[13338380430] = 98516514443491,
	[18714957721] = 125852599049025,
}


function Outfits.SwapOld(data)
	local looks = { data.Appearance or {} }
	for _, look in data.SavedOutfits or {} do table.insert(looks, look) end
	for _, look in looks do
		for slot in Outfits.Slots do look[slot] = SWAPPED[look[slot]] or look[slot] end
	end
	for old, new in SWAPPED do
		local was, now = tostring(old), tostring(new)
		if not data.OwnedItems[now] and data.MaskTime[was] then data.MaskTime[now] = data.MaskTime[was] end
		if data.OwnedItems[was] then data.OwnedItems[now] = true end
		data.OwnedItems[was], data.MaskTime[was] = nil, nil
	end
end

function Outfits.Get(id: any)
	return if type(id) == "number" then byId[id] else nil
end


function Outfits.WearableItems(appearance): { any }
	local items = {}
	for _, slot in Outfits.WearableSlots do
		local item = Outfits.Get(appearance[slot])
		if item and item.Slot == slot and item.Wearable then table.insert(items, item) end
	end
	return items
end


function Outfits.SlotName(key: string, slot: string): string
	local store = Outfits.Stores[key]
	return store and store.Names and store.Names[slot] or Outfits.SlotNames[slot]
end


function Outfits.InSuit(appearance): boolean
	local item = Outfits.Get(appearance.Bag)
	return item ~= nil and item.Slot == "Bag" and item.Suit == true
end


function Outfits.HidesHair(appearance): boolean
	if Outfits.InSuit(appearance) then return true end
	for _, slot in Outfits.AccessorySlots do
		local item = Outfits.Get(appearance[slot])
		if item and item.Slot == slot and item.HidesHair then return true end
	end
	return false
end


function Outfits.Hooded(appearance): boolean
	local item = Outfits.Get(appearance.Mask)
	return item ~= nil and item.Slot == "Mask" and item.Hood == true
end

local EYES_FREE = { [7390473176] = true, [6976577780] = true }

function Outfits.HidesFace(appearance): boolean
	local item = Outfits.Get(appearance.Mask)
	return item ~= nil and item.Slot == "Mask" and not item.ShowsFace
end


function Outfits.EyesFree(appearance): boolean
	local item = Outfits.Get(appearance.Mask)
	return item == nil or item.Slot ~= "Mask" or item.Half == true or EYES_FREE[item.Id] == true
end





local SHOE_MOST = 0.05
local shoePrices: { number }? = nil
function Outfits.ShoeBoost(id: any): number
	local item = Outfits.Get(id)
	if not item or item.Slot ~= "Shoes" then return 0 end
	if not shoePrices then
		local list = {}
		for _, store in Outfits.Stores do
			for _, sold in store.Items do
				if sold.Slot == "Shoes" and not table.find(list, sold.Price) then table.insert(list, sold.Price) end
			end
		end
		table.sort(list)
		shoePrices = list
	end
	local prices = shoePrices :: { number }
	return math.round((table.find(prices, item.Price) or 0) / #prices * SHOE_MOST * 1000) / 1000
end

function Outfits.MaskLife(item): number
	return item.Minutes * 60
end


function Outfits.TimeText(seconds: number): string
	if seconds < 60 then return math.max(1, math.ceil(seconds)) .. "s" end
	local minutes = math.max(1, math.ceil(seconds / 60))
	local hours, rest = minutes // 60, minutes % 60
	return if hours == 0 then rest .. "m" elseif rest == 0 then hours .. "h" else hours .. "h " .. rest .. "m"
end


function Outfits.Clashes(appearance, slot: string, id: number): string?
	local other = if slot == "Hat" then "Mask" elseif slot == "Mask" then "Hat" else nil
	if not other or id == 0 or (appearance[other] or 0) == 0 then return nil end
	local mask = Outfits.Get(if slot == "Mask" then id else appearance.Mask)
	return if mask and (mask.Field == "HatAccessory" or mask.HidesHair) then other else nil
end



function Outfits.MaskStays(appearance, slot: string, id: number): boolean
	local mask = Outfits.Get(appearance.Mask)
	if not mask or mask.Slot ~= "Mask" or slot == "Mask" then return false end
	return Outfits.Clashes(appearance, slot, id) == "Mask"
end



function Outfits.GrillFace(appearance): string?
	local item = Outfits.Get(appearance.Grill)
	return if item and item.Slot == "Grill" then item.Face else nil
end

local UNDER_SUIT = { Hat = true, Vest = true, Audio = true, Ear = true }
function Outfits.AccessoryFields(appearance): { [string]: string }
	local fields = {}
	local suit = Outfits.InSuit(appearance)
	local audio = Outfits.Get(appearance.Audio)
	for _, slot in Outfits.AccessorySlots do
		if slot == "Ear" and audio and audio.Slot == "Audio" then continue end
		if slot == "Glasses" and not Outfits.EyesFree(appearance) then continue end
		local item = Outfits.Get(appearance[slot])
		if item and item.Slot == slot and not (suit and UNDER_SUIT[slot]) then
			local list = fields[item.Field]
			fields[item.Field] = if list then list .. "," .. item.Id else tostring(item.Id)
		end
	end
	return fields
end

return Outfits
