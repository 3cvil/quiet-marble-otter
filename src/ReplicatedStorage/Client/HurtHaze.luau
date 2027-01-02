--!strict


local AssetService = game:GetService("AssetService")

local WIDE, HIGH = 256, 144
local CLEAR = 0.66
local DEEP = 0.5
local UNEVEN = 0.42
local DARK, BRIGHT = Color3.fromRGB(74, 3, 6), Color3.fromRGB(172, 12, 16)
local ROWS = 12

local HurtHaze = {}


function HurtHaze.At(x: number, y: number): number
	local out = (math.abs(x) ^ 3 + math.abs(y) ^ 3) ^ (1 / 3)

	local cloud = 0.6 * math.noise(x * 3.4, y * 1.9, 4.2) + 0.28 * math.noise(x * 8.1, y * 4.6, 9.7) + 0.12 * math.noise(x * 19, y * 10.7, 1.3)
	local share = math.clamp((out + cloud * UNEVEN - CLEAR) / DEEP, 0, 1)
	return share * share * (3 - 2 * share)
end


function HurtHaze.Fill(label: ImageLabel): boolean
	local made, image = pcall(function() return AssetService:CreateEditableImage({ Size = Vector2.new(WIDE, HIGH) }) end)
	if not made or not image then return false end
	local pixels = buffer.create(WIDE * HIGH * 4)
	for row = 0, HIGH - 1 do
		for column = 0, WIDE - 1 do
			local solid = HurtHaze.At((column + 0.5) / WIDE * 2 - 1, (row + 0.5) / HIGH * 2 - 1)
			local colour, at = BRIGHT:Lerp(DARK, solid), (row * WIDE + column) * 4
			buffer.writeu8(pixels, at, math.round(colour.R * 255))
			buffer.writeu8(pixels, at + 1, math.round(colour.G * 255))
			buffer.writeu8(pixels, at + 2, math.round(colour.B * 255))
			buffer.writeu8(pixels, at + 3, math.round(solid * 255))
		end
		if row % ROWS == ROWS - 1 then task.wait() end
	end
	image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
	label.ImageContent = Content.fromObject(image)
	return true
end

return HurtHaze
