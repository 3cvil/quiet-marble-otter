--!strict

local Make = {}

Make.SOFT = "rbxassetid://114457816403821"
Make.DOT = "rbxasset://textures/particles/explosion01_implosion_main.dds"
Make.SMOKE = "rbxasset://textures/particles/smoke_main.dds"
Make.FLAMES = "rbxassetid://17703378809"
Make.LAVA = "rbxassetid://85630588610193"
Make.FORK = "rbxassetid://10944262193"
Make.RING = "rbxassetid://140214567112242"

function Make.New(class: string, props: { [string]: any }, parent: Instance?): any
	local new = Instance.new(class) :: any
	for key, value in props do new[key] = value end
	if parent then new.Parent = parent end
	return new
end


function Make.Part(name: string, size: Vector3, parent: Instance): BasePart
	return Make.New("Part", { Name = name, Size = size, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, parent)
end

function Make.Fades(...: number): NumberSequence
	local keys, given = {}, { ... }
	for i = 1, #given, 2 do table.insert(keys, NumberSequenceKeypoint.new(given[i], given[i + 1])) end
	return NumberSequence.new(keys)
end


function Make.Flat(parent: Instance, a: Attachment, b: Attachment, picture: string, colour: Color3, emission: number, bright: number, z: number): Beam
	return Make.New("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = false, Segments = 1, Texture = picture, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightInfluence = 0,
		LightEmission = emission, Brightness = bright, Color = ColorSequence.new(colour), ZOffset = z, Enabled = false }, parent)
end


function Make.Flames(parent: Instance, props: { [string]: any }): ParticleEmitter
	local all: { [string]: any } = { Name = "Flames", Texture = Make.FLAMES, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(14, 18), FlipbookStartRandom = true,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 140, 40)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 80, 16)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 8, 2)) }),
		LightInfluence = 0, LightEmission = 0.35, Brightness = 1.4, Transparency = Make.Fades(0, 1, 0.15, 0.15, 0.7, 0.35, 1, 1), EmissionDirection = Enum.NormalId.Top, Enabled = false }
	for key, value in props do all[key] = value end
	return Make.New("ParticleEmitter", all, parent)
end

return Make
