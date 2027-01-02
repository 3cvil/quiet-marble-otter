--!strict














local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CarSense = require(Client:WaitForChild("CarSense"))
local Doppler = require(Client:WaitForChild("Doppler"))
local DroneFX = require(Client:WaitForChild("DroneFX"))
local PlaneFlight = require(Client:WaitForChild("PlaneFlight"))

local PlaneFX = {}

PlaneFX.ENGINE = { Id = "rbxassetid://155607139", Volume = 1.5, Speed = 1.35, Near = 55, Heard = 1300 }
local SPLASH = "rbxassetid://9120585252"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SEEN = 1800
local SPIN = 34
local CHUTE, OPENS, SINKS = 0.42, 0.7, 1.6
local LATE = 2
local SETTLES = 1.6
local BLINK, BOBS = 1.1, 500
local AMBER, RED, CLOTH = Color3.fromRGB(255, 196, 84), Color3.fromRGB(255, 60, 44), Color3.fromRGB(214, 206, 188)


local TIP = Vector3.new(11.7, 1.1, -1.8)
local TRAILS = { { 0.55, 0.35 }, { 1.7, 0.72 } }
local LASTS = 6

type Piece = { Part: BasePart, From: CFrame, Prop: number }
type Look = {
	Plane: Model?, Parts: { BasePart }, From: { Piece }, Now: { CFrame }, Props: { CFrame }, Door: Vector3,
	Engine: Sound?, Bend: any, Lamp: Attachment?, Red: BillboardGui?, Trails: { Trail },
	Box: BasePart?, Chute: Model?, Cloth: { BasePart }, Shown: number,
}
type Seen = { Flight: PlaneFlight.Flight, Look: Look?, Splashed: boolean }

local seen: { [number]: Seen } = {}
local floating: { [BasePart]: { At: Vector3, From: CFrame, Fell: number, Since: number, Glow: BillboardGui } } = {}
local folder: Instance? = nil



local holder: BasePart? = nil
local function Holder(): BasePart
	if holder and holder.Parent then return holder end
	local new = Instance.new("Part")
	new.Name, new.Size, new.Transparency = "Planes", Vector3.one * 0.1, 1
	new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch, new.CFrame = true, false, false, false, CFrame.identity
	new.Parent = workspace
	holder = new
	return new
end
local function Point(): Attachment
	local point = Instance.new("Attachment")
	point.Parent = Holder()
	return point
end

local function Ghosts(model: Instance): { BasePart }
	local list: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			table.insert(list, part)
		elseif part:IsA("LuaSourceContainer") or part:IsA("Sound") then
			part:Destroy()
		end
	end
	return list
end

local function Fading(from: number, to: number): NumberSequence return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, to) }) end

local warned = false
local function Template(): Model?
	local assets = ReplicatedStorage:FindFirstChild("ActivityAssets")
	local model = assets and assets:FindFirstChild("DropPlane")
	if model and model:IsA("Model") and model.PrimaryPart then return model end
	if not warned then
		warned = true
		warn("[PlaneFX] ReplicatedStorage.ActivityAssets.DropPlane is missing (or has no PrimaryPart): packages fall with no plane")
	end
	return nil
end


local function PropOf(part: BasePart, model: Model): (number, CFrame)
	local at: Instance? = part
	while at and at ~= model do
		for i, name in { "Prop1", "Prop2" } do
			if at.Name == name or at:HasTag(name) then return i, (at :: PVInstance):GetPivot() end
		end
		at = at.Parent
	end
	return 0, CFrame.identity
end

local function Build(): Look
	local look: Look = { Plane = nil, Parts = {}, From = {}, Now = {}, Props = { CFrame.identity, CFrame.identity }, Door = Vector3.new(1.5, -0.5, 0),
		Engine = nil, Bend = Doppler.New(), Lamp = nil, Red = nil, Trails = {}, Box = nil, Chute = nil, Cloth = {}, Shown = -1 }
	local place = Holder()
	local template = Template()
	if template then
		local plane = template:Clone()
		local body = plane.PrimaryPart :: BasePart
		local middle = body.CFrame
		for _, part in Ghosts(plane) do
			local prop, at = PropOf(part, plane)
			if prop > 0 then look.Props[prop] = middle:ToObjectSpace(at) end
			table.insert(look.Parts, part)
			table.insert(look.From, { Part = part, From = (if prop > 0 then at else middle):ToObjectSpace(part.CFrame), Prop = prop })
			table.insert(look.Now, part.CFrame)
			part.LocalTransparencyModifier = 1
		end
		local door = plane:FindFirstChild("Door", true)
		if door and door:IsA("Attachment") then look.Door = middle:PointToObjectSpace(door.WorldPosition) end
		local engine = Instance.new("Sound")
		engine.SoundId, engine.Looped, engine.Volume = PlaneFX.ENGINE.Id, true, 0
		engine.RollOffMode, engine.RollOffMinDistance, engine.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, PlaneFX.ENGINE.Near, PlaneFX.ENGINE.Heard
		engine.Parent = body
		local lamp = Point()
		look.Lamp, look.Red = lamp, DroneFX.Glow("PlaneLight", lamp, RED, 4, 10)
		for side = -1, 1, 2 do
			for _, kind in TRAILS do
				local ends: { Attachment } = {}
				for i = -1, 1, 2 do
					local point = Instance.new("Attachment")
					point.Position, point.Parent = TIP * Vector3.new(side, 1, 1) + Vector3.new(i * kind[1] / 2, 0, 0), body
					table.insert(ends, point)
				end
				local trail = Instance.new("Trail")
				trail.Attachment0, trail.Attachment1, trail.FaceCamera, trail.LightInfluence, trail.Lifetime = ends[1], ends[2], true, 1, LASTS
				trail.Transparency, trail.WidthScale, trail.Enabled = Fading(kind[2], 1), Fading(0.6, 2.4), false
				trail.Parent = body
				table.insert(look.Trails, trail)
			end
		end
		look.Plane, look.Engine = plane, engine
		plane.Parent = place
	end
	local from = folder and folder:FindFirstChild("Package")
	if from and from:IsA("BasePart") then
		local box = from:Clone()
		box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch = true, false, false, false
		look.Box = box
	end
	local pieces = ReplicatedStorage:FindFirstChild("DropPieces")
	local chute = pieces and pieces:FindFirstChild("Chute")
	if chute and chute:IsA("Model") and look.Box then
		local copy = chute:Clone()
		look.Chute, look.Cloth = copy, Ghosts(copy)
		for _, part in look.Cloth do part.Color = CLOTH end
	end
	return look
end

local function Clear(look: Look)
	for _, thing in { look.Plane, look.Box, look.Chute, look.Lamp } :: { any } do if thing then thing:Destroy() end end
end



local function Sheet(props: { [string]: any }, parent: Instance): ParticleEmitter
	local puffs = Instance.new("ParticleEmitter")
	puffs.Texture, puffs.LightInfluence, puffs.Rate, puffs.Color = SMOKE, 1, 0, ColorSequence.new(Color3.fromRGB(238, 246, 250))
	puffs.Rotation = NumberRange.new(0, 360)
	for key, value in props do (puffs :: any)[key] = value end
	puffs.Parent = parent
	return puffs
end

local function Splash(at: Vector3)
	local share, point = CarSense.Quality(), Point()
	point.CFrame = CFrame.new(at)

	Sheet({ EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(16, 34), SpreadAngle = Vector2.new(16, 16), Acceleration = Vector3.new(0, -46, 0), Drag = 0.6,
		Lifetime = NumberRange.new(0.8, 1.5), Size = Fading(0.8, 4.5), Transparency = Fading(0.15, 1) }, point):Emit(math.ceil(34 * share))
	for i = 1, 12 do
		local side = Point()
		side.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, i * math.pi / 6, 0)
		Sheet({ EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(9, 12), SpreadAngle = Vector2.new(8, 0), Drag = 1.4, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
			Lifetime = NumberRange.new(1.2, 1.9), Size = Fading(1, 3), Transparency = Fading(0.35, 1) }, side):Emit(if share < 1 then 1 else 3)
		task.delay(3, side.Destroy, side)
	end
	Sheet({ EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), SpreadAngle = Vector2.zero,
		Lifetime = NumberRange.new(2.4, 3.2), Size = Fading(3, 17), Transparency = Fading(0.45, 1) }, point):Emit(2)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = SPLASH, 1.4, 0.8
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 40, 700
	sound.Parent = point
	sound:Play()
	task.delay(6, point.Destroy, point)
end



local function RealOne(id: number): boolean
	for part in floating do if part:GetAttribute("Flight") == id then return true end end
	return false
end

local function Step(id: number, one: Seen, now: number, dt: number)
	local flight = one.Flight
	local shown = PlaneFlight.Shown(flight, now)
	local eye = workspace.CurrentCamera.CFrame.Position
	local middle = PlaneFlight.Plane(flight, now)
	local near = (middle.Position - eye).Magnitude < SEEN or (flight.To - eye).Magnitude < SEEN
	if near and not one.Look and now < flight.E then one.Look = Build() end
	local look = one.Look
	if not look then return end


	if look.Plane then
		if look.Shown ~= shown then
			look.Shown = shown
			for _, part in look.Parts do part.LocalTransparencyModifier = 1 - shown end
		end
		local turn = CFrame.Angles(0, 0, -(now % 1000) * SPIN)
		for i, part in look.From do look.Now[i] = middle * (if part.Prop > 0 then look.Props[part.Prop] * turn else CFrame.identity) * part.From end
		workspace:BulkMoveTo(look.Parts, look.Now, Enum.BulkMoveMode.FireCFrameChanged)
		for _, trail in look.Trails do trail.Enabled = shown > 0.6 end
		local engine, lamp, red = look.Engine, look.Lamp, look.Red
		if engine then
			engine.Volume = PlaneFX.ENGINE.Volume * shown

			engine.PlaybackSpeed = PlaneFX.ENGINE.Speed * Doppler.Step(look.Bend, engine.Parent :: BasePart, dt, middle.LookVector * PlaneFlight.SPEED)
			if shown > 0 and not engine.IsPlaying then engine:Play() elseif shown <= 0 and engine.IsPlaying then engine:Stop() end
		end
		if lamp and red then
			lamp.CFrame = middle * CFrame.new(0, -1.6, 0)
			red.Enabled = shown > 0.5 and now % 1.2 < 0.15
		end
	end


	local box, chute = look.Box, look.Chute
	local fell = now - flight.S
	if box then
		local falling = now >= flight.R and fell < LATE and not (fell >= 0 and RealOne(id))
		local parent = if falling then Holder() else nil
		if box.Parent ~= parent then box.Parent = parent end
		local at = PlaneFlight.Package(flight, now, look.Door)
		local deep, rock = PlaneFlight.Plunge(fell)
		at = (at + Vector3.new(0, deep, 0)) * rock
		if falling then
			box.CFrame = at - Vector3.new(0, math.max(fell - 1, 0) * 3, 0)
			box.LocalTransparencyModifier = if look.Plane then 0 else math.clamp(1 - (now - flight.R) / 0.5, 0, 1)
		end
		if chute then
			local up = now >= flight.R and fell < SINKS
			local holds = if up then Holder() else nil
			if chute.Parent ~= holds then chute.Parent = holds end
			if up then
				local open = math.clamp((now - flight.R) / OPENS, 0.1, 1) * CHUTE
				if fell < 0 then chute:ScaleTo(open) end
				local flat = math.clamp(fell / SINKS, 0, 1)
				chute:PivotTo(CFrame.new(at.Position + Vector3.new(0, box.Size.Y / 2 - flat * 2, 0)) * CFrame.Angles(flat * 1.4, flight.Yaw, 0) * (if fell < 0 then CFrame.Angles(0, 0, 0.1 * math.sin(now % 1000 * 2)) else CFrame.identity))
				for _, part in look.Cloth do part.LocalTransparencyModifier = flat end
			end
		end
	end
	if fell >= 0 and not one.Splashed then
		one.Splashed = true
		if fell < 0.5 and (flight.To - eye).Magnitude < SEEN then Splash(flight.To) end
	end
	if now > flight.E + LASTS and fell > LATE then
		Clear(look)
		one.Look = nil
	end
end


local function Bob(now: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for part, one in floating do
		if not part:IsDescendantOf(workspace) then
			floating[part] = nil
			continue
		end
		one.Glow.Enabled = now % BLINK < 0.4
		if part:GetAttribute("Afloat") ~= true or (one.At - eye).Magnitude > BOBS then continue end
		local want = PlaneFlight.Bob(one.At, now)
		local share = math.clamp((now - one.Since) / SETTLES, 0, 1)
		if share < 1 then want = one.From:Lerp(want, share * share * (3 - 2 * share)) end
		local deep, rock = PlaneFlight.Plunge(now - one.Fell)
		part.CFrame = (want + Vector3.new(0, deep, 0)) * rock
	end
end

local running: RBXScriptConnection? = nil
local function Frame(dt: number)
	local now = workspace:GetServerTimeNow()
	for id, one in seen do
		if now > one.Flight.E + LASTS + 1 then
			if one.Look then Clear(one.Look) end
			seen[id] = nil
		else
			Step(id, one, now, dt)
		end
	end
	Bob(now)
	if next(seen) == nil and next(floating) == nil and running then
		running:Disconnect()
		running = nil
	end
end
local function Wake()
	if not running then running = RunService.RenderStepped:Connect(Frame) end
end

local function Read(name: string)
	local id = tonumber(name:match("^F(%d+)$"))
	local from = folder
	if not id or not from or seen[id] then return end
	local flight = PlaneFlight.Read(id, from:GetAttribute(name))
	if not flight or workspace:GetServerTimeNow() > flight.E then return end
	seen[id] = { Flight = flight, Look = nil, Splashed = false }
	Wake()
end

local function Found(part: Instance)
	if not part:IsA("BasePart") or floating[part] or not part:IsDescendantOf(workspace) then return end
	local point = Instance.new("Attachment")
	point.Position, point.Parent = Vector3.new(0, part.Size.Y / 2 + 0.4, 0), part
	local since = workspace:GetServerTimeNow()
	floating[part] = { At = part.Position, From = part.CFrame, Fell = -math.huge, Since = since, Glow = DroneFX.Glow("PackageLight", point, AMBER, 3, 14) }

	local id = part:GetAttribute("Flight")
	local one = if type(id) == "number" then seen[id] else nil
	if one and part:GetAttribute("Afloat") and since < one.Flight.S + LATE then
		floating[part].From, floating[part].Fell = PlaneFlight.Package(one.Flight, one.Flight.S), one.Flight.S
	end
	Wake()
end


local function Drop(spot: Instance)
	local function Set()
		local prompt = spot:FindFirstChildOfClass("ProximityPrompt")
		if prompt then prompt.Enabled = spot:GetAttribute("For") == Players.LocalPlayer.UserId end
	end
	spot.ChildAdded:Connect(Set)
	spot:GetAttributeChangedSignal("For"):Connect(Set)
	Set()
end


function PlaneFX.At(id: number): Vector3?
	local one, now = seen[id], workspace:GetServerTimeNow()
	return if one and now < one.Flight.R then PlaneFlight.Plane(one.Flight, math.max(now, one.Flight.B)).Position else nil
end

function PlaneFX.Start()
	task.spawn(function()
		local from = ReplicatedStorage:WaitForChild("SeaRuns")
		folder = from
		from.AttributeChanged:Connect(Read)
		for name in from:GetAttributes() do Read(name) end
	end)
	for tag, act in { SeaPackage = Found, SeaDrop = Drop } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(act)
		for _, thing in CollectionService:GetTagged(tag) do act(thing) end
	end
end

return PlaneFX
