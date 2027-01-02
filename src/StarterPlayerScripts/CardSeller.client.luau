

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapMarkers = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapMarkers"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local markers = ReplicatedStorage:WaitForChild("MapData"):WaitForChild("Markers")
local SetWaypoint = script.Parent:WaitForChild("MapClient"):WaitForChild("SetWaypoint", math.huge)

local NEAR = 10
local mark: Configuration? = nil
local spot: Vector2? = nil
local circle: Instance? = nil

local function Routed(): boolean
	for _, way in MapMarkers.List() do
		if way.Way and not way.Own then return spot ~= nil and (Vector2.new(way.X, way.Z) - spot).Magnitude < 1 end
	end
	return false
end

ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CardSeller").OnClientEvent:Connect(function(at: Vector2?)
	if mark then mark:Destroy() end
	mark = nil
	circle = circle or markers:FindFirstChild("CardSellerCircle")
	if circle then circle.Parent = if at then nil else markers end
	if not at then
		if Routed() then SetWaypoint:Fire(nil, nil, true) end
		spot = nil
		Notify.Show("Card Seller", "Moved on")
		return
	end
	local new = Instance.new("Configuration")
	new.Name = "CardSeller"
	new:SetAttribute("Kind", "CardSeller")
	new:SetAttribute("Label", "Card Seller")
	new:SetAttribute("X", at.X)
	new:SetAttribute("Z", at.Y)
	new.Parent = markers
	mark, spot = new, at
	if not MapMarkers.Job then SetWaypoint:Fire(at, NEAR, true) end
end)
