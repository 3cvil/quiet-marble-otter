--!strict






local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Blast = require(ReplicatedStorage.Client.Blast)

local Wreckage = {}

local V, rgb = Vector3.new, Color3.fromRGB
local SOFT, SMOKE = "rbxassetid://114457816403821", "rbxassetid://13346862770"
local CRASH = "rbxassetid://15912194324"
local STOREY = 11
local FAR, FAR_TOP = 380, 1100
local LOW = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local MOST = if LOW then 7 else 16
local THROWN = if LOW then 5 else 13
local ROOMS = { rgb(122, 112, 92), rgb(96, 110, 104), rgb(118, 92, 82), rgb(104, 104, 112), rgb(132, 122, 104) }



type Kept = { Shadow: boolean, On: { Instance } }
local hidden: { [BasePart]: Kept } = {}
local fresh: { { Part: BasePart, At: number } } = {}

local function Hide(part: Instance)
	if not part:IsA("BasePart") or hidden[part] then return end
	local kept: Kept = { Shadow = part.CastShadow, On = {} }
	hidden[part] = kept
	table.insert(fresh, { Part = part, At = os.clock() })
	part.LocalTransparencyModifier = 1
	part.CastShadow = false
	for _, thing in part:GetDescendants() do
		if thing:IsA("Decal") then
			thing.LocalTransparencyModifier = 1
		elseif (thing:IsA("LayerCollector") or thing:IsA("Light") or thing:IsA("ParticleEmitter") or thing:IsA("Beam")) and (thing :: any).Enabled then
			(thing :: any).Enabled = false
			table.insert(kept.On, thing)
		end
	end
end
local function Show(part: Instance)
	local kept = hidden[part :: BasePart]
	if not kept then return end
	hidden[part :: BasePart] = nil
	;(part :: BasePart).LocalTransparencyModifier = 0
	;(part :: BasePart).CastShadow = kept.Shadow
	for _, thing in part:GetDescendants() do
		if thing:IsA("Decal") then thing.LocalTransparencyModifier = 0 end
	end
	for _, thing in kept.On do (thing :: any).Enabled = true end
end
Wreckage.Hide, Wreckage.Show = Hide, Show

local EMPTY = rgb(12, 12, 13)
local panes: { [BasePart]: { Colour: Color3, Material: Enum.Material } } = {}
local function Look(pane: Instance, solid: number)
	for _, thing in pane:GetChildren() do
		if thing:IsA("Decal") then thing.LocalTransparencyModifier = solid end
	end
end
local function Blow(pane: Instance)
	if not pane:IsA("BasePart") or panes[pane] then return end
	panes[pane] = { Colour = pane.Color, Material = pane.Material }
	pane.Color, pane.Material = EMPTY, Enum.Material.SmoothPlastic
	Look(pane, 1)
end
local function Glaze(pane: Instance)
	local was = panes[pane :: BasePart]
	if not was then return end
	panes[pane :: BasePart] = nil

	if (pane :: BasePart).Color == EMPTY then (pane :: BasePart).Color, (pane :: BasePart).Material = was.Colour, was.Material end
	if not hidden[pane :: BasePart] then Look(pane, 0) end
end
Wreckage.Blow, Wreckage.Glaze = Blow, Glaze



type Bang = { At: Vector3, Reach: number, When: number, Left: number }
local bangs: { Bang } = {}
local THROW: { [string]: number } = { Rocket = 15, Shell = 17, Bomb = 38, Laser = 11, Slap = 6, Round = 2.5, Ram = 9, Nuke = 0 }


function Wreckage.Bang(at: Vector3, kind: string)
	table.insert(bangs, { At = at, Reach = (THROW[kind] or 12) + 6, When = os.clock(), Left = THROWN })
	if #bangs > 12 then table.remove(bangs, 1) end
end

local function Throw(now: number)
	for i = #bangs, 1, -1 do
		if now - bangs[i].When > 0.6 then table.remove(bangs, i) end
	end
	for i = #fresh, 1, -1 do
		local one = fresh[i]
		if now - one.At > 0.35 or #bangs == 0 and now - one.At > 0.1 or not one.Part.Parent then
			table.remove(fresh, i)
			continue
		end
		for _, bang in bangs do
			local size = one.Part.Size
			local long = math.max(size.X, size.Y, size.Z)
			if bang.Left <= 0 or long < 1.2 or long > 16 or (one.Part.Position - bang.At).Magnitude > bang.Reach + long / 2 then continue end
			table.remove(fresh, i)
			bang.Left -= 1
			local copy = one.Part:Clone()
			for _, thing in copy:GetDescendants() do
				if not (thing:IsA("Decal") or thing:IsA("SurfaceAppearance") or thing:IsA("SpecialMesh")) then thing:Destroy() end
			end
			for _, tag in copy:GetTags() do copy:RemoveTag(tag) end
			copy.LocalTransparencyModifier = 0
			copy.Anchored, copy.Parent = true, workspace.CurrentCamera
			if not Blast.Fling(copy, 52 - math.min(long, 14) * 1.6, 4 + math.random() * 3, {}) then copy:Destroy() end
			break
		end
	end
end



local function Chance(seed: number): () -> number
	local n = seed
	return function()
		n += 1
		local x = math.sin(n * 127.1 + 311.7) * 43758.5453
		return x - math.floor(x)
	end
end

local function Bit(class: string, size: Vector3, at: CFrame, colour: Color3, material: Enum.Material, parent: Instance): BasePart
	local new = Instance.new(class) :: BasePart
	new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch = true, false, false, false
	new.Size, new.CFrame, new.Color, new.Material = size, at, colour, material
	if new:IsA("Part") then new.TopSurface, new.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth end
	new.Parent = parent
	return new
end
local function Shade(colour: Color3, by: number): Color3
	return Color3.new(colour.R * by, colour.G * by, colour.B * by)
end


local lumps: { BasePart }? = nil
local function Lump(roll: () -> number, size: number, at: CFrame, colour: Color3, material: Enum.Material, parent: Instance)
	if not lumps then
		lumps = {}
		local pieces = ReplicatedStorage:FindFirstChild("ToyPieces")
		local rubble = pieces and pieces:FindFirstChild("Rubble")
		for _, piece in if rubble then rubble:GetChildren() else {} do
			if piece:IsA("BasePart") then table.insert(lumps :: any, piece) end
		end
	end
	local list = lumps :: { BasePart }
	at *= CFrame.Angles(roll() * 6.3, roll() * 6.3, roll() * 6.3)
	if #list == 0 then
		Bit(if roll() < 0.5 then "WedgePart" else "Part", V(size * (0.7 + roll() * 0.6), size * (0.4 + roll() * 0.5), size * (0.6 + roll() * 0.6)), at, colour, material, parent)
		return
	end
	local new = list[1 + math.floor(roll() * #list) % #list]:Clone()
	new.Size *= size / math.max(new.Size.X, new.Size.Y, new.Size.Z)
	new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch, new.CFrame = true, false, false, false, at
	new.Color, new.Material = colour, material
	new.Parent = parent
end

local function Soot(wide: number, high: number, at: CFrame, solid: number, parent: Instance)
	local film = Bit("Part", V(wide, high, 0.05), at, Color3.new(), Enum.Material.SmoothPlastic, parent)
	film.Transparency, film.CastShadow = 1, false
	local picture = Instance.new("Decal")
	picture.Texture, picture.Color3, picture.Transparency, picture.Face = SOFT, rgb(10, 9, 8), 1 - solid, Enum.NormalId.Front
	picture.Parent = film
end


local wall = RaycastParams.new()
wall.RespectCanCollide = true
local function Goes(face: CFrame, from: Vector3, way: Vector3, most: number): number
	for i = 1, 6 do
		local spot = face * (from + way * most * i / 6 + V(0, 0, -1.5))
		if not workspace:Raycast(spot, face.LookVector * -4, wall) then return most * (i - 1) / 6 end
	end
	return most
end


local beside = OverlapParams.new()
beside.RespectCanCollide, beside.MaxParts = true, 16
local function Corner(face: CFrame, x: number, high: number, deep: number): boolean
	for _, part in workspace:GetPartBoundsInBox(face * CFrame.new(x + math.sign(x) * 0.7, 0, 0), V(0.6, high * 0.5, deep * 0.4), beside) do
		if part.Size.Y > high * 0.3 then return false end
	end
	return true
end

local function Rod(from: Vector3, to: Vector3, parent: Instance)
	local rod = Bit("Part", V((to - from).Magnitude, 0.16, 0.16), CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0), rgb(74, 52, 40), Enum.Material.CorrodedMetal, parent) :: Part
	rod.Shape, rod.CastShadow = Enum.PartType.Cylinder, false
end

local function Bar(roll: () -> number, at: Vector3, way: Vector3, long: number, parent: Instance)
	local knee = at + way * long * 0.55
	Rod(at - way * 0.4, knee, parent)
	Rod(knee, knee + (way + V(roll() - 0.5, -0.9 * roll(), roll() - 0.5)).Unit * long * 0.5, parent)
end

local function Smoke(at: Vector3, wide: number, since: number, parent: Instance)
	if since > 40 then return end
	local holder = Bit("Part", V(wide, 0.5, 2), CFrame.new(at), Color3.new(), Enum.Material.SmoothPlastic, parent)
	holder.Transparency, holder.CastShadow = 1, false
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture, smoke.Rate, smoke.Lifetime = SMOKE, if LOW then 2 else 5, NumberRange.new(4, 6)
	smoke.FlipbookLayout, smoke.FlipbookMode, smoke.FlipbookStartRandom, smoke.FlipbookFramerate = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Random, true, NumberRange.new(0)
	smoke.Speed, smoke.SpreadAngle, smoke.Acceleration = NumberRange.new(4, 7), Vector2.new(12, 12), V(1.6, 1, 0.7)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, wide * 0.3), NumberSequenceKeypoint.new(1, wide * 1.3) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) })
	smoke.Color, smoke.LightInfluence, smoke.RotSpeed, smoke.Rotation = ColorSequence.new(rgb(48, 44, 42)), 1, NumberRange.new(-20, 20), NumberRange.new(0, 360)
	smoke.Parent = holder
	task.delay(math.max(40 - since, 0.1), function() smoke.Enabled = false end)
end

local ground = RaycastParams.new()
ground.RespectCanCollide = true

local function Heap(roll: () -> number, foot: Vector3, along: Vector3, out: Vector3, wide: number, count: number, colour: Color3, material: Enum.Material, parent: Instance)
	for _ = 1, count do
		local near = roll() ^ 1.6
		local spot = foot + along * (roll() - 0.5) * wide * 1.2 + out * (0.4 + near * 7)
		local hit = workspace:Raycast(spot + V(0, 3, 0), V(0, -26, 0), ground)
		if not hit then continue end
		local size = (0.7 + roll() * 2.4) * (1 - near * 0.5)
		local brick = roll() < 0.7
		Lump(roll, size, CFrame.new(hit.Position + V(0, size * (0.12 + 0.3 * (1 - near) * roll()), 0)), Shade(if brick then colour else rgb(128, 122, 114), 0.5 + roll() * 0.4), if brick then material else Enum.Material.Concrete, parent)
	end
end


local function Crash(roll: () -> number, frame: CFrame, size: Vector3, colour: Color3, material: Enum.Material, parent: Instance)
	local wide = math.min(size.X, size.Z)
	local holder = Bit("Part", V(size.X, 1, size.Z), frame * CFrame.new(0, -size.Y / 2 + 1, 0), Color3.new(), Enum.Material.SmoothPlastic, parent)
	holder.Transparency, holder.CastShadow = 1, false
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.Rate, dust.Lifetime = SMOKE, 0, NumberRange.new(2.5, 5)
	dust.FlipbookLayout, dust.FlipbookMode, dust.FlipbookStartRandom, dust.FlipbookFramerate = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Random, true, NumberRange.new(0)
	dust.Speed, dust.SpreadAngle, dust.Drag, dust.Acceleration = NumberRange.new(10, 26), Vector2.new(85, 85), 1.6, V(0.6, 1.4, 0.4)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, wide * 0.25), NumberSequenceKeypoint.new(1, wide * 0.8) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.Color, dust.LightInfluence, dust.RotSpeed, dust.Rotation = ColorSequence.new(rgb(150, 140, 128)), 1, NumberRange.new(-25, 25), NumberRange.new(0, 360)
	dust.Parent = holder
	dust:Emit(if LOW then 12 else 30)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = CRASH, 2, 0.75 + roll() * 0.15
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 40, 700
	sound.Parent = holder
	sound:Play()
	for _ = 1, if LOW then 5 else 14 do
		local lump = Bit("Part", V(1.5 + roll() * 4, 1 + roll() * 3, 1 + roll() * 2), frame * CFrame.new((roll() - 0.5) * size.X, (roll() - 0.2) * math.min(size.Y, 30), (roll() - 0.5) * size.Z) * CFrame.Angles(roll() * 6, roll() * 6, 0), Shade(colour, 0.6 + roll() * 0.3), material, workspace.CurrentCamera)
		if not Blast.Fling(lump, 16 + roll() * 14, 5 + roll() * 3, {}) then lump:Destroy() end
	end
end



local function FallenRoof(roll: () -> number, frame: CFrame, size: Vector3, share: number, colour: Color3, material: Enum.Material, model: Instance)
	local step = 3 / share
	for _, edge in { { V(1, 0, 0), size.X, size.Z / 2 }, { V(-1, 0, 0), size.X, -size.Z / 2 }, { V(0, 0, 1), size.Z, size.X / 2 }, { V(0, 0, -1), size.Z, -size.X / 2 } } :: { any } do
		local way: Vector3, long: number, off: number = edge[1], edge[2], edge[3]
		local out = if way.X ~= 0 then V(0, 0, math.sign(off)) else V(math.sign(off), 0, 0)
		for along = -long / 2 + step / 2, long / 2, step do
			local over = frame * (way * along + out * (math.abs(off) + 0.45) + V(0, size.Y / 2, 0))
			local hit = workspace:Raycast(over, V(0, -size.Y - 12, 0), ground)
			if not hit or hit.Position.Y < over.Y - size.Y - 8 then continue end
			local tall = 0.4 + roll() ^ 2 * 2.4
			local turn = CFrame.lookAlong(hit.Position + V(0, tall / 2 - 0.1, 0), frame:VectorToWorldSpace(out))
			Bit(if roll() < 0.4 then "WedgePart" else "Part", V(step * (0.6 + roll() * 0.4), tall, 1), turn, Shade(colour, 0.55 + roll() * 0.3), material, model)
			if roll() < 0.28 * share then

				local from, floor = hit.Position + frame:VectorToWorldSpace(-out) * 0.6, frame.Position.Y - size.Y / 2 - 10
				local to = from + frame:VectorToWorldSpace(-out * (6 + roll() * 6) + way * (roll() - 0.5) * 5)
				local under = workspace:Raycast(to, V(0, -40, 0), ground)
				to = V(to.X, if under then under.Position.Y + 0.4 else floor, to.Z)
				Bit("Part", V(0.7, 1, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), Shade(rgb(104, 82, 60), 0.6 + roll() * 0.4), Enum.Material.Wood, model)
			end
		end
	end
	for _ = 1, math.floor(26 * share) do
		local over = frame * V((roll() - 0.5) * size.X * 0.9, 0, (roll() - 0.5) * size.Z * 0.9)
		local hit = workspace:Raycast(over, V(0, -60, 0), ground)
		if not hit then continue end
		local size = 1 + roll() ^ 2 * 4
		if roll() < 0.35 then
			Bit("Part", V(2 + roll() * 5, 0.4, 1.5 + roll() * 3), CFrame.new(hit.Position + V(0, 0.5, 0)) * CFrame.Angles((roll() - 0.5) * 0.7, roll() * 6, (roll() - 0.5) * 0.7), rgb(66, 62, 60), Enum.Material.Concrete, model)
		else
			Lump(roll, size, CFrame.new(hit.Position + V(0, size * 0.2, 0)), Shade(colour, 0.5 + roll() * 0.4), material, model)
		end
	end
end


function Wreckage.Dress(mark: BasePart, share: number, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Wreckage"
	local out: Vector3 = mark:GetAttribute("Out") :: Vector3? or Vector3.zAxis
	local thin, low = mark:GetAttribute("Thin") == true, mark:GetAttribute("Low") :: number? or 0
	local colour: Color3 = mark:GetAttribute("Colour") :: Color3? or rgb(120, 70, 55)
	local looks = mark:GetAttribute("Looks")
	local material = Enum.Material.Brick
	if type(looks) == "string" then pcall(function() material = (Enum.Material :: any)[looks] end) end
	local at = mark.Position
	local roll = Chance(math.floor(at.X * 3 + at.Y * 7 + at.Z * 13) % 9973)
	local since = workspace:GetServerTimeNow() - (mark:GetAttribute("At") :: number? or 0)

	local kind = mark:GetAttribute("Kind")
	if kind == "Fall" and since < 1.5 then
		model.Parent = parent
		Crash(roll, mark.CFrame, mark.Size, colour, material, model)
	end
	if thin and math.abs(out.Y) > 0.5 then
		if kind == "Fall" then
			FallenRoof(roll, mark.CFrame, mark.Size, share, colour, material, model)
			Smoke(mark.Position, math.min(mark.Size.X, mark.Size.Z) * 0.4, since, model)
			model.Parent = parent
			return model
		end

		local size = mark.Size
		for _, edge in { { V(1, 0, 0), size.X, V(0, 0, 1), size.Z / 2 }, { V(1, 0, 0), size.X, V(0, 0, -1), size.Z / 2 }, { V(0, 0, 1), size.Z, V(1, 0, 0), size.X / 2 }, { V(0, 0, 1), size.Z, V(-1, 0, 0), size.X / 2 } } :: { any } do
			local way: Vector3, long: number, side: Vector3, off: number = edge[1], edge[2], edge[3], edge[4]
			local step = math.max(1.8 / share, long / 14)
			for along = -long / 2 + step / 2, long / 2, step do
				local reach, droop = 0.8 + roll() ^ 2 * 3.4, if roll() < 0.3 then 0.3 + roll() * 0.9 else roll() * 0.12
				local at = CFrame.lookAlong(mark.CFrame * (way * along + side * (off + 0.3)), mark.CFrame:VectorToWorldSpace(-side)) * CFrame.Angles(-droop, 0, 0)
				Bit("Part", V(step * (0.6 + roll() * 0.45), size.Y * (0.5 + roll() * 0.4), reach), at * CFrame.new(0, 0, -reach / 2), Shade(if roll() < 0.35 then rgb(120, 96, 70) else colour, 0.5 + roll() * 0.3), if roll() < 0.35 then Enum.Material.Wood else material, model)
			end
		end
		Smoke(mark.Position, math.min(size.X, 12) * 0.5, since, model)
		model.Parent = parent
		return model
	end
	if out.Y > 0.5 then

		local frame, size = mark.CFrame, mark.Size
		local base = -size.Y / 2
		Bit("Part", V(size.X - 0.4, 0.12, size.Z - 0.4), frame * CFrame.new(0, base + 0.05, 0), rgb(70, 66, 62), Enum.Material.Concrete, model)
		for _, edge in { { V(1, 0, 0), size.X, size.Z / 2 }, { V(-1, 0, 0), size.X, -size.Z / 2 }, { V(0, 0, 1), size.Z, size.X / 2 }, { V(0, 0, -1), size.Z, -size.X / 2 } } :: { any } do
			local way: Vector3, long: number, off: number = edge[1], edge[2], edge[3]
			local side = if way.X ~= 0 then V(0, 0, off - math.sign(off) * 0.6) else V(off - math.sign(off) * 0.6, 0, 0)
			local step = math.max(3.2 / share, long / 20)
			local tall = roll() * 5
			for along = -long / 2 + step / 2, long / 2 - step / 2 + 0.01, step do
				tall = math.clamp(tall + (roll() - 0.5) * 6, 0.4, math.clamp(size.Y * 0.7, 0.4, 10))
				local spot = frame * CFrame.new(side + way * (along * math.sign(way.X + way.Z)) + V(0, base + tall / 2, 0)) * CFrame.Angles(0, if way.X ~= 0 then 0 else math.pi / 2, 0)
				Bit("Part", V(step + 0.02, tall, 1.2), spot, Shade(colour, 0.55 + roll() * 0.3), material, model)
				Bit("WedgePart", V(1.2, 1 + roll() * 3, step), spot * CFrame.new(0, tall / 2 + 0.5, 0) * CFrame.Angles(0, if roll() < 0.5 then math.pi / 2 else -math.pi / 2, 0), Shade(colour, 0.5 + roll() * 0.3), material, model)
			end
		end
		for _ = 1, math.floor(10 * share) do
			local spot = (frame * CFrame.new((roll() - 0.5) * size.X * 0.85, base + 0.2, (roll() - 0.5) * size.Z * 0.85)).Position
			if roll() < 0.45 then Bar(roll, spot, V(roll() - 0.5, 1.4, roll() - 0.5).Unit, 4 + roll() * 6, model)
			else Lump(roll, 1.5 + roll() * 3.5, CFrame.new(spot + V(0, 0.5, 0)), Shade(colour, 0.5 + roll() * 0.3), material, model) end
		end
		Smoke((frame * CFrame.new(0, base + 1, 0)).Position, math.min(size.X, size.Z) * 0.5, since, model)
		model.Parent = parent
		return model
	end


	local face = CFrame.lookAlong(at, out)
	local size = mark.CFrame:VectorToObjectSpace(face.RightVector):Abs()
	local wide, high = size:Dot(mark.Size), mark.Size.Y
	local deep = mark.CFrame:VectorToObjectSpace(out):Abs():Dot(mark.Size)
	local front = -deep / 2
	local through, scar = mark:GetAttribute("Through") == true, kind == "Scar"
	local open = { [-1] = not thin and Corner(face, -wide / 2, high, deep), [1] = not thin and Corner(face, wide / 2, high, deep) }

	if not thin then

		local from = low
		while from < low + high - 0.1 do
			local floor = math.floor(from / STOREY + 0.001)
			local to = math.min((floor + 1) * STOREY, low + high)
			local paint, y, tall = ROOMS[1 + math.floor(roll() * #ROOMS) % #ROOMS], (from + to) / 2 - low - high / 2, to - from
			if not through then Bit("Part", V(wide, tall, 0.12), face * CFrame.new(0, y, deep / 2 - 0.08), Shade(paint, 0.8), Enum.Material.Plaster, model) end
			for _, side in { -1, 1 } do
				if open[side] then continue end
				Bit("Part", V(0.12, tall, deep), face * CFrame.new(side * (wide / 2 - 0.08), y, 0), Shade(paint, 0.62), Enum.Material.Plaster, model)
			end
			if tall > 7 and not through then
				Bit("Part", V(3, 6.6, 0.1), face * CFrame.new((roll() - 0.5) * math.max(wide - 5, 0), y - tall / 2 + 3.4, deep / 2 - 0.18), rgb(16, 14, 13), Enum.Material.SmoothPlastic, model)
			end
			if to < low + high - 0.1 then
				local count = math.clamp(math.floor(wide / 4 * share), 2, if LOW then 4 else 7)
				for i = 1, count do
					local reach = deep * (0.35 + roll() * 0.55)
					local x = (i - 0.5) / count * wide - wide / 2
					Bit("Part", V(wide / count + 0.02, 0.9, reach), face * CFrame.new(x, to - low - high / 2, deep / 2 - reach / 2) * CFrame.Angles(math.rad(-roll() * 5), 0, 0), rgb(116, 110, 102), Enum.Material.Concrete, model)
					if roll() < 0.8 then Bar(roll, (face * CFrame.new(x, to - low - high / 2, deep / 2 - reach)).Position, out, 1.5 + roll() * 2, model) end
				end
			end
			from = to
		end
		Bit("Part", V(wide, 0.12, deep), face * CFrame.new(0, high / 2 - 0.08, 0), rgb(48, 44, 41), Enum.Material.Concrete, model)
		Bit("Part", V(wide, 0.12, deep), face * CFrame.new(0, -high / 2 + 0.08, 0), rgb(74, 66, 58), Enum.Material.WoodPlanks, model)
	end

	if scar then

		for i = 0, 2 do
			local turn = CFrame.Angles(0, 0, i * 0.52 + roll() * 0.2)
			Bit("Part", V(wide * (0.72 - i * 0.06), high * (0.72 - i * 0.06), 0.1), face * CFrame.new(0, 0, front + 0.14 - i * 0.03) * turn, rgb(34 - i * 6, 31 - i * 6, 29 - i * 6), Enum.Material.Slate, model)
		end
		for i = 1, math.floor(7 * share) do
			local turn, long = i / 7 * 6.3 + roll() * 0.6, math.min(wide, high) * (0.12 + roll() * 0.16)
			local crack = Bit("Part", V(long, 0.12 + roll() * 0.14, 0.06), face * CFrame.new(0, 0, front + 0.13) * CFrame.Angles(0, 0, turn) * CFrame.new(math.min(wide, high) * 0.4 + long / 2, 0, 0) * CFrame.Angles(0, 0, (roll() - 0.5) * 0.7), rgb(26, 24, 22), Enum.Material.SmoothPlastic, model)
			crack.CastShadow = false
		end
	end


	local step = math.max(1.9 / share, (wide + high) / 24)
	local thick = if thin then 1.15 else 1.5
	local function Tooth(x: number, y: number, turn: number, on: CFrame?)

		local length = 0.7 + roll() ^ 2 * 2.6
		local across, deepness = step * (0.95 + roll() * 0.3), thick * (0.8 + roll() * 0.4)
		local down = math.abs(math.cos(turn)) < 0.1
		Bit(if roll() < 0.3 then "WedgePart" else "Part", if down then V(deepness, length, across) else V(deepness, across, length),
			(on or face * CFrame.new(0, 0, front)) * CFrame.new(x, y, thick / 2 - 0.12 - roll() * 0.12) * CFrame.Angles(0, 0, (if down then 0 else turn) + (roll() - 0.5) * 0.12) * CFrame.Angles(0, math.pi / 2, 0), Shade(colour, 0.62 + roll() * 0.3), material, model)
	end
	if scar then wide, high = wide * 0.76, high * 0.76 end
	for y = -high / 2 + step / 2, high / 2, step do
		if not open[-1] then Tooth(-wide / 2 + roll() * 0.5, y, 0) end
		if not open[1] then Tooth(wide / 2 - roll() * 0.5, y, math.pi) end
	end
	for side, gone in open do
		if not gone then continue end

		local round = CFrame.lookAlong((face * CFrame.new(side * wide / 2, 0, 0)).Position, face.RightVector * side)
		for y = -high / 2 + step / 2, high / 2, step do Tooth(side * (deep / 2 - roll() * 0.5), y, if side > 0 then math.pi else 0, round) end
		for x = -deep / 2 + step / 2, deep / 2, step do Tooth(x, high / 2 - roll() * 0.5, -math.pi / 2, round) end
	end
	for x = -wide / 2 + step / 2, wide / 2, step do
		Tooth(x, high / 2 - roll() * 0.5, -math.pi / 2)
		if low > 3 then Tooth(x, -high / 2 + roll() * 0.4, math.pi / 2) end
	end
	if through then
		local back = face * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, front)
		for y = -high / 2 + step / 2, high / 2, step do
			if not open[1] then Tooth(-wide / 2 + roll() * 0.5, y, 0, back) end
			if not open[-1] then Tooth(wide / 2 - roll() * 0.5, y, math.pi, back) end
		end
		for x = -wide / 2 + step / 2, wide / 2, step do Tooth(x, high / 2 - roll() * 0.5, -math.pi / 2, back) end
		Heap(roll, (back * CFrame.new(0, -high / 2, 0)).Position, face.RightVector, -out, wide, math.floor((5 + wide * 0.4) * share), colour, material, model)
	end


	local clean = if kind == "Ram" then 0.3 else 0.85
	local over = Goes(face, V(0, high / 2 + 0.6, front), V(0, 1, 0), high)
	local left, right = Goes(face, V(-wide / 2 - 0.6, 0, front), V(-1, 0, 0), wide * 0.52), Goes(face, V(wide / 2 + 0.6, 0, front), V(1, 0, 0), wide * 0.52)
	for side, reach in { [-1] = left, [1] = right } do
		local across = reach + wide * 0.28
		if reach > 1 then Soot(across, high + math.min(over, high * 0.25) * 2, face * CFrame.new(side * (wide / 2 + reach - across / 2), 0, front - 0.12), clean * 0.8, model) end
	end
	if over > 1 then
		local tall, across = over + high * 0.3, wide + math.min(left, right, wide * 0.25) * 2
		Soot(across, tall, face * CFrame.new(0, high / 2 + over - tall / 2, front - 0.14), clean, model)
	end
	Heap(roll, (face * CFrame.new(0, -high / 2, front)).Position, face.RightVector, out, wide, math.floor((8 + math.min(wide, 40) * 0.7) * share), colour, material, model)
	Smoke((face * CFrame.new(0, high * 0.3, front + 1)).Position, math.min(wide, 14) * 0.6, since, model)
	model.Parent = parent
	return model
end



local marks: { [BasePart]: boolean } = {}
local dressed: { [BasePart]: Model } = {}
local folder: Folder? = nil

local function Choose()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local here, near = camera.CFrame.Position, {}
	for mark in marks do
		local far = (mark.Position - here).Magnitude
		local top = (mark:GetAttribute("Out") :: Vector3? or Vector3.zero).Y > 0.5
		if far < (if top then FAR_TOP else FAR) then table.insert(near, { far * (if top then 0.4 else 1), mark }) end
	end
	table.sort(near, function(a: any, b: any) return a[1] < b[1] end)
	local want: { [BasePart]: boolean } = {}
	for i = 1, math.min(#near, MOST) do want[near[i][2] :: any] = true end
	for mark, model in dressed do
		if not want[mark] then
			dressed[mark] = nil
			model:Destroy()
		end
	end
	local home = folder
	if not home or not home.Parent then
		home = Instance.new("Folder")
		;(home :: Folder).Name = "Wreckage"
		;(home :: Folder).Parent = workspace
		folder = home
	end
	for mark in want do
		if not dressed[mark] then
			dressed[mark] = Wreckage.Dress(mark, if LOW then 0.55 else 1, home :: Folder)
			return
		end
	end
end

function Wreckage.Start()
	require(ReplicatedStorage.Client.FarCopies).Start()
	CollectionService:GetInstanceAddedSignal("Wrecked"):Connect(Hide)
	CollectionService:GetInstanceRemovedSignal("Wrecked"):Connect(Show)
	for _, part in CollectionService:GetTagged("Wrecked") do Hide(part) end
	CollectionService:GetInstanceAddedSignal("Blown"):Connect(Blow)
	CollectionService:GetInstanceRemovedSignal("Blown"):Connect(Glaze)
	for _, pane in CollectionService:GetTagged("Blown") do Blow(pane) end
	CollectionService:GetInstanceAddedSignal("MapHole"):Connect(function(mark) marks[mark :: BasePart] = true end)
	CollectionService:GetInstanceRemovedSignal("MapHole"):Connect(function(mark)
		marks[mark :: BasePart] = nil
		local model = dressed[mark :: BasePart]
		if model then
			dressed[mark :: BasePart] = nil
			model:Destroy()
		end
	end)
	for _, mark in CollectionService:GetTagged("MapHole") do marks[mark :: BasePart] = true end
	RunService.Heartbeat:Connect(function()
		if #fresh > 0 then Throw(os.clock()) end
		if next(marks) or next(dressed) then Choose() end
	end)
end

return Wreckage
