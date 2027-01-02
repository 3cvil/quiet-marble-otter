










local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Stance = require(ReplicatedStorage:WaitForChild("Stance"))
local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local MeleePoses = require(ReplicatedStorage:WaitForChild("MeleePoses"))
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local BikePoses = require(ReplicatedStorage:WaitForChild("BikePoses"))
local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local BagToss = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BagToss"))
local BodyPoses = require(ReplicatedStorage:WaitForChild("BodyPoses"))
local TurretPose = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TurretPose"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local GunModVisuals = require(ReplicatedStorage:WaitForChild("GunModVisuals"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local HeldGrip = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HeldGrip"))
local SightDots = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SightDots"))
local IsFirstPerson = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IsFirstPerson"))
local GunMotion = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunMotion"))
local ShellLoad = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShellLoad"))
local BoltReload = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BoltReload"))
local BreakOpen = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BreakOpen"))
local IdleActs = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IdleActs"))
local GunIdles = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunIdles"))
local WallRoom = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("WallRoom"))
local AimRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("GunAim")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera


local ARM_LENGTH = 2
local SPRINT_SPEED = 14
local SPRINT_AFTER_SHOT = 0.45
local READY_AFTER_SHOT = 2
local RELAXED_PITCH = math.rad(12)
local STANDING_SPEED = 2
local BLADE = 0


local HANDLE_ROTATION = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1))




local LOAD_TIP = math.rad(40)
local LOAD_OUT = Vector3.new(0.28, 0, 0)
local LOAD_NUDGE = 0.04
local POSES = {
	Rifle = {

		Ready = { Hand = Vector3.new(0.9, 0.5, -1.35), Barrel = Vector3.new(0, 0, -1), Top = Vector3.new(0, 1, 0) },

		ADS = { Hand = Vector3.new(0.5, 1.05, -1.25), Barrel = Vector3.new(0, 0, -1), Top = Vector3.new(0, 1, 0) },

		Idle = { Hand = Vector3.new(0.75, 0.25, -1.35), Barrel = Vector3.new(-0.15, -0.25, -0.95), Top = Vector3.new(-0.05, 0.96, -0.25) },

		Sprint = { Hand = Vector3.new(0.6, 0.3, -1.15), Barrel = Vector3.new(-0.3, -0.5, -0.81), Top = Vector3.new(-0.1, 0.85, -0.52) },


		Lowered = { Hand = Vector3.new(0.6, -0.2, -1), Barrel = Vector3.new(-0.743, -0.669, 0), Top = Vector3.new(-0.669, 0.743, 0) },

		Draw = { Hand = Vector3.new(1.05, -0.35, -0.75), Barrel = Vector3.new(-0.2, -0.62, -0.76), Top = Vector3.new(0, 0.78, -0.62) },

		Load = { Hand = Vector3.new(0.85, 0.7, -1.25), Barrel = Vector3.new(-0.14, 0.2, -0.97), Top = Vector3.new(0, 0.98, 0.2) },
	},
	Pistol = {

		Ready = { Hand = Vector3.new(0.15, 0.55, -1.9), Barrel = Vector3.new(0, 0, -1), Top = Vector3.new(0, 1, 0) },

		ADS = { Hand = Vector3.new(0.12, 1.0, -1.95), Barrel = Vector3.new(0, 0, -1), Top = Vector3.new(0, 1, 0) },

		Idle = { Hand = Vector3.new(0.25, 0.05, -1.5), Barrel = Vector3.new(-0.05, -0.5, -0.86), Top = Vector3.new(0, 0.86, -0.5) },

		Sprint = { Hand = Vector3.new(0.85, -0.4, -0.9), Barrel = Vector3.new(0, -0.9, -0.42), Top = Vector3.new(0, 0.42, -0.9) },

		Lowered = { Hand = Vector3.new(0.2, -0.85, -1.15), Barrel = Vector3.new(-0.5, -0.8, -0.3), Top = Vector3.new(-0.1, 0.4, -0.9) },

		Draw = { Hand = Vector3.new(1.1, -0.75, -0.45), Barrel = Vector3.new(0, -0.6, -0.8), Top = Vector3.new(0, 0.8, -0.6) },
	},
}


local BASH = {
	Pistol = {
		Windup = { Hand = Vector3.new(1.05, 1.35, -0.6), Barrel = Vector3.new(0.1, 0.87, 0.48), Top = Vector3.new(0, -0.5, 0.87), Yaw = -28, Lean = 5 },
		Mid = { Hand = Vector3.new(0.55, 1.2, -1.6), Barrel = Vector3.new(-0.1, 0.77, -0.64), Top = Vector3.new(0, 0.64, 0.77), Yaw = 2, Lean = -4 },
		Strike = { Hand = Vector3.new(-0.2, 0.25, -1.75), Barrel = Vector3.new(-0.5, -0.35, -0.79), Top = Vector3.new(0.1, 0.9, -0.4), Yaw = 32, Lean = -12 },
	},
	Rifle = {
		Windup = { Hand = Vector3.new(0.95, 0.1, -0.3), Barrel = Vector3.new(-0.4, 0.02, -1), Top = Vector3.new(0, 1, 0.02), Yaw = -26, Lean = 4 },
		Mid = { Hand = Vector3.new(0.72, 0.4, -1.15), Barrel = Vector3.new(-0.12, 0.06, -1), Top = Vector3.new(0, 1, 0.06), Yaw = -4, Lean = -5 },
		Strike = { Hand = Vector3.new(0.5, 0.6, -1.85), Barrel = Vector3.new(0.17, 0.08, -1), Top = Vector3.new(0, 1, 0.08), Yaw = 16, Lean = -13 },
	},
}
local BASH_LEFT = Vector3.new(-0.35, 0.35, -1.25)
local AIM_PIVOT = Vector3.new(0.9, 0.6, -0.2)


local RIGHT_ROOT = Vector3.new(1.25, -0.15, 0.1)
local LEFT_ROOT = Vector3.new(-1.25, -0.15, 0.1)

local LOWERED_ROOT = Vector3.new(1.45, 0.75, 0)
local ARM_TUCK = 1
local RIGHT_RISE = math.rad(38)
local LEFT_RISE = math.rad(48)
local PALM = 0.1
local LOWERED_PALM = 0.3
local LOWERED_BEHIND = 0.64
local BELT = Vector3.new(-0.6, -0.8, -0.5)
local OVER_BELT, OVER_ROUND = Vector3.new(-2, -0.4, 0), Vector3.new(-1.5, 1, 0.5)
local OVER_UNDER = 0.25
local UNDER = 0.42




local FP_HIP_SIGHT = { Rifle = Vector3.new(0.4, -0.36, -1.15), Pistol = Vector3.new(0.24, -0.2, -1.65) }
local FP_HIP_TURN = { Rifle = CFrame.Angles(0, math.rad(4), math.rad(-5)), Pistol = CFrame.Angles(0, math.rad(3), math.rad(-3)) }

local FP_WHOLE_GUN_AHEAD = 2
local FP_EYE_RELIEF = { Rifle = 0.8, Pistol = 1.35, RedDot = 0.85, Holo = 0.95, Scope = 0.45 }


local FP_FOREARM = {
	Rifle = { Right = Vector3.new(0.6, -0.45, -0.66).Unit, Left = Vector3.new(0.72, 0.42, -0.55).Unit },
	Pistol = { Right = Vector3.new(0.42, -0.2, -0.88).Unit, Left = Vector3.new(0.42, 0.38, -0.82).Unit },
}
local FP_FOREARM_LENGTH = 2.6
local FP_ARM_THICKNESS = 1
local FP_EYE_CLEARANCE = 0.15
local FP_EYE_AHEAD = 0.25
local FP_UNDER_EYE = 0.06
local FP_BLOCK_BEHIND = 0.4
local FP_REAR_AHEAD = 0.25


local FP_HAND_UNDER = { Rifle = 0.3, Pistol = -0.02, FistBelow = 0.76 }
local FP_OFFSCREEN = Vector3.new(-0.25, -1.5, -0.7)
local SHELL_ALONG = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis)
local MAG_LOOK = 0.8
local SHELL_OUT = 0.05
local FP_LOAD_ARM = Vector3.new(-0.42, -0.72, 0.55).Unit
local function Ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local FP_AIM_ROTATION = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1), Vector3.yAxis) * HANDLE_ROTATION
local SIGHT_ABOVE_BORE = 0.22
local BASE_FOV = 70
local ADS_ZOOM = { Rifle = 14, Pistol = 10 }


local ADS_HEAD = {
	Rifle = CFrame.Angles(math.rad(-7), 0, math.rad(-23)),
	Pistol = CFrame.Angles(math.rad(-4), 0, math.rad(-9)),
}

local ADS_EYE = {}
for kind, tilt in ADS_HEAD do ADS_EYE[kind] = Vector3.yAxis + tilt * Vector3.new(0.2, 0.6, -0.6) end
local ADS_HAND_LOW, ADS_HAND_HIGH = 0.4, 1.45

local states = {}
local SIDEWAYS_ROLL = math.rad(-80)


local bodyScale, bodyWidth = 1, 1
local LocalLowered = false
local leans = {}


local ORIGINAL_C0 = "BladeOriginalC0"
local TURNED_C0 = "BladeTurnedC0"


local function Remade(joint: Motor6D): boolean
	local turned = joint:GetAttribute(TURNED_C0)
	return typeof(turned) == "CFrame" and not joint.C0:FuzzyEq(turned, 1e-3)
end

local function RestoreStance(character: Model)
	local torso = character:FindFirstChild("Torso")
	if not torso then return end
	local wasBladed = false
	for _, name in { "Left Hip", "Right Hip", "Neck" } do
		local joint = torso:FindFirstChild(name)
		local original = joint and joint:GetAttribute(ORIGINAL_C0)
		if joint and typeof(original) == "CFrame" then
			if not Remade(joint) then joint.C0 = original end
			joint:SetAttribute(ORIGINAL_C0, nil)
			joint:SetAttribute(TURNED_C0, nil)
			wasBladed = true
		end
	end


	for _, name in { "Right Shoulder", "Left Shoulder" } do
		local joint = torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then joint.Transform = CFrame.identity end
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if wasBladed and rootJoint and rootJoint:IsA("Motor6D") then rootJoint.Transform = CFrame.identity end
end

local function Lerp(a, b, t) return a + (b - a) * t end


local function ArmTo(root: Vector3, target: Vector3): CFrame
	local delta = target - root
	local direction = if delta.Magnitude > 0.01 then delta.Unit else Vector3.new(0, -1, 0)
	local yAxis = -direction
	local xAxis = Vector3.yAxis:Cross(yAxis)
	xAxis = if xAxis.Magnitude > 0.01 then xAxis.Unit else Vector3.xAxis
	local zAxis = xAxis:Cross(yAxis)
	return CFrame.fromMatrix(target - direction * (ARM_LENGTH * bodyScale / 2), xAxis, yAxis, zAxis)
end


local function ArmFrom(root: Vector3, hand: Vector3, rise: number, palm: number, tuck: number?): CFrame
	local flat = Vector3.new(hand.X - root.X, 0, hand.Z - root.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local direction = flat * math.cos(rise) + Vector3.yAxis * math.sin(rise)

	if tuck and tuck > 0 then
		local toRoot = hand - root
		if toRoot.Magnitude > 0.01 then direction = direction:Lerp(toRoot.Unit, tuck).Unit end
	end
	local tip = hand + direction * palm
	return ArmTo(tip - direction * ARM_LENGTH * bodyScale, tip)
end

local function NewState(tool)
	return { Tool = tool, DrawnAt = os.clock(), AimTime = GunMotion.AimTime(tool), Sprint = 0, SprintVelocity = 0, Ready = 0, ReadyVelocity = 0, Equip = 0, EquipVelocity = 0, Kick = 0, LastShots = -1, LastShotTime = -math.huge, Pitch = 0, ADS = 0, ADSVelocity = 0 }
end

local Spring = GunMotion.Spring


local LEVER_HAND = Vector3.new(0.6, 0, 0.35)
local function LeverHand(tool: Tool, rack: number?): Vector3
	if not rack or not tool:GetAttribute("LeverAction") then return Vector3.zero end
	return LEVER_HAND * GunTiming.SlideOpen(rack, "Lever")
end

local CAMERA_ROLL = math.rad(9)

local function Step(state, tool: Tool, isLocal: boolean, aiming: boolean, ads: boolean, lowered: boolean, targetPitch: number, speed: number, dt: number)
	local shots = if isLocal then (tool:GetAttribute("LocalShot") or 0) else (tool:GetAttribute("ShotCount") or 0)
	if state.LastShots == -1 then state.LastShots = shots end
	state.Kick *= math.exp(-dt * 20)
	if shots ~= state.LastShots then
		state.LastShots, state.Act = shots, nil
		if isLocal then LocalLowered = false end
		local gap = os.clock() - state.LastShotTime
		state.LastShotTime = os.clock()
		local size = state.KickLook or GunSpread.KickLook(GunMods.For(tool), AmmoTypes.Calibre(tool))
		state.KickLook = size
		state.Kick = math.min(state.Kick + size, math.max(1.6, 1.2 * size))

		if isLocal and GunCrosshair.Offset() == Vector2.zero and not LocalPlayer:GetAttribute("AdminNoRecoil") then
			state.RollVelocity = (state.RollVelocity or 0) + CAMERA_ROLL * size * math.clamp(gap / 0.15, 0.3, 1) * (if math.random() < 0.5 then 1 else -1)
		end
	end
	state.Pitch = Lerp(state.Pitch, targetPitch, math.min(dt * 24, 1))
	state.Equip, state.EquipVelocity = Spring(state.Equip, state.EquipVelocity, 1, 320, 0.65, dt)
	state.Reload = GunTiming.ReloadProgress(tool, isLocal)
	state.Rack = GunTiming.RackProgress(tool, isLocal)
	local tube = ShellLoad.Tube(tool)
	state.Load = ShellLoad.Step(state.Load, if tube or BoltReload.Of(tool) then state.Reload else nil,
		if tube then tool:GetAttribute(if isLocal then "LocalShellsLeft" else "ShellsLeft") or 1 else 1,
		tool:GetAttribute("ReloadSeconds") or GunTiming.RELOAD, if tube then ShellLoad.LEAVE else BoltReload.DONE, dt)

	state.Speed = Lerp(state.Speed or 0, speed, math.min(dt * 5, 1))
	local raising = isLocal and os.clock() - (tool:GetAttribute("LocalRaise") or -math.huge) < SPRINT_AFTER_SHOT
	local wantSprint = (state.Speed > SPRINT_SPEED or (lowered and not aiming)) and os.clock() - state.LastShotTime > SPRINT_AFTER_SHOT and not ads and not raising

	local standing = state.Speed < STANDING_SPEED
	local wantReady = (standing or aiming or os.clock() - state.LastShotTime < READY_AFTER_SHOT) and not wantSprint
	state.Ready, state.ReadyVelocity = Spring(state.Ready, state.ReadyVelocity, if wantReady then 1 else 0, if wantReady then 420 else 160, 0.6, dt)
	state.Lower, state.LowerVelocity = Spring(state.Lower or 0, state.LowerVelocity or 0, if lowered and not aiming then 1 else 0, 260, 0.62, dt)
	state.Sprint, state.SprintVelocity = Spring(state.Sprint, state.SprintVelocity, if wantSprint then 1 else 0, if wantSprint then 170 else 300, 0.62, dt)
	if isLocal then tool:SetAttribute("LocalSprint", math.round(state.Sprint * 100) / 100) end

	local racking = state.Rack and not (os.clock() - state.LastShotTime < 0.8 and GunTiming.Cycle(tool))
	local wantADS = ads and not wantSprint and not state.Reload and not (state.Load and state.Load.Going) and not state.Bash and not racking

	local aimSpeed = if wantADS then GunMods.AimSpeed(tool) * HeavyArmour.Scale(tool.Parent, "AIM") else 1

	if wantADS then
		local left = (1 - math.clamp(state.ADS, 0, 1)) ^ (1 / 3) - dt * aimSpeed / state.AimTime
		state.ADS, state.ADSVelocity = 1 - math.max(left, 0) ^ 3, 0
	else
		state.ADS, state.ADSVelocity = Spring(state.ADS, state.ADSVelocity, 0, 330, 1, dt)
	end
end

local function HandPoints(tool: Tool): (Vector3, Vector3)
	local right = tool:GetAttribute("RightHand")
	local left = tool:GetAttribute("LeftHand")
	if typeof(right) ~= "Vector3" then right = Vector3.zero end
	if typeof(left) ~= "Vector3" then
		left = if tool:GetAttribute("Hold") == "Rifle" then Vector3.new(0, 0, 1) else Vector3.new(0.3, 0.2, 0.05)
	end
	return right, left
end



local function GunFrame(pose, rightHand: Vector3, handZ: number?): CFrame
	local hand = if handZ then Vector3.new(pose.Hand.X, pose.Hand.Y, handZ) else pose.Hand
	return CFrame.new(hand * bodyScale) * CFrame.lookAt(Vector3.zero, pose.Barrel, pose.Top) * HANDLE_ROTATION * CFrame.new(-rightHand)
end



local STOCK_POCKET_Z = -0.25
local STOCK_SHIFT_MIN, STOCK_SHIFT_MAX = -0.9, 0.35
local buttCache = setmetatable({}, { __mode = "k" })
local function ButtZ(tool: Tool): number?
	local cached = buttCache[tool]
	if cached ~= nil then return cached or nil end
	local handle = tool:FindFirstChild("Handle")
	local back
	if handle and handle:IsA("BasePart") then
		for _, part in tool:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local c = handle.CFrame:ToObjectSpace(part.CFrame)
				local half = (math.abs(c.XVector.Z) * part.Size.X + math.abs(c.YVector.Z) * part.Size.Y + math.abs(c.ZVector.Z) * part.Size.Z) / 2
				local z = c.Position.Z - half
				if not back or z < back then back = z end
			end
		end
	end
	buttCache[tool] = back or false
	return back
end
local function ShoulderZ(pose, tool: Tool, rightHand: Vector3): number?
	local butt = ButtZ(tool)
	if not butt then return nil end
	local z = STOCK_POCKET_Z - (rightHand.Z - butt) / bodyScale
	return math.clamp(z, pose.Hand.Z + STOCK_SHIFT_MIN, pose.Hand.Z + STOCK_SHIFT_MAX)
end


local SightPoint, Optic
local function AimedPose(pose, kind: string, tool: Tool, rightHand: Vector3)
	local eye = ADS_EYE[kind]
	local up = (SightPoint(tool, rightHand, Optic(tool)) - rightHand) / bodyScale
	return { Hand = Vector3.new(eye.X + up.Y, math.clamp(eye.Y + up.X, ADS_HAND_LOW, ADS_HAND_HIGH), pose.Hand.Z), Barrel = pose.Barrel, Top = pose.Top }
end



local function Bash(state, character: Model, tool: Tool, isLocal: boolean)
	local swing = if isLocal then MeleePoses.Local[character] else nil
	local at = if swing then swing.Move == "Bash" and swing.At
		elseif not isLocal and character:GetAttribute("MeleeMove") == "Bash" then character:GetAttribute("MeleeSwingAt") else nil
	local _, config = MeleeConfig.Of(tool)
	if not at or not config or not config.Bash then return nil end
	local attack, scale = config.Bash, MeleeConfig.TimeScale(character)
	local windup, strike, recover = attack.Windup * scale, attack.Strike * scale, attack.Recover * scale
	local t = MeleePoses.Held(GunTiming.Now(character) - at)
	if t < 0 or t >= windup + strike + recover then return nil end
	local shown = MeleePoses.Stopped(character, at, t)
	if t >= windup and state.BashedAt ~= at then
		state.BashedAt = at
		MeleePoses.Whoosh(tool, "Bash", false)
	end
	local poses = BASH[if tool:GetAttribute("Hold") == "Rifle" then "Rifle" else "Pistol"]
	local function Smooth(x) return x * x * (3 - 2 * x) end
	if shown < windup then
		local k = Smooth(shown / windup)
		return { To = poses.Windup, K = k, Off = k }
	elseif shown < windup + strike then
		local u = (shown - windup) / strike * 2
		if u < 1 then return { From = poses.Windup, To = poses.Mid, K = u ^ 1.9, Off = 1 } end
		return { From = poses.Mid, To = poses.Strike, K = 1 - (2 - u) ^ 2, Off = 1 }
	end
	local k = Smooth(math.clamp(((t - windup - strike) / recover - 0.12) / 0.88, 0, 1))
	return { From = poses.Strike, K = k, Off = 1 - k }
end


local FLOOR_GAP = 0.7
local LIFT_MOST = math.rad(80)
local cornersCache = setmetatable({}, { __mode = "k" })

local function LowCorners(tool: Tool): { Vector3 }
	local cached, now = cornersCache[tool], os.clock()
	local mods = tostring(tool:GetAttribute("Mods")) .. (if tool:FindFirstChild("Mods") then "+" else "")

	if cached and cached.Mods == mods and now - cached.At < (if cached.At - cached.First < 10 then 3 else 10) then return cached.Corners end
	local corners: { Vector3 } = {}
	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		local best = {}
		for _, part in tool:GetDescendants() do
			if not part:IsA("BasePart") or part.Transparency >= 1 then continue end
			local at, half = handle.CFrame:ToObjectSpace(part.CFrame), part.Size / 2
			for turn = 0, 4 do
				local way = Vector3.new(math.sin(turn * math.pi / 8), 0, math.cos(turn * math.pi / 8))
				local x, y, z = at.XVector:Dot(way), at.YVector:Dot(way), at.ZVector:Dot(way)
				local corner = at * Vector3.new(math.sign(x) * half.X, math.sign(y) * half.Y, math.sign(z) * half.Z)
				local reach = corner:Dot(way)
				if not best[turn] or reach > best[turn] then best[turn], corners[turn + 1] = reach, corner end
			end
		end
	end
	cornersCache[tool] = { At = now, First = if cached and cached.Mods == mods then cached.First else now, Mods = mods, Corners = corners }
	return corners
end
local function OffTheFloor(state, gun: CFrame, tool: Tool, rightHand: Vector3, body: CFrame): CFrame
	local corners, floor = LowCorners(tool), (FLOOR_GAP - 3) * bodyScale
	local held = body * gun
	local clear = true
	for _, corner in corners do
		if (held * corner).Y < floor then clear = false break end
	end
	if clear then return gun end
	local hand, barrel = held * rightHand, held.ZVector
	local axis = Vector3.new(-barrel.Z, 0, barrel.X)
	if axis.Magnitude < 0.05 then return gun end
	local function Lifted(step: number): (CFrame, boolean)
		local at = CFrame.new(hand) * CFrame.fromAxisAngle(axis.Unit, LIFT_MOST * step / 128) * CFrame.new(-hand) * held
		for _, corner in corners do
			if (at * corner).Y < floor then return at, false end
		end
		return at, true
	end

	local last = state.Lifted
	if last then
		local at, over = Lifted(last)
		if over and (last == 1 or not select(2, Lifted(last - 1))) then return body:ToObjectSpace(at) end
	end
	local low, high = 0, 128
	for _ = 1, 7 do
		local middle = (low + high) / 2
		if select(2, Lifted(middle)) then high = middle else low = middle end
	end
	state.Lifted = high
	return body:ToObjectSpace((Lifted(high)))
end





local function Solve(state, tool: Tool, ready: number, sprint: number, pitch: number, blade: number, body: CFrame?)
	local rightHand, leftHand = HandPoints(tool)
	local poses = if tool:GetAttribute("Hold") == "Rifle" then POSES.Rifle else POSES.Pistol
	local pivot = AIM_PIVOT * bodyScale
	local aim = CFrame.new(pivot) * CFrame.Angles(pitch, 0, 0) * CFrame.new(-pivot)
	local rifle = poses == POSES.Rifle
	local raised = GunFrame(poses.Ready, rightHand, rifle and ShoulderZ(poses.Ready, tool, rightHand) or nil)
	local ads = math.clamp(state.ADS or 0, 0, 1.1)
	if ads > 0.001 then
		local aimed = AimedPose(poses.ADS, if rifle then "Rifle" else "Pistol", tool, rightHand)
		raised = raised:Lerp(GunFrame(aimed, rightHand, rifle and ShoulderZ(aimed, tool, rightHand) or nil), ads)
	end
	local gun = GunFrame(poses.Idle, rightHand):Lerp(aim * raised, math.clamp(ready, -0.15, 1.15))
	if math.abs(sprint) > 0.001 then
		local carry = GunFrame(poses.Sprint, rightHand)
		local lower = math.clamp(state.Lower or 0, 0, 1)
		if poses.Lowered and lower > 0.001 then carry = carry:Lerp(GunFrame(poses.Lowered, rightHand), lower) end
		gun = gun:Lerp(carry, math.clamp(sprint, -0.15, 1.15))
	end

	state.Plain = gun
	if state.Act then gun = GunIdles.Gun(state, gun, rightHand, rightHand.Z - (ButtZ(tool) or rightHand.Z - 0.4), bodyScale, bodyWidth, HeavyArmour.Worn(tool.Parent), GunFrame) end


	local kick = state.Kick
	local reload = state.Reload
	local load, bolt = state.Load, BoltReload.Of(tool)
	local loadShare = if load then (if bolt and reload then reload else load.Share) else 0
	if load then
		local up = GunFrame(poses.Load, rightHand, ShoulderZ(poses.Load, tool, rightHand))
		local nudge = if bolt then BoltReload.Nudge(loadShare) else ShellLoad.Nudge(loadShare)
		up = up * CFrame.new(rightHand) * CFrame.Angles(0, 0, if bolt then BoltReload.Tip(loadShare) else LOAD_TIP) * CFrame.new(-rightHand)
		gun = gun:Lerp(up + Vector3.yAxis * LOAD_NUDGE * nudge * bodyScale, load.Up)
	end
	local breaks = reload and BreakOpen.Of(tool)
	local tilt = if load then 0 elseif reload then math.sin(math.pi * reload) elseif state.Rack then 0.35 * math.sin(math.pi * state.Rack) else 0

	local equip = math.clamp(state.Equip or 1, 0, 1.1)
	local frozen = GunTiming.Frozen()
	if frozen then equip = math.min(frozen / 0.16, 1) end
	if (equip < 0.999 or math.abs(state.EquipVelocity or 0) > 0.05) and poses.Draw then gun = GunFrame(poses.Draw, rightHand):Lerp(gun, equip) end
	gun = gun * CFrame.new(rightHand) * CFrame.Angles(0, -0.14 * kick - 0.2 * tilt, (if breaks then 0.1 else 0.6) * tilt) * CFrame.new(-rightHand)
	gun = gun * CFrame.new(0, 0, -0.2 * kick)

	local cant = state.Cant or 0
	if cant > 0.001 and poses == POSES.Pistol then
		gun = gun * CFrame.new(rightHand) * CFrame.Angles(0, 0, SIDEWAYS_ROLL * cant) * CFrame.new(-rightHand)
	end
	if blade ~= 0 then gun = CFrame.Angles(0, -blade, 0) * gun end
	local bash = state.Bash
	if bash then
		gun = (if bash.From then GunFrame(bash.From, rightHand) else gun):Lerp(if bash.To then GunFrame(bash.To, rightHand) else gun, bash.K)
	end

	if body then gun = OffTheFloor(state, gun, tool, rightHand, body) end
	local rightPoint = gun * (rightHand + LeverHand(tool, state.Rack))
	local leftPoint = gun * leftHand
	if bash and not rifle then leftPoint = leftPoint:Lerp(BASH_LEFT * bodyScale, bash.Off) end
	if load then
		if bolt then
			local share = if reload then 1 else load.Hand
			leftPoint = leftPoint:Lerp(gun * BoltReload.Left(bolt, loadShare, leftHand, gun:PointToObjectSpace(BELT)), share)
			rightPoint = rightPoint:Lerp(gun * BoltReload.Right(bolt, loadShare, rightHand), share)
		else
			leftPoint = leftPoint:Lerp(ShellLoad.Hand(loadShare, BELT, gun * ShellLoad.Port(tool, leftHand), gun:VectorToWorldSpace(LOAD_OUT)), load.Hand)
		end
	elseif breaks then
		leftPoint = gun * (BreakOpen.Hand(breaks, reload, leftHand, Vector3.xAxis, gun:PointToObjectSpace(BELT)))
	elseif reload then
		local magwell = gun * Vector3.new(if tool:GetAttribute("TopMag") then -0.35 else 0.6, 0, (rightHand.Z + leftHand.Z) / 2)
		if reload < 0.2 then leftPoint = leftPoint:Lerp(magwell, reload / 0.2)
		elseif reload < 0.8 then
			local down = if reload < 0.5 then math.sin((reload - 0.2) / 0.3 * math.pi / 2) else 1 - math.sin((reload - 0.5) / 0.3 * math.pi / 2)
			leftPoint = magwell:Lerp(if state.Over then OVER_BELT else BELT, down)
			if state.Over then leftPoint += OVER_ROUND * math.sin(math.pi * down) end
		else leftPoint = magwell:Lerp(gun * leftHand, (reload - 0.8) / 0.2) end
	end
	local hanging = 0
	state.LetGo = 0
	if state.Act then leftPoint, state.LetGo, hanging = GunIdles.Hands(state, gun, leftPoint, rightHand, leftHand, rifle) end

	local rack = state.Rack
	local worked = rack and not reload and GunTiming.RackKind(tool)
	if worked == "Pump" then
		leftPoint = gun * (leftHand - Vector3.zAxis * 0.3 * GunTiming.SlideOpen(rack, "Pump"))
	elseif worked and worked ~= "Lever" then
		local marks = GunTiming.Marks[worked]
		local open = if rack < marks.Release then GunTiming.SlideOpen(rack, worked) else 1
		local hold = gun * Vector3.new(-0.35, 0, rightHand.Z + (if rifle then 0.35 else -0.15) - 0.22 * open)
		leftPoint = leftPoint:Lerp(hold, if rack < marks.Release then Ease(rack / marks.Grab) else Ease((1 - rack) / (1 - marks.Release)))
	end

	local gunDown = gun:VectorToWorldSpace(Vector3.new(1, 0, 0))

	local hang = math.clamp(state.Lower or 0, 0, 1) * math.clamp(sprint, 0, 1)
	local away = if rifle and hang > 0.001 then gunDown:Lerp(Vector3.zAxis, hang).Unit else gunDown
	local gap = if state.Over then OVER_UNDER elseif rifle then Lerp(UNDER, LOWERED_BEHIND, hang) else UNDER
	local rightArmPoint = rightPoint + away * gap
	local leftArmPoint = leftPoint + away * gap
	local leftPalm = if rifle then LOWERED_PALM * hang else 0
	local rightPalm = math.max(PALM, leftPalm)

	local level = if poses == POSES.Pistol then math.clamp(ready, 0, 1) * (1 - math.clamp(sprint, 0, 1)) else 0
	local rightRise = Lerp(RIGHT_RISE, math.rad(12), level)
	local leftRise = Lerp(LEFT_RISE, math.rad(16), level)
	local rootScale = Vector3.new(bodyWidth, 1, 1) * bodyScale
	hanging = math.max(hang, hanging, state.Over or 0)
	local rightRoot = RIGHT_ROOT:Lerp(LOWERED_ROOT, hanging)
	local leftRoot = LEFT_ROOT:Lerp(LOWERED_ROOT * Vector3.new(-1, 1, 1), hanging)
	return gun, ArmFrom(rightRoot * rootScale, rightArmPoint, rightRise, rightPalm, ARM_TUCK), ArmFrom(leftRoot * rootScale, leftArmPoint, leftRise, leftPalm, ARM_TUCK)
end


local function SetJoint(joint: Motor6D, partInTorso: CFrame)

	joint.Transform = joint.C0:Inverse() * partInTorso * joint.C1
end

local MOUSE_AIM_RANGE = 1000
local mouseAimParams = RaycastParams.new()
mouseAimParams.FilterType = Enum.RaycastFilterType.Exclude
local function MouseAimParams(character: Model): RaycastParams
	mouseAimParams.FilterDescendantsInstances = { character, Camera, workspace:FindFirstChild("Temp"), workspace:FindFirstChild("GunFX") }
	return mouseAimParams
end


local function UnderCursor(character: Model): Vector3
	local AimRay = require(ReplicatedStorage.Client.AimRay)
	if AimRay.Found then return AimRay.Found end
	local at = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then UserInputService:GetMouseLocation() else GunCrosshair.Middle()
	local ray = Camera:ViewportPointToRay(at.X, at.Y)
	local hit = AimRay.Cast(ray, MOUSE_AIM_RANGE, MouseAimParams(character), character:GetPivot().Position)
	local at = if hit then hit.Position else ray.Origin + ray.Direction * MOUSE_AIM_RANGE
	AimRay.Found = at
	return at
end




local HOLSTER_TIME = 0.3
local function EndHolster(state)
	if state.Ghost then state.Ghost.Model:Destroy() end
	state.Ghost, state.Holster = nil, nil
	IdleActs.Up[state.Tool] = nil
end
local function BuildGhost(tool: Tool)
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return nil end
	local model = Instance.new("Model")
	model.Name = "HolsterGhost"
	local parts = {}
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and part ~= handle and part.Transparency < 1 then
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then child:Destroy() end
			end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
			copy.Parent = model
			table.insert(parts, { copy, BoltReload.Rest(tool, part) or handle.CFrame:ToObjectSpace(part.CFrame) })
		end
	end
	model.Parent = workspace:FindFirstChild("Temp") or workspace
	return { Model = model, Parts = parts }
end

local viewmodel



local function Fidget(state, character: Model, tool: Tool, player: Player?, ads: boolean, speed: number, dt: number)
	local load = state.Load
	local raised, off = tool:GetAttribute("LocalRaise"), tool:GetAttribute("RailOff")
	local lit = off ~= state.RailOff
	state.RailOff = off
	local busy = ads or lit or BagToss.Robbing(character) or state.Reload ~= nil or state.Rack ~= nil or (load ~= nil and load.Going) or state.Bash ~= nil or state.Sprint > 0.2 or speed > SPRINT_SPEED
		or state.Equip < 0.98 or (state.Wall or 0) > 0.05 or os.clock() - state.LastShotTime < READY_AFTER_SHOT
		or (raised ~= nil and character == LocalPlayer.Character and os.clock() - raised < READY_AFTER_SHOT) or not BodyPoses.Calm(character)
	state.Has = state.Has or function()
		local right, muzzle = HandPoints(tool), tool:FindFirstChild("Muzzle")
		local handle = tool:FindFirstChild("Handle")
		local ahead = if muzzle and handle then handle.CFrame:PointToObjectSpace(muzzle.Position).Z else right.Z
		return GunIdles.Has(tool, character, (right.Z - (ButtZ(tool) or right.Z)) / bodyScale, (ahead - right.Z) / bodyScale)
	end
	GunIdles.Step(state, tool, if player then player.UserId else 1, speed, busy, dt, state.Has)

	state.Up = state.Up or function()
		GunIdles.Stop(state, tool)
		state.Solved = nil
		local torso, arm = character:FindFirstChild("Torso"), character:FindFirstChild("Right Arm")
		local grip = arm and HeldGrip(arm)
		if grip and torso and state.Plain then grip.C0 = arm.CFrame:ToObjectSpace(torso.CFrame * state.Plain) * grip.C1 end
		if not viewmodel or viewmodel.Tool ~= tool or not viewmodel.Raise then return end
		for _, entry in viewmodel.GunParts do entry[1].CFrame = viewmodel.Raise * entry[1].CFrame end
		if viewmodel.Right then viewmodel.Right.CFrame = viewmodel.Raise * viewmodel.Right.CFrame end
		viewmodel.Raise = nil
	end
	IdleActs.Up[tool] = if state.Act then state.Up else nil
end

local function PoseCharacter(character: Model, dt: number)
	local tool = character:FindFirstChildOfClass("Tool")
	local isLocal = character == LocalPlayer.Character
	local holstering = false
	if not tool or not tool:HasTag("Gun") then
		local old = states[character]
		local firstPerson = isLocal and IsFirstPerson(character)
		if old and not tool and not firstPerson and old.Tool and old.Tool:FindFirstChild("Handle") and (old.Holster or 0) < 1 then
			holstering = true
			tool = old.Tool
		else
			if old then
				if old.Act then GunIdles.Stop(old, old.Tool) end
				EndHolster(old)
				RestoreStance(character)
			end
			states[character] = nil
			return
		end
	end
	local state = states[character]
	if not state or state.Tool ~= tool then
		if state then
			if state.Act then GunIdles.Stop(state, state.Tool) end
			EndHolster(state)
		end
		state = NewState(tool)
		states[character] = state
	elseif state.Holster and not holstering then
		EndHolster(state)
	end
	local torso = character:FindFirstChild("Torso")
	if torso then bodyScale, bodyWidth = torso.Size.Y / 2, torso.Size.X / torso.Size.Y end
	local targetPitch = 0
	local aiming, lowered, ads
	if holstering then
		aiming, lowered, ads = false, false, false
	elseif isLocal then
		local held = PlayerSettings.Held("Aim")
			and not character:GetAttribute("Sprinting")
		ads = held and not tool:GetAttribute("NoADS")
		state.WantADS = ads
		lowered = LocalLowered
		if character:GetAttribute("GunLoweredLocal") ~= lowered then character:SetAttribute("GunLoweredLocal", lowered) end
		state.Lowered = lowered
		aiming = held or (not lowered and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)
		state.Aiming = aiming
		if torso then



			local shoulders = torso.CFrame * (AIM_PIVOT * bodyScale)
			local toTarget = UnderCursor(character) - shoulders

			local look = torso.CFrame:VectorToObjectSpace(if toTarget.Magnitude > 2 then toTarget.Unit else Camera.CFrame.LookVector)


			local limit = if aiming or ads or os.clock() - state.LastShotTime < READY_AFTER_SHOT then 1.1 else RELAXED_PITCH
			local free = require(ReplicatedStorage.Client.FreeLook).Held
			targetPitch = math.clamp(math.asin(math.clamp(if free then free.LookVector.Y else look.Y, -1, 1)), -limit, limit)
		end
	else
		targetPitch = character:GetAttribute("AimPitch") or 0
		aiming = character:GetAttribute("GunAiming") == true
		lowered = character:GetAttribute("GunLowered") == true
		ads = character:GetAttribute("GunADS") == true
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
	state.Bash = if holstering then nil else Bash(state, character, tool, isLocal)
	if holstering then
		if not state.Holster then
			state.Holster = 0
			state.Ghost = BuildGhost(tool)
			state.Reload, state.Rack = nil, nil
			if state.Load then state.Load.More = false end
		end
		state.Load = ShellLoad.Step(state.Load, nil, 1, 1, 1, dt)
		local hold = workspace:GetAttribute("StudioHolsterHold")
		state.Holster = if type(hold) == "number" and RunService:IsStudio() then hold else state.Holster + dt / HOLSTER_TIME
		local t = math.clamp(state.Holster, 0, 1)
		state.Equip, state.EquipVelocity = 1 - t * t * (3 - 2 * t), 0
		state.ADS, state.ADSVelocity = state.ADS * math.exp(-dt * 20), 0
		state.Kick *= math.exp(-dt * 20)
		state.Pitch = Lerp(state.Pitch, 0, math.min(dt * 12, 1))
	else
		Step(state, tool, isLocal, aiming or ads, ads, lowered, targetPitch, Vector3.new(velocity.X, 0, velocity.Z).Magnitude, dt)
	end
	local rifle = tool:GetAttribute("Hold") == "Rifle"
	local owner = Players:GetPlayerFromCharacter(character)
	if holstering then
		if state.Act then GunIdles.Stop(state, tool) else IdleActs.Up[tool] = nil end
	else
		Fidget(state, character, tool, owner, ads, Vector3.new(velocity.X, 0, velocity.Z).Magnitude, dt)
	end

	local grip = if isLocal then PlayerSettings.Get("PistolGrip") else owner and owner:GetAttribute("PistolGrip")
	local wantCant = if grip == 1 and not rifle and not holstering and not state.Reload and not state.Rack
		then math.clamp(state.Ready, 0, 1) * (1 - math.clamp(state.ADS, 0, 1)) * (1 - math.clamp(state.Sprint, 0, 1)) else 0
	state.Cant = Lerp(state.Cant or 0, wantCant, math.min(dt * 12, 1))
	local rightArm = character:FindFirstChild("Right Arm")
	if not (torso and rightArm) then return end
	local rightShoulder = torso:FindFirstChild("Right Shoulder")
	local leftShoulder = torso:FindFirstChild("Left Shoulder")
	local rightGrip = HeldGrip(rightArm)
	if not (rightShoulder and leftShoulder and (rightGrip or holstering)) then return end

	local sprint = math.clamp(state.Sprint, 0, 1)
	local ready = math.clamp(state.Ready, 0, 1)
	local blade = if rifle then BLADE * (1 - sprint) * (0.4 + 0.6 * ready) else 0
	if holstering then blade *= math.clamp(state.Equip, 0, 1) end
	local rootJoint = root and root:FindFirstChild("RootJoint")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local PoseRate = require(ReplicatedStorage.Client.PoseRate)
	local body = if rootJoint and humanoid and not humanoid.Sit then rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse() else nil
	local gun, rightArmCFrame, leftArmCFrame
	if state.Solved and not isLocal and not holstering and root and os.clock() - state.SolvedAt < PoseRate.REST and PoseRate.Small(root.Position) then
		gun, rightArmCFrame, leftArmCFrame = state.Solved, state.SolvedRight, state.SolvedLeft
	else
		gun, rightArmCFrame, leftArmCFrame = Solve(state, tool, state.Ready, state.Sprint, state.Pitch * ready * (1 - sprint), blade, body)
		state.Solved, state.SolvedRight, state.SolvedLeft, state.SolvedAt = gun, rightArmCFrame, leftArmCFrame, os.clock()
	end
	local bolt = state.Reload and BoltReload.Of(tool)
	if bolt then BoltReload.Pose(tool, bolt, state.Reload, gun:PointToObjectSpace(BELT)) end
	local breaks = state.Reload and BreakOpen.Of(tool)
	if breaks then BreakOpen.Pose(tool, breaks, state.Reload, gun:PointToObjectSpace(BELT)) end

	if rootJoint then
		local lean = leans[character] and leans[character].Lean or 0
		local stance = rootJoint.C0:Inverse() * CFrame.Angles(0, blade, 0) * rootJoint.C1
		rootJoint.Transform = stance:Lerp(rootJoint.Transform, lean)
		local undo = CFrame.Angles(0, -blade, 0)

		local turned = state.Blade ~= blade or os.clock() - (state.BladeAt or 0) > 1
		if turned then state.Blade, state.BladeAt = blade, os.clock() end
		for _, name in if turned then { "Left Hip", "Right Hip", "Neck" } else {} do
			local joint = torso:FindFirstChild(name)
			if joint then
				local original = joint:GetAttribute(ORIGINAL_C0)
				if typeof(original) ~= "CFrame" or Remade(joint) then
					original = joint.C0
					joint:SetAttribute(ORIGINAL_C0, original)
				end
				joint.C0 = undo * original
				joint:SetAttribute(TURNED_C0, joint.C0)
			end
		end
	end
	if state.Bash then
		local bash = state.Bash
		local from, to = bash.From, bash.To
		local yaw = Lerp(from and from.Yaw or 0, to and to.Yaw or 0, bash.K)
		local lean = Lerp(from and from.Lean or 0, to and to.Lean or 0, bash.K)
		MeleePoses.Plant(character, CFrame.Angles(math.rad(lean), math.rad(yaw), 0), 1)
	end
	SetJoint(rightShoulder, rightArmCFrame)
	if rifle then
		local free = leftShoulder.Transform
		SetJoint(leftShoulder, leftArmCFrame)
		if state.LetGo > 0 then leftShoulder.Transform = leftShoulder.Transform:Lerp(free, state.LetGo) end
	else

		local held = leftShoulder.C0:Inverse() * leftArmCFrame * leftShoulder.C1
		leftShoulder.Transform = held:Lerp(leftShoulder.Transform, math.max(state.LetGo, sprint * (1 - math.clamp(state.Lower or 0, 0, 1))))
	end
	if rightGrip then

		local at = rightArmCFrame:Inverse() * gun * rightGrip.C1
		if not rightGrip.C0:FuzzyEq(at, 1e-4) then rightGrip.C0 = at end
	elseif state.Ghost then
		local handleCFrame = torso.CFrame * gun
		for _, entry in state.Ghost.Parts do entry[1].CFrame = handleCFrame * entry[2] end
	end

	local neck = torso:FindFirstChild("Neck")
	local adsAmount = math.clamp(state.ADS, 0, 1) * (1 - sprint)
	if neck and adsAmount > 0.001 then
		local tilt = CFrame.Angles(state.Pitch * 0.8, 0, 0) * ADS_HEAD[if rifle then "Rifle" else "Pistol"]
		local head = CFrame.new(neck.C0.Position) * tilt * CFrame.new(-neck.C1.Position)
		local posed = neck.C0:Inverse() * head * neck.C1
		neck.Transform = neck.Transform:Lerp(posed, adsAmount)
	end
	if neck and state.Act then GunIdles.Head(state, neck) end
end


local ModsKey, FindMagazine

local function DestroyViewmodel()
	if viewmodel then viewmodel.Model:Destroy() end
	viewmodel = nil
end



function ModsKey(tool: Tool): string
	return tostring(tool:GetAttribute("Mods")) .. (if tool:FindFirstChild("Mods") then "+" else "") .. (if tool:GetAttribute("RoundsMade") then "r" else "")
end





function FindMagazine(tool: Tool, gunParts): { any }?
	for _, entry in gunParts do
		if entry[5].Name == "Magazine" or entry[5].Name == "Container" or entry[5]:GetAttribute("OwnMag") or entry[5]:GetAttribute("TopMag") then return entry end
	end
	for _, entry in gunParts do
		if entry[5]:GetAttribute("Mod") == "DrumMag" then return entry end
	end
	local tip = tool:GetAttribute("ModMag")
	local category = tool:GetAttribute("Category")
	if tool:GetAttribute("Hold") ~= "Rifle" or typeof(tip) ~= "Vector3" or category == "Shotgun" or GunTiming.Cycle(tool) then return nil end
	local right = HandPoints(tool)
	local best, bestDistance = nil, 0.45
	for _, entry in gunParts do
		local centre = entry[2].Position
		if centre.X > 0.05 and centre.X < tip.X and math.abs(centre.Y) < 0.15 and math.abs(centre.Z - right.Z) > 0.3 then
			local distance = (centre - Vector3.new(tip.X * 0.6, 0, tip.Z)).Magnitude
			if distance < bestDistance then best, bestDistance = entry, distance end
		end
	end
	return best
end



local function WithMagazine(part: BasePart): boolean
	return part:GetAttribute("InMag") or part:GetAttribute("Belt") or part:GetAttribute("Mod") == "DrumMag" or string.find(part.Name, "^Container ") ~= nil
end



local OPTIC_ZOOM = { Scope = 50, Holo = 38.7, RedDot = 31.4 }
function Optic(tool: Tool): string?
	local fitted = GunMods.Kit(tool)
	for id in OPTIC_ZOOM do
		if fitted[id] then return id end
	end

	return tool:GetAttribute("BuiltInOptic")
end


local ARM_NAMES = { ["Right Arm"] = true, ["Left Arm"] = true }

local function ArmAccessories(character: Model)
	local list = {}
	local parts = {}
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle then table.insert(parts, handle) end
	end
	local wearables = character:FindFirstChild("Wearables")
	if wearables then
		for _, part in wearables:GetDescendants() do
			if part:IsA("BasePart") then table.insert(parts, part) end
		end
	end

	for name in ARM_NAMES do
		local kit, arm = character:FindFirstChild("Armour " .. name), character:FindFirstChild(name)
		for _, piece in if kit and arm then kit:GetChildren() else {} do
			if piece:IsA("BasePart") and piece.Transparency < 1 and (piece.Name == "Pad" or arm.CFrame:PointToObjectSpace(piece.Position).Y < 0) then
				table.insert(list, { piece, arm })
			end
		end
	end
	for _, part in parts do
		local weld = part:FindFirstChildWhichIsA("JointInstance")
		local arm = weld and ((weld.Part0 and ARM_NAMES[weld.Part0.Name] and weld.Part0) or (weld.Part1 and ARM_NAMES[weld.Part1.Name] and weld.Part1))
		if arm and arm.Parent == character then table.insert(list, { part, arm }) end
	end
	return list
end
local function OutfitKey(character: Model): string
	local key = {}
	for _, item in character:GetChildren() do
		if item:IsA("Shirt") then table.insert(key, item.ShirtTemplate)
		elseif item:IsA("Accessory") then table.insert(key, item.Name) end
	end
	local wearables = character:FindFirstChild("Wearables")
	if wearables then
		for _, part in wearables:GetChildren() do table.insert(key, part.Name) end
	end
	for name in ARM_NAMES do
		local arm = character:FindFirstChild(name)
		if arm then table.insert(key, arm.Color:ToHex()) end
		if character:FindFirstChild("Armour " .. name) then table.insert(key, "Armour") end
	end

	for _, pair in ArmAccessories(character) do
		local mesh = pair[1]:FindFirstChildWhichIsA("SpecialMesh")
		if mesh then table.insert(key, mesh.TextureId .. tostring(mesh.Scale)) end
	end
	table.sort(key)
	return table.concat(key, "|")
end

local function BuildViewmodel(character: Model, tool: Tool)
	DestroyViewmodel()
	local model = Instance.new("Model")
	model.Name = "Viewmodel"

	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.EvaluateStateMachine, humanoid.RequiresNeck = false, false
	humanoid.Parent = model

	local body = {}
	for _, name in { "HumanoidRootPart", "Torso", "Head" } do
		local real = character:FindFirstChild(name)
		if not real then continue end
		local part = Instance.new("Part")
		part.Name, part.Size, part.Transparency, part.CFrame = name, real.Size, 1, Camera.CFrame * CFrame.new(0, 0, 2)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.CollisionGroup = "Viewmodel"
		part.Parent = model
		table.insert(body, part)
	end
	for _, item in character:GetChildren() do
		if item:IsA("Shirt") or item:IsA("BodyColors") then item:Clone().Parent = model end
	end
	local function Arm(name: string): BasePart?
		local real = character:FindFirstChild(name)
		if not real then return nil end
		local arm = Instance.new("Part")
		arm.Name = name
		arm.Size = real.Size
		arm.Color = real.Color
		arm.Material = real.Material
		arm.CFrame = Camera.CFrame * CFrame.new(0, -1, -1)
		arm.Anchored, arm.CanCollide, arm.CanQuery, arm.CanTouch, arm.CastShadow = true, false, false, false, false
		arm.Parent = model
		return arm
	end
	local right, left = Arm("Right Arm"), Arm("Left Arm")
	local viewSize = require(ReplicatedStorage.Client.PistolSize)(tool)


	local armWear = {}
	for _, pair in ArmAccessories(character) do
		local handle, realArm = pair[1], pair[2]
		local copy = handle:Clone()
		for _, child in copy:GetChildren() do
			if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then child:Destroy() end
		end
		copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
		local mesh = copy:FindFirstChildWhichIsA("SpecialMesh")
		if mesh and mesh.MeshType == Enum.MeshType.FileMesh then mesh.Scale, mesh.Offset = mesh.Scale / viewSize, mesh.Offset / viewSize end

		if mesh and handle:GetAttribute("Worn") == "Watch" then mesh.Scale /= realArm.Size / Vector3.new(FP_ARM_THICKNESS, ARM_LENGTH, FP_ARM_THICKNESS) end
		copy.Size /= viewSize
		copy.Parent = model
		local fromHandEnd = CFrame.new(0, realArm.Size.Y / 2, 0) * realArm.CFrame:ToObjectSpace(handle.CFrame)
		fromHandEnd = fromHandEnd.Rotation + fromHandEnd.Position / viewSize
		table.insert(armWear, { copy, if realArm.Name == "Right Arm" then "Right" else "Left", fromHandEnd })
	end


	local handle = tool:FindFirstChild("Handle")
	local gunParts = {}


	local rail = tool:GetAttribute("ModTop")
	local foldIrons = Optic(tool) ~= nil and not tool:GetAttribute("BuiltInOptic") and typeof(rail) == "Vector3"
	local function IsIronSight(part: BasePart): boolean
		if not foldIrons or part.Parent.Name == "Mods" then return false end
		if part:GetAttribute("IronSight") then return true end
		local offset = handle.CFrame:ToObjectSpace(part.CFrame)
		local height = math.abs(offset:VectorToWorldSpace(part.Size).X)
		return height < 0.45 and offset.Position.X - height / 2 < rail.X - 0.05
	end
	for _, part in tool:GetDescendants() do
		local round = part:GetAttribute("Belt") or part:GetAttribute("Round")
		if part:IsA("BasePart") and (part.Transparency < 1 or part.Name == "Muzzle" or round) and handle and not IsIronSight(part) then
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then
					child:Destroy()
				end
			end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
			copy.Parent = model

			local slideMotor, leverMotor = handle:FindFirstChild("Slide"), handle:FindFirstChild("Lever")


			local live = if (slideMotor and slideMotor:IsA("Motor6D") and slideMotor.Part1 == part)
				or (leverMotor and leverMotor:IsA("Motor6D") and leverMotor.Part1 == part) or part:FindFirstChild("BarrelSpin") or round
				or (slideMotor and string.find(part.Name, "Iron Sight")) then part else nil
			table.insert(gunParts, { copy, BoltReload.Rest(tool, part) or BreakOpen.Rest(tool, part) or handle.CFrame:ToObjectSpace(part.CFrame), live, handle, part, round })
		end
	end

	local shell
	if ShellLoad.Tube(tool) and AmmoTypes.Of(tool) == "Shells" then
		shell = {}
		for index, look in { { 0.32, 0.15, Color3.fromRGB(150, 28, 24), Enum.Material.Plastic }, { 0.1, 0.156, Color3.fromRGB(196, 156, 72), Enum.Material.Metal } } do
			local piece = Instance.new("Part")
			piece.Shape, piece.Size, piece.Color, piece.Material = Enum.PartType.Cylinder, Vector3.new(look[1], look[2], look[2]), look[3], look[4]
			piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow, piece.Transparency = true, false, false, false, false, 1
			piece:SetAttribute("Along", if index == 1 then 0.05 else -0.13)
			piece.Parent = model
			shell[index] = piece
		end
	end

	local dots = if handle and not Optic(tool) then SightDots.Make(tool, handle, model) else nil
	model.Parent = Camera
	viewmodel = { Shell = shell, Body = body, Size = viewSize, Dots = dots, Tool = tool, Model = model, Right = right, Left = left, ArmWear = armWear, GunParts = gunParts, Mag = FindMagazine(tool, gunParts), Pump = GunMotion.FindPump(tool, gunParts), ModsKey = ModsKey(tool), Outfit = OutfitKey(character) }
end


local sightCache = setmetatable({}, { __mode = "k" })
local opticSights = setmetatable({}, { __mode = "k" })
function SightPoint(tool: Tool, rightHand: Vector3, optic: string?): Vector3
	if optic and not tool:GetAttribute("BuiltInOptic") then
		local mods = tool:GetAttribute("Mods")
		local cached = opticSights[tool]
		if not cached or cached[1] ~= mods then
			cached = { mods, GunModVisuals.OpticSight(tool, optic) }
			opticSights[tool] = cached
		end
		if cached[2] then return cached[2] end
	end
	local sight = tool:GetAttribute("Sight")
	if typeof(sight) == "Vector3" then return sight end
	if sightCache[tool] then return sightCache[tool] end
	local handle = tool:FindFirstChild("Handle")
	local muzzle = tool:FindFirstChild("Muzzle", true)
	if not (handle and muzzle and muzzle:IsA("BasePart")) then return rightHand + Vector3.new(-0.3, 0, 0) end
	local bore = handle.CFrame:PointToObjectSpace(muzzle.Position)
	sightCache[tool] = Vector3.new(bore.X - SIGHT_ABOVE_BORE, bore.Y, rightHand.Z)
	return sightCache[tool]
end



local function SightTurn(tool: Tool, sight: Vector3, optic: string?): CFrame
	local front = tool:GetAttribute("SightFront")
	if optic or typeof(front) ~= "Vector3" then return CFrame.identity end
	return CFrame.fromRotationBetweenVectors((front - sight).Unit, Vector3.zAxis)
end



local function EyeRelief(view, sight: Vector3, optic: string?, kind: string): number
	if optic then return FP_EYE_RELIEF[optic] end
	if view.Relief then return view.Relief end
	local relief: number = FP_EYE_RELIEF[kind] / view.Size
	if kind == "Rifle" then
		for _, entry in view.GunParts do
			local o, size = entry[2], entry[1].Size
			local halfLength = (math.abs(o.XVector.Z) * size.X + math.abs(o.YVector.Z) * size.Y + math.abs(o.ZVector.Z) * size.Z) / 2
			local halfHeight = (math.abs(o.XVector.X) * size.X + math.abs(o.YVector.X) * size.Y + math.abs(o.ZVector.X) * size.Z) / 2
			local isBody = o.Position.Z + halfLength > sight.Z + FP_WHOLE_GUN_AHEAD
			if isBody and o.Position.X - halfHeight < sight.X + FP_UNDER_EYE then
				relief = math.clamp(sight.Z - (o.Position.Z - halfLength) + FP_EYE_CLEARANCE + 0.2, relief, 1.7)
			end
		end
	end
	view.Relief = relief
	return relief
end

local zoomed = false
local crosshairHidden = false

local SCOPED_AT = 0.85
local scopeGui = Instance.new("ScreenGui")
scopeGui.Name = "ScopeOverlay"
scopeGui.ScreenInsets = Enum.ScreenInsets.None
scopeGui.ResetOnSpawn = false
scopeGui.DisplayOrder = -1
scopeGui.Enabled = false
do

	local lens = Instance.new("Frame")
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	lens.Position = UDim2.fromScale(0.5, 0.5)
	lens.Size = UDim2.fromScale(0.92, 0.92)
	lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
	lens.BackgroundTransparency = 1
	lens.Parent = scopeGui
	Instance.new("UICorner", lens).CornerRadius = UDim.new(0.5, 0)

	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundColor3 = Color3.fromRGB(30, 45, 55)
	tint.BackgroundTransparency = 0.88
	tint.BorderSizePixel = 0
	tint.Parent = lens
	Instance.new("UICorner", tint).CornerRadius = UDim.new(0.5, 0)
	local rim = Instance.new("UIStroke")
	rim.Thickness = 40
	rim.Color = Color3.new(0, 0, 0)
	rim.Transparency = 0.45
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = tint
	local rimFade = Instance.new("UIGradient")
	rimFade.Transparency = NumberSequence.new(0.2, 0.7)
	rimFade.Rotation = 90
	rimFade.Parent = rim
	local glint = Instance.new("Frame")
	glint.AnchorPoint = Vector2.new(0.5, 0.5)
	glint.Position = UDim2.fromScale(0.3, 0.26)
	glint.Size = UDim2.fromScale(0.55, 0.16)
	glint.Rotation = -35
	glint.BackgroundColor3 = Color3.new(1, 1, 1)
	glint.BackgroundTransparency = 0.9
	glint.BorderSizePixel = 0
	glint.Parent = lens
	Instance.new("UICorner", glint).CornerRadius = UDim.new(0.5, 0)
	local glintFade = Instance.new("UIGradient")
	glintFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1),
	})
	glintFade.Rotation = 90
	glintFade.Parent = glint
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.new(0, 0, 0)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = lens
	local function Fill() edge.Thickness = math.ceil(lens.AbsoluteSize.X * 0.22) end
	lens:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fill)
	Fill()
	for _, side in {
		{ Vector2.new(1, 0.5), UDim2.fromScale(0, 0.5), UDim2.fromScale(3, 3) },
		{ Vector2.new(0, 0.5), UDim2.fromScale(1, 0.5), UDim2.fromScale(3, 3) },
		{ Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0), UDim2.fromScale(1.1, 1) },
		{ Vector2.new(0.5, 0), UDim2.fromScale(0.5, 1), UDim2.fromScale(1.1, 1) },
	} do
		local black = Instance.new("Frame")
		black.AnchorPoint, black.Position, black.Size = side[1], side[2], side[3]
		black.BackgroundColor3 = Color3.new(0, 0, 0)
		black.BorderSizePixel = 0
		black.Parent = lens
	end

	for _, line in {
		{ UDim2.fromScale(1, 0.003), UDim2.fromScale(0.5, 0.5) },
		{ UDim2.fromScale(0.003, 1), UDim2.fromScale(0.5, 0.5) },
	} do
		local hair = Instance.new("Frame")
		hair.AnchorPoint = Vector2.new(0.5, 0.5)
		hair.Size, hair.Position = line[1], line[2]
		hair.BackgroundColor3 = Color3.new(0, 0, 0)
		hair.BorderSizePixel = 0
		hair.Parent = lens
	end
	for _, post in {
		{ UDim2.fromScale(0.32, 0.012), UDim2.fromScale(0.16, 0.5) },
		{ UDim2.fromScale(0.32, 0.012), UDim2.fromScale(0.84, 0.5) },
		{ UDim2.fromScale(0.012, 0.32), UDim2.fromScale(0.5, 0.84) },
	} do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size, bar.Position = post[1], post[2]
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.Parent = lens
	end
end
scopeGui.Parent = LocalPlayer:WaitForChild("PlayerGui")



local PEEP_SIZE = 0.36


local DRAW_PEEP = false
local peepGui = Instance.new("ScreenGui")
peepGui.Name = "PeepSight"
peepGui.IgnoreGuiInset = true
peepGui.ResetOnSpawn = false
peepGui.DisplayOrder = -1
peepGui.Enabled = false
local peep = Instance.new("Frame")
peep.AnchorPoint = Vector2.new(0.5, 0.5)
peep.Size = UDim2.fromScale(PEEP_SIZE, PEEP_SIZE)
peep.SizeConstraint = Enum.SizeConstraint.RelativeYY
peep.BackgroundTransparency = 1
peep.Parent = peepGui
for _, ring in { { 0.1, 0.03 }, { 0.15, 0.4 }, { 0.22, 0.75 } } do
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = peep
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 12, 13)
	stroke.Transparency = ring[2]
	stroke:SetAttribute("Share", ring[1])
	stroke:SetAttribute("Base", ring[2])
	stroke.Parent = frame
end

do
	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.fromScale(0.5, 1.12)
	body.Size = UDim2.fromScale(1.1, 4)
	body.BackgroundColor3 = Color3.fromRGB(12, 12, 13)
	body.BorderSizePixel = 0
	body:SetAttribute("Base", 0)
	body.Parent = peep
	local soft = Instance.new("UIGradient")
	soft.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.08),
		NumberSequenceKeypoint.new(0.8, 0.08), NumberSequenceKeypoint.new(1, 1),
	})
	soft.Parent = body
end
peepGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
local function ShowPeep(amount: number, at: Vector3?)
	peepGui.Enabled = DRAW_PEEP and amount > 0 and at ~= nil
	if not peepGui.Enabled then return end
	peep.Position = UDim2.fromOffset(at.X, at.Y)
	local across = Camera.ViewportSize.Y * PEEP_SIZE
	for _, stroke in peep:GetDescendants() do
		if stroke:IsA("UIStroke") then
			stroke.Thickness = across * stroke:GetAttribute("Share")
			stroke.Transparency = 1 - (1 - stroke:GetAttribute("Base")) * amount
		elseif stroke:IsA("Frame") and stroke:GetAttribute("Base") then
			stroke.BackgroundTransparency = 1 - (1 - stroke:GetAttribute("Base")) * amount
		end
	end
end



local opticGui = Instance.new("ScreenGui")
opticGui.Name = "OpticMark"
opticGui.ScreenInsets = Enum.ScreenInsets.None
opticGui.ResetOnSpawn = false
opticGui.DisplayOrder = -1
opticGui.Enabled = false
local opticRing: Frame
do
	local function Round(across: number): Frame
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromScale(across, across)
		frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
		frame.BackgroundColor3 = Color3.fromRGB(255, 45, 40)
		frame.BorderSizePixel = 0
		frame.Parent = opticGui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
		return frame
	end
	Round(0.016).BackgroundTransparency = 0.7
	Round(0.0075)
	opticRing = Round(0.075)
	opticRing.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Color3.fromRGB(255, 45, 40)
	stroke.Parent = opticRing
end
opticGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local function SetLocal(parts: { Instance }, value: number)
	for _, part in parts do
		if part:IsA("BasePart") then part.LocalTransparencyModifier = value end
	end
end



local function LookSpeed(adsAmount: number)
	local mouse = PlayerSettings.Get("MouseSensitivity")
	local zoomShare = math.tan(math.rad(Camera.FieldOfView / 2)) / math.tan(math.rad(BASE_FOV / 2))
	local aim = if adsAmount > 0.001 then 1 + (PlayerSettings.Get("AimSensitivity") * zoomShare - 1) * adsAmount else 1
	if LocalPlayer:GetAttribute("MouseLook") ~= mouse then LocalPlayer:SetAttribute("MouseLook", mouse) end
	local side = PlayerSettings.Get("ShiftLockSide")
	if LocalPlayer:GetAttribute("ShiftLockSide") ~= side then LocalPlayer:SetAttribute("ShiftLockSide", side) end
	if LocalPlayer:GetAttribute("AimLook") ~= aim then LocalPlayer:SetAttribute("AimLook", aim) end
end


local function SetLimb(character: Model, name: string, value: number?)
	local limb = character:FindFirstChild(name)
	local kit = character:FindFirstChild("Armour " .. name)
	if limb then limb.LocalTransparencyModifier = value or limb.Transparency end
	if kit then SetLocal(kit:GetChildren(), value or 0) end
	local bandage = name == "Left Arm" and character:FindFirstChild("BandageWrap")
	if bandage then SetLocal(bandage:GetChildren(), value or 0) end
end

local bodyLocal = false
local hiddenTool, hiding
local function HideTool(tool: Tool?)
	if hiddenTool == tool then return end
	if hiddenTool then
		hiding:Disconnect()
		SetLocal(hiddenTool:GetDescendants(), 0)
	end
	hiddenTool = tool
	if tool then
		SetLocal(tool:GetDescendants(), 1)
		hiding = tool.DescendantAdded:Connect(function(part) SetLocal({ part }, 1) end)
	end
end


RunService:BindToRenderStep("GunTrail", Enum.RenderPriority.Camera.Value + 1, function(dt) GunMotion.Look(Camera.CFrame, dt) end)





local LASER_NEAR = 6
local LASER_FAR = 300
local laserParams = RaycastParams.new()
local laserDistance = LASER_FAR
local function LaserTurn(character: Model, camera: CFrame, at: Vector3, dt: number): CFrame
	laserParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(camera.Position, camera.LookVector * LASER_FAR, laserParams)
	local distance = if hit then math.max(hit.Distance, LASER_NEAR) else LASER_FAR

	laserDistance = 1 / (1 / laserDistance + (1 / distance - 1 / laserDistance) * math.min(dt * 12, 1))
	return CFrame.lookAt(at, Vector3.new(0, 0, -laserDistance)).Rotation
end



local LOWER_FROM, LOWER_OVER = 3.2, 0.8
local function WallLower(state, character: Model, tool: Tool, dt: number): number
	local target = 0
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not state.Reload and not (state.Load and state.Load.Going) and not state.Bash and humanoid and not humanoid.SeatPart and not character:GetAttribute("OnBike") then
		local from = if tool:GetAttribute("Hold") == "Rifle" then LOWER_FROM else LOWER_FROM - 0.5
		local view, ignore = Camera.CFrame, WallRoom.Ignore(character)
		local wall = 0
		for _, off in { 0, -0.35, 0.35 } do
			wall = math.max(wall, WallRoom.Hit(view.Position + view.RightVector * off, view.LookVector * from, ignore) or from)
			if wall == from then break end
		end
		target = math.clamp((from - wall) / LOWER_OVER, 0, 1)
	end
	state.Wall = Lerp(state.Wall or 0, target, 1 - math.exp(-dt * 14))
	if state.Wall < 0.005 and target == 0 then state.Wall = 0 end
	return state.Wall
end

RunService:BindToRenderStep("GunViewmodel", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local character = LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local state = character and states[character]
	local firstPerson = character ~= nil and IsFirstPerson(character)
	local active = firstPerson and tool ~= nil and tool:HasTag("Gun") and state ~= nil

	local toyAim = require(ReplicatedStorage.Client.ToyHold).Aim(character, tool, firstPerson, dt)
	local toyScoped = toyAim > SCOPED_AT

	if character then

		for _, name in { "Left Leg", "Right Leg" } do
			if firstPerson then SetLimb(character, name) end
		end


		if bodyLocal and not firstPerson then
			for _, name in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
				SetLimb(character, name, 0)
			end
		end
		bodyLocal = firstPerson
		for _, name in { "Left Arm", "Right Arm" } do
			if firstPerson then SetLimb(character, name, if active or toyScoped then 1 else nil) end
		end
	end
	HideTool(if active or toyScoped then tool else nil)


	local holdingGun = tool ~= nil and tool:HasTag("Gun") and state ~= nil
	local adsAmount = if holdingGun then math.clamp(state.ADS, 0, 1) else toyAim
	local wallLower = if active then WallLower(state, character, tool, dt) else 0
	adsAmount *= 1 - wallLower
	local feel = if Camera.CameraType == Enum.CameraType.Custom then CameraFeel.Fov * (1 - adsAmount) else CameraFeel.Drive * (1 - adsAmount)
	feel += CameraFeel.Punch
	if adsAmount > 0.001 or feel ~= 0 or zoomed then
		local optic = (holdingGun or toyAim > 0) and Optic(tool)
		local zoom = if optic then OPTIC_ZOOM[optic] else ADS_ZOOM[if holdingGun and tool:GetAttribute("Hold") == "Rifle" then "Rifle" else "Pistol"]
		Camera.FieldOfView = BASE_FOV + feel - zoom * adsAmount
		zoomed = adsAmount > 0.001 or feel ~= 0
	end
	LookSpeed(adsAmount)

	local hideCrosshair = (active or toyAim > 0) and adsAmount > 0.5
	if hideCrosshair ~= crosshairHidden then
		crosshairHidden = hideCrosshair
		GunCrosshair.SetAimingDownSights(hideCrosshair)
	end


	if holdingGun and state.RollVelocity then
		state.Roll, state.RollVelocity = Spring(state.Roll or 0, state.RollVelocity, 0, 120, 0.8, dt)
		if math.abs(state.Roll) + math.abs(state.RollVelocity) < 1e-4 then state.Roll, state.RollVelocity = nil, nil
		elseif firstPerson then Camera.CFrame *= CFrame.Angles(0, 0, state.Roll * CameraFeel.Share) end
	end

	local scoped = toyScoped or (active and adsAmount > SCOPED_AT and Optic(tool) == "Scope")
	if scopeGui.Enabled ~= scoped then
		scopeGui.Enabled = scoped

		LocalPlayer:SetAttribute("ScopeUp", if scoped and UIStyle.Touch() then true else nil)
	end
	local fittedOptic = active and adsAmount > 0.95 and not state.Reload and Optic(tool)
	opticGui.Enabled = fittedOptic == "RedDot" or fittedOptic == "Holo"
	opticRing.Visible = fittedOptic == "Holo"
	if not active or scoped then
		ShowPeep(0)
		GunMotion.Rest()

		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local emptyHanded = firstPerson and not tool and humanoid ~= nil and humanoid.Health > 0
		if emptyHanded and viewmodel and viewmodel.View then
			GunMotion.PutAway(viewmodel.Model, viewmodel.View, viewmodel.Grip, viewmodel.Size)
			viewmodel = nil
		end
		DestroyViewmodel()
		GunMotion.Leave(if emptyHanded then Camera.CFrame else nil)
		return
	end
	GunMotion.Leave(nil)
	if not viewmodel or viewmodel.Tool ~= tool then
		BuildViewmodel(character, tool)
	elseif os.clock() - (viewmodel.LookedAt or 0) > 0.3 then
		viewmodel.LookedAt = os.clock()
		if viewmodel.ModsKey ~= ModsKey(tool) or viewmodel.Outfit ~= OutfitKey(character) then BuildViewmodel(character, tool) end
	end



	bodyScale, bodyWidth = 1, 1
	local rifle = tool:GetAttribute("Hold") == "Rifle"
	local kind = if rifle then "Rifle" else "Pistol"
	local cameraCFrame = require(ReplicatedStorage.Client.FreeLook).View(Camera.CFrame, dt)


	local size = viewmodel.Size

	local lowered = math.clamp(state.Sprint, 0, 1) * math.clamp(state.Lower or 0, 0, 1)
	local extra = CFrame.identity
	if adsAmount < 1 and (lowered > 0.001 or wallLower > 0 or (state.Cant or 0) > 0.001 or state.Bash) then
		lowered = math.max(lowered, wallLower)
		local pose = { ADS = adsAmount, Kick = 0, Equip = 1, Reload = state.Reload, Load = state.Load, Lower = math.max(state.Lower or 0, wallLower), Cant = state.Cant, Bash = state.Bash }
		local gun = Solve(pose, tool, 1 - 0.6 * lowered, 0.35 * lowered, 0, 0)
		local plain = Solve({ ADS = adsAmount, Kick = 0, Equip = 1, Reload = state.Reload, Load = state.Load }, tool, 1, 0, 0, 0)
		extra = (plain:Inverse() * gun):Lerp(CFrame.identity, adsAmount)
		extra = extra.Rotation + extra.Position / size
	end
	local rightHandOnGun, leftHandOnGun = HandPoints(tool)
	local optic = Optic(tool)
	local sight = SightPoint(tool, rightHandOnGun, optic)
	local turn = FP_HIP_TURN[kind]
	if string.find(tool:GetAttribute("Mods") or "", "Laser") then turn = LaserTurn(character, cameraCFrame, FP_HIP_SIGHT[kind] / size, dt) end
	local hip = CFrame.new(FP_HIP_SIGHT[kind] / size) * turn * FP_AIM_ROTATION * CFrame.new(-sight)
	local place = hip
	local relief = EyeRelief(viewmodel, sight, optic, kind)

	if adsAmount > 0.001 then
		place = hip:Lerp(CFrame.new(0, 0, -relief) * FP_AIM_ROTATION * SightTurn(tool, sight, optic) * CFrame.new(-sight), adsAmount)
	end
	local gunInCamera = place * extra
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local load, bolt = state.Load, BoltReload.Of(tool)
	local loadShare = if load then (if bolt and state.Reload then state.Reload else load.Share) else 0
	local reloading = if load then load.Up elseif state.Reload then Ease(state.Reload / 0.12) * Ease((1 - state.Reload) / 0.15) else 0
	local running = if not humanoid or humanoid.SeatPart then 0
		else math.clamp(state.Sprint, 0, 1) * (1 - math.clamp(state.Lower or 0, 0, 1)) * (1 - reloading)
	local pushMost = if optic then 0.2 * relief else math.huge
	gunInCamera = GunMotion.Move(state, tool, gunInCamera * rightHandOnGun, size, adsAmount, running, pushMost, viewmodel.Mag ~= nil, dt) * gunInCamera
	if feel ~= 0 then gunInCamera += GunMotion.HoldSize((gunInCamera * rightHandOnGun).Z, BASE_FOV, BASE_FOV + feel) end


	if adsAmount > 0.001 then
		local mark = if viewmodel.Dots then SightDots.Mark(viewmodel.Dots, sight, relief) else sight
		local put = CFrame.fromRotationBetweenVectors((gunInCamera * mark).Unit, -Vector3.zAxis)
		gunInCamera = CFrame.identity:Lerp(put, adsAmount * adsAmount) * gunInCamera
	end
	local before = gunInCamera
	if state.Act then gunInCamera = GunIdles.First(state, gunInCamera, gunInCamera * rightHandOnGun, size, (1 - adsAmount) * (1 - wallLower)) end
	viewmodel.Raise = if state.Act then cameraCFrame * before * gunInCamera:Inverse() * cameraCFrame:Inverse() else nil
	local held = gunInCamera

	if load then
		gunInCamera = GunMotion.Loading(gunInCamera, gunInCamera * rightHandOnGun, if bolt then "Bolt" else "Shells",
			if bolt then BoltReload.Tip(loadShare) else LOAD_TIP, load.Up,
			if bolt then BoltReload.Nudge(loadShare) else ShellLoad.Nudge(loadShare), size)
	elseif state.Reload then
		local roll = GunMotion.ReloadRoll(tool, if viewmodel.Mag then viewmodel.Mag[2].Position else nil)
		gunInCamera = GunMotion.Reloading(tool, gunInCamera, state.Reload, roll, size)
	end

	local breaks = state.Reload and BreakOpen.Of(tool)
	if breaks then gunInCamera = BreakOpen.Held(held, held * rightHandOnGun, state.Reload) end



	local directions = FP_FOREARM[kind]
	local ironSight = tool:GetAttribute("Sight")
	local under = FP_HAND_UNDER[kind] / size
	if not rifle and typeof(ironSight) == "Vector3" then under = FP_HAND_UNDER.FistBelow / size - (rightHandOnGun.X - ironSight.X) end
	local pumped = GunMotion.Pumped(state, tool, viewmodel.Pump ~= nil)
	leftHandOnGun -= Vector3.zAxis * pumped
	local leftAlong: Vector3
	leftHandOnGun, leftAlong = GunMotion.OffHand(state, tool, leftHandOnGun, directions.Left, under, size)
	local leftOnGun = leftHandOnGun
	local magOffset
	local mag = viewmodel.Mag
	local reload = state.Reload
	local leftHand
	local rightOnGun = rightHandOnGun + LeverHand(tool, GunTiming.RackProgress(tool, true))
	local rounds = gunInCamera:PointToObjectSpace(FP_OFFSCREEN / size)
	if load then
		local at, share = nil, load.Hand
		if bolt then
			share = if reload then 1 else load.Hand
			at = BoltReload.Left(bolt, loadShare, leftHandOnGun, rounds)
			rightOnGun = rightOnGun:Lerp(BoltReload.Right(bolt, loadShare, rightHandOnGun), share)
		else
			at = ShellLoad.Hand(loadShare, rounds, ShellLoad.Port(tool, leftHandOnGun), LOAD_OUT) - Vector3.xAxis * under * 0.8
			leftAlong = leftAlong:Lerp(gunInCamera:VectorToObjectSpace(FP_LOAD_ARM), load.Hand).Unit
		end
		leftOnGun = leftHandOnGun:Lerp(at, share)
		leftHand = gunInCamera * leftOnGun
	elseif reload and mag then
		local home = mag[2]
		local seat = home.Position

		local top = tool:GetAttribute("TopMag")
		local function Off(share: number): Vector3
			return seat + (if top then Vector3.new(-0.3 * share, 0.15, -0.6) * share else Vector3.new(0.75, 0, 0) * share)
		end
		local under = Off(1)
		local offscreen = gunInCamera:PointToObjectSpace(FP_OFFSCREEN / size)
		if reload < 0.15 then
			leftOnGun = leftHandOnGun:Lerp(seat, Ease(reload / 0.15))
		elseif reload < 0.35 then
			local u = (reload - 0.15) / 0.2
			if top then
				leftOnGun = if u < 0.4 then Off(Ease(u / 0.4))
					else under:Lerp(offscreen, Ease((u - 0.4) / 0.6)) + Vector3.yAxis * 0.35 * math.sin(math.pi * (u - 0.4) / 0.6)
				magOffset = CFrame.new(leftOnGun - seat) * home
			else
				magOffset = home + Vector3.new(4 * u * u, 0, 0)
				leftOnGun = seat:Lerp(offscreen, Ease(u))
			end
		elseif reload < 0.55 then
			magOffset = CFrame.new(offscreen - seat) * home
			leftOnGun = offscreen
		elseif reload < 0.72 then
			local u = Ease((reload - 0.55) / 0.17)
			leftOnGun = offscreen:Lerp(under, u) + Vector3.yAxis * (if top then 0.35 * math.sin(math.pi * u) else 0)
			magOffset = CFrame.new(leftOnGun - seat) * home
		elseif reload < 0.82 then
			local u = Ease((reload - 0.72) / 0.1)
			leftOnGun = Off(1 - u)
			magOffset = CFrame.new(leftOnGun - seat) * home
		else
			leftOnGun = seat:Lerp(leftHandOnGun, Ease((reload - 0.82) / 0.18))
		end
		leftHand = gunInCamera * leftOnGun
	elseif breaks then
		leftOnGun, leftAlong = BreakOpen.Hand(breaks, reload, leftHandOnGun, leftAlong, gunInCamera:PointToObjectSpace(FP_OFFSCREEN))
		leftHand = gunInCamera * leftOnGun
	else
		if state.Act then
			local slide, onMag, away, back, out = GunIdles.FirstHand(state)
			if slide > 0 then
				local at, along = GunMotion.SlideHold(state, under, back)
				if at then leftHandOnGun, leftAlong = leftHandOnGun:Lerp(at, slide), leftAlong:Lerp(along, slide).Unit end
			end
			if onMag > 0 then
				local seat = if mag then mag[2].Position else rightHandOnGun + Vector3.xAxis * 0.4
				leftHandOnGun = leftHandOnGun:Lerp(seat + Vector3.xAxis * (MAG_LOOK * out + 0.15), onMag)
				if mag then magOffset = mag[2] + Vector3.xAxis * MAG_LOOK * out end
			end
			leftHandOnGun = leftHandOnGun:Lerp(gunInCamera:PointToObjectSpace(FP_OFFSCREEN / size), away)
			leftOnGun = leftHandOnGun
		end
		leftHand = gunInCamera * leftHandOnGun

		if reload and reload > 0.15 and reload < 0.85 then
			leftHand = leftHand:Lerp(FP_OFFSCREEN / size, math.sin((reload - 0.15) / 0.7 * math.pi))
		end
	end
	leftHand = leftHand:Lerp(FP_OFFSCREEN / size, BagToss.Away(character))



	local hideStock = if adsAmount > 0.6 then (adsAmount - 0.6) / 0.4 else 0
	local nearEye = sight.Z - relief + FP_EYE_CLEARANCE
	local irons = kind == "Rifle" and not optic
	local magMoved = magOffset and magOffset * mag[2]:Inverse()
	local kept = if breaks then BreakOpen.Kept(tool) else 0
	for _, entry in viewmodel.GunParts do
		local offset = if entry == mag and magOffset then magOffset
			elseif entry[3] then entry[4].CFrame:ToObjectSpace(entry[3].CFrame) else entry[2]
		if magMoved and entry ~= mag and WithMagazine(entry[5]) then offset = magMoved * offset end
		if pumped > 0 and viewmodel.Pump and viewmodel.Pump[entry] then offset = CFrame.new(0, 0, -pumped) * offset end
		if bolt and reload then offset = BoltReload.Place(bolt, entry[5], offset, reload, rounds) end
		if breaks then offset = BreakOpen.Place(breaks, entry[5], entry[2], reload, kept, gunInCamera:PointToObjectSpace(FP_OFFSCREEN)) end
		entry[1].CFrame = cameraCFrame * gunInCamera * offset
		if entry[6] then entry[1].Transparency = entry[3].Transparency end
		local o = entry[2]
		local size = entry[1].Size
		local halfLength = (math.abs(o.XVector.Z) * size.X + math.abs(o.YVector.Z) * size.Y + math.abs(o.ZVector.Z) * size.Z) / 2
		local back = o.Position.Z - halfLength
		local front = o.Position.Z + halfLength
		local top = o.Position.X - (math.abs(o.XVector.X) * size.X + math.abs(o.YVector.X) * size.Y + math.abs(o.ZVector.X) * size.Z) / 2
		local wholeGun = front > sight.Z + FP_WHOLE_GUN_AHEAD and back < sight.Z
		local atEye = back < nearEye and (front < nearEye + FP_EYE_AHEAD or top < sight.X + FP_UNDER_EYE)

		local inTheWay = if optic then o.Position.Z < sight.Z + FP_REAR_AHEAD
			else front < sight.Z - 0.03 or (back < sight.Z - FP_BLOCK_BEHIND and o.Position.Z < sight.Z + FP_REAR_AHEAD)
		local blocksSight = kind == "Rifle" and inTheWay and top < sight.X - 0.01
			and entry[5].Parent and entry[5].Parent.Name ~= "Mods"

		local inTheGlass = optic and typeof(ironSight) == "Vector3" and halfLength < 0.35 and o.Position.Z > ironSight.Z + 1 and top < ironSight.X + 0.02
			and entry[5].Parent and entry[5].Parent.Name ~= "Mods"
		if not wholeGun and (atEye or blocksSight or inTheGlass or entry[1]:GetAttribute("FadeAiming")) then
			entry[1].LocalTransparencyModifier = hideStock
		end
	end
	if viewmodel.Shell then
		local held = load and load.Going and ShellLoad.Carrying(loadShare)
		local at = leftOnGun
		if held then at = (leftOnGun + Vector3.xAxis * under - leftAlong * SHELL_OUT):Lerp(ShellLoad.Port(tool, leftHandOnGun), ShellLoad.Pushed(loadShare)) end
		for _, part in viewmodel.Shell do
			part.Transparency = if held then 0 else 1
			part.CFrame = cameraCFrame * gunInCamera * CFrame.new(at) * SHELL_ALONG * CFrame.new(part:GetAttribute("Along"), 0, 0)
		end
	end
	if viewmodel.Dots then SightDots.Place(viewmodel.Dots, cameraCFrame * gunInCamera * (if breaks then BreakOpen.Swing(breaks, BreakOpen.Opened(reload)) else CFrame.identity), sight, relief, adsAmount) end
	if DRAW_PEEP then ShowPeep(if irons then hideStock else 0, Camera:WorldToViewportPoint(cameraCFrame * gunInCamera * (sight + Vector3.zAxis * 100))) end

	local length, thickness = FP_FOREARM_LENGTH / size, FP_ARM_THICKNESS / size
	local down = gunInCamera:VectorToWorldSpace(Vector3.xAxis)
	local function Forearm(arm: BasePart?, hand: Vector3, along: Vector3)
		if not arm then return end
		local back = gunInCamera:VectorToWorldSpace(along)
		local wrist = hand + down * under
		local side = Vector3.yAxis:Cross(back)
		side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
		local whole = Vector3.new(thickness, length, thickness)
		if arm.Size ~= whole then arm.Size = whole end
		arm.CFrame = cameraCFrame * CFrame.fromMatrix(wrist + back * (length / 2), side, back, side:Cross(back))
	end
	Forearm(viewmodel.Right, gunInCamera * rightOnGun, directions.Right)
	Forearm(viewmodel.Left, leftHand, leftAlong)
	viewmodel.View, viewmodel.Grip = cameraCFrame, gunInCamera * rightHandOnGun


	local _, yaw = cameraCFrame:ToOrientation()
	local behind = CFrame.new(cameraCFrame.Position) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, 2)
	for _, part in viewmodel.Body do part.CFrame = behind end
	for _, wear in viewmodel.ArmWear do
		local arm = viewmodel[wear[2]]
		if arm then wear[1].CFrame = arm.CFrame * CFrame.new(0, -length / 2, 0) * wear[3] end
	end
end)




local JOINT_FOR_PART = { Torso = "RootJoint", Head = "Neck", ["Left Arm"] = "Left Shoulder", ["Right Arm"] = "Right Shoulder", ["Left Leg"] = "Left Hip", ["Right Leg"] = "Right Hip" }
local SprintTracks, SprintLength = {}, 0
do
	local sequence = ReplicatedStorage:WaitForChild("KeyframeAnims"):WaitForChild("Sprint")
	for _, keyframe in sequence:GetKeyframes() do
		SprintLength = math.max(SprintLength, keyframe.Time)
		for _, pose in keyframe:GetDescendants() do
			if pose:IsA("Pose") and JOINT_FOR_PART[pose.Name] and pose.Weight > 0 then
				SprintTracks[pose.Name] = SprintTracks[pose.Name] or {}
				table.insert(SprintTracks[pose.Name], { keyframe.Time, pose.CFrame })
			end
		end
	end
	for _, track in SprintTracks do table.sort(track, function(x, y) return x[1] < y[1] end) end
end

local function SampleTrack(track, t: number): CFrame
	local previous = track[#track]
	for _, key in track do
		if key[1] >= t then
			local span = key[1] - previous[1]
			if span <= 0 then return key[2] end
			return previous[2]:Lerp(key[2], (t - previous[1]) / span)
		end
		previous = key
	end
	return track[#track][2]
end

local function Lean(character: Model, dt: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	if not (root and torso) then return end
	local data = leans[character]
	if not data then data = { Speed = 0, Lean = 0, Phase = 0 } leans[character] = data end
	local v = root.AssemblyLinearVelocity
	data.Speed = Lerp(data.Speed, Vector3.new(v.X, 0, v.Z).Magnitude, math.min(dt * 5, 1))
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local grounded = humanoid and (humanoid.FloorMaterial ~= Enum.Material.Air or character:GetAttribute("OnGround") == true)

	local state = states[character]
	local aiming = character:GetAttribute("GunADS") == true or (state ~= nil and state.WantADS == true)
	local target = if grounded and data.Speed > SPRINT_SPEED and not aiming then 1 else 0
	data.Lean = Lerp(data.Lean, target, math.min(dt * (if aiming then 18 else 10), 1))
	if data.Lean < 0.01 or SprintLength <= 0 then return end

	local STRIDE = 11
	data.Phase = (data.Phase + dt * data.Speed / STRIDE * SprintLength) % SprintLength
	local tool = character:FindFirstChildOfClass("Tool")
	local holdingGun = tool ~= nil and tool:HasTag("Gun")
	local pistol = holdingGun and tool:GetAttribute("Hold") ~= "Rifle"
	for partName, track in SprintTracks do

		local held = holdingGun and (partName == "Right Arm" or (partName == "Left Arm" and not pistol))
		if not held then
			local jointParent = if partName == "Torso" then root else torso
			local joint = jointParent:FindFirstChild(JOINT_FOR_PART[partName])
			if joint and joint:IsA("Motor6D") then
				joint.Transform = joint.Transform:Lerp(SampleTrack(track, data.Phase), data.Lean)
			end
		end
	end
end



local crouches = {}
local CROUCH_STEP_DIP = 0.07
local CROUCH_BREATH_RATE, CROUCH_BREATH_LEAN = 2.2, math.rad(1.5)
local CROUCH_RIGHT_ARM, CROUCH_LEFT_ARM = math.rad(42), math.rad(24)
local CROUCH_ARM_IN = math.rad(6)
local function Crouch(character: Model, dt: number)
	local data = crouches[character]
	local target = if character:GetAttribute("Crouching") then 1 else 0
	if not data then
		if target == 0 then return end
		data = { Amount = 0, Phase = 0 }
		crouches[character] = data
	end
	data.Amount = Lerp(data.Amount, target, math.min(dt * 12, 1))
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if target == 0 and data.Amount < 0.01 then
		crouches[character] = nil
		return
	end
	if not (torso and rootJoint) then return end
	local amount = data.Amount
	local scale = torso.Size.Y / 2
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	data.Phase += dt * speed * 1.4
	local swing = math.sin(data.Phase) * math.rad(15) * math.min(speed / 5, 1)


	data.Breath = (data.Breath or 0) + dt
	local moving = math.min(speed / 5, 1)
	local dip = CROUCH_STEP_DIP * math.abs(math.sin(data.Phase)) * moving * scale
	local rock = math.sin(data.Breath * CROUCH_BREATH_RATE) * CROUCH_BREATH_LEAN * (1 - moving)
	local under = rootJoint.Transform
	if under.Position.Magnitude > 2 * scale then under = under.Rotation + under.Position.Unit * 2 * scale end
	rootJoint.Transform = CFrame.identity:Lerp(Stance.Root(scale) * CFrame.new(0, 0, -dip) * CFrame.Angles(rock, 0, 0), amount) * under

	local rightHip, leftHip = torso:FindFirstChild("Right Hip"), torso:FindFirstChild("Left Hip")

	local front, back = Stance.FRONT, Stance.BACK
	if rightHip then rightHip.Transform = rightHip.Transform:Lerp(CFrame.Angles(-front.Out, 0, front.Forward + Stance.LEAN + swing), amount) end
	if leftHip then leftHip.Transform = leftHip.Transform:Lerp(CFrame.Angles(-back.Out, 0, -(back.Forward + Stance.LEAN) + swing), amount) end


	if not character:FindFirstChildOfClass("Tool") then
		local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
		local armSwing = swing * 0.6
		if right then right.Transform = right.Transform:Lerp(CFrame.Angles(CROUCH_ARM_IN, 0, CROUCH_RIGHT_ARM - armSwing), amount) end
		if left then left.Transform = left.Transform:Lerp(CFrame.Angles(-CROUCH_ARM_IN, 0, -CROUCH_LEFT_ARM - armSwing), amount) end
	end
end






local STOMP_END = 0.85
local STOMP_KEYS = {
	{ 0, 0, 0, 0, 0, 0, 0 },
	{ 0.2, 1.1, 0.45, 62, 13, -10, 0.85 },
	{ 0.3, 1.3, 0.5, 72, 17, -14, 1 },
	{ 0.38, 1, 0.3, 42, -14, 0, 0.4 },
	{ 0.45, 0.95, 0.3, 42, -20, 1, 0.3 },
	{ 0.6, 0.95, 0.3, 40, -16, 1, 0.3 },
	{ 0.72, 0.95, 0.2, 30, -5, 0, 0.2 },
	{ STOMP_END, 0, 0, 0, 0, 0, 0 },
}

local function Smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function Actions(character: Model)
	local torso = character:FindFirstChild("Torso")
	if not torso then return end
	local stompAt = character:GetAttribute("StompAt")
	local t = if stompAt then MeleePoses.Held(workspace:GetServerTimeNow() - stompAt) else math.huge
	local rightHip = torso:FindFirstChild("Right Hip")
	if rightHip and t >= 0 and t < STOMP_END then
		local pose
		for i = 2, #STOMP_KEYS do
			local from, to = STOMP_KEYS[i - 1], STOMP_KEYS[i]
			if t <= to[1] then
				local k = (t - from[1]) / (to[1] - from[1])
				k = if i == 4 then k * k elseif i == 3 then 1 - (1 - k) * (1 - k) else Smooth(k)
				pose = {}
				for n = 2, 7 do pose[n] = from[n] + (to[n] - from[n]) * k end
				break
			end
		end
		local raise, forward, angle, lean, yaw, arms = table.unpack(pose, 2, 7)
		local size = torso.Size.Y / 2
		SetJoint(rightHip, CFrame.new(torso.Size.X / 4, (raise - 1) * size, -forward * size) * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(0, -size, 0))
		MeleePoses.Plant(character, CFrame.Angles(math.rad(lean), math.rad(yaw), 0), 1)

		if not character:FindFirstChildOfClass("Tool") then
			local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
			if right then right.Transform = CFrame.Angles(0, 0, math.rad(-30) * arms) end
			if left then left.Transform = CFrame.Angles(0, 0, math.rad(-40) * arms) end
		end
	end
	if character:GetAttribute("Carrying") then


		local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
		if left then left.Transform = CFrame.Angles(math.rad(-20), 0, math.rad(-150)) end
		if right and not character:FindFirstChildOfClass("Tool") then right.Transform = CFrame.Angles(math.rad(-25), 0, math.rad(70)) end
	end
end




local HeadLookRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Movement"):WaitForChild("HeadLook")
local MAX_HEAD_YAW, MAX_HEAD_PITCH = math.rad(90), math.rad(50)
local heads = {}
local drivebys = {}
local GUN_HEAD_SPEED = math.rad(540)
local lastHeadSent, lastHeadYaw, lastHeadPitch = 0, 0, 0




local SIDE_SLACK = math.rad(40)


local STEEP, CLEAR = 0.2, 0.45
local CURSOR_STEEP, CURSOR_CLEAR = 0.6, 0.85

local FACING_FROM, FACING_TO = math.rad(110), math.rad(145)
local headSide = 1
local function NeckYaw(look: Vector3, steep: number, clear: number): number
	local yaw = math.atan2(-look.X, -look.Z)
	if yaw * headSide < 0 then
		if math.abs(yaw) > math.pi - SIDE_SLACK then yaw = headSide * math.pi else headSide = -headSide end
	end
	local level = math.clamp((math.sqrt(look.X ^ 2 + look.Z ^ 2) - steep) / (clear - steep), 0, 1)
	return math.clamp(yaw, -MAX_HEAD_YAW, MAX_HEAD_YAW) * level
end


local Mouse = LocalPlayer:GetMouse()
local function HoldingGun(character: Model): boolean
	local tool = character:FindFirstChildOfClass("Tool")
	return (tool ~= nil and (tool:FindFirstChild("Ammo") ~= nil or tool:GetAttribute("Toy") ~= nil)) or GunSpread.Mounted(character) ~= nil
end
local function LocalHeadLook(character: Model): (number?, number?)
	local torso = character:FindFirstChild("Torso")
	local headPart = character:FindFirstChild("Head")
	if not torso or not headPart then return nil end
	local gun, seated = HoldingGun(character), character:FindFirstChildOfClass("Humanoid").SeatPart ~= nil
	local gunUp = gun and not character:GetAttribute("Sprinting") and not character:GetAttribute("GunLoweredLocal")


	if Camera.CameraType == Enum.CameraType.Scriptable and not gunUp and not seated then return 0, 0 end
	local direction, steep, clear = Camera.CFrame.LookVector, STEEP, CLEAR
	if gun and seated then
		local mounted = GunSpread.Mounted(character)
		Mouse.TargetFilter = mounted and mounted:FindFirstAncestor("Car Rig").Parent
		local toMouse = Mouse.Hit.Position - headPart.Position
		if toMouse.Magnitude > 1 then direction = toMouse.Unit end
	elseif gunUp then


		local toCursor = UnderCursor(character) - torso.CFrame * Vector3.new(0, torso.Size.Y * 0.75, 0)
		if toCursor.Magnitude > 1 then direction, steep, clear = toCursor.Unit, CURSOR_STEEP, CURSOR_CLEAR end
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local frame = if root and (drivebys[character] or GunSpread.Mounted(character) or BikePoses.On(character)) then root.CFrame else torso.CFrame
	local look = frame:VectorToObjectSpace(direction)
	local yaw = math.atan2(-look.X, -look.Z)
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	local side = gun and GunSpread.Window(character)
	if side then


		if side ~= 0 and yaw * side < -math.pi / 2 then yaw += side * 2 * math.pi end
	elseif not GunSpread.Mounted(character) then
		local away = if gun or seated then 0 else math.clamp((math.abs(yaw) - FACING_FROM) / (FACING_TO - FACING_FROM), 0, 1)
		yaw = NeckYaw(look, steep, clear) * (1 - away)
		pitch *= 1 - away
	end
	return yaw, math.clamp(pitch, -MAX_HEAD_PITCH, MAX_HEAD_PITCH)
end

local function Head(character: Model, isLocal: boolean, dt: number)
	if isLocal then require(ReplicatedStorage.Client.AimRay).Found = nil end
	local torso = character:FindFirstChild("Torso")
	local neck = torso and torso:FindFirstChild("Neck")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not neck or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") or character:GetAttribute("OnFire") then
		heads[character] = nil
		return
	end
	local yaw, pitch
	if isLocal then
		yaw, pitch = LocalHeadLook(character)
		if not yaw or yaw ~= yaw or pitch ~= pitch then return end
		local kept = heads[character]
		if kept and not (humanoid.SeatPart and HoldingGun(character)) then
			if kept.Yaw0 and require(ReplicatedStorage.Client.FreeLook).Held then yaw, pitch = kept.Yaw0, kept.Pitch0 else kept.Yaw0, kept.Pitch0 = yaw, pitch end
		end
		local now = os.clock()

		if now - lastHeadSent > 0.15 and (math.abs(yaw - lastHeadYaw) > 0.06 or math.abs(pitch - lastHeadPitch) > 0.06
			or (now - lastHeadSent > 1 and GunSpread.Mounted(character))) then
			lastHeadSent, lastHeadYaw, lastHeadPitch = now, yaw, pitch
			HeadLookRE:FireServer(yaw, pitch)
		end
	else
		local look = character:GetAttribute("HeadLook")
		if typeof(look) ~= "Vector2" then return end
		yaw, pitch = look.X, look.Y
		if yaw ~= yaw or pitch ~= pitch then return end
		if math.abs(yaw) > MAX_HEAD_YAW and not (HoldingGun(character) and (GunSpread.Window(character) or character:GetAttribute("OutOf"))) and not GunSpread.Mounted(character) then yaw = math.clamp(yaw, -MAX_HEAD_YAW, MAX_HEAD_YAW) end
	end
	local data = heads[character]
	if not data then
		data = { Yaw = 0, Pitch = 0 }
		heads[character] = data
	end


	local gun = HoldingGun(character)
	if humanoid.SeatPart and GunSpread.Mounted(character) then data.Yaw = yaw end
	local blend = math.min(dt * (if gun then 14 else 5), 1)
	local maxStep = if not gun then math.rad(200) * dt elseif humanoid.SeatPart then math.huge else GUN_HEAD_SPEED * dt
	data.Yaw += math.clamp((yaw - data.Yaw) * blend, -maxStep, maxStep)
	data.Pitch += math.clamp((pitch - data.Pitch) * blend, -maxStep, maxStep)

	local head = CFrame.new(neck.C0.Position) * CFrame.Angles(0, data.Yaw, 0) * CFrame.Angles(data.Pitch, 0, 0) * CFrame.new(-neck.C1.Position)
	neck.Transform = neck.C0:Inverse() * head * neck.C1
end






local DRIVEBY_TILT = math.rad(16)
local DRIVEBY_FRONT, DRIVEBY_BACK = math.rad(-35), math.rad(215)
local function DriveBy(character: Model, dt: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local staged = character:GetAttribute("OutOf")
	local seatSide = staged or GunSpread.Window(character)
	local look = heads[character]
	local data = drivebys[character]
	if not (seatSide and look and HoldingGun(character) and humanoid.Health > 0) then
		if data then
			drivebys[character] = nil
			character:SetAttribute("LeaningOut", nil)
		end
		return
	end
	if not data then data = { Out = 0, Turn = 0 } drivebys[character] = data end
	local yaw = look.Yaw
	local out = if staged and not character:GetAttribute("OutNow") then 0 else 1
	if seatSide ~= 0 then
		data.Side = seatSide

		local round = yaw * seatSide
		if out == 1 and (round < DRIVEBY_FRONT or round > DRIVEBY_BACK) then
			yaw = (if data.Turn * seatSide < (DRIVEBY_FRONT + DRIVEBY_BACK) / 2 then DRIVEBY_FRONT else DRIVEBY_BACK) * seatSide
		end
	elseif not data.Side or math.abs(yaw) > math.rad(25) then
		data.Side = if yaw >= 0 then 1 else -1
	end
	data.Turn = Lerp(data.Turn, yaw, math.min(dt * 14, 1))
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	data.Out = Lerp(data.Out, out, math.min(dt * 8, 1))
	character:SetAttribute("LeaningOut", data.Out > 0.4 or nil)
	local torso = character:FindFirstChild("Torso")
	local rootJoint = root:FindFirstChild("RootJoint")
	if not (torso and rootJoint) then return end
	local side = data.Side or 1
	local reach = GunSpread.Lean(seat) * data.Out
	local extra = CFrame.new(-side * reach.X, reach.Y, -reach.Z)
		* CFrame.Angles(0, data.Turn, side * DRIVEBY_TILT * data.Out * math.cos(data.Turn))

	local posed = rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse()
	rootJoint.Transform = rootJoint.C0:Inverse() * extra * posed * rootJoint.C1

	for _, name in { "Left Hip", "Right Hip" } do
		local hip = torso:FindFirstChild(name)
		if hip then
			local base = posed * hip.C0
			hip.Transform = base:Inverse() * extra:Inverse() * base * hip.Transform
		end
	end

	local neck = torso:FindFirstChild("Neck")
	if neck then
		neck.Transform = neck.C0:Inverse() * CFrame.Angles(0, -data.Turn, 0) * neck.C0 * neck.Transform
	end
end





local walks = {}
local function WalkStyle(character: Model, owner: Player, dt: number)
	local style = if owner == LocalPlayer then PlayerSettings.Get("WalkStyle") else owner:GetAttribute("WalkStyle")
	if not (style == 1 or style == 2) then
		walks[character] = nil
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if not (humanoid and torso and rootJoint) then
		walks[character] = nil
		return
	end
	local data = walks[character]
	if not data then data = { Amount = 0, Speed = 0, Phase = 0 } walks[character] = data end
	local v = root.AssemblyLinearVelocity
	data.Speed = Lerp(data.Speed, Vector3.new(v.X, 0, v.Z).Magnitude, math.min(dt * 8, 1))
	local blocked = humanoid.Health <= 0 or humanoid.SeatPart ~= nil or humanoid.FloorMaterial == Enum.Material.Air
		or character:GetAttribute("Crouching") or character:GetAttribute("Downed")
	local sprint = leans[character] and leans[character].Lean or 0
	local state = states[character]
	local gunUp = if state then math.clamp(state.Ready, 0, 1) else 0
	local target = if blocked then 0 else (1 - sprint) * (1 - 0.6 * gunUp)
	data.Amount = Lerp(data.Amount, target, math.min(dt * 6, 1))
	if data.Amount < 0.01 then return end
	local moving = math.clamp(data.Speed / 12, 0, 1)
	data.Phase = (data.Phase + dt * data.Speed / 3.6 * math.pi) % (2 * math.pi)
	local wave = math.sin(data.Phase)
	local pitch, yaw, roll
	if style == 1 then
		pitch, yaw, roll = math.rad(7), math.rad(7) * wave * moving, math.rad(5) * wave * moving
	else
		pitch, yaw, roll = -math.rad(11) - math.rad(3) * moving, 0, math.rad(2) * wave * moving
	end
	pitch, yaw, roll = pitch * data.Amount, yaw * data.Amount, roll * data.Amount
	local hip = Vector3.new(0, -bodyScale, 0)
	local extra = CFrame.new(hip) * CFrame.Angles(pitch, yaw, roll) * CFrame.new(-hip)
	local posed = rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse()
	rootJoint.Transform = rootJoint.C0:Inverse() * extra * posed * rootJoint.C1
	for _, name in { "Left Hip", "Right Hip" } do
		local joint = torso:FindFirstChild(name)
		if joint then
			local base = posed * joint.C0
			joint.Transform = base:Inverse() * extra:Inverse() * base * joint.Transform
		end
	end

	local neck = torso:FindFirstChild("Neck")
	if neck then
		local at = neck.C0.Position
		neck.Transform = neck.C0:Inverse() * CFrame.new(at) * CFrame.Angles(-pitch * 0.8, -yaw * 0.6, -roll * 0.8) * CFrame.new(-at) * neck.C0 * neck.Transform
	end
end

RunService.PreSimulation:Connect(function(dt)
	local Drinking = require(ReplicatedStorage.Client.Drinking)
	local Eating = require(ReplicatedStorage.Client.Eating)
	local HackAct = require(ReplicatedStorage.Client.HackAct)
	local CardAct = require(ReplicatedStorage.Client.CardAct)
	local ToyHold = require(ReplicatedStorage.Client.ToyHold)
	local StrikeHold = require(ReplicatedStorage.Client.StrikeHold)
	local BusyPose = require(ReplicatedStorage.Client.BusyPose)
	local BandageAct = require(ReplicatedStorage.Client.BandageAct)
	local PoseRate = require(ReplicatedStorage.Client.PoseRate)
	local eye = workspace.CurrentCamera.CFrame.Position
	PoseRate.Look(workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView)
	local frame = dt
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local root, state = character.PrimaryPart, states[character]
			local unseen = player ~= LocalPlayer and root ~= nil and PoseRate.Unseen(root.Position)
			if unseen then
				local tool = character:FindFirstChildOfClass("Tool")
				local kit = if tool then GunMods.Kit(tool) else {}

				unseen = not (tool and tool:GetAttribute("Toy") or kit.RedLaser or kit.IRLaser or kit.Flashlight or kit.WeaponLight or state and state.Reload)

				if unseen and state and state.Tool == tool and state.Plain then IdleActs.Up[tool] = state.Up end
			end
			local dt = PoseRate.Step(character, frame, unseen)
			if not dt then continue end

			if player == LocalPlayer or (root and (root.Position - eye).Magnitude < 220) then
				Head(character, player == LocalPlayer, dt)
				Lean(character, dt)
				BodyPoses.Pose(character, dt, player, player == LocalPlayer and Camera.CameraType == Enum.CameraType.Scriptable)
			end
			PoseCharacter(character, dt)

			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local seated = humanoid ~= nil and humanoid.SeatPart ~= nil
			if (seated or drivebys[character] or character:GetAttribute("OutOf") or character:GetAttribute("LeaningOut")) and not BikePoses.On(character) then
				DriveBy(character, dt)
				TurretPose.Pose(character, dt, heads[character])
			end
			WalkStyle(character, player, dt)
			Crouch(character, dt)
			MeleePoses.Pose(character, dt, player == LocalPlayer)
			BagToss.Pose(character)
			Actions(character)
			if seated then BikePoses.Pose(character, dt, player == LocalPlayer, heads[character]) end
			Drinking.Pose(character, dt)
			Eating.Pose(character, dt)
			HackAct.Pose(character)
			CardAct.Pose(character)
			ToyHold.Pose(character, dt, heads[character], UnderCursor)
			StrikeHold.Pose(character, dt)
			BusyPose.Pose(character, dt, player == LocalPlayer)
			BandageAct.Pose(character, dt)
		end
	end
	for _, character in CollectionService:GetTagged("RangeBot") do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not humanoid or humanoid.Health <= 0 then continue end
		Head(character, false, dt)
		Lean(character, dt)
		PoseCharacter(character, dt)
		Crouch(character, dt)
	end
	require(ReplicatedStorage.Client.Gunmen).Step(dt, function(character, gone)
		local state = states[character]
		if state then state.Over, state.Holster = 1, if gone then 1 else state.Holster end
		Head(character, false, dt)
		PoseCharacter(character, dt)
	end)
	for _, character in CollectionService:GetTagged("ReplayBody") do
		if not character:IsDescendantOf(workspace) then continue end
		local step = dt * (character:GetAttribute("ReplaySpeed") or 1)
		Head(character, false, step)
		Lean(character, step)
		BodyPoses.Pose(character, step)
		PoseCharacter(character, step)
		DriveBy(character, step)
		Crouch(character, step)
		MeleePoses.Pose(character, step, false)
	end
	for character in leans do
		if not character.Parent then leans[character] = nil end
	end
	for character in crouches do
		if not character.Parent then crouches[character] = nil end
	end
	for character in heads do
		if not character.Parent then heads[character] = nil end
	end
	for character in drivebys do
		if not character.Parent then drivebys[character] = nil end
	end
	for character in walks do
		if not character.Parent then walks[character] = nil end
	end
	for character, state in states do
		if not character.Parent then
			if state.Act then GunIdles.Stop(state, state.Tool) end
			EndHolster(state)
			states[character] = nil
		end
	end
	MeleePoses.Cleanup()
	Drinking.Cleanup()
	Eating.Cleanup()
	HackAct.Cleanup()
	CardAct.Cleanup()
	ToyHold.Cleanup()
	StrikeHold.Cleanup()
	BusyPose.Cleanup()
	BandageAct.Cleanup()
	BodyPoses.Cleanup()
	TurretPose.Cleanup()
	PoseRate.Cleanup()
	BoltReload.Tidy()
	BreakOpen.Tidy()
end)


local lastSent, lastPitch, lastAiming, lastLowered, lastADS, lastSpin, lastFirst = 0, 0, false, false, false, false, false


UserInputService.InputBegan:Connect(function(input, processed)
	if processed or (input.KeyCode == Enum.KeyCode.DPadDown and LocalPlayer:GetAttribute("PadMenu")) then return end
	if input.KeyCode ~= PlayerSettings.Key("Lower") and input.KeyCode ~= Enum.KeyCode.DPadDown then return end
	local character = LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:HasTag("Gun") then LocalLowered = not LocalLowered end
end)
RunService.Heartbeat:Connect(function()
	local character = LocalPlayer.Character
	local state = character and states[character]
	if os.clock() - lastSent < 0.1 then return end
	if not state then
		if character and (lastAiming or lastADS) then
			lastSent, lastAiming, lastADS, lastSpin = os.clock(), false, false, false
			AimRE:FireServer(lastPitch, false, lastLowered, false, false, lastFirst)
		end
		return
	end
	local aiming, lowered, ads = state.Aiming == true, state.Lowered == true, state.WantADS == true
	local spinning, first = character:GetAttribute("GunSpinLocal") == true, IsFirstPerson(character)
	local side, rise
	if aiming then side, rise = (require(ReplicatedStorage.Client.AimSpot) :: any).From(character) end
	local moved = side ~= nil and (math.abs(side - (state.SentSide or 9)) > 0.02 or math.abs(rise - (state.SentRise or 9)) > 0.02)
	if not moved and math.abs(state.Pitch - lastPitch) < 0.02 and aiming == lastAiming and lowered == lastLowered and ads == lastADS and spinning == lastSpin
		and first == lastFirst then return end
	lastSent, lastPitch, lastAiming, lastLowered, lastADS, lastSpin, lastFirst = os.clock(), state.Pitch, aiming, lowered, ads, spinning, first
	state.SentSide, state.SentRise = side, rise
	AimRE:FireServer(state.Pitch, aiming, lowered, ads, spinning, first, side, rise)
end)
