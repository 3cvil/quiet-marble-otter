

local fs = require("./gamefiles")
local luau = require("@lune/luau")

local source = fs.readFile("src/ReplicatedStorage/Client/CarWheelFit.luau")
local Fit = luau.load(luau.compile(source), { debugName = "CarWheelFit" })()

local bad = 0
local function Check(ok: boolean, what: string)
	if not ok then
		bad += 1
		print("FAIL " .. what)
	end
end

local mods = fs.readFile("src/ReplicatedStorage/CarMods.luau")
local most = tonumber(mods:match("local MOST_DROP = ([%d%.]+)"))
local lowest = 0
for drop in mods:gmatch('Drop = (%-[%d%.]+)') do lowest = math.max(lowest, -tonumber(drop)) end
Check(most == lowest, `MOST_DROP is {most}, but the lowest height the shop sells is {lowest}`)

local count = 0
for name in source:gmatch('%[?"?([%w\' ]-)"?%]? ?= Fit%(') do
	count += 1
	local fit = Fit.For(name)
	Check(fit ~= nil, name .. " has no fit")
	for side, axle in fit do
		Check(axle.Room >= 0.2, `{name} {side}: no travel left ({axle.Room})`)
		Check(axle.Tuck >= 0 and axle.Tuck <= 0.5, `{name} {side}: tucked {axle.Tuck}`)
		Check(axle.Lift >= 0 and axle.Lift <= 0.2, `{name} {side}: lifted {axle.Lift}`)
		local stock, lowered, slammed = Fit.Drop(name, side, 0, most), Fit.Drop(name, side, -0.35, most), Fit.Drop(name, side, -most, most)
		Check(stock == 0 and lowered < 0 and slammed < lowered, `{name} {side}: heights out of order ({lowered}, {slammed})`)
		Check(-slammed <= axle.Room + axle.Lift - 0.1, `{name} {side}: slammed puts the tyre through the arch`)
		Check(Fit.Drop(name, side, 0.9, most) == 0.9, `{name} {side}: lifted changed`)
	end
end
Check(count == 24, `{count} cars read, 24 expected`)
Check(Fit.Drop("Edan Classic", "front", -0.7, 0.7) == -0.7, "a car with no fit goes as low as asked")

if bad > 0 then error(bad .. " failed") end
print("wheel fit: all good")
