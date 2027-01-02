








local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local NPCActs = require(Client:WaitForChild("NPCActs"))
local NPCProps = require(Client:WaitForChild("NPCProps"))
local BagToss = require(Client:WaitForChild("BagToss"))
local TillDrawer = require(Client:WaitForChild("TillDrawer"))
local HitReactions = require(Client:WaitForChild("HitReactions"))
local Gunmen = require(Client:WaitForChild("Gunmen"))
local ClerkFall = require(Client:WaitForChild("ClerkFall"))
local SharpFace = require(Client:WaitForChild("SharpFace"))
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))
local GunSounds = require(ReplicatedStorage:WaitForChild("GunSounds"))

local Player = Players.LocalPlayer

local RANGE = 70
local ACT_RANGE = 130
local AFRAID = "rbxassetid://8560912"
local CROSS = "rbxassetid://657217430"
local AFRAID_FROM = 0.5
local LOOK_RANGE = 11
local GUN_RANGE = 22
local SHAKEN_FOR = 5 * 60
local LOOK_SIDE, LOOK_UP = 65, 25

local SPEED = { Head = 7, Body = 3.2, Arm = 5, Leg = 4 }
local HIPS = Vector3.new(0, -1, 0)

local JOINTS = {
	R6 = {
		Body = { "HumanoidRootPart", "RootJoint" }, Head = { "Torso", "Neck" },
		RightArm = { "Torso", "Right Shoulder" }, LeftArm = { "Torso", "Left Shoulder" },
		RightLeg = { "Torso", "Right Hip" }, LeftLeg = { "Torso", "Left Hip" },
	},
	R15 = {
		Body = { "UpperTorso", "Waist" }, Head = { "Head", "Neck" },
		RightArm = { "RightUpperArm", "RightShoulder" }, LeftArm = { "LeftUpperArm", "LeftShoulder" },
		RightElbow = { "RightLowerArm", "RightElbow" }, LeftElbow = { "LeftLowerArm", "LeftElbow" },
		RightLeg = { "RightUpperLeg", "RightHip" }, LeftLeg = { "LeftUpperLeg", "LeftHip" },
		RightKnee = { "RightLowerLeg", "RightKnee" }, LeftKnee = { "LeftLowerLeg", "LeftKnee" },
	},
}




local V = Vector3.new
type Step = { Hold: number, Pose: { [string]: Vector3 }, Shake: { [string]: Vector3 }?, Rate: number? }
type Idle = { Base: { [string]: Vector3 }, Shake: { [string]: Vector3 }?, Rate: number?, Gap: { number }, Acts: { { Step } }, Walks: boolean? }

local LOOK_ABOUT = {
	{ Hold = 1.7, Pose = { Head = V(0, 42, 0), Body = V(0, 9, 1) } },
	{ Hold = 1.4, Pose = { Head = V(2, -38, 0), Body = V(0, -7, -1) } },
}
local CARRIES = V(58, 0, 0)
local STRIDE = { RightLeg = V(26, 0, 0), LeftLeg = V(-26, 0, 0) }
local GLANCE_LEFT = { { Hold = 1.5, Pose = { Head = V(-3, 35, 2), Body = V(0, 5, 1) } } }
local GLANCE_RIGHT = { { Hold = 1.8, Pose = { Head = V(-3, -35, -2), Body = V(0, -5, -1) } } }

local IDLES: { [string]: Idle } = {
	Clerk = {
		Base = { RightArm = V(4, 0, 3), LeftArm = V(3, 0, 3) },
		Gap = { 3, 7 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT,

			{ { Hold = 1.6, Pose = { LeftArm = V(72, 38, 0), Head = V(-22, 16, 0), Body = V(-2, 4, 0) } } },

			{ { Hold = 5, Pose = { RightArm = V(-24, -26, 0), LeftArm = V(-24, -26, 0), Body = V(3, 0, 0), Head = V(2, 10, 0) } } },

			{ { Hold = 1.5, Pose = { RightArm = V(158, 26, 0), Head = V(-10, -8, -7) }, Shake = { RightArm = V(5, 0, 4) }, Rate = 3.4 } },

			{ { Hold = 3, Pose = { Body = V(0, 0, 3), Head = V(0, 8, -3), RightArm = V(8, 0, 5) } } },
		},
	},
	Salesman = {
		Base = { RightArm = V(22, 24, 4), RightElbow = V(58, 0, 0), LeftArm = V(20, 24, 4), LeftElbow = V(62, 0, 0) },
		Gap = { 3, 6 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT,

			{ { Hold = 1.6, Pose = { RightArm = V(38, -30, 14), RightElbow = V(50, 0, 0), Head = V(0, -28, 0), Body = V(0, -10, 0) } } },
			{ { Hold = 1.7, Pose = { LeftArm = V(40, 26, 0), LeftElbow = V(88, 0, 0), Head = V(-20, 12, 0) } } },
			{ { Hold = 5, Pose = { RightArm = V(-20, -14, 0), RightElbow = V(26, 0, 0), LeftArm = V(-20, -14, 0), LeftElbow = V(26, 0, 0), Body = V(3, 0, 0) } } },
		},
	},

	Parcels = {
		Base = { RightArm = V(8, 0, 62), RightElbow = V(12, 0, 0), LeftArm = V(2, 0, 4), LeftElbow = V(8, 0, 0), Body = V(0, 0, -3) },
		Gap = { 2.5, 5 },
		Acts = {
			LOOK_ABOUT, LOOK_ABOUT, GLANCE_LEFT,
			{ { Hold = 1.8, Pose = { LeftArm = V(42, 26, 0), LeftElbow = V(86, 0, 0), Head = V(-20, 14, 0) } } },

			{
				{ Hold = 0.5, Pose = { LeftArm = V(58, -34, 0), LeftElbow = V(16, 0, 0), Head = V(-8, 52, 0), Body = V(0, 14, 0) } },
				{ Hold = 0.5, Pose = { LeftArm = V(72, -34, 0), LeftElbow = V(12, 0, 0), Head = V(0, 52, 0), Body = V(0, 14, 0) } },
				{ Hold = 0.7, Pose = { LeftArm = V(86, -34, 0), LeftElbow = V(10, 0, 0), Head = V(7, 50, 0), Body = V(0, 14, 0) } },
			},
		},
	},

	Sitting = {
		Base = { Body = V(-14, 0, 0), Head = V(8, 0, 0), RightArm = V(34, 8, 0), RightElbow = V(44, 0, 0), LeftArm = V(32, 8, 0), LeftElbow = V(48, 0, 0) },
		Gap = { 2.5, 6 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT,

			{ { Hold = 3, Pose = { Head = V(-6, -12, 0) }, Shake = { RightKnee = V(5, 0, 0) }, Rate = 2.6 } },

			{ { Hold = 3.5, Pose = { Body = V(2, 0, 0), Head = V(0, 14, 0), RightArm = V(16, 4, 4), RightElbow = V(38, 0, 0), LeftArm = V(14, 4, 4), LeftElbow = V(40, 0, 0) } } },

			{ { Hold = 1.8, Pose = { RightArm = V(38, 24, 0), RightElbow = V(62, 0, 0), LeftArm = V(38, 24, 0), LeftElbow = V(62, 0, 0), Head = V(-6, 0, 0) }, Shake = { RightElbow = V(7, 0, 0), LeftElbow = V(-7, 0, 0) }, Rate = 2.4 } },
		},
	},

	Crowbar = {
		Base = { RightArm = V(46, 30, 0), LeftArm = V(54, 38, 0), Head = V(-4, 0, 0) },
		Shake = { RightArm = V(9, 0, 0) },
		Rate = 0.75,
		Gap = { 4, 8 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT,

			{ { Hold = 4.5, Pose = { RightArm = V(6, 0, 5), LeftArm = V(4, 0, 4), Head = V(0, 18, 0), Body = V(0, 0, 2) } } },

			{ { Hold = 1.8, Pose = { RightArm = V(30, 0, 8), LeftArm = V(66, -28, 0), Head = V(-20, 40, 0), Body = V(0, 14, 0) } } },
		},
	},

	Sorting = {
		Base = { Body = V(-10, -42, 0), Head = V(-18, -6, 0), RightArm = V(58, 6, 0), LeftArm = V(64, 14, 0) },
		Shake = { RightArm = V(8, 5, 0), LeftArm = V(-7, 6, 0) },
		Rate = 0.9,
		Gap = { 4, 7 },
		Acts = {

			{ { Hold = 2, Pose = { Body = V(0, -8, 0), Head = V(2, 26, 0), RightArm = V(10, 0, 4), LeftArm = V(8, 0, 4) } } },

			{ { Hold = 1.2, Pose = { Body = V(2, -16, 0), Head = V(6, 0, 0), RightArm = V(128, 40, 0), LeftArm = V(8, 0, 4) }, Shake = { RightArm = V(0, 6, 0) }, Rate = 1.8 } },

			{ { Hold = 1.6, Pose = { Body = V(0, -26, 0), Head = V(8, -10, 0), RightArm = V(108, 14, 0), LeftArm = V(30, 10, 0) } } },
		},
	},

	Guard = {
		Base = {},
		Gap = { 2.5, 6 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT,
			{ { Hold = 2.2, Pose = { Gun = V(7, 5, 0), Head = V(-4, 20, 0) } } },

			{ { Hold = 1.7, Pose = { Gun = V(9, 0, 3), Head = V(-24, -10, 0) } } },
			{ { Hold = 3, Pose = { Gun = V(-5, -4, 0), Head = V(5, -14, 3) } } },
		},
	},

	Typing = {
		Base = { Body = V(-5, 0, 0), Head = V(-20, 0, 0), RightArm = V(52, 12, 0), LeftArm = V(52, 12, 0), RightLeg = V(88, 0, 2), LeftLeg = V(88, 0, 2) },
		Shake = { RightArm = V(2.6, 0, 0), LeftArm = V(-2.6, 0, 0) },
		Rate = 4.2,
		Gap = { 3, 7 },
		Acts = {

			{
				{ Hold = 1.2, Pose = { Head = V(2, 40, 0), Body = V(-2, 6, 0) }, Shake = {} },
				{ Hold = 1.1, Pose = { Head = V(2, -40, 0), Body = V(-2, -6, 0) }, Shake = {} },
			},

			{ { Hold = 2.2, Pose = { Head = V(-25, 0, 0), Body = V(-9, 0, 0) }, Shake = {} } },
			{ { Hold = 1.4, Pose = { RightArm = V(150, 24, 0), Head = V(-14, -6, -6) }, Shake = { RightArm = V(5, 0, 4) }, Rate = 3.2 } },
		},
	},

	Pockets = {
		Base = { RightArm = V(15, 12, 0), LeftArm = V(15, 12, 0), Body = V(2, 0, 0), Head = V(-3, 0, 0) },
		Gap = { 3, 7 },
		Acts = {
			LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT,
			{ { Hold = 3.5, Pose = { Body = V(1, 0, 3), Head = V(-2, 8, -3) } } },
			{ { Hold = 3.5, Pose = { Body = V(1, 0, -3), Head = V(-2, -10, 3) } } },

			{ { Hold = 2, Pose = { RightArm = V(96, 40, 0), LeftArm = V(96, 40, 0), Head = V(-16, 0, 0), Body = V(-3, 0, 0) }, Shake = { RightArm = V(4, 0, 0), LeftArm = V(-4, 0, 0) }, Rate = 2.2 } },
		},
	},

	Chat = {
		Base = { RightArm = V(8, 0, 4), LeftArm = V(12, 10, 0) },
		Gap = { 1.2, 4 },
		Acts = {
			{ { Hold = 1.8, Pose = { RightArm = V(55, 10, 0), Head = V(2, 6, 0) }, Shake = { RightArm = V(8, 4, 0), Head = V(3, 0, 0) }, Rate = 1.3 } },
			{ { Hold = 1.3, Pose = { Head = V(-4, 0, 0) }, Shake = { Head = V(6, 0, 0) }, Rate = 1.6 } },
			{ { Hold = 1.6, Pose = { RightArm = V(78, -24, 0), Head = V(-2, -30, 0), Body = V(0, -10, 0) } } },
			{ { Hold = 1.2, Pose = { Head = V(12, 0, 0), Body = V(5, 0, 0), RightArm = V(20, 0, 8) }, Shake = { Body = V(1.5, 0, 0) }, Rate = 4 } },
			GLANCE_LEFT, GLANCE_RIGHT,
		},
	},

	Filming = {
		Base = { RightArm = V(88, 14, 0), LeftArm = V(14, 24, 0), Head = V(-3, -4, 0) },
		Gap = { 2.5, 5 },
		Acts = {
			{ { Hold = 2.4, Pose = { Body = V(0, 14, 0) } } },
			{ { Hold = 2.4, Pose = { Body = V(0, -14, 0) } } },
			{ { Hold = 1.8, Pose = { RightArm = V(100, 14, 0), Head = V(4, -4, 0) } } },
		},
	},

	Lean = {
		Base = { Body = V(9, 0, 0), Head = V(-8, 0, 0), RightArm = V(50, 46, 0), LeftArm = V(44, 46, 0), RightLeg = V(16, 0, 0), LeftLeg = V(10, 0, 0) },
		Gap = { 3, 7 },
		Acts = { LOOK_ABOUT, GLANCE_LEFT, GLANCE_RIGHT },
	},

	Fired = {
		Base = { RightArm = V(72, 0, 0), LeftArm = V(72, 0, 0), Head = V(-12, 0, 0), Body = V(2, 0, 0) },
		Gap = { 2.5, 5 },
		Acts = {
			GLANCE_LEFT, GLANCE_RIGHT,

			{ { Hold = 1.6, Pose = { Head = V(-30, 0, 0) } }, { Hold = 1.4, Pose = { Head = V(-24, 0, 0) }, Shake = { Head = V(0, 13, 0) }, Rate = 1.1 } },

			{ { Hold = 2.2, Pose = { Head = V(8, 68, 0), Body = V(2, 14, 0) } }, { Hold = 1.2, Pose = { Head = V(-20, 0, 4) } } },

			{ { Hold = 0.8, Pose = { Head = V(9, 0, 0), Body = V(5, 0, 0) } }, { Hold = 1.5, Pose = { Head = V(-22, 0, 3), Body = V(-3, 0, 0) } } },
		},
	},

	Package = {
		Base = { RightArm = CARRIES, LeftArm = CARRIES, Body = V(2, 0, 0) },
		Gap = { 1.2, 3 },
		Acts = { GLANCE_LEFT, GLANCE_RIGHT },
	},

	PackageWalk = {
		Base = { RightArm = CARRIES, LeftArm = CARRIES, Body = V(1, 0, 0) },
		Shake = STRIDE, Rate = 1.7, Walks = true,
		Gap = { 60, 60 },
		Acts = { GLANCE_LEFT },
	},
	Walk = {
		Base = { Body = V(-2, 0, 0) },
		Shake = { RightLeg = STRIDE.RightLeg, LeftLeg = STRIDE.LeftLeg, RightArm = V(-20, 0, 0), LeftArm = V(20, 0, 0) }, Rate = 1.7, Walks = true,
		Gap = { 60, 60 },
		Acts = { GLANCE_LEFT },
	},

	Slumped = {
		Base = { Head = V(-20, 6, 4), Body = V(-2, 0, 1) },
		Gap = { 4, 10 },
		Acts = {
			GLANCE_LEFT, GLANCE_RIGHT,

			{ { Hold = 2.6, Pose = { Head = V(-34, 0, 8) } }, { Hold = 0.6, Pose = { Head = V(4, 0, 0) } } },

			{ { Hold = 2.4, Pose = { RightArm = V(34, 34, 0), LeftArm = V(34, 34, 0), Head = V(-22, 0, 0) }, Shake = { RightArm = V(6, 0, 0), LeftArm = V(-6, 0, 0) }, Rate = 2.6 } },

			{ { Hold = 0.9, Pose = { RightArm = V(104, 44, 0), Head = V(-20, -6, 0), Body = V(-7, 0, 0) }, Shake = { Body = V(3, 0, 0), Head = V(4, 0, 0) }, Rate = 3 } },
		},
	},
}

type Moving = { Joint: Motor6D, C0: CFrame, Speed: number, Mirror: number, Angle: Vector3, Velocity: Vector3 }
type State = {
	Model: Model, Idle: Idle, R6: boolean, Joints: { [string]: Moving }, Gun: Moving?, Root: BasePart, Head: BasePart,
	Act: { Step }?, Step: number, Until: number, Last: { Step }?, Seed: number, Shake: number,
	Doing: Doing?, ActAt: number?,
	Scared: boolean?, Gunman: Player?,
	Away: boolean?,
	Fighting: boolean?,
	Fallen: NPCProps.Props?,
	Lies: CFrame?, LiesAt: number?,
}

type Doing = { Name: string, Began: number, Player: NPCActs.Player, Context: NPCActs.Context, Props: NPCProps.Props, Gun: string?, Till: Instance? }

local states: { [Model]: State } = {}

local function SpeedOf(name: string): number
	return if name:find("Arm") or name:find("Elbow") then SPEED.Arm elseif name:find("Leg") or name:find("Knee") then SPEED.Leg else SPEED[name]
end

local function Start(model: Model): State?
	local idle = IDLES[model:GetAttribute("Idle")]
	local root, head = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Head")
	if not idle or not root or not head then return nil end
	local r6 = model:FindFirstChild("Torso") ~= nil
	local joints: { [string]: Moving } = {}
	for name, where in (if r6 then JOINTS.R6 else JOINTS.R15) do
		local part = model:FindFirstChild(where[1])
		local joint = part and part:FindFirstChild(where[2])
		if not joint or not joint:IsA("Motor6D") then return nil end
		joints[name] = {
			Joint = joint, C0 = joint.C0, Speed = SpeedOf(name), Mirror = if name:find("^Left") then -1 else 1,
			Angle = idle.Base[name] or Vector3.zero, Velocity = Vector3.zero,
		}
	end
	local now = os.clock()
	return {
		Model = model, Idle = idle, R6 = r6, Joints = joints, Root = root, Head = head,
		Gun = if model:GetAttribute("Idle") == "Guard" then { Joint = joints.RightArm.Joint, C0 = CFrame.identity, Speed = 3.5, Mirror = 1, Angle = Vector3.zero, Velocity = Vector3.zero } else nil,
		Step = 1, Until = now + math.random() * idle.Gap[2], Seed = math.random() * 1000, Shake = 0,
	}
end


local function Follow(part: Moving, target: Vector3, dt: number)
	local decay = math.exp(-part.Speed * dt)
	local off = part.Angle - target
	local push = (part.Velocity + off * part.Speed) * dt
	part.Velocity = (part.Velocity - push * part.Speed) * decay
	part.Angle = target + (off + push) * decay
end

local function Turn(degrees: Vector3, mirror: number): CFrame
	return CFrame.fromOrientation(math.rad(degrees.X), math.rad(degrees.Y * mirror), math.rad(degrees.Z * mirror))
end


local function NextStep(state: State, now: number): Step?
	if now >= state.Until then
		if state.Act and state.Act[state.Step + 1] then
			state.Step += 1
			state.Until = now + state.Act[state.Step].Hold + 0.35
		elseif state.Act then
			state.Last, state.Act = state.Act, nil
			state.Until = now + state.Idle.Gap[1] + math.random() * (state.Idle.Gap[2] - state.Idle.Gap[1])
		else
			local acts = state.Idle.Acts
			local act = acts[math.random(#acts)]
			if act == state.Last then act = acts[math.random(#acts)] end
			state.Act, state.Step = act, 1
			state.Until = now + act[1].Hold * (0.85 + math.random() * 0.4) + 0.35
		end
	end
	return state.Act and state.Act[state.Step]
end



local function LookAtYou(state: State): Vector3?
	local character = (state.Gunman or Player).Character
	local yours = character and character:FindFirstChild("Head") :: BasePart?
	if not yours then return nil end
	local seen = state.Root.CFrame:PointToObjectSpace(yours.Position) - Vector3.new(0, 1.5, 0)
	if not (seen.Magnitude < if state.Gunman then GUN_RANGE + 2 else LOOK_RANGE) then return nil end
	local side = math.deg(math.atan2(-seen.X, -seen.Z))
	if math.abs(side) > LOOK_SIDE + 30 then return nil end
	local up = math.deg(math.atan2(seen.Y, math.sqrt(seen.X ^ 2 + seen.Z ^ 2)))
	return Vector3.new(math.clamp(up, -LOOK_UP, LOOK_UP), math.clamp(side, -LOOK_SIDE, LOOK_SIDE), 0)
end

local function Pose(state: State, now: number, dt: number)
	if state.Scared then state.Act, state.Until = nil, now + state.Idle.Gap[1] end
	local step = NextStep(state, now)
	local pose = step and step.Pose
	local base = state.Idle.Base
	local shake = step and step.Shake or (not step and (state.Idle.Walks or not state.Scared) and state.Idle.Shake) or nil
	state.Shake += dt * (step and step.Rate or state.Idle.Rate or 0) * 2 * math.pi
	local wave = math.sin(state.Shake)
	local t = now + state.Seed
	local breath = math.sin(t * 1.55)
	local look = LookAtYou(state)

	for name, part in state.Joints do
		local target = pose and pose[name] or base[name] or Vector3.zero
		if name == "Head" then

			target = look or target
			target += Vector3.new(math.noise(t * 0.35, 1) * 4, math.noise(t * 0.28, 2) * 7, 0)
		end
		Follow(part, target, dt)
	end
	local body = state.Joints.Body.Angle + Vector3.new(breath * 0.7, 0, math.noise(t * 0.2, 3) * 1.5)
	if shake and shake.Body then body += shake.Body * wave end
	local bodyTurn = Turn(body, 1)

	local gun = state.Gun
	local held: CFrame? = nil
	if gun then
		Follow(gun, pose and pose.Gun or Vector3.zero, dt)
		local chest = CFrame.new(0, 0.4, -0.6)
		held = chest * Turn(gun.Angle + Vector3.new(breath * 0.8, 0, 0), 1) * chest:Inverse()
	end

	for name, part in state.Joints do
		local angle = part.Angle
		if name == "RightArm" or name == "LeftArm" then angle += Vector3.new(0, 0, 0.8 + breath * 0.9) end
		if shake and shake[name] and name ~= "Body" then angle += shake[name] * wave end
		local turn: CFrame
		if name == "Body" then
			turn = if state.R6 then CFrame.new(HIPS) * bodyTurn * CFrame.new(-HIPS) else bodyTurn
		elseif state.R6 and (name == "RightLeg" or name == "LeftLeg") then
			turn = bodyTurn:Inverse() * Turn(angle, part.Mirror)
		elseif held and (name == "RightArm" or name == "LeftArm") then
			part.Joint.Transform = part.C0:Inverse() * held * part.C0
			continue
		elseif name == "Head" and look then
			turn = bodyTurn:Inverse() * Turn(angle, 1)
		else
			turn = Turn(angle, part.Mirror)
		end
		if name == "Body" and state.R6 then
			part.Joint.Transform = part.C0:Inverse() * turn * part.C0
		else
			local axes = part.C0.Rotation
			part.Joint.Transform = axes:Inverse() * turn.Rotation * axes
		end
	end
end


local function Built(part: Moving): CFrame
	return part.C0.Rotation * part.Joint.C1.Rotation:Inverse()
end

local function Till(model: Model): Instance?
	local interior = model.Parent and model.Parent:FindFirstChild("Interior")
	return interior and interior:FindFirstChild("Register", true)
end

local function Shape(state: State): NPCActs.Context
	local model, root = state.Model, state.Root.CFrame
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }

	local counter = workspace:Raycast(root * Vector3.new(0, 2.4, -1.3), Vector3.new(0, -5, 0), params)
	local till = Till(model)
	local sitting = Built(state.Joints.RightLeg).UpVector.Y < 0.7
	local top = if counter and not sitting then root:PointToObjectSpace(counter.Position).Y else -9
	local place = if till and till:IsA("BasePart") then root:PointToObjectSpace(till.Position) else nil
	local oneHand = model:GetAttribute("OneHand") == true
	return {
		Top = if top > 1.2 then -9 else top, Till = if place and place.Magnitude < 4 then place else nil,
		OneHand = oneHand, Turn = if oneHand then 180 elseif sitting then 4 else 12,
		Room = if state.Gun then -1.4 elseif oneHand then 0.75 else 0,
	}
end

local function Fore(gun: string?): number
	local weapon = gun and require(ReplicatedStorage:WaitForChild("SaveIds")).Tool(gun)
	local right, left = weapon and weapon:GetAttribute("RightHand"), weapon and weapon:GetAttribute("LeftHand")
	return if typeof(right) == "Vector3" and typeof(left) == "Vector3" then math.clamp(left.Z - right.Z, 0, 1.2) else 0
end



local function Frighten(state: State, on: boolean, cross: boolean?)
	local acting = state.Doing ~= nil and state.Doing.Name ~= "Rest"
	on = on or (not acting and state.Scared == true and not state.Gun and not state.Model:GetAttribute("OneHand"))
	SharpFace.Wear(state.Head, if cross then CROSS elseif on then AFRAID else nil)
end


local function PutAway(state: State, away: boolean)
	local own = state.Gun and state.Model:FindFirstChild("Gun")
	if not own or away == (state.Away == true) then return end
	state.Away = away
	for _, part in own:GetDescendants() do
		if part:IsA("BasePart") then part.LocalTransparencyModifier = if away then 1 else 0 end
	end
end

local function StopActing(state: State)
	Frighten(state, false)
	PutAway(state, false)
	if state.Doing then
		NPCProps.Clear(state.Doing.Props)
		TillDrawer.Set(state.Doing.Till, nil)
	end
	state.Doing = nil
end


local function Straighten(state: State)
	for name, part in state.Joints do
		part.Angle, part.Velocity = state.Idle.Base[name] or Vector3.zero, Vector3.zero
		part.Joint.Transform = CFrame.identity
	end
	state.Act, state.Until = nil, os.clock() + state.Idle.Gap[1]
end


local function Fall(state: State): boolean
	local model = state.Model
	local clock = workspace:GetServerTimeNow()
	local down = state.R6 and model:GetAttribute("Act") == "Down" and clock < (model:GetAttribute("ActUntil") or 0)
	if not down then
		if state.Fallen then
			NPCProps.Clear(state.Fallen)
			state.Fallen, state.Lies = nil, nil
			Straighten(state)
			Frighten(state, false)
		end
		return false
	end
	if not state.Fallen then
		StopActing(state)
		state.Fallen = {}
		Frighten(state, true)
	end

	local at, root = model:GetAttribute("ActAt") or 0, state.Root.CFrame
	if state.Lies == root and state.LiesAt == at then return true end
	local t = clock - at
	if t > ClerkFall.LENGTH then state.Lies, state.LiesAt = root, at end
	local frame = ClerkFall.Pose(math.clamp(t, 0, 9), Gunmen.Last(model))
	local joints = state.Joints
	for name, at in { RightArm = frame.Right, LeftArm = frame.Left } do
		local joint = joints[name].Joint
		joint.Transform = joint.C0:Inverse() * at * joint.C1
	end
	for name, turn in { Body = frame.Body, Head = frame.Head, RightLeg = frame.RightLeg, LeftLeg = frame.LeftLeg } do
		local part = joints[name]
		local axes = part.C0.Rotation
		part.Joint.Transform = if name == "Body" then part.C0:Inverse() * turn * part.C0 else axes:Inverse() * turn * axes
	end
	NPCProps.Show(state.Fallen :: NPCProps.Props, state.Root.CFrame, model:GetAttribute("ActGun"), { Gun = frame.Gun } :: any)
	return true
end


local function Act(state: State, now: number, dt: number): boolean
	local model = state.Model
	local doing = state.Doing
	local clock = workspace:GetServerTimeNow()
	local at = model:GetAttribute("ActAt")
	if at ~= state.ActAt then
		state.ActAt = at
		local name = model:GetAttribute("Act")
		local act = if state.R6 and typeof(name) == "string" then NPCActs.Acts[name] else nil
		if act and typeof(at) == "number" and clock < (model:GetAttribute("ActUntil") or 0) then
			if not doing then
				local joints = state.Joints
				local function Arm(part: Moving): Vector3 return part.Angle end
				doing = {
					Name = name, Began = now, Context = Shape(state), Props = {}, Till = Till(model),
					Player = NPCActs.New({ Right = Arm(joints.RightArm), Left = Arm(joints.LeftArm), Body = joints.Body.Angle, Head = joints.Head.Angle }, {
						Right = Built(joints.RightArm), Left = Built(joints.LeftArm), RightLeg = Built(joints.RightLeg), LeftLeg = Built(joints.LeftLeg),
					}, state.Seed),
				}
				state.Doing = doing
			end

			local late = clock - at
			doing.Name, doing.Began = name, now - (if late < 1 then 0 else late)
			doing.Gun = model:GetAttribute("ActGun")
			doing.Context.Fore = Fore(doing.Gun)
			Frighten(state, NPCActs.Acts[name].Fear >= AFRAID_FROM, NPCActs.Acts[name].Cross)
		end
	end
	if not doing then return false end

	local t = now - doing.Began
	local length = NPCActs.Acts[doing.Name].Length
	if doing.Name ~= "Rest" and ((length and t >= length) or clock >= (model:GetAttribute("ActUntil") or 0)) then
		doing.Name, doing.Began, t = "Rest", now, 0
		Frighten(state, false)
	elseif doing.Name == "Rest" and t >= (length or 0) then
		local finish = NPCActs.Finish(doing.Player)
		for name, angle in { RightArm = finish.Right, LeftArm = finish.Left, Body = finish.Body, Head = finish.Head } do
			state.Joints[name].Angle, state.Joints[name].Velocity = angle, Vector3.zero
		end
		state.Act, state.Until = nil, now + state.Idle.Gap[1]
		StopActing(state)
		return false
	end

	local who = Players:GetPlayerByUserId(model:GetAttribute("ActWho") or 0)
	local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	doing.Context.Hand = nil
	if who and root and root:IsA("BasePart") then
		local seen = state.Root.CFrame:PointToObjectSpace(root.Position)
		if seen.Magnitude < 2000 then doing.Context.Target = seen end

		local character = who.Character :: Model
		BagToss.Now(character, doing.Name, t)
		local arm = character:FindFirstChild("Left Arm")
		if arm and arm:IsA("BasePart") and seen.Magnitude < 60 then
			local hand = arm.CFrame * Vector3.new(0, -arm.Size.Y / 2, 0)
			if (hand - root.Position).Magnitude < 8 then
				doing.Context.Hand = state.Root.CFrame:ToObjectSpace(CFrame.new(hand) * root.CFrame.Rotation)
			end
		end
	end
	local frame = NPCActs.Step(doing.Player, doing.Name, t, dt, doing.Context)
	for name, turn in { Body = frame.Body, Head = frame.Head, RightArm = frame.Right, LeftArm = frame.Left, RightLeg = frame.RightLeg, LeftLeg = frame.LeftLeg } do
		local part = state.Joints[name]
		local axes = part.C0.Rotation
		part.Joint.Transform = if name == "Body" then part.C0:Inverse() * turn * part.C0 else axes:Inverse() * turn * axes
	end
	NPCProps.Show(doing.Props, state.Root.CFrame, doing.Gun, frame)
	TillDrawer.Set(doing.Till, NPCActs.Drawer(doing.Name, t))
	PutAway(state, frame.Gun ~= nil)
	return true
end


local function Shot(model: Model?, gun: string, from: Vector3, hit: Vector3)
	local state = model and states[model]
	local doing = state and state.Doing
	local tool = doing and doing.Props.Gun
	if doing and tool and tool.Parent then
		NPCActs.Kick(doing.Player)
		GunFX.Shot(tool, { hit }, {})
		GunSounds.PlayShot(tool, true)
	else
		GunFX.Seen(nil, { hit }, {}, from, nil, false)
		GunSounds.PlayFar(gun, from, 1)
	end
end
task.spawn(function()
	ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("NPCShot").OnClientEvent:Connect(Shot)
end)


local function Scare(state: State, armed: { [Player]: Vector3 })
	local nearest = GUN_RANGE
	state.Gunman = nil
	for player, at in armed do
		local away = (at - state.Root.Position).Magnitude
		if away < nearest then nearest, state.Gunman = away, player end
	end
	local at = state.Model:GetAttribute("ActAt")
	state.Scared = state.Gunman ~= nil or (typeof(at) == "number" and workspace:GetServerTimeNow() - at < SHAKEN_FOR)
	if not state.Doing and not state.Fighting and not state.Fallen then Frighten(state, false) end
end


local near: { Model } = {}
task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera.CFrame.Position
		table.clear(near)
		for _, model in CollectionService:GetTagged("Idler") do
			local root = model:FindFirstChild("HumanoidRootPart")
			local range = if (model:GetAttribute("ActUntil") or 0) > workspace:GetServerTimeNow() then ACT_RANGE else RANGE
			if root and model:IsDescendantOf(workspace) and (root.Position - camera).Magnitude < range then
				table.insert(near, model)
			end
		end
		local armed: { [Player]: Vector3 } = {}
		for _, player in Players:GetPlayers() do
			local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
			if tool and tool:HasTag("Gun") then armed[player] = (player.Character :: Model):GetPivot().Position end
		end
		for model, state in states do
			if not model:IsDescendantOf(workspace) or not state.Joints.Head.Joint.Parent or ((state.Doing or state.Scared or state.Fallen) and not table.find(near, model)) then
				state.Scared = false
				StopActing(state)
				if state.Fallen then NPCProps.Clear(state.Fallen) end
				states[model] = nil
			else
				Scare(state, armed)
			end
		end
		task.wait(0.5)
	end
end)

RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera.CFrame
	local now = os.clock()
	for _, model in near do
		local state = states[model]
		if Gunmen.Has(model) then
			if state and not state.Fighting then
				StopActing(state)
				state.Fighting = true
				Frighten(state, false, true)
			end
			continue
		elseif state and state.Fighting then
			state.Fighting = nil
			Straighten(state)
			Frighten(state, false)
		end
		if not state then
			state = Start(model)
			if not state then continue end
			states[model] = state
		end

		local idle = IDLES[if model:GetAttribute("Filming") then "Filming" else model:GetAttribute("Idle")]
		if idle and idle ~= state.Idle then
			for name, by in state.Idle.Walks and state.Idle.Shake or {} do state.Joints[name].Angle += by * math.sin(state.Shake) end
			state.Idle, state.Act, state.Until, state.Shake = idle, nil, now + idle.Gap[1], 0
		end
		if not Fall(state) and not Act(state, now, dt) and camera.LookVector:Dot(state.Root.Position - camera.Position) > -4 then
			Pose(state, now, dt)
		end
		HitReactions.Again(model)
	end
end)
