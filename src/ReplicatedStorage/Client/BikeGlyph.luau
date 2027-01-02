
local BikeGlyph = {}

local WHITE = Color3.new(1, 1, 1)
local WHEELS = { Vector2.new(-0.29, 0.14), Vector2.new(0.29, 0.14) }
local RADIUS = 0.19
local BARS = {
	{ -0.29, 0.14, -0.12, -0.16 }, { -0.12, -0.16, 0.2, -0.16 }, { 0.29, 0.14, 0.16, -0.27 }, { -0.29, 0.14, 0.02, 0.14 },
	{ 0.02, 0.14, 0.2, -0.14 }, { 0.02, 0.14, -0.15, -0.24 }, { -0.22, -0.25, -0.07, -0.25 }, { 0.16, -0.28, 0.29, -0.28 },
}

function BikeGlyph.Draw(disc: GuiObject, size: number, z: number)
	local wide, thick = size * 0.8, math.max(1, size / 18)
	local holder = Instance.new("Frame")
	holder.Name, holder.BackgroundTransparency, holder.ZIndex = "Glyph", 1, z
	holder.AnchorPoint, holder.Position, holder.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(wide, wide)
	for _, at in WHEELS do
		local ring = Instance.new("Frame")
		ring.AnchorPoint, ring.BackgroundTransparency, ring.ZIndex = Vector2.new(0.5, 0.5), 1, z
		ring.Position, ring.Size = UDim2.fromScale(at.X + 0.5, at.Y + 0.5), UDim2.fromOffset(RADIUS * 2 * wide - thick, RADIUS * 2 * wide - thick)
		local corner, stroke = Instance.new("UICorner"), Instance.new("UIStroke")
		corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), ring
		stroke:SetAttribute("KeepColour", true)
		stroke.Color, stroke.Thickness, stroke.Parent = WHITE, thick, ring
		ring.Parent = holder
	end
	for _, b in BARS do
		local from, to = Vector2.new(b[1], b[2]), Vector2.new(b[3], b[4])
		local middle, way = (from + to) / 2, to - from
		local bar = Instance.new("Frame")
		bar.AnchorPoint, bar.BorderSizePixel, bar.BackgroundColor3, bar.ZIndex = Vector2.new(0.5, 0.5), 0, WHITE, z
		bar.Position, bar.Size = UDim2.fromScale(middle.X + 0.5, middle.Y + 0.5), UDim2.fromOffset(way.Magnitude * wide + thick / 2, thick * 1.1)
		bar.Rotation = math.deg(math.atan2(way.Y, way.X))
		bar.Parent = holder
	end
	holder.Parent = disc
end

function BikeGlyph.Fade(holder: Instance, fade: number)
	for _, item in holder:GetDescendants() do
		if item:IsA("UIStroke") then item.Transparency = fade
		elseif item:IsA("Frame") and not item:FindFirstChildOfClass("UIStroke") then item.BackgroundTransparency = fade end
	end
end

return BikeGlyph
