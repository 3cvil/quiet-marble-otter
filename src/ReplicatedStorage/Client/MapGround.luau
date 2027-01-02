--!strict

local MapWorld = require(script.Parent:WaitForChild("MapWorld"))

local MapGround = {}


function MapGround.new(App: any, parent: Instance): (Frame, UIScale)
	local world, photo = MapWorld.Size, MapWorld.Photo
	local ground = App.New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromOffset(world.X, world.Y), Parent = parent })
	local scale = App.New("UIScale", { Parent = ground })
	local shift = photo.Origin - MapWorld.Min
	for _, tile in photo.Tiles do
		App.New("ImageLabel", { Name = "Photo", BackgroundTransparency = 1, Image = tile[1], Size = UDim2.fromOffset(tile[4], tile[5]),
			ImageRectOffset = Vector2.new(tile[4], tile[5]), ImageRectSize = Vector2.new(-tile[4], -tile[5]),
			Position = UDim2.fromOffset(world.X - (shift.X + tile[2] + tile[4]), world.Y - (shift.Y + tile[3] + tile[5])), Parent = ground })
	end
	return ground, scale
end


function MapGround.On(x: number, z: number): Vector2
	return Vector2.new(MapWorld.Size.X - (x - MapWorld.Min.X), MapWorld.Size.Y - (z - MapWorld.Min.Y))
end

return MapGround
