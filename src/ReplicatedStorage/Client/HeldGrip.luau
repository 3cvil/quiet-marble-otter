--!strict



return function(arm: Instance): JointInstance?
	local held: JointInstance? = nil
	for _, child in arm:GetChildren() do
		if child.Name ~= "RightGrip" or not child:IsA("JointInstance") then continue end
		local part = child.Part1
		if part and part:IsDescendantOf(workspace) then
			held = child
		elseif part then
			child:Destroy()
		end
	end
	return held
end
