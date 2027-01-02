


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarCharacter = require(script.Parent:WaitForChild("CarCharacter"))
local CarHealth = require(script.Parent:WaitForChild("CarHealth"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local CarStatus = {}

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
CarStatus.Size = Vector2.new(26, 46)

local function Round(radius: number): Instance
	return UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, radius) })
end


local CAR = { Steering = { 3, 8, 20, 2 }, WheelFL = { 1, 4.5, 4, 9 }, WheelRL = { 1, 25.5, 4, 9 }, Body = { 6, 0, 14, 39 }, Engine = { 8.5, 3, 9, 8 } }
local BIKE = { Steering = { 5, 9, 16, 2 }, WheelFL = { 11, 0, 4, 12 }, WheelRL = { 11, 27, 4, 12 }, Body = { 9, 10, 8, 19 }, Engine = { 10, 15, 6, 7 } }


function CarStatus.Draw(props: { [string]: any }, scale: number): (Frame, (car: Instance) -> ())
	local New = UIStyle.Make
	local function At(x: number, y: number, w: number, h: number): (UDim2, UDim2)
		return UDim2.fromOffset(math.round(x * scale), math.round(y * scale)), UDim2.fromOffset(math.max(math.round(w * scale), 2), math.max(math.round(h * scale), 2))
	end
	props.Size, props.BackgroundTransparency = UDim2.fromOffset(CarStatus.Size.X * scale, CarStatus.Size.Y * scale), 1
	local frame = New("Frame", props)
	frame:SetAttribute("KeepColour", true)

	local function Piece(name: string, x: number, y: number, w: number, h: number, radius: number, z: number): Frame
		local position, size = At(x, y, w, h)
		local piece = New("Frame", { Name = name, BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = position, Size = size, ZIndex = z }, {
			Round(math.round(radius * scale)), New("UIStroke", { Color = BLACK, Thickness = 1, Transparency = 0.45 }) })
		piece:SetAttribute("KeepColour", true)
		piece.Parent = frame
		return piece
	end
	local axle = Piece("Steering", 3, 8, 20, 2, 1, 1)
	local wheels = { Piece("WheelFL", 1, 4.5, 4, 9, 1.5, 2), Piece("WheelFR", 21, 4.5, 4, 9, 1.5, 2), Piece("WheelRL", 1, 25.5, 4, 9, 1.5, 2), Piece("WheelRR", 21, 25.5, 4, 9, 1.5, 2) }
	local shell = Piece("Body", 6, 0, 14, 39, 4, 3)
	shell.BackgroundColor3, shell.BackgroundTransparency = Color3.fromRGB(24, 24, 27), 0.15
	local line = shell:FindFirstChildOfClass("UIStroke") :: UIStroke
	line.Thickness, line.Transparency = math.max(1.4 * scale, 1), 0
	local glass = Piece("Glass", 8.5, 14, 9, 4, 1, 4)
	glass.BackgroundTransparency = 0.45;
	(glass:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local engine = Piece("Engine", 8.5, 3, 9, 8, 1.5, 4)
	local track = Piece("Health", 1, 43, 24, 3, 1, 1)
	track.BackgroundColor3, track.BackgroundTransparency = BLACK, 0.4
	local fill = New("Frame", { Name = "Left", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, { Round(math.round(scale)) })
	fill:SetAttribute("KeepColour", true)
	fill.Parent = track

	return frame, function(car: Instance)
		local parts = CarHealth.Parts(car)
		local bike = car:GetAttribute("Bike") == true
		for name, spot in if bike then BIKE else CAR do
			local piece = frame:FindFirstChild(name) :: Frame
			piece.Position, piece.Size = At(spot[1], spot[2], spot[3], spot[4])
		end
		wheels[2].Visible, wheels[4].Visible, glass.Visible = not bike, not bike, not bike
		if not bike and CarCharacter.For(car :: Model).Engine == "Rear" then engine.Position = At(8.5, 28, 9, 8) end

		engine.BackgroundColor3 = CarHealth.Colour(math.max(parts.Engine, CarHealth.Smoke(car)))
		axle.BackgroundColor3 = CarHealth.Colour(parts.Steer * 1.5)
		for i, wheel in wheels do wheel.BackgroundColor3 = CarHealth.Colour(parts.Wheels[i] * 1.3) end
		local body = CarHealth.Colour(math.max(parts.Body, parts.Dents * 0.45, parts.Lamps * 0.4))
		line.Color, fill.BackgroundColor3 = body, CarHealth.Colour(parts.Body)
		fill.Size = UDim2.fromScale(math.max(1 - parts.Body, 0.04), 1)
	end
end

return CarStatus
