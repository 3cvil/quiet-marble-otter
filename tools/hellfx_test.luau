

local fs, luau, roblox = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local V, CF, Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3
local BASE = "src/ReplicatedStorage/Client/HellFX/"



local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local terrain = roblox.Instance.new("Terrain")
terrain.Parent = workspace
terrain.WaterColor = Color3.fromRGB(12, 84, 92)
local function New(class, name, parent, props)
	local new = roblox.Instance.new(class)
	new.Name = name
	for key, value in props or {} do new[key] = value end
	new.Parent = parent
	return new
end
local city = New("Folder", "City", workspace)
local boxes = {}
local function Box(name, at, size, parent)
	local part = New("Part", name, parent or city, { Size = size, CFrame = CF.new(at), Transparency = 0 })
	table.insert(boxes, { Part = part, Low = at - size / 2, High = at + size / 2 })
	return part
end
local GROUND = 231.8
Box("Road", V.new(0, GROUND - 5, 0), V.new(60, 10, 900))
Box("PavementL", V.new(-40, GROUND - 4.3, 0), V.new(20, 10, 900))
Box("PavementR", V.new(40, GROUND - 4.3, 0), V.new(20, 10, 900))

local doors = {}
for i = 0, 8 do
	local z = -400 + i * 100
	Box("Wall", V.new(-51, GROUND + 15, z), V.new(2, 30, 88))
	Box("Door", V.new(-51.3, GROUND + 5, z + 50), V.new(2, 10, 12))
	table.insert(doors, z + 50)
end
Box("Floor", V.new(-90, GROUND - 4.3, 0), V.new(76, 10, 900))
Box("Roof", V.new(-90, GROUND + 31, 0), V.new(80, 2, 900))
Box("Bench", V.new(10, GROUND + 1, 30), V.new(3, 2, 12))

local rays = 0
roblox.implementMethod("Workspace", "Raycast", function(_, from, way)
	rays += 1
	local best, normal, which = 1, nil, nil
	for _, box in boxes do
		local near, far, axis = 0, 1, nil
		local miss, inside = false, true
		for _, a in { "X", "Y", "Z" } do
			local p, d, low, high = from[a], way[a], box.Low[a], box.High[a]
			if p <= low or p >= high then inside = false end
			if math.abs(d) < 1e-9 then
				if p < low or p > high then miss = true end
			else
				local t0, t1 = (low - p) / d, (high - p) / d
				if t0 > t1 then t0, t1 = t1, t0 end
				if t0 > near then near, axis = t0, a end
				far = math.min(far, t1)
			end
		end
		if not miss and not inside and axis and near <= far and near < best then
			best, which = near, box.Part
			local sign = if way[axis] > 0 then -1 else 1
			normal = V.new(if axis == "X" then sign else 0, if axis == "Y" then sign else 0, if axis == "Z" then sign else 0)
		end
	end
	return if which then { Position = from + way * best, Normal = normal, Instance = which, Distance = best * way.Magnitude } else nil
end)
local cleared = 0
roblox.implementMethod("ParticleEmitter", "Clear", function() cleared += 1 end)
local at = {} :: { [any]: any }
roblox.implementProperty("Attachment", "WorldCFrame", function(self) return at[self] or CF.new() end, function(self, value) at[self] = value end)
roblox.implementProperty("Attachment", "WorldPosition", function(self) return (at[self] or CF.new()).Position end, function(self, value) at[self] = CF.new(value) end)
local began = {} :: { [string]: number }
roblox.implementMethod("Sound", "Play", function(self) began[self.Name] = (began[self.Name] or 0) + 1 end)
roblox.implementMethod("Sound", "Stop", function() end)


local signal = { Connect = function() return { Disconnect = function() end } end }
roblox.implementProperty("Folder", "ChildAdded", function() return signal end, function() end)
roblox.implementProperty("Model", "ChildAdded", function() return signal end, function() end)
roblox.implementMethod("Model", "GetBoundingBox", function(self)
	local part = self:FindFirstChildWhichIsA("BasePart")
	return part.CFrame, part.Size
end)
roblox.implementMethod("Model", "GetPivot", function(self) return self:FindFirstChildWhichIsA("BasePart").CFrame end)
roblox.implementMethod("Part", "GetPivot", function(self) return self.CFrame end)

local organised = New("Folder", "Organised", workspace)
local front = New("Folder", "Waterfront", organised)
local sea = New("Folder", "Sea", front)
local water = New("Part", "Water", sea, { Color = Color3.fromRGB(20, 40, 60), Size = V.new(10, 1, 10) })
local props = New("Folder", "AlleyProps", city)
for i = 1, 40 do
	local can = New("Model", "TB_TrashCan", props)
	New("Part", "Can", can, { Size = V.new(2.4, 4, 2.8), CFrame = CF.new(if i % 2 == 0 then 35 else -90, GROUND + 2.7, -400 + i * 20) })
end
local assets = New("Folder", "HellFX", game:GetService("ReplicatedStorage"))
New("MeshPart", "Giant", assets, { Size = V.new(130, 200, 51) })
local citySky = New("Sky", "Summer", Lighting)

local cache, env = {}, nil
env = setmetatable({ game = game, workspace = workspace, Instance = roblox.Instance, Enum = roblox.Enum, warn = function(...) error(table.concat({ ... }, " ")) end,
	RaycastParams = { new = function() return {} end }, script = setmetatable({}, { __index = function(_, key) return if key == "Parent" then env.script else key end }),
	require = function(name)
		if not cache[name] then cache[name] = luau.load(fs.readFile(BASE .. name .. ".luau"), { debugName = name, environment = env })() end
		return cache[name]
	end }, { __index = getfenv() })
for _, name in { "CFrame", "Vector3", "Vector2", "Color3", "UDim2", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange" } do env[name] = roblox[name] end
local HellFX = env.require("init")
local Plan, Surface, Water = env.require("Plan"), env.require("Surface"), env.require("Water")



local least, most = math.huge, 0
for t = 0, 4000, 0.5 do
	local gust = Plan.Gust(t)
	least, most = math.min(least, gust), math.max(most, gust)
end
assert(least >= 0.25 and least < 0.4 and most > 0.85 and most <= 1, "the wind neither drops nor rises")


local rises, flashes, last, rising, before = {}, 0, nil, false, 0
for i = 0, 1800 * 60 do
	local t = i / 60
	local flash = Plan.Flash(t)
	local level = if flash then flash.Level else 0
	assert(level >= 0 and level <= 1)
	assert(math.abs(level - before) < 0.16, "a flash jumps")
	if level > before + 1e-6 and not rising then
		rising = true
		table.insert(rises, t)
	elseif level < before - 1e-6 then
		rising = false
	end
	if flash and flash.Index ~= last then flashes, last = flashes + 1, flash.Index end
	before = level
end
for i = 4, #rises do assert(rises[i] - rises[i - 3] > 1, "flashes faster than three a second") end
assert(flashes > 100 and flashes < 200, "flashes in half an hour: " .. flashes)

local quakes, on = 0, false
local shaking = 0
for i = 0, 7200 * 10 do
	local quake = Plan.Quake(i / 10)
	assert(quake >= 0 and quake <= 1)
	if quake > 0 and not on then quakes += 1 end
	on = quake > 0
	if on then shaking += 0.1 end
end
assert(quakes >= 40 and quakes <= 60 and shaking < 7200 * 0.07, "quakes: " .. quakes)


local low, high = math.huge, -math.huge
for i = 0, 200 do
	local waver = Plan.Waver(1.8e9 + i / 30, 9, 1.5)
	low, high = math.min(low, waver), math.max(high, waver)
end
assert(high - low > 0.4 and low >= -1 and high <= 1, "the ground stands still in a quake")
for _, file in { "init", "Ground", "Far", "Sky", "Air", "Water" } do assert(not fs.readFile(BASE .. file .. ".luau"):find("math.noise", 1, true), file .. " asks math.noise itself: use Plan.Waver") end


local place, looked = Plan.Giant(0).At, 0
for i = 1, 3600 * 30 do
	local giant = Plan.Giant(i / 30)
	assert((giant.At - place).Magnitude < 2.2, "the giant jumps at " .. i / 30)
	assert(math.abs(giant.At.X - Plan.MIDDLE.X) > 780 or math.abs(giant.At.Z - Plan.MIDDLE.Z) > 1150, "the giant is in the city")
	assert(math.abs(giant.Facing.Magnitude - 1) < 1e-3)
	place = giant.At
	if giant.Look > 0.99 then
		looked += 1
		assert(giant.Facing:Dot((Plan.MIDDLE - giant.At).Unit) > 0.99, "he looks the wrong way")
	end
end
assert(looked > 0)



local near = Plan.Near(0, 0, 150)
assert(#near >= 12, "too few places: " .. #near)
for i = 2, #near do assert(near[i].X ^ 2 + near[i].Z ^ 2 >= near[i - 1].X ^ 2 + near[i - 1].Z ^ 2) end
local again = Plan.Near(0, 0, 150)
for i, cell in near do assert(cell.Key == again[i].Key and cell.X == again[i].X) end

local shown = { a = true, b = true, c = true }
local drop, add = Plan.Share(shown, { "d", "a", "b", "c" }, 3)
assert(#drop == 0 and #add == 0)
drop, add = Plan.Share(shown, { "d", "e", "f", "a", "b", "c" }, 3)
assert(#drop == 1 and drop[1] == "c" and #add == 1 and add[1] == "d")
drop, add = Plan.Share({}, { "a", "b" }, 3)
assert(#add == 2)


local params = Surface.Rays()
local ground, walls = 0, 0
for x = -120, 90, 6 do
	for z = -430, 430, 11 do
		local frame, size = Surface.Ground(x, z, 240, 24, x + z, 1, params)
		if frame then
			ground += 1
			local p, r = frame.Position, size / 2
			local road, left, right = math.abs(p.X) + r <= 30.05, p.X - r >= -50.05 and p.X + r <= -29.95, p.X - r >= 29.95 and p.X + r <= 50.05
			assert(road or left or right, ("cracks across an edge at %.1f, %.1f wide"):format(p.X, size))
			assert(not (math.abs(p.X - 10) < 1.5 and math.abs(p.Z - 30) < 6), "cracks under the bench")
			assert(frame.UpVector.Y > 0.99 and p.Y < GROUND + 1, "cracks on a roof")
		end
		local on, wide = Surface.Wall(x, z, 240, 10, 0.4, params)
		if on then
			walls += 1
			assert(math.abs(on.UpVector.Y) < 0.01 and on.Position.Y - wide / 2 > GROUND + 0.6 and on.Position.Y < GROUND + 14, "a wall's cracks are in the ground or out of sight")
			for _, door in doors do
				if on.Position.X > -52 then assert(math.abs(on.Position.Z - door) > 5.9 + wide / 2 * 0.9, `cracks on a door: {on.Position} {on.UpVector} {wide} {door}`) end
			end
		end
	end
end
assert(ground > 300 and walls > 100, ground .. " on the ground, " .. walls .. " on walls")

local rifts = 0
for z = -430, 430, 11 do
	local frame, size, long = Surface.Ground(0, z, 240, 20, z, 2, params)
	if frame and long > 1 then
		rifts += 1
		for _, i in { -1, 1 } do
			local tip = (frame * CF.new(i * size * long / 2, 0, 0)).Position
			assert(math.abs(tip.X) <= 30.05, "a rift crosses the kerb")
		end
	end
end
assert(rifts > 30, "rifts: " .. rifts)
assert(not Surface.Open(V.new(-90, GROUND + 3, 0), params) and Surface.Open(V.new(0, GROUND + 3, 0), params))



local Ground = env.require("Ground")
do
	local ground = Ground.new(New("Folder", "Try", workspace), Plan.Full)

	local clock = 1000
	for _, eye in { V.new(0, GROUND + 9, 40), V.new(-110, GROUND + 9, 0), V.new(110, GROUND + 9, 380) } do
		local seen = {}
		for i = 1, 90 * 25 do
			local dt = 0.01 + 0.09 * Plan.Hash(i, 1, 1)
			clock += dt
			ground:Step(clock, dt, eye, 1, 0)
			if i > 300 then
				for key in ground.Cracks do seen[key] = true end
				for key in seen do assert(ground.Cracks[key], "a crack goes out while you stand there: " .. key) end
			end
		end
		assert(next(seen))
	end

	for i = 1, 30 * 120 do
		clock += 1 / 30
		if i % 47 == 0 then ground.Count += 300 end
		ground:Step(clock, 1 / 30, V.new(0, GROUND + 9, 430 * math.sin(i / 130)), 1, 0)
		if i % 47 == 20 then assert(ground.Count < 300, "it remembers more and more places") end
	end
	local known = 0
	for _ in ground.Places do known += 1 end
	assert(known < 100, "it never forgets")
	ground:Destroy()
	workspace.Try:Destroy()
end



for _, budget in { Plan.Low, Plan.Full } do
	local ground = Ground.new(New("Folder", "Try", workspace), budget)
	local looks, Look = 0, Ground.Look
	Ground.Look = function(...) looks += 1 return Look(...) end
	local most, slowest = 0, 0
	local at = 2000
	for _, eye in { V.new(0, GROUND + 9, 40), V.new(4, GROUND + 9, -300), V.new(-6, GROUND + 9, 330) } do
		local full, there = 0, 0
		for i = 1, 30 * 14 do
			at += 1 / 30
			rays = 0
			if i == 30 * 10 then looks = 0 end
			ground:Step(at, 1 / 30, eye, 1, 0)
			most = math.max(most, rays)
			local count = 0
			for _ in ground.Cracks do count += 1 end
			if count ~= there or #ground.Going > 0 then full, there = i / 30, count end
		end
		assert(there > 0, "no cracks at all")
		slowest = math.max(slowest, full)
		assert(looks <= 8, `it looks round {looks} times in 4 s with nothing to do`)

		local key, fire = next(ground.Fires)
		if fire then
			local thing, home = fire.Thing, fire.Thing.Parent
			thing.Parent = nil
			for _ = 1, 7 do
				at += 1 / 30
				ground:Step(at, 1 / 30, eye, 1, 0)
			end
			assert(not ground.Fires[key], "a fire goes on in the air where its bin was")
			thing.Parent = home
			ground.Things[thing] = true
		end
	end
	Ground.Look = Look
	print(`{if budget.Wide then "full" else "phone"}: {most} rays in a frame at most, all cracks there after {slowest} s`)
	assert(most <= (if budget.Wide then 400 else 120), "a frame is held up by looking for places")
	assert(slowest <= (if budget.Wide then 4 else 1.5), "you wait for the cracks")
	ground:Destroy()
	workspace.Try:Destroy()
end



local function Count(folder)
	local draws, particles, parts = 0, 0, 0
	for _, thing in folder:GetDescendants() do
		if thing:IsA("Beam") and thing.Enabled then draws += 1 end
		if thing:IsA("ParticleEmitter") and thing.Enabled and thing.Rate > 0 then
			draws += 1
			particles += thing.Rate * (thing.Lifetime.Min + thing.Lifetime.Max) / 2
		end
		if thing:IsA("BasePart") then
			parts += 1
			assert(thing.Anchored and not thing.CanCollide and not thing.CanQuery and not thing.CanTouch and not thing.CastShadow, thing.Name .. " is in the way")
			if thing.Transparency < 1 then draws += 1 end
		end
	end
	return draws, particles, #folder:GetDescendants()
end

local report = {}
for _, low in { true, false } do
	local fx = HellFX.new(workspace, low)
	assert(Lighting:FindFirstChildOfClass("Sky") == fx.Sky.Box and terrain:FindFirstChildOfClass("Clouds") and terrain.WaterColor ~= Color3.fromRGB(12, 84, 92))
	local _, _, pieces = Count(fx.Folder)
	local worst, crowd, cracks, fires = 0, 0, 0, 0

	for i = 0, 30 * 200 do
		local t = 5000 + i / 30
		local eye = V.new(if i > 3000 then -1640 else 0, GROUND + 9, 350 * math.sin(i / 900))
		if i > 3000 and i % 900 == 0 then Plan.Quake = function() return 1 end end
		fx:Step(t, 1 / 30, CF.new(eye), 1, 1)
		for _, pillar in fx.Far.Lit do assert(pillar.Glow.Transparency.Keypoints[1].Value > 0.9 or pillar.Level > 0.05, "a fire on the skyline is there all at once") end
		if i % 10 == 0 then
			local draws, particles, now = Count(fx.Folder)
			assert(now == pieces, "it makes new pieces as it goes")
			worst, crowd = math.max(worst, draws + 1), math.max(crowd, particles)
			local c, f = 0, 0
			for _ in fx.Ground.Cracks do c += 1 end
			for key in fx.Ground.Fires do
				f += 1
				assert(not key:find("-90", 1, true), "a bin indoors burns")
			end
			cracks, fires = math.max(cracks, c), math.max(fires, f)
			for _, sound in { fx.Sounds.Fire, fx.Sounds.Quake } do
				if sound.Playing then began[sound.Name] = 1 end
			end
		end
	end
	local budget = if low then Plan.Low else Plan.Full
	assert(cracks == budget.Cracks and fires == budget.Fires, ("%d cracks, %d fires"):format(cracks, fires))

	local all, thick = 1, 0
	for _, thing in fx.Folder:GetDescendants() do
		if thing:IsA("Beam") or thing:IsA("ParticleEmitter") or (thing:IsA("BasePart") and thing.Transparency < 1) then all += 1 end
		if thing:IsA("ParticleEmitter") then
			local rate = if thing.Name == "Ash" then budget.Ash elseif thing.Name == "Embers" then budget.Embers elseif thing.Name == "Mist" then budget.Mist elseif thing.Name == "Dust" then budget.Dust else thing.Rate
			thick += rate * (thing.Lifetime.Min + thing.Lifetime.Max) / 2
		end
	end
	if low then assert(worst <= Plan.MOST_DRAWS and thick <= Plan.MOST_PARTICLES, ("a phone draws %d and has %d particles"):format(worst, thick)) end
	table.insert(report, ("%s %d draws of %d, %.0f particles"):format(if low then "phone" else "full", worst, all, thick))


	local was = cleared
	for i = 1, 30 do fx:Step(6000 + i / 30, 1 / 30, CF.new(-90, GROUND + 5, 0), 1, 1) end
	assert(cleared > was and fx.Air.Ash.Rate == 0 and fx.Air.Embers.Rate == 0)
	fx:Show(false)
	assert(Lighting:FindFirstChildOfClass("Sky") == citySky and fx.Folder.Parent == nil and not terrain:FindFirstChildOfClass("Clouds"))
	fx:Show(true)
	assert(Lighting:FindFirstChildOfClass("Sky") == fx.Sky.Box and citySky.Parent == nil)
	assert(water.Color ~= Color3.fromRGB(20, 40, 60))



	local lit = 7000
	while not (Plan.Flash(lit) and Plan.Flash(lit).Level > 0.6) do lit += 0.05 end
	fx:Step(lit, 0.3, CF.new(0, GROUND + 9, 0), 1, 1)
	local theirs = New("Clouds", "Show", terrain, { Enabled = true })
	for _ = 1, 8 do fx:Step(lit, 0.04, CF.new(0, GROUND + 9, 0), 1, 1) end
	assert(not fx.Sky.Clouds.Enabled and not fx.Sky.Glow.Enabled and not (fx.Sky.Fork and fx.Sky.Fork.Enabled), "two lots of lightning at once")
	fx.Sky.Box.Parent, citySky.Parent = nil, Lighting
	theirs:Destroy()
	for _ = 1, 8 do fx:Step(lit, 0.04, CF.new(0, GROUND + 9, 0), 1, 1) end
	assert(fx.Sky.Clouds.Enabled and fx.Sky.Glow.Enabled and Lighting:FindFirstChildOfClass("Sky") == fx.Sky.Box and citySky.Parent == nil, "hell keeps the city's sky")

	fx:Destroy()
	assert(Lighting:FindFirstChildOfClass("Sky") == citySky and #Lighting:GetChildren() == 1, "the sky isn't given back")
	assert(terrain.WaterColor == Color3.fromRGB(12, 84, 92) and water.Color == Color3.fromRGB(20, 40, 60), "the water stays red")
	assert(workspace:FindFirstChild("HellFX") == nil and #terrain:GetChildren() == 0 and #game:GetService("SoundService"):GetChildren() == 0, "something is left behind")
end
assert(began.Thunder1 and began.Thunder2 and began.Step and began.Quake and began.Fire, "a sound is never heard")


local spot, far = Water.Nearest(-1392, 0)
assert(spot.X == -1740 and far == 348)
spot = Water.Nearest(-430, 400)
assert(spot.Y > 224 and spot.X == -430)


assert(fs.readFile("src/StarterPlayerScripts/HellClient.client.luau"):find("camera.CameraType == Enum.CameraType.Custom", 1, true))


local client = fs.readFile("src/StarterPlayerScripts/HellClient.client.luau")
local stop, start = client:find("if not Hell.On() then return end", 1, true), client:find("HellFX", client:find("local Hell = ", 1, true) :: number, true)
assert(stop and start and stop < start, "HellFX is loaded outside hell")

print("Hell's effects ok: " .. table.concat(report, "; "))
