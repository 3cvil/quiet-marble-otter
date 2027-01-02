

local FreeLook = {}

local BACK_TIME = 0.04

FreeLook.Held = nil :: CFrame?

local turn = CFrame.identity


function FreeLook.View(camera: CFrame, dt: number): CFrame
	if FreeLook.Held then
		turn = camera.Rotation:Inverse() * FreeLook.Held
	elseif turn ~= CFrame.identity then
		turn = turn:Lerp(CFrame.identity, 1 - math.exp(-dt / BACK_TIME))
		local _, angle = turn:ToAxisAngle()
		if math.abs(angle) < 0.002 then turn = CFrame.identity end
	end
	return camera * turn
end

return FreeLook
