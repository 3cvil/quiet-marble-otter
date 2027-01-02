

local WallRoom = {}

local GAP = 0.5
local SLANT = 3

WallRoom.SIDE, WallRoom.RISE, WallRoom.BACK = 3.4, 0.9, 6
local LIFT = 1.1
local CLEAR = 8
local ABREAST = 0.5
local STEPS = 4

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true
local filter: { Instance }, more = {}, false


function WallRoom.Ignore(character: Model): { Instance }
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat then return { character } end
	local rig = seat:FindFirstAncestor("Car Rig")
	return { character, rig and rig.Parent or seat:FindFirstAncestorOfClass("Model") or seat }
end


function WallRoom.Hit(from: Vector3, reach: Vector3, ignore: { Instance }): (number?, Vector3?)

	local same = not more and #ignore == #filter
	for i, thing in if same then ignore else {} do same = same and thing == filter[i] end
	if not same then
		params.FilterDescendantsInstances = ignore
		filter, more = table.clone(ignore), false
	end
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, reach, params)
		if not hit then return nil, nil end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if hit.Instance.Transparency < 0.25 and not (model and model:FindFirstChildOfClass("Humanoid")) then return hit.Distance, hit.Normal end
		params:AddToFilter(hit.Instance)
		more = true
	end
	return nil, nil
end


function WallRoom.Short(from: Vector3, reach: Vector3, ignore: { Instance }): Vector3
	local long = reach.Magnitude
	if long < 0.01 then return Vector3.zero end
	local way = reach.Unit
	local hit, face = WallRoom.Hit(from, way * (long + GAP * SLANT), ignore)
	if not hit or not face then return reach end

	return way * math.clamp(hit - GAP / math.max(-way:Dot(face), 1 / SLANT), 0, long)
end



function WallRoom.Shoulder(head: Vector3, view: CFrame, side: number, ignore: { Instance }): number
	local right, look = view.RightVector, view.LookVector
	local across = right * side * WallRoom.SIDE
	local most = WallRoom.Short(head, across, ignore).Magnitude / WallRoom.SIDE
	local own = WallRoom.Hit(head, look * CLEAR, ignore) or CLEAR
	for step = STEPS, 1, -1 do
		local out = most * step / STEPS
		local function Seen(off: number): number
			return WallRoom.Hit(head + across * out + right * off, look * CLEAR, ignore) or CLEAR
		end
		if Seen(0) > own - 1 or math.min(Seen(-ABREAST), Seen(ABREAST)) > own - 1 then return out end
	end
	return 0
end



function WallRoom.Place(head: Vector3, view: CFrame, across: number, up: number, back: number, ignore: { Instance }): (Vector3, number)
	local at = head + WallRoom.Short(head, view.RightVector * across + view.UpVector * up, ignore)
	local behind = WallRoom.Short(at, view.LookVector * -back, ignore)
	return at + behind, behind.Magnitude
end

function WallRoom.Rise(out: number): number
	return WallRoom.RISE + LIFT * (1 - out)
end

return WallRoom
