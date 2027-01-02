


local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local npcs = workspace:WaitForChild("NPCs")
local player = Players.LocalPlayer

local EVERY = 0.25
local REACH = 30

local buyers: { [string]: string } = {}
local function ReadBuyers()
	local ok, list = pcall(HttpService.JSONDecode, HttpService, ReplicatedStorage:GetAttribute("LootBuyers") or "{}")
	buyers = if ok then list else {}
end
ReadBuyers()
ReplicatedStorage:GetAttributeChangedSignal("LootBuyers"):Connect(ReadBuyers)


local function Takes(buyer: string, tool: Instance): boolean
	return buyers[tool.Name] == buyer and not tool:GetAttribute("AdminGiven")
end

local function Set(prompt: Instance?, text: string?)
	if not prompt or not prompt:IsA("ProximityPrompt") then return end
	if prompt.Enabled ~= (text ~= nil) then prompt.Enabled = text ~= nil end
	if text and prompt.ActionText ~= text then prompt.ActionText = text end
end

local function Near(body: BasePart): boolean
	local root = player.Character and player.Character.PrimaryPart
	return root ~= nil and (root.Position - body.Position).Magnitude < REACH and not player:GetAttribute("WindowOpen")
end


local function OnlyOne(prompt: Instance?, item: string, selling: boolean)
	if not prompt or not prompt:IsA("ProximityPrompt") then return end
	local owned = false
	for _, holder in { player:FindFirstChildOfClass("Backpack") or false, player.Character or false } do
		if holder and holder:FindFirstChild(item) then owned = true end
	end
	local want = not owned and not (selling and HudLayout.Device() == "Phone")
	if prompt.Enabled ~= want then prompt.Enabled = want end
end

local function Sellers(held: Tool?)
	local bag = player:FindFirstChildOfClass("Backpack")
	for _, npc in npcs:GetChildren() do
		local body = npc:FindFirstChild("HumanoidRootPart") or (npc:IsA("Model") and npc.PrimaryPart)
		local all = body and body:FindFirstChild("QuickSellAll")
		if not all then continue end
		local count, takes = 0, false
		if Near(body) then
			takes = held ~= nil and Takes(npc.Name, held)
			count = if takes then 1 else 0
			for _, tool in if bag then bag:GetChildren() else {} do
				if Takes(npc.Name, tool) then count += 1 end
			end
		end
		Set(all, if count > 0 then ("Sell all (%d)"):format(count) else nil)
		OnlyOne(body:FindFirstChild("BuyFinder"), "Electrical Box Tracker", count > 0)
		OnlyOne(body:FindFirstChild("BuyScanner"), "Amaz1 Scanner", count > 0)
		Set(body:FindFirstChild("QuickSellItem"), if takes and count > 1 then "Sell " .. (held :: Tool).Name else nil)
	end
end

local function Stores(held: Tool?)
	for _, prompt in game:GetService("CollectionService"):GetTagged("QuickAmmo") do
		local body = prompt.Parent
		local product = if held and held:FindFirstChild("Ammo") and body and body:IsA("BasePart") and Near(body) then ShopCatalog.AmmoProduct(AmmoTypes.Of(held)) else nil
		Set(prompt, if product and not AmmoTypes.Infinite(held :: Tool) then ("%d %s (%s)"):format(product.Rounds, product.Name:lower(), ShopCatalog.Cost(ShopCatalog.AmmoCost(product, product.Rounds, player))) else nil)
	end
end


local atms = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("ATMs")
local function Cards()
	local character, bag = player.Character, player:FindFirstChildOfClass("Backpack")
	local carried = character ~= nil and not character:GetAttribute("CardAt") and not character:GetAttribute("HackAt")
		and (character:FindFirstChild("Loaded Card") or bag and bag:FindFirstChild("Loaded Card")) ~= nil
	for _, atm in atms:GetChildren() do
		local body = atm:IsA("Model") and atm.PrimaryPart
		local prompt = body and body:FindFirstChild("Card")
		if not prompt or not prompt:IsA("ProximityPrompt") then continue end
		local status = atm:GetAttribute("Status")
		local want = carried and (status == nil or status == "Ready") and Near(body)
		if want then
			local below = 60
			for _, name in { "Chain", "Unhook" } do
				local truck = body:FindFirstChild(name)
				if truck and truck:IsA("ProximityPrompt") and truck.Enabled then below = 120 end
			end
			prompt.UIOffset = Vector2.new(0, below)
		end
		if prompt.Enabled ~= want then prompt.Enabled = want end
	end
end

while true do
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	Sellers(held)
	Stores(held)
	Cards()
	task.wait(EVERY)
end
