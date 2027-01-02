


local LampSpots = require(script.Parent:WaitForChild("LampSpots"))

local LampGlow = {}

local BEAM = "rbxassetid://132241972081052"
local FLARE = "rbxassetid://128031649059147"
local GLOW = "rbxassetid://114457816403821"
local LAMP_IN = 0.85
local OUT = 0.15
local WIDE = 2.5


local KINDS = {
	Head = {
		Layers = { { FLARE, 24, 0.05 }, { GLOW, 2.2, 0.66 }, { GLOW, 4, 0.9 }, { GLOW, 6.5, 0.96 } },
		Beam = { Length = 28, Width = 8.5, Drop = 2.1, Clear = 0.55 },
	},
	Tail = {
		Layers = { { GLOW, 1.8, 0.5 }, { GLOW, 3.6, 0.8 } },
		Beam = { Length = 7, Width = 3.6, Drop = 0.5, Clear = 0.5 },
	},
	Turn = { Layers = { { GLOW, 0.7, 0.35 }, { GLOW, 1.7, 0.6 }, { GLOW, 3.6, 0.84 } } },
	Reverse = { Layers = { { GLOW, 0.7, 0.3 }, { GLOW, 2.4, 0.78 } } },
}

LampGlow.BEAM = BEAM

export type Lamp = { At: Attachment, Gui: BillboardGui, Images: { ImageLabel }, Beam: Beam?, Kind: any, Strength: number, Shown: number, Air: number?, Colour: Color3? }



function LampGlow.Spots(name: string, kind: string, parts: { BasePart }, body: CFrame): { CFrame }
	local spots: { CFrame } = {}
	local backwards = kind == "Tail"
	local way = if backwards then 1 else -1
	local turn = CFrame.Angles(0, if backwards then math.pi else 0, 0)
	local known = LampSpots[name]
	if known then
		local at = (known :: any)[kind]
		if not at then return spots end
		for _, side in if math.abs(at.X) > 0.3 then { -1, 1 } else { 1 } do
			table.insert(spots, body * CFrame.new(at.X * side, at.Y, at.Z + way * OUT) * turn)
		end
		return spots
	end
	for _, part in parts do
		local at, size = body:ToObjectSpace(part.CFrame), part.Size
		local wide = math.abs(at.XVector.X) * size.X + math.abs(at.YVector.X) * size.Y + math.abs(at.ZVector.X) * size.Z
		local deep = math.abs(at.XVector.Z) * size.X + math.abs(at.YVector.Z) * size.Y + math.abs(at.ZVector.Z) * size.Z
		local z = at.Z + way * (deep / 2 + 0.05)
		for _, side in if wide > WIDE then { -1, 1 } else { 0 } do
			local spot = Vector3.new(at.X + side * (wide / 2 - LAMP_IN), at.Y, z)
			local near = false
			for _, other in spots do near = near or (body:PointToObjectSpace(other.Position) - spot).Magnitude < 0.6 end
			if not near then table.insert(spots, body * CFrame.new(spot) * turn) end
		end
	end
	return spots
end

function LampGlow.New(parent: BasePart, spot: CFrame, name: string): Lamp
	local kind = KINDS[name]
	local at = Instance.new("Attachment")
	at.Name = name .. "Glow"
	at.Parent = parent
	at.WorldCFrame = spot
	local gui = Instance.new("BillboardGui")
	gui.Adornee, gui.LightInfluence, gui.Brightness = at, 0, if name == "Head" then 2 else 1
	local across = 0
	for _, layer in kind.Layers do across = math.max(across, layer[2]) end
	gui.Size, gui.StudsOffset, gui.MaxDistance, gui.Enabled = UDim2.fromScale(across, across), Vector3.new(0, 0, 0.6), 400, false
	local images = {}
	for _, layer in kind.Layers do
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency, image.Image = 1, layer[1]
		image.AnchorPoint, image.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(layer[2] / across, layer[2] / across)
		image.Parent = gui
		table.insert(images, image)
	end
	gui.Parent = at
	local beam
	if kind.Beam then
		local far = Instance.new("Attachment")
		far.Name = "BeamEnd"
		far.Parent = parent
		far.WorldCFrame = spot * CFrame.new(0, -kind.Beam.Drop, -kind.Beam.Length)
		beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = at, far, true, 1
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = BEAM, Enum.TextureMode.Stretch, 1, 0
		beam.Width0, beam.Width1 = kind.Beam.Width, kind.Beam.Width
		beam.LightEmission, beam.LightInfluence, beam.Enabled = 1, 0, false
		beam.Parent = at
	end
	return { At = at, Gui = gui, Images = images, Beam = beam, Kind = kind, Strength = -1, Shown = -1 }
end



local STEP = 0.03
function LampGlow.Set(lamp: Lamp, strength: number, color: Color3, eye: Vector3, air: number?)
	if strength <= 0 then
		if lamp.Strength == 0 then return end
		lamp.Strength, lamp.Gui.Enabled = 0, false
		if lamp.Beam then lamp.Beam.Enabled = false end
		return
	end
	local frame = lamp.At.WorldCFrame
	local facing = math.clamp((eye - frame.Position).Unit:Dot(frame.LookVector) * 1.1 + 0.15, 0, 1)
	local on, shown = facing > 0.02, strength * facing
	if lamp.Gui.Enabled ~= on then lamp.Gui.Enabled = on end
	if on and math.abs(shown - lamp.Shown) > STEP then
		lamp.Shown = shown
		for i, image in lamp.Images do image.ImageTransparency = 1 - (1 - lamp.Kind.Layers[i][3]) * shown end
	end
	local beam = lamp.Beam
	local thick = air or strength
	if beam and lamp.Air ~= thick then
		lamp.Air = thick
		beam.Transparency = NumberSequence.new(1 - (1 - lamp.Kind.Beam.Clear) * thick)
	end
	if beam and beam.Enabled ~= (thick > 0) then beam.Enabled = thick > 0 end
	if lamp.Colour ~= color then
		lamp.Colour = color
		for _, image in lamp.Images do image.ImageColor3 = color end
		if beam then beam.Color = ColorSequence.new(color) end
	end
	lamp.Strength = strength
end

return LampGlow
