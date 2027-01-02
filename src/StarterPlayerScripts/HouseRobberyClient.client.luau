
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local panel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ActivityPanel")).New("House")
local player = Players.LocalPlayer

local WHITE, RED = Color3.new(1, 1, 1), Color3.fromRGB(226, 92, 82)
local HURRY = 10

local function ShowBag()
	local bag, things = player:GetAttribute("HouseBag") or 0, player:GetAttribute("HouseThings") or 0
	local has = {}
	if things > 0 then table.insert(has, things .. (if things == 1 then " thing to sell" else " things to sell")) end
	if bag > 0 then table.insert(has, CarriedMoney.Say(bag)) end
	panel.Bottom.Text = if #has > 0 then table.concat(has, ", ") else "Your bag is empty"
end
player:GetAttributeChangedSignal("HouseThings"):Connect(ShowBag)
player:GetAttributeChangedSignal("HouseBag"):Connect(ShowBag)

local running = false
local function Run()
	if running then return end
	running = true
	ShowBag()
	while player:GetAttribute("HouseUntil") do
		local left = math.max(0, math.ceil(player:GetAttribute("HouseUntil") - workspace:GetServerTimeNow()))
		panel.Top.Text = ("Time left %d:%02d"):format(left // 60, left % 60)
		panel.Top.TextColor3 = if left <= HURRY then RED else WHITE
		panel.Show(true)
		task.wait(0.2)
	end
	panel.Show(false)
	running = false
end
player:GetAttributeChangedSignal("HouseUntil"):Connect(Run)
Run()
