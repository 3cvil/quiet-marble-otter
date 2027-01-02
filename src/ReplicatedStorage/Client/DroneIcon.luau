--!strict


local DroneIcon = {}

local INK, LIME, WHITE = Color3.fromRGB(22, 26, 18), Color3.fromRGB(184, 224, 62), Color3.new(1, 1, 1)
local MIDDLE = Vector2.new(0.5, 0.5)
local ACROSS = 46


function DroneIcon.Draw(holder: GuiObject, size: number)
	local scale = size / ACROSS
	local function Bit(wide: number, high: number, x: number, y: number, round: number, colour: Color3): Frame
		local bit, corner = Instance.new("Frame"), Instance.new("UICorner")
		bit.AnchorPoint, bit.BorderSizePixel, bit.BackgroundColor3 = MIDDLE, 0, colour
		bit.Position, bit.Size = UDim2.fromScale(0.5 + x / ACROSS, 0.5 + y / ACROSS), UDim2.fromScale(wide / ACROSS, high / ACROSS)
		bit.ZIndex = holder.ZIndex
		corner.CornerRadius = UDim.new(round, 0)
		corner.Parent = bit
		bit.Parent = holder
		return bit
	end
	for _, turn in { 45, -45 } do Bit(27, math.max(3, 2 / scale), 0, 0, 0.5, INK).Rotation = turn end
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			local rotor, rim = Bit(11, 11, x * 9.5, y * 9.5, 0.5, WHITE), Instance.new("UIStroke")
			rim.Color, rim.Thickness = INK, math.max(1.2, 2 * scale)
			rim.Parent = rotor
			if scale > 0.8 then Bit(3, 3, x * 9.5, y * 9.5, 0.5, INK) end
		end
	end
	Bit(10, 14, 0, 0, 0.4, INK)
	Bit(4, 4, 0, -3.5, 0.5, LIME)
end

return DroneIcon
