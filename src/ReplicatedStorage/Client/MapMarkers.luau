

local MapMarkers = {}

local RGB = Color3.fromRGB
MapMarkers.Colours = {
	RGB(230, 70, 70), RGB(240, 160, 50), RGB(235, 215, 70), RGB(80, 200, 110), RGB(70, 150, 235), Color3.new(1, 1, 1),
	RGB(176, 82, 226), RGB(240, 120, 190), RGB(70, 205, 200), RGB(160, 225, 70), RGB(165, 115, 75), RGB(140, 145, 155),
}

MapMarkers.METRE = 0.28
MapMarkers.GOLD = Color3.fromRGB(255, 200, 60)


MapMarkers.Icons = {
	"", "★", "⌂", "$", "✚", "♥", "▲", "×", "♣", "◆", "!", "?",
	"◎", "☺", "♠", "@", "Guns", "Cars", "Housing", "ATM", "Food", "Police", "Lockers", "Fuel",
}
function MapMarkers.Image(icon: string): string?
	if not icon:match("^%a%a+$") then return nil end
	local kind = require(script.Parent.MapWorld).Kinds[icon]
	return kind and kind.Image
end


function MapMarkers.Note(name: string?, around: number?): string?
	if around then return "Last spotted" end
	if name ~= "Car meet" then return nil end
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local meet = require(ReplicatedStorage:WaitForChild("ActivityConfig")).CarMeet
	return require(ReplicatedStorage:WaitForChild("DayNight")).Note(meet.Opens, meet.Judged)
end


function MapMarkers.Door(marker: Instance): Vector2
	return Vector2.new(marker:GetAttribute("DoorX") or marker:GetAttribute("X"), marker:GetAttribute("DoorZ") or marker:GetAttribute("Z"))
end


function MapMarkers.Here(): Vector3?
	local player = game:GetService("Players").LocalPlayer
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	return (player:GetAttribute("InHouseOf") or player:GetAttribute("HouseUntil")) and player:GetAttribute("HouseAt") or root.Position
end


MapMarkers.COLUMNS = 12
function MapMarkers.Square(x: number, z: number): string?
	local MapWorld = require(script.Parent.MapWorld)
	local cell = MapWorld.Size.X / MapMarkers.COLUMNS

	local column = (MapWorld.Max.X - x) // cell
	local row = (MapWorld.Max.Y - z) // cell
	if column < 0 or column >= MapMarkers.COLUMNS or row < 0 or z < MapWorld.Min.Y then return nil end
	return string.char(65 + column) .. string.format("%d", row + 1)
end




MapMarkers.List = function(): { any } return {} end
MapMarkers.Shown = function(): boolean return false end



MapMarkers.Route = function(): ({ Vector2 }?, number?) return nil end
MapMarkers.CHEVRON = "rbxassetid://77265485447005"
MapMarkers.Arrived = false
MapMarkers.Was = nil :: Vector2?
MapMarkers.Grid = nil :: any
MapMarkers.Job = nil :: Vector2?

return MapMarkers
