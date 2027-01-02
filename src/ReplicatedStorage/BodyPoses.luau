



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local IdleActs = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IdleActs"))

local BodyPoses = {}

local V = Vector3.new


type Pose = { [string]: Vector3 }
local STAND: Pose = { Body = V(1, 5, 1.6), RightArm = V(7, 4, 5), LeftArm = V(2, 4, 6), RightLeg = V(5, 0, 5), LeftLeg = V(-3, 0, 4) }
local BUSY = { "Downed", "Crouching", "Carrying", "CarriedBy", "HandsUp", "Bandaging", "Drinking", "Eating", "HackAt", "CardAt", "Busy", "OnFire", "OnBike", "Skydive", "Skydiving", "SharkAt", "GymKind", "Stomping",
	"MeleeBlocking", "MeleeCharging" }
local STOP = 0.15
local HIT_FOR, FOUGHT_FOR = 4, 6
local PARTS = { "Body", "RightArm", "LeftArm", "RightLeg", "LeftLeg" }
local JOINT = { RightArm = "Right Shoulder", LeftArm = "Left Shoulder", RightLeg = "Right Hip", LeftLeg = "Left Hip" }
local ACTION = Enum.AnimationPriority.Action.Value

local LAND_TIME = 0.42
local HARD_FALL = 70

local bodies = {}

local function Turn(degrees: Vector3, mirror: number): CFrame
	return CFrame.fromOrientation(math.rad(degrees.X), math.rad(degrees.Y * mirror), math.rad(degrees.Z * mirror))
end

local function Limb(joint: Motor6D, turn: CFrame): CFrame
	local axes = joint.C0.Rotation
	return axes:Inverse() * turn.Rotation * axes
end
local function Ease(from: number, to: number, speed: number, dt: number): number
	return to + (from - to) * math.exp(-speed * dt)
end


local function Doing(state, character: Model): boolean
	if state.Changed then
		state.Changed, state.Doing = false, false
		for _, name in BUSY do
			if character:GetAttribute(name) then state.Doing = true break end
		end
	end
	return state.Doing
end
local function OnGround(character: Model, humanoid: Humanoid): boolean
	return humanoid.FloorMaterial ~= Enum.Material.Air or character:GetAttribute("OnGround") == true
end

local function Emoting(state, humanoid: Humanoid, now: number): boolean
	if now >= state.EmoteCheck then
		state.EmoteCheck = now + 0.2
		state.Emote = false
		local animator = humanoid:FindFirstChildOfClass("Animator")
		for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
			if track.Priority.Value >= ACTION and track.Priority ~= Enum.AnimationPriority.Core then state.Emote = true break end
		end
	end
	return state.Emote
end


local function Watch(character: Model): boolean
	for _, accessory in character:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and handle:GetAttribute("Worn") == "Watch" then return true end
	end
	return false
end


local PHONE = CFrame.new(-0.06, -1.27, -0.22) * CFrame.Angles(math.rad(-38), 0, 0)
local function MakePhone(arm: BasePart, scale: number): BasePart
	local phone = Instance.new("Part")
	phone.Name, phone.Size, phone.Color, phone.Material = "IdlePhone", V(0.44, 0.86, 0.06) * scale, Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic
	phone.CanCollide, phone.CanQuery, phone.CanTouch, phone.Massless, phone.CastShadow = false, false, false, true, false
	local screen = Instance.new("SurfaceGui")
	screen.Face, screen.LightInfluence, screen.Brightness = Enum.NormalId.Back, 0, 1.5
	screen.SizingMode, screen.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	local glass = Instance.new("Frame")
	glass.AnchorPoint, glass.Position, glass.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.95)
	glass.BorderSizePixel, glass.BackgroundColor3, glass.Parent = 0, Color3.fromRGB(120, 140, 175), screen
	screen.Parent = phone
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = arm, phone, PHONE.Rotation + PHONE.Position * scale
	weld.Parent = phone
	phone.Parent = workspace:FindFirstChild("Temp") or workspace
	return phone
end
local function PutPhoneAway(state)
	if state.Phone then state.Phone:Destroy() end
	state.Phone = nil
end


local function ArmAt(joint: Motor6D, spec: any, side: number, add: Vector3, reach: Vector3, sizes: any): CFrame
	if typeof(spec) == "Vector3" then
		local at = joint.C0.Position
		return CFrame.new(at) * Turn(spec + add, side) * CFrame.new(-at) * joint.C0 * joint.C1:Inverse()
	end

	local hand = spec.Hand + reach
	hand = V(hand.X * sizes.X, hand.Y * sizes.Y, hand.Z * sizes.Y - (sizes.Thick - sizes.Y) / 2)
	local shoulder = V(side * (sizes.X + sizes.Thick / 2), 0.5 * sizes.Y, 0)
	local way = (hand - shoulder).Unit
	return CFrame.new(hand - way * sizes.Y) * CFrame.fromRotationBetweenVectors(-Vector3.yAxis, way)
end

local MIRROR = { RightArm = "LeftArm", LeftArm = "RightArm", RightLeg = "LeftLeg", LeftLeg = "RightLeg", RightHand = "LeftHand", LeftHand = "RightHand" }

local function PartOf(pose: any, name: string, flip: boolean): any
	if not flip then return pose and pose[name] end
	local value = pose and pose[MIRROR[name] or name]
	if value == nil then return nil end
	if typeof(value) ~= "Vector3" then return { Hand = V(-value.Hand.X, value.Hand.Y, value.Hand.Z) } end
	return if MIRROR[name] then value else V(value.X, -value.Y, -value.Z)
end


local function Idle(state, joints, amount: number, now: number, sizes)
	local act, t = state.Act, state.ActTime
	local from, to, u = nil, nil, 0
	if act then from, to, u = IdleActs.Between(act, t) end
	from, to = from and from.Pose, to and to.Pose
	local flip = act ~= nil and act.Either == true and state.Going.Flip
	local wave = if act then IdleActs.Wave(act, t) else 0
	local clock = now + state.Seed
	local breath = math.sin(clock * 1.7)
	local keep = state.Keep
	local function Mix(name: string): Vector3
		return STAND[name]:Lerp((PartOf(from, name, flip) or STAND[name]):Lerp(PartOf(to, name, flip) or STAND[name], u), keep)
	end
	local scale = sizes.Y
	local hips = V(0, -scale, 0)
	local turn = Turn(Mix("Body") + V(breath * 0.9, math.noise(clock * 0.22, 1) * 3, math.noise(clock * 0.17, 2) * 1.6), 1)
	local root = joints.Root
	root.Transform = root.Transform:Lerp(root.C0:Inverse() * CFrame.new(hips) * turn * CFrame.new(-hips) * root.C0, amount)
	for name, joint in joints.Limbs do
		local side = if name == "LeftArm" or name == "LeftLeg" then -1 else 1
		if name == "RightLeg" or name == "LeftLeg" then
			joint.Transform = joint.Transform:Lerp(Limb(joint, turn:Inverse() * Turn(Mix(name), side)), amount)
			continue
		end
		local sway = V(0, 0, 0.8 + breath * 1.3)
		local shake = act and act.Shake and (act.Shake[if side == 1 then "RightHand" else "LeftHand"] or Vector3.zero) * wave or Vector3.zero
		shake += V(0, breath * 0.012, 0)
		local a = ArmAt(joint, PartOf(from, name, flip) or STAND[name], side, sway, shake, sizes)
		local b = ArmAt(joint, PartOf(to, name, flip) or STAND[name], side, sway, shake, sizes)
		local arm = a:Lerp(b, u)
		if keep < 1 then arm = ArmAt(joint, STAND[name], side, sway, Vector3.zero, sizes):Lerp(arm, keep) end
		joint.Transform = joint.Transform:Lerp(joint.C0:Inverse() * arm * joint.C1, amount)
	end
	if act and joints.Neck then
		local head = (PartOf(from, "Head", flip) or Vector3.zero):Lerp(PartOf(to, "Head", flip) or Vector3.zero, u)
		IdleActs.Look(joints.Neck, head, IdleActs.Number(from, to, u, "Watch"), amount * keep)
	end


	local out, arm = act and act.Phone, sizes.Arm
	if out and t >= out[1] and t < out[2] and amount * keep > 0.5 and arm and arm.Transparency < 0.5 and arm.LocalTransparencyModifier < 0.5 then
		if not state.Phone then state.Phone = MakePhone(arm, scale) end
	else
		PutPhoneAway(state)
	end
end


local function Leg(joint: Motor6D, side: number, raise: number, forward: number, angle: number, scale: number, amount: number)
	local part = CFrame.new(side * 0.5 * scale, (raise - 1) * scale, -forward * scale) * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(0, -scale, 0)
	joint.Transform = joint.Transform:Lerp(joint.C0:Inverse() * part * joint.C1, amount)
end

local function Air(state, joints, amount: number, scale: number, holding: boolean)
	local rise = math.clamp(state.Fall / -28, 0, 1)
	local fall = math.clamp(state.Fall / 34, 0, 1)
	local tuck = 1 - math.max(rise, fall)
	local run = math.clamp(state.Speed / 16, 0, 1)
	local lead = state.Lead
	local body = V(-9 * rise * (0.4 + 0.6 * run) - 7 * tuck + 5 * fall, 0, 0)
	local hips = V(0, -scale, 0)
	local root = joints.Root
	root.Transform = root.Transform:Lerp(root.C0:Inverse() * CFrame.new(hips) * Turn(body, 1) * CFrame.new(-hips) * root.C0, amount)
	local limbs = joints.Limbs
	for name, side in { RightLeg = 1, LeftLeg = -1 } do
		if not limbs[name] then continue end
		if side == lead then
			Leg(limbs[name], side, 0.42 * rise + 0.62 * tuck + 0.16 * fall, 0.3 * rise + 0.34 * tuck, (26 + 24 * run) * rise + 38 * tuck + 16 * fall, scale, amount)
		else
			Leg(limbs[name], side, 0.05 * rise + 0.36 * tuck + 0.06 * fall, 0, -(16 + 22 * run) * rise - 8 * tuck - 10 * fall, scale, amount)
		end
	end
	if holding then return end
	for name, side in { RightArm = 1, LeftArm = -1 } do
		if not limbs[name] then continue end

		local swing = if side == lead then -30 * (0.5 + 0.5 * run) else 62
		local angle = V(swing * rise + 24 * tuck + 14 * fall, 10 * rise, 10 * rise + 20 * tuck + 44 * fall + state.Flail * 60)
		if state.Flail > 0.01 then angle += V(math.sin(os.clock() * 13 + side) * 40 * state.Flail, 0, 0) end
		limbs[name].Transform = limbs[name].Transform:Lerp(Limb(limbs[name], Turn(angle, side)), amount)
	end
end


local function Give(t: number): number
	if t >= LAND_TIME then return 0 end
	local down = 0.09
	if t < down then return math.sin(t / down * math.pi / 2) end
	local back = (t - down) / (LAND_TIME - down)
	return (1 - back) ^ 2 * (1 + 2 * back) * (1 - back * 0.15)
end

local function Land(state, joints, scale: number, holding: boolean, now: number)
	local give = Give(now - state.Landed) * state.Hit
	if give < 0.005 then return end
	local root = joints.Root

	root.Transform = CFrame.new(0, 0, -0.62 * scale * give) * CFrame.Angles(math.rad(20) * give, 0, 0) * root.Transform
	local still = 1 - math.clamp(state.Speed / 14, 0, 1) * 0.6
	for name, side in { RightLeg = 1, LeftLeg = -1 } do
		if joints.Limbs[name] then
			local ahead = side == state.Lead
			Leg(joints.Limbs[name], side, 0.6 * give, if ahead then 0.3 * give else 0, 20 * give + (if ahead then 22 else -14) * give, scale, math.min(give * 1.6, 1) * still)
		end
	end
	if holding then return end
	for name, side in { RightArm = 1, LeftArm = -1 } do
		local joint = joints.Limbs[name]
		if joint then joint.Transform = joint.Transform:Lerp(Limb(joint, Turn(V(30, 4, 26), side)), give * 0.8) end
	end
end


function BodyPoses.Pose(character: Model, dt: number, player: Player?, watched: boolean?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = character:FindFirstChild("Torso") :: BasePart?
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if not (humanoid and root and torso and rootJoint) then return end
	local now = os.clock()
	local state = bodies[character]
	if not state then
		state = {
			Idle = 0, Air = 0, Fall = 0, Speed = 0, Flail = 0, Lead = 1, InAir = false, AirSince = 0, Landed = -10, Hit = 0,
			Still = now, Quiet = workspace:GetServerTimeNow(), Going = IdleActs.New(), ActTime = 0, Keep = 1, SeenAt = now, Health = humanoid.Health,
			Changed = true, Doing = false, Limbs = {}, Joints = {}, Sizes = {},
			Who = if player then player.UserId else math.random(1, 9999), Seed = math.random() * 1000, EmoteCheck = 0, Emote = false,
		}
		bodies[character] = state
		state.Heard = character.AttributeChanged:Connect(function() state.Changed = true end)
		state.Pick = function()
			return IdleActs.EmptyFor(Watch(character), (tonumber(workspace:GetAttribute("Snowing")) or 0) > 0, character:GetAttribute("HeavyArmour") == true)
		end
	end
	local v = root.AssemblyLinearVelocity
	local speed = V(v.X, 0, v.Z).Magnitude
	if speed ~= speed then return end
	local busy = humanoid.Health <= 0 or humanoid.SeatPart ~= nil or humanoid.PlatformStand or Doing(state, character)
	local tool = character:FindFirstChildOfClass("Tool")
	local grounded = OnGround(character, humanoid)
	local inAir = not busy and not grounded and math.abs(v.Y) > 1.5
		and humanoid:GetState() ~= Enum.HumanoidStateType.Climbing and humanoid:GetState() ~= Enum.HumanoidStateType.Swimming
	if inAir and not state.InAir then
		state.InAir, state.AirSince, state.Lead = true, now, -state.Lead
		state.Fall = -v.Y
	elseif state.InAir and (busy or grounded) then
		state.InAir = false
		if not busy and now - state.AirSince > 0.18 then
			state.Landed, state.Hit = now, math.clamp(0.25 + (state.Fall - 20) / HARD_FALL, 0.2, 1)
		end
	end
	if state.InAir then state.Fall = Ease(state.Fall, -v.Y, 22, dt) end
	state.Speed = Ease(state.Speed, speed, 10, dt)
	state.Flail = Ease(state.Flail, if state.InAir and state.Fall > 75 then 1 else 0, 5, dt)

	state.Air = Ease(state.Air, if state.InAir and now - state.AirSince > (if v.Y > 12 then 0 else 0.1) then 1 else 0, if state.InAir then 20 else 16, dt)

	if speed > 0.6 or state.InAir or busy or tool then state.Still = now end
	local emoting = Emoting(state, humanoid, now)
	local wants = now - state.Still > 0.15 and not emoting
	state.Idle = Ease(state.Idle, if wants then 1 else 0, if wants then 5 else 12, dt)

	local clock = workspace:GetServerTimeNow()
	if humanoid.Health < state.Health - 0.5 then state.HurtAt = clock end
	state.Health = humanoid.Health
	local trouble = math.max((state.HurtAt or -math.huge) + HIT_FOR, (character:GetAttribute("UnderFireAt") or -math.huge) + HIT_FOR,
		(character:GetAttribute("MeleeSwingAt") or -math.huge) + FOUGHT_FOR)
	state.Calm = not (busy or state.InAir or emoting or watched or clock < trouble or (player ~= nil and (player:GetAttribute("InMenu") or player:GetAttribute("InCreator"))))
	if not wants or not state.Calm then state.Quiet = clock end
	local act, at = IdleActs.Step(state.Going, state.Who, clock, state.Quiet, IdleActs.WAIT, state.Pick)
	if act then
		state.Act, state.ActTime, state.Keep = act, at, 1
	elseif state.Act then
		state.Keep -= dt / STOP
		if state.Keep <= 0 or state.Idle < 0.02 then state.Act = nil end
	end

	local landing = now - state.Landed < LAND_TIME and not busy
	state.SeenAt = now
	if state.Idle < 0.01 then PutPhoneAway(state) end
	if state.Idle < 0.01 and state.Air < 0.01 and not landing then return end
	local joints, sizes = state.Joints, state.Sizes
	for name, joint in JOINT do state.Limbs[name] = torso:FindFirstChild(joint) end
	joints.Root, joints.Limbs, joints.Neck = rootJoint, state.Limbs, torso:FindFirstChild("Neck")
	local scale = torso.Size.Y / 2
	if state.Idle >= 0.01 then
		local arm = character:FindFirstChild("Right Arm") :: BasePart?
		sizes.X, sizes.Y, sizes.Thick, sizes.Arm = torso.Size.X / 2, scale, if arm then arm.Size.X else scale, arm
		Idle(state, joints, state.Idle, now, sizes)
	end
	if state.Air >= 0.01 then Air(state, joints, state.Air, scale, tool ~= nil) end
	if landing then Land(state, joints, scale, tool ~= nil, now) end
end



function BodyPoses.Calm(character: Model): boolean
	local state = bodies[character]
	return state ~= nil and state.Calm == true and os.clock() - state.SeenAt < 0.5
end

function BodyPoses.Cleanup()
	local now = os.clock()
	for character, state in bodies do
		if state.Phone and now - state.SeenAt > 0.5 then PutPhoneAway(state) end
		if not character.Parent then
			PutPhoneAway(state)
			state.Heard:Disconnect()
			bodies[character] = nil
		end
	end
end

return BodyPoses
