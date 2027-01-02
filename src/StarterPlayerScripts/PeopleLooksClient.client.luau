

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")


local QUIET, AFTER = 2, 6
local player = Players.LocalPlayer

local MAKE = {
	Face = function(id) local d = Instance.new("Decal") d.Texture = id return d end,
	Shirt = function(id) local d = Instance.new("Shirt") d.ShirtTemplate = id return d end,
	Pants = function(id) local d = Instance.new("Pants") d.PantsTemplate = id return d end,
	Picture = function(id) local d = Instance.new("Decal") d.Texture = id return d end,
	Shape = function(id) local d = Instance.new("SpecialMesh") d.MeshId = id return d end,
}

local list = ReplicatedStorage:WaitForChild("PeopleLooks", 60)
if not list then return end

local asked: { [string]: boolean } = {}
local queue: { Instance } = {}
local busy = 0

local function Work()
	busy += 1
	while queue[1] do
		local thing = table.remove(queue, 1)
		pcall(function() ContentProvider:PreloadAsync({ thing }) end)
		thing:Destroy()
	end
	busy -= 1
end

local function Start()
	for _ = busy + 1, if player:GetAttribute("IntroDone") then AFTER else QUIET do task.spawn(Work) end
end

local function Read()
	for kind, ids in list.Value:gmatch("(%a+):([%d,]*)") do
		for id in ids:gmatch("%d+") do
			if MAKE[kind] and not asked[kind .. id] then
				asked[kind .. id] = true
				table.insert(queue, MAKE[kind]("rbxassetid://" .. id))
			end
		end
	end
	Start()
end

list:GetPropertyChangedSignal("Value"):Connect(Read)
player:GetAttributeChangedSignal("IntroDone"):Connect(Start)
Read()
