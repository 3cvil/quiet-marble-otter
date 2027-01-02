

local fs, luau, roblox = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local CFrame = roblox.CFrame
local environment = setmetatable({
	game = { GetService = function() return { WaitForChild = function(self) return self end } end },
	require = function() return { Worn = function() return false end } end,
	Enum = roblox.Enum, Vector3 = roblox.Vector3, CFrame = CFrame,
}, { __index = getfenv and getfenv() or _G })
local StepSounds = luau.load(fs.readFile("src/ReplicatedStorage/Client/StepSounds.luau"), { debugName = "StepSounds", environment = environment })()

local function Joint(c0: any): any return { C0 = c0, C1 = CFrame.new(0, 1, 0), Transform = CFrame.new() } end
local function Body(): (any, any, any)
	local right, left = Joint(CFrame.new(0.5, -1, 0)), Joint(CFrame.new(-0.5, -1, 0))
	local hips = { ["Right Hip"] = right, ["Left Hip"] = left }
	return StepSounds.Feet({ FindFirstChild = function() return nil end }, { FindFirstChild = function(_, name) return hips[name] end }), right, left
end


local function Run(rate: number, swing: number, period: number, lean: number): (number, number)
	local feet, right, left = Body()
	local steps, worst, seconds = 0, 0, period * 10
	local t = 0
	while t < seconds do
		t += 1 / rate
		local wave = math.sin(t / period * 2 * math.pi)
		right.Transform = CFrame.Angles(math.rad(swing * wave + lean), 0, 0)
		left.Transform = CFrame.Angles(math.rad(-swing * wave - lean), 0, 0)
		if StepSounds.Landed(feet, 1 / rate) and t > period then
			steps += 1
			local half = period / 2
			local off = (t / half - 0.5) % 1
			worst = math.max(worst, math.min(off, 1 - off) * half)
		end
	end
	return steps, worst
end

for _, rate in { 240, 144, 60, 30, 20 } do
	for _, gait in { { 55, 1.05, 0 }, { 70, 0.67, 0 }, { 15, 0.9, 20 } } do
		local steps, worst = Run(rate, gait[1], gait[2], gait[3])
		assert(math.abs(steps - 18) <= 1, `{rate} fps, {gait[1]} degrees: {steps} steps in nine cycles`)
		assert(worst < 0.035 + 1.2 / rate, `{rate} fps, {gait[1]} degrees: {worst} s from the foot coming down`)
	end
	assert(Run(rate, 2, 3, 0) == 0, `{rate} fps: swaying counted as steps`)
end
print("OK: feet come down once each, on time, from 20 to 240 frames a second")
