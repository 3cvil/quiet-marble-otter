--!strict



local CEILING, FLOOR, SEAT, POLE = Color3.fromRGB(168, 164, 152), Color3.fromRGB(66, 62, 58), Color3.fromRGB(122, 74, 42), Color3.fromRGB(170, 172, 176)
local LIT, UNLIT = Color3.fromRGB(150, 148, 138), Color3.fromRGB(92, 92, 88)
local LAMP = Color3.fromRGB(255, 242, 214)
local GLASS = Color3.fromRGB(206, 200, 182)
local NEAR, BEHIND = 0.84, 0.3
local Riders = game:GetService("ReplicatedStorage"):WaitForChild("TrainRiders", 20)

local TrainInside = {}

export type Inside = { Light: (on: boolean) -> (), Look: (from: Vector3) -> (), Move: (now: number) -> () }



function TrainInside.Fit(car: Model, space: BasePart, seed: number, lamps: number, most: number): Inside
	space.Transparency = 1
	local root = car.PrimaryPart :: BasePart
	local rng = Random.new(seed)
	local middle = root.CFrame:ToObjectSpace(space.CFrame)
	local model = Instance.new("Model")
	model.Name = "Inside"
	local function Piece(size: Vector3, x: number, y: number, z: number, colour: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Size, part.Color, part.Material = size, colour, material or Enum.Material.SmoothPlastic
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true
		part.Anchored = false
		part.Parent = model
		local weld = Instance.new("Weld")
		weld.C0 = middle * CFrame.new(x, y, z)
		weld.Part0, weld.Part1, weld.Parent = root, part, part
		return part
	end

	local order = if Riders then Riders:GetChildren() else {}
	rng:Shuffle(order)
	local on = 0
	local moves: { (now: number) -> () } = {}


	local function Rider(at: CFrame, sitting: boolean)
		if on >= math.min(most, #order) then return end
		on += 1
		local arms, bow, look = rng:NextNumber(0.55, 1.15), if sitting then rng:NextNumber(0.02, 0.35) else 0.05, rng:NextNumber(-0.3, 0.3)
		local own, late = rng:NextNumber(0, 6), rng:NextNumber(0, 0.35)
		local foot = at * CFrame.new(0, if sitting then -1 else -3, 0)
		local turned, up = foot.Rotation, if sitting then 1 else 3
		local pole = (at * CFrame.new(1.5, 0.5, -1.4)).Position
		local limbs: { [string]: CFrame } = {}
		for name, x in { ["Left Leg"] = -0.5, ["Right Leg"] = 0.5 } :: { [string]: number } do
			limbs[name] = at * (if sitting then CFrame.new(x, -1.5, -0.5) * CFrame.Angles(math.pi / 2, 0, 0) else CFrame.new(x, -2, 0))
		end
		local function Pose(now: number)
			local time = now - late
			local side = 0.03 * math.sin(time * 2.3) + 0.018 * math.sin(time * 5.1 + 1)
			local along = 0.02 * math.sin(time * 1.7 + 2) + 0.012 * math.sin(time * 7.3)
			local much = if sitting then 2.6 else 1.7
			local jolt = 0.06 * math.max(0, math.sin(time * 9.1)) ^ 3
			local torso = CFrame.new(foot.Position + Vector3.new(0, jolt, 0)) * CFrame.Angles(side * much, 0, along * much) * turned * CFrame.new(0, up, 0)
			limbs.Torso = torso
			limbs.Head = torso * CFrame.new(0, 1, 0) * CFrame.Angles(-bow - side * 1.2 + 0.04 * math.sin(now * 0.9 + own), look + 0.35 * math.sin(now * 0.45 + own) ^ 3, -along * 1.5) * CFrame.new(0, 0.5, 0)
			limbs["Left Arm"] = torso * CFrame.new(-1.5, 0.5, 0) * CFrame.Angles((if sitting then arms else 0.12) + side * 1.6, 0, 0) * CFrame.new(0, -0.5, 0)
			local shoulder = torso * CFrame.new(1.5, 0.5, 0)
			limbs["Right Arm"] = if sitting then shoulder * CFrame.Angles(arms + side * 1.6, 0, 0) * CFrame.new(0, -0.5, 0)
				else CFrame.lookAt(shoulder.Position, pole) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.5, 0)
		end
		Pose(0)
		local rider = order[on]:Clone()
		local welds: { { Weld: Weld, Limb: string, At: CFrame } } = {}
		for _, part in rider:GetChildren() do
			if not part:IsA("BasePart") then continue end
			local limb = (part:GetAttribute("On") or part.Name) :: string
			if not limbs[limb] then continue end
			local weld = Instance.new("Weld")
			local offset = (part:GetAttribute("At") or CFrame.identity) :: CFrame
			weld.C0 = middle * limbs[limb] * offset
			weld.Part0, weld.Part1, weld.Parent = root, part, part
			if not limb:find("Leg") then table.insert(welds, { Weld = weld, Limb = limb, At = offset }) end
		end
		rider.Parent = model
		table.insert(moves, function(now: number)
			Pose(now)
			for _, each in welds do each.Weld.C0 = middle * limbs[each.Limb] * each.At end
		end)
	end

	Piece(Vector3.new(43.6, 0.15, 9.4), 0, 2.75, 0, CEILING)
	Piece(Vector3.new(43.6, 0.2, 9.4), 0, -4.6, 0, FLOOR)
	local strips: { Part } = {}
	for _, z in { -2.1, 2.1 } do table.insert(strips, Piece(Vector3.new(41, 0.14, 0.45), 0, 2.6, z, LIT, Enum.Material.Neon)) end
	for _, side in { -1, 1 } do
		for _, x in { -12.5, 0, 12.5 } do
			Piece(Vector3.new(6.2, 0.5, 1.7), x, -3.5, side * 3.6, SEAT)
			Piece(Vector3.new(6.2, 1.3, 0.3), x, -2.6, side * 4.35, SEAT)
			if rng:NextNumber() < 0.75 then Rider(CFrame.new(x + rng:NextNumber(-1.1, 1.1), -1.25, side * 3.62) * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0), true) end
		end
	end
	for _, x in { -16, -9, -3, 3, 9, 16 } do
		local z = if x % 2 == 0 then 1.4 else -1.4
		Piece(Vector3.new(0.14, 7.2, 0.14), x, -1, z, POLE, Enum.Material.Metal)
		if rng:NextNumber() < 0.4 then
			local way = CFrame.Angles(0, rng:NextNumber(-math.pi, math.pi), 0)
			Rider(CFrame.new(x, -1.5, z) * way * CFrame.new(-1.5, 0, 1.4), false)
		end
	end
	local panes = {}
	for _, side in { -1, 1 } do panes[side] = Piece(Vector3.new(44, 4.6, 0.06), 0, 0, side * 4.95, GLASS) end
	local seenFrom = 0
	local bulbs: { PointLight } = {}
	for i = 1, lamps do
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Shadows = LAMP, 2.4, 14, false
		light.Parent = Piece(Vector3.new(0.2, 0.2, 0.2), (i - (lamps + 1) / 2) * 40 / lamps, 1.6, 0, LAMP);
		(light.Parent :: Part).Transparency = 1
		table.insert(bulbs, light)
	end
	model.Parent = car
	return {
		Light = function(on: boolean)
			for _, strip in strips do
				strip.Material, strip.Color = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic, if on then LIT else UNLIT
			end
			for _, light in bulbs do light.Enabled = on end
		end,
		Look = function(from: Vector3)
			local side = if space.CFrame:PointToObjectSpace(from).Z < 0 then -1 else 1
			if side == seenFrom then return end
			seenFrom = side
			panes[side].Transparency, panes[-side].Transparency = NEAR, BEHIND
		end,
		Move = function(now: number)
			for _, move in moves do move(now) end
		end,
	}
end

return TrainInside
