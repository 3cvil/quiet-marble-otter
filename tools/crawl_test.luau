


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local V = Vector3.new

local source = string.gsub(fs.readFile("src/ReplicatedStorage/Client/Crawl.luau"), "\r\n", "\n")
local Crawl = luau.load(source, { debugName = "Crawl", environment = { CFrame = CFrame, Vector3 = Vector3 } })()

local problems = 0
local function Check(good, what)
	if not good then problems += 1 print("BAD  " .. what) end
end

local BUILDS = {
	{ Torso = V(2, 2, 1), Arm = V(1, 2, 1), Leg = V(1, 2, 1), Head = V(1, 1, 1) },
	{ Torso = V(2.4, 2.2, 1.2), Arm = V(1.2, 2.2, 1.2), Leg = V(1.2, 2.2, 1.2), Head = V(1, 1, 1) },
	{ Torso = V(1.7, 1.8, 0.85), Arm = V(0.85, 1.8, 0.85), Leg = V(0.85, 1.8, 0.85), Head = V(1, 1, 1) },
}
for b, sizes in BUILDS do
	local travel, high = Crawl.Travel(sizes.Arm), Crawl.High(sizes.Leg)
	Check(travel > 1.4 and travel < 2.6, `build {b}: one go is {travel} studs`)
	local last, held
	for i = 0, 400 do
		local phase = (i / 200) % 1
		local pose = Crawl.Pose(phase, 1, phase, sizes)
		local torso = pose.RootJoint
		local function World(name) return torso * pose[name] end
		for name, cf in pose do
			local p = cf.Position
			Check(p.X == p.X and p.Y == p.Y and p.Z == p.Z, `build {b}: {name} is no number`)
			if last then Check((p - last[name].Position).Magnitude < 0.13 and cf.UpVector:Dot(last[name].UpVector) > 0.98, `build {b}: {name} jumps at {phase}`) end
		end
		last = pose
		for name, size in { ["Right Shoulder"] = sizes.Arm, ["Left Shoulder"] = sizes.Arm, ["Right Hip"] = sizes.Leg, ["Left Hip"] = sizes.Leg, RootJoint = sizes.Torso, Neck = sizes.Head } do
			local cf = if name == "RootJoint" then torso else World(name)
			local low = math.huge
			for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do low = math.min(low, (cf * (size / 2 * V(x, y, z))).Z) end end end
			Check(low > -high - 0.2, `build {b}: {name} is {-high - low} into the floor at {phase}`)
		end

		local hand = World("Right Shoulder") * V(0, -sizes.Arm.Y / 2, 0)
		if phase > 0.43 and phase < 0.99 then
			Check(hand.Z + high < sizes.Arm.Z / 2 + 0.1, `build {b}: the hand is {hand.Z + high} over the floor at {phase}`)
			local at = hand.Y + Crawl.Along(phase) * travel
			held = held or at
			Check(math.abs(at - held) < 0.25, `build {b}: the hand slides {at - held} at {phase}`)
		else held = nil end

		local palm = pose["Left Shoulder"] * V(0, -sizes.Arm.Y / 2, 0)
		Check(math.abs(palm.X) < sizes.Torso.X * 0.4 and palm.Z < -sizes.Torso.Z / 2, `build {b}: the other hand isn't on the chest: {palm}`)
		Check((torso * pose.Neck).LookVector.Y > 0.7, `build {b}: looks at the floor`)
	end
	local still, later = Crawl.Pose(0.3, 0, 0, sizes), Crawl.Pose(0.8, 0, 0, sizes)
	Check((still["Right Shoulder"].Position - later["Right Shoulder"].Position).Magnitude < 0.01, "at rest the arm doesn't care about the phase")
end


local sum, most = 0, 0
for i = 0, 999 do
	sum += Crawl.Surge(i / 1000) / 1000
	most = math.max(most, Crawl.Surge(i / 1000))
	Check(math.abs(Crawl.Along((i + 1) / 1000) - sum) < 0.01, `Along at {i} is not the sum of Surge`)
end
Check(math.abs(sum - 1) < 0.01, `the goes add up to {sum}`)
Check(Crawl.SPEED * most < 6, "a surge stays well under the most a downed body may do")


local arm = BUILDS[1].Arm
local own, seen = 0, 0.5
for _ = 1, 60 * 12 do
	local way = Crawl.SPEED * Crawl.Surge(own) / 60
	own = (own + Crawl.SPEED / 60 / Crawl.Travel(arm)) % 1
	seen = Crawl.Step(seen, way, arm, 1 / 60)
end
local off = math.abs((own - seen + 0.5) % 1 - 0.5)
Check(off < 0.12, `other screens are {off} out of step after 12 s`)


Check(Crawl.Turn(3, -3, 1 / 60) > 3, "over the back the short way")
Check(math.abs(Crawl.Turn(0, 3, 0.1) - Crawl.TURN * 0.1) < 1e-6, "no quicker than TURN")
Check(math.abs(Crawl.Turn(1, 1.01, 1) - 1.01) < 1e-6, "stops there")


for _, yaw in { 0, 1, -2, 3 } do
	local cf = Crawl.Lie(yaw, 0)
	Check(cf.UpVector:Dot(V(-math.sin(yaw), 0, -math.cos(yaw))) > 0.999, "head first")
	Check(cf.LookVector.Y < -0.999, "face down")
	Check(Crawl.Lie(yaw, 0.4).UpVector.Y > 0.3, "tips up a slope")
end


local function Over(high)
	local ground = {}
	for i, x in Crawl.SPOTS do ground[i] = high(x) end
	return ground
end
for at = -3, 3, 0.1 do
	local ground = Over(function(x) return if x > at then 0.66 else 0 end)
	local under, climb = Crawl.Rest(ground)
	for i, x in Crawl.SPOTS do Check(under + climb * x > ground[i] - 1e-6, `kerb at {at}: through it at {x}`) end
	Check(under < 0.85 and under >= -1e-6, `kerb at {at}: {under} up`)
end
local flat, none = Crawl.Rest(Over(function() return 5 end))
Check(flat == 5 and none == 0, "flat is flat")
Check(Crawl.Rest(Over(function() return false end)) == nil, "nothing under it at all")
local one, level = Crawl.Rest({ false, false, 2, false, false, false, false })
Check(one == 2 and level == 0, "one spot is enough")

assert(problems == 0, `{problems} problems`)
print("crawl: all good")
