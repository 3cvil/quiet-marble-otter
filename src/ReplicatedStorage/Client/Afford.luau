--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local GREY = Color3.fromRGB(160, 160, 166)

local Afford = {}



function Afford.Funds(bankOnly: boolean?): number
	local player = Players.LocalPlayer
	local cash = if bankOnly then 0 else CarriedMoney.Of(player)
	return ShopCatalog.BankCovers(player:GetAttribute("BankBalance") or 0) + cash
end


function Afford.Can(price: number, bankOnly: boolean?): boolean
	if type(Players.LocalPlayer:GetAttribute("BankBalance")) ~= "number" then return true end
	return Afford.Funds(bankOnly) >= price
end

function Afford.Show(button: TextButton, ready: boolean)
	local theme = UIStyle.Current()
	UIStyle.Dress(button, if ready then theme.Button else theme.Small)
	button.TextColor3 = if ready then theme.Button.TextColor else GREY
end

return Afford
