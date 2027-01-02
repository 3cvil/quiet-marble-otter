



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))

local StepSounds = {}


type Set = { Gain: number, Ids: { number } }

local CONCRETE_WALK: Set = { Gain = 2.2, Ids = { 104345504554799, 70639393862430, 108290664490396, 96955798612091, 78982375383648 } }
local CONCRETE_RUN: Set = { Gain = 1, Ids = { 129823146465298, 100317023382690, 72892716724414, 75734304308808, 78489483264151, 73682510913816, 76495110206916, 113193961396580, 109758933819260 } }
local GRASS: Set = { Gain = 4, Ids = { 129956418693357, 78534941650081, 135037154891351 } }
local TILE: Set = { Gain = 2.4, Ids = { 112733259097591, 118048499719068, 85601232131360, 126965755395879 } }
local METAL: Set = { Gain = 0.85, Ids = { 138898236956764, 97682512411009, 78913382941354, 127998686583355, 82847867012369 } }
local WOOD: Set = { Gain = 2.6, Ids = { 116028889166618, 92705710431057, 76286399907074 } }
StepSounds.Sets = { ConcreteWalk = CONCRETE_WALK, ConcreteRun = CONCRETE_RUN, Grass = GRASS, Tile = TILE, Metal = METAL, Wood = WOOD }

type Ground = { Walk: Set, Sprint: Set, Volume: number?, Pitch: number? }
local concrete: Ground = { Walk = CONCRETE_WALK, Sprint = CONCRETE_RUN }
local grass: Ground = { Walk = GRASS, Sprint = GRASS, Volume = 0.8 }
local tile: Ground = { Walk = TILE, Sprint = TILE }
local metal: Ground = { Walk = METAL, Sprint = METAL }
local wood: Ground = { Walk = WOOD, Sprint = WOOD }
local carpet: Ground = { Walk = CONCRETE_WALK, Sprint = CONCRETE_RUN, Volume = 0.6, Pitch = 0.8 }
local GROUNDS: { [string]: Ground } = {
	Grass = grass, LeafyGrass = grass, Ground = grass, Mud = grass, Sand = grass, Snow = grass,
	CeramicTiles = tile, Marble = tile, Granite = tile, Glass = tile, Ice = tile,
	Metal = metal, DiamondPlate = metal, CorrodedMetal = metal, Foil = metal,
	Wood = wood, WoodPlanks = wood,
	Fabric = carpet, Carpet = carpet,
}


export type Gait = "Walk" | "Sprint" | "Crouch"
StepSounds.Gaits = {
	Walk = { Volume = 0.46, Range = 30 },
	Sprint = { Volume = 0.7, Range = 60 },
	Crouch = { Volume = 0.1, Range = 10 },
}
StepSounds.SPRINT_SPEED = 14
StepSounds.MIN_GAP = 0.13



local FOOT = Vector3.new(0, -1, 0)
local SWING = 0.2
local EARLY = 0.03
type Foot = { Hip: Motor6D, At: number, Speed: number, Low: number, Armed: boolean }
export type Feet = { Waist: Motor6D?, Feet: { Foot } }

function StepSounds.Feet(root: Instance, torso: Instance): Feet?
	local right, left = torso:FindFirstChild("Right Hip"), torso:FindFirstChild("Left Hip")
	if not (right and left) then return nil end
	local feet = {}
	for _, hip in { right, left } do table.insert(feet, { Hip = hip :: Motor6D, At = 0, Speed = 0, Low = math.huge, Armed = false }) end
	return { Waist = root:FindFirstChild("RootJoint") :: Motor6D?, Feet = feet }
end

local function Posed(joint: Motor6D): CFrame return joint.C0 * joint.Transform * joint.C1:Inverse() end


function StepSounds.Landed(feet: Feet, dt: number): boolean
	local body = if feet.Waist then Posed(feet.Waist) else CFrame.identity
	local landed = false
	for _, foot in feet.Feet do
		local at = -(body * Posed(foot.Hip) * FOOT).Z
		local speed = (at - foot.At) / math.max(dt, 1 / 240)
		local slowing = speed - foot.Speed
		foot.At, foot.Speed = at, speed
		if at < foot.Low then foot.Low = at end
		if not foot.Armed and at > foot.Low + SWING and speed > 0 then foot.Armed = true end
		if foot.Armed and (speed <= 0 or speed + slowing / math.max(dt, 1 / 240) * EARLY <= 0) then
			foot.Armed, foot.Low = false, math.huge
			landed = true
		end
		if not foot.Armed and speed <= 0 then foot.Low = at end
	end
	return landed
end

local ARMOUR_LOUD, ARMOUR_PITCH = 1.2, 0.92

function StepSounds.Gait(character: Instance, speed: number): Gait
	return if character:GetAttribute("Crouching") then "Crouch" elseif speed > StepSounds.SPRINT_SPEED then "Sprint" else "Walk"
end

local last: { [Set]: number } = {}

function StepSounds.Pick(character: Instance, material: Enum.Material, gait: Gait): (number, number, number)
	local ground = GROUNDS[material.Name] or concrete
	local set = if gait == "Sprint" then ground.Sprint else ground.Walk
	local index = math.random(#set.Ids - 1)
	if index >= (last[set] or math.huge) then index += 1 end
	last[set] = index
	local volume = StepSounds.Gaits[gait].Volume * set.Gain * (ground.Volume or 1)
	local pitch = (ground.Pitch or 1) * (0.95 + math.random() * 0.1)
	if HeavyArmour.Worn(character) then return set.Ids[index], volume * ARMOUR_LOUD, pitch * ARMOUR_PITCH end
	return set.Ids[index], volume, pitch
end


local LAND, HEAVY = 9114523345, { 107674019694824, 107753158282252 }
local LAND_FROM = 28
local HURTS = 80
StepSounds.Thuds = { LAND, HEAVY[1], HEAVY[2] }
function StepSounds.Landing(speed: number): (number?, number, number)
	if speed < LAND_FROM then return nil, 0, 0 end
	if speed >= HURTS then return HEAVY[math.random(#HEAVY)], 0.9, 60 end
	return LAND, 0.2 + 0.35 * (speed - LAND_FROM) / (HURTS - LAND_FROM), 40
end


function StepSounds.Falling(before: number, down: number, dt: number): number
	return math.max(down, before - 200 * dt, 0)
end

return StepSounds
