--!strict



local PoseRate = {}

local NEAR = 80
local BEHIND = 4
local WHIP = math.cos(math.rad(6))
local EVERY = 0.1
local SMALL = 220
local REST = 1 / 15
PoseRate.REST = REST
local PLAIN = math.tan(math.rad(35))

local eye, way, whipped, zoom = Vector3.zero, -Vector3.zAxis, true, 1
local waited: { [Model]: number } = {}


function PoseRate.Look(view: CFrame, fieldOfView: number)
	whipped = not (way:Dot(view.LookVector) >= WHIP)
	eye, way, zoom = view.Position, view.LookVector, math.tan(math.rad(fieldOfView) / 2) / PLAIN
end

function PoseRate.Unseen(at: Vector3): boolean
	local off = at - eye
	return not whipped and off.Magnitude > NEAR and way:Dot(off) <= -BEHIND
end


function PoseRate.Small(at: Vector3): boolean
	return (at - eye).Magnitude * zoom > SMALL
end


function PoseRate.Step(character: Model, dt: number, unseen: boolean): number?
	local gone = (waited[character] or 0) + dt

	if unseen and gone < EVERY * (0.7 + 0.3 * math.random()) then
		waited[character] = gone
		return nil
	end
	waited[character] = nil
	return gone
end

function PoseRate.Cleanup()
	for character in waited do
		if not character.Parent then waited[character] = nil end
	end
end

return PoseRate
