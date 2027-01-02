--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = {}
local rgb, V = Color3.fromRGB, Vector3.new

Kit.SOFT = "rbxassetid://114457816403821"
Kit.SMOKE = "rbxasset://textures/particles/smoke_main.dds"
Kit.PUFFS = "rbxassetid://13346862770"
Kit.RING, Kit.CLOUD_RING, Kit.SWIRL, Kit.FORK = "rbxassetid://140214567112242", "rbxassetid://87437014451396", "rbxassetid://75053305710313", "rbxassetid://10944262193"
Kit.FLAMES, Kit.LAVA = "rbxassetid://17703378809", "rbxassetid://85630588610193"


Kit.BOLT, Kit.CRACKLE, Kit.BURSTS, Kit.CRAWL, Kit.BURN = "rbxassetid://7151778302", "rbxassetid://7151842823", "rbxassetid://118437867508660", "rbxassetid://15940571499", "rbxassetid://4809471713"
Kit.SHEET, Kit.CROWN, Kit.TWIST = "rbxassetid://5368389136", "rbxassetid://3060979090", "rbxassetid://17318627145"
Kit.Got = {} :: { [string]: boolean }



local function Make(class: string, props: { [string]: any }, parent: Instance?): any
	local new = Instance.new(class) :: any
	for key, value in props do new[key] = value end
	if props.Texture == Kit.SMOKE and class == "ParticleEmitter" then
		new.Texture, new.FlipbookLayout, new.FlipbookMode, new.FlipbookStartRandom, new.FlipbookFramerate = Kit.PUFFS, Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Random, true, NumberRange.new(0)
	end
	if parent then new.Parent = parent end
	return new
end
Kit.Make = Make

function Kit.Part(name: string, size: Vector3, parent: Instance): BasePart
	return Make("Part", { Name = name, Size = size, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
end

local function Fades(...: number): NumberSequence
	local keys, given = {}, { ... }
	for i = 1, #given, 2 do table.insert(keys, NumberSequenceKeypoint.new(given[i], given[i + 1])) end
	return NumberSequence.new(keys)
end
Kit.Fades = Fades


function Kit.Flat(name: string, size: number, picture: string, face: Enum.NormalId, bright: number, parent: Instance)
	local part = Kit.Part(name, V(size, 0.1, size), parent)
	local gui = Make("SurfaceGui", { Face = face, LightInfluence = 0, Brightness = bright, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(512, 512),
		MaxDistance = 6000, ClipsDescendants = false }, part)
	local image = Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = picture, ImageTransparency = 1 }, gui)
	return { Part = part, Gui = gui, Image = image }
end
export type Flat = typeof(Kit.Flat("", 1, "", Enum.NormalId.Top, 1, nil :: any))


function Kit.Puff(parent: Instance, n: number, x: number, y: number, wide: number, high: number): ImageLabel
	local frame = Make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(wide, high), ClipsDescendants = true }, parent)
	return Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(4, 4), Position = UDim2.fromScale(-(n % 4), -(math.floor(n / 4) % 4)), Image = Kit.PUFFS, ImageTransparency = 1 }, frame)
end

function Kit.Show(flat: Flat, solid: number)
	flat.Gui.Enabled = solid > 0.01
	flat.Image.ImageTransparency = 1 - math.clamp(solid, 0, 1)
end


function Kit.Lay(flat: Flat, at: CFrame, size: number, solid: number)
	Kit.Show(flat, solid)
	if solid <= 0.01 then return end
	flat.Part.Size = V(size, 0.1, size)
	flat.Part.CFrame = at
end


function Kit.Emitter(name: string, parent: Instance, rate: number, low: boolean, props: { [string]: any }): ParticleEmitter
	local own = { Enabled = false, Name = name, Rate = rate * (if low then 0.4 else 1), LightInfluence = 0, EmissionDirection = Enum.NormalId.Top }
	for key, value in props do (own :: any)[key] = value end
	return Make("ParticleEmitter", own, parent)
end


function Kit.Chance(n: number): number
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end


function Kit.GroundRays(skip: Instance): RaycastParams
	local params = RaycastParams.new()
	local city = workspace:FindFirstChild("City")
	params.FilterType = if city then Enum.RaycastFilterType.Include else Enum.RaycastFilterType.Exclude
	local list: { Instance } = if city then { city, workspace.Terrain } else { skip }
	if not city then
		for _, player in Players:GetPlayers() do
			if player.Character then table.insert(list, player.Character) end
		end
	end
	params.FilterDescendantsInstances = list
	return params
end


local missing: { [string]: boolean } = {}
function Kit.Piece(name: string): BasePart?
	local pieces = ReplicatedStorage:FindFirstChild("ShowPieces")
	local piece = pieces and pieces:FindFirstChild(name)
	if piece and piece:IsA("BasePart") then return piece end
	if not missing[name] then warn("[BanShow] ReplicatedStorage.ShowPieces." .. name .. " is missing (tools/studio/show_pieces.luau): the show goes on without") end
	missing[name] = true
	return nil
end

function Kit.Clone(name: string, parent: Instance, props: { [string]: any }): BasePart?
	local piece = Kit.Piece(name)
	if not piece then return nil end
	local new = piece:Clone()
	new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch, new.CastShadow = true, false, false, false, false
	for key, value in props do (new :: any)[key] = value end
	new.Parent = parent
	return new
end





local GLOW = 9
local Wire = {}
Wire.__index = Wire


function Kit.Wire(anchor: BasePart, count: number, colour: Color3, glow: boolean?, core: Color3?)
	local self = setmetatable({ Points = {} :: { Attachment }, Cores = {} :: { Beam }, Glows = {} :: { any } }, Wire)
	for i = 1, count + 1 do self.Points[i] = Make("Attachment", {}, anchor) end
	for i = 1, count do
		local props = { Attachment0 = self.Points[i], Attachment1 = self.Points[i + 1], FaceCamera = true, Segments = 1, LightEmission = 1, LightInfluence = 0, Brightness = 3, TextureSpeed = 0,
			TextureMode = Enum.TextureMode.Stretch, Color = ColorSequence.new(core or colour:Lerp(rgb(255, 255, 255), 0.5)), Enabled = false }
		self.Cores[i] = Make("Beam", props, anchor)
		if glow then
			local a, b = Make("Attachment", {}, anchor), Make("Attachment", {}, anchor)
			props.Attachment0, props.Attachment1, props.Texture, props.Brightness, props.Color = a, b, Kit.SOFT, 1.4, ColorSequence.new(colour)
			self.Glows[i] = { A = a, B = b, Beam = Make("Beam", props, anchor) }
		end
	end
	return self
end

function Wire.Off(self: any)
	for i, core in self.Cores do
		core.Enabled = false
		if self.Glows[i] then self.Glows[i].Beam.Enabled = false end
	end
end



function Wire.Set(self: any, points: { Vector3 }, wide: number, thin: number, solid: number, reach: number?)
	local count = #self.Cores
	if solid <= 0.02 or #points <= count then return self:Off() end
	local clear = NumberSequence.new(1 - math.clamp(solid, 0, 1))

	local long = (points[count + 1] - points[1]).Magnitude / count
	local faint = NumberSequence.new(1 - 0.5 * math.clamp(solid, 0, 1) * math.clamp(long / math.max((wide + thin) / 2 * GLOW, 0.01), 0.1, 1))
	for i, core: Beam in self.Cores do
		local on = i <= math.ceil((reach or 1) * count)
		local a, b = wide + (thin - wide) * (i - 1) / count, wide + (thin - wide) * i / count
		self.Points[i].Position, self.Points[i + 1].Position = points[i], points[i + 1]
		core.Enabled, core.Transparency, core.Width0, core.Width1 = on, clear, a, b
		local glow = self.Glows[i]
		if glow then
			local more = (points[i + 1] - points[i]) * 0.45
			glow.A.Position, glow.B.Position = points[i] - more, points[i + 1] + (if i < count then more else Vector3.zero)
			glow.Beam.Enabled, glow.Beam.Transparency, glow.Beam.Width0, glow.Beam.Width1 = on, faint, a * GLOW, b * GLOW
		end
	end
end


function Kit.Jagged(a: Vector3, b: Vector3, count: number, rough: number, seed: number): { Vector3 }
	local way = b - a
	local side = if math.abs(way.Unit.Y) > 0.9 then Vector3.xAxis else way.Unit:Cross(Vector3.yAxis).Unit
	local up = way.Unit:Cross(side)
	local points = { a }
	for i = 1, count - 1 do
		local far = way.Magnitude * rough
		points[i + 1] = a + way * ((i + 0.5 * (Kit.Chance(seed + i * 3) - 0.5)) / count) + side * (Kit.Chance(seed + i * 7) - 0.5) * 2 * far + up * (Kit.Chance(seed + i * 11) - 0.5) * 2 * far
	end
	points[count + 1] = b
	return points
end


local Arc = {}
Arc.__index = Arc
function Kit.Arc(anchor: BasePart, picture: string, colour: Color3, bright: number)
	local a, b = Make("Attachment", {}, anchor), Make("Attachment", {}, anchor)
	return setmetatable({ A = a, B = b, Picture = picture, Beam = Make("Beam", { Attachment0 = a, Attachment1 = b, Texture = picture, TextureMode = Enum.TextureMode.Wrap, TextureSpeed = 0, FaceCamera = true,
		LightEmission = 1, LightInfluence = 0, Brightness = bright, Segments = 6, Color = ColorSequence.new(colour), Enabled = false }, anchor) }, Arc)
end
function Arc.Off(self: any) self.Beam.Enabled = false end


function Arc.Set(self: any, a: Vector3, b: Vector3, wide: number, solid: number, tile: number, bow: Vector3?, flat: boolean?)
	local way = b - a
	local long = way.Magnitude
	if solid <= 0.02 or long < 0.1 or not Kit.Got[self.Picture] then return self:Off() end
	local beam: Beam = self.Beam
	local side = (bow or Vector3.zero) * 4 / 3
	local function Turned(x: Vector3): CFrame
		x = x.Unit
		local other = if math.abs(x.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
		local y = x:Cross(other).Unit
		return CFrame.fromMatrix(Vector3.zero, x, y)
	end
	self.A.CFrame, self.B.CFrame = Turned(way / 3 + side) + a, Turned(way / 3 - side) + b
	beam.CurveSize0, beam.CurveSize1 = (way / 3 + side).Magnitude, (way / 3 - side).Magnitude
	beam.TextureLength = long / math.max(math.round(long / tile), 1)
	beam.Width0, beam.Width1 = wide, wide
	beam.FaceCamera = not flat
	beam.Transparency = NumberSequence.new(1 - math.clamp(solid, 0, 1))
	beam.Enabled = true
end



local Cracks = {}
Cracks.__index = Cracks



function Kit.Cracks(anchor: BasePart, spot: CFrame, params: RaycastParams, rng: Random, low: boolean, long: NumberRange, wide: NumberRange, hot: ColorSequence, glow: Color3)
	local self = setmetatable({ List = {} :: { any }, Reach = 1, Hot = if wide.Max < 1 then 0.36 else 0.2 }, Cracks)
	local list = self.List
	local budget = if low then 40 else 100
	local function Point(): Attachment return Make("Attachment", {}, anchor) end
	local function Ground(at: Vector3): RaycastResult?
		return workspace:Raycast(at + V(0, 5, 0), V(0, -10, 0), params)
	end
	local function Run(from: Vector3, angle: number, far: number, length: number, wide: number, branch: boolean)
		local at, turn, zig = from, angle, if rng:NextNumber() < 0.5 then 1 else -1
		while length > 0 and #list < budget do
			zig = -zig
			turn = angle + zig * rng:NextNumber(0.1, 0.75)
			local step = rng:NextNumber(4, 10)
			local goal = at + V(math.cos(turn) * step, 0, math.sin(turn) * step)
			if workspace:Raycast(at + V(0, 1.6, 0), goal - at, params) then return end
			local hit = Ground(goal)
			if not hit or hit.Normal.Y < 0.9 then return end
			local next = hit.Position + V(0, 0.09, 0)
			local along = next - at
			if math.abs(along.Y) > 1.3 then return end

			local frame = CFrame.fromMatrix(Vector3.zero, along.Unit, along.Unit:Cross(hit.Normal))
			local a = Make("Attachment", { CFrame = spot:ToObjectSpace(frame + at) }, anchor)
			local b = Make("Attachment", { CFrame = spot:ToObjectSpace(frame + next) }, anchor)
			local over = math.max(wide * (length / (length + step)) * rng:NextNumber(0.75, 1.25), 0.25)
			local function Strip(extra: number, picture: string, colour: ColorSequence, emission: number, z: number, from: Attachment, to: Attachment)
				return Make("Beam", { Attachment0 = from, Attachment1 = to, FaceCamera = false, Segments = 1, Texture = picture, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightInfluence = 0,
					LightEmission = emission, Color = colour, Width0 = wide * extra, Width1 = over * extra, ZOffset = z, Enabled = false }, anchor)
			end

			local ga, gb = Point(), Point()
			if #list % 12 == 11 then task.wait() end
			table.insert(list, { GlowA = ga, GlowB = gb, From = far, To = far + step, A = a, B = b, Start = a.CFrame.Position, End = b.CFrame.Position, Way = a.CFrame.Rotation, Stood = a.CFrame.Rotation * CFrame.Angles(math.pi / 2, 0, 0), Near = math.min(V(a.CFrame.X, 0, a.CFrame.Z).Magnitude, V(b.CFrame.X, 0, b.CFrame.Z).Magnitude), Wide = wide, Over = over,
				Gap = Strip(1, "", ColorSequence.new(rgb(8, 3, 2)), 0, 0, a, b), Core = Strip(self.Hot, "", hot, 1, 0.05, a, b), Glow = Strip(7, Kit.SOFT, ColorSequence.new(glow), 1, 0.1, ga, gb) })
			if branch and rng:NextNumber() < 0.4 then Run(next, turn + (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(0.6, 1.1), far + step, length * 0.45, over * 0.7, false) end
			at, far, wide = next, far + step, over
			length -= step
		end
	end
	local count = if low then 6 else 9
	for i = 1, count do
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / count * 2 * math.pi
		local start = (spot * CFrame.new(math.cos(angle) * 3, 0, math.sin(angle) * 3)).Position
		local hit = Ground(start)
		if hit then Run(hit.Position + V(0, 0.09, 0), angle, 3, rng:NextNumber(long.Min, long.Max), rng:NextNumber(wide.Min, wide.Max), true) end
	end
	for _, crack in list do self.Reach = math.max(self.Reach, crack.To) end
	return self
end



function Cracks.Draw(self: any, run: number, glow: number, hollow: number, dark: number?)
	local reached = run * self.Reach

	local level = math.floor(math.clamp(glow, 0, 1) * 25 + 0.5) / 25
	local open = math.floor(math.min(1, math.max(level * 1.4, dark or 0)) * 25 + 0.5) / 25
	for _, crack in self.List do
		local share = math.clamp((reached - crack.From) / (crack.To - crack.From), 0, 1)
		local on = share > 0.02 and open > 0 and crack.Near >= hollow
		local hot = on and level > 0
		if on ~= crack.On or hot ~= crack.Hot then
			crack.On, crack.Hot = on, hot
			crack.Gap.Enabled, crack.Core.Enabled, crack.Glow.Enabled = on, hot, hot
		end
		if on and share ~= crack.Share then
			crack.Share = share
			local to = crack.Start:Lerp(crack.End, share)
			local half = (to - crack.Start) / 2
			crack.B.CFrame = crack.Way + to
			crack.GlowA.CFrame, crack.GlowB.CFrame = crack.Stood + (crack.Start - half), crack.Stood + (to + half)
		end
		if on and open ~= crack.Open then
			crack.Open = open
			crack.Gap.Width0, crack.Gap.Width1 = crack.Wide * open, crack.Over * open
			crack.Core.Width0, crack.Core.Width1 = crack.Wide * self.Hot * open, crack.Over * self.Hot * open
		end
		if hot and level ~= crack.Level then
			crack.Level = level
			crack.Core.Transparency = NumberSequence.new(1 - level)
			crack.Glow.Transparency = NumberSequence.new(1 - 0.4 * level)
		end
	end
end



export type Body = { Model: Model, Torso: BasePart, Limbs: { any }, Index: number, UserId: number, Home: CFrame?, Spot: CFrame?, Size: number }


function Kit.Body(model: Model): Body?
	local torso = model:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then return nil end
	local limbs = {}
	for _, part in model:GetChildren() do
		local rest = part:GetAttribute("Rest")
		if part:IsA("BasePart") and typeof(rest) == "CFrame" then
			table.insert(limbs, { Part = part, Name = part.Name, Side = if string.sub(part.Name, 1, 4) == "Left" then -1 else 1, Rest = rest,
				Joint = CFrame.new((rest * CFrame.new(0, part.Size.Y / 2 - part.Size.X / 2, 0)).Position) })
		end
	end
	return { Model = model, Torso = torso, Limbs = limbs, Index = model:GetAttribute("Index") :: number? or 1, UserId = model:GetAttribute("UserId") :: number? or 0,
		Home = model:GetAttribute("Home") :: CFrame?, Spot = model:GetAttribute("Spot") :: CFrame?, Size = 1 }
end


function Kit.Pose(body: Body, at: CFrame, size: number, turn: (string, number) -> CFrame)
	size = math.floor(size * 25 + 0.5) / 25
	if size ~= body.Size then
		body.Size = size
		body.Model:ScaleTo(size)
	end
	body.Torso.CFrame = at
	for _, limb in body.Limbs do
		local hang = limb.Joint * turn(limb.Name, limb.Side) * limb.Joint:Inverse() * limb.Rest
		limb.Part.CFrame = at * (hang.Rotation + hang.Position * size)
	end
end

return Kit
