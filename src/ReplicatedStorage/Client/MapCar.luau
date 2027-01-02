--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapWorld = require(script.Parent:WaitForChild("MapWorld"))
local CarMods = require(ReplicatedStorage:WaitForChild("CarMods"))

local COLOUR = MapWorld.Kinds.Home.Color
local LOOK = 0.5
local player = Players.LocalPlayer

local MapCar = {}

type Mark = { Big: GuiObject, Mini: GuiObject, Name: string, At: (Mark) -> Vector2? }

local function Mine(): Model?
	local place = workspace:FindFirstChild("Organised") :: any
	local folder = place and place:FindFirstChild("Other") and place.Other:FindFirstChild("CarDealership")
	folder = folder and folder:FindFirstChild("Spawned Cars")
	for _, car in if folder then folder:GetChildren() else {} do
		if car:IsA("Model") and car:GetAttribute("Owner") == player.UserId and not car:GetAttribute("Wrecked") then return car end
	end
	return nil
end


function MapCar.New(badge: (number, number, Color3, any) -> GuiObject, big: Instance, mini: Instance): Mark
	local car: Model? = nil
	local body: BasePart? = nil
	local looked, drawn = -math.huge, ""
	local mark = { Name = "Personal vehicle" } :: any

	local function Draw(kind: string)
		if kind == drawn then return end
		drawn = kind
		for _, side in { "Big", "Mini" } do
			if mark[side] then mark[side]:Destroy() end
		end
		local info = if kind == "Bicycle" then { Drawn = "Bicycle" } else MapWorld.MyCar
		mark.Big, mark.Mini = badge(26, 140, COLOUR, info), badge(18, 44, COLOUR, info)
		mark.Big.Visible, mark.Mini.Visible = false, false
		mark.Big.Parent, mark.Mini.Parent = big, mini
	end
	Draw("Car")


	function mark.At(): Vector2?
		if os.clock() - looked > LOOK or (car and not car.Parent) then
			looked, car = os.clock(), Mine()
			local chassis = car and car:FindFirstChild("Chassis", true)
			body = if chassis and chassis:IsA("BasePart") then chassis else nil
			if car then
				local kind = CarMods.Kind(car)
				Draw(if kind == "Bicycle" then kind else "Car")
			end
		end
		local at = body
		if not (car and at) then return nil end
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart and humanoid.SeatPart:IsDescendantOf(car) then return nil end
		return Vector2.new(at.Position.X, at.Position.Z)
	end
	return mark
end

return MapCar
