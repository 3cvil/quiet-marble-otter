


local fs, luau, rbx = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local World = require("./fakegui")
local Color3 = rbx.Color3

local world = World({})
local Grade = world.Require("Client/ScreenGrade")
local lighting = world.Services.Lighting
local colour, blur = lighting:FindFirstChild("ScreenGrade"), lighting:FindFirstChild("ScreenBlur")
local function Near(got: number, want: number, what: string, by: number?)
	assert(math.abs(got - want) <= (by or 0.01), `{what}: {got}, not {want}`)
end


local city = { Saturation = -0.2, Contrast = 0.1, Tint = Color3.new(1, 1, 0.8) }
Grade.Set("City", city, 1)
Near(colour.Saturation, -0.2, "one layer")
Grade.Set("Goggles", { Saturation = -1, Tint = Color3.new(0.5, 1, 0.5), Blur = 4 }, 1)
Near(colour.Saturation, -1, "goggles take all the colour")
Near(colour.TintColor.B, 0.4, "tints multiply")
assert(blur.Enabled and blur.Size == 4, "blur on")
Grade.Set("Goggles", {}, 0)
Near(colour.TintColor.G, 1, "goggles off")
Near(colour.Saturation, -0.2, "back to the city")
assert(not blur.Enabled, "blur off")


local low = { Saturation = -0.5 }
Grade.Set("Low", low, 1, 0.5)
Near(colour.Saturation, -0.2, "not at once")
world.Run(0.5)
Near(colour.Saturation, 0.8 * 0.5 - 1, "nearly there in its time", 0.04)
world.Run(1)
Near(colour.Saturation, 0.8 * 0.5 - 1, "all the way", 0.001)
Grade.Set("Low", low, 0, 0.2)
world.Run(1)
Near(colour.Saturation, -0.2, "and gone", 0.001)


local hit = { Saturation = -0.5 }
Grade.Pulse("Hit", hit, 1, 0.05, 0.4)
world.Run(0.1)
assert(colour.Saturation < -0.5, "a hit shows at once")
local deepest, last = colour.Saturation, colour.Saturation
Grade.Pulse("Hit", hit, 0.2, 0.05, 0.4)
world.Run(0.035)
Near(colour.Saturation, last, "a weak hit straight after neither drops nor jumps", 0.1)
world.Run(1.5)
Near(colour.Saturation, -0.2, "a hit clears", 0.001)
assert(deepest < -0.5)


Grade.Set("Flash", { Brightness = 0.6, Blur = 40 }, 1)
Grade.FadeOut("Flash", 2)
world.Run(0.6)
assert(colour.Brightness > 0.5, "still blinded early on")
world.Run(1.5)
Near(colour.Brightness, 0, "gone in its time", 0.001)
assert(not blur.Enabled, "and the blur")


Grade.Set("Intro", { Contrast = 0.06 }, 1)
Grade.Only("Intro")
Near(colour.Saturation, 0, "only the cutscene's look")
Grade.Set("Intro", {}, 0)
Grade.Only(nil)
Near(colour.Saturation, -0.2, "the rest is back")




local looks = {}
local others = {}
local function Walk(folder)
	for _, name in fs.readDir(folder) do
		local path = folder .. "/" .. name
		if fs.isDir(path) then
			if name ~= "PlayerModule" then Walk(path) end
		elseif string.find(name, "%.luau$") then
			local source = fs.readFile(path)
			if (string.find(source, '"ColorCorrectionEffect"') or string.find(source, '"BlurEffect"')) and name ~= "ScreenGrade.luau" and name ~= "StudioIntro.luau" then table.insert(others, path) end
			for look, body in string.gmatch(source, "([%w_]+): ScreenGrade%.Look = (%b{})") do
				looks[look] = luau.load("return " .. body, { environment = { Color3 = Color3 } })()
			end
		end
	end
end
Walk("src")
assert(#others == 0, "makes its own colour or blur, use ScreenGrade: " .. table.concat(others, ", "))



local function Seen(value: number): number
	return math.clamp((value - 0.5) * (1 + colour.Contrast) + 0.5 + colour.Brightness, 0, 1) * (0.21 * colour.TintColor.R + 0.72 * colour.TintColor.G + 0.07 * colour.TintColor.B)
end
local dayNight = fs.readFile("src/StarterPlayerScripts/DayNightClient.client.luau")
local night = luau.load("return " .. string.match(dayNight, "local NIGHT = (%b{})"), { environment = { Color3 = Color3 } })()
Grade.Set("City", { Tint = night.Tint, Saturation = night.Saturation, Contrast = night.Contrast }, 1)

local shade = night.OutdoorAmbient
assert(0.21 * shade.R + 0.72 * shade.G + 0.07 * shade.B >= 78 / 255, "night is darker than the one that was picked")
for _, name in { "HARDER", "LOW", "HIT", "BLOW", "DAZED" } do
	Grade.Set(name, assert(looks[name], "no look " .. name), 1)
end
local gap = Seen(0.3) - Seen(0.15)
print(string.format("worst case: contrast %.2f, colour left %.2f, a dark coat %.3f on %.3f", colour.Contrast, 1 + colour.Saturation, Seen(0.15), Seen(0.3)))
assert(gap > 0.1 and Seen(0.15) > 0.04, "people can't be told from a wall, or are plain black")
print("screengrade_test OK")
