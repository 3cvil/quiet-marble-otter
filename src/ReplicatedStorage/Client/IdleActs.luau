--!strict




local IdleActs = {}

local V = Vector3.new

export type Reach = { Hand: Vector3 }
export type Pose = { [string]: any }

export type Key = { At: number, Pose: Pose? }
export type Act = {
	Name: string, Length: number, Keys: { Key },
	Shake: { [string]: Vector3 }?, Rate: number?, From: number?, To: number?,
	Either: boolean?,
	Needs: string?,
	Chest: boolean?,
	Phone: { number }?,
}


IdleActs.EVERY = 14
IdleActs.LATE = 4
IdleActs.WAIT = 3.5
IdleActs.GUN_WAIT = 7


local function Roll(seed: number, n: number): number
	local x = math.sin((seed % 9973) * 12.9898 + (n % 99991) * 78.233) * 43758.5453
	return x - math.floor(x)
end
IdleActs.Roll = Roll



local function Order(seed: number, round: number, count: number): { number }
	local order = {}
	for i = 1, count do order[i] = i end
	for i = count, 2, -1 do
		local j = 1 + math.floor(Roll(seed + 31 * round, i) * i)
		order[i], order[j] = order[j], order[i]
	end
	return order
end
function IdleActs.Pick(seed: number, turn: number, count: number): number
	if count <= 2 then return 1 + turn % math.max(count, 1) end
	local round = turn // count
	local order = Order(seed, round, count)
	if order[1] == Order(seed, round - 1, count)[count] then order[1], order[2] = order[2], order[1] end
	return order[1 + turn % count]
end

export type Going = { Turn: number?, From: number, Asked: boolean, Act: any, Last: any, Flip: boolean }
function IdleActs.New(): Going
	return { Turn = nil, From = 0, Asked = false, Act = nil, Last = nil, Flip = false }
end



function IdleActs.Step(going: Going, seed: number, now: number, still: number, wait: number, List: () -> { any }): (any, number)
	local clock = now + Roll(seed, 1) * IdleActs.EVERY
	local turn = clock // IdleActs.EVERY
	if turn ~= going.Turn then
		going.Turn, going.Act, going.Asked = turn, nil, false
		going.From = now - clock % IdleActs.EVERY + Roll(seed, turn + 0.25) * IdleActs.LATE
	end
	local t = now - going.From
	if t < 0 then return nil, 0 end
	if not going.Asked then
		going.Asked = true
		local list = if still + wait <= going.From then List() else {}
		if #list > 0 then
			local index = IdleActs.Pick(seed, turn, #list)

			if list[index] == going.Last then index = index % #list + 1 end
			if list[index] ~= going.Last then
				going.Act, going.Last = list[index], list[index]
				going.Flip = Roll(seed, turn + 0.5) < 0.5
			end
		end
	end
	local act = going.Act
	if act and (still > going.From or t >= act.Length) then
		going.Act = nil
		act = nil
	end
	return act, if act then t else 0
end

local function Ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (6 * x - 15) + 10)
end

function IdleActs.Between(act: any, t: number): (any, any, number)
	local before, from = nil, 0
	for _, key in act.Keys do
		if t < key.At then return before, key, Ease((t - from) / (key.At - from)) end
		before, from = key, key.At
	end
	return before, nil, Ease((t - from) / (act.Length - from))
end

function IdleActs.Wave(act: any, t: number): number
	if not act.Shake then return 0 end
	local from, to = act.From or 0, act.To or act.Length
	local share = math.clamp(math.min(t - from, to - t) / 0.3, 0, 1)
	return if share <= 0 then 0 else math.sin((t - from) * (act.Rate or 1) * 2 * math.pi) * share
end

local TURN = 0.08


function IdleActs.Look(neck: any, degrees: Vector3, watching: number, amount: number)
	if amount < 0.001 then return end
	local head = (neck.C0 * neck.Transform * neck.C1:Inverse()).Rotation
	local up, side, over = head:ToOrientation()
	local turned = side * (1 - watching) + math.rad(degrees.Y)
	local most = math.rad(80)
	turned = math.clamp(turned, math.min(side, -most), math.max(side, most))

	local least = 2 * math.asin(math.min(TURN / math.max(math.abs(math.sin(up)), TURN), 1))
	turned = math.clamp(turned, side - least, side + least)
	local at = neck.C0.Position
	local turn = CFrame.fromOrientation(up + math.rad(degrees.X), turned, over + math.rad(degrees.Z))
	local posed = neck.C0:Inverse() * CFrame.new(at) * turn * CFrame.new(-neck.C1.Position) * neck.C1
	neck.Transform = neck.Transform:Lerp(posed, amount)
end






local function Hands(right: Vector3, left: Vector3): (Reach, Reach) return { Hand = right }, { Hand = left } end
local KNUCKLE_R, KNUCKLE_L = Hands(V(0.3, 0, -1.32), V(-0.3, 0, -1.32))
local TWIST_R, TWIST_L = Hands(V(0.24, 0.1, -1.36), V(-0.3, -0.06, -1.3))
local RUB_R, RUB_L = Hands(V(0.27, 0.12, -1.34), V(-0.27, 0.12, -1.34))
local FOLD_R, FOLD_L = Hands(V(-0.5, 0.16, -1.16), V(0.42, -0.2, -0.95))
local CLASP_R, CLASP_L = Hands(V(0.16, -0.9, -1.12), V(-0.16, -0.94, -1.06))

IdleActs.Empty = {
	{ Name = "Shift", Length = 7, Keys = {
		{ At = 0.9, Pose = { Body = V(1, -6, -2), RightArm = V(3, 4, 6), LeftArm = V(8, 4, 5), RightLeg = V(-3, 0, 4), LeftLeg = V(6, 0, 5) } },
		{ At = 6, Pose = { Body = V(1, -6, -2), RightArm = V(3, 4, 6), LeftArm = V(8, 4, 5), RightLeg = V(-3, 0, 4), LeftLeg = V(6, 0, 5) } },
	} },
	{ Name = "Shoulder", Length = 4.2, Either = true, Keys = {
		{ At = 0.8, Pose = { Body = V(1, 14, 1), Head = V(0, 66, 0), RightArm = V(12, 4, 5), LeftArm = V(-4, 4, 6) } },
		{ At = 2.3, Pose = { Body = V(1, 16, 1), Head = V(-2, 74, 0), RightArm = V(13, 4, 5), LeftArm = V(-5, 4, 6) } },
		{ At = 3.1, Pose = { Body = V(1, 6, 1.6), Head = V(0, -10, 0) } },
	} },
	{ Name = "Phone", Length = 7.6, Phone = { 0.62, 6.9 }, Keys = {
		{ At = 0.55, Pose = { RightArm = V(10, 8, 0), Head = V(-5, -8, 0), Watch = 0.3 } },
		{ At = 1.4, Pose = { RightArm = { Hand = V(0.62, 0.02, -1.42) }, Head = V(-10, -9, 0), Watch = 1 } },
		{ At = 3.6, Pose = { RightArm = { Hand = V(0.6, 0.06, -1.42) }, Head = V(-9, -8, 1), Watch = 1 } },
		{ At = 5.9, Pose = { RightArm = { Hand = V(0.62, 0.02, -1.42) }, Head = V(-10, -9, 0), Watch = 1 } },
		{ At = 6.8, Pose = { RightArm = V(10, 8, 0), Head = V(-4, -4, 0), Watch = 0.2 } },
	} },
	{ Name = "Watch", Length = 3.4, Needs = "Watch", Keys = {
		{ At = 0.75, Pose = { LeftArm = { Hand = V(0.12, 0.16, -1.36) }, Head = V(-9, 12, 0), Watch = 1 } },
		{ At = 2.4, Pose = { LeftArm = { Hand = V(0.12, 0.2, -1.36) }, Head = V(-10, 12, 0), Watch = 1 } },
	} },
	{ Name = "Neck", Length = 4.2, Either = true, Keys = {
		{ At = 0.8, Pose = { Head = V(0, 0, 11), Watch = 1, RightArm = V(6, 4, 7), LeftArm = V(2, 4, 8) } },
		{ At = 1.7, Pose = { Head = V(-9, 0, 2), Watch = 1, RightArm = V(6, 4, 7), LeftArm = V(2, 4, 8) } },
		{ At = 2.6, Pose = { Head = V(0, 0, -11), Watch = 1, RightArm = V(6, 4, 7), LeftArm = V(2, 4, 8) } },
		{ At = 3.2, Pose = { Head = V(1, 0, -7), Watch = 1 } },
	} },
	{ Name = "Knuckles", Length = 4.4, Chest = true, Keys = {
		{ At = 0.8, Pose = { RightArm = KNUCKLE_R, LeftArm = KNUCKLE_L, Head = V(-7, 0, 0), Watch = 0.8 } },
		{ At = 1.3, Pose = { RightArm = TWIST_R, LeftArm = TWIST_L, Head = V(-8, 4, 0), Watch = 0.8 } },
		{ At = 1.9, Pose = { RightArm = KNUCKLE_R, LeftArm = KNUCKLE_L, Head = V(-7, 0, 0), Watch = 0.8 } },
		{ At = 2.3, Pose = { RightArm = { Hand = V(0.3, -0.06, -1.3) }, LeftArm = { Hand = V(-0.24, 0.1, -1.36) }, Head = V(-8, -4, 0), Watch = 0.8 } },
		{ At = 3.3, Pose = { RightArm = KNUCKLE_R, LeftArm = KNUCKLE_L, Head = V(-3, 0, 0), Watch = 0.3 } },
	} },
	{ Name = "Pockets", Length = 8.5, Chest = true, Keys = {
		{ At = 0.9, Pose = { Body = V(2, -4, -1.5), RightArm = V(12, 13, 0), LeftArm = V(12, 13, 0) } },
		{ At = 7.6, Pose = { Body = V(2, -3, -1.5), RightArm = V(12, 13, 0), LeftArm = V(12, 13, 0) } },
	} },

	{ Name = "Dust", Length = 3.6, Chest = true, From = 0.8, To = 2.7, Rate = 1.6, Shake = { RightHand = V(0.04, 0.13, 0) }, Keys = {
		{ At = 0.75, Pose = { RightArm = { Hand = V(-0.42, 0.18, -1.06) }, Head = V(-9, 16, 0), Watch = 1 } },
		{ At = 1.7, Pose = { RightArm = { Hand = V(-0.42, 0.1, -1.06) }, Head = V(-10, 16, 0), Watch = 1 } },
		{ At = 2.7, Pose = { RightArm = { Hand = V(-0.2, -0.1, -1.04) }, Head = V(-11, 10, 0), Watch = 1 } },
	} },
	{ Name = "Rub", Length = 5, Chest = true, Needs = "Snow", From = 0.8, To = 4.1, Rate = 2.3, Shake = { RightHand = V(0, 0, 0.11), LeftHand = V(0, 0, -0.11) }, Keys = {
		{ At = 0.8, Pose = { Body = V(0, 3, 1), RightArm = RUB_R, LeftArm = RUB_L, Head = V(-8, 0, 0), Watch = 0.8 } },
		{ At = 4.1, Pose = { Body = V(0, 3, 1), RightArm = RUB_R, LeftArm = RUB_L, Head = V(-6, 0, 0), Watch = 0.6 } },
	} },
	{ Name = "Folded", Length = 8.5, Chest = true, Keys = {
		{ At = 1, Pose = { Body = V(2, 3, 1), RightArm = FOLD_R, LeftArm = FOLD_L } },
		{ At = 7.4, Pose = { Body = V(2, 4, 1), RightArm = FOLD_R, LeftArm = FOLD_L } },
	} },
	{ Name = "Clasped", Length = 7.5, Chest = true, Keys = {
		{ At = 0.9, Pose = { Body = V(0, 2, 0), RightArm = CLASP_R, LeftArm = CLASP_L } },
		{ At = 6.6, Pose = { Body = V(0, 2, 0), RightArm = CLASP_R, LeftArm = CLASP_L } },
	} },
} :: { Act }

function IdleActs.EmptyFor(watch: boolean, snow: boolean, armour: boolean): { Act }
	local list = {}
	for _, act in IdleActs.Empty do
		if armour and act.Chest then continue end
		if act.Needs == nil or (act.Needs == "Watch" and watch) or (act.Needs == "Snow" and snow) then table.insert(list, act) end
	end
	return list
end










export type GunKey = {
	At: number, Third: { [string]: any }, First: { number }, Left: string?, Slide: number?, Mag: number?, Head: Vector3?, Watch: number?, Hang: boolean?,
}
export type GunAct = { Name: string, Length: number, Keys: { GunKey }, Needs: string?, Steady: boolean? }

local function Held(from: number, to: number, key: any): (GunKey, GunKey)
	local first, last = table.clone(key), table.clone(key)
	first.At, last.At = from, to
	return first, last
end
local function Keys(...): { GunKey } return { ... } end
local function With(key: any, at: number, more: any): GunKey
	local new = table.clone(key)
	new.At = at
	for name, value in more do new[name] = value end
	return new
end

local P_LOW = { Third = { Hand = V(0.22, -0.55, -1.42), Barrel = V(-0.25, -0.85, -0.46), Top = V(-0.05, 0.47, -0.88) }, First = { -0.04, -0.2, 0.08, -26, 10, 4 }, Hang = true }
local P_SIDE = { Third = { Hand = V(1.42, -0.72, -0.7), Barrel = V(-0.06, -0.96, -0.28), Top = V(0, 0.28, -0.96) }, First = { 0.2, -0.24, 0.1, -34, 4, -4 }, Left = "Off", Hang = true }
local P_UP = { Third = { Hand = V(1.2, 0.5, -1.2), Barrel = V(0.05, 0.95, -0.3), Top = V(0, 0.3, 0.95) }, First = { 0.48, -0.16, -0.1, 50, -8, -6 }, Left = "Off" }
local P_PRESS = { Third = { Hand = V(0.4, 0.42, -1.45), Barrel = V(-0.5, 0.12, -0.86), Top = V(-0.35, 0.93, 0.1) }, First = { -0.16, 0.1, 0.24, 6, 26, 14 }, Left = "Slide", Head = V(-9, 6, 0), Watch = 0.7 }
local P_MAG = { Third = { Hand = V(0.5, 0.38, -1.45), Barrel = V(-0.3, 0.45, -0.84), Top = V(0.42, 0.84, 0.34) }, First = { -0.1, 0.16, 0.06, 18, 8, -34 }, Left = "Mag", Head = V(-9, 6, 0), Watch = 0.7 }
local P_LEFT = { Third = { Hand = V(0.62, 0.36, -1.5), Barrel = V(-0.86, 0.12, -0.5), Top = V(-0.05, 0.98, 0.18) }, First = { -0.12, 0.12, 0.18, 6, 48, 4 }, Left = "Off", Head = V(-9, 4, 0), Watch = 0.7 }
local P_RIGHT = { Third = { Hand = V(0.62, 0.36, -1.5), Barrel = V(-0.1, 0.24, -0.96), Top = V(-0.86, 0.5, 0.1) }, First = { -0.05, 0.1, 0.14, 12, -8, 66 }, Left = "Off", Head = V(-9, 0, 0), Watch = 0.7 }
local P_LOOSE = { Third = { Hand = V(0.7, 0.18, -1.55), Barrel = V(-0.08, -0.1, -0.99), Top = V(0, 1, -0.1) }, First = { 0.04, -0.04, 0.05, -4, 3, 0 }, Left = "Off" }
local function Rolled(third: Vector3, roll: number): any
	local first = P_LOOSE.First
	return { Third = { Hand = P_LOOSE.Third.Hand, Barrel = P_LOOSE.Third.Barrel, Top = third }, First = { first[1], first[2], first[3], first[4], first[5], roll }, Left = "Off" }
end

IdleActs.Pistol = {
	{ Name = "Low", Length = 7.5, Needs = "Clear", Keys = Keys(Held(0.8, 6.7, P_LOW)) },
	{ Name = "Side", Length = 7.5, Needs = "Clear", Keys = Keys(Held(0.9, 6.7, P_SIDE)) },
	{ Name = "Up", Length = 6, Keys = Keys(Held(0.8, 5.2, P_UP)) },
	{ Name = "Chamber", Length = 3.6, Needs = "Slide", Keys = Keys(
		With(P_PRESS, 0.7, {}), With(P_PRESS, 1.15, { Slide = 0.45 }), With(P_PRESS, 2.2, { Slide = 0.45 }), With(P_PRESS, 2.4, {}), With(P_PRESS, 2.7, {})) },
	{ Name = "Magazine", Length = 4, Needs = "Mag", Keys = Keys(
		With(P_MAG, 0.75, {}), With(P_MAG, 1.3, { Mag = 0.5 }), With(P_MAG, 2.4, { Mag = 0.55 }), With(P_MAG, 2.75, {}), With(P_MAG, 3.05, {})) },
	{ Name = "Look", Length = 5.2, Keys = Keys(With(P_LEFT, 0.85, {}), With(P_LEFT, 2, {}), With(P_RIGHT, 2.8, {}), With(P_RIGHT, 4.2, {})) },
	{ Name = "Wrist", Length = 3.8, Steady = true, Keys = Keys(
		With(P_LOOSE, 0.6, {}), With(Rolled(V(-0.6, 0.8, -0.1), 36), 1.15, {}), With(Rolled(V(0.5, 0.86, -0.1), -30), 1.9, {}), With(Rolled(V(-0.35, 0.93, -0.1), 20), 2.5, {}), With(P_LOOSE, 3, {})) },
	{ Name = "Grip", Length = 3, Steady = true, Keys = Keys(With(P_LOOSE, 0.6, {}), With(P_LOOSE, 1.9, {})) },
} :: { GunAct }

local R_LOW = { Third = { Hand = V(0.66, -0.02, -1.25), Barrel = V(-0.45, -0.52, -0.72), Top = V(-0.15, 0.84, -0.52) }, First = { -0.06, -0.24, 0.04, -20, 16, 4 } }
local R_SHOULDER = { Third = { On = "Shoulder" }, First = { 0.48, -0.55, -0.35, 52, -14, -8 }, Left = "Off" }
local R_HIP = { Third = { On = "Hip" }, First = { 0.38, -0.36, -0.3, 40, -12, -4 }, Left = "Off" }
local R_PRESS = { Third = { Hand = V(0.8, 0.42, -1.35), Barrel = V(-0.32, 0.2, -0.93), Top = V(-0.42, 0.9, 0.06), Out = 0.1 }, First = { -0.08, 0.06, 0.08, 8, 12, 18 }, Left = "Slide", Head = V(-9, 4, 0), Watch = 0.7 }
local R_MAG = { Third = { Hand = V(0.85, 0.3, -1.35), Barrel = V(-0.26, 0.34, -0.9), Top = V(0.4, 0.86, 0.3) }, First = { -0.1, 0.12, -0.12, 14, 6, -28 }, Left = "Mag", Head = V(-9, 6, 0), Watch = 0.7 }
local R_LEFT = { Third = { Hand = V(0.8, 0.2, -1.4), Barrel = V(-0.66, 0.24, -0.71), Top = V(0.1, 0.96, 0.24), Out = 0.3 }, First = { -0.02, 0.02, -0.14, 7, 22, -6 }, Head = V(-9, 6, 0), Watch = 0.7 }
local R_RIGHT = { Third = { Hand = V(0.8, 0.25, -1.4), Barrel = V(-0.22, 0.22, -0.95), Top = V(-0.72, 0.68, 0), Out = 0.3 }, First = { -0.04, 0.04, 0.04, 10, 8, 42 }, Head = V(-9, 2, 0), Watch = 0.7 }
local R_LOOSE = { Third = { Hand = V(0.85, 0.2, -1.35), Barrel = V(-0.12, 0.12, -0.98), Top = V(0, 0.99, 0.12) }, First = { 0.02, -0.06, 0.04, 5, 4, -4 }, Left = "Off" }
local R_PULL = { Third = { Hand = V(0.86, 0.38, -1.22), Barrel = V(-0.1, 0.06, -0.99), Top = V(0.1, 0.99, 0.06) }, First = { 0.03, -0.05, 0.12, 3, 3, -7 } }
local R_ROLL = { Third = { Hand = V(0.82, 0.32, -1.3), Barrel = V(-0.14, 0.02, -0.99), Top = V(-0.24, 0.97, 0.02) }, First = { 0, -0.03, 0.05, 1, 4, 10 } }

IdleActs.Rifle = {
	{ Name = "Low", Length = 7.5, Keys = Keys(Held(0.9, 6.6, R_LOW)) },
	{ Name = "OnShoulder", Length = 8.5, Needs = "Long", Keys = Keys(Held(1.2, 7.3, R_SHOULDER)) },
	{ Name = "OnHip", Length = 8, Needs = "Stock", Keys = Keys(Held(1.1, 6.9, R_HIP)) },
	{ Name = "Chamber", Length = 3.8, Needs = "Slide", Keys = Keys(
		With(R_PRESS, 0.8, {}), With(R_PRESS, 1.25, { Slide = 0.5 }), With(R_PRESS, 2.3, { Slide = 0.5 }), With(R_PRESS, 2.5, {}), With(R_PRESS, 2.8, {})) },
	{ Name = "Magazine", Length = 4.2, Needs = "Mag", Keys = Keys(
		With(R_MAG, 0.85, {}), With(R_MAG, 1.4, { Mag = 0.45 }), With(R_MAG, 2.5, { Mag = 0.5 }), With(R_MAG, 2.9, {}), With(R_MAG, 3.2, {})) },
	{ Name = "Look", Length = 5.6, Keys = Keys(With(R_LEFT, 0.95, {}), With(R_LEFT, 2.2, {}), With(R_RIGHT, 3.1, {}), With(R_RIGHT, 4.1, {}), With(R_RIGHT, 4.6, { Head = V(-1, 0, 0), Watch = 0.2, Third = { Hand = V(1, 0.2, -1.65), Barrel = V(-0.18, 0.18, -0.96), Top = V(-0.5, 0.85, 0.06), Out = 0.3 } })) },
	{ Name = "Grip", Length = 3.4, Steady = true, Keys = Keys(With(R_LOOSE, 0.7, {}), With(R_LOOSE, 2.2, {})) },
	{ Name = "Settle", Length = 3.6, Steady = true, Keys = Keys(With(R_PULL, 0.8, {}), With(R_ROLL, 1.6, {}), With(R_PULL, 2.6, {})) },
} :: { GunAct }


function IdleActs.GunFor(has: { [string]: boolean? }): { GunAct }
	local list = {}
	for _, act in if has.Pistol then IdleActs.Pistol else IdleActs.Rifle do
		if act.Needs and not has[act.Needs] then continue end
		if (has.Lit and not act.Steady) or (has.Heavy and not act.Steady and act.Name ~= "Low") then continue end
		table.insert(list, act)
	end
	return list
end


function IdleActs.First(from: GunKey?, to: GunKey?, u: number): (Vector3, Vector3)
	local a, b = if from then from.First else nil, if to then to.First else nil
	local shift, turn = Vector3.zero, Vector3.zero
	if a then shift, turn = V(a[1], a[2], a[3]) * (1 - u), V(a[4], a[5], a[6]) * (1 - u) end
	if b then shift, turn = shift + V(b[1], b[2], b[3]) * u, turn + V(b[4], b[5], b[6]) * u end
	return shift, turn * math.rad(1)
end

function IdleActs.Number(from: any, to: any, u: number, name: string): number
	return (from and from[name] or 0) * (1 - u) + (to and to[name] or 0) * u
end
function IdleActs.Head(from: any, to: any, u: number): Vector3
	return (from and from.Head or Vector3.zero) * (1 - u) + (to and to.Head or Vector3.zero) * u
end




IdleActs.Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: { [any]: () -> () }
function IdleActs.Raise(tool: any)
	local up = IdleActs.Up[tool]
	if up then
		IdleActs.Up[tool] = nil
		up()
	end
end

IdleActs.Open = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: { [any]: number }

return IdleActs
