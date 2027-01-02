--!strict





local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Blast = require(Client:WaitForChild("Blast"))
local BlastSums = require(Client:WaitForChild("BlastSums"))
local Breakables = require(ReplicatedStorage:WaitForChild("Breakables"))
local CarCharacter = require(Client:WaitForChild("CarCharacter"))
local CarHealth = require(Client:WaitForChild("CarHealth"))
local CarRumble = require(Client:WaitForChild("CarRumble"))
local CarSense = require(Client:WaitForChild("CarSense"))
local DentRules = require(Client:WaitForChild("DentRules"))
local Effects = require(Client:WaitForChild("Effects"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CarFire = {}

local WRECK_LASTS = 47
local SEEN = 420
local WISP_SEEN = 150
local WISP = 0.35
local EMBERS_FROM = 0.8
local OWN = { Out = 0.22, In = 0.76 }
local HISS, HISS_LOUD = 9113073932, 0.5
local BURN, BURN_LOUD = 9112906396, 0.7
local POPS = { 138924952728704, 140562715692021, 112720519011313 }
local STEP = 0.1
local BITS_LAST = 9

type Kit = { Car: Model, Seat: BasePart, At: Attachment, Smoke: ParticleEmitter, Edges: { ParticleEmitter }, Cinders: ParticleEmitter?, Level: number, Drawn: number, Flames: ParticleEmitter?, Embers: ParticleEmitter?, Light: PointLight?,
	Hiss: Sound?, Burn: Sound?, Pops: { Sound }, Since: number, Pop: number, Done: boolean, Dark: boolean }
local kits: { [Model]: Kit } = {}
local stepping: RBXScriptConnection? = nil
local waited, due, alight = 0, true, false

local function Sound(at: Attachment, id: number, loud: number, looped: boolean, far: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.Looped = "rbxassetid://" .. id, loud, looped
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 12, far
	sound.Parent = at
	return sound
end

local function Behind(car: Model): boolean return CarCharacter.For(car).Engine == "Rear" end



function CarFire.Engine(car: Model, seat: BasePart, aside: number?): Vector3
	local shell = car:FindFirstChild("Main_Shell", true)
	if car:GetAttribute("Bike") or not shell or not shell:IsA("BasePart") then return seat.CFrame:PointToObjectSpace(seat.Position + Vector3.yAxis * 0.3) end
	local long = math.max(shell.Size.X, shell.Size.Z)
	local over, up = shell.Position + seat.CFrame.LookVector * long * (if Behind(car) then -0.34 else 0.33) + seat.CFrame.RightVector * (aside or 0), seat.CFrame.UpVector * shell.Size.Y
	local rays = RaycastParams.new()
	rays.FilterType, rays.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { shell }
	local top = workspace:Raycast(over + up, up * -1.5, rays)
	return seat.CFrame:PointToObjectSpace(if top then top.Position else over + up * 0.15)
end


local function PlaceEdges(kit: Kit)
	local shell = kit.Car:FindFirstChild("Main_Shell", true)
	local wide = if shell and shell:IsA("BasePart") then math.min(shell.Size.X, shell.Size.Z) else 6
	local open, back = 0, Behind(kit.Car)
	for _, hit in DentRules.Unpack(kit.Car:GetAttribute("Dents")) do
		if (hit.At.Z > 3) == back and math.abs(hit.At.Z) > 3 then open = math.max(open, hit.Deep) end
	end
	for i, smoke in kit.Edges do
		local side = if i == 1 then -1 else 1
		local at = smoke.Parent :: Attachment
		at.Position = CarFire.Engine(kit.Car, kit.Seat, side * wide * (if back then 0.2 else 0.3)) + Vector3.new(side * open * 0.15, open * 0.3, 0)
	end
end

local function Light(kit: Kit)
	local bike = kit.Car:GetAttribute("Bike") ~= nil
	local flames = Blast.Flames("Flames", if bike then 3.4 else 6.5)
	flames.VelocityInheritance, flames.Parent = 0.55, kit.At
	kit.Flames = flames
	local embers = Blast.Embers("Embers", 3)
	embers.Parent = kit.At
	kit.Embers = embers
	Blast.Warm(kit.At)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = Color3.fromRGB(255, 142, 58), 30, 0, false, kit.At
	kit.Light = light
	kit.Hiss, kit.Burn = Sound(kit.At, HISS, HISS_LOUD, true, 160), Sound(kit.At, BURN, BURN_LOUD, true, 220)
	for i, id in POPS do kit.Pops[i] = Sound(kit.At, id, 1, false, 260) end
	;(kit.Hiss :: Sound):Play();
	(kit.Burn :: Sound):Play()
	kit.Since, kit.Pop = 0, 0.7
end

local function Off(kit: Kit)
	kit.Done = true
	for _, thing in kit.At:GetChildren() do
		if thing:IsA("ParticleEmitter") or thing:IsA("PointLight") then thing.Enabled = false elseif thing:IsA("Sound") then thing:Stop() end
	end
	for _, smoke in kit.Edges do
		smoke.Enabled = false
		local at = smoke.Parent
		if at then task.delay(6, at.Destroy, at) end
	end
	kits[kit.Car] = nil
	task.delay(6, kit.At.Destroy, kit.At)
end


local function Colour(smoke: ParticleEmitter, look: BlastSums.Smoke, scale: number)
	local grey, wide = Color3.fromRGB(look.Shade, look.Shade * 0.98, look.Shade * 0.96), look.Size * scale
	smoke.Color = ColorSequence.new(grey, grey:Lerp(Color3.fromRGB(150, 148, 146), 0.25))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, wide * 0.4), NumberSequenceKeypoint.new(0.3, wide, wide * 0.2), NumberSequenceKeypoint.new(1, wide * 2, wide * 0.45) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.95), NumberSequenceKeypoint.new(0.04, look.Clear),
		NumberSequenceKeypoint.new(0.5, 0.35 + look.Clear * 0.6), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime, smoke.Speed = NumberRange.new(look.Life * 0.5, look.Life), NumberRange.new(look.Rise * 0.7, look.Rise * 1.1)
end

local function Riding(car: Model): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return if seat then seat:IsDescendantOf(car) else false
end

local function Step(dt: number)
	waited += dt
	if not (alight or due or waited >= STEP) then return end
	dt, waited, due, alight = waited, 0, false, false
	local eye = workspace.CurrentCamera.CFrame.Position
	local setting = CarSense.Quality() * math.clamp(PlayerSettings.Get("Particles"), 0.25, 1.5)
	local wanted = 0
	for _, kit in kits do
		if kit.Seat.Parent and (kit.Seat.Position - eye).Magnitude < SEEN then wanted += setting * (if kit.Flames then 120 else 14 + 56 * kit.Level) end
	end
	setting *= Blast.Share(wanted)
	for car, kit in kits do
		local hurt = kit.Level
		if not car.Parent or not kit.Seat.Parent or hurt <= 0 or car:GetAttribute("BlownUp") then
			Off(kit)
			continue
		end
		local away = (kit.Seat.Position - eye).Magnitude
		local seen = away < SEEN
		if not seen and kit.Dark and not kit.Flames and not car:GetAttribute("Burning") then continue end
		kit.Dark = not seen
		local share = setting * (if away > 160 then 0.6 else 1)
		local burning = car:GetAttribute("Burning") ~= nil
		local look = BlastSums.Smoke(hurt, kit.Seat.AssemblyLinearVelocity.Magnitude)
		local smoke, bike = kit.Smoke, if car:GetAttribute("Bike") then 0.6 else 1

		local middle = if #kit.Edges == 0 then 1 else math.clamp((hurt - WISP) / 0.25, 0, 0.6)
		local close = seen and (hurt > WISP or away < WISP_SEEN)
		smoke.Enabled, smoke.Rate = close and middle > 0, look.Rate * share * middle
		for _, edge in kit.Edges do edge.Enabled, edge.Rate = close, look.Rate * share * (1 - middle) / #kit.Edges end
		if math.abs(kit.Drawn - hurt) > 0.04 then
			kit.Drawn = hurt
			Colour(smoke, look, bike)
			for _, edge in kit.Edges do Colour(edge, look, bike * 0.8) end
		end
		local clear = if away > 60 or not Riding(car) then 0 elseif car:GetAttribute("SeeOut") then OWN.In else OWN.Out
		if smoke.LocalTransparencyModifier ~= clear then
			smoke.LocalTransparencyModifier = clear
			for _, edge in kit.Edges do edge.LocalTransparencyModifier = clear end
		end
		if hurt > EMBERS_FROM and not burning and not kit.Cinders then
			local cinders = Blast.Embers("Cinders", 2)
			cinders.Parent, kit.Cinders = kit.At, cinders
		end
		if kit.Cinders then kit.Cinders.Enabled, kit.Cinders.Rate = hurt > EMBERS_FROM and not burning and away < 100, 4 * share end
		if burning and not kit.Flames then Light(kit) end
		local flames, embers, light = kit.Flames, kit.Embers, kit.Light
		if not flames or not embers or not light then continue end
		alight = true
		kit.Since += dt

		local grown = math.clamp(kit.Since / 3, 0.35, 1)
		flames.Enabled, flames.Rate = seen, 18 * grown * share
		embers.Enabled, embers.Rate = away < 140, 7 * grown * share
		light.Brightness = BlastSums.FireLight(Lighting.ClockTime) * grown * (3.2 + math.noise(kit.Since * 2.2, 3.1) * 1.1)
		light.Enabled = away < 200
		if kit.Since >= kit.Pop then
			kit.Pop = kit.Since + math.max(1.5 - kit.Since * 0.14, 0.35) * (0.6 + math.random() * 0.8)
			local pop = kit.Pops[math.random(#kit.Pops)]
			pop.PlaybackSpeed = 0.6 + math.random() * 0.35
			pop.TimePosition = 0
			pop:Play()
			if away < 140 then
				flames:Emit(2)
				embers:Emit(math.random(5, 9))
			end
		end
	end
	if next(kits) == nil and stepping then
		Blast.Share(0)
		stepping:Disconnect()
		stepping = nil
	end
end


local function Smoulder(car: Model, bent: boolean)
	local level = CarHealth.Smoke(car)
	local now = kits[car]
	due = true
	if now then
		now.Level = level
		if bent and #now.Edges > 0 then PlaceEdges(now) end
		return
	end
	if level <= 0 or car:GetAttribute("BlownUp") then return end
	local seat = car:FindFirstChild("DriverSeat", true) or car.PrimaryPart
	if not seat or not seat:IsA("BasePart") then return end
	local at = Instance.new("Attachment")
	at.Name, at.Position, at.Parent = "CarFire", CarFire.Engine(car, seat), seat

	local function Smoke(parent: Attachment, ahead: number): ParticleEmitter
		local smoke = Blast.Puffs("Smoke", { SpreadAngle = Vector2.new(16, 16), Drag = 0.8, ZOffset = ahead, VelocityInheritance = 0.3,
			Acceleration = Vector3.new(BlastSums.Wind.X, 4, BlastSums.Wind.Z) })
		smoke.Parent = parent
		return smoke
	end
	local kit: Kit = { Car = car, Seat = seat, At = at, Smoke = Smoke(at, 1.2), Edges = {}, Level = level, Drawn = -1, Pops = {}, Since = 0, Pop = 0, Done = false, Dark = false }

	if not car:GetAttribute("Bike") and CarSense.Quality() >= 1 then
		for i = 1, 2 do
			local edge = Instance.new("Attachment")
			edge.Name, edge.Parent = "CarFireEdge", seat
			kit.Edges[i] = Smoke(edge, 0.4)
		end
		PlaceEdges(kit)
	end
	kits[car] = kit
	stepping = stepping or RunService.Heartbeat:Connect(Step)
end




local function Loose(parts: { BasePart }): BasePart?
	local main: BasePart? = nil
	for _, part in parts do
		if not main or part.Size.Magnitude > main.Size.Magnitude then main = part end
	end
	if not main then return nil end
	local copy: BasePart? = nil
	local made = {}
	for _, part in parts do
		local one = part:Clone()
		for _, thing in one:GetDescendants() do
			if not thing:IsA("SurfaceAppearance") and not thing:IsA("SpecialMesh") then thing:Destroy() end
		end
		one.CFrame, one.LocalTransparencyModifier = part.CFrame, 0
		if part == main then copy = one else table.insert(made, one) end
		part.LocalTransparencyModifier = 1
		part:SetAttribute("Gone", true)
	end
	for _, one in made do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = copy, one, one
		one.Parent = copy
	end
	return copy
end


local warned = false
local function Panel(name: string, shell: BasePart, frame: CFrame): BasePart?
	local folder = ReplicatedStorage:FindFirstChild("BlastPieces")
	local panel = folder and folder:FindFirstChild(name)
	if not panel or not panel:IsA("BasePart") then
		if not warned then
			warned = true
			warn("[CarFire] No ReplicatedStorage.BlastPieces." .. name .. ": run tools/studio/blast_pieces.luau")
		end
		return nil
	end
	local copy = panel:Clone()
	copy.Color, copy.Material = shell.Color, shell.Material
	copy:PivotTo(frame)
	return copy
end

local function Pieces(car: Model, seat: BasePart, size: any, tier: number)
	if tier > 2 then return end
	local shell = car:FindFirstChild("Main_Shell", true)
	local ignore = { car :: Instance }
	local force = size.Ball * 3.1
	local function Throw(piece: BasePart?, times: number)
		if not piece then return end
		piece.Parent = workspace
		if not Blast.Fling(piece, force * times, BITS_LAST, ignore) then piece:Destroy() end
	end

	local thrown = 0
	for _, name in { "FLdoor", "FRdoor", "RRdoor", "RLdoor" } do
		local door = car:FindFirstChild(name, true)
		if not door or thrown >= tier % 2 + 1 then continue end
		local parts = {}
		for _, part in door:GetDescendants() do
			if part:IsA("MeshPart") and not string.find(string.lower(part.Name), "glass") then table.insert(parts, part) end
		end
		Throw(Loose(parts), 1)
		thrown += 1
	end

	local rig = car:FindFirstChild("Car Rig")
	local wheels = rig and rig:FindFirstChild("Wheels")
	local shown = nil
	for _, holder in car:GetChildren() do
		if holder ~= rig then shown = shown or holder:FindFirstChild("Wheels") end
	end
	local all = if shown then shown:GetChildren() elseif wheels then wheels:GetChildren() else {}
	local wheel = all[math.random(math.max(#all, 1))]
	if wheel and tier == 1 then
		local parts = {}
		for _, part in wheel:GetDescendants() do
			if part:IsA("MeshPart") and part.Transparency < 0.9 then table.insert(parts, part) end
		end
		Throw(Loose(parts), 1.15)
	end
	if shell and shell:IsA("BasePart") and not car:GetAttribute("Bike") then
		local over = seat.CFrame * CFrame.new(CarFire.Engine(car, seat) + Vector3.yAxis * 0.8)
		Throw(Panel(if Behind(car) then "Boot" else "Bonnet", shell, over), 1.2)
		if thrown == 0 then
			local wide = math.min(shell.Size.X, shell.Size.Z)
			Throw(Panel("Door", shell, seat.CFrame * CFrame.new(-wide * 0.5, 0.6, 0)), 1)
		end
	end
end


local function Windows(car: Model, seat: BasePart, near: boolean)
	local broken = false
	for _, part in car:GetDescendants() do
		if part:IsA("BasePart") and string.find(string.lower(part.Name), "glass") then
			part.LocalTransparencyModifier = 1
			part:SetAttribute("Gone", true)
			broken = true
		end
	end
	if not broken or not near then return end
	local at = Instance.new("Attachment")
	at.Position, at.Parent = Vector3.yAxis * 2, seat
	local shards = Instance.new("ParticleEmitter")
	shards.Enabled, shards.Texture, shards.FlipbookLayout = false, Blast.Textures.Chips, Enum.ParticleFlipbookLayout.Grid2x2
	shards.FlipbookMode, shards.FlipbookStartRandom, shards.FlipbookFramerate = Enum.ParticleFlipbookMode.Random, true, NumberRange.new(0)
	shards.Color, shards.LightInfluence, shards.LightEmission = ColorSequence.new(Color3.fromRGB(214, 228, 232)), 0.7, 0.35
	shards.Size, shards.Transparency = NumberSequence.new(0.22), NumberSequence.new(0.25, 0.6)
	shards.Lifetime, shards.Speed, shards.SpreadAngle = NumberRange.new(0.6, 1.2), NumberRange.new(24, 58), Vector2.new(100, 100)
	shards.Rotation, shards.RotSpeed, shards.Drag, shards.Acceleration = NumberRange.new(0, 360), NumberRange.new(-700, 700), 1, Vector3.new(0, -80, 0)
	shards.Parent = at
	shards:Emit(math.floor(34 * CarSense.Quality()))
	local crash = Sound(at, 0, 1.6, false, 300)
	crash.SoundId = Breakables.Sounds.BigWindow
	crash:Play()
	task.delay(4, at.Destroy, at)
end

local after: { [Model]: Blast.Handle } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
function CarFire.BlowUp(car: Model)
	if Effects.Replaying() then return end
	local seat = car:FindFirstChild("DriverSeat", true)
	if not seat or not seat:IsA("BasePart") then return end
	if after[car] then after[car].Stop() end
	local when = car:GetAttribute("BlownUpAt")
	local age = if type(when) == "number" then BlastSums.Age(math.clamp(workspace:GetServerTimeNow() - when, 0, WRECK_LASTS)) else 0
	local name = BlastSums.For({ Bike = car:GetAttribute("Bike") ~= nil })
	local size = BlastSums.Sizes[name]
	local at = seat.Position + Vector3.yAxis
	local distance = (at - workspace.CurrentCamera.CFrame.Position).Magnitude
	local handle = Blast.Play(at, name, { Follow = seat, Burns = WRECK_LASTS, Age = age, Ignore = { car } })
	after[car] = handle

	task.delay(WRECK_LASTS + 10, function() if after[car] == handle then after[car] = nil end end)
	if distance > size.Range then return end
	local tier = BlastSums.Detail(distance, size, CarSense.Quality())
	Windows(car, seat, age == 0 and tier == 1)
	if age > 0 then return end
	Pieces(car, seat, size, tier)
	if distance < 60 then CarRumble.Crash(1 - distance / 80) end
end


function CarFire.Watch(car: Model)
	for _, name in { "CarHealth", "EngineHurt", "Burning", "Dents" } do
		car:GetAttributeChangedSignal(name):Connect(function() Smoulder(car, name == "Dents") end)
	end
	car:GetAttributeChangedSignal("BlownUp"):Connect(function()
		due = true
		if car:GetAttribute("BlownUp") then CarFire.BlowUp(car) end
	end)
	local function Here()
		if car:GetAttribute("BlownUp") then CarFire.BlowUp(car) else Smoulder(car, true) end
	end
	task.defer(Here)
	car.DescendantAdded:Connect(function(part)
		if part.Name == "DriverSeat" then task.delay(0.5, Here) end
	end)
end

return CarFire
