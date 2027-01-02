--!strict





local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Base = require(script.Parent:WaitForChild("Base"))
local TankDrive = require(script.Parent.Parent:WaitForChild("TankDrive"))
local ToySums = require(script.Parent.Parent:WaitForChild("ToySums"))
local Blast, Kit = Base.Blast, Base.Kit

local Tank = {}
local V, rgb = Vector3.new, Color3.fromRGB
local TANK, MG = ToySums.TANK, TankDrive.MG
local LATE, LATEST = 0.13, 0.6
local SPARE = 0.08
local CHIPS = 3
local known: { [Model]: any } = {}
local really: { [BasePart]: { Clear: number, Shadow: boolean } } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any

local folder = Instance.new("Folder")
folder.Name = "ToyTanksDrawn"
folder.Parent = workspace

local function Weld(part: Instance?): (any, CFrame?)
	local weld = part and part:FindFirstChildOfClass("Weld")
	return weld, if weld then weld.C0 else nil
end


local function Copy(model: Model): (Model, BasePart)

	for part, was in really do
		if part:IsDescendantOf(model) then part.Transparency, part.CastShadow = was.Clear, was.Shadow end
	end
	local shown = model:Clone()
	local seat = shown:FindFirstChild("Seat")
	if seat then seat:Destroy() end
	local hull = shown:FindFirstChild("Hull") :: BasePart
	for _, part in shown:GetDescendants() do
		if part:IsA("BasePart") then part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = part == hull, false, false, false end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			really[part] = { Clear = part.Transparency, Shadow = part.CastShadow }
			part.Transparency, part.CastShadow = 1, false
		end
	end
	shown.Parent = folder
	return shown, hull
end


local function Hide(one: any, body: Model?)
	if one.Body ~= body then
		for _, part in one.Hidden do part.LocalTransparencyModifier = 0 end
		one.Body, one.Hidden, one.Looked = body, {}, 0
	end
	if not body then return end
	if os.clock() - one.Looked > 0.5 then
		one.Looked = os.clock()
		for _, part in one.Hidden do
			if not part:IsDescendantOf(body) then part.LocalTransparencyModifier = 0 end
		end
		table.clear(one.Hidden)
		for _, part in body:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then table.insert(one.Hidden, part) end
		end
	end
	for _, part in one.Hidden do
		if part.LocalTransparencyModifier ~= 1 then part.LocalTransparencyModifier = 1 end
	end
end




local function Stand(shown: Model): any
	local gun = Kit.Make("Model", { Name = "M240" }, shown)
	gun:SetAttribute("Category", "Automatic")
	gun:SetAttribute("Hold", "Rifle")
	gun:SetAttribute("CaseScale", 1.4)
	for _, name in { "Handle", "Muzzle", "Casing", "CasingEject" } do
		local part = Kit.Part(name, Vector3.one * 0.1, gun)
		part.Transparency = 1
	end
	return gun
end

local rays = RaycastParams.new()
rays.FilterType, rays.CollisionGroup = Enum.RaycastFilterType.Exclude, "Bullet"
local function Round(one: any, model: Model)
	local GunFX = require(ReplicatedStorage:WaitForChild("GunFX")) :: any
	local GunSounds = require(ReplicatedStorage:WaitForChild("GunSounds")) :: any
	local aim: CFrame = one.Aim
	local way = (aim * CFrame.Angles((math.random() * 2 - 1) * MG.Strays, (math.random() * 2 - 1) * MG.Strays, 0)).LookVector
	rays.FilterDescendantsInstances = { model, one.Shown, one.Body or model }
	local ends, solid = aim.Position + way * MG.Range, false
	for _ = 1, 6 do
		local hit = workspace:Raycast(aim.Position, way * MG.Range, rays)
		if not hit then break end
		if not GunFX.BulletPasses(hit.Instance) then
			ends, solid = hit.Position, true
			break
		end
		rays:AddToFilter(hit.Instance)
	end
	one.Rounds += 1
	one.Jolt = 1
	if solid and one.Rounds % CHIPS == 0 then (require(ReplicatedStorage.Client.Wreckage) :: any).Bang(ends, "Round") end
	GunFX.Shot(one.Gun, { ends })
	GunSounds.PlayShot(one.Gun, true)
end


local function Fires(one: any, model: Model, dt: number)
	local on: boolean = if one.Mine then one.Mine.Burst else model:GetAttribute("Burst") == true
	one.Owed = math.min(one.Owed + dt, if on then MG.Every * 2 else MG.Every)
	if on and not one.Gun then one.Gun = Stand(one.Shown) end
	local gun = one.Gun
	if gun and (on or one.Jolt > 0 or os.clock() - one.Shot < 4) then
		local aim: CFrame = one.Aim
		gun.Handle.CFrame = CFrame.fromMatrix(aim.Position, -aim.UpVector, -aim.RightVector, aim.LookVector)
		gun.Muzzle.CFrame = aim * CFrame.new(0, 0, -MG.Long)
		gun.Casing.CFrame, gun.CasingEject.CFrame = aim, aim
	end
	while on and one.Owed >= MG.Every do
		one.Owed -= MG.Every
		one.Shot = os.clock()
		Round(one, model)
	end
end



local function Pose(one: any, pose: TankDrive.Pose, dt: number)
	local speed = pose.Speed

	one.Lean += (math.clamp((speed - one.Was) * 0.012, -0.05, 0.05) - one.Lean) * TankDrive.Share(5, dt)
	one.Was += (speed - one.Was) * TankDrive.Share(3, dt)
	one.Kick = math.max(one.Kick - dt * 1.5, 0)
	one.Jolt = math.max(one.Jolt - dt * 14, 0)
	local kick = one.Kick ^ 2

	local rock = kick * 0.055 * math.cos((1 - one.Kick) * 9)
	local hum = math.noise(os.clock() * 7) * 0.02 * math.min(math.abs(speed) / 12, 1)
	local frame = pose.At * CFrame.new(0, hum, 0) * CFrame.Angles(one.Lean + rock * math.cos(pose.Yaw), 0, -rock * math.sin(pose.Yaw))
		* CFrame.new(math.sin(pose.Yaw) * kick * 0.6, 0, math.cos(pose.Yaw) * kick * 0.6)
	one.Hull.CFrame = frame * CFrame.new(0, TANK.Tall / 2, 0)
	if one.Turret then one.Turret.C0 = one.TurretRest * CFrame.Angles(0, pose.Yaw, 0) end
	if one.Barrel then one.Barrel.C0 = one.BarrelRest * CFrame.Angles(pose.Pitch, 0, 0) * CFrame.new(0, 0, 2.6 * kick) end
	if one.Mount then one.Mount.C0 = one.MountRest * CFrame.Angles(0, pose.MgYaw - pose.Yaw, 0) end
	if one.Cradle then one.Cradle.C0 = one.CradleRest * CFrame.Angles(pose.MgPitch, 0, 0) * CFrame.new(0, 0, 0.12 * one.Jolt) end
	one.Aim = TankDrive.Pivot(frame, pose.Yaw, true) * CFrame.Angles(0, pose.MgYaw, 0) * CFrame.Angles(pose.MgPitch, 0, 0)
	one.Rolled += speed * dt
	for _, wheel in one.Wheels do wheel.Weld.C0 = wheel.Rest * CFrame.Angles(-one.Rolled / wheel.Round, 0, 0) end
	one.Turned += (math.abs(TankDrive.Wrap(pose.Yaw - one.Yaw)) / math.max(dt, 1 / 240) - one.Turned) * TankDrive.Share(12, dt)
	one.Yaw, one.Speed = pose.Yaw, speed
end


export type Mine = { Burst: boolean }
function Tank.Drive(model: Model, pose: TankDrive.Pose, mine: Mine, dt: number)
	local one = known[model]
	if not one then return end
	one.Mine, one.MineAt = mine, os.clock()
	Pose(one, pose, dt)
end

local function Said(model: Model, at: CFrame): TankDrive.Pose
	local function Number(name: string): number return model:GetAttribute(name) :: number? or 0 end
	return { T = Number("When"), At = at, Yaw = Number("Yaw"), Pitch = Number("Pitch"), MgYaw = Number("MgYaw"), MgPitch = Number("MgPitch"), Speed = Number("Speed") }
end

function Tank.Add(model: Model)
	if known[model] then return end
	local first = model:WaitForChild("Hull", 10)
	local seat = model:WaitForChild("Seat", 10) :: VehicleSeat?
	if not (first and first:IsA("BasePart")) or not seat or model:GetAttribute("At") == nil or known[model] then return end
	local low = Base.Low()
	local shown, hull = Copy(model)
	local one: any = { Shown = shown, Hull = hull, Heard = { Said(model, model:GetAttribute("At") :: CFrame) }, Yaw = 0, Turned = 0, Speed = 0, Rolled = 0, Kick = 0, Fired = model:GetAttribute("FiredAt"), Lean = 0, Was = 0,
		Hidden = {}, Looked = 0, Owed = 0, Rounds = 0, Jolt = 0, Shot = 0, Wants = LATE, Late = LATE, MineAt = -math.huge, Aim = CFrame.identity, Wheels = {} }
	known[model] = one
	one.Turret, one.TurretRest = Weld(shown:FindFirstChild("Turret"))
	one.Barrel, one.BarrelRest = Weld(shown:FindFirstChild("Gun"))
	one.Mount, one.MountRest = Weld(shown:FindFirstChild("Mount"))
	one.Cradle, one.CradleRest = Weld(shown:FindFirstChild("Cradle"))
	for _, part in shown:GetChildren() do
		if part.Name == "Wheel" then
			local weld, rest = Weld(part)
			if weld then table.insert(one.Wheels, { Weld = weld, Rest = rest, Round = (part :: BasePart).Size.Y / 2 }) end
		end
	end

	model:GetAttributeChangedSignal("When"):Connect(function()
		local at = model:GetAttribute("At")
		if typeof(at) ~= "CFrame" then return end
		local pose = Said(model, at)
		one.Wants = math.clamp(Base.Now() - pose.T + SPARE, one.Wants - 0.002, LATEST)
		table.insert(one.Heard, pose)
		if #one.Heard > 12 then table.remove(one.Heard, 1) end
	end)
	local function At(x: number, y: number, z: number): Attachment
		return Kit.Make("Attachment", { Position = V(x, y - TANK.Tall / 2, z) }, hull)
	end
	local dusts, marks = {}, {}
	for side = -1, 1, 2 do
		local x = side * (TANK.Wide / 2 - 1.2)
		local dust = Blast.Puffs("Dust", { Rate = 0, Color = ColorSequence.new(rgb(172, 160, 144)), Size = Kit.Fades(0, 1.4, 1, 9), Transparency = Kit.Fades(0, 0.6, 0.2, 0.55, 1, 1), Lifetime = NumberRange.new(0.8, 2),
			Speed = NumberRange.new(2, 8), SpreadAngle = Vector2.new(40, 40), Acceleration = V(0.6, 2.4, 0.4), Drag = 1.2, Enabled = true, LightInfluence = 1 })
		dust.Parent = At(x, 0.6, TANK.Long / 2 - 2)
		table.insert(dusts, dust)

		local a, b = At(x - 1.1, 0.16, TANK.Long / 2 - 3), At(x + 1.1, 0.16, TANK.Long / 2 - 3)
		table.insert(marks, Kit.Make("Trail", { Attachment0 = a, Attachment1 = b, FaceCamera = false, Lifetime = if low then 5 else 14, MinLength = 1.5, LightInfluence = 1, Color = ColorSequence.new(rgb(26, 24, 22)),
			Transparency = Kit.Fades(0, 0.45, 0.7, 0.6, 1, 1) }, hull))
	end
	local pipe = Blast.Puffs("Exhaust", { Rate = if low then 4 else 9, Color = ColorSequence.new(rgb(38, 36, 35), rgb(84, 82, 80)), Size = Kit.Fades(0, 0.6, 1, 4), Transparency = Kit.Fades(0, 0.5, 1, 1), Lifetime = NumberRange.new(0.7, 1.4),
		Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(12, 12), Acceleration = V(1, 3, 1), Enabled = true })
	pipe.Parent = At(-TANK.Wide / 4, TANK.Tall * 0.62, TANK.Long / 2)
	local idle = Base.Say(8213083943, hull, { Loud = 0.7, Heard = 260, Near = 22, Loop = true })
	local drive = Base.Say(8213082259, hull, { Loud = 0, Heard = 420, Near = 28, Loop = true })
	local tracks = Base.Say(120045859524269, hull, { Loud = 0, Heard = 260, Near = 18, Loop = true })
	local turning = Base.Say(9118932997, hull, { Loud = 0, Heard = 90, Near = 10, Loop = true, Speed = 0.8 })
	Base.Say(8213060841, hull, { Loud = 1.2, Heard = 260, Near = 22, Lasts = 4 })

	Base.Every(function(_, dt)
		if not model.Parent or not hull.Parent then
			known[model] = nil
			Hide(one, nil)
			shown:Destroy()
			return true
		end
		local rider = seat.Occupant
		Hide(one, if rider and rider.Parent and rider.Parent:IsA("Model") then rider.Parent else nil)
		local fired = model:GetAttribute("FiredAt")
		if fired ~= one.Fired then
			one.Fired, one.Kick = fired, 1
			local floor = Base.Under(hull.Position, 14)
			if floor then
				Base.Ring(CFrame.new(floor.Position + V(0, 0.2, 0)), 70, 0.6, rgb(206, 196, 182), 0.5, Kit.CLOUD_RING)
				local dust = Base.Point(floor.Position + V(0, 0.8, 0))
				local up = Blast.Puffs("Dust", { Color = ColorSequence.new(rgb(172, 160, 144)), Size = Kit.Fades(0, 3, 1, 13), Transparency = Kit.Fades(0, 0.5, 1, 1), Lifetime = NumberRange.new(0.8, 1.8), Speed = NumberRange.new(16, 40),
					SpreadAngle = Vector2.new(180, 8), Drag = 3 })
				up.Parent = dust
				up:Emit(if low then 8 else 22)
				Base.Stop(dust, 2.5)
			end
		end
		if os.clock() - one.MineAt > 0.25 then
			one.Mine = nil
			one.Late += math.clamp(one.Wants - one.Late, -0.05 * dt, 0.3 * dt)
			local pose = TankDrive.Between(one.Heard, Base.Now() - one.Late)
			if pose then Pose(one, pose, dt) end
		end
		Fires(one, model, dt)
		local speed: number = one.Speed
		local going = math.clamp(math.abs(speed) / TANK.Top, 0, 1)
		for _, dust in dusts do dust.Rate = (if low then 12 else 34) * going end
		for _, mark in marks do mark.Enabled = math.abs(speed) > 1 end
		pipe.Rate = (if low then 4 else 9) * (1 + going * 1.5)
		idle.Volume, idle.PlaybackSpeed = 0.7 * (1 - going * 0.7), 1 + going * 0.2
		drive.Volume, drive.PlaybackSpeed = 1.1 * math.min(going * 2, 1), 0.8 + going * 0.5
		tracks.Volume, tracks.PlaybackSpeed = 0.9 * math.min(going * 1.6, 1), 0.5 + going * 0.9
		turning.Volume = 0.35 * math.clamp(one.Turned * 2 - 0.1, 0, 1)
		return false
	end)
end


function Tank.Hit(_: Model?, at: Vector3, hard: boolean?)
	local far = Base.Far(at)
	if far > 500 then return end
	Base.Say(9126009582, at, { Loud = if hard then 1.8 else 1.4, Heard = 260, Near = 22, Speed = if hard then 0.8 else 1.1, Lasts = 1.6 })
	if hard then Base.Say(9113508185, at, { Loud = 1.4, Heard = 160, Near = 18, Speed = 0.5, Lasts = 1 }) end
	Blast.Shake((if hard then 2.4 else 1.6) * math.max(1 - far / 90, 0))
end

return Tank
