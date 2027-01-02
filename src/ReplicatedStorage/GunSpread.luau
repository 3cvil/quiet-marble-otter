






local Players = game:GetService("Players")

local GunSpread = {}


function GunSpread.Vehicle(character: Model): Instance?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat then return nil end
	local rig = seat:FindFirstAncestor("Car Rig")
	return rig and rig.Parent or seat:FindFirstAncestorOfClass("Model")
end


function GunSpread.Riders(character: Model): { Model }
	local vehicle = GunSpread.Vehicle(character)
	if not vehicle then return {} end
	local list = {}
	for _, player in Players:GetPlayers() do
		local other = player.Character
		local theirs = other and other ~= character and other:FindFirstChildOfClass("Humanoid")
		if theirs and theirs.SeatPart and theirs.SeatPart:IsDescendantOf(vehicle) then table.insert(list, other) end
	end
	return list
end

local RECOVERY_DELAY = 0.25


local FIRST_SHOT_SCALE = 0.3
local ADS_SCALE = 0.25
local ACCURACY = 0.5
local CROUCH_SCALE = 0.8
local BLOOM_SCALE = 0.4
local RECOVERY_SCALE = 1.2


local SHOTGUN_SCALE = 0.7



local FAST_FROM, FAST_FULL = 700, 900
local HEAVY_DAMAGE, HEAVY_RATE = 40, 300
function GunSpread.Fast(rate: number): number
	return math.clamp((rate - FAST_FROM) / (FAST_FULL - FAST_FROM), 0, 1)
end
function GunSpread.Heavy(settings): boolean
	local damage, rates = settings.TorsoDamage, settings.FireRates
	if settings.FixedSpread or type(damage) ~= "table" or not rates then return false end
	return (damage[1] + damage[2]) / 2 * (settings.Pellets or 1) >= HEAVY_DAMAGE and (rates.Semi or rates.Auto or 400) <= HEAVY_RATE
end


function GunSpread.FastKick(settings, rate: number): number
	return GunSpread.Fast(rate) * (1.3 - 0.9 * (settings.Quality or 0.5))
end
function GunSpread.HeavyKick(settings): number
	return if GunSpread.Heavy(settings) then 1.2 - 0.4 * (settings.Quality or 0.5) else 0
end


local KICK_LOOKS = { [".22 LR"] = 0.8, [".380 ACP"] = 0.8, [".50 AE"] = 1.5, [".500 Bushwhacker"] = 1.5, ["12 gauge"] = 2, [".50 BMG"] = 2 }
function GunSpread.KickLook(settings, calibre: string?): number
	return KICK_LOOKS[calibre or ""] or (if settings and GunSpread.Heavy(settings) then 1.5 else 1)
end

local STEADY_SHOTS = 5
local LATE_GROWTH, LATE_CAP = 4, 3
local FAST_BLOOM, HEAVY_BLOOM, HEAVY_BASE = 2, 3, 1.6

export type Profile = { Shotgun: boolean, Fixed: boolean, Base: number, Aimed: number, PerShot: number, MaxBloom: number, Recovery: number }

function GunSpread.Profile(settings): Profile

	local fixed = settings.FixedSpread == true
	local shotgun = (settings.Pellets or 1) > 1 or fixed
	local spread = (settings.SpreadAngle or 1.5) * (if fixed then 1 elseif shotgun then SHOTGUN_SCALE else ACCURACY)
	local base = if shotgun then spread else spread * FIRST_SHOT_SCALE
	local kick = 1
	if not shotgun then
		kick = 1 + (FAST_BLOOM - 1) * GunSpread.FastKick(settings, settings.FireRates and settings.FireRates.Auto or 0)
		local heavy = GunSpread.HeavyKick(settings)
		kick *= 1 + (HEAVY_BLOOM - 1) * heavy
		base *= 1 + (HEAVY_BASE - 1) * heavy
	end
	return {
		Shotgun = shotgun,
		Fixed = fixed,
		Base = base,
		Aimed = if shotgun then base * ADS_SCALE * (settings.AimedSpread or 1) else settings.LooseAim or 0,


		PerShot = (settings.SpreadPerShot or (spread - base) / 4 + 0.05) * BLOOM_SCALE * kick,
		MaxBloom = (settings.MaxBloom or math.clamp(spread * 2, 2, 6)) * BLOOM_SCALE * kick,
		Recovery = (settings.SpreadRecovery or math.max(spread * 1.5, 2)) * RECOVERY_SCALE,
	}
end

local CLOSE_CURVE = 2.5
local CLOSE_END = math.exp(-CLOSE_CURVE)

function GunSpread.Bloom(state, profile: Profile, now: number): number
	local bloom = state.Bloom or 0
	if bloom <= 0 then return 0 end
	local idle = now - (state.BloomTime or now) - RECOVERY_DELAY
	if idle <= 0 then return bloom end

	local done = idle * profile.Recovery / bloom
	if done >= 1 then return 0 end
	return bloom * (math.exp(-CLOSE_CURVE * done) - CLOSE_END) / (1 - CLOSE_END)
end



GunSpread.DOWN, GunSpread.UP = -16, 35
function GunSpread.Mounted(character: Model?): (Tool?, BasePart?)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "Gunner" then return nil, nil end
	local rig = seat:FindFirstAncestor("Car Rig")
	local turret = rig and rig:FindFirstChild("Turret")
	return turret and turret:FindFirstChildOfClass("Tool"), rig and rig:FindFirstChild("Chassis")
end


function GunSpread.Holds(character: Model?, tool: Instance): boolean
	if not character then return false end
	local mounted = GunSpread.Mounted(character)
	if mounted then return mounted == tool end
	return tool.Parent == character
end


function GunSpread.Bearing(chassis: BasePart, direction: Vector3): (number, number)
	local way = chassis.CFrame:VectorToObjectSpace(direction)
	return math.deg(math.atan2(-way.X, -way.Z)), math.deg(math.atan2(way.Y, math.sqrt(way.X * way.X + way.Z * way.Z)))
end


local function Movement(character: Model?, profile: Profile): number
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or GunSpread.Mounted(character) then return 0 end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local extra = math.min(speed / 16, 1.3) * (0.5 + profile.Base * 0.4)
	if humanoid.FloorMaterial == Enum.Material.Air then extra += 3 end
	return extra
end



local BIKE_SPREAD = { Bicycle = 2, Motorbike = 2.5, JetSki = 2.5, Car = 3.2 }
local RIDER_SPREAD = 6
local VEHICLE_RECOIL, RIDER_RECOIL = 1.6, 2.6
local function Steering(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and seat.Name == "DriverSeat"
end
local function Bike(character: Model?): number
	local kind = character and character:GetAttribute("OnBike")
	if kind == "Motorbike" and Steering(character :: Model) then return RIDER_SPREAD end
	return kind and BIKE_SPREAD[kind] or 0
end
function GunSpread.VehicleRecoil(character: Model?): number
	local kind = character and character:GetAttribute("OnBike")
	if not kind or kind == "Turret" then return 1 end
	return if kind == "Motorbike" and Steering(character :: Model) then RIDER_RECOIL else VEHICLE_RECOIL
end



local ACROSS = math.sin(math.rad(35))
function GunSpread.Window(character: Model): (number?, BasePart?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local rig = seat and seat:FindFirstAncestor("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	if not (chassis and rig.Parent) or rig.Parent:GetAttribute("Bike") or seat.Name == "Gunner" then return nil, nil end
	local x = chassis.CFrame:PointToObjectSpace(seat.Position).X
	return if x < -0.5 then 1 elseif x > 0.5 then -1 else 0, chassis
end


local LEAN = Vector3.new(1.5, 1.2, 0)
function GunSpread.Lean(seat: Instance?): Vector3
	return seat and seat:GetAttribute("LeanOut") or LEAN
end

function GunSpread.LeansOut(character: Model): CFrame?
	local side = GunSpread.Window(character)
	local tool = character:FindFirstChildOfClass("Tool")
	if not side or side == 0 or not (tool and tool:HasTag("Gun")) then return nil end
	local lean = GunSpread.Lean((character:FindFirstChildOfClass("Humanoid") :: Humanoid).SeatPart)
	return CFrame.new(-side * lean.X, lean.Y, -lean.Z)
end
function GunSpread.OutOfWindow(character: Model, direction: Vector3): boolean
	local mounted, front = GunSpread.Mounted(character)
	if mounted and front then
		local _, tilt = GunSpread.Bearing(front, direction)
		return tilt >= GunSpread.DOWN - 4 and tilt <= GunSpread.UP + 4
	end
	local side, chassis = GunSpread.Window(character)
	if not side or not chassis or side == 0 then return true end
	local way = chassis.CFrame:VectorToObjectSpace(direction)
	local flat = Vector3.new(way.X, 0, way.Z)
	return flat.Magnitude < 0.01 or flat.Unit.X * side < ACROSS
end



local UNDER_FIRE_RADIUS = 3
local UNDER_FIRE_TIME = 1
GunSpread.UNDER_FIRE_RECOIL = 1.6
function GunSpread.UnderFire(character: Model?): boolean
	local at = character and character:GetAttribute("UnderFireAt")
	return at ~= nil and workspace:GetServerTimeNow() - at < UNDER_FIRE_TIME
end


function GunSpread.PassedBy(from: Vector3, to: Vector3, place: Vector3): boolean
	local path = to - from
	if path.Magnitude < 1 then return false end
	local along = math.clamp((place - from):Dot(path.Unit), 0, path.Magnitude)
	return (place - (from + path.Unit * along)).Magnitude < UNDER_FIRE_RADIUS
end

local function StanceScale(character: Model?, profile: Profile): number
	if not character or profile.Fixed then return 1 end
	local scale = 1
	if character:GetAttribute("Crouching") then scale *= CROUCH_SCALE end
	return scale
end


local function NoSpread(character: Model?): boolean
	local player = character and Players:GetPlayerFromCharacter(character)
	return player ~= nil and player:GetAttribute("AdminNoSpread") == true
end



local THIRD_PERSON = 1.3
local function Aimed(profile: Profile, character: Model?): number?
	if profile.Fixed or not character or not character:GetAttribute("GunADS") then return nil end
	return profile.Aimed * (if character:GetAttribute("AimThird") then THIRD_PERSON else 1) + Bike(character)
end



local TWITCH = 0.2
function GunSpread.Twitch(seed: number): number
	return (Random.new(seed * 7 + 3):NextNumber() * 2 - 1) * TWITCH
end


function GunSpread.Current(state, profile: Profile, now: number, character: Model?): number
	if NoSpread(character) then return 0 end
	local aimed = Aimed(profile, character)
	if aimed then return aimed end
	return (profile.Base + GunSpread.Bloom(state, profile, now) + Movement(character, profile)) * StanceScale(character, profile) + Bike(character)
end


function GunSpread.Shoot(state, profile: Profile, now: number, character: Model?): number
	local bloom = GunSpread.Bloom(state, profile, now)
	state.Shots = if bloom <= 0 then 1 else (state.Shots or 0) + 1
	local late = not profile.Shotgun and state.Shots > STEADY_SHOTS
	state.Bloom = math.min(bloom + profile.PerShot * (if late then LATE_GROWTH else 1), profile.MaxBloom * (if late then LATE_CAP else 1))
	state.BloomTime = now
	if NoSpread(character) then return 0 end
	local aimed = Aimed(profile, character)
	if aimed then return aimed end

	local control = if character then character:GetAttribute("SkillControl") or 1 else 1
	return (profile.Base + bloom + Movement(character, profile)) * StanceScale(character, profile) / control + Bike(character)
end


function GunSpread.Direction(direction: Vector3, degrees: number, seed: number, pellet: number): Vector3
	if degrees <= 0 then return direction end
	local rng = Random.new(seed * 64 + pellet)
	local angle = math.rad(degrees) * math.sqrt(rng:NextNumber())
	local roll = rng:NextNumber() * math.pi * 2
	return (CFrame.lookAt(Vector3.zero, direction) * CFrame.Angles(0, 0, roll) * CFrame.Angles(angle, 0, 0)).LookVector
end



GunSpread.RICOCHET_ANGLE = 4.5
GunSpread.RICOCHET_DAMAGE = 0.5
local SOFT = {
	[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Sand] = true, [Enum.Material.Mud] = true,
	[Enum.Material.Ground] = true, [Enum.Material.Snow] = true, [Enum.Material.Water] = true, [Enum.Material.Fabric] = true,
	[Enum.Material.Glass] = true, [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true, [Enum.Material.Leather] = true,
}
local MAX_SIN = math.sin(math.rad(GunSpread.RICOCHET_ANGLE))
function GunSpread.Ricochet(direction: Vector3, result: RaycastResult): Vector3?
	local material = result.Material
	if material == Enum.Material.Air or SOFT[material] then return nil end
	local d = direction.Unit
	local along = d:Dot(result.Normal)
	if along >= 0 or -along > MAX_SIN then return nil end
	return (d - 2 * along * result.Normal).Unit
end





export type Fall = { Zero: number, Rate: number }
local DROP, PELLET_DROP = 60, 4
local SUB_SPEED = 480
local ROUND_SPEED = { AP = 0.95, HP = 0.92, INC = 0.95, EXP = 0.8 }
function GunSpread.Fall(settings, variant: string): Fall
	local speed = math.max(settings.BulletSpeed or 1000, 450) * (ROUND_SPEED[variant] or 1)
	if variant == "SUB" then speed = math.min(speed, SUB_SPEED) end
	local pellets = (settings.Pellets or 1) > 1
	return {
		Zero = if pellets then 40 else math.clamp(speed * 0.2, 80, 250) * (settings.Sighted or 1),
		Rate = DROP / speed ^ 2 * (if pellets then PELLET_DROP else 1),
	}
end
function GunSpread.Drop(fall: Fall?, distance: number): number
	return if fall then fall.Rate * math.max(0, distance - fall.Zero) ^ 2 else 0
end


function GunSpread.Fly(origin: Vector3, way: Vector3, range: number, fall: Fall?, cast: (Vector3, Vector3) -> RaycastResult?): (RaycastResult?, Vector3, Vector3)
	local flown = if fall then math.min(fall.Zero, range) else range
	local step = math.max(30, range / 16)
	local here, piece = origin, way * flown
	while true do
		local result = cast(here, piece)
		if result then return result, result.Position, piece end
		here += piece
		if flown >= range - 0.01 then return nil, here, piece end
		flown = math.min(flown + step, range)
		piece = origin + way * flown - Vector3.yAxis * GunSpread.Drop(fall, flown) - here
	end
end



function GunSpread.PelletScale(settings, distance: number): number
	local close = settings.CloseRange
	if close then
		local left = 1 - math.clamp((distance - close.Full) / (close.Spent - close.Full), 0, 1)
		return close.Least + (1 - close.Least) * left * left
	end
	if (settings.Pellets or 1) <= 1 then return 1 end
	local least = 0.25 + ((settings.Quality or 0.5) - 0.5) * 0.1
	return least + (1 - least) * math.exp(-(distance / (130 * (settings.Carry or 1))) ^ 1.5)
end



local BODY = { "Torso", "Left Leg", "Right Leg", "UpperTorso", "LowerTorso", "LeftUpperLeg", "RightUpperLeg" }
function GunSpread.ThroughOwnBody(character: Model, origin: Vector3, aimPoint: Vector3): boolean
	local root = character:FindFirstChild("HumanoidRootPart")
	local direction = aimPoint - origin
	if not root or direction.Magnitude < 0.1 or GunSpread.Mounted(character) then return false end
	local flat = Vector3.new(direction.X, 0, direction.Z)

	if flat.Magnitude > 0.5 and flat.Unit:Dot(root.CFrame.LookVector) < -0.2 then return true end
	local parts = {}
	for _, name in BODY do
		local part = character:FindFirstChild(name)
		if part then table.insert(parts, part) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = parts
	return workspace:Raycast(origin, direction, params) ~= nil
end


local FENCES = { ["Large Fence"] = true, Fence = true, FenceBent = true, FenceRail = true, GateMesh = true, FenceGate = true, FencePanel = true }
function GunSpread.IsFence(part: Instance): boolean
	local parent = part.Parent
	if FENCES[part.Name] or not parent then return FENCES[part.Name] == true end
	return FENCES[parent.Name] == true or (parent.Name == "Leaf" and parent.Parent ~= nil and FENCES[parent.Parent.Name] == true)
end

return GunSpread
