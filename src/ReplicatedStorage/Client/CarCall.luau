--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarCall = {}

local LEAST, MOST = 50, 600
local NEAR, FAR = 150, 2200


function CarCall.Price(away: number): number
	if not (away >= 0 and away < FAR) then return MOST end
	return LEAST + math.round((MOST - LEAST) * math.max(away - NEAR, 0) / (FAR - NEAR) / 10) * 10
end


function CarCall.From(spot: Vector3): number
	local dealer = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarAnywhere"):GetAttribute("Dealer")
	if typeof(dealer) ~= "Vector3" then return MOST end
	return CarCall.Price(((spot - dealer) * Vector3.new(1, 0, 1)).Magnitude)
end


function CarCall.Mine(player: Player): number?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then CarCall.From(root.Position) else nil
end

return CarCall
