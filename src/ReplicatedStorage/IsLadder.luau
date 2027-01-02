

return function(part: BasePart): boolean
	if part:IsA("TrussPart") then return true end
	if not part.Anchored then return false end
	local at: Instance? = part
	for _ = 1, 3 do
		if not at or at == workspace then return false end
		if at:IsA("Tool") or at:FindFirstChildOfClass("Humanoid") then return false end
		if at.Name:lower():find("ladder", 1, true) then return true end
		at = at.Parent
	end
	return false
end
