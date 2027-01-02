--!strict





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local player = Players.LocalPlayer

return function(label: TextLabel): (text: string, colour: Color3?, seconds: number?) -> ()
	local words, turn = "", 0
	local function ShowBank()
		if words ~= "" then return end
		local bank = player:GetAttribute("BankBalance")
		label.Text = if type(bank) == "number" then "Bank " .. ShopCatalog.Format(bank) else ""
		label.TextColor3 = Color3.new(1, 1, 1)
	end
	player:GetAttributeChangedSignal("BankBalance"):Connect(ShowBank)
	ShowBank()
	local function Say(text: string, colour: Color3?, seconds: number?)
		turn += 1
		local mine = turn
		words = text
		if text == "" then
			ShowBank()
			return
		end
		label.Text = text
		if colour then label.TextColor3 = colour end
		if seconds then
			task.delay(seconds, function() if turn == mine then Say("") end end)
		end
	end
	return Say
end
