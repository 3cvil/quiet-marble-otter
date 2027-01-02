--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AimRay = {}
local MOST = 6
local THIN = 1.2


local function Pole(part: any): boolean
	local size: Vector3 = part.Size
	return size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) - math.min(size.X, size.Y, size.Z) < THIN
end


function AimRay.Cast(ray: Ray, range: number, params: RaycastParams, root: Vector3): RaycastResult?
	local from = ray.Origin
	for _ = 1, MOST do
		local hit = workspace:Raycast(from, ray.Direction * range, params)
		if not hit then return nil end

		local between = (ray.Origin - hit.Position):Dot(hit.Normal) * (root - hit.Position):Dot(hit.Normal) < 0
		local behind = (hit.Position - ray.Origin):Dot(ray.Direction) < (root - ray.Origin):Dot(ray.Direction) - 1
		local past = between and (require(ReplicatedStorage:WaitForChild("GunFX")) :: any).BulletPasses(hit.Instance) or behind and Pole(hit.Instance)
		if not past then return hit end
		from = hit.Position + ray.Direction * 0.05
	end
	return nil
end

return AimRay
