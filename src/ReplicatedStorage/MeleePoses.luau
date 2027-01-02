








local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local Client = ReplicatedStorage:WaitForChild("Client")
local BodyLean = require(Client:WaitForChild("BodyLean"))
local HitReactions = require(Client:WaitForChild("HitReactions"))
local IsFirstPerson = require(Client:WaitForChild("IsFirstPerson"))
local Sounds = ReplicatedStorage:WaitForChild("MeleeSounds")
local IN_STUDIO = game:GetService("RunService"):IsStudio()

local MeleePoses = {}
MeleePoses.Local = {}
MeleePoses.LocalBlock = {}

local RIGHT_GRIP_C0 = CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
local RIGHT_PIVOT, LEFT_PIVOT = Vector3.new(1, 0.5, 0), Vector3.new(-1, 0.5, 0)
local EQUIP_SPEED = 12



local FEEL = {
	Punch = { Kick = 1, Stop = 0.045, Hurt = 9, Whoosh = 1.15 },
	Stab = { Kick = 0.9, Stop = 0.04, Hurt = 8, Whoosh = 1.25 },
	Slash = { Kick = 1.3, Stop = 0.05, Hurt = 13, Whoosh = 1.05 },
	Club = { Kick = 1.6, Stop = 0.06, Hurt = 15, Whoosh = 1 },
	Bat = { Kick = 1.9, Stop = 0.065, Hurt = 18, Whoosh = 0.95 },
	Sledge = { Kick = 2.8, Stop = 0.09, Hurt = 24, Whoosh = 0.78 },
	Kick = { Kick = 1.3, Stop = 0.05, Hurt = 16, Whoosh = 1 },
	Bash = { Kick = 1.3, Stop = 0.05, Hurt = 13, Whoosh = 1 },
}

local function V(x, y, z) return Vector3.new(x, y, z).Unit end



local function ArmRot(a, weapon)
	local f = weapon - a * weapon:Dot(a)
	if f.Magnitude < 1e-3 then
		f = Vector3.new(0, 0, -1) - a * (-a.Z)
		if f.Magnitude < 1e-3 then f = Vector3.yAxis end
	end
	f = f.Unit
	local y, z = -a, -f
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end




local function Pose(ra, rw, la, yaw, lean, roll, drive, step)
	return { RA = ra, RW = rw, R = ArmRot(ra, rw), LA = la, Yaw = yaw or 0, Lean = lean or 0, Roll = roll or 0, Drive = drive or 0, Step = step or 0 }
end

local GUARD_L = V(0.25, -0.35, -1)


local LOOSE_L = V(0.1, -1, -0.22)



local LEFTWARD, RIGHTWARD, DOWN, AHEAD = V(-1, 0, -0.35), V(1, 0, -0.35), V(0, -1, -0.35), V(0, 0, -1)
local STYLES = {
	Punch = {
		Ready = Pose(V(-0.2, -0.35, -1), V(0, 1, 0), V(0.2, -0.3, -1)),


		Relaxed = Pose(V(-0.08, -1, -0.28), V(0, 1, 0), V(0.08, -1, -0.28)),
		Light = {

			{ Way = AHEAD, Windup = Pose(V(-0.2, -0.35, -1), V(0, 1, 0), V(0.05, -0.75, -0.65), 16, 2, 0, -0.05, 0.3),
				Strike = Pose(V(-0.25, -0.5, -0.9), V(0, 1, 0), V(0.12, 0.08, -1), -24, -9, -3, 0.16, 0.7) },
			{ Way = AHEAD, Windup = Pose(V(-0.05, -0.75, -0.65), V(0, 1, 0.3), V(0.2, -0.3, -1), -20, 3, -3, -0.05, 0.4),
				Strike = Pose(V(-0.12, 0.08, -1), V(0, 1, 0), V(0.25, -0.5, -0.9), 32, -12, 4, 0.18, 0.7) },
			{ Way = RIGHTWARD, Windup = Pose(V(-0.2, -0.35, -1), V(0, 1, 0), V(-0.75, -0.3, -0.5), 28, 2, 6, -0.02, 0.4),
				Mid = Pose(V(-0.2, -0.4, -1), V(0, 1, 0), V(-0.15, 0, -1), -6, -6, 0, 0.11, 0.6),
				Strike = Pose(V(-0.25, -0.5, -0.9), V(0, 1, 0), V(0.5, -0.05, -0.85), -34, -9, -8, 0.14, 0.7) },
		},
		Heavy = { Way = LEFTWARD, Windup = Pose(V(0.75, -0.35, -0.2), V(0, 1, 0.4), V(0.25, -0.2, -1), -44, 8, -10, -0.09, 0.5),
			Mid = Pose(V(0.25, -0.02, -1), V(0, 1, 0), V(0.3, -0.4, -1), 8, -10, 2, 0.18, 0.9),
			Strike = Pose(V(-0.55, -0.08, -0.85), V(0, 1, 0), V(0.3, -0.6, -0.8), 48, -16, 12, 0.23, 0.9) },
	},
	Stab = {
		Ready = Pose(V(0.1, -0.6, -0.8), V(0, 0.3, -1), LOOSE_L),
		Light = {

			{ Way = AHEAD, Windup = Pose(V(0.15, -0.9, -0.3), V(0, 0, -1), GUARD_L, -22, 3, -3, -0.05, 0.4),
				Strike = Pose(V(-0.05, -0.05, -1), V(0, 0, -1), V(0.3, -0.6, -0.7), 26, -12, 3, 0.18, 0.8) },
			{ Way = RIGHTWARD, Windup = Pose(V(-0.75, -0.05, -0.6), V(-0.4, 0.3, -0.6), LOOSE_L, 30, 2, 5, -0.02, 0.5),
				Mid = Pose(V(-0.05, 0, -1), V(0, 0.2, -1), LOOSE_L, 2, -7, 0, 0.11, 0.7),
				Strike = Pose(V(0.75, -0.2, -0.6), V(0.5, 0.1, -0.7), V(-0.1, -0.9, -0.1), -30, -9, -8, 0.14, 0.7) },
			{ Way = AHEAD, Windup = Pose(V(0.4, -0.95, 0.15), V(0, 0.1, -1), GUARD_L, -28, -4, -5, -0.05, 0.5),
				Strike = Pose(V(-0.1, -0.35, -1), V(0, 0.25, -1), V(0.3, -0.6, -0.7), 30, -16, 5, 0.2, 0.9) },
		},
		Heavy = { Way = AHEAD, Windup = Pose(V(0.35, -0.75, 0.55), V(0, 0.2, -1), V(0.2, -0.1, -1), -42, 6, -6, -0.09, 0.5),
			Strike = Pose(V(-0.1, 0, -1), V(0, 0, -1), V(0.4, -0.8, -0.5), 34, -22, 6, 0.29, 1.1) },
	},
	Slash = {
		Ready = Pose(V(0.2, -0.7, -0.7), V(0.1, 0.7, -0.7), LOOSE_L),
		Light = {

			{ Way = V(-1, -0.4, -0.35), Windup = Pose(V(0.7, 0.6, 0.1), V(0, 0.4, 1), GUARD_L, -38, 5, -8, -0.07, 0.4),
				Mid = Pose(V(0.3, 0.2, -1), V(-0.3, 0.2, -1), GUARD_L, 4, -9, 3, 0.11, 0.7),
				Strike = Pose(V(-0.5, -0.4, -0.85), V(-0.85, -0.35, -0.6), V(0.3, -0.7, -0.6), 42, -16, 12, 0.16, 0.8) },
			{ Way = RIGHTWARD, Windup = Pose(V(-0.6, 0.3, -0.75), V(-0.8, 0.6, 0.25), GUARD_L, 34, 4, 8, -0.05, 0.5),
				Mid = Pose(V(0, 0.1, -1), V(0.3, 0.1, -1), GUARD_L, 0, -8, 0, 0.09, 0.7),
				Strike = Pose(V(0.7, -0.4, -0.6), V(0.8, -0.4, -0.3), V(0.3, -0.7, -0.6), -34, -14, -11, 0.14, 0.7) },
			{ Way = DOWN, Windup = Pose(V(0.25, 1, 0.25), V(0, -0.3, 0.95), GUARD_L, -18, 9, -4, -0.07, 0.4),
				Mid = Pose(V(0.1, 0.5, -1), V(0, 0.95, -0.31), V(0.3, -0.3, -1), 2, -10, 1, 0.11, 0.7),
				Strike = Pose(V(0, -0.45, -1), V(0, -0.02, -1), V(0.3, -0.7, -0.6), 16, -22, 5, 0.18, 0.9) },
		},

		Heavy = { Way = DOWN, Windup = Pose(V(0.15, 1, 0.35), V(0, -0.3, 0.95), V(0.3, 0.2, -1), -20, 14, -6, -0.11, 0.5),
			Mid = Pose(V(0.1, 0.5, -1), V(0, 0.95, -0.31), V(0.3, -0.3, -1), 0, -14, 0, 0.18, 0.9),
			Strike = Pose(V(0.05, -0.45, -1), V(0, -0.02, -1), V(0.3, -0.7, -0.6), 18, -27, 6, 0.15, 0.9) },
	},

	Club = {
		Ready = Pose(V(0.15, -0.6, -0.8), V(0.2, 0.8, -0.4), LOOSE_L),
		Light = {
			{ Way = V(-0.8, -0.8, -0.35), Windup = Pose(V(0.5, 0.8, 0.2), V(0, -0.3, 0.95), GUARD_L, -30, 7, -8, -0.07, 0.4),
				Mid = Pose(V(0.2, 0.4, -1), V(0, 0.92, -0.39), GUARD_L, 2, -9, 2, 0.11, 0.7),
				Strike = Pose(V(-0.2, -0.4, -0.9), V(-0.2, 0.1, -1), V(0.3, -0.6, -0.7), 32, -18, 10, 0.18, 0.8) },
			{ Way = RIGHTWARD, Windup = Pose(V(-0.55, 0.3, -0.75), V(-0.75, 0.65, 0.25), GUARD_L, 32, 4, 8, -0.05, 0.5),
				Mid = Pose(V(0, 0.15, -1), V(0.2, 0.3, -1), GUARD_L, 0, -8, 0, 0.09, 0.7),
				Strike = Pose(V(0.6, -0.3, -0.7), V(0.7, -0.5, -0.4), V(0.3, -0.6, -0.7), -32, -14, -10, 0.14, 0.7) },
			{ Way = DOWN, Windup = Pose(V(0.25, 1, 0.2), V(0, -0.3, 0.95), GUARD_L, -16, 10, -4, -0.07, 0.4),
				Mid = Pose(V(0.1, 0.5, -1), V(0, 0.95, -0.31), V(0.3, -0.2, -1), 2, -11, 1, 0.11, 0.7),
				Strike = Pose(V(-0.05, -0.45, -0.9), V(0, -0.09, -1), V(0.3, -0.7, -0.6), 14, -22, 4, 0.18, 0.9) },
		},
		Heavy = { Way = DOWN, Windup = Pose(V(0.2, 1, 0.3), V(0, -0.3, 0.95), V(0.3, 0.2, -1), -24, 15, -7, -0.11, 0.5),
			Mid = Pose(V(0.1, 0.5, -1), V(0, 0.95, -0.31), V(0.3, -0.2, -1), 0, -14, 0, 0.18, 0.9),
			Strike = Pose(V(0, -0.5, -0.9), V(0, -0.09, -1), V(0.3, -0.7, -0.6), 16, -27, 6, 0.15, 0.9) },
	},
	Bat = {



		Ready = Pose(V(-0.33, -0.44, -0.83), V(-0.05, 0.92, -0.38)),
		Light = {

			{ Way = LEFTWARD, Windup = Pose(V(0.1, -0.15, -1), V(0.6, 0.4, 0.7), nil, -50, 4, -10, -0.07, 0.5),
				Mid = Pose(V(-0.15, -0.25, -1), V(0.2, 0, -1), nil, 4, -8, 3, 0.11, 0.8),
				Strike = Pose(V(-0.65, -0.3, -0.7), V(-0.35, 0.59, 0.73), nil, 55, -13, 15, 0.16, 0.9) },
			{ Way = RIGHTWARD, Windup = Pose(V(-0.65, -0.3, -0.7), V(-0.35, 0.59, 0.73), nil, 40, 3, 10, -0.05, 0.6),
				Mid = Pose(V(-0.2, -0.25, -1), V(-0.2, 0, -1), nil, -4, -8, -2, 0.09, 0.8),
				Strike = Pose(V(0.1, -0.2, -1), V(0.75, 0.3, 0.4), nil, -48, -12, -14, 0.14, 0.8) },
		},
		Heavy = { Way = LEFTWARD, Windup = Pose(V(0.3, -0.05, -0.8), V(0.5, 0.3, 0.9), nil, -68, 7, -14, -0.11, 0.6),
			Mid = Pose(V(-0.15, -0.25, -1), V(0.2, 0, -1), nil, 6, -12, 4, 0.18, 1),
			Strike = Pose(V(-0.65, -0.3, -0.7), V(-0.35, 0.59, 0.73), nil, 72, -16, 19, 0.12, 0.9) },
	},
	Sledge = {
		Ready = Pose(V(-0.2, -0.8, -0.5), V(-0.5, 0.7, -0.5)),



		Light = {

			{ Way = V(-0.3, -1, -0.35), Windup = Pose(V(0.2, 0.9, 0.3), V(0, -0.3, 0.95), nil, -24, 14, -8, -0.09, 0.5),
				Mid = Pose(V(0.1, 0.4, -1), V(0, 0.92, -0.39), nil, -2, -14, 0, 0.16, 0.9),
				Strike = Pose(V(0, -0.64, -0.77), V(0, -0.17, -0.98), nil, 12, -28, 5, 0.15, 0.9) },
			{ Way = V(0.3, -1, -0.35), Windup = Pose(V(-0.35, 0.95, 0.1), V(0, -0.1, 1), nil, 22, 14, 8, -0.09, -0.4),
				Mid = Pose(V(-0.15, 0.4, -1), V(0, 0.92, -0.39), nil, 0, -14, 0, 0.16, -0.9),
				Strike = Pose(V(-0.05, -0.64, -0.77), V(0, -0.17, -0.98), nil, -14, -28, -5, 0.15, -0.9) },
		},
		Heavy = { Way = DOWN, Windup = Pose(V(0.3, 0.8, 0.5), V(0, -0.4, 1), nil, -30, 20, -10, -0.14, 0.6),
			Mid = Pose(V(0.1, 0.5, -1), V(0, 0.95, -0.31), nil, -4, -18, 0, 0.23, 1),
			Strike = Pose(V(0, -0.55, -0.85), V(0, -0.09, -1), nil, 14, -31, 6, 0.1, 0.8) },
	},
}
MeleePoses.Styles = STYLES





local MOVES = {}
for name, set in STYLES do
	local ready = set.Ready
	local function With(changes)
		local pose = table.clone(ready)
		for key, value in changes do if value then pose[key] = value end end
		pose.R = ArmRot(pose.RA, pose.RW)
		return pose
	end
	local arms = name == "Punch"
	MOVES[name] = {

		Kick = { Planted = true, Way = AHEAD, Fold = true,
			Windup = With({ Yaw = -16, Lean = 4, Leg = 62, Hip = 0.95, Push = 0.25, LA = arms and V(0.2, -0.1, -1), RA = arms and V(0.1, -0.6, -0.8) }),
			Strike = With({ Yaw = 30, Lean = 22, Leg = 84, Hip = 0.2, Push = 0.6, LA = arms and V(0.05, 0.1, -1), RA = arms and V(0.6, -0.8, 0.35) }),
			Back = With({ Yaw = 6, Lean = 10, Leg = 62, Hip = 0.85, Push = 0.25 }) },
		Grab = { Way = AHEAD, Windup = Pose(V(0.25, -0.5, -0.7), V(0, 1, 0), V(-0.25, -0.5, -0.7), 0, 2),
			Strike = Pose(V(-0.12, 0.05, -1), V(0, 1, 0), V(0.12, 0.05, -1), 0, -12) },
	}
end
local LEG_REST, LEG_IN, LEG_OUT = CFrame.new(0, -1, 0), 0.06, 0.14


local BLOCK = {
	Punch = Pose(V(-0.3, 0.45, -1), V(0, 1, 0), V(0.3, 0.45, -1), 0, -4),
	Weapon = Pose(V(-0.05, 0.25, -1), V(-1, 0.15, 0), V(0.35, 0.3, -1), 0, -4),
}

local function LerpDir(a, b, t)
	local v = a:Lerp(b, t)
	return if v.Magnitude > 1e-3 then v.Unit else b
end
local RELAX_AFTER, RELAX_TIME = 2.5, 0.4
local function Lerp(a: number, b: number, t: number): number return a + (b - a) * t end


local function Blend(p, q, t, body: number?)
	local b = body or t
	return {
		RA = LerpDir(p.RA, q.RA, t), RW = LerpDir(p.RW, q.RW, t), R = p.R:Lerp(q.R, t),
		LA = if p.LA and q.LA then LerpDir(p.LA, q.LA, t) else (q.LA or p.LA),
		Leg = Lerp(p.Leg or 0, q.Leg or 0, t), Hip = Lerp(p.Hip or 0, q.Hip or 0, t), Push = Lerp(p.Push or 0, q.Push or 0, t),
		Yaw = Lerp(p.Yaw, q.Yaw, b), Lean = Lerp(p.Lean, q.Lean, b), Roll = Lerp(p.Roll, q.Roll, b),
		Drive = Lerp(p.Drive, q.Drive, b), Step = Lerp(p.Step, q.Step, b),
	}
end
local function EaseInOut(t) return t * t * (3 - 2 * t) end


function MeleePoses.Attack(style, heavy, index, move)
	local set = STYLES[style]
	if move and MOVES[style][move] then return MOVES[style][move] end
	if heavy then return set.Heavy end
	return set.Light[(index - 1) % #set.Light + 1]
end

function MeleePoses.Feel(style: string, move: string?)
	return FEEL[move or style] or FEEL[style]
end



local stops = {}
function MeleePoses.Stop(character: Model, at: number, seconds: number)
	stops[character] = { Swing = at, From = GunTiming.Now(character) - at, For = seconds }
end
function MeleePoses.Stopped(character: Model, at: number, t: number): number
	local stop = stops[character]
	if not stop or stop.Swing ~= at or t < stop.From then return t end
	return math.max(stop.From, t - stop.For)
end

local FOLLOW, FOLLOW_SHARE = 0.2, 0.45
local CARRY = 0.12


local function SwingPose(from, set, attack, timing, t, stopped, scale)
	local w, s, r = timing.Windup * scale, timing.Strike * scale, timing.Recover * scale
	if t >= w + s + r then return nil end
	if stopped < w then return Blend(from, attack.Windup, 1 - (1 - math.max(stopped, 0) / w) ^ 2) end
	if stopped < w + s then

		local u = (stopped - w) / s * 2
		local hit = attack.Mid or attack.Strike
		if u < 1 then return Blend(attack.Windup, hit, u ^ 1.9, u ^ 1.3) end
		if not attack.Mid then return hit end
		return Blend(hit, attack.Strike, 1 - (2 - u) ^ 2)
	end
	t -= w + s
	if attack.Back then
		local u = t / r
		if u < 0.12 then return attack.Strike end
		if u < 0.5 then return Blend(attack.Strike, attack.Back, EaseInOut((u - 0.12) / 0.38)) end
		return Blend(attack.Back, set.Ready, EaseInOut((u - 0.5) / 0.5))
	end
	local hold = math.min(FOLLOW, r * FOLLOW_SHARE)
	local past = Blend(attack.Strike, attack.Strike, 1)
	local carry = 1 + CARRY * math.sin(math.min(t / hold, 1) * math.pi / 2)
	past.Yaw *= carry past.Lean *= carry past.Roll *= carry
	return Blend(past, set.Ready, EaseInOut(math.clamp((t - hold) / (r - hold), 0, 1)))
end


local function ArmCFrame(pivot, pivotInArm, rot)
	return rot + (pivot - rot * pivotInArm)
end


local function ArmTo(pivot, target)
	local delta = target - pivot
	local dir = if delta.Magnitude > 0.01 then delta.Unit else Vector3.new(0, -1, 0)
	local y = -dir
	local x = Vector3.yAxis:Cross(y)
	x = if x.Magnitude > 0.01 then x.Unit else Vector3.xAxis
	return CFrame.fromMatrix(target - dir, x, y, x:Cross(y))
end

local function SetJoint(joint, armInTorso, weight)
	local target = joint.C0:Inverse() * armInTorso * joint.C1
	joint.Transform = if weight >= 0.999 then target else joint.Transform:Lerp(target, weight)
end


local LEFT_HIP = Vector3.new(-0.5, -1, 0)
function MeleePoses.Plant(character: Model, q: CFrame, weight: number)
	local root, torso = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChild("Torso")
	local rootJoint, leftHip = root and root:FindFirstChild("RootJoint"), torso and torso:FindFirstChild("Left Hip")
	if not rootJoint or not leftHip then return end
	local body = CFrame.identity:Lerp(CFrame.new(LEFT_HIP - q * LEFT_HIP) * q, weight)
	rootJoint.Transform = rootJoint.Transform * (rootJoint.C1:Inverse() * body * rootJoint.C1)

	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	SetJoint(leftHip, body:Inverse() * CFrame.new(LEFT_HIP) * LEG_REST, weight * (1 - math.clamp(speed / 8, 0, 1)))
end


function MeleePoses.Held(t: number): number
	local hold = IN_STUDIO and workspace:GetAttribute("StudioMoveHold")
	return if type(hold) == "number" then hold else t
end

local states = {}


local function Ends(tool: Tool, handle: BasePart): (Vector3, Vector3)
	local longest, length = handle, 0
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and math.max(part.Size.X, part.Size.Y, part.Size.Z) > length then
			longest, length = part, math.max(part.Size.X, part.Size.Y, part.Size.Z)
		end
	end
	local size, at = longest.Size, handle.CFrame:ToObjectSpace(longest.CFrame)
	local axis = if size.X == length then Vector3.xAxis elseif size.Y == length then Vector3.yAxis else Vector3.zAxis
	local a, b = at * (axis * length / 2), at * (axis * -length / 2)
	local hand = tool.Grip.Position
	if (a - hand).Magnitude > (b - hand).Magnitude then return b, a end
	return a, b
end


local function Trail(tool: Tool, seconds: number)
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then return end
	local trail = handle:FindFirstChild("SwingTrail")
	if not trail then
		local near, tip = Ends(tool, handle)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "TrailBase", "TrailTip"
		a0.Position, a1.Position = near:Lerp(tip, 0.45), tip
		a0.Parent, a1.Parent = handle, handle
		trail = Instance.new("Trail")
		trail.Name = "SwingTrail"
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(Color3.fromRGB(235, 235, 235))
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
		trail.Lifetime = 0.25
		trail.MinLength = 0.05
		trail.LightEmission = 0.2
		trail.Enabled = false
		trail.Parent = handle
	end
	trail.Enabled = true
	task.delay(seconds, function() if trail.Parent then trail.Enabled = false end end)
end


local EDGE = { 82545378295662, 94823094917522 }
local function Edge(part: Instance, heavy: boolean)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. EDGE[math.random(#EDGE)]
	sound.Volume, sound.PlaybackSpeed = if heavy then 0.45 else 0.3, math.random(95, 108) / 100
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 5, 60
	sound.Parent = part
	sound:Play()
	sound.Ended:Once(function() sound:Destroy() end)
end

local function PlayWhoosh(tool, style, heavy)
	local part = tool:FindFirstChild("Handle") or tool.Parent and tool.Parent:FindFirstChild("Right Arm")
	if not part then return end
	local bank = Sounds.Whoosh:GetChildren()
	local function Layer(pitch: number, volume: number)
		local sound = bank[math.random(#bank)]:Clone()
		sound.PlaybackSpeed = pitch * math.random(95, 105) / 100
		sound.Volume *= volume
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 5, 60
		sound.Parent = part
		sound:Play()
		sound.Ended:Once(function() sound:Destroy() end)
	end
	local pitch = (FEEL[style] or FEEL.Punch).Whoosh * (if heavy then 0.9 else 1)
	Layer(pitch, if heavy then 0.9 else 0.55)
	if heavy or pitch < 0.96 then Layer(pitch * 0.6, if heavy then 0.7 else 0.4) end
	if style == "Stab" or style == "Slash" then Edge(part, heavy) end
end

MeleePoses.Whoosh = PlayWhoosh

local LEAD = 0.13
local CHANGE = 0.05
local ON_TIME = 0.03
local FIRST_PERSON = 0.5

function MeleePoses.Pose(character, dt, isLocal)
	local tool = character:FindFirstChildOfClass("Tool")
	local key = tool and tool:GetAttribute("Melee")
	local config = key and MeleeConfig.Weapons[key]
	local state = states[character]
	if not config then
		states[character] = nil
		return
	end
	if not state or state.Tool ~= tool then
		state = { Tool = tool, Equip = 0 }
		states[character] = state
	end
	state.Equip = math.min(1, state.Equip + dt * EQUIP_SPEED)
	local torso = character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	local rightShoulder = torso and torso:FindFirstChild("Right Shoulder")
	local leftShoulder = torso and torso:FindFirstChild("Left Shoulder")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if not (rightShoulder and leftShoulder and rootJoint) then return end

	local set = STYLES[config.Style]
	local swing = if isLocal then MeleePoses.Local[character] else nil
	local at, heavy, index, charging, move
	if swing then
		at, heavy, index, charging, move = swing.At, swing.Heavy, swing.Index, swing.Charging, swing.Move
	else
		at, heavy, index = character:GetAttribute("MeleeSwingAt"), character:GetAttribute("MeleeHeavy"), character:GetAttribute("MeleeIndex") or 0
		charging, move = character:GetAttribute("MeleeCharging"), character:GetAttribute("MeleeMove")
	end
	local now = GunTiming.Now(character)

	local doing = charging or at
	if doing ~= state.Doing then
		state.Doing, state.From = doing, state.Last
		state.ChangedAt = if at and not charging and now - at < ON_TIME then -math.huge else now
	end
	local pose = set.Ready
	if set.Relaxed then

		local since = if at then now - at else math.huge
		local guard = if charging or since < RELAX_AFTER then 1 else 1 - math.clamp((since - RELAX_AFTER) / RELAX_TIME, 0, 1)
		state.Guard = Lerp(state.Guard or guard, guard, math.min(dt * 10, 1))
		pose = Blend(set.Relaxed, set.Ready, state.Guard)
	end
	local attack
	local leg, legWeight = 0, 0
	if charging then

		attack = set.Heavy
		local held = now - charging
		local into = math.clamp(held / math.max(attack.Windup and 0.25, 0.25), 0, 1)
		pose = Blend(state.From or set.Ready, attack.Windup, EaseInOut(into))
		local shake = math.min(held / config.Heavy.Charge, 1) * 0.02
		pose.R = CFrame.Angles(math.noise(now * 9, 2) * shake, 0, -math.noise(now * 9, 1) * shake) * pose.R
	elseif at then
		attack = MeleePoses.Attack(config.Style, heavy, index, move)
		local timing = if move and MeleeConfig.Moves[move] then MeleeConfig.Moves[move] elseif heavy then config.Heavy else config.Light
		local scale = MeleeConfig.TimeScale(character)
		local t = MeleePoses.Held(now - at)
		pose = SwingPose(state.From or set.Ready, set, attack, timing, t, MeleePoses.Stopped(character, at, t), scale) or pose
		if move == "Kick" then
			local left = MeleeConfig.Duration(timing, scale) - t
			leg, legWeight = pose.Leg or 0, math.clamp(math.min(t / LEG_IN, left / LEG_OUT), 0, 1)
		end
		local lands = MeleeConfig.LandsAt(timing, scale)
		if t >= lands - LEAD and t < lands + 0.1 and state.Whooshed ~= at then
			state.Whooshed = at
			PlayWhoosh(tool, move or config.Style, heavy)
		end
		if not move and config.Style ~= "Punch" and t >= timing.Windup * scale and t < lands + 0.1 and state.Trailed ~= at then
			state.Trailed = at
			Trail(tool, timing.Strike * scale + 0.05)
		end
		if t >= lands and t < lands + 0.1 and state.Landed ~= at then
			state.Landed = at
			if MeleePoses.OnLanding and not isLocal then MeleePoses.OnLanding(character, tool, heavy, move) end
		end
	end
	if state.From and now - state.ChangedAt < CHANGE then pose = Blend(state.From, pose, math.max(now - state.ChangedAt, 0) / CHANGE) end


	local blocking = if isLocal then MeleePoses.LocalBlock[character] else character:GetAttribute("MeleeBlocking")
	state.Block = Lerp(state.Block or 0, if blocking and not charging then 1 else 0, math.min(dt * 14, 1))
	if state.Block > 0.01 then
		pose = Blend(pose, if config.Style == "Punch" then BLOCK.Punch else BLOCK.Weapon, EaseInOut(state.Block))
	end

	state.Last = pose

	local weight = EaseInOut(state.Equip)

	if attack and attack.Planted and legWeight > 0 then
		MeleePoses.Plant(character, CFrame.Angles(math.rad(pose.Lean), math.rad(pose.Yaw), 0), weight)
	elseif pose.Yaw ~= 0 or pose.Lean ~= 0 then
		local share = if isLocal and IsFirstPerson(character) then FIRST_PERSON else 1
		local turn = CFrame.Angles(math.rad(pose.Lean * share), 0, math.rad(pose.Roll * share)) * CFrame.Angles(0, math.rad(pose.Yaw), 0)
		BodyLean(character, turn, Vector3.new(0, 0, -pose.Drive * share), pose.Step, weight)
	end

	local rightHip = torso:FindFirstChild("Right Hip")
	if legWeight > 0 and rightHip then
		SetJoint(rightHip, CFrame.new(0.5, (pose.Hip or 0) - 1, -(pose.Push or 0)) * CFrame.Angles(math.rad(leg), 0, 0) * LEG_REST, legWeight * weight)
	end

	local rightArm = ArmCFrame(RIGHT_PIVOT, Vector3.new(-0.5, 0.5, 0), pose.R)
	SetJoint(rightShoulder, rightArm, weight)
	local leftHand = tool:GetAttribute("LeftHand")
	if leftHand then

		local handle = rightArm * RIGHT_GRIP_C0 * tool.Grip:Inverse()
		SetJoint(leftShoulder, ArmTo(LEFT_PIVOT, handle * leftHand), weight)
	else
		local leftArm = ArmCFrame(LEFT_PIVOT, Vector3.new(0.5, 0.5, 0), ArmRot(pose.LA or GUARD_L, Vector3.yAxis))
		SetJoint(leftShoulder, leftArm, weight)
	end
end


function MeleePoses.Cleanup()
	HitReactions.Step()
	for character in states do
		if not character.Parent then states[character] = nil end
	end
	for character in MeleePoses.Local do
		if not character.Parent then MeleePoses.Local[character] = nil end
	end
	for character in stops do
		if not character.Parent then stops[character] = nil end
	end
	for character in MeleePoses.LocalBlock do
		if not character.Parent then MeleePoses.LocalBlock[character] = nil end
	end
end

return MeleePoses
