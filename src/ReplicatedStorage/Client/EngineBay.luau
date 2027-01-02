--!strict



local DentRules = require(script.Parent:WaitForChild("DentRules"))

local EngineBay = {}

local CRUSHED = 0.8
local DARK = Color3.fromRGB(15, 15, 16)
local TUCKED = 0.35


function EngineBay.Ends(body: DentRules.Body, hits: { DentRules.Hit }): (boolean, boolean)
	local front, back = false, false
	if not body.Cabin or #body.Wheels < 4 then return false, false end
	for _, hit in hits do
		if not (hit.Deep >= CRUSHED) then continue end
		if hit.At.Z < body.Cabin.Low.Z then front = true elseif hit.At.Z > body.Cabin.High.Z then back = true end
	end
	return front, back
end


function EngineBay.Block(body: DentRules.Body, hits: { DentRules.Hit }, way: number): (Vector3?, Vector3?)
	local cabin = body.Cabin
	if not cabin then return nil, nil end
	local side, axle = math.huge, 0
	for _, wheel in body.Wheels do
		if wheel.At.Z * way <= 0 then continue end
		side, axle = math.min(side, math.abs(wheel.At.X) - wheel.Wide), wheel.At.Z
	end
	if side == math.huge then return nil, nil end
	local bottom = body.Low.Y + TUCKED
	local wall = if way < 0 then math.max(cabin.Low.Z, axle + 1) else math.min(cabin.High.Z, axle - 1)
	local nose = (if way < 0 then body.Low.Z else body.High.Z) - way * 0.6
	local high = bottom + (cabin.Low.Y - bottom) * 0.62

	local far, top, left, right = nose, high, -side, side
	for x = -1, 1 do
		for z = 0, 2 do
			local at = Vector3.new(x * side, high, wall + (far - wall) * z / 2)
			local to = DentRules.Move(body, hits, at)
			top = math.min(top, to.Y)
			if x < 0 then left = math.max(left, to.X) elseif x > 0 then right = math.min(right, to.X) end
			if z == 2 then nose = if way < 0 then math.max(nose, to.Z) else math.min(nose, to.Z) end
		end
	end
	left += TUCKED
	right -= TUCKED
	local size = Vector3.new(right - left, top - bottom, (nose - wall) * way)
	if not (size.X > 0.6 and size.Y > 0.4 and size.Z > 0.6) then return nil, nil end
	return Vector3.new((left + right) / 2, (top + bottom) / 2, (wall + nose) / 2), size
end

function EngineBay.Fit(root: BasePart, body: DentRules.Body, hits: { DentRules.Hit }, folder: Instance): { BasePart }
	local list: { BasePart } = {}
	local front, back = EngineBay.Ends(body, hits)
	for _, way in { if front then -1 else 0, if back then 1 else 0 } do
		if way == 0 then continue end
		local at, size = EngineBay.Block(body, hits, way)
		if not at or not size then continue end
		local part = Instance.new("Part")
		part.Name, part.Size, part.Color, part.Material = "EngineBay", size, DARK, Enum.Material.SmoothPlastic
		part.Anchored, part.Massless, part.RootPriority = false, true, -127
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0, weld.Parent = root, part, CFrame.new(at), part
		part.CFrame = root.CFrame * CFrame.new(at)
		part.Parent = folder
		table.insert(list, part)
	end
	return list
end

return EngineBay
