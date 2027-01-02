
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function Cut(path: string, from: string, to: string): string
	local text = string.gsub(fs.readFile(path), "\r", "")
	local a = assert(string.find(text, from, 1, true), from)
	return string.sub(text, a, assert(string.find(text, to, a, true), to) - 1)
end

local MayHold = luau.load("local BikePoses = {}\n" .. Cut("src/ReplicatedStorage/BikePoses.luau", "local SMGS", "\n\n")
	.. "\n" .. Cut("src/ReplicatedStorage/BikePoses.luau", "function BikePoses.MayHold", "\n\n") .. "\nreturn BikePoses.MayHold")() :: any
local function Gun(name: string, category: string?)
	return { Name = name, GetAttribute = function(_, key) return if key == "Category" then category else nil end, HasTag = function(_, tag) return tag == "Gun" end }
end
local GLOCK, MP5, AKMS = Gun("Glock 19", "Pistol"), Gun("MP5K"), Gun("AKMS")
local PHONE = { Name = "Phone", GetAttribute = function() return nil end, HasTag = function() return false end }


for _, case in {
	{ GLOCK, "Motorbike", true, true }, { MP5, "Motorbike", true, true }, { AKMS, "Motorbike", true, false },
	{ GLOCK, "Motorbike", false, true }, { MP5, "Motorbike", false, true }, { AKMS, "Motorbike", false, false },
	{ GLOCK, "Car", true, false }, { MP5, "Car", true, false }, { GLOCK, "Car", false, true }, { MP5, "Car", false, true }, { AKMS, "Car", false, false },
	{ GLOCK, "Bicycle", true, false }, { GLOCK, "JetSki", true, false }, { GLOCK, "Turret", false, false },
	{ PHONE, "Car", true, true }, { AKMS, nil, false, true },
} do
	local gun, kind, driving, may = case[1] :: any, case[2] :: string?, case[3] :: boolean, case[4]
	assert(MayHold(gun, kind, driving) == may, `{gun.Name}, {kind or "on foot"}, {if driving then "driving" else "riding along"}: should be {may}`)
end


local Spread = luau.load("local GunSpread = {}\n" .. Cut("src/ReplicatedStorage/GunSpread.luau", "local BIKE_SPREAD", "\n\n") .. "\nGunSpread.Bike = Bike\nreturn GunSpread")() :: any
local function Body(kind: string?, seat: string?)
	return { GetAttribute = function() return kind end, FindFirstChildOfClass = function() return { SeatPart = if seat then { Name = seat } else nil } end }
end
local rider, pillion, passenger = Body("Motorbike", "DriverSeat"), Body("Motorbike", "Seat"), Body("Car", "Seat")
assert(Spread.Bike(rider) >= Spread.Bike(pillion) * 2 and Spread.Bike(rider) > Spread.Bike(passenger), "the rider's cone")
assert(Spread.VehicleRecoil(rider) > Spread.VehicleRecoil(pillion) and Spread.VehicleRecoil(pillion) == Spread.VehicleRecoil(passenger), "the rider's kick")
assert(Spread.VehicleRecoil(Body(nil, nil)) == 1 and Spread.VehicleRecoil(Body("Turret", "Gunner")) == 1 and Spread.Bike(Body(nil, nil)) == 0, "on foot, and at a mounted gun")
print("bikeshoot_test ok")
