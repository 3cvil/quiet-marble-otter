--!strict





local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Sparks = {}

local BLUE = { Color3.fromRGB(110, 180, 255), Color3.fromRGB(44, 126, 255), Color3.fromRGB(16, 66, 255) }
local COPPER = { Color3.fromRGB(255, 246, 222), Color3.fromRGB(255, 190, 92), Color3.fromRGB(255, 78, 18) }
local CORE, THREAD, FLASH = Color3.fromRGB(214, 234, 255), Color3.fromRGB(44, 112, 255), Color3.fromRGB(120, 180, 255)
local GRAVITY, SHUTTER = 46, 1 / 48
local THREADS, STEPS = 7, 10
local MOST = 150
local flying = 0

local function Holder(name: string): Part
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency = name, true, false, false, false, false, 1
	part.Size = Vector3.one * 0.1
	return part
end

local function Line(holder: Part, colour: Color3, bright: number): (Beam, Attachment, Attachment)
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 1
	beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.Color = 1, 0, bright, ColorSequence.new(colour)
	beam.Transparency, beam.CurveSize0, beam.CurveSize1, beam.Enabled = NumberSequence.new(0), 0, 0, false
	a.Parent, b.Parent, beam.Parent = holder, holder, holder
	return beam, a, b
end


local function Thick(at: Vector3, width: number): number
	local camera = Workspace.CurrentCamera
	if not camera then return width end
	return math.max(width, (camera.CFrame.Position - at).Magnitude * 0.0017)
end

export type Shower = { Draw: (age: number) -> boolean, Holder: Part, Last: number }


function Sparks.Shower(at: CFrame, count: number, power: number, floor: number?, seed: number?): Shower
	local random = Random.new(seed or math.random(1, 1e6))
	local holder = Holder("SparkShower")
	holder.CFrame = at
	local ground = floor or -math.huge
	local drops: { any } = table.create(count)
	local last = 0
	for index = 1, count do
		local turn, lean = random:NextNumber(0, math.pi * 2), random:NextNumber() ^ 0.75 * 1.2
		local way = at:VectorToWorldSpace(Vector3.new(math.cos(turn) * math.sin(lean), math.sin(turn) * math.sin(lean), -math.cos(lean)))

		local beam, a, b = Line(holder, BLUE[1], 1.5)
		local life = random:NextNumber(0.16, 0.5) + random:NextNumber() ^ 3 * 0.6
		last = math.max(last, life)
		drops[index] = {
			Beam = beam, A = a, B = b, Life = life, Heat = if index % 13 == 0 then COPPER else BLUE, Drag = random:NextNumber(1, 3.4), Width = random:NextNumber(0.008, 0.022),
			Speed = way * ((random:NextNumber() ^ 2.2 * 44 + 5) * power) + Vector3.yAxis * random:NextNumber(0, 5) * power,
		}
	end
	local from = at.Position
	local function Place(drop: any, age: number): Vector3
		local slowed = (1 - math.exp(-age * drop.Drag)) / drop.Drag
		local y = from.Y + drop.Speed.Y * slowed - GRAVITY / 2 * age * age
		if y < ground + 0.03 then
			local up = drop.Speed.Y
			local hit = (up + math.sqrt(math.max(0, up * up + 2 * GRAVITY * math.max(0, from.Y - ground)))) / GRAVITY
			local after = math.max(0, age - hit)
			local bounce = math.max(0, GRAVITY * hit - up) * 0.36
			y = math.max(ground + 0.03, ground + 0.03 + bounce * after - GRAVITY / 2 * after * after)
		end
		return Vector3.new(from.X + drop.Speed.X * slowed, y, from.Z + drop.Speed.Z * slowed)
	end
	local shower = { Holder = holder, Last = last }
	function shower.Draw(age: number): boolean
		for _, drop in drops do
			if age <= 0 or age >= drop.Life then
				drop.Beam.Enabled = false
				continue
			end
			local head, tail = Place(drop, age), Place(drop, math.max(0, age - SHUTTER))
			local done, heat = age / drop.Life, drop.Heat
			drop.A.WorldPosition, drop.B.WorldPosition = head, tail
			local width = Thick(head, drop.Width) * (1 - done * 0.45)
			drop.Beam.Width0, drop.Beam.Width1 = width, width * 0.35
			drop.Beam.Color = ColorSequence.new(if done < 0.35 then heat[1]:Lerp(heat[2], done / 0.35) else heat[2]:Lerp(heat[3], (done - 0.35) / 0.65))
			drop.Beam.Brightness = 1.5 - done * 0.5
			drop.Beam.Enabled = true
		end
		return age < last
	end
	return shower
end

export type Arc = { Draw: (from: Vector3, to: Vector3, clock: number, on: boolean?) -> boolean, Holder: Part }


function Sparks.Arc(seed: number?): Arc
	local holder = Holder("SparkArc")
	local own = seed or math.random(1, 1e4)
	local threads = {}
	for index = 1, THREADS do
		local steps = {}
		for step = 1, STEPS do
			local beam, a, b = Line(holder, if index == 1 then CORE else THREAD, if index == 1 then 1.7 else 1.3)
			local haze: Beam? = nil
			if index == 1 then
				local soft = beam:Clone()
				soft.Color, soft.Brightness, soft.Transparency, soft.Parent = ColorSequence.new(THREAD), 1, NumberSequence.new(0.82), holder
				haze = soft
			end
			steps[step] = { Beam = beam, A = a, B = b, Haze = haze }
		end
		threads[index] = steps
	end
	local ends = {}
	for index = 1, 2 do
		local dot = Holder("Contact")
		dot.Shape, dot.Material, dot.Color, dot.Parent = Enum.PartType.Ball, Enum.Material.Neon, CORE, holder
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = FLASH, 10, 0, false, dot
		ends[index] = { Dot = dot, Light = light }
	end
	local arc = { Holder = holder }
	function arc.Draw(from: Vector3, to: Vector3, clock: number, on: boolean?): boolean
		local tick = math.floor(clock * 48)
		local random = Random.new(tick * 31 + own * 977)
		local lit = on ~= false and random:NextNumber() < 0.74
		local span = to - from
		local long = span.Magnitude
		if long < 0.01 then lit = false end
		local side = if long > 0.01 then CFrame.lookAt(from, to) else CFrame.new(from)
		for index, steps in threads do
			local shown = lit and random:NextNumber() < (if index == 1 then 0.95 else 0.75)
			local turn = random:NextNumber(0, math.pi * 2)
			local bow = random:NextNumber(0.05, 0.24) * long * (if index == 1 then 0.5 else 1)
			local crook, shift = random:NextNumber(0.012, 0.03) * long, random:NextNumber(0, 40)
			local before = from
			for step, piece in steps do
				local along = step / STEPS
				local swell = math.sin(along * math.pi) ^ 0.8
				local x = math.cos(turn) * bow * swell + math.noise(along * 7, shift) * crook * 5 * swell
				local y = math.sin(turn) * bow * swell + math.noise(along * 7, shift + 17) * crook * 5 * swell
				local after = if step == STEPS then to else (side * CFrame.new(x, y, -along * long)).Position
				piece.A.WorldPosition, piece.B.WorldPosition = before, after
				local width = Thick(after, if index == 1 then 0.012 else 0.007)
				piece.Beam.Width0, piece.Beam.Width1, piece.Beam.Enabled = width, width, shown
				if piece.Haze then piece.Haze.Width0, piece.Haze.Width1, piece.Haze.Enabled = width * 9, width * 9, shown end
				before = after
			end
		end
		for index, spot in ends do
			local size = random:NextNumber(0.02, 0.045)
			spot.Dot.CFrame = CFrame.new(if index == 1 then from else to)
			spot.Dot.Size, spot.Dot.Transparency = Vector3.one * size, if lit then 0 else 1
			spot.Light.Brightness = if lit then random:NextNumber(0.25, 0.9) else 0
		end
		return lit
	end
	return arc
end

local function FloorUnder(at: Vector3): number
	local hit = Workspace:Raycast(at, Vector3.new(0, -16, 0))
	return if hit then hit.Position.Y else at.Y - 16
end


function Sparks.Burst(at: CFrame, count: number, power: number)
	count = math.min(count, MOST - flying)
	if count < 1 then return end
	flying += count
	local shower = Sparks.Shower(at, count, power, FloorUnder(at.Position))
	shower.Holder.Parent = Workspace:FindFirstChild("Temp") or Workspace
	Debris:AddItem(shower.Holder, shower.Last + 1)
	local start = os.clock()
	local step
	step = RunService.PreRender:Connect(function()
		if shower.Draw(os.clock() - start) then return end
		step:Disconnect()
		flying -= count
		shower.Holder:Destroy()
	end)
end


function Sparks.Short(at: CFrame, count: number, seconds: number, reach: number?)
	Sparks.Burst(at, count, 0.8)
	local arc = Sparks.Arc()
	arc.Holder.Parent = Workspace:FindFirstChild("Temp") or Workspace
	Debris:AddItem(arc.Holder, seconds + 1)
	local far = reach or 0.6
	local random = Random.new()
	local start, moved, spat = os.clock(), -1, 0
	local from, to = at.Position, at.Position
	local step
	step = RunService.PreRender:Connect(function()
		local age = os.clock() - start
		if age >= seconds or not arc.Holder.Parent then
			step:Disconnect()
			arc.Holder:Destroy()
			return
		end
		if age - moved > 0.09 then
			moved = age
			local turn = random:NextNumber(0, math.pi * 2)
			from = (at * CFrame.new(random:NextNumber(-0.1, 0.1), random:NextNumber(-0.1, 0.1), -0.04)).Position
			to = (at * CFrame.new(math.cos(turn) * far, math.sin(turn) * far, -0.04)).Position
		end
		arc.Draw(from, to, age)
		if spat < 3 and age > (spat + 1) * seconds / 4 then
			spat += 1
			Sparks.Burst(CFrame.new(from) * at.Rotation, count // 4, 0.5)
		end
	end)
end

return Sparks
