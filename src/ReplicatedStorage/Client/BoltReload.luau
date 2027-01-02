




local BoltReload = {}



export type Kind = { Bolt: string, Mag: string, Axis: Vector3, Knob: Vector3, Pull: number, Seat: Vector3 }
local GUNS: { [string]: Kind } = {
	["Remington 700"] = {
		Bolt = "3765355260", Mag = "3765366084",
		Axis = Vector3.new(-0.404, 0.065, 0), Knob = Vector3.new(-0.1, -0.3, 0.42), Pull = 0.5,
		Seat = Vector3.new(0.12, 0.065, 1.08),
	},
}
local known: { [string]: Kind | false } = {}
function BoltReload.Of(tool: Instance): Kind?
	local name = tool:GetAttribute("SaveId") or tool.Name
	local kind = known[name]
	if kind == nil then
		kind = GUNS[string.match(name .. " - ", "^(.-) %- ")] or false
		known[name] = kind
	end
	return kind or nil
end

local function Between(r: number, from: number, to: number): number
	local x = math.clamp((r - from) / (to - from), 0, 1)
	return x * x * (3 - 2 * x)
end


local REACH, HELD, TURNED, BACK, LEFT, GRIPPED = 0.03, 0.1, 0.14, 0.2, 0.22, 0.3
local TO_MAG, ON_MAG, OUT, AWAY, NEW, UNDER, IN, FORE = 0.26, 0.35, 0.42, 0.52, 0.55, 0.65, 0.72, 0.8
local AGAIN, ON_BOLT, SHUT, DOWN = 0.76, 0.83, 0.88, 0.92
BoltReload.DONE = 0.92


local TURN = math.rad(-55)
local CLEAR = 0.8

function BoltReload.Bolt(kind: Kind, r: number): CFrame
	local up = Between(r, HELD, TURNED) - Between(r, SHUT, DOWN)
	local back = Between(r, TURNED, BACK) - Between(r, ON_BOLT, SHUT)
	return CFrame.new(kind.Axis - Vector3.zAxis * kind.Pull * back) * CFrame.Angles(0, 0, TURN * up) * CFrame.new(-kind.Axis)
end


function BoltReload.Right(kind: Kind, r: number, grip: Vector3): Vector3
	local on = Between(r, REACH, HELD) - Between(r, LEFT, GRIPPED) + Between(r, AGAIN, ON_BOLT) - Between(r, DOWN, 1)
	return grip:Lerp(BoltReload.Bolt(kind, r) * kind.Knob, on) - Vector3.yAxis * 0.25 * math.sin(math.pi * on)
end


function BoltReload.Left(kind: Kind, r: number, fore: Vector3, away: Vector3): Vector3
	local under = kind.Seat + Vector3.xAxis * CLEAR
	if r < ON_MAG then return fore:Lerp(kind.Seat, Between(r, TO_MAG, ON_MAG)) end
	if r < OUT then return kind.Seat:Lerp(under, Between(r, ON_MAG, OUT)) end
	if r < NEW then return under:Lerp(away, Between(r, OUT, AWAY)) end
	if r < UNDER then return away:Lerp(under, Between(r, NEW, UNDER)) end
	if r < IN then return under:Lerp(kind.Seat, Between(r, UNDER, IN)) end
	return kind.Seat:Lerp(fore, Between(r, IN, FORE))
end

local function Mesh(part: Instance): string?
	local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
	return if mesh then string.match(mesh.MeshId, "%d+$") else nil
end

function BoltReload.Place(kind: Kind, part: Instance, rest: CFrame, r: number, away: Vector3): CFrame
	local id = Mesh(part)
	if id == kind.Bolt then return BoltReload.Bolt(kind, r) * rest end
	if id == kind.Mag and r > ON_MAG and r < IN then return rest + BoltReload.Left(kind, r, kind.Seat, away) - kind.Seat end
	return rest
end



function BoltReload.Tip(r: number): number
	return math.rad(-10 + 42 * (Between(r, BACK, ON_MAG) - Between(r, IN, ON_BOLT)))
end

function BoltReload.Nudge(r: number): number
	local function Bump(at: number): number
		local u = (r - at + 0.02) / 0.08
		return if u > 0 and u < 1 then math.sin(math.pi * u) ^ 2 else 0
	end
	return Bump(IN) + 0.6 * Bump(SHUT)
end




type Moving = { Part: BasePart, Weld: Weld, Rest: CFrame }
local worked: { [Instance]: { Parts: { Moving }, Seen: boolean } } = {}

local function Find(tool: Instance, kind: Kind): { Moving }
	local handle, parts = tool:FindFirstChild("Handle"), {}
	if not (handle and handle:IsA("BasePart")) then return parts end
	for _, part in tool:GetDescendants() do
		local id = if part:IsA("BasePart") then Mesh(part) else nil
		if not id or id ~= kind.Bolt and id ~= kind.Mag then continue end
		local weld, constraint = part:FindFirstChild("ReloadWeld"), part:FindFirstChildOfClass("WeldConstraint")
		if not weld and constraint then
			weld = Instance.new("Weld")
			weld.Name, weld.Part0, weld.Part1, weld.C0 = "ReloadWeld", handle, part, handle.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			constraint.Enabled = false
		end
		if weld then table.insert(parts, { Part = part, Weld = weld, Rest = weld.C0 }) end
	end
	return parts
end


function BoltReload.Pose(tool: Instance, kind: Kind, r: number, away: Vector3)
	local gun = worked[tool] or { Parts = Find(tool, kind), Seen = true }
	worked[tool], gun.Seen = gun, true
	for _, moving in gun.Parts do moving.Weld.C0 = BoltReload.Place(kind, moving.Part, moving.Rest, r, away) end
end


function BoltReload.Tidy()
	for tool, gun in worked do
		if gun.Seen then gun.Seen = false continue end
		for _, moving in gun.Parts do moving.Weld.C0 = moving.Rest end

		local handle = tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") and not tool:IsDescendantOf(workspace) then
			for _, moving in gun.Parts do moving.Part.CFrame = handle.CFrame * moving.Rest end
		end
		worked[tool] = nil
	end
end


function BoltReload.Rest(tool: Instance, part: Instance): CFrame?
	local gun = worked[tool]
	for _, moving in if gun then gun.Parts else {} do
		if moving.Part == part then return moving.Rest end
	end
	return nil
end

return BoltReload
