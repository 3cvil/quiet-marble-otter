--!strict


local CollectionService = game:GetService("CollectionService")


return function(spot: Vector3): boolean
	for _, clerk in CollectionService:GetTagged("Shut") do
		local root = clerk:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - spot).Magnitude < 3 then return true end
	end
	return false
end
