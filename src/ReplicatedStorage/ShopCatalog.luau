





local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tools = ReplicatedStorage:WaitForChild("Tools")
local GunPriceFolder = ReplicatedStorage:WaitForChild("Prices"):WaitForChild("Weapons"):WaitForChild("Guns")
local GunPrices = require(GunPriceFolder:WaitForChild("Prices"))
local NotSold = require(GunPriceFolder:WaitForChild("NotSold"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local SaveIds = require(ReplicatedStorage:WaitForChild("SaveIds"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))

local ShopCatalog = {}

ShopCatalog.Stores = {
	Mo = { Name = "Mo's Guns & Ammo", Categories = { "Pistols", "SMGs", "Melee", "Medical", "Ammo" }, BuysBack = true, Legal = true },
	Hollis = { Name = "Hollis Hunting & Rifle", Categories = { "Rifles", "Shotguns", "Medical", "Ammo" }, BuysBack = true, Legal = true },
	Jeoffrey = { Name = "Jeoffrey's Surplus", Categories = { "Heavy Guns", "Explosives", "Gear", "Ammo" } },
}

ShopCatalog.Categories = { "Pistols", "SMGs", "Shotguns", "Rifles", "Melee", "Medical", "Ammo" }
local BLACK_MARKET_MAG = 0.03
local RIFLES = { AKMS = true, ["AK-74U"] = true, ["AR-15"] = true, ["M1 Garand"] = true, ["Remington 700"] = true, Draco = true, ["BFG-50"] = true, ["Ruger 10/22"] = true, ["Winchester 94"] = true }
local MIN_MAG_PRICE = 7

export type Item = {
	Name: string,
	Id: string,
	Base: string,
	Variant: string,
	Category: string,
	Price: number,
	Kind: string,
	Pass: boolean,
	Unlock: string?,
	BlackMarket: boolean,
	Tool: Tool,
	Level: number,
}


function ShopCatalog.LevelFromXP(xp: number): number
	return math.floor(-0.5 + math.sqrt(0.25 + 2 * xp * 0.001))
end

function ShopCatalog.LevelReward(level: number): number
	return 250 * level + (if level <= 10 then 500 else 0)
end
function ShopCatalog.PlayerLevel(player: Player): number
	return ShopCatalog.LevelFromXP(player:GetAttribute("XP") or 0)
end

function ShopCatalog.ShownLevel(player: Player): number
	return ShownAs.Level(player) or ShopCatalog.PlayerLevel(player)
end

function ShopCatalog.WithLevel(player: Player, name: string): string
	return ("%s [%d]"):format(name, ShopCatalog.ShownLevel(player))
end


function ShopCatalog.FaceName(player: Player): string
	local character = player.Character
	return character and character:GetAttribute("Masked") or ShownAs.Name(player)
end






local UNLOCK_LEVELS = {

	["Walther PPK"] = 0, ["Beretta M9A3"] = 3, M1911 = 6, ["Glock 19"] = 9, ["CZ-75"] = 12, ["USP Compact"] = 15,
	P320 = 18, ["FN 5-7"] = 22, ["Glock 17"] = 26, ["Desert Eagle"] = 32, ["S&W 500"] = 40, ["Micro Uzi"] = 38, ["Glock 19 Switch"] = GunMods.Level("Switch"),

	["Double Barrel"] = 5, ["Sawed-Off 870"] = 20, ["Mini Uzi"] = 30, Shockwave = 34, MP5K = 40, ["Skorpion EVO"] = 44, MP7 = 50,
	["Benelli M4"] = 52, P90 = 56,

	["Ruger 10/22"] = 2, ["Winchester 94"] = 24, Draco = 26, ["AR-15"] = 30, ["M1 Garand"] = 34, ["AK-74U"] = 38, AKMS = 42, ["Remington 700"] = 46, ["BFG-50"] = 60,

	["Flare Gun"] = 10, M249 = 75, M4A1 = 80, Minigun = 85, Flashbang = 10, ["Frag Grenade"] = 25, Molotov = 28, ["Hacking Device"] = 0, ["Dye Pack Jammer"] = 0, ["Heavy Armour"] = 35, ["Night Vision Goggles"] = 30,
	Bandage = 0,
}
local JEOFFREY_MIN_LEVEL = 10
local function UnlockLevel(base: string, basePrice: number, blackMarket: boolean, kind: string): number
	if UNLOCK_LEVELS[base] then return UNLOCK_LEVELS[base] end
	if kind == "Melee" then return 0 end
	local level = math.clamp(math.floor(basePrice / (if kind == "Gun" then 2500 else 600)), 0, 85)
	if blackMarket then level = math.max(level, JEOFFREY_MIN_LEVEL) end
	return level
end

local GamepassIDs = require(ReplicatedStorage:WaitForChild("GamepassIDs"))
local items: { [string]: Item } = {}
local byId: { [string]: Item } = {}
local worth: { [string]: number } = {}

local function GunCategory(tool: Tool, base: string): string
	if tool:GetAttribute("BlackMarket") then return "Heavy Guns" end
	if RIFLES[base] then return "Rifles" end
	if tool:GetAttribute("Category") == "Shotgun" then return "Shotguns" end
	if tool:GetAttribute("Hold") == "Rifle" then return "SMGs" end
	return "Pistols"
end

for _, tool in Tools:WaitForChild("Weapons"):GetChildren() do
	local id = SaveIds.Of(tool)
	local price = if NotSold[id] or NotSold[tool.Name] then nil else GunPrices[id] or GunPrices[tool.Name]
	worth[tool.Name] = GunPrices[id]
	if tool:IsA("Tool") and price then
		local base, variant = tool.Name:match("^(.-) %- (.+)$")
		base, variant = base or tool.Name, variant or "Standard"
		local unlock = if string.find(id, "Drum Magazine", 1, true) then id else SaveIds.Base(tool)
		items[tool.Name] = {
			Name = tool.Name, Id = id, Base = base, Variant = variant, Category = GunCategory(tool, SaveIds.Base(tool)),
			Price = price, Kind = "Gun", Pass = GamepassIDs[unlock] ~= nil, Unlock = unlock,
			BlackMarket = tool:GetAttribute("BlackMarket") == true, Tool = tool,
		}
	end
end
for folderName, kind in { Melee = "Melee", Medical = "Item", Throwables = "Throwable", Gear = "Item" } do
	local folder = Tools:FindFirstChild(folderName)
	for _, tool in if folder then folder:GetChildren() else {} do
		local price = tool:GetAttribute("Price")

		if tool:IsA("Tool") and price and not tool:GetAttribute("NotSold") then
			items[tool.Name] = {
				Name = tool.Name, Id = SaveIds.Of(tool), Base = tool.Name, Variant = "Standard",
				Category = if kind == "Throwable" then "Explosives" else folderName,
				Price = price, Kind = kind, Pass = false,
				BlackMarket = tool:GetAttribute("BlackMarket") == true, Tool = tool,
			}
		end
	end
end


do
	local cheapest = {}
	for _, item in items do
		if not cheapest[item.Base] or item.Price < cheapest[item.Base] then cheapest[item.Base] = item.Price end
	end
	for _, item in items do
		item.Level = UnlockLevel(SaveIds.Base(item.Tool), cheapest[item.Base], item.BlackMarket, item.Kind)
		if string.find(item.Id, "Drum Magazine", 1, true) then item.Level = math.max(item.Level, GunMods.Level("DrumMag")) end
		byId[item.Id] = item
	end
end


function ShopCatalog.OnPassTrial(player: Player, passName: string): boolean
	return player:GetAttribute("PassTrial") == passName and (player:GetAttribute("PassTrialEnds") or 0) > os.time()
end


function ShopCatalog.Boosted(player: Player, kind: string): boolean
	return (player:GetAttribute("Boost" .. kind) or 0) > os.time()
end



local EARLY_XP = { { 5, 5 }, { 10, 4 }, { 15, 3 }, { 20, 1.5 } }
function ShopCatalog.XPTimes(player: Player): number
	local level, times = ShopCatalog.PlayerLevel(player), 1
	for _, step in EARLY_XP do
		if level < step[1] then times = step[2] break end
	end
	return times * if ShopCatalog.Boosted(player, "DoubleXP") then 2 else 1
end


function ShopCatalog.Unlocked(player: Player, item: Item): boolean
	return ShopCatalog.PlayerLevel(player) >= item.Level
end



local LESSON_GUN, LESSON_PRICE, LESSON_LAST = "Walther PPK", 1000, 5
function ShopCatalog.PriceFor(player: Player, item: Item): number
	local step = player:GetAttribute("TutorialStep") or 0
	if item.Id ~= LESSON_GUN or not (step >= 1 and step <= LESSON_LAST) or player:GetAttribute("TutorialReplay") or player:GetAttribute("TutorialHidden") then return item.Price end
	for _, container in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } do
		for _, tool in if container then container:GetChildren() else {} do
			if tool:IsA("Tool") and tool:HasTag("Gun") then return item.Price end
		end
	end
	return math.min(item.Price, LESSON_PRICE)
end


function ShopCatalog.UnlockedAt(level: number): { string }
	local names, seen = {}, {}
	for _, item in items do
		local name = if string.find(item.Id, "Drum Magazine", 1, true) then "Drum magazines" else item.Base
		if item.Level == level and not seen[name] then
			seen[name] = true
			table.insert(names, name)
		end
	end
	table.sort(names)
	for _, product in ShopCatalog.Ammo do
		if ShopCatalog.AmmoLevel(product) == level and level > 0 and not seen[product.Name] then
			seen[product.Name] = true
			table.insert(names, product.Name)
		end
	end
	return names
end



export type AmmoProduct = { Id: string, Kind: string, Name: string, Rounds: number, Price: number, Stores: { [string]: boolean } }
ShopCatalog.Ammo = {
	{ Id = "Pistol", Kind = "Pistol", Name = "Pistol rounds", Rounds = 30, Price = 60, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
	{ Id = "Rifle", Kind = "Rifle", Name = "Rifle rounds", Rounds = 30, Price = 150, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
	{ Id = "Shells", Kind = "Shells", Name = "Shotgun shells", Rounds = 10, Price = 80, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
	{ Id = "RifleBelt", Kind = "Rifle", Name = "Rifle belt", Rounds = 150, Price = 650, Stores = { Jeoffrey = true } },

	{ Id = "PistolSUB", Kind = "Pistol/SUB", Name = "Subsonic pistol rounds", Rounds = 30, Price = 120, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
	{ Id = "RifleSUB", Kind = "Rifle/SUB", Name = "Subsonic rifle rounds", Rounds = 30, Price = 300, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
	{ Id = "PistolHP", Kind = "Pistol/HP", Name = "Hollow point pistol rounds", Rounds = 30, Price = 180, Stores = { Mo = true, Hollis = true } },
	{ Id = "PistolAP", Kind = "Pistol/AP", Name = "Armour-piercing pistol rounds", Rounds = 30, Price = 240, Stores = { Mo = true, Hollis = true } },
	{ Id = "RifleHP", Kind = "Rifle/HP", Name = "Hollow point rifle rounds", Rounds = 30, Price = 420, Stores = { Mo = true, Hollis = true } },
	{ Id = "RifleAP", Kind = "Rifle/AP", Name = "Armour-piercing rifle rounds", Rounds = 30, Price = 540, Stores = { Mo = true, Hollis = true } },
	{ Id = "PistolLT", Kind = "Pistol/LT", Name = "Low-tracer pistol rounds", Rounds = 30, Price = 300, Stores = { Jeoffrey = true } },
	{ Id = "RifleLT", Kind = "Rifle/LT", Name = "Low-tracer rifle rounds", Rounds = 30, Price = 700, Stores = { Jeoffrey = true } },
	{ Id = "RifleINC", Kind = "Rifle/INC", Name = "Incendiary rifle rounds", Rounds = 30, Price = 1800, Stores = { Jeoffrey = true } },
	{ Id = "ShellsINC", Kind = "Shells/INC", Name = "Incendiary shells", Rounds = 10, Price = 1200, Stores = { Jeoffrey = true } },
	{ Id = "RifleEXP", Kind = "Rifle/EXP", Name = "Explosive rifle rounds", Rounds = 20, Price = 3500, Stores = { Jeoffrey = true } },
	{ Id = "ShellsEXP", Kind = "Shells/EXP", Name = "Explosive shells", Rounds = 10, Price = 2800, Stores = { Jeoffrey = true } },
	{ Id = "Flares", Kind = "Flare", Name = "Flare", Rounds = 1, Price = 400, Stores = { Jeoffrey = true } },
} :: { AmmoProduct }


ShopCatalog.AmmoLevels = { [""] = 0, SUB = 15, HP = 25, AP = 40, LT = 50, INC = 65, EXP = 80 }
ShopCatalog.MAX_AMMO_BUY = 1000

ShopCatalog.AMMO_BULK = { { Boxes = 30, Off = 0.2 }, { Boxes = 20, Off = 0.15 }, { Boxes = 10, Off = 0.1 }, { Boxes = 5, Off = 0.05 } }
ShopCatalog.VIP_AMMO_OFF = 0.1
function ShopCatalog.AmmoLevel(product: AmmoProduct): number
	local variant = string.match(product.Kind, "/(%u+)$") or ""
	return ShopCatalog.AmmoLevels[variant] or 0
end

function ShopCatalog.AmmoOff(product: AmmoProduct, rounds: number, player: Player?): number
	local pay = 1
	for _, tier in ShopCatalog.AMMO_BULK do
		if rounds >= tier.Boxes * product.Rounds then
			pay -= tier.Off
			break
		end
	end
	if player and player:GetAttribute("VIP") == true then pay *= 1 - ShopCatalog.VIP_AMMO_OFF end
	return 1 - pay
end
function ShopCatalog.AmmoCost(product: AmmoProduct, rounds: number, player: Player?): number
	return math.ceil(product.Price * rounds / product.Rounds * (1 - ShopCatalog.AmmoOff(product, rounds, player)) - 1e-6)
end
function ShopCatalog.AmmoProduct(id: string): AmmoProduct?
	for _, product in ShopCatalog.Ammo do if product.Id == id then return product end end
	return nil
end


function ShopCatalog.PartKey(tool: Instance, modId: string): string
	return SaveIds.Base(tool) .. "|" .. modId
end
function ShopCatalog.OwnsPart(player: Player, tool: Instance, modId: string): boolean
	local key = ShopCatalog.PartKey(tool, modId)
	for owned in string.gmatch(player:GetAttribute("OwnedParts") or "", "[^;]+") do
		if owned == key then return true end
	end
	return false
end


function ShopCatalog.Bought(player: Player, key: string): boolean
	return string.find(";" .. (player:GetAttribute("RobuxGuns") or "") .. ";", ";" .. key .. ";", 1, true) ~= nil
end

function ShopCatalog.UnlockPrice(key: string): number
	local gun, part = string.match(key, "^(.-)|(.+)$")
	local price = byId[gun or key].Price
	return if part then GunMods.Price(price, part) else price
end


function ShopCatalog.ById(id: string): Item?
	return byId[id]
end

function ShopCatalog.Get(name: string): Item?
	return items[name] or byId[name]
end

function ShopCatalog.Sells(storeKey: string, item: Item): boolean
	local store = ShopCatalog.Stores[storeKey]
	if item.BlackMarket and storeKey ~= "Jeoffrey" then return false end
	return store ~= nil and table.find(store.Categories, item.Category) ~= nil
end


function ShopCatalog.List(category: string): { { Base: string, Variants: { Item } } }
	local byBase = {}
	for _, item in items do
		if item.Category == category then
			byBase[item.Base] = byBase[item.Base] or {}
			table.insert(byBase[item.Base], item)
		end
	end
	local list = {}
	for base, variants in byBase do
		table.sort(variants, function(a, b) return a.Price < b.Price end)
		table.insert(list, { Base = base, Variants = variants })
	end
	table.sort(list, function(a, b) return a.Variants[1].Price < b.Variants[1].Price end)
	return list
end

function ShopCatalog.MagSize(tool: Tool): number?
	local settings = GunMods.For(tool)
	return settings and settings.MagSize
end



function ShopCatalog.MagPrice(gunName: string, tool: Tool?): number?
	local item = items[gunName]
	if not item then
		local magSize = tool and ShopCatalog.MagSize(tool)
		return if magSize then math.max(magSize * 3, MIN_MAG_PRICE) else nil
	end
	local magSize = ShopCatalog.MagSize(item.Tool)
	if not magSize then return nil end
	if item.BlackMarket then return math.round(item.Price * BLACK_MARKET_MAG) end
	return math.max(math.round(magSize * item.Price / 2000), MIN_MAG_PRICE)
end

function ShopCatalog.Format(amount: number): string
	local text = tostring(math.floor(amount))
	local k
	repeat text, k = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. text
end



function ShopCatalog.Cost(price: number): string
	return ShopCatalog.Format(Hell.Price(price))
end


function ShopCatalog.Worth(name: string): number?
	local item = ShopCatalog.Get(name)
	return if item then item.Price else worth[name] or GunPrices[name]
end


ShopCatalog.BANK_FEE = 6
function ShopCatalog.BankFee(amount: number): number
	return math.ceil(amount * ShopCatalog.BANK_FEE / 100)
end

function ShopCatalog.BankCovers(balance: number): number
	return math.floor(balance * 100 / (100 + ShopCatalog.BANK_FEE))
end


ShopCatalog.SELL_BACK = 0.4



function ShopCatalog.SellPrice(storeKey: string, tool: Instance): number?
	if tool:GetAttribute("AdminGiven") then return nil end
	local item = ShopCatalog.Get(tool.Name)
	local store = ShopCatalog.Stores[storeKey]
	local paid = tool:GetAttribute("Paid")
	if not item or item.BlackMarket or not (store and store.BuysBack) or type(paid) ~= "number" or not (paid > 0) then return nil end
	return math.floor(paid * ShopCatalog.SELL_BACK)
end

return ShopCatalog
