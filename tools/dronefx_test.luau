


local rbx = require("@lune/roblox")
local World = require("./fakegui")
local Vector3, CFrame = rbx.Vector3, rbx.CFrame
local V = Vector3.new

local function Start(pieces, low)
	local c = World({})
	local New = c.New
	local function Part(name, at, size, parent)
		local part = New("Part")
		part.Name, part.Size, part.CFrame, part.Parent = name, size, CFrame.new(at), parent
		return part
	end

	local function Model(name)
		local model = New("Model")
		model.Name = name
		return model
	end
	local meta = getmetatable(c.Player)
	local index = meta.__index
	meta.__index = function(self, key)
		local extra = rawget(self, "_d").Extra
		if key == "GetPivot" then return function() return extra.Pivot or CFrame.new() end end
		if key == "PivotTo" then return function(_, at) extra.Pivot = at end end
		if key == "IsPlaying" then return extra.Going == true end
		if key == "Play" or key == "Stop" then return function() extra.Going = key == "Play" end end
		if key == "ScaleTo" then return function(_, by) extra.Scale = by end end
		return index(self, key)
	end
	local folder = New("Folder")
	if pieces then
		local drone, chute = Model("Drone"), Model("Chute")
		Part("Body", V(0, 0, 0), V(3, 1, 3), drone) Part("Rotor1", V(2, 0.5, 2), V(2, 0.1, 2), drone) Part("Leg", V(0, -1, 0), V(3, 1, 3), drone)
		Part("Cloth", V(0, 10, 0), V(16, 6, 16), chute)
		local down = Model("ChuteDown")
		Part("Cloth", V(0, 1, 5), V(14, 1, 8), down)
		drone.Parent, chute.Parent, down.Parent = folder, folder, folder
	end
	local loot = New("Folder")
	local box = New("MeshPart")
	box.Name, box.Size, box.Parent = "cardboard box 04", V(4, 2, 3), loot
	c.Flights = New("Folder")
	c.Objects["ReplicatedStorage/DropPieces"], c.Objects["ReplicatedStorage/Tools/PackageThiefLoot"], c.Objects["ReplicatedStorage/OberFlights"] = folder, loot, c.Flights
	c.Modules["ReplicatedStorage/Client/CarSense"] = { Quality = function() return if low then 0.5 else 1 end }
	c.Modules["ReplicatedStorage/Client/Doppler"] = { New = function() return {} end, Moved = function() return 1 end }
	c.Modules["ReplicatedStorage/Client/Blast"] = { Puffs = function(name, props)
		local puffs = New("ParticleEmitter")
		puffs.Name, puffs.Rate = name, props.Rate
		return puffs
	end }
	c.Space = c.Environment.workspace
	rawget(c.Space, "_d").Extra.BulkMoveTo = function(_, parts, places) for i, part in parts do part.CFrame = places[i] end end
	c.Space.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
	c.Flight = c.Require("Client/DroneFlight")
	c.FX = c.Require("Client/DroneFX")
	local city, hq, parked = New("Folder"), New("Model"), New("Model")
	city.Name, hq.Name, parked.Name = "City", "OberHQ", "Parked"
	parked.Parent, hq.Parent, city.Parent = hq, city, c.Space
	for i = 1, 4 do local one = Model(tostring(i)) Part("Body", V(0, 50, -300), V(3, 1, 3), one) one.Parent = parked end
	c.Parked = function(i) return parked[tostring(i)].Body.LocalTransparencyModifier == 0 end
	c.Fly = function(id, from, to, leaves, pad)
		local flight = c.Flight.Plan(id, from, to, 0, leaves, pad, 1)
		c.Flights:SetAttribute("F" .. id, c.Flight.Write(flight))
		return c.Flight.Read(id, c.Flights:GetAttribute("F" .. id))
	end
	c.Drawn = function(name)
		local holder, list = c.Space:FindFirstChild("Drones"), {}
		for _, thing in if holder then holder:GetChildren() else {} do if thing.Name == name then table.insert(list, thing) end end
		return list
	end
	c.On = function(name, what)
		local count = 0
		for _, thing in c.Space:FindFirstChild("Drones"):GetDescendants() do if thing.Name == name and thing[what or "Enabled"] then count += 1 end end
		return count
	end
	return c
end
local function Near(a, b, by, what) assert((a - b).Magnitude < by, `{what}: {a}, not {b}`) end

do
	local c = Start(true)
	c.FX.Start() c.Run(1)
	assert(#c.Drawn("Drone") == 0, "a drone from nowhere")
	local flight = c.Fly(1, V(0, 50, -150), V(100, 0, 100), c.Now + 10, 2)
	assert(c.Parked(2), "gone before the drone's there to see")
	c.Run(1)
	local drone = c.Drawn("Drone")[1]
	assert(drone and #c.Drawn("Box") == 1 and #c.Drawn("Chute") == 0, "on its pad with its box")
	Near(drone.Body.Position, V(0, 50, -150), 0.1, "on its pad") Near(drone.Body.CFrame.LookVector, CFrame.Angles(0, 1, 0).LookVector, 0.05, "facing its way")
	assert(not c.Parked(2) and c.Parked(1) and c.Parked(3), "the parked one it stands in for")
	Near(c.Drawn("Box")[1].Position, V(0, 50 - 0.5 - 0.75, -150), 0.1, "its box under it")
	assert(c.On("Trail") == 0 and c.On("Column") == 0, "smoke on the pad")
	c.Run(flight.A + 5 - c.Now)
	local body, box = drone.Body.Position, c.Drawn("Box")[1].Position
	Near(body, c.Flight.Drone(flight, c.Now).Position, 4, "in the air") Near(body, box, 4, "the box under it")
	local turn = drone.Rotor1.CFrame c.Run(0.1) assert(turn.LookVector:Dot(drone.Rotor1.CFrame.LookVector) < 0.999, "the rotor stands still")
	c.Run(flight.R + 8 - c.Now)
	box = c.Drawn("Box")[1]
	Near(box.Position, c.Flight.Box(flight, c.Now).Position, 1.5, "falling") assert(#c.Drawn("Chute") == 1, "no parachute")
	local opened = rawget(c.Drawn("Chute")[1], "_d").Extra.Scale assert(opened >= 1 and opened < 1.3, "it hasn't opened")
	assert(c.On("Trail") == 1 and c.On("Column") == 0, "no smoke behind it")
	local on, off = false, false
	for _ = 1, 20 do c.Run(0.1) if c.On("Light") == 1 then on = true else off = true end end
	assert(on and off, "the light doesn't blink")
	local most, dark = 0, false
	for _ = 1, 22 do c.Run(0.05) local n = c.On("NavLight") most = math.max(most, n) dark = dark or n == 0 end
	assert(most == 3 and dark, "the drone's own lights don't flash")
	c.Run(flight.Home + 1 - c.Now) assert(#c.Drawn("Drone") == 1 and not c.Parked(2), "two drones on a pad, or none")
	c.Run(flight.Home + 4 - c.Now) assert(#c.Drawn("Drone") == 0 and c.Parked(2), "the parked one isn't back")
	c.Run(flight.E + 0.5 - c.Now)
	assert(#c.Drawn("Chute") == 0 and #c.Drawn("ChuteDown") == 1, "the parachute lies down") Near(c.Drawn("ChuteDown")[1]:GetPivot().Position, flight.To, 0.1, "where the box is")
	assert(c.On("Trail") == 0 and c.On("Column") == 1 and #c.Drawn("Box") == 1, "down, and smoking")

	local real = c.New("Part") real:SetAttribute("Flight", 1) real:AddTag("Parcel") real.Parent = c.Game c.Run(0.2)
	assert(#c.Drawn("Box") == 0, "two boxes")
	c.Run(flight.E + 3.1 - c.Now) assert(#c.Drawn("ChuteDown") == 0, "the parachute's still there")
	c.Run(60) assert(c.On("Column") == 1, "the smoke goes on till it's taken")
	c.Flights:SetAttribute("F1", nil) c.Run(1) assert(c.On("Column") == 0, "smoke over nothing")
	c.Run(4) assert(c.Services.RunService.RenderStepped:Count() == 0, "still running with nothing to draw")
	assert(#c.Warnings == 0, c.Warnings[1])
end

do
	local c = Start(true, true)
	local flight = c.Fly(7, V(0, 50, -300), V(100, 0, 500), c.Now - 5)
	c.Run(flight.R + 3 - c.Now)
	c.FX.Start() c.Run(0.6)
	assert(#c.Drawn("Box") == 1 and #c.Drawn("Chute") == 1, "a late joiner sees nothing") Near(c.Drawn("Box")[1].Position, c.Flight.Box(flight, c.Now).Position, 1.5, "in the same place")
	local trail = c.Space.Drones:FindFirstChild("Trail", true) assert(trail.Rate < 12, "as much smoke on low graphics")
	c.Space.CurrentCamera.CFrame = CFrame.new(3000, 10, 0) c.Run(0.6) assert(#c.Drawn("Box") == 0 and #c.Drawn("Drone") == 0, "drawn from the other side of the city")
	c.Space.CurrentCamera.CFrame = CFrame.new(540, 10, 500) c.Run(0.6) assert(#c.Drawn("Box") == 1, "not drawn from a quarter of the map") assert(rawget(c.Drawn("Drone")[1], "_d").Extra.Scale > 1.5, "no bigger from far off")
	c.Flights:SetAttribute("F7", nil) c.Run(0.2) assert(#c.Drawn("Box") == 0 and #c.Drawn("Chute") == 1, "the box should go, the parachute after it") c.Run(3.2) assert(#c.Drawn("Chute") == 0, "still there")
	assert(#c.Drawn("Drone") == 1, "the drone goes home all the same")
	assert(#c.Warnings == 0, c.Warnings[1])
end

do
	local c = Start(true)
	c.FX.Start()
	for i = 1, 12 do c.Fly(i, V(i * 20, 50, 0), V(i * 20, 0, 300), c.Now + 5) end
	c.Run(1) assert(#c.Drawn("Drone") == 8, #c.Drawn("Drone") .. " drawn, not 8")
	for _, drone in c.Drawn("Drone") do assert(drone.Body.Position.X < 170, "not the nearest") end
end

do
	local c = Start(false)
	c.FX.Start()
	c.Fly(1, V(0, 50, 0), V(0, 0, 300), c.Now + 5) c.Fly(2, V(0, 50, 0), V(0, 0, 300), c.Now + 5) c.Run(3)
	assert(#c.Warnings == 1 and #c.Drawn("Drone") == 0, #c.Warnings .. " warnings")
end
print("dronefx_test ok")
