--!strict




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Parcels = require(Client:WaitForChild("Parcels"))
local TopStack = require(Client:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local gui = UIStyle.Make("ScreenGui", { Name = "ParcelLine", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, Parent = player:WaitForChild("PlayerGui") })
local function Line(name: string, width: number, order: number): TextLabel
	local line = UIStyle.Make("TextLabel", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(width, 18), FontFace = UIStyle.Current().Bold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = "", Visible = false, Parent = gui })
	UIStyle.Outline(line)
	TopStack.Track(line, order)
	return line
end
local label = Line("Parcel", 180, TopStack.Order.Parcel)
local food = Line("Food", 320, TopStack.Order.Parcel - 0.1)
local car = Line("Car", 430, TopStack.Order.Parcel - 0.1)

local function Clear(): boolean
	return not player:GetAttribute("InMenu") and not player:GetAttribute("InCreator") and not player:GetAttribute("WindowOpen")
end

local MESSAGE = 6

local running = false
local function Words(): string?
	local atDoor = false
	for _, parcel in Parcels.List() do
		if not parcel.At then return "Your parcel arrives in " .. Parcels.Clock(Parcels.Left(parcel)) end
		atDoor = atDoor or workspace:GetServerTimeNow() - parcel.E > MESSAGE
	end
	return if atDoor then "Your parcel is at your door" elseif #Parcels.List() > 0 then "" else nil
end
local function Run()
	if running then return end
	running = true
	while true do
		local words = Words()
		if not words then break end
		label.Text = words
		label.Visible = words ~= "" and Clear()
		task.wait(0.25)
	end
	running, label.Visible = false, false
end
Parcels.Changed(Run)
task.spawn(Run)


local function Bring(line: TextLabel, attribute: string, say: (string) -> string)
	local bringing = false
	local function Show()
		if bringing then return end
		bringing = true
		while true do
			local to, ends = string.match((player:GetAttribute(attribute) :: string?) or "", "^(.*)|(%d+)$")
			if not to then break end
			local left = math.max(math.ceil((tonumber(ends) :: number) - workspace:GetServerTimeNow()), 0)
			line.Text = ("%s  %d:%02d"):format(say(to), left // 60, left % 60)
			line.Visible = Clear()
			task.wait(0.25)
		end
		bringing, line.Visible = false, false
	end
	player:GetAttributeChangedSignal(attribute):Connect(Show)
	task.spawn(Show)
end
Bring(food, "FoodTo", function(street) return "Deliver the food to " .. street end)
local CAR = { Take = "Drive the car outside to %s", Drive = "Drive the car to %s", Here = "Stop here and get out" }
Bring(car, "CarTo", function(to)
	local stage, address = string.match(to, "^(%a+)|(.*)$")
	return string.format(CAR[stage :: string], address)
end)
