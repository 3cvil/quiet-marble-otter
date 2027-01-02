










local AssetService = game:GetService("AssetService") :: any
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarNet = {}



export type Net = { Ids: { number }, Points: { Vector3 }, Middle: Vector3, Half: Vector3, Nose: Nose, Scale: number }
export type Nose = { Tall: number, From: number, To: number }
export type Body = { Low: Vector3, High: Vector3, Cabin: { Low: Vector3, High: Vector3 }? }

local CELL = 1
local ROOM = 0.06
local BONNET, SCREEN = 0.4, 3
local EDGE = 0.02

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local SIDES = { { Y, X, -Z }, { X, -Z, Y }, { -X, Z, Y }, { -Z, -X, Y }, { Z, X, Y }, { -Y, X, Z } }


local function Spot(at: Vector3, half: Vector3): Vector2
	local x, z = at.X / half.X, at.Z / half.Z
	local rim = math.max(math.abs(x), math.abs(z))
	if at.Y <= -half.Y + 0.001 and rim < 0.999 then
		if rim < 0.001 then x, rim = 1, 1 end
		x, z = x / rim, z / rim
	end
	local down = half.Y - at.Y
	local long, wide = half.Z + half.Y * 2, half.X + half.Y * 2
	return Vector2.new(0.5 + z * (half.Z + down) / long * (0.5 - EDGE), 0.5 + x * (half.X + down) / wide * (0.5 - EDGE))
end


local function Real(at: Vector3, half: Vector3, nose: Nose): Vector3
	local share = nose.Tall + (1 - nose.Tall) * math.clamp((at.Z - nose.From) / (nose.To - nose.From), 0, 1)
	return Vector3.new(at.X, (at.Y + half.Y) * share - half.Y, at.Z)
end



function CarNet.Place(net: Net, p: Vector3): Vector2
	local half, nose = net.Half, net.Nose
	local at = p - net.Middle
	local share = nose.Tall + (1 - nose.Tall) * math.clamp((at.Z - nose.From) / (nose.To - nose.From), 0, 1)
	local x, y, z = math.clamp(at.X, -half.X, half.X), math.clamp((at.Y + half.Y) / share - half.Y, -half.Y, half.Y), math.clamp(at.Z, -half.Z, half.Z)
	local top, side, tail = (half.Y - y) * share, half.X - math.abs(x), half.Z - math.abs(z)
	if top <= side and top <= tail then
		y = half.Y
	elseif side <= tail then
		x = if x < 0 then -half.X else half.X
	else
		z = if z < 0 then -half.Z else half.Z
	end
	return Spot(Vector3.new(x, y, z), half)
end


local function Triangles(half: Vector3, Do: (Vector3, Vector3, Vector3, Vector3) -> (), Breathe: (() -> ())?)
	for _, side in SIDES do
		local out, right, up = side[1], side[2], side[3]
		local across, tall = math.ceil((half * right:Abs()).Magnitude * 2 / CELL), math.ceil((half * up:Abs()).Magnitude * 2 / CELL)
		local function At(i: number, j: number): Vector3
			return (out + right * (i / across * 2 - 1) + up * (j / tall * 2 - 1)) * half
		end
		for i = 0, across - 1 do
			for j = 0, tall - 1 do
				local a, b, c, d = At(i, j), At(i + 1, j), At(i + 1, j + 1), At(i, j + 1)
				Do(out, a, b, c)
				Do(out, a, c, d)
			end
			if Breathe then Breathe() end
		end
	end
end

local function Build(half: Vector3, nose: Nose, scale: number, Breathe: (() -> ())?): (any, { number }, { Vector3 })
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then error("no memory for a net") end
	local ids: { number }, points: { Vector3 } = {}, {}
	local seen: { [Vector3]: number } = {}
	local known: { [string]: number }, uvs: { [number]: number }, normals: { [Vector3]: number } = {}, {}, {}
	local function Point(at: Vector3): number
		local id = seen[at]
		if id then return id end
		local key = ("%.3f %.3f %.3f"):format(at.X, at.Y, at.Z)
		id = known[key]
		if not id then
			local real = Real(at, half, nose) / scale
			id = mesh:AddVertex(real)
			known[key], uvs[id] = id, mesh:AddUV(Spot(at, half))
			table.insert(ids, id)
			table.insert(points, real)
		end
		seen[at] = id
		return id
	end
	Triangles(half, function(out, a, b, c)
		local p, q, r = Point(a), Point(b), Point(c)
		local face = mesh:AddTriangle(p, q, r)
		normals[out] = normals[out] or mesh:AddNormal(out)
		mesh:SetFaceUVs(face, { uvs[p], uvs[q], uvs[r] })
		mesh:SetFaceNormals(face, { normals[out], normals[out], normals[out] })
	end, Breathe)
	return mesh, ids, points
end




type Kept = { Target: WrapTarget, At: CFrame, Window: boolean, Half: Vector3, Middle: Vector3, Nose: Nose, Scale: number }
local kept: { [string]: { Kept } }? = nil
local function Cages(): { [string]: { Kept } }
	if kept then return kept end
	local holder = ReplicatedStorage:FindFirstChild("CarNets")
	if not holder then return {} end
	local all: { [string]: { Kept } } = {}
	for _, target in holder:GetChildren() do
		local function Get(name: string): any return target:GetAttribute(name) end
		all[target.Name] = all[target.Name] or {}
		table.insert(all[target.Name], { Target = target :: WrapTarget, At = Get("At"), Window = Get("Window") == true, Half = Get("Half"), Middle = Get("Middle"),
			Nose = { Tall = Get("Tall"), From = Get("From"), To = Get("To") }, Scale = Get("Scale") })
	end
	kept = all
	return all
end
local function Near(a: Vector3, b: Vector3): boolean
	local off = (a - b):Abs()
	return math.max(off.X, off.Y, off.Z) < 0.16
end
local function CageOf(part: BasePart, frame: CFrame, net: Net?): WrapTarget?
	for _, cage in Cages()[(part :: any).MeshId:match("%d+") or ""] or {} do
		if cage.Window ~= (net == nil) or (cage.At.Position - frame.Position).Magnitude > 0.12 or cage.At.LookVector:Dot(frame.LookVector) < 0.999 then continue end
		if not net or net.Half == cage.Half and net.Middle == cage.Middle and net.Nose.From == cage.Nose.From and net.Nose.Tall == cage.Nose.Tall then return cage.Target end
	end
	return nil
end

local nets: { [string]: Net } = {}

function CarNet.Plan(body: Body, scale: number): Net
	local low, high, cabin = body.Low, body.High, body.Cabin
	local half = (high - low) / 2 + Vector3.one * ROOM
	half = Vector3.new(math.round(half.X * 10), math.round(half.Y * 10), math.round(half.Z * 10)) / 10
	local middle = (low + high) / 2
	local nose: Nose = { Tall = 1, From = -half.Z, To = 0 }
	if cabin then
		local front = math.round((cabin.Low.Z - middle.Z) * 10) / 10
		nose = { Tall = math.clamp(math.round((cabin.Low.Y + BONNET - middle.Y + half.Y) / half.Y * 50) / 100, 0.3, 1), From = front, To = front + SCREEN }
	end

	local best: Kept?, off = nil, math.huge
	for _, list in Cages() do
		for _, cage in list do
			if cage.Window or not Near(cage.Half, half) or not Near(cage.Middle, middle) or math.abs(cage.Nose.Tall - nose.Tall) > 0.05 or math.abs(cage.Nose.From - nose.From) > 0.25 then continue end
			local by = (cage.Half - half).Magnitude + (cage.Middle - middle).Magnitude + math.abs(cage.Nose.Tall - nose.Tall) + math.abs(cage.Nose.From - nose.From)
			if by < off then best, off = cage, by end
		end
	end
	if best then half, middle, nose = best.Half, best.Middle, best.Nose end
	local key = ("%.1f %.1f %.1f %.2f %.2f %.2f %.2f %.1f %.3f"):format(half.X, half.Y, half.Z, middle.X, middle.Y, middle.Z, nose.Tall, nose.From, scale)
	local net = nets[key]
	if not net then
		net = { Middle = middle, Half = half, Nose = nose, Scale = scale } :: any
		nets[key] = net
	end
	return net
end

function CarNet.Make(net: Net, Breathe: (() -> ())?): any
	local mesh, ids, points = Build(net.Half, net.Nose, net.Scale, Breathe)
	net.Ids, net.Points = ids, points
	return mesh
end


function CarNet.Origin(net: Net, frame: CFrame): CFrame
	local at = frame:ToObjectSpace(CFrame.new(net.Middle))
	return at.Rotation + at.Position / net.Scale
end

function CarNet.Wrap(part: BasePart, net: Net?, frame: CFrame): boolean
	local cage = CageOf(part, frame, net)
	if not cage then return false end
	cage:Clone().Parent = part
	return true
end


function CarNet.Follow(part: BasePart, decal: Decal): RBXScriptConnection
	decal.LocalTransparencyModifier = part.LocalTransparencyModifier
	local link = part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function() decal.LocalTransparencyModifier = part.LocalTransparencyModifier end)
	decal.Destroying:Once(function() link:Disconnect() end)
	return link
end
function CarNet.Cover(part: BasePart, name: string, picture: any): Decal
	local decal = Instance.new("Decal") :: any
	decal.Name, decal.ColorMapContent = name, picture
	Instance.new("WrapTextureTransfer").Parent = decal
	decal.Parent = part
	return decal
end


function CarNet.Sheet(net: Net, Breathe: (() -> ())?): any
	local sheet = { Count = 0, Fine = 0, At = {}, Face = {}, U = {}, V = {} }
	Triangles(net.Half, function(out, a, b, c)
		if out == -Y then return end
		for _, at in { a, b, c } do
			local spot = Spot(at, net.Half)
			table.insert(sheet.At, net.Middle + Real(at, net.Half, net.Nose))
			table.insert(sheet.Face, out)
			table.insert(sheet.U, spot.X)
			table.insert(sheet.V, spot.Y)
		end
	end, Breathe)

	local grow, count = 0.5 / (0.5 - EDGE), #sheet.At
	for i = 1, count, 3 do
		for k = 0, 2 do
			local p, q = i + k, i + (k + 1) % 3
			if sheet.At[p].Y > net.Middle.Y - net.Half.Y + 0.001 or sheet.At[q].Y > net.Middle.Y - net.Half.Y + 0.001 then continue end
			for _, c in { { p, 1 }, { q, 1 }, { q, grow }, { p, 1 }, { q, grow }, { p, grow } } do
				table.insert(sheet.At, sheet.At[c[1]])
				table.insert(sheet.Face, sheet.Face[c[1]])
				table.insert(sheet.U, 0.5 + (sheet.U[c[1]] - 0.5) * c[2])
				table.insert(sheet.V, 0.5 + (sheet.V[c[1]] - 0.5) * c[2])
			end
		end
	end
	sheet.Count, sheet.Fine = #sheet.At // 3, 0.5 / (net.Half.Z + net.Half.Y * 2)
	return sheet
end

return CarNet
