





local BreakOpen = {}



type Kind = { Hinge: Vector3, Swing: number, Moves: { [string]: boolean }, Ejector: string, Shells: { string }, Lever: string, Pivot: Vector3 }
local GUNS: { [string]: Kind } = {
	["Double Barrel"] = {
		Hinge = Vector3.new(-0.038, 0, 0.938), Swing = math.rad(40),
		Moves = { Barrel = true, Break = true, Grip = true, Ejector = true, Muzzle = true, Shell = true, Shell2 = true },
		Ejector = "Ejector", Shells = { "Shell", "Shell2" },
		Lever = "Lever", Pivot = Vector3.new(-0.249, 0, 0.481),
	},
}
local LEVER_TURN = math.rad(24)

local known: { [string]: Kind | false } = {}
function BreakOpen.Of(tool: Instance): Kind?
	local name = tool:GetAttribute("SaveId") or tool.Name
	local kind = known[name]
	if kind == nil then
		kind = GUNS[string.match(name .. " - ", "^(.-) %- ")] or false
		known[name] = kind
	end
	return kind or nil
end


function BreakOpen.Kept(tool: Instance): number
	local ammo = tool:FindFirstChild("Ammo")
	local left = if ammo and ammo:IsA("IntValue") then ammo.Value else 0
	return math.min(tool:GetAttribute("LocalKept") or left, left)
end

local function Ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function Between(r: number, from: number, to: number): number
	return math.clamp((r - from) / (to - from), 0, 1)
end


local UNLATCH, OPEN = 0.04, 0.18
BreakOpen.EJECT = 0.19
local GONE = 0.35
BreakOpen.SHOWN = 0.36
local LINED, HOME = 0.54, 0.65
local GRABBED = 0.78
local LATCHED = 0.88


function BreakOpen.Opened(r: number): number
	if r <= UNLATCH or r >= LATCHED then return 0 end
	return if r < GRABBED then Between(r, UNLATCH, OPEN) ^ 1.7 else 1 - Between(r, GRABBED, LATCHED) ^ 1.7
end


local CLEAR = 0.42
local LIFT = 0.07

local function About(at: Vector3, turn: CFrame): CFrame
	return CFrame.new(at) * turn * CFrame.new(-at)
end

function BreakOpen.Swing(kind: Kind, open: number): CFrame
	return if open == 0 then CFrame.identity else About(kind.Hinge, CFrame.Angles(0, kind.Swing * open, 0))
end
local function Behind(r: number): number
	return CLEAR * (1 - Ease(Between(r, LINED, HOME)))
end
local function Pushed(r: number): number
	return math.min(LIFT * Ease(Between(BreakOpen.Opened(r), 0.6, 1)), Behind(r))
end


local HOLD = Vector3.new(0.1, 0.33, -0.2)
local ALONG = Vector3.new(0.6, 0.72, -0.35).Unit
local function Loading(kind: Kind, r: number): Vector3
	return BreakOpen.Swing(kind, 1) * (Vector3.new(-0.221, 0, 0.79) + HOLD - Vector3.zAxis * Behind(r))
end
local function Bringing(kind: Kind, r: number, away: Vector3): Vector3
	local u = Ease(Between(r, BreakOpen.SHOWN, LINED))
	return away:Lerp(Loading(kind, r), u) + Vector3.yAxis * 0.45 * math.sin(math.pi * u)
end



function BreakOpen.Hand(kind: Kind, r: number, fore: Vector3, along: Vector3, away: Vector3): (Vector3, Vector3)
	local swing = BreakOpen.Swing(kind, BreakOpen.Opened(r))
	local under = swing * fore
	if r <= BreakOpen.EJECT or r >= GRABBED then return under, along end
	if r < GONE then return under:Lerp(away, Ease(Between(r, BreakOpen.EJECT, GONE))), along end
	if r < LINED then
		return Bringing(kind, r, away), along:Lerp(ALONG, Ease(Between(r, BreakOpen.SHOWN, LINED))).Unit
	end
	local u = Ease(Between(r, HOME, GRABBED))
	return Loading(kind, r):Lerp(under, u) + Vector3.new(0.15, 0.25, 0) * math.sin(math.pi * u), ALONG:Lerp(along, u).Unit
end



function BreakOpen.Place(kind: Kind, part: Instance, rest: CFrame, r: number, kept: number, away: Vector3): CFrame
	local fitted = part:FindFirstAncestor("Mods") ~= nil
	local open = BreakOpen.Opened(r)
	if not fitted and part.Name == kind.Lever then
		local turned = if r < GRABBED then Ease(r / UNLATCH) else 1 - Between(r, GRABBED, LATCHED) ^ 8
		return About(kind.Pivot, CFrame.Angles(LEVER_TURN * turned, 0, 0)) * rest
	end
	if fitted and rest.Position.Z <= kind.Hinge.Z or not fitted and not kind.Moves[part.Name] then return rest end
	if open == 0 then return rest end
	local swing = BreakOpen.Swing(kind, open)
	if fitted then return swing * rest end
	local shell = table.find(kind.Shells, part.Name)
	if shell and shell > kept and r > (BreakOpen.EJECT + BreakOpen.SHOWN) / 2 then
		local carried = if r < LINED then Bringing(kind, r, away) - Loading(kind, r) else Vector3.zero
		return swing * CFrame.new(0, 0, -Behind(r)) * rest + carried
	elseif shell or part.Name == kind.Ejector then
		return swing * CFrame.new(0, 0, -Pushed(r)) * rest
	end
	return swing * rest
end



local SHIFT = Vector3.new(-0.12, 0.1, -0.05)
local TURN = Vector3.new(math.rad(8), math.rad(10), math.rad(12))
local KNOCK = math.rad(5)


function BreakOpen.Held(gun: CFrame, grip: Vector3, r: number): CFrame
	local amount = Ease(r / 0.14) * Ease((1 - r) / 0.12)
	local knock = KNOCK * math.sin(math.pi * Between(r, LATCHED - 0.02, 1))
	return CFrame.new(grip + SHIFT * amount) * CFrame.Angles(TURN.X * amount + knock, TURN.Y * amount, TURN.Z * amount) * CFrame.new(-grip) * gun
end




type Joint = { Part: BasePart, Weld: JointInstance, Side: string, Shut: CFrame, Other: CFrame, Rest: CFrame }
type Rig = { Joints: { Joint }, Dots: { { any } }, Seen: boolean }
local rigs: { [Instance]: Rig } = {}

local function Find(tool: Instance, kind: Kind): Rig?
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return nil end
	local rig: Rig = { Joints = {}, Dots = {}, Seen = true }
	local welds: { [BasePart]: JointInstance }, constraints: { [BasePart]: WeldConstraint } = {}, {}
	for _, item in tool:GetDescendants() do
		if not (item:IsA("JointInstance") or item:IsA("WeldConstraint")) then continue end
		local part = if item.Part0 == handle then item.Part1 elseif item.Part1 == handle then item.Part0 else nil
		if not part then continue end
		if item:IsA("JointInstance") then welds[part] = item else constraints[part] = item end
	end
	for _, part in tool:GetDescendants() do
		if not part:IsA("BasePart") or part == handle or not (welds[part] or constraints[part]) then continue end
		local weld = welds[part]
		local rest = if weld then (if weld.Part0 == handle then weld.C0 * weld.C1:Inverse() else weld.C1 * weld.C0:Inverse()) else handle.CFrame:ToObjectSpace(part.CFrame)
		local fitted = part:FindFirstAncestor("Mods") ~= nil
		if not (if fitted then rest.Position.Z > kind.Hinge.Z else kind.Moves[part.Name] or part.Name == kind.Lever) then continue end
		if not weld then
			local made = Instance.new("Weld")
			made.Name, made.Part0, made.Part1, made.C0 = "BreakWeld", handle, part, rest
			made.Parent = part
			weld = made
		end
		if constraints[part] then constraints[part].Enabled = false end
		local side = if weld.Part0 == handle then "C0" else "C1"
		table.insert(rig.Joints, { Part = part, Weld = weld, Side = side, Shut = (weld :: any)[side], Other = if side == "C0" then weld.C1 else weld.C0, Rest = rest })
	end

	for _, dot in handle:GetChildren() do
		if dot:IsA("Attachment") and dot.Name == "SightDot" and dot.CFrame.Position.Z > kind.Hinge.Z then table.insert(rig.Dots, { dot, dot.CFrame }) end
	end
	return rig
end

local function Shut(tool: Instance, rig: Rig)
	for _, joint in rig.Joints do (joint.Weld :: any)[joint.Side] = joint.Shut end

	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") and not tool:IsDescendantOf(workspace) then
		for _, joint in rig.Joints do joint.Part.CFrame = handle.CFrame * joint.Rest end
	end
	for _, dot in rig.Dots do dot[1].CFrame = dot[2] end
end


function BreakOpen.Pose(tool: Instance, kind: Kind, r: number, away: Vector3)
	local rig = rigs[tool] or Find(tool, kind)
	if not rig then return end
	rigs[tool] = rig
	rig.Seen = true
	local kept = BreakOpen.Kept(tool)
	for _, joint in rig.Joints do
		(joint.Weld :: any)[joint.Side] = BreakOpen.Place(kind, joint.Part, joint.Rest, r, kept, away) * joint.Other
	end
	local swing = BreakOpen.Swing(kind, BreakOpen.Opened(r))
	for _, dot in rig.Dots do dot[1].CFrame = swing * dot[2] end
end


function BreakOpen.Tidy()
	for tool, rig in rigs do
		if rig.Seen then rig.Seen = false continue end
		Shut(tool, rig)
		rigs[tool] = nil
	end
end


function BreakOpen.Rest(tool: Instance, part: Instance): CFrame?
	local rig = rigs[tool]
	for _, joint in if rig then rig.Joints else {} do
		if joint.Part == part then return joint.Rest end
	end
	return nil
end

return BreakOpen
