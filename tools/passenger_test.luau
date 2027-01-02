



local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

local MODULE = "src/StarterPlayerScripts/PlayerModule/CameraModule/"
local environment: any = { Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame }
local function Load(name) return luau.load((fs.readFile(MODULE .. name .. ".luau"):gsub("%.p%f[%W]", ".Position")), {
	 debugName = name, environment = environment })() end
local RiderView = Load("RiderView")
local NAN = 0 / 0

local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end



local function Track(speed: number)
	local list, at, heading, v = {}, Vector3.zero, 0, 0
	for i = 0, 60 * 20 do
		local t = i / 60
		if t < 9 then v = math.min(speed, v + 45 / 60) elseif t > 14 then v = math.max(0, v - 80 / 60) end
		if t > 9 and t < 12 then heading += 0.5 / 60 end
		at += Vector3.new(math.sin(heading), 0, -math.cos(heading)) * (v / 60)
		list[i] = at
	end
	return function(t: number): Vector3
		local i = math.clamp(t * 60, 0, 60 * 20 - 1)
		local low = math.floor(i)
		return list[low]:Lerp(list[low + 1], i - low)
	end
end


local function Shown(real, late: number, random: any)
	local from, to, fromAt, toAt = real(0), real(0), 0, 0.05
	local nextAt, sent = 0, 0
	return function(t: number): Vector3
		while t >= nextAt do
			from, fromAt = from:Lerp(to, math.clamp((nextAt - fromAt) / (toAt - fromAt), 0, 1)), nextAt
			to = real(sent)
			sent += 0.05
			nextAt = sent + random:NextNumber() * late
			toAt = fromAt + 0.05
		end
		return from:Lerp(to, math.clamp((t - fromAt) / (toAt - fromAt), 0, 1))
	end
end
local function Random(seed: number)
	return { NextNumber = function() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end }
end

type Seen = { Raw: number, View: number, Behind: number, Far: number }

local function Ride(speed: number, late: number, fps: number, first: boolean): Seen
	local shown, random = Shown(Track(speed), late, Random(7)), Random(99)
	local view, seat = RiderView.New(), {}
	local rawWas, viewWas, rawSpeed, viewSpeed
	local raw, seen, count, far, behind, steady = 0, 0, 0, 0, Vector3.zero, 0
	local t = 0
	while t < 19 do
		local dt = (1 / fps) * (0.8 + 0.4 * random:NextNumber())
		t += dt
		local at = shown(t)
		local eye = RiderView.Step(view, seat, at, Vector3.zero, dt, first)
		far = math.max(far, (eye - at).Magnitude)
		if rawWas then
			local a, b = (at - rawWas) / dt, (eye - viewWas) / dt
			if rawSpeed then
				raw += (a - rawSpeed).Magnitude
				seen += (b - viewSpeed).Magnitude
				count += 1
			end
			rawSpeed, viewSpeed = a, b
		end
		if t > 5 and t < 9 then behind += eye - at steady += 1 end
		rawWas, viewWas = at, eye
	end
	return { Raw = raw / count, View = seen / count, Behind = (behind / steady).Magnitude, Far = far }
end

for _, case in {
	{ "town, good connection", 60, 0.02, 60 }, { "town, poor connection", 60, 0.05, 60 }, { "fast, poor connection", 120, 0.05, 60 },
	{ "a phone at 30 frames", 60, 0.04, 30 }, { "144 frames", 60, 0.04, 144 },
} :: { any } do
	local r = Ride(case[2], case[3], case[4], false)
	Check(`steadier: {case[1]}`, r.View < r.Raw * 0.45, ("jumps %.1f -> %.1f studs/s a frame"):format(r.Raw, r.View))
	Check(`  not left behind, never far off`, r.Behind < 0.2 and r.Far <= 1.501, ("behind %.2f, furthest %.2f"):format(r.Behind, r.Far))
	r = Ride(case[2], case[3], case[4], true)
	Check("  first person: no worse, and stays in the cabin", r.View < r.Raw and r.Far <= 0.601, ("jumps %.1f -> %.1f, furthest %.2f"):format(r.Raw, r.View, r.Far))
end


do
	local seat, other = {}, {}
	local view = RiderView.New()
	local function Step(at, dt: number?, on: any?, speed: any?) return RiderView.Step(view, on or seat, at, speed or Vector3.zero, dt or 1 / 60, false) end
	local at = Vector3.new(10, 5, 0)
	Check("getting in: exactly there", Step(at) == at)
	for _ = 1, 60 do Step(at) end
	Check("stood still: exactly there", (Step(at) - at).Magnitude < 1e-4)
	Check("another seat: exactly there", Step(at + Vector3.xAxis * 3, nil, other) == at + Vector3.xAxis * 3)
	local there = at + Vector3.xAxis * 500
	Check("put somewhere else: there at once", Step(there, nil, other) == there)
	Check("after a long freeze: there at once", Step(there + Vector3.xAxis * 20, 2, other) == there + Vector3.xAxis * 20)
	local broken = Step(Vector3.new(NAN, NAN, NAN), nil, other)
	Check("a broken place: stays where it was", broken.Magnitude < 1e5 and (Step(there, nil, other) - there).Magnitude <= 1.501)
	Step(there, nil, seat, Vector3.new(NAN, 0, 0))
	Check("a broken speed: ignored", Step(there).Magnitude < 1e5)
	Check("no time between frames: no jump", Step(there, 0).Magnitude < 1e5)

	for degrees = -80, 80, 4 do
		local p = math.rad(degrees)
		local look = Vector3.new(0, math.sin(p), -math.cos(p))
		local placed, tip = RiderView.Round(view, look, 12.5)
		Check("looking up " .. degrees .. ": not under the car", -12.5 * placed.Y > -1.01 and math.abs(math.asin(math.clamp(placed.Y, -1, 1)) + tip - p) < 1e-3)
		local alone, none = RiderView.Round(RiderView.New(), look, 12.5)
		Check("on foot " .. degrees .. ": as it was", alone == look and none == 0)
	end
	Check("first person: as it was", select(2, RiderView.Round(view, Vector3.new(0, 0.8, -0.6), 0.5)) == 0)
	local moving = RiderView.New()
	RiderView.Step(moving, seat, Vector3.zero, Vector3.xAxis * 90, 1 / 60, false)
	Check("getting into a moving car: with it at once", (RiderView.Step(moving, seat, Vector3.xAxis * 1.5, Vector3.xAxis * 90, 1 / 60, false) - Vector3.xAxis * 1.5).Magnitude < 1e-3)
end


do
	local clock = 100
	local function Is(class) return function(_, name) return name == class end end
	local rootPart = {}
	local humanoid: any = { IsA = Is("Humanoid"), GetState = function() return "Seated" end, CameraOffset = Vector3.zero }
	local camera: any = { CFrame = CFrame.new(), Focus = CFrame.new(), CameraSubject = humanoid }
	local position, first = Vector3.zero, false
	local Base: any = {}
	Base.__index = Base
	function Base.new() return setmetatable({ lastUserPanCamera = 0 }, Base) end
	function Base.StepZoom() end
	function Base.GetHumanoidRootPart() return rootPart end
	function Base.GetHumanoid() return humanoid end
	function Base.GetCameraHeight() return 0 end
	function Base.GetSubjectPosition() return position end
	function Base.GetCameraToSubjectDistance() return 12 end
	function Base.GetIsMouseLocked() return false end
	function Base.IsInFirstPerson() return first end
	function Base.CalculateNewLookVectorFromArg() return Vector3.new(0, 0, -1) end
	local modules: any = {
		CommonUtils = nil, FlagUtil = { getUserFlag = function() return true end }, BaseCamera = Base, RiderView = RiderView, WallRoom = {},
		CameraInput = { getRotation = function() return Vector2.zero end, getTogglePan = function() return false end },
		CameraUtils = { Spring = { new = function() return {} end } },
	}
	local folder: any = {}
	function folder.WaitForChild(_, name) return if name == "CommonUtils" then folder else name end
	folder.Parent = folder
	environment.script = { Parent = folder }
	environment.require = function(name) return modules[name] end
	environment.workspace = { CurrentCamera = camera }
	environment.tick = function() return clock end
	local service: any = { LocalPlayer = {} }
	function service.WaitForChild(_, name) return if name == "Client" then service else name end
	environment.game = { GetService = function() return service end }
	environment.Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, key) return key end }) end })
	local cam = Load("ClassicCamera").new()


	local function Second(): (number, boolean, boolean)
		local far, kept, told = 0, true, true
		position = Vector3.zero
		for i = 1, 60 do
			clock += 1 / 60
			position += Vector3.new(0, 0, -1) * (if i % 3 == 0 then 3 else 0)
			local cf, focus = cam:Update(1 / 60)
			far = math.max(far, (focus.Position - position).Magnitude)
			told = told and (focus.Position - position - RiderView.Off).Magnitude < 1e-3
			if math.abs((cf.Position - focus.Position).Magnitude - 12) > 1e-3 then kept = false end
		end
		return far, kept, told
	end
	local function Seat(class) return { IsA = Is(class), AssemblyLinearVelocity = Vector3.new(0, 0, -60) } end
	Check("on foot: the view it always had", Second() < 1e-4)
	humanoid.SeatPart = Seat("VehicleSeat")
	Check("driving: the view it always had", Second() < 1e-4)
	humanoid.SeatPart = Seat("Seat")
	local far, kept, told = Second()
	Check("the aiming camera is told how far off it is", told)
	Check("a passenger: smoothed, the same distance away", far > 0.3 and far <= 1.501 and kept, far)
	first = true
	Check("in first person: close", Second() <= 0.601)
	first = false
	camera.CameraSubject = { IsA = Is("Humanoid"), SeatPart = humanoid.SeatPart, GetState = humanoid.GetState }
	Check("watching somebody else: the view it always had", Second() < 1e-4)
end

if failed > 0 then error(failed .. " failed") end
print("all passed")
