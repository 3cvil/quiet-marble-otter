--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local DroneIcon = require(Client:WaitForChild("DroneIcon"))
local Parcels = require(Client:WaitForChild("Parcels"))

local ParcelTrack = {}

local BIG, MINI = 32, 24
local LIME, INK = Color3.fromRGB(184, 224, 62), Color3.fromRGB(22, 26, 18)
local LOGOS = "rbxassetid://139642153606386"


export type Mark = { Name: string, At: Vector2, Edge: boolean, Heading: number?, Big: GuiObject, Mini: GuiObject }

local function Disc(size: number, z: number, parent: Instance): Frame
	local disc = Instance.new("Frame")
	disc.Name, disc.AnchorPoint, disc.BackgroundColor3, disc.BorderSizePixel, disc.ZIndex = "Parcel", Vector2.new(0.5, 0.5), LIME, 0, z
	disc.Size = UDim2.fromOffset(size, size)
	local corner, edge = Instance.new("UICorner"), Instance.new("UIStroke")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	edge.Color, edge.Thickness = INK, 1.5
	edge.Parent = disc
	disc.Parent = parent
	return disc
end
local function Drone(size: number, z: number, parent: Instance): Frame
	local disc = Disc(size, z, parent)
	local turning = Instance.new("Frame")
	turning.Name, turning.BackgroundTransparency, turning.Size, turning.ZIndex = "Drone", 1, UDim2.fromScale(1, 1), z
	turning.Parent = disc
	DroneIcon.Draw(turning, size)
	return disc
end
local function Box(size: number, z: number, parent: Instance): Frame
	local disc = Disc(size, z, parent)
	local icon = Instance.new("ImageLabel")
	icon.Name, icon.BackgroundTransparency, icon.Image, icon.ImageColor3 = "Icon", 1, LOGOS, INK
	icon.ImageRectSize, icon.ImageRectOffset = Vector2.new(102, 102), Vector2.new(2, 2) * 102
	icon.AnchorPoint, icon.Position, icon.Size, icon.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.68, 0.68), z
	icon.Parent = disc
	return disc
end


function ParcelTrack.New(big: Instance, mini: Instance, toCanvas: (number, number) -> Vector2): () -> { Mark }
	local out: { [number]: Parcels.Parcel } = {}
	local marks: { [string]: Mark } = {}
	local list: { Mark } = {}

	local function Read()
		for _, parcel in Parcels.List() do out[parcel.Id] = parcel end
	end
	Parcels.Changed(Read)
	Read()

	local seen: { [string]: boolean } = {}
	local function Show(key: string, name: string, at: Vector2, edge: boolean, heading: number?)
		local mark = marks[key]
		if not mark then
			local make, z = if heading then Drone else Box, if heading then 1 else 0
			local made: Mark = { Name = name, At = at, Edge = edge, Heading = heading, Big = make(BIG, 147 + z, big), Mini = make(MINI, 46 + z, mini) }
			made.Mini.Visible = false
			marks[key], mark = made, made
		end
		mark.At, mark.Edge, mark.Heading = at, edge, heading
		seen[key] = true
		table.insert(list, mark)
	end

	return function(): { Mark }
		table.clear(list)
		if next(out) == nil and next(marks) == nil then return list end
		table.clear(seen)
		local now = workspace:GetServerTimeNow()
		for _, parcel in Parcels.List() do
			if now >= parcel.R then Show("Box" .. parcel.Id, "Your parcel", Vector2.new(parcel.D[1], parcel.D[2]), true, nil) end
		end
		for id, parcel in out do
			local at, home = Parcels.Drone(parcel)
			if at then
				local way = toCanvas(parcel.D[1], parcel.D[2]) - toCanvas(parcel.F[1], parcel.F[2])
				Show("Drone" .. id, "Your drone", at, not home, math.round(math.deg(math.atan2(way.X, -way.Y))) + (if home then 180 else 0))
			elseif home then
				out[id] = nil
			end
		end
		for key, mark in marks do
			if seen[key] then continue end
			mark.Big:Destroy()
			mark.Mini:Destroy()
			marks[key] = nil
		end
		return list
	end
end


function ParcelTrack.Turn(icon: GuiObject, mark: Mark, turn: number)
	local drone = icon:FindFirstChild("Drone") :: GuiObject?
	if drone and mark.Heading then drone.Rotation = math.round(mark.Heading + turn) end
end

return ParcelTrack
