

local CollectionService = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local TruckBack = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("TruckBack"))

local LOOK_EVERY = 0.15
local there = false

local function Update(prompt: Instance)
	if prompt:IsA("ProximityPrompt") then
		prompt.Enabled = there and prompt:GetAttribute("Open") == true and not player:GetAttribute("CarryingCrate")
	end
end
local function UpdateAll()
	for _, prompt in CollectionService:GetTagged("TakeBox") do Update(prompt) end
end

local links: { [Instance]: RBXScriptConnection } = {}
local function Watch(prompt: Instance)
	if links[prompt] then links[prompt]:Disconnect() end
	links[prompt] = prompt:GetAttributeChangedSignal("Open"):Connect(function() Update(prompt) end)
	Update(prompt)
end
CollectionService:GetInstanceAddedSignal("TakeBox"):Connect(Watch)
CollectionService:GetInstanceRemovedSignal("TakeBox"):Connect(function(prompt)
	if links[prompt] then links[prompt]:Disconnect() end
	links[prompt] = nil
end)
for _, prompt in CollectionService:GetTagged("TakeBox") do Watch(prompt) end

player:GetAttributeChangedSignal("CarryingCrate"):Connect(UpdateAll)

task.spawn(function()
	while true do
		task.wait(LOOK_EVERY)
		local truck, root = workspace:FindFirstChild("DeliveryTruck"), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local now = truck ~= nil and root ~= nil and TruckBack(truck:GetPivot(), root.Position)
		if now ~= there then
			there = now
			UpdateAll()
		end
	end
end)
