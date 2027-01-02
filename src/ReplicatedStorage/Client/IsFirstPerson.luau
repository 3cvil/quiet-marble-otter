


local ZOOMED_IN = 1.5
local NEAR_HEAD = 12

return function(character: Model?): boolean
	local camera = workspace.CurrentCamera
	local head = character and character:FindFirstChild("Head")
	if not camera or not head then return false end
	local at = camera.CFrame.Position
	return (at - camera.Focus.Position).Magnitude < ZOOMED_IN and (at - head.Position).Magnitude < NEAR_HEAD
end
