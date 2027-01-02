--!strict



local Arm = {}
Arm.__index = Arm

local UPPER, FORE = "Bone.001", "Bone.002"
local FINGERS = { { "Bone.012", "Bone.013", "Bone.014" }, { "Bone.003", "Bone.004", "Bone.005" }, { "Bone.006", "Bone.007", "Bone.008" }, { "Bone.009", "Bone.010", "Bone.011" } }
local THUMB = { "Bone.015", "Bone.016", "Bone.017" }
local BENDS = { 0.32, 1.35, 1.15 }
local CLAW, TIP = 1.5, 0.75
local TUCK = 0.075
local BENT = 1.05
local PALM = 0.5

local function Frame(way: Vector3, face: Vector3): CFrame
	way = way.Unit
	face = (face - way * face:Dot(way)).Unit
	return CFrame.fromMatrix(Vector3.zero, face, way, face:Cross(way))
end

type Joint = { Bone: Bone, Rest: CFrame, Under: CFrame }


function Arm.new(mesh: MeshPart)
	local self = setmetatable({ Mesh = mesh, Joints = {} :: { [string]: Joint }, Claws = {} :: { { Part: BasePart, Bone: Bone, Off: CFrame } } }, Arm)
	local at = mesh.CFrame
	for _, bone in mesh:GetDescendants() do
		if bone:IsA("Bone") then self.Joints[bone.Name] = { Bone = bone, Rest = at:ToObjectSpace(bone.WorldCFrame), Under = bone.CFrame } end
	end
	local function At(name: string): Vector3 return self.Joints[name].Rest.Position end
	local wrist = At("Bone.003")
	self.UpperWay, self.ForeWay = At(FORE) - At(UPPER), wrist - At(FORE)
	self.HandWay = At("Bone.004") - wrist
	self.Upper, self.Fore, self.Hand = self.UpperWay.Magnitude, self.ForeWay.Magnitude, self.HandWay.Magnitude
	self.RestUpper = Frame(self.UpperWay, Vector3.xAxis):Inverse()
	self.RestFore = Frame(self.ForeWay, Vector3.xAxis):Inverse()
	self.RestHand = Frame(self.HandWay, Vector3.xAxis):Inverse()
	self.Shoulder = At(UPPER)
	return self
end


function Arm:AddClaws(claw: BasePart, parent: Instance)
	for _, names in { FINGERS[1], FINGERS[2], FINGERS[3], FINGERS[4], THUMB } do
		local last, before = self.Joints[names[3]], self.Joints[names[2]]
		local way = (last.Rest.Position - before.Rest.Position)
		local part = claw:Clone()
		part.Size *= way.Magnitude * CLAW / part.Size.Y
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Parent = parent
		local at = CFrame.new(last.Rest.Position + way * TIP) * Frame(way, Vector3.xAxis) * CFrame.new(0, part.Size.Y * 0.4, 0)
		table.insert(self.Claws, { Part = part, Bone = last.Bone, Off = last.Rest:ToObjectSpace(at) })
	end
end

function Arm:Hide(at: Vector3)
	self.Mesh.CFrame = CFrame.new(at)
	for _, claw in self.Claws do claw.Part.CFrame = CFrame.new(at) end
end




function Arm:Pose(shoulder: Vector3, palm: Vector3, way: Vector3, face: Vector3, closed: number, out: Vector3, t: number, grip: number?, each: { number }?)
	local function Wrist(): Vector3 return palm - way * self.Hand * PALM - face * self.Hand * 0.16 end

	local straight = (Wrist() - shoulder).Unit
	local bent = math.acos(math.clamp(straight:Dot(way), -1, 1))
	if bent > BENT then
		local turn = CFrame.fromAxisAngle(way:Cross(straight).Unit, bent - BENT)
		way, face = turn * way, turn * face
	end
	local wrist = Wrist()
	local reach = wrist - shoulder
	local far = math.clamp(reach.Magnitude, math.abs(self.Upper - self.Fore) + 0.5, self.Upper + self.Fore - 0.5)
	local line = reach.Unit
	shoulder = wrist - line * far
	local along = (self.Upper ^ 2 - self.Fore ^ 2 + far * far) / (2 * far)
	local side = (out - line * out:Dot(line)).Unit
	local elbow = shoulder + line * along + side * math.sqrt(math.max(self.Upper ^ 2 - along * along, 0))

	local bend = Frame(wrist - elbow, face)
	local turned = Frame(elbow - shoulder, face) * self.RestUpper
	self.Mesh.CFrame = CFrame.new(shoulder) * turned * CFrame.new(-self.Shoulder)

	local joints = self.Joints
	local fore = joints[FORE]
	local before = turned * joints[UPPER].Rest.Rotation * fore.Under.Rotation
	local foreTurned = bend * self.RestFore * fore.Rest.Rotation
	fore.Bone.Transform = before:Inverse() * foreTurned

	local hand = Frame(way, face) * self.RestHand
	local tuck = way * -self.Hand * TUCK
	local function Close(names: { string }, axis: Vector3, share: number, bends: { number })
		for i, name in names do
			local joint = joints[name]
			local turn = CFrame.fromAxisAngle(joint.Rest:VectorToObjectSpace(axis), bends[i] * share)
			if i == 1 then
				local under = (foreTurned * joint.Under.Rotation):Inverse()
				joint.Bone.Transform = CFrame.new(under * tuck) * under * hand * joint.Rest.Rotation * turn
			else
				joint.Bone.Transform = turn
			end
		end
	end
	local held = grip or 0
	local function Share(i: number, own: number): number
		local free = closed + own
		return if each and held > 0 then free + (each[i] - free) * held else free
	end
	for i, names in FINGERS do
		local own = 0.1 * math.noise(t * 1.7, i * 3.1, shoulder.X) * (1 - 0.5 * closed)
		Close(names, Vector3.zAxis, math.clamp(Share(i, own), -0.18, 1.1), BENDS)
	end
	Close(THUMB, Vector3.new(0.35, 0.25, 0.9).Unit, Share(5, 0.08 * math.noise(t * 1.4, 50, shoulder.X)), { 0.35, 0.7, 0.8 })

	self.Ring = CFrame.new(wrist + way * self.Hand * 0.08) * Frame((wrist - elbow).Unit + way * 0.8, face)
	for _, claw in self.Claws do claw.Part.CFrame = claw.Bone.TransformedWorldCFrame * claw.Off end
end

return Arm
