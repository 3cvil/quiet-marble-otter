

local Stance = {}

Stance.DROP = 0.9
Stance.LEAN = math.rad(18)




Stance.FRONT = { Forward = math.rad(57), Out = math.rad(4) }
Stance.BACK = { Forward = math.rad(-12), Out = math.rad(6) }


function Stance.Root(scale: number): CFrame
	return CFrame.new(0, 0, -Stance.DROP * scale) * CFrame.Angles(Stance.LEAN, 0, 0)
end

return Stance
