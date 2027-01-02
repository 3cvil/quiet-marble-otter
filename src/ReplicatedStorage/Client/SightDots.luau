

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SightDots = {}

local COLOR = Color3.fromRGB(245, 245, 245)
local BLACK = Color3.fromRGB(12, 12, 13)

local PAINT = Color3.fromRGB(196, 194, 186)
local PAINT_SOLID = 0.7
local PAINT_LIT = 0.6
local GLOW = 1.9

local PLAIN = { { GLOW, 0.07, COLOR }, { 1.45, 0.12, COLOR }, { 1, 1, COLOR } }
local SURROUND = { { GLOW, 0.07, COLOR }, { 1.3, 1, BLACK }, { 1, 1, COLOR } }
local CLEAR = 0.012
local PISTOL_EYE = 1.35
local UNDER = 0.65









local GUNS = {
	["AK-74U"] = { Size = 0.0032, Front = 0.98, Drop = 0.002, Surround = true },
	AKMS = { Size = 0.0032, Front = 2.355, Drop = 0.002, Surround = true },
	["AR-15"] = { Size = 0.0032, Front = 2.05, Drop = 0.0021, Surround = true },
	["Benelli M4"] = { Size = 0.0036, Front = 4.15, Drop = 0.0023 },
	["Beretta M9A3"] = { Size = 0.0068, Front = 1.169, Side = 0.033, Rear = -0.062, Drop = 0.0042 },
	["CZ-75"] = { Size = 0.0048, Front = 1.2, Side = 0.031, Rear = -0.145, Drop = 0.0031 },
	["Desert Eagle"] = { Size = 0.0035, Front = 1.262, Side = 0.026, Rear = -0.276, Drop = 0.0025 },
	["Double Barrel"] = { Size = 0.0075, Bead = true },
	Draco = { Size = 0.0032, Front = 1.11, Side = 0.02, Rear = -0.688, Drop = 0.0022 },
	["FN 5-7"] = { Size = 0.0063, Front = 0.935, Side = 0.027, Rear = -0.208, Drop = 0.004 },
	["Flare Gun"] = { Size = 0.0075, Bead = true },
	["Glock 17"] = { Size = 0.0072, Front = 1.163, Side = 0.031, Rear = -0.228, Drop = 0.005 },
	["Glock 19"] = { Size = 0.0056, Front = 0.822, Side = 0.028, Rear = -0.158, Drop = 0.0037 },
	["Glock 19 Switch"] = { Size = 0.0056, Front = 0.822, Side = 0.028, Rear = -0.157, Drop = 0.0037 },
	["M1 Garand"] = { Size = 0.0032, Front = 4.43, Drop = 0.0021, Surround = true },
	M1911 = { Size = 0.0034, Front = 1.135, Drop = 0.0023 },
	M249 = { Size = 0.0032, Front = 2.07, Drop = 0.0026, Surround = true },
	M4A1 = { Size = 0.0032, Front = 1.77, Drop = 0.0024, Surround = true },
	MG42 = { Size = 0.0032, Front = 2.376, Side = 0.024, Rear = 0.267, Drop = 0.0022, Surround = true },
	MP5K = { Size = 0.0032, Front = 0.827, Drop = 0.002 },
	MP7 = { Size = 0.0033, Front = 1.34, Drop = 0.002 },
	["Micro Uzi"] = { Size = 0.0026, Front = 0.465, Drop = 0.0013 },
	["Mini Uzi"] = { Size = 0.0034, Front = 0.672, Drop = 0.0018 },
	P320 = { Size = 0.0072, Front = 0.774, Side = 0.034, Rear = -0.323, Drop = 0.0044 },
	P90 = { Size = 0.0045, Front = 1.366, Drop = 0, Post = 0.06 },
	["Ruger 10/22"] = { Size = 0.0032, Front = 2.489, Drop = 0.0021, Surround = true },
	["S&W 500"] = { Size = 0.005, Front = 2.037, Side = 0.0277, Rear = 0.422, Drop = 0.0038 },
	["Sawed-Off 870"] = { Size = 0.0075, Bead = true },
	["Scrap Pistol"] = { Size = 0.0052, Front = 0.95, Side = 0.022, Rear = -0.09, Drop = 0.0035 },
	Shockwave = { Size = 0.0075, Bead = true },
	["Skorpion EVO"] = { Size = 0.0035, Front = 0.412, Drop = 0.0029 },
	["USP Compact"] = { Size = 0.0054, Front = 0.849, Side = 0.024, Rear = -0.384, Drop = 0.0038 },
	["Walther PPK"] = { Size = 0.0052, Front = 0.95, Side = 0.022, Rear = -0.09, Drop = 0.0035 },
	["Winchester 94"] = { Size = 0.0032, Front = 3.45, Drop = 0.002 },
}
local OTHER = { Size = 0.005 }

local BEAD = 0.042
local STEM = 0.016
local POST = 0.012
local STEM_DOWN = 0.055

local function Circle(parent: Instance, scale: number, solid: number, color: Color3, z: number): ImageLabel
	local circle = Instance.new("ImageLabel")
	circle.AnchorPoint, circle.Position, circle.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(scale, scale)
	circle.BackgroundTransparency, circle.ImageTransparency, circle.ZIndex = 1, 1 - solid, z
	circle.Image, circle.ImageColor3 = "rbxasset://textures/smallWhiteCircle.png", color
	circle.Parent = parent
	return circle
end

local function Piece(name: string, shape: Enum.PartType, size: Vector3, model: Model): Part
	local part = Instance.new("Part")
	part.Name, part.Shape, part.Size = name, shape, size
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Color, part.Material = BLACK, Enum.Material.Metal
	part.Parent = model
	return part
end



local function Dot(model: Model, looks)
	local part = Piece("SightDot", Enum.PartType.Block, Vector3.one * 0.05, model)
	part.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.LightInfluence, gui.Adornee, gui.Face, gui.Active = 0, part, Enum.NormalId.Front, false
	gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(64, 64)
	local rings = {}
	for i, ring in looks do rings[i] = { Circle(gui, ring[1] / GLOW, ring[2], ring[3], i), ring[2], ring[3] } end
	gui.Parent = part
	return { Part = part, Gui = gui, Rings = rings }
end


local function Light(dots, aimed: number)
	aimed = math.clamp(aimed, 0, 1)
	aimed = aimed * aimed * (3 - 2 * aimed)
	if dots.Lit == aimed then return end
	dots.Lit = aimed
	for _, dot in { dots.Front, table.unpack(dots.Rear) } do
		dot.Gui.LightInfluence = PAINT_LIT * (1 - aimed)
		for _, ring in dot.Rings do
			local circle: ImageLabel, solid: number, color: Color3 = ring[1], ring[2], ring[3]
			local rest = if color == BLACK then solid elseif solid == 1 then PAINT_SOLID else 0
			circle.ImageTransparency = 1 - (rest + (solid - rest) * aimed)
			if color ~= BLACK then circle.ImageColor3 = PAINT:Lerp(color, aimed) end
		end
	end
end

local function Show(dot, at: Vector3, eye: Vector3, size: number)
	dot.Part.CFrame = CFrame.lookAt(at, eye)
	local across = Vector3.new(size * GLOW, size * GLOW, 0.001)
	if not dot.Part.Size:FuzzyEq(across, 1e-5) then dot.Part.Size = across end
end


function SightDots.Make(tool: Tool, handle: BasePart, model: Model)
	local front, rear = tool:GetAttribute("SightFront"), tool:GetAttribute("Sight")
	if typeof(front) ~= "Vector3" or typeof(rear) ~= "Vector3" then return nil end
	local sights = GUNS[((tool:GetAttribute("SaveId") or tool.Name):gsub(" %- .*", ""))] or OTHER

	local motor = not sights.Bead and tool:GetAttribute("Hold") ~= "Rifle" and handle:FindFirstChild("Slide")
	local slide = motor and motor:IsA("Motor6D") and motor.Part1 or nil

	local stock = ReplicatedStorage.Tools.Weapons:FindFirstChild(tool.Name)
	local stockMotor = slide and stock and stock:FindFirstChild("Handle") and stock.Handle:FindFirstChild("Slide")
	local closed = if stockMotor and stockMotor:IsA("Motor6D") then stockMotor.C0 * stockMotor.C1:Inverse()
		elseif slide then handle.CFrame:ToObjectSpace(slide.CFrame) else CFrame.identity
	return {
		Handle = handle, Slide = slide, SlideRest = closed:Inverse(),
		Size = sights.Size, Side = sights.Side,
		Drop = sights.Drop or if sights.Bead then 0 else sights.Size * UNDER,
		Front = Dot(model, if sights.Surround then SURROUND else PLAIN), FrontZ = sights.Front or front.Z - (if sights.Bead then BEAD / 2 else 0), RearZ = sights.Rear or rear.Z,
		Rear = if sights.Side then { Dot(model, PLAIN), Dot(model, PLAIN) } else {},
		Tip = front, Pistol = tool:GetAttribute("Hold") ~= "Rifle",
		Bead = if sights.Bead then Piece("SightBead", Enum.PartType.Ball, Vector3.one * BEAD, model) else nil,
		Stem = if sights.Bead then Piece("SightStem", Enum.PartType.Cylinder, Vector3.new(STEM_DOWN, STEM, STEM), model) else nil,
		Post = if sights.Post then Piece("SightPost", Enum.PartType.Block, Vector3.new(sights.Post, POST, POST), model) else nil,
	}
end



local function Row(dots, sight: Vector3, relief: number): (Vector3, Vector3, number, number)
	local line = (dots.Tip - sight).Unit
	local length = (dots.Tip - sight).Magnitude
	local grown = if dots.Pistol then (PISTOL_EYE + length) / (relief + length) else 1
	local down = (Vector3.xAxis - line * line.X).Unit
	return sight - line * relief, line + down * dots.Drop * grown, relief + (dots.FrontZ - CLEAR - sight.Z) / line.Z, grown
end


function SightDots.Mark(dots, sight: Vector3, relief: number): Vector3
	local eye, way, away = Row(dots, sight, relief)
	return eye + way * away
end



function SightDots.Place(dots, gun: CFrame, sight: Vector3, relief: number, aimed: number)
	Light(dots, aimed)
	if dots.Slide then gun *= dots.Handle.CFrame:ToObjectSpace(dots.Slide.CFrame) * dots.SlideRest end

	if dots.Bead then
		dots.Bead.CFrame = gun * CFrame.new(dots.Tip)
		dots.Stem.CFrame = gun * CFrame.new(dots.Tip + Vector3.xAxis * STEM_DOWN / 2)
	end
	local eye, way, away, grown = Row(dots, sight, relief)
	local size = dots.Size * grown
	local from = workspace.CurrentCamera.CFrame.Position
	Show(dots.Front, gun * (eye + way * away), from, size * away)
	if dots.Post then dots.Post.CFrame = gun * CFrame.new(eye + way * (away + CLEAR) + Vector3.xAxis * dots.Post.Size.X / 2) end
	local line = (dots.Tip - sight).Unit
	local across = Vector3.xAxis:Cross(line).Unit
	local behind = (dots.RearZ - CLEAR - sight.Z) / line.Z
	local near = relief + behind

	local measured = if dots.Pistol then PISTOL_EYE else relief
	local out = dots.Side and dots.Side * (measured + behind) / measured
	for i, dot in dots.Rear do
		local side = if i == 1 then out else -out
		Show(dot, gun * (eye + way * near + across * side), from, size * near)
	end
end



local WORLD_RELIEF = 0.8
local WORLD_RANGE = 45
local WORLD_LEAST = 1.6
function SightDots.OnGun(tool: Tool): ({ BillboardGui }?, (() -> ())?)
	local handle = tool:FindFirstChild("Handle")
	local sight = tool:GetAttribute("Sight")
	if not (handle and handle:IsA("BasePart")) or typeof(sight) ~= "Vector3" then return nil end
	local spare = Instance.new("Model")
	local dots = SightDots.Make(tool, handle, spare)
	spare:Destroy()
	if not dots then return nil end
	local host: BasePart, rest = dots.Slide or handle, if dots.Slide then dots.SlideRest else CFrame.identity
	local shown, made = {}, {}
	local function Put(at: Vector3, size: number)
		local spot = Instance.new("Attachment")
		spot.Name = "SightDot"
		spot.Position = rest * at
		local gui = Instance.new("BillboardGui")
		gui.LightInfluence, gui.MaxDistance, gui.Adornee = PAINT_LIT, WORLD_RANGE, spot
		gui.Size = UDim2.new(size, WORLD_LEAST, size, WORLD_LEAST)
		Circle(gui, 1, PAINT_SOLID, PAINT, 1)
		gui.Parent = spot
		spot.Parent = host
		table.insert(shown, gui)
		table.insert(made, spot)
	end
	local relief = if dots.Pistol then PISTOL_EYE else WORLD_RELIEF
	local eye, way, away, grown = Row(dots, sight, relief)
	local foot = if dots.Post then Vector3.xAxis * dots.Post.Size.X else Vector3.zero
	Put(eye + way * away + foot, dots.Size * grown * away)
	if dots.Side then
		local line = (dots.Tip - sight).Unit
		local near = relief + (dots.RearZ - CLEAR - sight.Z) / line.Z
		local across = Vector3.xAxis:Cross(line).Unit * dots.Side
		for _, side in { 1, -1 } do Put(eye + way * near + across * side, dots.Size * grown * near) end
	end
	return shown, function()
		for _, spot in made do spot:Destroy() end
	end
end

return SightDots
