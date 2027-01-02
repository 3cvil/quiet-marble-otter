--!strict











local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Blast = require(Client:WaitForChild("Blast"))
local BlastSums = require(Client:WaitForChild("BlastSums"))
local CarSense = require(Client:WaitForChild("CarSense"))
local Doppler = require(Client:WaitForChild("Doppler"))
local DroneFlight = require(Client:WaitForChild("DroneFlight"))

local DroneFX = {}

local SEEN = 700
local MOST = 8
local SORT_EVERY = 0.5
local HANG = 0.5
local ROTOR = 38
local OPENS, LIES, BLINK = 1.2, 3, 1.1
local COLUMN = 40
local CORE = 90
local FAR, FARTHEST, BIGGER = 200, 500, 0.8


local LIGHTS: { { At: Vector3, Colour: Color3, On: { number } } } = {
	{ At = Vector3.new(-4.37, 0.7, -2.56), Colour = Color3.fromRGB(255, 40, 30), On = { 0, 0.45 } },
	{ At = Vector3.new(4.37, 0.7, -2.56), Colour = Color3.fromRGB(60, 255, 90), On = { 0.5, 0.95 } },
	{ At = Vector3.new(-4.37, 0.7, 2.56), Colour = Color3.new(1, 1, 1), On = { 0, 0.08, 0.17, 0.25 } },
	{ At = Vector3.new(4.37, 0.7, 2.56), Colour = Color3.new(1, 1, 1), On = { 0, 0.08, 0.17, 0.25 } },
}
local LATE = 2
local LIME, PALE = Color3.fromRGB(184, 224, 62), Color3.fromRGB(226, 244, 160)

DroneFX.HUM = { Id = "rbxassetid://126833629049087", Volume = 1.2, Speed = 1, Near = 15, Heard = 220 }

type Look = {
	Drone: Model, Parts: { BasePart }, Offsets: { CFrame }, Rotors: { boolean }, Now: { CFrame },
	Chute: Model, Cloth: { BasePart }, Open: number,
	Down: Model, Flat: { BasePart },
	Box: BasePart, Size: Vector3, Big: number,
	Lights: { { Spot: Attachment, Glow: BillboardGui } }, Flash: PointLight,
	Fill: Attachment, FillLight: PointLight,
	Tip: Attachment, Trail: ParticleEmitter, Glow: BillboardGui, Lamp: PointLight,
	Foot: Attachment, Column: ParticleEmitter, Core: Beam,
	Hum: Sound?, Bend: Doppler.Bend,
}

type Seen = { Flight: DroneFlight.Flight, Gone: number?, Real: boolean, Back: boolean, Look: Look?, Away: number }

local seen: { [number]: Seen } = {}
local spare: { Look } = {}
local folder: Instance? = nil



local holder: BasePart? = nil

local function Holder(): BasePart
	if holder and holder.Parent then return holder end
	local new = Instance.new("Part")
	new.Name, new.Size, new.Transparency = "Drones", Vector3.one * 0.1, 1
	new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch, new.CFrame = true, false, false, false, CFrame.identity
	new.Parent = workspace
	holder = new
	return new
end

type Pieces = { Drone: Model, Chute: Model, Down: Model, Box: BasePart }
local pieces: Pieces? = nil
local missing = false
local function Pieces(): Pieces?
	if pieces or missing then return pieces end
	local from = ReplicatedStorage:FindFirstChild("DropPieces")
	local drone, chute, down = from and from:FindFirstChild("Drone"), from and from:FindFirstChild("Chute"), from and from:FindFirstChild("ChuteDown")
	local case = from and from:FindFirstChild("Box")
	local box: BasePart? = if case and case:IsA("BasePart") then case else nil
	for _, item in if box then {} else ReplicatedStorage:WaitForChild("Tools"):WaitForChild("PackageThiefLoot"):GetDescendants() do
		if item:IsA("MeshPart") and item.Name == "cardboard box 04" then box = item break end
	end
	if not drone or not drone:IsA("Model") or not chute or not chute:IsA("Model") or not down or not down:IsA("Model") or not box then
		missing = true
		warn("[DroneFX] ReplicatedStorage.DropPieces needs the models Drone, Chute and ChuteDown: no drones drawn")
		return nil
	end
	pieces = { Drone = drone, Chute = chute, Down = down, Box = box }
	return pieces
end

local function Ghost(part: BasePart)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
end
local function PartsOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			Ghost(part)
			table.insert(list, part)
		elseif part:IsA("LuaSourceContainer") then
			part:Destroy()
		end
	end
	return list
end


local function Glow(name: string, at: Attachment, colour: Color3, studs: number, pixels: number): BillboardGui
	local glow = Instance.new("BillboardGui")
	glow.Name, glow.Adornee, glow.Size, glow.LightInfluence, glow.Brightness, glow.Enabled = name, at, UDim2.new(studs, pixels, studs, pixels), 0, 3, false
	local spot = Instance.new("ImageLabel")
	spot.BackgroundTransparency, spot.Size, spot.Image, spot.ImageColor3 = 1, UDim2.fromScale(1, 1), "rbxassetid://128031649059147", colour
	spot.Parent = glow
	glow.Parent = at
	return glow
end
DroneFX.Glow = Glow

local function Build(): Look?
	local from = Pieces()
	if not from then return nil end
	local low, place = CarSense.Quality() < 1, Holder()

	local box = from.Box:Clone()
	for _, child in box:GetChildren() do
		if not child:IsA("SurfaceAppearance") and not child:IsA("Decal") and not child:IsA("SurfaceGui") then child:Destroy() end
	end
	Ghost(box)
	box.Name = "Box"
	box.Size *= DroneFlight.BOX / math.max(box.Size.X, box.Size.Z)

	local drone = from.Drone:Clone()
	local middle = drone:GetPivot()
	local parts, offsets, rotors, now = PartsOf(drone), {} :: { CFrame }, {} :: { boolean }, {} :: { CFrame }
	for i, part in parts do
		offsets[i], now[i], rotors[i] = middle:ToObjectSpace(part.CFrame), part.CFrame, part.Name:sub(1, 5) == "Rotor"
	end
	local chute, down = from.Chute:Clone(), from.Down:Clone()
	local cloth, flat = PartsOf(chute), PartsOf(down)

	local tip, foot, top = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
	tip.Parent, foot.Parent, top.Parent = place, place, foot
	top.CFrame = CFrame.new(0, COLUMN, 0)
	local trail = Blast.Puffs("Trail", { Color = ColorSequence.new(PALE, LIME), LightInfluence = 0.4, LightEmission = 0.15, Rate = if low then 5 else 12,
		Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) }) })
	trail.Parent = tip
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Shadows, lamp.Enabled = LIME, 16, false, false
	lamp.Parent = tip
	local glow = Glow("Light", tip, PALE, 3, 14)
	local lights = {}
	for i, light in LIGHTS do
		local spot = Instance.new("Attachment")
		spot.Parent = place
		lights[i] = { Spot = spot, Glow = Glow("NavLight", spot, light.Colour, 5, 14) }
	end
	local flash = Instance.new("PointLight")
	flash.Range, flash.Shadows, flash.Enabled = 26, false, false
	flash.Parent = lights[3].Spot
	local fill, fillLight = Instance.new("Attachment"), Instance.new("PointLight")
	fillLight.Range, fillLight.Brightness, fillLight.Shadows, fillLight.Enabled = 16, 2.5, false, false
	fill.Parent, fillLight.Parent = place, fill

	local column = Blast.Puffs("Column", { Color = ColorSequence.new(PALE, LIME), LightInfluence = 0.4, LightEmission = 0.15, Rate = if low then 2 else 5,
		Lifetime = NumberRange.new(5.5, 6.5), Speed = NumberRange.new(COLUMN / 6), SpreadAngle = Vector2.new(2, 2), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) }) })
	column.Parent = foot
	local core = Instance.new("Beam")
	core.Attachment0, core.Attachment1, core.FaceCamera, core.Segments = foot, top, true, 1
	core.Width0, core.Width1, core.Color, core.LightInfluence, core.LightEmission = 0.8, 2.6, ColorSequence.new(LIME), 0.3, 0.3
	core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	core.Enabled = false
	core.Parent = foot

	local hum: Sound? = nil
	if DroneFX.HUM.Id ~= "" and #parts > 0 then
		local new = Instance.new("Sound")
		new.SoundId, new.Looped, new.Volume = DroneFX.HUM.Id, true, 0
		new.RollOffMode, new.RollOffMinDistance, new.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, DroneFX.HUM.Near, DroneFX.HUM.Heard
		new.Parent = drone.PrimaryPart or parts[1]
		hum = new
	end
	return { Drone = drone, Parts = parts, Offsets = offsets, Rotors = rotors, Now = now,
		Chute = chute, Cloth = cloth, Open = -1, Down = down, Flat = flat, Box = box, Size = box.Size, Big = 1, Lights = lights, Flash = flash, Fill = fill, FillLight = fillLight, Tip = tip, Trail = trail, Glow = glow, Lamp = lamp, Foot = foot, Column = column, Core = core, Hum = hum, Bend = Doppler.New() }
end

local function Put(thing: Instance, on: boolean)
	local parent = if on then Holder() else nil
	if thing.Parent ~= parent then thing.Parent = parent end
end
local function Fade(parts: { BasePart }, by: number)
	for _, part in parts do part.LocalTransparencyModifier = by end
end

local function PutAway(look: Look)
	for _, thing in { look.Drone, look.Chute, look.Down, look.Box } :: { Instance } do Put(thing, false) end
	look.Trail.Enabled, look.Column.Enabled, look.Core.Enabled, look.Glow.Enabled, look.Lamp.Enabled = false, false, false, false, false
	look.Flash.Enabled, look.FillLight.Enabled = false, false
	for _, light in look.Lights do light.Glow.Enabled = false end
	if look.Hum then look.Hum:Stop() end
	table.insert(spare, look)
end



local function Step(one: Seen, look: Look, now: number, dt: number)
	local flight, gone = one.Flight, one.Gone
	local up = Vector3.yAxis

	local big = 1 + BIGGER * math.round(math.clamp((one.Away - FAR) / (FARTHEST - FAR), 0, 1) * 20) / 20
	if look.Big ~= big then
		look.Big, look.Open = big, -1
		look.Drone:ScaleTo(big)
		look.Box.Size = look.Size * big
	end
	local tall, hang = look.Box.Size.Y, HANG * big


	local flying = not one.Back
	Put(look.Drone, flying)
	local middle = CFrame.identity
	if flying then
		middle = DroneFlight.Drone(flight, now)
		local spin = DroneFlight.Spin(flight, now)
		local turn = CFrame.Angles(0, now % 1000 * ROTOR * (if spin >= 1 then 1 else spin * 0.5), 0)
		local places, offsets, rotors = look.Now, look.Offsets, look.Rotors
		for i, from in offsets do
			places[i] = middle * CFrame.new(from.Position * big) * (if rotors[i] and spin > 0 then turn * from.Rotation else from.Rotation)
		end
		workspace:BulkMoveTo(look.Parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		local hum = look.Hum
		if hum then
			hum.Volume, hum.PlaybackSpeed = DroneFX.HUM.Volume * spin, DroneFX.HUM.Speed * (0.8 + 0.2 * spin) * Doppler.Moved(look.Bend, hum.Parent :: BasePart, dt)
			if spin > 0 and not hum.IsPlaying then hum:Play() elseif spin <= 0 and hum.IsPlaying then hum:Stop() end
		end
	elseif look.Hum and look.Hum.IsPlaying then
		look.Hum:Stop()
	end


	local falling, down = now >= flight.R and now < flight.E, now >= flight.E
	local at: CFrame
	if now < flight.R then
		at = middle * CFrame.new(0, -hang - tall, 0)
	else
		at = DroneFlight.Box(flight, now) - up * ((hang + tall) * math.clamp(1 - (now - flight.R), 0, 1))
	end
	local box = not gone and (not down or (not one.Real and now < flight.E + LATE))
	Put(look.Box, box)
	if box then look.Box.CFrame = at * CFrame.new(0, tall / 2, 0) end


	local ended = if gone and gone < flight.E then gone else flight.E
	local over = now - ended
	local chute = now >= flight.R and ended >= flight.R and over < LIES
	local flat = chute and down and ended == flight.E
	chute = chute and not flat
	Put(look.Chute, chute)
	Put(look.Down, flat)
	if flat then
		look.Down:PivotTo(CFrame.new(at.Position))
		Fade(look.Flat, over / LIES)
	end
	if chute then
		local open = math.clamp((now - flight.R) / OPENS, 0.12, 1) * big
		if open ~= look.Open then
			look.Open = open
			look.Chute:ScaleTo(open)
		end
		look.Chute:PivotTo(at * CFrame.new(0, tall, 0))
		Fade(look.Cloth, math.clamp(over / LIES, 0, 1))
	end


	local on, beat, white = flying and DroneFlight.Spin(flight, now) > 0, now % 1, false
	for i, light in LIGHTS do
		local shine = false
		if on then
			for k = 1, #light.On, 2 do shine = shine or (beat >= light.On[k] and beat < light.On[k + 1]) end
			look.Lights[i].Spot.CFrame = middle * CFrame.new(light.At * big)
		end
		look.Lights[i].Glow.Enabled = shine
		if i == 3 then white = shine end
	end
	look.Flash.Enabled = white
	if white then look.Flash.Brightness = 3 * BlastSums.FireLight(Lighting.ClockTime) end

	local under = if now < flight.R then middle.Position else at.Position
	look.Fill.CFrame = CFrame.new(under - up * (if now < flight.R then 8 else 5) * big)
	look.FillLight.Enabled = not gone and now >= flight.L and not down


	local lying = down and not gone
	look.Tip.CFrame = CFrame.new(at.Position + up * (tall + 0.3))
	look.Trail.Enabled = falling and not gone
	if lying then look.Foot.CFrame = CFrame.new(at.Position + up * tall) end
	look.Column.Enabled, look.Core.Enabled = lying, lying and one.Away > CORE
	local lit = not gone and now >= flight.L and now % BLINK < 0.4
	look.Glow.Enabled, look.Lamp.Enabled = lit, lit and now >= flight.R
	if lit then look.Lamp.Brightness = 2 * BlastSums.FireLight(Lighting.ClockTime) end
end




local function Over(one: Seen, now: number): boolean
	return one.Gone ~= nil and now > one.Gone + LIES and now > one.Flight.Home + LIES
end


local function Away(one: Seen, now: number, eye: Vector3): number
	local flight = one.Flight
	local away = math.huge
	if not one.Back then away = (DroneFlight.Drone(flight, now).Position - eye).Magnitude end
	if now >= flight.R and (not one.Gone or now < one.Gone + LIES) then away = math.min(away, (DroneFlight.Box(flight, now).Position - eye).Magnitude) end
	return away
end


local out: { [number]: boolean } = {}
local function Park()
	local city = workspace:FindFirstChild("City")
	local hq = city and city:FindFirstChild("OberHQ")
	local parked = hq and hq:FindFirstChild("Parked")
	for pad, away in out do
		local drone = parked and parked:FindFirstChild(tostring(pad))
		for _, part in if drone then drone:GetDescendants() else {} do
			if part:IsA("BasePart") or part:IsA("Decal") then part.LocalTransparencyModifier = if away then 1 else 0 end
		end
		if not away then out[pad] = nil end
	end
end

local order: { Seen } = {}
local function Nearer(a: Seen, b: Seen): boolean
	if a.Away ~= b.Away then return a.Away < b.Away end
	return a.Flight.Id < b.Flight.Id
end
local function Choose(now: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	table.clear(order)
	for pad in out do out[pad] = false end
	for id, one in seen do
		one.Back = now >= one.Flight.Home + LIES
		if not one.Back and one.Flight.Pad > 0 and Pieces() then out[one.Flight.Pad] = true end
		if Over(one, now) then
			if one.Look then PutAway(one.Look) end
			seen[id] = nil
		else
			one.Away = Away(one, now, eye)
			table.insert(order, one)
		end
	end
	Park()
	table.sort(order, Nearer)
	for i, one in order do
		if one.Look and (i > MOST or one.Away > SEEN) then
			PutAway(one.Look)
			one.Look = nil
		end
	end
	for i, one in order do
		if i > MOST or one.Away > SEEN then break end
		one.Look = one.Look or table.remove(spare) or Build()
	end
end

local running: RBXScriptConnection? = nil
local since = SORT_EVERY
local function Frame(dt: number)
	local now = workspace:GetServerTimeNow()
	since += dt
	if since >= SORT_EVERY then
		since = 0
		Choose(now)
		if next(seen) == nil and running then
			running:Disconnect()
			running = nil
			return
		end
	end
	for _, one in seen do
		if one.Look then Step(one, one.Look, now, dt) end
	end
end

local function RealBox(id: number): boolean
	for _, box in CollectionService:GetTagged("Parcel") do if box:GetAttribute("Flight") == id then return true end end
	return false
end

local function Read(name: string)
	local id = tonumber(name:match("^F(%d+)$"))
	local from = folder
	if not id or not from then return end
	local flight, one = DroneFlight.Read(id, from:GetAttribute(name)), seen[id]
	if not flight then
		if one and not one.Gone then one.Gone = workspace:GetServerTimeNow() end
		return
	end
	if one then one.Flight = flight else seen[id] = { Flight = flight, Gone = nil, Real = RealBox(id), Back = false, Look = nil, Away = math.huge } end
	if not running then
		since = SORT_EVERY
		running = RunService.RenderStepped:Connect(Frame)
	end
end

function DroneFX.Start()
	if folder then return end
	local flights = ReplicatedStorage:WaitForChild("OberFlights")
	folder = flights
	CollectionService:GetInstanceAddedSignal("Parcel"):Connect(function(box)
		local one = seen[box:GetAttribute("Flight") :: number]
		if one then one.Real = true end
	end)
	flights.AttributeChanged:Connect(Read)
	for name in flights:GetAttributes() do Read(name) end
end

return DroneFX
