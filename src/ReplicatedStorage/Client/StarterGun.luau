

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuideRing = require(script.Parent:WaitForChild("GuideRing"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local player = Players.LocalPlayer
local NAME = "Walther PPK"
local BUY, ROB = 4, 5

local StarterGun = {}


function StarterGun.Carried(): Tool?
	for _, container in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } do
		for _, tool in if container then container:GetChildren() else {} do
			if tool:IsA("Tool") and tool:HasTag("Gun") then return tool end
		end
	end
	return nil
end

function StarterGun.Price(): number
	local item = ShopCatalog.Get(NAME)
	return if item then Hell.Price(ShopCatalog.PriceFor(player, item)) else 0
end


function StarterGun.For(storeKey: string): ShopCatalog.Item?
	local step = player:GetAttribute("TutorialStep")
	local needed = storeKey == "Mo" and (step == BUY or step == ROB) and not player:GetAttribute("TutorialHidden") and not StarterGun.Carried()
	return if needed then ShopCatalog.Get(NAME) else nil
end


function StarterGun.Ring(buy: GuiObject, on: boolean)
	if on then
		GuideRing.Ring(buy)
	elseif GuideRing.On() == buy then
		GuideRing.Clear()
	end
end

return StarterGun
