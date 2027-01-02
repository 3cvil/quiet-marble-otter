

local FenceGate = {}

FenceGate.SWING = math.rad(95)
FenceGate.TIME = 0.6


function FenceGate.Angle(gate: Model, open: boolean): number
	local swing = gate:GetAttribute("Swing")
	return if open then (if type(swing) == "number" then swing else FenceGate.SWING) * (gate:GetAttribute("SwingDir") or 1) else 0
end



function FenceGate.Clear(gate: Model, angle: number): boolean
	local hinge = gate:FindFirstChild("Hinge") :: BasePart
	local leaf = gate:FindFirstChild("Leaf") :: Model
	local cf, size = leaf:GetBoundingBox()
	local along = if size.X > size.Z then cf.RightVector else cf.LookVector
	if along:Dot(cf.Position - hinge.Position) < 0 then along = -along end
	local offset = hinge.CFrame:ToObjectSpace(cf + along * 0.35)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = game:GetService("CollectionService"):GetTagged("FenceGate")
	params.RespectCanCollide = true
	local box = hinge.CFrame * CFrame.Angles(0, angle, 0) * offset
	local function trim(v: number): number return if v > 2 then v - 1.3 else v end
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(trim(size.X), trim(size.Y), trim(size.Z)), params) do
		local model = part:FindFirstAncestorOfClass("Model")
		if not (model and model:FindFirstChildOfClass("Humanoid")) then return false end
	end
	return true
end



function FenceGate.FitSwing(gate: Model)
	local best, bestDir = 0, gate:GetAttribute("SwingDir") or 1
	for _, dir in { bestDir, -bestDir } do
		local reach = 0
		for deg = 5, 95, 5 do
			if not FenceGate.Clear(gate, math.rad(deg) * dir) then break end
			reach = deg
		end
		if reach > best then best, bestDir = reach, dir end
		if reach >= 95 then break end
	end
	gate:SetAttribute("SwingDir", bestDir)
	gate:SetAttribute("Swing", if best >= 95 then nil else math.rad(best))
	return best, bestDir
end


function FenceGate.Capture(gate: Model): { [BasePart]: { Offset: CFrame, CanCollide: boolean } }
	local hinge = gate:FindFirstChild("Hinge") :: BasePart
	local leaf = gate:FindFirstChild("Leaf")
	local frame = hinge.CFrame * CFrame.Angles(0, FenceGate.Angle(gate, gate:GetAttribute("Open") == true), 0)
	local parts = {}
	for _, part in leaf:GetDescendants() do
		if part:IsA("BasePart") then
			parts[part] = { Offset = frame:ToObjectSpace(part.CFrame), CanCollide = part.CanCollide }
		end
	end
	return parts
end

function FenceGate.Place(gate: Model, parts, angle: number)
	local hinge = gate:FindFirstChild("Hinge") :: BasePart
	local frame = hinge.CFrame * CFrame.Angles(0, angle, 0)
	for part, info in parts do part.CFrame = frame * info.Offset end
end

return FenceGate
