--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local DroneIcon = require(Client:WaitForChild("DroneIcon"))
local MapGround = require(Client:WaitForChild("MapGround"))
local MapWorld = require(Client:WaitForChild("MapWorld"))
local Parcels = require(Client:WaitForChild("Parcels"))

local TrackMap = {}

local EDGE = Vector2.new(46, 44)
local NEAREST, FURTHEST = 1.1, 0.05
local ROOMY, SMALLEST = 180, 0.6
local EASE = 3
local DISC, HOUSE, WAY = 46, 32, 5
local PULSE = 1.4
local LIME, INK, WHITE = Color3.fromRGB(184, 224, 62), Color3.fromRGB(22, 26, 18), Color3.new(1, 1, 1)
local MIDDLE = Vector2.new(0.5, 0.5)

export type TrackMap = { Step: (parcel: Parcels.Parcel, dt: number?) -> () }


function TrackMap.new(App: any, holder: Frame): TrackMap
	local New, Corner = App.New, App.Corner
	local whole = UDim2.fromScale(1, 1)
	local world = MapWorld.Size


	local group = New("Frame", { Name = "City", BackgroundColor3 = MapWorld.Colors.Void, BorderSizePixel = 0, ClipsDescendants = true, Size = whole, Parent = holder })
	local ground, scale = MapGround.new(App, group)

	local over = New("Frame", { Name = "Over", BackgroundTransparency = 1, ClipsDescendants = true, Size = whole, Parent = holder })
	local function Line(colour: Color3, thick: number): any
		return New("Frame", { Name = "Way", AnchorPoint = MIDDLE, BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.fromOffset(0, thick), Parent = over }, { Corner(thick) })
	end
	local ways = { Line(INK, WAY + 4), Line(LIME, WAY) }
	local function Disc(name: string, size: number, colour: Color3, edge: Color3): any
		return New("Frame", { Name = name, AnchorPoint = MIDDLE, BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), Parent = over },
			{ Corner(size), New("UIStroke", { Color = edge, Thickness = 2 }) })
	end
	local ring = New("Frame", { Name = "Ring", AnchorPoint = MIDDLE, BackgroundTransparency = 1, Visible = false, Parent = over }, { Corner(100) })
	local rim = New("UIStroke", { Color = LIME, Thickness = 3, Parent = ring })
	local house = Disc("House", HOUSE, INK, LIME)
	local sign = App.Icon("House", 19, LIME, { Parent = house })
	local drone = Disc("DroneAt", DISC, WHITE, INK)
	DroneIcon.Draw(drone, DISC)
	local shrinks = { New("UIScale", { Parent = house }), New("UIScale", { Parent = drone }) }

	local middle, zoom = nil :: Vector2?, 1
	local function Step(parcel: Parcels.Parcel, dt: number?)
		local now, stage = workspace:GetServerTimeNow(), Parcels.Stage(parcel)
		local from, door = MapGround.On(parcel.F[1], parcel.F[2]), MapGround.On(parcel.D[1], parcel.D[2])
		local spot, home = Parcels.Drone(parcel)
		local at = if spot then MapGround.On(spot.X, spot.Y) else from


		local wide = ground.AbsoluteSize.X / world.X / scale.Scale
		local size = if wide > 0 then holder.AbsoluteSize / wide else Vector2.zero
		if size.X < 1 or size.Y < 1 then return end
		local small = math.clamp(size.Y / ROOMY, SMALLEST, 1)
		for _, shrink in shrinks do shrink.Scale = small end
		local edge = EDGE * small
		local ahead = if stage <= 2 then at else door
		local apart = Vector2.new(math.abs(ahead.X - door.X), math.abs(ahead.Y - door.Y))
		local to = math.clamp(math.min((size.X - 2 * edge.X) / math.max(apart.X, 1), (size.Y - 2 * edge.Y) / math.max(apart.Y, 1)), FURTHEST, NEAREST)
		local centre = (ahead + door) / 2
		local ease = if dt and middle then 1 - math.exp(-EASE * dt) else 1
		zoom += (to - zoom) * ease
		local mid = if middle then middle:Lerp(centre, ease) else centre
		middle = mid
		local function View(spot: Vector2): Vector2 return (spot - mid) * zoom + size / 2 end

		scale.Scale = zoom
		local corner = View(Vector2.zero)
		ground.Position = UDim2.fromOffset(corner.X, corner.Y)
		local a, b = View(at), View(door)
		local way = b - a
		for _, line in ways do
			line.Visible = stage <= 2
			line.Position, line.Size = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), UDim2.fromOffset(way.Magnitude, line.Size.Y.Offset)
			line.Rotation = math.deg(math.atan2(way.Y, way.X))
		end
		house.Position, drone.Position = UDim2.fromOffset(b.X, b.Y), UDim2.fromOffset(a.X, a.Y)
		local face = if home then from - door else door - from
		drone.Rotation = if face.Magnitude > 1 then math.deg(math.atan2(face.X, -face.Y)) else 0
		drone.Visible = spot ~= nil or not home
		App.SetIcon(sign, if stage >= 3 then "Gift" else "House")
		ring.Visible = stage >= 3
		if stage >= 3 then
			local beat = now % PULSE / PULSE
			local across = (HOUSE + 46 * beat) * small
			ring.Position, ring.Size, rim.Transparency = house.Position, UDim2.fromOffset(across, across), beat
		end
	end
	return { Step = Step }
end

return TrackMap
