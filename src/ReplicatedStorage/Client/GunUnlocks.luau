


local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))
local GamepassIDs = require(ReplicatedStorage:WaitForChild("GamepassIDs"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Products = require(ReplicatedStorage:WaitForChild("DeveloperProductIDs")).Guns
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local GunUnlocks = {}

local ROBUX = "\u{E002}"
local player = Players.LocalPlayer
local passes: { [number]: boolean } = {}
local paid: { [string]: boolean } = {}
local changed: { () -> () } = {}

local function Tell()
	for _, told in changed do task.spawn(told) end
end
function GunUnlocks.Changed(told: () -> ()) table.insert(changed, told) end

function GunUnlocks.Product(key: string): number?
	local id = Products[key]
	return if id and id ~= 0 then id else nil
end

function GunUnlocks.ForSale(key: string?): boolean
	return key ~= nil and not Hell.On() and (GunUnlocks.Product(key) or GamepassIDs[key]) ~= nil
end


function GunUnlocks.Owns(key: string): boolean
	if ShopCatalog.Bought(player, key) then return true end
	local id = GamepassIDs[key]
	if not id then return false end
	if passes[id] == nil then
		local ok, owns = pcall(Fresh.OwnsPass, player, id)
		if not ok then return false end
		passes[id] = owns
	end
	return passes[id]
end

function GunUnlocks.Opens(key: string): boolean
	return ShopCatalog.OnPassTrial(player, key) or GunUnlocks.Owns(key)
end

function GunUnlocks.Paid(key: string): boolean return paid[key] == true end

function GunUnlocks.Word(key: string): string
	return if paid[key] then "Paid" elseif GunUnlocks.Product(key) then ROBUX .. " Unlock" else "Get gamepass"
end


local function Reached(key: string): boolean
	local part = string.match(key, "|(.+)$")
	if part then return ShopCatalog.PlayerLevel(player) >= GunMods.Level(part) end
	local item = ShopCatalog.ById(key)
	return item ~= nil and ShopCatalog.Unlocked(player, item)
end



function GunUnlocks.Buy(key: string): boolean
	local product, pass = GunUnlocks.Product(key), GamepassIDs[key]
	if pass then
		local ok, owns = pcall(Fresh.OwnsPass, player, pass)
		if not ok then return false end
		if owns then
			passes[pass] = true
			Tell()
			return true
		end
	end
	if paid[key] or player:GetAttribute("RobuxGuns") == nil or ShopCatalog.Bought(player, key) or Reached(key) then return false end
	if product then Fresh.BuyProduct(player, product) else Fresh.BuyPass(player, pass) end
	return true
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
	if userId ~= player.UserId or not bought then return end
	for key, id in Products do
		if id == productId and not ShopCatalog.Bought(player, key) then
			paid[key] = true
			Tell()
		end
	end
end)
player:GetAttributeChangedSignal("RobuxGuns"):Connect(function()
	for key in paid do
		if ShopCatalog.Bought(player, key) then paid[key] = nil end
	end
	Tell()
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who: Player, id: number, bought: boolean)
	if who ~= player or not bought then return end
	passes[id] = true
	Tell()
end)
Fresh.PassesChanged(function()
	table.clear(passes)
	Tell()
end)

return GunUnlocks
