

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

local now = 100
local pose: number? = nil
local still = false
local camera = { CFrame = CFrame.new() }
local workspace = {
	CurrentCamera = camera, GetServerTimeNow = function() return now end,
	GetAttribute = function(_, name) return if name == "StudioDrawPose" then pose else nil end,
}
local folder = setmetatable({ WaitForChild = function(self, name) return name end }, { __index = function(_, name) return name end })
folder.Parent = folder
local modules: { [string]: any } = {
	AdminRanks = {}, HeavyArmour = {}, FreeLook = { Held = false }, GunMods = { For = function() return nil end },
	AmmoTypes = { Of = function(tool) return tool.Ammo end, Calibre = function(tool) return tool.Calibre end },
	GunSpread = { KickLook = function(_, calibre) return if calibre == ".50 AE" then 1.5 elseif calibre == "12 gauge" then 2 else 1 end },
}
local function Load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = {
		script = folder, workspace = workspace, Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame,
		os = { clock = function() return now end }, typeof = function(value) return if type(value) == "userdata" then roblox.typeof and roblox.typeof(value) or "Vector3" else type(value) end,
		game = { GetService = function(_, name)
			return if name == "GuiService" then setmetatable({}, { __index = function() return still end })
				elseif name == "RunService" then { IsStudio = function() return true end } else folder
		end },
		require = function(name) return modules[name] end,
	} })()
end
modules.GunTiming = Load("src/ReplicatedStorage/GunTiming.luau")
modules.CameraFeel = Load("src/ReplicatedStorage/Client/CameraFeel.luau")
local GunTiming, CameraFeel = modules.GunTiming, modules.CameraFeel
local GunMotion = Load("src/ReplicatedStorage/Client/GunMotion.luau")

local function Gun(name: string, ammo: string, hold: string, more: { [string]: any }?): any
	local attributes: any = { Hold = hold, RightHand = Vector3.new(0.1, 0, -0.5), LeftHand = Vector3.new(-0.2, 0, 1), LocalShot = 0 }
	for key, value in more or {} do attributes[key] = value end
	local holder: any = { GetAttribute = function() return attributes.ShotAt end }
	return {
		Name = name, Ammo = ammo, Calibre = attributes.Calibre, Parent = holder,
		GetAttribute = function(_, key) return attributes[key] end, SetAttribute = function(_, key, value) attributes[key] = value end,
		FindFirstChild = function(_, key) return if key == "Ammo" then { Value = 5, IsA = function() return true end } else nil end,
	}
end
local function Pistol(name: string?): any return Gun(name or "Glock 17", "Pistol", "Pistol", { Category = "Pistol" }) end
local GRIP = Vector3.new(0.2, -0.8, -1.4)
local function Draw(): any return { Tool = nil, DrawnAt = now } end
local function Move(state, tool, aimed: number?, dt: number?): any
	return GunMotion.Move(state, tool, GRIP, 1, aimed or 0, 0, math.huge, true, dt or 1 / 60)
end

local function Off(move): (number, number)
	local _, angle = move:ToAxisAngle()
	return ((move * GRIP) - GRIP).Magnitude, math.deg(math.abs(angle))
end
local function Near(a: number, b: number, by: number, what: string) assert(math.abs(a - b) <= by, `{what}: {a}, not {b}`) end


for kind, marks in GunTiming.Marks do
	assert(marks.Grab < marks.Back and marks.Back < marks.Release and marks.Release < marks.Home and marks.Home < 1, kind)
	assert(GunTiming.SlideOpen(0, kind) == 0 and GunTiming.SlideOpen(1, kind) == 0, kind .. " starts and ends shut")
	Near(GunTiming.SlideOpen(marks.Back, kind), 1, 1e-6, kind .. " back")
	Near(GunTiming.SlideOpen(marks.Release, kind), 1, 1e-6, kind .. " held")
end
assert(GunTiming.Cycle(Gun("Shockwave", "Shells", "Rifle")) == "Pump" and GunTiming.Cycle(Gun("Remington 700 - Walnut", "Rifle", "Rifle")) == "Bolt")
assert(GunTiming.Cycle(Gun("Winchester 94", "Rifle", "Rifle", { LeverAction = true })) == "Lever")
assert(GunTiming.Cycle(Gun("BFG-50", "Rifle", "Rifle")) == nil and GunTiming.RackKind(Gun("BFG-50", "Rifle", "Rifle")) == "Bolt")
assert(GunTiming.Cycle(Pistol()) == nil and GunTiming.RackKind(Pistol()) == "Hand")


local GUNS = {
	Pistol, function() return Gun("M4A1", "Rifle", "Rifle", { Category = "Rifle" }) end,
	function() return Gun("Shockwave", "Shells", "Rifle", { Calibre = "12 gauge" }) end,
	function() return Gun("Remington 700", "Rifle", "Rifle") end,
	function() return Gun("Winchester 94", "Rifle", "Rifle", { LeverAction = true }) end,
	function() return Gun("Minigun", "Rifle", "Rifle") end,
}

local function DrawTo(make, at: number, fps: number): any
	now += 10
	local start = now
	local state, tool = Draw(), make()
	tool:SetAttribute("LocalRackEnd", now + GunTiming.RACK)
	local move, last = Move(state, tool), nil
	repeat
		last = move
		now = math.min(now + 1 / fps, start + at)
		move = Move(state, tool, 0, 1 / fps)
		local a, b = last * GRIP, move * GRIP
		assert(fps < 100 or (a - b).Magnitude < 0.12, `{tool.Name} jumps {(a - b).Magnitude} at {now - start}`)
	until now >= start + at
	return move
end
CameraFeel.Share = 0
for _, make in GUNS do
	local name = make().Name
	for _, at in { 0.05, 0.15, 0.3, 0.47, 0.62 } do
		local slow, fast = DrawTo(make, at, 15), DrawTo(make, at, 240)
		assert(((slow * GRIP) - (fast * GRIP)).Magnitude < 0.02, `{name} at {at} depends on the frame rate`)
	end
	local first, turned = Off(DrawTo(make, 0.001, 240))
	assert(first > 0.7 and turned > 20, `{name} should come up from below`)
	local moved, angle = Off(DrawTo(make, 0.8, 240))
	assert(moved < 0.001 and angle < 0.05, `{name} should have settled`)
	print(`{name}: up from {math.round(first * 100) / 100} studs and {math.round(turned)} degrees below`)
end


local rest, along = Vector3.new(-0.2, 0, 1), Vector3.xAxis
now += 10
local state, tool = Draw(), GUNS[2]()
tool:SetAttribute("LocalRackEnd", now + GunTiming.RACK)
local start = now
local function Hand(at: number): any
	now = start + at
	Move(state, tool)
	return (GunMotion.OffHand(state, tool, rest, along, 0, 1))
end
local marks = GunTiming.Marks.Hand
local grabbed, pulled = Hand(marks.Grab * GunTiming.RACK), Hand(marks.Back * GunTiming.RACK)
Near(Hand(0.02).Z, grabbed.Z, 1e-3, "the hand comes up already on the slide")
Near(grabbed.Z - pulled.Z, 0.22, 1e-3, "and goes back with it")
assert((Hand(0.7) - rest).Magnitude < 1e-3, "then it's under the gun again")
tool:SetAttribute("LocalRackEnd", now - 5)
assert((Hand(1.2) - rest).Magnitude < 1e-3, "an old rack doesn't count")

now += 10
state, tool = Draw(), Pistol()
tool:SetAttribute("LocalRackEnd", now - 0.2 + GunTiming.RACK)
now += 0.1
Move(state, tool)
now += 0.1
assert((Move(state, tool) * GRIP).X < GRIP.X - 0.1, "a late start loses the cocking")


local function Shoot(at: number)
	tool:SetAttribute("LocalShot", tool:GetAttribute("LocalShot") + 1)
	tool:SetAttribute("ShotAt", at)
end
for _, make in GUNS do
	for _, fps in { 15, 60, 240 } do
		now += 10
		state, tool = Draw(), make()
		now += 3
		Move(state, tool)
		Shoot(now)
		local peak, settled = 0, 0
		for i = 1, fps do
			now += 1 / fps
			local move = Move(state, tool, 0, 1 / fps)
			local back = (move * GRIP).Z - GRIP.Z
			peak = math.max(peak, back)
			if i > fps * 0.6 then settled = math.max(settled, math.abs(back)) end
		end
		local whole = if tool.Ammo == "Shells" then 0.32 elseif tool:GetAttribute("Hold") == "Pistol" then 0.21 elseif GunTiming.Cycle(tool) then 0.28 else 0.18
		Near(peak, whole, whole * 0.06, `{tool.Name} kick at {fps} fps`)
		assert(settled < 0.01, `{tool.Name} is still moving {settled} after 0.6 s`)
	end
end

now += 0.5
Shoot(now - 0.4)
assert((Move(state, tool) * GRIP).Z - GRIP.Z < 0.02, "an old shot kicked")

now += 10
state, tool = Draw(), GUNS[2]()
now += 3
Move(state, tool)
local worst = 0
for i = 1, 300 do
	now += 1 / 60
	if i % 4 == 0 then Shoot(now) end
	worst = math.max(worst, (Move(state, tool) * GRIP).Z - GRIP.Z)
end
assert(worst < 0.2, `a burst pushed it back {worst}`)



CameraFeel.Share, CameraFeel.Strength, CameraFeel.Phase = 1, 1, 1
for _, make in GUNS do
	now += 10
	state, tool = Draw(), make()
	tool:SetAttribute("LocalRackEnd", now + 0.4)
	for i = 1, 60 do
		now += 1 / 60
		camera.CFrame = CFrame.Angles(0, i / 20, 0)
		GunMotion.Look(CFrame.Angles(0.01, i / 20 + 0.05, 0), 1 / 60)
		if i % 6 == 0 then Shoot(now) end
		if i == 30 then CameraFeel.LandedAt, CameraFeel.LandSpeed = now, 50 end
		local move = Move(state, tool, 1)
		for _, depth in { 1, 5, 100 } do
			local at = move * Vector3.new(0, 0, -depth)
			assert(math.abs(at.X) + math.abs(at.Y) < 1e-3, `{tool.Name} moves off the aim by {at}`)
		end
		local push = (move * GRIP).Z - GRIP.Z
		assert(math.abs(push) < 0.35, `{tool.Name} comes {push} at the eye`)
	end
end


still = true
CameraFeel.LandSpeed = 0
now += 10
state, tool = Draw(), Pistol()
now += 3
Move(state, tool)
for i = 1, 60 do
	now += 1 / 60
	camera.CFrame = CFrame.Angles(0, i / 20, 0)
	GunMotion.Look(CFrame.Angles(0, i / 20 + 0.05, 0), 1 / 60)
	if i % 20 == 0 then Shoot(now) end
	local moved, angle = Off(Move(state, tool))
	assert(moved < 0.13 and angle < 0.01, "only a small push back is left")
end



local TAN = math.tan(math.rad(35))
local function Cover(tool, sight: any, boxes: { { any } }, roll: number?): (number, number)
	local hold = CFrame.new(0.4, -0.36, -1.15) * CFrame.Angles(0, math.rad(4), math.rad(-5))
		* CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1)) * CFrame.new(-sight)
	local gun = GunMotion.Reloading(tool, hold, 0.15, roll or GunMotion.ReloadRoll(tool, boxes[1][1]), 1)
	local hits, nearest = 0, math.huge
	for x = -31, 31, 2 do
		for y = -17, 17, 2 do
			local ray, hit = Vector3.new(x / 32 * TAN * 16 / 9, y / 18 * TAN, -1), false
			for _, box in boxes do
				local inverse = (gun * CFrame.new(box[1])):Inverse()
				local from, along = inverse.Position, inverse.Rotation * ray
				local enter, leave = 0.1, math.huge
				for _, axis in { "X", "Y", "Z" } do
					local a, b = (-box[2][axis] / 2 - from[axis]) / along[axis], (box[2][axis] / 2 - from[axis]) / along[axis]
					enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
				end
				if enter < leave then hit, nearest = true, math.min(nearest, enter) end
			end
			if hit then hits += 1 end
		end
	end
	return hits / (32 * 18), nearest
end
local MAGS = {
	{ "MG42", Vector3.new(-0.67, 0, 0.48), { { Vector3.new(-0.23, 0.56, -0.36), Vector3.new(0.79, 0.78, 0.64) }, { Vector3.new(-0.1, 0.57, -0.63), Vector3.new(0.44, 0.61, 0.11) }, { Vector3.new(-0.35, 0.51, -0.6), Vector3.new(0.16, 0.42, 0.1) } } },
	{ "M249", Vector3.new(-0.92, 0, -1.06), { { Vector3.new(0.23, -0.01, -0.11), Vector3.new(1.01, 1.15, 0.53) } } },
	{ "AKMS", Vector3.new(-0.67, 0.03, -0.83), { { Vector3.new(0.26, 0.02, 0), Vector3.new(1.2, 0.15, 0.96) } } },
	{ "M4A1", Vector3.new(-0.85, 0, -0.87), { { Vector3.new(0.27, 0, 0), Vector3.new(1.28, 0.24, 0.6) } } },
}
for _, mag in MAGS do
	local name, sight, boxes = mag[1] :: string, mag[2], mag[3] :: any
	local share, nearest = Cover(Gun(name, "Rifle", "Rifle"), sight, boxes)
	assert(share > 0.02 and share < 0.2 and nearest > 0.3, `{name}'s magazine covers {share} of the screen, {nearest} away`)
end

assert(Cover(Gun("MG42", "Rifle", "Rifle"), MAGS[1][2], MAGS[1][3] :: any, 1) > 0.9)
local body = { { Vector3.new(0.04, 0.12, 0.21), Vector3.new(1.24, 1.19, 1.65) } }
local wide = Cover(Gun("Minigun", "Rifle", "Rifle"), Vector3.new(-0.58, 0, 0.98), body, 1)
assert(wide < 0.35, `the Minigun covers {wide} of the screen`)
assert(GunMotion.ReloadRoll(Gun("P90", "Rifle", "Rifle", { TopMag = true }), Vector3.new(-0.11, 0, 1)) == -0.3)
assert(GunMotion.ReloadRoll(Gun("Shockwave", "Shells", "Rifle"), nil) == 1)

print("gun motion: all fine")
