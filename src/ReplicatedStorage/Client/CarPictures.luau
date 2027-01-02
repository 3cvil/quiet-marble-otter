


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local CarPreviewRF = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarPreview")

local bodies: { [string]: Model } = {}
local CarPictures = {}


function CarPictures.Get(carName: string): Model?
	if bodies[carName] then return bodies[carName]:Clone() end
	local ok, copyName = pcall(CarPreviewRF.InvokeServer, CarPreviewRF, carName)
	if not ok or type(copyName) ~= "string" then return nil end
	local sent = playerGui:WaitForChild(copyName, 5)
	if not sent then return nil end

	local deadline = os.clock() + 3
	while #sent:GetChildren() < (sent:GetAttribute("Parts") or 0) and os.clock() < deadline do task.wait() end
	local car = sent:Clone()

	for _, part in car:GetDescendants() do
		if part:IsA("BasePart") then part.Reflectance = 0 end
	end
	local box, size = car:GetBoundingBox()
	car.WorldPivot = box
	car:PivotTo(CFrame.identity)
	car:SetAttribute("Reach", size.Magnitude / 2)
	car:SetAttribute("Height", size.Y)
	bodies[carName] = car
	return car:Clone()
end

return CarPictures
